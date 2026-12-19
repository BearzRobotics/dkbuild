# Fable: Return to Albion: building on Linux with musl and libc++

Prepared 2026-12-19 for the maintainer to file. Nothing has been posted.

**Status: not yet verified by a finished build.** Each error below was seen in a real build; the last build stopped at step 1527 of 1532, before the final link and the Godot export. Recheck this document after a build finishes.

## Environment

x86_64, musl libc, clang 23, LLVM libc++ (no libstdc++). Sources: Fable2Recomp/Fable-Return-to-Albion `a9abdd0`, Loreaxe/rexglue-sdk `3759916` (branch netplay).

## Errors and causes

| Error | Cause | Change |
|---|---|---|
| `chrono.h:194: no template named 'clock_time_conversion'` | The SDK declares its own `clock_cast` only under `__APPLE__`; libc++ on Linux lacks it too | Also test `_LIBCPP_VERSION` |
| `pthread_sigqueue` missing (`threading_posix.cpp`) | glibc extension | Use the `pthread_kill` branch; the signal is only a wake-up and the value is ignored |
| `xsocket.cpp:816: unknown type name 'fd_set'` | `<sys/select.h>` not included; glibc pulls it in indirectly | Include it (same for `xam_net.cpp`, which includes it only on macOS) |
| `shader_recompiler.cpp:2750: invalid operands (be<uint32_t> and std::nullptr_t)` | An integer is compared with `NULL`, which is `nullptr` here | Compare with 0 |
| `xma_decode.cpp:408: no member named 'nothrow'` | `<new>` not included | Include it |
| `'execinfo.h' file not found` | glibc header | `_Unwind_Backtrace` and `dladdr`; the unused include in the Fable 2 bridge is removed |

## Build settings (not source changes, but worth a note upstream)

- `-D_LARGEFILE64_SOURCE`: `filesystem_posix.cpp` and `mapped_memory_posix.cpp` use `off64_t`, `fseeko64`, `stat64`. musl hides these without it. Using `off_t`, `fseeko` and `stat` (64-bit on x86_64) would remove the need.
- `-lucontext`: musl has no `getcontext` family; libucontext provides it.
- `refii-launcher.csproj`: the export asks for runtime `linux-x64` (glibc). A musl system needs `linux-musl-x64`.

## Patch for Loreaxe/rexglue-sdk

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
@@ -878,7 +878,7 @@
       return;
     }
 
-#if defined(__APPLE__)
+#if defined(__APPLE__) || (!defined(__GLIBC__) && !REX_PLATFORM_ANDROID)
     // macOS has no sigqueue/pthread_sigqueue; pthread_kill delivers the signal
     // without the sigval payload.
     int result = pthread_kill(thread_, GetSystemSignal(SignalType::kThreadUserCallback));
--- a/src/kernel/xam/xam_net.cpp
+++ b/src/kernel/xam/xam_net.cpp
@@ -24,7 +24,7 @@
 
 #include <rex/thread.h>
 
-#if REX_PLATFORM_MAC
+#if !defined(_WIN32)
 #include <sys/select.h>
 #endif
 
--- a/src/system/xsocket.cpp
+++ b/src/system/xsocket.cpp
@@ -11,6 +11,9 @@
  * @modified    Ryan Fisher, 2026 - RexNet netplay integration
  */
 
+#if !defined(_WIN32)
+#include <sys/select.h>
+#endif
 #include <atomic>
 #include <cerrno>
 #include <cstdio>
```

## Patch for Fable-Return-to-Albion

The first files are the same changes applied to the shadow copies in `rexglue-net/shadow/`.

```diff
--- a/rexglue-net/shadow/rexglue-sdk/include/rex/chrono/chrono.h
+++ b/rexglue-net/shadow/rexglue-sdk/include/rex/chrono/chrono.h
@@ -182,7 +182,7 @@
 
 #if !defined(__ANDROID__)
 namespace std::chrono {
-#ifdef __APPLE__
+#if defined(__APPLE__) || defined(_LIBCPP_VERSION)
 template <class, class>
 struct clock_time_conversion {};
 template <class DestClock, class SourceClock, class Duration>
--- a/rexglue-net/shadow/rexglue-sdk/src/core/threading_posix.cpp
+++ b/rexglue-net/shadow/rexglue-sdk/src/core/threading_posix.cpp
@@ -1137,7 +1137,7 @@
       return;
     }
 
-#if defined(__APPLE__)
+#if defined(__APPLE__) || (!defined(__GLIBC__) && !REX_PLATFORM_ANDROID)
     // macOS has no sigqueue/pthread_sigqueue; pthread_kill delivers the signal
     // without the sigval payload.
     int result = pthread_kill(thread_, GetSystemSignal(SignalType::kThreadUserCallback));
--- a/rexglue-net/shadow/rexglue-sdk/src/kernel/xam/xam_net.cpp
+++ b/rexglue-net/shadow/rexglue-sdk/src/kernel/xam/xam_net.cpp
@@ -27,7 +27,7 @@
 
 #include <rex/thread.h>
 
-#if REX_PLATFORM_MAC
+#if !defined(_WIN32)
 #include <sys/select.h>
 #endif
 
