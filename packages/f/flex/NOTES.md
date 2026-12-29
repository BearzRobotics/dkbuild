# flex

The fast lexical analyser generator (flex, lex, libfl).

The recipe began as an import of Chimera Linux cports (main/flex/template.py; cports is BSD-2-Clause, Copyright (c)
Chimera Linux contributors), reviewed.

## History (newest first)

- 2.7.26 r2 (2026-12-29): flex 2.7 sets the default YYLMAX (the size of yytext in `%array` scanners) to its own
  build's BUFSIZ, which is 1024 on musl; 2.6.4 used 8192. checkpolicy, an `%array` scanner, stopped on the SELinux
  policy (selinux-policy-targeted 41.34 r14) with "token too large, exceeds 1024". src/main.c makes the default at
  least 8192, as the skeleton already does for YY_READ_BUF_SIZE; setup checks the line. Scanners built with r1 keep
  the small limit until they are rebuilt (checkpolicy r2). `%option yylmax` still overrides. Not built.
- 2.7.26 r1 (2026-12-25): 2.6.4 -> 2.7.26 (upstream minor release; the pre-rebuild update batch). bmake.patch is
  gone: src/Makefile.in's stage1scan.c and dist-hook rules no longer use $< outside suffix rules.
- r5: static libraries too (in flex-static), for fully static programs on musl.
- r4: dependencies on this tree's packages, not Chimera's names (built against the image's copies before).
