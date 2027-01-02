#!/bin/bash
# Toolbox LE CED pour Batocera 3.2 (Modif 103) - installe des outils pour Batocera, a la manette
# A deposer dans /userdata/roms/ports (partage reseau : share\roms\ports), puis a lancer depuis "Ports".
export DISPLAY="${DISPLAY:-:0}"
D=/userdata/system/toolbox-ced; mkdir -p "$D"
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0")
tail -n "+$N" "$0" > "$D/toolbox.py.tmp" && mv "$D/toolbox.py.tmp" "$D/toolbox.py"
exec python3 "$D/toolbox.py" > "$D/journal.log" 2>&1
#__PYTHON__
# Toolbox LE CED pour Batocera - Modif 103 : installe et met a jour les outils publies sur GitHub
def _langue():
    """choix fait dans la Toolbox LE CED, sinon langue de Batocera"""
    import os, re
    R = os.environ.get('T_RACINE', '/userdata'); L = os.environ.get('T_LANG', '')
    for p, m in () if L else ((os.path.dirname(os.path.abspath(__file__)) + '/langue', r'(\w\w)'), (R + '/system/toolbox-ced/langue', r'(\w\w)'), (R + '/system/batocera.conf', r'(?m)^\s*system\.language\s*=\s*(\w\w)'), (R + '/system/configs/emulationstation/es_settings.cfg', r'name="Language" value="(\w\w)')):
        try:
            with open(p, encoding='utf-8', errors='replace') as f: L = re.search(m, f.read())[1]; break
        except (OSError, TypeError): pass
    return 'fr' if L.lower().startswith('fr') else 'en'


if 'LANGUE' not in globals():
    LANGUE = _langue(); _DICO = {}
    if LANGUE == 'en':   # les textes du programme sont remplaces par les anglais avant de le lancer
        import ast, base64, json, sys, zlib
        _DICO = json.loads(zlib.decompress(base64.b85decode('c-oCvO>Y~?5&bI-0fG`h9yp622y~-JTB}`}bR^0P1AA%CG|65yrzhP#l!YLGug*WnEvIC)0dfkELvH3j*<X@Z)jc1iq-YJ>81_d^SJkUmujfxkgR-oRaz|%JLs{m^9GxCrsbFgwIhXk@e*dA?A@CA<!obj$L6>#hm7Zze?m>Ak?|FRg?uA@QU1H+BG`eV3FSXl{jkVQY^Vr&2Py1)J#?KGR<9TXJJWnkiFH0Y!iDyjD@nyO<aiw%SHQGJ+{@hL3&CTkq<G0Q#MMs+}x6vgpd!tM3*BE=}?85AR+$aq4v)Z&PcMljG*^<sXaBlZg;F0TKt4bB^ARDAXHn)4Iq?19jPZug6U@PI2Ebb4cfBy9M!xc1idh}M77*r|V&a!8xN5_TmwG+n$Ch%;R^oU^}hdm8@9`^0ggx*wm<+c`Qam7ukK2|CZ3dV5avu78(Cl|YZ#2T9^Y{}N%wA-6zFS6e(#f7EA^3yqwy>7=|H)Dl(Yon)c)9-K7?{De%+}1&CrC4Z1fgTtmR@N5HOm6dagr?4KMT7%S6uXCZ?gnUXXD3P&+W)auLir#n1B_*~f6e2!LVK~SjmZek&gzeFFORSm^yeJLZ7GUcEF`i}i!oA%8o{z{tcbm3FbX3<(aPQDd@U<1bWJUeURAPS`zV&QF9f?0i#pJD>&U!vXTmFk1o4t9y;_I<3ZI|hFkICypZJAi{_?{;d#3g<Q@PbE85B@ETsynb^@f=tK8l62cb*Zy`)qa(8&!q~`pcj;E#}3S{|Lb#!O3?2sJjsqt~h@E6)+nsqFs58mATSe!1;-_#B_C4JMy)(^;Q`{1gB$}q7q9ug|ZdK`fw(KyQi{c){A9(X~a?jVRb3q4aM(%3up$4t5KqS?6D|M)JN?R+6vLH5L%I|AY=u4P}&gm1~BppM#vn{S1MH~1U>+fhrtqsRajwzV54G*{D(C*6>6(<MWB6SWT@mVqgxZL)LV(V%*0!TW1h=kbLFJi{Z0IU!_fPi9d|OCUfQ}WGI3KCaHZXm^<4i7RV<8NIF(#_+V`fe9(h47da`m(JhpU7317*0{`u|!Xh5a7m10Z)xKG$VMd{XFW5`o>>!5th;K<&U#>#@S_EZQ@W59yE#o@i$!Zp*k0A@oRiW8aVyB|HpiQ==a7nyj!dvJQGmAIs$1bJt%!&1<|>-oA{I$SF-&OODZSq!dfu*Kxk0YpY@fFXVgz-4M|yN4&<DDc-{y+O2M2C{xl<+e5jCvnl*QN>Hg5wa`}vM{91BoG|0BR{mjAzT4f6*lGI<Wj{fBc#o0q_ka4k+xP?Q)E$NcnhqM6Lw`|!mjT<6+E4x89a>&1`%i_47ow**7;fkL41Ohvs8H8=3$jyw9qRIJkH^T4qxx35JBVse54aUo6lz3%jx{`Pqanx<-dn@$4xt#f%WgfRNo)%mzux{nibria*4dz6<Som2c27M7WN~XmW$oLHZd?%TFq3qg~&i|<SNFiO#~^4nrntNU~d%FD+BXzkIuY;fTZ%n>W-akX-M6?)o2KbK&ZVkQKX=^;AN#3IuH`if9kd%TOw`4aOe~pZCbKw<2^5gLmPueNBs6|K=PPS6a;CntS3GRha3D$u7Jg;qX%ugn2g16JUXQ*ym1qiTGokG&v>obbI&{zcMu4TKNWX6tRr6XR@=o2fF=>L78{GmP!Hi3X03ujWhe>9phnpiZ5pFO@%oar;&)P$kc`8qcjx(3qH=ZxKK8vLNm!x8tF)FvSk()obJnJrNctWXQAivJy2#*P%c)sYTnSSI7mouQ#FH47ZBeQ+(OwRab0Ni2-E~IxF%#>aVFMd`1ux`QmP~QL0BRdM8f-9l!P~CbV+9-pT~KijREfSB!6S5txX#iALA`<(+^n`%Qxk@-nlcM_vvhZ$O~9oG6W*<n3QckFxOc3w1n-b844F89Y9=~hG59b0!2g^(9Y}LPdRxzcZB%vQn>#E}Nm`GhK4oo6%UJ!ycAJSelG}aT1<(j<j6m|(4GK1AXGWxCNyeTfMP$@6U@vieT?ubDiR-Bw!tc=Jjxl<&dk9h|nm3lbCsjsxyk(Y+W85VoesLf~vWQN#4T10*dwm>E(wyoR^85$nwq*;^l_6~(qnF&HPXl4FBMsl0Ixb1Y*KkO`rk(iJaq;Ue{_!WZTUoB+b(No*!|3Ps_4e{Y5Ct{ohAYzQB$5snlZzce(xs*DGv2U&YiWNo)9h0#a{}v?y4u?tk=&!rxY8y(#tZYo1*p$_=#2~O3f7`612wLPHhH+$`_S+f!<ycch&g9OM<^PWxJ65#8DHN!6-M(U4459t;7u7rUxvsA-_+FHK#SCLA|*`NX0MlG8I5(FlZtY1Ek<K;eR(k*OsFPj&2#H*?-rg$TGn|iHWgP>Y{#jzn8A1drl{432y<(8pfr~dVC^n0shlK3<Ni_`Mk$K1g?zlp7agi`Dfa39Z|ht)^Hsc8GcycN#@BQ4?rQg!IR$t;7=38J?WA6n8esa;Ly!nvTcpJhZFDK2%dc_;eFVs@b9$xrIkDvxLrg2oiS9)+i|p4FXuK*darHc)%@hl4bb-&&H_|cAe0=rxa=QCWL7h#<{9&eT#okh0s5y~lllV5XvJU;~opk|xcr_SZ&aTDpUlWCVQ{O7;{<OuY*nLTHo{DXh32>0OBh=(+NDb}-*AgL9NY>wvZPTX4_*!nc-JpvA0m8F>May3U8g#K!5`FfL{DuJF_b@?Cujhlwgq=*!<55&USL64y%PR`$cs#lm12LJ+zKv5(QMaNgzA~ZEz`+qDL>0%rM;6D8AYrIP#fJ!D4P7tL8f^b^5qX+ck>|%zk9G`uuL9vQd+J@HWA0c9y*Cr!(p=j6@*#e~8Cv2Zjn)_?iC?p@sUSaU=0u0L&>DQk&<;F_4A4(B#|rNYhccp*bKt#n4o@n~QYRHa2I)sw+t`@&4Jn``F?{-_$HO4_R&UH_H*+yMxtWUL?B*SHfXPG*=3+J-j$?};C9#k2HYWa{7gG1QKSb#Bjc~kNV*mTEudx;X3x(f#h)R0p=qsu*4cEap@A;;;r>rx9i~a&S!;=O@JEPlx@ETF;Zgv&K$)W20`O{x1v=t0HkPm%zAlXnm6fbTS$}I5#10|!E(WBOw53XLVOq7aOyU!Ps!Nr*FhU5ACa(WRz4X+FosE}wo_-4b`z9I5Wo}@(Z&2LKIbYvYDOw}C^b};P2?U4r9Z~vV!a1L$!4&=rzmg<fI3LQ~%Q=$jSnqnf;M<vtUp8bg>{n^9{o4czrL}w$9o1C8tM-+_?T_?e@lsayYYNI%%I$`crhEs&7K9;$yZa%{;Nl=b8BK`k#Z-n(3{kkKGA5?_iQ)2j;cO6KWCttvgAo4{cs{uc_q}uOe-M5F>X?WImpS#-0_%)A}$!xi#1OO+T$O(Otq{|SfoWI*U%eSUp%kTB@qd)%-pkS`Z')))
        class _Traduire(ast.NodeTransformer):
            def visit_Constant(s, n):
                if type(n.value) is str: n.value = _DICO.get(n.value, n.value)
                return n
        if __name__ == '__main__':
            with open(__file__, encoding='utf-8') as _f: _a = ast.parse(_f.read())
            exec(compile(_Traduire().visit(_a), __file__, 'exec')); sys.exit()


def mot(t): return _DICO.get(t, t)   # textes lus dans un fichier


import hashlib, json, os, re, shutil, signal, subprocess, sys, threading, time, urllib.request
import xml.etree.ElementTree as ET
from urllib.parse import quote
VERSION = '3.2'
E = os.environ.get
BASE = E('TOOLBOX_BASE', 'https://raw.githubusercontent.com/batobox80/toolbox-ced/main')
SORTIES = E('TOOLBOX_SORTIES', '' if E('TOOLBOX_BASE') else 'https://github.com/batobox80/toolbox-ced/releases/download')   # GitHub y compte les telechargements, sans rien savoir des gens
RACINE = E('T_RACINE', '/userdata'); PORTS = RACINE + '/roms/ports'; D = RACINE + '/system/toolbox-ced'
CHOIX_LANGUE = D + '/langue'; MOI = 'Toolbox LE CED.sh'; DRAPEAU = 'fr'; PROGRES = E('T_PROG', '/tmp/ipixel-dmd.progres'); PANNEAU = RACINE + '/system/ipixel-dmd'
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
        if LANGUE != 'fr': o.update({k: v for k, v in o.get('en', {}).items() if k in ('nom', 'notes', 'court', 'texte', 'infos', 'suite', 'attente', 'carte', 'desc')})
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
    if americain(g):
        x = g.find('lang')
        if x is None: x = ET.SubElement(g, 'lang')
        x.text = DRAPEAU
    ecrire_liste(p, R)


