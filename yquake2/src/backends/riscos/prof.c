/*
 * A sampling profiler for RISC OS, where gprof's profil() isn't usable.
 *
 * UnixLib switches threads from a timer every 2 centiseconds, on one core,
 * so while another thread runs the main thread is stopped and its saved
 * registers say where. A low-priority thread records the main thread's
 * saved pc each time it gets to run, then yields. That gives about 50
 * samples a second.
 *
 * Set the system variable Q2Prof to a file name before the program starts;
 * the pcs and lrs are written there, one pair a line, when it exits.
 * Q2Prof_Mark("tag") puts a line "mark tag <ms>" among them, so that a
 * stretch of the run (the map load, say) can be profiled on its own.
 *
 * RISC OS port, copyright David Sharp 2026 (from riscos-quake3). GPL 2 or later.
 */
#ifdef __riscos__

#include <pthread.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#define MAX_SAMPLES 200000

/* The start of UnixLib's struct __pthread_thread (libunixlib/incl-local/pthread.h) */
struct riscos_pthread_head
{
	int magic;
	int *saved_context;	/* struct __pthread_saved_context: r[16] first */
};

static pthread_t prof_main;
static unsigned int *prof_samples;
static volatile int prof_count;
static volatile int prof_stop;
static const char *prof_file;

#define MAX_MARKS 256
static struct { int at; unsigned int ms; const char *tag; } prof_marks[MAX_MARKS];
static int prof_nmarks;

/* tag: a string literal (kept, not copied) with no spaces */
void Q2Prof_Mark( const char *tag )
{
	struct timespec ts;

	if ( !prof_samples || prof_stop || prof_nmarks >= MAX_MARKS )
		return;
	clock_gettime( CLOCK_MONOTONIC, &ts );
	prof_marks[prof_nmarks].at = prof_count;
	prof_marks[prof_nmarks].ms = ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
	prof_marks[prof_nmarks].tag = tag;
	prof_nmarks++;
}

static void *prof_thread( void *arg )
{
	(void)arg;
	while ( !prof_stop )
	{
		struct riscos_pthread_head *head = (struct riscos_pthread_head *)prof_main;

		if ( head && head->saved_context && prof_count < MAX_SAMPLES - 1 )
			{
			prof_samples[prof_count++] = (unsigned int)head->saved_context[15];
			prof_samples[prof_count++] = (unsigned int)head->saved_context[14];
		}
		sched_yield();
	}
	return NULL;
}

static void prof_write( void )
{
	FILE *f;
	int i, m = 0;

	prof_stop = 1;
	f = fopen( prof_file, "w" );
	if ( !f )
		return;
	for ( i = 0; i + 1 < prof_count; i += 2 )
	{
		for ( ; m < prof_nmarks && prof_marks[m].at <= i; m++ )
			fprintf( f, "mark %s %u\n", prof_marks[m].tag, prof_marks[m].ms );
		fprintf( f, "%x %x\n", prof_samples[i], prof_samples[i + 1] );
	}
	for ( ; m < prof_nmarks; m++ )
		fprintf( f, "mark %s %u\n", prof_marks[m].tag, prof_marks[m].ms );
	fclose( f );
}

__attribute__((constructor)) static void prof_start( void )
{
	pthread_t thread;

	prof_file = getenv( "Q2Prof" );
	if ( !prof_file || !*prof_file )
		return;
	prof_samples = malloc( MAX_SAMPLES * sizeof( *prof_samples ) );
	if ( !prof_samples )
		return;
	prof_main = pthread_self();
	Q2Prof_Mark( "start" );
	if ( pthread_create( &thread, NULL, prof_thread, NULL ) == 0 )
		atexit( prof_write );
}

#endif
