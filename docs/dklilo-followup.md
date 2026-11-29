# dklilo: follow-up to 0.0.6-rc.1

A request to dklilo from the FenrirOS side (dkbuild), written 2026-11-29. It follows `docs/dklilo-secure-boot.md`.
Part 1 comes first.

## Part 1: under OVMF with an IDE CD, 0.0.6-rc.1 hangs where 0.0.5 gave IoError

### How it was tested

- The FenrirOS desktop live ISO `dkde-devel-20261128-1213` (made with dklilo 0.0.5), and a copy of it in which only
  the loader was replaced: files extracted, `eltorito.bin`, `efiboot.img` and `mbr.bin` made again with the
  0.0.6-rc.1 `mkiso-images`, the same `xorriso` command, then `isohybrid`.
- The loader was built from the release tarball with Zig 0.17.1, `--release=safe -Dcpu=baseline`.
- QEMU 10.2.1 (Ubuntu), KVM, OVMF 2025.11-3ubuntu7.3, `OVMF_CODE_4M.fd`, Secure Boot off, a fresh variable store for
  every boot, 4 GiB, 4 CPUs, default `pc` machine, `-cdrom`, serial log. Old and new boot in turn. A boot passes when
  `login:` appears within 120 s. Other work was running on the host.

### Results so far (the run is not finished)

| loader | boots | reached login | `/boot/vmlinuz: IoError` | nothing within 120 s |
|---|---|---|---|---|
| 0.0.5 | first 7 | 2 | 4 | 1 |
| 0.0.6-rc.1 | first 6 | 0 | 0 | 6 |

SATA CD and USB stick runs come later in the same test and have **no results yet**.

The one 0.0.5 timeout is different: its log holds only a screen control sequence, not even the firmware's boot lines.

### What the new loader printed

All six logs show `Loading /boot/vmlinuz...`, then **one** read message as the last line, and nothing after it. The
LBAs were 5177, 4153, 8249, 9273, 4153 and 6201; otherwise the messages read like this one:

    disk 0: reading 512 sectors of 2048 bytes at LBA 4153: device_error (status 0x8000000000000007), attempt 1 of 4, trying again

So the new reporting works, and shows `EFI_DEVICE_ERROR` on a 1 MiB read, at different places from boot to boot.

### What is NOT known

A retry that succeeds prints nothing (`readPiece` in `src/common/firmwareread.zig` only reports failures). So the log
cannot tell these apart:

1. the second `ReadBlocks` call never returned;
2. it succeeded, and a later `ReadBlocks` call never returned;
3. the boot was still making progress, very slowly, at 120 s;
4. something after the read stopped without printing.

No timed-out boot has been left running longer yet. It is also not known whether the fault is in dklilo, OVMF's
ATAPI driver or QEMU's IDE CD. The same loader has not been tried on real hardware by us.

### Asked

1. Say when a retry **succeeds** (disk, LBA, attempt, time taken), so a hang can be placed.
2. A diagnostic build or option that prints before and after each `ReadBlocks` call (LBA, length, status).
3. Find out whether a `ReadBlocks` call after `EFI_DEVICE_ERROR` returns at all here. If the device needs to be
   recovered first, try `BlockIo->Reset` before the retry. This is an idea to test, not a known fix. The status
   alone does not say what state the device is in, and a call that never returns cannot be retried.
4. Try smaller pieces (for example 64 KiB) and report whether the error rate changes. Not tried by us.
5. Reproduce with `-cdrom` on the `pc` machine. `tests/qemu/l7-uefi-repeat.sh` defaults to 5 repeats and the release
   notes report 3 of each of SATA CD, USB stick and USB CD: add the IDE CD, run **at least 20** of each, and report
   passes, errors and hangs separately.
6. Until this is understood, do not describe the read changes as fixing the boot failures.

## Part 2: Secure Boot, before FenrirOS can release signed files

0.0.6-rc.1 has what the first stage asked for, going by its release notes and documents. We have not booted it with
Secure Boot on.

### Our key layout (please test it)

FenrirOS has two RSA-2048 keys: a CA (`CA:TRUE, pathlen:0`), and a signing certificate issued by it (digital
signature, code signing). **Only the CA certificate is meant to go into the firmware's `db`**; the loader and kernels
are signed with the signing key.

Checked here with **temporary** keys of that shape: the FenrirOS `sbsigntools` 0.9.5 signed the 0.0.6-rc.1 X64
loader, and `sbverify` accepted it against the signing certificate and against the CA alone, and refused it against
an unrelated certificate. **This says nothing about firmware.** Please add an OVMF test with only the temporary CA in
`db`: signed loader and kernel start, others are refused. If the signature has to carry more of the chain
(`sbsign --addcert`), say so.

### Verify the configuration, command line and initramfs

`docs/secure-boot.md` says nothing verifies them, so anyone who can write to the disk chooses the command line and
initramfs, with Secure Boot on. SPEC.md 2 still lists verifying them as a non-goal.

1. Change SPEC.md first: take that out of the non-goals, and write the design and its threat model.
2. With Secure Boot on and verification in use, a changed, missing or unsigned configuration, initramfs or command
   line is refused, with no fallback to unverified ones (that includes other disks' `dklilo.conf`, `iso =` entries,
   editing and booting by hand).
3. **Two cases, which the design has to treat separately:**
   - **Live media:** the contents are fixed when built, so FenrirOS can sign everything ahead of time.
   - **Installed systems:** `dklilo.conf` differs on every machine (the root PARTUUID) and changes with kernel
     updates. The person's machine does **not** have the FenrirOS signing key. A hash built into a FenrirOS-signed
     loader therefore cannot cover it. Say how an owner's own key (which `sbctl` or `sbsign` can use) signs what
     changes, and what a distribution-signed loader does on such a machine.
4. A signed unified kernel image (kernel, initramfs and command line in one signed file) may be the simpler way.
   `docs/secure-boot.md` says dklilo has not tested one: test it with `other =`, including that a command line from
   `dklilo.conf` or the menu cannot replace the built-in one. Even then, say what an unverified `dklilo.conf` can
   still choose.
5. Signing must work with a passphrase-protected key on the signer's machine. No private key goes into a build tree,
   an ISO or the ESP.
6. Keep revocation in view: old signed images stay trusted until revoked.

Kernel module signing and lockdown are FenrirOS's part, not dklilo's.

### Tests asked for

In OVMF with Secure Boot enforced and temporary keys: the CA-only chain above; then, for each of configuration,
command line and initramfs, an unchanged one boots and a changed one is refused; and an unsigned loader is refused by
the firmware, which shows enforcement is real.

## When there is a release

Say what was and was not tested. Do not use FenrirOS's keys or certificates in tests.
