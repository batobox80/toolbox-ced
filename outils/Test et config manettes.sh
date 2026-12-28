#!/bin/bash
# Test et config manettes pour Batocera 1.1 (Modif 085) - essaie manettes et panels d'arcade, et regle leurs boutons
# A deposer dans /userdata/roms/ports (partage reseau : share\roms\ports), puis a lancer depuis "Ports".
export DISPLAY="${DISPLAY:-:0}"; L="${T_RACINE:-/userdata}/system/logs"; mkdir -p "$L"
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0"); T=$(mktemp /tmp/test-manette.XXXXXX) || exit 1; tail -n "+$N" "$0" > "$T"
python3 -c 'import pygame,sys; sys.exit(pygame.version.vernum[0]<2)' >/dev/null 2>&1 || { rm -f "$T"; curl -s -m 5 --data-raw "Test et config manettes demande Batocera 29 ou plus recent." http://localhost:1234/messagebox; exit 1; }
python3 "$T" > "$L/test-config-manettes.log" 2>&1; rm -f "$T"
exit 0
#__PYTHON__
# Test et config manettes pour Batocera 1.1 (Modif 085) : essaie les manettes et les panels d'arcade, et range leurs boutons dans Batocera
# Le test ne change rien. La configuration n'ecrit que la fiche de la manette choisie, et « Remettre comme avant » l'annule.
import copy, glob, json, math, os, re, subprocess, time
import xml.etree.ElementTree as ET
VERSION = '1.0'; E = os.environ.get
# le menu de Batocera ne relit les manettes qu'a son demarrage
RELANCE = 'sleep 2; for i in $(seq 60); do pgrep -f bin/[e]mulatorlauncher >/dev/null || break; sleep 1; done; pgrep -f bin/[e]mulatorlauncher >/dev/null || batocera-es-swissknife --restart'
CONCEPTION = E('T_RACINE', '/userdata') + '/system/configs/test-manette.json'
FOND, CARTE, CARTE2, BLANC, GRIS = (18, 14, 34), (36, 28, 62), (62, 40, 104), (244, 240, 255), (169, 159, 200)
ROSE, CYAN, JAUNE, VERT, ROUGE = (255, 92, 172), (72, 220, 232), (255, 206, 92), (96, 230, 150), (255, 104, 104)
MASSIF = (92, 74, 140); ROUGE = (255, 142, 56)   # les defauts sont en orange
RETOUR = (222, 22, 40)   # rouge : reserve aux deux boutons du retour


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



# ---------- ce que Batocera sait de la manette
NOMS = {'a': 'droite des 4 boutons', 'b': 'bas des 4 boutons', 'x': 'haut des 4 boutons', 'y': 'gauche des 4 boutons', 'start': 'Start', 'select': 'Select', 'hotkey': 'Hotkey', 'pageup': 'L1', 'pagedown': 'R1', 'l2': 'L2', 'r2': 'R2', 'l3': 'clic du stick gauche', 'r3': 'clic du stick droit',
        'up': 'croix haut', 'down': 'croix bas', 'left': 'croix gauche', 'right': 'croix droite'}
STICKS = {'gauche': ('joystick1left', 'joystick1up'), 'droit': ('joystick2left', 'joystick2up')}


def reglage(guid, nom, fichiers=Manettes.FICHIERS):
    """nom de bouton -> (genre, numero, sens), d'apres les reglages de Batocera ; {} si la manette est inconnue"""
    net = lambda g: g[:4] + '0000' + g[8:]
    for f in fichiers:
        try: L = ET.parse(f).getroot().findall('inputConfig')
        except (OSError, ET.ParseError): continue
        L = [c for c in L if net(c.get('deviceGUID') or '') == net(guid)]; c = next((c for c in L if c.get('deviceName') == nom), L[0] if L else None)
        if c is None: continue
        R = {}
        for i in c.findall('input'):
            try: R[i.get('name')] = (i.get('type'), int(i.get('id')), int(i.get('value') or 1))
            except (TypeError, ValueError): pass
        if R: return R
    return {}


def batteries():
    """pourcentage des batteries de manettes connues du systeme"""
    R = []
    for d in glob.glob(E('T_BATT', '/sys/class/power_supply') + '/*'):
        def lis(n):
            try:
                with open(d + '/' + n) as f: return f.read().strip()
            except OSError: return ''
        if lis('scope') == 'Device' and not re.search(r'hidpp|mouse|keyboard|wacom', os.path.basename(d) + lis('model_name'), re.I) and lis('capacity').isdigit(): R.append(int(lis('capacity')))
    return R


# commandes de borne branchees en mode clavier (reglage d'usine des cartes I-PAC et de MAME) : haut, bas, gauche, droite, boutons 1 a 6, Start, Monnaie
TOUCHES = (('up', 'down', 'left', 'right', 'left ctrl', 'left alt', 'space', 'left shift', 'z', 'x', '1', '5'), ('r', 'f', 'd', 'g', 'a', 's', 'q', 'w', 'i', 'k', '2', '6'))
ORDRE = ('up', 'down', 'left', 'right', 'y', 'x', 'pageup', 'b', 'a', 'pagedown', 'start', 'select')   # la meme chose, avec les noms de Batocera
RANGEES = {4: (('y', 'x'), ('b', 'a')), 6: (('y', 'x', 'pageup'), ('b', 'a', 'pagedown')), 8: (('y', 'x', 'pageup', 'l2'), ('b', 'a', 'pagedown', 'r2'))}
COURTS = {'a': 'A', 'b': 'B', 'x': 'X', 'y': 'Y', 'pageup': 'L1', 'pagedown': 'R1', 'l2': 'L2', 'r2': 'R2', 'l3': 'L3', 'r3': 'R3'}
BORNE = re.compile(r'arcade|joystick|encoder|zero delay|xin-?mo|i-?pac|dragonrise|twin|2in1|fightstick|fight stick', re.I)


def lire_conception():
    """(joueurs, boutons, manettes en plus) de la derniere fois, ou None"""
    try:
        with open(CONCEPTION) as f: d = json.load(f)
        r = d['joueurs'], d['boutons'], d['manettes']
    except (OSError, ValueError, KeyError, TypeError): return None
    return r if r[0] in (1, 2, 3, 4) and r[1] in RANGEES and r[2] in (0, 1, 2) else None


def garder_conception(j, b, m):
    try:
        os.makedirs(os.path.dirname(CONCEPTION), exist_ok=True)
        with open(CONCEPTION + '.neuf', 'w') as f: json.dump({'joueurs': j, 'boutons': b, 'manettes': m}, f); f.flush(); os.fsync(f.fileno())
        os.replace(CONCEPTION + '.neuf', CONCEPTION); return True
    except OSError as e: print('conception non gardee :', repr(e), flush=True); return False


class Clavier:
    """un joueur dont les commandes arrivent comme des touches de clavier"""
    def __init__(s, n): s.n = n; s.B = [0] * 12
    def get_instance_id(s): return 'clavier%d' % s.n
    def get_guid(s): return 'clavier%d' % s.n
    def get_name(s): return 'Mode clavier'
    def get_numbuttons(s): return 12
    def get_numaxes(s): return 0
    def get_numhats(s): return 0
    def get_button(s, i): return s.B[i]


class Stick:
    """position, repos et course d'un stick"""
    def __init__(s): s.x = s.y = 0.; s.repos = None; s.max = [0.] * 16; s.dep = 0; s.ancre = (0., 0.); s.net = True

    def suivre(s, x, y, t):
        s.x, s.y = x, y; m = math.hypot(x, y)
        if min(abs(abs(x) - k) for k in (0, 1)) > .02 or min(abs(abs(y) - k) for k in (0, 1)) > .02: s.net = False   # un stick d'arcade ne connait que 0 et 1
        k = round(math.atan2(y, x) / (2 * math.pi) * 16) % 16; s.max[k] = max(s.max[k], min(1., m))
        if math.hypot(x - s.ancre[0], y - s.ancre[1]) > .025: s.ancre = (x, y); s.dep = t
        elif t - s.dep > .7 and m < .4: s.repos = m   # immobile et pres du centre : personne ne le touche

    def bouge(s): return max(s.max) > .5

    def avis(s):
        """(etat, texte) : 0 pas essaye, 1 bon, 2 a surveiller, 3 mauvais"""
        if s.repos is not None and s.repos >= .2: return 3, 'il dérive de %d %%' % (100 * s.repos)
        if not s.bouge(): return 0, 'fais-lui faire le tour'
        F = [n for n, k in (('à droite', 0), ('en bas', 4), ('à gauche', 8), ('en haut', 12)) if max(s.max[(k + d) % 16] for d in (-1, 0, 1)) < .8]
        if F: return 0, 'pas encore à fond ' + F[0]
        if s.repos is not None and s.repos >= .1: return 2, 'repos décalé de %d %%' % (100 * s.repos)
        return 1, 'course complète' if s.repos is None or s.net else 'course complète, repos à %d %%' % (100 * s.repos)


class Pad:
    REBOND = .035   # aucun doigt ne relache et ne rappuie aussi vite

    def __init__(s, j, carte, t):
        s.carte = carte; s.vus = set(); s.bruts = set(); s.rebonds = {}; s.lache = {}; s.tenus = {}; s.duo = 0; s.coupures = 0; s.la = True; s.mini = {}; s.allume = {}; s.dirs = set(); s.brancher(j, t)
        s.sticks = {}
        for n, (h, v) in STICKS.items():
            a, b = carte.get(h), carte.get(v)
            if a and b and a[0] == b[0] == 'axis': s.sticks[n] = (Stick(), a[1], b[1])
        if not carte and s.nax >= 2: s.sticks['gauche'] = (Stick(), 0, 1)
        s.hk = next((k for k in NOMS if k != 'hotkey' and carte.get(k) == carte['hotkey']), 'hotkey') if 'hotkey' in carte else None   # souvent le meme bouton que Select
        s.noms = [n for n in NOMS if n in carte and (n != 'hotkey' or s.hk == n)]

    def brancher(s, j, t):
        s.j = j; s.id = j.get_instance_id(); s.guid = j.get_guid(); s.nom = j.get_name(); s.nb, s.nax, s.nh = j.get_numbuttons(), j.get_numaxes(), j.get_numhats(); s.la = True; s.depuis = t
        s.centre = False; s.force = False; s.coinces = {i for i in range(s.nb) if j.get_button(i)}; s.tenus = {}

    def debrancher(s, t): s.la = False; s.coupures += 1; s.perdu = t; s.tenus = {}; s.allume = {}

    def bouton(s, i, bas, t, fiable=True):
        if bas:
            if fiable and i in s.lache and t - s.lache[i] < s.REBOND: s.rebonds[i] = s.rebonds.get(i, 0) + 1
            s.bruts.add(i); s.tenus[i] = t
        else: s.lache[i] = t; s.tenus.pop(i, None); s.coinces.discard(i)

    def niveau(s, n):
        """0 a 1 : bouton, croix ou gachette"""
        g, i, v = s.carte[n]
        try:
            if g == 'button': return float(s.j.get_button(i)) if i < s.nb else 0.
            if g == 'hat': x, y = s.j.get_hat(i) if i < s.nh else (0, 0); return float({1: y > 0, 2: x > 0, 4: y < 0, 8: x < 0}.get(v, False))
            if g == 'axis' and i < s.nax:
                a = s.j.get_axis(i) * (1 if v > 0 else -1); s.mini[n] = min(s.mini.get(n, 0), a)
                return max(0., min(1., (a + 1) / 2 if s.mini[n] < -.6 and n in ('l2', 'r2') else a))
        except Exception: pass   # manette arrachee entre deux images
        return 0.

    def suivre(s, t):
        if not s.la: return
        for n in s.noms:
            v = s.niveau(n); s.allume[n] = v
            if v > .5: s.vus.add(n)
        for k, a, b in s.sticks.values():
            try: k.suivre(s.j.get_axis(a), s.j.get_axis(b), t)
            except Exception: pass
        s.suivre_levier(t)

    def retour(s):
        """les deux boutons qui font revenir, ou None"""
        a = s.hk or ('select' if 'select' in s.carte else None); return (a, 'start') if a and 'start' in s.carte and s.carte[a] != s.carte['start'] else None

    # ----- panel d'arcade
    def direction(s):
        """(x, y) du levier, qu'il soit cable en croix, en axes ou en boutons"""
        a = lambda n: s.allume.get(n, 0.) > .5
        x, y = a('right') - a('left'), a('down') - a('up'); q = s.sticks.get('gauche')
        if q and not x and abs(q[0].x) > .5: x = 1 if q[0].x > 0 else -1
        if q and not y and abs(q[0].y) > .5: y = 1 if q[0].y > 0 else -1
        return (x, y) if s.la else (0, 0)

    def suivre_levier(s, t):
        d = s.direction()
        if d == (0, 0): s.centre = True; s.quitte = t
        else: s.dirs.add(d)
        s.force = not s.centre and t - s.depuis > 3   # tenu depuis le branchement : contact colle

    def places(s, n):
        """rangees de boutons ; un bouton cable autrement prend la place d'un bouton encore muet"""
        R = [list(r) for r in RANGEES[n]]; autres = [k for k in COURTS if k in s.vus and k in s.noms and not any(k in r for r in R)] + (['#%d' % i for i in sorted(s.bruts)] if not s.carte else [])
        for k in autres:
            libre = next(((r, i) for r in R for i, m in enumerate(r) if m not in s.vus and not m.startswith('#')), None)
            if not libre: break
            libre[0][libre[1]] = k
        return R

    def numero(s, n): return n[1:] if n.startswith('#') else str(s.carte[n][1]) if s.carte.get(n, ('',))[0] == 'button' else ''

    def bilan_borne(s, n, premier=True):
        """[(etat, titre, texte)] pour un joueur du panel"""
        b = sum(k in s.vus for k in COURTS) if s.carte else len(s.bruts); D = [d for d in ((0, -1), (0, 1), (-1, 0), (1, 0)) if d not in s.dirs]; g = len([d for d in s.dirs if d[0] and d[1]])
        L = [(3, 'Levier', 'une direction reste collée') if s.force else (0, 'Levier', 'pousse-le ' + {(0, -1): 'en haut', (0, 1): 'en bas', (-1, 0): 'à gauche', (1, 0): 'à droite'}[D[0]]) if D else (1, 'Levier', '4 directions' + (', diagonales : %d sur 4' % g if g < 4 else ' et 4 diagonales')),
             (0 if b < n else 1, 'Boutons', '%d sur %d' % (min(b, n), n))]
        if s.carte: T = [('start', 'Start'), ('select', 'Select')] + ([('hotkey', 'Hotkey')] if premier else []); m = [t for k, t in T if k in s.noms and k not in s.vus]; L.append((0 if m else 1, 'Start, Select, Hotkey' if premier and s.hk else 'Start et Select', 'reste : ' + ', '.join(m) if m else 'répondent' + (', Hotkey est le bouton Select' if premier and s.hk == 'select' else '')))
        return L + [x for x in s.bilan() if x[1] in ('Double appui', 'Bouton coincé', 'Coupures')]

    def nom_bouton(s, i): return next((NOMS[n] for n in s.noms if s.carte[n][:2] == ('button', i)), 'bouton %d' % i)

    def bilan(s):
        """[(etat, titre, texte)]"""
        L = []
        if s.noms:
            m = [n for n in s.noms if n not in s.vus]; L.append((0 if m else 1, 'Boutons', '%d sur %d' % (len(s.noms) - len(m), len(s.noms)) + (', reste : ' + NOMS[m[0]] if m and len(m) <= 6 else '')))
        else: L.append((0, 'Boutons', '%d essayé%s. Manette pas encore réglée dans Batocera' % (len(s.bruts), 's' * (len(s.bruts) > 1))))
        for n, (k, _, _) in s.sticks.items(): e, t = k.avis(); L.append((e, 'Stick ' + n, t))
        if s.rebonds: i, n = max(s.rebonds.items(), key=lambda x: x[1]); L.append((2 if n < 3 else 3, 'Double appui', '%s : %d fois tout seul' % (s.nom_bouton(i), n)))
        if s.coinces: L.append((3, 'Bouton coincé', s.nom_bouton(min(s.coinces))))
        if s.coupures: L.append((2 if s.coupures < 2 else 3, 'Coupures', '%d fois : câble, pile ou distance' % s.coupures))
        return L

    def verdict(s):
        if not s.la: return 3, 'Manette débranchée'
        L = [x[0] for x in s.bilan()]
        return (3, 'Un défaut est repéré') if 3 in L else (2, 'À surveiller') if 2 in L else (0, 'Essaie tous les boutons, puis fais tourner les sticks') if 0 in L else (1, 'Cette manette va bien')


# ---------- configuration des boutons
ES_INPUT = Manettes.FICHIERS[0]; AVANT = E('T_RACINE', '/userdata') + '/system/configs/test-manette-avant.json'
OBLIGES = {'up', 'down', 'left', 'right', 'a', 'b', 'start', 'select', 'hotkey'}   # le minimum pour naviguer et lancer des jeux
SENS = {'up': (0, -1), 'down': (0, 1), 'left': (-1, 0), 'right': (1, 0)}
net = lambda g: g[:4] + '0000' + g[8:]


def etapes(genre, nb):
    """[(nom Batocera, consigne)]"""
    d = 'Levier' if genre == 'borne' else 'Croix'; L = [(n, '%s : %s' % (d, t)) for n, t in (('up', 'haut'), ('down', 'bas'), ('left', 'gauche'), ('right', 'droite'))]
    if genre == 'borne':
        for r, t in zip(RANGEES[nb], ('haut', 'bas')): L += [(n, 'Rangée du %s, bouton %d  (%s)' % (t, i + 1, COURTS[n])) for i, n in enumerate(r)]
        L += [('select', 'Select  (ou Pièce)')]
    else:
        L += [('b', 'Bouton du bas  (B)'), ('a', 'Bouton de droite  (A)'), ('y', 'Bouton de gauche  (Y)'), ('x', 'Bouton du haut  (X)'), ('pageup', 'L1, en haut à gauche'), ('pagedown', 'R1, en haut à droite'), ('l2', 'L2, gâchette gauche'), ('r2', 'R2, gâchette droite'),
              ('joystick1left', 'Stick gauche : à gauche'), ('joystick1up', 'Stick gauche : en haut'), ('joystick2left', 'Stick droit : à gauche'), ('joystick2up', 'Stick droit : en haut'), ('l3', 'Clic du stick gauche'), ('r3', 'Clic du stick droit'), ('select', 'Select')]
    return L + [('start', 'Start'), ('hotkey', 'Hotkey : souvent le même que Select')]


class Config:
    """demande chaque commande l'une apres l'autre ; garder un bouton appuye passe celle qui manque"""
    PASSER = 1.2; OUBLI = 40

    def __init__(s, j, L, t):
        s.j = j; s.L = L; s.i = 0; s.R = {}; s.msg = ''; s.cand = {}; s.debut = 0; s.tenu = 0.; s.colles = set(); s.repos = s.axes(); s.attente = t; s.vu = t; s.passes = 0

    def axes(s): return [s.j.get_axis(i) for i in range(s.j.get_numaxes())]
    def fini(s): return s.i >= len(s.L)
    def nom(s): return s.L[s.i][0]

    def actifs(s):
        A = {('button', i, 1) for i in range(s.j.get_numbuttons()) if s.j.get_button(i)}
        for h in range(s.j.get_numhats()):
            x, y = s.j.get_hat(h); A |= {('hat', h, v) for v, k in ((1, y > 0), (2, x > 0), (4, y < 0), (8, x < 0)) if k}
        return (A | {('axis', i, 1 if v > r else -1) for i, (v, r) in enumerate(zip(s.axes(), s.repos)) if abs(v - r) > .6}) - s.colles

    def pas(s, t):
        """un tour ; rend False si plus personne ne repond"""
        if s.fini(): return True
        A = s.actifs()
        if s.attente:
            if not A: s.attente = 0; s.vu = t
            elif t - s.attente > 3: s.repos = s.axes(); s.colles |= {a for a in A if a[0] != 'axis'}   # contact colle ou gachette au repos : on n'en tient pas compte
            return True
        if A:
            if not s.cand: s.debut = t; s.msg = ''
            for a in A: s.cand.setdefault(a, t)
            s.vu = t; s.tenu = (t - s.debut) / s.PASSER if s.nom() not in OBLIGES else 0.
            if s.tenu >= 1: s.i += 1; s.passes += 1; s.suivante(t)
        elif s.cand: s.choisir(t)
        return t - s.vu < s.OUBLI

    def suivante(s, t): s.cand = {}; s.tenu = 0.; s.attente = t

    def choisir(s, t):
        n = s.nom(); O = ('axis',) if n.startswith('joystick') else ('axis', 'button', 'hat') if n in ('l2', 'r2') else ('hat', 'button', 'axis') if n in SENS else ('button', 'hat', 'axis')
        C = sorted((a for a in s.cand if a[0] in O), key=lambda a: (O.index(a[0]), s.cand[a])); s.suivante(t)
        if not C: s.msg = 'C\'est un bouton, pas un stick. Pousse le stick, ou garde un bouton appuyé pour passer.'; return
        a = C[0]; m = next((k for k, v in s.R.items() if v == a), None)
        if m and not (n == 'hotkey' and m != 'start' and m not in SENS): s.msg = 'Déjà pris par « %s ». Choisis-en un autre%s.' % (COURTS.get(m) or NOMS.get(m, m), '' if n in OBLIGES else ', ou garde un bouton appuyé pour passer'); return
        s.R[n] = a; s.i += 1


def codes(j):
    """(genre, numero) SDL -> code du noyau, dans l'ordre ou SDL les range"""
    try:
        import evdev
        g = j.get_guid(); v, p = (int(g[i + 2:i + 4] + g[i:i + 2], 16) for i in (8, 16))
        for f in evdev.list_devices():
            d = evdev.InputDevice(f)
            try:
                if (d.info.vendor, d.info.product) != (v, p): continue
                k = d.capabilities(); B = k.get(1, []); B = sorted(c for c in B if c >= 0x120) + sorted(c for c in B if c < 0x120); X = sorted(a[0] for a in k.get(3, []) if not 16 <= a[0] <= 23)
                if len(B) >= j.get_numbuttons() > 0: return {**{('button', i): c for i, c in enumerate(B)}, **{('axis', i): c for i, c in enumerate(X)}}
            finally: d.close()
    except Exception as e: print('codes :', repr(e), flush=True)
    return {}


def entree(R, guid, nom):
    """la fiche de cette manette dans une liste de Batocera"""
    return next((c for c in R.findall('inputConfig') if c.get('deviceName') == nom and net(c.get('deviceGUID') or '') == net(guid)), None)


def ouvrir_liste(f):
    try: return ET.parse(f, ET.XMLParser(target=ET.TreeBuilder(insert_comments=True))).getroot()
    except FileNotFoundError: return ET.Element('inputList')


def poser_liste(R, f):
    ET.indent(R, '\t'); b = b'<?xml version="1.0"?>\n' + ET.tostring(R, 'utf-8') + b'\n'; ET.fromstring(b); os.makedirs(os.path.dirname(f), exist_ok=True)
    if os.path.exists(f) and not os.path.exists(f + '.avant-config'):
        with open(f, 'rb') as a, open(f + '.avant-config', 'wb') as g: g.write(a.read())   # une copie du fichier d'origine, une fois pour toutes
    with open(f + '.neuf', 'wb') as g: g.write(b); g.flush(); os.fsync(g.fileno())
    os.replace(f + '.neuf', f)


def anciennes():
    try:
        with open(AVANT) as f: d = json.load(f)
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError): return {}


