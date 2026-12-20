/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * A microsecond clock. UnixLib's clock_gettime and gettimeofday count in
 * centiseconds, too coarse for Quake II's frame timing. The HAL's counter 0
 * counts down from its period to 0 once a centisecond, so the monotonic
 * centisecond count plus how far the counter has got gives microseconds.
 * Where there's no counter 0 (some emulators), it's centiseconds as before.
 * From riscos-quake3's sys_unix.c.
 */

#include <kernel.h>
#include <swis.h>

#include "../../common/header/shared.h"
#include "header/riscos.h"

static unsigned int counterRate, counterPeriod;

unsigned long long
RISCOS_Microseconds(void)
{
	unsigned int cs1, cs2, count;

	if (!counterRate)
	{
		if (_swix(OS_Hardware, _IN(0)|_INR(8,9)|_OUT(0), 0, 0, 19, &counterRate) ||
			_swix(OS_Hardware, _IN(0)|_INR(8,9)|_OUT(0), 0, 0, 20, &counterPeriod) ||
			!counterRate || !counterPeriod)
		{
			counterRate = 1;
			counterPeriod = 0;
		}
	}

	do
	{
		_swix(OS_ReadMonotonicTime, _OUT(0), &cs1);
		count = 0;

		if (counterPeriod)
		{
			_swix(OS_Hardware, _IN(0)|_INR(8,9)|_OUT(0), 0, 0, 21, &count);
		}

		_swix(OS_ReadMonotonicTime, _OUT(0), &cs2);
	} while (cs1 != cs2);

	if (!counterPeriod || count > counterPeriod)
	{
		return (unsigned long long)cs1 * 10000;
	}

	return (unsigned long long)cs1 * 10000 +
		(unsigned long long)(counterPeriod - count) * 1000000 / counterRate;
}
