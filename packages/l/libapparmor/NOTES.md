# libapparmor

AppArmor library (libapparmor only: the client library other programs link to): only the library is built, not the AppArmor parser, utilities or profiles (the kernel LSM is not in use here). Needed by the Lomiri stack, version 4.1.8. Recipe written after Alpine Linux's testing/apparmor (MIT-licensed APKBUILD and patches; the software's licence is GPL-2.0-or-later). Not built (queued, wip/queue): expect first-build fixes.

- 2026-12-25: 4.1.8 -> 5.0.2 (upstream major release; the user: majors before
  the world).
- 2026-12-30: 5.0's `src/kernel.c` (`self_syscall_enabled_init_once`, the new
  lsm_get_self_attr syscall check) declares `char buff[total_size]` in a union,
  with `total_size` a variable: a variable length array in a structure, a GCC
  extension clang rejects ("fields must have a constant size"). total_size is
  `sizeof(struct lsm_ctx) + 8`; the setup writes that constant instead (sed,
  checked by grep). Not built.
