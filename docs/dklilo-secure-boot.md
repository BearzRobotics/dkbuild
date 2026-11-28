# dklilo: UEFI read failures, then Secure Boot

A request to dklilo, written from the FenrirOS side (dkbuild) on 2026-11-28. Part 1 comes first: UEFI has to be
reliable before Secure Boot is worth testing. The source read is the 0.0.5 release.

## Part 1: the ISO does not always boot under UEFI

### Seen

FenrirOS's live ISOs of 2026-11-28 (`dkde-devel-20261128-1213`, `dkde-devel-cli-20261128-1215`), made with dklilo
0.0.5 from the FenrirOS package inside the image. QEMU with KVM, `/usr/share/OVMF/OVMF_CODE_4M.fd`, Secure Boot off,
a fresh copy of the variables for every boot, 4 GiB and 4 CPUs. The host was also copying a large directory between
two other disks. BIOS boots of the same ISOs worked in every try that day (four).

Run 1 (`tests/iso-boot.sh`: default machine, `-cdrom`, `-vga virtio`):

| ISO | reached login | the others |
|---|---|---|
| desktop | 0 of 5 | `/boot/vmlinuz: IoError` five times |
| command line | 1 of 5 | `/boot/vmlinuz: IoError` three times; once the firmware itself did not load the boot entry (`BdsDxe: failed to load Boot0002`) |

Run 2, later the same day, the command-line ISO, `-vga std`, 120 s per boot:

| drive | reached login | the others |
|---|---|---|
| default machine, `-cdrom` (IDE) | 3 of 4 | `/boot/vmlinuz: IoError` |
| `-machine q35 -cdrom` (SATA) | 4 of 4 | |
| virtio-scsi CD | 4 of 4 | |
| USB stick (`qemu-xhci`, `usb-storage`) | 3 of 4 | no login prompt in 120 s, no error line |

So it is intermittent, and how often varies with something that was not isolated. The samples are small: they do not
show that SATA or virtio-scsi are free of it. Similar failures were seen on 2026-11-27 with an older dklilo.
Because the firmware itself once failed to load the boot entry, the fault may be partly or wholly below dklilo (QEMU,
OVMF, host load). Nothing was tried on real hardware.

### In the code

`UefiDisk.read` (`src/uefi/main.zig`):

- when the caller's buffer satisfies `io_align`, the whole request goes to one `readBlocks` call, however large
  (the kernel is many megabytes); only the unaligned path reads in 256 KiB pieces;
- the firmware's status is discarded (`catch return error.IoError`);
- there is no retry.

**An idea, not confirmed:** one large transfer can fail or time out where smaller ones would not, and a failure that
comes and goes might succeed when tried again.

### Asked

1. On a failed read, print the firmware's status, the LBA, the length and `io_align`. This is needed to learn the
   cause, whatever else changes.
2. Read in bounded pieces in both paths, and retry a failed piece a few times before giving up. Say on the console
   when a retry was needed, so that a fix does not hide the fault.
3. A QEMU test that boots from a CD and from a USB image many times (20 or more each) and counts the failures,
   before and after.

## Part 2: Secure Boot

### What happens now

SPEC.md 2 lists Secure Boot as a non-goal. From the source:

- the kernel is read by dklilo, then started with the firmware's `LoadImage` (from the buffer) and `StartImage`, so
  with Secure Boot on **the firmware checks the kernel's signature**;
- `other = windows` and other EFI applications go through `LoadImage` by device path, so they are checked too;
- the initramfs (through `LoadFile2`), the command line (`LoadOptions`) and `dklilo.conf` are **checked by
  nothing**;
- `password` and `restricted` are optional; without them anyone at the menu can edit a command line.

### First stage: the owner's own keys

The owner enrolls their own keys (keeping Microsoft's), and signs the dklilo loader and the kernels. FenrirOS
supplies the signing tools. Asked of dklilo:

1. **A loader that signing tools accept.** `sbsign` and `sbctl` must sign the released binary and an unmodified
   firmware must start it. Document and test it.
2. **Know the state.** Read the `SecureBoot` and `SetupMode` variables, and show when Secure Boot is on.
3. **Clear refusals.** When `LoadImage` returns `SECURITY_VIOLATION` or `ACCESS_DENIED`, say that the image is not
   signed with a trusted key, and name it. Do not start it, and unload a handle the firmware returned with
   `SECURITY_VIOLATION`. **Never get around the check** with a loader of dklilo's own.
4. **A locked menu while Secure Boot is on:** no command-line editing and no boot by hand, unless a `password` is set
   and given. `dklilo check` should say when a configuration depends on that and has none.
5. **Signing that survives installs and updates.** `install-uefi` copies the loader over the installed one. Do not
   silently replace a signed loader with an unsigned one while Secure Boot is on. Either accept an already signed
   loader file to install, or refuse with the commands to sign first. Keep the installed paths stable, so a signing
   tool can keep a list of files to sign.
6. **The live ISO.** `dklilo mkiso-images` builds `efiboot.img` with the loader inside. Allow giving it a signed
   loader file, so an ISO can be built for a machine that trusts the builder's key. (This does not make an ISO that
   boots on any machine.)
7. **Say what is not protected** in the documentation: configuration, command line and initramfs.

### Second stage: close the gaps

Please design these now, even if they come later, so the first stage does not block them:

- **A trusted configuration:** `dklilo.conf` signed, or its hash written into the loader before the loader is signed.
  Then the command line and the paths cannot be changed by editing a file.
- **A checked initramfs:** hashes in the trusted configuration, refused when they differ. (A unified kernel image,
  with kernel, initramfs and command line signed as one file, is the other way: check that dklilo starts one
  correctly and does not replace its built-in command line.)

### Later, not asked now

An ISO or loader that starts on any PC without enrolling keys needs `shim` signed by Microsoft, which has its own
review. It would also need SBAT data in the loader and verification of the kernel through shim's protocol, because
the firmware's `LoadImage` does not know shim's keys. Do not make choices now that rule this out.

### Tests asked for

In QEMU with `OVMF_CODE_4M.secboot.fd` (it needs `-machine q35`) and test keys enrolled in a copy of the variables:

1. Signed dklilo and signed kernel boot.
2. An unsigned kernel, and one signed with another key, are refused with the message, and the menu stays usable.
3. An unsigned dklilo is refused by the firmware (this shows the test really enforces Secure Boot).
4. With no password, a command line cannot be edited, nor a kernel booted by hand.
5. `other = windows` with a signed stand-in starts; with an unsigned one it is refused.

## What FenrirOS does on its side

After a dklilo release with the first stage: package the signing tools (`sbctl`, or `sbsigntools` and `efitools`);
sign the loader and each kernel again whenever a package installs a new one; ask dkinstaller for the installer side;
add a Secure Boot boot to the ISO tests. Kernel module signing and lockdown are off today and are a separate
decision.

## When a release is ready

Say what was and was not tested, and tell FenrirOS the release. FenrirOS updates the recipe and makes new ISOs.
