#!/bin/bash
# Toolbox LE CED pour Batocera - installation en une ligne :
#   curl -L https://raw.githubusercontent.com/batobox80/toolbox-ced/main/install.sh | bash
main() {
    BASE="${TOOLBOX_BASE:-https://raw.githubusercontent.com/batobox80/toolbox-ced/main}"
    PORTS="${T_RACINE:-/userdata}/roms/ports"
    F="$PORTS/Toolbox LE CED.sh"
    ok() { printf '\033[92mOK\033[0m  %s\n' "$1"; }
    non() { printf '\033[91mNON\033[0m %s\n' "$1"; rm -rf "$T"; exit 1; }
    printf '\n\033[95mToolbox LE CED\033[0m\n'
    T=$(mktemp -d) || exit 1
    [ -d "${T_RACINE:-/userdata}/roms" ] || non "Ceci n'est pas une Batocera."
    V=$({ batocera-version 2>/dev/null || cat /usr/share/batocera/batocera.version 2>/dev/null; } | awk 'NR==1{print $1}')
    python3 -c 'import pygame' >/dev/null 2>&1 || non "Cette version de Batocera est trop ancienne."
    # GitHub compte ici les telechargements (un nombre, rien sur les gens). Si ca ne marche pas, le fichier vient du depot
    S="https://github.com/batobox80/toolbox-ced/releases/download"; [ -z "$TOOLBOX_BASE" ] || S="$TOOLBOX_SORTIES"; N=Toolbox-LE-CED-nouvelle-installation.sh; [ -e "$F" ] && N=Toolbox-LE-CED.sh
    empreinte() { [ "$(sha256sum < "$T/t.sh" | cut -d' ' -f1)" = "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["toolbox"]["empreinte"])' "$T/c.json" 2>/dev/null)" ]; }
    prendre() { [ -n "$S" ] && curl -fsSL -m 120 "$S/$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["toolbox"]["compteur"].split("/")[0])' "$T/c.json")/$N" -o "$T/t.sh" && empreinte; }
    ok "Batocera ${V:-} ($(uname -m))"
    curl -fsSL -m 60 "$BASE/catalogue.json" -o "$T/c.json" && { prendre || curl -fsSL -m 120 "$BASE/Toolbox.sh" -o "$T/t.sh"; } || non "Pas d'accès à GitHub. Vérifie Internet."
    empreinte || non "Fichier abîmé ou en cours de publication. Réessaie dans quelques minutes."
    ok "Toolbox téléchargée et contrôlée"
    mkdir -p "$PORTS" && cp "$T/t.sh" "$F.nouveau" && chmod +x "$F.nouveau" && mv "$F.nouveau" "$F" || non "Écriture impossible dans $PORTS."
    rm -rf "$T"
    ok "Ajoutée dans Ports"
    if [ -z "$T_RACINE" ] && ! pgrep -f bin/[e]mulatorlauncher >/dev/null; then curl -s -m 60 http://localhost:1234/reloadgames >/dev/null && ok "Liste des jeux mise à jour"
        sleep 2; curl -s -m 8 --data-raw "$F" http://localhost:1234/launch >/dev/null && ok "Ouverture sur l'écran de la Batocera"
    fi
    printf '\nSi rien ne s\'"'"'ouvre : Ports, puis « Toolbox LE CED ».\n'
}
main "$@"
