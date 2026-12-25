// SPDX-License-Identifier: Apache-2.0
// Waits for a signal forever.
#include <unistd.h>

int main(void)
{
	for (;;)
		pause();
}
