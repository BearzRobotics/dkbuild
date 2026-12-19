#pragma once

// FenrirOS: musl has no execinfo.h. The same two functions as host_backtrace.h's glibc branch, on the compiler's unwinder
// (_Unwind_Backtrace) and dladdr. Included by host_backtrace.h, after its WriteAll.

#include <dlfcn.h>
#include <unwind.h>

#include <cstdint>
#include <cstdio>

namespace refii_host_backtrace {

struct Walk {
    void** frames;
    int capacity;
    int count;
};

inline _Unwind_Reason_Code Step(struct _Unwind_Context* context, void* argument) {
    auto* walk = static_cast<Walk*>(argument);
    const auto address = _Unwind_GetIP(context);
    if (address == 0 || walk->count >= walk->capacity) {
        return _URC_END_OF_STACK;
    }
    walk->frames[walk->count++] = reinterpret_cast<void*>(address);
    return _URC_NO_REASON;
}

inline int Capture(void** frames, int capacity) {
    Walk walk{frames, capacity, 0};
    _Unwind_Backtrace(Step, &walk);
    return walk.count;
}

/// One line per frame: module, nearest exported symbol, offset into the module (for addr2line) and address.
inline void WriteSymbols(void* const* frames, int count, int fd) {
    for (int i = 0; i < count; ++i) {
        char line[512];
        Dl_info info{};
        if (dladdr(frames[i], &info) != 0 && info.dli_fname != nullptr) {
            const auto offset = reinterpret_cast<std::uintptr_t>(frames[i]) - reinterpret_cast<std::uintptr_t>(info.dli_fbase);
            std::snprintf(line, sizeof line, "%s(%s) +0x%zx [%p]\n", info.dli_fname, info.dli_sname != nullptr ? info.dli_sname : "?",
                          static_cast<std::size_t>(offset), frames[i]);
        } else {
            std::snprintf(line, sizeof line, "[%p]\n", frames[i]);
        }
        WriteAll(fd, line);
    }
}

}  // namespace refii_host_backtrace
