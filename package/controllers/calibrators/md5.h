/* SPDX-License-Identifier: GPL-2.0-or-later */
/* md5 (RFC 1321) of a C string, as lowercase hex. Header only. */
#ifndef REG_MD5_H
#define REG_MD5_H

#include <stdio.h>
#include <string.h>

struct md5 {
	unsigned int h[4];
	unsigned char buf[64];
	unsigned long long len;
};

#define ROL(x, c) (((x) << (c)) | ((x) >> (32 - (c))))

static inline void md5_block(struct md5 *m, const unsigned char *p)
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

static inline void md5_hex(const char *s, char out[33])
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

#endif
