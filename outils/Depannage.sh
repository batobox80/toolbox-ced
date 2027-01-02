#!/bin/bash
# Depannage pour Batocera 1.2 (Modif 102) - trouve ce qui empeche les jeux de demarrer, et le repare
# A deposer dans /userdata/roms/ports (partage reseau : share\\roms\\ports), puis a lancer depuis "Ports".
export DISPLAY="${DISPLAY:-:0}"; L="${T_RACINE:-/userdata}/system/logs"; mkdir -p "$L"
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0"); tail -n "+$N" "$0" > /tmp/depannage-app.py
if [ "$1" = texte ]; then exec python3 /tmp/depannage-app.py texte; fi
python3 -c 'import pygame,sys; sys.exit(pygame.version.vernum[0]<2)' >/dev/null 2>&1 || { curl -s -m 5 --data-raw "Depannage demande Batocera 29 ou plus recent / Batocera 29 or later is needed." http://localhost:1234/messagebox; exit 1; }
python3 /tmp/depannage-app.py > "$L/depannage.log" 2>&1
exit 0
#__PYTHON__
# Depannage pour Batocera 1.2 (Modif 102) - trouve ce qui empeche les jeux de demarrer, et le repare
# Regle : rien n'est efface. Chaque fichier change est garde en copie, chaque nom change est note ; "Tout annuler" remet tout.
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
        _DICO = json.loads(zlib.decompress(base64.b85decode('c-pO5O>ZQ(5&bKK06}X&J9dm92i-=}tSwj{>yfkzA35Ee8LqmUy=3=j$3XyJ_mbZb<dCd<$SFYX>3@=6lJ|=2o*7AN8%P#==pl>6VzKJgW9g53<Em;4<M)pCPIQ%-V()NoY8uya<XC5S`2Brrn?^+Vg@F@SHMVNws`Slu-Gd21uVwtkua#bCTVdjjE^OXQ&#f=1W9e+LGPZOsaQ#(l@$&~0@O|kjd|x_zo>igIMYJ(}$Ia~4#MIbf>a=?Z+jF<oX6~w8dD-=<HZ<+V_|jG)_R3Z^EHU=lyIIkFDh&qZ+mwT3_kh7uSJB?F_ubEpj9fRau1!7+ib4*Gy6&OYUN=_G^o?oYu!ZtQ=j%t)|M}@}k0m&CxObr|44UL`@8o2Md;7TxtylXwCh+a%{KRmG!-2y=hQnZ*vSp1eSFJjV61SE4P@AkVPzH;SJ}c~>753X6>vbl#C0#qyerH-vG5XzHedB1Xd>zZ!SHsv>{aCIpTs-MT`u$z{{T+YbxVBL%t!CEH(c_{}3+M8FCUe;`hNjK#R1621$h(JO?iSHJ%$^&S+wi_M%7jMM1!8Q(^-CGQQ#Po1TNERPvv>9bj+e!-R{VDi<*rhBt7aOv(5eZp4mkp`Rm_MTF(`$S#!#~Rm@Rb;LEq=%>C0N@q94hU)-{bQ)vRr}+<B@u{zwH=;DSVCY8T69TOwpfFh;Wa*Dd}PGk?2rpS5W)=2EZhLN^9cd$RPdv~4NK5I@z-yZay!-+e5)htgC{4EnRiltav`fB#D<2@+V={k`3cAaT|HS6?G$V@3>;$B@j7T_K#GktNc#b?bT7%C##~C<2^~X^Kp&a44j$DqLueRO8o7TS2{;wr7Q!YeZOEsn;j!55GrfHuP&@RQ2@4syZ+qY=CQPc)x~gRc0EcYruoC1w(HPB`=|b>JWXEF}Z=`8${$|XQ|v7NVrCcQZ>i@H%lza&B|tmLHnxEO|9=Fx-DU)U1{XyNL?71d8`|k8Lw6M7xfOtaQ}YAy^gBquC4Nsx~+2@WmqxVI{MehVpZ6gH|a>vpS{nkC#T>M1GO9z$L8J`6>1&rzv&(j4agL~FcK38+-GzjB6ZtfF%)>aZDT^b!Bcl%6;9{8wdY)T7#-H=I~X6#3P&rpH2~S*hx|ZiS@$W>PxQ~SosHC+?!nu+HR_B>3Gg1p3QMN}*R$nD^kiv(IBWW*7Y0`Ku_fTL2@oA)0|@bRgSbqEt$TQ8M}_|d<O_H!-oR)(r!v<Txm@CG&|~snGe_wve{>5ctV{~d2{z)x5IBr0L{*JN88Epr@s{DzUK&?ANYm5KDOcp9$T5OLtnd(S;o^l|uLBdFHuQssdk5-#qE05K>ZLk0HC(J0OxTb)ILK5hw>C<v;y};m7ATKER@ZG^dy9Gm&v4Kp&?GoLF1Z32YI?3=GT?fhw+kDM-`eX2>4NzH%wx6gHw=u!#z{P(NWlB+5$q}qd?e8{w@?a!g%j}WW#cA@FWHqIK*E-~p+ln~w&FFku%fN*Duiwtk8)TLf9hHHj}lb|a=9+yi#*B=0=6gs_#8P(BUy|~!~rP>1Z(dWUYBqXb{{;k1rfv2ka=4-8!W)$;%U_+<k?yG$<v*B=6p^_tW8V(5};K0sH`5vIBRPaT$$nx-t&QHMcRAY5SqbIT#)mq7yIE0C`!k<_pDMf2HsaQdI^3C^wztv&z3?P)3<U_ATrBE0l$UqSQa*%0yRW__C)r1#aq&^Qm7&I>h3|f67Y@uqtxCra0paFMR_YgPehk*q8w1vRST>}rut?}o2k?csnk6*h=Q~hE+_S2;^tO}=i%PW=$1Rv)GTHf_bPR@RzVUg$n6F7&a@vev(Tm4HhZ&f6GLPH8z%lzA|qv~1p01hkuoG%)xRV}-)5E6__8e`gzK5)(-8$OEUp<yZDiJg>FmlPdvaYj$+3roV{b}{E@Zb(eE6+*J31)oO$5n%+bknvJ(n_^CtomVeWr6BZY&>4e1o8tU_7=i(8A-ht7{c&AH2#8*bk#0Ej+Ffddv$(Dy*4dfiMx7wJb~VY;%CKzyT$YQAIASr@w)e+hmAD102pY!oxCG1NpH7%<W^K&wl4O!UiPG)oa;;M;M-Hy`f-sDja}v0I_^Be`9Ic2D!@$OY?qqSbWsKIQT13{{&i$omYgn<JMQ|(ztCDbC0GD_kt;V#EWN4Wax>GU=X!i$J?-+$0|uX;9F!8Q3)yc4)K8^5EAn6NSwt|UC7Hz>VEW1A~2CW5|vo`C1gTmGzswXP4Zj|Tp=%eR|f$%SqNqtg99$(l2n2M5pl(M4@NLTUL;plv8HHY=0E}_6~aZY)q-`ohX_8{3QG<o??@7%sSfqbc)unZ_1|#hJs|}3ui)eJhShnlQzqMjJI_2gKY4%#-0*ObVBw(HF+h3N{WX?=8<gvNqwla1GX*#kK0x*7h@<;zP(cqw9bQT|IdGOr5>iETvYpQn*WBQM_d^>bku{hnt`*h7gQrQN3+-196k=&KAEMOB-SNqNu_(u&;w+NtPTuY%02gm;7L3pO2Ji!yi;(18(MY|rOe6JTkYkB?0~a}71_;v5RB~y7c+H2XEnVJy5)TU|HP**>DBK4lSL;pGLedmW=o06P5cykkKUL}9n*E6^r1ZbWwMPCzX2we=kwU?cY>D+s{2r2+jr@O`?O=tpkJJl-EnhCUI$O|P>cwoGxU_Qxy>z`{XE+n~N&7K#p75w%^XC=`x^Fq)GaA%v>*!R6$U`X=l7p<>JinNna(8cSg@_92<N}y8r*X56Nh#7nF0U8d#{Qty^y)%TF`+1xaA*VgM;j3R#luBizkD<sweQ?!=vgn8pv@<bB*b8GK>nnwohy|y0Zov_vK}zU&=_bBJ0zkho(q<h8f*}UF_p9gwmDMa++B2y?GGKH@LuX~<b2>ym=ID4!U|e$l_?0+8&1UM&Y_YJe~BBGLR#CZ#8rHWS}BjNtovu|!ckj#k)F+oNy8IZIMZQ_ek+e%x2pziE%B(N+!p<{#3i9-xx5zMw^o=Il*Gmui%{giDJAZgAnkk~_l>d*%?Sg|5n5GPlvywBGF#1J%jtC@!%{xB2`0xjOfo(8vWWIu6gbu3^wP}umg^gO$K9VVx{rMJjxWaFOisDmbaMUu?L@skpPXH?-#Qsj&wo&_ZqLs#`}XYe^y=-kx}MyglR2fISC{8Mka_*2rrpQa<LP8dEW1+E$?NgiG|s%~K2FbGo%K^E-%d`x6Sj6T9bfheuTQ3v$z`wa?DFL50*2f$DEsdTCcb4G;Y%=amP;f9(8&KEJ8bWV?)GhsZBC_v#0J3s)Mk4hd*#nt|J-g*dvcFEYq7VTp19Iu-+6*Qi3_|8xLxXY$ip6D@zsn@*H+`1v<5M4fJQ2IRKbb0^%&35>_!ik6aAk8fFA<wXsonMfA+)xtBL%K(jN*U)&lR@Mu914kHxlvu%S^5?%se$woYaD!B}b2vJ#;%VndWOQrDG6TE2j-neYsP8y<Vyeu65tM!f;jKwO^Ln%qS4a<f9D`@eV40w9j%D>WK%3rycNK@Wc{;hZwVHoZV}DLKJ@{>5+(wv*!sHbWzXpjEPuZ=|Vq>7uECAHwe_-cH>&&G!Z5dd=~6>exWvXF*L@)$7Jvr6qCMTBB@cxArkbFq?ItAi{U36~}Fc?G}6iG|s*(yPu_XkJk>XEFV464B01@>y4NraCy6=e@F7zll!MI4>WEwzW9ef1jJWCh%L^Y)*<aw@nw)s8CkRqJN?D;7=j2UpOYV&SR|xfBHeys^#KIpRrmcx#-qA3rViwtEC*;onXPbX(gFnNpZ*I^Dr4y')))
        class _Traduire(ast.NodeTransformer):
            def visit_Constant(s, n):
                if type(n.value) is str: n.value = _DICO.get(n.value, n.value)
                return n
        if __name__ == '__main__':
            with open(__file__, encoding='utf-8') as _f: _a = ast.parse(_f.read())
            exec(compile(_Traduire().visit(_a), __file__, 'exec')); sys.exit()


def mot(t): return _DICO.get(t, t)   # textes lus dans un fichier


import glob, json, os, re, shutil, struct, subprocess, sys, threading, time, zipfile
import xml.etree.ElementTree as ET

VERSION = '1.2'; E = os.environ.get; U = E('T_RACINE', '/userdata'); ESSAI = E('T_RACINE') is not None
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


POLICE = 'c-p003qVv=`akE+zyR`w2~j|BWbTNd$nX{wP*DUQ`Aih$F))D2%fUzMBdxTjmRpvlmD#3dwVIV_mTkGFJt(CITe-Q^KiaZ3+l^|8JOAJL?ww&!Yy0niF5ldHzkAO2I^X%ucg{Tn<BYLDb_3I~vWep-6zKEyWsIfX0BrHZ>C<KozpHQ<?%!nWn#PGUXXhtv8qmO4Q4XFbPn$U+W#NET6By$)xG$?*THg57%qL%C%qx*G$;V#4tP%KN)L)6SkA2Ci>I2tQ-h<087#n(hO;x!~?*3*Bo?Qf_*8t(wsVf1!A-Eq>v(&Nj#j4ms+@EGlXIs)xSw3uA8m<kgz&*3Hd}Sm1JKKosNhlv%U%s@;@?PF<#!_s+eb?Bq%;9{VrGWo+;yDw#0*-w4aQ>p8obP=MI>^D;2W!jT6X(u_h41y$^t`9vss9MK1|~7}gF3nk3T&W1(^I2-rQb=EJU@RS%wO1e)EdjYE_<#6CB0;ouEP^1-6jcXiqtb-$WnL$BX;hO!L#zX@kO!hWfmJZSd-y`l&;Dobd-*hW;$sKE8(aotzmw@1iGi0m$Z!)NSjy=!9HAnz=EVXIA0E#fSoAwG%MhKtVjjtyMPY?UrRYGQn~?UhOz=(B+iF4cm{Q@1TN0{P+YG?nYCKE2XJm-8B#6_$9=&Suz>~X>R61l8uBlJ>;fh+i<H4qehGB9;(RU3lgywiU?!lHcw7Pe7Vs6%C$l`*E(cJgg7X}p9q<*u#(5Gt=CK~=IU95*X;6rIS3<Zr>-G@eJc45Ixf|zT$bB<xxea9|Lifvne-GWx!KOOsS_qs5{7V+Y_c0599QAL){c_kN9oI7fqp0mtq-vCvP;WW-E(X5=ERt_Ty}iuD?`Pqj_fkHK(XD4mx><muEQx)}5&^^5CpZJ7$5|rxfjt0{1-vY38J^9OcnM3AUd8zb_?b7nZyNNO#zJ{L_|)TEjQe7oA43^{v=Y#X>sFNA$r1p=*xy(JU>Ix~2}t7UkS!hOM_CS{Ko0q^Xt&!@SNO&e*sBrOqU{q=?w`0$)L<b&0$t|=Ku@|2dd&xn!u4j<FT!~M?#JS6!Z`sn%Ak|N3J92UHURO<`4(Ur;10k-w09JbV6l7)i)P=lYxo@24?Rty-pp7yzB!%s{9ic7Aj;_wM@O(Mww67^oP1_%cx+^BbnM_*b8L3(6LEu`PU@-2ESo*dp5rrO!(#i#M$z*u_wzzmufMPr#~l}zUs!UX<$~WQ`@k&*=xp{1`;xC_SAIDAJv+#DuxHt;?9c2F+r=Ja+u2dJh3#RR*#qn@b~k&89cM4Hd)Z0o;Rk&JSP(QYvTIlbi-MjpY!D<Ij241L*>Gr+%+gpo%V3${yqoQ0kAVMP_5mBk#v#@fut{tRo64rK>1+<0%dTVdSP5IeY^<8uSq-aWi&-OUV$EzBTh1P0Z$k5z+0*PEc9<Q3m7ZsBvDeu9>@-`!o?w4skFqnYoxQ<Muv^%z>|J(>-N)Wzo7hVBB)fy%&hBK}m^bXKXFiCe2IkBBSr{xI!a~_V)}KYP0ce9bW@aWfgjrZTJH}*|%0^-gu%cy#v06mu95x#Lc?`>C`D_9!hRr9lA~u`NU^Ce)Hj&L|WvrAfWEE@?dx4d+2DXGPW%bO#s#psf$|^OBM}b2ss1!qQ8{|F2&T(%Z$H(*e+|HNrb^LbzFh9vZ=6~nkOI!+&BBc>hp)^lgA>AeIl#WZMrFW$Z(nZ}M-7sB=Zn^Fr-BH~~dT)J%euRFMexiP+ev!Uef4BaC{uO<zzSAq%E6U5_mFku2RqS=0*LJUCULSb}d5`q2^uE>mUhm!BPkJBqZZmMhK!eqgYbZ8cXRsL>4Vw**84er%V)&=Q=@a9V;FIo??=#iscRrhZUh(<d*UvZ6H`lk$cZcs`-#2~ReLwU4*7s+>Aiv>$1%8YDR`}iMx6|*>ejWX!eqsHr{TB9H-EUXF*ZO_v@9&@CKhfXjzuAAk|I_|2_@DHD*Z))h?*gQNumE$wxPZ!lWdU~v><@T5pew)`7#x@qSRU9AxH@oa;QqiffnNr82l)p@2APAbLAgQ2LG?ku3)&KNf6y~QXM;L|{uRuEgK%U9FAaV?_~Q^M#2k_xGAm?7$Za7Hh8zlcE98riA4B~^3qx-TeJ->$%s*^G*y^xH!cK&}8TQw(?r@)QW4IhXK73L5lJJe;d%_Qfzepa>q-7W{4WcJ=YnVxnGnlx}q~kvIJ<D^H?wsX(r(LR&j`xgz>@jZO7Nwn`S5iIQJ?Iw_jm_`yvFvp>{#G~sY#;nGH@>wGzL(D1eeiF%@#p&B*SPU*0*`Ct5W3r-M-Y6Uabui%q?w>hoRNo^bkY!Bs2t(diuu!Nt9Yg~MKLGcF3mk<J6-kMbJFoD<rO|gc?JCl(NC%eB_H&faK^&oB8&$7#qo?Z*<=*oamE6^uYB0#S|yLy549-Vn4GM9B^@t6Ic)OLTE1oI^_Dl3w&cbUZ;J?otWdIn9^}dh$pAGI=omsGtQl!mkj-i0lNuap=d!ZSr8ydu=bQM4O$`gIshP^^%v9@w20_6YLlg#soM&B=!3x1lX;vXwT82p`^88yDv73T3Q&Ru1JSfOEps7i);g@>p4o#VvnjaJ$IC#9u5jGT>F99Df;S10^#1I#s5hBNh6!1eWEy^^$Dl1FrmX5b5!&_{b{H9FBAGLx|>jBjACCj5u2qX%Li-4J|Mw2lvLwW#ptE>4Tj@l1B#J#eliJ-ufY<$?x%-3vZGNGg3Jsebsv(bGN@Gq1*_*`W_cPRa(<CUi?-mHWdP-*g-AkF)7$vag1t#16;KKNyBd}|+kFP*n}5xhy2W(euzmL|kh!2haj<Jrn72LyS)Qn}!2-8z&sUfH^)w73vz->GQd_N=V-%<bH-NqNSzg)`RKlz%p99G7VN!+Igs5L1ZY>EL4=4&@cFRN8n_&v-sec~9^yg1jeCUPt9kMGlAPp`vHv36CJ1B2?S3n}x2<cY#kQ+o<@n8vaAzlgTzJzE#72EjW14d0XJYITGc&RY`>xLQ@E9Fhw?HZneUJTUK71nIf5c4mW68Ek{{@lF}Mx)rFaKCZX1vC)dC6@l7wR(G*kmD7#5Dwax(YLb3#Wz`@IuM5wp7l4;M|sHfw(IAAFdC9)0gOYb)}NC%7mC^dj^4DW!&-c@eqzf%%jbr-v=%&o%8T-2-Mlck0_<vFUQ<2|VLv!Z93hb*Re6RX9Wc@%F%yRW3U8Kkwm)>}m5qs>d2nv}<QOjcG$R+eb+CdJ%DeMYo8=u&;M?qJP>OUNTt{H<>M**^GXZhUJWd@r511zzM~&X1%6(%&eT5iKUflMSW}iV+!B&LOB5N8?GeO^|dzaz)7?NPSIWh2q660UcR<meLm5ktNleAo+l?D+WP{Yew~S@LK{hqm-tQOy=gk#?8HrxRZ5sUsB8)=oyV6f?%H(XY|rKiL{c>Ru1rHB{Nrf12HOdG(W8j$oV8I>ysQcIOpaH^Nk)|H7ZA#E=P+~bIA4qT6~T(np}bT@oKyBhJ!D+SQJG%ZvUpn$;&PKEkAkG^A&BzsaA;97-v8|M5#HVo`a|Rqav3q{QZB}Z;+1PaI5^IEHrYilQyHSAF?Xug(|Yz=Cao0(&mX9lrNe@!x!49)w3tA*BZVs$JOvmlcI$B1SrK*ybygITExc*9i$S+q|Y4CqfmJgazL7nj#Jab_+tN{FxPUg1%8|X8sk7?pt}#EqMYWAKgI~MN=CE!LyN3*+3h^l-YmZ(%iPaitDLl7mu9xCm#bf}+vla5%?`8ubS<c2w38Cat}G0}3)V4xeopFt&LPdKtnAsV^`CmJ@1yf*eIGqEt2N8fqP)@~P3*alnJLBg9Bpy+o_g}m<UU@m;%{~1&-TGDbK_h4;Ct!3&8sLD1-Y{qEf(lZK`W0+M_2wR!eOhFf{;ja1YNOb#869$Bc^4c?%vY7^rbC#HU3_Ae<NyLl7a}vO94IqL~W6AG;1+KXGPx;F-&Lb`TK@_`!;;>-G-;1-oR`5%pZPG_A3u?ALU2X5i1&YZT!%w>_SXG|FG_mbZFfV4j#*QD(~=Q#fC8i+EHoJE>p8oI%#JCK320fPm4o~P*<|>Mr8;8M!5@TpK|_#R8g+@N)^JlQbcU#-@&sYg=b{MkuxASuts21M)$|41m{SZ$9ep&_=f7As_oN{J~i`=*qC|CubUhnADeBrD=kx|%$uGtXmpH_jVMa5L$*;g%X^1MvtIlOH~wrN{C+pSwGY0R&f7e(7q8=P{JB2m54-Vg0*^EBy1CFW26LHVqW`#ZAp|$MkHYvf##_a`LFkNF!{i<DP1XM{nE1&&mjS-dNdL~R?C+Gf%T2AZF*g^zH%*R@%dMI?(QT0Qbo+BN3(V#RV38u&IFH7s*U`2iYA+DRMPJKMJ6>MXwTEps<x+b>LS1EoU8+<*oN80vx0NS+oKU$ZfoZ*02Oaumgf30uGAg*CvdOZ;g1@Fp<)=!XSZSLvT$VdzdH4()Q9wp0D7Z30<F99gTV2HF_hy9iDg+yz<EGo25ULD?KM6@gp=&=)R%mK<ITEqWs608YY4MB~o|-phLqdX$C)l!iXixf#8RaEg$3tU{MmA+g(XMewG*6n0*a;!gP!T#!1^)LOyK=#9KRbTNJj=}BO|Q#yEt_WFX|Wu$NV#*AHFo<y?4#zUrWPdkpPiLbpgde`*(=K$k3iTXs5cLbbK6t3P(~#Ws#12C4-9E6SH9+Yd9Pf_huLh$rkmqqa?80q!D5*pJdbFRr%uv5-o$$GC*1h6eenC;_|`u7UOI0Jyc%WsD(NUiBd8Bs7$KfjMBDn3lClHW58k<>iEk~lmo1E&RHoEZJ2;0(q2w_G)f`*aqP{^iF^p-@EGUKAm7nG|Mm{P}IaXQuO0i-3x`c$~^Z0i?_gBx&kBhYIoG2P;^5iFq&^mL4Jb9X&0hDi1q@W?ql-D$8S8bELpr%QBT{$<WR$0O8<XTMsXnbdHz!o%X3=_>sz87N389I9C(9xJ~NTt~pOSWa466nfSk3)V}wu*7`J3P^{RU=vHTGiU@MqxeYIp9;t+A996hHnRcI9Xf8w`%yW1P2c~Zwow=oF|=T_900c)GMh@%UO#^+Jp6$rt00Az&$f$X?)L)YL{gOfu@$dW>^iF9-E9XO!>`g_8wYu_ab4L+7sU@N?V&cI<h0u>n<$|V1?Iv(ltuDNa%l!cw$t8lgrGSv1{k7o;Yb=b(370U2h&=1_RBVJ82T4F^ry#`Oji=x$=%nDu2)laM9`|G5<ldS4j=(&Y$1gT(C0Lp=es7MbiZ4?%$x*CyVXv+dLeR?BXXD<WCmiHX@EKvV3O2pUcBT$>s~Ro)XV`@h9B)vwiUU-T2l%_+C113p~!@&UPsa>y%<nA90l&Hp66yFd%AtB|}Onu5wBOB=#Cop){O&(DKutwp;kKG9;D~DiR>PSCX>2#}fXd#m(`sn`4{C5qKS}hbS@-t7W~T3)rd&pNK5+=&flo*Q_K3%X{LRs+67-tMWr-CHJ+aa9*RFlE0Oehsko<kYcq86Q-otpF3eLC@?E;Xokdy;!KpHz?Gt`)~2Fkn_N8dYNwsB*<LPa;`tWK%6YT+cT;Ih8Kqo8aO;rg-CoRGbfi-*Iw4omX`IxDj&w@-yx?*|BHAQM!H|bWxOjs)ieQeVQQ;3we-?@cS2tBu$opk^`gEa~y=OO1tKK6<6U|HcCZeHgWK=zL=50+j7<l&V@@jP+iyVi4fpVUitceB)_oyf`SxZCI<5AHc%$wi6pdo5!RP_5L^OYY;N5@7-r$?7G&Zn!C==sa$GxuEjDAsLRm}oGKh)MQjK+|+nK?T=U%<wCoUwXK-F=|#+^wfeGaeLyLr0dGdTgoE)&EH#EI^G-=RU2JUSUDjsuIIEC!B<N6sC`C+a4UuH2z=F-ENIxiU2fi6$w!nu@<^HTy<DcP5_qe9wl{AU<7iHkJh!f?w)CMYey6fcuH&*2xL|=cv+|}su~_R{gBf$<Pq^`C`{4Jx@vVLEy>wio5OPlbE%khN=Iqt7R==+0#b$)&+j$GZGtKp-qcpBwkvT^$%h%g#=IaZW-LSMmU%M2w{=nxG1oB$tJ~eaZKapQEwcm=kXNcg}uUfh8=rik<Io2J1e(&C%?;n2nhi+O+!6@fLy-$pBCeJZWwHe-?D%Umj-zm@9jX*iSrgvC-e72q64g)ShM;2NON~HC&K4Z9w-|xn^YSzFEfxoFr>X~WB@L1(b{-|;R=Na>Pmb75L@|v_j^fe1##D9mZhB9q2u3SCSwv2l!v^KbM%Cl4FX0G3mxHcq&KT<e;SZHv#dFoW<Qc6nk(8%Dp5EsP_t`!B>Nac#fmZFnIMJMlxh_FRO@W)>(DtfJGR>Y<V{Ap_ulP+J2$Z)MiH1OdK4a&J6M~-}D<j4m8SKJJ4uqE?*uxPm?*`@t3)W_SaFasEen2v0JvdkgnO<TMO6DVya5{MEZWFJjaky#2WC1RX;LU!1BxLw)K7b`Kp=QF05&3QJveXH`Uu~Mrah5AvRy<E*wU8HD@)#8v}lH*UGj+dVo1Y<?=t$b*&%r%?W#oOY4XEx_n+U+l=rN3&|Rvr^+PL8YixHPe#gB3>;I;GCYE0rg>_1@XD9eS^hjW_bc%5dApPF|wCD25U-kDwL4FwYru2rW|xK~fy@aamRl^ADB#d0>rQ`Pg1P&TM`{=8J6i)qH2yte#3XiR_!lQ_HzW(HuKB+Z~qUmi&(}w|f73i)Gski=BUCw=c-BSdQn}JMA{hF3YSYi`HX4Q|Ggq8=CkM<v~dC_v@tzVYcggUQ$OXX)H<ws5v#}d2+7_!!*9GbH>;-Awk+$yK<@<3@w&Z7Rx&pi~ZHHX-Dk#BWYt_wex!{4h#O2cP#5<d7VYe3`V%M>+OkYs&~1l=Q%9TS;l;V1%?D@cj3%r%gZ1=JK17+c8vWiphE53K6#zRvRedt7U`^GpYlNAX&I`gtytJHd&!OwmAT3S;fc;Vz7)^lXAv2_J<2HZ<G9#QLS_dqE;>^5>YtUvnMZ~M2M;YQDyrJ<H3v0KsChkV!owo2=3!RVJSNlP;IiPrl`8{-7X&XZ{8QneL4|*wGImgKaBAT6ppn7BgT@vX)(#r9xDYl72hE#6ll&_}5YhZgbnX8+`_ekAb&0REc={rz(lftc=gzHuBF04W{_Im~Lu8=*DPUrFf4-D3H)$9XFxM02W`R-rAo(M5M~+69hA0g!{BE(P3nXeJAzaO(cL28`bPZ;k!o^C#O}vwB)1JzBDzlAz58el&)Cv((P)d7x2i3h54u&$456bA+ZR|WnzeJI@V#kPqe2L;tqB%D{KG&RWmNR9P80K6<B`}&>wb9vNvW20O$EW9uQj2Z`H$mqxf8(-T+eI;c%#a~t;^~{$XU4~8n3az+<IU-2Q4{o!Qq7Rwnqh8EN%5j$nBZs5$amE~qA`YsVrR`-$Tt{obr~|Z&3HR6;`?U)8s)jjM%Zh#rYy2%_=nD9&}dI~1kZ{DC3CivzHy_n>Ap0xIn7MjR62W&Mo3Xd%^xx%!r)9{yUn7)#9#-qBr}zNQQ5R{BVQ$W#c1o}K_X`j>+8jCuJ1jQb$eQK%Rg2<*VvDk^X#WGv(l_{T2`$-Sh2+=Ly|LH@*^1{XvLB&64pE27kP}8FC+>Bdr9&)iGXs-gC<$&O?HIO05xHyH_@(1Xs-ai)wAW3Mpus>UHx78*s<kfMG5{2Pf{a)n3%9<M95Y{Mg$UXIl{Dc+~8TW29N7k>_1*yjQ1~=!cxb^#pPlFAU!uOZfxqc!XofLX&bFpA|vAlkqeqK2+%<VSPcY56XuXobmZF2u?>UP1FBa<uD)YX<Dm6`nlCm)Zs7awDnEix`Ca9Q@hQJc+wt>*)^n`rIvZM)wJr2Agq|V$p=Tj@h92d5QsBIukJcrN5kDeCO;1JsR^YgCYG&rt8@cqNqaw3sOJ)VihN7&mRu<BR(5gj<A(Tow94!@@Qd4Gyqi39hQ6##ZFF@%qK^YCCQWr_6QE+IQI<;!!Ou4X7p1CoY^Xb{sIjgFW|6Sx$)GfQX6>0TF0D}jmsT|Qf;HuTF0-cr$xf}KVEmu@I87L{vDyHd{4GNUo(Hgg@;9oc1_%B^@c~5jX(|CBRCBTDT*oEG7)4y8ErBBO$rW`s6nc^xwlIF4)6O(wc@(dqY@t>YZMIKM27`!fUKRM?4<j$UD>J#SN##^0T;)xi0d8?A*R|cO+;D>p$>#bs#mcGM7-B)WvWjWWJk$0aKg`_NVmW*(4qk0liVHjvEqo}wAevl4rw_uGR9b7>jGj(-+_6mwFN-6~^XV54}7!76qGxpo4xmH>RwX5qK`R%4nI>7%-f9d*K@7n8M($3TeWX!2t^+cP3t?Qh$apSk&{!@JI_N<08<=`^+rJBr>kBbLcSLV@L2~UbHVwCyv6TF7TfI}1+4`H7P<=p%PJE*;FqmYt=cqmP7ZoXYzXS`R^VK>#l%hwqZ(P-sKOnp2T7^hXwsHm7xJ<W4raq(hWP_$u5QP?3xS}4^Zo*@>*BZ`QXTUjJ92rXh^Bti_+uDNw+@wnmve;rsnZc23YlyOrA{B-~j(Yun9?@vyCMIZ)F#iNhu*?=kIieo<RKl1V9<i~}lWjMD=<FK=75O%x_Q==zIP1!*jwYVz1$l8on6Xoj>;xa=TS6frrWN$X-HrVYAl@)k*l3e%JXjyj3nHd&7@^o!|y?BT64&I>P3hz)}ei?63ZkOM&Xe)fuJ+P_CWi^pC2ym|^q={K0E&d^GlVVfbvOd5kt1Z=0uRPy;9X`!`Qa!z{pE@^xZUMcqZ)(EjD)FkG+MG#q!6Q<vQpBZYsMOrEX2H#1l;-wy7MGT;`lPOL*y_x0zL{K6aocsdWq(?=cxqxo=0j!EXAfi^Z!5$Y;}X^65>b79!Ed>F*REZT?c2An|AgLR@JVwr=h$rc!kc-#%TQ%X<xc*wh?DUy3a~JD9%?*<zxGETEqnA)Dwo4g@poy*iSPg#Rx%=Z?#6<Rn+i5=EZDTMfctC|SLz>HGYPxxocuFdaSZcVa}@cyYfOztUXb|~Kc@`eH$+_WJFP>8SmTq+Zn4J4TZfSMtp}AYpl9fPv!5ht5Ns)%TBg}{6!vn8{uG}UpXO!sO5(RE%ca1c?;8K;y|?l6ns0=@SVNOCwQ_0kMiet9NP)_7e%m)SpEvIH{$ryy`f;a}2D$02W3OSjh<B=OluwBNy=6Ogls){g@@6?n@uXzr%hYvZErrl}-?@lE4OI&^gqiTo17kDhR+SI2&aG10U@PL&oix7}69^N(18>&fZsbX2-Rkonq*85$VGX01Joj(tXxZ)k5Qau&6faVq#S2c#8Ha28g2L3*Fqh56DC^4q`DOFeq@uk=MSJ;ihjN1>yMO-)k&%27p_Z#R_kCDY^kETi#0&OE`rp$Zf69JB%~9_t=Xp~XD6K~xWriQ6X>mVIEWm27HjV09oCw>l7Y9F$Us1Ynee$f-l)En7cQ4<rSWlhivrjHwH(_Y;VAGiNdn58opIMlks9a2a<gRTW+*5Lj%coC%vH0r*(+X3%Hs4uC{VCRCM&(+9QdfA4;thXVoS0PQ$5(T`tto!b5c6mC`MK4~N$w{*nb}<Za(?`2dsV^U`1lQSUS7qY>^6Cqyj&(vaHdLLuDw=jb{k?6E5$!9T)OnN+DB_^xn=3Gr9ZFK-SYEFD*q1u8s+1#zYclR6-!u`Et9#TCjUBnSZPOTbM*S?nAb}(hn9Yd>kZK{ua({r9kVw&hI?fXTUJ_{A0Hh(Cbs03^r6euo4n}Ko1%+i@JIcP=|Z(N1(W9v2TYT}qc3aKE0d1%`WIeMw(@bCHYuH(HjSx&Vd=sV%dFPs<b_L)ALrwbA6JeaFWL0(P59e?q<-n>!O7OODI?6eOR<3)nWjJQlHMYYQR2<k<!c~1bq+`2T16U@R(!N##YZm|6+Ki`)bIBR1EWS8hmUat1Z46X+g7Y-TQPp}A133E2PNbW7?f`5pSvtzU|>461z#lfkbV)pZ@a@p4-@GSl2gItZW|v_RsF4P9xt&~NCiVDNEK4m+_}oXdFjD}%AS{QyzwQK)>&@VB)>xHq{+>bCpTXk6_p$nB@L)6EUYV>EUuHIC{s&i&+DeT-xxGE>!x;pPP+u$PYmiaqxxKwPztsxDR{RrTS{UFu$o1DUGpqg9)G};Gk9>$(}QzNrW|Q{x@k!25d4|a#h~P@k>auQm)=yss;2u_6<0~G|3N%?3s1JX-eF)@&#E%llWBNzh~A`79Vll?E?d7e&pU6abYjQ!>Edn69nxUtz}wuu5^0uj<W=Y8RToA^CPqd|m8E%krFrA}4~>i*+8@*xN+Z}KSdka?M7Hb^?S_R1&B~pUYYfD<R2evkj~$yD7&|5x_KSi{f9sXD#w{(2b;htCv0E3fpR~0AF~bnz#ERFSiL*=@DXEV>EZ%oE&&8WhVe@Dy3Hjpw%i2*pNB@dF*)@>kBbOWzrfb~xWc?&7FOu$bWxoA*uJW>UXNmTUh7z$;M~^I&vN82qj4RJ;*AnFK(5`jZo%^kJt@kM7#q#-Z?b;iwh>h5V+<+a%tFXhkmUbLF5Ytkyb7Ca+7sO&WZw>bB#-daW_VF%8sdC&+2hM?Ayft*)3<`C?R8rkM?C^EqNdxU!j>T%8py>dQW!M2d0*4)(M2Qyc4<3$M4cHqz0+5OtmEc>2J5PQ|9{h%DwTJ$SL^E-{6s7WM-?0t5lB-aw1=r;$JrXpM=}>oI7oo<eKGb??C0#*l4(^3swYaZGO;2jEq-QlK2n#fzel6{J7B*N;CDSjH``0+ByX5h4J}cHAuex8IBUcZinXA8s6MJ;AI!u01fbU7*!C`^f_@2we9Lff69PPCn--mH<?00_--_PUVM9U9#vzcyuLGdgWzNFky&%zxw<+Wm`KFQ-$e+9I-s<|HfUez7_9N*qZ>?B}xkmfl1jMl02L@yP-I|fh!dBnF3t4R{dt-`_BYPJDoH)Gc11MFt!MYhFxiLSbE)dd=BoNc%}fV%_iu=6}UyF|}?*(#L39yVGH%o<?U;=B%UgR_IJ$9V%ll)8jc$55(EE7gTkT`1LwQe7z3CD!mr-T{zX=);_CWRV+4LkU-V*kkl0ipnLThX^g0^Sstl=ke4Vr5<H}K*@dVaoq3Ie&--4twB9WYdc{nJqy%-?!Pm17VaxFnlItE1@40f@+h9dm+-Y7$Nl_${;~9+?qyx7E+60OF<p02_Y}^b<NTd|fquFE4*d@OKK)DjlQ>#w<xZlV|6Y*M0PcRYXE}y;`o|-GlHoTA=zD3%Z}Q=%6SRH(#q<k>`S4R4{TiVez9U*|E7k>f;Wr7pL3@PrF}&UA=RC;<J6qXsym=qt+{u!0pN3W3bX;dTZ(*Z=9}g%1Oad$bECw{<d6V-XTLw4)(4kg0=49Qh8Q_JnqMb#7ZW`#N12S<P$aE;F2Y3Oz0S15%z!#8#_G|<+qkT6!cf(h9v#sFr0NO~;_JhU&z(K$vfHyd_f<rqvw1PuB>bDb@pkL*Z2CvEh#Vq(*Gq`Pb-Um+iX`If$E?a~ZK%)*c>Oi9oH0nU34m9dOqmKE5lL?%L0OA2=fDEtza=>FWU<_a^AQzAa$OlXSOav4HCIgB9#enIMWj^YbLa&8@MSwCuIiLbi3w}%Rd?}zF&;V!zt{G<spasy^Vr}paRmyfq*$ye&A!R$HY=@NXkg^q0wnEBQNZAT0TOnmDq-<s5V3i3tPXrVKCIgB9#lIrq5@@g#P!DJTG(rLg`fdy0L3r-NfJflHI@tXnp0wjhJNZmIwOuA?M34vM;BGWv3}7rE7mx?Y2TTA=1QY@$1Bw8}fKtFhz#>2ypd3&EP~*=**yJQUXasroG4MMEe((m|9VFk(fMx<S6@9A)&<G8h5Tlmi%&7#2+$Rxbbg-@-;05po7yv#1UqBl9U>lYEZCZ3diw<bf0WCTp?FmSGlBD$}ug)TWY4@<80X=I3%BglcPj<`FEV&ykcL}neaNmjkbdqWa=|q3tNth<mC=K2&=0yfX2LoOCsaM`2TW8);-Wy>H%+Z{eaO`wmbhbGkb9Om9ad!+y8?HN?2b|r`^J3S|Z~q`Z0AOFbB1{)yy40uQ3f#KcfAzU~z28DjEhFT*4BzECllEP`nE(ERmeRgeioaOyJfa~Zn~US3R_{EnI{?CxZrj6$h~_WpN))yNPB`zQw(EkgpgzuL(7r;i6YjE||JiONeV5AhO5HSm9aQR~u-$*MhiG*VYhO|+^tMhfg<o$?vRD^v)a|l`=3f^zIzpODguC>sw!h@E0<L$$YLC&?3HZEbCl^j+e6Z=W=pP3_9nYy(Tq0jS|69F9ldD_xv|lOL)vG^RuLChh^@;PnS&itOYL-LSC#anET(g7fNgciI2kFmfI-Z0sE*(#5xSe=<pYtH#0O@<eL!vX9y}De|L6=UAkK5WRXYH!9x5h8)>FG`XkG|&VIh~>pyM3aouLf?boDq_tZ0FT`5z*{aduHDlq4~mj4;>F^zJ2NHl-!=wj&Vs`wK-c6`(5}0t{zX{yCK<mJa4;#RtMSklBQ#a#vA9Wl<jm`;;QD7DC0HKZ#`o$0*GJ6Mj#W-rvD}2i<yl?GZ?W7AjS>X5$u}%Xdg9eb^W&A^N_^bM#^V>=@+@KBb0vG8h|5^_PR^-cBmh)9P${&dH{|AkZ367#)<eIjzgk3st#FOD!8WM2*SKA9sDzJ7?Ja5L6U47;h6K~gY!5X!Sq{RU(9cc@jV5H4>EwMxSoz94)ex2;5H9gbToDmRswIs5slemHLmSAqLD4sVC}RHhd=V{21wqBBNV^>ZGsNXI3h9gYyo~bju>`5ju6bARwF-KgCmx$!(n3UaSXzoY6HFD-i%-MZozR4e!=_zGJP?JiNLI6AFQ<>M?cI`9>?_o9R2Y7=R^3GbYF^5TOXr82@cWZp$Fkh$7s|#qs5}%G^V2b0n`wY>>~WKlPHM((EXny8GOGT(A_)3^6>U98o@f%QItk`&t7u?(jFwAJ<&VfUM&jrl>#&$qs-(YY91rXmni0Rd)Cy(fj)gu?Qd6)7OD)?!@HqTrxv>|x}pVUuj0F19VHMW5A^nAk1?pzqlas9pjFyMug0Oa%5S%An`WU)SLxGT9%H7OUv+!vEqFdl61D!HA}87c@kT(Gh&m$EQ^!(Q-l4_#uK$=-bzhPDbgOanil=9O%>r8F>ZA<OB}w<?na8ht_b=yT|HatSPS!aovW+Wp+%^wwyRO<-(4Lp|f-cvXN#APjbg7Sbh*gMDnCUZGDe6c6gCHDnss`~wtPz<hMp!92q*8Q9L!E)BlZP0YkAqYE(^KT*6#4wM$Ttm#j^bYc#lJw%o{QQd3hEFA#fnEItE4rlDqM?LsH0fuO|j5GvCxNNp)bY4Ac}>46bpkX7Wz^w>_<|1k(6E}r5CM&iI~qR<_A;E52lzOL@_^@Vtz2i{1A%y62<%|iuneL`8taEJ{0ry6!X0(=7*BbkreZdq`8rFHj<v<q~QRH^G1sE14uU`={A6LyM}a&Al>?tZh@qmKk3$wbn8#L1yBt4qZsZ>F?=A!@G#QZn{@Ujow166{||z=&5z+fYWRxZ55OzVXu0!w&-n3M<~)dhC)7Cme{$ln|DUqR3wK`O{jPb^CCZape?ta*CEfdQv|kqMyFBI-og#j^<8j-s+UNW)_jtr&tSgCGQJ+~?8?6Ne(5l%sw4l0b=DAKNJXN%_H?^}KrMAHbMQi(@^e*__LpUVV+6}K1qc^8<TdX4vqT0UX=RxG>LFDIt<mW-;=RxG>dh&BlejZGI?oECkLVj)_KbOeE`;l)4kZ%Wg^lDd679Ji>9v(m*9!?$}Kpq}W9&RKL4<!!|Bj47MZ~KsMhmmi4Y3t32kj-<wIfmAoW8CY_?$7@MZs*U;'
PIXEL = 'c-rk*U2I%O6+UzC-Mzcmt-F}Tv`!(bjYW|{l6tcQLPXPGCv6j)G<KS#l+>>4*dcLjXOpZ8xe;;^Rmy`AZF!+m5f7+>rv{K(gsMpVD1AV@fE0ctP+ve%WL{j5hQ!Nv&dl7M-8dCb@Z!6f`!h4=|2t<UV^TzPH+_vl8r?H6xSIxPFVVe!Men*j2lfvSoZoj2-#78Se$VisUFQ3~b^N`5cys?#TgNXDsVRJqj!%!x=8ncgMBzSs|6p>gHjC#ypudJ^Zt~P~$KUPUelJn<Cea6PPECwG+cB_k3}ZLYJ~f4o_{ZuG;I{$a8>Xhu&PQ)=f-dSR+SgCbjE`Oa^FOA+e;MPyoF1E>rPK5n#vWmPPLEAbY*YhJ67~FqD2QffYG)g-Q9tCr$>YSfD%y2&<e`_J?%MHQt}FaIdg!f>=q`T#?byJM#$Y2GO-O&10x}oqqHH6J`@4<7TZ_?zaPqG)=^3L9l#$jt9^g9)uBdNegn}1?Bk0>}p6VF%({0>Zs1FV89il7H{-V(Vx@k8@EeAgr%feuel3=N=&DmzZRlRjAJZai(bW2S-Hz%F@zm_w12Rg4Qpn+xLnfOniZ>r;5N+Zqn`QJ?I^!53)^KiBy0zxa1Mu5;hgu9YwMBkPixJUXo(`RTWJxQbV6}s4HNbI)Ic6yk;2=shadVrC}6||p8l#xBOk+TEsb7&9I03D<~beN9OAsVKA^aa{YN5J7RaDIe#(dWVIC}a%M2pynD>2dlJa(a}8=n2|SPgz*q2abo4Jqz?Q{gmFJ-_s4%rS4Zd)KOJa-&8+R@2KnQ-$5bR5<DI(1m6$d4z2~uVKLko?hFrxweW@TrSOO0Z^A!?I_ilYj2?|nL@z|IM{h;Hjg~T9nVp%@%!SN%GOuT@X0B%`dw+I&_CU6teFeYoW#7pDBKybejW{1~jt|E(@$>Ow{N4C+d^P?{{LfrA_u<?FxvjY)xg_^u?v329a@TVI%J<~^^SkrM^XKyy;c56gm_rOY2-#aHRH~I?rBJSxi+C+3iN-&z)pC-obmCc`=g2sk*in_3rWk@ks8k(P@8JsOl9fyRiF*rO7j+{n)iO&fDkdvbidB56WvzKO1T&Y!&~rzUc-pe$RPM)db25!Y1{|WENN&%$xn;=WhEdq0F;%!W=jHu*W|mCSz@L*GLiSx$AnLA`ii-6XD>7(s&q^m0*DIHd$1WMobt=Vrn*Cgar^V04$HAP|w-&WF^GJ&%o>xeaA-5Ji+e7Bihmnl)-?H=AGUSU*O<%L8d#ptHK_;YjgEB@->;<hMN1Jz6zST1sqYKZ6YLH^}SrU7?oBYAMP=Z}-o#8BDG`?nsBngbM-e78vmL-UG;E|-4kgEEvMPYCoVg+)Q6bITtR^-Ah3u@Y<$s=|KH;AyscoR8ndYz|I(s(}g9%V!$C#6#C!vi=qfkmvfwUUF-fH+THm$9#8k!O6LO6AK4)~W2!i?dKO&O-5u@lpogJXPecbgH_6TIw$^YB9?$V}7|H{xE4wx8;$`KirK~21tCj`Yc(0L!XkTi$jq!#`<2{4AUNUY;j^`ZNojb@7m%o@dYO)?QP~6r1a9qsO&UoYQevd5eFY<tVTAutxoJ8-Gr2NzV>s)x3G}%F05jqt4l6RLN815j7hF*C83H<e%28$Hc$)Hn2BzwW^1)~t@f_f-nH7hR(t<nwfDb4a%-)U3SzQSqJ}!#nY7jC0_#(%mWrlEaYNl&mQ)0GrMxzc)5)rJ+R(?=D~v$Pfhh!oo<oy_ylQus#LLt>$pUtTsWOZa)YdjX^i@m9mr}7s5}FZ|q=}Q<o@dsBWmAdZ#cJ8QF!du}3$<4LDvTYmk!yl>v9+-D{K1v9SL9SptGK*Q*FK&4K@z}&+=bf8OSM&Wt{5cS$TJ_KuvOfxffs7z)&@#sZLrnbR4e}9t*lMb&$!br97bkBDC=g1U;8a0ZQbEwB6B*LvkWf>e48_Yw@QJd$!5cmSHVl|IO;HY(Zr$TREol8Y?5YXa7K#1fuExFxJ8jvQmH;ET{G7Wj7_qU$BU~+YwW!EF~6#d-yJXQXS?;2^86%a*;GG+fVN$TUpuYlI*}xhd593=h}dp}pAtzF?&r10oJRCW|8g1uRd@RV_C@H`)5I2gTSc3*Mdxh=(W20dZMuN@>qnRKmsu@YYwghOkkB?e#k1K%`Bj0<RGuEP?sH|}8D`(sHg4;i1E1LiF-9Hk*!LylcPV7D<|sMqu{)@4K_!oPbv}=(Sma7mu9}rOBc3Zs_VGGteSzovyw<Mlo2{&i2+oaq?cTs4N~|^<OH%0^ZW!WiNKIU9q3M#uR`z;0hPwGma|f~nD|^KXw^OeA7_#-s8gE=}mL=IPwd@G&3MUx!YO$6wV=yRn0vJr|L`f>Jm~LvkZdvc_dfDe`6t}LIIt7Z;r8R%LoB2~{%?(Rs7g@KzA%lQ)e?$r-8D|f2nAd%~2?nY5)+4qH{_JRa)9k)IDarfqc0#sG>Q-W0Cc6r)%~HlOW;wx<s^er={AVaxi(rZQ<5bX%XX$A<y^C?ahZDvK>p5MPEa!KH^Tx~eJ;15{ukCw?6UN`!_lP#AyX||1MpVCj&!YbuI6Iu7S$dAn&<UEPDLRYu$$p$rZlMS9HiDiBJcluQicV6E#xZjOztiYFfcF{tGQP%z?qNEI=M?(RVCH&yK=_>n{~Gk!jNc^q@Qicx3~d6{3{6Y#41SZ4FhR%hb{cbP=&!9J^%JY=auD}Pa6N@H)icn1leOTpI58c<S?CbnR-^l58|CVDw$6D1UuQ(O85#AZtrvTbV;*~A29}->YuFd(W#*^RwxVr=>?%Er_RJk@YS%3^$GDAG`R^O6T#6KM(<P_So$22p_%9J<v_42xGWG#lM;|3MuzTMK<$w<6+3@}j@jm1K0h2iMe*'
ICONES = '................................ ...KKKK...............KK........ ..KWWWVKK..........KKKwwK....... ..KWWWVKK.........KwWWWWWK...... ..KWWWVVKK.......KwWWWWWK....... ...KKKVVVKK.....KwWWWWWK........ ....KKKVVVKK....KWWWWWK.....K... ......KKVVVKK...KWWWWWK....KwK.. .......KKVVVKK.KwWWWWWK...KWwwK. ........KKVVVKKKwWWWWWKK.KWWwwK. .........KKVVVKKKWWWWWKWKWWWwK.. ..........KKVVVKKwWWWWWWWWWwwK.. ...........KKVVVKKKWWWWWWWwwwK.. ............KKVVVKwwWWWWWwwwK... .............KKVKKKKKKwwwwwK.... .............KKKKKKKKKKwKKK..... ............KwKWKKPPPPPK........ ...........KwWWWKKPPqPPPK....... ..........KwWWWwKKPPPqPPPK...... .........KwWWWwwKKPPPPqPPPK..... ......KKKwWWWwwwKKpPPPPqPPPK.... ....KKwwwWWWwwwK..KpPPPPqPPPK... ...KwWWWwwWwwwK....KpPPPPqPPPK.. ..KwWWWWWWwwwK......KpPPPPqPPPK. ..KWWWKKWWwwK........KpPPPPqPPK. .KwWWKKKKWwwK.........KpPPPpPPK. .KwWWKKKKWwwK..........KpPpYpPK. ..KwWWKKWWwK............KpYYYpK. ..KwWWWWWwwK.............KpYpK.. ...KwwwwwwK...............KpK... ....KKwwKK.................K.... ......KK........................'   # dessin original, 32 x 32
TEINTES = {'K': '#0b0817', 'P': '#ff5cac', 'p': '#b8307a', 'q': '#ffb3da', 'C': '#48dce8', 'c': '#1f8f9c', 'd': '#c9f8fb', 'Y': '#ffce5c', 'y': '#d98a2b', 'z': '#fff0b8', 'V': '#9a7bea', 'v': '#56478a', 'u': '#3e2868', 'W': '#f4f0ff', 'w': '#a99fc8', 'G': '#60e696'}   # polices Chakra Petch et Silkscreen : SIL Open Font License 1.1


class Lettre:
    """la police, aux memes hauteurs de ligne que celle de Batocera : les ecrans gardent leur mise en page"""
    def __init__(self, f, t, secours): self.f, self.t, self.secours = f, t, secours; self.haut = max(0, int(f.get_ascent() - .9 * t))
    def connu(self, s): return s.isascii() or all(c <= 'ÿ' or c in 'Œœ–—‘’“”•…‹›€™' for c in s)   # un nom de jeu en russe ou en japonais passe par la police de Batocera
    def size(self, s): return (self.f if self.connu(s) else self.secours()).size(s)[0], self.t
    def get_linesize(self): return self.t
    def get_height(self): return self.t
    def render(self, s, a, c, *k):
        if not self.connu(s): return self.secours().render(s, a, c, *k)
        i = self.f.render(s, a, c, *k); return i.subsurface((0, min(self.haut, i.get_height() - 1), i.get_width(), min(i.get_height() - self.haut, int(self.t * 1.14)))) if i.get_width() else i


class Toile:
    """dessin commun aux outils, style « coucher de soleil » : memes polices, decor et gresillement que la Toolbox"""
    ICONE = 'depannage'
    def __init__(self, pg, surf):
        self.pg, self.s = pg, surf; self.w, self.h = surf.get_size()
        self.u = min(self.w / 1280, self.h / 720); self.f = {}; self.memo = {}; self.inverse = False
        self.m = int(56 * self.u); self.fic = None; self.fonds = {}; self.neige = None; self.effet = 2
        import base64, json, os, zlib
        try: self.fic = [zlib.decompress(base64.b85decode(x)) for x in (POLICE, PIXEL)]
        except Exception as e: print('police', repr(e), flush=True)
        try:
            with open(os.environ.get('T_RACINE', '/userdata') + '/system/toolbox-ced/reglages.json') as f: self.effet = int(json.load(f)['effet'])
        except (OSError, ValueError, TypeError, KeyError): pass

    def px(self, n): return max(1, int(n * self.u))

    def police(self, t, pixel=0):
        t = max(12, int(t * self.u)); k = (t, pixel) if pixel else t
        if k not in self.f:
            import io
            try: f = self.pg.font.Font(io.BytesIO(self.fic[pixel]), t if pixel else max(11, int(t * .95))); self.f[k] = f if pixel else Lettre(f, t, lambda: self.f.setdefault(('s', t), self.pg.font.Font(None, int(t * 1.35))))
            except Exception: self.f[k] = self.pg.font.Font(None, int(t * 1.35))
        return self.f[k]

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
        self.pg.draw.rect(self.s, c, (x, y, w, h))
        if bord or c == CARTE: self.pg.draw.rect(self.s, bord or CARTE2, (x, y, w, h), self.px(3 if bord else 2))

    def barre(self, x, y, w, h, v, c):
        """barre en segments, comme un vieux magnetoscope"""
        e = max(1, self.px(4)); n = max(1, int((w + e) // (max(h * .9, self.px(14)) + e))); a = (w + e) / n
        for i in range(n): X = x + int(i * a); self.pg.draw.rect(self.s, c if v > 0 and i < max(1, round(min(1, v) * n)) else CARTE2, (X, y, x + int((i + 1) * a) - e - X, h))

    def badge(self, s, droite, y, c):
        w = self.police(18).size(s)[0] + self.px(28); h = self.px(34)
        self.pg.draw.rect(self.s, c, (droite - w, y, w, h))
        i = self.police(18).render(s, True, FOND); self.s.blit(i, i.get_rect(center=(droite - w // 2, y + h // 2)))
        return w

    def decor(self):
        """bandeau de coucher de soleil en haut, sol quadrille dessous ; dessine une seule fois"""
        d, pg, u, H = self.pg.draw, self.pg, self.u, self.px(84); g = pg.Surface((self.w, self.h)).convert(self.s); g.fill(FOND); e = max(1, int(4 * u))
        for a, c in ((0, (26, 18, 51)), (.38, (39, 24, 71)), (.62, (62, 40, 104)), (.82, (99, 47, 124)), (.94, (143, 58, 136))): d.rect(g, c, (0, int(H * a), self.w, H - int(H * a)))
        for a, b in ((.035, .2), (.3, .12), (.55, .3), (.62, .1), (.86, .12), (.95, .34), (.44, .16)): d.rect(g, BLANC, (int(self.w * a), int(H * b), self.px(3), self.px(3)))
        R = int(66 * u); cx = int(self.w * .665); cy = H - int(4 * u); S = ((255, 206, 92),) * 4 + ((255, 184, 102), (255, 154, 120), (255, 124, 146), (255, 92, 172))
        for n in range(R // e + 1):
            y = cy - R + n * e; q = y - cy
            if y >= H or n > R // e * .55 and n % 4 == 0: continue
            w = int(max(0, R * R - q * q) ** .5 / e) * e; d.rect(g, S[min(7, n * 8 * e // R)], (cx - w, y, 2 * w, min(e, H - y)))
        x = i = 0
        while x < self.w:
            w, h = ((26, 12), (30, 20), (22, 9), (26, 26), (34, 8), (28, 16), (38, 10), (24, 23))[i % 8]; w = int(w * u) + 1
            if x + w < cx - R or x > cx + R: d.rect(g, (26, 18, 51), (x, H - int(h * u), w, int(h * u)))
            x += w; i += 1
        V = (40, 27, 64); b = self.h - H
        for i in range(-24, 25): d.line(g, V, (self.w // 2 + i * 46 * u, H), (self.w // 2 + i * 46 * u * (1 + b / (110 * u)), self.h), self.px(1))
        y, p = H + 10 * u, 14 * u
        while y < self.h: d.line(g, V, (0, y), (self.w, y), self.px(1)); y += p; p *= 1.32
        d.rect(g, ROSE, (0, H, self.w, self.px(4)))
        if self.effet:   # lignes d'ecran cathodique, seulement sur le decor : les textes restent nets
            e = max(2, round(2 * u)); v = pg.Surface((self.w, e), pg.SRCALPHA); v.fill((8, 5, 18, 62))
            for y in range(0, self.h, 2 * e): g.blit(v, (0, y))
        return g

    def icone(self, x, y, cote):
        k = ('i', cote)
        if k not in self.fonds:
            s = self.pg.Surface((32, 32), self.pg.SRCALPHA)
            for v, l in enumerate(ICONES.split(' ')):
                for u, a in enumerate(l):
                    if a != '.': s.set_at((u, v), self.pg.Color(TEINTES[a]))
            n = max(1, cote // 32) * 32; self.fonds[k] = self.pg.transform.scale(s, (n, n))
        self.s.blit(self.fonds[k], (x, y + (cote - self.fonds[k].get_height()) // 2)); return self.fonds[k].get_width()

    def parasites(self, t):
        """bande agitee tout en bas, et grain dans le bandeau"""
        import random
        pg, e, H, h = self.pg, max(2, round(2 * self.u)), self.px(84), self.px(18); n = int(t * 14)
        if self.neige is None:
            A = random.Random(7); self.neige = []
            for q, C, H2 in ((110, ((210, 204, 228), (150, 140, 180), (244, 240, 255)), h), (200, ((92, 76, 130), (62, 50, 92), (140, 128, 176)), H)):
                b = pg.Surface((self.w + 96, H2)).convert(self.s); b.fill((0, 0, 0)); b.set_colorkey((0, 0, 0), pg.RLEACCEL); self.neige.append(b)
                for _ in range(int(q * min(1, self.w / 1280))): b.fill(A.choice(C), (A.randrange(self.w), A.randrange(max(1, H2 // e)) * e, int(4 * self.u + A.random() ** 2 * (90 if H2 == h else 12) * self.u), max(1, e // 2)))
        if self.effet > 1: self.s.blit(self.neige[1], (-(n * 37 % 96), 0))
        self.s.blit(self.neige[0], (-(n * 53 % 90), self.h - h))

    def cadre(self, titre, aide=''):
        import random, time
        t = time.time(); m, px = self.m, self.px
        if 'd' not in self.fonds: self.fonds['d'] = self.decor()
        self.s.blit(self.fonds['d'], (0, 0)); self.effet and self.parasites(t)
        x = m + self.icone(m, px(12), px(64)) + px(16); T = 36
        while T > 20 and self.police(T).size(titre)[0] > self.w * .6 - x: T -= 2
        y = px(50) - self.police(T).get_linesize() // 2 - px(4); b = px(2); r = None
        if self.effet:
            for c, q in (((38, 120, 146), -b), ((158, 52, 118), b)): self.txt(titre, x + q, y, T, c)
        r = self.txt(titre, x, y, T)
        if self.effet and t % (4.2 if self.effet > 1 else 7) < .4:   # le titre decroche
            A = random.Random(int(t * 14)); z = self.pg.Rect(x - 2 * b, y, r.w + 4 * b, r.h).clip(self.s.get_rect()); i = self.s.subsurface(z).copy()
            for _ in range(3): h = A.randint(max(1, z.h // 8), max(2, z.h // 3)); q = A.randint(0, z.h - h); self.s.blit(i, (z.x + A.choice((-1, 1)) * A.randint(px(4), px(14)), z.y + q), (0, q, z.w, h))
        if aide: self.aide(aide)

    def aide(self, s):
        """« Bouton du bas : valider     Croix : choisir » devient des dessins de boutons, valables sur toutes les manettes"""
        px = self.px; L = [p.strip() for p in s.split('     ') if p.strip()]; R = []
        for p in L:
            a, _, b = p.partition(' : ') if ' : ' in p else p.partition(': '); d = a.lower(); k = None
            if b:
                for q, M in (('start', ('start',)), ('bas', ('bouton du bas', 'bouton 1', 'bottom')), ('droite', ('bouton de droite', 'bouton 2', 'right', 'échap', 'esc', 'retour')), ('haut', ('bouton du haut', 'bouton 3', 'top')), ('vertical', ('haut', 'up')), ('horizontal', ('gauche', 'left')), ('croix', ('croix', 'd-pad'))):
                    if d.startswith(M): k = q; break
            R.append((k, b[:1].upper() + b[1:] if k else p))
        T = 18; g = px(26); larg = lambda T: sum((px(34) if k != 'start' else self.police(15).size('START')[0] + px(25)) * bool(k) + self.police(T).size(t)[0] + g for k, t in R)
        while T > 13 and larg(T) - g > self.w - 2 * self.m: T -= 1
        x = self.m; y = self.h - px(50); h = px(24)
        for k, t in R:
            if k == 'start': w = self.police(15).size('START')[0] + px(16); self.pg.draw.rect(self.s, CYAN, (x, y, w, h)); self.txt('START', x + px(8), y + (h - self.police(15).get_linesize()) // 2, 15, FOND); x += w + px(9)
            elif k: self.losange(x, y, k); x += px(34)
            x = self.txt(t, x, y + (h - self.police(T).get_linesize()) // 2, T, large=max(px(40), self.w - self.m - x)).right + g

    def losange(self, x, y, k):
        r, R, E = self.px(5), self.px(11), (86, 71, 138)
        if k in ('croix', 'vertical', 'horizontal'):
            for a, b in ((-1, 0), (1, 0), (0, 0), (0, -1), (0, 1)): self.pg.draw.rect(self.s, CYAN if k == 'croix' or (b if k == 'vertical' else a) else E, (x + R + a * 2 * r - r, y + R + b * 2 * r - r, 2 * r, 2 * r))
            return
        if self.inverse: k = {'bas': 'droite', 'droite': 'bas'}.get(k, k)   # boutons inverses dans Batocera
        for n, a, b in (('haut', 0, -1), ('droite', 1, 0), ('bas', 0, 1), ('gauche', -1, 0)): self.pg.draw.circle(self.s, CYAN if n == k else E, (x + R + a * self.px(10), y + R + b * self.px(10)), r)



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
