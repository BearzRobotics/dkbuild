# fenriros-doc

fenriros-doc: FenrirOS's own handbook (docs/os/*.md in the dkbuild repository) on the installed system, in /usr/share/fenriros/handbook (not /usr/share/doc: dkbuild's splitter moves everything there into a -doc subpackage and the main package would be empty). Added 2026-12-04 (the user:
package the OS docs on the system; cover what Chimera's handbook covers). The text lives in docs/os; files/ holds the copy this package installs and
`tests/sync-os-docs.sh` makes it (`--check` fails when they differ). Rebuild this package after every change to a page. No source: files only.
r13 (2026-12-20, the user): the manual's services section: packages install their services in /usr/lib/dinit.d, /etc/dinit.d is the administrator's.

## History (newest first)

- 1 r16 (2027-01-01, the user): manual-install.md's fstab mounts /dev before /dev/pts (findmnt --verify: "wrong order:
  /dev/pts specified before /dev"). tests/sync-os-docs.sh also brought kernels.md up to docs/os. Not built.
- 1 r16 (2026-12-28): recovery.md and shells.md: bash is static again from bash 5.3-r11 (the user), so it is a recovery
  shell like dash and dksh, and loads no builtins at run time. Not built.
- 1 r16 (2026-12-28): the handbook from what a test machine showed (2026-12-28): prosody.md gives the example
  configuration at /usr/share/prosody (it moved there with prosody r2; the copy command failed) and says where global
  options go; containers.md and mox.md say what was tried; updating.md has using a repository once with -X, and
  upgrading over SSH in tmux; reporting.md has dktest. The copy in files/ had also been behind docs/os for README,
  initramfs and remote-desktop (tests/sync-os-docs.sh). Not built.
- r3 (2026-12-07): tools.md (GNU or util-core/util-unix); encrypted and ZFS roots, splash and text login in
  initramfs.md.
- r4 (2026-12-08): what was checked of encrypted and ZFS installs.
- r6 (2026-12-09): new pages repository-iso.md and hardening.md; kernel arguments for init, dksysconf rc.5 (configs,
  restarts, the initramfs rule), updating after an upgrade, installer rc.15/16, ssh and SELinux.
- r5 (2026-12-08): the same page after installs with dkinstaller rc.13.
- r7 (2026-12-10): build-machine paths and addresses removed from the pages.
- r9: SELinux is permissive by default.
- r8 (2026-12-10, the user): rewritten; new pages recovery, shells, documentation, dual-boot, filesystems, dkbuild.
- r10 (2026-12-13, the user's documentation audit of the OS docs): new page alternatives.md; the console font in
  console.md; profile.d snippets and dksh in shells.md; dkbuild --help; init -d in initramfs.md; the copy in files/
  had been behind docs/os for manual-install, recovery and updating.
- Same r10: installing.md lists the four public ISOs (dkde, dkde-devel, base, rescue); dkde-devel is a new small image
  and the old one is the private uj.
- Same r10, full pass: selinux.md (installer default enforcing, labels by trigger and dksysconf), kernels.md
  (initramfs), boot-loader.md, filesystems.md (snapper), installing.md, hardening.md, wsl2.md (a garbled sentence).
- r11 (2026-12-18, the user): dual-boot.md also gives FenrirOS-uses-local-time as an option for the clock.
- r12 (2026-12-18): kernels.md: linux-debug and linux-gaming are built, not yet booted.
- r14 (2026-12-23): the copies in files/ were behind docs/os (ai-management, containers, mox, prosody, reporting,
  vaultwarden and vpn were missing; eight pages were older); tests/sync-os-docs.sh brought them up.
- r15 (2026-12-23, the user): kernels.md: the linux-libre kernel.
