// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * dmdserver-config: update dmdserver's config.ini from REG's settings.
 *
 *   dmdserver-config [--zedmd-matrix auto|rgb|brg|gbr|rbg|grb|bgr]
 *                    [--zedmd-brightness N] [--config FILE]
 *
 * Sets [DMDServer] AltColor=1; [ZeDMD] RGBOrder from the matrix (auto removes
 * it), Brightness (negative removes it), and SaveSettings=1 only when one of
 * the two changed, so that the ZeDMD stores them for the next boot.
 *
 * Written like Python's configparser did in the earlier version: sections and
 * keys kept in order, "key = value" lines, a blank line after each section,
 * comments not kept.
 */
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

#define DEFAULT_CONFIG "/userdata/system/configs/dmdserver/config.ini"

struct key {
	char *name, *value;
};

struct section {
	char *name;
	struct key *keys;
	size_t nkeys;
};

static struct section *sections;
static size_t nsections;

static void *xrealloc(void *p, size_t n)
{
	if (!(p = realloc(p, n))) {
		perror("dmdserver-config");
		exit(1);
	}
	return p;
}

static char *xstrdup(const char *s)
{
	return strcpy(xrealloc(NULL, strlen(s) + 1), s);
}

static char *trim(char *s)
{
	char *e;

	while (*s == ' ' || *s == '\t')
		s++;
	e = s + strlen(s);
	while (e > s && (e[-1] == ' ' || e[-1] == '\t' || e[-1] == '\n' || e[-1] == '\r'))
		*--e = 0;
	return s;
}

static struct section *find_section(const char *name, int create)
{
	size_t i;

	for (i = 0; i < nsections; i++)
		if (!strcmp(sections[i].name, name))
			return &sections[i];
	if (!create)
		return NULL;
	sections = xrealloc(sections, (nsections + 1) * sizeof(*sections));
	sections[nsections] = (struct section){ xstrdup(name), NULL, 0 };
	return &sections[nsections++];
}

static struct key *find_key(struct section *s, const char *name)
{
	size_t i;

	for (i = 0; i < s->nkeys; i++)
		if (!strcmp(s->keys[i].name, name))
			return &s->keys[i];
	return NULL;
}

static const char *get(const char *sec, const char *name)
{
	struct section *s = find_section(sec, 0);
	struct key *k = s ? find_key(s, name) : NULL;

	return k ? k->value : NULL;
}

static void set(const char *sec, const char *name, const char *value)
{
	struct section *s = find_section(sec, 1);
	struct key *k = find_key(s, name);

	if (k) {
		free(k->value);
		k->value = xstrdup(value);
		return;
	}
	s->keys = xrealloc(s->keys, (s->nkeys + 1) * sizeof(*s->keys));
	s->keys[s->nkeys++] = (struct key){ xstrdup(name), xstrdup(value) };
}

static void unset(const char *sec, const char *name)
{
	struct section *s = find_section(sec, 0);
	struct key *k = s ? find_key(s, name) : NULL;

	if (!k)
		return;
	free(k->name);
	free(k->value);
	memmove(k, k + 1, (s->keys + --s->nkeys - k) * sizeof(*k));
}

static void load(const char *path)
{
	char line[4096], *l, *sep, *end;
	struct section *cur = NULL;
	FILE *f = fopen(path, "r");

	if (!f)
		return;
	while (fgets(line, sizeof(line), f)) {
		l = trim(line);
		if (!*l || *l == '#' || *l == ';')
			continue;
		if (*l == '[' && (end = strchr(l, ']'))) {
			*end = 0;
			cur = find_section(l + 1, 1);
			continue;
		}
		sep = strpbrk(l, "=:");
		if (!cur || !sep)
			continue;
		*sep = 0;
		set(cur->name, trim(l), trim(sep + 1));
	}
	fclose(f);
}

