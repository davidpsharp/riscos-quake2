#!/bin/sh
# RISC OS port, copyright David Sharp 2026 (after riscos-rtcw's riscos/link-module.sh)
# Makes one of Quake II's loadable modules (the game, a renderer) ready to be linked
# into the program, as RISC OS has no dlopen to load it from a file:
#   riscos/link-module.sh NAME ENTRY MODULE.o OUT.o
# MODULE.o is the module linked -r. In OUT.o only ENTRY (GetGameAPI, GetRefAPI) is
# global, renamed NAME_ENTRY, so the modules' own copies of shared.c and the rest don't
# clash with each other or with the engine's. Its writable data goes in sections
# q2_NAME_data and q2_NAME_bss, which the linker brackets with __start_ and __stop_
# symbols: src/backends/riscos/modules.c puts them back as they were whenever the
# module is loaded again, as loading a fresh copy of a library would.
set -e
NAME=$1 ENTRY=$2 IN=$3 OUT=$4
OBJCOPY=${OBJCOPY:-arm-riscos-gnueabihf-objcopy}
READELF=${READELF:-arm-riscos-gnueabihf-readelf}

# Writable sections other than .data and .bss would escape the reset: refuse them.
other=$($READELF -SW "$IN" | awk '/^ *\[ *[0-9]+\]/ { sub(/^ *\[ *[0-9]+\] */, ""); if ($6 ~ /W/ && $1 != ".data" && $1 != ".bss") print $1 }')
if [ -n "$other" ]; then
  echo "link-module.sh: $IN has writable sections besides .data and .bss: $other" >&2
  exit 1
fi

$OBJCOPY -G "$ENTRY" "$IN" "$OUT.tmp"
$OBJCOPY --redefine-sym "$ENTRY=${NAME}_$ENTRY" \
  --rename-section .data=q2_${NAME}_data --rename-section .bss=q2_${NAME}_bss \
  "$OUT.tmp" "$OUT"
rm -f "$OUT.tmp"

# Every module must have both sections, or the __start_/__stop_ symbols are missing.
for s in data bss; do
  $READELF -SW "$OUT" | grep -q " q2_${NAME}_$s " || {
    echo "link-module.sh: $OUT has no q2_${NAME}_$s section" >&2; exit 1; }
done
