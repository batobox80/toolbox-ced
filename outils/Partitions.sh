#!/bin/bash
# Modif 070 - Partitions 1.4 : analyse, reparation et agrandissement des partitions Batocera
# A deposer dans /userdata/roms/ports (partage reseau : share\roms\ports)
export DISPLAY="${DISPLAY:-:0}"
L=/userdata/system/logs/partitions-app.log
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0")
tail -n "+$N" "$0" > /tmp/partitions-app.py
python3 /tmp/partitions-app.py > "$L" 2>&1
exit 0
#__PYTHON__
# Modif 070 - Partitions 1.4 : analyse, reparation et agrandissement des partitions pour Batocera
# Modes : (rien) = interface ; "boot" = travail programme avant le montage de /userdata
# L'analyse ne corrige rien. La reparation ne s'execute que sur une partition demontee.
import hashlib, json, mmap, os, re, shutil, struct, subprocess, sys, threading, time, zlib
import xml.etree.ElementTree as ET

E = os.environ.get
BOOT = E('T_BOOT', '/boot'); DIR = BOOT + '/partitions'; HOOK = BOOT + '/preshare.sh'
MOUNTS = E('T_MOUNTS', '/proc/mounts'); MARK = 'PARTITIONS008'
JOB, RES, REP = DIR + '/travail.json', DIR + '/resultats.json', DIR + '/rapport.txt'
PUBLIC = E('T_PUBLIC', '/userdata/system/logs/partitions-rapport.txt')
VALIDE = 24 * 3600


# ---------- systeme ----------
def sh(*c, t=30):
    try:
        r = subprocess.run(c, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=t, stdin=subprocess.DEVNULL)
        return r.returncode, r.stdout.decode('utf-8', 'replace')
    except (OSError, subprocess.TimeoutExpired) as e:
        return 127, str(e)


def rd(p, d=''):
    try:
        with open(p) as f: return f.read().strip()
    except OSError: return d


def load(p, d):
    try:
        with open(p, encoding='utf-8') as f: return json.load(f)
    except (OSError, ValueError): return d


def put(p, data):
    with open(p + '.tmp', 'w', encoding='utf-8') as f:
        f.write(data if isinstance(data, str) else json.dumps(data, ensure_ascii=False, indent=1))
        f.flush(); os.fsync(f.fileno())
    os.replace(p + '.tmp', p)


class BootRW:
    """/boot est en lecture seule : on l'ouvre le temps d'ecrire, puis on le referme."""
    def __enter__(self):
        self.ro = any(m[1] == BOOT and 'ro' in m[3].split(',') for m in mounts())
        if self.ro and sh('mount', '-o', 'remount,rw', BOOT)[0]: raise OSError('/boot non modifiable')
        os.makedirs(DIR, exist_ok=True)

    def __exit__(self, *a):
        os.sync()
        if self.ro: sh('mount', '-o', 'remount,ro', BOOT)


def mounts():
    return [(l.split() + [''] * 4)[:4] for l in rd(MOUNTS).splitlines()]


def mounted(dev):
    real = os.path.realpath(dev)
    return [m[1].replace('\\040', ' ') for m in mounts() if m[0].startswith('/') and os.path.realpath(m[0]) == real]


def superbloc(dev):
    try:
        with open(dev, 'rb') as f: f.seek(1024); b = f.read(1024)
    except OSError: return None
    if len(b) < 1024 or struct.unpack_from('<H', b, 0x38)[0] != 0xEF53: return None
    u = lambda o: struct.unpack_from('<I', b, o)[0]
    bs = 1024 << u(0x18); n = u(4) + ((u(0x150) << 32) if u(0x60) & 0x80 else 0)
    return {'occupe': n * bs, 'etat': struct.unpack_from('<H', b, 0x3A)[0], 'verif': u(0x40), 'journal': bool(u(0x60) & 4), 'erreurs': u(0x194), 'derniere': u(0x1CC)}


def partitions():
    if E('T_PARTS'): L = json.loads(E('T_PARTS'))
    else:
        L = []
        for n in sorted(os.listdir('/sys/class/block')):
            p = '/sys/class/block/' + n
            if not os.path.exists(p + '/partition'): continue
            disk = os.path.basename(os.path.dirname(os.path.realpath(p)))
            dev = '/dev/' + n
            B = dict(l.split('=', 1) for l in sh('blkid', '-o', 'export', dev)[1].splitlines() if '=' in l); b = lambda k: re.sub(r'\\(.)', r'\1', B.get(k, '')).strip()
            L.append({'dev': dev, 'disque': '/dev/' + disk, 'taille': int(rd(p + '/size', '0')) * 512,
                      'type': b('TYPE'), 'nom': b('LABEL'), 'uuid': b('UUID'),
                      'modele': rd('/sys/class/block/%s/device/model' % disk)})
    res = load(RES, {})
    for p in L:
        p['montee'] = mounted(p['dev']); p['ext'] = p['type'] in ('ext2', 'ext3', 'ext4')
        p['systeme'] = '/userdata' in p['montee']
        p['utilise'] = None
        if p['montee']:
            try: d = shutil.disk_usage(p['montee'][0]); p['utilise'] = d.used / max(1, d.total)
            except OSError: pass
        p['res'] = res.get(p['uuid']) if p['uuid'] else None
        s = superbloc(p['dev']) if p['ext'] else None
        p['sb'] = s
        n = max(s['erreurs'] if s else 0, int(rd('/sys/fs/ext4/%s/errors_count' % os.path.basename(p['dev']), '0') or 0))
        r = p['res'] or {}
        # le compteur du disque garde les erreurs passees, meme quand un controle complet n'a rien trouve depuis
        vieux = r.get('verdict') in ('saine', 'reparee') and r.get('complete', True) and (n <= r['compte'] if 'compte' in r else s and s['derniere'] < r['date'])
        anciennes = n if vieux else 0
        if vieux: n = 0
        p['erreurs'] = n
        if not p['ext']: p['statut'], p['detail'] = 'INFO', 'Format %s : affichage seulement' % (p['type'] or 'inconnu')
        elif n or (s and s['etat'] & 2 and not vieux) or r.get('verdict') in ('erreurs', 'complexe'):
            p['statut'] = 'ERREURS'
            p['detail'] = '%d erreur%s à corriger' % (n, 's' * (n > 1)) if n else 'Réparation nécessaire'
        elif r.get('verdict') in ('saine', 'reparee'): p['statut'], p['detail'] = 'SAINE', 'Contrôlée le ' + quand(r['date']) + (' (%d ancienne(s) erreur(s), réglée(s))' % anciennes if anciennes else '')
        else: p['statut'], p['detail'] = 'À VÉRIFIER', 'Jamais contrôlée avec cet outil'
    return L


def quand(t): return time.strftime('%d/%m/%Y à %H:%M', time.localtime(t))


def smart(disk):
    if E('T_SMART'): t = E('T_SMART')
    else:
        if not shutil.which('smartctl'): return {'etat': 'INCONNU', 'texte': 'Contrôle du disque indisponible'}
        t = sh('smartctl', '-H', '-A', disk)[1]
    def raw(k):
        m = re.search(r'^\s*\d+\s+' + k + r'\S*(?:\s+\S+){7}\s+(\d+)', t, re.M); return int(m[1]) if m else None
    bad = (raw('Current_Pending') or 0) + (raw('Offline_Uncorrect') or 0); rea = raw('Reallocated_Sector')
    h = raw('Power_On_Hours'); tp = raw('Temperature_Celsius') or raw('Airflow_Temperature')
    bits = [b for b in (('%d °C' % tp) if tp else '', ('%d h de marche' % h) if h else '',
                        ('%d secteur(s) remplacé(s)' % rea) if rea is not None else '',
                        ('%d secteur(s) illisible(s)' % bad) if bad else '') if b]
    if re.search(r'(overall-health|Health Status).*(FAILED|FAIL)', t): e = 'EN PANNE'
    elif bad: e = 'EN DANGER'
    elif re.search(r'PASSED|Health Status:\s*OK', t): e = 'À SURVEILLER' if rea else 'BON'
    else: e = 'INCONNU'
    return {'etat': e, 'texte': '  ·  '.join(bits) or 'Pas de détail disponible'}


def erreurs_physiques():
    return len(re.findall(r'I/O error|Unrecovered read error|Medium Error', sh('dmesg')[1]))