def garder_anciennes(d):
    os.makedirs(os.path.dirname(AVANT), exist_ok=True)
    with open(AVANT + '.neuf', 'w') as f: json.dump(d, f)
    os.replace(AVANT + '.neuf', AVANT)


def enregistrer(j, R, demandes):
    """range les nouveaux boutons dans la liste de Batocera, sans toucher aux autres manettes. R : nom -> (genre, numero, sens)"""
    g, nom = j.get_guid(), j.get_name(); L = ouvrir_liste(ES_INPUT); e = entree(L, g, nom); d = anciennes(); k = net(g) + '|' + nom
    if k not in d: d[k] = ET.tostring(e, 'unicode') if e is not None else ''; garder_anciennes(d)   # pour « Remettre comme avant »
    if e is None:
        m = next((x for x in (entree(ouvrir_liste(f), g, nom) for f in Manettes.FICHIERS[1:]) if x is not None), None); e = ET.SubElement(L, 'inputConfig', dict(m.attrib) if m is not None else {'type': 'joystick', 'deviceName': nom, 'deviceGUID': net(g)})
        for i in m if m is not None else (): e.append(i)
    lit = lambda i: (i.get('type'), int(i.get('id') or -1), int(i.get('value') or 1)); C = {lit(i)[:2]: i.get('code') for i in e.findall('input') if i.get('code')}; P = codes(j); sur = all(str(P.get(a, c)) == c for a, c in C.items()); pris = set(R.values()); ax = {a[1] for a in pris if a[0] == 'axis'}
    for i in e.findall('input'):   # garde ce qui n'a pas ete demande, si ce bouton n'a pas servi a autre chose
        if i.get('name') in demandes or lit(i) in pris or lit(i)[0] == 'axis' and lit(i)[1] in ax: e.remove(i)
    for n, (t, i, v) in R.items():
        x = ET.SubElement(e, 'input', {'name': n, 'type': t, 'id': str(i), 'value': str(v)}); q = C.get((t, i)) or (P.get((t, i)) if sur else None)
        if q is not None and t != 'hat': x.set('code', str(q))
    e[:] = sorted(e, key=lambda i: i.get('name') or ''); poser_liste(L, ES_INPUT); print('enregistre', nom, R, 'codes surs' if sur else 'codes incertains', flush=True)


