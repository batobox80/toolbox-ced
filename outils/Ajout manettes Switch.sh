#!/bin/bash
# Ajout manettes Switch pour Batocera 1.1 (Modif 061) - appaire les manettes de type Switch en Bluetooth
# A deposer dans /userdata/roms/ports (partage reseau : share\roms\ports), puis a lancer depuis "Ports".
export DISPLAY="${DISPLAY:-:0}"; R="${T_RACINE:-/userdata}"
D="$R/system/manettes-switch"; mkdir -p "$D" "$R/system/services" "$R/system/logs"
P() { awk -v m="$1" 'f&&/^#__[A-Z]*__$/{exit} f{print} $0==m{f=1}' "$0"; }
P "#__BT__" > "$D/switch_bt.py"; P "#__ECRAN__" > "$D/ecran.py"; P "#__SERVICE__" > "$R/system/services/manettes_switch"; chmod +x "$R/system/services/manettes_switch"
[ -n "$T_RACINE" ] || { batocera-services enable manettes_switch; [ "$1" = --maj ] && "$R/system/services/manettes_switch" start; } >/dev/null 2>&1
[ "$1" = --maj ] && exit 0
exec python3 "$D/ecran.py" > "$R/system/logs/manettes-switch.log" 2>&1
exit
#__BT__
# Manettes Switch pour Batocera (Modif 061) : nom Bluetooth attendu par les manettes, puis appairage automatique
import json, os, re, subprocess, sys, time, urllib.request
import dbus
NOM = 'Nintendo Batocera'; DUREE = int(sys.argv[2]) if len(sys.argv) > 2 else 90
MANETTE = re.compile(r'pro controller|joy-?con|nintendo|switch|game ?pad|wireless controller|8bitdo|snes controller|nes controller|n64 controller|joystick', re.I)
B = dbus.SystemBus(); DEV, ADA, PRO = 'org.bluez.Device1', 'org.bluez.Adapter1', 'org.freedesktop.DBus.Properties'
def dire(*a): print(time.strftime('%H:%M:%S'), *a, flush=True)
def afficher(t):
    dire('ECRAN', t)
    try: urllib.request.urlopen('http://127.0.0.1:1234/notify', t.encode(), timeout=3).read()
    except OSError: pass
def objets(): return dbus.Interface(B.get_object('org.bluez', '/'), 'org.freedesktop.DBus.ObjectManager').GetManagedObjects()
def adaptateur(): return next((p for p, i in objets().items() if ADA in i), None)
def est_manette(d):
    c = int(d.get('Class', 0)); n = str(d.get('Name') or d.get('Alias') or '')
    return c & 0x1f00 == 0x500 and c & 0x3c in (4, 8) or bool(MANETTE.search(n)) or str(d.get('Icon', '')) == 'input-gaming'
def nommer(p):
    P = dbus.Interface(B.get_object('org.bluez', p), PRO)
    if str(P.Get(ADA, 'Alias')) != NOM: P.Set(ADA, 'Alias', NOM); dire('nom Bluetooth ->', NOM)
    P.Set(ADA, 'Pairable', True); return P
# Certaines copies de manette PS4 repondent avec la fiche d'un telephone : on range la bonne fiche a la place, sinon Bluetooth refuse de les connecter
FICHE_PS4 = '36011F0900000A000100010900013503191124090004350D3506190100090011350319001109000535031910020900093508350619112409010009000D350F350D350619010009001335031900110901002513576972656C65737320436F6E74726F6C6C65720902000901000902010901110902020808090203080009020428010902052801090206358735850822258105010905A10185010930093109320935150026FF0075089504810209391500250775049501814205091901290E150025017501950E8102750695018101050109330934150026FF007508950281020604FF850209249524B10285A309259530B102850509269528B10285120927950FB1020600FF85110920954D810209219102C009020B09010009020D280009020E2800'
def fiche(p, m, d):
    if not re.match(r'usb:v054Cp(05C4|09CC)', str(d.get('Modalias', ''))) and not (str(d.get('Name', '')) == 'Wireless Controller' and int(d.get('Class', 0)) == 0x2508): return
    a = str(dbus.Interface(B.get_object('org.bluez', p), PRO).Get(ADA, 'Address')); f = '/var/lib/bluetooth/%s/cache/%s' % (a, m)
    try: t = open(f).read()
    except OSError: t = '[General]\nName=Wireless Controller\n'
    if '3503191124' in t.upper(): return
    t = re.sub(r'\[ServiceRecords\][^\[]*', '', t).rstrip() + '\n\n[ServiceRecords]\n0x00010001=' + FICHE_PS4 + '\n'
    with open(f + '.x', 'w') as g: g.write(t)
    os.chmod(f + '.x', 0o600); os.replace(f + '.x', f); dire('fiche PS4 ajoutee', m[:8])
