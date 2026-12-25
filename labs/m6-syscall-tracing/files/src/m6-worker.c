// SPDX-License-Identifier: Apache-2.0
// Two threads take the same two mutexes in opposite order and deadlock. The
// heartbeat file they were meant to touch every second is never written.
#include <fcntl.h>
#include <pthread.h>
#include <stdio.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define HEARTBEAT "/run/m6/heartbeat"

static pthread_mutex_t m1 = PTHREAD_MUTEX_INITIALIZER;
static pthread_mutex_t m2 = PTHREAD_MUTEX_INITIALIZER;

struct order {
	pthread_mutex_t *first, *second;
};

static void beat(void)
{
	int fd = open(HEARTBEAT, O_WRONLY | O_CREAT, 0644);

	if (fd < 0)
		return;
	futimens(fd, NULL);
	close(fd);
}

static void *run(void *arg)
{
	const struct order *o = arg;
	const struct timespec hold = {.tv_nsec = 100 * 1000000};

	for (;;) {
		pthread_mutex_lock(o->first);
		// Long enough for the other thread to take its first lock.
		nanosleep(&hold, NULL);
		pthread_mutex_lock(o->second);
		beat();
		pthread_mutex_unlock(o->second);
		pthread_mutex_unlock(o->first);
		sleep(1);
	}
	return NULL;
}

int main(void)
{
	static struct order a = {&m1, &m2}, b = {&m2, &m1};
	pthread_t ta, tb;

	if (pthread_create(&ta, NULL, run, &a) != 0 || pthread_create(&tb, NULL, run, &b) != 0) {
		fputs("pthread_create failed\n", stderr);
		return 1;
	}
	pthread_join(ta, NULL);
	pthread_join(tb, NULL);
	return 0;
}
