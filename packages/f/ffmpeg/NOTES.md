# ffmpeg

Decoding, encoding and streaming (the ffmpeg and ffprobe programs and the libav* libraries).

The recipe began as a draft imported from Chimera Linux cports (main/ffmpeg/template.py; cports is BSD-2-Clause,
Copyright (c) Chimera Linux contributors).

## patches/posix-ioctl.patch

Chimera's (q66, 2025-11-11): musl's ioctl() takes an int request, and libv4l2 is built to match, but libv4l2.h only
declares that prototype when a macro is defined, so libavdevice/v4l2.c defines it (when configure found the POSIX
ioctl) before the include. v4l-utils 1.32 renamed the macro from HAVE_POSIX_IOCTL to LIBV4L_HAVE_POSIX_IOCTL
(its ChangeLog: "libv4l2: prefix HAVE_POSIX_IOCTL with LIBV4L_ for public header"); the patch defines both.

## History (newest first)

- 9.1 r1 (2026-12-29): patches/posix-ioctl.patch also defines LIBV4L_HAVE_POSIX_IOCTL, the name v4l-utils 1.32's
  libv4l2.h checks; with only the old name the header declared the glibc prototype and the build stopped at
  "incompatible function pointer types assigning to 'int (*)(int, int, ...)' from 'int (int, unsigned long, ...)'"
  (libavdevice/v4l2.c). The patch applies to 9.1 and the prototype was checked against 1.32's header. Not built.
- 9.1 (2026-12-25, the user: ffmpeg too, before the world): 8.1.3 -> 9.1. New sonames (libavcodec.so.63 and so on): the ~60 recipes
  that build on FFmpeg are rebuilt by the world, and deprecated APIs are gone, so some of them may need fixes then.
  - The Vulkan shaders are compiled at build time by a glslc/glslangValidator program (configure's probe_glslc), not by linking
    libshaderc or libglslang: those two options are gone. shaderc (its glslc) is a hostdep now, spirv-headers a builddep (the swscale
    SPIR-V backend); shaderc-devel and glslang-devel are no longer linked. The r9 choice between the two libraries is moot.
  - CELT decoding was removed upstream (--disable-libcelt is gone with it; Opus's CELT is not affected).
  - patches/oapv-1.1-api.patch is upstream (FFmpeg c54710db21 is in 9.1) and dropped; the other six apply as they are.
  - New in 9.1 and not enabled: libfdk_xhe_aac (fdk-aac is non-free, incompatible with --enable-gpl, as libfdk_aac already was) and
    libonnxruntime (the ONNX Runtime DNN backend: onnxruntime is not in the tree yet).
  Not built.

Earlier (from the header of package.toml):

- r20 (2026-12-17): vulkan-headers 1.4.371 no longer has VK_KHR_PORTABILITY_SUBSET_EXTENSION_NAME (the extension left vulkan_beta.h), and libavutil/hwcontext_vulkan.c
  lists it unconditionally in optional_device_exts ("use of undeclared identifier", then five sizeof errors on the incomplete array). The macro is defined on
  by a sed in setup, before the array, with the extension's string, "VK_KHR_portability_subset" (all the old header had), only when the header lacks it. Drop it when FFmpeg no longer needs it.
- r15: patches/oapv-1.1-api.patch: FFmpeg commit c54710db21 (2026-09-24, "avcodec/liboapvenc: fix build with openapv >= 1.1"): the
  tree's oapv is 1.1.3.0, whose oapvm_create() takes a descriptor ("too few arguments to function call, expected 2" in
  libavcodec/liboapvenc.c); 8.1.3 predates the fix, which is guarded by OAPV_VER_APISET and so also builds with the older API.
- r14: the failure log shows the sndio check itself.
- r13: builddeps sndio itself (not only sndio-devel): sndio ships its library in the main package, so libsndio.so in -devel
  pointed at nothing ("ERROR: sndio requested but not found").
- r12: configure's reason for stopping (from ffbuild/config.log) is written into the build log.
- r11: builddeps giflib, libpng, libjpeg-turbo and libtiff (-devel): tesseract.pc has `Requires.private: lept`, and
  lept.pc names those libraries, so pkg-config said "tesseract not found" when any was missing from the build root.
- r10: builddeps libavc1394-devel and libraw1394-devel: ffmpeg's libiec61883 check links -lraw1394 -lavc1394 -lrom1394 -liec61883,
  and libavc1394 (which provides avc1394 and rom1394) was not in the build root ("ERROR: libiec61883 not found").
- r9: configure stops with "libshaderc and libglslang are mutually exclusive": both are SPIR-V compilers for the Vulkan
  filters and ffmpeg takes one. libshaderc is kept (the one libplacebo and current ffmpeg favour); --enable-libglslang is
  gone. This is a choice between two backends, not a feature turned off: the same Vulkan filters are built either way.
- !libs-main (2026-11-27, SPEC.md 5.7): what is left in the main package (presets, examples) is the ffmpeg program's.
