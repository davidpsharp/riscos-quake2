#!/bin/sh
# RISC OS port, copyright David Sharp 2026
# Builds Yamagi Quake II for RISC OS in the cross-build image:
#   riscos/sdk.sh riscos/build.sh [make arguments]
# -> yquake2/release/quake2 (ELF, with symbols). Objects go in yquake2/build.
set -e
cd /work/yquake2
exec make -f ../riscos/riscos.mk -j"$(nproc)" riscos "$@"