def americain(g): return g.findtext('lang') in (None, '', 'en') and not g.findtext('region')   # sans langue, Batocera met le drapeau americain, et ecrit parfois « en » lui-meme


def ecrire_liste(p, R):
    ET.indent(R)
    with open(p + '.nouveau', 'w', encoding='utf-8') as f: f.write('<?xml version="1.0"?>\n' + ET.tostring(R, encoding='unicode') + '\n')
    os.replace(p + '.nouveau', p)


def drapeaux(L):
    """drapeau francais pour la Toolbox et ses outils deja dans Ports ; une autre langue ou une region choisie a la main est gardee. Vrai si la liste a change"""
    p = PORTS + '/gamelist.xml'; C = {'./' + n for n in L}; n = 0
    try:
        R = ET.parse(p).getroot()
        for g in R.findall('game'):
            if g.findtext('path') in C and americain(g):
                x = g.find('lang'); x = ET.SubElement(g, 'lang') if x is None else x; x.text = DRAPEAU; n += 1
        if n: ecrire_liste(p, R)
    except (OSError, ET.ParseError) as e: print(repr(e), flush=True); return False
    return n > 0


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


# polices Chakra Petch et Silkscreen (SIL OFL 1.1), icones originales : 32 x 32, une lettre par couleur
POLICE = 'c-p0W31Ade^7nf^lS~qFham)#kTA^j5E2NPoDd)hArKM{IVBLtJvks36Ao8IP(eizSw%ruK~V%&1yK=1@nFNHtPAR9RaT6yaaYzAca6F+J>TzD_e>^$$A7={)O2_Cd-ba7Rn@Ea`b`*Tj0Lh=nU0lA%$<;@AE7T~Ea^^Q3nxyWHZ$rkSuMDKmoej+i8E*CB&;9Mz}Tdnc%C?I=7^+)16JfS#;b8(Qof|LaZ>c+3ygXB19!<@y0j7aVAQ`AXCM3Gl~sTH@rze*xrs6Pqw31i3c2fxC-CetAhj9@uMXV|)E$ERA=OJ9E1vzspnkYN#h5O4aYK3ON6P1)Fy@W&eD{*l6^-l@whq^mP(G%<bV;T4z3g3JZ831)G&U@CIA3B(Xum`}XF^uM7Y}^CZ&6U@w>}2l7r?MT-%|3PICm_}&Frr3eowz${~>M-Ok(OE>gX;hZ!xAn-CeDGsozeNJpcYgm_M;x)EdXUu6nKmCB0;mZp0HN-HkJ21?rhEWJx@ZQFHD;gJ<ROxdk!oH5L<N(RjEdrK&s$8Kq++nNFI*ia6>?tC-(Uf$llxC2e7O(t4Ij@D#59%z~sjIA0CvfbA&r9LwW=tUv|lyMPY>|CBOWgmf#)3}tz`2%HaU@I2~V3tXJ_p}4*UWp2^RJ%V!!OOvu#U)<+i18Z53u9ihhH-rDh;9bBZW|h)d(occzE}U;**^&ix1<V8#QybR+zZ30>=aX4Bbe9PzP{DZ~&<6OD_j8_rjM=Oka?S?bNgCv%-nGzIoOO>=yV(SVXy<;MgTeP5(B&4CnF!gh0{$&zI}e@eAZtEw8t{LxX#Nzl@_nd(JMNc3AE~&W2^dX%mn2o8tb}^Y&~6>t8^9v?I@H_4O#ETi*YjS=VbQuZEI~I5aD*kWPgy)*82cD!fV7Xrb06pfAX(9tRV~AdSc3E>OW@zZ#=K#9(;&+<7Ru|<Mm^4jxG%){Nt6LdD*zq1J_q~!gbjlZBLE3}H_L>#XOgXo{@H+X!Uh^~7X2HKGXKVPyao#i;^;aD02<QW;C((|G_E(IZUN2%a6b-b6Y7_MXNBbvFz0Ll;*;}jz%;-;fQ9JKNFL5&_<byjea-suIjj#jmB?Ee>x*wrXFY$5&cVRw*$9@wZeh<eC!ZP9Hzp#+;&hV#C9+X$Cwr04hzWCJ^IaZ%>HbR_FD(YWz9MR}m)IrV>~?R?e#`c;t?XHLjJ?YCv+ZmLdzd}P?qiR!jcgm+#O`N@*$eDN_8@x&{P}^;02TyVM%Isovq<nC%?5#o!7L7an81dE%S4vKQdt^HC%ztGyV%R@N%luJnvF+{%43t*6gHJjW7F9jHkaMV=CLBSfK{+6W@pu`mesLF*2J3GQnrl!j-6nSvLo#G>;d*PJHVb{2iYGGk<PK#*>d(2JIWqsZ?JdRn~>~Ib{Bh#9cK@*x7m8Og6(DZunp{9wuO0<{(KMt4a}GMvoL5hgoUz!tUrrj126`~G7B@YA<W9m>=2V#G8>85ZG*;#u^L3xOg097IF@Cx95#U!Lcfz)0h`Tcu$gQYo5<#~5?0I>vNE;^JygmX*kZPX)iVdHWG!qcE7vq0i58MUr4VvgfZv1cJoo0YJeSYscD|Ia<{S7<eu96*|IWXaxD+5oNF$_tX`ZxP+9Yk4j!CDaccn|xW!)g%FkO*uneGAI5#5J+Z+$pM&(Zpc`kDGg`eyz8`u+Mh^yl;)Ucp|GURJMUuPm=ZuN%F#dL8xp&^yR`q<6XZUEU9R@A7`y`-t}i12+sb*bG^QLc@)Q3PYn|qv1)zA;Vt`|28;%qJ83gQhjoKruzKGXT8rGKA-#g`NsQZ`PTYw^F8GImT#NyXTD$i{^%FvH{37Jug-6|-)(-|{r=$B-bd;a*2mUoVV|4(?C5i{&j<eg{%QUb{VV)8`tS9B&i`fq6aMe|f9n5DfD{lGU<nu>P#&-};NF0}0e=kW3~&a<22KxL7+4p$Ch+0FmjeG1_>aJ@AfF&((BPmEL8F6mgGz!{1>F_&Fpk%QI)iP&^MY3e-ygg`_+0QO!QY1XgbWE87cwoRJY;9choJ$X=Fsxc?V%S!zYgsV3kr)5%LvO0yD_XKY*W~du)|^RhJ6zD6<IiwmSS8p2#@5pFq0f>Fmatp$9?L%mt`tlnalWgyHqJ1>&|`hNp9d)rH#SksGjZt_<=-Y=qWyqopIyua^p|;!Y_5>TYKSq=$!0@KkLSy>4jhA#-9~<Tw|=)-3>W{VC#$<W7Q+Y1Yu&0JjA4vhVXplFt1W9pH5rJ)1@hjC1Ha!x3%I_<%=&$$10UK_*mr)_zj|%R1Zo%@Djw3u-I^;0iRf&mLi*s;yc!u$Db-4Hn~R0=Ji9Z3O6PuDql*+N>2=%e58ioH}od!S>-}v<A^_sh?5C=6`%*c(n8We%>+7zkZ@aCiVb8loA{&#N6Pt(jPogu2IZwD{y|g20$Xyra&vmJZ9#*e;EW~;gF()-uE}5nW2O|F;4CH0Bolf5wTsy8!RblKPb>=xsu<AJB%0w@dgu;Knwgvv6cso)S8WkG6p}ASJ6^&TAa{r%)|?h1$A;wbgDow}G`=z;L+O%^wJ5_|D$@Dw>54yU1)<g>sO3wVN1YIG6cQT_HQ9_NV{DrA2<lc<@q-+-AAOX2Wk?f2fhSb(VcXMBR-8_UjH2z~ph7Jh-A5k(Lb->}RrYd+(qB4OeyZ%Pa##VCCaVe3tS^hKL&e|a#-HwmU+TuU_QLnjImruPO)57-NG3NoA*MY3S7i$yrL;Q0$ou8WC0Fm(qNMTK-ZiDfhEV@bMgO*CWVEGk<$g`d^PWANwz@+3cazrQVoiQ%FT@sN3K4BO_*jQSc>_%<7kEN<E+3}6C)zClzsFHtN99cg4u|ki;hA{C!%3!aRX6MoA*&O!3Z6>3QSqlW{0G1%l5SLdtA_ulXu*TdNr6Yp5h&lKaw@D4l7d--DWWNTvkeB^vf_sHB+1f!s6mrz8Or(-m$opQF3hAe39(i^z2@vkx4*nf6HIwr*+rtMbq0_Xk|tmS4ql?fL%coZOnZKTJRQ%)0ZoA@k!^TidcUzjI#Bqm)BwWKyd4^QSGj}#Mu~UTt#fIa+k}?6s8`D;OAWQki&RU;yHV>$Mb9(~siSxkqs5zf6mLYoub{XYr1iY!Eu!<$=S59T%9A`gBcnYdLv(nPVre3u5xow&RG+jvShL_FvPczwmm7b&7k;T5-`We`L+7Nxi+sxYp|oH6gmM?rV}d=|U`nGHk!Ir@jCyf&o;2G8P6s5G6%7K{{o>0MFK!KJ&)~C^3!&{9QoRYB4;Z(65QOMAy1Sj<8IT^SG=-!yck8R%t)HdVNjtiKP|O?X8I8e$Xg(#@=%qP{w1Ur8_VZ>XJxe)@7?nPTpHc>7ew>l<ai$uav$BNx#*C>Pohek8sl}-|r27CZKF1nOuE4yn%C4Ms@MTu3qDaT=UsXGKsdcaQ2akHbqR%+h3b7eu4XB4GHAmEQ@Kk?P<dT)Y|1bNk(y?3blE0UQM9$UHM%48~7R9_!MOOP<*1BBUIB~7=MU&|G{0i#zQ4`l_9iN}+>UgGcQA9ogN@j`|!q*{%IabIZ6*(q-=71de%G2Nj+_bm1P7~vc{m=PX)(5Sy<22A14;lmAK8T8PiaY)o!$~V?&6W?WveId{^JIIo{EjShKYNXG!hU0l#kxkWdf9HDmuj&%EcR11YQ`+ZlU`XEf)})7`ux1q|GYz*S6<$|NAsV0&G+Fvn(xCyGtOl=T9h|hq>0^^($l4w?jtQO@2My2OzdUlD*i4v{&X+=Qa8S}7ruwiNnS~@D9D|?Xt6+N3R-bQI<n$>5f0BuNeGD?89UPzdPWSjq&T8m7U~`>-lQ*X+0^)3-NTKjbwvsy$dv-R|Bc!r<7n1mhRz1x5iv|>>i+xMr=D8-#W!o8du}bS;WNMcPT8wG!hMwQQAeyi*tPLPr#2U2`tiHf2c?6nzjN>yzFm2TCn^;fLm(ZMCh5{OEv1rlR^VeaZS#~^^a#0<l{YHe_*cp%oPA39cT!oY;wzO2+e#9#nSTSziV&8O7E8u}+`tx&Q5o)!Q3=M8G>>!h4s%1*4^{T*N1mB^HYR%BvKuFx%`v0wcBN&?lzG$R291dpyb(p|40sz&v$az^iuK@+yYZ)c;rF`nt-bI)bWZa49=wjb@n?FKKjg-r6?mM1*Ug25(U`jo6aM4Mg%I52UIOD|G~2|zLCB0)!{lw|rmFwuP5gMCO99`erG8^q_IAiy<)(8n(RUQQH%&IjW>rp{=vGK-s{O^8c^1nf&`1GvoK54?8T4(4>IFi%@U=A6@v@t4I8;%gTxpAot1XYSOXbQ3Q!AABD@x-&iYtFSj%nVjgABbhLYE}5X=U6{-elco#iyxU`JtT0msiXfF3at*JbXq4Q9wp0D7Z30<IiV=n_a}__hf|g%0x3f(@nQ0AygX__9QqBg{*xvULmQ?Wk}R)TKS3bO?5L~erDd3wQ+G3Jg#CC5A9B!F{89-b1o#-XpEu^DathtiS9{}5j(*oIx1YJiNOD!X;&`U?SIN0GS50Qc>Ni9u66zFd#%=^Rw-+avdV7%mwoiy<m9}>{<AZZ@|2y0);+SUwGjw?1oh-$v2J~;8cHkYL6yoj%l;varOH3KUfv^@^I;VgN2goN(OIQjo?x|35SB-@$WkY17H?ub_~UN;>0bD~ZhUJmd=H(I0<T6{zEV0u(Fo#07e=sW6VbN5sHkNBO@p^@YvP+r>?I3hCzUAm)DO-fQYcx>KsCpfwWx0pT?}O!G!06jcIAh;jS;)$DM!o8-zYRpUmX{>Y##rn`{Am&Ik6Ge?Gr^OO`iPw0`$&Y!B4ivX8`3}6e(y(Gi5i;*-_IZFQ{&k&M4>S)F{h&tz3iYAC2$qEObG$#xT*HWP2f|%%Nk34jqH(hEzPtY8_=AuLQcX)nnk_m91i&{02|7Y}H6wx<S=8yG>}%c^>#=(zc2}t>N2%A5Pj<@vR#EOVNS{os$C3B<BgIg?&Jr2K8{N({k1V;`TtjwW(^C#&GuxS<3C+R^`&nAkfsZ*EE{}(_@nniYdKg)t-Z^?q4J{Q*-=lMY(W69Ua+W>5NOtJZRxecdAB77XkVEi6=%iIJwlUDZ6IQ%@Zd*Rn;UHkE*ximOw#s=T4f0Xbh!~!u+SsQmVY;;>sVi0$j9uNX-8o`m3lKb?49T=`LuQ>QFQ-(xPb`bNe@F^~z#<e4F=0B)j~v75S4@n2m^Ii>#kn@o`yrDCvBG<|$^@gFo)ZpYDa<>&CbC!uQZQDeyS=b+$<vSZfq>`ta-IuxTbkxB*e)OBq~BvE@_Zz_HhmGNqyQch(<X-)iMA$lzFtD~kj3UJ1(0-PXR}Tiq=la<_O^YY})Iw1+4%5UXQ7qYIi<6Fw1H%<$F}nQK~-g5}4}O_fS_l1=%pyqx>mk~ptcTIH{0WhZG)8&YgGp~9pj`-{gdd3hG)tfokeD9(5(60K5{)%sL8w#n5-cFnZo6&0`LHSrv)b;Z0{{F|vXri@muAh@;5^EMPR7agh9MJME1I*pTh(UDq}&-1P(B%)2c6byc7gfkn|Q3P`=jS7Es`U?;=xT>kFOx`QY)29o;?A^O~O4Z|HG|{Y-uO}L+L`Ky@XWrdZ0R_*VU0S8iW0B+VFHp`ilQq!*;T{!5CTneo+!q=3=XvwH7Boa|kBoZ1Xuk4Y@tByXsMM&U#`$!W6g7Y8eCD1@AHg~;3lklt5i!Z04bU{*lvl=eWi$K==NBI;Zj78288tO;M(pFUP122}r7a~9edg~eF3z<?M%F~-<(E&0jqN_AMer5U1FFx65N@OJ9geU1q6H0Gx5~|X%K3<r#~v$DzLiU~RRV9-XM6HyF^*<7$#ZL)YKkAN<o7CD<XSE(feRLBGb?ZMi8{@<1~cZyA9v$V_rmXW<6C>-d+4}EA>^F=Yw~<|=IqsSi+**>E6oVa8+Z%CGtKp-BQ&mFlQ~B$&Cyp>&)4TKy>&^MzGew(J;CP_1o9f?AvJU6KagEB)o(@IGlcV-R<2lm<oVT09jgz$v}aHEw>x)!*F|e780CD(`@|S$@*Lw-ok>1+<;JG|+vQoi5GdzY_Y7<MX50A&C~z?xSx7A?k<?3jjo~VOuN&X0X#+C^{+7zAXQmy^W0ZgJ-O44LXUyjr(t`QQNoj%bH7j4le}k-sGHo%gTtCycj(;Y!Cb)dc3sdK&uUQ*^OGpTREI)TxXmDT4)Tzpqq@=>35y7z`E{bbiD+;cW$`y;P1t$s$PCO7EUJ)M7_nj;#I9V_&e0?}R+FHb<tJfmZTx$^xe0W2Ha{l{~Bi|S~vVs2<H-j5068QsIv|OC%l71NK<4seT0S$+k4sU(B#35x*t6PK#lr|FyM2Qg6k0z<eEQOZhG0yy6cG!7eyRwznDbc^>Gp1N9*%fyCX5|HAxmG_C^&>sKT+LElq-c%R>X2WR&8JS8<(CA(7?FG{AK1&YESA;g3iEF)maKBS{k4?TH|^TWV?52tab=E85eqt4aWugxbw*yU{GQt$oITs2_iA5v8$YBBuUOZ?i<DQyP$K3Lw89tWIfD+NWeUMal0!Zw%gQ1Cf$}g9thOs3*{jA|EWeleqKb#Azp-mtPbQs2^v>g{=iH-crkz{t4(l;%&WD&=z5lJ%x@Csd&cCwT7o=IO$Fl7m_6q9`>#QcL<}shC^I6RdO?<KPJ8<#$o1_V06*qOis*Y09IFt%db85`<<Q^4<Y3;hsY2#7^2Pxz1N^2Jyv|3xO)_1H{`<vrZ4%_XAQ^vh%=MPvNR(zCqtgB^twN=XuM!2Qx@x&C>x?I$=9o84EV?V|MLmZ^Lbb7M&HISa2XtlmD*8U|>p>}ScyxMBrB?3K*aMrR<d7!YgG}Y3UFKn5;c-x5bEM<YPL}x8ug6FWa@U$L}GK%~-Hs<4y*}-)MhYQ~PgK{YS@Q~o(q4@;`m0P{$pr#2mZ$eF2SorlU%%-ZxWU31;2@YJbA~1MCa9#fE`GW@K|6$6wLBYYvfzyLV1_uusm!DrVXi!}~bkG+xZwF1XuW&&`voGP=fBVy`t8KQ$zEa)vMNXxAe%|)&oBc$LiQxU&r__hYK>0JkMDzZ931M#6FeYGbBFr5EqxvA(BXUQMPM3x#4K4hBv8D?oY9t_B&7yYzcO!HSX6yTkm4e%O2iu}OmGM+&>-gh%|A$h`MNB~{?dd&K_bwP1%1AyaqhoioixmChMc#^?9R{)`iaYU^EVDVwGRh*S%P29-xr$0)G`DG^v%ypm1}8VC=7>^@ZbNH=&LMvGs$APe(L8p@kg;a^=Jn}jbDBl@DBWyHwTPOae}rm=^wbP<x0GNO6~jb(mb4sK?ZaBbkPt0npTjyxxDh;<@ck*p_l^7{<+;d4*hyMb7FjdwLuWE*v?n`)XGMULWt5b<Zk@9Jp%jZH#X{LsDn`q1v{gnme@F`tgE58evWN;3gB{3{EL8p#W&OH!e5GhBT3a6v5;<#FZ!31U`rh*y8&aBE{<ZSO#y-?IAN5RnMv84t%gUP%l-=jzA;Fm{`4JD{v|>pb3G12ei#*207ZQbmJtX;CL_lfvph;SKiyh`OKuu`rE%a*we}gBeaXm~-$J4@Pn;|V6X|)_~+B|;ntXYG{_bK$x6&Jbwg;H4ZxY*b%Oz%^(Vq?c8-yr0LbxB)jEfV<_H;7Enltuve6JRqC7)_WVN>LHFY>a6bv<6VMJmThi1~m>^1E~IDZNyss)TYwI_$%F1dI*1|o3wp5-)VkfgJZ01QEq9WR~_^WxeYxF!87=a>q(w-10SPH6yte#h?;zg>@3f5+tl>*skd?I6-QZm_kHPQC>x5hzFJvu8$xRmA%;*Y>2S1^rAtleWsdIg4n}ci17CpBVS+N$uTmE&rct!eG<9m_x|wo*zC3eXFz3@pP3Nq#O#W|yPeGULYOO%4FTxY-BSmcyW`S0<x|N{QQYLqy-hbt?N+$y)#aYQT*+zi^Wp1>BZOZ%4ZMXeLmsr{zRm!wBywwtDgI>pl-hTUkT1ur)OMj#cIf4C=ujC_Xriu|Sffp*z^O0r0^h7G~cp^pPWq|w1QO_s$b}v<*Fy|J2&e<uRh>?|_Q<D5jV2Q){A<UFT{JRf*m<lV3U^4#^dr{OJCMAtD>N-b!y?(t8@VDu&-c;jVbJMHZnXFI7T*XySXcKyLofFor`}*sDi?3at)o>QMAV1ElDJt%#Sg{{FDkux($Jqhx{S!G^CL)A1xw(0Ry7Km*q{BX-fmg4*!N+MWMob1gm)xdR%_u9IQ8mqTsjaS#me?w=$R;F6k`_wU@NoE#8J;KBGG#HO!yUy^LAV&WT(iy4!tsRz{yMO5{FJDuDdVRM`0D^5qIM)EKAf2NhCmFQibo&OvjJ1a7e;^7f8@Tz#C@W7(wv*6@wzy)V-{<t+{HDGmnjrmRPIF{W3-tlgAEs#Y0~(b>hdOgvn8v+Zf__r!`p<!+PBBZvQth^v+|LrYU=C7TZMP<P61bVtMJ-uc(1TQe#ffX8<XZjrx9XK9h)NFjoLiscw$sF7^S)09fifkD?hGn9Cma1S6@voE4%x~tdiGP)=iC%OMkRv`s{(sV{KhTL{X83WFiPq7u)%rckI})!?AVi)-@l~nmeB~Cw)#u1-|ee87uE9Ps!ZLKN5a#c2R)z+<CC^AU<uocbDwmP31CqD}R^vM~L2`Fqsz4v)1LUTc5XXUEcb2dE956xKcmRbOQEpIr(R_J{IP&LMF0H*9c(7D3<;<Kd%gbYKXYx_u7UGv6&M~?zEZBwjpF0Ye3~b&@=SBhfWYR2<|JHTB7N8G<FDz(c7G2PVq8&CGfkIWl~`GH;vDF?`izJ`YRzXR(zy%tz3%Ph+@V#DNtF)@BXU#^Ts{i&o*k&oI9ly@J;W?dKANj|EjuCKBo2`EZMfLWam!hty1FRY01c!s;ipXfTwxJ`S3vvl?&E}nefd6W76hUmJYGatyKG9Gray@nvIHd*TnC^d*DAd@`REu_4#*Fv6c_p!f4*f{Ttd_c6mRFP_K;U1<DI}9Y-0?aBUY$n7Vf3(zzHlT-hqWYF3p{u&1D44?pHmZgq_6-+w|x1fN8xW$MjC9~2aPP{14UI{2~v5A?@J*-NN7>K%>HZ|MT1H5m0Rup>1?wuz{#rJmtXo4N{*N3Lb=A99x$FI<y2D>-S?m4_bWTNPXDDL(r|-RcQL3kRFVral;+Q~dnG#CYX$@?)E}{P}^RRxY19@kQM~<4ns<sakfvn*1roBmZ|Tn5gR!M)5v6C00xUa?Dj+U(sZKe2C?<`kbsP<plSWoy=mXdM(F%%3hf_*lb=aXJ?naZm*Dc$jfB11ZT43<=Ppf=3*fxv99_3!X-;i*6gmS;npQbm;AUwcju2QsQf$ppC})T-CxK9u32!oYEj1((fB_{4J&RhZjM?L6@8{CeQ5EgxLz9-eX{tTsOUXW(cEj)u%*StIp(OSu`xw=rVd@E-egA=-yT&EjSu-7(}ij?V3X(jcueZhM(?Iot4uh?>tB9Z+04hUU$1nmUq80~<s}P8EVbF16BjN%c8up9JEj~vR<!=V>+#upxPHl)!HKq8l15mvmS9^jGADoDDZNcCMvC_^SI^jW>WqUzsfsivEdOx%@(*7rD0sA>pwDmP21brC4j=0X2uSC*U0A;S!t&h7PfW&#2gT(K7?f)5pS3h#U|=fs1^*MbX{}w;Qo`is$&;IJh>T2(jFbk{=I7VuPZrmSk(4bYvzK&J-D}d#&AO>wpVND2_Y;Hq%&0yWC6v6)N)lGjXG;leKh{gAT~{XWnj`EtWey&k`P|@4lPOc0o@yGBJOm$8s!4>9YRQcKp|lnbO_&~DSy(BZc|tsS8&5X7R>`q%WMzr#$uvAUNNe>}2f~>WOV%vO_Rd}+9p5&6x>(P@M;go=cwg9?BTW;I?5gbSs{DwE_=pIpyf{0%ID35mp%D>7`-A#IX#{%=YrdkM$k;q0)Udumv$CdS83XYxl?M*u<HjWi#*EE^{vyHCCq3L&ySZgC&S>^M_J869hc??3S*~CwM!aB)pJhr*O5VLwyiseOi+5{6=TTAuU+U6l*j4(B`Wbz)e&FLn7a!rKer|oTK9Y?WNcXz3uRc6Wc}=>vh~6X@iJc&N%-SfoQLn{F@RD{df%|stT8G`9Uu)NTk1}2?hY#1Ty|GHwh+VA>*s;12J63CG2de{7C<$-oN8<f;40eZBV-IKyN>yWDXdOzG;%+){4(tl8rt4-<s0F5+>Skldr~^+LXb)@*R*M8p2ijPQ9knBH*wK<G(SrS^!%?dNdre0Gl2M}^?N;K>v%Lh5_J(V<hyDylGjY8HrE+K=YXx?>R-#r5u1isRBxoekq3-A{K#kG8sP)iFxQ5mo+zYvCa9@v_p44JU&MHt48fZZM8rnlEbg+y{re4MO&$XoPrpBN11+l($oj(pgaKiS)+{s_Vi9MiLeI&cc!}lb#!J&cK_@2u|7GHtZIQnZDzMsayv48qmd>_QYiIyMgj>3;d@(O3MzKcs8^{lU>y0k{@=q7%g>aRiSDx2%EuTtIl&GGHc#Te=XzWuQy`x32#=!sr3Y<Dc62>gie3anO0D7O*^V>h$4D7z7}2OnTJIxn;PoLA_o6IY#}vC4S?cl&X-pFQooNYAd&Ghen6<!^$HZU$x*Ft^~m8gQ$#ovp!nEkKmIf>K9Os#7b~iBg>?)qzr-DAg&}h=|`@?5P&=Fy{r*$gQ~M*i-%lVf#^;80=W!qKBLpNdxM0mo8SJjHLCE(1@M|>f8MnhU#%&M)l*dWBo+W!2@|DPvVQQ>eX{Rz|ZqGX`AktE>SlY-|A7Q`$D%5=XRXG(%*>P(s$~&=y&Un>R-cghE{+i+A;104>zE7Kic~mO*_QR$ZTZTM;v@C1(`<<>~Vs&AH0xuw$Fz>R?sf?X4r`6mCaaR+K#>KJ3)Jd^GU3d_i>(JgPrHtaJ<1C;oQy=ai4<Kz*JnPJMUzpfzJix0VV+!0O|mZc;4hZz?K5`0CcF;g_%qjYX*2>L}+7?pqm1Esep7`2QnQ>>H%H=Z-4>d1Mmf;q2C$-&FIIC&RwvHU2HR2*@k}6p^X!4A7DSg8`RH%dK;*p1NAo4ZKD=~ezt`aSWX(KWx$@A(b7ieLuln8t(DWz$$dftpiv7NwV+W88nvKN3mUbcQOo?%k_jyh0hj?6fDEt#GSS8uz*xXIKo%eykOP<im<Y%ROa>GH3IWr>%Y4)=hFl8)ivT5nQa~A?2JJ1z^Cf_KKm(u=xMrLkfEGY+ZC!w6s9d&z%QkS?1}@vcWgEC`1DEH(<vDP94qToCm*>FcIdFN7jfYky;5-qK510%n02KZVhl?S>5<oqm0ni8z9PrN;zz$gLqkvtoTpjd&08iTRq>b#QjruMfG{UL(GjTTtFcvTlkOjyF<NziBCIa#SlK};QLO?NKAz%@p1W*bn1E?|P0CaLf{9=Wy`Y75viuPa)xH~|0nFh%OW-9!u8qf#{nh=MU;>@W82j3?UM|9Ax9^eJ=1{eT70AD}~+292#`Rk-;hZOCQq8(DSgWKca_5^Y3O;(*j_R{8|K?A&M1j?y;yGVM=&@{OVJ$D7XA9vpgUphfG1b4!hw-cs`Buas`i`j|+k-<P$e(IH1n}}&%|M6Z3U5H%(S8!~1UUpt^KI!aqcHr(Pt~;IW&i&3V=S8va<JbQoG60}my25uS-FK?b#1&fVV*kV6^=thaS{f&pufle^&Lnkb59WXUL;q;sD!rd9cM<WAk*39QnQC0bRXafF&#iIT4N?3lDXIQuz;Wk8)MG-5He8)XkBaN#?vfq9tS{oDQ*HBVskFA*smx`evtQDL=xLWu>Hdm~QjbOaau1TGI-#8|O*fq``%=$%c7<?PepcgGT=L_3JGAwr&<*Tc(~pW#^EYVn1$e@K(8hD}fGcFV7k{07XgqbPmi05`I(sBXpS2^l2rIZqIf`l}7f7;;+VycNr9Ia)pjupePoIJF(<I#qNa2$1gen~*KMm;)0QQrl$33_?t?8-L#Tn%2pdNJVSZ!6i>gXx|(-L~x&;RUIp0?5<d{wi8&fdJcwQ*W-g_0fD_ZOnrp?aWa9MF3IqK9<*H9Nj?eL8O2X~UR<{L^{PdCra9uW_T&+Xb#J;`xPZD7BMLuV~V>6JPkgPRS0J2Cl0niLzKD{q8RskzM>sG920EDEd9PFJ>hY%|68ZU5p2=BiJ=_(f-s-)b;yp&qEULswhYGrC(>dj!^oQV*rjolo<i=6<H^+9Q+u?OddxBI2ua%Zalt+<B({6sY5oFj8;={1Y*vWiuTiR^u>%e1DuS)5r+9%4q6_MBZz+2>5I8ZA-<>J@WIGF71z^o#9+=R-Vn?~W*mtfX63+F;E2RbuL{?89FfQZsxjKv;^>3ixdEIu;t0VnL7N~&Gmie4HMRi13`Z2Z2}dwyJ~tyLUxi~3Ta9BdTf@Za<60cC$h|j0-}m7#;@7O(kiUyLMnAR(haZ0Vx?jxobpH@zufD(jCA1brmUsYmbCkxQ(^{PQRih)y??(+0r7pt)JBWg?`>tP(Qn2ziK$pupd)aj-jYu8pm`LNbr+@4Rw+F~VkN1q8*Yot=T!7}2lwVv%&7(y53dNN!&zjme-OJmAXZ=)6P<bGa>4HQZT70_fiVB!#itjcx{v!(R@9|lWv8BVqmo+}nD{aDqaj3oW>velU)6kXcc(CVKsOCvs9&(E|Um%Xo{h#6^`U0^<K&OZ>B4blWNmnMJjTN20m?3ptlgo6e@$#Cdr+-cZTAb>jT+hWx*VXyN&s+CT=U4y32+~H{IU%x$YjV{K9@2JR*H_S=S9w9FYn-QVH6yyx%Q_@PtI?RNGg{N>L%%-ni>OqMh#*#TEEE@P6c>_FdH_miBNpc1;1uWd6yZ2UIDaj|O~aw1I2S;1E)Z1bqPB>3Iz&6MT2ao*Y2Bz2*COWWDCT)n%rj8T^P!mMOEE8qVxAwxykLrXz7+HN5Px38A7=VYrl`&-ss~e452mOdL{UAMqIxhz^$?2c5=He$is}Z6>N<+*J`~mU6xF>bs)v%a5fs&pB(ssEHIjsVNwxtL$&D1r2ar@ol4<}+)sLhKC#m|ARDmRwKS|Yxr0P#n1yGdsqbTi5QF<Un=`fPko213c1J+p)rTN|bMey5?Y~Zw(|6cTr7XQb;asNMMk-Kfb#(rJ%mMfIeock5|>9uqp!qIkBwC?oC^E*TYbVt++KkH`~f7)jeO|h;cW-7hrK^JIErVp)LZ9#viD_4)<KP~L06}*k;8?UP}6mO6J9;4U(LyX8|29b^Wl8pwDjRuj8`jL$Wk&OnCjq1rpIoW71*{C<!Xb9P;foxPF>+C~z89;U!;Ngod{}a~Pm#i~@tg|m!X8>7eU$RakS!XC&XBgR~j_lHh>@tk((o2)V4;&8fwU!%AYq`<xwOse#{{!6CGfn'
PIXEL = 'c-rk*U2I%O6+UzC-Mzcmt-F}Tv`!(bjYW|{l6tcQLPXPGCv6j)G<KS#l+>>4*dcLjXOpZ8xe;;^Rmy`AZF!+m5f7+>rv{K(gsMpVD1AV@fE0ctP+ve%WL{j5hQ!Nv&dl7M-8dCb@Z!6f`!h4=|2t<UV^TzPH+_vl8r?H6xSIxPFVVe!Men*j2lfvSoZoj2-#78Se$VisUFQ3~b^N`5cys?#TgNXDsVRJqj!%!x=8ncgMBzSs|6p>gHjC#ypudJ^Zt~P~$KUPUelJn<Cea6PPECwG+cB_k3}ZLYJ~f4o_{ZuG;I{$a8>Xhu&PQ)=f-dSR+SgCbjE`Oa^FOA+e;MPyoF1E>rPK5n#vWmPPLEAbY*YhJ67~FqD2QffYG)g-Q9tCr$>YSfD%y2&<e`_J?%MHQt}FaIdg!f>=q`T#?byJM#$Y2GO-O&10x}oqqHH6J`@4<7TZ_?zaPqG)=^3L9l#$jt9^g9)uBdNegn}1?Bk0>}p6VF%({0>Zs1FV89il7H{-V(Vx@k8@EeAgr%feuel3=N=&DmzZRlRjAJZai(bW2S-Hz%F@zm_w12Rg4Qpn+xLnfOniZ>r;5N+Zqn`QJ?I^!53)^KiBy0zxa1Mu5;hgu9YwMBkPixJUXo(`RTWJxQbV6}s4HNbI)Ic6yk;2=shadVrC}6||p8l#xBOk+TEsb7&9I03D<~beN9OAsVKA^aa{YN5J7RaDIe#(dWVIC}a%M2pynD>2dlJa(a}8=n2|SPgz*q2abo4Jqz?Q{gmFJ-_s4%rS4Zd)KOJa-&8+R@2KnQ-$5bR5<DI(1m6$d4z2~uVKLko?hFrxweW@TrSOO0Z^A!?I_ilYj2?|nL@z|IM{h;Hjg~T9nVp%@%!SN%GOuT@X0B%`dw+I&_CU6teFeYoW#7pDBKybejW{1~jt|E(@$>Ow{N4C+d^P?{{LfrA_u<?FxvjY)xg_^u?v329a@TVI%J<~^^SkrM^XKyy;c56gm_rOY2-#aHRH~I?rBJSxi+C+3iN-&z)pC-obmCc`=g2sk*in_3rWk@ks8k(P@8JsOl9fyRiF*rO7j+{n)iO&fDkdvbidB56WvzKO1T&Y!&~rzUc-pe$RPM)db25!Y1{|WENN&%$xn;=WhEdq0F;%!W=jHu*W|mCSz@L*GLiSx$AnLA`ii-6XD>7(s&q^m0*DIHd$1WMobt=Vrn*Cgar^V04$HAP|w-&WF^GJ&%o>xeaA-5Ji+e7Bihmnl)-?H=AGUSU*O<%L8d#ptHK_;YjgEB@->;<hMN1Jz6zST1sqYKZ6YLH^}SrU7?oBYAMP=Z}-o#8BDG`?nsBngbM-e78vmL-UG;E|-4kgEEvMPYCoVg+)Q6bITtR^-Ah3u@Y<$s=|KH;AyscoR8ndYz|I(s(}g9%V!$C#6#C!vi=qfkmvfwUUF-fH+THm$9#8k!O6LO6AK4)~W2!i?dKO&O-5u@lpogJXPecbgH_6TIw$^YB9?$V}7|H{xE4wx8;$`KirK~21tCj`Yc(0L!XkTi$jq!#`<2{4AUNUY;j^`ZNojb@7m%o@dYO)?QP~6r1a9qsO&UoYQevd5eFY<tVTAutxoJ8-Gr2NzV>s)x3G}%F05jqt4l6RLN815j7hF*C83H<e%28$Hc$)Hn2BzwW^1)~t@f_f-nH7hR(t<nwfDb4a%-)U3SzQSqJ}!#nY7jC0_#(%mWrlEaYNl&mQ)0GrMxzc)5)rJ+R(?=D~v$Pfhh!oo<oy_ylQus#LLt>$pUtTsWOZa)YdjX^i@m9mr}7s5}FZ|q=}Q<o@dsBWmAdZ#cJ8QF!du}3$<4LDvTYmk!yl>v9+-D{K1v9SL9SptGK*Q*FK&4K@z}&+=bf8OSM&Wt{5cS$TJ_KuvOfxffs7z)&@#sZLrnbR4e}9t*lMb&$!br97bkBDC=g1U;8a0ZQbEwB6B*LvkWf>e48_Yw@QJd$!5cmSHVl|IO;HY(Zr$TREol8Y?5YXa7K#1fuExFxJ8jvQmH;ET{G7Wj7_qU$BU~+YwW!EF~6#d-yJXQXS?;2^86%a*;GG+fVN$TUpuYlI*}xhd593=h}dp}pAtzF?&r10oJRCW|8g1uRd@RV_C@H`)5I2gTSc3*Mdxh=(W20dZMuN@>qnRKmsu@YYwghOkkB?e#k1K%`Bj0<RGuEP?sH|}8D`(sHg4;i1E1LiF-9Hk*!LylcPV7D<|sMqu{)@4K_!oPbv}=(Sma7mu9}rOBc3Zs_VGGteSzovyw<Mlo2{&i2+oaq?cTs4N~|^<OH%0^ZW!WiNKIU9q3M#uR`z;0hPwGma|f~nD|^KXw^OeA7_#-s8gE=}mL=IPwd@G&3MUx!YO$6wV=yRn0vJr|L`f>Jm~LvkZdvc_dfDe`6t}LIIt7Z;r8R%LoB2~{%?(Rs7g@KzA%lQ)e?$r-8D|f2nAd%~2?nY5)+4qH{_JRa)9k)IDarfqc0#sG>Q-W0Cc6r)%~HlOW;wx<s^er={AVaxi(rZQ<5bX%XX$A<y^C?ahZDvK>p5MPEa!KH^Tx~eJ;15{ukCw?6UN`!_lP#AyX||1MpVCj&!YbuI6Iu7S$dAn&<UEPDLRYu$$p$rZlMS9HiDiBJcluQicV6E#xZjOztiYFfcF{tGQP%z?qNEI=M?(RVCH&yK=_>n{~Gk!jNc^q@Qicx3~d6{3{6Y#41SZ4FhR%hb{cbP=&!9J^%JY=auD}Pa6N@H)icn1leOTpI58c<S?CbnR-^l58|CVDw$6D1UuQ(O85#AZtrvTbV;*~A29}->YuFd(W#*^RwxVr=>?%Er_RJk@YS%3^$GDAG`R^O6T#6KM(<P_So$22p_%9J<v_42xGWG#lM;|3MuzTMK<$w<6+3@}j@jm1K0h2iMe*'
ICONES = 'c-rloOK$Tx41llV6XX(JWWkMBHoQ&`;4U1agC2fFks>LHlAS(&`~wV|7E$<xdRU~Mz1{jU-2Ni~G=%_|n*s>Hv!%YzPl!NA7-$v22d3!+=vxS1CkyfKYZlg(|H|tN7OK|^7VdZV^(QU#pJtB$?Q$_`Y*R`*EihlFE&?EZv`Qrlsh3x&?|ar~PYKYs0LubB01j)Ra@wFjY)e*7iw15zfb|B@3=rT9GC&GP0OS#-uz)qt2=m?)iZD|fm_kDZKMtOJM_JLSmqlNwVL;vA2ihV46ktkA7LSKTG)+KAq6lHq5eVtGaUAhWB$5_j909^77)CJmNSc7~g%Q7pUx|Q8S3nG2C2*QWG*J|C%nEs0O>Gzr=UGE-K>)T)D2>3a&=g$kQ9b>oQSY}$-p@-GI%T9<bVlY&fQ{7vPOJ`}9Vs}|^CInG0Md`r=_?EPK6DZFiyA<EO(;P6aViJ_paviZMizC@8hCpP>JWUP4ZH<?ARHj(!1_RNZm$5TkWlDrAQrL%pgTRrb#(wBeUuf6qM@P*)}x7a1m|HrEa5!vhXO(r9VP)Ge~dJ10X!+TaF-(j+MRY?KU_d0x3J&$Is9Z2^m_vKrlbJU(O+}kABYb(Z}Q>+@D>GHfO<y-aH(1Ur~n?l6)<Iq4VBz&<l!Rq{}R}^-#@A#)&QOgkm&%#4&?#yn+ou>(*dZEGo>vMM~^L4^8yh2r&Gu#kg6$wEhIn<q-p}rg8u0WTmU}Sp1cU8?%o36g9W|{oM!R$T6{Dm0v&xIaEj8iKvNXxO+j9Y54G=G?*<@;Ys81BjRRX`YWGJijeL=T(*0S_z-)=Z>In$l)ewW#3t)%{j256SZva^C_XHeCuLJ=RIY=77J?LXYB|-q!-|wUkL~bGjVsp2ELx6)^SpoJ!0j4%UW#Grk4-IP(^=qmH#6=dpK!MQ1xgA^}dBK58tDq8;pN0Af#{2+rNZJyx^Z`rwfFT&5MS=oKBmmvk0@SM`u=s%Wiv}Q`<(45EU7cFI2!NTly6*qt3gz?a)}OOAVSRI%EfRYKv;jDDXjedqT%XD?3sLB09wh`Az1`vv!T@m(LN`f>Fgd`2bus-R5($7?bW^(zlL!J9h+dXG3nr3}l7XT}85^iC0VX6C9pFs%cxFJp*_sUkB-gHHg9oHF4!E<yW1&URyCH@`e?$w07z#ZBhR|)dgR2HxM)2c4jzg-R6N4I0O_LLY^dZsb1ouhchkGlCxWh>?7%V`<)&Y>%){V0`IE&1^U<*-Z15?N&2au3BdFa#42(S%RkNdZ5XAgd4eUYzSD!^{l05~&{ZPR6W41hU6txpj>B1M;rdL4KSF^GPpwJu6THq+%qPYc0}7*hF2j|(^=Qb`9fko1NyKwL>b(;^U;$bm=z8vrzbHAE92CKA8~a91*!sDaFa1K2V&0I5X-fYc7q0zg;j4zOh60LOHI{2m^VNez^1?i!fm&l-N>GXFmZoF2OU%qdKBhvL(W71_X1dv^!WK`0xMbm#wMpEipexx}5`sBat$ATeM=zx$O$A_DJ?t(-sz0D%E$14-Jz9@R+1AXaBVz^;o~rwsUGmZ~MN@6fHq9xIVGV+HKxSx60>WO2a)oB(?V;0@3*m*QE>{Ht#a5L{q>R(~=JagIi3R{AyrKn&}9lSMSke<dNnS)V-V)u(>(`zIiuKXSF;ttsUGV@H61Rt^d@yxRkor2#Bw01LTP4+uvTJzzqBh{XfcZ+#0i&&59;5KK-OfbcbS+TpCBKH_WthJ_Yz_B7A>!=ou9`9&M3{30Ds_<mslcUGJi?j^rinnHeYbc9wY$FuPx0EwL!SPQ*8UYb9gt}ndJ%WMe~=ljqCfFt1s)iwqLe9Avr0I$5H)xneiV*+mz7+@;%V7&)`)$0O806;~&tzcGaU=5%~4CK|^7`Urm8%oz-bQz*rxq~i9&G&ua2JTXBIr<L^mcu#jvUhT1bJQO5q=v#|u#i-I#*v+OQx-X3j<XdACxSD&Xt;=We>`Q{Jf}hu5C?Yz<aX06!+O}P$HW}XcmSk=6!)Xj%wd*-&H&Hn<?C=ye{8>Qp?!Qwz`pkmIIkUm{{H;o^8SPAOkSs*_4d(hZYmAt#u8X#wc~&mqSzz7*<9?6vue{!y3Gu&YEm$4R8#gpp?45`1~~C{@a~a0&a1Pt?1Gj8I^Ip$c6Rdau>|=3Rq}2-v+o0V-Nf#hE1;*<^7XLKlH$YI0wz1*^vb|ne;0we9csW{Nc91EWEtQb)`MvXo#f<zo&1ALiL_fx-s-^FRsNgqNBtB~cljd1)Z^7}0Ck8ef$WVOvY6PGzu|Me_xIin%PT<lcH~t6LsPEdPp$!>b7C@I%<?DKfGcId32qMXCncb+TL7une4U`#P~QipB79ta7VXUeY3jfHg5_)R!I?hfBk$WA-<ta$_y&MYECAHgq;mcKs3%&!zOk%+fE&y`y?fiOtcCUwuzDLvWgQ7dubyQ9+>C%*573ET3%K3B3{+A8-riyc^a98!a2jFGfS<e{^*8_f)mb$=2SGRs7~21RMK=S7?qc!DK<imv2U@r3t^=)oz3Tv7aw{Z!XaK%>K}R8cE3N=&pN%$q7rrVW0G@f$M+8vHwB$vg%%TA5LT13z`{%3-=soV<+8=?vD{yJ|;Cs&d2Y`P8aN+63'
IDS = 'ipixel-dmd radios-80 partitions collection image-iso depannage jukebox neon-room jeux-pc test-config-manettes ajout-manettes-switch toolbox tout vhs'
TEINTES = {'K': '#0b0817', 'P': '#ff5cac', 'p': '#b8307a', 'q': '#ffb3da', 'C': '#48dce8', 'c': '#1f8f9c', 'd': '#c9f8fb', 'Y': '#ffce5c', 'y': '#d98a2b', 'z': '#fff0b8', 'V': '#9a7bea', 'v': '#56478a', 'u': '#3e2868', 'W': '#f4f0ff', 'w': '#a99fc8', 'G': '#60e696'}
NUIT = (26, 18, 51)
BANDES = ((0, NUIT), (.465, (39, 24, 71)), (.675, (62, 40, 104)), (.837, (99, 47, 124)), (.94, (143, 58, 136)))
SOLEIL = ((255, 206, 92),) * 3 + ((255, 184, 102),) * 2 + ((255, 154, 120),) * 2 + ((255, 124, 146),) * 2 + (ROSE,) * 4
PALE, ETEINT = (195, 186, 224), (86, 71, 138); EFFETS = ('Coupé', 'Léger', 'Fort'); REGLAGES = D + '/reglages.json'


