/*
 * C port of batocera-spinner-calibrator, from the batocera distribution (https://batocera.org).
 * Copyright (c) 2022 Nicolas Adenis-Lamarre & Batocera team (original Python version).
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
 * C version of the Python system-spinner-calibrator: creates a virtual
 * spinner for a controller that has spinning capacities. Currently
 * supported: Atari Classic Controller (rudder -> spinner).
 *
 *   system-spinner-calibrator -d DEVICE
 *
 * Prints the virtual device's /dev/input/eventN, closes stdout, then copies
 * every event; rudder moves become ABS_X steps.
 */
#include <getopt.h>

#include "evdev-uinput.h"

#define DEADZONE 2
#define COEFF 3

int main(int argc, char **argv)
{
	static const struct option opts[] = {
		{ "device", required_argument, NULL, 'd' },
		{ NULL, 0, NULL, 0 },
	};
	const char *device = NULL;
	struct input_event ev[64];
	int c, in, n, i, have_prev = 0, prev = 0, val;
	struct uout out;

	while ((c = getopt_long(argc, argv, "d:", opts, NULL)) != -1) {
		if (c != 'd')
			return 2;
		device = optarg;
	}
	if (!device || optind != argc) {
		fprintf(stderr, "usage: system-spinner-calibrator -d DEVICE\n");
		return 2;
	}

	in = ev_open(device);

	/* a virtual device identical to the input one, rudder replaced by X/Y */
	uo_open(&out);
	uo_mirror(&out, in, ABS_RUDDER);
	uo_abs_range(&out, ABS_X, -10, 10, 0);
	uo_abs_range(&out, ABS_Y, -10, 10, 0);
	uo_create(&out, "virtual spinner");
	puts(out.path);
	fclose(stdout);	/* to not block processes that read our stdout */

	for (;;) {
		n = ev_read(in, ev, 1000);
		for (i = 0; i < n; i++) {
			if (ev[i].type != EV_ABS || ev[i].code != ABS_RUDDER) {
				uo_write(&out, ev[i].type, ev[i].code, ev[i].value);
				continue;
			}
			if (have_prev) {
				val = ev[i].value - prev;
				if (val > 1051)
					val = DEADZONE;
				if (val < -1051)
					val = -DEADZONE;
				if (val > -DEADZONE && val < DEADZONE)
					val = 0;
				uo_write(&out, EV_ABS, ABS_X, COEFF * val);
			}
			prev = ev[i].value;
			have_prev = 1;
		}
	}
}
