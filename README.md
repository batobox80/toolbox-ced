# Toolbox LE CED

*[English version](README.en.md)*

Onze outils pour Batocera, à installer au choix, à la manette. Gratuits, non officiels, sans garantie. Testés sur PC avec Batocera 41 et 43.1, et sur Raspberry Pi 3 avec Batocera 35.

![La Toolbox](images/toolbox.png)

## Sur une vraie borne d'arcade (Batocera + iPixel DMD)

| ![Le nom de la console](images/borne/borne-game-boy.jpg) | ![Chaque console a son logo](images/borne/borne-nintendo-ds.jpg) | ![La vidéo du jeu, dès la liste](images/borne/borne-jeu-video-menu.jpg) | ![Le logo du jeu choisi](images/borne/borne-jeu-logo-menu.jpg) |
|---|---|---|---|
| Le nom de la console | Chaque console a son logo | La vidéo du jeu, dès la liste | Le logo du jeu choisi |
| ![En jeu : la vidéo](images/borne/borne-jeu-video.jpg) | ![En jeu : le logo](images/borne/borne-jeu-logo.jpg) | ![RADIOS 80 : le titre défile](images/borne/borne-radios-80.jpg) | ![Jukebox](images/borne/borne-jukebox.jpg) |
| En jeu : la vidéo | En jeu : le logo | RADIOS 80 : le titre défile | Jukebox |

## Installer

Dans Batocera, ouvre F1, Applications, Xterm (ou connecte-toi en SSH depuis un PC), et colle cette ligne :

```
curl -L https://raw.githubusercontent.com/batobox80/toolbox-ced/main/install.sh | bash
```

La Toolbox s'ouvre toute seule sur l'écran. Choisis **Tout installer**, ou coche seulement ce que tu veux. Ensuite, elle reste dans **Ports**.

Sans terminal : télécharge `Toolbox.sh`, dépose-le dans `\\BATOCERA\share\roms\ports`, mets à jour la liste des jeux, puis ouvre Ports.

## Dans la Toolbox

Gauche et droite : choisir un outil. Croix vers le haut : ses boutons (ouvrir, réinstaller, installer). Start : installer tout ce qui est coché. Bouton du haut : les nouveautés. « Tout installer » et le réglage de l'effet VHS (fort, léger ou coupé) sont au bout de la liste. Le bouton **FR / EN**, en haut à droite (bouton de gauche de la manette), change la langue de la Toolbox et de tous ses outils.

## Les outils

| | |
|---|---|
| ![](images/ipixel-dmd.png) | **iPixel DMD** : un panneau LED iPixel (Bluetooth) affiche le nom, la vidéo et le logo du jeu, le score des flippers, un visualiseur de son ou une copie de l'écran. Testé sur un panneau 96x16. |
| ![](images/radios-80.png) | **RADIOS 80** : 26 radios dans une console (années 80, synthwave, WSQK) et les 183 stations des 14 jeux GTA, rangées par jeu. PC 64 bits et Internet nécessaires ; le navigateur Chromium est téléchargé la première fois. |
| ![](images/partitions.png) | **Partitions** : contrôle la partition des jeux, la répare si besoin, et récupère la place inutilisée du disque pour agrandir l'espace des jeux, sans les effacer. Copie ailleurs ce que tu ne veux pas perdre avant de réparer ou d'agrandir, et ne coupe pas le courant pendant l'opération. |
| ![](images/collection.png) | **Collection** : regroupe les roms, médias et scraps de plusieurs Batocera sur un disque USB ou réseau, sans rien effacer. |
| ![](images/depannage.png) | **Dépannage** : trouve ce qui empêche les jeux de démarrer et le répare. Réglages de RetroArch coupés par un disque plein, émulateur absent ou inadapté, jeux d'arcade mal nommés, tables Visual Pinball sans ROM ou sans score. Sur Raspberry Pi seulement : alimentation trop faible et filtre d'image trop lourd. Il garde une copie de ce qu'il change, et tout s'annule d'un bouton. Il ne télécharge ni jeu ni bios. |
| ![](images/image-iso.png) | **Image ISO** : fabrique une image d'installation de ta Batocera (système, réglages, outils, thème, bios, sans les jeux), à poser sur une clef Ventoy. |
| ![](images/jukebox.png) | **Jukebox** : les clips YouTube en plein écran, à la manette, dans une console à part. 17 styles prêts à écouter, tes playlists ajoutées avec ton téléphone, et une télé rétro : pubs, clips, dessins animés et infos des années 50 à 2010. PC 64 bits, Internet et Chromium nécessaires. |
| ![](images/neon-room.png) | **Neon Room** : un thème au néon violet, avec la place libre sur la carte SD et un boîtier RADIO qui lance RADIOS 80. Écrans 16/9, 5/4 et 4/3. |
| ![](images/jeux-pc.png) | **Jeux PC** : installe tes jeux Windows depuis un installateur, une image de CD, une archive ou un dossier. L'outil trouve le programme à lancer, règle l'affichage et ajoute les composants Windows demandés. Aucun jeu n'est fourni. |
| ![](images/test-config-manettes.png) | **Test et config manettes** : pour les manettes et les panels d'arcade (1 à 4 joueurs, 4, 6 ou 8 boutons). Chaque bouton s'allume, et l'outil repère un stick qui dérive, un bouton coincé ou qui appuie deux fois, un levier collé ou une commande qui se débranche. Il configure aussi les boutons dans Batocera, avec retour en arrière possible. |
| ![](images/ajout-manettes-switch.png) | **Ajout manettes Switch** : appaire en Bluetooth les manettes Nintendo Switch, officielles ou compatibles. |

