// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * evsieve-helper: find the USB/HID parent of an input, video or hidraw device,
 * and the devices of a given type under the same parent. The lightgun udev
 * scripts use it to group the event devices of one gun.
 *
 *   evsieve-helper parent     <device> <child type> <parent type>
 *       md5 of the parent's sysfs path, one level up (the USB device, not
 *       its interface)
 *   evsieve-helper parent-raw <device> <child type> <parent type>
 *       that path itself (/devices/...)
 *   evsieve-helper children   <hash> <child type> <parent type>
 *       input:  "/dev/input/eventN<TAB>name" per event device
 *       video, hidraw: "/dev/<node>" per device
 *
 * child type: input, video (video4linux), hidraw. parent type: usb, hid.
 * The parent is the nearest ancestor in that subsystem, as pyudev's
 * find_parent() did in the Python version.
 */
#define _GNU_SOURCE
#include <dirent.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

/* --- md5 (RFC 1321), only what one short string needs --- */
struct md5 {
	unsigned int h[4];
	unsigned char buf[64];
	unsigned long long len;
};

#define ROL(x, c) (((x) << (c)) | ((x) >> (32 - (c))))

static void md5_block(struct md5 *m, const unsigned char *p)
{
	static const unsigned int K[64] = {
		0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a,
		0xa8304613, 0xfd469501, 0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be,
		0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821, 0xf61e2562, 0xc040b340,
		0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
		0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8,
		0x676f02d9, 0x8d2a4c8a, 0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c,
		0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70, 0x289b7ec6, 0xeaa127fa,
		0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
		0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92,
		0xffeff47d, 0x85845dd1, 0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1,
		0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391 };
	static const unsigned char R[64] = {
		7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
		5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
		4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
		6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21 };
	unsigned int w[16], a = m->h[0], b = m->h[1], c = m->h[2], d = m->h[3], f, t;
	int i, g;

	for (i = 0; i < 16; i++)
		w[i] = p[i * 4] | p[i * 4 + 1] << 8 | p[i * 4 + 2] << 16 | (unsigned int)p[i * 4 + 3] << 24;
	for (i = 0; i < 64; i++) {
		if (i < 16) {
			f = (b & c) | (~b & d);
			g = i;
		} else if (i < 32) {
			f = (d & b) | (~d & c);
			g = (5 * i + 1) % 16;
		} else if (i < 48) {
			f = b ^ c ^ d;
			g = (3 * i + 5) % 16;
		} else {
			f = c ^ (b | ~d);
			g = (7 * i) % 16;
		}
		t = d;
		d = c;
		c = b;
		b = b + ROL(a + f + K[i] + w[g], R[i]);
		a = t;
	}
	m->h[0] += a;
	m->h[1] += b;
	m->h[2] += c;
	m->h[3] += d;
}

static void md5_hex(const char *s, char out[33])
{
	struct md5 m = { { 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476 }, { 0 }, 0 };
	size_t n = strlen(s), i, fill;
	unsigned char pad[72] = { 0x80 };

	for (; n >= 64; n -= 64, s += 64, m.len += 64)
		md5_block(&m, (const unsigned char *)s);
	memcpy(m.buf, s, n);
	m.len += n;
	fill = n < 56 ? 56 - n : 120 - n;
	for (i = 0; i < 8; i++)
		pad[fill + i] = (m.len * 8) >> (i * 8);
	for (i = 0; i < fill + 8; i++) {
		m.buf[n++] = pad[i];
		if (n == 64) {
			md5_block(&m, m.buf);
			n = 0;
		}
	}
	for (i = 0; i < 16; i++)
		sprintf(out + i * 2, "%02x", (m.h[i / 4] >> (i % 4 * 8)) & 0xff);
}

/* --- sysfs --- */

static const char *class_dir(const char *childtype)
{
	static char dir[PATH_MAX];

	/* udev's subsystem for /dev/videoN is video4linux */
	if (snprintf(dir, sizeof(dir), "/sys/class/%s",
		     strcmp(childtype, "video") ? childtype : "video4linux") >= (int)sizeof(dir))
		*dir = 0;
	return dir;
}

/* subsystem name of a sysfs device directory, "" if none */
static void subsystem_of(const char *dev, char *out, size_t size)
{
	char link[PATH_MAX + 16], target[PATH_MAX];
	const char *base;
	ssize_t n;

	snprintf(link, sizeof(link), "%s/subsystem", dev);
	n = readlink(link, target, sizeof(target) - 1);
	if (n < 0) {
		*out = 0;
		return;
	}
	target[n] = 0;
	base = strrchr(target, '/') ? strrchr(target, '/') + 1 : target;
	if (strlen(base) >= size)
		base = "";
	strcpy(out, base);
}

