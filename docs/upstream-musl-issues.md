# Drafts: upstream issues for building the Fable projects on musl and libc++ (2026-12-19, NOT posted)

Found by packaging on FenrirOS (x86_64, musl, clang, libc++). The changes are in `packages/r/return-to-albion` and `packages/f/fable-2-recomp`.
Return to Albion has not finished a build yet, so post its issue after it has.

## Fable2Recomp/Fable-Return-to-Albion

Title: Building on Linux with musl / libc++: a few glibc and libstdc++ assumptions

- `rex/chrono/chrono.h` (rexglue-net SDK and its shadow copy): the SDK's own `std::chrono::clock_cast` is guarded by `__APPLE__`; libc++ on Linux needs it too (`_LIBCPP_VERSION`).
- `threading_posix.cpp`: `pthread_sigqueue` is glibc only. The signal is only a wake-up, so `pthread_kill` (the Apple branch) works.
- `xam_net.cpp`, `xsocket.cpp`: `fd_set` and `timeval` without `<sys/select.h>`.
- `xma_decode.cpp`: `std::nothrow` without `<new>`.
- `XenosRecomp/shader_recompiler.cpp`: a byte-swapped `be<uint32_t>` compared with `NULL`; where `NULL` is `nullptr` this does not compile. Compare with 0.
- `host_backtrace.h`: `<execinfo.h>` is glibc; musl has none. `_Unwind_Backtrace` and `dladdr` do the same job.
- `fable2_bridge_internal.h`: includes `<execinfo.h>` and uses nothing from it.
- Linking: the `*64` file functions need `-D_LARGEFILE64_SOURCE`, and `getcontext` and friends need `-lucontext`.
- Godot export: the runtime identifier is fixed at `linux-x64`; a musl system needs `linux-musl-x64`.

## himdo/fable-2-recomp (and himdo/rexglue-sdk)

Title: Building on Linux with musl / libc++

- `rex/chrono/chrono.h`: `clock_cast` as above.
- `threading_posix.cpp`: `pthread_sigqueue` as above.
- `<sys/select.h>` missing where `fd_set` and `timeval` are used.
- `-D_LARGEFILE64_SOURCE` and `-lucontext` as above.