Chaque fichier téléchargé est contrôlé avant d'être installé. Quand un outil change, la Toolbox propose la mise à jour.

## Jeux Windows

1. Copie tes jeux dans le dossier `roms/windows_installers` du partage réseau, ou branche un disque USB : fichiers `.exe`, `.msi`, `.iso`, `.zip`, `.7z`, `.rar`, ou dossiers de jeux déjà installés.
2. Ouvre **Jeux PC** dans Ports, puis « Installer un jeu ».
3. Le jeu apparaît dans le système « Windows ».

« Composants Windows » télécharge une seule fois Visual C++, DirectX, OpenAL et PhysX sur les sites officiels ; ensuite l'outil les installe sans internet. Il faut un PC (Batocera 30 ou plus récent) et un disque au format Linux. Certains jeux, surtout ceux avec anti-triche ou protection de CD, ne marchent pas sous Wine. L'outil utilise [winetricks](https://github.com/Winetricks/winetricks) (GNU LGPL).

## Manettes et panels d'arcade

Ouvre **Ports**, puis **Test et config manettes**. Pour jouer, il faut au minimum une croix ou un levier, A, B, Start, Select et Hotkey. Un bouton absent se passe en gardant n'importe quel bouton appuyé.

**Quel bouton pour Hotkey ?** Select, pratique en arcade où il sert aussi aux crédits, ou un bouton à part (Home, Guide). Jamais Start : le jeu se fermerait dès que tu veux faire pause.

**Refaire les boutons** : dans l'outil, avec « Configurer les boutons », ou dans le menu de Batocera (Start, réglages des manettes, configurer une manette).

| En jeu | |
|---|---|
| Hotkey + Start | Quitter |
| Hotkey + B (bas) | Menu de l'émulateur |
| Hotkey + Y (gauche) | Sauvegarde rapide |
| Hotkey + X (haut) | Chargement rapide |

Certains émulateurs ne les ont pas tous. Source : [wiki Batocera](https://wiki.batocera.org/basic_commands).

## Ajouter une manette Switch

1. Éteins ta console Switch, ou éloigne-la.
2. Ouvre **Ports**, puis **Ajout manettes Switch**.
3. Sur la manette, garde le petit bouton **SYNC** appuyé 3 à 5 secondes (en haut, près de la prise USB). S'il n'y en a pas : **Y + HOME**.
4. Quand les lumières défilent, attends le message « Manette connectée ». Une seule manette à la fois.

Pourquoi un outil : ces manettes vérifient le nom Bluetooth de la machine et se déconnectent s'il ne contient pas « Nintendo ». L'outil donne à Batocera le nom « Nintendo Batocera », comme les développeurs de Batocera l'ont fait eux-mêmes dans [cette correction](https://github.com/batocera-linux/batocera.linux/pull/16199). Pendant la recherche, le panneau iPixel est mis en pause, puis relancé. Certaines copies se présentent comme une manette PS4 (« Wireless Controller ») et envoient une fiche Bluetooth qui n'est pas celle d'une manette : l'outil range la bonne fiche à la place. Testé avec des manettes Gamory.

Pour l'enlever : `batocera-services disable manettes_switch`, puis `bluetoothctl system-alias Batocera`.

## Désinstaller

iPixel DMD, RADIOS 80, Jukebox et Neon Room : ouvre l'outil, puis Désinstaller. Ensuite, supprime le fichier de l'outil dans `ports`.

## Crédits

Merci à toute l'équipe de [**Batocera**](https://batocera.org) et à ses contributeurs : sans leur travail, rien de tout ça n'existerait.

Merci à **foclabroc** et à **Timéo Cakovsky**, alias [**The Mini Cake TV**](https://theminicaketv.fr/), pour l'inspiration.

- Radios GTA : [gtamusic.fun](https://gtamusic.fun), par shrikar, avec son accord.
- Télé rétro du Jukebox : [MyRetroTVs](https://www.myretrotvs.com), par Joey Cato. Son site fonctionne en direct, derrière l'écran du Jukebox ; rien n'est copié. Habillage non officiel. Pour le soutenir : [offrir un café](https://www.buymeacoffee.com/myretrotvs).
- WSQK : [wsqkfm.com](https://www.wsqkfm.com) et [wsqk.online](https://wsqk.online), stations de fans.
- Autres radios : [80s80s](https://www.80s80s.de), [Hotmix](https://hotmixradio.fr), [Nostalgie](https://www.nostalgie.fr), [181.fm](https://www.181.fm), [SomaFM](https://somafm.com), [Nightride FM](https://nightride.fm). Le son vient directement d'elles.
- Jukebox : les clips sont lus par le lecteur officiel de YouTube, rien n'est téléchargé ni enregistré.
- Neon Room : logos et photos des machines d'après [es-theme-carbon](https://github.com/fabricecaruso/es-theme-carbon) (Fabrice Caruso, d'après Rookervik), [ckau-book](https://github.com/CkauNui/ckau-book) (CkauNui) et [art-book-next](https://github.com/anthonycaccese/art-book-next-es-de) (Anthony Caccese), retouchés. Thème partagé sous licence CC BY-NC-SA. <sub>Décor créé avec une IA.</sub>
- Bibliothèques et polices : voir `LICENCES.txt`.
- Réalisé avec l'aide de Claude.

Aucun lien avec Batocera, les radios citées, YouTube, Netflix, Rockstar Games, Take-Two Interactive ou le fabricant des panneaux iPixel. Le dépôt ne contient aucun jeu, aucune vidéo et aucune musique.

Les outils n'envoient aucune information sur toi. GitHub compte seulement le nombre de téléchargements de chaque fichier.
