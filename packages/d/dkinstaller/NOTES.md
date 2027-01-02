# dkinstaller

The FenrirOS installer (dkrescue-install): installs the live system onto a
disk, BIOS or UEFI, with dklilo. A static Zig program; its one Zig dependency since 0.0.5
(toml-zig, for the answers files) is fetched on the host (option `zigdeps`),
built for the baseline CPU (%zig_build passes -Dcpu=baseline: a native build
dies with "Illegal instruction" on other CPUs). It needs, on the live ISO:
dklilo at 380a5b3 or later, /run/live/medium visible, live/rootfs.size, and
tzdb (see its docs/ISO-REQUIREMENTS.md; all provided by `dkbuild image`).
0.0.8 (2026-11-27): after a UEFI boot, BIOS can be chosen instead; mount points for manual partitioning (other disks too, kept or formatted).
It uses no new programs. With a separate /var it rewrites the `logfile =` line of dinit-services' `filesystems` service (the line matches r9's).
0.0.7 (2026-11-26): fixes from a review of 0.0.6 (secrets in logs, disks in use, live-system leftovers on the installed system, XFS made so
that GRUB can read it); needs Zig 0.17.1; toml-zig 0.3.0. A system installed with GRUB needs grub 2.12-r7 or later to boot.
0.0.6 (2026-11-20): root filesystem choice (ext2/3/4, btrfs, XFS; ZFS listed but refused) and boot loader choice (dklilo, GRUB, systemd-boot).
The other file system tools and boot loaders are NOT dependencies: the installer looks for them on the live disc (mkfs.btrfs, mkfs.xfs, grub-install,
bootctl ...) and offers only what is there, saying which package is missing for the rest. Images that want them list them (images/dkinstall-test.toml has all).
0.0.5 (2026-11-19): the answers files are TOML (install/answers.toml, dkinstall.toml); earlier files in the old format are not read.
0.0.4 (2026-11-17): autoinstall (`dkrescue-install --auto`, kernel flag dkinstall.auto=1) and the dinit service that runs it (files/dkinstall-auto).
0.0.3 (2026-11-17): SELinux labelling, offline package installs from a repository medium, services/SSH/network/NTP/firewall screens, a chroot shell.
The release tarball is attached to the GitHub release (made with
`git archive --prefix=dkinstaller-<version>/`), so its checksum is stable.
0.0.9_rc10 (2026-12-07, tag v0.0.9-rc.10, commit 5203405; the tag's archive is the source): elogind-prepare and selinux-dev are not offered as switches; unticking the
selinux service disables SELinux; the image's /etc/dkinstaller/target-repositories replaces the target's repositories; runs `dksysconf --root TARGET run --all` after the packages and
before the initramfs and the relabel; an sshd lockout check. Upstream: 158 tests, not run on an ISO.
0.0.9_rc9 (2026-12-06, tag v0.0.9-rc.9, commit 29c8399; no release asset, the tag's archive is the source): SELinux defaults to permissive and
dklilo.conf gets an enforcing=0 entry; service defaults can come from services.d files (none are shipped). Upstream: not run on an ISO yet.
0.0.9_rc8 (2026-12-06, tag v0.0.9-rc.8, commit 5e7c4a2; no release asset, the tag's archive is the source): from rc.7. The image's /etc/dkinstaller/target-issue (dkbuild image:
`target_issue`) is copied to the installed /etc/issue when it exists; without it the installed system keeps base-files' one-line issue. Docs follow the code (SPEC.md, AUTOINSTALL.md).
0.0.9_rc7 (2026-12-05, tag v0.0.9-rc.7, commit 1ff21de; no release asset, the tag's archive is the source): from rc.5. SELinux is the installer's default
mode (enforcing, as AlmaLinux has it); a failed relabel falls back to permissive plus /.autorelabel; the installer links dinit-services' `selinux`
service (r17 or later; r18 skips the load when the initramfs hook already did it) into boot.d, and warns when the policy is there without it.
Users: one screen for root, one per user, more than one user, only administrators in wheel. It no longer writes /etc/issue on the installed
system (images keep `issue` for the live system; `target_issue` in the image is no longer used by the installer). dkconsole's dkttyN may replace the
agetty ttyN; services have a recommended tier. Timezone picker with search. Upstream: not run on an ISO that carries the selinux service.
0.0.9_rc5 (2026-12-04, tag v0.0.9-rc.5, commit a3c54ca): fixes the rc.4 panic in BIOS installs after "Write dklilo.conf" (a24c874: the conditions of the four dklilo.conf steps
pointed into a dead stack frame; docs/bug-data/2026-12-04-dkinstaller-rc4-bios-panic), and brings Space to tick lists, hidden WiFi entry, DNS on one line, upgrade and online
package source, dkinstall-auto hidden, udev-persist-net ticked.
0.0.9_rc4 (2026-12-03, tag v0.0.9-rc.4, commit ddb318c; unit tests did not complete on the author's machine): dkinitramfs run in the target before the boot loader step and the initrd line in the entries, rootwait on every command line, first user in wheel,video,render,audio,input,cdrom,plugdev,dialout,lp,kvm (groups created when missing).
0.0.9_rc3 (2026-12-02, the user gave the tag v0.0.9-rc.3; no GitHub release or asset yet, so the tag's archive is the source: switch to the release
tarball when there is one): the changes asked for after the GMKtec G3S test: the Ctrl+AltGr+Fn console map in the keymap service (kbd r15), the
microcode image first in the boot entries (cpu-microcode), no dkinstall-auto on the installed system, no filesystem labels, product names in the boot menu.
0.0.9_rc1 (2026-11-29, the user gave this pre-release, 0.0.9-rc.1): Windows protection and dual boot (free space,
menu entry), fixes for the UEFI-variables read and the empty home directory. Upstream: unit tests only, no install made.
0.0.9_rc11 (2026-12-07, the user): encrypted root (LUKS), ZFS root, `splash` on the default entry, a text-login entry by choice. Upstream: unit tests only.
0.0.9_rc12 (2026-12-07, the user): unattended encryption with an SSH public key (`encrypt_public_key`); runs `age`, so it is a rundep.
0.0.9_rc13 (2026-12-08): finds dkinitramfs and dksysconf in /usr/sbin (rc.12 refused encrypted and ZFS installs, and skipped the
initramfs rebuild and dksysconf steps on every install); setfiles labels each separate file system. Upstream: unit tests only.
0.0.9_rc14 (2026-12-08, the dkinstaller session, asked by the user): mount points for other drives; SELinux defaults to enforcing; DNS server list.
0.0.9_rc16 (2026-12-09, the dkinstaller session): chowns formatted data drives to the first user; the snapshot layout (btrfs subvolumes @, @home, @snapshots, @cache, @log; ZFS rpool/var/log and rpool/var/cache; a separate ext4 /boot; "System snapshots" screen); a cleanup step that removes the other boot loaders, rescue-tools, dkinstaller, live-initramfs. Needs the btrfs tool in the image (there). Unit-tested only until the ISO test.
0.0.9_rc17 (2026-12-10, the dkinstaller session): "Shrink Windows to make room" (UEFI/GPT), read-only NTFS checks on every NTFS partition,
XFS/ZFS roots under dklilo with a separate ext4 /boot (ZFS no longer needs the whole disk). The shrink needs ntfsresize and ntfs-3g.probe
(ntfs-3g, a rundep). Not installed or booted upstream.
0.0.9_rc15 (2026-12-08, the dkinstaller session, asked by the user): a drive with no partitions can be used whole; NTFS partitions can be mounted.
2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which is for the
administrator: overrides and the boot.d links that enable a service).
0.0.9-rc.18 (2026-12-10, the user): new users get dksh; dksysconf runs without colour.
0.0.9_rc20 (2026-12-20): dinit services are looked for in /usr/lib/dinit.d (selinux, filesystems, text-boot; /etc/dinit.d still accepted); every text console tty1..tty12 / dktty1..dktty12 is a choice in the services list. Same build steps. Pre-release the user opted into.
0.0.9_rc19 (2026-12-13, the documentation-audit session's release; pre-release the user opted into). Same build steps.
0.0.9_rc21 (2026-12-25, the user's release; pre-release the user opted into): guided network setup lists every interface and configures only the one
  picked (DHCP, static, disabled, default; WiFi), DNS and search domain apart (manual network setup did not work in rc20). The permissive sed still
  applies (checked against the release: 3 of 3). Same build steps.
0.0.9_rc23 (2026-12-25, tagged on the user's request; rc22 was tests and docs only): seatd and elogind never both (a conflict on the services
  screen, refused by the plan); the seat that is on goes to /etc/dksysconf/seat and dksysconf's seat-select apply runs in the new system. The
  permissive sed still applies (3 of 3). Same build steps.

- 0.0.9_rc24 (2026-12-31, the user: ship both kernels; released on the user's request): an image can carry linux and linux-zfs. The
  installer reads the kernel-keep manifests; a system with ZFS boots linux-zfs and linux is removed, any other boots linux and
  removing zfs takes linux-zfs. dkinitramfs gets --release. The permissive sed still applies (3 of 3). Same build steps. Not built.
- 0.0.9_rc25 (2027-01-01, the user: fix the fstab order and release): the installed fstab mounts /dev before /dev/pts
  (findmnt --verify: "wrong order: /dev/pts specified before /dev"); a test checks the order. The permissive sed still
  applies (3 of 3). Not built.
- 0.0.9_rc26 r1 (2027-01-02, the user: release rc.26): the copied system is labelled before the users are made when the live system runs SELinux (chpasswd failed with "Module is unknown" on the enforcing live ISO).
- 0.0.9_rc27 r1 (2027-01-02, the user: fix dkinstaller issue #1): swap partitions with existing partitions (needs dinit-services r28, which turns on fstab swap at boot), and the new system's /proc is mounted before the root password: rc.26's labelling alone still failed chpasswd under enforcing ("Authentication token manipulation error"; pam_unix needs /proc/self/attr/fscreate in the target). Not built.
