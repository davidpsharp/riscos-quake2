# RISC OS port, copyright David Sharp 2026
# Builds a mission pack's or add-on's game code (Yamagi's xatrix, rogue, ctf) as one object
# to link into the program, as riscos.mk does the main game (see riscos/link-module.sh):
#   make -C xatrix -f ../riscos/mod.mk MOD=xatrix OBJS_VAR=XATRIX_OBJS riscos-mod
# -> ../yquake2/build/release/modules/xatrix.o, with only xatrix_GetGameAPI global.
# The module's name is its game folder, which src/backends/riscos/modules.c looks it up by.

YQ2_OSTYPE := RISCOS
YQ2_ARCH := arm
CC := arm-riscos-gnueabihf-gcc
OBJCOPY := arm-riscos-gnueabihf-objcopy
READELF := arm-riscos-gnueabihf-readelf

# As riscos.mk's.
CFLAGS := -O2 -g -Wall -pipe -fomit-frame-pointer \
	-mfpu=neon -mfloat-abi=hard -mtune=cortex-a72 -fstack-clash-protection
LDFLAGS :=

include Makefile

override CFLAGS := $(filter-out -march=armv6k,$(CFLAGS)) -DRISCOS_GAME_MODULE

MODOUT := ../yquake2/build/release/modules/$(MOD).o
LINKMOD := OBJCOPY=$(OBJCOPY) READELF=$(READELF) sh ../riscos/link-module.sh

.PHONY: riscos-mod
riscos-mod: $(MODOUT)

$(MODOUT) : $($(OBJS_VAR))
	@echo "===> LD -r $@"
	${Q}mkdir -p $(@D)
	${Q}$(CC) -r -nostdlib $($(OBJS_VAR)) -o $@.r
	${Q}$(LINKMOD) $(MOD) GetGameAPI $@.r $@
