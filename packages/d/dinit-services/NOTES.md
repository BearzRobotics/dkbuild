# dinit-services

dinit's system services: the boot sequence (filesystems, rootfs check,
modules, udev, rcboot), the login gettys (tty1-6, ttyS0), single-user and
recovery modes, and services for daemons whose packages do not ship one yet
(dbus, dhcpcd, seatd, syslogd, udevd, hwclock). Taken from the DKRescue image (dbus
is new: the system bus for polkit and the desktop); the
hostname now comes from /etc/hostname. Services an image starts at boot are
links in /etc/dinit.d/boot.d, made by `dkbuild image` (`services = [...]`).
sshd and sshd-keys come with openssh.
r2: rebuilt with the empty directories it installs (dkbuild's splitter dropped them).
r3: a /run already mounted (by a live initramfs) is kept, not hidden under a new tmpfs.
r4: rcboot works without D-Bus (machine-id from the kernel), keeps the random
seed in /var/lib, and a missing /etc/hostname no longer fails it.
r5: dhcpcd is /usr/bin/dhcpcd.
r6: rcboot applies sysusers.d and tmpfiles.d at boot (sd-tools), so /run directories exist.
r17-18 (2026-12-05): new `selinux` service (selinux.sh): loads the SELinux policy with `load_policy -i` before udevd (udevd waits for it); does nothing without SELinux in the
kernel, a policy, load_policy or with SELINUX=disabled, and never fails the boot; r18: skips the load when the initramfs (dkinitramfs hook 50-selinux) did it. For the installer: nothing to enable, udevd pulls it in.
r10 (2026-11-29): udevd runs under dinit with readiness notification (eudev's example; r9 started it with --daemon and
could not supervise it); new udev-persist-net keeps the network names written while / was read-only. Needs eudev with
--ready-notify (any 3.2.x or later has it).
r15 (2026-12-01): the `sysctl` service (applies /etc/sysctl.d; nothing did), the `zram-swap` service (half of the RAM as compressed swap when there is no swap). ttyS0 stops restarting after 5 failed starts in 5 minutes (no serial port: it failed every 10 s forever). The `keymap` service for the live images: loads the US layout and the Ctrl+AltGr+Fn console map (kbd r15). dkinstaller writes its own
/etc/dinit.d/keymap on an installed system (the layout chosen at install time) and should add the map to its command line.
r16 (2026-12-02, the user): the text consoles tell agetty the terminal type `linux`, not `linux-c` (terminfo: "Linux console 1.3.6+ for older ncurses"; it has no cursor hide or show, and
writes the palette change and the back-tab differently). tty1 to tty6; the serial console stays vt100.
r27 (2026-12-20, the user): the services and their scripts are in /usr/lib/dinit.d; only boot (with boot.d) and keymap stay in /etc/dinit.d.
r27 also: rcboot.sh labels what sd-sysusers and sd-tmpfiles made (account files, the first two levels of /var/lib, /var/log, /var/cache, /var/spool): they do not set SELinux labels,
so /var/lib/dhcpcd had its parent's type. A hypothesis from the code, not yet confirmed by an AVC.
The links that enable tty2 to tty6 point at /usr/lib/dinit.d/ttyN. A copy in /etc/dinit.d of an older install still wins over the package's file.
r7: the dbus service reports readiness (--print-address writes a line to the pipe once the bus listens). Without it dinit
counted the bus as started when it was only forked, and elogind, started right after, failed with "Failed to connect to
system bus: No such file or directory".
r8: /proc is mounted without hidepid=1, which broke every polkit check (admin prompts, NetworkManager and power actions).
Any user can now see other users' processes, as on most distributions.
r9 also: the boot check skips what is mounted or marked noauto, and the early boot mounts nothing twice (/dev was
mounted again over the kernel's, and once more by `mount -a`). After `mount -a`, dinit checks for its control socket
again and remakes it if something was mounted over /run. hwclock tries --directisa when the clock's interrupt does
not arrive. The mounts use --onlyonce; late-filesystems leaves what is mounted alone (no fsck, no second mount).
r11 (2026-11-29): recovery starts the early filesystems first (without them, after a very early boot failure, sulogin
showed no prompt); single asks for the root password (it gave a root shell to anyone who added "single"), and boot
resumes however its shell ends.
r12: when the early filesystems fail (a broken C library, for one), busybox still mounts /proc, which sulogin needs.
r13 (the user): dinit-tree in /usr/bin, an ASCII tree of what a service needs, for debugging failed boots. Shell
builtins only, so it works when the C library is broken.
r14: dinit-tree says that it is FenrirOS's own tool and not part of dinit.
r19 (2026-12-06, the user): the boot service lists only tty1, so there is always a plain login; tty2 to tty6 are links in
boot.d (scripts/post-install, post-upgrade) and can be disabled or swapped for dkconsole's dktty2 to dktty6. Not built.
Also r19: SELinux labels for /dev, /run and /tmp at boot (selinux.sh, the new selinux-dev service) and for the D-Bus
directories (dbus-prepare), without which they stayed unlabelled (found on the test machine).
r20 (2026-12-07, the user): the `modules` service also reads /etc, /run and /usr/lib/modules-load.d, where cdrkit, ddcutil, flatpak, kio-fuse, openrgb and slirp4netns
list their modules; until now nothing read them. An upgrade relabels /etc/dinit.d for SELinux (selinux-policy-targeted r4). Not built.
r21 (2026-12-07, the user): auxfscheck is a script and takes fsck's status 1 (repaired) as success; with SELinux, /run/systemd and its directories are made and labelled before elogind
starts (selinux.sh): as var_run_t they gave most of elogind's denials.
r22: the /run/systemd directories moved to elogind r10: made here, they told programs that a logind ran when seatd was chosen.
r23 (2026-12-07, the user): the `text-boot` service, for the boot entry that stops at a text login (fenriros.text).
r24 (2026-12-08): rootfscheck leaves a ZFS root alone; it rebooted on every start (found installing to ZFS in a VM).
Also r24: rootrw remounts a ZFS root without mount.zfs, which refused SELinux's "seclabel" option.
r25 (2026-12-08, the user): no busybox. The fallback that mounts /proc after a failed start uses mount, which is static.
r26 (2026-12-13, the user): a larger console font. /usr/bin/consolefont sets the largest Terminus font that still leaves 80x25 on the framebuffer console
(1080p: ter-v32n, 120x33), run by the udev rule 60-consolefont.rules when a framebuffer appears, so also when a video driver (amdgpu) is loaded by hand after boot.
Settings: /etc/consolefont.conf (FONT=auto|none|name). Untested under SELinux (udev runs it). Not built.

## History

- r28 (2027-01-02, the user: dkinstaller issue #1, swap partitions): `filesystems.sh` turns on the swap in /etc/fstab (`swapon -a`) after the mounts; nothing did before, so a swap partition the installer now writes to fstab stayed off. A swap that fails does not fail the boot. `zram-swap` waits for `filesystems`, so a swap partition is on before it looks (it does nothing when swap is already on). The header moved here from package.toml. Not built.
