# The boot loader (dklilo) and package upgrades

**Upgrading the `dklilo` package does not change the boot loader on your disk.** The package replaces its programs and manual pages under `/usr`. The loader
on the EFI System Partition (UEFI), or in the boot sector (BIOS), and the configuration `/boot/dklilo.conf`, stay exactly as they were. A system keeps
booting with the loader it was installed with until you reinstall it on purpose. This is the same as Arch and Alpine, and unlike Debian and Ubuntu, whose grub
packages run `grub-install` when they are upgraded. It is deliberate: replacing a boot loader is the one step that can leave a machine unable to start, so
it is not done as a side effect of an upgrade.

Kernel upgrades do not need a loader reinstall: the loader reads `/boot/dklilo.conf` at every boot.

## What is where (UEFI install, as the installer lays it out)

| Path | What |
|---|---|
| `/boot/efi/EFI/dklilo/dkliloX64.efi` | the loader the firmware's first boot entry starts (the entry is called `dklilo`) |
| `/boot/efi/EFI/BOOT/BOOTX64.EFI` | the fallback loader: the firmware starts it when the first entry fails |
| `/boot/dklilo.conf` | the menu and the kernels |
| `/boot/vmlinuz-*`, `/boot/microcode.img` | the kernel and the CPU microcode image the entries load |

`efibootmgr -v` lists the firmware's entries and their order.

## Reinstalling the loader (after a dklilo upgrade, when you want the new loader)

UEFI, with the EFI System Partition mounted at `/boot/efi`:

```
cp -a /boot/efi/EFI /root/esp-backup           # a copy of the old loaders first
dklilo install-uefi /boot/efi --yes
```

That replaces `EFI/dklilo/dkliloX64.efi` and puts the `dklilo` boot entry first. It leaves `EFI/BOOT/BOOTX64.EFI` (the fallback) and `/boot/dklilo.conf`
alone, so a loader that does not start falls back to the old one. Options: `--removable` (install as the fallback loader, no boot entry; add `--force` to replace
another loader), `--loader FILE` (a signed loader), `--config FILE` (install that configuration; `--replace-config` to replace a different one, kept as `.old`).
BIOS: `dklilo install-bios DISK` (for example `/dev/sda`), with `--config-partition N` if the configuration is not where the loader would look.

`dklilo help` lists everything; `man dklilo` and `man dklilo.conf` say more.

## Checked

- 2026-12-02, GMKtec G3S (UEFI, ext4, one disk): upgrading `dklilo` and `dklilo-doc` from 0.0.6_rc2 to 0.0.7_rc1 through apk changed nothing in `/boot`
  (timestamps and the loader's checksum unchanged). `dklilo install-uefi /boot/efi --yes` then replaced the loader (267,776 to 301,568 bytes) and the machine
  rebooted on it (`BootCurrent` was the `dklilo` entry), with the old fallback in place.
- Not checked: BIOS reinstall on an installed system, a signed loader (Secure Boot), a dual-boot disk.
- Known problem: `dklilo check` stops with `cannot open /dev/root: FileNotFound` on an installed system (asked of upstream: `docs/requests-2026-12-01-dkinstaller-dklilo.md`).
