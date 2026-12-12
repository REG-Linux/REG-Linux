/*
 * C port of batocera-gun-calibrator, from the batocera distribution (https://batocera.org).
 * Copyright (c) 2022 Nicolas Adenis-Lamarre (original Python version).
 * Copyright (c) 2026 Romain Tisserand (C port).
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, version 3.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <http://www.gnu.org/licenses/>.
 */
/*
 * C version of the Python batocera-gun-calibrator: a "<name> calibrated"
 * virtual gun (0..1000 on both axes) from a lightgun, and a 3-point
 * calibration started by holding the calibration button 3 s.
 *
 *   system-gun-calibrator DEVICE [CALIBRATION_BUTTON_CODE]
 *
 * Calibration is read from /var/run/gun-calibrator.conf.<eventN>, else from
 * /userdata/system/configs/gun-calibrator/<md5(name)[:8]>.conf. (The Python
 * version never read the second one: a typo made it always fall back to the
 * defaults after a reboot.)
 */
#include <math.h>
#include <sys/stat.h>

#include "evdev-uinput.h"
#include "md5.h"

#define CONF_DIR "/userdata/system/configs/gun-calibrator"
#define OUT_W 1000
#define OUT_H 1000

static struct uout out;

static void move_target(int from_x, int from_y, int to_x, int to_y)
{
	while (from_x != to_x || from_y != to_y) {
		from_x += from_x < to_x ? 1 : from_x > to_x ? -1 : 0;
		from_y += from_y < to_y ? 1 : from_y > to_y ? -1 : 0;
		uo_write(&out, EV_ABS, ABS_X, from_x);
		uo_write(&out, EV_ABS, ABS_Y, from_y);
		uo_syn(&out);
		nap(0.001);
	}
}

static void fail_animation(int x, int y)
{
	int i;

	for (i = 0; i < 50; i++) {
		uo_write(&out, EV_ABS, ABS_X, x + (int)(20 * cos(i)));
		uo_write(&out, EV_ABS, ABS_Y, y + (int)(20 * sin(i)));
		uo_syn(&out);
		nap(0.01);
	}
}

static void config_key(int down)
{
	uo_write(&out, EV_KEY, KEY_CONFIG, down);
	uo_syn(&out);
}

static void write_conf(const char *path, const long c[2], const long w[2])
{
	FILE *f = fopen(path, "w");

	if (!f)
		return;
	fprintf(f, "%ld %ld %ld %ld", c[0], c[1], w[0], w[1]);
	fclose(f);
}

static void save_calibration(const char *dev, const char *key, const long c[2], const long w[2])
{
	char path[512];

	mkdir("/userdata/system/configs", 0755);
	mkdir(CONF_DIR, 0755);
	snprintf(path, sizeof(path), CONF_DIR "/%s.conf", key);
	write_conf(path, c, w);
	snprintf(path, sizeof(path), "/var/run/gun-calibrator.conf.%s", dev);
	write_conf(path, c, w);
}

static void read_calibration(const char *dev, const char *key, long c[2], long w[2])
{
	char path[512];
	long v[4];
	FILE *f;

	snprintf(path, sizeof(path), "/var/run/gun-calibrator.conf.%s", dev);
	if (!(f = fopen(path, "r"))) {
		snprintf(path, sizeof(path), CONF_DIR "/%s.conf", key);
		if (!(f = fopen(path, "r")))
			return;
	}
	if (fscanf(f, "%ld %ld %ld %ld", &v[0], &v[1], &v[2], &v[3]) == 4 && v[2] && v[3]) {
		c[0] = v[0];
		c[1] = v[1];
		w[0] = v[2];
		w[1] = v[3];
	}
	fclose(f);
}

static int calibration_failed(const int p[2])
{
	/* generally what we get when no point is detected */
	if ((p[0] == 1 && p[1] == 1023) || (p[0] == 0 && p[1] == 0)) {
		puts("Calibration failed");
		return 1;
	}
	printf("calibration with x=%d, y=%d\n", p[0], p[1]);
	return 0;
}

/* window from the last shot, 0 0 if it failed */
static void window_from(const long abs_w[2], const long c[2], const long p[2], long w[2], int retry)
{
	int i;

	for (i = 0; i < 2; i++) {
		long half = floordiv(abs_w[i], 2) + c[i];

		w[i] = retry ? (half - (p[i] - (half - p[i]))) * 2 : (half - p[i]) * 2;
	}
}

