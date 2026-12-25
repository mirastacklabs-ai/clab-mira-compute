// SPDX-License-Identifier: Apache-2.0
// m1-root forks two m1-worker processes. Each worker runs one m1-leaf, waits for
// it, records how it died and starts a new one.
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <unistd.h>

#define LOG_PATH "/run/m1/reaped.log"
#define LEAF_PATH "/usr/local/bin/m1-leaf"

static void record(pid_t pid, int st)
{
	int fd = open(LOG_PATH, O_WRONLY | O_CREAT | O_APPEND, 0644);

	if (fd < 0) {
		perror(LOG_PATH);
		return;
	}
	if (dprintf(fd, "reaped pid=%d signal=%d status=%d by=%d\n", (int)pid,
		    WIFSIGNALED(st) ? WTERMSIG(st) : 0,
		    WIFEXITED(st) ? WEXITSTATUS(st) : -1, (int)getpid()) < 0 ||
	    fsync(fd) != 0)
		perror(LOG_PATH);
	close(fd);
}

static void start_leaf(void)
{
	pid_t pid = fork();

	if (pid == 0) {
		execl(LEAF_PATH, "m1-leaf", (char *)NULL);
		perror(LEAF_PATH);
		_exit(127);
	}
	if (pid < 0)
		perror("fork");
}

static void worker(void)
{
	prctl(PR_SET_NAME, "m1-worker");
	start_leaf();
	for (;;) {
		int st;
		pid_t pid = waitpid(-1, &st, 0);

		if (pid > 0)
			record(pid, st);
		else if (errno == EINTR)
			continue;
		sleep(1);
		start_leaf();
	}
}

int main(void)
{
	prctl(PR_SET_NAME, "m1-root");
	for (int i = 0; i < 2; i++) {
		pid_t pid = fork();

		if (pid == 0)
			worker();
		if (pid < 0) {
			perror("fork");
			return 1;
		}
	}
	// Reap a worker if one dies; idle when none is left.
	for (;;)
		if (wait(NULL) < 0 && errno == ECHILD)
			pause();
}
