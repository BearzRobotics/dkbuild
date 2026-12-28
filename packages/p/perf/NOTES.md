# perf

The Linux performance counters and tracing tool (perf stat, record, report, top, trace), built from the kernel source
tree's tools/perf. Added 2026-12-02 (the user: yacc, wget, perf, ltrace and bear). Versions follow the kernel. A first
recipe for musl and clang: without the scripting languages (perl, python), libunwind, NUMA, the TUI (slang) and GTK, BPF
skeletons, LLVM, Capstone, libpfm4, libdw debuginfod and SDT; with ELF and DWARF (elfutils), libtraceevent, zlib, xz and
zstd. The kernel config (general.config) gives it what it needs: PERF_EVENTS, FUNCTION_TRACER, KPROBES, UPROBES;
kernel.perf_event_paranoid and kptr_restrict (base-files' sysctl file) decide what a plain user may see.

## History (newest first)

- 7.4 r1 (2026-12-28): scripts that name `python` on their first line (`#!/usr/bin/env python`, `#!/usr/bin/python`) name python3 after
  install, followed by a check that none is left. FenrirOS installs python3 only, and dktest on the test machine found
  perf-core/tests/shell/lib/perf_json_output_lint.py (#!/usr/bin/python) in 7.3.8. 7.4 was never built, so the release
  stays 1. Not built.
- 7.4 (2026-12-25): 7.3.8 -> 7.4 (upstream minor release; the pre-rebuild update batch). Not built.
