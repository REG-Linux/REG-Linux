/*
 * C port of batocera-retroshooter-calibrator, from the batocera distribution (https://batocera.org).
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
 * C version of the Python batocera-retroshooter-calibrator: a "Retro Shooter
 * Lightgun" virtual gun from a Retro Shooter, and its 4-point calibration,
 * started by holding BTN_1 3 s and driven over the gun's hidraw device:
 *   start (to center)     AA 66
 *   center to top left    AA B1
 *   top left to bottom right AA B2
 *   bottom right to top right AA B3
 *   top right, commit     AA B4, AA B5
 *
 *   system-retroshooter-calibrator EVENT_DEVICE HIDRAW_DEVICE
 */
#include <math.h>

#include "evdev-uinput.h"

static struct uout out;
static int hid;
static long absmin[2] = { 0, 0 }, absmax[2] = { 100, 100 };

/* absmin + round((max - min) * f), Python's round (half to even) */
static long at(int axis, double f)
{
	return absmin[axis] + (long)rint((absmax[axis] - absmin[axis]) * f);
}

static void move_target(double fx, double fy, double tx, double ty)
{
	long x = at(0, fx), y = at(1, fy), to_x = at(0, tx), to_y = at(1, ty);

	while (x != to_x || y != to_y) {
		x += x < to_x ? 1 : x > to_x ? -1 : 0;
		y += y < to_y ? 1 : y > to_y ? -1 : 0;
		uo_write(&out, EV_ABS, ABS_X, x);
		uo_write(&out, EV_ABS, ABS_Y, y);
		uo_syn(&out);
		nap(0.001);
	}
}

static void hid_cmd(unsigned char b)
{
	unsigned char cmd[2] = { 0xaa, b };

	if (write(hid, cmd, 2) != 2)
		perror("hidraw");
}

static void config_key(int down)
{
	uo_write(&out, EV_KEY, KEY_CONFIG, down);
	uo_syn(&out);
}

int main(int argc, char **argv)
{
	struct input_absinfo abs;
	struct input_event ev[64];
	int in, n, i, c, mode = 0, batch_mode, step = 0;
	double pressed_at = -1;

	setvbuf(stdout, NULL, _IOLBF, 0);
	if (argc != 3) {
		puts("mising device argument");
		return 1;
	}
	in = ev_open(argv[1]);
	hid = open(argv[2], O_WRONLY | O_TRUNC | O_CLOEXEC);
	if (hid < 0)
		die(argv[2]);
	for (i = 0; i < 2; i++)
		if (ev_absinfo(in, i ? ABS_Y : ABS_X, &abs)) {
			absmin[i] = abs.minimum;
			absmax[i] = abs.maximum;
		}

	uo_open(&out);
	uo_key(&out, KEY_CONFIG);
	for (c = 0; c < KEY_MAX; c++)
		if (ev_has(in, EV_KEY, c))
			uo_key(&out, c);
	uo_abs_range(&out, ABS_X, absmin[0], absmax[0], 0);
	uo_abs_range(&out, ABS_Y, absmin[1], absmax[1], 0);
	uo_create(&out, "Retro Shooter Lightgun");

	for (;;) {
		/* as before, the 3 s hold is only checked when the gun sends events */
		if (!ev_wait(in, 1000))
			continue;

		if (!mode && pressed_at >= 0 && now() - pressed_at > 3) {
			mode = 1;
			pressed_at = -1;
			step = 1;
			config_key(1);
			move_target(0.5, 0.0, 0.5, 0.5);
			hid_cmd(0x66);
			continue;	/* the waiting events are read in calibration mode */
		}

		/* the branch is chosen per read, as in the Python version */
		batch_mode = mode;
		n = ev_read(in, ev, 0);
		for (i = 0; i < n; i++) {
			struct input_event *e = &ev[i];

			if (batch_mode) {
				if (e->type != EV_KEY || e->code != BTN_LEFT || e->value != 1)
					continue;
				if (step == 1) {
					hid_cmd(0xb1);
					move_target(0.5, 0.5, 0.1, 0.1);
					step = 2;
				} else if (step == 2) {
					hid_cmd(0xb2);
					move_target(0.1, 0.1, 0.9, 0.9);
					step = 3;
				} else if (step == 3) {
					hid_cmd(0xb3);
					move_target(0.9, 0.9, 0.9, 0.1);
					step = 4;
				} else if (step == 4) {
					hid_cmd(0xb4);
					hid_cmd(0xb5);
					mode = 0;
					config_key(0);
				}
				continue;
			}

			if (e->type == EV_SYN) {
				uo_syn(&out);
			} else if (e->type == EV_KEY && e->code == BTN_1) {
				if (e->value == 1) {
					pressed_at = now();
					uo_write(&out, e->type, e->code, e->value);
				} else if (e->value == 0) {
					pressed_at = -1;
					uo_write(&out, e->type, e->code, e->value);
				}
			} else {
				uo_write(&out, e->type, e->code, e->value);
			}
		}
	}
}
