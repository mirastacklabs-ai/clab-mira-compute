// SPDX-License-Identifier: Apache-2.0
// Supervises 6 m4-flush workers. Each worker vforks a child that never execs or
// exits, so the worker sleeps in the kernel's killable wait (state D): it uses no
// CPU and still counts in the load average. A dead worker is replaced after 1 s.
#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <sys/wait.h>
#include <unistd.h>

#define WORKERS 6

static void ignore_term(int sig)
{
	(void)sig;
}

static void worker(void)
{
	struct sigaction sa = {.sa_handler = ignore_term};

	prctl(PR_SET_NAME, "m4-flush");
	sigemptyset(&sa.sa_mask);
	sigaction(SIGTERM, &sa, NULL);
	// A handled signal does not end the wait; only a fatal one does.
	if (vfork() == 0) {
		for (;;)
			syscall(SYS_ppoll, NULL, 0, NULL, NULL, 0); // pause; arm64 has no SYS_pause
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
		fprintf(stderr, "worker %d ended, starting a new one\n", (int)pid);
		sleep(1);
		start_worker();
	}
}
