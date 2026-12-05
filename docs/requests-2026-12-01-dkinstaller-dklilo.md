# Requests for dkinstaller and dklilo (from the GMKtec G3S bug hunt, 2026-12-01)

These are for the projects that are not edited from this repository. Evidence and data: `docs/bug-report-2026-12-01-gmktec-g3s.md` and
`docs/bug-data/2026-12-01-gmktec-g3s/` (numbers below). Each item says what to change and how to test it. Nothing here was built into either project.
The dklilo items are written as behaviour and tests only.

## dkinstaller

1. **Do not keep `dkinstall-auto` on the installed system** (file 07). The live images enable it (`/etc/dinit.d/boot.d/dkinstall-auto`), the
   installer copies the live system, and on the installed system it waits for the console forever, so the `boot` service never completes.
   Change: when installing, remove `/target/etc/dinit.d/boot.d/dkinstall-auto` (and the unit file, `/etc/dinit.d/dkinstall-auto`, if the installed
   system has no use for it).
   Test: after an installation, boot it and run `dinitctl list`: there is no `dkinstall-auto` line, and `boot` is started.

2. **Write the keymap service with the Ctrl+AltGr+Fn map, for every layout** (files 05, 10, 16, 19, 33, 34). It writes `/etc/dinit.d/keymap` with
   `command = /usr/bin/loadkeys -q <layout>`. On the console the right Alt key is AltGr, so Ctrl + right Alt + F1..F12 switch to no console, while Ctrl + left Alt
   do; Ubuntu's console keymap makes both work. `kbd` r15 (not built yet) ships `/usr/share/keymaps/fenriros/ctrl-altgr-fn.map`: twelve lines,
   `altgr control keycode N = Console_K` for the function keys (59 to 68, 87, 88 = F1 to F12 = consoles 1 to 12), so Ctrl+AltGr+F1..F12 switch consoles.
   It is safe for every layout, also those that type characters with AltGr (German, French, Spanish ...): nothing is typed with Ctrl+AltGr+a function key.
   Change: `command = /usr/bin/loadkeys -q <layout> /usr/share/keymaps/fenriros/ctrl-altgr-fn.map`, the layout first and the map after it (loadkeys only overwrites
   what a map defines, it never clears an earlier one). Add the map only if that file exists (an older `kbd` does not have it). Do **not** use
   `ralt-is-alt.map` for every layout (it makes the right Alt key a plain Alt and would break AltGr typing); it is there only for layouts that have no AltGr
   characters, and the installer does not need it.
   Test (clean boot of the G3S, file 33): without the map Right Ctrl + Right Alt + F2 stays on tty1 and Left Ctrl + Left Alt + F2 goes to tty2; after loading the map
   Right Ctrl + Right Alt + F2 and Left Ctrl + Right Alt + F2 go to tty2, Right Alt + F2 alone does nothing new, and the left-hand keys are unchanged.
   The live images' own `keymap` service (dinit-services r15) loads `us` and the same map.

