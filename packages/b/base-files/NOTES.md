# base-files

The base layout of a FenrirOS root: directories, the usr-merged links
(/bin, /sbin, /lib, /lib64 -> /usr/..., as on DKRescue), and /etc: users and groups, fstab
(without the root line, which installing writes), hosts, profile, shells,
os-release. Taken from the DKRescue image, without its live `rescue` user.
System users for the tree's daemons are here, not in install scripts:
dbus (the bus daemon runs as dbus, -Ddbus_user=dbus), sshd (openssh), dhcpcd. polkit adds polkitd itself.
Every account starts locked; an image sets passwords.
r2: rebuilt with the empty directories it installs (dkbuild's splitter dropped them).
r7: root has ~/.profile, ~/.shrc, ~/.bashrc and ~/.bash_profile (the skel files).
r3: /etc/skel/.profile, so a new user (useradd -m, the installer) gets a working login shell.
r4: the sgx group, which udev rules name (Intel SGX devices).
r5: a full /etc/skel (.profile, .shrc, .bashrc, .bash_profile, ~/.local/bin) and /etc/shrc,
    so aliases (ls --color=auto) and the prompt work in every interactive shell, dash or bash;
    /etc/profile reads profile.d and sets EDITOR=msedit; root's shell is bash (dash stays /bin/sh).
r+1: group plugdev (46): libmtp's udev rules give phones and cameras (MTP/PTP) to it, libsigrok's
rules the logic analysers; the desktop users are in it.
r8 (2026-11-29): group "clock" (eudev 3.3.0 gives the RTC and PTP devices to it).
r9 (2026-12-02): /etc/sysctl.d/10-fenriros.conf (nothing applied kernel settings: fs.protected_symlinks and fs.protected_hardlinks were 0, kptr_restrict and
dmesg_restrict 0; applied by dinit-services' `sysctl` service) and LANG=C.UTF-8 in /etc/profile (it was empty: no locale, ASCII fallbacks).
r10 (2026-12-10): /usr/bin/dksh in /etc/shells.
r11 (2026-12-10, the user): /etc/profile puts /usr/local/sbin and /usr/local/bin on PATH; programs installed there were not found.
r12 (2026-12-11, the user): os-release names the project home page, fenriros.dev (the domain is the user's; the site is not live yet), a bug-report URL and BUILD_ID=rolling (there is no numbered release; ISOs are named by date).

## History (newest first)

- 1 r13 (2027-01-01, the user): fstab mounts /dev before /dev/pts and /dev/shm (findmnt --verify: "wrong order:
  /dev/pts specified before /dev"). The history above moved here from package.toml. Not built.
