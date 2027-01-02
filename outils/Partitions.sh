#!/bin/bash
# Modif 102 - Partitions 1.6 : analyse, reparation et agrandissement des partitions Batocera
# A deposer dans /userdata/roms/ports (partage reseau : share\roms\ports)
export DISPLAY="${DISPLAY:-:0}"
L=/userdata/system/logs/partitions-app.log
N=$(awk '/^#__PYTHON__$/{print NR+1; exit}' "$0")
tail -n "+$N" "$0" > /tmp/partitions-app.py
python3 /tmp/partitions-app.py > "$L" 2>&1
exit 0
#__PYTHON__
# Modif 102 - Partitions 1.6 : analyse, reparation et agrandissement des partitions pour Batocera
# Modes : (rien) = interface ; "boot" = travail programme avant le montage de /userdata
# L'analyse ne corrige rien. La reparation ne s'execute que sur une partition demontee.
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
        _DICO = json.loads(zlib.decompress(base64.b85decode('c-pmGO>Z1mcKs_40tm@SyFD2MSul$MMN$&SR8!Mz+AyLlidC=KWmQ+T>s66rf&gB|S!a`7kVRrSKvn^QAUpRznO~A~?tSmot8P;AOp<{IZdSd|`+d*7<-d7yRM&lF+b4%lj<Y(q)sxASx$T;sPo8J_JN*5-zU(>~!e4lB+|*rJ_d3h}=Dh6(>s)p(&ll~z$!@Z;#*44Asw~3jW!bK|#;Pe@DbH3-<2e7KFY)I$*5UW8squT(;OANGx~$SO`ro=)nY@_WGQK+5esJl#t9p2M(ciYR>&3?MXban}%UXuLDC^R#@a#?7Tvyv4*A@@uw_V4P+Yfkn($qZfQQK~R>g35~*K9Vnh!15!K9uFQA2wN=b*0?trR_kl8`IjXxZipG`|tl{cLX0zp1jU#JhYzPZ6i0EJUJ+g>sxbB;01m+Oa8=Tr;i;UJ9+Hl(M-ACV9VRy9O{Ux+P>e|yt7ygCq8_1aQookHl<it)054wHG18SUdt_}f4Vd;8y;4EJ(p*{iqC!(o)zYGqc?r+|Nhed{U!fiG<|1oGjm;968fmB%uUl2;Z5G;D;3Q$e`i!2<VCUl5Z_%vn&aDZYl_l+*IQ#<XEqgNY|8m7dH&9n&Mf<?no^wGrhJd<<to;O|9g(bo7xn;xz50a-kgGU&=Cx~RgD-8!=hNEvmCkoAzx)13~Ylgo_xN^3Rxe@;^%c;vo_a#$LUSW<!yUtoUOnh88R<#R$V&6<%c+oX!WO0{E1`!^20rPrg)fHc3a+LorTmMui9o^_G_^W`qNyu&7Bj8-~Lc-Kdf!tsnDNwb{%Ej{QRHBh>+l9+kfqcCs15-@T*@#W>q8N$mbZD+wvCT{J>aRx_;BQyldU`x3)4gaHXm#G_l5|pth!JTz6=?_MU1hR!`OTtTM|C64uw|&9V9OKZ9s?q-$kOy?<j<Keg{m2hwgp{S8QKa@(0~1M^_ZilTRfMLx$OTn^G#TU%HVzJo;W63Y~g#fYXevZz^t|J@3c3VU1TmO}fY%DPSVPNch}S?O;x=;hSBwm9bVtZQ=HW@h_O=35+w`-d5KnJ&F-`ns5!t4)Ec#2M4%>c55-o2tBSt-sR4cMp2CcMD$8ah2z^W6RcB<2IR|f3f`lX@I7*H&$c<g8RVQ6R2+QN<4DpZr@p_96V|6>Z-{Ka_u1!PLyC>_6~=4_7+#G(iLFYK!@UKmgn0a9qB~+torMz`D**2EtjP=XH-fU@2PrN5)F1eUkyW#R~8oMp0o*rVXJ~{iE$YOBvaXdh4`t1Tzbd0{qVq!2LDtTUx8Z6foZB!dDB;gF!4IBV~bB6$7FS}!-ZpdCIjNQQtd+&9Lg1>YJ*8RY;tXt%OGhO4VK2yq;%7mrYfcyW4H#g!b>zajWX==-cjLshVT$l+_dWq_JE3&Ete(a;ReUE2x}-5l-e-jkaimcxi?K+(fO7&uhwHsU%#s%4tRDtpPydMFYye&F7QJ<jcr>9(1CC{Z`!uJ5r3g?8ouZnvn=0hXc8Q{LBNoU&1kJeDI5IqYKxKP8RiG#JaeD<UGQsS;3;mvSU&y?Q)MV<qua>{>}HG4d_2}}|AV8cUczNC5k?Is!28Riv)L)0zB)ZRU%dJTPkx)NGtfIvCT6!b7kdLcUsephDDbf9y3$?Qt-Lxk4V~lmdx+c*^RpLcr*pFP!W_RkJ^nH|j-@_&2U^yod{dXOFVsA`Pgz<dFuTplil&E#V|IKon_bZt&%T^pd_7b8uP9mTti>cH`wDBCUIIskL5xX+a!{`|Wq$hsf9TNGiW2B3A>Q7kvZ~+(ae_FhuNi;wP@`$5GxO$XCggl^bas9=d#Mjkj%F`~5NGlC<jM1k8RNN&ixVZ-<<<PF)3ft)8Tj?l;`mjtA(l}{2P&8mon{SQ@v$4x$aQU>cXUhzokiP~Ds1@w4a@-8DH84a&8BG?s|{n~RG#QV-j=cqXXYB4>*TwZE}p#ck40XOoAsunb`>y))U*<MEUvJxC1hQem33ngfJi>IVl31M1?iOG(U9!S0Yw_;!s>B2<e!gr$EGKVWBp0ap<B+t4v<*Gn&)Nx&cX6^ch=UUg$s#N3%ONc4>h`&Z-2PFI$s<u@Q!+X%D)b&TStA~*VZep5g!T)PL+3}tIm5#4Jh+?^2C@+reZRLU5rPc<vhee@mX++swg9aor4pVC2Nz>NPR#Ja24E!!@^GHR;Aia%_R*Yc#+jvb?^KN+aJN@WmeLYm)!2MSxa!6LubS=VVzZTXZp?5T)<|EpJdQ$T%Ogm*{!Wgi5jQ}LIr1hN~0SKg#wRY`$QPkL_71>NTu8~nnqDKrP|cY8s#ERfB?u`S55xTO;vRR%dtpUkN!WbI594(c{b{jlU4h=gdv)$a__G@Q43c$2D#%6#^-&tff5MYo=Tu0AqJ!+&tP^KtT8D71C!e|ErJOe`@p(V{8h(TsOltSqq(d7K;+0g3HP|F#bw2nvg_@?Ll+H<St(r7L=Qp&Np>0w`jZwg<~LR^Wf~amD%&`YZNRKnDE21mzvVtHBfyE-7X_qy)DdClVKPfi?Ihtm?=g%;hFW4FA1TuA^WRvWW}Lxc2(iLr(FOm<epmyU>H`JCppp2~G(UDPCMHmNSrs-FG+Z|YA|nJz58R27J=_|O$CwteLk&`L>EHT&qh|=~BHkkp9$7z3%Qe>XXB~F273j3H6#$o(I#`JBp4)YE%b`l7C=faW+ZA@xLy`tn{^*5CLy?Ttuqh=6gd#)8%tvYP0(<iUUFq{yggMX3+8Z23NHAvi^tceaV)wN~LJo4DF}=tTCDui++0Sq(Jup^~aAdt^Ad=M*E+<$6L>}vCq9d2N6LIMze>C_F>fzCJ04}Jf4Q&w)1EVbY>Mz~cqd73kjThUy?EV*Rev){jM@$pBl>~^8r3S$%ZIj77pk$*Z-nUbSaYoL#hT){s<BFxqMvJ?rKDDDsU2m|(o^SDM@Jc$a-|Tr6<Z@s@r_NSA9nACGE*V48`|TN$cmeMLL1rYym;+mxC00aoWo}_!c*b~PQ$LHRl^w)ur0{xAilrtfA&?y_xn7UFM9$!2S&@?66EmI*#~K9~%TmqQi&E5@OUQeWA@`7;`Yys4NQIhvFr3jtWwZM8ev@pb`hCfZBk@UIwAltYivp|=DSw7Ej|iqgm^Gf95y9of0j)f01!U7)5MIghW)Ca;Urwh}>dgkz@$;`RQy)Rv<?qRpzE&TEQ?})%^Pwvu^OioH@`gXZg(rx)sd=`6_)vzYZbhq+)#8~D?Z86%WgtmeC5Y#cjP6XFJW0Y>x_8hFVdt{UB+DCK(vvfgVu0d@2zYdK(?Sdc{ynWLq6R6aL-eQ!GKrv!9E7R!;Wu7OLgCZP*N{%4+&%&4@?Tl}WP({)g%@Qp(kdTeiqW}Xj)F5tjDG+9Ke{AhmtA-K30Kb2s2+*20IWk)QjkInO*Hvc7+1EjG8}QqFy99zCG&d|t*%aGnhe+@t9fWFDEXl-pFfuRlgW}Oa%EUpMk-vrdnEZE@s?KRTid@+F)7_|L{02*ldY{AB|sjM(!K016|oK7-u=dUu?>tF$cC8DiSrOtDX>MR;JmwB@pOxcmeQ(zirR-V!Fv3Kpiv24(_TS0z>J(q){3-H8T?uxFoKdolOjS2urdtku<%lxaluHiye$=2p@Zsq%1ztcKv$fMZwo<E_)<hrQ^mv$U;?EmwfLiSa6D9V!SUD~xsG{$j8eR$Ju1&hG@{E1z={-T#1*BYnlqqmcGCsdz{P8Ox3_LUCUvy;8e|TKtYN|Rmb_QK0_bCSJ47aiP>|Sk0fyfA8Q|3casz>I7*hNC#<5HlObKB$<|8l0YhUk3?ZY6=5+236%xjJDcny(ac^fJ<_*v*02%zZS7!V`2I&fboJOQPmOBAmroRm<+zfZlF#57`e7~;VEx53Q8lt8~BO&uvHk^+$`b!SZ=sdBCta8oGGY#lzolHw1C?3$r?*TfBwt!-yL%XT$3G5d{H<SM%-OEKcj@C$~hu!(d%64$mCOStaQ6K3OJ=A5pPq5U<r=fRi;FftFJUODLP-i3IYkifnuThO5$$2<g;A#O2dI2F+%Oyc!4DpSD8gu$J^Or#D>77(f%K>Mv047~UTuN3JM>i`ZAAM9wCnN-qKdgG+vn&9@yfgo0&?GilGQ)yZ&10MBAIGyd)xN3HnecL-mx#_}t9%=A*S;6s)26USTwd(<mlEjMUTuD0i*>fZm>o9z+4m_nqYwO$Q9-^0kJKTS2q-03>W=M<y5OL>G_LNA7W044oimE*L>8H?!dyT!IL-$r(mCk0>d(Q@@(lCR)lg0PlTB7mr^gp`Y`>M)kOW5$8D?ey=_q-v2Kl>50>mA{><;Cd19#uR6fSgmAtx`ZN<{Xcx)>3fLE&^i1_!!z@T`v{`>X?X#MtvhGiSXlig-N=v4X9|GpT5pf{geBihbs#5HW=`U5wN{{FpE;d^Jo&ai05PqC`Nz6;wkp{WOg;(I}?0(mUrPmkwSa;OQy8gKY%WvClIxj`6Fn?YGf_x#Oas=VO_H4z<E^~GV!V(r*ho><-nu3vbnyO>4_@Q>koc#C)Wd2{ujB*AD*RzG~**8Xde*3!TgNeXc7cZ*c!k<-gzXlX!?*lgw@18jLNeUR{l{$wi!gFyDMe0om4Rjt3)Y^UJsOw=+5+0Gas8ss?6uxzh8t=my3%xZ%$AAyK_6TS01+raEPAiZM{fLh={YutZj?l*VKWcu}H$CANIRIO|jYj7xfM&#)4P^_{bW?S9JWaQN#h)?O?GAux_ZI5^>45|4i_Du)f~;qX1m>Yx{YXA%zAc14id7?|ujGfviqoa1Fj-2A4zQ2uTtU8-K5F2$>E#M#lMu0wPaM3w~lnc*M44;nLh`x`0u3iE`a?N!oB}e=`|P?<4PgL3b34=K{_9NJK`K9?e3**_<?r?pFPciAgEl6tPR)+{cdbfb4{k_9+|c94xs@1|mYt5(8~rJR=|(RYa>@0iEx|3S{C;bwaIZT><C}1|zwplpaFxs>N3xV5$*9(D5WE^(EvmBYpfJuJj;|G#ZM)tsW0s*{teT_Ya^mdl*cFDo5>O#}de~w)0-Qz2qlmNud)Z#88ftMy5tfK|_H~I;NyqN;;#YElPT(v|)<vRg2hYwcxXpv&-LIof=dyQLLPun#-fvV*3L_&$G)f4T_npUK*_&kA}yBXBZf(p2L_>DU~5ZxzrEXEr`k})R9AB^zxg_#rE%Ba{>N5ea)7Si>rnC>c~7lJ7sD0==|Ia<y91p7xV2uobMK-@d^dJH%IgEVt)GO=!{1_V(LfEO(gamfEizYVVO2-Yw`G5Z2IyA7YVyIuozvm*PZ-!8A7U?tfd`~#-LzSMn8=mGYK%nplGo=!G)wrquJbR3x+ofaA=I)U7~`m^iiQ_!K<+^at|8okz2^%lI;~8ovoCZGCC17yx}Z^9_}d1RGO>QlrVvT%SG#wt(Hb3!1uUmxlVdLye>Ll%L=AgbT~jyM=0i8lYkCJv*=X`v=LO2yQ;i_V*mVal#JG=S?1^erg49&s1u^6n;w|nM3Q3lMBE}kotm?<PYwA$GP!B&FO_q@rOK!(zkP!3YO6+8kSbZ&k?a#8c&Le#LwXs2MPUts87uB80RKLwQ{SW@PskJ(!ZKQSAF_4f97--Pc_B&X>?MF-U_0&9yrd*ah?tAG6^X<J@zR1|5YW^t-oft^vzwYPt=%xGrf>miNaQO@)l{_wD8;QUefz9VgZ00+^gh}F{4mpEEKjz13CEi~upMtBTAi}*A$Cb1=egxY{p|qNzkM=b+2shzzN(Ydf}7wk$4iM;ANd@jRK$#A*OnYPm5`rRTr*k)D&!<QaOj*|6Dx5&8jiX&UIN97hPCpLrLc?U-p{DJl{1o2HT{jass;34O7;!CghE>jDwbst*TYvRJ!nS57Lkp|LXn`BE&F?XOBFJU4IUOwP+VywU`BZgt9bS16sGvnoXa0`SorCnxWNy56X83jNP;17Ik_;ii-lQS&1dG~#S61|g#|CZKAk7)h^Y|4ON>RPX@b@Ehna+VY0xypya0a+iI$!=#6>ghePfTF1S5Uz!;t`L^leDvfE$J3p?95~VA|Jio(*MEt+FtBRC%*vK|b@1?uXtrn`d0~yI6?vGUb9jV1z%knWcSA<`7GT2D4FH)8S}NGVE{^PmDr+v2GGKy{$(vMiSTu6D85n+gid7y>=1}`vz`U{nXgUhJRm{zaEUTZxyw{rpG>Mfu0G3X>$b+=qU*+mDYNTG6zSN($_J#sbD>YpwcN@Yx;&Bkqtc3`*O`LQmyrltNYS9#AfBFi{%>bxhS(PoMtGNP4~zZO8uB*ImhcJ3FytR%1(?)A^JhEy&21QAXR!K0-HUpgl_`cIm6t$#AGQkU$VCgF*G7?BA?ptk{o7m9uX=$a7i7(?bH!G9qe+6D4>lVVybYlFDncMg@GLfdb7n@3=Tm;hu8|DR%w<re27&#L2sy3Y%?i-u&F8&SWNz+X?x$rMkUFl{Der#X(+mOj3*k6Eh;V|BodQxF@q|=hSpNHn_W!M(;vFVFRsoeL!dCkR{V<O^l}nv+Yr7mI18!y{$P(T_|acAr6|#Gxl0>>Wq-ftRr6ghHhZvQH1Vx(U{fF!d>w+s*cxEH79f)pDm-UxKXh`7fn(Q|Q+!pI@ByKA1SszBOG~0F!)f|)^yLwbhpoV9?<|C80pfVnB8)fm9Ej+-Rs|zKHrm6pM1s@=VIxpJUNm?K=$W)iNk_NS{&C;8Ia)Zn2MSzIm=g?cgwJd|zq9R*P_r}_WhXJ0J}IAnyrYJc8o^#0-mHx|{Ui1Dhh#=V<kh`n3y7c}KKJ+|1&4&?YB`{a`;e;qVG=Z)O<?eH1X(7PfpEgW`1GU?A5KwmkJW`T$?nk}kOt(xTJQ|Hv7!b$MmKGy8Sjs3sGljKoYi|>G}9#Z3u3Vo*9`-ILA6L6z)rVIyjTc`N6qo_LCq&xYPgDTl0V!nEDg;x$J(DRp=#h-=u8#08+ymY1f!2!arLxcl~G)15c82$+1gPLm2Xizj9qJfnY1BMT*X|iD7sM#+3^(BgnMsEry*)l7M7{o(ORokf;2kwfZ;2asJ?(>b^o8=TwQIj2R{<|zx?jXgC7C!V5gyn4ieZPBHuCdCmuroUN>uLjjJ<7d@e(sEor@oF}YUN*gK$2AbX!X3@sk0Z66$%7+h$ZET3p?V`#6$o7i}N9Ka|BOykcS{j1<IHGnxDgvarG0^Wk+rF<+zz*gG5B+W%g$>N3fyAB30#eTu2e1*emge+N*_UADbxwalfg=NtvE7m`|MiXF!U8*nULVA(BRrL6)tPHa$G4-ga&%0AE`^2BYH0JwKIPqvSVR~P@k9{lJdoE}C6Kx2WQ@@aXyH(c7=E3y_6<Q;e@He3#Y1JQhkVq*m<r~=bxK}$ykraEX=@6-gXw`k*^@1g^t0Lf2Ig=jHr{{!Qie!M-ajf6SS&xGI9*VQrT#(sUq%A2eyekr%>JC?vFG={e&}{CG5p>566=#1Vhdv(yZX)voJlqP<&dOv`G3;C4sX5L*Lv#`l?0|u5D^Q35c8gMn(!?P_{(%>zr0S$^C2rTZBLFxk-*^pkLRvPZ5oK=0V}=j0{5NpY6=hxgwobOa+$n;O_lBJzY9Ms8BzN1u4AGtS^7)-V-LW7lFz`!(Ft|DRTCp1<e7p7-5?_!U_z=KT0r;PO`UWS1l5d=xqVNIs)54OTU_qFqd!!f|V9!d5Hd<Gf+x?;=@tfZJak<3TL_G%TOMr*`qynEU9Q=agN)1^Weeh8cRKa@V2Ric!n~0@|X!R|X8`w|nq>)kHQ!~L*=anz_AB`4KR2fLpU?}47V6kezXA^<{uBZK9Z+}{Q;g2-(<WQ-W_DtXA;Vnl}JYqggVntL2--5u*SCgQPq9$EJB`qn1k6V1hAM5sQ192x%{B%Ieft29vYpML=kQ&HjVq!*+<;U%delH_9EJGRYL}yByu|y+U0N=$<N*}->PtVt4)dy7bljcUtQ-S&saotIbCi*=bJ3D-5o$m%C2$zGWjPW0_ODQORTUyyW0&4;HM>N*j;d?u^3%4Qb3|LB<Zg|O+VwC*$pRDkc;@JMzNUa;+G~s-YTfyOkxIaaMrN1a2f1%1mRATtzPrW6n=wc!qaGLoTSDM?Tr)(6dF()o7AA`Nj=wlgSh40Cw`Q(oZ&v0k_HxXp+Ig6rSXb6@p`LU2Je%%#6?Mh<ST0SoEomNAcdv5((?W@u%_uu{xw7JF>')))
        class _Traduire(ast.NodeTransformer):
            def visit_Constant(s, n):
                if type(n.value) is str: n.value = _DICO.get(n.value, n.value)
                return n
        if __name__ == '__main__':
            with open(__file__, encoding='utf-8') as _f: _a = ast.parse(_f.read())
            exec(compile(_Traduire().visit(_a), __file__, 'exec')); sys.exit()


