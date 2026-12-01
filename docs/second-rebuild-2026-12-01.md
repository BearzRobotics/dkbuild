# The second clean rebuild and its ISOs (2026-12-01)

Tree `/mnt/dkbuild/sysroot2` (empty repo, base made from the first rebuild's `container-build` tarball). Image tree
`/mnt/dkbuild/sysroot2-img` with a tool root from `images/image-tools.toml`: the ISOs no longer use the old base.
Tags: `iso-dkde-devel-20261201-1058`, `iso-dkde-devel-cli-20261201-1059`. Not Secure Boot signed.

## What the rebuild found

- 2819 packages, the same set as the first rebuild; no library link or file lost against it (`lost.py`, run both ways).
- `libgd` test `fontconfig/basic` failed once and passed on retry again (as in the first rebuild). Cause not found, test left on.
- `samba` built every second time without five of ctdb's default event links (waf skips a link that exists in the build
  root, and the root holds the previous samba). Fixed in r12; the first rebuild's newest samba (r9) has the same gap.
- Not reproducible builds (same files, different bytes; each causes one more rebuild wave of its dependents):
  firefox (`application.ini` build id, `omni.ja`, `libxul.so`), emacs (the `.pdmp` and one `.eln`), Qt's SBOM files and
  one `libQt6QuickControls2FluentWinUI3StyleImpl.so`.
- `libcamera` (now links SDL2, libjpeg) and `mpg123` (now links OpenAL) changed once from their first build: optional
  libraries that did not exist yet when they were first built. Settled after one rebuild.
- **`emacs` and `emacs-nox` cannot be installed** (checked with `apk add --simulate`): they need `so:libgccjit.so.0`, which
  nothing provides because `gcc-jit` keeps the library in `/usr/lib/gcc16/lib`. The binary has a RUNPATH there, so only
  the package metadata is wrong. A fix is a `provides` on the gcc recipe (or per-subpackage `provides` in dkbuild);
  either rebuilds gcc (hours). Neither ISO has Emacs. Same in the first rebuild.
- Also unprovided in the index: `so:libgcc_s.so.1` for `rust-bootstrap` only (a build helper).

## The ISO boot test

All 22 file checks and 35 install checks passed first time. `tests/iso-boot.sh` failed its UEFI count in runs 1 and 2
(one boot of 5 each time: SATA or USB), and passed in run 3 (55 and 51 checks).

The failures that print nothing (113 bytes of screen-control codes, no `BdsDxe: loading` line) come from the firmware
before any code of the ISO runs:

- left alone another 60 s: nothing; after one monitor `info registers -a`: a login prompt (6 of 6);
- with virtio and with standard VGA; in the one stall taken apart, CPU 0 was in firmware polling the xHCI status register;
- yesterday's tagged ISOs show the same in 6 of 120 boots today, so it is the test PC (QEMU 10.2.1 with OVMF), not the new ISOs;
- a screendump during such a stall can crash QEMU (two segfaults in the host journal).

Not explained: one freeze of the dklilo menu countdown over USB on each of 11-30 and 12-01 (loader running, serial output
stops at "3 s"; the screen says "5 s"). Left as a failure by the test.

`STALL_RETRIES=N tests/iso-boot.sh ISO` makes a boot again that never reached `BdsDxe: loading` (default 0 = off, counted in
the report). It was switched on only for run 3, and was not needed there.

## Not done

Spare-machine tests, Secure Boot, RediWM (stays in wip/queue), the rest of the world.
