# SELinux and dksysconf

## SELinux

SELinux limits what each program may do, on top of file permissions. FenrirOS uses Red Hat's targeted policy. Live ISOs run **permissive** (violations are
logged, nothing is blocked). The installer defaults to **permissive**; enforcing can be chosen, but an enforcing install does not yet boot reliably.

```sh
getenforce                  # Enforcing, Permissive or Disabled
sudo setenforce 0           # permissive until the next boot
dmesg | grep avc:           # what was refused; permissive=0 means it was blocked
```

The permanent setting is `SELINUX=` in `/etc/selinux/config`. For one boot, add `enforcing=0` or `selinux=0` to the kernel command line.

## Labels

Every file has a label that the policy acts on. `apk` does not set labels, so after installing or upgrading packages, and always before switching to
enforcing:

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
| `dksysconf check` | checks the rule files |
| `dksysconf run --all` | applies them (`--dry-run` shows what would happen) |
| `dksysconf configs` | goes through `.apk-new` configuration files after an upgrade |
| `dksysconf restarts` | lists what still runs files an upgrade replaced |
| `dksysconf utils` | switches between the GNU and Zig tools (tools.md) |

See `man dksysconf`.
