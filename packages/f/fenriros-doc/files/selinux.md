# SELinux and dksysconf

## SELinux

SELinux limits what each program may do, on top of file permissions. FenrirOS uses Red Hat's targeted policy. Live ISOs run **permissive** (violations are
logged, nothing is blocked). The installer's screen defaults to **enforcing** (permissive and disabled can be chosen); a system installed in enforcing mode has an extra
boot entry "(SELinux permissive)" in dklilo's menu to start from when something is refused. The image's own `/etc/selinux/config` says `permissive`. Two parts of a desktop
session are still permissive in the policy: the display manager's session and the console login (`xdm_t`, `local_login_t`).

```sh
getenforce                  # Enforcing, Permissive or Disabled
sudo setenforce 0           # permissive until the next boot
dmesg | grep avc:           # what was refused; permissive=0 means it was blocked
```

The permanent setting is `SELINUX=` in `/etc/selinux/config`. For one boot, add `enforcing=0` or `selinux=0` to the kernel command line.

## Labels

Every file has a label that the policy acts on. `apk` does not set labels itself, but two things do it for you: a trigger of the policy package gives the entries of the folders
an `apk` transaction changed the policy's labels (only a wrong type, never the user part), and the `selinux-relabel` task of `dksysconf` relabels the whole system when the policy changes
(`/usr`, `/etc`, `/opt`, `/srv` and the parts of `/var`; not `/home`, `/tmp`, `/run`, `/boot` or `/mnt`). By hand, for example before switching to enforcing, or for what those leave out:

```sh
sudo restorecon -RF /usr /etc /var /root /home
restorecon -RnvF /usr /etc                      # only show what is wrong
matchpathcon /usr/sbin/sshd                     # what a path should be
getfattr -n security.selinux /path              # what it is
```

## dksysconf

`dksysconf` applies the system's setup rules (users, groups, capabilities, triggers) from `/usr/lib/dksysconf/` and `/etc/dksysconf/`.

| Command | Does |
|---|---|
| `dksysconf list`, `status`, `show NAME` | the tasks, whether each is up to date, one task in detail |
| `dksysconf triggers` | the folders whose change runs a task |
| `dksysconf check` | checks the rule files |
| `dksysconf run --all` | applies them (`--dry-run` shows what would happen) |
| `dksysconf configs` | goes through `.apk-new` configuration files after an upgrade |
| `dksysconf restarts` | lists what still runs files an upgrade replaced |
| `dksysconf utils` | switches between the GNU and Zig tools (tools.md) |

See `man dksysconf`.
