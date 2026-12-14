# Security features of the build

- Packages are built with stack canaries (`-fstack-protector-strong`) and full RELRO (`-z relro -z now`).
- Most programs are position-independent, so their addresses are randomised.
- Packages are signed, and apk refuses ones that do not match a key in `/etc/apk/keys`.
- SELinux is available: the installer defaults to enforcing, the live images run permissive (selinux.md).
- The root file system can be encrypted (filesystems.md).

Limits: not every program has every protection (Go, Dart and some Zig programs are linked by their own toolchains); musl has no `_FORTIFY_SOURCE`;
services and desktop sessions are not confined individually by SELinux; Secure Boot is not supported out of the box. Programs you compile yourself get no
extra flags.
