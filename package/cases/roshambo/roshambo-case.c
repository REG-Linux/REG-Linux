// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * Pine64 Roshambo case on the ROCKPro64: LED and fan on, power and reset
 * buttons. C version of mrfixit2001's roshambo-case.py.
 *
 * Header pins (BOARD numbering, the ROCKPro64 table of the R64.GPIO library):
 *   10 GPIO4_C3  case present (low = case)      in, pull-up
 *    3 GPIO1_C4  reset button (low = pressed)   in, pull-up
 *    5 GPIO1_C5  power switch (low = off)       in
 *    7 GPIO4_D0  LED                            out
 *    8 GPIO4_C4  fan                            out
 *
 * A system started with the power switch off ignores "off" until the switch
 * has been seen on once.
 */
#include <errno.h>
#include <fcntl.h>
#include <glob.h>
#include <linux/gpio.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

#define COMPAT "/proc/device-tree/compatible"

enum { PCB, RESET, POWER, LED, FAN, NPINS };

static const struct pin {
	const char *chip;	/* gpiochip label */
	unsigned int line;
	int out, pullup;
} pins[NPINS] = {
	[PCB]   = { "gpio4", 19, 0, 1 },
	[RESET] = { "gpio1", 20, 0, 1 },
	[POWER] = { "gpio1", 21, 0, 0 },
	[LED]   = { "gpio4", 24, 1, 0 },
	[FAN]   = { "gpio4", 20, 1, 0 },
};

static int fds[NPINS];

static void nap_ms(long ms)
{
	struct timespec ts = { ms / 1000, (ms % 1000) * 1000000L };

	nanosleep(&ts, NULL);
}

/* open the gpiochip whose label is <label> */
static int open_chip(const char *label)
{
	struct gpiochip_info info;
	glob_t g;
	size_t i;
	int fd = -1;

	if (glob("/dev/gpiochip*", 0, NULL, &g))
		return -1;
	for (i = 0; i < g.gl_pathc && fd < 0; i++) {
		int c = open(g.gl_pathv[i], O_RDWR | O_CLOEXEC);

		if (c < 0)
			continue;
		if (!ioctl(c, GPIO_GET_CHIPINFO_IOCTL, &info) && !strcmp(info.label, label))
			fd = c;
		else
			close(c);
	}
	globfree(&g);
	return fd;
}

static int request(int chip, const struct pin *p)
{
	struct gpio_v2_line_request req;

	memset(&req, 0, sizeof(req));
	req.offsets[0] = p->line;
	req.num_lines = 1;
	snprintf(req.consumer, sizeof(req.consumer), "roshambo-case");
	req.config.flags = p->out ? GPIO_V2_LINE_FLAG_OUTPUT : GPIO_V2_LINE_FLAG_INPUT;
	if (p->pullup)
		req.config.flags |= GPIO_V2_LINE_FLAG_BIAS_PULL_UP;
	if (ioctl(chip, GPIO_V2_GET_LINE_IOCTL, &req))
		return -1;
	return req.fd;
}

static int get(int pin)
{
	struct gpio_v2_line_values v = { .mask = 1 };

	if (ioctl(fds[pin], GPIO_V2_LINE_GET_VALUES_IOCTL, &v)) {
		perror("roshambo-case: read");
		exit(1);
	}
	return v.bits & 1;
}

static void set(int pin, int high)
{
	struct gpio_v2_line_values v = { .mask = 1, .bits = high ? 1 : 0 };

	ioctl(fds[pin], GPIO_V2_LINE_SET_VALUES_IOCTL, &v);
}

static void blink_led(void)
{
	set(LED, 0);
	nap_ms(200);
	set(LED, 1);
}

static int is_rockpro64(void)
{
	char buf[512];
	ssize_t n;
	int fd = open(COMPAT, O_RDONLY | O_CLOEXEC);

	if (fd < 0)
		return 0;
	n = read(fd, buf, sizeof(buf));
	close(fd);
	return n > 0 && memmem(buf, n, "pine64,rockpro64", 16);
}

int main(void)
{
	int i, chip, ignore_off;

	setvbuf(stdout, NULL, _IONBF, 0);
	if (!is_rockpro64()) {
		puts("Roshambo Case: not a ROCKPro64");
		return 0;
	}
	for (i = 0; i < NPINS; i++) {
		chip = open_chip(pins[i].chip);
		fds[i] = chip < 0 ? -1 : request(chip, &pins[i]);
		if (chip >= 0)
			close(chip);
		if (fds[i] < 0) {
			fprintf(stderr, "roshambo-case: cannot get %s line %u: %s\n",
				pins[i].chip, pins[i].line, strerror(errno));
			return 1;
		}
	}

	ignore_off = !get(POWER);	/* started with the power switch off */
	set(LED, 1);
	set(FAN, 1);

	for (;;) {
		if (get(PCB)) {
			puts("Roshambo Case not found");
			break;
		}
		if (!get(RESET)) {
			puts("Rebooting...");
			blink_led();
			if (system("system-es-swissknife --reboot") == -1)
				perror("roshambo-case");
			break;
		}
		if (get(POWER))
			ignore_off = 0;
		else if (!ignore_off) {
			puts("Shutting down...");
			blink_led();
			set(FAN, 0);
			if (system("system-es-swissknife --shutdown") == -1)
				perror("roshambo-case");
			break;
		}
		nap_ms(300);
	}
	set(FAN, 0);
	return 0;
}