class Retro(Toile):
    """la toile au style « coucher de soleil » : decor, icones en pixels, cartes et gresillement de cassette"""
    def __init__(self, pg, surf):
        import base64, io, zlib
        super().__init__(pg, surf); z = lambda s: zlib.decompress(base64.b85decode(s)); self.fic = [z(POLICE), z(PIXEL)]; self.io = io; self.fond = {}; self.ic = {}
        self.dessins = dict(zip(IDS.split(), z(ICONES).decode().split('|'))); self.hor = self.h - self.px(290); self.sx = self.w - int(360 * self.w / 1280); self.m = self.px(64)
        self.bruit = None; self.scene = pg.Surface((self.w, self.h)).convert(surf)

    def police(self, t, pixel=0):
        t = max(11, int(t * self.u)); k = (t, pixel)
        if k not in self.f: self.f[k] = self.pg.font.Font(self.io.BytesIO(self.fic[pixel]), t)
        return self.f[k]

    def pix(self, s, x, y, t, c, droite=False):
        i = self.police(t, 1).render(s, False, c); r = i.get_rect(y=y); r.x = x - r.w if droite else x; self.s.blit(i, r); return r

    def coupe(self, s, t, large, lignes):
        """texte coupe en lignes, sans depasser le nombre demande"""
        f = self.police(t); L = ['']
        for m in s.split(' '):
            if L[-1] and f.size(L[-1] + ' ' + m)[0] > large: L.append(m)
            else: L[-1] = (L[-1] + ' ' + m).strip()
        if len(L) > lignes: L = L[:lignes]; L[-1] += '…'
        return L

    def icone(self, i, x, y, cote):
        k = (i, cote)
        if k not in self.ic:
            s = self.pg.Surface((32, 32), self.pg.SRCALPHA)
            for v, l in enumerate(self.dessins.get(i, self.dessins['toolbox']).split(' ')):
                for u, a in enumerate(l):
                    if a != '.': s.set_at((u, v), self.pg.Color(TEINTES[a]))
            n = max(1, cote // 32) * 32; self.ic[k] = self.pg.transform.scale(s, (n, n))
        s = self.ic[k]; self.s.blit(s, (x + (cote - s.get_width()) // 2, y + (cote - s.get_height()) // 2))

    def lignes(self, s):
        """lignes d'ecran cathodique"""
        e = max(2, round(2 * self.u)); v = self.pg.Surface((self.w, e), self.pg.SRCALPHA); v.fill((8, 5, 18, 62))
        for y in range(0, self.h, 2 * e): s.blit(v, (0, y))

    def decor(self, leve=1.):
        """ciel, soleil plus ou moins leve, ville et sol quadrille"""
        k = round(leve * 50)
        if self.fond.get('k') != k:
            d, pg, H, g = self.pg.draw, self.pg, self.hor, self.pg.Surface((self.w, self.h)).convert(self.s); u = self.u; e = max(2, int(8 * u)); g.fill(FOND)
            for i, (a, c) in enumerate(BANDES): d.rect(g, c, (0, int(H * a), self.w, H - int(H * a)))
            for a, b in ((.48, .21), (.55, .37), (.92, .26), (.956, .51), (.41, .44), (.03, .30), (.85, .2), (.3, .12), (.72, .09)): d.rect(g, BLANC, (int(self.w * a), int(H * b), self.px(4), self.px(4)))
            R = int(190 * u); cy = H - int(166 * u) + int((1 - k / 50) * (R + 166 * u))
            for n in range(2 * R // e + 1):
                y = cy - R + n * e; q = y + e // 2 - cy; f = n * e / (2 * R)
                if abs(q) >= R or y >= H or f > .5 and n % 4 == 0: continue
                w = int((R * R - q * q) ** .5 / e) * e; d.rect(g, SOLEIL[min(len(SOLEIL) - 1, int(f * 12.5))], (self.sx - w, y, 2 * w, min(e, H - y)))
            x = 0; i = 0   # la ville, de chaque cote du soleil
            while x < self.w:
                w, h = ((36, 38), (44, 60), (30, 30), (38, 76), (46, 24), (40, 48), (52, 28), (34, 68))[i % 8]; w = int(w * u) + 1; h = int(h * u)
                if x + w < self.sx - R or x > self.sx + R: d.rect(g, NUIT, (x, H - h, w, h))
                x += w; i += 1
            d.rect(g, FOND, (0, H, self.w, self.h - H)); V = (84, 38, 110); t = max(1, self.px(2)); b = self.h - H
            for i in range(-24, 25): d.line(g, V, (self.w // 2 + i * 46 * u, H), (self.w // 2 + i * 190 * u, self.h), t)
            for y in (12, 30, 56, 92, 140, 202, 274): d.line(g, V, (0, H + y * u), (self.w, H + y * u), t)
            d.rect(g, ROSE, (0, H - self.px(2), self.w, self.px(4))); self.fond = {'k': k, 's': g}
        self.s.blit(self.fond['s'], (0, 0))

    def titre(self, s, x, y, t, large):
        """grand titre, avec le decalage rose et cyan des vieilles cassettes ; il retrecit s'il est long"""
        while t > 26 and self.police(t).size(s)[0] > large: t -= 2
        f = self.police(t); b = self.px(3)
        for c, q in (((38, 120, 146), -b), ((158, 52, 118), b), (BLANC, 0)): self.s.blit(f.render(s, True, c), (x + q, y))
        return self.pg.Rect(x - 2 * b, y, min(large, f.size(s)[0]) + 4 * b, f.get_linesize())

    def losange(self, x, y, quoi):
        """la croix, ou les quatre boutons avec le bon allume : valable pour toutes les manettes"""
        r = self.px(5); R = self.px(11)
        if quoi == 'croix':
            for a, b in ((-1, 0), (1, 0), (0, 0), (0, -1), (0, 1)): self.pg.draw.rect(self.s, CYAN if a and not b else ETEINT, (x + R + a * 2 * r - r, y + R + b * 2 * r - r, 2 * r, 2 * r))
            return
        if self.inverse: quoi = {'bas': 'droite', 'droite': 'bas'}.get(quoi, quoi)
        for n, a, b in (('haut', 0, -1), ('droite', 1, 0), ('bas', 0, 1), ('gauche', -1, 0)): self.pg.draw.circle(self.s, CYAN if n == quoi else ETEINT, (x + R + a * self.px(10), y + R + b * self.px(10)), r)

    def parasites(self, force, n):
        """une image de gresillement : grain leger sur tout l'ecran, bande agitee en bas"""
        import random
        pg, e = self.pg, max(2, round(2 * self.u))
        if self.bruit is None:
            A = random.Random(7); self.bruit = [[], []]
            for k in range(2):
                g = pg.Surface((self.w + 96, self.h + 96)).convert(self.s); b = pg.Surface((self.w + 96, self.px(20))).convert(self.s)
                for s in (g, b): s.fill((0, 0, 0)); s.set_colorkey((0, 0, 0), pg.RLEACCEL)
                for _ in range(int(1500 * min(1, self.w * self.h / 921600))): c = A.choice(((92, 76, 130), (62, 50, 92), (140, 128, 176))); g.fill(c, (A.randrange(self.w + 96), A.randrange((self.h + 96) // e) * e, e * A.choice((1, 1, 1, 2, 4)), max(1, e // 2)))
                for _ in range(110): c = A.choice(((210, 204, 228), (150, 140, 180), (244, 240, 255))); b.fill(c, (A.randrange(self.w + 96), A.randrange(max(1, b.get_height() // e)) * e, int(4 * self.u + A.random() ** 2 * 90 * self.u), max(1, e // 2)))
                self.bruit[0].append(g); self.bruit[1].append(b)
        if force > 1: self.s.blit(self.bruit[0][n % 2], (-(n * 37 % 96), -(n * 61 % 96)))
        self.s.blit(self.bruit[1][n % 2], (-(n * 53 % 90), self.h - self.px(20)))


class Manettes:
    """manettes et clavier -> 'haut', 'bas', 'gauche', 'droite', 'ok', 'retour', 'start', 'plus'.
    Les boutons viennent des reglages de manette de Batocera ; une direction gardee appuyee se repete."""
    FICHIERS = ('/userdata/system/configs/emulationstation/es_input.cfg', '/usr/share/emulationstation/es_input.cfg')
    NOMS = {'up': 'haut', 'down': 'bas', 'left': 'gauche', 'right': 'droite', 'start': 'start', 'x': 'plus', 'y': 'langue'}

    def __init__(s, pg):
        s.pg = pg; s.j = {}; s.axe = {}; s.tenu = None; s.quand = 0; s.vu = {}; s.inverse = False
        try:
            with open('/userdata/system/configs/emulationstation/es_settings.cfg', encoding='utf-8', errors='replace') as f: s.inverse = bool(re.search(r'name="InvertButtons"\s+value="true"', f.read()))
        except OSError: pass
        s.touches = {pg.K_UP: 'haut', pg.K_DOWN: 'bas', pg.K_LEFT: 'gauche', pg.K_RIGHT: 'droite', pg.K_RETURN: 'ok', pg.K_KP_ENTER: 'ok', pg.K_SPACE: 'ok', pg.K_ESCAPE: 'retour', pg.K_BACKSPACE: 'retour', pg.K_F5: 'start', pg.K_TAB: 'plus', pg.K_l: 'langue'}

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
        return {1: 'ok', 0: 'retour', 2: 'langue', 3: 'plus'} if s.inverse else {0: 'ok', 1: 'retour', 2: 'langue', 3: 'plus'}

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
            a = s.j.get(getattr(e, 'instance_id', None), (0, {0: 'ok', 1: 'retour', 2: 'langue', 3: 'plus'}))[1].get(e.button)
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
        self.go = True; self.err = ''; self.sel = self.bout = self.haut = 0; self.bas = self.tete = False; self.O = []; self.v = []; self.coches = set(); self.img = {}; self.vues = {}; self.change = False; self.saut = 0; self.lent = .02; self.mesure = time.time() + 2; self.voulu = self.effet = self.lire_effet(); self.ouvrir()
        self.charger()

    def ouvrir(self):
        import pygame as pg
        self.pg = pg; pg.display.init(); pg.font.init(); pg.joystick.init(); self.vues = {}; self.man = Manettes(pg)
        t = E('T_SIZE'); self.ec = pg.display.set_mode(tuple(map(int, t.split('x'))) if t else (0, 0), 0 if t else pg.FULLSCREEN)
        pg.display.set_caption('Toolbox LE CED'); pg.mouse.set_visible(False); self.cle = None; self.c = Retro(pg, self.ec); self.c.inverse = self.man.inverse

    def charger(self):
        self.vue = 'attente'; self.res = None; self.err = ''
        def g():
            try: self.res = lire_catalogue()
            except Souci as e: self.res = str(e)
            except Exception as e: print(repr(e), flush=True); self.res = 'Le catalogue de la Toolbox est illisible.'
        threading.Thread(target=g, daemon=True).start()

    def lire_effet(self):
        try:
            with open(REGLAGES) as f: return max(0, min(2, int(json.load(f)['effet'])))
        except (OSError, ValueError, TypeError, KeyError): return 2

    def changer_effet(self):
        self.voulu = self.effet = (self.voulu + 2) % 3; self.mesure = time.time() + 1; self.lent = .02; self.cle = None
        try: os.makedirs(D, exist_ok=True); poser(REGLAGES, json.dumps({'effet': self.voulu}).encode()); os.chmod(REGLAGES, 0o644)
        except OSError as e: print(repr(e), flush=True)

    def changer_langue(self):
        """FR ou EN, pour la Toolbox et pour tous les outils ; la Toolbox se rouvre aussitot"""
        try: os.makedirs(D, exist_ok=True); poser(CHOIX_LANGUE, (b'en' if LANGUE == 'fr' else b'fr')); os.chmod(CHOIX_LANGUE, 0o644)
        except OSError as e: print(repr(e), flush=True); self.err = 'Écriture impossible : %s' % (e.strerror or e); return
        self.relangue = True; self.go = False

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
            self.change |= drapeaux([MOI] + [o['fichier'] for o in self.O])
            threading.Thread(target=self.images, daemon=True).start()
            if self.neuf(): self.sel = len(self.O)   # « Tout installer » deja choisi
            s = os.environ.pop('T_SEL', '')   # la langue vient de changer : meme carte, meme bouton
            if s.isdigit(): self.sel = min(int(s), len(self.O) + 1); self.tete = True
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
    def tout_installer(self): self.coches = self.reste_a(); self.installer()
    def a_jour(self): return {i for i, x in enumerate(self.v) if x in (1, 4) and not self.O[i]['non']}
    def reste_a(self): return self.a_jour() | {i for i, x in enumerate(self.v) if not x and not self.O[i]['non']}
    def tout_maj(self): self.coches = self.a_jour(); self.installer()
    def rien(self): self.err = 'Tout est déjà installé et à jour.'

    def boutons(self):
        """(texte, couleur, action) pour la carte choisie ; le premier est ce que fait le bouton du bas"""
        i, n = self.sel, len(self.O); S = [('Installer (%d)' % len(self.coches), CYAN, self.installer)] if self.coches else []
        if i > n: return [('Changer', ROSE, self.changer_effet)]
        if i == n:
            m, t = len(self.a_jour()), len(self.reste_a()); a, b = ('Tout mettre à jour (%d)' % m, ROSE, self.tout_maj), ('Tout installer (%d)' % t, ROSE if not m else PALE, self.tout_installer)
            return [a] + [b] * (t > m) if m else [b] if t else [('Tout est à jour', VERT, self.rien)]
        x = self.v[i]; k = (('Décocher' if i in self.coches else ('Cocher', 'Cocher la mise à jour', 'Réinstaller', 'Réinstaller', 'Cocher pour terminer')[x]), ROSE if x not in (2, 3) else PALE, lambda: self.cocher(i)); o = ('Ouvrir', ROSE if x in (2, 3) else PALE, self.ouvrir_sel)
        return ([o, k] if x in (2, 3) else [k, o] if x else [k]) + S

    def ouvrir_sel(self):
        if self.v[self.sel]: self.lancer(self.O[self.sel])
        else: self.err = 'Installe d\'abord cet outil.'

    def finir(self): self.v = [etat(o) for o in self.O]; self.coches = self.a_jour(); self.vue = 'liste'; self.err = ''

    def action(self, a):
        if a == 'langue':
            if self.vue in ('liste', 'panne'): self.changer_langue()
            return
        if self.vue == 'attente': self.go = self.go and a != 'retour'; return
        if self.vue == 'panne':
            if a == 'retour': self.go = False
            elif a in ('ok', 'start'): self.charger()
        elif self.vue == 'install':
            if a in ('ok', 'retour'): self.stop = True   # l'outil en cours est arrete proprement
        elif self.vue == 'fini':
            L = self.fins(); n = len(L) + 1
            if a in ('haut', 'bas', 'gauche', 'droite'): self.sel_fin = (self.sel_fin + (1 if a in ('bas', 'droite') else -1)) % n
            elif a == 'retour': self.finir()
            elif a in ('ok', 'start'):
                if self.sel_fin == len(L): self.finir()
                elif L[self.sel_fin][1] == 'Installé': self.lancer(self.O[L[self.sel_fin][0]])
        elif self.vue == 'notes':
            if a in ('ok', 'retour', 'plus'): self.vue = 'liste'
        elif self.vue == 'liste':
            self.err = ''; n = len(self.O) + 2; B = self.boutons(); self.bout = min(self.bout, len(B) - 1)
            if a == 'retour': self.go = False
            elif a == 'plus': self.vue = 'notes' if self.sel < len(self.O) else 'liste'
            elif a == 'start': self.installer()
            elif a == 'haut': self.tete = self.bas or self.tete; self.bas = not self.tete; self.bout = 0
            elif a == 'bas': self.bas = self.tete; self.tete = False; self.bout = 0
            elif self.tete: self.changer_langue() if a == 'ok' or a == ('droite' if LANGUE == 'fr' else 'gauche') else None
            elif a in ('gauche', 'droite'):
                q = 1 if a == 'droite' else -1
                if self.bas: self.bout = (self.bout + q) % len(B)
                else: self.sel = (self.sel + q) % n
            elif a == 'ok': B[self.bout if self.bas else 0][2](); self.bout = min(self.bout, len(self.boutons()) - 1) if self.vue == 'liste' and self.O else 0

    def fins(self): return sorted(self.file, key=lambda f: f[1] == 'Installé')   # ce qui a rate d'abord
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
        self.c.s.blit(self.vues[k], (x, y))

    # chaque ecran est dessine une fois ; seuls les parasites bougent ensuite
    def cartes(self, L, sel, choisi):
        c, pg = self.c, self.pg; g = c.px(16); l = c.w - 2 * c.m; n = max(3, (l + g) // c.px(190)); w = (l - (n - 1) * g) // n; h = c.px(190); y = c.h - c.px(264)
        d = max(0, min(sel - 1, len(L) - n)); x = c.m; q = max(32, c.px(96) // 32 * 32)
        for i, (ico, nom, etat, k) in list(enumerate(L))[d:d + n]:
            on = i == sel; pg.draw.rect(c.s, CARTE2 if on else CARTE, (x, y, w, h)); pg.draw.rect(c.s, (ROSE if choisi else PALE) if on else CARTE2, (x, y, w, h), c.px(4))
            c.icone(ico, x + (w - q) // 2, y + c.px(12) + (c.px(100) - q) // 2, q); c.txt(nom, x + w // 2, y + c.px(118), 18, BLANC, centre=True, large=w - c.px(14)); c.txt(etat, x + w // 2, y + c.px(148), 17, k, centre=True, large=w - c.px(14)); x += w + g
        a = c.px(18); x = c.w - c.m - len(L) * (a + c.px(6)) + c.px(6)
        for i in range(len(L)): pg.draw.rect(c.s, ROSE if i == sel else ETEINT, (x + i * (a + c.px(6)), c.h - c.px(46), a, c.px(8)))

    def entete(self, n, N, infos):
        c = self.c; y = c.px(34); r = c.pix('TOOLBOX', c.m, y, 28, BLANC); c.pix('LE CED', r.right + c.px(14), y, 28, ROSE); x = c.w - c.m
        if self.vue in ('liste', 'panne'): x = self.langues(x, y) - c.px(26)
        for t, k in reversed(infos): r = c.txt(t, x, y + c.px(4), 20, k, droite=True); x = r.left - c.px(26)
        if N:
            t = 'PLAY %02d/%02d' % (n, N); w = c.police(24, 1).size(t)[0]; X = c.w // 2 - w // 2
            if X + w < x and X > c.px(400): h = c.px(10); z = y + c.px(18); self.pg.draw.polygon(c.s, BLANC, [(X - c.px(26), z - h), (X - c.px(12), z), (X - c.px(26), z + h)]); c.pix(t, X - c.px(2), y + c.px(2), 24, (38, 150, 170)); c.pix(t, X + c.px(2), y + c.px(2), 24, (190, 62, 136)); c.pix(t, X, y + c.px(2), 24, BLANC)

    def langues(self, x, y):
        """FR EN en haut a droite, la langue en service est allumee"""
        c, pg = self.c, self.pg; w, h = c.px(46), c.px(32); g = x - 2 * w
        for i, l in enumerate(('fr', 'en')):
            on = l == LANGUE; r = (g + i * w, y, w, h); pg.draw.rect(c.s, ROSE if on else NUIT, r); c.txt(l.upper(), g + i * w + w // 2, y + (h - c.police(18).get_linesize()) // 2, 18, FOND if on else PALE, centre=True)
        pg.draw.rect(c.s, BLANC if self.tete else ROSE, (g, y, 2 * w, h), c.px(3)); return g

    def heros(self, ico, tag, kt, titre, texte, detail='', B=(), sel=-1, barre=None):
        """a gauche l'outil choisi, a droite son icone devant le soleil"""
        c, pg = self.c, self.pg; large = min(c.px(650), c.sx - c.px(150) - c.m); q = max(32, c.px(256) // 32 * 32)
        if ico: c.icone(ico, c.sx - q // 2, c.hor - c.px(166) - q // 2, q)
        y = max(c.px(94), (c.hor - c.px(330)) // 2 + c.px(54)); self.zone = pg.Rect(0, y, c.sx - c.px(140), c.hor - y - c.px(8)); w = c.police(18).size(tag)[0] + c.px(24); pg.draw.rect(c.s, kt, (c.m, y, w, c.px(30))); c.txt(tag, c.m + c.px(12), y + (c.px(30) - c.police(18).get_linesize()) // 2, 18, FOND)
        self.grand = c.titre(titre, c.m, y + c.px(34), 64, large); y += c.px(34) + c.px(84)
        for l in c.coupe(texte, 21, large, 2 if barre is not None else 3): c.txt(l, c.m, y, 21); y += c.px(27)
        if detail: c.txt(detail, c.m, y + c.px(4), 16, PALE, large=large); y += c.px(24)
        if barre is not None:
            y += c.px(12); n = 24; a = large // n
            for i in range(n): pg.draw.rect(c.s, (ROSE if i > n * .7 else CYAN) if i < barre * n else CARTE2, (c.m + i * a, y, a - c.px(5), c.px(24)))
            y += c.px(24)
        y = min(y + c.px(14), c.hor - c.px(58)); x = c.m; h = c.px(48)
        for i, (t, k) in enumerate(B):
            on = i == sel; f = c.police(20); w = f.size(t)[0] + c.px(40); pg.draw.rect(c.s, k if on or i == 0 and sel < 0 else NUIT, (x, y, w, h)); pg.draw.rect(c.s, BLANC if on else k, (x, y, w, h), c.px(3)); c.txt(t, x + w // 2, y + (h - f.get_linesize()) // 2, 20, FOND if on or i == 0 and sel < 0 else BLANC, centre=True); x += w + c.px(12)

    def aide(self, L):
        c = self.c; x = c.m; y = c.h - c.px(54)
        if self.err: c.txt(self.err, x, y, 20, JAUNE, large=c.w * 2 // 3); return
        for q, t in L:
            if q == 'start': w = c.police(15).size('START')[0] + c.px(16); self.pg.draw.rect(c.s, CYAN, (x, y, w, c.px(24))); c.txt('START', x + c.px(8), y + (c.px(24) - c.police(15).get_linesize()) // 2, 15, FOND); x += w + c.px(9)
            elif q: c.losange(x, y, q); x += c.px(32)
            x = c.txt(t, x, y + (c.px(24) - c.police(17).get_linesize()) // 2, 17).right + c.px(24)

    def dessiner(self):
        c = self.c; k = (self.vue, self.sel, self.bas, self.bout, tuple(sorted(self.coches)), tuple(self.v), self.err, getattr(self, 'sel_fin', 0), self.effet, self.tete)
        if self.vue == 'install': k += (self.pct(), self.rang, self.dit, self.sorte, tuple(f[1] for f in self.file), int(time.time() * 3) if self.sorte != 'dl' else 0)
        if self.vue == 'attente': k += (int(time.time() * 4),)
        if self.vue == 'notes': k += (len(self.img),)
        if k != self.cle:
            if self.cle and self.cle[:2] + self.cle[7:8] != k[:2] + k[7:8]: self.saut = time.time()
            self.cle = k; self.grand = self.zone = None; e, c.s = c.s, c.scene
            try:
                self.composer()
                if self.effet: c.lignes(c.s)
            finally: c.s = e
        self.ec.blit(c.scene, (0, 0))
        if self.effet: self.gresiller()

    def gresiller(self):
        """parasites ; si la machine peine, l'effet baisse tout seul"""
        import random
        c, t = self.c, time.time(); n = int(t * 14); r = self.zone; A = random.Random(n)
        if r and t - self.saut < .28:   # saut d'image en changeant d'outil
            for y in range(r.y, r.bottom, max(8, r.h // 9)): self.ec.blit(c.scene, (r.x + A.randint(-c.px(26), c.px(26)), y), (r.x, y, r.w, max(8, r.h // 9)))
        elif self.grand and t % (4.2 if self.effet > 1 else 7) < .42:   # le titre decroche
            r = self.grand
            for _ in range(4): h = A.randint(r.h // 8, r.h // 3); y = r.y + A.randint(0, r.h - h); self.ec.blit(c.scene, (r.x + A.choice((-1, 1)) * A.randint(c.px(5), c.px(20)), y), (r.x, y, r.w, h))
        c.parasites(self.effet, n)

    def doser(self, d):
        """duree d'une image : trop lente pendant 3 secondes, l'effet descend d'un cran (le choix de la personne reste enregistre)"""
        self.lent = self.lent * .97 + d * .03
        if self.effet and time.time() - self.mesure > 3:
            if self.lent > .045: print('effet VHS reduit', round(self.lent, 3), flush=True); self.effet -= 1
            self.mesure = time.time(); self.lent = .02

    def etat_de(self, i): return ('Coché', CYAN) if i in self.coches else (self.O[i]['non'], PALE) if self.O[i]['non'] else ETATS[self.v[i]]

    def composer(self):
        c = self.c
        if self.vue == 'attente': c.decor(.35); self.entete(0, 0, ()); return self.heros('', 'GITHUB', CYAN, 'Un instant…', 'Lecture de la liste des outils.', barre=(int(time.time() * 4) % 25) / 24)
        if self.vue == 'panne': c.decor(.2); self.entete(0, 0, ()); self.heros('toolbox', 'PAS DE SIGNAL', JAUNE, 'Liste introuvable', self.err, B=(('Réessayer', ROSE),), sel=0); e, self.err = self.err, ''; self.aide((('bas', 'Réessayer'), ('droite', 'Quitter'))); self.err = e; return
        if self.vue == 'notes': return self.des_notes()
        if self.vue == 'install':
            p = self.pct(); dl = self.sorte == 'dl'; o = self.O[self.file[self.rang][0]]; c.decor(.12 + .88 * p / 100); self.entete(self.rang + 1, len(self.file), (('%d %%' % p, CYAN),))
            self.heros(o['id'], 'INSTALLATION', CYAN, o['nom'], 'Téléchargement depuis GitHub, puis contrôle du fichier.' if dl else self.dit or 'Installation…', B=(('Annuler', ROSE),), sel=0, barre=p / 100 if dl else max(p / 100, (int(time.time() * 3) % 25) / 24))
            self.cartes([(self.O[f[0]]['id'], self.carte(self.O[f[0]]), f[1], f[2]) for f in self.file], self.rang, True); return self.aide((('bas', 'Annuler'),))
        if self.vue == 'fini':
            P = self.prets(); n = len(self.file); L = self.fins(); c.decor(1 if len(P) == n else .6); ko = n - len(P); self.entete(0, 0, (('%d installé%s' % (len(P), 's' * (len(P) > 1)), VERT),) + ((('%d souci%s' % (ko, 's' * (ko > 1)), JAUNE),) if ko else ())); i = self.sel_fin
            if i == len(L): self.heros('toolbox', 'C\'EST PRÊT' if not ko else 'TERMINÉ', VERT if not ko else JAUNE, 'Retour à la Toolbox', 'Tes outils sont dans la catégorie Ports. RADIOS 80 et Jukebox ont leur console, visible quand tu quittes.' if P else 'Rien n\'est perdu : corrige ce qui manque, puis relance l\'installation.', B=(('Retour', ROSE),))
            else:
                f = L[i]; o = self.O[f[0]]; ok = f[1] == 'Installé'; self.heros(o['id'], 'INSTALLÉ' if ok else 'À REVOIR', VERT if ok else JAUNE, o['nom'], self.suite(o) if ok else f[1], B=(('Ouvrir', ROSE),) if ok else ())
            self.cartes([(self.O[f[0]]['id'], self.carte(self.O[f[0]]), 'Installé' if f[1] == 'Installé' else 'À revoir', VERT if f[1] == 'Installé' else JAUNE) for f in L] + [('toolbox', 'Retour', 'Toolbox', PALE)], i, True); return self.aide((('croix', 'Choisir'), ('bas', 'Valider'), ('droite', 'Retour')))
        n = len(self.O); m = self.v.count(1); q = sum(v > 0 and not o.get('moi') for v, o in zip(self.v, self.O)); c.decor(); self.entete(self.sel + 1, n if self.sel < n else 0, (('%d installé%s' % (q, 's' * (q > 1)), BLANC),) + ((('%d mise%s à jour' % (m, 's' * (m > 1)), JAUNE),) if m else ()))
        B = [(t, k) for t, k, _ in self.boutons()]; s = self.bout if self.bas else -1
        if self.sel == n: a = len(self.reste_a()); self.heros('tout', 'TOUT D\'UN COUP', CYAN, self.boutons()[0][0], 'Installe les %d outils d\'un coup. Tu pourras les retirer ou les compléter plus tard.' % a if self.neuf() else '%d mise%s à jour à installer.' % (m, 's' * (m > 1)) + (' %d outil%s pas encore installé%s.' % (a - m, *['s' * (a - m > 1)] * 2) if a > m else '') if m else '%d outil%s pas encore installé%s.' % (a, *['s' * (a > 1)] * 2) if a else 'Tous tes outils sont installés et à jour.', B=B, sel=s)
        elif self.sel > n: self.heros('vhs', 'RÉGLAGE', CYAN, 'Effet VHS', 'Le grésillement de cassette de la Toolbox. Il baisse tout seul si ta Batocera peine.', 'Réglage actuel : ' + EFFETS[self.voulu], B, s)
        else:
            o = self.O[self.sel]; neuf = self.v[self.sel] == 1 and o.get('notes'); t, k = self.etat_de(self.sel); self.heros(o['id'], t, k, o['nom'], ('Nouveau : ' + o['notes'][0].replace('Nouveau : ', '', 1)) if neuf else o['texte'], 'Version %s  ·  %s' % (o['version'], o['infos']), B, s)
        K = [(o['id'], self.carte(o), *self.etat_de(i)) for i, o in enumerate(self.O)] + [('tout', 'Tout installer', *(('%d mise%s à jour' % (m, 's' * (m > 1)), JAUNE) if m else ('%d outil%s' % (len(self.reste_a()), 's' * (len(self.reste_a()) > 1)), CYAN) if self.reste_a() else ('À jour', VERT))), ('vhs', 'Effet VHS', EFFETS[self.voulu], CYAN)]
        self.cartes(K, self.sel, not self.bas and not self.tete); self.aide((('croix', 'Choisir'), ('bas', 'Changer' if self.tete else 'Valider' if self.bas or self.sel >= n or self.v[self.sel] in (2, 3) else 'Décocher' if self.sel in self.coches else 'Cocher'), ('haut', 'Nouveautés'), ('gauche', 'Langue'), ('droite', 'Quitter')) + ((('start', 'Installer (%d)' % len(self.coches)),) if self.coches else ()))

    def carte(self, o): return o.get('carte') or o['nom']
    def suite(self, o): i = self.O.index(o); return 'La nouvelle version s\'ouvre.' if o.get('moi') else 'Ouvre-le pour terminer : il te dira ce qui manque.' if i in self.afaire and (i not in self.deja or o.get('direct')) else 'Ouvre-le pour terminer la mise à jour.' if i in self.afaire else 'Mis à jour, rien d\'autre à faire.' if i in self.deja else o['suite']

    def des_notes(self):
        c, pg = self.c, self.pg; o = self.O[min(self.sel, len(self.O) - 1)]; c.decor(); self.entete(0, 0, (('Version ' + o['version'], CYAN),)); y = c.px(92); h = c.h - y - c.px(76); r = (c.m, y, c.w - 2 * c.m, h); pg.draw.rect(c.s, NUIT, r); pg.draw.rect(c.s, CARTE2, r, c.px(4)); x = c.m + c.px(30); w = min(c.px(440), (c.w - 2 * c.m) * 2 // 5); X = c.w - c.m - c.px(30) - w; q = max(32, c.px(64) // 32 * 32)
        c.icone(o['id'], x, y + c.px(22), q); g = c.titre('Nouveautés', x + q + c.px(18), y + c.px(24), 40, X - x - q - c.px(40)); self.grand = g; z = y + c.px(104)
        for n in o.get('notes') or ['Pas de note pour cette version.']:
            L = c.coupe(n, 19, X - x - c.px(54), 4)
            if z + len(L) * c.px(25) > y + h - c.px(16): c.txt('…', x + c.px(24), z - c.px(6), 19, PALE); break
            pg.draw.rect(c.s, ROSE, (x, z + c.px(8), c.px(10), c.px(10)))
            for l in L: c.txt(l, x + c.px(24), z, 19); z += c.px(25)
            z += c.px(8)
        H = w * 9 // 16; c.txt(o['nom'], X, y + c.px(30), 24, large=w); pg.draw.rect(c.s, CARTE, (X, y + c.px(70), w, H)); self.vignette(o, X, y + c.px(70), w, H); pg.draw.rect(c.s, ROSE, (X, y + c.px(70), w, H), c.px(4)); Y = y + c.px(84) + H
        for l in c.coupe(o['texte'], 18, w, 5): c.txt(l, X, Y, 18, PALE); Y += c.px(24)
        self.aide((('droite', 'Retour'),))

    def tour(self):
        for e in self.pg.event.get(): self.evenement(e)
        a = self.man.repeter()
        if a: self.action(a)
        if self.vue == 'attente' and self.res is not None: self.recu()
        if self.vue == 'install':
            if time.time() - getattr(self, 'tp', 0) > .5 and not self.fait: self.tp = time.time(); panneau(self.pct())
            if self.fait: self.vue = 'fini'; self.sel_fin = 0
        t = time.time(); self.dessiner(); self.pg.display.flip(); self.doser(time.time() - t)

    def boucle(self):
        h = self.pg.time.Clock()
        while self.go: self.tour(); h.tick(30)
        self.pg.quit()
        if getattr(self, 'relangue', False): os.environ.pop('T_LANG', None); os.environ['T_SEL'] = str(self.sel); os.execv(sys.executable, [sys.executable, os.path.abspath(__file__)])
        if getattr(self, 'relance', False): os.execv('/bin/bash', ['bash', PORTS + '/' + MOI])
        if self.change and not E('T_RACINE'): subprocess.Popen(['/bin/bash', '-c', RECHARGE], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        os._exit(0)


if __name__ == '__main__': App().boucle()
