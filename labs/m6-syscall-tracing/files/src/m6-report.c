// SPDX-License-Identifier: Apache-2.0
// Writes a status report to the path named in its config file. While the config
// file is missing it retries every 200 ms and logs nothing.
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define CONF_PATH "/etc/m6/report.conf"

static void nap(long ms)
{
	struct timespec ts = {.tv_sec = ms / 1000, .tv_nsec = (ms % 1000) * 1000000};

	nanosleep(&ts, NULL);
}

// Reads "output=<path>" from the config file. Returns 0 when out was set.
static int read_conf(char *out, size_t size)
{
	char buf[PATH_MAX + 64];
	int fd = open(CONF_PATH, O_RDONLY);

	if (fd < 0)
		return -1;
	ssize_t n = read(fd, buf, sizeof(buf) - 1);

	close(fd);
	if (n <= 0)
		return -1;
	buf[n] = '\0';

	char *p = strstr(buf, "output=");

	if (p == NULL)
		return -1;
	p += strlen("output=");

	size_t len = strcspn(p, " \t\r\n");

	if (len == 0 || len >= size)
		return -1;
	memcpy(out, p, len);
	out[len] = '\0';
	return 0;
}

// Replaces the report in one step, so a reader never sees half of it.
static void write_report(const char *path)
{
	char tmp[PATH_MAX + 8];

	snprintf(tmp, sizeof(tmp), "%s.tmp", path);

	int fd = open(tmp, O_WRONLY | O_CREAT | O_TRUNC, 0644);

	if (fd < 0) {
		perror(tmp);
		return;
	}

	int ok = dprintf(fd, "status=ok generated=%lld\n", (long long)time(NULL)) > 0;

	if (close(fd) != 0 || !ok || rename(tmp, path) != 0)
		perror(path);
}

int main(void)
{
	char out[PATH_MAX];

	for (;;) {
		if (read_conf(out, sizeof(out)) != 0) {
			nap(200);
			continue;
		}
		write_report(out);
		nap(2000);
	}
}
