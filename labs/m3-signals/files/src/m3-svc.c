// SPDX-License-Identifier: Apache-2.0
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

#define REQUEST_MS 100
#define DRAIN_MS 1000

static volatile sig_atomic_t stopping;

static void on_term(int sig)
{
	(void)sig;
	stopping = 1;
}

static void msleep(long ms)
{
	struct timespec t = { ms / 1000, ms % 1000 * 1000000L };

	while (nanosleep(&t, &t) != 0 && errno == EINTR)
		;
}

static int write_file(const char *path, const char *key, long value)
{
	char tmp[512];
	FILE *f;

	snprintf(tmp, sizeof(tmp), "%s.tmp", path);
	f = fopen(tmp, "w");
	if (!f || fprintf(f, "%s%ld\n", key, value) < 0 || fclose(f) != 0 || rename(tmp, path) != 0) {
		perror(path);
		return -1;
	}
	return 0;
}

int main(void)
{
	const char *dir = getenv("M3_STATE");
	char pid_path[256], clean_path[256];
	long served = 0;

	if (!dir || !*dir)
		dir = "/run/m3";
	snprintf(pid_path, sizeof(pid_path), "%s/pid", dir);
	snprintf(clean_path, sizeof(clean_path), "%s/clean", dir);
	setvbuf(stdout, NULL, _IOLBF, 0);

	if (signal(SIGTERM, on_term) == SIG_IGN)
		signal(SIGTERM, SIG_IGN);

	unlink(clean_path);
	if (write_file(pid_path, "", (long)getpid()) != 0)
		return 1;
	printf("m3-svc: pid %ld serving\n", (long)getpid());

	while (!stopping) {
		msleep(REQUEST_MS);
		served++;
	}

	printf("m3-svc: SIGTERM, draining after %ld requests\n", served);
	msleep(DRAIN_MS);
	if (write_file(clean_path, "clean_exit=", 1) != 0)
		return 1;
	printf("m3-svc: clean exit\n");
	return 0;
}
