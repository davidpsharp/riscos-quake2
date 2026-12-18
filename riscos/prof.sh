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
F='SDFS::RISCOSpi.$.code.q2.!YQuake2.q2prof'
N=$(echo "$L" | tr ' ' '_')
$RO -t $T rm "q2.!YQuake2.q2prof" >/dev/null 2>&1 || true
$RO -t $T cmd "Set Q2Prof $F" >/dev/null 2>&1
riscos/bench.sh $T "prof $L" "$@"
sleep 3
$RO -t $T get "q2.!YQuake2.q2prof" "build/prof-$N.txt" >/dev/null
$RO -t $T cmd "Unset Q2Prof" >/dev/null 2>&1 || true
riscos/sdk.sh sh -c "arm-riscos-gnueabihf-nm -n /work/$ELF" > "build/syms-$N.txt"
python3 riscos/profsym.py "build/syms-$N.txt" "build/prof-$N.txt" ${TOP:-45} | tee "build/profile-$N.txt"
