#!/bin/sh
# RISC OS port, copyright David Sharp 2026
# Makes build/riscos/app/!YQuake2 (and a zip) from the build: run in the image after build.sh.
#   riscos/sdk.sh riscos/package.sh
set -e
cd /work
B=build/riscos
A=$B/app/!YQuake2
P=yquake2/release/quake2-riscos
rm -rf $B/app && mkdir -p $B/app
cp -r riscos/app/!YQuake2 $B/app/
# a mixed program stays an ELF, which !SharedLibs runs
$RCD_DIR/checks/check-mixed-package.sh $P "$RISCOS_DEVKIT/riscos/!MesaLibs/lib" >/dev/null
arm-riscos-gnueabihf-strip -o "$A/!RunImage,e1f" $P
cp $RISCOS_TOOLCHAIN/riscos/PThrTicker,ffa $A/ 2>/dev/null || cp $RISCOS_DEVKIT/riscos/PThrTicker,ffa $A/
cp $RISCOS_DEVKIT/LICENCES.txt "$A/Licences,fff" 2>/dev/null || true
cp yquake2/LICENSE "$A/COPYING,fff"
# USBJoystick (game pads), which Game loads if !System hasn't it, and its licence
cp riscos/usbjoystick/USBJoystick,ffa $A/
{ printf '\n\nUSBJoystick 0.26 (Richard Walker, gitlab.riscosopen.org/rwalker/usbjoystick)\n\n'; cat riscos/usbjoystick/LICENSE; } >> "$A/Licences,fff"
sh riscos/launcher/build.sh >/dev/null
cp build/launcher/Launcher,ff8 $A/
mkdir -p $A/baseq2
V=$(sed -n 's/^#define RISCOS_PORT_VERSION "\(.*\)"/\1/p' yquake2/src/backends/riscos/header/riscos.h)
python3 $RCD_DIR/package/rozip.py $B/YQuake2-riscos-$V.zip -C $B/app "!YQuake2"
ls -l $A $B/YQuake2-riscos-$V.zip
