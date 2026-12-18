#!/bin/sh
# RISC OS port, copyright David Sharp 2026
# Runs a command in the cross-build image (riscos/docker: riscos-crossdev 1.11 with
# riscos-mesa's devkit, the same image as riscos-quake3's) with the repository at /work.
#   docker build --platform linux/amd64 -t q2-riscos riscos/docker
cd "$(dirname "$0")/.."
exec docker run --rm --platform linux/amd64 -v "$PWD":/work -w /work ${Q2_IMAGE:-q2-riscos} "$@"
