/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * The RISC OS backend: modules linked into the program (modules.c).
 */

#ifndef RISCOS_H
#define RISCOS_H

/* The port's version (riscos/package.sh and !Help read it) */
#define RISCOS_PORT_VERSION "0.1.14"
#define RISCOS_PORT_DATE "21 Dec 2026"
/* The Yamagi Quake II commit yquake2/ is taken from (update on each merge from upstream) */
#define RISCOS_UPSTREAM_COMMIT "9b5b3002"
/* Each release is tagged v<version> here */
#define RISCOS_SOURCE "github.com/davidpsharp/riscos-quake2"
/* One line naming the exact source: the port's release (its tag) and upstream's commit */
#define RISCOS_VERSION_LINE "RISC OS port " RISCOS_PORT_VERSION " (" RISCOS_PORT_DATE "), by David Sharp; " \
	"source " RISCOS_SOURCE " tag v" RISCOS_PORT_VERSION "; Yamagi Quake II " YQ2VERSION " at upstream commit " RISCOS_UPSTREAM_COMMIT

qboolean RISCOS_HasModule(const char *path);
qboolean RISCOS_HasGameModule(const char *name);
void *RISCOS_LoadModule(const char *path, const char *sym, void **handle);
void RISCOS_FreeModule(void *handle);
unsigned long long RISCOS_Microseconds(void);
void RISCOS_InstallCrashHandler(void);
qboolean RISCOS_HaveGPU(void);
void RISCOS_DiscKeepAwake(void);
void RISCOS_DiscKeepAwakeClose(void);
void RISCOS_SetFileType(const char *path, int type);

/* The name of the mission pack or add-on a game folder holds, for the window's title (NULL for
   baseq2 and the others) */
static inline const char *RISCOS_GameTitle(const char *game)
{
	if (game == NULL) return NULL;
	if (strcmp(game, "xatrix") == 0) return "The Reckoning";
	if (strcmp(game, "rogue") == 0) return "Ground Zero";
	if (strcmp(game, "ctf") == 0) return "Capture The Flag";
	return NULL;
}

#endif
