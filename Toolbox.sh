#!/bin/bash
# Toolbox LE CED pour Batocera 2.1 (Modif 096) - installe des outils pour Batocera, a la manette
# A deposer dans /userdata/roms/ports (partage reseau : share\roms\ports), puis a lancer depuis "Ports".
export DISPLAY="${DISPLAY:-:0}"
D=/userdata/system/toolbox-ced; mkdir -p "$D"
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0")
tail -n "+$N" "$0" > "$D/toolbox.py.tmp" && mv "$D/toolbox.py.tmp" "$D/toolbox.py"
exec python3 "$D/toolbox.py" > "$D/journal.log" 2>&1
#__PYTHON__
# Toolbox LE CED pour Batocera - Modif 077 : installe et met a jour les outils publies sur GitHub
import hashlib, json, os, re, shutil, signal, subprocess, threading, time, urllib.request
import xml.etree.ElementTree as ET
from urllib.parse import quote
VERSION = '2.1'
E = os.environ.get
BASE = E('TOOLBOX_BASE', 'https://raw.githubusercontent.com/batobox80/toolbox-ced/main')
SORTIES = E('TOOLBOX_SORTIES', '' if E('TOOLBOX_BASE') else 'https://github.com/batobox80/toolbox-ced/releases/download')   # GitHub y compte les telechargements, sans rien savoir des gens
RACINE = E('T_RACINE', '/userdata'); PORTS = RACINE + '/roms/ports'; D = RACINE + '/system/toolbox-ced'
MOI = 'Toolbox LE CED.sh'; PROGRES = E('T_PROG', '/tmp/ipixel-dmd.progres'); PANNEAU = RACINE + '/system/ipixel-dmd'
ETAPE = E('T_ETAPE', '/tmp/toolbox-ced.etape'); RESTE = D + '/a-terminer.json'   # ce que dit l'outil pendant son installation ; outils poses mais pas finis


class Souci(Exception): pass


def telecharger(chemin, suivi=None, stop=None, maxi=60 << 20):
    """trois essais : une coupure du Wi-Fi ne fait pas tout rater"""
    for k in (2, 1, 0):
        try: return telecharger1(chemin, suivi, stop, maxi)
        except Souci as e:
            if not k or not getattr(e, 'reseau', False) or stop and stop(): raise
            time.sleep(E('T_RACINE') and .05 or 3)


def telecharger1(chemin, suivi=None, stop=None, maxi=60 << 20, base=None):
    """fichier du depot GitHub, en memoire"""
    try:
        r = urllib.request.Request((base or BASE) + '/' + quote(chemin), headers={'User-Agent': 'Toolbox-LE-CED/' + VERSION, 'Cache-Control': 'no-cache'})
        with urllib.request.urlopen(r, timeout=15) as f:
            n = int(f.headers.get('Content-Length') or 0); L = []; q = 0
            while b := f.read(16384):
                if stop and stop(): raise Souci('Annulé.')
                L.append(b); q += len(b)
                if q > maxi: raise Souci('Fichier trop gros : ' + chemin)
                if suivi: suivi(q / n if n else 0)
        return b''.join(L)
    except (OSError, ValueError) as e:
        print(chemin, repr(e), flush=True)
        x = Souci('« %s » est introuvable sur GitHub.' % chemin if getattr(e, 'code', 0) == 404 else 'Pas d\'accès à GitHub. Vérifie la connexion Internet.'); x.reseau = getattr(e, 'code', 0) != 404; raise x


def compte(o, suivi, stop):
    """fichier pris la ou GitHub compte les telechargements ; None s'il n'y est pas ou s'il differe : le depot prend le relais"""
    if not SORTIES or not o.get('compteur'): return None
    try: b = telecharger1(o['compteur'], suivi, stop, base=SORTIES)
    except Souci:
        if stop and stop(): raise
        return None
    return b if empreinte(b) == o['compteur_empreinte'] else None


