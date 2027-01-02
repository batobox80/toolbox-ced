# Toolbox LE CED

*[Version française](README.md)*

Eleven tools for Batocera. Install only the ones you want, using just your controller. Free, unofficial, no warranty. Tested on PC with Batocera 41 and 43.1, and on a Raspberry Pi 3 with Batocera 35.

Menus are in English or French. The language follows your Batocera; the **FR / EN** button at the top right of the Toolbox (left button on the controller) changes it for the Toolbox and all its tools. The Jukebox and RADIOS 80 player screens are still partly in French.

![The Toolbox](images/toolbox.png)

## On a real arcade cabinet (Batocera + iPixel DMD)

| ![The system’s name](images/borne/borne-game-boy.jpg) | ![Each system has its logo](images/borne/borne-nintendo-ds.jpg) | ![The game’s video, right from the list](images/borne/borne-jeu-video-menu.jpg) | ![The chosen game’s logo](images/borne/borne-jeu-logo-menu.jpg) |
|---|---|---|---|
| The system’s name | Each system has its logo | The game’s video, right from the list | The chosen game’s logo |
| ![In game: the video](images/borne/borne-jeu-video.jpg) | ![In game: the logo](images/borne/borne-jeu-logo.jpg) | ![RADIOS 80: the title scrolls](images/borne/borne-radios-80.jpg) | ![Jukebox](images/borne/borne-jukebox.jpg) |
| In game: the video | In game: the logo | RADIOS 80: the title scrolls | Jukebox |

## Install

In Batocera, open F1, Applications, Xterm (or connect over SSH from a PC), and paste this line:

```
curl -L https://raw.githubusercontent.com/batobox80/toolbox-ced/main/install.sh | bash
```

The Toolbox opens on screen by itself. Choose **Install all**, or tick only what you want. After that, it stays in **Ports**.

Without a terminal: download `Toolbox.sh`, drop it into `\\BATOCERA\share\roms\ports`, update the games list, then open Ports.

## Inside the Toolbox

Left and right: pick a tool. D-pad up: its buttons (open, reinstall, install). Start: install everything you ticked. Top button: what's new. "Install all" and the VHS effect setting (strong, light or off) are at the end of the list.

## The tools

| | |
|---|---|
| ![](images/ipixel-dmd.png) | **iPixel DMD**: an iPixel LED panel (Bluetooth) shows the game's name, video and logo, pinball scores, a sound visualizer or a copy of the screen. Tested on a 96x16 panel. |
| ![](images/radios-80.png) | **RADIOS 80**: 26 radio stations in their own system (80s, synthwave, WSQK) and the 183 stations from the 14 GTA games, sorted by game. Needs a 64-bit PC and Internet; the Chromium browser is downloaded the first time. |
| ![](images/partitions.png) | **Partitions**: checks the games partition, repairs it if needed, and reclaims unused disk space to make room for more games, without erasing them. Back up anything you don't want to lose before repairing or expanding, and don't cut the power while it works. |
| ![](images/collection.png) | **Collection**: brings together the roms, media and scraped data of several Batocera machines on a USB or network drive, without erasing anything. |
| ![](images/depannage.png) | **Troubleshooting** (`Depannage.sh`): finds what stops games from starting and repairs it. RetroArch settings cut short by a full disk, missing or unsuitable emulator, misnamed arcade games, Visual Pinball tables with no ROM or no score. On Raspberry Pi only: weak power supply and overly heavy video filter. It keeps a copy of whatever it changes, and one button undoes everything. It does not download any game or BIOS. |
| ![](images/image-iso.png) | **ISO Image**: builds an installation image of your Batocera (system, settings, tools, theme, BIOS, without the games) to put on a Ventoy stick. |
| ![](images/jukebox.png) | **Jukebox**: YouTube music videos in full screen, with your controller, in their own system. 17 styles ready to play, your own playlists added from your phone, and a retro TV: commercials, music videos, cartoons and news from the 50s to the 2010s. Needs a 64-bit PC, Internet and Chromium. |
| ![](images/neon-room.png) | **Neon Room**: a purple neon theme, with the free space shown on the SD card and a RADIO box that launches RADIOS 80. For 16:9, 5:4 and 4:3 screens. |
| ![](images/jeux-pc.png) | **PC Games** (`Jeux PC.sh`): installs your Windows games from an installer, a CD image, an archive or a folder. It finds the right program to launch, sets up the display and adds the Windows components the game asks for. No game is provided. |
| ![](images/test-config-manettes.png) | **Controller Test and Setup** (`Test et config manettes.sh`): for controllers and arcade panels (1 to 4 players, 4, 6 or 8 buttons). Each button lights up, and the tool spots a drifting stick, a stuck or double-firing button, a jammed joystick or a control that disconnects. It can also set up the buttons in Batocera, and you can go back. |
| ![](images/ajout-manettes-switch.png) | **Add Switch Controllers** (`Ajout manettes Switch.sh`): pairs official or compatible Nintendo Switch controllers over Bluetooth. |

