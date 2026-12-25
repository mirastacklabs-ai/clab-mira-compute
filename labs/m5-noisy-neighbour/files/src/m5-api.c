// SPDX-License-Identifier: Apache-2.0
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define PERIOD_NS 10000000LL
#define WORK_NS 2000000LL
#define SLACK_NS 5000000LL
#define WINDOW 1000
#define STATS "/run/m5/stats"

static double ring[WINDOW];
static int count, head;

static long long now_ns(clockid_t clock)
{
	struct timespec t;
	clock_gettime(clock, &t);
	return t.tv_sec * 1000000000LL + t.tv_nsec;
}

static void record(double stretch)
{
	ring[head] = stretch;
	head = (head + 1) % WINDOW;
	if (count < WINDOW)
		count++;
}

static int cmp(const void *a, const void *b)
{
	double x = *(const double *)a, y = *(const double *)b;
	return (x > y) - (x < y);
}

static void write_stats(void)
{
	static double sorted[WINDOW];
	memcpy(sorted, ring, count * sizeof(ring[0]));
	qsort(sorted, count, sizeof(sorted[0]), cmp);
	FILE *f = fopen(STATS ".tmp", "w");
	if (!f) {
		perror(STATS);
		return;
	}
	fprintf(f, "p99_stretch=%.2f p50_stretch=%.2f n=%d ts=%lld\n", sorted[count * 99 / 100],
		sorted[count / 2], count, (long long)time(NULL));
	fclose(f);
	rename(STATS ".tmp", STATS);
}

int main(void)
{
	long long arrival = now_ns(CLOCK_MONOTONIC);
	long long last_write = 0;

	for (;;) {
		arrival += PERIOD_NS;
		struct timespec at = {arrival / 1000000000LL, arrival % 1000000000LL};
		while (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &at, NULL) != 0)
			;

		long long t0 = now_ns(CLOCK_MONOTONIC);
		if (t0 - arrival > SLACK_NS)
			t0 = arrival;
		long long c0 = now_ns(CLOCK_THREAD_CPUTIME_ID), used;
		do
			used = now_ns(CLOCK_THREAD_CPUTIME_ID) - c0;
		while (used < WORK_NS);
		long long end = now_ns(CLOCK_MONOTONIC);
		record((double)(end - t0) / used);

		while (arrival + PERIOD_NS + WORK_NS <= end) {
			arrival += PERIOD_NS;
			record((double)(end - arrival) / WORK_NS);
		}

		if (end - last_write >= 1000000000LL) {
			write_stats();
			last_write = end;
		}
	}
}
