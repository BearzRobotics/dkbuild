# bpftool

Inspect and manage eBPF programs and maps. Built against the libbpf commit its release tag pins as a git submodule
(the recipe's second source), as upstream does.

The recipe began as a draft imported from Chimera Linux cports (main/bpftool/template.py; cports is BSD-2-Clause,
Copyright (c) Chimera Linux contributors).

## History (newest first)

- 7.8.1 r1 (2026-12-29): the libbpf source was still 7.7.0's commit (f5dcbae7); v7.8.1 pins
  85c0d575a447651bbeb8e2376eacd64c30dce9a6, whose btf.h has the BTF location helpers btf.c calls (failed with
  "call to undeclared function 'btf_locsec_locs'" and 11 more). setup checks that btf.h declares it. Not built.
- 7.8.1 r1 (2026-12-25): 7.7.0 -> 7.8.1 (upstream minor release; the pre-rebuild update batch). Not built.
