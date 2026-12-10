# SELinux and dksysconf

## SELinux

The kernel has SELinux built in. The policy comes from `selinux-policy-targeted` (Red Hat's), with the userspace in
`libselinux`, `policycoreutils` and friends. The shipped `/etc/selinux/config` is **permissive**, so live sessions and package-only installs (no installer) run permissive.
The installer (since dkinstaller 0.0.9-rc.9) defaults the installed system to **permissive**; the user can choose enforcing or disabled
in the screens, or with `selinux = "permissive"|"enforcing"|"disabled"` in an autoinstall file. If the new system cannot be
labelled, enforcing falls back to permissive (a soft step: it only warns).

How the policy gets loaded, in order:
1. **initramfs** (`dkinitramfs` r3 or later): hook `post-mount.d/50-selinux` writes the newest policy to
   `/sys/fs/selinux/load` after the root is mounted, so init starts in its own domain.
2. **dinit**: the `selinux` service (`dinit-services` r18) runs `load_policy -i` if the initramfs did not. `udevd`
   waits for it, so nothing needs enabling. Init then stays in the kernel's context for that boot.

Checks on a running system: `getenforce`, `cat /proc/1/attr/current` (should not be `kernel`).

What the installer does: sets up the policy store, relabels the target (`setfiles`), regenerates the initramfs and writes
`SELINUX=` in `/etc/selinux/config`. By hand, enforcing needs correct labels first; set `SELINUX=enforcing` in the config
or pass `enforcing=1` on the kernel command line.

## Fixing labels (`restorecon`)

Every file carries an SELinux label, and the policy says which one it should have. apk does not set labels: a file a package
installs or upgrades takes its directory's label, which is often the wrong one (a program then runs without its own domain, or
is refused). Until something does it automatically, relabel after installing or upgrading packages, and before switching to
enforcing:

    restorecon -RF /usr /etc /var /root /home    # as root
    restorecon -RnvF /usr /etc                   # only list what is wrong, change nothing
    matchpathcon /usr/sbin/sshd                  # what the policy wants for one path

`ls -Z` shows `?` here (coreutils is built without SELinux); to see a file's label use
`getfattr -n security.selinux /path`.

When something is refused, `dmesg | grep avc:` shows what. `permissive=0` means it was blocked, `permissive=1` that it was only
logged. `setenforce 0` stops blocking until the next boot; `enforcing=0` on the kernel command line boots that way.

Logins over ssh are to go through `pam_selinux` and run in the user's own domain (`unconfined_t` for an ordinary user): `linux-pam` r2, `openssh` r9 and `linux-pam-base` r2 are written for this and **not built or tested yet** (before them an ssh shell stays in `sshd_t`: no job control, no writes to `~/.local/state`). Desktop and console
logins do not go through it yet: nothing moves them out of their login domains, which are permissive (logged, never blocked).

## dksysconf

`dksysconf` (own repository, GitHub BearzRobotics/dksysconf; 0.1.0-rc.5 is released, the recipe `packages/d/dksysconf` ships an older one until it is updated) applies the
rule files in `/usr/lib/dksysconf/` and `/etc/dksysconf/`: users, groups, capabilities, triggers. Useful commands:
`dksysconf check`, `dksysconf run --all`, `--dry-run`, `--root DIR`, `--no-chroot`. From rc.5:

- `dksysconf configs` goes through the `FILE.apk-new` files apk leaves beside configuration you changed: keep yours, override with the new one (yours is kept as `FILE.apk-old`, with the same owner, mode and label), diff, edit or skip. `passwd`, `shadow`, `group`, `gshadow`, `sudoers` and `fstab` are never replaced unless you answer. `/etc/dksysconf/configs.toml` sets a default and per-file answers; `DKSYSCONF_CONFIGS=ask|keep|override|skip` overrides it (`sudo` drops the variable: `sudo DKSYSCONF_CONFIGS=ask dksysconf configs`).
- `dksysconf restarts` lists what still runs files an upgrade replaced: dinit services (restart them with `dinitctl restart NAME`), other processes, and a newer distribution kernel than the running one. It restarts nothing.
- A rule `initramfs` remakes the initramfs of the distribution's kernels (`kernel-keep initramfs`) when a dkinitramfs hook, the SELinux policy or a splash theme changes. Your own kernels and initramfs files are not touched.

Tested 2026-12-09 as root in a QEMU VM installed from `dkde-devel-20261209-0616` (permissive and enforcing): `run --all`, `--root` with a real chroot, `setcap`, `usermod`, `configs`, `restarts`, and booting the remade initramfs. The only refusal under enforcing was the known `restorecon` read of `/dev/null` early in boot. Colour and emoji are on in a
terminal; `NO_COLOR` or `--color=never` turns them off. Rule directories that are not owned by root or are
group/other-writable are refused. It is in both dkde-devel images and `images/fenriros.toml`.
`tests/iso-install.py` runs it in the installed system.