def remettre():
    """toutes les manettes changees ici reprennent leurs boutons d'avant ; rend leurs noms"""
    d = anciennes(); L = ouvrir_liste(ES_INPUT); N = []
    for k, x in d.items():
        g, nom = k.split('|', 1); e = entree(L, g, nom); i = list(L).index(e) if e is not None else len(L)
        if e is not None: L.remove(e)
        if x: L.insert(i, ET.fromstring(x))
        N.append(nom)
    poser_liste(L, ES_INPUT); garder_anciennes({}); return N


class Croquis:
    """dessin de la commande pendant la configuration : fait en vert, demande en rose"""
    la = True; force = False; tenus = {}; rebonds = {}; coinces = set(); hk = 'hotkey'; nom = ''

    def __init__(s, q, t):
        s.carte = {n: ('axis', 0, 1) if n.startswith('joystick') else ('button', -1, 1) for n, _ in q.L}; s.vus = set(q.R); n = None if q.fini() else q.nom(); s.n = n; s.noms = list(s.carte); s.allume = {n: 1. if t % .8 < .5 else 0.}; s.dirs = {SENS[k] for k in q.R if k in SENS}; s.R = q.R; s.sticks = {}
        for i, k in ((1, 'gauche'), (2, 'droit')):
            if 'joystick%dleft' % i in s.carte: z = Stick(); z.x = -1. if n == 'joystick%dleft' % i and s.allume[n] else 0.; z.y = -1. if n == 'joystick%dup' % i and s.allume[n] else 0.; s.sticks[k] = (z, 0, 0)

    def direction(s): return SENS[s.n] if s.n in SENS and s.allume[s.n] else (0, 0)
    def places(s, n): return RANGEES[n]
    def numero(s, n): return ''
    def retour(s): return None


# ---------- ecran
COUL = {0: GRIS, 1: VERT, 2: JAUNE, 3: ROUGE}
PLACES = {'up': (190, 128), 'down': (190, 202), 'left': (153, 165), 'right': (227, 165), 'x': (530, 126), 'b': (530, 204), 'y': (491, 165), 'a': (569, 165)}


MENUS = ('choix', 'conception', 'config')


CHOIX = (('Garder', VERT), ('Essayer encore', CYAN), ('Recommencer', JAUNE), ('Annuler', GRIS))


