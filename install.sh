#!/bin/bash
# Toolbox LE CED pour Batocera - installation en une ligne :
#   curl -L https://raw.githubusercontent.com/batobox80/toolbox-ced/main/install.sh | bash
main() {
    # francais si Batocera est en francais, anglais sinon
    L=$(cat "${T_RACINE:-/userdata}/system/toolbox-ced/langue" 2>/dev/null || sed -n 's/^ *system\.language *= *\([a-z][a-z]\).*/\1/p' "${T_RACINE:-/userdata}/system/batocera.conf" 2>/dev/null | head -n 1)
    [ -n "$L" ] || L=$(sed -n 's/.*name="Language" value="\([a-z][a-z]\).*/\1/p' "${T_RACINE:-/userdata}/system/configs/emulationstation/es_settings.cfg" 2>/dev/null | head -n 1)
    m() { [ "${T_LANG:-$L}" = fr ] && printf '%s' "$1" || printf '%s' "$2"; }
    BASE="${TOOLBOX_BASE:-https://raw.githubusercontent.com/batobox80/toolbox-ced/main}"
    PORTS="${T_RACINE:-/userdata}/roms/ports"
    F="$PORTS/Toolbox LE CED.sh"
    ok() { printf '\033[92mOK\033[0m  %s\n' "$1"; }
    non() { printf '\033[91m%s\033[0m %s\n' "$(m NON NO)" "$1"; rm -rf "$T"; exit 1; }
    printf '\n\033[95mToolbox LE CED\033[0m\n'
    T=$(mktemp -d) || exit 1
    [ -d "${T_RACINE:-/userdata}/roms" ] || non "$(m "Ceci n'est pas une Batocera." "This is not a Batocera.")"
    V=$({ batocera-version 2>/dev/null || cat /usr/share/batocera/batocera.version 2>/dev/null; } | awk 'NR==1{print $1}')
    python3 -c 'import pygame' >/dev/null 2>&1 || non "$(m "Cette version de Batocera est trop ancienne." "This version of Batocera is too old.")"
    # GitHub compte ici les telechargements (un nombre, rien sur les gens). Si ca ne marche pas, le fichier vient du depot
    S="https://github.com/batobox80/toolbox-ced/releases/download"; [ -z "$TOOLBOX_BASE" ] || S="$TOOLBOX_SORTIES"; N=Toolbox-LE-CED-nouvelle-installation.sh; [ -e "$F" ] && N=Toolbox-LE-CED.sh
    empreinte() { [ "$(sha256sum < "$T/t.sh" | cut -d' ' -f1)" = "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["toolbox"]["empreinte"])' "$T/c.json" 2>/dev/null)" ]; }
    prendre() { [ -n "$S" ] && curl -fsSL -m 120 "$S/$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["toolbox"]["compteur"].split("/")[0])' "$T/c.json")/$N" -o "$T/t.sh" && empreinte; }
    ok "Batocera ${V:-} ($(uname -m))"
    curl -fsSL -m 60 "$BASE/catalogue.json" -o "$T/c.json" && { prendre || curl -fsSL -m 120 "$BASE/Toolbox.sh" -o "$T/t.sh"; } || non "$(m "Pas d'accès à GitHub. Vérifie Internet." "Cannot reach GitHub. Check your Internet connection.")"
    empreinte || non "$(m "Fichier abîmé ou en cours de publication. Réessaie dans quelques minutes." "File damaged or still being published. Try again in a few minutes.")"
    ok "$(m "Toolbox téléchargée et contrôlée" "Toolbox downloaded and checked")"
    mkdir -p "$PORTS" && cp "$T/t.sh" "$F.nouveau" && chmod +x "$F.nouveau" && mv "$F.nouveau" "$F" || non "$(m "Écriture impossible dans $PORTS." "Cannot write to $PORTS.")"
    rm -rf "$T"
    ok "$(m "Ajoutée dans Ports" "Added to Ports")"
    if [ -z "$T_RACINE" ] && ! pgrep -f bin/[e]mulatorlauncher >/dev/null; then curl -s -m 60 http://localhost:1234/reloadgames >/dev/null && ok "$(m "Liste des jeux mise à jour" "Games list updated")"
        sleep 2; curl -s -m 8 --data-raw "$F" http://localhost:1234/launch >/dev/null && ok "$(m "Ouverture sur l'écran de la Batocera" "Opening on the Batocera screen")"
    fi
    printf '\n%s\n' "$(m "Si rien ne s'ouvre : Ports, puis « Toolbox LE CED »." 'If nothing opens: Ports, then "Toolbox LE CED".')"
}
main "$@"
