# live-initramfs

The live ISO's initramfs: /usr/lib/live/initrd.img, which `dkbuild image`
puts on the ISO. Its init (from DKRescue) finds the disc by volume label
(root=live:LABEL=..., default FENRIROS), or an .iso file on an exFAT, NTFS,
FAT, UDF or ext partition (Ventoy and the like), mounts /live/rootfs.sfs
under a RAM overlay and switches to dinit. `fenriros.shell` on the kernel
command line stops in a shell first. Runs on dash and the util-linux and
coreutils programs (files/programs, built by files/mkimage); only the kernel's
built-in drivers are used (it carries no modules).
r2: no /run in the live fstab: the /run the initramfs moved into the root holds /run/live (the disc), and a second tmpfs would hide it.
r6 also: it boots only the system image that has its ISO's build ID. Before, a boot stick slower than 3 seconds made it
take the first .iso file on any drive that held a live system, whatever its label or age, and keep that drive mounted.
r6 also: `toram` on the command line copies the system into RAM and lets the disc go (the "-toram" boot menu entry).
r11 (2026-12-09): the live init also hands the kernel's leftover arguments to the live system's init.
r7: a kernel command line that asks for no live system (an installed system's boot entry naming this initramfs)
now stops at once with an explanation and a shell, instead of searching, mounting and unmounting its partitions.
r9 (2026-12-08): the new init is given /dev/console, and the recovery shell's printed hand-over says so (a user's machine needed it).
r10 (2026-12-08, the user): no busybox. The recovery shell is a child of init: mount a system on /newroot and type exit.

## History (newest first)

- 1 r12 (2027-01-01, the user): the live fstab mounts /dev before /dev/pts and /dev/shm (findmnt --verify: "wrong
  order: /dev/pts specified before /dev"). The history above moved here from package.toml. Not built.
