# GNU tools or the Zig tools (util-core, util-unix)

FenrirOS uses the GNU tools. util-core and util-unix are Zig replacements for many of them, installed beside the GNU ones in `/opt`. Neither is on the ISOs:

    apk add util-core util-unix

There are two ways to use them. Both are experimental.

## The whole system: `dksysconf utils`

Services, scripts and logins all get the Zig commands. Run as root (`dksysconf` 0.1.0-rc.4 or later):

    dksysconf utils status           # which set is in use
    dksysconf utils use zig          # switch; /bin/sh stays as it is
    dksysconf utils use zig --shell  # switch /bin/sh to util-unix's shell too
    dksysconf utils use gnu          # put every original back

Only commands the system already has are switched, `/usr/bin/env` included. Package files are not changed: each switched path becomes a link into `/usr/lib/utils`, and the original is kept in
`/usr/lib/utils/gnu`. After an upgrade or a removal, `dksysconf utils apply` makes the system match the choice again (the `utils-apply` task does this by itself). `man dksysconf` has the details.

Start without `--shell`: boot scripts run under `/bin/sh`.

**If the system stops working**, from any shell, a recovery shell included, one command switches everything back (the kept GNU `ln` is called by its own path, so a broken replacement is not in the way):

    /usr/lib/utils/gnu/ln -sfn sets/gnu /usr/lib/utils/current

With SELinux, use `selinux-policy-targeted` 41.34-r8 or later, which labels `/usr/lib/utils` as programs. On a system that switched before that update: `restorecon -R /usr/lib/utils`.

Zig warns `encountered StaticElfFile` once `env` is the static Zig one, and assumes musl, which is right on FenrirOS.

## Only your logins: `util-core-default`, `util-unix-default`

These packages put `/opt/util-core/bin` or `/opt/util-unix/bin` first on `PATH` at login. Services and scripts with full paths keep using GNU. Remove the package and log in again to go back.

    apk add util-core-default util-unix-default

## Checked

- The switch is covered by `dksysconf`'s tests on a made-up file tree.
- **Not checked** with rc.4: switching on a real or virtual machine, a boot with the Zig tools, and SELinux enforcing with the switch on.
