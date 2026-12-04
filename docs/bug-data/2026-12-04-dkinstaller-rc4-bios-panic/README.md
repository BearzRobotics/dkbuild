# dkinstaller 0.0.9-rc.4 panics in a BIOS install, right after writing dklilo.conf (2026-12-04)

`tests/iso-install.py` on dkde-devel-20261204-1220 and dkde-devel-cli-20261204-1222 (both carry dkinstaller 0.0.9_rc4-r1):

- **bios** (BIOS, blank disk, whole disk, dklilo): `dkrescue-install --answers /tmp/answers.toml --yes-really-erase sda` stops with
  `thread N panic: reached unreachable code` and exit 134 (SIGABRT), directly after step `[55/68] Write dklilo.conf (with CPU microcode and initramfs)`.
  The next step never runs. Stack frames carry no names (ReleaseSmall-like build).
- **dual** (UEFI, GRUB, into the free space of a Windows-like disk): the installer finishes (exit 0), the installed system boots, no failed service.

Earlier ISOs (rc.3, 20261202-0749 / 0812) installed fine in both modes: this is new in rc.4.
Logs: `dkde-devel-1220-bios-install.log`, `dkde-devel-cli-1222-bios-install.log` (full installer output). Disk images and serial logs:
`work/iso-install/<iso>/bios/`.
