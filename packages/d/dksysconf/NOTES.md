# dksysconf

0.1.0_rc8 (2026-12-25, the user: tag rc.8 and switch the recipe): the release has everything the patch carried (r2-r6 below: selinux-relabel,
  xserver-choice, the dksh helpers, snapshot and the apk hook with /usr/sbin); the patch was checked equal to `git diff v0.1.0-rc.7 v0.1.0-rc.8
  -- src rules.d libexec` and is gone. rules.d is the same as r6's, so the triggers line is unchanged. The apk hook inside apk is still not tried.
r6 (2026-12-23): the apk hook (libexec/apk-commit-hook) tested for /usr/bin/dksysconf, but this package moves the program to /usr/sbin, so the hook exited 0 and never took a
snapshot. The hook now uses /usr/sbin/dksysconf (patch regenerated), and the install proves it with a grep.
r5 (2026-12-23, the user): `dksysconf snapshot` (spec 15.1, the packages backend: create, list, restore, delete, prune), and the apk commit hook that takes a snapshot before each
transaction: /usr/lib/apk/commit_hooks.d/dksysconf-snapshot (apk reads lib/apk/commit_hooks.d; /lib is a link to usr/lib). The patch now also carries src/ (src/snapshot.zig is new,
src/main.zig wires it in): it is `git diff v0.1.0-rc.7 HEAD -- src rules.d libexec` of the dksysconf repository, as before for rules.d and libexec. Tried by hand on the test machine
(restore --yes, both ways); the hook inside apk is NOT tried yet. apk's package cache (/etc/apk/cache) is NOT turned on by this package: a restore can only install a version that the cache
or a repository still has, and the unstable repository drops old versions; enabling the cache grows the disk without a cleanup that keeps what snapshots need, so that is a later step.
/etc/dksysconf/snapshots.toml (enabled, keep, on_failure) is read when it exists; without it the defaults are on, keep 5, warn. To turn it off: enabled = "no".
r4 (2026-12-22, the user: put the X server choice into dksysconf, and port its helper scripts to dksh): patches/rules-and-helpers.patch is `git diff v0.1.0-rc.7 HEAD -- rules.d libexec`
of the dksysconf repository (commit 7706159 and the commits before it): rules.d/55-selinux.toml (it was this recipe's own patch before), rules.d/65-xserver.toml (task
xserver-choice: XLibre or X.org, by the choice in /etc/dksysconf/xserver, never from a trigger; it has no `when`, so the `triggers` line below does not change),
libexec/xserver-select (new) and libexec/pam-selinux, which is a dksh script now (same result on every case of the shell script it replaces). Both are dksh programs
(#!/usr/bin/dksh), so dksh is a runtime dependency (the base image has it). The patch goes when the repository's next release (rc.8, tagged there, not yet pushed) is the
source. The apk trigger script in scripts/ stays POSIX sh on purpose: it runs during every upgrade, must never fail, and is one line.
dksysconf: system setup after packages change (the usysconf idea; /stuff/git/dksysconf): rule files that say which program to run when which directory changes (the caches and databases
programs read: GLib schemas, MIME and desktop databases, font and icon caches, the module index, ...), [[path]] rules (owner, mode, capabilities of paths that exist) and [[member]] rules
(users in groups), a state file and a log for each task, `check` and `run --all` for repair. Added 2026-12-02 (the user gave v0.1.0-rc.1, the first release candidate from the dksysconf
session). A NEW package: no existing recipe is changed (scripts/ is part of a recipe's hash, so editing a package's triggers would rebuild it and what depends on it): this package
declares every directory its rules watch (the `triggers` line below is `dksysconf triggers`' output for rules.d/ of this release; keep them in step) and has the one trigger script.
(rc.1 note, now only partly true: it is in the dkde-devel images, not a dependency of anything) the author's own note is "not yet verified as root: real chroot, setcap, usermod". There is no post-install `run --all`.
The built-in kernel-keep is not written (kernel-keep stays the shell script).
rc.2 (2026-12-05): color and emoji on terminals (--color, NO_COLOR); the rules and triggers are unchanged. The tag was pushed 2026-12-05; the sha256 is of GitHub's archive.
Now in the dkde-devel and dkde-devel-cli images.
rc.4 (2026-12-07, the user): `utils` switches /usr/bin/env too.
rc.3 (2026-12-07, the user): `utils` (rules.d/70-utils.toml; it watches /usr/bin, already declared), only tasks that ran are printed (-v for all), color unless NO_COLOR; the
selinux-policy and kmod-index rules named /usr/bin for semodule and depmod, which are in /usr/sbin, so they never ran. The triggers are unchanged.
Source: the tag archive (the release page has a binary built elsewhere; it is not used).
0.1.0_rc5 (2026-12-09, the user: update my projects): `configs` (the .apk-new files), `restarts` (what still runs replaced files), the `initramfs` rule, [[member]] finds usermod in /usr/sbin.
Triggers now also name /usr/lib/dkinitramfs, /usr/lib/dkinitramfs/hooks/* and /usr/share/plymouth/themes/* (`dksysconf triggers` of this release). The trigger script also prints the two
one-line notices (`configs notice`, `restarts notice`) when something is waiting.
0.1.0_rc6 (2026-12-10): `pam-selinux` (rules.d/45-pam.toml): adds pam_selinux to a local /etc/pam.d/greetd that lacks it (a copy made by an
older image hides the package's file). Its script goes to /usr/libexec/dksysconf; /usr/lib/pam.d is a new trigger directory.
r2-r3 (2026-12-13, the user): patches/selinux-relabel-rule.patch adds rules.d/55-selinux.toml (task selinux-relabel: restorecon over the system directories after
the policy store is rebuilt). New rules are patches to this package until there are enough to merge into the dksysconf repository (which has the
file, commit 7e90023) and cut a release; then the patch goes (rules.d/*.toml is installed by the glob below).
r2 (2026-12-25, the user: seatd and elogind both ran on a laptop; add seat-choice): patches/seat-choice.patch is `git diff v0.1.0-rc.8
  HEAD -- rules.d libexec` of the dksysconf repository (commit 7b49e28): rules.d/66-seat.toml (task seat-choice, no `when`, so the triggers
  line does not change) and libexec/seat-select (dksh): seatd or elogind at boot as /etc/dksysconf/seat says, pam_elogind in greetd's PAM
  file with elogind. The patch goes when rc.9 is released.

- 0.1.0_rc9 (2026-12-31, the user: apply the patch and make the release): the release has seat-choice (r2's patch, which is gone:
  commit 7b49e28 is in the tag) and kernel-keep-prune-linux-zfs (rules.d/10-kernel.toml), the kept-kernels limit for linux-zfs.
  Neither has a `when`, so the triggers line is unchanged. The install checks the new task is there. Not built.
