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

- 41.34 r14 (2026-12-28): fenriros.te lets getty_t run unlabelled files (unlabeled_t: getattr open read map execute
  execute_no_trans), the user's call: during an upgrade apk writes a new /sbin/agetty before the label trigger runs, and
  dkconsole, latched into its fallback getty after crashing in the upgrade, was refused it, so every dktty VT on the
  test machine had no login (2026-12-28). checkmodule compiled the module on the test machine. r14 is not built yet, so
  no bump. Not built.