def tout(o, suivi, stop):
    """le fichier d'un outil ; un gros fichier est publie en plusieurs morceaux, recolles ici"""
    n = int(o.get('morceaux') or 0); un = compte(o, (lambda x: suivi(x / n)) if n else suivi, stop)
    if n and un: return un + b''.join(telecharger('outils/%s/%d.bin' % (o['id'], i + 1), lambda x, i=i: suivi((i + x) / n), stop) for i in range(1, n))
    if un: return un
    if not n: return telecharger('outils/' + o['fichier'] if not o.get('moi') else o['fichier'], suivi, stop)
    return b''.join(telecharger('outils/%s/%d.bin' % (o['id'], i + 1), lambda x, i=i: suivi((i + x) / n), stop) for i in range(n))


def empreinte(b): return hashlib.sha256(b).hexdigest()


def poser(p, b):
    """ecriture complete ou rien : une coupure ne laisse pas un outil abime"""
    t = p + '.nouveau'
    with open(t, 'wb') as f: f.write(b); f.flush(); os.fsync(f.fileno())
    os.chmod(t, 0o755); os.replace(t, p)


def version_batocera():
    """numero de version ; 0 si inconnu : on ne bloque rien"""
    try: v = E('T_BAT') or open('/usr/share/batocera/batocera.version').read()
    except OSError: v = ''
    m = re.match(r'\s*(\d+)', v); return int(m[1]) if m else 0
VERSION_BAT = version_batocera()


def lire_catalogue():
    c = json.loads(telecharger('catalogue.json', maxi=1 << 20)); L = []
    for o in [{**c['toolbox'], 'moi': True}] + c['outils']:
        if os.path.basename(o['fichier']) != o['fichier'] or not o['fichier'].endswith('.sh') or len(o['empreinte']) != 64 or not re.fullmatch(r'[\w-]+', o['id']): raise Souci('Le catalogue de la Toolbox est abîmé.')
        o['cible'] = PORTS + '/' + (MOI if o.get('moi') else o['fichier'])
        o['non'] = 'PC 64 bits seulement' if o.get('pc64') and os.uname().machine != 'x86_64' else 'Batocera %d ou plus' % o['mini'] if 0 < VERSION_BAT < o.get('mini', 0) else ''
        if not o.get('moi') or etat(o) == 1: L.append(o)
    return L


def nombres(v): return [int(x) for x in re.findall(r'\d+', str(v))]


def version_posee(b):
    """version ecrite en tete d'un outil deja la"""
    m = re.search(rb'^# [^\n]*?(?:pour Batocera|Partitions) (\d+(?:\.\d+)+)', b[:3000], re.M); return m[1].decode() if m else ''


def reste():
    try:
        with open(RESTE) as f: return set(json.load(f))
    except (OSError, ValueError, TypeError): return set()


def noter_reste(i, oui):
    L = reste(); L = L | {i} if oui else L - {i}
    try: os.makedirs(D, exist_ok=True); poser(RESTE, json.dumps(sorted(L)).encode())
    except OSError as e: print(repr(e), flush=True)


def etat(o):
    """0 pas installe, 1 mise a jour, 2 a jour, 3 plus recent que GitHub (on n'y touche pas), 4 pose mais pas termine"""
    try:
        with open(o['cible'], 'rb') as f: b = f.read()
    except OSError: return 0
    if empreinte(b) != o['empreinte']: return 3 if nombres(version_posee(b)) > nombres(o['version']) else 1
    return 4 if o['id'] in reste() else 2


def fiche(o, image):
    """nom, texte et image dans la categorie Ports"""
    p = PORTS + '/gamelist.xml'; k = './' + os.path.basename(o['cible'])
    try: R = ET.parse(p).getroot()
    except FileNotFoundError: R = ET.Element('gameList')
    except (OSError, ET.ParseError): return   # liste illisible : on n'y touche pas
    g = next((g for g in R.findall('game') if g.findtext('path') == k), None)
    if g is None: g = ET.SubElement(R, 'game'); ET.SubElement(g, 'path').text = k
    V = {'name': o['nom'], 'desc': o.get('desc') or o['texte']}
    if image: os.makedirs(PORTS + '/images', exist_ok=True); V['image'] = './images/toolbox-ced-%s.png' % o['id']; poser(PORTS + V['image'][1:], image); os.chmod(PORTS + V['image'][1:], 0o644)
    for t, v in V.items():
        x = g.find(t)
        if x is None: x = ET.SubElement(g, t)
        x.text = v
    ET.indent(R)
    with open(p + '.nouveau', 'w', encoding='utf-8') as f: f.write('<?xml version="1.0"?>\n' + ET.tostring(R, encoding='unicode') + '\n')
    os.replace(p + '.nouveau', p)


