#!/bin/sh
# A throwaway RoMac machine with Rorth, for testing this port on RISC3D (the Mac's GPU).
# From riscos-n64's tools/romac-target.sh. Its data folder is build/romac (git-ignored);
# David's own ~/Library/RoMac is only read (for !RISC3D, !MesaLibs and !SharedLibs), never
# written. Setup only copies what isn't there yet: it deletes nothing.
#
#   riscos/romac-target.sh setup    make build/romac and the ro-run target "romac-q2"
#   riscos/romac-target.sh start    start RoMac with no window (log: build/romac.log)
#   riscos/romac-target.sh stop
#   riscos/romac-target.sh status
#
# ROMAC_APP: the RoMac.app to run (default the installed /Applications/RoMac.app).
# RUNWAY_HIRES: 0 by default (RoMac 0.2.2 turns High Resolution on for Retina screens), so frame
# rates compare with earlier ones; RUNWAY_HIRES=1 to test it on.
# ROMAC_NAME: another instance (its own data folder build/<name>, target <name>, port
# ROMAC_RORTH_PORT); ROMAC_STOCK3D=1 keeps the app's own !RISC3D and !MesaLibs (as released).
# RISC OS port, copyright David Sharp 2026
set -e
repo=$(cd "$(dirname "$0")/.." && pwd)
app=${ROMAC_APP:-/Applications/RoMac.app}
res=$app/Contents/Resources
name=${ROMAC_NAME:-romac}
data=$repo/build/$name
pidf=$repo/build/$name.pid
log=$repo/build/$name.log
port=${ROMAC_RORTH_PORT:-7290}
target=${ROMAC_NAME:-romac-q2}
mine=$HOME/Library/RoMac/hd4/!Boot/Resources
rorth_zip=$(ls "$HOME"/code/RORTH/dist/Rorth-*.zip | grep -v pi1 | sort -V | tail -1)

running() { [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; }

case "$1" in
setup)
	running && { echo "stop it first"; exit 1; }
	mkdir -p "$data"
	# the disc: the app's HardDisc4 (ditto keeps extended attributes)
	[ -d "$data/hd4" ] || ditto "$res/hd4" "$data/hd4"
	# RISC3D, Mesa and the shared libraries, as on David's disc (HardDisc4 1.0.0072)
	if [ "$ROMAC_STOCK3D" = 1 ]; then mine3d='!SharedLibs'; else mine3d="!RISC3D !MesaLibs !SharedLibs"; fi
	for d in $mine3d; do
		# the app's own copy goes aside, off the disc (so nothing boots it)
		mkdir -p "$data/replaced"
		[ -d "$data/replaced/$d" ] || [ ! -d "$data/hd4/!Boot/Resources/$d" ] || \
			mv "$data/hd4/!Boot/Resources/$d" "$data/replaced/$d"
		[ -d "$data/hd4/!Boot/Resources/$d" ] || ditto "$mine/$d" "$data/hd4/!Boot/Resources/$d"
	done
	# Rorth: the newest release (0.36.2 or later: crash dumps no longer break GCC 10 programs on
	# RoMac, Rorth#28), its Config, and a PreDesk entry
	[ ! -d "$data/hd4/!Rorth" ] || { echo "build/romac already has !Rorth: set up already"; exit 1; }
	python3 -I "$HOME/code/RORTH/tools/roszip.py" "$rorth_zip" "$data/hd4" >/dev/null
	tok=$(python3 -c "import secrets; print(secrets.token_hex(12))")
	cfg=$(ls "$data/hd4/!Rorth/"Config*)
	printf 'port   %s\ntoken  %s\nallow  127.0.0.1\nname   %s\nrequirelease on\n' \
		"$port" "$tok" "$target" > "$cfg"
	pd="$data/hd4/!Boot/Choices/Boot/PreDesk"
	mkdir -p "$pd"
	printf 'Run IXFS:$.riscos.HardDisc4.!Rorth.!Run\n' > "$pd/!!!Rorth,feb"
	# SharedSoundBuffer and StreamManager (John Duffell's freeware), which SDL's RISC OS audio
	# driver needs: from David's disc, as he has them
	for m in SSBuffer StreamMan; do
		ditto "$HOME/Library/RoMac/hd4/!Boot/Resources/!System/350/Modules/$m" \
			"$data/hd4/!Boot/Resources/!System/350/Modules/$m"
	done
	mkdir -p "$data/hd4/Work"
	# the ro-run target (replacing an earlier one of the same name)
	t=$HOME/.config/ro-run/targets.toml
	cp "$t" "$t.bak-romac-q2"
	python3 -I - "$t" "$target" "$port" "$tok" <<'EOF'
import re, sys
path, name, port, tok = sys.argv[1:]
s = open(path).read()
s = re.sub(r'\n\[targets\.%s\]\n(?:(?!\n\[).)*' % re.escape(name), '', s, flags=re.S)
s = s.rstrip('\n') + f'''

[targets.{name}]
# Throwaway RoMac for riscos-quake2 (riscos/romac-target.sh), data in riscos-quake2/build
kind = "real"
host = "127.0.0.1"
port = {port}
token = "{tok}"
filenames = "long"
root = "IXFS:$.riscos.HardDisc4.Work"
'''
open(path, 'w').write(s)
EOF
	echo "set up $data; ro-run target $target on port $port"
	;;
start)
	running && { echo "already running (pid $(cat "$pidf"))"; exit 0; }
	[ -d "$data/hd4/!Rorth" ] || { echo "run setup first"; exit 1; }
	ROMAC_RESOURCES=$res ROMAC_DATA=$data ROMAC_BIN=$app/Contents/MacOS/RoMac \
	RUNWAY_NO_WINDOW=1 RUNWAY_ALLOW_UNTESTED=0 RUNWAY_HIRES=${RUNWAY_HIRES:-0} \
		nohup "$res/romac" > "$log" 2>&1 &
	echo $! > "$pidf"
	echo "started, pid $!; log $log"
	;;
stop)
	if running; then kill -TERM "$(cat "$pidf")"; sleep 2; running && kill -KILL "$(cat "$pidf")"; fi
	rm -f "$pidf"; echo stopped
	;;
status)
	running && echo "running, pid $(cat "$pidf")" || echo "not running"
	;;
*)
	sed -n 2,12p "$0"; exit 1 ;;
esac