# ---------- lecture du rapport e2fsck ----------
def lire_rapport(txt):
    """Cherche les fichiers qui se partagent des zones, et le fichier unique qui en serait la cause."""
    part, cur, noms = {}, None, {}
    for l in txt.splitlines():
        m = re.match(r'^File (.*) \(inode #(\d+), mod time', l)
        if m: cur = int(m[2]); noms[cur] = m[1]; part.setdefault(cur, set()); continue
        m = re.match(r'^\t(.*) \(inode #(\d+), mod time', l)
        if m and cur is not None:
            o = int(m[2]); noms.setdefault(o, m[1].strip()); part[cur].add(o); part.setdefault(o, set()).add(cur); continue
        if l.startswith(('Pass 2', 'Pass 3')): cur = None
    out = {'partages': len(part) or len(set(re.findall(r'Multiply-claimed block\(s\) in inode (\d+)', txt))), 'coupable': None}
    if part:
        c = [i for i, s in part.items() if i > 11 and s == set(part) - {i} and all(part[j] == {i} for j in s)]
        if len(c) == 2:  # deux fichiers face a face : seul celui dont la fiche est incoherente est designe
            c = [i for i in c if re.search(r'Inode %d, (i_blocks|i_size) is' % i, txt)]
        if len(c) == 1: out['coupable'] = {'inode': c[0], 'nom': noms[c[0]]}
    return out


class Inode:
    """Acces direct a la fiche d'un fichier (256 octets) sur une partition demontee."""
    def __init__(self, dev, ino, ecrire=False):
        self.f = os.open(dev, os.O_RDWR if ecrire else os.O_RDONLY)
        sb = os.pread(self.f, 1024, 1024)
        u16 = lambda b, o: struct.unpack_from('<H', b, o)[0]
        u32 = lambda b, o: struct.unpack_from('<I', b, o)[0]
        inc = u32(sb, 0x60)
        if u16(sb, 0x38) != 0xEF53 or inc & 0x10: raise OSError('structure de partition non gérée')
        bs = 1024 << u32(sb, 0x18); self.n = u16(sb, 0x58); ds = (u16(sb, 0xFE) or 32) if inc & 0x80 else 32
        g, i = divmod(ino - 1, u32(sb, 0x28))
        d = os.pread(self.f, ds, (u32(sb, 0x14) + 1) * bs + g * ds)
        self.off = (u32(d, 8) | (u32(d, 0x28) << 32 if ds >= 64 else 0)) * bs + i * self.n

    def lire(self): return os.pread(self.f, self.n, self.off)

    def ecrire(self, b):
        os.pwrite(self.f, b, self.off); os.fsync(self.f)
        if self.lire() != b: raise OSError('écriture non confirmée')

    def fermer(self): os.close(self.f)


def empreinte(b):  # type, taille, date, liens, blocs et emplacements ; pas la date de lecture
    return hashlib.sha256(b[0:2] + b[4:8] + b[16:20] + b[28:32] + b[40:100]).hexdigest()


# ---------- travail (analyse / reparation) ----------
POIDS = {1: (0, 70), 2: (70, 20), 3: (90, 2), 4: (92, 3), 5: (95, 5)}
PASSES = {1: 'Contrôle des fichiers', 2: 'Contrôle des dossiers', 3: 'Liens entre dossiers', 4: 'Comptage des fichiers', 5: 'Contrôle de l\'espace libre'}


class Travail:
    def __init__(self, titre, etapes):
        self.titre, self.etapes, self.n = titre, etapes, 0
        self.pct, self.phase, self.debut, self.t_etape = 0.0, 'Préparation', time.time(), time.time()
        self.log, self.fini, self.verdict, self.message = [], False, None, ''
        self.extra, self.proc, self.annule = {}, None, False

    def etape(self, i): self.n, self.pct, self.phase, self.t_etape = i, 0.0, 'Préparation', time.time()
    def note(self, s): self.log += s.rstrip('\n').split('\n')

    def fsck(self, dev, *opt):
        r, w = os.pipe()
        self.note('$ e2fsck %s %s' % (' '.join(opt), dev))
        self.proc = p = subprocess.Popen(['e2fsck', *opt, '-C', str(w), dev], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                         stderr=subprocess.STDOUT, pass_fds=(w,), env={**os.environ, 'LC_ALL': 'C'})
        os.close(w)

        def suivre():
            with os.fdopen(r, errors='replace') as f:
                for l in f:
                    m = re.match(r'\s*(\d+)\s+(\d+)\s+(\d+)', l)
                    if m and int(m[1]) in POIDS and int(m[3]):
                        a, b = POIDS[int(m[1])]; self.phase = PASSES[int(m[1])]
                        self.pct = max(self.pct, a + b * min(1, int(m[2]) / int(m[3])))
        th = threading.Thread(target=suivre, daemon=True); th.start()
        out = []
        for l in p.stdout:
            l = l.decode('utf-8', 'replace').rstrip('\n'); out.append(l); self.log.append(l)
        c = p.wait(); th.join(2); self.proc = None
        if self.annule: raise InterruptedError
        self.pct = 100.0; self.note('Code : %d' % c)
        return c, '\n'.join(out)

    def fin(self, verdict, message, **x):
        self.verdict, self.message, self.pct = verdict, message, 100.0
        self.extra.update(x); self.note('RÉSULTAT : ' + message); self.fini = True


def juger(t, dev, c, txt, complete):
    if c == 0: return t.fin('saine', 'Aucune erreur trouvée.')
    if c >= 8: return t.fin('echec', 'Le contrôle n\'a pas pu aller au bout (code %d).' % c)
    if not complete:
        return t.fin('indicatif', 'Des écarts sont visibles. Seule l\'analyse complète fait foi.')
    r = lire_rapport(txt)
    if not r['partages']: return t.fin('erreurs', 'Erreurs réparables. Aucun fichier ne partage ses zones.', plan='standard')
    k = r['coupable']
    if not k: return t.fin('complexe', '%d fichiers se partagent des zones, sans responsable unique.' % r['partages'])
    i = Inode(dev, k['inode']); b = i.lire(); i.fermer()
    if (struct.unpack_from('<H', b, 0)[0] & 0xF000) != 0x8000: return t.fin('complexe', 'L\'élément en cause n\'est pas un fichier ordinaire.')
    k['empreinte'] = empreinte(b)
    t.fin('erreurs', 'Un seul fichier abîmé empiète sur %d autres.' % (r['partages'] - 1), plan='cible', coupable=k)


def analyser(t, dev, complete):
    if complete:
        if mounted(dev): return t.fin('echec', 'Partition en service, analyse complète impossible.')
        t.etape(0); t.phase = 'Mise à jour du journal'
        if t.fsck(dev, '-y', '-E', 'journal_only')[0] > 1: return t.fin('echec', 'Le journal n\'a pas pu être relu.')
        t.etape(1)
    c, txt = t.fsck(dev, '-f', '-n')
    t.extra.update(complete=complete, compte=(superbloc(dev) or {}).get('erreurs', 0)); juger(t, dev, c, txt, complete)


def reparer(t, dev, plan, k):
    if mounted(dev): return t.fin('echec', 'Partition en service : rien n\'a été modifié.')
    t.etape(0); t.phase = 'Mise à jour du journal'
    if t.fsck(dev, '-y', '-E', 'journal_only')[0] > 1: return t.fin('echec', 'Journal illisible : rien d\'autre n\'a été modifié.')
    t.etape(1)
    if plan == 'cible':
        t.phase = 'Retrait de ' + os.path.basename(k['nom'])
        i = Inode(dev, k['inode'], True); vide = False
        try:
            b = i.lire()
            if empreinte(b) != k['empreinte']: return t.fin('echec', 'Le fichier a changé depuis l\'analyse : rien n\'a été modifié.')
            with open(DIR + '/fiche-%d-%d.bin' % (k['inode'], time.time()), 'wb') as o: o.write(b); o.flush(); os.fsync(o.fileno())
            vide = True; i.ecrire(bytes(i.n)); t.note('Fiche retirée : %s (inode %d)' % (k['nom'], k['inode']))
            c, txt = t.fsck(dev, '-f', '-n')
            if c >= 8 or 'ultiply-claimed' in txt:
                i.ecrire(b); vide = False; return t.fin('echec', 'Résultat inattendu : le fichier a été remis comme avant.')
        except BaseException:
            if vide: i.ecrire(b); t.note('Arrêt en cours de route : le fichier a été remis comme avant.')
            raise
        finally: i.fermer()
        t.etape(2); c = t.fsck(dev, '-f', '-y')[0]
    else:
        c, txt = t.fsck(dev, '-f', '-p'); t.etape(2)
        if c & 4:
            c, txt = t.fsck(dev, '-f', '-n')
            if 'ultiply-claimed' in txt: return t.fin('complexe', 'Des fichiers se partagent des zones : réparation automatique arrêtée.')
            c = t.fsck(dev, '-f', '-y')[0]
    if c >= 8: return t.fin('echec', 'La réparation s\'est interrompue (code %d).' % c)
    t.etape(3); c, _ = t.fsck(dev, '-f', '-n')
    t.extra.update(complete=True, compte=(superbloc(dev) or {}).get('erreurs', 0))
    if c: t.fin('erreurs', 'Il reste des erreurs. Refais une analyse complète.')
    else: t.fin('reparee', 'Partition réparée et contrôlée.' + (' Fichier retiré : ' + os.path.basename(k['nom']) if plan == 'cible' else ''))


