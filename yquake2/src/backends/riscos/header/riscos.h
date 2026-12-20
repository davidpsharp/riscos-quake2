/*
 * RISC OS port, copyright David Sharp 2026. GPL 2 or later, as Yamagi Quake II.
 *
 * The RISC OS backend: modules linked into the program (modules.c).
 */

#ifndef RISCOS_H
#define RISCOS_H

/* The port's version (riscos/package.sh and !Help read it) */
#define RISCOS_PORT_VERSION "0.1.8"
#define RISCOS_PORT_DATE "20 Dec 2026"

qboolean RISCOS_HasModule(const char *path);
void *RISCOS_LoadModule(const char *path, const char *sym, void **handle);
void RISCOS_FreeModule(void *handle);
unsigned long long RISCOS_Microseconds(void);
void RISCOS_InstallCrashHandler(void);
qboolean RISCOS_HaveGPU(void);
void RISCOS_DiscKeepAwake(void);
void RISCOS_DiscKeepAwakeClose(void);
void RISCOS_SetFileType(const char *path, int type);

#endif
