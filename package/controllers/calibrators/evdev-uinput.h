/* SPDX-License-Identifier: GPL-2.0-or-later */
/*
 * Small evdev + uinput helpers for the controller calibrators (C versions of
 * Batocera's python-evdev scripts). Header only: each calibrator is one .c
 * file built with -I package/controllers/calibrators.
 *
 * The virtual device is created like python-evdev's UInput did: bus USB,
 * vendor/product/version 1, EV_SYN implied, and its /dev/input/eventN path
 * found through UI_GET_SYSNAME.
 */
#ifndef REG_EVDEV_UINPUT_H
#define REG_EVDEV_UINPUT_H

#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <linux/uinput.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

#define BITS_LONG (8 * sizeof(long))
#define TEST_BIT(bits, n) (((bits)[(n) / BITS_LONG] >> ((n) % BITS_LONG)) & 1)

static inline void die(const char *what)
{
	fprintf(stderr, "%s: %s\n", what, strerror(errno));
	exit(1);
}

/* --- input device --- */

/* like python-evdev: read-write, non-blocking, read-only if rw is refused */
static inline int ev_open(const char *path)
{
	int fd = open(path, O_RDWR | O_NONBLOCK | O_CLOEXEC);

	if (fd < 0)
		fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
	if (fd < 0)
		die(path);
	return fd;
}

static inline void ev_name(int fd, char *buf, size_t size)
{
	if (ioctl(fd, EVIOCGNAME(size - 1), buf) < 0)
		*buf = 0;
	buf[size - 1] = 0;
}

/* 1 if the device reports <type> <code> */
static inline int ev_has(int fd, int type, int code)
{
	unsigned long bits[KEY_MAX / BITS_LONG + 1];

	memset(bits, 0, sizeof(bits));
	if (ioctl(fd, EVIOCGBIT(type, sizeof(bits)), bits) < 0)
		return 0;
	return TEST_BIT(bits, code);
}

static inline int ev_absinfo(int fd, int code, struct input_absinfo *abs)
{
	return ev_has(fd, EV_ABS, code) && !ioctl(fd, EVIOCGABS(code), abs);
}

/* 1 if the device has events to read within timeout_ms */
static inline int ev_wait(int fd, int timeout_ms)
{
	struct pollfd p = { fd, POLLIN, 0 };

	return poll(&p, 1, timeout_ms) > 0;
}

/*
 * Wait up to timeout_ms, then read what is there (one read, at most 64
 * events, as python-evdev's read()). Returns the number of events, 0 on
 * timeout or nothing to read.
 */
static inline int ev_read(int fd, struct input_event *ev, int timeout_ms)
{
	struct pollfd p = { fd, POLLIN, 0 };
	ssize_t n;

	if (poll(&p, 1, timeout_ms) <= 0)
		return 0;
	n = read(fd, ev, 64 * sizeof(*ev));
	if (n < 0) {
		if (errno == EAGAIN || errno == EINTR)
			return 0;
		die("read");
	}
	return n / sizeof(*ev);
}

/* --- uinput device --- */

struct uout {
	int fd;
	char path[300];	/* /dev/input/eventN of the virtual device */
};

static inline void uo_open(struct uout *u)
{
	u->fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK | O_CLOEXEC);
	if (u->fd < 0)
		die("/dev/uinput");
	u->path[0] = 0;
}

static inline void uo_key(struct uout *u, int code)
{
	ioctl(u->fd, UI_SET_EVBIT, EV_KEY);
	ioctl(u->fd, UI_SET_KEYBIT, code);
}

static inline void uo_abs(struct uout *u, int code, const struct input_absinfo *abs)
{
	struct uinput_abs_setup s;

	memset(&s, 0, sizeof(s));
	s.code = code;
	s.absinfo = *abs;
	ioctl(u->fd, UI_SET_EVBIT, EV_ABS);
	ioctl(u->fd, UI_SET_ABSBIT, code);
	if (ioctl(u->fd, UI_ABS_SETUP, &s) < 0)
		die("UI_ABS_SETUP");
}