3. **Boot entries need the microcode image first.** The installed `/boot/dklilo.conf` has no `initrd` line, so the CPU runs the BIOS's old microcode
   (`old_microcode: Vulnerable`; files 14, 15). The new package `cpu-microcode` (Intel's and AMD's microcode together) installs `/boot/microcode.img`. dklilo joins
   repeated `initrd =` lines in order.
   Change: if `/boot/microcode.img` exists, write `initrd = /boot/microcode.img` in every entry, before the system's own initrd if it has one.
   Test: boot the installed system; `dmesg | grep -i microcode` shows the early update (a newer `Current revision` than the BIOS's, 0x1a on the G3S), and
   `/sys/devices/system/cpu/vulnerabilities/old_microcode` is no longer `Vulnerable`.

4. (small) The installed `/etc/issue` is `Welcome (\l)`. It shows the console name once `util-linux` r6 is installed (before that, `agetty` printed no issue at all, file 12).
   Suggested text (agetty's escapes, single backslashes in the file: `\r` kernel release, `\l` console name):

       FenrirOS \r (\l)

       Switch text consoles with Ctrl+Alt+F1 to F6. If a desktop is installed it is on console 7 (Ctrl+Alt+F7).

   (A blank line after it. Without a desktop, leave out the second sentence.)

5. **No filesystem labels, and product names in the boot menu** (checked on the installed G3S, 2026-12-01). The installer labels the root filesystem
   `dkrescue` and the boot partition `ESP`, and the generated boot menu entries are called `dkrescue` and `dkrescue-safe`. The user's view: the filesystems should
   probably not be labelled at all; dklilo can find the root by `root=/dev/sdX` or by UUID for the ext family (the entries use `root=PARTUUID=...` today).
   Nothing uses the labels: `/etc/fstab` mounts both by `UUID=`, `dklilo.conf` uses `root=PARTUUID=...`, and the `dkrescue` hits under `/etc/dinit.d` are the
   installer's program name, not a label. So the labels can be dropped without changing anything else.
   Change: do not label the root filesystem or the EFI system partition when making them (or leave them unlabelled when the tool allows it); write
   the entries' `label =` as the product name (for example `FenrirOS` and `FenrirOS (safe mode)`), with `default =` matching; keep `root=` as a UUID (or PARTUUID), never
   a name like `/dev/sda3`, which can change between boots.
   Test: after an installation `lsblk -o NAME,LABEL` shows no labels; `/etc/fstab` and `dklilo.conf` are as before in everything but the entry labels; the boot menu
   shows the product name; the system boots, also with the disk attached as another device name.

## dkde (and dkde-compositor)

1. **Start PipeWire with the session.** (files 25, 31) PipeWire, WirePlumber and `pipewire-pulse` are installed with the desktop, but nothing starts them, so
   no sound plays even where a sound card exists (the G3S has a USB one). The compositor's default autostart script starts the panel, `display.sh`, the idle lock and the
   polkit agent; a user's own `~/.config/dkde/autostart` replaces it entirely.
   Change: in the default autostart, start `pipewire`, `wireplumber` and `pipewire-pulse` when they are installed (`command -v ... && ... &`, as the polkit agent is).
   A hook directory that packages can add to (for example `/etc/dkde/autostart.d/*.sh`) would let the packages that need a daemon start it without a patch.
   Until a release has it, this repository carries `packages/d/dkde-compositor/patches/autostart-pipewire.patch` (three lines added to the default autostart).
   Test: sign in; `pgrep -x pipewire wireplumber pipewire-pulse` finds all three; `wpctl status` lists the sound devices.

2. **Assertion at exit** (file 29). When the session is stopped (a reboot), `dkde-compositor` logs `Failed to wait for libseat event`, then
   `Assertion failed: wl_list_empty(&backend->events.new_input.listener_list) (backend/backend.c: wlr_backend_finish: 51)`: a listener on the backend's
   `new_input` signal is still registered when the backend is destroyed.
   Test: sign in, then `kill -TERM` the compositor (or reboot): no assertion in the log.

3. (minor) Every dkde program prints `Gtk-WARNING: Use GtkSettings:gtk-interface-color-scheme instead` at start; the greeter and some apps print `Gdk-WARNING: Duplicate call to
   gdk_frame_timings_presented() with different values: presentation time is 0.6 to 0.8 ms off from expected` (the compositor's presentation feedback), and
   the greeter `Gtk-WARNING: Unable to acquire session bus: Cannot autolaunch D-Bus without X11 $DISPLAY` (file 08, 28).

## dklilo (behaviour and tests only)

1. **Start the kernel with the display at its native resolution** (files 01, 02, 03, 03b, 18, 20, 21). The kernel's text console takes its size from the
   framebuffer the firmware hands over. On the G3S the firmware hands over 1920x1080, while the Sony TV's preferred mode, its first detailed timing,
   is 1360x768 (`03b-edid-sony-tv.bin`, decoded in `03`). The kernel then drives the display at 1360x768 and shows only the top-left part of the
   1920x1080 console (the hardware plane has `src=1360x768` of a `1920x1080` framebuffer): the installer, `edit` and the login prompt do not fit.
   Kernel parameters do not repair it: `video=HDMI-A-1:1360x768` and `i915.fastboot=0` change nothing (file 18, 20); only `video=HDMI-A-1:1920x1080`
   makes the mode match the framebuffer (file 21).
   Expected behaviour: before it starts a Linux kernel on a UEFI machine, the loader selects the graphics output mode that matches the connected
   display's preferred (native) resolution, as the firmware reports it, when the firmware offers that mode; otherwise it leaves the mode as it is.
   A configuration key to choose (for example automatic, a fixed `WIDTHxHEIGHT`, or leave as is) is welcome, with automatic as the default, since a boot parameter
   cannot be written for every screen and 99.999% of other distributions boot with a console that fits.
   Test (needs a machine whose display's preferred mode is not the firmware's default mode, such as the G3S; a virtual machine's graphics device does not
   show it): boot, then compare `cat /sys/class/graphics/fb0/virtual_size` with the first line of `/sys/class/drm/card*-*/modes` of the connected
   connector; they must be equal, and `stty -F /dev/tty1 size` must be the display's size divided by 16 rows and 8 columns per character. Also boot with the
   display's native mode missing from the firmware's list: the boot must still work.
   Not known from here: whether this firmware's graphics output offers 1360x768 (the kernel does not say); the loader can list its modes.

2. **`dklilo check` on a running installed system.** (file 17) `dklilo check` stops with `cannot open /dev/root: FileNotFound` when the system booted
   with `root=PARTUUID=...`, because there is no `/dev/root`; and `dklilo check --device DEV FILE` ignores FILE and checks the configuration it finds on DEV.
   Expected: `check` finds the root device from the running system (`root=` on the kernel command line, or the mount), and `--device` still checks the
   FILE given.
   Test: on the installed G3S: `dklilo check` and `dklilo check /tmp/other.conf` both work, the second one reporting about the file it was given.

3. (nice to have) `dklilo config`: when `/boot/microcode.img` exists, write `initrd = /boot/microcode.img` in the entries it generates (see dkinstaller 3).

4. (information) `dklilo check` warns "the configuration's filesystem was not unmounted cleanly; the loader may see older files": the loader reads the filesystem
   without replaying its journal, so a configuration edited while the system runs is seen only after a clean shutdown. That held on the G3S (the edited
   entries were used after a normal reboot). It is worth saying in the manual page.

## dklilo: add a new kernel to an existing configuration (2026-12-02, the user)

A new kernel series (for example 7.4) installs `/boot/vmlinuz-7.4-FenrirOS` next to the old file, and nothing adds a boot entry for it. `dklilo config` only writes a
first configuration by scanning a directory; it does not merge into a file that has been edited. Wanted: a command that finds the kernels (and their microcode
images) missing from `/boot/dklilo.conf` and adds an entry for each, keeping everything else as it is (default, labels, passwords, hand edits), safe to run
again, and writing nothing if there is nothing to add (for example `dklilo config --add-missing` or `dklilo update-config`, with `--dry-run`). A test: a
configuration with one entry and `vmlinuz-A`, then `vmlinuz-B` appears: after the command both are listed and the first entry is byte-for-byte unchanged.

## dklilo and dkinstaller: the previous kernel (2026-12-02, the user's keep-two-kernels rule, docs/os/kernels.md)

The kernel packages keep the kernel they replace (`kernel-keep`): the newest keeps its file name (`/boot/vmlinuz-7.3-FenrirOS`), the previous one is a hard link `/boot/vmlinuz-7.3-FenrirOS.old`
(and a file `/boot/vmlinuz-<release>`, with `System.map-`, `config-` and `/usr/lib/modules/<release>`). They are ordinary files (hard links), not symbolic links.
What would make it usable without hand edits (behaviour only):
1. **An `optional` entry that is left out of the menu when its files are missing.** The manual says `optional` only makes `dklilo check` warn, and that the loader shows the
   entry and fails when it is chosen. LILO leaves such an entry out; with that, one entry for the `.old` image can be written once and appears only when a previous kernel exists.
2. **`dklilo config` (and the installer's first configuration): when `vmlinuz-*.old` exists, add `label = ... (previous kernel)` with `optional`**, and when scanning do not list the
   names that are hard links of an image already listed, or names ending in `.old` or `.keep-stash`, as entries of their own (a rescan now would list one kernel three times).
3. The add-missing command asked for above should add the `.old` entry the same way. A test: a configuration with the entry for `vmlinuz-A`, then `vmlinuz-A.old` appears: after
   the command the previous-kernel entry exists (once), and the first entry is unchanged.
4. Not needed: following symbolic links, a loader reinstall, or any change to the existing entries.

## Specification: `dklilo config --add-missing` (2026-12-02, the user asked for point 3 in full)

Behaviour only, written from what the kernel packages do (`kernel-keep`, docs/os/kernels.md) and from dklilo's manual page; nothing here is taken from another loader's source.

**Why a mode of `config`:** it scans a directory for kernels with the same rules as `dklilo config` and takes the same options (`--boot`, `--root`, `--append`), so there is one scanner.

```
dklilo config --add-missing [--config FILE] [--boot DIR] [--dry-run] [--no-backup] [--yes]
```

- `--config FILE`: the configuration to update (default `/boot/dklilo.conf`). `--boot DIR`: where the kernels are (default `/boot`). `--dry-run`: print what would be added
  as a diff, write nothing. `--no-backup`: do not keep the old file as `FILE.old`. `--yes`: do not ask. Without `--yes` on a terminal it shows the diff and asks.

**What it does (add only):**
1. Reads FILE with the loader's own parser. If it does not parse: say where, exit 1, write nothing.
2. Scans DIR for kernels as `dklilo config` does (newest first, with each kernel's initramfs and the microcode images), and ignores names ending in `.keep-stash`.
3. A kernel is **covered** when an `image =` line of FILE names the same file, by path or because it is a hard link of the same file (same device and inode). Several names for one
   file count as one kernel; the name listed is the one an existing entry already uses, else the one ending in `.old`, else the shortest.
4. For each uncovered kernel, newest first, **appends** an entry block after the last entry of FILE, copied from the first Linux entry of FILE (its `root`, `append`, `initrd`,
   `vga` and other per-entry keys), with its own `image =` and a label: for a name ending in `.old`, `<label of that entry> (previous kernel)` plus the key `optional`; for any other,
   `<label> <release read from the file name>`. It does not touch `default`.
5. Never changes an existing line: comments, order, `default`, `password`, `restricted`, global keys, the Windows and `other` entries stay byte for byte. If the file does not end in a
   newline, one is added before the new block.
6. Parses the result with the loader's parser before writing; writes to a temporary file in the same directory and renames it, keeping the old file as `FILE.old`
   unless `--no-backup`. If anything fails, FILE is untouched.
7. **Safe to run again:** with nothing uncovered it prints `nothing to add` and exits 0 without writing (and without touching `FILE.old`).
8. Exit status: 0 done or nothing to add; 1 error (nothing written); with `--dry-run`, 3 when something would be added (so a script can ask).
9. With no Linux entry in FILE to copy from, it stops with a message asking for `--root DEV` and `--append STR` (the same options `config` takes) rather than guessing.
10. Kernels whose files are gone are not removed from FILE (add only); `dklilo check` already warns about them.

**Example** (FILE has one entry for `/boot/vmlinuz-7.3-FenrirOS`; the upgrade left `/boot/vmlinuz-7.3-FenrirOS.old`):

```
# dklilo config --add-missing --dry-run
+image = /boot/vmlinuz-7.3-FenrirOS.old
+    label = FenrirOS (previous kernel)
+    root = PARTUUID=...
+    initrd = /boot/microcode.img
+    append = "ro quiet"
+    optional
# dklilo config --add-missing --yes
added 1 entry (FenrirOS (previous kernel)); the old file is /boot/dklilo.conf.old
# dklilo config --add-missing --yes
nothing to add
```

**Tests** (each with a scratch directory of fake kernel files; no disk needed):
1. One entry for `vmlinuz-A`; `vmlinuz-B` appears: B is appended once; every byte before the new block is unchanged.
2. `vmlinuz-A.old` appears (a hard link of `vmlinuz-A.0`, the release-named copy): one previous-kernel entry with `optional`; the release-named copy is not listed again.
3. A name that is a hard link of a listed image is not added (the old series name kept as a link to the newest kernel by `kernel-keep`).
4. Run twice: the second run changes nothing (same checksum, `FILE.old` not rewritten).
5. A hand-edited file (comments, `password`, `restricted`, a Windows entry, `default` on the second entry): all unchanged, new entries at the end.
6. `--dry-run` prints the diff, writes nothing, exits 3; with nothing to add, exits 0.
7. A file that does not parse: exit 1, unchanged, the message names the line.
8. `.keep-stash` files are ignored; a file with only a Windows entry asks for `--root` and `--append`.
9. The new entry keeps the template's `initrd` lines (microcode); a template without one gets none.
10. A read-only FILE or no permission: a clear error, exit 1.
11. The result passes `dklilo check` (apart from the warning for a missing file of an `optional` entry).

**Whether the kernel packages call it (decided 2026-12-02, the user: they should auto run it):** yes. After a kernel is installed, `kernel-keep finish` runs
`dklilo config --add-missing --yes --config /boot/dklilo.conf --boot /boot` when `/boot/dklilo.conf` exists and `dklilo help` lists `--add-missing`; until dklilo has the
command it does nothing. A failure prints one line and never stops the upgrade. `ADD_ENTRIES=no` in `/etc/kernel-keep.conf` turns it off. The loader itself is still not
reinstalled by an upgrade (docs/os/boot-loader.md): only the configuration gets the new entry, and only by appending.

## dkinstaller: run dksysconf once on the target (2026-12-02, the user: "yes, do both")

`dksysconf` (/stuff/git/dksysconf; specification `ai/DKSYSCONF-SPEC.md`) will do the setup work that packages' triggers and install scripts do now: rebuilding the databases and caches
programs read (GLib schemas, MIME and desktop databases, the font and icon caches, the module index and others), creating accounts and directories, and keeping the previous kernel.
Wanted of the installer, once dksysconf is in the images: after the system and any extra packages are on the target and before the boot loader step, run
`dksysconf run --all --root /target` once; show a failure to the user and go on (it does not stop the install). With `--root` it skips what needs a running system. Not needed yet:
dksysconf does not exist; this is recorded so the installer's plan has it.

## Update (2026-12-02): `dklilo config --add-missing` exists

dklilo 0.0.7-rc.3 has it (`dklilo help` lists it; manual page `dklilo(1)`): appends an entry for each kernel the configuration lacks, the previous kernel (`.old`) as `optional` with the label
`LABEL (previous kernel)`, hard links count as one kernel, `.keep-stash` names are ignored, the file is parsed before it is written and kept as `FILE.old`, `--dry-run`, `--no-backup`, `--yes`.
This matches points 1 to 3 above, except that the entry is added but the menu still shows an `optional` entry whose files are missing (to check on a machine: whether rc.3 hides it).
Not tested here yet: a run on the test machine's configuration, and the call from `kernel-keep` after a real kernel upgrade.

## dkinstaller: the initramfs and rootwait (2026-12-02, the user: "the new iso would greatly benefit from the initramfs")

Installed systems will have `/boot/initrd.img-<suffix>` (package `dkinitramfs`, docs/os/initramfs.md); dklilo's `config` adds its `initrd =` line when it scans `/boot`, so the installer needs nothing for that if it uses it.
Wanted: `rootwait` in the default kernel command line of the entries it writes (today `ro quiet`): a root on a USB or slow disk is not there when the kernel looks for it, and the initramfs
then waits as long as it takes, which a plain kernel does not. With the initramfs `root=UUID=` and `root=LABEL=` also work, so the installer may write those instead of `PARTUUID=` if it prefers (a file system's UUID
survives a partition-table change; the PARTUUID needs no initramfs). Not urgent; nothing breaks without it.

## 2026-12-03: initramfs and groups for installed systems (sent to the dkinstaller session)

From the dkbuild session, at the user's request. The new ISOs carry `dkinitramfs` and `kernel-keep` (docs/os/initramfs.md). The installer copies the live system and writes its own `dklilo.conf`, so it needs to:

1. Run `dkinitramfs` in the chroot after the copy (`chrootRun`): it writes `/boot/initrd.img-<kernel>`.
2. Add `initrd = /boot/initrd.img-<kernel>` to the boot entry (after the microcode line), for dklilo, and the equivalents for GRUB and systemd-boot. `dkliloConf` in `src/files.zig` only adds microcode today, and its comments say the kernel has no initramfs.
3. Add `rootwait` to the kernel command line (slow disks).
4. Optional, can wait: run `dksysconf` once in the chroot.
5. Groups of the first user (`src/plan.zig`, `useradd -G`): `wheel,video,render,audio,input,cdrom,plugdev,dialout,lp,kvm`. All exist in base-files. Not added: `network` (wheel is enough for NetworkManager's polkit rule), `adm`, `disk`.

Keep `root=PARTUUID=...` until an installed system has booted through dkinitramfs; then `root=UUID=` can follow.

## 2026-12-05: per-image text for the installed system (for the dkinstaller session)

Image files (`images/*.toml`) have two new optional keys, `target_issue` (text) and `target_repositories` (list of lines). dkbuild writes them into the live image as
`/etc/dkinstaller/target-issue` and `/etc/dkinstaller/target-repositories`. When a file exists, the installer should use it instead of its built-in text:

1. `/etc/issue` of the installed system = `target-issue` (today `files.issueText`; keep that as the fallback when the file is absent, and the desktop console line is then the image's business).
2. `/etc/apk/repositories` of the installed system gets the lines of `target-repositories` as active lines, before the commented repository-disc entry the installer already appends.

The live image's own `issue` and `repositories` keys are unchanged and still apply to the live system only. No image sets the new keys yet, so nothing changes until one does.
