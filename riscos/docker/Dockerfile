# RISC OS port, copyright David Sharp 2026, GPL 2
# Cross-build environment for Yamagi Quake II (copied from riscos-quake3) on RISC OS 5 (ARMv7, Raspberry Pi):
# riscos-crossdev 1.21 (GCCSDK GCC 10.2, UnixLib 5.0.3.19; 1.11's UnixLib 5.0.3.7 could damage the RMA
# on exit, riscos-kb lesson 2026-12-30) with riscos-mesa's
# 20.3.5-28 devkit in place of the one it carries (20.3.5-29, kept at -28 so !MesaLibs -28 still does): Mesa OpenGL 2.1
# in software, the GPU through RISC3D (libMesaGPU for a native Pi 4), SDL 2.32,
# OpenAL Soft, zlib, static and (lib/shared) as the shared libraries of !MesaLibs.
#   docker build --platform linux/amd64 -t q2-riscos riscos/docker
FROM ghcr.io/adyoull/riscos-crossdev:1.21
ARG MESA_DEVKIT=20.3.5-28
ARG MESA_DEVKIT_SHA256=d659c4e99b91d1c6ea5da1ef51eaa7e625e965c08be9b52597eba79912b37591
RUN curl -fsSL -o /tmp/devkit.tgz \
      https://github.com/adyoull/riscos-mesa/releases/download/v$MESA_DEVKIT/riscos-mesa-devkit-$MESA_DEVKIT.tgz \
 && echo "$MESA_DEVKIT_SHA256  /tmp/devkit.tgz" | sha256sum -c - \
 && rm -rf /opt/riscos-crossdev/devkit/env \
 && mkdir /opt/riscos-crossdev/devkit/env \
 && tar xzf /tmp/devkit.tgz -C /opt/riscos-crossdev/devkit/env --strip-components=1 \
 && rm /tmp/devkit.tgz \
 && grep -q "$MESA_DEVKIT" /opt/riscos-crossdev/devkit/env/VERSION \
 && test -f /opt/riscos-crossdev/devkit/env/lib/libMesaGPU.a \
 && test -f /opt/riscos-crossdev/devkit/env/lib/shared/libOSMesa.so.8
WORKDIR /work
