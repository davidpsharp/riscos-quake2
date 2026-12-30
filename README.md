# Yamagi Quake II for RISC OS

Version 0.1.16 (30 Dec 2026): built with riscos-crossdev 1.21 (UnixLib 5.0.3.19), whose older UnixLib could damage RISC OS's module area on exit and lock the machine up later. 0.1.15 (29 Dec 2026): game pads work with USBJoystick 0.27 (now bundled) and rumble (on by default) where the pad can; wired Xbox pads have their sticks, D-pad and buttons right; USB pads without a Guide button have their buttons in the right places. Another Joystick module (such as !HID's) no longer crashes the game at start-up (Andrew Youll's fix), and the Info window links to the home page. 0.1.14 added the mission packs, Capture The Flag, and multiplayer.

A port of [Yamagi Quake II](https://www.yamagi.org/quake2/) (an enhanced Quake II engine) to
RISC OS 5 on ARMv7 (Raspberry Pi 2 and later; tuned for the Pi 4), as the application
`!YQuake2`. It draws with OpenGL 1.4 from [riscos-mesa](https://github.com/adyoull/riscos-mesa)
(Andy Youll's !MesaLibs) on the GPU through RISC3D (a Pi 4's V3D), and with
Quake II's own software renderer elsewhere, which is quicker there than OpenGL drawn by the
processor.

It plays: id's free demo (it offers to download it) and the full game (Steam or GOG), the
mission packs The Reckoning and Ground Zero, and Capture The Flag, with music from Ogg files,
multiplayer over a network (with other RISC OS machines or Quake II on other computers), in a desktop window or full screen (Alt+Return switches), with mouse and
keyboard or a USB pad. An icon-bar launcher stays on the icon bar while you play. On a Pi 4's
GPU the demo's timedemo runs at about 250 frames a second in a 640x480 window and 163 full
screen at 1280x800. A Pi 3 draws in software at about 35 at
640x480 (65 at 320x240), and a Pi 2 at 22 (42) ([Status](#status-18-dec-2026-the-demos-q2demo1dm2-timedemo-uncapped)).

Home page: https://davidsharp.com/riscos/quake2/

Contact (questions, bug reports): https://davidsharp.com/contact/, or raise an
[issue](https://github.com/davidpsharp/riscos-quake2/issues) here.

<p>
<img src="https://github.com/davidpsharp/riscos-quake2/releases/download/v0.1.13/screenshot-pi4-soldier.png" width="49%" alt="A Strogg soldier in a hall of the first level, on a Raspberry Pi 4">
<img src="https://github.com/davidpsharp/riscos-quake2/releases/download/v0.1.13/screenshot-pi4-blaster.png" width="49%" alt="The blaster's shots lighting up the first hall">
<img src="https://github.com/davidpsharp/riscos-quake2/releases/download/v0.1.13/screenshot-pi4-corridor.png" width="49%" alt="Down a corridor in the first level">
<img src="https://github.com/davidpsharp/riscos-quake2/releases/download/v0.1.13/screenshot-pi4-hall.png" width="49%" alt="The first hall of the demo">
<img src="https://github.com/davidpsharp/riscos-quake2/releases/download/v0.1.13/screenshot-pi4-desktop-window.png" width="98%" alt="Yamagi Quake II in a window on the RISC OS desktop of a Pi 4, with its icon on the icon bar">
</p>

*On a Raspberry Pi 4, RISC3D drawing on its GPU: the first level (in the demo and the full
game), and the full game's city1 in a window on the desktop, with the icon on the icon bar.*

- `yquake2/`: Yamagi Quake II at upstream commit 9b5b3002 (18 Dec 2026, 8.71pre), with the RISC OS
  changes under `__riscos__`, and a RISC OS backend, `src/backends/riscos/`.
- `xatrix/`, `rogue/`, `ctf/`: the game code of The Reckoning, Ground Zero and Capture The Flag,
  from Yamagi's repos (XATRIX_2_18, ROGUE_2_17, CTF_1_14, 18 Dec 2026); the only change, under
  `__riscos__`, is the shared random-number table in `src/shared/rand.c`.
- `riscos/`: the cross-build (Docker image from riscos-quake3's: riscos-crossdev 1.21 with
  riscos-mesa's 20.3.5-28 devkit), the module linking, the icon-bar launcher (`launcher/`) and
  the application (`app/!YQuake2`).

RISC OS port, copyright David Sharp 2026: the files under `riscos/` (except `riscos/usbjoystick`,
Richard Walker's USBJoystick, Apache-2.0) and the new files in `yquake2/src/backends/riscos/`
(`riscos_pads.*` are riscos-quake3's riscospads, zlib licence). Yamagi Quake II's own files keep
their notices, with the RISC OS changes under `__riscos__`. The port's files are under the GNU
General Public License version 2 (`LICENSE`; `yquake2/LICENSE` lists the licences of the
software Yamagi Quake II includes).

## Getting the game data

- **The demo:** run `!YQuake2` with no game data and it offers to download id's demo installer
  (`q2-314-demo-x86.exe`, 39 MB) from a mirror of id's FTP site, checks its SHA-256, shows id's
  licence, and installs the demo's `baseq2` only if you accept it. Dropping the installer on the
  icon skips the download.
- **The full game:** copy `pak0.pak` to `pak2.pak` from the game's `baseq2` folder (Steam: the
  original version's, not the rerelease folder) into `!YQuake2.baseq2`. For music, put the Ogg
  tracks in `!YQuake2.baseq2.music`: GOG's `music` folder, or Steam's `rerelease/baseq2/music`.
- **The mission packs and CTF:** copy `pak0.pak` (and `video`, for the cutscenes) from the full
  game's `xatrix` (The Reckoning), `rogue` (Ground Zero) and `ctf` folders into folders of the
  same names in `!YQuake2`, then tick the game in the icon bar menu (shaded until its data is
  there) and click the icon to play it; the window's title names the pack. Quake II (original) is
  ticked each time `!YQuake2` is run. They need the full game's `baseq2` too.

## Playing

- **Window or full screen:** it opens in a desktop window; Alt+Return switches. Options, Video
  sets the size.
- **Mouse and keyboard:** Quake II's own keys; Escape opens the menu and ` the console.
- **USB pads:** through USBJoystick (it comes with the game). Right trigger fires, left trigger
  runs, A jumps, B crouches, the shoulder buttons change weapon, X uses the item, Y shows the
  inventory. A Google Stadia Controller has been used.
- **Screenshots:** Insert or Print Screen saves a PNG in `<Choices$Write>.YQuake2.baseq2.scrnshot`
  (F12 belongs to the desktop).
- **The frame counter** is on by default; `cl_showfps 0` in the console hides it.
- **Multiplayer:** Multiplayer, Start Network Server hosts a game; Join Network Server lists the
  games on the local network, or `connect <address>` in the console joins one (UDP port 27910).
  Everyone needs the map: the demo has demo1 to demo3. Tested (0.1.14): a Pi 4 hosting deathmatch, co-op, Capture The Flag
  and a Reckoning deathmatch with a Pi 3 joining (from the list and by address); both Pis joining
  Yamagi's dedicated server on macOS; and a Mac completing the connection handshake with the Pi's
  server (protocol 34, so other Quake II 3.20-compatible servers and clients should work too).
  Not tested: a full game client on another computer joining a RISC OS server (macOS's Local
  Network privacy stopped the Mac client), and play over the internet.
- **The mission packs, tested (0.1.14, Pi 4, the Steam data):** every single-player level of The
  Reckoning (18) and Ground Zero (18, with runit2-4 and rboss) loaded and ran for about 30 s with
  god mode, all weapons and the gun firing; New Game, the cutscenes (The Reckoning's and Ground
  Zero's intros), and saving and loading. Not played through by hand: the levels' own triggers
  and the changes from one level to the next.
- **Renderer:** `vid_renderer soft` (or `gl1`) then `vid_restart` switches while it runs.
- Settings and saved games go in `<Choices$Write>.YQuake2`, so they survive an upgrade.

## Known issues

- Closing the window ends the game (the launcher stays on the icon bar): Andy's SDL can't reopen
  a hidden window yet.

## Building

```sh
docker build --platform linux/amd64 -t q2-riscos riscos/docker
riscos/sdk.sh riscos/build.sh      # -> yquake2/release/quake2-riscos (ELF, with symbols)
riscos/sdk.sh riscos/package.sh    # -> build/riscos/app/!YQuake2 and a zip
```

`riscos/riscos.mk` includes upstream's own Makefile, for its object lists and rules. RISC OS has
no `dlopen` for a program like this, so the game (`game.so`) and the renderers (`ref_gl1`,
`ref_soft`) are linked into the program: each is linked `-r`, everything but its entry point is
hidden and renamed (`riscos/link-module.sh`), and `src/backends/riscos/modules.c` hands them out
in place of `dlopen`, resetting each module's data at every load as a fresh `dlopen` would
(riscos-rtcw's method). The mission packs' and CTF's game code is built the same way by
`riscos/mod.mk` (with their own Makefiles' object lists) as modules named after their game
folders (`xatrix`, `rogue`, `ctf`); `system.c` picks the game folder's module, else baseq2's. Yamagi's
`rand.c` has a 16 MB random-number table in each copy of the game code: built with
`RISCOS_GAME_MODULE` (game code only), the games' copies use one shared table in `modules.c`
instead, as only one game runs at a time, so the program has two tables (the engine's and the
game's) as upstream does, not five. Each game still seeds it when it starts.

It's a riscos-crossdev mixed program, as riscos-quake3's: UnixLib is linked in; SDL 2 and
riscos-mesa's OpenGL come from Andy Youll's !MesaLibs through !SharedLibs.

## The RISC OS changes

- `src/backends/riscos/`: `modules.c` (the linked-in modules), `hunk.c` (the model hunks, zeroed
  `calloc` blocks in place of `mmap`), `time.c` (a microsecond clock from HAL counter 0;
  UnixLib's counts centiseconds), `gpu.c` (whether RISC3D has a GPU driver), `crash.c` (registers
  on a crash).
- `src/backends/unix/system.c`: the game (by game folder) and renderers from `modules.c`; the clock; the home
  folder from `YQuake2$Home` (Choices).
- `src/backends/riscos/disc.c`: keeps a Pi's SD card awake (it dozes after about a second idle,
  and the next read then costs 80-350 ms, a hitch whenever a sound or model loads in play): every
  0.5 s it reads 512 bytes somewhere in `pak0.pak`. `*Set YQuake2$DiscAwake 0` turns it off.
  From riscos-openq4.
- `src/backends/unix/signalhandler.c`: `crash.c`'s handler in place of upstream's.
- `src/backends/unix/network.c`: no `if_nametoindex` in UnixLib.
- `src/backends/generic/misc.c`: the binary's directory is the current one (`!Run` sets it).
- `src/client/vid/vid.c`: the renderers are linked in; OpenGL 1 with a GPU, else the software
  renderer (GL on riscos-mesa in software is about 20 times slower than it).
- `src/common/frame.c`: the port's version in the log.
- `src/common/filesystem.c`: fewer opens of files that aren't there, as each costs a millisecond
  or more on RISC OS (much more on a host file system): folders found missing are
  remembered (forgotten when the game makes one, or a map starts), names aren't retried in lower
  case, only the numbered paks that are listed are opened, and a closed file's handle on a pak is
  kept for the next file in it. A level's load went from 10.8 s to 1.1 s on a host file system.
- `src/server/sv_send.c`, `sv_main.c`, `sv_user.c`: a demo's signon (up to its `precache`) is
  sent as fast as frames go, not one message each 100 ms (0.5 s less black screen).
- `src/client/cl_screen.c`: the loading plaque while the first demo loads (upstream shows nothing),
  not with the software renderer.
- `src/common/frame.c`: the attract demo starts in the first frame, not before the main loop
  (with the software renderer, drawing or loading a map that early crashed in SpriteExtend: Pi 3).
- `src/client/refresh/soft/sw_main.c`: a 640x480 window by default, as OpenGL's (upstream 320x240).
- `src/backends/riscos/prof.c`: a sampling profiler (`riscos/prof.sh`); `Q2Prof_Mark()` marks
  stages of a run (the load's are in `cl_view.c`, `cl_main.c`, `frame.c`, `sv_init.c`) so that
  `riscos/profsym.py` can profile one stretch (`PROF_FROM`, `PROF_TO`).

## Running

Install `YQuake2` from PackMan, or unpack the release zip. `!Run` starts the launcher
(`riscos/launcher`, adapted from riscos-quake3's), which stays on the icon bar; with game data a
click on it starts the game ticked in its menu (through `Game`; arguments to `!Run` start it at
once, with them). With none, it downloads id's demo installer
(`q2-314-demo-x86.exe`, 39 MB, a zip) from a mirror of id's FTP site, checks its SHA-256, shows id's
licence, and only if it's accepted unpacks `Install/Data/baseq2` (`pak0.pak`, checked, and the
player skins) into `!YQuake2.baseq2`, then starts the game. Dropping the installer on its icon
skips the download. For the full game, put its `baseq2` files in `!YQuake2.baseq2`. Settings,
saves, screenshots and the log go in `<Choices$Write>.YQuake2.baseq2` (`!Run` sets `YQuake2$Home`
for `Sys_GetHomeDir`, and copies 0.1.3's in-app `config.cfg` and `save` there once). Needs !MesaLibs (20.3.5-28 or later) and
!SharedLibs in `!Boot.Resources`, and !RISC3D for the GPU. `stdout` and `stderr` go beside
`!RunImage`.

The icon is drawn by `riscos/tools/make_icon.py` from Yamagi's own icon (`yquake2/stuff/icon/Quake2.png`, as the Quake 4 and dhewm3 ports use their source ports' icons): its two strokes taller and bolder, polished steel, a faint orange glow. `riscos/tools/make_sprites.py` makes `!Sprites`/`!Sprites22` from it (the commands are in `make_icon.py`).

The first line of `qconsole.log` (and of `stdout`) names the exact source: the port's version, its git tag (`v<version>`; tag each release) and the upstream commit `yquake2/` came from (`RISCOS_UPSTREAM_COMMIT` in `riscos.h`; update it when merging from upstream). Default pad bindings (Yamagi has none) are given once to unbound buttons by `riscos_paddefaults` (`cl_keyboard.c`, run after the configs in `frame.c`; marked done by the archived cvar of that name; Controls' reset defaults forces it). USB game pads go through riscos-quake3's `riscospads` (`src/backends/riscos/riscos_pads.c`, polled in `IN_Update` and `IN_Controller_Init` in `sdl2.c`) and Richard Walker's USBJoystick 0.27 (`riscos/usbjoystick`, Apache-2.0, bundled; `Game` loads it unless `YQuake2$NoJoystick` is set). Screenshots are on Insert and Print Screen as PNG (`frame.c`, `menu.c`: F12 is the desktop's command line), typed &B60 by `RISCOS_SetFileType` (`vid.c`). The frame counter (`cl_showfps`) is on by default on RISC OS, in whole frames per second (`cl_main.c`, `cl_screen.c`); !Help says how to
turn it off.

## Status (18 Dec 2026, the demo's `q2demo1.dm2` timedemo, uncapped)

| Machine, renderer | Size | fps |
|---|---|---|
| Pi 4, OpenGL 1 on the GPU (RISC3D, V3D) | 640x480 window | 256 |
| Pi 4, OpenGL 1 on the GPU | 1280x800 full screen | 163 |
| Pi 4, software renderer | 640x480 window | 79 |
| Pi 3, software renderer (0.1.6) | 640x480 window | 34.5 |
| Pi 3, software renderer (0.1.6) | 640x480 full screen (mode change) | 36.3 |
| Pi 3, software renderer (0.1.6) | 320x240 window | 64.7 |
| Pi 2, software renderer | 640x480 window | 22 |
| Pi 2, software renderer | 320x240 window | 42 |
| Pi 4, OpenGL 1 on riscos-mesa in software | 640x480 | 4.3 |

The Pi's figures are 0.1.1's. Full screen is a window over the desktop (Andy's SDL hint), not a mode change. GL1's
`gl1_tilerendering` is on by default on the Pi's V3D (lightmap copies, so texture updates don't
wait for the GPU). The demo download was tested on a Pi 3. Not done yet: USB pads
(riscospads). Alt+Return (0.1.5; 0.1.1's only set `vid_fullscreen`, which the renderers apply
only at a `vid_restart`) works, also in the attract demo, where Yamagi treats every other key as
Escape (the modifiers no longer). The close icon ends the game, but the app stays on the icon bar (0.1.6): as dhewm3's, !Run
always runs the launcher, which starts the game through `Game`, takes its own icon off while the
game (with SDL's icon) runs and puts it back when it quits; a click starts the game again (from
0.1.14 the first start is a click too, so the menu's game can be chosen first).
Keeping the game itself running with its window closed is in `input/sdl2.c`
(`RISCOS_CLOSE_TO_ICONBAR`), off until !MesaLibs' SDL reopens a hidden window when its icon bar
icon is clicked (20.3.5-31 only brings an open one to the front).

RISC OS port, copyright David Sharp 2026: the files under `riscos/` and
`yquake2/src/backends/riscos/`. Yamagi Quake II's own files keep their notices. GPL 2
(`LICENSE`, and `yquake2/LICENSE` for what Yamagi Quake II includes).
