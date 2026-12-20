/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * Keeps a Pi's SD card awake while the game runs. After about a second with
 * no reads the card dozes, and the next read costs 80-350 ms: in play that's
 * every sound, model or music file loaded on first use, a visible hitch.
 * Every 0.5 s this reads 512 bytes at a random place in pak0.pak (missing
 * FileCore's cache), well under a millisecond. From riscos-openq4's
 * riscos_disc_keepawake. *Set YQuake2$DiscAwake 0 turns it off.
 */

#include <stdlib.h>
#include <kernel.h>
#include <swis.h>

#include "../../common/header/shared.h"
#include "header/riscos.h"

static int disc_handle = -1;	/* -1: not opened yet; 0: off */

/* RISC OS leaves a file opened with OS_Find open after the program quits
   (then nothing can replace it), so this runs at exit and on a crash */
void
RISCOS_DiscKeepAwakeClose(void)
{
	if (disc_handle > 0)
	{
		_swix(OS_Find, _INR(0, 1), 0, disc_handle);
	}

	disc_handle = 0;
}

/* each frame */
void
RISCOS_DiscKeepAwake(void)
{
	static unsigned int last, extent, seed = 0x9E3779B9u;
	static char buf[512];
	unsigned int now;

	if (disc_handle == 0)
	{
		return;
	}

	_swix(OS_ReadMonotonicTime, _OUT(0), &now);

	if (disc_handle > 0 && now - last < 50)
	{
		return;
	}

	last = now;

	if (disc_handle < 0)
	{
		const char *v = getenv("YQuake2$DiscAwake");
		int h = 0, size = 0;

		disc_handle = 0;

		if (v && *v == '0')
		{
			return;
		}

		/* open to read, no path, an error if it's missing or a folder */
		if (_swix(OS_Find, _INR(0, 1) | _OUT(0), 0x4F,
				"<YQuake2$Dir>.baseq2.pak0/pak", &h) || h == 0)
		{
			return;
		}

		disc_handle = h;
		atexit(RISCOS_DiscKeepAwakeClose);

		if (_swix(OS_Args, _INR(0, 1) | _OUT(2), 2, h, &size) || size < 4096)
		{
			RISCOS_DiscKeepAwakeClose();
			return;
		}

		extent = size;
	}

	seed = seed * 1103515245u + 12345u;
	_swix(OS_GBPB, _INR(0, 4), 3, disc_handle, buf, sizeof(buf),
		((seed >> 4) % (extent - sizeof(buf))) & ~511u);
}

/* Give a file written through UnixLib a RISC OS filetype (screenshots: PNG &B60) */
#include <unixlib/local.h>

void
RISCOS_SetFileType(const char *path, int type)
{
	char ro[1024];

	if (__riscosify_std(path, 0, ro, sizeof(ro), NULL))
	{
		_swix(OS_File, _INR(0, 2), 18, ro, type);
	}
}