ETAPES_A = ['Journal', 'Analyse complète']
ETAPES_R = ['Journal', 'Correction', 'Nettoyage', 'Contrôle final']


def creer(genre, dev, complete=True, plan=None, k=None):
    if genre == 'analyse':
        t = Travail('Analyse de ' + os.path.basename(dev), ETAPES_A if complete else ['Analyse rapide']); f = lambda: analyser(t, dev, complete)
    else: t = Travail('Réparation de ' + os.path.basename(dev), ETAPES_R); f = lambda: reparer(t, dev, plan, k)

    def run():
        t.note('== PARTITIONS 1.4 (Modif 070) : %s : %s ==' % (t.titre, quand(time.time())))
        try:
            if genre == 'reparation':
                with BootRW(): f()
            else: f()
        except InterruptedError: t.fin('annule', 'Analyse annulée. Rien n\'a été modifié.')
        except Exception as e: t.fin('echec', 'Arrêt imprévu : %s' % e)
    t.fil = threading.Thread(target=run, daemon=True)
    return t


def enregistrer(t, uuid, public=True):
    L = t.log if len(t.log) <= 900 else t.log[:800] + ['[... coupé ...]'] + t.log[-90:]
    txt = '\n'.join(L) + '\n'
    with BootRW():
        put(REP, txt)
        if t.verdict in ('saine', 'erreurs', 'complexe', 'reparee') and uuid:
            r = load(RES, {}); v = r.get(uuid, {})
            if t.extra.get('complete', True) or v.get('verdict') not in ('erreurs', 'complexe'): r[uuid] = {'verdict': t.verdict, 'message': t.message, 'date': time.time(), **t.extra}; put(RES, r)   # une analyse rapide n'efface pas des erreurs trouvees par une complete
    if public: publier()


def publier():
    try:
        t = open(REP, encoding='utf-8').read()
        if rd(PUBLIC) != t.strip(): put(PUBLIC, t)
    except OSError: pass


def programmer(genre, p, plan=None, k=None):
    """Prepare un travail unique, execute au prochain demarrage avant l'ouverture de /userdata."""
    if os.path.exists(HOOK) and MARK not in rd(HOOK): raise OSError('un autre script de démarrage est déjà installé (preshare.sh)')
    if not p['uuid']: raise OSError('partition sans identifiant')
    with BootRW():
        with open(os.path.abspath(__file__), encoding='utf-8') as f: put(DIR + '/partitions.py', f.read())
        put(JOB, {'genre': genre, 'uuid': p['uuid'], 'plan': plan, 'coupable': k})
        put(HOOK, '#!/bin/bash\n# %s\n[ "$1" = start ] && python3 "%s/partitions.py" boot >/tmp/partitions-boot.log 2>&1\nexit 0\n' % (MARK, DIR))


def deprogrammer():
    if os.path.exists(HOOK) and MARK in rd(HOOK):
        with BootRW(): os.replace(HOOK, DIR + '/preshare-annule.txt')


def en_attente(): return os.path.exists(HOOK) and MARK in rd(HOOK)


# ---------- agrandir l'espace des jeux ----------
# Le travail se fait avant l'ouverture de /userdata. La copie va toujours vers l'avant du disque et chaque
# portion est relue avant d'avancer : apres une coupure, le travail reprend a la derniere portion verifiee.
GIO, MIO = 2 ** 30, 2 ** 20
SYS_MIN, SYS_MARGE, GAIN_MIN = int(E('T_SYSMIN', 20 * GIO)), int(E('T_MARGE', 2 * GIO)), int(E('T_GAIN', 5 * GIO))
AVANCE, PORTION, BLOC = DIR + '/avance.bin', int(E('T_PORTION', 256 * MIO)), 8 * MIO
ETAPES_G = ['Contrôle', 'Déplacement', 'Découpage', 'Agrandir', 'Vérifier']


class Refus(Exception): pass


class Grave(Exception): """au-dela du point de non-retour : seule une reprise est permise"""


def table(disque):
    c, t = sh('sfdisk', '-J', disque)
    try: T = json.loads(t[t.index('{'):])['partitiontable']
    except (ValueError, KeyError): raise Refus('le découpage de ce disque est illisible')
    T['ss'] = int(T.get('sectorsize', 512)); T['partitions'].sort(key=lambda p: p['start'])
    with open(disque, 'rb') as f: T['octets'] = f.seek(0, 2)
    return T


def numero(n): return int(re.search(r'(\d+)$', n)[1])


def signature(T): return hashlib.sha256(json.dumps([T.get('id'), T['ss'], T['octets'], [[numero(p['node']), p['start'], p['size'], p.get('uuid')] for p in T['partitions']]]).encode()).hexdigest()