static int save(const char *path)
{
	char dir[4096], *slash;
	size_t i, j;
	FILE *f;

	snprintf(dir, sizeof(dir), "%s", path);
	if ((slash = strrchr(dir, '/')) && slash != dir) {
		*slash = 0;
		for (char *p = dir + 1; *p; p++) {	/* mkdir -p */
			if (*p != '/')
				continue;
			*p = 0;
			mkdir(dir, 0755);
			*p = '/';
		}
		if (mkdir(dir, 0755) && errno != EEXIST) {
			perror(dir);
			return 1;
		}
	}
	if (!(f = fopen(path, "w"))) {
		perror(path);
		return 1;
	}
	for (i = 0; i < nsections; i++) {
		fprintf(f, "[%s]\n", sections[i].name);
		for (j = 0; j < sections[i].nkeys; j++)
			fprintf(f, "%s = %s\n", sections[i].keys[j].name, sections[i].keys[j].value);
		fputc('\n', f);
	}
	return fclose(f) ? (perror(path), 1) : 0;
}

static int same(const char *a, const char *b)
{
	return a == b || (a && b && !strcmp(a, b));
}

int main(int argc, char **argv)
{
	static const char *orders[] = { "rgb", "brg", "gbr", "rbg", "grb", "bgr" };
	const char *config = DEFAULT_CONFIG, *matrix = NULL, *brightness = NULL;
	char *before_order, *before_bright, num[24];
	int i;

	for (i = 1; i < argc; i++) {
		const char *opt = argv[i], *val = strchr(opt, '=');
		size_t len = val ? (size_t)(val - opt) : strlen(opt);

		if (!val) {
			if (i + 1 >= argc) {
				fprintf(stderr, "dmdserver-config: %s needs a value\n", opt);
				return 2;
			}
			val = argv[++i];
		} else {
			val++;
		}
		if (len == 14 && !strncmp(opt, "--zedmd-matrix", len))
			matrix = val;
		else if (len == 18 && !strncmp(opt, "--zedmd-brightness", len))
			brightness = val;
		else if (len == 8 && !strncmp(opt, "--config", len))
			config = val;
		else {
			fprintf(stderr, "usage: dmdserver-config [--zedmd-matrix M] [--zedmd-brightness N] [--config FILE]\n");
			return 2;
		}
	}
	if (brightness) {
		char *end;
		long b = strtol(brightness, &end, 10);

		if (!*brightness || *end) {
			fprintf(stderr, "dmdserver-config: invalid brightness '%s'\n", brightness);
			return 2;
		}
		snprintf(num, sizeof(num), "%ld", b);
		brightness = b < 0 ? "" : num;	/* "" = remove */
	}

	load(config);
	find_section("DMDServer", 1);
	find_section("ZeDMD", 1);

	set("DMDServer", "AltColor", "1");	/* jsm174: AltColor should be 1 for everyone */

	before_order = get("ZeDMD", "RGBOrder") ? xstrdup(get("ZeDMD", "RGBOrder")) : NULL;
	before_bright = get("ZeDMD", "Brightness") ? xstrdup(get("ZeDMD", "Brightness")) : NULL;

	if (matrix) {
		if (!strcmp(matrix, "auto"))
			unset("ZeDMD", "RGBOrder");
		for (i = 0; i < 6; i++)
			if (!strcmp(matrix, orders[i])) {
				char v[2] = { '0' + i, 0 };

				set("ZeDMD", "RGBOrder", v);
			}
	}
	if (brightness) {
		if (*brightness)
			set("ZeDMD", "Brightness", brightness);
		else
			unset("ZeDMD", "Brightness");
	}

	/* ask the ZeDMD to store its settings only when they change */
	set("ZeDMD", "SaveSettings",
	    same(before_order, get("ZeDMD", "RGBOrder")) &&
	    same(before_bright, get("ZeDMD", "Brightness")) ? "0" : "1");

	return save(config);
}