def entrees():
    with open('/proc/bus/input/devices') as f: return re.findall(r'N: Name="([^"]*)"', f.read())

def appairer(p):
    A = dbus.Interface(B.get_object('org.bluez', p), ADA); subprocess.run(['modprobe', '-a', 'hid-nintendo', 'hid-playstation'], capture_output=True)
    panneau = subprocess.run('batocera-services status ipixel_panel 2>/dev/null', shell=True, capture_output=True, text=True).stdout.strip() == 'started'
    if panneau: subprocess.run(['batocera-services', 'stop', 'ipixel_panel'], capture_output=True); dire('panneau LED en pause')
    essais, faits, vus = {}, set(), set(); fin = time.time() + DUREE; cherche = False
    try:
        A.SetDiscoveryFilter({'Transport': dbus.String('bredr')})
        afficher('Manettes Switch : appuie 3 secondes sur le petit bouton SYNC de chaque manette')
        while time.time() < fin:
            if not cherche:
                try: A.StartDiscovery()
                except dbus.DBusException as e: dire('recherche', e.get_dbus_name())
                cherche = True
            time.sleep(1)
            for q, i in objets().items():
                d = i.get(DEV)
                if d is None: continue
                m = str(d['Address']); n = str(d.get('Name') or d.get('Alias') or m); vu = 'RSSI' in d
                if vu and m not in vus: vus.add(m); dire('vu', m[:8], n, 'classe %06x' % int(d.get('Class', 0)), d.get('Icon', '-'), 'manette' if est_manette(d) else 'autre')
                if not est_manette(d) or d.get('Connected') and m in faits: continue
                if d.get('Connected') and d.get('Paired'):
                    subprocess.run(['batocera-bluetooth', 'save'], capture_output=True); faits.add(m); dbus.Interface(B.get_object('org.bluez', q), PRO).Set(DEV, 'Trusted', True); afficher('Manette connectée : ' + n); continue
                if not vu or essais.get(m, 0) >= 4: continue
                D = dbus.Interface(B.get_object('org.bluez', q), DEV); essais[m] = essais.get(m, 0) + 1
                A.StopDiscovery(); cherche = False
                if d.get('Paired'):   # elle demande un appairage alors qu'une ancienne liaison existe : on repart de zero
                    dire('ancienne liaison effacee', n); A.RemoveDevice(q); break
                afficher('Manette trouvée, appairage : ' + n)
                try:
                    fiche(p, m, d); dbus.Interface(B.get_object('org.bluez', q), PRO).Set(DEV, 'Trusted', True); D.Pair(timeout=25); dire('appairee', n); fiche(p, m, objets().get(q, {}).get(DEV, d))
                    try: D.Connect(timeout=20)
                    except dbus.DBusException as e: dire('connexion', e.get_dbus_name(), e.get_dbus_message())
                    time.sleep(2); fin = max(fin, time.time() + 45)
                except dbus.DBusException as e:
                    dire('appairage refuse', n, e.get_dbus_name(), e.get_dbus_message())
                    try: A.RemoveDevice(q)
                    except dbus.DBusException: pass
                break
    finally:
        try: cherche and A.StopDiscovery(); A.SetDiscoveryFilter({})
        except dbus.DBusException: pass
        subprocess.run(['batocera-bluetooth', 'save'], capture_output=True)   # garde les manettes apres un redemarrage
        if panneau: subprocess.run(['batocera-services', 'start', 'ipixel_panel'], capture_output=True); dire('panneau LED relance')
    c = [str(i[DEV].get('Alias')) for i in objets().values() if DEV in i and i[DEV].get('Connected') and est_manette(i[DEV])]
    dire('connectees :', c, '| entrees :', [e for e in entrees() if MANETTE.search(e)])
    dire(subprocess.run("dmesg | grep -iE 'nintendo|playstation|hid-generic 0005|0005:' | tail -12", shell=True, capture_output=True, text=True).stdout)
    afficher('%d manette%s connectée%s' % (len(c), 's' * (len(c) > 1), 's' * (len(c) > 1)) if c else 'Aucune manette connectée. Remets-la en mode SYNC et recommence.')

p = None
for _ in range(30):
    try: p = adaptateur()
    except dbus.DBusException: pass
    if p: break
    time.sleep(2)
