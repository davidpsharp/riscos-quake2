/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * =======================================================================
 *
 * The game (game.so), the mission packs' and CTF's game code (named by their
 * game folders: xatrix, rogue, ctf) and the renderers (ref_gl1.so,
 * ref_soft.so), linked into the program.
 *
 * RISC OS has no dlopen for a program like this, so riscos/riscos.mk links
 * each module -r into one relocatable object and riscos/link-module.sh hides
 * every symbol but its entry point, renamed <module>_GetGameAPI or
 * <module>_GetRefAPI. Its writable data goes in sections of its own
 * (q2_<module>_data and q2_<module>_bss), so that loading a module again
 * starts it from the state it had when the program started, as a fresh
 * dlopen would: the game and the renderers rely on that (statics set at first
 * use, never reset). Taken from riscos-rtcw's sys_riscos_modules.c.
 *
 * =======================================================================
 */

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "../../common/header/common.h"
#include "header/riscos.h"

#define RISCOS_MODULE_EXTERNS(m, entry) \
	extern void *m##_##entry(void); \
	extern char __start_q2_##m##_data[], __stop_q2_##m##_data[]; \
	extern char __start_q2_##m##_bss[], __stop_q2_##m##_bss[];

RISCOS_MODULE_EXTERNS(game, GetGameAPI)
RISCOS_MODULE_EXTERNS(xatrix, GetGameAPI)
RISCOS_MODULE_EXTERNS(rogue, GetGameAPI)
RISCOS_MODULE_EXTERNS(ctf, GetGameAPI)
RISCOS_MODULE_EXTERNS(ref_gl1, GetRefAPI)
RISCOS_MODULE_EXTERNS(ref_soft, GetRefAPI)

typedef struct
{
	const char *name;
	const char *entryName;
	void *entry;
	char *dataStart, *dataEnd, *bssStart, *bssEnd;
	char *initialData; /* the data as it was before the first load */
	qboolean loaded;
} riscos_module_t;

#define RISCOS_MODULE(m, entry) { #m, #entry, (void *)m##_##entry, \
	__start_q2_##m##_data, __stop_q2_##m##_data, \
	__start_q2_##m##_bss, __stop_q2_##m##_bss, NULL, false }

/* The game's random-number table (rand.c's QARY, 16 MB), shared by the linked-in
   games, as only one runs at a time; the engine keeps its own, as upstream. */
uint64_t riscos_game_qary[0x200000];

static riscos_module_t riscos_modules[] = {
	RISCOS_MODULE(game, GetGameAPI),
	RISCOS_MODULE(xatrix, GetGameAPI), /* The Reckoning */
	RISCOS_MODULE(rogue, GetGameAPI),  /* Ground Zero */
	RISCOS_MODULE(ctf, GetGameAPI),    /* Capture The Flag */
	RISCOS_MODULE(ref_gl1, GetRefAPI),
	RISCOS_MODULE(ref_soft, GetRefAPI),
};

/*
 * The module for a name or a path such as ".../ref_gl1.so"
 */
static riscos_module_t *
RISCOS_FindModule(const char *path)
{
	char base[MAX_QPATH];
	const char *slash = strrchr(path, '/');
	char *dot;
	size_t i;

	Q_strlcpy(base, slash ? slash + 1 : path, sizeof(base));
	dot = strchr(base, '.');

	if (dot)
	{
		*dot = '\0';
	}

	for (i = 0; i < sizeof(riscos_modules) / sizeof(riscos_modules[0]); i++)
	{
		if (!Q_stricmp(base, riscos_modules[i].name))
		{
			return &riscos_modules[i];
		}
	}

	return NULL;
}

qboolean
RISCOS_HasModule(const char *path)
{
	return RISCOS_FindModule(path) != NULL;
}

/*
 * Whether name (a game folder's) has game code of its own linked in
 */
qboolean
RISCOS_HasGameModule(const char *name)
{
	riscos_module_t *m = RISCOS_FindModule(name);

	return m && !strcmp(m->entryName, "GetGameAPI");
}

/*
 * Loads a module: its data as at the start, its bss zeroed.
 * Returns its entry point if sym names it, and the module as *handle.
 */
void *
RISCOS_LoadModule(const char *path, const char *sym, void **handle)
{
	riscos_module_t *m = RISCOS_FindModule(path);
	size_t dataSize;

	*handle = NULL;

	if (!m)
	{
		Com_Printf("%s: no module %s in this program\n", __func__, path);
		return NULL;
	}

	if (sym && strcmp(sym, m->entryName))
	{
		Com_Printf("%s: %s has no %s\n", __func__, m->name, sym);
		return NULL;
	}

	if (m->loaded)
	{
		Com_Error(ERR_FATAL, "%s: %s is already loaded", __func__, m->name);
	}

	dataSize = m->dataEnd - m->dataStart;

	if (!m->initialData)
	{
		/* The first load: nothing in the module has run yet. */
		m->initialData = malloc(dataSize ? dataSize : 1);

		if (!m->initialData)
		{
			Com_Error(ERR_FATAL, "%s(%s): no memory", __func__, m->name);
		}

		memcpy(m->initialData, m->dataStart, dataSize);
	}
	else
	{
		memcpy(m->dataStart, m->initialData, dataSize);
		memset(m->bssStart, 0, m->bssEnd - m->bssStart);
	}

	Com_DPrintf("%s: %s built in (%d bytes data, %d bss)\n", __func__, m->name,
		(int)dataSize, (int)(m->bssEnd - m->bssStart));

	m->loaded = true;
	*handle = m;

	return sym ? m->entry : NULL;
}

void
RISCOS_FreeModule(void *handle)
{
	riscos_module_t *m = handle;

	if (m)
	{
		m->loaded = false;
	}
}
