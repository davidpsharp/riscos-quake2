# Yamagi Quake II for RISC OS

A port of [Yamagi Quake II](https://www.yamagi.org/quake2/) to RISC OS 5 on ARMv7 (Raspberry
Pi 2 and later), as the application `!YQuake2`. Work in progress: version 0.1.0-dev.

- `yquake2/`: Yamagi Quake II at upstream commit 9b5b3002 (18 Dec 2026, 8.71pre), with the RISC OS
  changes under `__riscos__`, and a RISC OS backend, `src/backends/riscos/`.
- `riscos/`: the cross-build (Docker image from riscos-quake3's: riscos-crossdev 1.11 with
  riscos-mesa's 20.3.5-28 devkit), the module linking and the application (`app/!YQuake2`).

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
(riscos-rtcw's method).

It's a riscos-crossdev mixed program, as riscos-quake3's: UnixLib is linked in; SDL 2 and
riscos-mesa's OpenGL come from Andy Youll's !MesaLibs through !SharedLibs.

## The RISC OS changes

- `src/backends/riscos/`: `modules.c` (the linked-in modules), `hunk.c` (the model hunks, zeroed
  `calloc` blocks in place of `mmap`), `time.c` (a microsecond clock from HAL counter 0;
  UnixLib's counts centiseconds), `gpu.c` (whether RISC3D has a GPU driver), `crash.c` (registers
  on a crash).
- `src/backends/unix/system.c`: the game and renderers from `modules.c`; the clock.
- `src/backends/unix/signalhandler.c`: `crash.c`'s handler in place of upstream's.
- `src/backends/unix/network.c`: no `if_nametoindex` in UnixLib.
- `src/backends/generic/misc.c`: the binary's directory is the current one (`!Run` sets it).
- `src/client/vid/vid.c`: the renderers are linked in; OpenGL 1 with a GPU, else the software
  renderer (GL on riscos-mesa in software is about 20 times slower than it).
- `src/common/frame.c`: the port's version in the log.

## Running

Put `baseq2` (the full game's pak files, or the free demo's `pak0.pak`) in `!YQuake2`. Settings,
saves and the log go there too (`-portable`). Needs !MesaLibs (20.3.5-28 or later) and
!SharedLibs in `!Boot.Resources`, and !RISC3D for the GPU. `stdout` and `stderr` go beside
`!RunImage`.

## Status (18 Dec 2026, Pi 4 `pi4-socrates`, the demo's `q2demo1.dm2` timedemo at 640x480)

| Renderer | fps |
|---|---|
| OpenGL 1 on the GPU (RISC3D, V3D) | 154 |
| Software renderer | 84 |
| OpenGL 1 on riscos-mesa in software | 4.3 |

Full screen and in a desktop window both work. Not done yet: the icon, `!Help`, Info window,
Alt+Enter window toggle, the launcher that fetches the demo, USB pads (riscospads), Pi 2/3
testing, PackMan package.

RISC OS port, copyright David Sharp 2026: the files under `riscos/` and
`yquake2/src/backends/riscos/`. Yamagi Quake II's own files keep their notices. GPL 2
(`yquake2/LICENSE`).
