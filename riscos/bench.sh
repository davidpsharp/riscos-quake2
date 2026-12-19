#!/bin/sh
# RISC OS port, copyright David Sharp 2026 (after riscos-quake3's)
# Times the demo's q2demo1.dm2 on a RISC OS machine through Rorth's ro-run.
#   riscos/bench.sh <target> <label> [cvar value ...]
# e.g. riscos/bench.sh pi4-socrates soft-640 vid_renderer soft
# Defaults: a 640x480 desktop window, no vsync, no frame cap, sound on. The app is at
# code.q2.!YQuake2 (APP=...), with the demo's pak0.pak in baseq2. The game quits when
# the demo ends (nextdemo quit). The result line goes to bench-results.txt.
set -e
RO=${RO:-$HOME/code/RORTH/tools/ro-run}
T=$1; L=$2; shift 2
APP=${APP:-q2.!YQuake2}
LOOPS=${LOOPS:-1}   # LOOPS=N chains the demo N times: broken (the second play shows 0 frames)
D=$(mktemp -d)
[ $(($# % 2)) -eq 0 ] || { echo "bench: cvar settings must be name value pairs, got: $*" >&2; exit 2; }
{
  echo 'set vid_fullscreen 0'
  echo 'set r_mode 4'
  echo 'set r_vsync 0'
  echo 'set vid_maxfps 999'
  echo 'set cl_maxfps 999'
  while [ $# -ge 2 ]; do echo "set $1 \"$2\""; shift 2; done
  echo 'vid_restart'
  [ $LOOPS -gt 1 ] && echo 'set nextdemo "exec bench2.cfg"' || echo 'set nextdemo quit'
  echo 'timedemo 1'
  echo 'demomap q2demo1.dm2'
} > $D/bench.cfg
# a game still running would keep stdout open, and the new one would fail
if $RO -t $T tasks 2>/dev/null | grep -q YQuake2; then echo "bench: YQuake2 is still running on $T" >&2; exit 1; fi
$RO -t $T put $D/bench.cfg "$APP.baseq2.bench/cfg" >/dev/null
k=2
while [ $k -le $LOOPS ]; do
  { [ $k -lt $LOOPS ] && echo "set nextdemo \"exec bench$((k+1)).cfg\"" || echo 'set nextdemo quit'
    echo 'timedemo 1'; echo 'demomap q2demo1.dm2'; } > $D/bench$k.cfg
  $RO -t $T put $D/bench$k.cfg "$APP.baseq2.bench$k/cfg" >/dev/null
  k=$((k+1))
done
$RO -t $T rm "$APP.baseq2.config/cfg" >/dev/null 2>&1 || true
# 0.1.4 on: the settings are in Choices (Remove: no error if it isn't there)
$RO -t $T cmd 'Remove <Choices$Write>.YQuake2.baseq2.config/cfg' >/dev/null 2>&1 || true
$RO -t $T rm "$APP.stdout" >/dev/null 2>&1 || true
# V3DRender's counters (Pi 4 GPU): how many frames reached the screen (PRESENT), and time
# spent waiting for the GPU, over the whole run (start-up included)
$RO -t $T cmd 'V3DRender requests zero' >/dev/null 2>&1 || true
$RO -t $T launch "Run $APP +exec bench.cfg" >/dev/null 2>&1 || true
i=0
while [ $i -lt 120 ]; do
  sleep 5; i=$((i+1))
  $RO -t $T get "$APP.stdout" $D/stdout >/dev/null 2>&1 || true
  [ "$(grep -cE "frames, .* seconds: .* fps" $D/stdout 2>/dev/null)" -ge $LOOPS ] && break
  grep -qE "ERROR" $D/stdout 2>/dev/null && break
  $RO -t $T get "$APP.stderr" $D/stderr >/dev/null 2>&1 || true
  grep -qE "Fatal signal|RISC OS crash" $D/stderr 2>/dev/null && break
done
sleep 5
R=$(grep -E "frames, .* seconds: .* fps" $D/stdout | tail -1)
V=$($RO -t $T cmd 'V3DRender requests' 2>/dev/null | awk '/PRESENT/ {p=$2} /SYNCOBJ_WAIT/ {w=$7} /WAIT_BO/ {b=$7} /GPU busy/ {g=$NF} END { if (p != "") printf " (presents %s, GPU waits %s+%s ms, GPU busy %s)", p, w, b, g }')
R="$R$V"
G=$(sed -n "s/^Successfully loaded \(ref_[a-z0-9]*\).*/\1/p" $D/stdout | tail -1)
echo "$(date '+%Y-%m-%d %H:%M') $T $L${G:+ [$G]}: ${R:-NO RESULT}" | tee -a bench-results.txt
mkdir -p build && cp $D/stdout "build/last-stdout-$T.txt" 2>/dev/null || true
