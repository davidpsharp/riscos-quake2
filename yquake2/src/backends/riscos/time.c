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
	static unsigned long long last;
	unsigned long long now;
	unsigned int cs, count = 0;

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

	/* two SWIs a call (each is dear where RISC OS is emulated): if the
	   centisecond ticks between them, the result is up to a centisecond
	   early, so it is never allowed to go back. That also covers emulators
	   whose counter restarts before the centisecond count goes up. From
	   riscos-quake3 0.2.16. */
	_swix(OS_ReadMonotonicTime, _OUT(0), &cs);
	now = (unsigned long long)cs * 10000;

	if (counterPeriod)
	{
		_swix(OS_Hardware, _IN(0)|_INR(8,9)|_OUT(0), 0, 0, 21, &count);

		if (count <= counterPeriod)
		{
			now += (unsigned long long)(counterPeriod - count) * 1000000 / counterRate;
		}
	}

	if (now < last)
	{
		now = last;
	}

	last = now;
	return now;
}
