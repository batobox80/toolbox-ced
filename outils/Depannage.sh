#!/bin/bash
# Depannage pour Batocera 1.0 (Modif 067) - trouve ce qui empeche les jeux de demarrer, et le repare
# A deposer dans /userdata/roms/ports (partage reseau : share\\roms\\ports), puis a lancer depuis "Ports".
export DISPLAY="${DISPLAY:-:0}"; L="${T_RACINE:-/userdata}/system/logs"; mkdir -p "$L"
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0"); tail -n "+$N" "$0" > /tmp/depannage-app.py
if [ "$1" = texte ]; then exec python3 /tmp/depannage-app.py texte; fi
python3 -c 'import pygame,sys; sys.exit(pygame.version.vernum[0]<2)' >/dev/null 2>&1 || { curl -s -m 5 --data-raw "Depannage demande Batocera 29 ou plus recent." http://localhost:1234/messagebox; exit 1; }
python3 /tmp/depannage-app.py > "$L/depannage.log" 2>&1
exit 0
#__PYTHON__
# Depannage pour Batocera 1.0 (Modif 067) - trouve ce qui empeche les jeux de demarrer, et le repare
# Regle : rien n'est efface. Chaque fichier change est garde en copie, chaque nom change est note ; "Tout annuler" remet tout.
import glob, json, os, re, shutil, struct, subprocess, sys, threading, time, zipfile
import xml.etree.ElementTree as ET

VERSION = '1.0'; E = os.environ.get; U = E('T_RACINE', '/userdata'); ESSAI = E('T_RACINE') is not None
TABLES = U + '/roms/vpinball'; CONF = U + '/system/batocera.conf'; ANCIEN = U + '/system/configs/vpinball/pinmame/roms'
VPX = E('T_VPX', '/usr/bin/vpinball'); GEN = E('T_GEN', '/usr/lib/python3*/site-packages'); MARQUE = "' LE CED - Depannage : score envoye a l'afficheur. Supprime ce fichier pour revenir a la table d'origine."
FOND, CARTE, CARTE2, BLANC, GRIS = (18, 14, 34), (36, 28, 62), (62, 40, 104), (244, 240, 255), (158, 148, 190)
ROSE, CYAN, VERT, ROUGE, JAUNE = (255, 92, 172), (72, 220, 232), (92, 224, 142), (255, 104, 104), (255, 206, 92)


class Souci(Exception): pass


def sh(*c, t=20):
    try: r = subprocess.run(c, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, timeout=t); return r.returncode, r.stdout.decode('utf-8', 'replace').strip()
    except (OSError, subprocess.TimeoutExpired): return 127, ''


# ---------- lecture d'une table (format OLE de Microsoft), sans lancer Visual Pinball ----------
def flux(f, nom):
    """contenu d'un flux range dans le fichier"""
    def lire(o, n):
        f.seek(o); b = f.read(n)
        return b.ljust(n, b'\0')   # copie coupee : on lit ce qu'on peut
    h = lire(0, 512)
    if h[:8] != b'\xd0\xcf\x11\xe0\xa1\xb1\x1a\xe1': raise Souci('format de table inconnu')
    u = struct.unpack_from; S = 1 << u('<H', h, 30)[0]; M = 1 << u('<H', h, 32)[0]; nfat, rep = u('<II', h, 44); seuil, mini, _, dif, nd = u('<IIIII', h, 56)
    F = [x for x in u('<109I', h, 76)]
    while dif < 0xfffffffa and nd: b = lire(512 * (S // 512) + dif * S, S); L = u('<%dI' % (S // 4), b); F += L[:-1]; dif = L[-1]; nd -= 1
    fat = [x for s in F[:nfat] if s < 0xfffffffa for x in u('<%dI' % (S // 4), lire((s + 1) * S, S))]
    def chaine(s, T):
        L = []
        while s < 0xfffffffa:
            L.append(s); s = T[s]
            if len(L) > len(T): raise Souci('table abîmée')
        return L
    def gros(s, n=None):
        L = chaine(s, fat); r = bytearray(); i = 0
        while i < len(L):   # secteurs qui se suivent : une seule lecture
            j = i + 1
            while j < len(L) and L[j] == L[j - 1] + 1: j += 1
            f.seek((L[i] + 1) * S); r += f.read((j - i) * S); i = j
        return bytes(r[:n] if n is not None else r)
    D = gros(rep); racine = None
    for i in range(0, len(D), 128):
        n = u('<H', D, i + 64)[0]; t = D[i + 66]; s = u('<I', D, i + 116)[0]; q = u('<I', D, i + 120)[0]
        if t == 5: racine = (s, q)
        elif t == 2 and D[i:i + max(0, n - 2)].decode('utf-16-le', 'replace') == nom:
            if q >= seuil: return gros(s, q)
            mf = gros(mini); T = u('<%dI' % (len(mf) // 4), mf); R = gros(*racine); return b''.join(R[x * M:x * M + M] for x in chaine(s, T))[:q]
    raise Souci('table illisible')


def script(p):
    """texte du programme de la table"""
    with open(p, 'rb') as f: b = flux(f, 'GameData')
    i = 0
    while i + 8 <= len(b):
        n = struct.unpack_from('<i', b, i)[0]; k = b[i + 4:i + 8]
        if k == b'CODE': m = struct.unpack_from('<i', b, i + 8)[0]; return b[i + 12:i + 12 + m]
        if n < 4 or n > len(b): break
        i += 4 + n
        if k == b'FONT': break
    i = b.find(b'\x04\0\0\0CODE')
    if i < 0: raise Souci('programme de la table introuvable')
    m = struct.unpack_from('<i', b, i + 8)[0]; return b[i + 12:i + 12 + m]


# ---------- carnet : tout ce qui a ete change, pour pouvoir revenir en arriere ----------
DOS = U + '/system/depannage'; RA = U + '/system/configs/retroarch'; ESC = U + '/system/configs/emulationstation'; NOYAUX = E('T_NOYAUX', '/usr/lib/libretro'); DATS = [E('T_DATS', '/usr/share/batocera/datainit/bios/fbneo'), U + '/bios/fbneo']
def carnet():
    try:
        with open(DOS + '/carnet.json') as f: return json.load(f)
    except (OSError, ValueError): return []
def noter(L): os.makedirs(DOS, exist_ok=True); ecrire(DOS + '/carnet.json', json.dumps(L, indent=1).encode())
def ecrire(p, b):
    """ecrit a cote puis remplace : jamais de fichier coupe, meme disque plein"""
    if shutil.disk_usage(os.path.dirname(p)).free < len(b) + (8 << 20): raise Souci('le disque est plein : libère d\'abord un peu de place')
    q = p + '.neuf'
    try:
        with open(q, 'wb') as f: f.write(b); f.flush(); os.fsync(f.fileno())
        if os.path.exists(p): shutil.copymode(p, q)
        os.replace(q, p)
    except OSError as e:
        if os.path.exists(q): os.remove(q)
        raise Souci('écriture impossible (%s)' % e)
def changer(p, b):
    """remplace un fichier en gardant l'original, note dans le carnet"""
    L = carnet(); k = DOS + '/%s-%s' % (time.strftime('%Y%m%d-%H%M%S'), os.path.basename(p)); n = 1
    while os.path.exists(k): k = k.rstrip('+') + '+' * n; n += 1
    os.makedirs(DOS, exist_ok=True); shutil.copy2(p, k); noter(L + [{'quoi': 'fichier', 'ou': p, 'copie': k}]); ecrire(p, b)


# ---------- 1. fichiers de reglages coupes ou abimes ----------
def abimees(b):
    """numeros des lignes que Batocera ne sait pas lire : une seule suffit a bloquer tous les jeux"""
    def mal(l):
        x = l.replace(b'\0', b'').strip()
        return b'\0' in l or bool(x) and l[:1] not in b' \t' and x[:1] not in b'#;[' and b'=' not in x and b':' not in x
    return [i for i, l in enumerate(b.split(b'\n')) if mal(l)]
def reglages():
    L = []
    for p, nom in [(CONF, 'Réglages de Batocera'), (RA + '/retroarchcustom.cfg', 'Réglages de RetroArch'), (RA + '/cores/retroarch-core-options.cfg', 'Options de RetroArch')]:
        try: b = open(p, 'rb').read()
        except OSError: continue
        a = abimees(b); L.append({'nom': nom, 'e': 'regler' if a else 'ok', 'm': 'Fichier coupé : %s ne démarrent plus' % ('les jeux' if p == CONF else 'beaucoup de consoles') if a else 'Fichier en bon état', 'f': 'reglage', 'p': p})
    return L
def soigner(p):
    b = open(p, 'rb').read(); a = set(abimees(b)); g = [l for i, l in enumerate(b.split(b'\n')) if i not in a]; changer(p, b'\n'.join(g).rstrip(b'\n') + b'\n')


# ---------- 2. consoles ajoutees avec un emulateur absent ou inadapte ----------
SYS = re.compile(r'<system>.*?</system>', re.S); COEUR = re.compile(r'<core(\s[^>]*)?>([^<]+)</core>')
def noyau(n): return os.path.exists(NOYAUX + '/%s_libretro.so' % n)
def bon_noyau(bloc):
    """(nom, actuel, voulu) ; voulu est None si rien n'est a changer"""
    nom = (re.search(r'<name>([^<]+)', bloc) or [0, '?'])[1].strip(); m = re.search(r'<emulator[^>]*name="libretro"[^>]*>.*?</emulator>', bloc, re.S); C = COEUR.findall(m[0]) if m else []
    d = next((c.strip() for a, c in C if 'default' in a and 'true' in a), None)
    if not d or not m: return nom, d, None
    if nom == 'cps3' and d != 'fbneo' and noyau('fbneo'): return nom, d, 'fbneo'
    if not noyau(d): return nom, d, next((c.strip() for _, c in C if noyau(c.strip())), None) or ''
    return nom, d, None
def consoles():
    L = []
    for p in sorted(glob.glob(ESC + '/es_systems_*.cfg')):
        t = open(p, encoding='utf-8', errors='replace').read()
        try: ET.fromstring(t.encode())
        except ET.ParseError: L.append({'nom': os.path.basename(p), 'e': 'souci', 'm': 'Fichier de console illisible : réinstalle-le', 'f': 'rien'}); continue
        for b in SYS.findall(t):
            n, d, v = bon_noyau(b)
            if v is None: continue
            L.append({'nom': 'Console ' + n, 'e': 'regler' if v else 'souci', 'm': 'Émulateur inadapté : %s, à remplacer par %s' % (d, v) if v else 'Émulateur absent : ' + d, 'f': 'console' if v else 'rien', 'p': p, 'sys': n, 'noyau': v})
    return L
def rebrancher(t):
    b = open(t['p'], encoding='utf-8', errors='surrogateescape').read()
    def bloc(m):
        x = m[0]; n, d, v = bon_noyau(x)
        if n != t['sys'] or not v: return x
        def emu(k):
            y = COEUR.sub(lambda c: '' if c[2].strip() == v else '<core>%s</core>' % c[2], k[0]); return y.replace('<cores>', '<cores>\n                    <core default="true">%s</core>' % v, 1)
        return re.sub(r'<emulator[^>]*name="libretro"[^>]*>.*?</emulator>', emu, x, count=1, flags=re.S)
    q = SYS.sub(bloc, b); e = q.encode('utf-8', 'surrogateescape'); ET.fromstring(e); changer(t['p'], e)


# ---------- 3. jeux d'arcade ranges sous un nom que FinalBurn Neo ne connait pas ----------
def facultative(x):
    """petites puces logiques (PAL) : dans la liste, mais FinalBurn Neo s'en passe. Leur taille n'est jamais une puissance de 2"""
    n = int(x.get('size') or 0); return 0 < n < 1024 and n & (n - 1) and not (x.get('name') or '').lower().endswith(('.key', '.bin'))
PIRATE = re.compile(r'bootleg|hack|proto|homebrew|edition|turbo ver|trainer|demo', re.I)   # jamais proposes comme nouveau nom
def catalogue():
    """jeu -> (parent, bios, controles des ROM) d'apres la liste fournie avec cette Batocera"""
    f = next((x for d in DATS for x in sorted(glob.glob(d + '/*Arcade*.dat'))), None); G = {}
    if not f: return G
    try:
        for _, g in ET.iterparse(f):
            if g.tag in ('game', 'machine'):
                G[g.get('name')] = (g.get('cloneof'), g.get('romof'), {int(x.get('crc'), 16) for x in g.iter('rom') if x.get('crc') and x.get('status') != 'nodump' and not facultative(x)}, g.findtext('description') or ''); g.clear()
    except (ET.ParseError, OSError, ValueError): return {}
    return G
def dedans(p):
    try:
        with zipfile.ZipFile(p) as z: return {i.CRC for i in z.infolist() if i.file_size}
    except (zipfile.BadZipFile, OSError, ValueError, RuntimeError): return None
def joue_par_fbneo(s):
    if s == 'fbneo': return True
    try: v = re.findall(r'^\s*%s\.core\s*=\s*(\S+)' % re.escape(s), open(CONF, encoding='utf-8', errors='replace').read(), re.M)
    except OSError: v = []
    if v and v[-1] != 'auto': return v[-1] == 'fbneo'
    for p in glob.glob(ESC + '/es_systems_*.cfg'):
        for b in SYS.findall(open(p, encoding='utf-8', errors='replace').read()):
            n, d, w = bon_noyau(b)
            if n == s and d: return (w or d) == 'fbneo'
    return s in ('cps3', 'neogeo', 'cps1', 'cps2')
def arcade(suivi=lambda a, b, c: None):
    S = [s for s in ('cps1', 'cps2', 'cps3', 'neogeo', 'fbneo') if os.path.isdir(U + '/roms/' + s) and joue_par_fbneo(s)]; Z = [(s, p) for s in S for p in sorted(glob.glob(U + '/roms/%s/*.zip' % s))]
    if not Z: return []
    suivi(0, len(Z), 'Liste des jeux d\'arcade'); G = catalogue(); L = []
    if not G: return []
    bios = {x for g in G.values() for x in [g[1]] if x and x != g[0]}
    B = set().union(*(G[b][2] for b in bios if b in G))   # la bios n'est pas demandee dans le fichier du jeu
    for b in sorted({G[os.path.basename(p)[:-4]][1] for _, p in Z if os.path.basename(p)[:-4] in G} & bios):
        if not any(os.path.exists(d + b + '.zip') for d in [U + '/bios/', U + '/bios/fbneo/'] + [U + '/roms/%s/' % s for s in S]): L.append({'nom': 'Bios ' + b, 'e': 'rom', 'm': 'Il manque %s.zip dans le dossier bios' % b, 'f': 'rien'})
    C = {p: dedans(p) for _, p in Z}; index = {}
    for n, g in G.items():
        for c in g[2] - B: index.setdefault(c, set()).add(n)
    for i, (s, p) in enumerate(Z):
        d, n = os.path.split(p); n = n[:-4]; suivi(i, len(Z), n); c = C[p]
        if n in bios: continue
        if c is None: L.append({'nom': '%s (%s)' % (n, s), 'e': 'souci', 'm': 'Fichier abîmé ou incomplet : recopie le jeu', 'f': 'rien'}); continue
        def complet(g):
            par = G[g][0]; return G[g][2] <= c | B | (C.get('%s/%s.zip' % (d, par)) or set() if par else set())
        if n in G and complet(n): continue
        pris = {os.path.basename(x)[:-4] for x in C if os.path.dirname(x) == d} | {t['neuf'] for t in L if t.get('dos') == d}
        # le vrai nom : un jeu dont TOUTES les ROM sont dans ce fichier, le plus proche du nom actuel
        V = [g for g in set().union(*(index.get(x, set()) for x in c)) if g not in pris and not PIRATE.search(G[g][3]) and G[g][2] and G[g][2] - B and G[g][2] <= c | B]
        if V:
            v = min(V, key=lambda g: ('japan' in G[g][3].lower() and 'japan' not in n.lower(), -len(os.path.commonprefix([g, n])), len(g), g)); L.append({'nom': (G[v][3] or n).split(' (')[0], 'e': 'regler', 'm': '%s.zip doit s\'appeler %s.zip' % (n, v), 'f': 'nom', 'p': p, 'dos': d, 'neuf': v})
        else: L.append({'nom': (G[n][3].split(' (')[0] if n in G else n), 'e': 'rom', 'm': '%s.zip : %s' % (n, 'semble incomplet pour ce FinalBurn Neo' if n in G else 'inconnu de FinalBurn Neo'), 'f': 'rien'})
    return L
def liste(d): return d + '/gamelist.xml'
def renommer(t):
    n = t['dos'] + '/' + t['neuf'] + '.zip'
    if os.path.exists(n): raise Souci('le nom %s est déjà pris' % t['neuf'])
    noter(carnet() + [{'quoi': 'nom', 'ou': t['p'], 'neuf': n}]); os.rename(t['p'], n); fiches(t['dos'], os.path.basename(t['p']), t['neuf'] + '.zip')
def fiches(d, a, b):
    """la fiche du jeu (image, texte, favori) suit son nouveau nom"""
    p = liste(d)
    if not os.path.exists(p): return
    x = open(p, 'rb').read(); esc = lambda v: v.encode().replace(b'&', b'&amp;'); y = x.replace(b'<path>./%s</path>' % esc(a), b'<path>./%s</path>' % esc(b))
    if x == y: return
    garde = DOS + '/gamelist-%s.xml' % os.path.basename(d)
    if not os.path.exists(garde): os.makedirs(DOS, exist_ok=True); shutil.copy2(p, garde)
    ecrire(p, y); os.makedirs(DOS + '/a-relire', exist_ok=True); ecrire(DOS + '/a-relire/%s.xml' % os.path.basename(d), y)
def relire():
    """apres la fermeture : EmulationStation relit ses listes ; il lui arrive de reecrire l'ancienne, alors on controle"""
    for _ in range(60):
        if sh('pgrep', '-f', 'bin/[e]mulatorlauncher|bin/[b]atocera-launch( |$)')[0]: break
        time.sleep(2)
    chemins = lambda b: sorted(re.findall(rb'<path>([^<]+)', b))
    for _ in range(4):
        sh('curl', '-s', '-m', '60', 'http://localhost:1234/reloadgames', t=70); time.sleep(8); mal = 0
        for f in glob.glob(DOS + '/a-relire/*.xml'):
            p = U + '/roms/' + os.path.basename(f)[:-4] + '/gamelist.xml'; b = open(f, 'rb').read()
            if chemins(open(p, 'rb').read()) != chemins(b): mal += 1; ecrire(p, b)
        if not mal: break
    shutil.rmtree(DOS + '/a-relire', ignore_errors=True)


# ---------- 4. place ----------
def place():
    n = shutil.disk_usage(U).free / 2**30; f = '%d Mo' % (n * 1024) if n < 1 else '%.0f Go' % n
    return [{'nom': 'Place sur le disque des jeux', 'e': 'plein' if n < 2 else 'ok', 'm': 'Plus que %s : des fichiers peuvent se couper' % f if n < 2 else '%s libres' % f, 'f': 'rien'}]


# ---------- 4 bis. propre au Raspberry Pi : rien de ceci n'existe sur un PC ----------
MODELE = E('T_MODELE', '/proc/device-tree/model'); TENSION = E('T_TENSION', '/sys/devices/platform/soc/soc:firmware/get_throttled')
def raspberry():
    try: m = open(MODELE, encoding='utf-8', errors='replace').read()
    except OSError: return []
    if 'Raspberry' not in m: return []
    L = []
    try: v = int(open(TENSION).read().strip() or '0', 16)
    except (OSError, ValueError): v = 0
    if v & 0x10001: L.append({'nom': 'Alimentation du Raspberry', 'e': 'courant', 'm': 'Trop faible : il se bride. Change le chargeur et son câble', 'f': 'rien'})
    elif v & 0xE000E: L.append({'nom': 'Température du Raspberry', 'e': 'courant', 'm': 'Il a chauffé et s\'est bridé : ajoute un radiateur', 'f': 'rien'})
    if re.search(r'Pi (2|3|Zero)', m):   # puce graphique ancienne : le filtre d'office coute environ un quart de la vitesse
        try: c = open(CONF, encoding='utf-8', errors='replace').read()
        except OSError: c = ''
        if not re.search(r'^\s*global\.shaderset\s*=', c, re.M): L.append({'nom': 'Filtre d\'image (Raspberry)', 'e': 'regler', 'm': 'Trop lourd pour ce modèle : à retirer', 'f': 'filtre'})
    return L


# ---------- 5. tables de Visual Pinball ----------
COUPE = re.compile(rb"(?i)(\n[ \t]*If[^\r\n]*ShowDT[^\r\n]*Then[ \t]*(?:'[^\r\n]*)?\s*UseFlexDMD[ \t]*=[ \t]*)False")
def etudier(p, roms):
    """(etat, explication) : ok, regler, rom, windows, sans, souci"""
    v = p[:-4] + '.vbs'; mien = False
    try:
        b = b'\n' + (open(v, 'rb').read() if os.path.exists(v) else script(p))
    except (Souci, OSError, IndexError, struct.error): return 'souci', 'Fichier abîmé ou incomplet : recopie la table'
    mien = MARQUE.encode() in b; code = b'\n'.join(l.split(b"'")[0] for l in b.split(b'\n')); bas = code.lower()
    if b'flexdmd.flexdmd' in bas:
        if COUPE.search(b): return 'regler', 'Son score vers le panneau est coupé'
        return 'ok', 'Score envoyé au panneau' + (' (par cet outil)' if mien else '')
    if b'ultradmd' in bas: return 'ok', 'Score envoyé au panneau par la table'
    jeu = re.search(rb'(?i)\bcGameName\s*=\s*"([^"\r\n]+)"', code); vpm = b'loadvpm' in bas or b'vpinmame.controller' in bas or b'loadvpmalt' in bas or b'vpminit' in bas or b'.gameonit' in bas
    if vpm and jeu:
        r = jeu[1].decode('latin1').lower(); d = os.path.dirname(p)
        if r.startswith('spagb'): return 'windows', 'Sa carte de jeu n\'existe que pour Windows'
        L = [d + '/roms', d + '/pinmame/roms', TABLES + '/roms', ANCIEN]; ici = next((x for x in L if any(os.path.basename(z).lower() == r + '.zip' for z in glob.glob(glob.escape(x) + '/*.[zZ][iI][pP]'))), None)
        base = r.split('_')[0]
        if not ici and any(z.lower().startswith(base) for z in roms): ici = ANCIEN
        if not ici: return 'rom', 'Il manque sa ROM : %s.zip' % r
        return ('ancien' if ici == ANCIEN else 'ok'), 'Score envoyé au panneau par sa ROM'
    return 'sans', 'Son score s\'affiche seulement à l\'écran'


def option():
    """le reglage du dossier des ROM existe-t-il dans cette version, et est-il fait ?"""
    ex = any('vpinball_folders' in open(f, encoding='utf-8', errors='replace').read() for g in glob.glob(GEN) for f in glob.glob(g + '/**/vpinball/*ptions.py', recursive=True))
    try: v = re.findall(r'^\s*vpinball\.vpinball_folders\s*=\s*(\S+)', open(CONF, encoding='utf-8', errors='replace').read(), re.M)
    except OSError: v = []
    return ex, bool(v) and v[-1] in ('0', 'false', 'off')


def tables(suivi=lambda a, b, c: None):
    V = E('T_VERSION', '41') if ESSAI else sh('batocera-version')[1] or sh('cat', '/usr/share/batocera/batocera.version')[1]; n = int((re.match(r'\d+', V) or ['0'])[0]); L = []
    if not glob.glob(VPX + '/VPinballX*'): return L
    try: roms = os.listdir(ANCIEN)
    except OSError: roms = []
    P = sorted((os.path.join(a, x) for a, _, F in os.walk(TABLES) for x in F if x.lower().endswith('.vpx')), key=lambda p: os.path.basename(p).lower()); ex, fait = option()
    for i, p in enumerate(P):
        nom = os.path.basename(p)[:-4]; suivi(i, len(P), nom); e, m = etudier(p, roms); f = 'table'
        if e == 'ancien':   # ROM dans le dossier commun d'avant : Batocera 40 et 41 regardent ailleurs par defaut
            f = 'dossier'; e, m = ('ok', m) if fait or n < 40 else ('regler', 'Batocera cherche sa ROM au mauvais endroit') if ex else ('ok', 'ROM trouvée. Si elle ne démarre pas, copie-la dans pinmame/roms à côté')
        L.append({'p': p, 'nom': re.sub(r'[_]+', ' ', nom), 'e': e, 'm': m, 'f': f})
    return L
def script_table(t):
    v = t['p'][:-4] + '.vbs'; avant = os.path.exists(v); b = open(v, 'rb').read() if avant else script(t['p']); q, k = COUPE.subn(rb'\1True', b'\n' + b, 1)
    if not k: raise Souci('programme différent de ce qui était prévu')
    q = q[1:].rstrip() + b'\r\n' + MARQUE.encode() + b'\r\n'
    if avant: changer(v, q)
    else: noter(carnet() + [{'quoi': 'ajout', 'ou': v}]); ecrire(v, q)

RANG = {'plein': 0, 'courant': 0, 'regler': 1, 'souci': 2, 'rom': 3, 'windows': 4, 'sans': 5, 'ok': 6}
def diagnostic(suivi=lambda a, b, c: None):
    L = []
    for nom, f in (('Place', place), ('Raspberry', raspberry), ('Réglages', reglages), ('Consoles', consoles), ('Arcade', lambda: arcade(suivi)), ('Flippers', lambda: tables(suivi))):
        suivi(0, 1, nom)
        try: L += f()
        except Exception as e: print(nom, repr(e), flush=True); L.append({'nom': nom, 'e': 'souci', 'm': 'Vérification impossible : %s' % e, 'f': 'rien'})
    return sorted(L, key=lambda t: RANG[t['e']])


def corriger(D, suivi=lambda a, b, c: None):
    L = [t for t in D if t['e'] == 'regler']; n = 0; mal = []; fait = False
    for i, t in enumerate(L):
        suivi(i, len(L), t['nom'])
        try:
            if t['f'] == 'reglage': soigner(t['p'])
            elif t['f'] == 'console': rebrancher(t)
            elif t['f'] == 'nom': renommer(t)
            elif t['f'] == 'table': script_table(t)
            elif t['f'] == 'filtre': changer(CONF, open(CONF, 'rb').read().rstrip(b'\n') + b'\nglobal.shaderset=none\n')
            elif not fait:
                fait = True; b = open(CONF, 'rb').read(); changer(CONF, re.sub(rb'(?m)^\s*vpinball\.vpinball_folders\s*=.*\n?', b'', b).rstrip(b'\n') + b'\nvpinball.vpinball_folders=0\n')
            n += 1
        except (Souci, OSError, ET.ParseError) as e: mal.append('%s : %s' % (t['nom'], e))
    return n, mal


def annuler():
    """remet tout, du plus recent au plus ancien"""
    L = carnet(); n = 0
    while L:
        a = L[-1]
        if a['quoi'] == 'fichier' and os.path.exists(a['copie']): shutil.copy2(a['copie'], a['ou'] + '.neuf'); os.replace(a['ou'] + '.neuf', a['ou']); os.remove(a['copie']); n += 1
        elif a['quoi'] == 'ajout' and os.path.exists(a['ou']) and MARQUE.encode() in open(a['ou'], 'rb').read(): os.remove(a['ou']); n += 1
        elif a['quoi'] == 'nom' and os.path.exists(a['neuf']) and not os.path.exists(a['ou']): os.rename(a['neuf'], a['ou']); fiches(os.path.dirname(a['ou']), os.path.basename(a['neuf']), os.path.basename(a['ou'])); n += 1
        L.pop(); noter(L)
    return n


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



MOTS = {'ok': ('OK', VERT), 'regler': ('À RÉPARER', JAUNE), 'rom': ('INCOMPLET', ROUGE), 'windows': ('WINDOWS SEUL', GRIS), 'sans': ('ÉCRAN SEUL', GRIS), 'souci': ('ABÎMÉ', ROUGE), 'plein': ('PRESQUE PLEIN', ROUGE), 'courant': ('À VÉRIFIER', ROUGE)}
AIDE = 'Haut / Bas : parcourir     Bouton du bas ou Entrée : valider     Bouton de droite ou Échap : quitter'


class App:
    def __init__(self):
        os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = '1'
        import pygame as pg
        self.pg = pg; pg.display.init(); pg.font.init(); pg.joystick.init(); t = E('T_SIZE')
        self.ec = pg.display.set_mode(tuple(map(int, t.split('x'))) if t else (0, 0), 0 if t else pg.FULLSCREEN); pg.display.set_caption('Dépannage'); pg.mouse.set_visible(False)
        self.man = Manettes(pg); self.c = Toile(pg, self.ec); self.c.inverse = self.man.inverse; self.go = True; self.msg = ''; self.D = None; self.change = False; self.sel = 0; self.haut = 0; self.faire('Vérification en cours…', self.lire)

    def suivi(self, a, b, nom): self.av = (a, b, nom)
    def faire(self, titre, f):
        self.titre = titre; self.av = (0, 1, ''); self.vue = 'travail'
        def g():
            try: f()
            except Exception as e: self.msg = 'Problème : %s' % e; print(repr(e), flush=True)
            self.sel = 0 if self.D and self.n('regler') else len(self.boutons()) - 1; self.haut = 0; self.vue = 'liste'
        self.fil = threading.Thread(target=g, daemon=True); self.fil.start()

    def lire(self): self.D = diagnostic(self.suivi)
    def regler(self):
        def f():
            n, mal = corriger(self.D, self.suivi); self.change |= bool(n); self.D = diagnostic(self.suivi); self.msg = ('%d réparation%s faite%s. ' % (n, 's' * (n > 1), 's' * (n > 1)) if n else '') + (mal[0] if mal else 'Quitte l\'outil, puis essaie tes jeux.')
        self.faire('Réparation en cours…', f)
    def defaire(self):
        def f(): n = annuler(); self.change |= bool(n); self.D = diagnostic(self.suivi); self.msg = 'Tout est remis comme avant (%d changement%s).' % (n, 's' * (n > 1))
        self.faire('Retour en arrière…', f)

    def n(self, e): return sum(t['e'] == e for t in self.D)
    def boutons(self):
        if not self.D: return [('Quitter', self.fin)]
        a = self.n('regler'); mien = bool(carnet())
        return ([('Tout réparer (%d)' % a, self.regler)] if a else []) + ([('Tout annuler', self.defaire)] if mien else []) + [('Quitter', self.fin)]
    def fin(self): self.go = False

    def action(self, a):
        if self.vue == 'travail': return
        B = self.boutons(); N = len(self.D or [])
        if a == 'retour': self.fin()
        elif a in ('gauche', 'droite'): self.sel = (self.sel + (1 if a == 'droite' else -1)) % len(B)
        elif a in ('haut', 'bas'): self.haut = max(0, min(self.haut + (1 if a == 'bas' else -1), max(0, N - self.vis)))
        elif a == 'ok': B[self.sel][1]()

    vis = 5
    def dessiner(self):
        c = self.c; x, L = c.m, c.w - 2 * c.m
        if self.vue == 'travail':
            c.cadre('Dépannage'); a, b, nom = self.av; c.txt(self.titre, x, c.px(130), 28); c.txt(nom, x, c.px(180), 20, GRIS, large=L); c.barre(x, c.px(224), L, c.px(24), a / max(1, b), CYAN); return
        c.cadre('Dépannage', AIDE.replace('Haut / Bas : parcourir', 'Croix : choisir')); D = self.D; y = c.px(108)
        if not D: c.para(self.msg or 'Rien à montrer.', x, y, 24, JAUNE, L); t = []
        else:
            t = D; a = self.n('regler'); p = sum(self.n(e) for e in ('souci', 'rom', 'plein', 'courant')); k = JAUNE if a or p else VERT
            c.boite(x, y, L, c.px(92), CARTE); self.pg.draw.rect(self.ec, k, (x, y + c.px(12), c.px(6), c.px(68)))
            c.txt('%d problème%s à réparer' % (a, 's' * (a > 1)) if a else 'Rien d\'autre à réparer ici' if p else 'Tout va bien', x + c.px(24), y + c.px(12), 28, k, large=L - c.px(48))
            c.txt(self.msg or ('L\'outil garde une copie de tout ce qu\'il change.' if a else '%d point%s à régler toi-même : lis la liste.' % (p, 's' * (p > 1)) if p else 'Aucun problème connu sur cette Batocera.'), x + c.px(24), y + c.px(56), 19, large=L - c.px(48)); y += c.px(106)
        h = c.px(56); bas = c.h - c.px(136); self.vis = max(1, (bas - y) // h); self.haut = min(self.haut, max(0, len(t) - self.vis))
        for q in t[self.haut:self.haut + self.vis]:
            m, k = MOTS[q['e']]; c.boite(x, y, L, h - c.px(8), CARTE); c.badge(m, x + L - c.px(14), y + c.px(7), k); d = L - c.px(250)
            c.txt(q['nom'], x + c.px(20), y + c.px(13), 20, large=int(d * .47)); c.txt(q['m'], x + c.px(20) + int(d * .49), y + c.px(15), 17, GRIS, large=int(d * .51)); y += h
        if len(t) > self.vis: z = c.px(4); H = self.vis * h - c.px(8); y0 = y - self.vis * h; self.pg.draw.rect(self.ec, CARTE, (x + L + c.px(8), y0, z, H)); self.pg.draw.rect(self.ec, ROSE, (x + L + c.px(8), y0 + H * self.haut // len(t), z, max(z, H * self.vis // len(t))))
        B = self.boutons(); w = min(c.px(340), (L - c.px(12) * (len(B) - 1)) // len(B)); y = c.h - c.px(120)
        for i, (s, _) in enumerate(B): X = x + i * (w + c.px(12)); on = i == self.sel; c.boite(X, y, w, c.px(58), CARTE2 if on else CARTE, ROSE if on else None); c.txt(s, X + w // 2, y + c.px(17), 21, centre=True, large=w - c.px(16))

    def evenement(self, e):
        if e.type == self.pg.QUIT: self.go = False
        a = self.man.lire(e)
        if a: self.action(a)
    def tour(self):
        for e in self.pg.event.get(): self.evenement(e)
        a = self.man.repeter()
        if a: self.action(a)
        self.dessiner(); self.pg.display.flip()
    def boucle(self):
        h = self.pg.time.Clock()
        while self.go: self.tour(); h.tick(20)
        self.pg.quit()


if __name__ == '__main__':
    if sys.argv[1:] == ['texte']: [print('%-8s %-40s %s' % (t['e'], t['nom'][:40], t['m'])) for t in diagnostic()]
    elif sys.argv[1:] == ['relire']: relire()
    else:
        A = App(); A.boucle()
        if A.change and not ESSAI: subprocess.Popen(['python3', os.path.abspath(__file__), 'relire'], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
