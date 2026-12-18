/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * =======================================================================
 *
 * The low level part of the Hunk_* memory system on RISC OS, in place of
 * unix/shared/hunk.c. That one maps each hunk (one per model) with mmap,
 * which in UnixLib is a dynamic area each; here a hunk is one malloc block.
 * Callers size their hunks exactly (the model loaders), so the block isn't
 * shrunk at Hunk_End: shrinking could move it. It is zeroed, as mmap's
 * pages are: the loaders rely on that (msurface_t's cachespots, in the
 * software renderer, are never set otherwise, and garbage there had it
 * draw over the stack on any run but the first after a restart).
 *
 * =======================================================================
 */

#include <stdlib.h>

#include "../../common/header/common.h"

static byte *membase;
static size_t maxhunksize;
static size_t curhunksize;

void *
Hunk_Begin(int maxsize)
{
	/* plus 32 bytes for cacheline */
	maxhunksize = maxsize + 32;
	curhunksize = 0;

	/* a header for the size, kept 32-byte aligned below it */
	membase = calloc(1, maxhunksize + 32);

	if (membase == NULL)
	{
		Sys_Error("unable to allocate %d bytes", maxsize);
	}

	*((size_t *)membase) = maxhunksize;

	return membase + 32;
}

void *
Hunk_Alloc(int size)
{
	byte *buf;

	/* round to cacheline */
	size = (size + 31) & ~31;

	if (curhunksize + size > maxhunksize)
	{
		Sys_Error("%s: overflow %d > %d",
			__func__, (int)(curhunksize + size), (int)maxhunksize);
	}

	buf = membase + 32 + curhunksize;
	curhunksize += size;
	return buf;
}

int
Hunk_End(void)
{
	return curhunksize;
}

void
Hunk_Free(void *base)
{
	if (base)
	{
		free(((byte *)base) - 32);
	}
}