def mot(t): return _DICO.get(t, t)   # textes lus dans un fichier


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
        t.note('== PARTITIONS 1.6 (Modif 102) : %s : %s ==' % (t.titre, quand(time.time())))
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
        with open(os.path.abspath(__file__), encoding='utf-8') as f: put(DIR + '/partitions.py', f.read()); put(DIR + '/langue', LANGUE)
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
        with open(os.path.abspath(__file__), encoding='utf-8') as f: put(DIR + '/partitions.py', f.read()); put(DIR + '/langue', LANGUE)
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
        t.note('== PARTITIONS 1.6 (Modif 102) : agrandir : %s : %s ==' % (j['phase'], quand(time.time())))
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
FOND, CARTE, CARTE2 = (18, 14, 34), (36, 28, 62), (62, 40, 104)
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


#TOILE RETRO
POLICE = 'c-p003qVv=`akE+zyR`w2~j|BWbTNd$nX{wP*DUQ`Aih$F))D2%fUzMBdxTjmRpvlmD#3dwVIV_mTkGFJt(CITe-Q^KiaZ3+l^|8JOAJL?ww&!Yy0niF5ldHzkAO2I^X%ucg{Tn<BYLDb_3I~vWep-6zKEyWsIfX0BrHZ>C<KozpHQ<?%!nWn#PGUXXhtv8qmO4Q4XFbPn$U+W#NET6By$)xG$?*THg57%qL%C%qx*G$;V#4tP%KN)L)6SkA2Ci>I2tQ-h<087#n(hO;x!~?*3*Bo?Qf_*8t(wsVf1!A-Eq>v(&Nj#j4ms+@EGlXIs)xSw3uA8m<kgz&*3Hd}Sm1JKKosNhlv%U%s@;@?PF<#!_s+eb?Bq%;9{VrGWo+;yDw#0*-w4aQ>p8obP=MI>^D;2W!jT6X(u_h41y$^t`9vss9MK1|~7}gF3nk3T&W1(^I2-rQb=EJU@RS%wO1e)EdjYE_<#6CB0;ouEP^1-6jcXiqtb-$WnL$BX;hO!L#zX@kO!hWfmJZSd-y`l&;Dobd-*hW;$sKE8(aotzmw@1iGi0m$Z!)NSjy=!9HAnz=EVXIA0E#fSoAwG%MhKtVjjtyMPY?UrRYGQn~?UhOz=(B+iF4cm{Q@1TN0{P+YG?nYCKE2XJm-8B#6_$9=&Suz>~X>R61l8uBlJ>;fh+i<H4qehGB9;(RU3lgywiU?!lHcw7Pe7Vs6%C$l`*E(cJgg7X}p9q<*u#(5Gt=CK~=IU95*X;6rIS3<Zr>-G@eJc45Ixf|zT$bB<xxea9|Lifvne-GWx!KOOsS_qs5{7V+Y_c0599QAL){c_kN9oI7fqp0mtq-vCvP;WW-E(X5=ERt_Ty}iuD?`Pqj_fkHK(XD4mx><muEQx)}5&^^5CpZJ7$5|rxfjt0{1-vY38J^9OcnM3AUd8zb_?b7nZyNNO#zJ{L_|)TEjQe7oA43^{v=Y#X>sFNA$r1p=*xy(JU>Ix~2}t7UkS!hOM_CS{Ko0q^Xt&!@SNO&e*sBrOqU{q=?w`0$)L<b&0$t|=Ku@|2dd&xn!u4j<FT!~M?#JS6!Z`sn%Ak|N3J92UHURO<`4(Ur;10k-w09JbV6l7)i)P=lYxo@24?Rty-pp7yzB!%s{9ic7Aj;_wM@O(Mww67^oP1_%cx+^BbnM_*b8L3(6LEu`PU@-2ESo*dp5rrO!(#i#M$z*u_wzzmufMPr#~l}zUs!UX<$~WQ`@k&*=xp{1`;xC_SAIDAJv+#DuxHt;?9c2F+r=Ja+u2dJh3#RR*#qn@b~k&89cM4Hd)Z0o;Rk&JSP(QYvTIlbi-MjpY!D<Ij241L*>Gr+%+gpo%V3${yqoQ0kAVMP_5mBk#v#@fut{tRo64rK>1+<0%dTVdSP5IeY^<8uSq-aWi&-OUV$EzBTh1P0Z$k5z+0*PEc9<Q3m7ZsBvDeu9>@-`!o?w4skFqnYoxQ<Muv^%z>|J(>-N)Wzo7hVBB)fy%&hBK}m^bXKXFiCe2IkBBSr{xI!a~_V)}KYP0ce9bW@aWfgjrZTJH}*|%0^-gu%cy#v06mu95x#Lc?`>C`D_9!hRr9lA~u`NU^Ce)Hj&L|WvrAfWEE@?dx4d+2DXGPW%bO#s#psf$|^OBM}b2ss1!qQ8{|F2&T(%Z$H(*e+|HNrb^LbzFh9vZ=6~nkOI!+&BBc>hp)^lgA>AeIl#WZMrFW$Z(nZ}M-7sB=Zn^Fr-BH~~dT)J%euRFMexiP+ev!Uef4BaC{uO<zzSAq%E6U5_mFku2RqS=0*LJUCULSb}d5`q2^uE>mUhm!BPkJBqZZmMhK!eqgYbZ8cXRsL>4Vw**84er%V)&=Q=@a9V;FIo??=#iscRrhZUh(<d*UvZ6H`lk$cZcs`-#2~ReLwU4*7s+>Aiv>$1%8YDR`}iMx6|*>ejWX!eqsHr{TB9H-EUXF*ZO_v@9&@CKhfXjzuAAk|I_|2_@DHD*Z))h?*gQNumE$wxPZ!lWdU~v><@T5pew)`7#x@qSRU9AxH@oa;QqiffnNr82l)p@2APAbLAgQ2LG?ku3)&KNf6y~QXM;L|{uRuEgK%U9FAaV?_~Q^M#2k_xGAm?7$Za7Hh8zlcE98riA4B~^3qx-TeJ->$%s*^G*y^xH!cK&}8TQw(?r@)QW4IhXK73L5lJJe;d%_Qfzepa>q-7W{4WcJ=YnVxnGnlx}q~kvIJ<D^H?wsX(r(LR&j`xgz>@jZO7Nwn`S5iIQJ?Iw_jm_`yvFvp>{#G~sY#;nGH@>wGzL(D1eeiF%@#p&B*SPU*0*`Ct5W3r-M-Y6Uabui%q?w>hoRNo^bkY!Bs2t(diuu!Nt9Yg~MKLGcF3mk<J6-kMbJFoD<rO|gc?JCl(NC%eB_H&faK^&oB8&$7#qo?Z*<=*oamE6^uYB0#S|yLy549-Vn4GM9B^@t6Ic)OLTE1oI^_Dl3w&cbUZ;J?otWdIn9^}dh$pAGI=omsGtQl!mkj-i0lNuap=d!ZSr8ydu=bQM4O$`gIshP^^%v9@w20_6YLlg#soM&B=!3x1lX;vXwT82p`^88yDv73T3Q&Ru1JSfOEps7i);g@>p4o#VvnjaJ$IC#9u5jGT>F99Df;S10^#1I#s5hBNh6!1eWEy^^$Dl1FrmX5b5!&_{b{H9FBAGLx|>jBjACCj5u2qX%Li-4J|Mw2lvLwW#ptE>4Tj@l1B#J#eliJ-ufY<$?x%-3vZGNGg3Jsebsv(bGN@Gq1*_*`W_cPRa(<CUi?-mHWdP-*g-AkF)7$vag1t#16;KKNyBd}|+kFP*n}5xhy2W(euzmL|kh!2haj<Jrn72LyS)Qn}!2-8z&sUfH^)w73vz->GQd_N=V-%<bH-NqNSzg)`RKlz%p99G7VN!+Igs5L1ZY>EL4=4&@cFRN8n_&v-sec~9^yg1jeCUPt9kMGlAPp`vHv36CJ1B2?S3n}x2<cY#kQ+o<@n8vaAzlgTzJzE#72EjW14d0XJYITGc&RY`>xLQ@E9Fhw?HZneUJTUK71nIf5c4mW68Ek{{@lF}Mx)rFaKCZX1vC)dC6@l7wR(G*kmD7#5Dwax(YLb3#Wz`@IuM5wp7l4;M|sHfw(IAAFdC9)0gOYb)}NC%7mC^dj^4DW!&-c@eqzf%%jbr-v=%&o%8T-2-Mlck0_<vFUQ<2|VLv!Z93hb*Re6RX9Wc@%F%yRW3U8Kkwm)>}m5qs>d2nv}<QOjcG$R+eb+CdJ%DeMYo8=u&;M?qJP>OUNTt{H<>M**^GXZhUJWd@r511zzM~&X1%6(%&eT5iKUflMSW}iV+!B&LOB5N8?GeO^|dzaz)7?NPSIWh2q660UcR<meLm5ktNleAo+l?D+WP{Yew~S@LK{hqm-tQOy=gk#?8HrxRZ5sUsB8)=oyV6f?%H(XY|rKiL{c>Ru1rHB{Nrf12HOdG(W8j$oV8I>ysQcIOpaH^Nk)|H7ZA#E=P+~bIA4qT6~T(np}bT@oKyBhJ!D+SQJG%ZvUpn$;&PKEkAkG^A&BzsaA;97-v8|M5#HVo`a|Rqav3q{QZB}Z;+1PaI5^IEHrYilQyHSAF?Xug(|Yz=Cao0(&mX9lrNe@!x!49)w3tA*BZVs$JOvmlcI$B1SrK*ybygITExc*9i$S+q|Y4CqfmJgazL7nj#Jab_+tN{FxPUg1%8|X8sk7?pt}#EqMYWAKgI~MN=CE!LyN3*+3h^l-YmZ(%iPaitDLl7mu9xCm#bf}+vla5%?`8ubS<c2w38Cat}G0}3)V4xeopFt&LPdKtnAsV^`CmJ@1yf*eIGqEt2N8fqP)@~P3*alnJLBg9Bpy+o_g}m<UU@m;%{~1&-TGDbK_h4;Ct!3&8sLD1-Y{qEf(lZK`W0+M_2wR!eOhFf{;ja1YNOb#869$Bc^4c?%vY7^rbC#HU3_Ae<NyLl7a}vO94IqL~W6AG;1+KXGPx;F-&Lb`TK@_`!;;>-G-;1-oR`5%pZPG_A3u?ALU2X5i1&YZT!%w>_SXG|FG_mbZFfV4j#*QD(~=Q#fC8i+EHoJE>p8oI%#JCK320fPm4o~P*<|>Mr8;8M!5@TpK|_#R8g+@N)^JlQbcU#-@&sYg=b{MkuxASuts21M)$|41m{SZ$9ep&_=f7As_oN{J~i`=*qC|CubUhnADeBrD=kx|%$uGtXmpH_jVMa5L$*;g%X^1MvtIlOH~wrN{C+pSwGY0R&f7e(7q8=P{JB2m54-Vg0*^EBy1CFW26LHVqW`#ZAp|$MkHYvf##_a`LFkNF!{i<DP1XM{nE1&&mjS-dNdL~R?C+Gf%T2AZF*g^zH%*R@%dMI?(QT0Qbo+BN3(V#RV38u&IFH7s*U`2iYA+DRMPJKMJ6>MXwTEps<x+b>LS1EoU8+<*oN80vx0NS+oKU$ZfoZ*02Oaumgf30uGAg*CvdOZ;g1@Fp<)=!XSZSLvT$VdzdH4()Q9wp0D7Z30<F99gTV2HF_hy9iDg+yz<EGo25ULD?KM6@gp=&=)R%mK<ITEqWs608YY4MB~o|-phLqdX$C)l!iXixf#8RaEg$3tU{MmA+g(XMewG*6n0*a;!gP!T#!1^)LOyK=#9KRbTNJj=}BO|Q#yEt_WFX|Wu$NV#*AHFo<y?4#zUrWPdkpPiLbpgde`*(=K$k3iTXs5cLbbK6t3P(~#Ws#12C4-9E6SH9+Yd9Pf_huLh$rkmqqa?80q!D5*pJdbFRr%uv5-o$$GC*1h6eenC;_|`u7UOI0Jyc%WsD(NUiBd8Bs7$KfjMBDn3lClHW58k<>iEk~lmo1E&RHoEZJ2;0(q2w_G)f`*aqP{^iF^p-@EGUKAm7nG|Mm{P}IaXQuO0i-3x`c$~^Z0i?_gBx&kBhYIoG2P;^5iFq&^mL4Jb9X&0hDi1q@W?ql-D$8S8bELpr%QBT{$<WR$0O8<XTMsXnbdHz!o%X3=_>sz87N389I9C(9xJ~NTt~pOSWa466nfSk3)V}wu*7`J3P^{RU=vHTGiU@MqxeYIp9;t+A996hHnRcI9Xf8w`%yW1P2c~Zwow=oF|=T_900c)GMh@%UO#^+Jp6$rt00Az&$f$X?)L)YL{gOfu@$dW>^iF9-E9XO!>`g_8wYu_ab4L+7sU@N?V&cI<h0u>n<$|V1?Iv(ltuDNa%l!cw$t8lgrGSv1{k7o;Yb=b(370U2h&=1_RBVJ82T4F^ry#`Oji=x$=%nDu2)laM9`|G5<ldS4j=(&Y$1gT(C0Lp=es7MbiZ4?%$x*CyVXv+dLeR?BXXD<WCmiHX@EKvV3O2pUcBT$>s~Ro)XV`@h9B)vwiUU-T2l%_+C113p~!@&UPsa>y%<nA90l&Hp66yFd%AtB|}Onu5wBOB=#Cop){O&(DKutwp;kKG9;D~DiR>PSCX>2#}fXd#m(`sn`4{C5qKS}hbS@-t7W~T3)rd&pNK5+=&flo*Q_K3%X{LRs+67-tMWr-CHJ+aa9*RFlE0Oehsko<kYcq86Q-otpF3eLC@?E;Xokdy;!KpHz?Gt`)~2Fkn_N8dYNwsB*<LPa;`tWK%6YT+cT;Ih8Kqo8aO;rg-CoRGbfi-*Iw4omX`IxDj&w@-yx?*|BHAQM!H|bWxOjs)ieQeVQQ;3we-?@cS2tBu$opk^`gEa~y=OO1tKK6<6U|HcCZeHgWK=zL=50+j7<l&V@@jP+iyVi4fpVUitceB)_oyf`SxZCI<5AHc%$wi6pdo5!RP_5L^OYY;N5@7-r$?7G&Zn!C==sa$GxuEjDAsLRm}oGKh)MQjK+|+nK?T=U%<wCoUwXK-F=|#+^wfeGaeLyLr0dGdTgoE)&EH#EI^G-=RU2JUSUDjsuIIEC!B<N6sC`C+a4UuH2z=F-ENIxiU2fi6$w!nu@<^HTy<DcP5_qe9wl{AU<7iHkJh!f?w)CMYey6fcuH&*2xL|=cv+|}su~_R{gBf$<Pq^`C`{4Jx@vVLEy>wio5OPlbE%khN=Iqt7R==+0#b$)&+j$GZGtKp-qcpBwkvT^$%h%g#=IaZW-LSMmU%M2w{=nxG1oB$tJ~eaZKapQEwcm=kXNcg}uUfh8=rik<Io2J1e(&C%?;n2nhi+O+!6@fLy-$pBCeJZWwHe-?D%Umj-zm@9jX*iSrgvC-e72q64g)ShM;2NON~HC&K4Z9w-|xn^YSzFEfxoFr>X~WB@L1(b{-|;R=Na>Pmb75L@|v_j^fe1##D9mZhB9q2u3SCSwv2l!v^KbM%Cl4FX0G3mxHcq&KT<e;SZHv#dFoW<Qc6nk(8%Dp5EsP_t`!B>Nac#fmZFnIMJMlxh_FRO@W)>(DtfJGR>Y<V{Ap_ulP+J2$Z)MiH1OdK4a&J6M~-}D<j4m8SKJJ4uqE?*uxPm?*`@t3)W_SaFasEen2v0JvdkgnO<TMO6DVya5{MEZWFJjaky#2WC1RX;LU!1BxLw)K7b`Kp=QF05&3QJveXH`Uu~Mrah5AvRy<E*wU8HD@)#8v}lH*UGj+dVo1Y<?=t$b*&%r%?W#oOY4XEx_n+U+l=rN3&|Rvr^+PL8YixHPe#gB3>;I;GCYE0rg>_1@XD9eS^hjW_bc%5dApPF|wCD25U-kDwL4FwYru2rW|xK~fy@aamRl^ADB#d0>rQ`Pg1P&TM`{=8J6i)qH2yte#3XiR_!lQ_HzW(HuKB+Z~qUmi&(}w|f73i)Gski=BUCw=c-BSdQn}JMA{hF3YSYi`HX4Q|Ggq8=CkM<v~dC_v@tzVYcggUQ$OXX)H<ws5v#}d2+7_!!*9GbH>;-Awk+$yK<@<3@w&Z7Rx&pi~ZHHX-Dk#BWYt_wex!{4h#O2cP#5<d7VYe3`V%M>+OkYs&~1l=Q%9TS;l;V1%?D@cj3%r%gZ1=JK17+c8vWiphE53K6#zRvRedt7U`^GpYlNAX&I`gtytJHd&!OwmAT3S;fc;Vz7)^lXAv2_J<2HZ<G9#QLS_dqE;>^5>YtUvnMZ~M2M;YQDyrJ<H3v0KsChkV!owo2=3!RVJSNlP;IiPrl`8{-7X&XZ{8QneL4|*wGImgKaBAT6ppn7BgT@vX)(#r9xDYl72hE#6ll&_}5YhZgbnX8+`_ekAb&0REc={rz(lftc=gzHuBF04W{_Im~Lu8=*DPUrFf4-D3H)$9XFxM02W`R-rAo(M5M~+69hA0g!{BE(P3nXeJAzaO(cL28`bPZ;k!o^C#O}vwB)1JzBDzlAz58el&)Cv((P)d7x2i3h54u&$456bA+ZR|WnzeJI@V#kPqe2L;tqB%D{KG&RWmNR9P80K6<B`}&>wb9vNvW20O$EW9uQj2Z`H$mqxf8(-T+eI;c%#a~t;^~{$XU4~8n3az+<IU-2Q4{o!Qq7Rwnqh8EN%5j$nBZs5$amE~qA`YsVrR`-$Tt{obr~|Z&3HR6;`?U)8s)jjM%Zh#rYy2%_=nD9&}dI~1kZ{DC3CivzHy_n>Ap0xIn7MjR62W&Mo3Xd%^xx%!r)9{yUn7)#9#-qBr}zNQQ5R{BVQ$W#c1o}K_X`j>+8jCuJ1jQb$eQK%Rg2<*VvDk^X#WGv(l_{T2`$-Sh2+=Ly|LH@*^1{XvLB&64pE27kP}8FC+>Bdr9&)iGXs-gC<$&O?HIO05xHyH_@(1Xs-ai)wAW3Mpus>UHx78*s<kfMG5{2Pf{a)n3%9<M95Y{Mg$UXIl{Dc+~8TW29N7k>_1*yjQ1~=!cxb^#pPlFAU!uOZfxqc!XofLX&bFpA|vAlkqeqK2+%<VSPcY56XuXobmZF2u?>UP1FBa<uD)YX<Dm6`nlCm)Zs7awDnEix`Ca9Q@hQJc+wt>*)^n`rIvZM)wJr2Agq|V$p=Tj@h92d5QsBIukJcrN5kDeCO;1JsR^YgCYG&rt8@cqNqaw3sOJ)VihN7&mRu<BR(5gj<A(Tow94!@@Qd4Gyqi39hQ6##ZFF@%qK^YCCQWr_6QE+IQI<;!!Ou4X7p1CoY^Xb{sIjgFW|6Sx$)GfQX6>0TF0D}jmsT|Qf;HuTF0-cr$xf}KVEmu@I87L{vDyHd{4GNUo(Hgg@;9oc1_%B^@c~5jX(|CBRCBTDT*oEG7)4y8ErBBO$rW`s6nc^xwlIF4)6O(wc@(dqY@t>YZMIKM27`!fUKRM?4<j$UD>J#SN##^0T;)xi0d8?A*R|cO+;D>p$>#bs#mcGM7-B)WvWjWWJk$0aKg`_NVmW*(4qk0liVHjvEqo}wAevl4rw_uGR9b7>jGj(-+_6mwFN-6~^XV54}7!76qGxpo4xmH>RwX5qK`R%4nI>7%-f9d*K@7n8M($3TeWX!2t^+cP3t?Qh$apSk&{!@JI_N<08<=`^+rJBr>kBbLcSLV@L2~UbHVwCyv6TF7TfI}1+4`H7P<=p%PJE*;FqmYt=cqmP7ZoXYzXS`R^VK>#l%hwqZ(P-sKOnp2T7^hXwsHm7xJ<W4raq(hWP_$u5QP?3xS}4^Zo*@>*BZ`QXTUjJ92rXh^Bti_+uDNw+@wnmve;rsnZc23YlyOrA{B-~j(Yun9?@vyCMIZ)F#iNhu*?=kIieo<RKl1V9<i~}lWjMD=<FK=75O%x_Q==zIP1!*jwYVz1$l8on6Xoj>;xa=TS6frrWN$X-HrVYAl@)k*l3e%JXjyj3nHd&7@^o!|y?BT64&I>P3hz)}ei?63ZkOM&Xe)fuJ+P_CWi^pC2ym|^q={K0E&d^GlVVfbvOd5kt1Z=0uRPy;9X`!`Qa!z{pE@^xZUMcqZ)(EjD)FkG+MG#q!6Q<vQpBZYsMOrEX2H#1l;-wy7MGT;`lPOL*y_x0zL{K6aocsdWq(?=cxqxo=0j!EXAfi^Z!5$Y;}X^65>b79!Ed>F*REZT?c2An|AgLR@JVwr=h$rc!kc-#%TQ%X<xc*wh?DUy3a~JD9%?*<zxGETEqnA)Dwo4g@poy*iSPg#Rx%=Z?#6<Rn+i5=EZDTMfctC|SLz>HGYPxxocuFdaSZcVa}@cyYfOztUXb|~Kc@`eH$+_WJFP>8SmTq+Zn4J4TZfSMtp}AYpl9fPv!5ht5Ns)%TBg}{6!vn8{uG}UpXO!sO5(RE%ca1c?;8K;y|?l6ns0=@SVNOCwQ_0kMiet9NP)_7e%m)SpEvIH{$ryy`f;a}2D$02W3OSjh<B=OluwBNy=6Ogls){g@@6?n@uXzr%hYvZErrl}-?@lE4OI&^gqiTo17kDhR+SI2&aG10U@PL&oix7}69^N(18>&fZsbX2-Rkonq*85$VGX01Joj(tXxZ)k5Qau&6faVq#S2c#8Ha28g2L3*Fqh56DC^4q`DOFeq@uk=MSJ;ihjN1>yMO-)k&%27p_Z#R_kCDY^kETi#0&OE`rp$Zf69JB%~9_t=Xp~XD6K~xWriQ6X>mVIEWm27HjV09oCw>l7Y9F$Us1Ynee$f-l)En7cQ4<rSWlhivrjHwH(_Y;VAGiNdn58opIMlks9a2a<gRTW+*5Lj%coC%vH0r*(+X3%Hs4uC{VCRCM&(+9QdfA4;thXVoS0PQ$5(T`tto!b5c6mC`MK4~N$w{*nb}<Za(?`2dsV^U`1lQSUS7qY>^6Cqyj&(vaHdLLuDw=jb{k?6E5$!9T)OnN+DB_^xn=3Gr9ZFK-SYEFD*q1u8s+1#zYclR6-!u`Et9#TCjUBnSZPOTbM*S?nAb}(hn9Yd>kZK{ua({r9kVw&hI?fXTUJ_{A0Hh(Cbs03^r6euo4n}Ko1%+i@JIcP=|Z(N1(W9v2TYT}qc3aKE0d1%`WIeMw(@bCHYuH(HjSx&Vd=sV%dFPs<b_L)ALrwbA6JeaFWL0(P59e?q<-n>!O7OODI?6eOR<3)nWjJQlHMYYQR2<k<!c~1bq+`2T16U@R(!N##YZm|6+Ki`)bIBR1EWS8hmUat1Z46X+g7Y-TQPp}A133E2PNbW7?f`5pSvtzU|>461z#lfkbV)pZ@a@p4-@GSl2gItZW|v_RsF4P9xt&~NCiVDNEK4m+_}oXdFjD}%AS{QyzwQK)>&@VB)>xHq{+>bCpTXk6_p$nB@L)6EUYV>EUuHIC{s&i&+DeT-xxGE>!x;pPP+u$PYmiaqxxKwPztsxDR{RrTS{UFu$o1DUGpqg9)G};Gk9>$(}QzNrW|Q{x@k!25d4|a#h~P@k>auQm)=yss;2u_6<0~G|3N%?3s1JX-eF)@&#E%llWBNzh~A`79Vll?E?d7e&pU6abYjQ!>Edn69nxUtz}wuu5^0uj<W=Y8RToA^CPqd|m8E%krFrA}4~>i*+8@*xN+Z}KSdka?M7Hb^?S_R1&B~pUYYfD<R2evkj~$yD7&|5x_KSi{f9sXD#w{(2b;htCv0E3fpR~0AF~bnz#ERFSiL*=@DXEV>EZ%oE&&8WhVe@Dy3Hjpw%i2*pNB@dF*)@>kBbOWzrfb~xWc?&7FOu$bWxoA*uJW>UXNmTUh7z$;M~^I&vN82qj4RJ;*AnFK(5`jZo%^kJt@kM7#q#-Z?b;iwh>h5V+<+a%tFXhkmUbLF5Ytkyb7Ca+7sO&WZw>bB#-daW_VF%8sdC&+2hM?Ayft*)3<`C?R8rkM?C^EqNdxU!j>T%8py>dQW!M2d0*4)(M2Qyc4<3$M4cHqz0+5OtmEc>2J5PQ|9{h%DwTJ$SL^E-{6s7WM-?0t5lB-aw1=r;$JrXpM=}>oI7oo<eKGb??C0#*l4(^3swYaZGO;2jEq-QlK2n#fzel6{J7B*N;CDSjH``0+ByX5h4J}cHAuex8IBUcZinXA8s6MJ;AI!u01fbU7*!C`^f_@2we9Lff69PPCn--mH<?00_--_PUVM9U9#vzcyuLGdgWzNFky&%zxw<+Wm`KFQ-$e+9I-s<|HfUez7_9N*qZ>?B}xkmfl1jMl02L@yP-I|fh!dBnF3t4R{dt-`_BYPJDoH)Gc11MFt!MYhFxiLSbE)dd=BoNc%}fV%_iu=6}UyF|}?*(#L39yVGH%o<?U;=B%UgR_IJ$9V%ll)8jc$55(EE7gTkT`1LwQe7z3CD!mr-T{zX=);_CWRV+4LkU-V*kkl0ipnLThX^g0^Sstl=ke4Vr5<H}K*@dVaoq3Ie&--4twB9WYdc{nJqy%-?!Pm17VaxFnlItE1@40f@+h9dm+-Y7$Nl_${;~9+?qyx7E+60OF<p02_Y}^b<NTd|fquFE4*d@OKK)DjlQ>#w<xZlV|6Y*M0PcRYXE}y;`o|-GlHoTA=zD3%Z}Q=%6SRH(#q<k>`S4R4{TiVez9U*|E7k>f;Wr7pL3@PrF}&UA=RC;<J6qXsym=qt+{u!0pN3W3bX;dTZ(*Z=9}g%1Oad$bECw{<d6V-XTLw4)(4kg0=49Qh8Q_JnqMb#7ZW`#N12S<P$aE;F2Y3Oz0S15%z!#8#_G|<+qkT6!cf(h9v#sFr0NO~;_JhU&z(K$vfHyd_f<rqvw1PuB>bDb@pkL*Z2CvEh#Vq(*Gq`Pb-Um+iX`If$E?a~ZK%)*c>Oi9oH0nU34m9dOqmKE5lL?%L0OA2=fDEtza=>FWU<_a^AQzAa$OlXSOav4HCIgB9#enIMWj^YbLa&8@MSwCuIiLbi3w}%Rd?}zF&;V!zt{G<spasy^Vr}paRmyfq*$ye&A!R$HY=@NXkg^q0wnEBQNZAT0TOnmDq-<s5V3i3tPXrVKCIgB9#lIrq5@@g#P!DJTG(rLg`fdy0L3r-NfJflHI@tXnp0wjhJNZmIwOuA?M34vM;BGWv3}7rE7mx?Y2TTA=1QY@$1Bw8}fKtFhz#>2ypd3&EP~*=**yJQUXasroG4MMEe((m|9VFk(fMx<S6@9A)&<G8h5Tlmi%&7#2+$Rxbbg-@-;05po7yv#1UqBl9U>lYEZCZ3diw<bf0WCTp?FmSGlBD$}ug)TWY4@<80X=I3%BglcPj<`FEV&ykcL}neaNmjkbdqWa=|q3tNth<mC=K2&=0yfX2LoOCsaM`2TW8);-Wy>H%+Z{eaO`wmbhbGkb9Om9ad!+y8?HN?2b|r`^J3S|Z~q`Z0AOFbB1{)yy40uQ3f#KcfAzU~z28DjEhFT*4BzECllEP`nE(ERmeRgeioaOyJfa~Zn~US3R_{EnI{?CxZrj6$h~_WpN))yNPB`zQw(EkgpgzuL(7r;i6YjE||JiONeV5AhO5HSm9aQR~u-$*MhiG*VYhO|+^tMhfg<o$?vRD^v)a|l`=3f^zIzpODguC>sw!h@E0<L$$YLC&?3HZEbCl^j+e6Z=W=pP3_9nYy(Tq0jS|69F9ldD_xv|lOL)vG^RuLChh^@;PnS&itOYL-LSC#anET(g7fNgciI2kFmfI-Z0sE*(#5xSe=<pYtH#0O@<eL!vX9y}De|L6=UAkK5WRXYH!9x5h8)>FG`XkG|&VIh~>pyM3aouLf?boDq_tZ0FT`5z*{aduHDlq4~mj4;>F^zJ2NHl-!=wj&Vs`wK-c6`(5}0t{zX{yCK<mJa4;#RtMSklBQ#a#vA9Wl<jm`;;QD7DC0HKZ#`o$0*GJ6Mj#W-rvD}2i<yl?GZ?W7AjS>X5$u}%Xdg9eb^W&A^N_^bM#^V>=@+@KBb0vG8h|5^_PR^-cBmh)9P${&dH{|AkZ367#)<eIjzgk3st#FOD!8WM2*SKA9sDzJ7?Ja5L6U47;h6K~gY!5X!Sq{RU(9cc@jV5H4>EwMxSoz94)ex2;5H9gbToDmRswIs5slemHLmSAqLD4sVC}RHhd=V{21wqBBNV^>ZGsNXI3h9gYyo~bju>`5ju6bARwF-KgCmx$!(n3UaSXzoY6HFD-i%-MZozR4e!=_zGJP?JiNLI6AFQ<>M?cI`9>?_o9R2Y7=R^3GbYF^5TOXr82@cWZp$Fkh$7s|#qs5}%G^V2b0n`wY>>~WKlPHM((EXny8GOGT(A_)3^6>U98o@f%QItk`&t7u?(jFwAJ<&VfUM&jrl>#&$qs-(YY91rXmni0Rd)Cy(fj)gu?Qd6)7OD)?!@HqTrxv>|x}pVUuj0F19VHMW5A^nAk1?pzqlas9pjFyMug0Oa%5S%An`WU)SLxGT9%H7OUv+!vEqFdl61D!HA}87c@kT(Gh&m$EQ^!(Q-l4_#uK$=-bzhPDbgOanil=9O%>r8F>ZA<OB}w<?na8ht_b=yT|HatSPS!aovW+Wp+%^wwyRO<-(4Lp|f-cvXN#APjbg7Sbh*gMDnCUZGDe6c6gCHDnss`~wtPz<hMp!92q*8Q9L!E)BlZP0YkAqYE(^KT*6#4wM$Ttm#j^bYc#lJw%o{QQd3hEFA#fnEItE4rlDqM?LsH0fuO|j5GvCxNNp)bY4Ac}>46bpkX7Wz^w>_<|1k(6E}r5CM&iI~qR<_A;E52lzOL@_^@Vtz2i{1A%y62<%|iuneL`8taEJ{0ry6!X0(=7*BbkreZdq`8rFHj<v<q~QRH^G1sE14uU`={A6LyM}a&Al>?tZh@qmKk3$wbn8#L1yBt4qZsZ>F?=A!@G#QZn{@Ujow166{||z=&5z+fYWRxZ55OzVXu0!w&-n3M<~)dhC)7Cme{$ln|DUqR3wK`O{jPb^CCZape?ta*CEfdQv|kqMyFBI-og#j^<8j-s+UNW)_jtr&tSgCGQJ+~?8?6Ne(5l%sw4l0b=DAKNJXN%_H?^}KrMAHbMQi(@^e*__LpUVV+6}K1qc^8<TdX4vqT0UX=RxG>LFDIt<mW-;=RxG>dh&BlejZGI?oECkLVj)_KbOeE`;l)4kZ%Wg^lDd679Ji>9v(m*9!?$}Kpq}W9&RKL4<!!|Bj47MZ~KsMhmmi4Y3t32kj-<wIfmAoW8CY_?$7@MZs*U;'
PIXEL = 'c-rk*U2I%O6+UzC-Mzcmt-F}Tv`!(bjYW|{l6tcQLPXPGCv6j)G<KS#l+>>4*dcLjXOpZ8xe;;^Rmy`AZF!+m5f7+>rv{K(gsMpVD1AV@fE0ctP+ve%WL{j5hQ!Nv&dl7M-8dCb@Z!6f`!h4=|2t<UV^TzPH+_vl8r?H6xSIxPFVVe!Men*j2lfvSoZoj2-#78Se$VisUFQ3~b^N`5cys?#TgNXDsVRJqj!%!x=8ncgMBzSs|6p>gHjC#ypudJ^Zt~P~$KUPUelJn<Cea6PPECwG+cB_k3}ZLYJ~f4o_{ZuG;I{$a8>Xhu&PQ)=f-dSR+SgCbjE`Oa^FOA+e;MPyoF1E>rPK5n#vWmPPLEAbY*YhJ67~FqD2QffYG)g-Q9tCr$>YSfD%y2&<e`_J?%MHQt}FaIdg!f>=q`T#?byJM#$Y2GO-O&10x}oqqHH6J`@4<7TZ_?zaPqG)=^3L9l#$jt9^g9)uBdNegn}1?Bk0>}p6VF%({0>Zs1FV89il7H{-V(Vx@k8@EeAgr%feuel3=N=&DmzZRlRjAJZai(bW2S-Hz%F@zm_w12Rg4Qpn+xLnfOniZ>r;5N+Zqn`QJ?I^!53)^KiBy0zxa1Mu5;hgu9YwMBkPixJUXo(`RTWJxQbV6}s4HNbI)Ic6yk;2=shadVrC}6||p8l#xBOk+TEsb7&9I03D<~beN9OAsVKA^aa{YN5J7RaDIe#(dWVIC}a%M2pynD>2dlJa(a}8=n2|SPgz*q2abo4Jqz?Q{gmFJ-_s4%rS4Zd)KOJa-&8+R@2KnQ-$5bR5<DI(1m6$d4z2~uVKLko?hFrxweW@TrSOO0Z^A!?I_ilYj2?|nL@z|IM{h;Hjg~T9nVp%@%!SN%GOuT@X0B%`dw+I&_CU6teFeYoW#7pDBKybejW{1~jt|E(@$>Ow{N4C+d^P?{{LfrA_u<?FxvjY)xg_^u?v329a@TVI%J<~^^SkrM^XKyy;c56gm_rOY2-#aHRH~I?rBJSxi+C+3iN-&z)pC-obmCc`=g2sk*in_3rWk@ks8k(P@8JsOl9fyRiF*rO7j+{n)iO&fDkdvbidB56WvzKO1T&Y!&~rzUc-pe$RPM)db25!Y1{|WENN&%$xn;=WhEdq0F;%!W=jHu*W|mCSz@L*GLiSx$AnLA`ii-6XD>7(s&q^m0*DIHd$1WMobt=Vrn*Cgar^V04$HAP|w-&WF^GJ&%o>xeaA-5Ji+e7Bihmnl)-?H=AGUSU*O<%L8d#ptHK_;YjgEB@->;<hMN1Jz6zST1sqYKZ6YLH^}SrU7?oBYAMP=Z}-o#8BDG`?nsBngbM-e78vmL-UG;E|-4kgEEvMPYCoVg+)Q6bITtR^-Ah3u@Y<$s=|KH;AyscoR8ndYz|I(s(}g9%V!$C#6#C!vi=qfkmvfwUUF-fH+THm$9#8k!O6LO6AK4)~W2!i?dKO&O-5u@lpogJXPecbgH_6TIw$^YB9?$V}7|H{xE4wx8;$`KirK~21tCj`Yc(0L!XkTi$jq!#`<2{4AUNUY;j^`ZNojb@7m%o@dYO)?QP~6r1a9qsO&UoYQevd5eFY<tVTAutxoJ8-Gr2NzV>s)x3G}%F05jqt4l6RLN815j7hF*C83H<e%28$Hc$)Hn2BzwW^1)~t@f_f-nH7hR(t<nwfDb4a%-)U3SzQSqJ}!#nY7jC0_#(%mWrlEaYNl&mQ)0GrMxzc)5)rJ+R(?=D~v$Pfhh!oo<oy_ylQus#LLt>$pUtTsWOZa)YdjX^i@m9mr}7s5}FZ|q=}Q<o@dsBWmAdZ#cJ8QF!du}3$<4LDvTYmk!yl>v9+-D{K1v9SL9SptGK*Q*FK&4K@z}&+=bf8OSM&Wt{5cS$TJ_KuvOfxffs7z)&@#sZLrnbR4e}9t*lMb&$!br97bkBDC=g1U;8a0ZQbEwB6B*LvkWf>e48_Yw@QJd$!5cmSHVl|IO;HY(Zr$TREol8Y?5YXa7K#1fuExFxJ8jvQmH;ET{G7Wj7_qU$BU~+YwW!EF~6#d-yJXQXS?;2^86%a*;GG+fVN$TUpuYlI*}xhd593=h}dp}pAtzF?&r10oJRCW|8g1uRd@RV_C@H`)5I2gTSc3*Mdxh=(W20dZMuN@>qnRKmsu@YYwghOkkB?e#k1K%`Bj0<RGuEP?sH|}8D`(sHg4;i1E1LiF-9Hk*!LylcPV7D<|sMqu{)@4K_!oPbv}=(Sma7mu9}rOBc3Zs_VGGteSzovyw<Mlo2{&i2+oaq?cTs4N~|^<OH%0^ZW!WiNKIU9q3M#uR`z;0hPwGma|f~nD|^KXw^OeA7_#-s8gE=}mL=IPwd@G&3MUx!YO$6wV=yRn0vJr|L`f>Jm~LvkZdvc_dfDe`6t}LIIt7Z;r8R%LoB2~{%?(Rs7g@KzA%lQ)e?$r-8D|f2nAd%~2?nY5)+4qH{_JRa)9k)IDarfqc0#sG>Q-W0Cc6r)%~HlOW;wx<s^er={AVaxi(rZQ<5bX%XX$A<y^C?ahZDvK>p5MPEa!KH^Tx~eJ;15{ukCw?6UN`!_lP#AyX||1MpVCj&!YbuI6Iu7S$dAn&<UEPDLRYu$$p$rZlMS9HiDiBJcluQicV6E#xZjOztiYFfcF{tGQP%z?qNEI=M?(RVCH&yK=_>n{~Gk!jNc^q@Qicx3~d6{3{6Y#41SZ4FhR%hb{cbP=&!9J^%JY=auD}Pa6N@H)icn1leOTpI58c<S?CbnR-^l58|CVDw$6D1UuQ(O85#AZtrvTbV;*~A29}->YuFd(W#*^RwxVr=>?%Er_RJk@YS%3^$GDAG`R^O6T#6KM(<P_So$22p_%9J<v_42xGWG#lM;|3MuzTMK<$w<6+3@}j@jm1K0h2iMe*'
ICONES = '................................ ....KKKKKKKKKKKKKKKKKKKKKKKK.... ...KVVVVVVVVVVVVVVVVVVVVVVVVK... ...KVVVVVVVVVVVVVVVVVVVVVVVVK... ..KvvvvvvvvvvvKKvvvvvvvvvvvvvK.. ..KvvwvvvvKKKKPPKKKKvvvvvvwvvK.. ..KvvvvvvKKCPPPPPPPKKvvvvvvvvK.. ..KvvvvvKCCCPPPPPPPPPKvvvvvvvK.. ..KvvvvKCCCCCPPPPPPPPPKvvvvvvK.. ..KvvvKCCCCCCPPPPPPPPPPKvvvvvK.. ..KvvKKCCCCCCPPPPPPPPPPKKvvvvK.. ..KvvKCCCCCCCCKKPPPPPPPPKvvvvK.. ..KvvKCCCddCKKWWKKPPPPPPKvvvvK.. ..KvvKCCCdddKWWWWKPPPPPPKvvvvK.. ..KvKCCCCddKWWWWWWKCCCCCCKvvvK.. ..KvKCCCCddKWWWWWWKCCCCCCKvvvK.. ..KvvKCCCCCCKWWWWKCCCCCCKvvvvK.. ..KvvKCCCCCCKKWWKKCCCCCCKvvvvK.. ..KvvKCCCCCCccKKcCYYCCCCKvvvvK.. ..KvvKKCCCCcccccccYYYCCKKvvvvK.. ..KvvvKCCCccccccccCYYYCKvvvvvK.. ..KvvvvKCCcccccccccCYYYvvvvvvK.. ..KvvvvvKccccccccccCCYYYvvvvvK.. ..KvvvvvvKKccccccccKKvYYYYYvvK.. ..KvvvvvvvKKKKccKKKKvvvYYYYYvK.. ..KvvvvvvvvvvvKKvvvvvvvYYyYYvK.. ..KvvvvvvvvvvvvvvvvvvvvYYYYYvK.. ..KvuGuVuVuuuuuuuuuuuuuuYYYuvK.. ..KuuuuuuuuuuuuuuuuuuuuuuuuuuK.. ...KuuuuuuuuuuuuuuuuuuuuuuuuK... ....KKKKKKKKKKKKKKKKKKKKKKKK.... ................................'   # dessin original, 32 x 32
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
    ICONE = 'partitions'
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

#FIN TOILE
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
