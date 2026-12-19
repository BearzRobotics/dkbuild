# Fable II Recomp: building on Linux with musl and libc++

Prepared 2026-12-19 for the maintainer to file. Nothing has been posted.

**Status: with these changes `fable_2` compiles and links** (2026-12-19). Running the game is a separate check.

## Environment

x86_64, musl libc, clang 23, LLVM libc++. Sources: himdo/Fable-2-Recomp 1.7.0 (`5162170`), himdo/rexglue-sdk `bc85af4`.

## Where the changes belong

All source changes are in **himdo/rexglue-sdk**. The game project needs only build settings.

| Problem | Cause | Change |
|---|---|---|
| No `clock_cast` | Declared only under `__APPLE__`; libc++ on Linux lacks it too | Also test `_LIBCPP_VERSION` |
| No `pthread_sigqueue` | glibc extension | Use the `pthread_kill` branch; the signal value is ignored |
| `no member named '_sigev_un' in 'sigevent'` (`command_processor.cpp`) | glibc's internal field name | Use `sigev_notify_thread_id` outside glibc |
| `fd_set`, `timeval` unknown in `xam_net.cpp` | `<sys/select.h>` is included only on macOS | Include it on every non-Windows target |

## Build settings for the game project

`-D_LARGEFILE64_SOURCE` (musl hides `off64_t`, `stat64` without it) and `-lucontext` (musl has no `getcontext` family).

## Patch for himdo/rexglue-sdk

```diff
--- a/include/rex/chrono/chrono.h
+++ b/include/rex/chrono/chrono.h
@@ -116,7 +116,7 @@
 
 namespace std::chrono {
 
-#ifdef __APPLE__
+#if defined(__APPLE__) || defined(_LIBCPP_VERSION)
 // Apple libc++ does not expose clock_time_conversion or clock_cast.
 template <class, class>
 struct clock_time_conversion {};
--- a/src/core/threading_posix.cpp
+++ b/src/core/threading_posix.cpp
@@ -877,7 +877,7 @@
       return;
     }
 
-#if defined(__APPLE__)
+#if defined(__APPLE__) || (!defined(__GLIBC__) && !REX_PLATFORM_ANDROID)
     // macOS has no sigqueue/pthread_sigqueue; pthread_kill delivers the signal
     // without the sigval payload.
     int result = pthread_kill(thread_, GetSystemSignal(SignalType::kThreadUserCallback));
--- a/src/kernel/xam/xam_net.cpp
+++ b/src/kernel/xam/xam_net.cpp
@@ -14,7 +14,7 @@
 
 #include <cstring>
 
-#if REX_PLATFORM_MAC
+#if !defined(_WIN32)
 #include <sys/select.h>
 #endif
 
--- a/src/graphics/command_processor.cpp
+++ b/src/graphics/command_processor.cpp
@@ -1371,7 +1371,11 @@
       sev.sigev_notify = SIGEV_THREAD_ID;
       sev.sigev_signo = SIGPROF;
       sev.sigev_value.sival_int = i;
+#ifdef __GLIBC__
       sev._sigev_un._tid = tid;
+#else
+      sev.sigev_notify_thread_id = tid;
+#endif
       timer_t timer;
       if (timer_create(clock, &sev, &timer) != 0) continue;
       struct itimerspec spec = {};
```