def panneau(pct, fin='marche'):
    if not os.path.isdir(PANNEAU): return
    try:
        with open(PROGRES + '.t', 'w') as f: json.dump({'titre': 'INSTALLE', 'pct': pct, 'etat': fin, 'mode': 'continu'}, f)
        os.replace(PROGRES + '.t', PROGRES)
    except OSError: pass


RECHARGE = r'''sleep 3; for _ in $(seq 1800); do pgrep -f bin/[e]mulatorlauncher >/dev/null || break; sleep 2; done
curl -s -m 60 http://localhost:1234/reloadgames; sleep 12; S=$(curl -s -m 10 http://localhost:1234/systems); [ -n "$S" ] || exit 0; C=/userdata/system/configs/emulationstation
for i in radios80 jukebox; do echo "$S" | grep -q "\"$i\"" && LA=1 || LA=0; [ -e $C/es_systems_$i.cfg ] && VEUT=1 || VEUT=0; [ $LA = $VEUT ] || R=1; done
[ -z "$R" ] || pgrep -f bin/[e]mulatorlauncher >/dev/null || batocera-es-swissknife --restart'''   # une console neuve qui n'apparait pas : le menu redemarre


# ---------- interface ----------
FOND, CARTE, CARTE2, BLANC, GRIS = (18, 14, 34), (36, 28, 62), (62, 40, 104), (244, 240, 255), (169, 159, 200)
ROSE, CYAN, JAUNE, VERT, ROUGE = (255, 92, 172), (72, 220, 232), (255, 206, 92), (96, 230, 150), (255, 104, 104)
ETATS = (('Pas installé', GRIS), ('Mise à jour', JAUNE), ('À jour', VERT), ('À jour', VERT), ('À terminer', JAUNE))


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