--- a/rexglue-net/shadow/rexglue-sdk/src/system/xsocket.cpp
+++ b/rexglue-net/shadow/rexglue-sdk/src/system/xsocket.cpp
@@ -11,6 +11,9 @@
  * @modified    Ryan Fisher, 2026 - RexNet netplay integration
  */
 
+#if !defined(_WIN32)
+#include <sys/select.h>
+#endif
 #include <atomic>
 #include <cerrno>
 #include <cstdio>
--- a/src/shader/thirdparty/XenosRecomp/XenosRecomp/shader_recompiler.cpp
+++ b/src/shader/thirdparty/XenosRecomp/XenosRecomp/shader_recompiler.cpp
@@ -2277,7 +2277,7 @@
     const auto shaderContainer = reinterpret_cast<const ShaderContainer*>(shaderData);
 
     assert((shaderContainer->flags & 0xFFFFFF00) == 0x102A1100);
-    assert(shaderContainer->constantTableOffset != NULL);
+    assert(shaderContainer->constantTableOffset != 0);
 
     isPixelShader = (shaderContainer->flags & 0x1) == 0;
 
@@ -2747,7 +2747,7 @@
 
     bool declaredIntConstants[32]{};
     int32_t intConstantDefaults[32][4]{};
-    if (shaderContainer->definitionTableOffset != NULL)
+    if (shaderContainer->definitionTableOffset != 0)
     {
         auto definitionTable = reinterpret_cast<const DefinitionTable*>(shaderData + shaderContainer->definitionTableOffset);
         auto definitions = definitionTable->definitions;
--- a/src/xmadecode/src/xma_decode.cpp
+++ b/src/xmadecode/src/xma_decode.cpp
@@ -13,6 +13,7 @@
 // Godot/src/Engine/audio/Engine_XmaDecoder.cs only changes its `Library` constant.
 
 #include <cstdint>
+#include <new>
 #include <cstdio>
 #include <cstring>
 #include <string>
--- a/src/hostcore/include/host_backtrace.h
+++ b/src/hostcore/include/host_backtrace.h
@@ -28,6 +28,8 @@
 }  // namespace refii_host_backtrace
 #if defined(__ANDROID__) && __ANDROID_API__ < 33
 #include "host_backtrace_android.h"
+#elif !defined(__APPLE__) && !defined(__GLIBC__)
+#include "host_backtrace_musl.h"
 #else
 #include <execinfo.h>
 namespace refii_host_backtrace {
--- a/Fable2/src/hostbridge/src/fable2_bridge_internal.h
+++ b/Fable2/src/hostbridge/src/fable2_bridge_internal.h
@@ -15,7 +15,6 @@
 #include <csignal>
 #ifndef _WIN32
 #include <dlfcn.h>
-#include <execinfo.h>
 #include <fcntl.h>
 #include <sys/syscall.h>
 #include <sys/resource.h>
--- /dev/null
+++ b/src/hostcore/include/host_backtrace_musl.h
@@ -0,0 +1,52 @@
+#pragma once
+
+// FenrirOS: musl has no execinfo.h. The same two functions as host_backtrace.h's glibc branch, on the compiler's unwinder
+// (_Unwind_Backtrace) and dladdr. Included by host_backtrace.h, after its WriteAll.
+
+#include <dlfcn.h>
+#include <unwind.h>
+
+#include <cstdint>
+#include <cstdio>
+
+namespace refii_host_backtrace {
+
+struct Walk {
+    void** frames;
+    int capacity;
+    int count;
+};
+
+inline _Unwind_Reason_Code Step(struct _Unwind_Context* context, void* argument) {
+    auto* walk = static_cast<Walk*>(argument);
+    const auto address = _Unwind_GetIP(context);
+    if (address == 0 || walk->count >= walk->capacity) {
+        return _URC_END_OF_STACK;
+    }
+    walk->frames[walk->count++] = reinterpret_cast<void*>(address);
+    return _URC_NO_REASON;
+}
+
+inline int Capture(void** frames, int capacity) {
+    Walk walk{frames, capacity, 0};
+    _Unwind_Backtrace(Step, &walk);
+    return walk.count;
+}
+
+/// One line per frame: module, nearest exported symbol, offset into the module (for addr2line) and address.
+inline void WriteSymbols(void* const* frames, int count, int fd) {
+    for (int i = 0; i < count; ++i) {
+        char line[512];
+        Dl_info info{};
+        if (dladdr(frames[i], &info) != 0 && info.dli_fname != nullptr) {
+            const auto offset = reinterpret_cast<std::uintptr_t>(frames[i]) - reinterpret_cast<std::uintptr_t>(info.dli_fbase);
+            std::snprintf(line, sizeof line, "%s(%s) +0x%zx [%p]\n", info.dli_fname, info.dli_sname != nullptr ? info.dli_sname : "?",
+                          static_cast<std::size_t>(offset), frames[i]);
+        } else {
+            std::snprintf(line, sizeof line, "[%p]\n", frames[i]);
+        }
+        WriteAll(fd, line);
+    }
+}
+
+}  // namespace refii_host_backtrace
```
