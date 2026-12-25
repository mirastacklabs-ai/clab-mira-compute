// SPDX-License-Identifier: Apache-2.0
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define PIDS_PATH "/run/m2/pids.log"
#define JOBS_PATH "/run/m2/jobs"
#define JOBS_TMP "/run/m2/jobs.tmp"
#define MAX_CHILDREN 40

static pid_t child[MAX_CHILDREN];

static int free_slot(void)
{
	for (int i = 0; i < MAX_CHILDREN; i++)
		if (child[i] == 0 || (kill(child[i], 0) != 0 && errno == ESRCH))
			return i;
	return -1;
}

static void job(void)
{
	struct timespec t;

	do {
		if (clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &t) != 0)
			return;
	} while (t.tv_sec == 0 && t.tv_nsec < 10000000);
}

static void write_jobs(unsigned long jobs)
{
	FILE *f = fopen(JOBS_TMP, "w");

	if (!f) {
		perror(JOBS_TMP);
		return;
	}
	fprintf(f, "jobs=%lu\n", jobs);
	if (fclose(f) != 0 || rename(JOBS_TMP, JOBS_PATH) != 0)
		perror(JOBS_PATH);
}

static void tick(void)
{
	struct timespec left = { .tv_sec = 0, .tv_nsec = 500000000 };

	while (nanosleep(&left, &left) != 0 && errno == EINTR)
		;
}

int main(void)
{
	unsigned long jobs = 0;
	FILE *f = fopen(PIDS_PATH, "a");

	if (!f) {
		perror(PIDS_PATH);
		return 1;
	}
	fprintf(f, "pid=%d\n", (int)getpid());
	fclose(f);

    /* TODO: setup */
	for (unsigned long n = 0;; n++) {
		int slot = free_slot();

		if (slot >= 0) {
			pid_t pid = fork();

			if (pid == 0) {
				job();
				_exit(0);
			}
			if (pid > 0) {
				child[slot] = pid;
				jobs++;
			} else {
				perror("fork");
			}
		}
		if (n % 2 == 0)
			write_jobs(jobs);
		tick();
	}
}
