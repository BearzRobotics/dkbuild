# zita-convolver

Fons Adriaensen's partitioned convolution library (GPL-3.0-or-later), used by EasyEffects' convolver effect (impulse
responses, room and headphone correction). A plain Makefile, no pkg-config file: EasyEffects finds it with
`find_library(zita-convolver)` and `zita-convolver.h`.

Makefile changes (in the recipe, each with its check): no `-march=native`, no `ldconfig` at install, and the
`libzita-convolver.so.4` SONAME link the install forgets (Alpine carries the same fixes as patches). The static
library is made from the same object with `llvm-ar`, as the Makefile has no rule for one.

## History (newest first)

- 4.0.3 r1 (2027-01-01, the user: music apps, EasyEffects' dependency): written. Not built.
