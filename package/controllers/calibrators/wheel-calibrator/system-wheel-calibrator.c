/*
 * C port of batocera-wheel-calibrator, from the batocera distribution (https://batocera.org).
 * Copyright (c) 2023 Nicolas Adenis-Lamarre (original Python version).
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
 * C version of the Python batocera-wheel-calibrator: creates a virtual wheel
 * from a wheel, limiting the rotation and adding a deadzone.
 *
 *   system-wheel-calibrator -d DEVICE -a AXIS -m MIN -M MAX -z DEADZONE -c MIDZONE
 *
 * Prints the virtual device's /dev/input/eventN, closes stdout, then copies
 * every event, the wheel axis remapped.
 */
#include <getopt.h>

#include "evdev-uinput.h"

static long arg_int(const char *opt, const char *s)
{
	char *end;
	long v = strtol(s, &end, 10);

	if (!*s || *end) {
		fprintf(stderr, "system-wheel-calibrator: %s: invalid int value: '%s'\n", opt, s);
		exit(2);
	}
	return v;
}

int main(int argc, char **argv)
{
	static const struct option opts[] = {
		{ "device", required_argument, NULL, 'd' },
		{ "axis", required_argument, NULL, 'a' },
		{ "minimum", required_argument, NULL, 'm' },
		{ "maximum", required_argument, NULL, 'M' },
		{ "deadzone", required_argument, NULL, 'z' },
		{ "midzone", required_argument, NULL, 'c' },
		{ NULL, 0, NULL, 0 },
	};
	const char *device = NULL;
	long axis = 0, min = 0, max = 0, deadzone = 0, midzone = 0, midval, mideadzone, mimidzone, v;
	int got = 0, c, in, n, i;
	struct input_event ev[64];
	struct uout out;

	while ((c = getopt_long(argc, argv, "d:a:m:M:z:c:", opts, NULL)) != -1) {
		switch (c) {
		case 'd': device = optarg; break;
		case 'a': axis = arg_int("--axis", optarg); break;
		case 'm': min = arg_int("--minimum", optarg); break;
		case 'M': max = arg_int("--maximum", optarg); break;
		case 'z': deadzone = arg_int("--deadzone", optarg); break;
		case 'c': midzone = arg_int("--midzone", optarg); break;
		default: return 2;
		}
		got |= 1 << (strchr("damMzc", c) - "damMzc");
	}
	if (got != 0x3f || optind != argc) {
		fprintf(stderr, "usage: system-wheel-calibrator -d DEVICE -a AXIS -m MIN -M MAX -z DEADZONE -c MIDZONE\n");
		return 2;
	}

	midval = floordiv(min + max, 2);
	mideadzone = floordiv(deadzone, 2);
	mimidzone = floordiv(midzone, 2);

	in = ev_open(device);

	/* a virtual device identical to the input one, the wheel axis narrowed */
	uo_open(&out);
	uo_mirror(&out, in, axis);
	uo_abs_range(&out, axis, min, max, 0);
	uo_create(&out, "virtual wheel");
	puts(out.path);
	fclose(stdout);	/* to not block processes that read our stdout */

	for (;;) {
		n = ev_read(in, ev, 1000);
		for (i = 0; i < n; i++) {
			v = ev[i].value;
			if (ev[i].type != EV_ABS || ev[i].code != axis) {
				uo_write(&out, ev[i].type, ev[i].code, v);
			} else if (v >= -mimidzone && v <= mimidzone) {
				uo_write(&out, EV_ABS, axis, v);
			} else if (v >= min + mideadzone - mimidzone && v <= max - mideadzone + mimidzone) {
				if (v >= midval)
					uo_write(&out, EV_ABS, axis, v + mideadzone - mimidzone);
				else
					uo_write(&out, EV_ABS, axis, v - mideadzone + mimidzone);
			}
		}
	}
}