int main(int argc, char **argv)
{
	struct input_absinfo abs;
	struct input_event ev[64];
	long absmin[2] = { 0, 0 }, absw[2] = { 100, 100 }, center[2] = { 0, 0 }, win[2], last[2];
	int p_last[2] = { 0, 0 }, n, i, bcal = BTN_RIGHT, in, mode = 0, batch_mode, step = 0, need_sync = 0;
	double pressed_at = -1;
	char name[256], label[300], key[9], hex[33];
	const char *dev;

	setvbuf(stdout, NULL, _IOLBF, 0);
	if (argc != 2 && argc != 3) {
		puts("mising device argument");
		return 1;
	}
	if (argc == 3)
		bcal = atoi(argv[2]);
	dev = strrchr(argv[1], '/') ? strrchr(argv[1], '/') + 1 : argv[1];

	in = ev_open(argv[1]);
	if (ev_absinfo(in, ABS_X, &abs)) {
		absmin[0] = abs.minimum;
		absw[0] = abs.maximum - abs.minimum;
	}
	if (ev_absinfo(in, ABS_Y, &abs)) {
		absmin[1] = abs.minimum;
		absw[1] = abs.maximum - abs.minimum;
	}
	ev_name(in, name, sizeof(name));
	md5_hex(name, hex);
	snprintf(key, sizeof(key), "%.8s", hex);

	uo_open(&out);
	uo_abs_range(&out, ABS_X, 0, OUT_W, 0);
	uo_abs_range(&out, ABS_Y, 0, OUT_H, 0);
	uo_all_keys_but_tools(&out);
	snprintf(label, sizeof(label), "%s calibrated", name);
	uo_create(&out, label);

	win[0] = absw[0];
	win[1] = absw[1];
	read_calibration(dev, key, center, win);

	for (;;) {
		/* as before, the 3 s hold is only checked when the gun sends events */
		if (!ev_wait(in, 1000))
			continue;

		if (!mode && pressed_at >= 0 && now() - pressed_at > 3) {
			mode = 1;
			pressed_at = -1;
			step = 1;
			config_key(1);
			move_target(OUT_W / 2, 0, OUT_W / 2, OUT_H / 2);
		}

		/* the branch is chosen per read, as in the Python version: events
		 * after the end of a calibration still go the calibration way */
		batch_mode = mode;
		n = ev_read(in, ev, 0);
		for (i = 0; i < n; i++) {
			struct input_event *e = &ev[i];

			if (batch_mode) {
				if (e->type == EV_ABS && e->code == ABS_X) {
					p_last[0] = e->value;
				} else if (e->type == EV_ABS && e->code == ABS_Y) {
					p_last[1] = e->value;
				} else if (e->type == EV_KEY && e->code == BTN_LEFT && e->value == 1) {
					last[0] = p_last[0];
					last[1] = p_last[1];
					if (step == 1) {
						if (calibration_failed(p_last)) {
							step = 0;
							mode = 0;
							fail_animation(OUT_W / 2, OUT_H / 2);
							config_key(0);
						} else {
							center[0] = last[0] - floordiv(absw[0], 2);
							center[1] = last[1] - floordiv(absw[1], 2);
							step = 2;
						}
						move_target(OUT_W / 2, OUT_H / 2, 0, 0);
					} else if (step == 2) {
						if (calibration_failed(p_last)) {
							step = 3;	/* retry closer to the center */
							move_target(0, 0, OUT_W / 4, OUT_H / 4);
						} else {
							window_from(absw, center, last, win, 0);
							if (!win[0] || !win[1]) {	/* failed, defaults */
								win[0] = absw[0];
								win[1] = absw[1];
							}
							step = 0;
							mode = 0;
							save_calibration(dev, key, center, win);
							config_key(0);
						}
					} else if (step == 3) {
						if (calibration_failed(p_last)) {
							win[0] = absw[0];
							win[1] = absw[1];
							step = 0;
							mode = 0;
							fail_animation(OUT_W / 4, OUT_H / 4);
							config_key(0);
						} else {
							window_from(absw, center, last, win, 1);
							if (!win[0] || !win[1]) {
								win[0] = absw[0];
								win[1] = absw[1];
							}
							step = 0;
							mode = 0;
							save_calibration(dev, key, center, win);
							config_key(0);
						}
					}
				} else {
					uo_write(&out, e->type, e->code, e->value);
					uo_syn(&out);
				}
				continue;
			}

			if (e->type == EV_ABS && (e->code == ABS_X || e->code == ABS_Y)) {
				int a = e->code == ABS_X ? 0 : 1;
				long size = a ? OUT_H : OUT_W;
				long val = (long)((double)(e->value - center[a] - absmin[a] -
							   floordiv(absw[a] - win[a], 2)) * size / win[a]);

				if (val >= 0 && val <= size)	/* protect in case */
					uo_write(&out, EV_ABS, e->code, val);
				need_sync = 1;
			} else if (e->type == EV_SYN) {
				if (need_sync) {
					uo_syn(&out);
					need_sync = 0;
				}
			} else if (e->type == EV_KEY) {
				if (e->code == bcal)
					pressed_at = e->value == 1 ? now() : -1;
				uo_write(&out, e->type, e->code, e->value);
				need_sync = 1;
			}
		}
	}
}
