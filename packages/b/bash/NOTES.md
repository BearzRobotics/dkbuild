# bash

Imported from Chimera Linux cports: work/cports/main/bash/template.py
cports is BSD-2-Clause, Copyright (c) Chimera Linux contributors.
Imported draft, untested. Dropped from Chimera's recipe: shell completions, service/tmpfiles/sysusers
installs and cbuild env tweaks; dependency names are Chimera's and resolve from stage 0 until they are recipes.
r3: static libraries too (in bash-static), for fully static programs on musl.
r8 (2026-12-12, the user): dynamic, not static, so `enable -f` can load builtins (dlopen(), which a static musl program cannot do); the loadable
builtins of examples/loadables are built and installed in /usr/lib/bash. dash, dksh and util-unix sh are the static shells now. Not built.
r4: the system bashrc reads bashrc.d with a glob; it ran run-parts, which no package has.

## History (newest first)

- 5.3 r11 (2026-12-28): static again (the user, 2026-12-28: the recovery tools are static, so bash is too): options
  static, with the static musl, readline and ncurses libraries; the install fails if bash names a dynamic loader. This
  undoes r8: `enable -f` cannot load builtins in a static musl program, so the loadable builtins of examples/loadables
  (/usr/lib/bash) are no longer built or installed. /etc/inputrc is still read: readline is linked in, with its default
  path. Not built.