Every downloaded file is checked before it is installed. When a tool changes, the Toolbox offers the update.

## Windows games

1. Copy your games into the `roms/windows_installers` folder of the network share, or plug in a USB drive: `.exe`, `.msi`, `.iso`, `.zip`, `.7z`, `.rar` files, or folders of games that are already installed.
2. Open **PC Games** in Ports, then "Install a game".
3. The game appears in the "Windows" system.

"Windows components" downloads Visual C++, DirectX, OpenAL and PhysX once, from the official sites; after that, the tool installs them without Internet. You need a PC (Batocera 30 or later) and a drive in a Linux format. Some games do not work under Wine, especially those with anti-cheat or CD protection. The tool uses [winetricks](https://github.com/Winetricks/winetricks) (GNU LGPL).

## Controllers and arcade panels

Open **Ports**, then **Controller Test and Setup**. To play, you need at least a d-pad or joystick, A, B, Start, Select and Hotkey. To skip a button you don't have, hold down any other button.

**Which button for Hotkey?** Select, which is handy on arcade cabinets where it also inserts coins, or a separate button (Home, Guide). Never Start: the game would close as soon as you try to pause.

**Set the buttons again**: in the tool, with "Set up the buttons", or in the Batocera menu (Start, controller settings, controller mapping).

| In game | |
|---|---|
| Hotkey + Start | Quit |
| Hotkey + B (bottom) | Emulator menu |
| Hotkey + Y (left) | Quick save |
| Hotkey + X (top) | Quick load |

Not every emulator has all of them. Source: [Batocera wiki](https://wiki.batocera.org/basic_commands).

## Add a Switch controller

1. Turn off your Switch console, or move it away.
2. Open **Ports**, then **Add Switch Controllers**.
3. On the controller, hold the small **SYNC** button for 3 to 5 seconds (at the top, near the USB port). If there isn't one: **Y + HOME**.
4. When the lights start moving, wait for the message "Controller connected". One controller at a time.

Why a tool: these controllers check the machine's Bluetooth name and disconnect if it does not contain "Nintendo". The tool names your Batocera "Nintendo Batocera", just as the Batocera developers did themselves in [this fix](https://github.com/batocera-linux/batocera.linux/pull/16199). While it searches, the iPixel panel is paused, then restarted. Some copies identify themselves as a PS4 controller ("Wireless Controller") and send a Bluetooth record that is not a controller's: the tool puts the right one in its place. Tested with Gamory controllers.

To remove it: `batocera-services disable manettes_switch`, then `bluetoothctl system-alias Batocera`.

## Uninstall

iPixel DMD, RADIOS 80, Jukebox and Neon Room: open the tool, then "Uninstall". Then delete the tool's file from `ports`.

## Credits

Thanks to the whole [**Batocera**](https://batocera.org) team and its contributors: none of this would exist without their work.

Thanks to **foclabroc** and **Timéo Cakovsky**, aka [**The Mini Cake TV**](https://theminicaketv.fr/), for the inspiration.

- GTA radio stations: [gtamusic.fun](https://gtamusic.fun), by shrikar, with their permission.
- Jukebox retro TV: [MyRetroTVs](https://www.myretrotvs.com), by Joey Cato. The site runs live behind the Jukebox screen; nothing is copied. Unofficial skin. To support the author: [buy a coffee](https://www.buymeacoffee.com/myretrotvs).
- WSQK: [wsqkfm.com](https://www.wsqkfm.com) and [wsqk.online](https://wsqk.online), fan stations.
- Other stations: [80s80s](https://www.80s80s.de), [Hotmix](https://hotmixradio.fr), [Nostalgie](https://www.nostalgie.fr), [181.fm](https://www.181.fm), [SomaFM](https://somafm.com), [Nightride FM](https://nightride.fm). The sound comes straight from them.
- Jukebox: videos play in the official YouTube player; nothing is downloaded or recorded.
- Neon Room: machine logos and photos based on [es-theme-carbon](https://github.com/fabricecaruso/es-theme-carbon) (Fabrice Caruso, after Rookervik), [ckau-book](https://github.com/CkauNui/ckau-book) (CkauNui) and [art-book-next](https://github.com/anthonycaccese/art-book-next-es-de) (Anthony Caccese), edited. Theme shared under the CC BY-NC-SA licence. <sub>Scenery made with an AI.</sub>
- Libraries and fonts: see `LICENCES.txt`.
- Made with the help of Claude.

Not affiliated with Batocera, the radio stations listed, YouTube, Netflix, Rockstar Games, Take-Two Interactive or the maker of the iPixel panels. This repository contains no games, videos or music.

The tools send no information about you. GitHub only counts how many times each file is downloaded.
