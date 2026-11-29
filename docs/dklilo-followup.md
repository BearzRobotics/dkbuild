# dklilo: follow-up to 0.0.6-rc.1

A request to dklilo from the FenrirOS side (dkbuild), written 2026-11-29. It follows `docs/dklilo-secure-boot.md`.
Part 1 comes first.

## Part 1: under OVMF with an IDE CD, retrying does not recover a failed read

**Corrected 2026-11-29.** An earlier version of this file said 0.0.6-rc.1 hung. It does not: our 120 s limit was too
short. One boot left running longer printed all four attempts and gave up.

### How it was tested

- The FenrirOS desktop live ISO `dkde-devel-20261128-1213` (made with dklilo 0.0.5), and a copy of it in which only
  the loader was replaced: files extracted, `eltorito.bin`, `efiboot.img` and `mbr.bin` made again with the
  0.0.6-rc.1 `mkiso-images`, the same `xorriso` command, then `isohybrid`.
- The loader was built from the release tarball with Zig 0.17.1, `--release=safe -Dcpu=baseline`.
- QEMU 10.2.1 (Ubuntu), KVM, OVMF 2025.11-3ubuntu7.3, `OVMF_CODE_4M.fd`, Secure Boot off, a fresh variable store for
  every boot, 4 GiB, 4 CPUs, serial log, old and new in turn, 20 each. A boot passes when `login:` appears in 120 s.
- **A flaw:** the old ISO was on a hard disk that was having I/O stalls and the new one on an NVMe disk, so the two
  did not have equal conditions. Other work was running on the host. The IDE CD was therefore run again with both on one
  disk (below).

### Results

| drive | loader | reached login | `IoError` seen | timed out after a read message | timed out with no firmware or loader text |
|---|---|---|---|---|---|
| `pc` IDE CD | 0.0.5 | 7/20 | 9 | none | 4 |
| `pc` IDE CD | 0.0.6-rc.1 | 0/20 | none within 120 s | 17 | 3 |
| `q35` SATA CD | 0.0.5 | 15/20 | none | none | 5 |
| `q35` SATA CD | 0.0.6-rc.1 | 18/20 | none | none | 2 |
| USB stick (xhci) | 0.0.5 | 18/20 | none | none | 2 |
| USB stick (xhci) | 0.0.6-rc.1 | 19/20 | none | none | 1 |

The boots with **no text at all** (not even the firmware's boot lines) happened with both loaders; nothing shows that
dklilo had started, and they may come from the test setup. Leaving them out, every SATA and USB boot reached login
with either loader, and **all the loader failures seen were on the IDE CD**: 0.0.5 failed 9 of 16, 0.0.6-rc.1 had
not succeeded in any of 17 (all of which showed a read message).

### The IDE CD again, both ISOs on one disk

Same settings, `pc` IDE CD only, old and new in turn, 20 each. **Use these figures rather than the IDE rows above.**

| loader | reached login | `IoError` | timed out after a read message | timed out with no firmware or loader text |
|---|---|---|---|---|
| 0.0.5 | 11/20 | 8 | none | 1 |
| 0.0.6-rc.1 | 2/20 | none within 120 s | 15 | 3 |

Leaving out the boots with no text: 0.0.5 reached login in 11 of 19, 0.0.6-rc.1 in 2 of 17. Neither of those 2
printed a read message, and none of the 15 that did reached login within 120 s. So 0.0.6-rc.1 also printed a first
read error in more boots (15 of 17) than 0.0.5 failed with `IoError` (8 of 19). **We infer, but have not shown, that
its way of reading meets the error more often**; please compare the two read patterns. The unequal disks do not
explain the gap between the loaders.

### The boot that was left running

    (about 78 s)  disk 0: reading 512 sectors of 2048 bytes at LBA 5177: device_error (status 0x8000000000000007), attempt 1 of 4, trying again
    (about 180 s) ... same LBA ..., attempt 2 of 4, trying again
    (about 282 s) ... same LBA ..., attempt 3 of 4, trying again
    (about 386 s) ... same LBA ..., attempt 4 of 4, giving up
                  /boot/vmlinuz: IoError

Times are from the start of QEMU. This is **one** boot. In it, each retry took about 102 s to fail, on the same 1 MiB
piece, and none succeeded. The new reporting did its job. In the 17 other boots only the first message had appeared
by 120 s, which fits this, but they were not left running. (It is from the first run.) The LBA of the first failure varied from boot to boot.

It is not known whether the fault is in dklilo, OVMF's ATAPI driver or QEMU's IDE CD. We have not tried this loader
on real hardware.

### Asked

1. After `EFI_DEVICE_ERROR`, try to recover the device before retrying, for example with `BlockIo->Reset`, and see
   whether a later attempt can succeed. This is an idea to test, not a known fix.
2. Try smaller pieces (for example 64 KiB, or smaller after a failure) and report whether errors still occur. Not
   tried by us.
3. Say when a retry succeeds, and show that something is happening during a long wait: for some six minutes the
   screen showed one line per 100 s, and the first only after over a minute.
4. Reproduce with `-cdrom` on the `pc` machine. `tests/qemu/l7-uefi-repeat.sh` defaults to 5 repeats and the release
   notes report 3 of each of SATA CD, USB stick and USB CD: add the IDE CD, run **at least 20** of each, with a time
   limit long enough for the retries, and report passes, errors and timeouts separately.
5. Until this is understood, do not describe the read changes as fixing the boot failures.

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