if not p: dire('pas de Bluetooth'); sys.exit(1)
nommer(p)
if sys.argv[1:2] == ['appairer']: appairer(p)
#__SERVICE__
#!/bin/bash
# Manettes Switch (Modif 060) : au demarrage, donne au Bluetooth le nom attendu par les manettes Switch
case "$1" in start) setsid python3 /userdata/system/manettes-switch/switch_bt.py nom >/tmp/manettes-switch.log 2>&1 </dev/null & ;; status) echo started ;; esac
exit 0
#__ECRAN__
# Manettes Switch pour Batocera 1.0 (Modif 060) : ecran d'appairage
import os, re, subprocess, sys, threading, time
import xml.etree.ElementTree as ET
E = os.environ.get; ICI = os.path.dirname(os.path.abspath(__file__))
FOND, CARTE, CARTE2, BLANC, GRIS = (18, 14, 34), (36, 28, 62), (62, 40, 104), (244, 240, 255), (169, 159, 200)
ROSE, CYAN, JAUNE, VERT, ROUGE = (255, 92, 172), (72, 220, 232), (255, 206, 92), (96, 230, 150), (255, 104, 104)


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
    DUREE = 120

    def __init__(s):
        os.environ['PYGAME_HIDE_SUPPORT_PROMPT'] = '1'
        import pygame as pg
        s.pg = pg; pg.display.init(); pg.font.init(); pg.joystick.init(); t = E('T_SIZE'); s.ec = pg.display.set_mode(tuple(map(int, t.split('x'))) if t else (0, 0), 0 if t else pg.FULLSCREEN)
        pg.display.set_caption('Ajout manettes Switch'); pg.mouse.set_visible(False); s.man = Manettes(pg); s.c = Toile(pg, s.ec); s.c.inverse = s.man.inverse; s.go = True; s.p = None; s.msg = []; s.chercher()

    def chercher(s):
        s.t0 = time.time(); s.msg = []; s.p = subprocess.Popen(E('T_CMD', 'python3 %s/switch_bt.py appairer %d' % (ICI, s.DUREE)).split(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, text=True, errors='replace')
        def g(p):
            for l in p.stdout:
                print(l.rstrip(), flush=True)
                if ' ECRAN ' in l and 'SYNC de chaque' not in l: s.msg.append(l.split(' ECRAN ', 1)[1].strip())
        threading.Thread(target=g, args=(s.p,), daemon=True).start()

    def marche(s): return s.p.poll() is None

    def action(s, a):
        if a == 'retour': s.go = False
        elif a in ('ok', 'start') and not s.marche(): s.chercher()

    def dessiner(s):
        c = s.c; x, L, y = c.m, c.w - 2 * c.m, c.px(112); m = s.marche(); c.cadre('Ajout manettes Switch', 'Bouton de droite ou Échap : quitter' if m else 'Bouton du bas : chercher encore     Bouton de droite : quitter')
        for n, t in enumerate(('Éteins ta console Switch, ou éloigne-la.', 'Sur la manette, garde le petit bouton SYNC appuyé 3 à 5 secondes (en haut, près de la prise USB). S\'il n\'y en a pas : Y + HOME.', 'Quand les lumières défilent, attends. Une seule manette à la fois.')): c.txt(str(n + 1), x, y, 26, ROSE); y = c.para(t, x + c.px(40), y, 22, BLANC, L - c.px(40)) + c.px(8)
        y += c.px(12); r = max(0, s.DUREE - (time.time() - s.t0)); c.txt('Recherche en cours…' if m else 'Recherche terminée', x, y, 20, CYAN if m else GRIS); y += c.px(36)
        if m: c.barre(x, y, L, c.px(14), .12 + .76 * abs(time.time() % 3 / 1.5 - 1), CYAN)
        y += c.px(34)
        for t in s.msg[-5:]: k = VERT if 'connectée' in t and 'Aucune' not in t else JAUNE; c.boite(x, y, L, c.px(52), CARTE); c.txt(t, x + c.px(20), y + c.px(12), 21, k, large=L - c.px(40)); y += c.px(60)

    def boucle(s):
        h = s.pg.time.Clock()
        while s.go:
            for e in s.pg.event.get():
                if e.type == s.pg.QUIT: s.go = False
                a = s.man.lire(e)
                if a: s.action(a)
            s.dessiner(); s.pg.display.flip(); h.tick(30)
        if s.marche(): s.p.send_signal(2); s.p.wait(20)
        s.pg.quit()


if __name__ == '__main__': App().boucle()
#__FIN__
