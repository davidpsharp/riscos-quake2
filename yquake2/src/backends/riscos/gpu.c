/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * Whether OpenGL will be drawn by a GPU. riscos-mesa draws in software
 * unless RISC3D has a driver: RISC3D_Info gives its name (r3 0: none) and
 * flags (r4 bit 1: it draws in software too, as an emulator's may without a
 * host GPU). As riscos-mesa decides, RISC3D$Disable or LIBGL_ALWAYS_SOFTWARE set
 * means software. From riscos-quake3's riscos_gpu.h.
 *
 * Quake II's OpenGL renderer on riscos-mesa in software is far slower than
 * its own software renderer (a Pi 4, 640x480: 4 against 84 frames a
 * second), so without a GPU the software renderer is used (vid.c).
 */

#include <kernel.h>

#include "../../common/header/shared.h"
#include "header/riscos.h"

#define RISC3D_Info 0x5AF80
#define RISC3D_DRIVER_SOFTWARE 2

qboolean
RISCOS_HaveGPU(void)
{
	static int known = -1;
	_kernel_swi_regs regs;
	char value[8];

	if (known >= 0)
	{
		return known;
	}

	known = 0;

	if (!_kernel_getenv("RISC3D$Disable", value, sizeof(value)) ||
		!_kernel_getenv("LIBGL_ALWAYS_SOFTWARE", value, sizeof(value)))
	{
		return known;
	}

	if (_kernel_swi(RISC3D_Info, &regs, &regs))
	{
		return known; /* no RISC3D module */
	}

	known = regs.r[3] != 0 && !(regs.r[4] & RISC3D_DRIVER_SOFTWARE);
	return known;
}
