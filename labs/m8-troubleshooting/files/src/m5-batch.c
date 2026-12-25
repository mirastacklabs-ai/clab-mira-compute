// SPDX-License-Identifier: Apache-2.0
#include <pthread.h>
#include <stdio.h>
#include <unistd.h>

#define THREADS 4

static void *spin(void *arg)
{
	(void)arg;
	for (volatile unsigned long x = 0;; x++)
		;
	return NULL;
}

int main(void)
{
	for (int i = 1; i < THREADS; i++) {
		pthread_t t;
		if (pthread_create(&t, NULL, spin, NULL) != 0) {
			fputs("m5-batch: pthread_create failed\n", stderr);
			return 1;
		}
	}
	spin(NULL);
}
