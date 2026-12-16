/* Base64 encoder and decoder with the BSD resolver's b64_ntop/b64_pton interface (RFC 4648 alphabet,
 * '=' padding). musl has neither; nvi's recovery mail headers need them. Written for FenrirOS. */
#include <stddef.h>
#include <string.h>
#include "b64_compat.h"

static const char alpha[] =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

/* Encodes srclen bytes; returns the length of the text (without the NUL), or -1 if targsize is too small. */
int
b64_ntop(const unsigned char *src, size_t srclen, char *target, size_t targsize)
{
	size_t o = 0;

	while (srclen > 0) {
		unsigned int v = src[0] << 16;
		size_t n = srclen < 3 ? srclen : 3;

		if (n > 1)
			v |= src[1] << 8;
		if (n > 2)
			v |= src[2];
		if (o + 4 >= targsize)
			return -1;
		target[o++] = alpha[(v >> 18) & 63];
		target[o++] = alpha[(v >> 12) & 63];
		target[o++] = n > 1 ? alpha[(v >> 6) & 63] : '=';
		target[o++] = n > 2 ? alpha[v & 63] : '=';
		src += n;
		srclen -= n;
	}
	if (o >= targsize)
		return -1;
	target[o] = '\0';
	return (int)o;
}

/* Decodes text (white space is skipped); returns the number of bytes, or -1 on bad input or no room. */
int
b64_pton(const char *src, unsigned char *target, size_t targsize)
{
	size_t o = 0;
	unsigned int acc = 0;
	int bits = 0, pad = 0;
	const char *p;

	for (; *src != '\0'; src++) {
		unsigned char c = (unsigned char)*src;

		if (c == ' ' || c == '\t' || c == '\n' || c == '\r')
			continue;
		if (c == '=') {
			pad++;
			continue;
		}
		if (pad > 0 || (p = memchr(alpha, c, 64)) == NULL || c == '\0')
			return -1;
		acc = (acc << 6) | (unsigned int)(p - alpha);
		bits += 6;
		if (bits >= 8) {
			bits -= 8;
			if (o >= targsize)
				return -1;
			target[o++] = (acc >> bits) & 0xff;
		}
	}
	/* Leftover bits must be zero, and the padding must match what is missing. */
	if (bits > 0 && (acc & ((1u << bits) - 1)) != 0)
		return -1;
	if (pad > 0 && (bits == 0 || pad != bits / 2))
		return -1;
	return (int)o;
}