class App:
    def __init__(self):
        os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = '1'
        self.go = True; self.err = ''; self.sel = self.bout = self.haut = 0; self.bas = False; self.O = []; self.v = []; self.coches = set(); self.img = {}; self.vues = {}; self.change = False; self.ouvrir()
        self.charger()

    def ouvrir(self):
        import pygame as pg
        self.pg = pg; pg.display.init(); pg.font.init(); pg.joystick.init(); self.vues = {}; self.man = Manettes(pg)
        t = E('T_SIZE'); self.ec = pg.display.set_mode(tuple(map(int, t.split('x'))) if t else (0, 0), 0 if t else pg.FULLSCREEN)
        pg.display.set_caption('Toolbox LE CED'); pg.mouse.set_visible(False); self.c = Toile(pg, self.ec); self.c.inverse = self.man.inverse

    def charger(self):
        self.vue = 'attente'; self.res = None; self.err = ''
        def g():
            try: self.res = lire_catalogue()
            except Souci as e: self.res = str(e)
            except Exception as e: print(repr(e), flush=True); self.res = 'Le catalogue de la Toolbox est illisible.'
        threading.Thread(target=g, daemon=True).start()

    def images(self):
        """cache d'images : une par version d'outil"""
        os.makedirs(D + '/images', exist_ok=True)
        for o in self.O:
            p = '%s/images/%s-%s.png' % (D, o['id'], o['empreinte'][:8])
            try:
                if not os.path.exists(p): b = telecharger(o['image'], maxi=4 << 20); poser(p, b)
                with open(p, 'rb') as f: self.img[o['id']] = f.read()
            except (Souci, OSError): pass
        bons = {'%s-%s.png' % (o['id'], o['empreinte'][:8]) for o in self.O}
        for n in os.listdir(D + '/images'):   # images des anciennes versions
            if n not in bons and re.fullmatch(r'[\w-]+-[0-9a-f]{8}\.png', n): os.remove(D + '/images/' + n)
        try:   # la Toolbox elle-meme : image et texte dans Ports, une seule fois
            if os.path.exists(PORTS + '/' + MOI) and not os.path.exists(PORTS + '/images/toolbox-ced-toolbox.png'):
                fiche({'cible': PORTS + '/' + MOI, 'id': 'toolbox', 'nom': 'Toolbox LE CED', 'texte': 'Installe et met à jour les outils LE CED, à la manette.'}, telecharger('images/toolbox.png', maxi=4 << 20)); self.change = True
        except (Souci, OSError) as e: print(repr(e), flush=True)

    def recu(self):
        if isinstance(self.res, str): self.vue = 'panne'; self.err = self.res
        else:
            self.O = self.res; self.v = [etat(o) for o in self.O]; self.coches = self.a_jour(); self.vue = 'liste'; self.sel = 0; self.bas = False
            threading.Thread(target=self.images, daemon=True).start()
            if self.neuf(): self.bas = True; self.bout = 1   # « Tout installer » deja choisi
        self.res = None

    # ----- installation
    def installer(self):
        L = [i for i in range(len(self.O)) if i in self.coches]
        if not L: self.err = 'Coche au moins un outil.'; return
        self.file = [[i, 'En attente', GRIS] for i in L]; self.rang = 0; self.part = 0.; self.stop = False; self.vue = 'install'; self.err = ''; self.fait = False; self.sel_fin = 0; self.deja = {i for i in L if self.v[i] in (1, 2, 3)}; self.afaire = set(); self.restes = reste(); self.sorte = 'dl'; self.dit = ''
        def g():
            for n, f in enumerate(self.file):
                self.rang, self.part = n, 0.; o = self.O[f[0]]; f[1:] = 'En cours', CYAN
                try:
                    if self.stop: raise Souci('Annulé.')
                    self.place(o); self.sorte = 'dl'; b = tout(o, lambda x: setattr(self, 'part', x), lambda: self.stop)
                    if empreinte(b) != o['empreinte']: raise Souci('Fichier abîmé ou en cours de publication. Réessaie dans quelques minutes.')
                    os.makedirs(PORTS, exist_ok=True); poser(o['cible'], b); self.change = True
                    try: fiche(o, self.img.get(o['id']))
                    except OSError as e: print(repr(e), flush=True)
                    if o.get('direct') or o.get('auto') and f[0] in self.deja:   # l'outil termine tout seul, sans question
                        f[1:] = o.get('attente') or 'Mise à jour…', CYAN; self.part = 1.; self.sorte = 'pose'; noter_reste(o['id'], True)
                        ok, dit = self.terminer(o, f[0] in self.deja and o['id'] not in self.restes)
                        if self.stop: raise Souci('Annulé avant la fin : à terminer plus tard.')
                        if not ok: self.afaire.add(f[0]); raise Souci('Pas terminé. ' + (dit or 'Ouvre-le pour voir ce qui manque.'))
                        noter_reste(o['id'], False)
                    f[1:] = 'Installé', VERT
                except Souci as e: f[1:] = str(e), GRIS if self.stop else ROUGE
                except OSError as e: f[1:] = 'Écriture impossible : %s' % e.strerror, ROUGE
            panneau(100, 'fini' if all(f[1] == 'Installé' for f in self.file) else 'arrete' if self.stop else 'erreur'); self.fait = True
        threading.Thread(target=g).start()

    def place(self, o):
        try: libre = shutil.disk_usage(RACINE).free
        except OSError: return
        if libre < 3 * int(o.get('taille') or 0) + (30 << 20): raise Souci('Disque plein : %d Mo libres. Fais de la place, puis recommence.' % (libre >> 20))

    def terminer(self, o, maj):
        """l'outil finit son installation tout seul ; ce qu'il dit est montre, et Annuler l'arrete vraiment"""
        try: os.remove(ETAPE)
        except OSError: pass
        self.dit = dit = ''; fin = time.time() + 2400
        try: p = subprocess.Popen(['/bin/bash', o['cible'], '--maj'] + ([] if maj else ['--installer']), stdin=subprocess.DEVNULL, env={**os.environ, 'TOOLBOX_CED': ETAPE}, start_new_session=True)
        except OSError as e: return False, str(e)
        while p.poll() is None:
            if self.stop or time.time() > fin:
                for s in (signal.SIGTERM, signal.SIGKILL):
                    try: os.killpg(p.pid, s); p.wait(8)
                    except ProcessLookupError: break
                    except subprocess.TimeoutExpired: continue
                    break
                return False, 'C\'était trop long.'
            time.sleep(.2); dit = self.lire_etape() or dit; self.dit = dit
        return p.returncode == 0, self.lire_etape() or dit

    def lire_etape(self):
        try:
            with open(ETAPE, encoding='utf-8') as f: return f.read(200).strip()
        except (OSError, ValueError): return ''

    def pct(self): return int(100 * (self.rang + self.part) / max(1, len(self.file)))

    def lancer(self, o):
        """ouvre l'outil, puis revient a la Toolbox"""
        if o.get('moi'): self.go = False; self.relance = True; return
        self.pg.quit(); print('ouvre', o['fichier'], flush=True); self.change = True   # l'outil a pu ajouter une console : liste relue en quittant
        subprocess.run(['/bin/bash', o['cible']], stdin=subprocess.DEVNULL); noter_reste(o['id'], False); self.ouvrir()
        self.v = [etat(o) for o in self.O]; self.pg.event.clear((self.pg.KEYDOWN, self.pg.JOYBUTTONDOWN, self.pg.JOYHATMOTION)); self.vue = 'liste'   # surtout pas l'annonce des manettes : elles ne repondraient plus

    # ----- actions
    def cocher(self, i):
        if self.O[i]['non']: self.err = 'Cet outil demande : %s.' % self.O[i]['non']; return
        self.coches ^= {i}

    def neuf(self): return not any(self.v)   # premiere visite : un seul bouton suffit
    def tout_installer(self): self.coches = self.tous(); self.installer()
    def tous(self): return {i for i, o in enumerate(self.O) if not o['non']}
    def a_jour(self): return {i for i, x in enumerate(self.v) if x in (1, 4) and not self.O[i]['non']}
    def tout_maj(self): self.coches = self.a_jour(); self.installer()
    def boutons(self): m = len(self.a_jour()); return [('Installer la sélection (%d)' % len(self.coches) if self.coches else 'Coche au moins un outil', self.installer), ('Tout mettre à jour (%d)' % m, self.tout_maj) if m else ('Tout installer', self.tout_installer) if self.neuf() else ('Tout décocher' if self.coches == self.tous() else 'Tout cocher', lambda: setattr(self, 'coches', set() if self.coches == self.tous() else self.tous())), ('Ouvrir', self.ouvrir_sel)]

    def ouvrir_sel(self):
        if self.v[self.sel]: self.lancer(self.O[self.sel])
        else: self.err = 'Installe d\'abord cet outil.'

    def finir(self): self.v = [etat(o) for o in self.O]; self.coches = self.a_jour(); self.vue = 'liste'; self.err = ''

    def action(self, a):
        if self.vue == 'attente': self.go = self.go and a != 'retour'; return
        if self.vue == 'panne':
            if a == 'retour': self.go = False
            elif a in ('ok', 'start'): self.charger()
        elif self.vue == 'install':
            if a in ('ok', 'retour'): self.stop = True   # l'outil en cours est arrete proprement
        elif self.vue == 'fini':
            P = self.prets(); n = len(P) + 1
            if a in ('haut', 'bas'): self.sel_fin = (self.sel_fin + (1 if a == 'bas' else -1)) % n
            elif a == 'retour': self.finir()
            elif a in ('ok', 'start'): self.lancer(P[self.sel_fin]) if self.sel_fin < len(P) else self.finir()
        elif self.vue == 'notes':
            if a in ('ok', 'retour', 'plus'): self.vue = 'liste'
        elif self.vue == 'liste':
            self.err = ''; n = len(self.O)
            if a == 'retour': self.go = False
            elif a == 'plus': self.vue = 'notes'
            elif a == 'start': self.installer()
            elif self.bas:
                if a in ('gauche', 'droite'): self.bout = (self.bout + (1 if a == 'droite' else -1)) % 3
                elif a == 'haut': self.bas = False
                elif a == 'bas': self.bas = False; self.sel = 0
                elif a == 'ok': self.boutons()[self.bout][1]()
            elif a == 'ok': self.cocher(self.sel)
            elif a == 'droite': self.bas = True; self.bout = 2 if self.v[self.sel] else 0   # raccourci : « Ouvrir » pour un outil deja installe
            elif a == 'haut':
                if self.sel: self.sel -= 1
                else: self.bas = True; self.bout = 0
            elif a == 'bas':
                if self.sel < n - 1: self.sel += 1
                else: self.bas = True; self.bout = 0

    def prets(self): return [self.O[f[0]] for f in self.file if f[1] == 'Installé']

    def evenement(self, e):
        if e.type == self.pg.QUIT: self.stop = True; self.go = False
        a = self.man.lire(e)
        if a: self.action(a)

    # ----- dessin
    def vignette(self, o, x, y, w, h):
        """image de l'outil, recadree par le haut ou le centre"""
        k = (o['id'], w, h)
        if k not in self.vues:
            if o['id'] not in self.img: return
            import io
            try: s = self.pg.image.load(io.BytesIO(self.img[o['id']]), 'a.png').convert()
            except self.pg.error: del self.img[o['id']]; return
            r = max(w / s.get_width(), h / s.get_height()); s = self.pg.transform.smoothscale(s, (int(s.get_width() * r + .99), int(s.get_height() * r + .99)))
            self.vues[k] = s.subsurface(((s.get_width() - w) // 2, int((s.get_height() - h) * o.get('cadrage', 0)), w, h))
        self.ec.blit(self.vues[k], (x, y))

    def bouton(self, t, x, y, w, on, k=BLANC): c = self.c; h = c.px(60); c.boite(x, y, w, h, CARTE2 if on else CARTE, ROSE if on else None); c.txt(t, x + w // 2, y + (h - c.police(20).get_linesize()) // 2, 20, k, centre=True, large=w - c.px(16))

    def dessiner(self):
        c = self.c; x, L, y = c.m, c.w - 2 * c.m, c.px(108)
        if self.vue == 'attente': c.cadre('Toolbox LE CED'); c.txt('Lecture du catalogue sur GitHub…', x, c.px(140), 24); c.barre(x, c.px(200), L, c.px(14), .15 + .7 * abs(time.time() % 2 - 1), CYAN); return
        if self.vue == 'panne': c.cadre('Toolbox LE CED', 'Bouton de droite ou Échap : quitter'); y = c.para(self.err, x, y, 24, JAUNE, L) + c.px(24); self.bouton('Réessayer', x, y, c.px(320), True); return
        if self.vue == 'liste': return self.des_liste(x, y, L)
        if self.vue == 'notes':
            o = self.O[self.sel]; c.cadre('%s %s : ce qui change' % (o['nom'], o['version']), 'Bouton de droite ou Échap : retour'); y += c.px(12)
            for n in o.get('notes') or ['Pas de note pour cette version.']: self.pg.draw.circle(self.ec, ROSE, (x + c.px(8), y + c.px(15)), c.px(5)); y = c.para(n, x + c.px(32), y, 22, BLANC, L - c.px(32)) + c.px(14)
            return
        if self.vue == 'install':
            c.cadre('Installation en cours'); p = self.pct(); X, w = x + c.px(28), L - c.px(56); c.boite(x, y, L, c.px(146), CARTE)
            c.txt(self.O[self.file[self.rang][0]]['nom'], X, y + c.px(20), 26); dl = self.sorte == 'dl'; c.txt('%d %%' % p if dl else 'Installation…', X + w, y + c.px(20), 26, CYAN, droite=True); c.barre(X, y + c.px(68), w, c.px(24), p / 100 if dl else .15 + .7 * abs(time.time() % 2 - 1), CYAN)
            c.txt('Téléchargement depuis GitHub, puis contrôle du fichier avant de l\'installer.' if self.sorte == 'dl' else self.dit or 'Installation…', X, y + c.px(106), 18, GRIS, large=w); self.des_file(x, y + c.px(162), L); self.bouton('Annuler', x, c.h - c.px(84), c.px(220), True); return
        P = self.prets(); n = len(self.file); c.cadre('C\'est prêt' if len(P) == n else 'Terminé, avec %d souci%s' % (n - len(P), 's' if n - len(P) > 1 else ''))
        y = c.para('Tes outils sont dans la catégorie Ports. RADIOS 80 et Jukebox ont leur console, visible quand tu quittes.' if P else 'Rien n\'est perdu : corrige ce qui manque, puis relance l\'installation.', x, y, 22, BLANC, L) + c.px(16)
        H = min(c.px(76), (c.h - c.px(96) - c.px(32) * (n - len(P)) - y) // max(1, len(P)) - c.px(8))
        for i, o in enumerate(P):
            on = i == self.sel_fin; h = H; c.boite(x, y, L, h, CARTE2 if on else CARTE, ROSE if on else None); c.txt(o['nom'], x + c.px(24), y + int(h * .12), 22); c.txt('La nouvelle version s\'ouvre.' if o.get('moi') else ('Ouvre-le pour terminer : il te dira ce qui manque.' if self.O.index(o) in self.afaire and o.get('direct') else 'Ouvre-le pour terminer la mise à jour.' if self.O.index(o) in self.afaire else 'Mis à jour, rien d\'autre à faire.') if self.O.index(o) in self.deja else 'Ouvre-le pour terminer : il te dira ce qui manque.' if self.O.index(o) in self.afaire else o['suite'], x + c.px(24), y + int(h * .55), 17, GRIS, large=L - c.px(240))
            c.boite(x + L - c.px(196), y + c.px(9), c.px(180), h - c.px(18), CYAN); c.txt('Ouvrir', x + L - c.px(106), y + (h - c.police(20).get_linesize()) // 2, 20, FOND, centre=True); y += h + c.px(8)
        for f in self.file:
            if f[1] != 'Installé': c.txt('%s : %s' % (self.O[f[0]]['nom'], f[1]), x, y, 19, JAUNE, large=L); y += c.px(32)
        self.bouton('Retour à la Toolbox', x, c.h - c.px(84), c.px(320), self.sel_fin == len(P))

    def des_file(self, x, y, L):
        c = self.c; h = min(c.px(56), (c.h - c.px(100) - y) // max(1, len(self.file)) - c.px(6))
        for f in self.file: c.boite(x, y, L, h, CARTE); d = (h - c.police(20).get_linesize()) // 2; c.txt(self.O[f[0]]['nom'], x + c.px(24), y + d, 20); c.txt(f[1], x + L - c.px(24), y + d, 18, f[2], droite=True, large=L * 2 // 3); y += h + c.px(6)

    def des_liste(self, x, y, L):
        c = self.c; c.cadre('Toolbox LE CED', self.err or ('Haut / Bas' if c.w > 800 else 'Croix') + ' : choisir     Droite : ouvrir     Bouton du bas : cocher     Start : installer     ' + ('Bouton du haut : nouveautés     ' if c.w > 800 else '') + 'Bouton de droite : quitter')
        n = sum(v > 0 and not o.get('moi') for v, o in zip(self.v, self.O)); m = self.v.count(1); c.txt('%d outil%s installé%s' % (n, 's' * (n > 1), 's' * (n > 1)) + (', %d mise%s à jour' % (m, 's' * (m > 1)) if m else ''), x + L, c.px(46), 18, GRIS, droite=True)
        if self.err: c.txt(self.err, c.m, c.h - c.px(44), 18, JAUNE)
        by = c.h - c.px(128); zone = by - c.px(16) - y; q = 4; h = min(c.px(140), (zone - (q - 1) * c.px(8)) // q); g = c.px(536)
        self.haut = max(0, min(max(self.haut, self.sel - q + 1), self.sel, max(0, len(self.O) - q)))
        for i, o in list(enumerate(self.O))[self.haut:self.haut + q]:
            Y = y + (i - self.haut) * (h + c.px(8)); on = i == self.sel and not self.bas; vu = i == self.sel; c.boite(x, Y, g, h, CARTE2 if vu else CARTE, ROSE if on else None); a = c.px(28); u, v = x + c.px(22), Y + (h - a) // 2; k = i in self.coches
            self.pg.draw.rect(self.ec, CYAN if k else GRIS, (u, v, a, a), 0 if k else c.px(3), border_radius=c.px(6))
            if k: self.pg.draw.lines(self.ec, FOND, False, [(u + a * .24, v + a * .52), (u + a * .42, v + a * .70), (u + a * .76, v + a * .30)], max(2, c.px(4)))
            t, z = (o['non'], GRIS) if o['non'] else ETATS[self.v[i]]; r = c.txt(t, x + g - c.px(20), Y + (h - c.police(17).get_linesize()) // 2, 17, z, droite=True); lt = r.left - x - c.px(84)
            m = Y + h // 2; c.txt(o['nom'], x + c.px(70), m - c.px(34), 24, large=lt); c.txt(o['court'], x + c.px(70), m + c.px(4), 16, GRIS, large=lt)
        if len(self.O) > q: H = q * h + (q - 1) * c.px(8); self.pg.draw.rect(self.ec, ROSE, (x + g + c.px(8), y + H * self.haut // len(self.O), c.px(6), H * q // len(self.O)), border_radius=c.px(3))
        o = self.O[self.sel]; X = x + g + c.px(24); w = x + L - X; H = q * h + (q - 1) * c.px(8); hi = H - c.px(170); c.boite(X, y, w, H, CARTE); self.vignette(o, X, y, w, hi)
        neuf = self.v[self.sel] == 1 and o.get('notes'); z = c.para('Nouveau : ' + o['notes'][0] if neuf else o['texte'], X + c.px(24), y + hi + c.px(14), 19, JAUNE if neuf else BLANC, w - c.px(44)); c.txt(('Version %s  ·  ' % o['version']) + o['infos'], X + c.px(24), min(z + c.px(8), y + H - c.px(36)), 16, GRIS, large=w - c.px(44))
        B = self.boutons(); w3 = c.px(220); w1 = L - 2 * w3 - 2 * c.px(12); X = x
        for i, (t, _) in enumerate(B): W = (w1, w3, w3)[i]; self.bouton(t, X, by, W, self.bas and self.bout == i, GRIS if i == 0 and not self.coches or i == 2 and not self.v[self.sel] else BLANC); X += W + c.px(12)

    def tour(self):
        for e in self.pg.event.get(): self.evenement(e)
        a = self.man.repeter()
        if a: self.action(a)
        if self.vue == 'attente' and self.res is not None: self.recu()
        if self.vue == 'install':
            if time.time() - getattr(self, 'tp', 0) > .5 and not self.fait: self.tp = time.time(); panneau(self.pct())
            if self.fait: self.vue = 'fini'; self.sel_fin = 0
        self.dessiner(); self.pg.display.flip()

    def boucle(self):
        h = self.pg.time.Clock()
        while self.go: self.tour(); h.tick(30)
        self.pg.quit()
        if getattr(self, 'relance', False): os.execv('/bin/bash', ['bash', PORTS + '/' + MOI])
        if self.change and not E('T_RACINE'): subprocess.Popen(['/bin/bash', '-c', RECHARGE], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        os._exit(0)


if __name__ == '__main__': App().boucle()
