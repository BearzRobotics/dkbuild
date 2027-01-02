# zita-resampler

Fons Adriaensen's sample rate conversion library (GPL-3.0-or-later), with its two tools `zresample` and `zretune`
(resample or retune a sound file; man pages). Used by Guitarix (its engine and LV2 plugins; Guitarix carries a copy
of 1.1.0 and uses it only when the system has none). A plain Makefile, no pkg-config file.

Makefile changes (in the recipe, each with its check): no `-march=native`; `ENABLE_SSE2` kept on x86_64 (SSE2 is in
the x86-64 baseline) and removed on other architectures. `LIBDIR=/usr/lib` (the default is lib64 on x86_64). The
static library is made from the same objects with `llvm-ar`, as the Makefile has no rule for one. The Makefile
already makes the SONAME link (`libzita-resampler.so.1`).

## History (newest first)

- 1.11.2 r1 (2027-01-01, the user: music apps, Guitarix's dependency): written. Not built.