/*
 * The parent's path (/devices/..., as pyudev's device_path) with its last
 * component removed. Returns 0, -1 if no ancestor is in parenttype.
 */
static int parent_path(const char *child, const char *childtype, const char *parenttype,
		       char *out, size_t size)
{
	char path[PATH_MAX], real[PATH_MAX], sub[64], *slash;

	if (snprintf(path, sizeof(path), "%s/%s", class_dir(childtype), child) >= (int)sizeof(path) ||
	    !realpath(path, real))
		return -1;
	while ((slash = strrchr(real, '/')) && slash != real) {
		*slash = 0;	/* up one level */
		if (strncmp(real, "/sys/devices", 12))
			return -1;
		subsystem_of(real, sub, sizeof(sub));
		if (!strcmp(sub, parenttype)) {
			*strrchr(real, '/') = 0;	/* drop the configuration/interface level */
			snprintf(out, size, "%s", real + 4);	/* without "/sys" */
			return 0;
		}
	}
	return -1;
}

static int has_prefix(const char *s, const char *p)
{
	return !strncmp(s, p, strlen(p));
}

struct child {
	char syspath[PATH_MAX];
	char name[256];
};

static int by_syspath(const void *a, const void *b)
{
	return strcmp(((const struct child *)a)->syspath, ((const struct child *)b)->syspath);
}

static int children(const char *hash, const char *childtype, const char *parenttype)
{
	const char *prefix = !strcmp(childtype, "input") ? "event" :
			     !strcmp(childtype, "video") ? "video" :
			     !strcmp(childtype, "hidraw") ? "hidraw" : NULL;
	char ppath[PATH_MAX], h[33], path[PATH_MAX + 300];
	struct child *list = NULL, *c;
	size_t n = 0, i;
	struct dirent *e;
	DIR *d;

	if (!prefix)
		return 1;
	d = opendir(class_dir(childtype));
	if (!d)
		return 0;
	while ((e = readdir(d))) {
		if (!has_prefix(e->d_name, prefix))
			continue;
		if (parent_path(e->d_name, childtype, parenttype, ppath, sizeof(ppath)))
			continue;
		md5_hex(ppath, h);
		if (strcmp(h, hash))
			continue;
		if (!(c = realloc(list, (n + 1) * sizeof(*list))))
			break;
		list = c;
		c = &list[n++];
		snprintf(path, sizeof(path), "%s/%s", class_dir(childtype), e->d_name);
		if (!realpath(path, c->syspath))
			c->syspath[0] = 0;
		snprintf(c->name, sizeof(c->name), "%s", e->d_name);
	}
	closedir(d);

	/* udev lists devices sorted by syspath */
	qsort(list, n, sizeof(*list), by_syspath);
	for (i = 0; i < n; i++) {
		if (!strcmp(childtype, "input")) {
			char name[256] = "";
			FILE *f;

			snprintf(path, sizeof(path), "%s/%s/device/name", class_dir(childtype), list[i].name);
			if ((f = fopen(path, "re"))) {
				if (fgets(name, sizeof(name), f))
					name[strcspn(name, "\n")] = 0;
				fclose(f);
			}
			printf("/dev/input/%s\t%s\n", list[i].name, name);
		} else {
			printf("/dev/%s\n", list[i].name);
		}
	}
	free(list);
	return 0;
}

static void usage(void)
{
	fprintf(stderr, "evsieve-helper parent   <object> <child type> <parent type>\n"
			"evsieve-helper children <parent> <child type> <parent type>\n");
}

int main(int argc, char **argv)
{
	char ppath[PATH_MAX], h[33];
	const char *obj;

	if (argc != 5) {
		usage();
		return 1;
	}
	if (!strcmp(argv[1], "parent") || !strcmp(argv[1], "parent-raw")) {
		obj = strrchr(argv[2], '/') ? strrchr(argv[2], '/') + 1 : argv[2];
		if (parent_path(obj, argv[3], argv[4], ppath, sizeof(ppath))) {
			fprintf(stderr, "unable to find the parent for %s (%s, %s)\n",
				obj, argv[3], argv[4]);
			return 1;
		}
		if (!strcmp(argv[1], "parent")) {
			md5_hex(ppath, h);
			puts(h);
		} else {
			puts(ppath);
		}
		return 0;
	}
	if (!strcmp(argv[1], "children"))
		return children(argv[2], argv[3], argv[4]);
	usage();
	return 1;
}