class App:
    QUITTER, SECOURS, TERMINER = .6, 6., .8

    def __init__(s):
        os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = '1'
        import pygame as pg
        s.pg = pg; pg.display.init(); pg.font.init(); pg.joystick.init(); t = E('T_SIZE'); s.ec = pg.display.set_mode(tuple(map(int, t.split('x'))) if t else (0, 0), 0 if t else pg.FULLSCREEN)
        pg.display.set_caption('Test et config manettes'); pg.mouse.set_visible(False); s.c = Toile(pg, s.ec); s.go = True; s.P = []; s.vue = None; s.touche = ''; s.disques = {}; s.corps = {}; s.batt = []; s.tb = 0; s.av = time.time(); s.vib = 0; s.vibp = None; s.fin = 0.; s.man = Manettes(pg); s.c.inverse = s.man.inverse; s.ecran = 'choix'; s.sel = None; s.su = lire_conception(); s.nj, s.nb, s.nm = s.su or (2, 6, 0); s.Q = []; s.cl = [None, None]; s.q = None; s.genre = 'borne'; s.essai = None; s.dit = ('', '', VERT); s.relancer = False; s.dou = 0; s.qp = None; s.fige = None; s.t_start = 0

    # ----- evenements
    def ajouter(s, j, t):
        x = next((p for p in s.P if not p.la and p.guid == j.get_guid() and p.nom == j.get_name()), None)   # la meme qui revient
        if x: x.brancher(j, t)
        else:
            if any(p.la and p.id == j.get_instance_id() for p in s.P): return
            x = Pad(j, reglage(j.get_guid(), j.get_name()), t); s.P.append(x); print('manette', j.get_name(), j.get_guid(), 'reglee' if x.carte else 'inconnue', flush=True)
        if not s.vue or not s.vue.la: s.vue = x

    def evenement(s, e, t, fiable=True):
        pg = s.pg
        if e.type == pg.QUIT: s.go = False
        elif e.type == pg.KEYDOWN:
            if s.ecran in ('message', 'conseils'): s.menu('choix')
            elif e.key == pg.K_ESCAPE: s.quitter()
            else: s.touche = pg.key.name(e.key) or str(e.key); s.clavier(e, 1, t, fiable)
        elif e.type == pg.KEYUP: s.clavier(e, 0, t, fiable)
        elif e.type == pg.JOYDEVICEADDED: s.ajouter(pg.joystick.Joystick(e.device_index), t)
        elif e.type == pg.JOYDEVICEREMOVED:
            for p in s.P:
                if p.la and p.id == e.instance_id: p.debrancher(t); print('coupure', p.nom, flush=True)
        elif e.type in (pg.JOYBUTTONDOWN, pg.JOYBUTTONUP):
            p = next((p for p in s.P if p.la and p.id == e.instance_id), None)
            if p:
                p.bouton(e.button, e.type == pg.JOYBUTTONDOWN, t, fiable)
                if e.type == pg.JOYBUTTONDOWN: s.vue = p

    def clavier(s, e, bas, t, fiable):
        k = s.pg.key.name(e.key)
        if s.ecran != 'borne': return
        for n, T in enumerate(TOUCHES):
            if k not in T: continue
            i = T.index(k)
            if not s.cl[n]:
                if not bas: return
                s.cl[n] = Pad(Clavier(n), {x: ('button', j, 1) for j, x in enumerate(ORDRE)}, t); s.P.append(s.cl[n])
            p = s.cl[n]; p.j.B[i] = bas; p.bouton(i, bas, t, fiable)

    # ----- choix de depart
    def quitter(s):
        if s.ecran == 'choix': s.go = False
        elif s.ecran == 'valider': s.message('Rien n\'est changé', 'Tes boutons restent comme avant.', JAUNE)
        elif s.ecran in ('appel', 'reglage'): s.menu('config')
        else: s.ecran = 'choix'; s.P = [p for p in s.P if p not in s.cl]; s.cl = [None, None]; s.vue = s.vue if s.vue in s.P else s.P[0] if s.P else None; s.sel = s.dou

    def commencer(s, quoi):
        t = time.time(); s.dou = int(quoi == 'borne'); s.ecran = quoi; s.touche = ''; s.Q = [None] * (s.nj + s.nm); s.P = [Pad(p.j, p.carte, t) for p in s.P if p.la]; s.vue = s.P[0] if s.P else None

    def menu(s, m): s.ecran = m; s.sel = {'conception': 3 if s.su else 0, 'config': 0 if s.genre == 'borne' else 1}.get(m, 0); s.q = s.essai = None

    def choisir(s, a):
        d = -1 if a in ('haut', 'gauche') else 1; con = s.ecran == 'conception'; s.sel = s.sel or 0; M = s.lignes(); s.sel = min(s.sel, len(M) - 1); k = M[s.sel][0]; va = a in ('ok', 'start')
        if a in ('haut', 'bas'): s.sel = (s.sel + d) % len(M)
        elif a == 'retour': s.sortir()
        elif con and a == 'start': s.lancer_borne()
        elif k in ('joueurs', 'boutons', 'plus'):   # le bouton de validation fait aussi avancer le choix
            if k == 'joueurs': s.nj = (s.nj - 1 + d) % 4 + 1
            elif k == 'boutons': N = (4, 6, 8); s.nb = N[(N.index(s.nb) + d) % 3]
            else: s.nm = (s.nm + d) % 3
            s.retenir()
        elif k == 'c_borne' and not va: N = (4, 6, 8); s.nb = N[(N.index(s.nb) + d) % 3]; s.retenir()
        elif not va: pass
        elif k == 'manette': s.commencer('manette')
        elif k == 'borne': s.menu('conception')
        elif k == 'config': s.menu('config')
        elif k == 'conseils': s.message('', '', VERT); s.ecran = 'conseils'
        elif k == 'commencer': s.lancer_borne()
        elif k in ('c_borne', 'c_manette'): s.genre = k[2:]; s.ecran = 'appel'; s.t_appel = time.time(); s.P = [Pad(p.j, p.carte, s.t_appel) for p in s.P if p.la]
        elif k == 'avant':
            try: N = remettre(); s.relancer = True; s.relire(); s.message('C\'est remis comme avant', ', '.join(N) + s.quand(), VERT)
            except (OSError, ET.ParseError, ValueError) as e: print(repr(e), flush=True); s.message('Impossible', 'Le fichier des manettes de Batocera ne se laisse pas lire ou écrire. Rien n\'est changé.', ROUGE)
        else: s.sortir()

    def sortir(s):
        """retour d'un cran dans les menus"""
        m = s.ecran; s.quitter() if m == 'choix' else s.menu('choix')
        if m != 'choix': s.sel = {'conception': 1, 'config': 2}[m]

    def retenir(s): v = (s.nj, s.nb, s.nm); s.su = v if v == s.su or garder_conception(*v) else s.su
    def lancer_borne(s): s.retenir(); s.commencer('borne')

    def lignes(s):
        """[(action, titre, explication, valeur, reglable)]"""
        pl = 's' * (s.nj > 1)
        if s.ecran == 'conception': return [('joueurs', 'Joueurs sur le panel', '', '%d joueur%s' % (s.nj, pl), 1), ('boutons', 'Boutons par joueur', '', '%d boutons' % s.nb, 1), ('plus', 'Manettes en plus', '', ('Aucune', '1 manette', '2 manettes')[s.nm], 1), ('commencer', 'Commencer le test', '', '', 0), ('retour', 'Retour', '', '', 0)]
        if s.ecran == 'config': return [('c_borne', 'Un panel d\'arcade', 'Levier, boutons, Start, Select et Hotkey, un joueur à la fois.', '%d boutons' % s.nb, 1), ('c_manette', 'Une manette', 'Croix, boutons, gâchettes et sticks. Ce qui manque se passe.', '', 0)] + ([('avant', 'Remettre comme avant', '', '', 0)] if anciennes() else []) + [('retour', 'Retour', '', '', 0)]
        return [('manette', 'Tester une manette', 'Boutons, gâchettes, sticks, batterie et vibration.', '', 0), ('borne', 'Tester un panel d\'arcade', 'Levier et boutons de chaque joueur, avec ou sans manettes en plus.', ('%d joueur%s, %d boutons' % (s.nj, pl, s.nb) + (', %d manette%s' % (s.nm, 's' * (s.nm > 1)) if s.nm else '')) if s.su else '', 0),
                ('config', 'Configurer les boutons', 'Dis à Batocera quel bouton fait quoi, pour les menus et les jeux.', '', 0), ('conseils', 'Conseils et raccourcis', '', '', 0), ('quitter', 'Quitter', '', '', 0)]

    # ----- configuration
    def quand(s): return '. Valable au prochain jeu. Le menu de Batocera redémarrera quand tu quitteras l\'outil, pour en tenir compte.'
    def message(s, titre, texte, k): s.dit = titre, texte, k; s.ecran = 'message'; s.q = None; s.t_msg = time.time(); s.neutre = False

    def relire(s):
        """les nouveaux boutons servent tout de suite dans l'outil"""
        t = time.time(); s.P = [Pad(p.j, reglage(p.guid, p.nom), t) for p in s.P if p.la and p not in s.cl]; s.man.j = {k: (j, s.man.boutons(j.get_guid(), j.get_name())) for k, (j, _) in s.man.j.items()}; s.vue = s.P[0] if s.P else None

    def configurer(s, p, t): s.q = Config(p.j, etapes(s.genre, s.nb), t); s.qp = p; s.ecran = 'reglage'; print('configuration', p.nom, s.genre, flush=True)

    def suivre_config(s, t):
        if s.ecran == 'appel':
            for p in s.P: p.suivre(t)
            p = next((p for p in s.P if p.la and (p.tenus or p.centre and p.direction() != (0, 0))), None)
            if p: s.configurer(p, t)
            elif t - s.t_appel > 60: s.menu('config')
        elif not s.qp.la if s.ecran in ('reglage', 'valider') else False: s.message('Commande débranchée', 'Rien n\'est changé. Rebranche-la et recommence.', ROUGE)
        elif s.ecran == 'reglage':
            if not s.q.pas(t): s.message('Rien n\'est changé', 'Plus personne n\'appuyait : la configuration est abandonnée.', JAUNE)
            elif s.q.fini(): s.essai = Pad(s.qp.j, dict(s.q.R), t); s.ecran = 'valider'; s.vsel = 0; s.essayer(t)
        elif s.ecran == 'valider':
            p = s.essai; p.suivre(t); B = {n for n, v in p.allume.items() if v > .5}
            if not B: s.neutre = True
            N = B - s.avant if s.neutre else set(); s.avant = B
            if N or s.neutre and B and not s.fige: s.t_val = t
            if not s.fige:   # essai : rien ne se choisit, seul Start garde appuye mene au choix
                s.t_start = (s.t_start or t) if s.neutre and 'start' in B else 0
                if s.t_start and t - s.t_start >= s.TERMINER: s.figer(); s.neutre = False; s.vsel = 0; s.t_val = t
                elif t - s.t_val > 30: s.sans_reponse()
            elif 'up' in N: s.vsel = (s.vsel - 1) % len(CHOIX)
            elif 'down' in N: s.vsel = (s.vsel + 1) % len(CHOIX)
            elif 'start' in N or 'b' in N: s.valider()
            elif 'a' in N: s.essayer(t)
            elif t - s.t_val > 30: s.sans_reponse()
        elif s.ecran in ('message', 'conseils'):
            for p in s.P: p.suivre(t)
            B = any(p.tenus for p in s.P if p.la); s.neutre = s.neutre or not B
            if s.neutre and B and t - s.t_msg > .5: k = s.ecran; s.menu('choix'); s.sel = 3 if k == 'conseils' else 0

    def sans_reponse(s): s.message('Rien n\'est changé', 'Pas de réponse avec les nouveaux boutons : les anciens sont gardés.', JAUNE)

    def essayer(s, t):
        """a gauche : les boutons s'essaient, a droite rien ne bouge"""
        if getattr(s, 'fige', None): s.essai.vus = set(s.fige.vus); s.essai.dirs = set(s.fige.dirs)   # les appuis du choix ne comptent pas comme essayes
        s.fige = None; s.t_val = t; s.t_start = 0; s.neutre = False; s.avant = set()

    def figer(s):
        """a droite : le choix ; le dessin de gauche garde le resultat de l'essai et ne reagit plus"""
        p = s.fige = copy.copy(s.essai); p.vus = set(p.vus); p.dirs = set(p.dirs); p.allume = {}; p.tenus = {}; p.force = False; p.sticks = {n: (Stick(), a, b) for n, (_, a, b) in p.sticks.items()}

    def valider(s):
        k = CHOIX[s.vsel][0]
        if k == 'Recommencer': s.fige = None; s.configurer(s.qp, time.time()); return
        if k == 'Essayer encore': s.essayer(time.time()); return
        if k == 'Annuler': s.quitter(); return
        try: enregistrer(s.qp.j, s.q.R, {n for n, _ in s.q.L}); s.relancer = True; nom = s.qp.nom; s.relire(); s.message('C\'est enregistré dans Batocera', nom + s.quand() + ' Les autres commandes du même modèle ont les mêmes boutons.', VERT)
        except (OSError, ET.ParseError, ValueError) as e: print(repr(e), flush=True); s.message('Impossible', 'Le fichier des manettes de Batocera ne se laisse pas lire ou écrire. Rien n\'est changé.', ROUGE)

    def presenter(s):
        """panel : une commande prend la premiere place libre des qu'on y touche"""
        for p in s.P:
            if None in s.Q and p.la and p not in s.Q and (p.tenus or p.centre and p.direction() != (0, 0)): s.Q[s.Q.index(None)] = p

    def suivre(s, t):
        s.fin = 0.
        if s.ecran in MENUS:
            if s.sel is None and s.P: s.sel = int(bool(s.su or BORNE.search(s.P[0].nom)))   # une borne est reconnue a son nom
            return
        if s.ecran in ('appel', 'reglage', 'valider', 'message', 'conseils'): s.suivre_config(t); return
        for p in s.P:
            p.suivre(t)
            if p is not s.vue and p.la and (any(v > .6 for v in p.allume.values()) or any(math.hypot(k.x, k.y) > .7 for k, _, _ in p.sticks.values())): s.vue = p
            r = p.retour()
            if r and all(p.allume.get(n, 0.) > .5 for n in r):   # Hotkey + Start
                p.duo = p.duo or t; s.fin = max(s.fin, (t - p.duo) / s.QUITTER); continue
            p.duo = 0
            for i, d in p.tenus.items():
                if s.ecran == 'manette' and p.carte.get('select', ())[:2] == ('button', i) and t - d > 1 and t - s.vib > 1.5 and t - d < 2.5: s.vib = t; s.vibp = p; p.vibre = s.vibrer(p)
                if t - d > 2.5: s.fin = max(s.fin, (t - d) / s.SECOURS)   # secours : un bouton garde longtemps, si Start ou Hotkey est en panne
        if s.fin >= 1: s.fin = 0.; s.quitter(); return
        if s.ecran == 'borne': s.presenter()
        if t - s.tb > 10: s.tb = t; s.batt = batteries()

    def vibrer(s, p):
        try: return bool(p.j.rumble(.6, .9, 700))
        except Exception: return False

    # ----- dessin
    def rond(s, x, y, r, c, bord=None):
        """disque lisse, garde en memoire"""
        k = (r, c, bord)
        if k not in s.disques:
            q = s.pg.Surface((r * 6 + 6, r * 6 + 6), s.pg.SRCALPHA); m = r * 3 + 3
            if c: s.pg.draw.circle(q, c, (m, m), r * 3)
            if bord: s.pg.draw.circle(q, bord, (m, m), r * 3, max(4, r // 3 + 4))
            s.disques[k] = s.pg.transform.smoothscale(q, (r * 2 + 2, r * 2 + 2))
        i = s.disques[k]; s.ec.blit(i, i.get_rect(center=(x, y)))

    def fond_manette(s, k):
        """silhouette d'une manette imaginaire, dessinee une seule fois"""
        z = 3; W, H = 720, 420; q = s.pg.Surface((int(W * k * z / 1), int(H * k * z / 1)), s.pg.SRCALPHA); f = lambda v: int(v * k * z); d = s.pg.draw
        for c, g in ((MASSIF, 5), (CARTE, 0)):
            d.rect(q, c, (f(80 - g), f(88 - g), f(560 + 2 * g), f(200 + 2 * g)), border_radius=f(95 + g))
            for a, b in (((160, 225), (118, 345)), ((560, 225), (602, 345))):
                for n in range(41): u = n / 40; d.circle(q, c, (f(a[0] + (b[0] - a[0]) * u), f(a[1] + (b[1] - a[1]) * u)), f(66 - 12 * u + g))
        d.rect(q, CARTE, (f(150), f(120), f(420), f(160)), border_radius=f(60))
        return s.pg.transform.smoothscale(q, (int(W * k), int(H * k)))

    def manette(s, p, X, Y, k):
        c = s.c; pg = s.pg; f = lambda v: int(v * k); on = lambda n: p.allume.get(n, 0.) if p.la else 0.
        if round(k, 3) not in s.corps: s.corps[round(k, 3)] = s.fond_manette(k)
        def teinte(n): v = on(n); return ROSE if v > .5 else VERT if n in p.vus else CARTE2
        def barre(n, x, y, w, h, t):
            if n not in p.carte: return
            r = (X + f(x), Y + f(y), f(w), f(h)); v = on(n); duo = n in (p.retour() or ()); pg.draw.rect(s.ec, RETOUR if duo else VERT if n in p.vus and v < .05 else CARTE2, r, border_radius=f(9))
            if duo and n in p.vus: pg.draw.rect(s.ec, VERT, (r[0] - 2, r[1] - 2, r[2] + 4, r[3] + 4), max(2, f(3)), border_radius=f(10))
            if v >= .05: pg.draw.rect(s.ec, BLANC if duo else ROSE, (r[0], r[1], max(f(9), int(r[2] * v)), r[3]), border_radius=f(9))
            if f(h) >= c.police(16).get_linesize() - 2: c.txt(t, X + f(x + w / 2), Y + f(y + h / 2) - c.police(16).get_linesize() // 2, 16, (RETOUR if v > .5 else BLANC) if duo else FOND if n in p.vus or v > .5 else GRIS, centre=True)
        barre('l2', 112, 6, 116, 30, 'L2'); barre('r2', 492, 6, 116, 30, 'R2'); barre('pageup', 112, 44, 116, 30, 'L1'); barre('pagedown', 492, 44, 116, 30, 'R1')
        s.ec.blit(s.corps[round(k, 3)], (X, Y)); inconnue = not p.carte
        for n, (x, y) in PLACES.items():
            if n not in p.carte and not inconnue: continue
            if n in ('up', 'down', 'left', 'right'): pg.draw.rect(s.ec, teinte(n) if not inconnue else CARTE2, (X + f(x - 17), Y + f(y - 17), f(34), f(34)), border_radius=f(7))
            else: s.rond(X + f(x), Y + f(y), f(20), teinte(n) if not inconnue else CARTE2)
        barre('select', 258, 126, 92, 28, 'Select'); barre('start', 370, 126, 92, 28, 'Start')
        if p.hk:
            s.rond(X + f(360), Y + f(178), f(13), (BLANC if on(p.hk) > .5 else RETOUR) if p.retour() else teinte(p.hk), VERT if p.retour() and p.hk in p.vus else None)
            if f(66) >= c.police(14).size('Hotkey')[0]: c.txt('Hotkey', X + f(360), Y + f(194), 14, GRIS, centre=True)
        for n, x, clic in (('gauche', 282, 'l3'), ('droit', 438, 'r3')):
            if n not in p.sticks: continue
            q = p.sticks[n][0]; s.rond(X + f(x), Y + f(232), f(46), FOND, MASSIF); s.rond(X + f(x + 20 * q.x), Y + f(232 + 20 * q.y), f(28), teinte(clic) if clic in p.carte else CARTE2)

    def cercle(s, q, x, y, r, titre):
        """trajet et repos d'un stick, en grand"""
        c = s.c; pg = s.pg; e = q.avis()[0]; s.rond(x, y, r, FOND, MASSIF); R = r - c.px(5)
        pg.draw.line(s.ec, CARTE2, (x - R, y), (x + R, y)); pg.draw.line(s.ec, CARTE2, (x, y - R), (x, y + R)); s.rond(x, y, max(3, int(R * .2)), None, CARTE2)
        T = [(x + R * m * math.cos(i * math.pi / 8), y + R * m * math.sin(i * math.pi / 8)) for i, m in enumerate(q.max)]
        if q.bouge(): pg.draw.aalines(s.ec, VERT if e == 1 else JAUNE, True, T)
        n = max(1., math.hypot(q.x, q.y)); s.rond(int(x + R * q.x / n), int(y + R * q.y / n), c.px(9), ROUGE if e == 3 else ROSE); c.txt(titre, x, y + r + c.px(6), 17, GRIS, centre=True)

    def des_choix(s):
        c = s.c; x, L = c.m, c.w - 2 * c.m; con = s.ecran == 'conception'; y = c.px(104); M = s.lignes(); sel = min(s.sel or 0, len(M) - 1)
        c.cadre({'conception': 'Conception du panel', 'config': 'Configurer les boutons'}.get(s.ecran, 'Test et config manettes'), 'Haut / Bas : choisir     ' + ('Gauche / Droite : régler     ' if any(m[4] for m in M) else '') + 'Bouton du bas ou Entrée : valider     Bouton de droite ou Échap : ' + ('quitter' if s.ecran == 'choix' else 'retour'))
        for i, (_, t, d, v, reg) in enumerate(M):
            h = c.px(92 if d else 58); on = i == sel; c.boite(x, y, L, h, CARTE2 if on else CARTE, ROSE if on else None); m = y + (c.px(14) if d else (h - c.police(24).get_linesize()) // 2); c.txt(t, x + c.px(26), m, 24)
            if d: c.txt(d, x + c.px(26), y + c.px(54), 18, GRIS, large=L - c.px(52))
            if v: c.txt('‹  %s  ›' % v if on and reg else v, x + L - c.px(26), m, 22, CYAN, droite=True)
            y += h + c.px(10)
        P = [p for p in s.P if p.la]; y += c.px(10)
        if con: c.txt('Conception gardée dans Batocera.' if s.su == (s.nj, s.nb, s.nm) else 'Elle sera gardée dans Batocera pour la prochaine fois.', x, y, 19, VERT if s.su == (s.nj, s.nb, s.nm) else GRIS, large=L); y += c.px(34)
        if s.ecran == 'config': y = c.para('Obligatoires : les 4 directions, A, B, Start, Select et Hotkey. Pour tout autre bouton absent, garde n\'importe quel bouton appuyé et l\'outil passe au suivant.', x, y, 19, GRIS, L) + c.px(8)
        c.txt('%d commande%s reconnue%s : ' % (len(P), 's' * (len(P) > 1), 's' * (len(P) > 1)) + ', '.join(p.nom + ('' if p.carte else ' (pas réglée)') for p in P) if P else 'Aucune manette vue pour l\'instant.' + ('' if s.ecran == 'config' else ' Un panel en mode clavier peut quand même être testé.'), x, y, 19, VERT if P else JAUNE, large=L)

    def des_conseils(s):
        c = s.c; pg = s.pg; x, L = c.m, c.w - 2 * c.m; c.cadre('Conseils et raccourcis', 'N\'importe quel bouton : retour'); g = (L - c.px(14)) // 2; y = c.px(104); H = c.h - c.px(64) - y
        c.boite(x, y, g, H, CARTE); X = x + c.px(24); l = g - c.px(44); z = y + c.px(18)
        for t, d in (('Quel bouton pour Hotkey ?', 'Select, pratique en arcade où il sert aussi aux crédits, ou un bouton à part (Home, Guide).'), ('Jamais Start', 'Le jeu se fermerait dès que tu appuies dessus pour faire pause.'), ('Refaire les boutons', 'Ici, avec « Configurer les boutons ». Ou dans le menu de Batocera : Start, puis les réglages des manettes, puis configurer une manette.')):
            c.txt(t, X, z, 22, CYAN); z = c.para(d, X, z + c.px(34), 19, BLANC, l) + c.px(18)
        c.boite(x + g + c.px(14), y, g, H, CARTE); X = x + g + c.px(38); z = y + c.px(18); c.txt('Raccourcis en jeu', X, z, 22, CYAN); z += c.px(46); h = c.px(34); m = (h - c.police(18).get_linesize()) // 2
        for b, d in (('Start', 'Quitter le jeu'), ('B', 'Menu de l\'émulateur'), ('Y', 'Sauvegarde rapide'), ('X', 'Chargement rapide')):
            u = X
            for i, n in enumerate(('Hotkey', b)):
                if i: u = c.txt('+', u + c.px(8), z + m, 18).right + c.px(8)
                w = c.police(18).size(n)[0] + c.px(24); pg.draw.rect(s.ec, RETOUR if n in ('Hotkey', 'Start') else CARTE2, (u, z, w, h), border_radius=c.px(9)); c.txt(n, u + c.px(12), z + m, 18); u += w
            c.txt(d, X + c.px(210), z + m, 19, large=g - c.px(260)); z += c.px(50)
        z = c.para('B est en bas, Y à gauche, X en haut sur une manette classique.', X, z + c.px(4), 18, GRIS, l) + c.px(6); c.para('Certains émulateurs ne les ont pas tous. Le mode Hardcore des succès bloque sauvegarde et chargement.', X, z, 18, GRIS, l)

    def des_message(s):
        c = s.c; x, L = c.m, c.w - 2 * c.m; t, d, k = s.dit; c.cadre('Configurer les boutons', 'N\'importe quel bouton : continuer'); y = c.px(120); c.boite(x, y, L, c.px(230), CARTE); s.pg.draw.rect(s.ec, k, (x, y + c.px(16), c.px(6), c.px(198))); c.txt(t, x + c.px(32), y + c.px(24), 32, k); c.para(d, x + c.px(32), y + c.px(88), 22, BLANC, L - c.px(64))

    def des_config(s):
        """a gauche la commande, a droite la question ou le choix final"""
        c = s.c; x, L = c.m, c.w - 2 * c.m; bor = s.genre == 'borne'
        if s.ecran == 'appel':
            c.cadre('Configurer les boutons', 'Échap : retour'); y = c.para('Appuie sur un bouton ' + ('du joueur à régler.' if bor else 'de la manette à régler.'), x, c.px(140), 30, CYAN, L); c.para('Deux commandes du même modèle partagent les mêmes réglages : une seule fois suffit pour les deux.', x, y + c.px(20), 20, GRIS, L)
            if not any(p.la for p in s.P): c.txt('Aucune commande branchée pour l\'instant.', x, y + c.px(110), 20, JAUNE)
            return
        t = time.time(); fin = s.ecran == 'valider'; q = s.q; p = (s.fige or s.essai) if fin else Croquis(q, t); c.cadre(('Que veux-tu faire ?' if s.fige else 'Essaie tes boutons') if fin else 'Configurer les boutons', ('Haut / Bas : choisir     Start ou B : valider     A : revenir à l\'essai     Échap : annuler' if s.fige else 'Garde Start appuyé : passer au choix     Échap : annuler') if fin else 'Rien n\'est enregistré avant la fin.     Pour annuler : Échap, ou ne touche à rien pendant 40 s'); c.txt(s.qp.nom, x + L, c.px(42), 18, GRIS, droite=True, large=L // 2)
        y = c.px(104); H = c.h - c.px(64) - y; g = int(L * .56); X = x + g + c.px(14); l = L - g - c.px(14); c.boite(x, y, g, H, CARTE); c.boite(X, y, l, H, CARTE)
        if bor: s.dessin_borne(p, x, y + c.px(16), g, H - c.px(84)); s.pastilles(p, 0, x, y, g, H)
        else: k = min((g - c.px(20)) / 720, (H - c.px(20)) / 420); s.manette(p, x + int((g - 720 * k) / 2), y + int((H - 420 * k) / 2), k)
        u = X + c.px(24); m = l - c.px(48)
        if fin:
            n = len(p.vus & set(p.noms)); N = len(p.noms); tout = n == N
            if s.fige:
                v = s.pg.Surface((g, H), s.pg.SRCALPHA); v.fill((*FOND, 170)); s.ec.blit(v, (x, y)); c.txt('Essai terminé', x + g // 2, y + c.px(20), 26, BLANC, centre=True)
                z = c.para('%d boutons et directions essayés sur %d.' % (n, N), u, y + c.px(20), 20, VERT if tout else JAUNE, m) + c.px(14)
                for i, (a, k) in enumerate(CHOIX): on = i == s.vsel; c.boite(u, z, m, c.px(58), CARTE2 if on else FOND, ROSE if on else None); c.txt(a, u + c.px(20), z + (c.px(58) - c.police(24).get_linesize()) // 2, 24, k); z += c.px(66)
            else:
                z = c.para('Appuie sur chaque bouton et pousse %s partout : tout doit s\'allumer à gauche.' % ('le levier' if bor else 'la croix et les sticks'), u, y + c.px(20), 22, BLANC, m) + c.px(12)
                c.barre(u, z, m, c.px(8), n / max(1, N), VERT); z = c.para('Tout est essayé.' if tout else '%d sur %d essayés' % (n, N), u, z + c.px(16), 20, VERT if tout else GRIS, m) + c.px(18)
                z = c.para('Quand tu as fini, garde Start appuyé.', u, z, 24, CYAN, m) + c.px(10); c.barre(u, z, m, c.px(14), min(1., (t - s.t_start) / s.TERMINER) if s.t_start else 0., ROSE); z += c.px(26)
            r = max(0, 30 - int(t - s.t_val)); c.para('Sans réponse : annulé dans %d s' % r, u, z + c.px(8), 18, JAUNE if r < 10 else GRIS, m)
            if q.passes: c.txt('%d commande%s passée%s.' % (q.passes, 's' * (q.passes > 1), 's' * (q.passes > 1)), u, y + H - c.px(40), 18, GRIS)
            return
        if q.fini(): return
        n, d = q.L[q.i]; c.txt('%d sur %d' % (q.i + 1, len(q.L)), u, y + c.px(20), 18, GRIS); c.barre(u, y + c.px(50), m, c.px(8), q.i / len(q.L), CYAN); z = c.para(d, u, y + c.px(84), 30, ROSE, m) + c.px(10)
        if n == 'hotkey': z = c.para('Select, ou un bouton à part. Jamais Start : le jeu se fermerait à chaque pause.', u, z, 18, CYAN, m) + c.px(8)
        z = c.para('Pousse, puis relâche.' if n in SENS or n.startswith('joystick') else 'Appuie, puis relâche.', u, z, 20, BLANC, m) + c.px(6); z = c.para('Obligatoire.' if n in OBLIGES else 'Absent ? Garde n\'importe quel bouton appuyé pour passer.', u, z, 18, GRIS, m) + c.px(10)
        if q.tenu > .25: c.txt('Passer…', u, z, 20, JAUNE); c.barre(u, z + c.px(32), m, c.px(14), q.tenu, JAUNE)
        elif q.msg: c.para(q.msg, u, z, 20, JAUNE, m)

    def des_borne(s):
        """tous les joueurs du panel a la fois"""
        c = s.c; x, L = c.m, c.w - 2 * c.m; c.cadre('Test du panel d\'arcade'); y = c.px(104); H = c.h - c.px(64) - y; P = s.Q; s.des_aide(next((p for p in P if p and p.la and p.retour()), next((p for p in P if p and p.la), None)))
        B = [s.etat_carte(i) for i in range(len(P))]; n = B.count(1); t, k = ('Tout va bien', VERT) if n == len(P) else ('%d défaut%s' % (B.count(3), 's' * (B.count(3) > 1)), ROUGE) if 3 in B else ('%d sur %d vérifié%s' % (n, len(P), 's' * (n > 1)), GRIS); c.txt(t, x + L, c.px(42), 22, k, droite=True)
        plus = [p for p in s.P if p.la and p not in P and p.tenus] if None not in P else []
        if plus: c.txt('« %s » n\'est pas dans ta conception.' % plus[0].nom, x + L, c.px(74), 17, JAUNE, droite=True, large=L // 2)
        elif s.touche and not any(s.cl): c.txt('Touche reçue : « %s », inhabituelle pour une borne.' % s.touche, x + L, c.px(74), 17, JAUNE, droite=True, large=L // 2)
        col = 1 if len(P) == 1 else 2 if len(P) < 5 else 3; lig = -(-len(P) // col); g = c.px(14); w = (L - g * (col - 1)) // col; h = (H - g * (lig - 1)) // lig
        for i, p in enumerate(P):
            X, Y = x + (i % col) * (w + g), y + (i // col) * (h + g)
            if not p: s.des_attente(i, X, Y, w, h)
            elif i < s.nj: s.des_joueur(p, i, X, Y, w, h)
            else: s.des_pad(p, i, X, Y, w, h)

    def titre_carte(s, i): return 'Joueur %d' % (i + 1) if i < s.nj else 'Manette %d' % (i - s.nj + 1)

    def etat_carte(s, i):
        p = s.Q[i]
        if not p: return 0
        E = [b[0] for b in (p.bilan_borne(s.nb, i == 0) if i < s.nj else p.bilan())]; return 3 if 3 in E or not p.la else 2 if 2 in E else 0 if 0 in E else 1

    def des_attente(s, i, X, Y, w, h):
        """place encore vide : on demande a ce joueur de se presenter"""
        c = s.c; ici = i == s.Q.index(None); c.boite(X, Y, w, h, CARTE, CYAN if ici and time.time() % 1.2 < .8 else None); c.txt(s.titre_carte(i), X + c.px(20), Y + c.px(12), 23, BLANC if ici else GRIS); l = w - c.px(40); y = Y + min(c.px(70), h // 3)
        if not ici: c.txt('Ensuite', X + c.px(20), y, 20, GRIS); return
        y = c.para('Appuie sur un bouton de ce joueur.' if i < s.nj else 'Appuie sur un bouton de cette manette.', X + c.px(20), y, 22, CYAN, l)
        if sum(p.la for p in s.P) <= sum(q is not None for q in s.Q): c.para('Aucune autre commande n\'est branchée pour l\'instant.', X + c.px(20), y + c.px(8), 17, JAUNE, l)

    def des_pad(s, p, i, X, Y, w, h):
        """manette en plus, en petit"""
        c = s.c; e = s.etat_carte(i); B = p.bilan(); c.boite(X, Y, w, h, CARTE, COUL[e] if e else None); c.txt(s.titre_carte(i), X + c.px(20), Y + c.px(12), 23)
        c.txt('Débranchée' if not p.la else {0: p.nom, 1: 'Tout va bien', 2: 'À surveiller', 3: 'Un défaut est repéré'}[e], X + w - c.px(20), Y + c.px(15), 18, COUL[e], droite=True, large=w - c.px(170))
        lg = c.px(44); n = min(len(B), max(1, int((h - c.px(48)) * .4) // lg)); hz = h - c.px(56) - n * lg - c.px(8); k = min((w - c.px(40)) / 720, hz / 420); s.manette(p, X + int((w - 720 * k) / 2), Y + c.px(50) + int((hz - 420 * k) / 2), k); z = Y + h - n * lg - c.px(4)
        for e, t, d in sorted(B, key=lambda b: (-b[0] if b[0] > 1 else 0, b[0] == 1))[:n]: s.rond(X + c.px(28), z + c.px(12), c.px(6), COUL[e] if e else None, COUL[e]); c.txt(t, X + c.px(48), z, 18); c.txt(d, X + c.px(48), z + c.px(20), 16, COUL[e], large=w - c.px(64)); z += lg

    def des_joueur(s, p, n, X, Y, w, h):
        c = s.c; B = p.bilan_borne(s.nb, n == 0); e = s.etat_carte(n); c.boite(X, Y, w, h, CARTE, COUL[e] if e else None)
        c.txt('Joueur %d' % (n + 1), X + c.px(20), Y + c.px(12), 23); c.txt('Débranché' if not p.la else {0: p.nom, 1: 'Tout va bien', 2: 'À surveiller', 3: 'Un défaut est repéré'}[e], X + w - c.px(20), Y + c.px(15), 18, COUL[e], droite=True, large=w - c.px(170))
        lg = c.px(44); bilan = min(len(B), max(2, int((h - c.px(48)) * .38) // lg)); y0 = Y + c.px(50); zone = h - c.px(50) - bilan * lg - c.px(12)
        s.dessin_borne(p, X, y0, w, zone); Q, lp = s.pastilles(p, n, X, Y, w, h)
        z = Y + h - bilan * lg - c.px(4)
        for r, (e, t, d) in enumerate(sorted(B, key=lambda b: -b[0] if b[0] > 1 else 0)[:bilan]):
            s.rond(X + c.px(28), z + c.px(12), c.px(6), COUL[e] if e else None, COUL[e]); c.txt(t, X + c.px(48), z, 18); c.txt(d, X + c.px(48), z + c.px(20), 16, COUL[e], large=w - c.px(64) - (len(Q) * (lp + c.px(6)) + c.px(8) if r == bilan - 1 else 0)); z += lg

    def dessin_borne(s, p, X, y0, w, zone):
        c = s.c; nc = len(RANGEES[s.nb][0])
        # levier, puis deux rangees de boutons en arc comme sur une borne
        r = max(8, int(min(zone * .33, w * .15))); lx, ly = X + c.px(24) + r, y0 + int(zone * .52); d = p.direction(); s.rond(lx, ly, r, FOND, MASSIF)
        for a in range(8):
            v = (round(math.cos(a * math.pi / 4)), round(math.sin(a * math.pi / 4))); q = r * .74; s.rond(int(lx + q * math.cos(a * math.pi / 4)), int(ly + q * math.sin(a * math.pi / 4)), max(3, int(r * (.11 if v[0] and v[1] else .15))), ROSE if v == d else VERT if v in p.dirs else CARTE2)
        k = .34 * r / (math.hypot(*d) or 1); s.rond(int(lx + d[0] * k), int(ly + d[1] * k), max(5, int(r * .36)), ROUGE if p.force else ROSE if d != (0, 0) else MASSIF)
        bx = lx + r + c.px(26); bw = X + w - c.px(20) - bx; pas = min(bw / nc, zone * .40); rb = int(pas * .40); bx += (bw - pas * nc) / 2
        for j, L in enumerate(p.places(s.nb)):
            for i, m in enumerate(L):
                num = p.numero(m); on = p.la and (int(num) in p.tenus if num.isdigit() else p.allume.get(m, 0) > .5); vu = m in p.vus or m.startswith('#'); mal = num.isdigit() and (int(num) in p.rebonds or int(num) in p.coinces)
                u, v = int(bx + pas * (i + .5)), int(y0 + zone * .56 + (j - .5) * pas * 1.02 - math.sin(min(i, 2) * .9) * pas * .16); s.rond(u, v, rb, ROSE if on else JAUNE if mal else VERT if vu else CARTE2, MASSIF); f = FOND if on or mal or vu else GRIS
                t = max(12, min(20, int(rb / c.u * .62))); c.txt((COURTS.get(m, m) if p.carte or m[0] == '#' else '') if p not in s.cl else str(1 + ORDRE.index(m) - 4), u, v - c.police(t).get_linesize() // 2, t, f, centre=True)

    def pastilles(s, p, n, X, Y, w, h):
        """Hotkey, Piece et Start, en bas a droite"""
        c = s.c; pg = s.pg
        Q = [(m, t) for m, t in ((p.hk if n == 0 else None, 'Hotkey'), ('select', 'Select'), ('start', 'Start')) if m in p.carte]; lp = min(c.px(96), int(w * .5 / 3 if len(Q) > 2 else w * .23))
        for i, (m, t) in enumerate(Q):
            t = 'HK' if c.police(16).size(t)[0] > lp - 4 and t == 'Hotkey' else t
            q = (int(X + w - c.px(16) - (len(Q) - i) * (lp + c.px(6))), Y + h - c.px(48), lp, c.px(32)); on = p.allume.get(m, 0) > .5; vu = m in p.vus; duo = m in (p.retour() or ()) and not (t == 'Select' and p.hk == m and n == 0); pg.draw.rect(s.ec, (BLANC if on else RETOUR) if duo else ROSE if on else VERT if vu else CARTE2, q, border_radius=c.px(9)); duo and vu and pg.draw.rect(s.ec, VERT, q, max(2, c.px(3)), border_radius=c.px(9)); c.txt(t, q[0] + q[2] // 2, q[1] + (q[3] - c.police(16).get_linesize()) // 2, 16, (RETOUR if on else BLANC) if duo else FOND if on or vu else GRIS, centre=True)
        return Q, lp

    def des_aide(s, p, suite=''):
        """en bas : les deux boutons du retour, avec leur numero ; ils s'allument quand on appuie"""
        c = s.c; pg = s.pg; y = c.h - c.px(50); x = c.m; h = c.px(30); r = p.retour() if p else None; ht = c.police(18).get_linesize(); m = lambda t, x, k=GRIS: c.txt(t, x, y + (h - ht) // 2, 18, k).right
        if r:
            x = m('Revenir : ', x, BLANC) + c.px(8)
            for i, (n, t) in enumerate(zip(r, ('Hotkey' if p.hk else 'Select', 'Start'))):
                if i: x = m('+', x + c.px(8), BLANC) + c.px(8)
                k = p.numero(n); t += ' (bouton %s)' % k if k and p not in s.cl else ''; w = c.police(18).size(t)[0] + c.px(24); on = p.allume.get(n, 0) > .5; pg.draw.rect(s.ec, BLANC if on else RETOUR, (x, y, w, h), border_radius=c.px(9)); m(t, x + c.px(12), RETOUR if on else BLANC); x += w
            x = m('ensemble', x + c.px(10)); suite = '     ou Échap' + suite
        else: suite = ('Garde un bouton appuyé 6 s, ou Échap : revenir' if p else 'Échap : revenir') + suite
        c.txt(suite, x, y + (h - ht) // 2 - (c.px(2) if r else 0), 18, GRIS, large=max(c.px(20), c.w - c.m - x))

    def barre_fin(s):
        c = s.c
        if s.fin > .1: c.boite(c.w // 2 - c.px(190), c.h // 2 - c.px(50), c.px(380), c.px(100), CARTE2, ROSE); c.txt('Garde appuyé : retour', c.w // 2, c.h // 2 - c.px(32), 22, centre=True); c.barre(c.w // 2 - c.px(160), c.h // 2 + c.px(12), c.px(320), c.px(16), s.fin, ROSE)

    def dessiner(s): {'choix': s.des_choix, 'conception': s.des_choix, 'config': s.des_choix, 'appel': s.des_config, 'reglage': s.des_config, 'valider': s.des_config, 'message': s.des_message, 'conseils': s.des_conseils, 'borne': s.des_borne, 'manette': s.des_manette}[s.ecran](); s.barre_fin()

    def des_manette(s):
        c = s.c; pg = s.pg; x, L = c.m, c.w - 2 * c.m; p = s.vue
        if not p:
            c.cadre('Test de manette', 'Échap : revenir'); y = c.para('Branche ou allume une manette, puis appuie sur un bouton.', x, c.px(150), 28, BLANC, L)
            c.para('Les touches du clavier et les commandes de borne branchées en mode clavier s\'affichent aussi.' if not s.touche else 'Touche reçue du clavier ou de la borne : « %s »' % s.touche, x, y + c.px(20), 22, CYAN if s.touche else GRIS, L); return
        c.cadre('Test de manette'); s.des_aide(p, '     Garde Select 1 s : vibration' if p.carte.get('select', ('',))[0] == 'button' else '')
        # manettes presentes
        y = c.px(104); w = min(c.px(380), (L - c.px(10) * (len(s.P) - 1)) // max(1, len(s.P))) if len(s.P) > 1 else L
        for i, q in enumerate(s.P): X = x + i * (w + c.px(10)); c.boite(X, y, w, c.px(48), CARTE2 if q is p else CARTE, ROSE if q is p and len(s.P) > 1 else None); s.rond(X + c.px(24), y + c.px(24), c.px(7), VERT if q.la else ROUGE); c.txt('%d. %s' % (i + 1, q.nom), X + c.px(42), y + c.px(11), 20, BLANC if q.la else ROUGE, large=w - c.px(56) - (c.px(150) if len(s.P) == 1 else 0))
        if len(s.P) == 1 and p.la and len(s.batt) == 1: c.txt('Batterie %d %%' % s.batt[0], x + L - c.px(20), y + c.px(12), 19, VERT if s.batt[0] > 25 else JAUNE, droite=True)
        # dessin a gauche, bilan a droite
        y = c.px(168); bas = c.h - c.px(150); g = int(L * .54); k = min(g / 720, (bas - y) / 420)
        s.manette(p, x + int((g - 720 * k) / 2), y + int((bas - y - 420 * k) / 2), k); X = x + g + c.px(20); l = L - g - c.px(20); c.boite(X, y, l, bas - y, CARTE)
        e, t = p.verdict(); pg.draw.rect(s.ec, COUL[e] if e else CYAN, (X, y + c.px(14), c.px(6), c.px(58))); z = c.para(t, X + c.px(24), y + c.px(16), 23, COUL[e] if e else BLANC, l - c.px(44)); z = max(z, y + c.px(80)) + c.px(4)
        B = p.bilan(); S = list(p.sticks.items()); r = min(c.px(66), (bas - z - c.px(40) - len(B) * c.px(46)) // 2) if S else 0
        for e, t, d in B:
            if e == 1: pg.draw.lines(s.ec, VERT, False, [(X + c.px(20), z + c.px(13)), (X + c.px(27), z + c.px(20)), (X + c.px(38), z + c.px(6))], max(2, c.px(3)))
            else: s.rond(X + c.px(29), z + c.px(13), c.px(6), COUL[e] if e else None, COUL[e])
            c.txt(t, X + c.px(52), z, 19); c.txt(d, X + c.px(52), z + c.px(22), 16, COUL[e], large=l - c.px(66)); z += c.px(46)
        if r > c.px(24):
            for i, (n, q) in enumerate(S): s.cercle(q[0], X + l * (2 * i + 1) // (2 * len(S)), z + c.px(6) + r, r, 'Stick ' + n)
        # numeros bruts : utiles aux sticks d'arcade et aux manettes inconnues
        y = bas + c.px(14); n = min(p.nb, 32); a = min(c.px(36), (L - c.px(130)) // max(1, n) - c.px(4)); ou = c.txt('Numéros', x, y + (a - c.police(16).get_linesize()) // 2, 16, GRIS).right + c.px(16)
        for i in range(n):
            u = ou + i * (a + c.px(4)); o = i in p.tenus or i in p.coinces; mal = i in p.rebonds or i in p.coinces
            pg.draw.rect(s.ec, ROSE if o else JAUNE if mal else VERT if i in p.bruts else CARTE2, (u, y, a, a), border_radius=c.px(7)); c.txt(str(i), u + a // 2, y + (a - c.police(16).get_linesize()) // 2, 16, FOND if o or mal or i in p.bruts else GRIS, centre=True)
        y += a + c.px(8); m = ''
        if time.time() - s.vib < 2 and s.vibp is p: m = 'Vibration envoyée.' if getattr(p, 'vibre', 0) else 'Cette manette ne vibre pas ici.'
        elif not p.la: m = 'Débranchée depuis %d s. Rebranche-la : l\'essai continue.' % (time.time() - p.perdu)
        elif s.touche: m = 'Touche du clavier ou de la borne : « %s »' % s.touche
        if m: c.txt(m, x, y, 18, CYAN if p.la else ROUGE, large=L)

    def tour(s):
        t = time.time(); fiable = t - s.av < .03; s.av = t   # une image en retard : les appuis arrivent groupes, on ne juge pas
        for e in s.pg.event.get():
            a = s.man.lire(e); choix = s.ecran in MENUS
            if choix and a:   # dans le menu, un bouton sert a choisir
                s.choisir(a)
                if e.type in (s.pg.KEYDOWN, s.pg.JOYBUTTONDOWN): continue
            s.evenement(e, t, fiable)
        a = s.man.repeter()
        if a and s.ecran in MENUS and a not in ('ok', 'retour'): s.choisir(a)
        s.suivre(t); s.dessiner(); s.pg.display.flip()

    def boucle(s):
        h = s.pg.time.Clock()
        while s.go: s.tour(); h.tick(100)
        for p in s.P: print('bilan', p.nom, p.verdict()[1], p.bilan(), 'rebonds', p.rebonds, flush=True)
        s.pg.quit()
        if s.relancer and not E('T_RACINE'): subprocess.Popen(['/bin/sh', '-c', RELANCE], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


if __name__ == '__main__': App().boucle()
