// SPDX-License-Identifier: Apache-2.0
// m6-worker: a small two-thread worker with a heartbeat file.
#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define HEARTBEAT "/run/m6/heartbeat"

static pthread_mutex_t m1 = PTHREAD_MUTEX_INITIALIZER;
static pthread_mutex_t m2 = PTHREAD_MUTEX_INITIALIZER;
static sem_t started[2];

struct order {
	pthread_mutex_t *first, *second;
	int self;
};

static void beat(void)
{
	int fd = open(HEARTBEAT, O_WRONLY | O_CREAT, 0644);

	if (fd < 0)
		return;
	futimens(fd, NULL);
	close(fd);
}

// Tells the other thread this one has started, then waits up to 2 s for it.
static void rendezvous(int self)
{
	struct timespec deadline;

	sem_post(&started[self]);
	clock_gettime(CLOCK_REALTIME, &deadline);
	deadline.tv_sec += 2;
	while (sem_timedwait(&started[1 - self], &deadline) != 0 && errno == EINTR)
		;
}

static void *run(void *arg)
{
	const struct order *o = arg;
	const struct timespec hold = {.tv_nsec = 100 * 1000000};

	for (;;) {
		pthread_mutex_lock(o->first);
		rendezvous(o->self);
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
	static struct order a = {&m1, &m2, 0}, b = {&m2, &m1, 1};
	pthread_t ta, tb;

	if (sem_init(&started[0], 0, 0) != 0 || sem_init(&started[1], 0, 0) != 0) {
		fputs("sem_init failed\n", stderr);
		return 1;
	}
	if (pthread_create(&ta, NULL, run, &a) != 0 || pthread_create(&tb, NULL, run, &b) != 0) {
		fputs("pthread_create failed\n", stderr);
		return 1;
	}
	pthread_join(ta, NULL);
	pthread_join(tb, NULL);
	return 0;
}
