# dkinstaller: dual boot with Windows

A request to dkinstaller, written from the FenrirOS side (dkbuild) on 2026-11-28.

**Goal:** a person who has Windows on a UEFI computer installs FenrirOS beside it, with the installer, and can then
start either system from the boot menu. Nothing of Windows is lost. The case in view is a new PC with one or two
disks, used with Linux mainly for programming.

BIOS dual boot is welcome where it costs little, but UEFI is the case that has to work.

## Bug in 0.0.8, fix first: under UEFI it always says `efivars writable: false`

Seen 2026-11-28, QEMU with OVMF, `dkde-devel-20261128-1213`, `bootloader = "grub"`: `firmware: UEFI   efivars
writable: false`, then only `grub-install ... --removable`, so **no firmware boot entry**. On the same ISO's live
system `/proc/self/mounts` lists `efivarfs /sys/firmware/efi/efivars efivarfs rw,...` with 25 variables in it. By the
plan code, on an ESP that already has `\EFI\BOOT\BOOTX64.EFI` the install is then **refused**, which stops dual boot
on such a disk (`planDklilo`, `planGrub` and `planSystemdBoot` all use the flag; only GRUB was run).

**Cause, reproduced with Zig 0.17.1:** `Io.Dir.cwd().readFileAlloc(io, "/proc/self/mounts", ...)` returns **0 bytes and
no error** (the file had 87 lines). `file.readerStreaming(io, &buf)` followed by `interface.allocRemaining` returned all
7887 bytes. `/proc/cmdline` did read correctly with `readFileAlloc`.

The same read is used by:

- `probe.zig`, through `readSmall`: `efivars_rw`, and **`live_medium_source`, so it is always null** and
  `holdsLiveMedium` always false. (A mounted live medium should still be refused as `mounted`; `repoCandidates` relies
  on the missing value too. Neither was tested.)
- `execute.zig` `isMountPoint`: by the code, always false.

Please read every `/proc` file by streaming (check the `/sys` reads through `readSmall` too), and test the real probe on
a live system: the fixtures set these values directly, so the unit tests cannot see this.

## What 0.0.8 does now

Read from the 0.0.8 release source and from dklilo 0.0.5. Nothing here was run.

- SPEC.md 2 lists "installing alongside another operating system in free space" and "adding Windows to the boot
  menu" as post-v1.
- With `partitioning = "existing"` the person chooses root and the ESP. The ESP is not formatted by default, and an
  existing `\EFI\BOOT\BOOTX64.EFI` is never replaced (`planDklilo`, `planGrub` in `src/plan.zig`, and the test with
  `uefi-sata-fdisk.json`). Keep both behaviours.
- `files.dkliloConf` writes `dklilo.conf` with two FenrirOS entries and **no Windows entry**. (Its labels are still
  `dkrescue` and `dkrescue-safe`.)
- `files.grub_dropin` sets only the UUID and PARTUUID options. It does not enable os-prober.

## What the boot loaders already offer

- **dklilo detects Windows.** `dklilo config` adds a Windows entry when it finds Windows Boot Manager (`--no-windows`
  leaves it out). In a hand-written configuration, this entry is enough:

      other = windows
          label = Windows

  On UEFI, `windows` means `\EFI\Microsoft\Boot\bootmgfw.efi`, looked for on the volume dklilo was loaded from, then
  on the rest of that disk, then on other disks, among those the firmware has made readable (dklilo.conf(5)). So it
  also covers Windows on a second disk. dklilo's README says chainloading is tested against a stub, and by hand
  against a real Windows VM.
- **GRUB finds Windows through os-prober.** GRUB disables os-prober unless `GRUB_DISABLE_OS_PROBER=false`. FenrirOS's
  `grub` package did not set it, so up to `grub` 2.12-r8 **it never ran**. From r9, `/etc/default/grub` sets it to
  `false` (recipe changed 2026-11-28, not yet built). `grub` depends on `os-prober`, and both are on the
  `dkde-devel` live discs.

## What is asked

### 1. Detect what is on the disks, and say so

Before any choice that writes, show what was found:

- Windows Boot Manager on any ESP (`EFI/Microsoft/Boot/bootmgfw.efi`), and which disk and partition it is on.
- NTFS partitions, and BitLocker ones (`lsblk` should report `BitLocker`; check it on the live system).
- The firmware type, and whether Secure Boot is on.

### 2. Add Windows to the boot menu

- **dklilo:** when Windows Boot Manager was found, add the `other = windows` entry to `dklilo.conf`, and show it in
  the summary. Writing the entry from the installer's own probe, as above, keeps the two FenrirOS entries as they
  are; `dklilo config` would also list every kernel. Offer to leave it out. `dklilo check` already runs afterwards.
