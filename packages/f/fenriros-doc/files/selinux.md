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

Desktop and console logins run in domains that are permissive (logged, never blocked), because linux-pam has no `pam_selinux`
here and nothing moves a login into the user's own domain.

## dksysconf

`dksysconf` (own repository, GitHub BearzRobotics/dksysconf; recipe `packages/d/dksysconf`, 0.1.0-rc.3) applies the
rule files in `/usr/lib/dksysconf/` and `/etc/dksysconf/`: users, groups, capabilities, triggers. Useful commands:
`dksysconf check`, `dksysconf run --all`, `--dry-run`, `--root DIR`, `--no-chroot`. Colour and emoji are on in a
terminal; `NO_COLOR` or `--color=never` turns them off. Rule directories that are not owned by root or are
group/other-writable are refused. It is in both dkde-devel images and `images/fenriros.toml`.
`tests/iso-install.py` runs it in the installed system.
