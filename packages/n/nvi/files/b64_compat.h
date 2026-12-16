/* Prototypes for the two base64 helpers nvi's common/recover.c calls; force-included (-include) because
 * musl's <resolv.h> does not declare them. Implemented in b64_compat.c. */
#ifndef B64_COMPAT_H
#define B64_COMPAT_H
#include <stddef.h>
int b64_ntop(const unsigned char *src, size_t srclen, char *target, size_t targsize);
int b64_pton(const char *src, unsigned char *target, size_t targsize);
#endif
