# selinux-policy-targeted

selinux-policy-targeted: Red Hat's SELinux policy (Fedora's selinux-policy, the upstream of RHEL's and
AlmaLinux's), the `targeted` type with MCS, modular, built as loadable modules (base.pp and
about 400 module packages) that are linked into the policy store when the package is installed
(scripts/post-install runs semodule). Source: fedora-selinux/selinux-policy, a pinned rawhide
commit (5df1131, 2026-11-12: version 41.34; the contributed modules are in the tree since the
`contrib` merge) with container-selinux (containers/container-selinux v2.251.0, a pinned second
source: podman, Incus and Docker modules, copied into policy/modules/contrib as the project's
INSTALL says). Build flow from the project's INSTALL and Rules.modular: `make bare conf`
with dist/targeted/*.conf (modules.conf, booleans.conf, setrans.conf, users), `make base modules`,
`make install install-headers install-appconfig` into the package.
FenrirOS differences (wip/queue/selinux/NOTES.md): Fedora's file contexts name Fedora's paths; this
system has a musl dynamic linker in /usr/lib, dinit (not systemd) as init and /etc/dinit.d for
services. files/fenriros.{te,fc,if} is a first local module that labels them (musl's loader, dinit and
its tools, the service directory); per-service domains are not written. The policy is for permissive
mode (the default of /etc/selinux/config here) until the denials seen on a running system are
resolved with audit2allow.
UNVERIFIED: the exact make variables (MLS_CATS, MCS_CATS, DISTRO=redhat), whether the
Makefile needs the Python selinux module (support/genhomedircon is Python), and the store
creation at install time. Not built (queued, wip/queue): expect first-build fixes.
r13 (2026-12-20, the user): the dinit services and their scripts are in /usr/lib/dinit.d now: fenriros.fc labels them as /etc/dinit.d was (the *.sh as
initrc_exec_t, or an enforcing boot stops in rcboot.sh again). Also /usr/lib/dhcpcd-run-hooks as dhcpc_hook_exec_t (the policy expects it in
/usr/libexec): a label found missing on the server ISO; whether it is all that enforcing mode denied dhcpcd is not known (no AVCs yet). Not built, not booted.

## History (newest first)

- 41.34 r14 (2026-12-28): scripts/trigger compiles file_contexts.bin and file_contexts.homedirs.bin again before it
  relabels. They are compiled regular expressions, tied to the pcre2 they were built with: after pcre2 10.49 -> 10.50
  every restorecon printed "Regex version mismatch" (found on the build server's upgrade, 2026-12-28; libselinux falls
  back to the text files, slowly). sefcontext_compile takes about 0.05 s, so it runs at every trigger, written to a
  temporary file and moved into place; a failure leaves the old file. Package dates are fixed (reproducible), so
  comparing them with pcre2's would not work. Not built.
- 41.34 r14 (2026-12-28): fenriros.te lets getty_t run unlabelled files (unlabeled_t: getattr open read map execute
  execute_no_trans), the user's call: during an upgrade apk writes a new /sbin/agetty before the label trigger runs, and
  dkconsole, latched into its fallback getty after crashing in the upgrade, was refused it, so every dktty VT on the
  test machine had no login (2026-12-28). checkmodule compiled the module on the test machine. r14 is not built yet, so
  no bump. Not built.
- 41.34 r14 (2026-12-25, the user: build the SELinux support): /usr/share/selinux/devel/Makefile (a link to the installed module Makefile), so a
  package can build its own module (flatpak r4 does). scripts/post-install and post-upgrade also load the modules packages leave in
  /usr/share/selinux/packages (*.pp, *.pp.bz2): a package installed before the policy (an image) has its module loaded then.
- 41.34 r12 (2026-12-14, found on the user's laptop by the dkde session): unconfined_r may enter gnome_atspi_t (fenriros.te). The session's dbus-daemon could not start
  org.a11y.Bus (the role change was refused with EACCES; no AVC). Not built; the rule is untested.
- 41.34 r11 (2026-12-13, found on the user's laptop with the dkde session): Fedora's init.fc labels /usr/bin/startx initrc_exec_t (a systemd-era start-up
  script). Here startx is only the shell script that starts the X session (xinit's startx, run by `dkde-session --x11`), so the user's session
  went from unconfined_t to initrc_t (system_r) at startx, and everything under it stayed there: the session's dbus-daemon became system_dbusd_t
  (not a user bus), was refused the home directory (`search` user_home_dir_t), could not start gvfsd or org.a11y.Bus (denied noatsecure into
  unconfined_service_t and gnome_atspi_t), and dkde-files waited minutes for the volume monitors. The line is removed from init.fc (setup): startx is
  bin_t, the session stays in unconfined_t. scripts/post-upgrade relabels /usr/bin/startx (a policy-only upgrade changes no folder, so the relabel trigger does not run).
  Also r11 (the user): fenriros.te allows noatsecure, rlimitinh and siginh on the login transitions (getty_t -> local_login_t, sshd_t and xdm_t -> unconfined_t / chkpwd_t, boot
  transitions): without rlimitinh a session lost the limits pam_limits set for it.
- 41.34 r10 (2026-12-11, the user): an apk trigger relabels the folders each transaction changes (scripts/trigger). Found on a
  laptop in enforcing mode: after `apk upgrade` replaced /usr/bin/login nobody could log in. apk matches a `*` within
  one path component only, hence one pattern for each depth.
- 41.34 r9 (2026-12-10, the user): dksh is a shell, dkconsole a getty, and the rules dkconsole needs under enforcing (tried on a laptop as a
  local module: docs/selinux/fenriros-dkconsole.cil).
- 41.34 r8 (2026-12-07): file contexts for dksysconf's tool switch (fenriros.fc): /usr/lib/utils was lib_t.
- 41.34 r7 (2026-12-07): enforcing, a reboot or power off hung with the services stopped (init_t may not `share` with unconfined_service_t); see fenriros.te.
- 41.34 r6: the install scripts give base.pp to semodule with -i (-b is deprecated and warned at every upgrade).
- 41.34 r5 (2026-12-07, the user): rules for what the test machine logged with the module loaded: the desktop's reboot and shut down (elogind to dinit), dbus-daemon, dinit's console
  setting; the domains of desktop and console logins are permissive until linux-pam has pam_selinux (they would stay in xdm_t and local_login_t).
- 41.34 r4 (2026-12-07, the user; found on the test machine by dkinstaller): /etc/dinit.d/*.sh are initrc_exec_t. They ran as init_t, which may not create utmp, and the enforcing boot stopped
  in rcboot.sh. The installed scripts have to be relabelled (scripts/post-upgrade). Not built, not booted.
  Also r4: the fenriros module is in the package for the first time. dist/targeted/modules.conf ends without a newline, so the line added to it was glued to the last one
  (`go_fdo_server = modulefenriros = module`) and both modules were left out: none of fenriros.te or .fc was ever in a policy (r3 and before). The module was compiled and
  linked into a copy of the test machine's policy store; the build now fails without fenriros.pp.
- 41.34 r3 (2026-12-06, found on the test machine with dkinstaller):
  - config/file_contexts.subs_dist is installed. `make install-appconfig` leaves it out, so /usr/sbin was not read as
  /usr/bin and sshd, syslogd, NetworkManager, udevd, firewalld, crond, avahi and agetty were all bin_t. Its `*` lines
  (systemd extension directories) are dropped: libselinux 3.11 may refuse the whole file over them.
  - fenriros.fc: dinit under /usr/bin, where it is installed; elogind gets systemd-logind's label.
  - scripts/post-upgrade: the policy is rebuilt on upgrade too, not only on first install.
  - fenriros.te: the initramfs's /init (kernel_t) may run busybox (root_t); an enforcing boot hung without it.
  Not built; the enforcing boot is untested.
