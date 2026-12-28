#!/bin/bash
# Collection pour Batocera 1.9 (Modif 075) - regroupe les roms, medias et scraps de plusieurs Batocera
# A deposer dans /userdata/roms/ports (partage reseau : share\roms\ports), puis a lancer depuis "Ports".
export DISPLAY="${DISPLAY:-:0}"
D=/userdata/system/collection; mkdir -p "$D"
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0")
tail -n "+$N" "$0" > "$D/collection.py.tmp" && mv "$D/collection.py.tmp" "$D/collection.py"
python3 "$D/collection.py" > "$D/interface.log" 2>&1
exit 0
#__PYTHON__
# Modif 023 - Collection : sauvegarde et regroupement des roms, medias et scraps de plusieurs Batocera
# Modes : (rien) = interface ; "analyse" / "copie" = travail en tache de fond
# Regle : rien n'est jamais efface ni ecrase dans la collection. Deux jeux differents de meme nom sont gardes tous les deux.
import concurrent.futures, copy, errno, glob, hashlib, json, os, re, shutil, socket, subprocess, sys, threading, time, unicodedata, fcntl
import xml.etree.ElementTree as ET

VERSION = '1.9'
E = os.environ.get
ROMS = E('T_ROMS', '/userdata/roms'); DIR = E('T_DIR23', '/userdata/system/collection'); TMP = E('T_TMP', '/tmp/collection'); MEDIA = E('T_MEDIA', '/media')
CONF, ETAT, PLAN, CONNUS, ACCES, STOP = (DIR + '/' + x for x in ('config.json', 'etat.json', 'plan.json', 'connus.json', 'acces', 'stop'))
MONTAGE, MONTAGE2 = TMP + '/reseau', TMP + '/autre'; MO = 1 << 20; MARGE = 1 << 30
DOSSIERS_MEDIAS = {'images', 'videos', 'manuals', 'media', 'medias', 'downloaded_images', 'downloaded_videos', 'boxart', 'box2dfront', 'box3d', 'boxback', 'screenshots', 'screenshot', 'screenshottitle', 'snap', 'snaps', 'titles', 'wheel', 'wheels', 'marquee', 'marquees', 'fanart', 'mix', 'mixrbv', 'mixrbv1', 'mixrbv2', 'maps', 'magazines', 'thumbnails', 'covers', 'bezels', 'support', 'steamgrid'}
DOUBLES = DIR + '/doublons.json'
PERSO = {'playcount', 'lastplayed', 'gametime'}   # propres a chaque machine : pas dans la collection


class Souci(Exception): pass
class Source(Exception): pass   # lecture impossible cote source
class Arret(Exception): pass


def sh(*c, t=30, env=None):
    try:
        r = subprocess.run(c, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=t, stdin=subprocess.DEVNULL, env=env)
        return r.returncode, r.stdout.decode('utf-8', 'replace').strip()
    except (OSError, subprocess.TimeoutExpired) as e: return 127, str(e)


def lire(p, d):
    try:
        with open(p, encoding='utf-8') as f: return json.load(f)
    except (OSError, ValueError): return d


def ecrire(p, d, prive=False):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    q = '%s.%d-%d.tmp' % (p, os.getpid(), threading.get_ident())   # un nom par programme : deux ecritures en meme temps ne se genent plus
    with os.fdopen(os.open(q, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600 if prive else 0o644), 'w', encoding='utf-8') as f: f.write(d if isinstance(d, str) else json.dumps(d))
    os.replace(q, p)


def vif(): return TMP + '/' + ETAT.strip('/').replace('/', '_')   # etat du moment, en memoire : pas deux ecritures par seconde sur la carte SD
def dire(e, force=True):
    if not force: return ecrire(vif(), e)
    ecrire(ETAT, e)
    try: os.remove(vif())
    except OSError: pass
def lire_etat(d):
    a, b = lire(ETAT, None), lire(vif(), None); return d if a is None and b is None else b if b and (b.get('vu') or 0) > ((a or {}).get('vu') or 0) else a if a is not None else d


def passerelle():
    m = re.search(r'default via (\S+)', sh('ip', 'route')[1]); return m[1] if m else ''


def decouvrir():
    """lecteurs reseau (partage Windows) allumes sur le reseau local"""
    m = re.findall(r'inet (\d+\.\d+\.\d+)\.(\d+)/', sh('ip', '-4', 'addr', 'show', 'up')[1]); ici = {a + '.' + b for a, b in m}; box = passerelle()
    L = [a + '.%d' % i for a in dict.fromkeys(a for a, _ in m if a != '127.0.0') for i in range(1, 255)]
    def ouvert(ip):
        try: socket.create_connection((ip, 445), 1.2).close(); return ip
        except OSError: return None
    def nommer(ip):
        n = re.search(r'^\s*(\S+)\s+<00> -\s+(?!<GROUP>)', sh('nmblookup', '-A', ip, t=4)[1], re.M); n = n[1] if n else ''
        if not n:
            try: n = socket.gethostbyaddr(ip)[0].split('.')[0]
            except OSError: pass
        return {'ip': ip, 'nom': n or ('Box Internet' if ip == box else 'Appareil sans nom'), 'box': ip == box}
    with concurrent.futures.ThreadPoolExecutor(64) as ex: R = [x for x in ex.map(ouvert, [i for i in L if i not in ici]) if x]
    with concurrent.futures.ThreadPoolExecutor(8) as ex: return sorted(ex.map(nommer, R), key=lambda d: (not d['box'], [int(x) for x in d['ip'].split('.')]))


def nom_machine():
    try:
        with open(glob.glob('/sys/class/net/[ew]*/address')[0]) as f: a = f.read().strip().replace(':', '')[-4:].upper()
    except (OSError, IndexError): a = '0001'
    return 'BATOCERA-' + a


def config():
    c = {'machine': '', 'type': 'reseau', 'hote': '', 'partage': '', 'utilisateur': '', 'usb': '', 'dossier': 'Collection Batocera', 'roms': True, 'medias': True, 'scraps': True, 'verif': 'rapide', 'retenir': False, 'sans': [], 'dmd': 'continu', 'cible': '', 'cible_nom': '', 'cible_partage': 'share', 'cible_utilisateur': '', 'rappel': True}
    c.update(lire(CONF, {})); c['machine'] = c['machine'] or nom_machine(); return c


PROGRES = E('T_PROG', '/tmp/ipixel-dmd.progres'); PANNEAU = E('T_DMD23', '/userdata/system/ipixel-dmd')


def dmd(c, titre, pct, etat='marche'):
    """barre de progression sur le panneau LED (outil iPixel DMD 1.5 ou plus)"""
    if c['dmd'] == 'non' or not os.path.isdir(PANNEAU): return
    try: ecrire(PROGRES, {'titre': titre, 'pct': pct, 'etat': etat, 'mode': c['dmd']})
    except OSError: pass


