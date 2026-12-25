// SPDX-License-Identifier: Apache-2.0
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <unistd.h>

#define WORKERS 6

static void on_term(int sig)
{
	(void)sig;
}

static void worker(void)
{
	struct sigaction sa = {.sa_handler = on_term};

	prctl(PR_SET_NAME, "m4-flush");
	sigemptyset(&sa.sa_mask);
	sigaction(SIGTERM, &sa, NULL);
	if (vfork() == 0) {
		for (;;)
			syscall(SYS_ppoll, NULL, 0, NULL, NULL, 0);
	}
	_exit(1);
}

static void start_worker(void)
{
	pid_t pid = fork();

	if (pid == 0)
		worker();
	if (pid < 0)
		perror("fork");
	else
		fprintf(stderr, "worker %d started\n", (int)pid);
}

int main(void)
{
	for (int i = 0; i < WORKERS; i++)
		start_worker();
	for (;;) {
		int st;
		pid_t pid = waitpid(-1, &st, 0);

		if (pid < 0) {
			if (errno != EINTR)
				sleep(1);
			continue;
		}
		fprintf(stderr, "worker %d ended\n", (int)pid);
		sleep(1);
		start_worker();
	}
}
