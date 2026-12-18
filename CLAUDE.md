# riscos-quake2: RISC OS project

Shared RISC OS knowledge is in `~/code/riscos-kb` (read, not imported, to keep context small):
read `INDEX.md` first; `app-conventions.md` before designing any app; `testing.md` before running
on RISC OS machines/emulators (tool: Rorth, see `~/code/RORTH/docs/using-rorth.md`); and check
`reuse-catalogue.md` and `projects.md` for prior art before writing something new. The `riscos`
skill does the same. Add anything reusable you learn as a new file in `~/code/riscos-kb/lessons/`.

## This project
Goal: Yamagi Quake II on RISC OS 5 (Pi 2+), set up like riscos-quake3 (same Docker image,
mixed program with SDL/Mesa from !MesaLibs, app conventions) with riscos-rtcw's way of linking
game modules in. README.md has the build, the RISC OS changes and the status.
- Build: `riscos/sdk.sh riscos/build.sh` then `riscos/sdk.sh riscos/package.sh` (image `q2-riscos`).
- Test: `~/code/RORTH/tools/ro-run -t pi4-socrates` (app in `$.code.q2.!YQuake2`, demo pak in
  its `baseq2`). In-game keys: `type` text, `key` for Return/Escape/arrows (`key` letters are
  unreliable). Quit: Escape, Up, Return, `type y`. After any crash, restart the Pi before the
  next run. Benchmark: `+set r_vsync 0 +set vid_maxfps 999 +set cl_maxfps 999 +timedemo 1
  +demomap q2demo1.dm2`.
- Game data (id's demo) lives in `data/` (git-ignored); never commit it.