- **GRUB:** put `GRUB_DISABLE_OS_PROBER=false` in the installer's drop-in too, so it does not depend on the image's
  package version. os-prober runs inside the chroot and mounts other partitions. `bindMounts` gives it `/dev`,
  `/proc` and `/sys` but not `/run`: **check that it works there**, since it may need udev's data. After
  `update-grub`, if Windows was detected and `grub.cfg` has no entry for it, say so plainly. Do not report success
  silently.
- **systemd-boot:** it normally lists Windows Boot Manager by itself when both are on the same ESP, not on another
  one. Say so when they are on different ESPs. See also the ESP size below.

### 3. Sharing an ESP

- Never format an ESP that holds another system. If the person asks to, refuse, or require a separate typed
  confirmation that names Windows.
- Check free space before writing. Windows commonly makes an ESP of about 100 MiB. With dklilo and GRUB, FenrirOS
  keeps its kernels on the root filesystem (`/boot`). With systemd-boot they go on the ESP, which can be too small:
  refuse with the sizes shown.
- Allow a second ESP on the Linux disk, so that each disk can keep its own boot loader. Recommend this when Linux
  gets a disk of its own.
- `dklilo install-uefi` without `--removable` puts FenrirOS first in the firmware's boot order. Say that in the
  summary, and that the firmware's boot menu can still start Windows.
- If efivars is not writable and `BOOTX64.EFI` already exists, the present refusal is right.

### 4. Install into free space

- Offer "use the free space" on a GPT disk: make new partitions only in unallocated space, and change no existing
  entry of the partition table. Show the table before and after.
- **Do not shrink NTFS** in this version. If there is not enough free space, tell the person to shrink the Windows
  partition with Windows Disk Management, then run the installer again.

### 5. Protect Windows

- The automatic whole-disk path, on a disk where Windows was found: warn that Windows will be erased, name the disk,
  and require a typed confirmation. In an unattended install (answers file), refuse unless the file says so
  explicitly.
- Before changing a disk with Windows, tell the person to: have a backup; save the BitLocker recovery key (a change
  to the boot setup can make Windows ask for it); and turn off Windows Fast Startup, because Linux must not write to
  an NTFS volume that Windows left hibernated.
- **Clock:** Windows keeps the hardware clock in local time by default, Linux usually in UTC. Offer a choice when
  Windows is found. Check first how FenrirOS's `hwclock` service reads the setting; this was not checked here.

### 6. Secure Boot

FenrirOS cannot boot with Secure Boot on yet, and dklilo does not support it. If it is on, say so before anything is
written, and say that it has to be turned off (BitLocker key first). FenrirOS is going to add Secure Boot support
(see below); until that has a design, the installer should only detect it and refuse or warn.

**A dklilo password step.** Nothing sets one today. dklilo's `password` is optional, is never asked for a normal boot
(so the machine still boots unattended), and guards booting by hand and editing the command line of `restricted`
entries. Offer an optional screen when dklilo is chosen, recommended when Secure Boot is on (once supported): ask
twice, make the line with `dklilo password` (password on standard input, never in a command's arguments or the log),
write `password` and `restricted` into `dklilo.conf`. In an answers file take only a hash. Do not default it to the
root or user password. Say that it does not stop someone who can change `dklilo.conf` on the disk. This works with
dklilo 0.0.5 already; the Secure Boot request to dklilo asks for editing to be locked when no password is set.

## Tests asked for

In QEMU with OVMF:

1. One disk with a stand-in Windows: an ESP holding a `bootmgfw.efi` that prints a line (dklilo's `zig build dev`
   makes `fake-bootmgfw.efi`), an NTFS partition with known files, and free space. Install with each boot loader.
   Then: FenrirOS boots; the Windows entry starts the stand-in; the NTFS files, the old ESP files and the old
   partition entries are unchanged (compare checksums and `sfdisk -d`).
2. The same with Windows on a first disk and FenrirOS on a second one with its own ESP.
3. An ESP too small for the chosen loader, a disk with no free space, a BitLocker signature, and the whole-disk path
   on a Windows disk: each stops with a clear message and writes nothing.

By hand, before calling it supported: one install beside a real Windows 11 in a VM.

## What FenrirOS does on its side

- `grub` r9 enables os-prober (to be built; not yet seen to find a system).
- UEFI boot is again a requirement for FenrirOS's test ISOs (decided 2026-11-28). Problems seen with UEFI in QEMU
  on 2026-11-27 are in `docs/roadmap.md` ("UEFI, to sort out"): dklilo sometimes failed to read the ISO
  (`IoError`) with an older dklilo from the build image, and there was no RTC interrupt. Not retried since.
- Secure Boot support is to be added. Not designed yet: it needs signing tools (such as `sbctl`), signing of the
  loader and kernel and re-signing on updates, and a plan for the live disc. With the machine owner's own keys,
  Microsoft's keys have to stay enrolled, or Windows and some graphics cards' firmware stop working.

## When it is finished

Release a new dkinstaller with SPEC.md updated (these two points leave "post-v1"), say what was and was not tested,
and tell FenrirOS the release. FenrirOS updates the recipe and makes new ISOs.
