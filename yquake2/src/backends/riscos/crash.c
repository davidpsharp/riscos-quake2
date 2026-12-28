/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * On a crash, writes what UnixLib knows of it to stderr (the faulting
 * address, and the context it hands a SA_SIGINFO handler), then lets
 * UnixLib's own postmortem run. UnixLib's backtrace alone stops at the
 * signal frame, and Rorth's crash dumps don't see aborts UnixLib handles.
 */

#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <kernel.h>

#include "../../common/header/shared.h"
#include "header/riscos.h"

static void
RISCOS_CrashHandler(int sig, siginfo_t *info, void *context)
{
	int i;

	fprintf(stderr, "\nRISC OS crash: signal %d", sig);

	if (info)
	{
		fprintf(stderr, ", code %d, address %p", info->si_code, info->si_addr);
	}

	fprintf(stderr, "\n");

	if (context)
	{
		const unsigned int *w = context;

		fprintf(stderr, "context %p:\n", context);

		for (i = 0; i < 24; i++)
		{
			fprintf(stderr, "  [%2d] %08x%s", i, w[i], (i % 4 == 3) ? "\n" : "");
		}
	}

	fflush(stderr);
	RISCOS_DiscKeepAwakeClose();

	/* stop any pad's rumble (riscospads' own stop needs SDL, which may be what crashed):
	   Joystick_Rumble slot,0,0 for every slot, errors ignored. Only if &43F54 is
	   USBJoystick's Joystick_Rumble: other Joystick modules (!HID's) share the chunk. */
	{
		_kernel_swi_regs r;

		memset(&r, 0, sizeof(r));
		r.r[1] = (int)"Joystick_Rumble";

		if (!_kernel_swi(0x39 /* OS_SWINumberFromString */, &r, &r) && r.r[0] == 0x43F54)
		{
			for (i = 0; i < 32; i++)
			{
				memset(&r, 0, sizeof(r));
				r.r[0] = i;
				_kernel_swi(0x43F54, &r, &r);
			}
		}
	}

	signal(sig, SIG_DFL);
	raise(sig);
}

void
RISCOS_InstallCrashHandler(void)
{
	static const int sigs[] = { SIGSEGV, SIGILL, SIGFPE, SIGBUS, SIGABRT };
	struct sigaction sa;
	size_t i;

	memset(&sa, 0, sizeof(sa));
	sa.sa_sigaction = RISCOS_CrashHandler;
	sa.sa_flags = SA_SIGINFO;
	sigemptyset(&sa.sa_mask);

	for (i = 0; i < sizeof(sigs) / sizeof(sigs[0]); i++)
	{
		sigaction(sigs[i], &sa, NULL);
	}
}
