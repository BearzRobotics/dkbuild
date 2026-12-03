# dkconsole 0.3.1 segfaults at start in QEMU (2026-12-03)

dkde-devel-20261203-1740 (console = "dkconsole"): dinit's tty1 to tty5 (`/usr/bin/dkconsole --vt N`) all end with "terminated due to signal 6" and then
"restarting too quickly; stopping" (iso-boot.sh: `CHECK FAIL a service failed`). Run by hand as root on the live system (QEMU q35, KVM, std VGA, 3 GiB):

    # timeout 8 /usr/bin/dkconsole --vt 3
    Segmentation fault at address 0x7f7883000080
    Cannot print stack trace: stack tracing is disabled

`dkconsole version` works (the test's "dkconsole runs" is only that). The crash is a fault at offset 0x80 of a mapped region, so probably an mmap (DRM dumb
buffer, framebuffer or font) that failed or is used before it is mapped. The fallback to agetty never runs, because the process dies by a signal and does not
exit through its own error path. Files: qemu-repro.txt, iso-boot-boot1.log.txt. Not yet seen on real hardware.
