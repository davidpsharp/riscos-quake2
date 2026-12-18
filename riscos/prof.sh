#!/bin/sh
# RISC OS port, copyright David Sharp 2026, GPL 2 (from riscos-quake3)
# Profiles the benchmark demo on a RISC OS machine with the Q2Prof sampler
# (yquake2/src/backends/riscos/prof.c), and prints the flat profile.
#   riscos/prof.sh <target> <unstripped ELF> <label> [cvar settings...]
# The RunImage on the machine must be the ELF's. Output: build/prof-<label>.txt
# (the pcs) and the top of riscos/profsym.py's profile.
set -e
RO=${RO:-$HOME/code/RORTH/tools/ro-run}
T=$1; ELF=$2; L=$3; shift 3
# the sample file, as a RISC OS path: the target's root (targets.toml) and the app
ROOT=$(python3 -I -c 'import sys,tomllib; print(tomllib.load(open(sys.argv[1],"rb"))["targets"][sys.argv[2]].get("root","SDFS::RISCOSpi.$.code"))' "$HOME/.config/ro-run/targets.toml" "$T")
F="$ROOT.q2.!YQuake2.q2prof"
N=$(echo "$L" | tr ' ' '_')
$RO -t $T rm "q2.!YQuake2.q2prof" >/dev/null 2>&1 || true
$RO -t $T cmd "Set Q2Prof $F" >/dev/null 2>&1
# RUNS=n plays the demo n times (separate runs: chaining demos in one run doesn't work),
# for more samples (about 50 a second)
: > "build/prof-$N.txt"
r=0
while [ $r -lt ${RUNS:-1} ]; do
  riscos/bench.sh $T "prof $L" "$@"
  sleep 3
  $RO -t $T get "q2.!YQuake2.q2prof" "build/prof-$N.part" >/dev/null
  cat "build/prof-$N.part" >> "build/prof-$N.txt"
  $RO -t $T rm "q2.!YQuake2.q2prof" >/dev/null 2>&1 || true
  r=$((r+1))
done
$RO -t $T cmd "Unset Q2Prof" >/dev/null 2>&1 || true
# where the shared libraries (SDL, Mesa) are, and their exported symbols, to name samples in them
$RO -t $T cmd "SOMStatus libraries" > "build/som-$N.txt" 2>/dev/null || true
riscos/sdk.sh sh -c 'for l in libSDL2-2.0.so.0 libGLU.so.1 libEGL.so.1 libOSMesa.so.8 libMesaGPU.so.1; do echo "== $l"; arm-riscos-gnueabihf-nm -D -n --defined-only $RISCOS_DEVKIT/lib/shared/$l 2>/dev/null; done' > "build/libsyms-$N.txt"
riscos/sdk.sh sh -c "arm-riscos-gnueabihf-nm -n /work/$ELF" > "build/syms-$N.txt"
python3 riscos/profsym.py "build/syms-$N.txt" "build/prof-$N.txt" ${TOP:-45} "build/som-$N.txt" "build/libsyms-$N.txt" | tee "build/profile-$N.txt"