def fat32(dev, taille):
    """Etendue reelle d'une partition FAT32 : (secteurs, octets par secteur, dernier octet utilise)"""
    u = struct.unpack_from
    with open(dev, 'rb') as f:
        b = f.read(512); bs, c, r, n = u('<HBHB', b, 11); tot, z = u('<I', b, 32)[0], u('<I', b, 36)[0]
        if b[510:512] != b'\x55\xaa' or b[82:87] != b'FAT32' or bs not in (512, 1024, 2048, 4096) or not c or u('<H', b, 19)[0] or u('<H', b, 22)[0] or not tot or tot * bs > taille: raise Refus('la partition système n\'est pas dans un format prévu')
        f.seek(r * bs); F = f.read(z * bs); deb = r + n * z; N = min((tot - deb) // c, len(F) // 4 - 2)
    A = memoryview(F).cast('I'); i = N + 1
    while i > 2 and not A[i] & 0x0fffffff: i -= 1
    return {'secteurs': tot, 'bs': bs, 'dernier': (deb + (i - 1) * c) * bs, 'mini': (deb + 65600 * c) * bs}


def batterie():
    d = '/sys/class/power_supply/'
    try: L = [(rd(d + n + '/type'), rd(d + n + '/online'), rd(d + n + '/scope')) for n in os.listdir(d)]
    except OSError: return False
    return any(t == 'Battery' and s != 'Device' for t, o, s in L) and not any(t in ('Mains', 'USB') and o == '1' for t, o, s in L)


def plan_agrandir(dev, disque):
    """Calcule le nouveau decoupage. Ne modifie rien."""
    if not shutil.which('sfdisk') or not shutil.which('resize2fs'): raise Refus('il manque un outil dans cette version de Batocera')
    T = table(disque); P = T['partitions']; ss = T['ss']; reel = os.path.realpath(dev)
    i = next((i for i, p in enumerate(P) if os.path.realpath(p['node']) == reel), None)
    if i is None: raise Refus('partition des jeux introuvable dans le découpage')
    if T.get('label') not in ('gpt', 'dos') or any(str(p.get('type')).lower() in ('5', 'f', '85') for p in P): raise Refus('ce type de découpage n\'est pas pris en charge')
    p = P[i]; deb, taille = p['start'] * ss, p['size'] * ss; fin0 = deb + taille
    lim = P[i + 1]['start'] * ss if i + 1 < len(P) else T['octets'] - (MIO if T['label'] == 'gpt' else 0)
    if T['label'] == 'dos': lim = min(lim, (2 ** 32 - 1) * ss)
    fin = max(fin0, lim // MIO * MIO); D, sys_, avant, fat, nv = 0, None, 0, None, 0
    if fin - fin0 < 16 * MIO: fin = fin0
    if i and any(m[1] == BOOT and os.path.realpath(m[0]) == os.path.realpath(P[i - 1]['node']) for m in mounts()):
        s = P[i - 1]; sd, avant = s['start'] * ss, s['size'] * ss; f = fat32(s['node'], avant)
        nv = max(SYS_MIN, f['dernier'] + SYS_MARGE, f['mini']); u = GIO if SYS_MIN >= GIO else MIO; nv = -(-nv // u) * u
        nd = -(-(sd + nv) // MIO) * MIO
        if deb - nd >= GAIN_MIN: D, sys_, fat, nv = deb - nd, s['node'], f, nd - sd
    x = (superbloc(p['node']) or {}).get('occupe', taille); reste = taille - x if 0 < x < taille else 0   # partition deja agrandie, mais pas l'espace des jeux
    if reste < GAIN_MIN: reste = 0
    if D + fin - fin0 + reste < GAIN_MIN: raise Refus('il n\'y a pas de place inutilisée à récupérer')
    return {'disque': disque, 'id': T.get('id'), 'octets': T['octets'], 'dev': p['node'], 'ss': ss, 'sign': signature(T), 'deb': deb, 'taille': taille, 'decal': D, 'fin': fin, 'gain': D + fin - fin0 + reste, 'espace': x if reste else taille,
            'sys': sys_, 'sys_avant': avant, 'sys_apres': nv if D else avant, 'fat': fat}


def avance_lire():
    """Deux emplacements ecrits a tour de role : une coupure pendant l'ecriture laisse toujours l'autre intact."""
    L = []
    try: b = open(AVANCE, 'rb').read()
    except OSError: return None
    for i in (0, 1):
        s = b[i * 4096:i * 4096 + 4096].rstrip(b'\0')
        if len(s) > 65 and hashlib.sha256(s[65:]).hexdigest().encode() == s[:64]: L.append(json.loads(s[65:]))
    return max(L, key=lambda j: j['seq']) if L else None


def avance_ecrire(j):
    j['seq'] = j.get('seq', 0) + 1; s = json.dumps(j).encode(); s = (hashlib.sha256(s).hexdigest().encode() + b'\n' + s)
    if len(s) > 4096: raise OSError('fiche de suivi trop longue')
    f = os.open(AVANCE, os.O_RDWR)
    try: os.pwrite(f, s.ljust(4096, b'\0'), j['seq'] % 2 * 4096); os.fsync(f)
    finally: os.close(f)


class Disque:
    """Lecture et ecriture directes, sans passer par la memoire de Linux : la relecture vient bien du disque."""
    def __init__(self, chemin):
        self.b = mmap.mmap(-1, BLOC); self.v = memoryview(self.b)
        try: self.f = os.open(chemin, os.O_RDWR | os.O_DIRECT)
        except OSError as e:
            if e.errno != 22: raise
            self.f = os.open(chemin, os.O_RDWR)

    def lire(self, o, n):
        k = 0
        while k < n:
            r = os.preadv(self.f, [self.v[k:n]], o + k)
            if r <= 0: raise OSError(5, 'lecture interrompue')
            k += r

    def ecrire(self, o, n):
        k = 0
        while k < n:
            r = os.pwritev(self.f, [self.v[k:n]], o + k)
            if r <= 0: raise OSError(5, 'écriture interrompue')
            k += r

    def somme(self, n): return zlib.crc32(self.v[:n])
    def vider(self): os.fsync(self.f)
    def fermer(self): os.close(self.f)


def retrouver(j):
    """Les noms /dev/sdX peuvent changer d'un demarrage a l'autre : le disque est reconnu a son identifiant."""
    L = []
    for n in sorted(os.listdir('/sys/block')):
        if n.startswith(('loop', 'ram', 'zram', 'sr', 'dm-')): continue
        try: T = table('/dev/' + n)
        except (Refus, OSError): continue
        if T.get('id') == j['id'] and T['octets'] == j['octets']: L.append(('/dev/' + n, {numero(p['node']): p['node'] for p in T['partitions']}))
    if len(L) > 1:
        b = [os.path.realpath(m[0]) for m in mounts() if m[1] == BOOT]; L = [x for x in L if any(os.path.realpath(n) in b for n in x[1].values())]
    if len(L) != 1: return False
    j['disque'], N = L[0]
    for k in ('dev', 'sys'):
        if j[k]:
            if numero(j[k]) not in N: return False
            j[k] = N[numero(j[k])]
    return True


def fat_taille(dev, secteurs, bs):
    """Change la taille annoncee par la FAT32 (un seul secteur, puis sa copie). Aucun fichier n'est touche."""
    f = os.open(dev, os.O_RDWR)
    try:
        b = bytearray(os.pread(f, bs, 0)); struct.pack_into('<I', b, 32, secteurs); os.pwrite(f, b, 0); os.fsync(f)
        k = struct.unpack_from('<H', b, 50)[0]
        if 0 < k < 32:
            c = bytearray(os.pread(f, bs, k * bs))
            if c[82:87] == b'FAT32': struct.pack_into('<I', c, 32, secteurs); os.pwrite(f, c, k * bs); os.fsync(f)
    finally: os.close(f)


def decouper(j):
    """Ecrit la nouvelle table ; tout le reste (noms, identifiants, types) est garde."""
    T = table(j['disque']); ss = j['ss']; nd = (j['deb'] - j['decal']) // ss; nt = (j['fin'] - j['deb'] + j['decal']) // ss
    c = {p['node']: (p['start'], p['size']) for p in T['partitions']}
    if c.get(j['dev']) == (nd, nt): return
    if signature(T) != j['sign']: raise Grave('le découpage du disque a changé')
    c, t = sh('sfdisk', '-d', j['disque']); L = []
    for l in t.splitlines():
        n = l.split(' : ')[0].strip()
        if re.match(r'(first|last)-lba', l): continue
        if n == j['dev']: l = re.sub(r'start=\s*\d+', 'start=%d' % nd, re.sub(r'size=\s*\d+', 'size=%d' % nt, l))
        elif n == j['sys']: l = re.sub(r'size=\s*\d+', 'size=%d' % (j['sys_apres'] // ss), l)
        L.append(l)
    r = subprocess.run(['sfdisk', '--no-reread', '--no-tell-kernel', '--force', '--wipe', 'never', '--wipe-partitions', 'never', j['disque']], input=('\n'.join(L) + '\n').encode(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=60)
    os.sync(); v = {p['node']: (p['start'], p['size']) for p in table(j['disque'])['partitions']}
    if v.get(j['dev']) != (nd, nt): raise Grave('le nouveau découpage n\'a pas été accepté : ' + r.stdout.decode('utf-8', 'replace')[-200:])


def verifier_ext(t, dev, *o):
    c, txt = t.fsck(dev, '-f', *(o or ('-p',))); return c


def deplacer(t, j, noter):
    d = Disque(j['disque']); S, D, N = j['deb'], j['decal'], j['taille']; x = j['x']; t0, x0 = time.time(), x
    try:
        while x < N:
            n = min(PORTION, N - x)
            for essai in range(3):
                try:
                    C, k = [], 0
                    while k < n:
                        m = min(BLOC, n - k); d.lire(S + x + k, m); C.append(d.somme(m)); d.ecrire(S - D + x + k, m); k += m
                        t.pct = 100 * (x + k / 2) / N
                    d.vider(); k = 0
                    for s in C:
                        m = min(BLOC, n - k); d.lire(S - D + x + k, m)
                        if d.somme(m) != s: raise OSError(5, 'portion mal écrite')
                        k += m; t.pct = 100 * (x + n / 2 + k / 2) / N
                    break
                except OSError as e:
                    t.note('Portion à %s, essai %d : %s' % (octets(x), essai + 1, e))
                    if essai == 2: raise
            x += n; j['x'] = x; noter(j)
            v = (x - x0) / max(.1, time.time() - t0); t.phase = 'Déplacement des jeux : %s sur %s' % (octets(x), octets(N))
            if x // PORTION % 8 == 0 or x == N: t.note('%s déplacés et relus (%s/s)' % (octets(x), octets(v)))
    finally: d.fermer()


def agrandir(t, j, noter):
    """Rend 'redemarrer' ou None (fini). Refus = rien n'a change ; Grave = garder le travail et reprendre."""
    if j['phase'] == 'pret':
        t.etape(0); t.phase = 'Contrôle avant de commencer'
        j['essais'] = j.get('essais', 0) + 1; noter(j)
        if j['essais'] > 3: raise Refus('trois départs sans succès')
        if mounted(j['dev']): raise Refus('la partition des jeux est déjà ouverte')
        n = plan_agrandir(j['dev'], j['disque'])
        if n['sign'] != j['sign'] or n['decal'] != j['decal'] or n['fin'] != j['fin']: raise Refus('le disque a changé depuis la demande')
        c = verifier_ext(t, j['dev'])
        if c > 1: raise Refus('la partition des jeux a des erreurs. Lance d\'abord une analyse complète, puis Réparer')
        with open(DIR + '/decoupage-avant.txt', 'w') as f: f.write(sh('sfdisk', '-d', j['disque'])[1]); f.flush(); os.fsync(f.fileno())
        if j['decal']:
            d = Disque(j['disque'])
            try:   # tout ce qui sera lu apres le point de non-retour est lu une premiere fois ici
                x = max(0, min(j['decal'], j['taille']) - PORTION); a = x; t.etape(0)
                while x < j['taille']:
                    m = min(BLOC, j['taille'] - x); d.lire(j['deb'] + x, m); x += m; t.phase = 'Essai de lecture du disque'; t.pct = 100 * (x - a) / (j['taille'] - a)
                # et la zone d'arrivee doit accepter l'ecriture
                z = j['deb'] - MIO; d.lire(z, MIO); s = d.somme(MIO); d.ecrire(z, MIO); d.vider(); d.lire(z, MIO)
                if d.somme(MIO) != s: raise Refus('le disque n\'enregistre pas correctement')
            except OSError as e: raise Refus('le disque a un défaut de lecture (%s)' % e)
            finally: d.fermer()
            f = j['fat']
            try: fat_taille(j['sys'], j['sys_apres'] // f['bs'], f['bs'])
            except OSError as e: raise Refus('la partition système ne peut pas être ajustée (%s)' % e)
        j['phase'], j['x'] = ('copie' if j['decal'] else 'table'), 0; noter(j)
    if j['phase'] == 'copie':
        if signature(table(j['disque'])) != j['sign']: raise Grave('le découpage du disque a changé')
        t.etape(1); t.phase = 'Reprise du déplacement' if j['x'] else 'Déplacement des jeux'
        try: deplacer(t, j, noter)
        except OSError as e:
            if j['x'] + PORTION > j['decal']: raise Grave(str(e))   # l'ancien emplacement est entame : on ne peut que continuer
            fat_taille(j['sys'], j['fat']['secteurs'], j['fat']['bs'])
            raise Refus('le disque a renvoyé une erreur (%s). Tout est resté à sa place' % e)
        j['phase'] = 'table'; noter(j)
    if j['phase'] == 'table':
        t.etape(2); t.phase = 'Nouveau découpage du disque'; decouper(j); j['phase'] = 'agrandir'; j['essais'] = 0; noter(j); t.pct = 100.0
        return 'redemarrer'
    if j['phase'] == 'agrandir':
        t.etape(3); t.phase = 'Contrôle après déplacement'; j['essais'] = j.get('essais', 0) + 1; noter(j)
        n = os.path.basename(os.path.realpath(j['dev'])); vu = int(rd('/sys/class/block/%s/start' % n, '-1')) * 512
        if vu != j['deb'] - j['decal']:
            decouper(j)
            if j['essais'] > 3: raise Grave('le nouveau découpage n\'est pas pris en compte')
            return 'redemarrer'
        c = verifier_ext(t, j['dev'])
        if c > 1: c = verifier_ext(t, j['dev'], '-y')
        if c > 1: raise Grave('la partition des jeux ne passe pas le contrôle (code %d)' % c)
        t.etape(3); t.phase = 'Agrandissement de l\'espace des jeux'; m = '/tmp/agrandir'; os.makedirs(m, exist_ok=True); ok = False
        if not sh('mount', '-t', 'ext4', j['dev'], m)[0]:   # partition ouverte : Linux protege l'operation par son journal
            c, s = sh('resize2fs', j['dev'], t=3600); t.note(s); ok = not c; os.sync(); sh('umount', m)
        if not ok and not mounted(j['dev']):   # refus de Linux (vieille fiche interne abimee, sans gravite) : l'outil la refait partition fermee
            c = verifier_ext(t, j['dev'])
            if c > 1: c = verifier_ext(t, j['dev'], '-y')
            if c > 1: raise Grave('la partition des jeux ne passe pas le contrôle (code %d)' % c)
            t.etape(3); t.phase = 'Agrandissement, partition fermée'; c, s = sh('resize2fs', j['dev'], t=86400); t.note(s); ok = not c
        t.etape(4); c = verifier_ext(t, j['dev'], '-n'); j['phase'] = 'fini'; noter(j)
        if c: c = verifier_ext(t, j['dev'], '-y')
        t.extra.update(complete=True, compte=(superbloc(j['dev']) or {}).get('erreurs', 0))
        if c > 1: return t.fin('erreurs', 'Les jeux sont déplacés, mais il reste des erreurs. Lance une analyse complète.', plan='standard') and None
        if not ok: return t.fin('saine', 'Les jeux sont intacts, mais l\'espace n\'a pas pu être agrandi.') and None
        t.fin('saine', 'Espace des jeux agrandi de %s. Tout a été relu et contrôlé.' % octets(j['gain']))


def programmer_agrandir(p, plan):
    if os.path.exists(HOOK): raise OSError('un script de démarrage est déjà installé (preshare.sh)')
    with BootRW():
        with open(os.path.abspath(__file__), encoding='utf-8') as f: put(DIR + '/partitions.py', f.read())
        with open(AVANCE, 'wb') as f: f.write(bytes(8192)); f.flush(); os.fsync(f.fileno())
        avance_ecrire({**plan, 'phase': 'pret', 'uuid': p['uuid']}); put(JOB, {'genre': 'agrandir', 'uuid': p['uuid']})
        put(HOOK, '#!/bin/bash\n# %s\n[ "$1" = start ] && python3 "%s/partitions.py" boot >/tmp/partitions-boot.log 2>&1\nexit 0\n' % (MARK, DIR))


def redemarrer_dur():
    os.sync(); sh('mount', '-o', 'remount,ro', BOOT); os.sync(); sh('reboot', '-f'); time.sleep(20)
    with open('/proc/sysrq-trigger', 'w') as f: f.write('b')


def eteindre_dur():
    os.sync(); sh('mount', '-o', 'remount,ro', BOOT); os.sync(); sh('poweroff', '-f'); time.sleep(20)
    with open('/proc/sysrq-trigger', 'w') as f: f.write('o')


def boot_agrandir():
    """Le crochet reste en place jusqu'a la fin : c'est lui qui reprend le travail apres une coupure."""
    j = avance_lire(); suite, grave = None, ''
    with BootRW():
        if not j or j['phase'] == 'fini': os.replace(HOOK, DIR + '/preshare-execute.txt'); return
        vu = False
        for _ in range(30):
            vu = retrouver(j)
            if vu: break
            time.sleep(1)
        t = Travail('Agrandir l\'espace des jeux', ETAPES_G); fb = Fb(); R = {}

        def run():
            try:
                if not vu: raise (Refus if j['phase'] == 'pret' else Grave)('le disque des jeux est introuvable, ou présent en double')
                R['suite'] = agrandir(t, j, avance_ecrire)
            except Refus as e: t.fin('echec', 'Rien n\'a été déplacé : %s.' % e)
            except Exception as e:
                if j['phase'] == 'pret': t.fin('echec', 'Rien n\'a été déplacé : %s' % e)
                else: R['grave'] = str(e); t.note('ARRÊT : %s' % e)
        t.note('== PARTITIONS 1.4 (Modif 070) : agrandir : %s : %s ==' % (j['phase'], quand(time.time())))
        t.fil = threading.Thread(target=run, daemon=True); t.fil.start()
        while t.fil.is_alive(): fb.montrer(lambda c: c.travail(t, True)); t.fil.join(0.4)
        suite, grave = R.get('suite'), R.get('grave', '')
        if not suite and not grave: os.replace(HOOK, DIR + '/preshare-execute.txt')
        elif os.path.exists(REP) and j['phase'] in ('table', 'agrandir'): t.log = rd(REP).splitlines()[-300:] + t.log
        if suite or grave: put(REP, '\n'.join(t.log[-600:]) + '\n')

        def fin(c):
            c.cadre(t.titre)
            if grave: c.para('Le déplacement s\'est arrêté : %s.\nTes jeux ne sont pas perdus : le travail reprendra où il en est.\nLa machine va s\'éteindre. Vérifie les câbles du disque, puis rallume-la. Ne branche pas ce disque ailleurs avant la fin.' % grave, c.m, c.px(130), 26, JAUNE, c.w - 2 * c.m)
            elif suite: c.para('Le plus long est fait. La machine redémarre pour terminer.', c.m, c.px(130), 26, BLANC, c.w - 2 * c.m)
            else: y = c.resultat(t); c.txt('Démarrage de Batocera…', c.m, y + c.px(10), 22, GRIS)
        fb.montrer(fin)
    if not suite and not grave:
        avant = rd(REP).splitlines() if t.verdict == 'saine' else []; t.log = avant[-300:] + t.log; enregistrer(t, j['uuid'], public=False)
    time.sleep(float(E('T_PAUSE', '60' if grave else '5')))
    if grave: eteindre_dur()
    if suite: redemarrer_dur()


# ---------- dessin ----------
FOND, CARTE, CARTE2 = (21, 14, 41), (38, 27, 68), (58, 40, 100)
BLANC, GRIS, ROSE, CYAN = (245, 240, 255), (176, 164, 208), (255, 92, 172), (72, 220, 232)
VERT, ROUGE, JAUNE = (92, 224, 142), (255, 104, 104), (255, 206, 92)
COUL = {'SAINE': VERT, 'BON': VERT, 'ERREURS': ROUGE, 'EN PANNE': ROUGE, 'EN DANGER': ROUGE, 'À VÉRIFIER': JAUNE, 'À SURVEILLER': JAUNE}
VERDICT = {'saine': ('Partition saine', VERT), 'reparee': ('Partition réparée', VERT), 'erreurs': ('Réparation nécessaire', ROUGE),
           'complexe': ('Cas complexe', ROUGE), 'indicatif': ('À confirmer', JAUNE), 'annule': ('Analyse annulée', JAUNE), 'echec': ('Arrêt', ROUGE)}


def octets(n):
    for u in ('o', 'Ko', 'Mo', 'Go'):
        if n < 1024: return ('%d %s' if u in ('o', 'Ko') else '%.0f %s') % (n, u)
        n /= 1024
    return '%.1f To' % n


def duree(s):
    s = int(s); return '%d s' % s if s < 60 else '%d min %02d s' % (s // 60, s % 60) if s < 3600 else '%d h %02d min' % (s // 3600, s % 3600 // 60)

# mots simples montres a l'ecran ; les noms techniques restent dans le rapport
MOTS = {'SAINE': 'TOUT VA BIEN', 'BON': 'DISQUE EN BONNE SANTÉ', 'ERREURS': 'À RÉPARER', 'EN PANNE': 'DISQUE EN PANNE', 'EN DANGER': 'DISQUE EN DANGER', 'À VÉRIFIER': 'À CONTRÔLER', 'À SURVEILLER': 'DISQUE À SURVEILLER', 'INFO': 'SYSTÈME'}


def verdict(parts, disques, attente):
    """(titre, conseil, couleur) : l'essentiel en une phrase"""
    E_ = [d['etat'] for d in disques.values()]; S = [p['statut'] for p in parts]
    if 'EN PANNE' in E_ or 'EN DANGER' in E_: return 'Attention, un disque est abîmé', 'Copie tes jeux et tes sauvegardes ailleurs dès maintenant, puis remplace ce disque.', ROUGE
    if attente: return 'Un travail est prévu', 'Il se fera tout seul au prochain redémarrage de Batocera.', CYAN
    if 'ERREURS' in S: return 'Des erreurs sont à réparer', 'Choisis la ligne « À réparer » : l\'outil te guide, et rien n\'est modifié sans ton accord.', ROUGE
    if 'À SURVEILLER' in E_: return 'À surveiller', 'Un disque commence à fatiguer. Garde une copie de tes jeux ailleurs.', JAUNE
    if 'À VÉRIFIER' in S: return 'Un contrôle est conseillé', 'Choisis la ligne « À contrôler », puis « Analyse complète ». Rien n\'est modifié.', JAUNE
    return 'Tout va bien', 'Rien à faire. Un contrôle tous les six mois suffit.', VERT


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

    def travail(self, t, boot):
        self.cadre(t.titre)
        x, L = self.m, self.w - 2 * self.m; y = self.px(120)
        dw = L // len(t.etapes)
        for i, e in enumerate(t.etapes):
            fait = i < t.n or t.fini and t.verdict not in ('echec', 'annule'); c = VERT if fait else CYAN if i == t.n else GRIS
            r = self.px(16); cy = y + r
            self.pg.draw.circle(self.s, c, (x + i * dw + r, cy), r, 0 if fait or i == t.n else self.px(2))
            n = self.police(18).render(str(i + 1), True, FOND if fait or i == t.n else GRIS); self.s.blit(n, n.get_rect(center=(x + i * dw + r, cy)))
            self.txt(e, x + i * dw + 2 * r + self.px(10), y + self.px(4), 20, BLANC if i == t.n or fait else GRIS, large=dw - 2 * r - self.px(20))
        y += self.px(70); self.boite(x, y, L, self.px(190), CARTE)
        self.txt(t.phase, x + self.px(28), y + self.px(24), 26, large=L - self.px(220))
        self.txt('%d %%' % t.pct, x + L - self.px(28), y + self.px(16), 40, CYAN, droite=True)
        self.barre(x + self.px(28), y + self.px(88), L - self.px(56), self.px(26), t.pct / 100, CYAN)
        ec = time.time() - t.t_etape
        self.txt('Temps écoulé : ' + duree(time.time() - t.debut), x + self.px(28), y + self.px(136), 20, GRIS)
        if 5 <= t.pct < 100 and ec > 5: self.txt('Fin de l\'étape dans environ ' + duree(ec * (100 - t.pct) / t.pct), x + L - self.px(28), y + self.px(136), 20, GRIS, droite=True)
        y += self.px(214); bas = self.h - self.px(100); lh = self.px(26); n = max(1, (bas - y) // lh)
        for l in t.log[-n:]: self.txt(l.strip().replace('\t', ' '), x, y, 16, GRIS, large=L); y += lh
        if boot: self.txt('NE COUPE PAS LE COURANT. Batocera démarrera toute seule à la fin.', x, self.h - self.px(56), 22, JAUNE)
        else: self.txt('Retour : annuler (l\'analyse rapide ne modifie rien)' if len(t.etapes) == 1 else 'Ne débranche pas le disque pendant l\'opération.', x, self.h - self.px(44), 18, GRIS)

    def resultat(self, t, y0=120):
        n, c = VERDICT[t.verdict]; x, L = self.m, self.w - 2 * self.m; y = self.px(y0)
        self.boite(x, y, L, self.px(170), CARTE); self.pg.draw.rect(self.s, c, (x, y + self.px(14), self.px(6), self.px(142)))
        self.txt(n, x + self.px(32), y + self.px(24), 36, c); self.para(t.message, x + self.px(32), y + self.px(84), 22, BLANC, L - self.px(64))
        return y + self.px(190)


# ---------- mode demarrage ----------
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


class Fb:
    """Ecrit l'image dans le tampon d'ecran. Une panne d'affichage n'arrete jamais le travail."""
    def __init__(self):
        self.t = None
        try:
            os.environ['SDL_VIDEODRIVER'] = 'dummy'; os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = '1'
            import pygame as pg
            d = E('T_FB', '/sys/class/graphics/fb0'); self.dev = E('T_FBDEV', '/dev/fb0')
            w, h = map(int, rd(d + '/virtual_size').split(',')); self.st = int(rd(d + '/stride') or w * 4)
            if rd(d + '/bits_per_pixel') != '32': return
            pg.font.init(); self.surf = pg.Surface((w, h), 0, 32, (0xff0000, 0xff00, 0xff, 0)); self.t = Toile(pg, self.surf)
        except Exception as e: print('affichage indisponible :', e)

    def montrer(self, f):
        if not self.t: return
        try:
            f(self.t); b = self.surf.get_buffer().raw; p = self.surf.get_pitch()
            if p != self.st: b = b''.join(b[i:i + min(p, self.st)].ljust(self.st, b'\0') for i in range(0, len(b), p))
            with open(self.dev, 'r+b', buffering=0) as o: o.write(b)
        except Exception as e: print('affichage :', e); self.t = None


def boot():
    if (load(JOB, None) or {}).get('genre') == 'agrandir': return boot_agrandir()
    with BootRW():
        os.replace(HOOK, DIR + '/preshare-execute.txt')  # retire AVANT le travail : jamais de boucle
        j = load(JOB, None)
        if not j or os.path.exists(HOOK): return
        os.replace(JOB, DIR + '/travail-execute.json')
        dev = ''
        for _ in range(20):
            dev = sh('blkid', '-t', 'UUID=' + j['uuid'], '-o', 'device')[1].split('\n')[0].strip()
            if dev.startswith('/'): break
            time.sleep(1)
        if not dev.startswith('/'): return put(REP, 'Partition introuvable, rien fait.\n')
        t = creer(j['genre'], dev, True, j.get('plan'), j.get('coupable')); fb = Fb(); t.fil.start()
        while t.fil.is_alive(): fb.montrer(lambda c: c.travail(t, True)); t.fil.join(0.4)
        def fin(c): c.cadre(t.titre); y = c.resultat(t); c.txt('Démarrage de Batocera…', c.m, y + c.px(10), 22, GRIS)
        fb.montrer(fin)
    enregistrer(t, j['uuid'], public=False)
    time.sleep(float(E('T_PAUSE', '5')))


# ---------- interface ----------
class App:
    def __init__(self):
        os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = '1'
        import pygame as pg
        self.pg = pg; pg.display.init(); pg.font.init(); pg.joystick.init()
        t = E('T_SIZE'); self.ec = pg.display.set_mode(tuple(map(int, t.split('x'))) if t else (0, 0), 0 if t else pg.FULLSCREEN)
        pg.display.set_caption('Partitions'); pg.mouse.set_visible(False)
        self.man = Manettes(pg); self.c = Toile(pg, self.ec); self.c.inverse = self.man.inverse; self.page = 8
        self.vue, self.sel, self.p, self.t, self.haut, self.msg, self.go = 'accueil', 0, None, None, 0, '', True
        self.confirme = None; publier(); self.relire()

    def relire(self):
        self.parts = partitions(); self.disques = {}; self.plan = None
        for p in self.parts:
            if p['disque'] not in self.disques: self.disques[p['disque']] = {'modele': p.get('modele', ''), **smart(p['disque'])}
        if self.p: self.p = next((q for q in self.parts if q['dev'] == self.p['dev']), None)
        self.attente = en_attente(); self.phys = erreurs_physiques()

    # actions possibles : (texte, explication, action ou None si bloquee)
    def actions(self):
        if self.vue == 'accueil':
            a = [(p['dev'], '', lambda p=p: self.ouvrir(p)) for p in self.parts]
            if self.attente: a.append(('Annuler le travail prévu au redémarrage', '', self.annuler))
            return a + [('Quitter', '', self.quitter)]
        if self.vue == 'detail':
            p, r = self.p, self.p['res'] or {}; a = []
            if p['ext']:
                a.append(('Analyse rapide', 'Tout de suite, sans rien modifier. Résultat indicatif.', self.rapide))
                a.append(('Analyse complète', 'Redémarre la Batocera, puis contrôle avant l\'ouverture. Aucune réparation.' if p['montee'] else 'Partition libre : contrôle immédiat, sans réparation.', self.complete))
                b = self.blocage(p, r)
                a.append(('Réparer', b or self.resume(p, r), None if b else self.demander))
                if p['systeme']:
                    try: g = plan_agrandir(p['dev'], p['disque']) if self.plan is None else self.plan
                    except (Refus, OSError) as e: g = str(e)
                    self.plan = g; b = g if isinstance(g, str) else self.garde(p)
                    a.append(('Agrandir l\'espace des jeux', ('Impossible : ' + b + '.' if isinstance(g, str) else b) if b else '%s inutilisés à récupérer, sans effacer tes jeux.' % octets(g['gain']), None if b else self.demander_agr))
            a.append(('Dernier rapport', 'Texte complet du dernier contrôle.', self.rapport if os.path.exists(REP) else None))
            return a + [('Retour', '', self.retour)]
        if self.vue == 'confirme': return [('NON, revenir', '', self.retour), ('OUI, réparer maintenant', '', self.lancer_rep)]
        if self.vue == 'agrandir': return [('NON, revenir', '', self.retour), ('OUI, agrandir maintenant', '', self.lancer_agr)]
        if self.vue == 'resultat': return [('Voir le rapport', '', self.rapport), ('Continuer', '', self.apres)]
        if self.vue == 'message': return [('Continuer', '', self.apres)]
        return []

    def garde(self, p):
        d = self.disques.get(p['disque'], {}).get('etat')
        if d in ('EN PANNE', 'EN DANGER') or self.phys: return 'Bloqué : le disque montre des défauts. Copie tes fichiers et change-le.'
        if self.attente: return 'Bloqué : un travail est déjà prévu au redémarrage.'
        if p['statut'] == 'ERREURS': return 'Bloqué : répare d\'abord cette partition.'
        if batterie(): return 'Bloqué : branche l\'ordinateur sur le secteur.'
        return ''

    def demander_agr(self): self.vue, self.sel = 'agrandir', 0

    def lancer_agr(self):
        try: programmer_agrandir(self.p, plan_agrandir(self.p['dev'], self.p['disque']))
        except (Refus, OSError) as e: return self.dire('Impossible de préparer le travail : %s.\nRien n\'a été modifié.' % e)
        self.partir()

    def blocage(self, p, r):
        d = self.disques.get(p['disque'], {}).get('etat')
        if d in ('EN PANNE', 'EN DANGER'): return 'Bloqué : le disque est physiquement abîmé. Copie tes fichiers et change-le.'
        if self.phys: return 'Bloqué : le disque renvoie des erreurs de lecture. Copie d\'abord tes fichiers.'
        if self.attente: return 'Bloqué : un travail est déjà prévu au redémarrage.'
        if r.get('verdict') == 'complexe': return 'Bloqué : cas trop complexe pour une réparation automatique.'
        if r.get('verdict') in ('saine', 'reparee') and not p['erreurs']: return 'Rien à réparer.'
        if r.get('verdict') != 'erreurs' or not r.get('plan'): return 'Lance d\'abord une analyse complète.'
        if time.time() - r['date'] > VALIDE: return 'Analyse trop ancienne : refais une analyse complète.'
        return ''

    def resume(self, p, r):
        return ('Retire le fichier abîmé : ' + os.path.basename(r['coupable']['nom'])) if r['plan'] == 'cible' else 'Corrige les erreurs trouvées par l\'analyse.'

    def ouvrir(self, p): self.p, self.vue, self.sel = p, 'detail', 0
    def quitter(self): self.go = False
    def rapport(self): self.avant, self.vue, self.haut = self.vue, 'rapport', 0; self.lignes = rd(REP).splitlines() or ['Rapport vide.']
    def apres(self): self.relire(); self.vue, self.sel = ('detail' if self.p else 'accueil'), 0

    def retour(self):
        if self.vue == 'travail': return self.stop()
        if self.vue == 'rapport': self.vue = self.avant
        elif self.vue in ('resultat', 'message'): self.apres()
        elif self.vue in ('confirme', 'agrandir'): self.vue, self.sel = 'detail', 0
        elif self.vue == 'detail': self.vue, self.sel, self.p = 'accueil', 0, None

    def stop(self):
        t = self.t
        if t and t.proc and len(t.etapes) == 1: t.annule = True; t.proc.terminate()

    def dire(self, m): self.msg, self.vue, self.sel = m, 'message', 0

    def demarrer(self, *a, **k): self.t = creer(*a, **k); self.vue = 'travail'; self.t.fil.start()
    def rapide(self): self.demarrer('analyse', self.p['dev'], complete=False)

    def complete(self):
        if not self.p['montee']: return self.demarrer('analyse', self.p['dev'])
        self.redemarrer('analyse')

    def demander(self): self.vue, self.sel = 'confirme', 0

    def lancer_rep(self):
        r = self.p['res']
        if self.p['montee']: self.redemarrer('reparation', r['plan'], r.get('coupable'))
        else: self.demarrer('reparation', self.p['dev'], plan=r['plan'], k=r.get('coupable'))

    def redemarrer(self, genre, plan=None, k=None):
        try: programmer(genre, self.p, plan, k)
        except OSError as e: return self.dire('Impossible de préparer le travail : %s.\nRien n\'a été modifié.' % e)
        self.partir()

    def partir(self):
        self.vue = 'depart'; self.dessiner(); self.pg.display.flip(); time.sleep(float(E('T_PAUSE', '4')))
        sh('reboot'); self.go = False

    def annuler(self):
        try: deprogrammer(); self.relire(); self.sel = 0
        except OSError as e: self.dire('Annulation impossible : %s' % e)

    def action(self, a):
        if a == 'retour': return self.retour()
        if self.vue == 'rapport':
            if a in ('gauche', 'droite'): self.haut = max(0, min(self.haut + (-self.page if a == 'gauche' else self.page), len(self.lignes) - self.page))
            if a in ('haut', 'bas'): self.haut = max(0, min(self.haut + (-6 if a == 'haut' else 6), max(0, len(self.lignes) - self.page)))
            return
        A = self.actions()
        if not A: return
        if a == 'haut': self.sel = (self.sel - 1) % len(A)
        elif a == 'bas': self.sel = (self.sel + 1) % len(A)
        elif a == 'ok' and A[self.sel][2]: A[self.sel][2]()

    def evenement(self, e):
        if e.type == self.pg.QUIT: self.go = False
        a = self.man.lire(e)
        if a: self.action(a)

    # ----- ecrans -----
    def dessiner(self):
        c = self.c; x, L = c.m, c.w - 2 * c.m; aide = 'Haut / Bas : choisir     Bouton du bas ou Entrée : valider     Bouton de droite ou Échap : retour'
        if self.vue == 'travail': return c.travail(self.t, False)
        A = self.actions()
        if self.vue == 'accueil':
            c.cadre('Partitions', aide); y = c.px(104); t, m, k = verdict(self.parts, self.disques, self.attente)
            c.boite(x, y, L, c.px(92), CARTE); self.pg.draw.rect(self.ec, k, (x, y + c.px(12), c.px(6), c.px(68))); c.txt(t, x + c.px(24), y + c.px(12), 28, k, large=L - c.px(48)); c.txt(m, x + c.px(24), y + c.px(56), 19, large=L - c.px(48)); y += c.px(112)
            for d, s in self.disques.items():
                c.txt('%s  %s' % (d, s['modele']), x, y, 20, GRIS, large=L // 3)
                c.txt(s['texte'], x + L // 3 + c.px(10), y, 20, GRIS, large=L // 2 - c.px(60))
                c.badge(MOTS.get(s['etat'], 'DISQUE ' + s['etat']), x + L, y - c.px(5), COUL.get(s['etat'], GRIS)); y += c.px(44)
            y += c.px(6); n = len(self.parts); extra = len(A) - n
            dispo = c.h - c.px(64) - y - extra * c.px(56); vis = max(1, min(n, dispo // c.px(108)))
            deb = max(0, min(min(self.sel, n - 1) - vis + 1, n - vis))
            for i in range(deb, min(n, deb + vis)):
                p = self.parts[i]; c.boite(x, y, L, c.px(96), CARTE2 if i == self.sel else CARTE, ROSE if i == self.sel else None)
                nom = 'Jeux et sauvegardes' if p['systeme'] else 'Système Batocera' if BOOT in p['montee'] else p['nom'] or 'Sans nom'
                r = c.txt(nom, x + c.px(24), y + c.px(14), 26, large=L // 2)
                c.txt('%s  ·  %s  ·  %s' % (os.path.basename(p['dev']), p['type'] or 'format inconnu', octets(p['taille'])), r.right + c.px(18), y + c.px(19), 18, GRIS)
                c.badge(MOTS.get(p['statut'], p['statut']), x + L - c.px(22), y + c.px(14), COUL.get(p['statut'], GRIS))
                c.txt(p['detail'], x + L - c.px(24), y + c.px(60), 18, GRIS, droite=True)
                if p['utilise'] is not None:
                    c.barre(x + c.px(24), y + c.px(66), L // 3, c.px(12), p['utilise'], CYAN)
                    c.txt('%d %% utilisés' % (p['utilise'] * 100), x + c.px(38) + L // 3, y + c.px(60), 18, GRIS)
                y += c.px(108)
            self.liste(A[n:], x, y, L, self.sel - n, 56)
        elif self.vue == 'detail':
            p, r = self.p, self.p['res']; nom = 'Jeux et sauvegardes' if p['systeme'] else p['nom'] or p['dev']
            c.cadre(nom, aide); c.badge(MOTS.get(p['statut'], p['statut']), x + L, c.px(38), COUL.get(p['statut'], GRIS)); y = c.px(112)
            c.txt('%s  ·  %s  ·  %s  ·  %s' % (p['dev'], p['type'], octets(p['taille']), 'en service' if p['montee'] else 'libre'), x, y, 20, GRIS); y += c.px(38)
            if r: y = c.para('%s : %s' % (quand(r['date']), r['message']), x, y, 22, BLANC, L) + c.px(6)
            else: c.txt(p['detail'], x, y, 22); y += c.px(40)
            self.liste(A, x, y + c.px(8), L, self.sel, 84)
        elif self.vue == 'confirme':
            p, r = self.p, self.p['res']; c.cadre('Confirmer la réparation', aide)
            t = self.resume(p, r) + '.\n'
            if r['plan'] == 'cible': t += 'Ce fichier sera perdu : il faudra le recopier. Les autres fichiers ne sont pas touchés.\n'
            else: t += 'Des fichiers déjà abîmés peuvent être perdus ou placés dans le dossier lost+found.\n'
            t += 'Une réparation ne s\'annule pas. As-tu copié ailleurs ce que tu ne veux pas perdre ?\n'
            t += 'La Batocera va redémarrer. Ne coupe pas le courant.' if p['montee'] else 'Ne débranche pas le disque pendant l\'opération.'
            y = c.para(t, x, c.px(120), 24, BLANC, L); self.liste(A, x, y + c.px(24), L, self.sel, 64)
        elif self.vue == 'agrandir':
            g = self.plan; c.cadre('Agrandir l\'espace des jeux', aide); t = 'Espace des jeux : %s, puis %s.\n' % (octets(g.get('espace', g['taille'])), octets(g.get('espace', g['taille']) + g['gain']))
            if g['decal']: t += 'Partition système : %s, puis %s. De quoi garder de la place pour les mises à jour.\n' % (octets(g['sys_avant']), octets(g['sys_apres']))
            t += 'Tous tes jeux sont déplacés puis relus : compte %s. La machine redémarre deux fois.\n' % ('de %d à %d heures' % (max(1, g['taille'] // (300 * GIO)), max(2, -(-g['taille'] // (100 * GIO)))) if g['taille'] > 90 * GIO else 'une heure ou moins') if g['decal'] else 'C\'est l\'affaire de quelques minutes. La machine redémarre deux fois.\n'
            t += 'Une coupure de courant n\'abîme rien : le travail reprend tout seul. Ne coupe quand même pas la machine.\n'
            t += 'Aucun outil ne protège d\'un disque qui tombe en panne : as-tu une copie de ce que tu ne veux pas perdre ?'
            y = c.para(t, x, c.px(112), 23, BLANC, L); self.liste(A, x, y + c.px(20), L, self.sel, 64)
        elif self.vue == 'resultat':
            c.cadre(self.t.titre, aide); self.liste(A, x, c.resultat(self.t), L, self.sel, 64)
        elif self.vue == 'message':
            c.cadre('Information', aide); y = c.para(self.msg, x, c.px(120), 24, BLANC, L); self.liste(A, x, y + c.px(24), L, self.sel, 64)
        elif self.vue == 'depart':
            c.cadre('Redémarrage'); c.para('Le travail commence au redémarrage, avec sa progression à l\'écran.\nNe coupe pas le courant. Batocera revient toute seule, puis rouvre cet outil pour voir le résultat.', x, c.px(130), 26, BLANC, L)
        elif self.vue == 'rapport':
            c.cadre('Dernier rapport', 'Haut / Bas : défiler     Gauche / Droite : page     Bouton de droite ou Échap : retour'); y = c.px(112); lh = c.px(27)
            n = self.page = (c.h - c.px(60) - y) // lh
            for l in self.lignes[self.haut:self.haut + n]: c.txt(l.replace('\t', '    '), x, y, 17, ROSE if 'RÉSULTAT' in l else BLANC, large=L); y += lh
            c.txt('%d / %d' % (min(self.haut + n, len(self.lignes)), len(self.lignes)), x + L, c.px(48), 18, GRIS, droite=True)

    def liste(self, A, x, y, L, sel, h):
        c = self.c
        for i, (t, ex, f) in enumerate(A):
            hh = h if ex else min(h, 56); c.boite(x, y, L, c.px(hh - 8), CARTE2 if i == sel else CARTE, ROSE if i == sel else None)
            c.txt(t, x + c.px(24), y + c.px(11), 23, BLANC if f else GRIS)
            if ex: c.txt(ex, x + c.px(24), y + c.px(43), 18, GRIS if f else JAUNE, large=L - c.px(48))
            y += c.px(hh)

    def tour(self):
        for e in self.pg.event.get(): self.evenement(e)
        a = self.man.repeter()
        if a: self.action(a)
        if self.vue == 'travail' and not self.t.fil.is_alive():
            if self.t.verdict not in ('annule',):
                try: enregistrer(self.t, self.p['uuid'])
                except OSError as e: self.t.note('Rapport non enregistré : %s' % e)
            self.vue, self.sel = 'resultat', 1
        self.dessiner(); self.pg.display.flip()

    def boucle(self):
        h = self.pg.time.Clock()
        while self.go: self.tour(); h.tick(20)
        self.pg.quit()


if __name__ == '__main__':
    if sys.argv[1:] == ['boot']: boot()
    else: App().boucle()