static inline void uo_abs_range(struct uout *u, int code, int min, int max, int resolution)
{
	struct input_absinfo abs = { .minimum = min, .maximum = max, .resolution = resolution };

	uo_abs(u, code, &abs);
}

static inline void uo_create(struct uout *u, const char *name)
{
	struct uinput_setup s;
	char sysname[64], dir[128];
	struct dirent *e;
	DIR *d;
	int i;

	memset(&s, 0, sizeof(s));
	s.id.bustype = BUS_USB;
	s.id.vendor = s.id.product = s.id.version = 1;
	memcpy(s.name, name, strnlen(name, sizeof(s.name) - 1));	/* kernel limit */
	if (ioctl(u->fd, UI_DEV_SETUP, &s) < 0 || ioctl(u->fd, UI_DEV_CREATE) < 0)
		die("uinput");

	if (ioctl(u->fd, UI_GET_SYSNAME(sizeof(sysname)), sysname) < 0)
		return;
	snprintf(dir, sizeof(dir), "/sys/devices/virtual/input/%s", sysname);
	for (i = 0; i < 100 && !u->path[0]; i++) {	/* up to 1 s for the node */
		if ((d = opendir(dir))) {
			while ((e = readdir(d)))
				if (!strncmp(e->d_name, "event", 5)) {
					snprintf(u->path, sizeof(u->path), "/dev/input/%s", e->d_name);
					break;
				}
			closedir(d);
		}
		if (!u->path[0])
			usleep(10000);
	}
}

static inline void uo_write(struct uout *u, int type, int code, int value)
{
	struct input_event ev;

	memset(&ev, 0, sizeof(ev));
	ev.type = type;
	ev.code = code;
	ev.value = value;
	if (write(u->fd, &ev, sizeof(ev)) < 0 && errno != EAGAIN)
		die("uinput write");
}

static inline void uo_syn(struct uout *u)
{
	uo_write(u, EV_SYN, SYN_REPORT, 0);
}

/* every key python-evdev's calibrators enabled: 0..KEY_MAX-1 minus the
 * tablet/touch tools that confuse libinput */
static inline void uo_all_keys_but_tools(struct uout *u)
{
	static const int skip[] = {
		BTN_DIGI, BTN_TOOL_PEN, BTN_TOOL_RUBBER, BTN_TOOL_BRUSH, BTN_TOOL_PENCIL,
		BTN_TOOL_AIRBRUSH, BTN_TOOL_FINGER, BTN_TOOL_MOUSE, BTN_TOOL_LENS,
		BTN_TOUCH, BTN_STYLUS, BTN_STYLUS2, BTN_TOOL_DOUBLETAP,
		BTN_TOOL_TRIPLETAP, BTN_TOOL_QUADTAP,
	};
	size_t j;
	int k;

	for (k = 0; k < KEY_MAX; k++) {
		for (j = 0; j < sizeof(skip) / sizeof(*skip) && skip[j] != k; j++)
			;
		if (j == sizeof(skip) / sizeof(*skip))
			uo_key(u, k);
	}
}

/* copy the device's keys and absolute axes (except skip_abs, -1 for none) */
static inline void uo_mirror(struct uout *u, int in, int skip_abs)
{
	struct input_absinfo abs;
	int c;

	for (c = 0; c < KEY_MAX; c++)
		if (ev_has(in, EV_KEY, c))
			uo_key(u, c);
	for (c = 0; c < ABS_CNT; c++)
		if (c != skip_abs && ev_absinfo(in, c, &abs))
			uo_abs(u, c, &abs);
}

/* --- misc --- */

static inline double now(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec + ts.tv_nsec / 1e9;
}

static inline void nap(double s)
{
	struct timespec ts = { (time_t)s, (long)((s - (time_t)s) * 1e9) };

	nanosleep(&ts, NULL);
}

/* Python's a // b on ints (rounds towards minus infinity) */
static inline long floordiv(long a, long b)
{
	long q = a / b;

	return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
}

#endif