def go(n): return ('%.1f Go' % (n / 1e9)).replace('.', ',') if n >= 1e9 else '%d Mo' % (n / 1e6) if n >= 1e6 else '%d Ko' % ((n + 999) // 1000)
def nb(n): return '{:,}'.format(n).replace(',', ' ')
def duree(s): return '%d h %02d' % (s // 3600, s % 3600 // 60) if s >= 3600 else '%d min' % (s // 60 + 1) if s >= 60 else 'moins d\'une minute'
def propre(s): return re.sub(r'[^\w .-]', '_', s).strip(' .') or 'BATOCERA'
def cle(rel): return unicodedata.normalize('NFC', rel).casefold()


# ---------- destinations ----------
def montages():
    L = []
    try:
        with open(E('T_MOUNTS', '/proc/mounts')) as f:
            for l in f: p = l.split(); L.append((p[0], re.sub(r'\\(\d{3})', lambda m: chr(int(m[1], 8)), p[1]), p[2], p[3]))
    except OSError: pass
    return L


def disques():
    """disques branches et montes, sauf celui qui porte deja les roms"""
    try: ici = os.stat(ROMS).st_dev
    except OSError: ici = None
    R = []
    for d, p, fs, o in montages():
        if p.startswith(MEDIA + '/') and not d.startswith('//'):
            try:
                if os.stat(p).st_dev == ici and not E('T_MOUNTS'): continue
                R.append({'chemin': p, 'nom': os.path.basename(p), 'fs': fs, 'libre': shutil.disk_usage(p).free, 'total': shutil.disk_usage(p).total, 'ecriture': 'ro' not in o.split(',')})
            except OSError: pass
    return R


def mot_de_passe(c): d = lire(ACCES, {}); return d.get('mdp') if d.get('cle') == '%s|%s' % (c['hote'], c['utilisateur']) else None
def retenir(c, mdp): ecrire(ACCES, {'cle': '%s|%s' % (c['hote'], c['utilisateur']), 'mdp': mdp}, True)
def monte(ou=MONTAGE): return any(p == ou for _, p, _, _ in montages())


def demonter(*ou):
    for m in ou or (MONTAGE, MONTAGE2):
        if monte(m) and not E('T_MOUNTS'): sh('umount', m, t=20)


def identifiants(c, mdp):
    p = TMP + '/id'; os.makedirs(TMP, 0o700, exist_ok=True); ecrire(p, 'username=%s\npassword=%s\n' % (c['utilisateur'], mdp), True); return p


def partages(c, mdp):
    p = identifiants(c, mdp)
    try: r, s = sh('smbclient', '-g', *(['-A', p] if c['utilisateur'] else ['-N']), '-L', '//' + c['hote'], t=15)
    finally: os.remove(p)
    L = [l.split('|')[1] for l in s.splitlines() if l.startswith('Disk|') and not l.split('|')[1].endswith('$')]
    if not L: raise Souci(erreur_reseau(s))
    return L


def erreur_reseau(s):
    if re.search(r'LOGON_FAILURE|ACCESS_DENIED|error\(13\)|Permission denied', s): return 'Accès refusé : vérifie l\'utilisateur et le mot de passe.'
    if re.search(r'error\(2\)|BAD_NETWORK_NAME', s): return 'Ce partage n\'existe pas. Vérifie son nom.'
    if re.search(r'error\((11[0-3]|101|115)\)|UNREACHABLE|TIMEOUT|REFUSED|Unable to find|timed out', s, re.I): return 'L\'appareil ne répond pas à cette adresse.'
    return 'Connexion impossible : ' + (s.splitlines() or ['?'])[-1][:120]


def autre(c): return {'hote': c['cible'], 'utilisateur': c['cible_utilisateur'], 'partage': c['cible_partage']}


# le "mount" simplifie de certaines Batocera (Raspberry, version 35) ignore le fichier d'identifiants : on appelle directement mount.cifs
CIFS = ('mount.cifs',) if shutil.which('mount.cifs') else ('mount', '-t', 'cifs')
def connecter(c, mdp, ou=MONTAGE):
    demonter(ou); os.makedirs(ou, exist_ok=True); p = identifiants(c, mdp); s = ''
    try:
        for v in ('3.0', '2.0', '1.0'):
            r, s2 = sh(*CIFS, '//%s/%s' % (c['hote'], c['partage']), ou, '-o', ('credentials=' + p if c['utilisateur'] else 'guest') + ',iocharset=utf8,vers=' + v, t=25)
            if r == 0: return
            print('connexion', c['hote'], 'version', v, ':', ' / '.join(s2.splitlines()[:2])[:200], flush=True)   # jamais l'identifiant
            s = s if re.search(r'error\((13|2)\)', s) else s2
    finally: os.remove(p)
    raise Souci(erreur_reseau(s))


def ouvrir_autre(c, mdp):
    """partage reseau d'une autre Batocera ; rend son dossier roms"""
    connecter(autre(c), mdp, MONTAGE2)
    if not os.path.isdir(MONTAGE2 + '/roms'): demonter(MONTAGE2); raise Souci('Cet appareil n\'est pas une Batocera : dossier « roms » introuvable.')


class Dest:
    """racine de la collection ; verifie que le disque est toujours la (sinon on remplirait le disque interne)"""
    autre = None

    def __init__(s, c):
        s.m = c['usb'] if c['type'] == 'usb' else MONTAGE
        if not s.la(): raise Souci('Le disque de sauvegarde n\'est pas branché.' if c['type'] == 'usb' else 'La connexion au réseau n\'est pas ouverte.')
        s.dev = os.stat(s.m).st_dev; s.base = os.path.join(s.m, c['dossier'].strip('/ ')); s.roms = s.base + '/roms'; s.var = s.base + '/variantes/' + propre(c['machine'])
        try:
            os.makedirs(s.roms, exist_ok=True); p = s.base + '/.essai-' + propre(c['machine'])
            with open(p, 'w') as f: f.write('x')
            os.remove(p)
        except OSError as e: raise Souci('Impossible d\'écrire sur la destination (%s).' % (e.strerror or e))

    def la(s): return any(p == s.m for _, p, _, _ in montages())

    def suivre(s, m):
        """surveille aussi le disque de l'autre Batocera"""
        s.autre = m, os.stat(m).st_dev

    def vivante(s):
        try: return s.la() and os.stat(s.m).st_dev == s.dev and os.path.isdir(s.base) and (not s.autre or monte(s.autre[0]) and os.stat(s.autre[0]).st_dev == s.autre[1])
        except OSError: return False


# ---------- inventaire ----------
def genre(rel):
    """roms, medias, scraps, ou None si le fichier n'interesse pas la collection"""
    p = rel.split('/'); n = p[-1].lower()
    if n.endswith('.partiel') or n in ('_info.txt', 'thumbs.db', 'desktop.ini', '.ds_store', '.keep') or n.startswith('._') or any(x.startswith('.trash') for x in map(str.lower, p)): return None
    if len(p) == 1 and n == 'gamelist.xml': return 'scraps'
    if len(p) == 1 and n.startswith('gamelist.'): return None
    return 'medias' if len(p) > 1 and p[0].lower() in DOSSIERS_MEDIAS else 'roms'


def lien_sur(base, r, dossier):
    """un lien n'est suivi que vers un vrai dossier de jeux : ceux des jeux Windows (.wine) menent a tout le systeme"""
    if any(x.lower().endswith('.wine') or x == 'dosdevices' for x in r.split('/')): return False
    if not dossier: return True
    v = os.path.realpath(os.path.join(base, r)); b = os.path.realpath(base)
    return not (b + '/').startswith(v.rstrip('/') + '/') and v.startswith((os.path.realpath(ROMS) + '/', '/userdata/', '/media/', MEDIA + '/')) and not v.startswith('/userdata/system')


def parcourir(base, voir=lambda: None, tolerant=False):
    """rend {chemin relatif: (taille, date)}. tolerant : un dossier illisible est signale (taille -1) au lieu d'arreter"""
    R = {}; vus = set(); pile = ['']
    while pile:
        d = pile.pop(); voir()
        try:
            st = os.stat(os.path.join(base, d)); k = (st.st_dev, st.st_ino)
            if st.st_ino and k in vus: continue
            vus.add(k)
            with os.scandir(os.path.join(base, d)) as it:
                for e in it:
                    r = d + '/' + e.name if d else e.name
                    try:
                        dos = e.is_dir()
                        if e.is_symlink() and not lien_sur(base, r, dos): continue
                        if dos: pile.append(r)
                        elif e.is_file(): s = e.stat(); R[r] = (s.st_size, int(s.st_mtime))
                    except OSError: R[r] = (-1, 0)
        except FileNotFoundError: pass
        except OSError as e:
            if not tolerant: raise Souci('Lecture impossible : %s (%s). Vérifie le disque ou le réseau, puis relance.' % (d or os.path.basename(base), e.strerror))
            R[(d or '.') + '/'] = (-1, 0)
    return R


def consoles(base):
    try: return sorted((e.name for e in os.scandir(base) if e.is_dir() and not e.name.startswith('.') and e.name.lower() not in ('system volume information', 'lost+found')), key=str.lower)
    except OSError: return []


def pleines(base):
    """consoles qui contiennent autre chose que le fichier d'aide de Batocera"""
    def plein(d):
        try:
            with os.scandir(d) as it: return any(e.name not in ('_info.txt', 'gamelist.xml') and not e.name.startswith('.') and e.name.lower() not in DOSSIERS_MEDIAS for e in it)
        except OSError: return False
    return [x for x in consoles(base) if plein(base + '/' + x)]


def empreinte(p, t, n=65536):
    """debut, milieu et fin : suffit a distinguer deux versions d'un jeu sans tout relire"""
    h = hashlib.blake2b(digest_size=16)
    with open(p, 'rb', buffering=0) as f:
        for o in ([0] if t <= 3 * n else [0, (t - n) // 2, t - n]):
            f.seek(o); r = 3 * n if t <= 3 * n else n
            while r > 0:
                b = f.read(r)
                if not b: break
                h.update(b); r -= len(b)
    return h.hexdigest()


# ---------- doublons ----------
# seulement les consoles ou un fichier est un jeu. Ailleurs (arcade, PC, moteurs, flippers), les jeux partagent des fichiers : y toucher les casserait
CONSOLES = set('nes famicom fds snes sfc satellaview sufami sgb n64 n64dd gamecube gc wii gb gb2players gbc gbc2players gba nds 3ds virtualboy pokemini mastersystem megadrive genesis megacd segacd sega32x gamegear sg1000 saturn dreamcast psx ps2 psp psvita pcengine tg16 pcenginecd tg16cd supergrafx pcfx neogeocd ngp ngpc wswan wswanc atari2600 atari5200 atari7800 jaguar jaguarcd lynx 3do colecovision intellivision vectrex odyssey2 o2em channelf vsmile xbox gamecom supervision megaduck gp32 arduboy astrocde amiga500 amiga1200 amigacd32 amigacdtv atarist c64 c128 amstradcpc gx4000 zxspectrum zx81 msx1 msx2 msx2+ msxturbor apple2 bbcmicro thomson cdi crvision advision apfm1000 arcadia vc4000 scv pv1000'.split())
JEUX = set('nes unf unif fds sfc smc fig swc bs n64 z64 v64 ndd iso gcm gcz rvz wbfs wad ciso cso gb gbc gba nds dsi 3ds cia cci cxi vb min sms md smd gen 32x gg sg chd cue gdi cdi m3u bin img ccd mds mdf pbp ecm toc pce sgx ngp ngc ws wsc a26 a52 a78 j64 jag lnx lyx col int rom vec o2 chf sv adf adz dms ipf hdf lha hdz st stx msa d64 d71 d81 g64 t64 tap prg crt nib dsk cdt sna z80 tzx trd scl p 81 cas mx1 mx2 k7 fd ssd dsd uef zip 7z rar gz xiso vpk mgw hex arduboy zst'.split())
ROMAINS = {'ii': '2', 'iii': '3', 'iv': '4', 'vi': '6', 'vii': '7', 'viii': '8', 'ix': '9'}
RE_DISQUE = re.compile(r'\b(disc|disk|disque|disquette|cd|dvd|side|face|tape|part|partie|vol|volume|track)\W{0,2}(\d{1,2}|[a-d])\b(?:\W+(side|face)\W{0,2}([ab12])\b)?', re.I)


def titre_jeu(n):
    """(titre simplifie, numero de disque) : sans region, accents, article ni ponctuation"""
    d = ' '.join(''.join(x for x in m.groups() if x).lower() for m in RE_DISQUE.finditer(re.sub(r'[_]', ' ', n)))
    d = re.sub(r'^(disc|disk|disque|disquette|cd|dvd)', 'd', d); n = re.sub(r'[\(\[\{][^\)\]\}]*[\)\]\}]', ' ', n); n = RE_DISQUE.sub(' ', n.replace('_', ' '))
    n = unicodedata.normalize('NFKD', n).encode('ascii', 'ignore').decode().lower() or n.lower(); n = re.sub(r"['`]", '', n.replace('&', ' and '))
    M = [ROMAINS.get(m, m) for m in re.findall(r'\w+', n)]
    if len(M) > 1: M = [m for m in M if m not in ('the', 'le', 'la', 'les', 'and', 'et')] or M
    return ' '.join(M), d


def note(n, fiche, t):
    """le fichier a garder de preference : version definitive, puis region, puis fiche, puis taille"""
    T = ' '.join(re.findall(r'[\(\[]([^\)\]]*)[\)\]]', n)).lower(); m = set(re.findall(r'[a-z]+', T))
    r = 5 if m & {'france', 'fr'} else 4 if m & {'europe', 'e', 'eu'} else 3 if m & {'world', 'w'} else 2 if m & {'usa', 'u', 'us'} else 0 if m & {'japan', 'j', 'jp', 'china', 'korea'} else 1
    return (not m & {'hack', 'beta', 'proto', 'prototype', 'demo', 'sample', 'pirate', 'unl', 'bad', 'h', 'b', 'o', 't'}, r, fiche, t, [-ord(c) for c in n])


def unites(base, F):
    """jeux d'une console : un fichier, ou une liste (cue, gdi, m3u...) avec tous les fichiers qu'elle cite"""
    par = {cle(r): r for r in F}; cite = {}
    for r in F:
        x = r.rsplit('.', 1)[-1].lower(); L = []
        if x in ('cue', 'gdi', 'm3u'):
            if F[r][0] > MO: continue
            try:
                with open(base + '/' + r, 'rb') as f: b = f.read()
            except OSError as e: raise Souci('Lecture impossible : %s (%s).' % (r, e.strerror))
            try: s = b.decode('utf-8-sig')
            except UnicodeDecodeError: s = b.decode('cp1252', 'replace')
            if x == 'cue': L = re.findall(r'^\s*FILE\s+"?(.+?)"?\s+\w+\s*$', s, re.M | re.I)
            elif x == 'gdi': L = [(m[1] or m[2]) for m in re.finditer(r'^\s*\d+\s+\d+\s+\d+\s+\d+\s+(?:"([^"]+)"|(\S+))', s, re.M)]
            else: L = [l.split('|')[0].strip() for l in s.splitlines() if l.strip() and not l.startswith('#')]
            L = [os.path.normpath(os.path.join(os.path.dirname(r), l.replace('\\', '/'))) for l in L]
        elif x in ('ccd', 'mds'): L = [r[:-3] + y for y in ('img', 'sub', 'mdf', 'cue')]
        else: continue
        cite[r] = [par[cle(l)] for l in L if cle(l) in par and par[cle(l)] != r]
    def tout(r, vu):
        if r not in vu:
            vu.append(r)
            for l in cite.get(r, []): tout(l, vu)
        return vu
    absorbes = {l for L in cite.values() for l in L}; U = {}; compte = {}
    for r in F:
        if r in absorbes or r.rsplit('.', 1)[-1].lower() not in JEUX or F[r][0] <= 0: continue
        U[r] = tout(r, [])
        for l in U[r]: compte[l] = compte.get(l, 0) + 1
    return {r: L for r, L in U.items() if all(compte[l] == 1 for l in L)}   # un fichier partage par deux listes ne bouge jamais


def contenu(p, t):
    """empreinte de tout le fichier ; pour les tres gros, 64 morceaux repartis"""
    h = hashlib.blake2b(digest_size=16)
    with open(p, 'rb') as f:
        if t <= 256 * MO:
            while b := f.read(MO): h.update(b)
        else:
            for i in range(64): f.seek((t - 65536) * i // 63); h.update(f.read(65536))
    return h.hexdigest()


class Doublons:
    """recherche et rangement dans la collection. Rien n'est efface : les fichiers changent de dossier"""
    def chercher(s):
        import difflib
        s.noter(True, phase='Recherche des doublons'); L = [x for x in consoles(s.dest.roms) if x.lower() in CONSOLES]; G = []
        for i, sy in enumerate(L):
            s.noter(True, console=sy, nfait=i, ntotal=len(L), fichier=''); base = s.dest.roms + '/' + sy
            F = {r: v for r, v in parcourir(base, s.noter).items() if genre(r) == 'roms' and not any(re.search(r'\.[A-Za-z]\w{1,9}$', d) or d.startswith('.') for d in r.split('/')[:-1])}
            U = unites(base, F); fiches = {}
            try:
                for g in ET.parse(base + '/gamelist.xml').getroot().iter('game'): fiches[cle(re.sub(r'^\./', '', (g.findtext('path') or '').strip()))] = (g.findtext('name') or '').strip()
            except (OSError, ET.ParseError): pass
            pere = {r: r for r in U}; lien = {}
            def tete(r):
                while pere[r] != r: r = pere[r]
                return r
            def unir(a, b, quoi):
                a, b = tete(a), tete(b); q = max(quoi, lien.get(a, 0), lien.get(b, 0))
                pere[b] = a; lien[a] = q
            # 0 : meme contenu, cherche seulement entre jeux de meme taille
            T = {}; meme = {}
            for r, f in U.items(): T.setdefault(tuple(sorted(F[x][0] for x in f if not x.lower().endswith(('.cue', '.gdi', '.m3u', '.ccd', '.mds')))), []).append(r)
            for t, R in T.items():
                if len(R) < 2 or sum(t) < 1024: continue
                for calcul in (empreinte, contenu):
                    H = {}
                    for r in R:
                        s.noter(fichier=r)
                        try: H.setdefault(tuple(sorted(calcul(base + '/' + x, F[x][0]) for x in U[r] if not x.lower().endswith(('.cue', '.gdi', '.m3u', '.ccd', '.mds')))), []).append(r)
                        except OSError as e:
                            if not s.dest.vivante(): raise Souci('La collection ne répond plus. Relance la recherche.')
                            s.rater(sy + '/' + r, e)
                    R = [r for x in H.values() if len(x) > 1 for r in x]
                    if not R: break
                for k, x in H.items():
                    if len(x) > 1:
                        for r in x: meme[r] = str(k); unir(x[0], r, 0)
            # 1 : meme titre de fichier ; 2 : a verifier, meme fiche (les fiches se trompent parfois) ou titres tres proches
            N = {r: titre_jeu(os.path.basename(r).rsplit('.', 1)[0]) for r in U}; K = {}
            for r, (n, d) in N.items():
                if n and (n, d) in K: unir(K[n, d], r, 1)
                elif n: K[n, d] = r
            K = {}
            for r, (n, d) in N.items():
                f = titre_jeu(fiches.get(cle(r), ''))[0]
                if f: K.setdefault((f, d, tuple(re.findall(r'\d+', n)), '+' in os.path.basename(r)), []).append(r)   # ni une suite, ni une compilation
            for R in K.values():
                for j, a in enumerate(R):
                    for b in R[j + 1:]:
                        A, B = set(N[a][0].split()), set(N[b][0].split())
                        if tete(a) != tete(b) and (A <= B or B <= A): unir(a, b, 2)
            P = {}
            for r, (n, d) in N.items():
                c = n.replace(' ', '')
                if len(c) >= 8: P.setdefault((c[:4], tuple(re.findall(r'\d+', n)), d), {}).setdefault(c, r)
            for x in P.values():
                C = sorted(x)
                for j, a in enumerate(C):
                    m = difflib.SequenceMatcher(b=a, autojunk=False); s.noter(fichier=x[a])
                    for b in C[j + 1:]:
                        if abs(len(a) - len(b)) > 3: continue
                        m.set_seq1(b)
                        if m.real_quick_ratio() >= .92 and m.quick_ratio() >= .92 and m.ratio() >= .92 and tete(x[a]) != tete(x[b]): unir(x[a], x[b], 2)
            Q = {}
            for r in U: Q.setdefault(tete(r), []).append(r)
            for k, R in Q.items():
                if len(R) < 2: continue
                R.sort(key=lambda r: note(os.path.basename(r), cle(r) in fiches, sum(F[x][0] for x in U[r])), reverse=True); vus = set(); f = []
                for r in R: m = meme.get(r); f.append({'n': r, 'f': [[x, F[x][0]] for x in U[r]], 't': sum(F[x][0] for x in U[r]), 'm': m, 'c': bool(m and m in vus)}); vus.add(m)
                G.append({'sy': sy, 'titre': fiches.get(cle(R[0])) or os.path.basename(R[0]).rsplit('.', 1)[0], 'type': 0 if len({x['m'] for x in f}) == 1 and f[0]['m'] else max(1, lien[tete(R[0])]), 'f': f})
        G.sort(key=lambda g: (g['type'], -sum(x['t'] for x in g['f'][1:])))
        ecrire(DOUBLES, {'id': s.idd, 'groupes': G})
        s.noter(True, etat='doublons_finis', nfait=len(L), ntotal=len(L), ranges=len(s.ranges()), liste=s.erreurs[:200])

    def ranges(s):
        """fichiers deja mis de cote : (console, chemin)"""
        return [(sy, r) for sy in consoles(s.dest.base + '/doublons') for r in parcourir(s.dest.base + '/doublons/' + sy)]

    def deplacer(s, L):
        """tous les fichiers d'un jeu, ou aucun"""
        if any(os.path.lexists(b) for _, b in L): raise OSError(errno.EEXIST, 'un fichier du même nom est déjà là')
        fait = []
        try:
            for a, b in L: os.makedirs(os.path.dirname(b), exist_ok=True); os.rename(a, b); fait.append((a, b))
        except OSError:
            for a, b in reversed(fait): os.rename(b, a)
            raise

    def tenir(s):
        if time.time() - s.tverrou > 20: s.tverrou = time.time(); ecrire(s.verrou, {'machine': s.c['machine'], 'n': s.tverrou})

    def ranger(s):
        D = lire(DOUBLES, {}); s.libre_pour_nous(); s.tenir()
        if D.get('id') != s.idd: raise Souci('La collection a changé : relance la recherche.')
        G = [g for g in D['groupes'] if any(x['c'] for x in g['f'])]; n = o = 0; s.noter(True, phase='Rangement des doublons', ntotal=len(G))
        for i, g in enumerate(G):
            s.noter(console=g['sy'], nfait=i, fichier=g['titre']); s.tenir(); a, b = s.dest.roms + '/' + g['sy'], s.dest.base + '/doublons/' + g['sy']
            def intact(x):
                try: return all(os.path.getsize(a + '/' + r) == t for r, t in x['f'])
                except OSError: return False
            if not any(not x['c'] and intact(x) for x in g['f']): s.rater(g['sy'] + '/' + g['titre'], 'laissé en place, aucun autre exemplaire à garder'); continue
            for x in g['f']:
                if not x['c']: continue
                try:
                    if not intact(x): raise OSError(0, 'le fichier a changé depuis la recherche')
                    s.deplacer([(a + '/' + r, b + '/' + r) for r, _ in x['f']]); n += 1; o += x['t']
                except OSError as e:
                    if not s.dest.vivante(): raise Souci('La collection ne répond plus. Ce qui est déjà rangé le reste.')
                    s.rater(g['sy'] + '/' + x['n'], e)
        s.conclure('%d jeu%s mis de côté (%s), dans le dossier « doublons » de la collection. Rien n\'est effacé.' % (n, 'x' * (n > 1), go(o)) if n else 'Aucun jeu déplacé.')

    def remettre(s):
        s.libre_pour_nous(); s.tenir(); L = s.ranges(); n = 0; s.noter(True, phase='Retour des doublons', ntotal=len(L))
        for i, (sy, r) in enumerate(L):
            s.noter(console=sy, nfait=i, fichier=r); s.tenir()
            try: s.deplacer([(s.dest.base + '/doublons/' + sy + '/' + r, s.dest.roms + '/' + sy + '/' + r)]); n += 1
            except OSError as e: s.rater(sy + '/' + r, e)
        s.conclure('%d fichier%s remis en place.' % (n, 's' * (n > 1)))

    def conclure(s, m):
        try: os.remove(s.verrou)
        except OSError: pass
        if os.path.exists(DOUBLES): os.remove(DOUBLES)
        s.noter(True, etat='fini', message=m, duree=time.time() - s.t0, liste=s.erreurs[:200])


# ---------- travail en tache de fond ----------
class Travail(Doublons):
    def __init__(s, mode, sens):
        s.c = config(); s.sens = sens; s.v = threading.Lock(); s.dernier = 0; s.erreurs = []; s.t0 = time.time(); s.mesures = []; s.sure = 0; s.faits = set()
        s.e = {'mode': mode, 'sens': sens, 'etat': mode, 'pid': os.getpid(), 'phase': 'Préparation', 'console': '', 'fichier': '', 'fait': 0, 'total': 0, 'nfait': 0, 'ntotal': 0, 'erreurs': 0, 'message': '', 'debut': s.t0}
        s.dest = Dest(s.c); s.idd = s.c['usb'] + s.c['dossier'] if s.c['type'] == 'usb' else '//%(hote)s/%(partage)s/%(dossier)s' % s.c
        s.src, s.dst = (ROMS, s.dest.roms) if sens == 'sauver' else (s.dest.roms, ROMS)
        if sens == 'distante':
            if not monte(MONTAGE2): raise Souci('L\'autre Batocera n\'est pas connectée.')
            s.dst = MONTAGE2 + '/roms'; s.dest.suivre(MONTAGE2); s.idd += ' > ' + s.c['cible']
            try:
                with open(s.dst + '/.essai23', 'w') as f: f.write('x')
                os.remove(s.dst + '/.essai23')
            except OSError as e: raise Souci('Impossible d\'écrire sur l\'autre Batocera (%s).' % (e.strerror or e))
        elif sens == 'recuperer': s.idd += ' > ici'
        s.disque = os.path.dirname(s.dst) if sens == 'distante' else s.dest.m if sens == 'sauver' else ROMS
        try: s.bloc = max(4096, min(os.statvfs(s.disque).f_frsize, MO))
        except OSError: s.bloc = 4096
        s.tous = lire(CONNUS, {}); s.connus = s.tous.setdefault(s.idd, {}); s.verrou = s.dest.base + '/.verrou.json'; s.tverrou = 0; s.tconnus = time.time()

    def noter(s, force=False, **k):
        s.e.update(k); t = time.time()
        if not force and t - s.dernier < .5: return
        s.dernier = t
        if os.path.exists(STOP): raise Arret()
        if s.e['etat'] == 'copie':
            s.mesures = [m for m in s.mesures if t - m[0] < 45] + [(t, s.e['fait'])]; a = s.mesures[0]
            s.e['vitesse'] = (s.e['fait'] - a[1]) / max(1, t - a[0]); s.e['reste'] = (s.e['total'] - s.e['fait']) / s.e['vitesse'] if s.e['vitesse'] > 1000 and t - s.t0 > 8 else None
            if s.sens == 'sauver' and t - s.tverrou > 40:
                s.tverrou = t
                try: ecrire(s.verrou, {'machine': s.c['machine'], 'n': t})
                except OSError: pass
        s.e['erreurs'] = len(s.erreurs); s.e['vu'] = t; dire(s.e, force); m = s.e['etat']
        if m in ('analyse', 'doublons'): dmd(s.c, 'Analyse', 100 * s.e['nfait'] // max(1, s.e['ntotal']))
        elif m == 'copie': dmd(s.c, 'Attente' if 'attends' in s.e['phase'] else {'sauver': 'Sauve', 'recuperer': 'Recup'}.get(s.sens, 'Envoi'), 100 * s.e['fait'] // max(1, s.e['total']), 'attente' if 'attends' in s.e['phase'] else 'marche')
        elif m not in ('ranger', 'remettre'): dmd(s.c, 'Termine' if m == 'fini' else 'Analyse', 100, 'fini')

    def rater(s, rel, e):
        with s.v: s.erreurs.append('%s : %s' % (rel, e.strerror if isinstance(e, OSError) and e.strerror else e))

    def garder_connus(s, mini=0):
        if time.time() - s.tconnus >= mini: ecrire(CONNUS, s.tous); s.tconnus = time.time()

    # ----- comparaison
    def analyser(s):
        s.e['phase'] = 'Comparaison avec la collection'; s.noter(True); L = [x for x in consoles(s.src) if x not in s.c['sans']]
        if not L: raise Souci('Aucune console à traiter.')
        P = {'date': time.time(), 'sens': s.sens, 'id': s.idd, 'choix': [s.c['roms'], s.c['medias'], s.c['scraps'], s.c['sans']], 'fichiers': [], 'consoles': []}; n = dict(neufs=0, octets=0, place=0, variantes=0, identiques=0, autres=0, illisibles=0); par = {}
        for i, sy in enumerate(L):
            s.noter(True, console=sy, nfait=i, ntotal=len(L), fichier='')
            A = parcourir(s.src + '/' + sy, s.noter, s.src == ROMS); ds = next((x for x in consoles(s.dst) if x.lower() == sy.lower()), sy); DB = None; B = {cle(r): (r, v) for r, v in parcourir(s.dst + '/' + ds, s.noter).items()}; V = None; g0 = par.setdefault(sy, [0, 0, 0])
            for r, (t, d) in sorted(A.items()):
                g = genre(r)
                if not g or not s.c[g]: continue
                if g == 'scraps': P['consoles'].append([sy, ds]); continue
                if t < 0: n['illisibles'] += 1; s.rater(sy + '/' + r, 'fichier illisible'); continue
                b = B.get(cle(r)); k = sy + '/' + r; cible = 'roms'
                if b:
                    if b[1][0] == t and (g == 'medias' or s.connus.get(k) == [t, d] or s.pareil(sy, r, ds + '/' + b[0], t)):
                        n['identiques'] += 1; s.connus[k] = [t, d]; continue
                    if g == 'medias' or s.sens != 'sauver': n['autres'] += 1; continue   # on garde le media ou le jeu deja en place
                    if V is None: V = parcourir(s.dest.var + '/' + sy, s.noter)
                    if V.get(r, (None,))[0] == t: n['identiques'] += 1; continue
                    n['variantes'] += 1; cible = 'variantes'
                else:
                    if s.sens == 'sauver':   # deja mis de cote comme doublon : on ne le renvoie pas
                        if DB is None: q = next((x for x in consoles(s.dest.base + '/doublons') if x.lower() == sy.lower()), None); DB = {cle(a): v[0] for a, v in parcourir(s.dest.base + '/doublons/' + q, s.noter).items()} if q else {}
                        if DB.get(cle(r)) == t: n['identiques'] += 1; continue
                    n['neufs'] += 1; B[cle(r)] = (r, (t, d))
                P['fichiers'].append([cible, sy, ds, r, t, d]); n['octets'] += t; pl = -(-t // s.bloc) * s.bloc; n['place'] += pl; g0[0] += 1; g0[1] += t; g0[2] += pl   # place reelle, arrondie aux blocs du disque
                s.noter(fichier=r)
        s.garder_connus(); P['bilan'] = n; P['par'] = {k: v for k, v in par.items() if v[0]}; ecrire(PLAN, P)
        libre = shutil.disk_usage(s.disque).free
        s.noter(True, etat='analyse_finie', bilan=n, libre=libre, par=sorted(P['par'].items(), key=lambda x: -x[1][1]), scraps=[a for a, b in P['consoles']], liste=s.erreurs[:200], ntotal=len(L), nfait=len(L))

    def pareil(s, sy, r, rb, t):
        s.noter(fichier=r)
        try: return empreinte('%s/%s/%s' % (s.src, sy, r), t) == empreinte(s.dst + '/' + rb, t)
        except OSError as e: s.rater(sy + '/' + r, e); return True   # illisible d'un cote : ne rien recopier dessus

    # ----- copie
    def libre_pour_nous(s):
        """une seule Batocera a la fois ecrit dans la collection"""
        try: a = os.stat(s.verrou).st_mtime; m = lire(s.verrou, {}).get('machine')
        except OSError: return
        if m == s.c['machine']: return
        p = s.dest.base + '/.heure'; ecrire(p, 'x'); b = os.stat(p).st_mtime; os.remove(p)   # meme horloge que le verrou
        if b - a < 180: raise Souci('Une autre Batocera (%s) écrit en ce moment dans la collection. Réessaie quand elle aura fini.' % (m or '?'))

    def copier(s):
        P = lire(PLAN, None)
        if not P or P['sens'] != s.sens or P['id'] != s.idd or P['choix'] != [s.c['roms'], s.c['medias'], s.c['scraps'], s.c['sans']]: raise Souci('Les réglages ont changé : relance l\'analyse.')
        if s.sens == 'sauver': s.libre_pour_nous()
        non = set(lire(DIR + '/ecartees.json', [])); F = [f for f in P['fichiers'] if f[1] not in non]; P['consoles'] = [x for x in P['consoles'] if x[0] not in non]   # decochees apres l'analyse
        s.noter(True, phase='Copie', total=sum(f[4] for f in F), ntotal=len(F)); D = {}
        for f in F: D.setdefault(f[1], []).append(f)
        noms = dict((a, b) for a, b in P['consoles']); s.e['copies'] = s.e['variantes'] = 0
        with concurrent.futures.ThreadPoolExecutor(4) as ex:
            for sy in sorted(set(D) | set(noms), key=str.lower):
                s.e['console'] = sy; L = sorted(D.get(sy, []), key=lambda f: (f[3].split('/')[0].lower() in DOSSIERS_MEDIAS, f[3])); petits = [f for f in L if f[4] < 4 * MO]; futurs = []
                try:
                    for i in range(0, len(petits), 200):   # beaucoup de petites images : quatre a la fois
                        futurs = [ex.submit(s.un, f) for f in petits[i:i + 200]]
                        for x in futurs: x.result()
                    for f in L:
                        if f[4] >= 4 * MO: s.un(f)
                finally:
                    for x in futurs: x.cancel()
                if sy in noms:
                    s.noter(True, phase='Fusion des scraps', fichier='gamelist.xml')
                    try: s.essayer(lambda: s.fusionner(sy, noms[sy]))
                    except (OSError, ET.ParseError, Source) as e: s.rater(sy + '/gamelist.xml', e)
                    s.e['phase'] = 'Copie'
                s.garder_connus(60)
        s.noter(True, phase='Écriture finale', fichier=''); s.garder_connus(); os.sync(); s.finir()

    def essayer(s, f):
        """coupure du reseau ou du disque : on attend son retour jusqu'a dix minutes"""
        for k in range(4):
            try: return f()
            except OSError as e:
                s.sure = 0; s.faits.clear()
                if e.errno in (errno.ENOSPC, errno.EDQUOT): raise Souci('La destination est pleine. Ce qui est déjà copié est gardé.')
                if e.errno in (errno.EFBIG, errno.EINVAL, errno.ENAMETOOLONG, errno.EILSEQ, errno.EACCES, errno.EPERM, errno.EROFS) or k == 3 : raise
                for _ in range(int(E('T_ATTENTE', '60'))):
                    if s.dest.vivante(): break
                    with s.v: s.noter(True, phase='Destination coupée, j\'attends son retour')   # quatre copies a la fois : une seule ecrit l'etat
                    time.sleep(10 if not E('T_ATTENTE') else .2)
                else: raise Souci('La destination ne répond plus. Rebranche-la, puis relance : la copie reprendra où elle en était.')
                s.e['phase'] = 'Copie'; time.sleep(1)

    def un(s, f):
        cible, sy, ds, r, t, d = f; base = s.dest.var + '/' + sy if cible == 'variantes' else s.dst + '/' + ds; k = sy + '/' + r; av = [0]
        try:
            s.essayer(lambda: s.transferer('%s/%s/%s' % (s.src, sy, r), base, r, t, d, av))
            with s.v: s.e['copies'] += 1; s.e['variantes'] += cible == 'variantes'
            if cible == 'roms': s.connus[k] = [t, d]
        except (Source, OSError) as e: s.rater(k, e)
        with s.v: s.e['nfait'] += 1; s.e['fait'] += t - av[0]
        s.battre(r)

    def battre(s, r):
        if s.v.acquire(False):
            try: s.noter(fichier=r)
            finally: s.v.release()

    def transferer(s, a, base, r, t, d, av):
        if time.time() - s.sure > 1:   # verifie au plus une fois par seconde : compte avec des milliers de petites images
            if not s.dest.vivante(): s.faits.clear(); raise OSError(errno.ENODEV, 'destination absente')
            s.sure = time.time()
        b = base + '/' + r; dos = os.path.dirname(b)
        if dos not in s.faits: os.makedirs(dos, exist_ok=True); s.faits.add(dos)
        p = '%s/.%s-%d-%d.partiel' % (dos, hashlib.md5(os.fsencode(r)).hexdigest()[:12], t, d); o = 0
        try: o = max(0, os.path.getsize(p) - 4 * MO) // MO * MO if t >= 64 * MO else 0   # reprise d'un gros fichier
        except OSError: pass
        if t >= 64 * MO:   # restes d'une ancienne version du meme fichier
            for q in glob.glob(glob.escape(p.rsplit('-', 2)[0]) + '-*.partiel'):
                if q != p: os.remove(q)
        try: x = open(a, 'rb', buffering=0)
        except OSError as e: raise Source(e.strerror)
        n = o; h = hashlib.blake2b(digest_size=16) if s.c['verif'] == 'complete' else None
        with x, open(p, 'r+b' if o else 'wb', buffering=0) as y:
            if h and o:
                while x.tell() < o: h.update(s.lit(x, min(MO, o - x.tell())))
            x.seek(o); y.seek(o); s.avancer(av, o, r)
            while True:
                m = s.lit(x, MO)
                if not m: break
                z = memoryview(m)
                while z: z = z[y.write(z):]
                n += len(m); s.avancer(av, n, r)
                if h: h.update(m)
            y.truncate(n)
            if t >= 64 * MO: os.fsync(y.fileno())
            if h: os.fsync(y.fileno()); os.posix_fadvise(y.fileno(), 0, 0, os.POSIX_FADV_DONTNEED)
        if n != t: os.remove(p); raise Source('le fichier a changé pendant la copie')
        if h:
            g = hashlib.blake2b(digest_size=16)
            with open(p, 'rb', buffering=0) as y:
                while True:
                    m = y.read(MO)
                    if not m: break
                    g.update(m); s.battre(r)
            bon = g.digest() == h.digest()
        else:
            try: q = empreinte(a, t)
            except OSError as e: raise Source(e.strerror)
            bon = os.path.getsize(p) == t and empreinte(p, t) == q
        if not bon: os.remove(p); raise OSError(errno.EIO, 'copie différente de l\'original')
        try: os.utime(p, (d, d))
        except OSError: pass
        if os.path.lexists(b):
            if not base.startswith(s.dest.var + '/'): os.remove(p); return   # apparu entre-temps : on n'ecrase pas
            q, x = os.path.splitext(b); os.replace(b, '%s (%s)%s' % (q, time.strftime('%Y-%m-%d %Hh%Mm%S'), x))   # ancienne variante gardee aussi
        os.replace(p, b)

    def lit(s, x, n):
        try: return x.read(n)
        except OSError as e: raise Source(e.strerror)

    def avancer(s, av, n, r):
        with s.v: s.e['fait'] += n - av[0]; av[0] = n
        s.battre(r)

    # ----- scraps
    def fusionner(s, sy, ds):
        """ajoute les fiches absentes et complete les fiches incompletes ; ne remplace aucune information"""
        if not s.dest.vivante(): raise OSError(errno.ENODEV, 'destination absente')
        try: A = ET.parse('%s/%s/gamelist.xml' % (s.src, sy)).getroot()
        except OSError as e: raise Source(e.strerror)
        p = '%s/%s/gamelist.xml' % (s.dst, ds); abime = False; B = None
        if os.path.exists(p):
            try: B = ET.parse(p).getroot()
            except ET.ParseError: abime = True
        if B is None: B = ET.Element('gameList')
        def chemin(g):
            v = (g.findtext('path') or '').strip(); v = re.sub(r'^(/userdata/roms|~/\.\./roms)/%s/' % re.escape(sy), './', v); return v if v.startswith(('./', '/')) else './' + v
        I = {cle(chemin(g)): g for g in B if g.tag in ('game', 'folder')}; la = {cle(r) for r in s.presents(ds)}; neuf = complete = 0
        for g in A:
            if g.tag not in ('game', 'folder'): continue
            v = chemin(g); k = cle(v)
            if k == './': continue
            b = I.get(k)
            if b is None:
                if not v.startswith('./') or k[2:] not in la: continue   # fiche d'un jeu absent de la collection
                b = copy.deepcopy(g); b.find('path').text = v
                for x in [x for x in b if x.tag in PERSO]: b.remove(x)
                for x in b: x.text = s.relatif(x.text, sy)
                B.append(b); I[k] = b; neuf += 1
            else:
                m = 0
                for x in g:
                    if x.tag in PERSO or x.tag == 'path' or not ((x.text or '').strip() or len(x) or x.attrib): continue
                    y = b.find(x.tag) if x.tag != 'scrap' else next((z for z in b.findall('scrap') if z.get('name') == x.get('name')), None)
                    if y is None: y = copy.deepcopy(x); y.text = s.relatif(y.text, sy); b.append(y); m = 1
                    elif not (y.text or '').strip() and not len(y) and (x.text or '').strip(): y.text = s.relatif(x.text, sy); m = 1
                complete += m
        s.e['fiches'] = s.e.get('fiches', 0) + neuf; s.e['completees'] = s.e.get('completees', 0) + complete
        if not neuf and not complete: return
        ET.indent(B, '\t'); os.makedirs(os.path.dirname(p), exist_ok=True); q = p + '.tmp23'
        with open(q, 'wb') as f: f.write(b'<?xml version="1.0"?>\n' + ET.tostring(B, 'utf-8') + b'\n'); f.flush(); os.fsync(f.fileno())
        ET.parse(q)
        if os.path.exists(p): os.replace(p, p[:-4] + ('.abime' if abime else '.avant'))
        os.replace(q, p)

    def relatif(s, t, sy): return t.replace('/userdata/roms/%s/' % sy, './', 1) if t and t.startswith('/userdata/roms/%s/' % sy) else t

    def presents(s, ds):
        """fichiers et dossiers de jeux presents a l'arrivee"""
        R = set()
        for r in parcourir('%s/%s' % (s.dst, ds), s.noter):
            while r: R.add(r); r = os.path.dirname(r)
        return R

    def finir(s):
        n = s.e; d = time.time() - s.t0
        if s.sens == 'sauver':
            try:
                os.makedirs(s.dest.base + '/journaux', exist_ok=True)
                with open('%s/journaux/%s.txt' % (s.dest.base, propre(s.c['machine'])), 'a', encoding='utf-8', errors='replace') as f:
                    f.write('%s  %s fichiers copies (%s) en %s, dont %d variantes ; %d fiches ajoutees, %d completees ; %d erreurs\n' % (time.strftime('%d/%m/%Y %H:%M'), nb(n['copies']), go(n['fait']), duree(d), n['variantes'], n.get('fiches', 0), n.get('completees', 0), len(s.erreurs)))
                    for x in s.erreurs: f.write('    NON COPIE  %s\n' % x)
                p = s.dest.base + '/LISEZ-MOI.txt'
                if not os.path.exists(p):
                    with open(p, 'w', encoding='utf-8') as f: f.write(LISEZ)
                os.remove(s.verrou)
            except OSError: pass
        elif s.sens == 'recuperer' and (n['copies'] or n.get('fiches') or n.get('completees')): sh('curl', '-s', 'http://localhost:1234/reloadgames', t=20)
        if s.sens == 'sauver':
            ecrire(DIR + '/sauvegarde.json', {'date': time.time()})
            try: poser_rappel(s.c['rappel'])
            except OSError: pass
        ecrire(DIR + '/dernier.json', {'date': time.time(), 'sens': s.sens, 'copies': n['copies'], 'octets': n['fait'], 'erreurs': len(s.erreurs)})
        if os.path.exists(PLAN): os.remove(PLAN)
        s.noter(True, etat='fini', duree=d, liste=s.erreurs[:200])


# ---------- rappel, au demarrage de Batocera
SERVICE = E('T_SERVICE', '/userdata/system/services/collection_rappel'); JOURS = 30


def poser_rappel(oui):
    if not oui:
        sh('batocera-services', 'disable', 'collection_rappel', t=20)
        if os.path.exists(SERVICE): os.remove(SERVICE)
        return
    if os.path.exists(SERVICE): return
    os.makedirs(os.path.dirname(SERVICE), exist_ok=True)
    with open(SERVICE, 'w') as f: f.write('#!/bin/bash\n# Collection : rappelle de sauvegarder apres %d jours\n[ "$1" = start ] && (sleep 45; python3 "%s/collection.py" rappel) >/dev/null 2>&1 </dev/null &\nexit 0\n' % (JOURS, DIR))
    os.chmod(SERVICE, 0o755); sh('batocera-services', 'enable', 'collection_rappel', t=20)


def age_sauvegarde():
    """jours depuis la derniere sauvegarde finie, ou None"""
    d = lire(DIR + '/sauvegarde.json', None) or lire(DIR + '/dernier.json', {}); d = d if d.get('sens', 'sauver') == 'sauver' else {}
    return max(0, int((time.time() - d['date']) / 86400)) if d.get('date') else None


def rappeler():
    a = age_sauvegarde()
    if not config()['rappel'] or a is None or a < JOURS: return
    m = 'Dernière sauvegarde de tes jeux il y a %d jours. Ouvre Ports, puis Collection.' % a
    import urllib.request
    for _ in range(10):   # le menu n'est pas toujours pret
        try: urllib.request.urlopen(urllib.request.Request(E('T_ES', 'http://localhost:1234') + '/notify', data=m.encode(), headers={'Content-Type': 'text/plain; charset=utf-8'}), timeout=5).close(); return
        except OSError: time.sleep(float(E('T_PAUSE', '10')))


LISEZ = '''COLLECTION BATOCERA
roms/        les jeux, medias et scraps de toutes les Batocera, ranges par console.
             On peut recopier ce dossier tel quel dans share\\roms d'une Batocera.
variantes/   jeux qui portaient le meme nom qu'un autre, mais avec un contenu different,
             ranges par machine. A trier a la main.
doublons/    jeux en double mis de cote avec l'outil. Il peut les remettre en place.
journaux/    ce que chaque Batocera a envoye, et les fichiers non copies.
L'outil n'efface et ne remplace jamais un jeu ou un media deja present ici.
'''


def travailler(mode, sens):
    os.makedirs(DIR, exist_ok=True); t = None; garde = open(DIR + '/.travail', 'w')
    try: fcntl.flock(garde, fcntl.LOCK_EX | fcntl.LOCK_NB)   # un seul travail a la fois
    except OSError: return
    dire({**lire(ETAT, {}), 'mode': mode, 'sens': sens, 'etat': mode, 'pid': os.getpid(), 'phase': 'Préparation'})
    try: os.nice(10)
    except OSError: pass
    if os.path.exists(STOP): os.remove(STOP)
    def fin(etat, m):
        e = t.e if t else {'mode': mode, 'sens': sens, 'pid': os.getpid(), 'erreurs': 0}; e.update(etat=etat, message=m, vu=time.time())
        if t:
            e['liste'] = t.erreurs[:200]
            try: t.garder_connus()
            except OSError: pass
            if mode == 'copie' and sens == 'sauver' or mode in ('ranger', 'remettre'):
                try:
                    if lire(t.verrou, {}).get('machine') == t.c['machine']: os.remove(t.verrou)   # jamais le verrou d'une autre Batocera
                except OSError: pass
        dire(e); dmd(config(), 'Erreur' if etat == 'erreur' else 'Arrete', 100 * e.get('fait', 0) // max(1, e.get('total', 1)), 'erreur' if etat == 'erreur' else 'fini')
    try: t = Travail(mode, sens); {'analyse': t.analyser, 'copie': t.copier, 'doublons': t.chercher, 'ranger': t.ranger, 'remettre': t.remettre}[mode]()
    except Arret: fin('arrete', 'Arrêté. Rien n\'est perdu.' if sens == 'doublons' else 'Arrêté. Ce qui est déjà copié est gardé, et la prochaine fois l\'outil reprendra où il en était.')
    except Souci as e: fin('erreur', str(e))
    except Exception as e:
        import traceback; traceback.print_exc(); fin('erreur', 'Arrêt imprévu : %r' % e)
    if os.path.exists(STOP): os.remove(STOP)
    if mode in ('copie', 'ranger', 'remettre'): demonter()


# ---------- interface ----------
FOND, CARTE, CARTE2, BLANC, GRIS = (18, 14, 34), (36, 28, 62), (62, 40, 104), (244, 240, 255), (158, 148, 190)
ROSE, CYAN, JAUNE, VERT, ROUGE = (255, 92, 172), (72, 220, 232), (255, 206, 92), (96, 230, 150), (255, 104, 104)
TOUCHES = [['abcdefghij', 'klmnopqrst', 'uvwxyz0123', '456789.-_@'], ['ABCDEFGHIJ', 'KLMNOPQRST', 'UVWXYZ0123', '456789.-_@'], ['!"#$%&\'()*', '+,/:;<=>?[', '\\]^`{|}~€£', 'éèêàâçùûîô']]


class Toile:
    def __init__(self, pg, surf):
        self.pg, self.s = pg, surf; self.w, self.h = surf.get_size()
        self.u = min(self.w / 1280, self.h / 720); self.f = {}; self.memo = {}; self.inverse = False
        self.m = int(56 * self.u)

    def px(self, n): return max(1, int(n * self.u))

    def police(self, t):
        t = max(12, int(t * self.u))
        if t not in self.f: self.f[t] = self.pg.font.Font(None, int(t * 1.35))
        return self.f[t]

    def txt(self, s, x, y, t=22, c=BLANC, droite=False, large=None, centre=False):
        k = (s, t, c, large); i = self.memo.get(k)
        if i is None:
            f = self.police(t); s = str(s)
            if large and f.size(s)[0] > large:
                while s and f.size(s + '…')[0] > large: s = s[:-1]
                s += '…'
            i = f.render(s, True, c)
            if len(self.memo) > 500: self.memo.clear()
            self.memo[k] = i
        r = i.get_rect()
        if droite: r.right = x
        elif centre: r.centerx = x
        else: r.x = x
        r.y = y; self.s.blit(i, r); return r

    def para(self, s, x, y, t, c, large):
        f = self.police(t)
        for bloc in s.split('\n'):
            l = ''
            for m in bloc.split(' '):
                if l and f.size(l + ' ' + m)[0] > large: self.txt(l, x, y, t, c); y += int(f.get_linesize() * 1.1); l = m
                else: l = (l + ' ' + m).strip()
            self.txt(l, x, y, t, c); y += int(f.get_linesize() * 1.1)
        return y

    def boite(self, x, y, w, h, c, bord=None):
        self.pg.draw.rect(self.s, c, (x, y, w, h), border_radius=self.px(10))
        if bord: self.pg.draw.rect(self.s, bord, (x, y, w, h), self.px(3), border_radius=self.px(10))

    def barre(self, x, y, w, h, v, c):
        self.pg.draw.rect(self.s, FOND, (x, y, w, h), border_radius=h // 2)
        if v > 0: self.pg.draw.rect(self.s, c, (x, y, max(h, int(w * min(1, v))), h), border_radius=h // 2)

    def badge(self, s, droite, y, c):
        w = self.police(18).size(s)[0] + self.px(28); h = self.px(34)
        self.pg.draw.rect(self.s, c, (droite - w, y, w, h), border_radius=h // 2)
        i = self.police(18).render(s, True, FOND); self.s.blit(i, i.get_rect(center=(droite - w // 2, y + h // 2)))
        return w

    def cadre(self, titre, aide=''):
        self.s.fill(FOND); self.txt(titre, self.m, self.px(32), 36)
        self.pg.draw.rect(self.s, ROSE, (self.m, self.px(84), self.px(72), self.px(4)))
        if aide:
            for a, b in (('du bas', 'de droite'), ('Bottom', 'Right')):
                if self.inverse: aide = aide.replace(a, '~').replace(b, a).replace('~', b)   # boutons inverses dans Batocera
            self.txt(aide, self.m, self.h - self.px(44), 18, GRIS, large=self.w - 2 * self.m)


class Manettes:
    """manettes et clavier -> 'haut', 'bas', 'gauche', 'droite', 'ok', 'retour', 'start', 'plus'.
    Les boutons viennent des reglages de manette de Batocera ; une direction gardee appuyee se repete."""
    FICHIERS = ('/userdata/system/configs/emulationstation/es_input.cfg', '/usr/share/emulationstation/es_input.cfg')
    NOMS = {'up': 'haut', 'down': 'bas', 'left': 'gauche', 'right': 'droite', 'start': 'start', 'x': 'plus', 'y': 'plus'}

    def __init__(s, pg):
        s.pg = pg; s.j = {}; s.axe = {}; s.tenu = None; s.quand = 0; s.vu = {}; s.inverse = False
        try:
            with open('/userdata/system/configs/emulationstation/es_settings.cfg', encoding='utf-8', errors='replace') as f: s.inverse = bool(re.search(r'name="InvertButtons"\s+value="true"', f.read()))
        except OSError: pass
        s.touches = {pg.K_UP: 'haut', pg.K_DOWN: 'bas', pg.K_LEFT: 'gauche', pg.K_RIGHT: 'droite', pg.K_RETURN: 'ok', pg.K_KP_ENTER: 'ok', pg.K_SPACE: 'ok', pg.K_ESCAPE: 'retour', pg.K_BACKSPACE: 'retour', pg.K_F5: 'start', pg.K_TAB: 'plus'}

    def boutons(s, guid, nom):
        """numero de bouton -> action, d'apres Batocera ; a defaut les deux premiers boutons"""
        ok, non = ('a', 'b') if s.inverse else ('b', 'a'); N = {**s.NOMS, ok: 'ok', non: 'retour'}; net = lambda g: g[:4] + '0000' + g[8:]   # SDL ajoute parfois une somme de controle au milieu
        for f in s.FICHIERS:
            try: L = ET.parse(f).getroot().findall('inputConfig')
            except (OSError, ET.ParseError): continue
            L = [c for c in L if net(c.get('deviceGUID') or '') == net(guid)]; c = next((c for c in L if c.get('deviceName') == nom), L[0] if L else None)
            if c is None: continue
            B = {int(i.get('id')): N[i.get('name')] for i in c.findall('input') if i.get('type') == 'button' and i.get('name') in N and (i.get('id') or '').isdigit()}
            if 'ok' in B.values(): return B
        return {1: 'ok', 0: 'retour', 2: 'plus', 3: 'plus'} if s.inverse else {0: 'ok', 1: 'retour', 2: 'plus', 3: 'plus'}

    def lire(s, e):
        """action demandee par cet evenement, ou None"""
        pg = s.pg; a = None; d = 'j'
        if e.type == pg.JOYDEVICEADDED:
            j = pg.joystick.Joystick(e.device_index); s.j[j.get_instance_id()] = (j, s.boutons(j.get_guid(), j.get_name()))
        elif e.type == pg.JOYDEVICEREMOVED: s.j.pop(e.instance_id, None); s.tenu = None
        elif e.type in (pg.KEYDOWN, pg.KEYUP):
            a = s.touches.get(e.key); d = 'k'
            if e.type == pg.KEYUP: s.lacher(a); return None
        elif e.type in (pg.JOYBUTTONDOWN, pg.JOYBUTTONUP):
            a = s.j.get(getattr(e, 'instance_id', None), (0, {0: 'ok', 1: 'retour', 2: 'plus', 3: 'plus'}))[1].get(e.button)
            if e.type == pg.JOYBUTTONUP: s.lacher(a); return None
        elif e.type == pg.JOYHATMOTION:
            x, y = e.value; a = 'haut' if y > 0 else 'bas' if y < 0 else 'droite' if x > 0 else 'gauche' if x < 0 else None
            if not a: s.tenu = None
        elif e.type == pg.JOYAXISMOTION and e.axis in (0, 1):
            k = (getattr(e, 'instance_id', 0), e.axis); v = -1 if e.value < -0.6 else 1 if e.value > 0.6 else 0 if abs(e.value) < 0.3 else s.axe.get(k, 0)
            if v == s.axe.get(k, 0): return None
            s.axe[k] = v; a = (('gauche', 'droite'), ('haut', 'bas'))[e.axis][v > 0] if v else None
            if not a: s.tenu = None
        if not a: return None
        t = time.time(); v = s.vu.get(a, ('', 0)); s.vu[a] = (d, t)
        if v[0] != d and t - v[1] < .14: return None   # meme appui vu deux fois : manette et clavier simule
        if a in ('haut', 'bas', 'gauche', 'droite'): s.tenu = a; s.quand = t + .42
        return a

    def lacher(s, a):
        if a == s.tenu: s.tenu = None

    def repeter(s):
        """direction gardee appuyee, ou None"""
        if not s.tenu or time.time() < s.quand: return None
        s.quand = time.time() + .075; return s.tenu



SORTES = ('contenu identique', 'même jeu, versions différentes', 'noms proches, à vérifier')


class App:
    def __init__(self):
        os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = '1'
        import pygame as pg
        self.pg = pg; pg.display.init(); pg.font.init(); pg.joystick.init()
        t = E('T_SIZE'); self.ec = pg.display.set_mode(tuple(map(int, t.split('x'))) if t else (0, 0), 0 if t else pg.FULLSCREEN)
        pg.display.set_caption('Collection'); pg.mouse.set_visible(False)
        self.man = Manettes(pg); self.c = Toile(pg, self.ec); self.c.inverse = self.man.inverse; self.go = True; self.err = ''; self.sel = self.haut = 0; self.fil = None; self.clav = None; self.parts = None; self.non = set(); self.pl = pleines(ROMS); self.mdp = None
        self.cf = config(); self.e = {}; self.tetat = 0; self.vue = 'accueil'; self.lire_etat()
        if self.actif(): self.vue = 'travail'
        elif self.e.get('etat') == 'analyse_finie' and os.path.exists(PLAN) and (self.cf['type'] == 'usb' or monte()) and (self.e['sens'] != 'distante' or monte(MONTAGE2)): self.vue = 'analyse'   # finie pendant une partie
        elif self.e.get('etat') == 'doublons_finis' and os.path.exists(DOUBLES) and (self.cf['type'] == 'usb' or monte()): self.voir_doublons()
        elif self.e.get('etat') in ('fini', 'erreur', 'arrete') and lire(DIR + '/vu.json', None) != self.e.get('vu'): self.voir_resultat()
        elif self.e.get('etat') in ('analyse', 'copie'): self.err = 'La dernière opération a été interrompue. Relance : elle reprendra où elle en était.'

    # ----- etat du travail de fond
    def lire_etat(self):
        if time.time() - self.tetat > .4: self.tetat = time.time(); self.e = lire_etat(self.e)

    def voir_resultat(self): self.aller('resultat'); ecrire(DIR + '/vu.json', self.e.get('vu'))

    def actif(self):
        if self.e.get('etat') not in ('analyse', 'copie', 'doublons', 'ranger', 'remettre'): return False
        try:
            with open('/proc/%d/cmdline' % self.e['pid'], 'rb') as f: return b'python' in f.read()
        except (OSError, KeyError): return False

    def demarrer(self, mode, sens):
        self.e = {'etat': mode, 'pid': 0, 'phase': 'Préparation', 'mode': mode, 'sens': sens, 'fait': 0, 'total': 0}; os.makedirs(DIR, exist_ok=True); dire(self.e)
        with open(DIR + '/moteur.log', 'a' if os.path.exists(DIR + '/moteur.log') and os.path.getsize(DIR + '/moteur.log') < MO else 'w') as f:
            p = subprocess.Popen([sys.executable, os.path.abspath(__file__), mode, sens, 'fond'], stdout=f, stderr=f, stdin=subprocess.DEVNULL, start_new_session=True)
        self.lance = p; self.e['pid'] = p.pid; self.tlance = time.time(); self.aller('travail')

    # ----- lancement
    def preparer(self, sens):
        c = self.cf; self.sens = sens
        if not c['usb' if c['type'] == 'usb' else 'partage']: self.err = 'Choisis d\'abord le disque de la collection.'; return
        if c['type'] == 'usb' or monte(): self.pret(); return
        m = self.connu()
        if m is not None: self.ouvrir(m)
        else: self.taper('Mot de passe de « %s » sur %s' % (c['utilisateur'], c['hote']), '', self.ouvrir, True)

    def pret(self):
        """collection ouverte : on analyse, ou on choisit l'autre Batocera"""
        if self.sens == 'doublons': self.demarrer('doublons', 'doublons')
        elif self.sens != 'distante': self.demarrer('analyse', self.sens)
        else: self.chercher_lecteurs('autres')

    def viser(self, d):
        """autre Batocera choisie : acces libre d'abord, sinon utilisateur et mot de passe au clavier virtuel"""
        if d['ip'] == self.cf['hote'] and self.cf['type'] == 'reseau': self.err = 'C\'est le lecteur de la collection. Choisis une Batocera.'; return
        self.cf.update(cible=d['ip'], cible_nom=d['nom'], cible_utilisateur=''); self.noter()
        def ouvre(m):
            def f(): ouvrir_autre(self.cf, m); return lambda: self.demarrer('analyse', 'distante')
            return f
        def libre():
            try: return ouvre('')()
            except Souci as e:
                if 'refusé' not in str(e): raise
                return demande
        def demande(): self.vue = 'autres'; self.taper('Utilisateur de %s' % d['nom'], 'root', lambda u: mdp(u.strip() or 'root'), vue='autres')
        def mdp(u): self.cf['cible_utilisateur'] = u; self.taper('Mot de passe de « %s » sur %s' % (u, d['nom']), '', lambda m: self.attendre('Connexion à %s…' % d['nom'], ouvre(m), 'autres'), True, 'autres')
        self.attendre('Connexion à %s…' % d['nom'], libre, 'autres')

    def connu(self): return '' if not self.cf['utilisateur'] else self.mdp or mot_de_passe(self.cf)

    def ouvrir(self, m):
        if not m and self.cf['utilisateur']: self.err = 'Aucun mot de passe tapé.'; self.vue = 'accueil'; return
        def f():
            connecter(self.cf, m); self.mdp = m
            if self.cf['retenir']: retenir(self.cf, m)
            return self.pret
        def rate(e): self.mdp = None; os.path.exists(ACCES) and 'refusé' in e and os.remove(ACCES)
        self.attendre('Connexion à %s…' % self.cf['hote'], f, 'accueil', rate)

    def attendre(self, titre, f, vue, rate=None):
        """travail court dans un fil : l'ecran reste vivant"""
        self.titre = titre; self.vue = 'attente'; self.suite = None; self.err = ''
        def g():
            try: self.suite = f() or (lambda: self.aller(vue))
            except Exception as e:
                m = str(e) if isinstance(e, Souci) else 'Problème : %r' % e; rate and rate(m)
                def h(): self.aller(vue); self.err = m
                self.suite = h
        self.fil = threading.Thread(target=g, daemon=True); self.fil.start()

    def taper(self, titre, v, fin, secret=False, vue=None): self.clav = {'titre': titre, 'v': v, 'fin': fin, 'secret': secret, 'x': 0, 'y': 0, 'p': 0, 'vue': vue or self.vue}; self.vue = 'clavier'; self.err = ''

    # ----- listes d'actions : (titre, detail, valeur, action)
    def desc_dest(self):
        c = self.cf
        if c['type'] == 'usb': return 'Disque USB « %s »  ›  %s' % (os.path.basename(c['usb']), c['dossier']) if c['usb'] else 'À choisir'
        return '%s  ›  %s  ›  %s' % (c['hote'], c['partage'], c['dossier']) if c['partage'] else 'À choisir'

    def actions(self):
        c = self.cf; ret = ('Retour', '', '', self.retour); oui = lambda k: 'Oui' if c[k] else 'Non'
        if self.vue == 'accueil':
            P = self.pl; n = len(P); quoi = ', '.join(x for k, x in (('roms', 'roms'), ('medias', 'médias'), ('scraps', 'scraps')) if c[k]) or 'rien'
            return [('Sauvegarder vers la collection', 'Ajoute à la collection ce que cette Batocera a en plus.', '', lambda: self.preparer('sauver')),
                    ('Récupérer depuis la collection', 'Ajoute à cette Batocera ce qui lui manque.', '', lambda: self.preparer('recuperer')),
                    ('Remplir une autre Batocera du réseau', 'Lui envoie depuis la collection ce qui lui manque, après calcul de la place.', c['cible_nom'], lambda: self.preparer('distante')),
                    ('Chercher les doublons', 'Trouve dans la collection les jeux présents plusieurs fois.', '', lambda: self.preparer('doublons')),
                    ('Disque de la collection', 'Disque USB, ou lecteur réseau : box, NAS, PC', '', lambda: self.aller('dest')),
                    ('Contenu et réglages', 'Ce qui est copié : ' + quoi, '', lambda: self.aller('contenu')),
                    ('Consoles', 'Celles à inclure', 'Toutes (%d)' % n if not c['sans'] else '%d sur %d' % (sum(x not in c['sans'] for x in P), n), lambda: self.aller('consoles')), ('Quitter', '', '', self.quitter)]
        if self.vue == 'dest':
            A = [('Disque USB : ' + d['nom'], ('%s  ·  %s libres sur %s' % (d['fs'], go(d['libre']), go(d['total']))) + ('' if d['ecriture'] else '  ·  LECTURE SEULE') + ('  ·  fichiers de plus de 4 Go impossibles' if d['fs'] in ('vfat', 'msdos') else ''), 'Choisi' if c['type'] == 'usb' and c['usb'] == d['chemin'] else '', lambda d=d: self.prendre_usb(d)) for d in self.usb]
            return A + [('Chercher les lecteurs du réseau', 'Box, NAS ou PC : liste ceux qui sont allumés', '', self.chercher_lecteurs)] + ([('Lecteur réseau : ' + c['partage'], c['hote'] + '  ·  réglages de la connexion', 'Choisi' if c['type'] == 'reseau' else '', lambda: self.aller('reseau'))] if c['partage'] else []) + [
                        ('Dossier de la collection', 'Le même sur toutes tes Batocera', c['dossier'], lambda: self.taper('Dossier de la collection', c['dossier'], lambda v: self.mettre('dossier', v.strip('/ ') or 'Collection Batocera', 'dest'))), ('Chercher les disques à nouveau', '', '', lambda: self.aller('dest')), ret]
        if self.vue == 'lecteurs': return [(d['nom'], d['ip'] + ('  ·  ta box Internet' if d['box'] else ''), 'Choisi' if c['type'] == 'reseau' and c['partage'] and c['hote'] == d['ip'] else '', lambda d=d: self.identifier(d['ip'])) for d in self.lect] + [
            ('Taper l\'adresse moi-même', '', '', lambda: self.taper('Adresse du lecteur', c['hote'], lambda v: self.identifier(v.strip()))), ('Chercher à nouveau', '', '', self.chercher_lecteurs), ret]
        if self.vue == 'autres': return [(d['nom'], d['ip'], 'Batocera' if 'BATOCERA' in d['nom'].upper() else '', lambda d=d: self.viser(d)) for d in sorted(self.lect, key=lambda d: 'BATOCERA' not in d['nom'].upper())] + [
            ('Taper l\'adresse moi-même', '', '', lambda: self.taper('Adresse de l\'autre Batocera', c['cible'], lambda v: v.strip() and self.viser({'ip': v.strip(), 'nom': v.strip()}), vue='autres')), ('Chercher à nouveau', '', '', lambda: self.chercher_lecteurs('autres')), ret]
        if self.vue == 'reseau':
            f = lambda k, t: (lambda: self.taper(t, c[k], lambda v: self.mettre(k, v.strip(), 'reseau')))
            return [('Adresse', 'Celle de ta box, de ton NAS ou de ton PC', c['hote'] or 'À remplir', f('hote', 'Adresse du lecteur réseau')), ('Utilisateur', 'Le compte du partage de fichiers Windows (SMB)', c['utilisateur'] or 'Sans compte', f('utilisateur', 'Nom d\'utilisateur')),
                    ('Partage', 'Nom du disque partagé', c['partage'] or 'À choisir', self.voir_partages), ('Retenir le mot de passe', 'Oui : il est écrit en clair sur cette Batocera. Non : redemandé à chaque fois.', oui('retenir'), self.basc_retenir), ret]
        if self.vue == 'partages': return [(p, '', '', lambda p=p: self.fini(p)) for p in self.parts] + [('Taper le nom moi-même', '', '', lambda: self.taper('Nom du partage', c['partage'], lambda v: self.fini(v.strip()), vue='reseau')), ret]
        if self.vue == 'contenu':
            b = lambda k: (lambda: self.mettre(k, not c[k]))
            return [('Roms', 'Les jeux eux-mêmes', oui('roms'), b('roms')), ('Médias', 'Images, vidéos, logos, notices', oui('medias'), b('medias')), ('Scraps', 'Fiches des jeux : nom, description, note, genre… Elles sont fusionnées.', oui('scraps'), b('scraps')),
                    ('Me rappeler de sauvegarder', 'Un message au démarrage de Batocera si la dernière sauvegarde a plus de %d jours' % JOURS, oui('rappel'), self.rappel),
                    ('Vérification', 'Complète : chaque fichier est relu en entier, deux fois plus long.', 'Complète' if c['verif'] == 'complete' else 'Rapide', lambda: self.mettre('verif', 'rapide' if c['verif'] == 'complete' else 'complete')),
                    *([('Progression sur l\'écran DMD', 'En continu, par moments (10 secondes sur 40), ou jamais', {'continu': 'En continu', 'alterne': 'Par moments'}.get(c['dmd'], 'Non'), lambda: self.mettre('dmd', {'continu': 'alterne', 'alterne': 'non'}.get(c['dmd'], 'continu')))] if os.path.isdir(PANNEAU) else []),
                    ('Nom de cette Batocera', 'Un nom différent sur chaque machine', c['machine'], lambda: self.taper('Nom de cette Batocera', c['machine'], lambda v: self.mettre('machine', propre(v), 'contenu'))), ret]
        if self.vue == 'consoles':
            L = self.lcons; tout = not c['sans']
            return [('Tout décocher' if tout else 'Tout cocher', '', '', lambda: self.mettre('sans', list(L) if tout else []))] + [(x, '', 'Oui' if x not in c['sans'] else 'Non', lambda x=x: self.mettre('sans', [y for y in c['sans'] if y != x] if x in c['sans'] else c['sans'] + [x])) for x in L] + [ret]
        if self.vue == 'doublons':
            n, o = self.choisis(); A = []
            if n: A.append(('Mettre de côté la sélection', 'Dans le dossier « doublons » de la collection. Rien n\'est effacé.', '%d jeu%s, %s' % (n, 'x' * (n > 1), go(o)), lambda: self.aller('sur')))
            for i, g in enumerate(self.D):
                q = sum(x['c'] for x in g['f']); A.append((g['titre'], '%s  ·  %s  ·  %d fichiers' % (g['sy'], SORTES[g['type']], len(g['f'])), '%d à ranger' % q if q else '', lambda i=i: self.ouvrir_groupe(i)))
            if self.e.get('ranges'): A.append(('Remettre en place les doublons déjà rangés', '', '%d fichiers' % self.e['ranges'], lambda: self.demarrer('remettre', 'doublons')))
            return A + [ret]
        if self.vue == 'groupe':
            g = self.D[self.ig]; return [(x['n'], go(x['t']) + ('  ·  contenu identique à un autre' if x['m'] and sum(y['m'] == x['m'] for y in g['f']) > 1 else ''), 'De côté' if x['c'] else 'Garder', lambda x=x: self.basc_double(x)) for x in g['f']] + [ret]
        if self.vue == 'sur': return [('Non, revenir', '', '', self.retour), ('Oui, mettre de côté', '', '', self.ranger)]
        if self.vue == 'travail' and self.e.get('sens') == 'doublons': return [('Retour à Batocera', 'Le travail continue. Rouvre l\'outil pour voir où ça en est.', '', self.quitter), ('Arrêter', '', '', self.stopper)]
        if self.vue == 'travail': return [('Retour à Batocera pendant ' + ('l\'analyse' if self.e.get('etat') == 'analyse' else 'la sauvegarde' if self.e.get('sens') == 'sauver' else 'la copie'), 'Tu peux jouer, le travail continue. Rouvre l\'outil pour voir où ça en est.', '', self.quitter), ('Arrêter', 'Ce qui est déjà copié est gardé.', '', self.stopper)]
        if self.vue == 'analyse':
            n, o, p = self.somme(); A = []
            if (n or any(x not in self.non for x in self.e.get('scraps', []))) and p + MARGE <= self.e['libre']: A = [('Lancer la copie', '', go(o), self.copier)]
            if self.e.get('par'): A.append(('Choisir les consoles', 'Avec la place que prend chacune', '%d sur %d' % (sum(k not in self.non for k, v in self.e['par']), len(self.e['par'])), lambda: self.aller('detail')))
            if self.e.get('liste'): A.append(('Fichiers illisibles', '', str(len(self.e['liste'])), lambda: self.aller('erreurs')))
            return A + [ret]
        if self.vue == 'resultat': return ([('Fichiers laissés en place' if self.e.get('sens') == 'doublons' else 'Fichiers non copiés', '', str(self.e.get('erreurs', 0)), lambda: self.aller('erreurs'))] if self.e.get('liste') else []) + [('Continuer', '', '', self.retour)]
        if self.vue == 'erreurs': return [(x, '', '', self.retour) for x in self.e.get('liste', [])] or [ret]
        if self.vue == 'detail':
            P = self.e['par']; tous = {k for k, v in P}
            return [('Tout décocher' if not self.non else 'Tout cocher', '', '', lambda: setattr(self, 'non', set() if self.non else set(tous)))] + [(k, '', '%s   %s' % (go(v[2]), 'Oui' if k not in self.non else 'Non'), lambda k=k: setattr(self, 'non', self.non ^ {k})) for k, v in P] + [ret]
        return []

    # ----- doublons
    def voir_doublons(self): self.D = lire(DOUBLES, {}).get('groupes', []); self.aller('doublons')
    def choisis(self): L = [x for g in self.D for x in g['f'] if x['c']]; return len(L), sum(x['t'] for x in L)
    def ouvrir_groupe(self, i): self.ig = i; self.aller('groupe')

    def basc_double(self, x):
        if not x['c'] and sum(not y['c'] for y in self.D[self.ig]['f']) < 2: self.err = 'Il faut garder au moins un exemplaire.'; return
        x['c'] = not x['c']; self.err = ''

    def ranger(self): d = lire(DOUBLES, {}); d['groupes'] = self.D; ecrire(DOUBLES, d); self.demarrer('ranger', 'doublons')

    def somme(self):
        """fichiers, octets et place reelle des consoles gardees"""
        V = [v for k, v in self.e.get('par', []) if k not in self.non]; return tuple(sum(v[i] for v in V) for i in range(3))

    def copier(self): ecrire(DIR + '/ecartees.json', sorted(self.non)); self.demarrer('copie', self.e['sens'])
    def noter(self): ecrire(CONF, self.cf)
    def rappel(self):
        self.mettre('rappel', not self.cf['rappel'])
        if age_sauvegarde() is not None or not self.cf['rappel']: threading.Thread(target=poser_rappel, args=(self.cf['rappel'],), daemon=True).start()

    def mettre(self, k, v, vue=None):
        self.cf[k] = v
        if k in ('hote', 'utilisateur', 'partage'): self.cf['type'] = 'reseau'; self.mdp = None if k != 'partage' else self.mdp; demonter(MONTAGE)
        self.noter()
        if vue: self.aller(vue)

    def basc_retenir(self):
        self.mettre('retenir', not self.cf['retenir'])
        if not self.cf['retenir'] and os.path.exists(ACCES): os.remove(ACCES)
        elif self.cf['retenir'] and self.mdp: retenir(self.cf, self.mdp)

    def prendre_usb(self, d):
        if not d['ecriture']: self.err = 'Ce disque est en lecture seule : Batocera ne peut pas y écrire.'; return
        self.cf.update(type='usb', usb=d['chemin']); self.noter(); self.aller('accueil')

    def fini(self, p):
        if p: self.mettre('partage', p, 'accueil'); self.err = 'Lecteur prêt : %s.' % p

    def chercher_lecteurs(self, vue='lecteurs'):
        def f():
            self.lect = decouvrir()
            def h(): self.aller(vue); self.err = '' if self.lect else 'Aucun appareil trouvé. Vérifie qu\'il est allumé, sur le même réseau, et que son partage de fichiers est activé.'
            return h
        self.lect = []; self.attendre('Recherche des appareils sur le réseau…', f, 'dest' if vue == 'lecteurs' else 'accueil')

    def identifier(self, ip):
        """lecteur choisi : utilisateur, puis mot de passe au clavier virtuel, puis liste des partages"""
        if not ip: return
        self.cf['hote'], u = ip, self.cf['utilisateur']; self.mdp = None; demonter(MONTAGE); self.vue = 'lecteurs'
        def suite(v): self.cf['utilisateur'] = v.strip(); self.mdp = None; self.voir_partages('lecteurs')
        self.taper('Utilisateur pour %s  (vide si aucun compte)' % ip, u, suite, vue='lecteurs')

    def voir_partages(self, d='reseau'):
        c = self.cf
        def chercher(m):
            def f(): self.parts = partages(c, m); self.mdp = m; self.cf['retenir'] and retenir(c, m); return lambda: self.aller('partages')
            def rate(e): self.mdp = None
            self.attendre('Connexion et recherche des partages…', f, d, rate)
        m = self.connu(); chercher(m) if m is not None else self.taper('Mot de passe de « %s » sur %s' % (c['utilisateur'], c['hote']), '', chercher, True, d)

    def stopper(self): ecrire(STOP, 'x'); self.err = 'Arrêt en cours…'
    def quitter(self): self.go = False
    def aller(self, v):
        avant = self.vue
        self.vue, self.sel, self.haut, self.err = v, 0, 0, ''
        if v == 'dest': self.usb = disques()
        if v == 'analyse' and avant == 'travail': self.non = set()
        if v == 'consoles': self.lcons = sorted(set(self.pl) | set(self.cf['sans']), key=str.lower)

    def retour(self):
        if self.vue == 'groupe': i = self.ig; self.aller('doublons'); self.sel = next(k for k, a in enumerate(self.actions()) if a[3].__defaults__ == (i,)); return
        if self.vue in ('analyse', 'doublons'): self.e = {}; dire({})   # analyse vue et refusee
        p = {'reseau': ('dest', len(getattr(self, 'usb', []))), 'partages': ('dest', 0), 'lecteurs': ('dest', 0), 'dest': ('accueil', 4), 'autres': ('accueil', 2), 'contenu': ('accueil', 5), 'consoles': ('accueil', 6), 'doublons': ('accueil', 3), 'sur': ('doublons', 0), 'detail': ('analyse', 0), 'erreurs': ('analyse' if self.e.get('etat') == 'analyse_finie' else 'resultat', 0)}.get(self.vue, ('accueil', 0))
        self.aller(p[0]); self.sel = p[1]

    # ----- entrees
    def action(self, a):
        if self.vue == 'attente': return
        if self.vue == 'clavier': return self.act_clavier(a)
        A = self.actions(); self.sel = min(self.sel, len(A) - 1)
        if a in ('haut', 'bas'): self.sel = (self.sel + (1 if a == 'bas' else -1)) % len(A); self.err = '' if self.vue != 'travail' else self.err
        elif a in ('gauche', 'droite'):
            if self.vue in ('consoles', 'doublons'): self.sel = max(0, min(len(A) - 1, self.sel + (8 if a == 'droite' else -8)))
            elif self.vue == 'detail': self.sel = max(0, min(len(A) - 1, self.sel + (8 if a == 'droite' else -8)))
            elif A[self.sel][2] in ('Oui', 'Non', 'Rapide', 'Complète', 'En continu', 'Par moments', 'Garder', 'De côté'): A[self.sel][3]()
        elif a == 'ok': A[self.sel][3]()
        elif a == 'retour':
            if self.vue in ('accueil', 'travail'): self.quitter()
            else: self.retour()

    def bas(self): return ['Maj', 'Signes', 'Espace', 'Effacer'] + (['Voir'] if self.clav['secret'] else []) + ['Annuler', 'Valider']

    def act_clavier(self, a):
        k = self.clav; n = 4; B = self.bas(); q = len(B)
        if a in ('haut', 'bas'):
            y = (k['y'] + (1 if a == 'bas' else -1)) % (n + 1)
            if y == n: k['x'] = k['x'] * q // 10
            elif k['y'] == n: k['x'] = min(9, (2 * k['x'] + 1) * 10 // (2 * q))
            k['y'] = y
        elif a in ('gauche', 'droite'): k['x'] = (k['x'] + (1 if a == 'droite' else -1)) % (q if k['y'] == n else 10)
        elif a == 'start': self.valider()
        elif a == 'retour':
            if k['v']: k['v'] = k['v'][:-1]
            else: self.aller(k['vue'])
        elif a == 'ok':
            if k['y'] < n: k['v'] += TOUCHES[k['p']][k['y']][k['x']]; return
            b = B[k['x']]
            if b == 'Maj': k['p'] = 0 if k['p'] == 1 else 1
            elif b == 'Signes': k['p'] = 0 if k['p'] == 2 else 2
            elif b == 'Espace': k['v'] += ' '
            elif b == 'Effacer': k['v'] = k['v'][:-1]
            elif b == 'Voir': k['voir'] = not k.get('voir')
            elif b == 'Annuler': self.aller(k['vue'])
            else: self.valider()

    def valider(self): k = self.clav; self.clav = None; self.vue = k['vue']; k['fin'](k['v'])

    def evenement(self, e):
        pg = self.pg
        if e.type == pg.QUIT: self.go = False
        if self.vue == 'clavier' and e.type == pg.KEYDOWN:   # un vrai clavier branche ecrit directement
            if e.key in (pg.K_RETURN, pg.K_KP_ENTER): return self.valider()
            if e.key == pg.K_ESCAPE: return self.aller(self.clav['vue'])
            if e.key != pg.K_BACKSPACE and e.unicode and e.unicode.isprintable(): self.clav['v'] += e.unicode; return
        a = self.man.lire(e)
        if a: self.action(a)

    # ----- dessin
    def carte(self, y, titre, detail, k):
        c = self.c; x, L = c.m, c.w - 2 * c.m; c.boite(x, y, L, c.px(104), CARTE); self.pg.draw.rect(self.ec, k, (x, y + c.px(12), c.px(6), c.px(80)))
        c.txt(titre, x + c.px(30), y + c.px(16), 26, large=L - c.px(60)); c.txt(detail, x + c.px(30), y + c.px(60), 20, GRIS if k != ROUGE else k, large=L - c.px(60)); return y + c.px(120)

    def chiffres(self, y, L4):
        c = self.c; x, L = c.m, c.w - 2 * c.m; w = (L - c.px(16) * (len(L4) - 1)) // len(L4)
        for i, (v, t, k) in enumerate(L4):
            X = x + i * (w + c.px(16)); c.boite(X, y, w, c.px(112), CARTE); c.txt(v, X + c.px(20), y + c.px(16), 34, k, large=w - c.px(30)); c.txt(t, X + c.px(20), y + c.px(70), 18, GRIS, large=w - c.px(30))
        return y + c.px(130)

    def place(self, y):
        """jauge : occupe apres copie sur la destination"""
        c = self.c; x, L = c.m, c.w - 2 * c.m; p = self.somme()[2]; l = self.e['libre']; ok = p + MARGE <= l; ou = self.cf['cible_nom'] if self.e['sens'] == 'distante' else 'la destination' if self.e['sens'] == 'sauver' else 'cette Batocera'
        c.txt('Espace nécessaire : %s' % go(p), x, y, 23, BLANC if ok else ROUGE); c.txt('Libre sur %s : %s' % (ou, go(l)) + ('   ·   restera %s' % go(l - p) if ok else ''), x + L, y, 21, GRIS, droite=True, large=L * 3 // 5)
        c.boite(x, y + c.px(40), L, c.px(18), CARTE); c.barre(x, y + c.px(40), L, c.px(18), p / max(1, l), CYAN if ok else ROUGE); return y + c.px(76)

    def dessiner(self):
        c = self.c; x, L = c.m, c.w - 2 * c.m; e = self.e; aide = 'Croix : choisir     Bouton du bas ou Entrée : valider     Bouton de droite ou Échap : retour'
        if self.vue == 'clavier': return self.des_clavier()
        if self.vue == 'attente':
            c.cadre('Un instant'); c.txt(self.titre, x, c.px(140), 26); c.barre(x, c.px(200), L, c.px(14), .15 + .7 * abs(time.time() % 2 - 1), CYAN); return
        A = self.actions(); self.sel = min(self.sel, len(A) - 1); y = c.px(108); hh = None
        T = {'accueil': 'Collection de roms', 'dest': 'Où garder la collection ?', 'reseau': 'Connexion au lecteur réseau', 'lecteurs': 'Lecteurs trouvés sur le réseau', 'partages': 'Choisis le partage', 'contenu': 'Contenu et réglages', 'consoles': 'Consoles à inclure', 'erreurs': 'Fichiers non copiés', 'detail': 'Consoles à copier', 'autres': 'Quelle Batocera remplir ?', 'doublons': 'Doublons de la collection', 'groupe': 'Lesquels garder ?', 'sur': 'Mettre de côté ces doublons ?'}
        if self.vue in T: c.cadre(T[self.vue], aide if self.vue not in ('consoles', 'detail') else 'Haut / Bas : choisir     Gauche / Droite : page     Bouton du bas : cocher     Bouton de droite : retour')
        if self.vue == 'accueil':
            d = lire(DIR + '/dernier.json', None) if time.time() - getattr(self, 'td', 0) > 2 else self.dern; self.td = time.time() if d is not getattr(self, 'dern', 0) else self.td; self.dern = d
            t = ('Dernière %s : %s, %s copiés%s' % ('sauvegarde' if d['sens'] == 'sauver' else 'récupération', time.strftime('%d/%m à %H:%M', time.localtime(d['date'])), go(d['octets']), ', %d erreurs' % d['erreurs'] if d['erreurs'] else '')) if d else 'Aucune sauvegarde faite depuis cette Batocera.'
            a = age_sauvegarde()
            if a is not None and a >= JOURS and not self.err: self.err = 'Ta dernière sauvegarde a %d jours : pense à en refaire une.' % a
            y = self.carte(y, self.desc_dest(), '%s   ·   %s' % (self.cf['machine'], t), CYAN if self.desc_dest() != 'À choisir' else JAUNE)
        elif self.vue == 'doublons':
            I, S = (sum(g['type'] == 0 for g in self.D), len(self.D)); m = 'Aucun doublon trouvé.' if not S else 'Contenu identique : %d. À vérifier toi-même : %d.' % (I, S - I)
            if S: m += ' Seuls les fichiers identiques sont déjà choisis.'
            y = c.para(m, x, y, 21, GRIS, L) + c.px(10)
        elif self.vue == 'groupe': c.txt('%s  ·  %s' % (self.D[self.ig]['titre'], SORTES[self.D[self.ig]['type']]), x, y, 21, CYAN, large=L); y += c.px(42)
        elif self.vue == 'sur': n, o = self.choisis(); y = c.para('%d jeu%s (%s) vont dans le dossier « doublons » de la collection. Un exemplaire de chaque reste à sa place. Tu pourras tout remettre comme avant.' % (n, 'x' * (n > 1), go(o)), x, y, 23, BLANC, L) + c.px(16)
        elif self.vue in ('erreurs', 'consoles', 'partages'): hh = 50
        elif self.vue == 'detail': hh = 50; y = self.place(y)
        elif self.vue == 'travail':
            sv = e.get('sens') == 'sauver'; c.cadre(('Recherche des doublons' if e.get('mode') == 'doublons' else 'Rangement des doublons') if e.get('sens') == 'doublons' else ('Analyse' if e.get('etat') == 'analyse' else 'Sauvegarde vers la collection' if sv else 'Envoi vers ' + self.cf['cible_nom'] if e.get('sens') == 'distante' else 'Récupération depuis la collection') + ' en cours', aide)
            c.boite(x, y, L, c.px(252), CARTE); X, w = x + c.px(28), L - c.px(56); c.txt(e.get('phase', ''), X, y + c.px(20), 26, large=w - c.px(220)); c.txt(e.get('console', ''), X + w, y + c.px(24), 22, CYAN, droite=True)
            c.txt(e.get('fichier', ''), X, y + c.px(66), 18, GRIS, large=w)
            if e.get('etat') == 'copie' and e.get('total'):
                v = e['fait'] / e['total']; c.barre(X, y + c.px(106), w, c.px(24), v, CYAN); c.txt('%d %%' % (v * 100), X, y + c.px(146), 30); c.txt('%s sur %s' % (go(e['fait']), go(e['total'])), X + c.px(130), y + c.px(152), 22)
                c.txt('%s sur %s fichiers' % (nb(e['nfait']), nb(e['ntotal'])), X + w, y + c.px(152), 22, droite=True); r = e.get('reste')
                c.txt('%s/s' % go(e.get('vitesse', 0)), X, y + c.px(200), 20, GRIS); c.txt('Encore ' + duree(r) + ' environ' if r else 'Calcul du temps restant…', X + c.px(190), y + c.px(200), 20, GRIS)
                if e.get('erreurs'): c.txt('%d non copiés' % e['erreurs'], X + w, y + c.px(200), 20, JAUNE, droite=True)
            elif e.get('ntotal'): rg = e.get('mode') in ('ranger', 'remettre'); c.barre(X, y + c.px(106), w, c.px(24), e['nfait'] / e['ntotal'], CYAN); c.txt('%s %d sur %d' % ('Jeu' if rg else 'Console', min(e['nfait'] + 1, e['ntotal']), e['ntotal']), X, y + c.px(152), 22); c.txt('Rien n\'est effacé.' if rg else 'Rien n\'est modifié pendant la recherche.' if e.get('mode') == 'doublons' else 'Rien n\'est copié pendant l\'analyse.', X, y + c.px(200), 20, GRIS)
            y += c.px(270)
        elif self.vue == 'analyse':
            b = e['bilan']; c.cadre('Résultat de l\'analyse', aide); n, o, p = self.somme(); manque = p + MARGE - e['libre']
            y = self.chiffres(y, [(nb(n), 'fichiers à copier', VERT), (go(o), 'à copier', CYAN), (nb(b['identiques']), 'déjà présents', BLANC), (nb(b['variantes'] if e['sens'] == 'sauver' else b['autres']), 'même nom, autre contenu', JAUNE)])
            y = self.place(y)
            if manque > 0: m, k = 'Il manque %s. Passe par « Choisir les consoles » : la place se recalcule à chaque case.' % go(manque), ROUGE
            elif e['sens'] == 'sauver': m, k = 'Rien ne sera effacé ni remplacé. Les jeux de même nom mais différents iront dans « variantes / %s ».' % propre(self.cf['machine']), GRIS
            else: m, k = 'Seul ce qui manque sera ajouté. Les jeux et médias déjà en place ne bougent pas.', GRIS
            y = c.para(m, x, y, 21, k, L) + c.px(16)
        elif self.vue == 'resultat':
            ok = e.get('etat') == 'fini'; er = e.get('erreurs', 0); k = ROUGE if e.get('etat') == 'erreur' else JAUNE if not ok or er else VERT
            c.cadre({'fini': 'Terminé', 'erreur': 'Problème', 'arrete': 'Arrêté'}.get(e.get('etat'), 'Interrompu'), aide)
            if ok and e.get('sens') == 'doublons': m = e.get('message', '')
            elif ok:
                y = self.chiffres(y, [(nb(e.get('copies', 0)), 'fichiers copiés', VERT), (go(e.get('fait', 0)), 'en ' + duree(e.get('duree', 0)), CYAN), (nb(e.get('fiches', 0) + e.get('completees', 0)), 'fiches ajoutées ou complétées', BLANC), (nb(er), 'non copiés', JAUNE if er else BLANC)])
                m = 'La collection est à jour avec cette Batocera.' if e.get('sens') == 'sauver' else '%s est à jour. Sur cette Batocera : Paramètres des jeux › Mettre à jour les listes de jeux.' % self.cf['cible_nom'] if e.get('sens') == 'distante' else 'Cette Batocera est à jour. La liste des jeux se recharge.'
                if er: m = 'Tout le reste est copié. La liste des fichiers non copiés est ci-dessous.'
            else: m = e.get('message') or 'Le travail s\'est arrêté. Relance : il reprendra où il en était.'
            y = c.para(m, x, y + c.px(6), 23, BLANC if ok else k, L) + c.px(20)
        if self.err: c.txt(self.err, x, y, 21, JAUNE, large=L); y += c.px(42)
        self.liste(A, x, y, L, hh)

    def des_clavier(self):
        c = self.c; k = self.clav; x, L = c.m, c.w - 2 * c.m; c.cadre(k['titre'], 'Croix : choisir     Bouton du bas : taper     Bouton de droite : effacer     Un clavier branché marche aussi.')
        y = c.px(110); c.boite(x, y, L, c.px(76), CARTE, ROSE); s = '•' * len(k['v']) if k['secret'] and not k.get('voir') else k['v']; f = c.police(30)
        while s and f.size(s)[0] > L - c.px(70): s = s[1:]
        r = c.txt(s, x + c.px(24), y + c.px(18), 30)
        if time.time() % 1 < .6: self.pg.draw.rect(self.ec, CYAN, (r.right + c.px(4), y + c.px(16), c.px(3), c.px(44)))
        y += c.px(100); w = L // 10; h = c.px(72)
        for j, l in enumerate(TOUCHES[k['p']]):
            for i, t in enumerate(l): on = (k['x'], k['y']) == (i, j); c.boite(x + i * w, y + j * h, w - c.px(8), h - c.px(8), CARTE2 if on else CARTE, ROSE if on else None); c.txt(t, x + i * w + (w - c.px(8)) // 2, y + j * h + c.px(12), 28, centre=True)
        y += 4 * h; w = L // len(self.bas())
        for i, t in enumerate(self.bas()):
            on = (k['x'], k['y']) == (i, 4); a = (t == 'Maj' and k['p'] == 1) or (t == 'Signes' and k['p'] == 2) or (t == 'Voir' and k.get('voir')); c.boite(x + i * w, y, w - c.px(8), h - c.px(8), CARTE2 if on else CARTE, ROSE if on else None); c.txt(t, x + i * w + (w - c.px(8)) // 2, y + c.px(18), 22, CYAN if a else VERT if t == 'Valider' else BLANC, centre=True)

    def liste(self, A, x, y, L, hh=None):
        c = self.c; long = any(a[1] for a in A); hh = hh or (72 if long else 58); n = max(1, (c.h - c.px(60) - y) // c.px(hh))
        self.haut = max(0, min(max(self.haut, self.sel - n + 1), self.sel, max(0, len(A) - n))) if len(A) > n else 0; W = L - (c.px(18) if len(A) > n else 0)
        for i, (t, ex, v, _) in list(enumerate(A))[self.haut:self.haut + n]:
            s = i == self.sel; h = c.px(hh - 6); c.boite(x, y, W, h, CARTE2 if s else CARTE, ROSE if s else None); d = x + W - c.px(24); g = 0
            if v: g = c.txt(v, d, y + (h - c.police(21).get_linesize()) // 2, 21, GRIS if v == 'Non' else CYAN, droite=True, large=W // 2).width
            t = str(t).encode('utf-8', 'replace').decode(); lt = W - g - c.px(72)
            if ex: c.txt(t, x + c.px(24), y + c.px(7), 22, large=lt); c.txt(ex, x + c.px(24), y + c.px(39), 17, GRIS, large=lt)
            else: c.txt(t, x + c.px(24), y + (h - c.police(22).get_linesize()) // 2, 22, large=lt)
            y += c.px(hh)
        if len(A) > n:
            z = n * c.px(hh) - c.px(6); y0 = y - n * c.px(hh); self.pg.draw.rect(self.ec, CARTE, (x + L - c.px(8), y0, c.px(8), z), border_radius=c.px(4))
            self.pg.draw.rect(self.ec, ROSE, (x + L - c.px(8), y0 + z * self.haut // len(A), c.px(8), max(c.px(8), z * n // len(A))), border_radius=c.px(4))

    def tour(self):
        E = self.pg.event.get(); bouge = bool(E)
        for e in E: self.evenement(e)
        a = self.man.repeter()
        if a: self.action(a)
        if self.vue == 'attente' and self.fil and not self.fil.is_alive() and self.suite: f, self.suite = self.suite, None; f()
        if self.vue == 'travail':
            self.lire_etat(); l = getattr(self, 'lance', None); l and l.poll()
            if self.e.get('etat') == 'analyse_finie': self.aller('analyse')
            elif self.e.get('etat') == 'doublons_finis': self.voir_doublons()
            elif self.e.get('etat') in ('fini', 'erreur', 'arrete'): self.voir_resultat()
            elif not self.actif() and time.time() - getattr(self, 'tlance', 0) > (6 if self.e.get('pid') else 90): self.e = {**self.e, 'etat': 'interrompu'}; self.aller('resultat')
        elif self.vue == 'resultat' and self.e.get('etat') == 'interrompu':   # le travail tournait encore : on le retrouve
            x = lire_etat({}); garde, self.e = self.e, x
            if self.actif(): self.vue = 'travail'
            elif x.get('etat') == 'analyse_finie': self.vue = 'travail'
            else: self.e = garde
        t = time.time()   # pendant une copie, l'ecran n'est redessine que 4 fois par seconde : le processeur reste libre
        if self.vue == 'travail' and not a and not bouge and t - getattr(self, 'tdessin', 0) < .25 and getattr(self, 'vdessin', '') == 'travail': return
        self.tdessin, self.vdessin = t, self.vue; self.dessiner(); self.pg.display.flip()

    def boucle(self):
        h = self.pg.time.Clock()
        while self.go: self.tour(); h.tick(30)
        self.pg.quit(); self.lire_etat()
        if not self.actif(): demonter()


if __name__ == '__main__':
    if len(sys.argv) > 2:
        if sys.argv[3:] and os.fork(): os._exit(0)   # detache de l'interface : quitter l'outil n'arrete pas la copie
        travailler(sys.argv[1], sys.argv[2])
    elif sys.argv[1:] == ['rappel']: rappeler()
    else: App().boucle()
