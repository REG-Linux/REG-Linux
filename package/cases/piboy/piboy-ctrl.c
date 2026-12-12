// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * PiBoy DMG case daemons, on the xpi_gamecon kernel module's sysfs files.
 * C version of the earlier piboy_{fan,aud,power}_ctrl.py.
 *
 *   piboy-ctrl fan    every 5 s: fan duty from the CPU temperature, bands
 *                     from /usr/share/piboy/fan.ini ([FAN] 50DegC..75DegC)
 *   piboy-ctrl audio  every 0.5 s: volume wheel -> regmsg audio setvolume
 *   piboy-ctrl power  every 1 s: power switch and battery (LEDs at 10 %,
 *                     shutdown at 5 %)
 *
 * As before, a value is acted on only when it moved by more than 1 since the
 * previous reading.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <time.h>

#define XPI      "/sys/kernel/xpi_gamecon/"
#define FAN_INI  "/usr/share/piboy/fan.ini"
#define SHUTDOWN "/etc/init.d/S31regstation stop && echo 0 > " XPI "flags && " \
		 "/sbin/rmmod xpi_gamecon && shutdown -h now"

static void nap(double s)
{
	struct timespec ts = { (time_t)s, (long)((s - (time_t)s) * 1e9) };

	nanosleep(&ts, NULL);
}

static double read_num(const char *path)
{
	char buf[64];
	FILE *f = fopen(path, "r");

	if (!f || !fgets(buf, sizeof(buf), f)) {
		fprintf(stderr, "piboy-ctrl: cannot read %s\n", path);
		exit(1);
	}
	fclose(f);
	return strtod(buf, NULL);
}

static void write_str(const char *path, const char *s)
{
	FILE *f = fopen(path, "w");

	if (!f) {
		fprintf(stderr, "piboy-ctrl: cannot write %s\n", path);
		exit(1);
	}
	fputs(s, f);
	fclose(f);
}

static void run(const char *cmd)
{
	if (system(cmd) == -1)
		fprintf(stderr, "piboy-ctrl: cannot run %s\n", cmd);
}

/* value of <key> in [FAN] (case-insensitive keys, as configparser), or dflt */
static void fan_band(const char *key, const char *dflt, char *out, size_t size)
{
	char line[256], *eq, *k, *v, *e;
	int in_fan = 0;
	FILE *f = fopen(FAN_INI, "r");

	snprintf(out, size, "%s", dflt);
	if (!f)
		return;
	while (fgets(line, sizeof(line), f)) {
		k = line + strspn(line, " \t");
		if (*k == '[') {
			in_fan = !strncmp(k, "[FAN]", 5);
			continue;
		}
		if (!in_fan || *k == '#' || *k == ';' || !(eq = strpbrk(k, "=:")))
			continue;
		for (e = eq; e > k && (e[-1] == ' ' || e[-1] == '\t'); e--)
			;
		*e = 0;
		v = eq + 1 + strspn(eq + 1, " \t");
		v[strcspn(v, "\r\n")] = 0;
		for (e = v + strlen(v); e > v && (e[-1] == ' ' || e[-1] == '\t');)
			*--e = 0;
		if (!strcasecmp(k, key))
			snprintf(out, size, "%s", v);
	}
	fclose(f);
}

static void __attribute__((noreturn)) fan(void)
{
	static const struct { double temp; const char *key, *dflt; } band[] = {
		{ 75, "75DegC", "242" }, { 70, "70DegC", "194" }, { 65, "65DegC", "147" },
		{ 60, "60DegC", "110" }, { 55, "55DegC", "90" }, { 0, "50DegC", "75" },
	};
	char duty[6][32];
	double t, old = 0;
	int i;

	for (i = 0; i < 6; i++)
		fan_band(band[i].key, band[i].dflt, duty[i], sizeof(duty[i]));
	for (;;) {
		t = read_num("/sys/class/thermal/thermal_zone0/temp") / 1000;
		if (t - old > 1 || old - t > 1) {
			for (i = 0; i < 5 && t < band[i].temp; i++)
				;
			write_str(XPI "fan", duty[i]);
		}
		old = t;
		nap(5);
	}
}

static void __attribute__((noreturn)) audio(void)
{
	char cmd[64];
	int vol, old = 0;

	for (;;) {
		vol = (int)read_num(XPI "volume");
		if (abs(vol - old) > 1) {
			snprintf(cmd, sizeof(cmd), "regmsg audio setvolume %d", vol);
			run(cmd);
		}
		old = vol;
		nap(0.5);
	}
}

static void __attribute__((noreturn)) power(void)
{
	int sw, sw_old = 0, batt, batt_old = 100;

	for (;;) {
		sw = (int)read_num(XPI "status");
		if (abs(sw - sw_old) > 1 && (sw == 6 || sw == 134))
			run(SHUTDOWN);
		sw_old = sw;

		batt = (int)read_num(XPI "percent");
		if (abs(batt - batt_old) > 1) {
			if (batt <= 10)
				run("echo 20 > " XPI "green && echo 20 > " XPI "red");
			if (batt <= 5)
				run(SHUTDOWN);
		}
		batt_old = batt;
		nap(1);
	}
}

int main(int argc, char **argv)
{
	if (argc == 2 && !strcmp(argv[1], "fan"))
		fan();
	if (argc == 2 && !strcmp(argv[1], "audio"))
		audio();
	if (argc == 2 && !strcmp(argv[1], "power"))
		power();
	fprintf(stderr, "usage: piboy-ctrl fan|audio|power\n");
	return 2;
}
