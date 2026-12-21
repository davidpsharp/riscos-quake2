# RISC OS port, copyright David Sharp 2026
# Builds Yamagi Quake II for RISC OS 5 (ARMv7 with NEON: Raspberry Pi 2 and later) with
# upstream's own Makefile, which this includes for its object lists and rules:
#   make -C yquake2 -f ../riscos/riscos.mk riscos      (riscos/build.sh, in the image)
#
# RISC OS has no dlopen in a program like this, so the game (game.so) and the renderers
# (ref_gl1.so, ref_soft.so) are linked into the one program: each is linked -r into one
# object, with only its entry point left global, renamed (riscos/link-module.sh), and
# src/backends/riscos/modules.c hands them out in place of dlopen.
#
# The program is a riscos-crossdev "mixed" program, as riscos-quake3's: UnixLib is linked
# in; SDL 2 and riscos-mesa's OpenGL (OSMesa, EGL, GLU, MesaGPU) are the shared libraries
# in Andy Youll's !MesaLibs, loaded through !SharedLibs' ld-riscos/so/2.

# Upstream's settings, given here as if on the command line.
YQ2_OSTYPE := RISCOS
YQ2_ARCH := arm
CC := arm-riscos-gnueabihf-gcc
OBJCOPY := arm-riscos-gnueabihf-objcopy
READELF := arm-riscos-gnueabihf-readelf
override WITH_SDL3 := no
override WITH_CURL := no
override WITH_OPENAL := no
override WITH_RPATH := no
override WITH_EXECINFO := no
override WITH_XDG := no
DEVKIT := $(RISCOS_DEVKIT)

# NEON (with VFPv3, so Cortex-A8/A9 boards still run it), tuned for the Pi 4.
# RISC OS traps unaligned accesses; the compiler never makes them by default.
CFLAGS := -O2 -g -Wall -pipe -fomit-frame-pointer \
	-mfpu=neon -mfloat-abi=hard -mtune=cortex-a72 -fstack-clash-protection
override SDLCFLAGS := -I$(DEVKIT)/include/SDL2 -D_REENTRANT
INCLUDE := -I$(DEVKIT)/include
LDFLAGS :=
LDLIBS :=

include Makefile

# Upstream adds -march=armv6k for any arm (its minimum); keep ARMv7.
override CFLAGS := $(filter-out -march=armv6k,$(CFLAGS))

# The RISC OS backend replaces unix/shared/hunk.c (one mmap per model would be one
# dynamic area each) and adds the table of linked-in modules.
RISCOS_HUNK := src/backends/riscos/hunk.o
CLIENT_OBJS_ := $(filter-out src/backends/unix/shared/hunk.o,$(CLIENT_OBJS_)) \
	$(RISCOS_HUNK) src/backends/riscos/modules.o src/backends/riscos/time.o src/backends/riscos/crash.o src/backends/riscos/gpu.o src/backends/riscos/prof.o \
	src/backends/riscos/disc.o src/backends/riscos/riscos_pads.o
REFGL1_OBJS_ := $(filter-out src/backends/unix/shared/hunk.o,$(REFGL1_OBJS_)) $(RISCOS_HUNK)
REFSOFT_OBJS_ := $(filter-out src/backends/unix/shared/hunk.o,$(REFSOFT_OBJS_)) $(RISCOS_HUNK)

# The modules, each one object with one global entry point.
MODDIR := $(BUILDDIR)/modules
LINKMOD := OBJCOPY=$(OBJCOPY) READELF=$(READELF) sh ../riscos/link-module.sh

# The game's rand.c uses the program's one game random-number table (modules.c).
$(GAME_OBJS) : CFLAGS += -DRISCOS_GAME_MODULE

$(MODDIR)/game.o : $(GAME_OBJS)
	@echo "===> LD -r $@"
	${Q}mkdir -p $(@D)
	${Q}$(CC) -r -nostdlib $(GAME_OBJS) -o $@.r
	${Q}$(LINKMOD) game GetGameAPI $@.r $@

$(MODDIR)/ref_gl1.o : $(REFGL1_OBJS)
	@echo "===> LD -r $@"
	${Q}mkdir -p $(@D)
	${Q}$(CC) -r -nostdlib $(REFGL1_OBJS) -o $@.r
	${Q}$(LINKMOD) ref_gl1 GetRefAPI $@.r $@

$(MODDIR)/ref_soft.o : $(REFSOFT_OBJS)
	@echo "===> LD -r $@"
	${Q}mkdir -p $(@D)
	${Q}$(CC) -r -nostdlib $(REFSOFT_OBJS) -o $@.r
	${Q}$(LINKMOD) ref_soft GetRefAPI $@.r $@

# The mission packs' and CTF's game code, from Yamagi's repos (../xatrix, ../rogue,
# ../ctf), built by riscos/mod.mk with their own Makefiles' object lists.
MISSION_MODS := xatrix rogue ctf
MODULE_OBJS := $(MODDIR)/game.o $(MODDIR)/ref_gl1.o $(MODDIR)/ref_soft.o \
	$(patsubst %,$(MODDIR)/%.o,$(MISSION_MODS))

# SDL 2 and Mesa from !MesaLibs (riscos-mesa's devkit lib/shared), in riscos-quake3's
# order; zlib and the rest linked in.
MIXED_STUBS := $(shell $(CC) -print-file-name=mixed-stubs)
RISCOS_LIBS := -rdynamic -Wl,-rpath-link=$(MIXED_STUBS) \
	$(DEVKIT)/lib/shared/libSDL2.so $(DEVKIT)/lib/shared/libGLU.so \
	$(DEVKIT)/lib/shared/libEGL.so $(DEVKIT)/lib/shared/libOSMesa.so \
	$(DEVKIT)/lib/shared/libMesaGPU.so $(DEVKIT)/lib/libz.a -lm -ldl

.PHONY: riscos
riscos:
	${Q}mkdir -p $(BINDIR)
	for m in $(MISSION_MODS); do \
		$(MAKE) -C ../$$m -f ../riscos/mod.mk MOD=$$m \
			OBJS_VAR=$$(echo $$m | tr a-z A-Z)_OBJS riscos-mod || exit 1; \
	done
	$(MAKE) -f ../riscos/riscos.mk $(BINDIR)/quake2-riscos

$(BINDIR)/quake2-riscos : CFLAGS += -Wno-unused-result
$(BINDIR)/quake2-riscos : $(CLIENT_OBJS) $(MODULE_OBJS)
	@echo "===> LD $@"
	${Q}$(CC) $(LDFLAGS) $(CLIENT_OBJS) $(MODULE_OBJS) $(RISCOS_LIBS) -o $@

# Upstream's Makefile reads every module's header dependencies but the software
# renderer's: without this, a changed header leaves its objects stale.
-include $(REFSOFT_DEPS)

# SOFT_CFLAGS: extra flags for the software renderer's objects (experiments)
$(REFSOFT_OBJS) : CFLAGS += $(SOFT_CFLAGS)
