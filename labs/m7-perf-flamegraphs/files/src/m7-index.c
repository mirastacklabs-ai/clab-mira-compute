// SPDX-License-Identifier: Apache-2.0
#include <ctype.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define KEY_LEN 4096
#define NREC 64
#define FNV_SEED 1469598103934665603ULL
#define FNV_PRIME 1099511628211ULL

static inline __attribute__((always_inline)) size_t key_strlen(const char *s)
{
	const char *p = s;

	while (*p)
		p++;
	return (size_t)(p - s);
}
#define strlen(s) key_strlen(s)

struct slot {
	uint64_t hash;
	char key[KEY_LEN + 1];
};

static char records[NREC][KEY_LEN + 16];
static struct slot table[NREC];

static void make_records(void)
{
	static const char set[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
	uint32_t x = 2463534242u;

	for (int r = 0; r < NREC; r++) {
		for (int i = 0; i < KEY_LEN; i++) {
			x ^= x << 13;
			x ^= x >> 17;
			x ^= x << 5;
			records[r][i] = set[x % (sizeof(set) - 1)];
		}
		snprintf(records[r] + KEY_LEN, 16, ";val=%d", r);
	}
}

__attribute__((noinline)) static void parse_record(const char *rec, char *key)
{
	size_t i = 0;

	for (; i < KEY_LEN && rec[i] != ';'; i++)
		key[i] = rec[i];
	key[i] = '\0';
}

__attribute__((noinline)) static void normalize_key(char *k)
{
	for (size_t i = 0; i < strlen(k); i++)
		k[i] = (char)tolower((unsigned char)k[i]);
}

__attribute__((noinline)) static uint64_t hash_key(const char *k)
{
	uint64_t h = FNV_SEED;

	for (; *k; k++)
		h = (h ^ (unsigned char)*k) * FNV_PRIME;
	return h;
}

__attribute__((noinline)) static void insert(int n, const char *key, uint64_t h)
{
	struct slot *s = &table[n];
	size_t i = 0;

	s->hash = h;
	for (; key[i]; i++)
		s->key[i] = key[i];
	s->key[i] = '\0';
}

static void index_record(int n)
{
	static char key[KEY_LEN + 1];

	parse_record(records[n], key);
	normalize_key(key);
	insert(n, key, hash_key(key));
}

static double cpu_seconds(clockid_t clock)
{
	struct timespec t;

	clock_gettime(clock, &t);
	return (double)t.tv_sec + (double)t.tv_nsec / 1e9;
}

static void bench(double seconds)
{
	uint64_t sum = FNV_SEED;
	unsigned long ops = 0;
	double start, cpu;

	for (int n = 0; n < NREC; n++) {
		index_record(n);
		sum = (sum ^ table[n].hash) * FNV_PRIME;
		sum = (sum ^ hash_key(table[n].key)) * FNV_PRIME;
	}
	start = cpu_seconds(CLOCK_MONOTONIC);
	cpu = cpu_seconds(CLOCK_PROCESS_CPUTIME_ID);
	do {
		index_record((int)(ops % NREC));
		ops++;
	} while (cpu_seconds(CLOCK_MONOTONIC) - start < seconds);
	cpu = cpu_seconds(CLOCK_PROCESS_CPUTIME_ID) - cpu;
	for (int n = 0; n < NREC; n++) {
		records[n][0] = '#';
		index_record(n);
		sum = (sum ^ table[n].hash) * FNV_PRIME;
		sum = (sum ^ hash_key(table[n].key)) * FNV_PRIME;
	}
	printf("ns_per_op=%.0f\nchecksum=%016llx\n", cpu * 1e9 / (double)ops, (unsigned long long)sum);
}

int main(int argc, char **argv)
{
	make_records();
	if (argc == 3 && strcmp(argv[1], "--bench") == 0) {
		bench(atof(argv[2]));
		return 0;
	}
	if (argc != 1) {
		fprintf(stderr, "usage: m7-index [--bench <seconds>]\n");
		return 2;
	}
	for (unsigned long i = 0;; i++)
		index_record((int)(i % NREC));
}
