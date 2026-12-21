#!/bin/sh
# Is a live ISO made by `dkbuild image` fit to hand out? This is the first stage: it only reads the ISO (no boot, no
# build, little memory), so it can run while packages are building. What it cannot see (booting, the boot menu's keys,
# loading modules, mounting drives, compiling in the image) it lists at the end as NOT CHECKED: a pass here is not a
# tested ISO.
#
#   tests/iso-check.sh [--repo DIR] [--no-report] [--profile NAME] out/dkde-devel/dkde-devel.iso
#
# What is checked depends on the image's profile, taken from its name (tests/iso-profile.sh).
#
# It compares the ISO with this tree (the dinit-services boot files) and with the package repository it was made
# from (--repo, default repo/x86_64). Needs xorriso and unsquashfs. The report goes beside the ISO as <iso>.check.txt.
# Exit status: 0 every check passed, 1 a check failed, 2 the ISO could not be read.
set -u
cd "$(dirname "$0")/.." || exit 2
ROOT=$PWD
repo=repo/x86_64
report=yes
wanted_profile=
while [ $# -gt 1 ]; do
    case $1 in
        --repo) repo=$2; shift 2 ;;
        --no-report) report=no; shift ;;
        --profile) wanted_profile=$2; shift 2 ;;
        *) echo "usage: tests/iso-check.sh [--repo DIR] [--no-report] [--profile NAME] ISO" >&2; exit 2 ;;
    esac
done
iso=${1:?usage: tests/iso-check.sh [--repo DIR] [--no-report] [--profile NAME] ISO}
[ -f "$iso" ] || { echo "no ISO at $iso" >&2; exit 2; }
# shellcheck source=tests/iso-profile.sh
. tests/iso-profile.sh
iso_profile "$iso" "$wanted_profile" || exit 2
for t in xorriso unsquashfs od sha256sum; do command -v "$t" >/dev/null || { echo "needs $t" >&2; exit 2; }; done

mkdir -p work
W=$(mktemp -d "$ROOT/work/iso-check.XXXXXX") || exit 2
trap 'chmod -R u+rwX "$W" 2>/dev/null; rm -rf "$W"' EXIT
trap 'exit 2' INT TERM

fails=0
passes=0
LOG=$W/report
say() { printf '%s\n' "$*" | tee -a "$LOG"; }
ok() { passes=$((passes + 1)); say "ok    $1"; }
bad() { fails=$((fails + 1)); say "FAIL  $1"; }
detail() { sed 's/^/        /' | tee -a "$LOG"; }

# ---- the ISO itself --------------------------------------------------------------------------------------------
# a live/install ISO must fit a single-layer DVD (the user, 2026-11-28). This script reads live ISOs only: repository
# discs have their own size choice and are not limited here.
dvd=4700000000
label=$(xorriso -indev "$iso" -pvd_info 2>/dev/null | sed -n "s/^Volume [Ii]d *: '*\([^']*\).*/\1/p" | tr -d ' ')
[ -n "$label" ] || { echo "cannot read the ISO's volume label" >&2; exit 2; }
say "ISO    $iso"
say "label  $label"
say "profile $profile"
say "built  $(date -r "$iso" '+%Y-%m-%d %H:%M')"
say "sha256 $(sha256sum "$iso" | cut -d' ' -f1)"
say ""
size=$(wc -c < "$iso")
if [ "$size" -le "$dvd" ]; then ok "fits a single-layer DVD: $((size / 1000000)) of $((dvd / 1000000)) MB"
else bad "too big for a single-layer DVD: $((size / 1000000)) MB, the limit is $((dvd / 1000000)) MB"; fi
xorriso -osirrox on -indev "$iso" -extract /live/rootfs.sfs "$W/rootfs.sfs" -extract /boot "$W/boot" >/dev/null 2>&1
if [ ! -s "$W/rootfs.sfs" ] || [ ! -s "$W/boot/vmlinuz" ] || [ ! -s "$W/boot/dklilo.conf" ]; then
    echo "the ISO lacks live/rootfs.sfs, boot/vmlinuz or boot/dklilo.conf" >&2; exit 2
fi
chmod -R u+rwX "$W"
# one line per entry: "<type> <path> [-> target]" (type: - file, d directory, l link)
unsquashfs -d '' -lls "$W/rootfs.sfs" 2>/dev/null \
    | awk '$1 ~ /^[-dlcbps][rwxsStT-]+$/ { t = substr($1, 1, 1); s = $0; sub(/^[^ ]+ +[^ ]+ +[^ ]+ +[^ ]+ +[^ ]+ /, "", s); if (s ~ /^\//) print t " " s }' > "$W/list"
[ "$(wc -l < "$W/list")" -gt 1000 ] || { echo "cannot list the root filesystem" >&2; exit 2; }
has() { awk -v p="$1" '{ if ($2 == p) { found = 1; exit } } END { exit !found }' "$W/list"; }
# fetch PATH...: those files, into $W/r
fetch() { unsquashfs -no-xattrs -q -n -f -p 2 -d "$W/r" "$W/rootfs.sfs" "$@" >/dev/null 2>&1; chmod -R u+rwX "$W/r" 2>/dev/null; }

# which build this is, as the disc says it (dkbuild image writes live/image.info)
built_stamp=
info_id=
if xorriso -osirrox on -indev "$iso" -extract /live/image.info "$W/image.info" >/dev/null 2>&1 && [ -s "$W/image.info" ]; then
    built_stamp=$(sed -n 's/^BUILT=//p' "$W/image.info")
    info_id=$(sed -n 's/^BUILD_ID=//p' "$W/image.info")
    say "stamp  $built_stamp (build ID $info_id)"
    say ""
fi

# ---- 1. which image this is: the name, the label and what it starts ----------------------------------------------
want=$(sed -n 's/^label[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "images/$image.toml" 2>/dev/null | head -n 1)
[ "$image" != dkde-devel-cli ] || want=FENRIROS_CLI
if [ -n "$want" ]; then
    if [ "$label" = "$want" ]; then ok "the file name and the label agree: $image image"
    else bad "the file is named as the $image image, but its label is $label (expected $want)"; fi
fi
if grep -q "root=live:LABEL=$label " "$W/boot/dklilo.conf" && ! grep 'root=live:LABEL=' "$W/boot/dklilo.conf" | grep -qv "LABEL=${label}[ \"]"; then
    ok "every boot menu entry looks for this ISO's own label"
else bad "a boot menu entry looks for another label than $label"; fi
if has /etc/dinit.d/boot.d/greetd; then greeter=yes; else greeter=no; fi
case $profile in
    server | cli-devel)
        if [ $greeter = no ]; then ok "no graphical login is started"; else bad "a $profile image enables greetd"; fi ;;
    desktop | desktop-devel)
        if [ $greeter = yes ]; then ok "the desktop image enables its graphical login"; else bad "the desktop image does not enable greetd"; fi ;;
esac

# its own ID, on the disc and on every menu entry, so that the initramfs cannot boot another ISO's system
id=
xorriso -osirrox on -indev "$iso" -extract /live/build.id "$W/build.id" >/dev/null 2>&1 && id=$(tr -d '\n' < "$W/build.id")
entries=$(grep -c 'append = "root=live:' "$W/boot/dklilo.conf")
if [ -n "$id" ] && [ "$(grep 'append = "root=live:' "$W/boot/dklilo.conf" | grep -c "fenriros\.build=${id}[ \"]")" = "$entries" ]; then
    ok "the disc has a build ID, and all $entries boot entries ask for it"
else bad "no build ID on the disc and its boot entries: another ISO's system on some drive could be booted instead"; fi
# the same build is named by the disc, by the system itself and, if it has a date, by the file's name
fetch /etc/fenriros-image
if [ -z "$built_stamp" ] || [ "$info_id" != "$id" ] || ! cmp -s "$W/image.info" "$W/r/etc/fenriros-image"; then
    bad "live/image.info and /etc/fenriros-image are missing or disagree: a problem report cannot name this ISO"
else
    named=$(basename "$iso" .iso | sed -n 's/.*-\([0-9]\{8\}-[0-9]\{4\}\)\(-[0-9]*\)\{0,1\}$/\1/p')
    if [ -z "$named" ] || [ "$named" = "$built_stamp" ]; then ok "the ISO says which build it is: $built_stamp"
    else bad "the file is dated $named, but the ISO inside says $built_stamp"; fi
fi
# the live system's startup script is this tree's, and the menu offers to run from RAM
if grep -Eq 'root=live:LABEL=[^ "]+ toram[ "]' "$W/boot/dklilo.conf"; then ok "the boot menu has the toram entry (run from RAM)"
else bad "the boot menu has no toram entry"; fi
if ! command -v zstd >/dev/null || ! command -v cpio >/dev/null; then
    bad "needs zstd and cpio to look into the initramfs"
else
    mkdir -p "$W/initrd"
    if zstd -dcq "$W/boot/initrd.img" 2>/dev/null | (cd "$W/initrd" && cpio -i --quiet --no-absolute-filenames init 2>/dev/null) &&
        cmp -s packages/l/live-initramfs/files/init "$W/initrd/init"; then ok "the live startup script is the tree's"
    else bad "the live startup script differs from the tree's (an older live-initramfs)"; fi
fi

# ---- 2. the kernel and its modules -------------------------------------------------------------------------------
# the release string, where the x86 boot protocol says it is (offset 0x20e, relative to 0x200)
off=$(od -An -tu2 -j526 -N2 "$W/boot/vmlinuz" | tr -d ' ')
krel=$(dd if="$W/boot/vmlinuz" bs=1 skip=$((off + 512)) count=128 2>/dev/null | tr '\0' '\n' | head -n 1 | awk '{ print $1 }')
mods=$(awk '$1 == "d" && $2 ~ /^\/usr\/lib\/modules\/[^\/]+$/ { sub(/.*\//, "", $2); print $2 }' "$W/list" | tr '\n' ' ')
if [ -n "$krel" ] && [ "$mods" = "$krel " ]; then ok "kernel $krel; its module folder is the only one"
else bad "kernel '$krel', module folder(s): ${mods:-none}"; fi
# the kernel the disc boots is the one installed in the root (what an installation gets), and there is only one
inroot=$(awk '$1 == "-" && $2 ~ /^\/boot\/vmlinuz-/ { print $2 }' "$W/list" | tr '\n' ' ')
if [ "$(echo "$inroot" | wc -w)" = 1 ]; then
    r=${inroot% }
    fetch "${r#/}"
    if cmp -s "$W/r$r" "$W/boot/vmlinuz"; then ok "the kernel the disc boots is byte for byte the root's $r"
    else bad "the kernel the disc boots differs from the root's $r: an installed system would get another one"; fi
else bad "the root has not exactly one kernel in /boot: ${inroot:-none} (the disc takes the last by name)"; fi
# and it is the kernel this tree makes today: images/*.toml name the package `linux`
tver=$(sed -n 's/^version[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' packages/l/linux/package.toml | head -n 1)
tloc=$(sed -n 's/^CONFIG_LOCALVERSION="\(.*\)"$/\1/p' packages/l/linux/files/config)
if [ "$krel" = "$tver$tloc" ]; then ok "it is the tree's kernel, $tver$tloc"
else bad "the disc's kernel is '$krel', the tree's linux recipe makes '$tver$tloc'"; fi
if has "/usr/lib/modules/$krel/modules.dep" && has "/usr/lib/modules/$krel/modules.alias"; then ok "modules.dep and modules.alias are there"
else bad "no modules.dep or modules.alias for $krel: modules cannot be found by device"; fi
# one module of each kind of directory: built for this kernel?
wrong=0; seen=0
for m in $(awk -v d="/usr/lib/modules/$krel/" '$1 == "-" && index($2, d) == 1 && $2 ~ /\.ko$/ { n = split($2, a, "/"); k = a[7] "/" a[8]; if (!c[k]++) print $2 }' "$W/list" | head -n 25); do
    fetch "${m#/}"
    v=$(grep -a -o 'vermagic=[^[:cntrl:]]*' "$W/r$m" 2>/dev/null | head -n 1 | sed 's/vermagic=//' | awk '{ print $1 }')
    seen=$((seen + 1))
    [ "$v" = "$krel" ] || { wrong=$((wrong + 1)); echo "$m: built for '$v'" | detail; }
done
if [ $seen -gt 0 ] && [ $wrong = 0 ]; then ok "$seen sampled modules are built for $krel"
else bad "$wrong of $seen sampled modules are not built for $krel"; fi
if has "/boot/config-${krel%%-*}-${krel#*-}" || [ -n "$(awk '$2 ~ /^\/boot\/config-/ { print $2 }' "$W/list")" ]; then
    cfg=$(awk '$1 == "-" && $2 ~ /^\/boot\/config-/ { print $2; exit }' "$W/list")
    fetch "${cfg#/}"
    miss=
    for o in CONFIG_EXT4_FS=y CONFIG_EXT4_USE_FOR_EXT2=y 'CONFIG_NTFS3_FS=[ym]' 'CONFIG_FUSE_FS=[ym]' 'CONFIG_VFAT_FS=[ym]' CONFIG_MODULES=y CONFIG_DEVTMPFS_MOUNT=y; do
        grep -Eq "^$o\$" "$W/r$cfg" || miss="$miss $o"
    done
    if [ -z "$miss" ]; then ok "the kernel config has ext2 (through ext4), ext4, ntfs3, fuse, vfat and modules"
    else bad "the kernel config lacks:$miss"; fi
else bad "no kernel config in /boot to check"; fi

# ---- 3. loading modules ------------------------------------------------------------------------------------------
miss=
for p in /usr/sbin/modprobe /usr/sbin/udevd /usr/bin/udevadm /usr/lib/udev/rules.d/80-drivers.rules /etc/dinit.d/boot.d/udevd /etc/dinit.d/boot.d/udev-trigger; do
    has "$p" || miss="$miss $p"
done
if [ -z "$miss" ]; then ok "modprobe, udev, its driver rule and its boot services are there"
else bad "missing for loading modules:$miss"; fi

# ---- 4. the boot files are this tree's ---------------------------------------------------------------------------
files="early-filesystems.sh early-filesystems auxfscheck filesystems filesystems.sh late-filesystems late-filesystems.sh rootfscheck rootfscheck.sh rootrw rootrw.sh hwclock hwclock.sh udevd udev-trigger udev-settle modules modules.sh"
paths=; for f in $files; do paths="$paths usr/lib/dinit.d/$f"; done
# shellcheck disable=SC2086
fetch $paths
differ=
for f in $files; do
    src=packages/d/dinit-services/files/$f
    [ -f "$src" ] || continue
    cmp -s "$src" "$W/r/usr/lib/dinit.d/$f" || differ="$differ $f"
    case $f in
        *.sh) awk -v p="/usr/lib/dinit.d/$f" '$2 == p { f = 1 } END { exit !f }' "$W/list" && [ -x "$W/r/usr/lib/dinit.d/$f" ] || differ="$differ $f(not-executable)" ;;
    esac
done
if [ -z "$differ" ]; then ok "the boot files are the tree's dinit-services files"
else bad "boot files that differ from the tree (an older dinit-services, or changed by hand):$differ"; fi

# ---- 5. mount helpers where mount(8) looks -----------------------------------------------------------------------
# libmount runs mount.<type> and umount.<type> only from /sbin (here /usr/sbin), /sbin/fs.d and /sbin/fs
if grep -q '^l /sbin -> usr/sbin$' "$W/list"; then
    awk '$2 ~ /^\/usr\/bin\/u?mount\.[^\/]+$/ { n = $2; sub(/.*\//, "", n); print n }' "$W/list" | sort -u > "$W/inbin"
    awk '$2 ~ /^\/usr\/sbin\/u?mount\.[^\/]+$/ { n = $2; sub(/.*\//, "", n); print n }' "$W/list" | sort -u > "$W/insbin"
    lost=$(comm -23 "$W/inbin" "$W/insbin" | tr '\n' ' ')
    if [ -z "$lost" ]; then ok "every mount helper is in /usr/sbin, where mount looks"
    else bad "mount helpers only in /usr/bin, which mount never runs: $lost"; fi
    # a link there must lead to something
    broken=$(awk '$1 == "l" && $2 ~ /^\/usr\/sbin\/u?mount\./ { print $2 " " $4 }' "$W/list" | while read -r l t; do
        case $t in /*) p=$t ;; ../*) p=/usr/${t#../} ;; *) p=/usr/sbin/$t ;; esac
        has "$p" || echo "$l -> $t"
    done)
    if [ -n "$broken" ]; then bad "mount helper links that lead nowhere:"; echo "$broken" | detail; fi
else
    bad "/sbin is not the link to usr/sbin this check expects"
fi

# ---- 6. the boot loader on the disc is the image's own -------------------------------------------------------------
fetch usr/sbin/dklilo
if [ -x "$W/r/usr/sbin/dklilo" ] && mkdir -p "$W/loader" && "$W/r/usr/sbin/dklilo" mkiso-images "$W/loader" >/dev/null 2>&1; then
    # xorriso writes a table into bytes 8..63 of the BIOS image: everything else must be the same
    same() { [ "$(wc -c < "$1")" = "$(wc -c < "$2")" ] && cmp -s -n 8 "$1" "$2" && cmp -s -i 64 "$1" "$2"; }
    if same "$W/loader/eltorito.bin" "$W/boot/dklilo/eltorito.bin"; then ok "the BIOS boot loader is the image's own dklilo"
    else bad "the BIOS boot loader on the disc was not written by the image's dklilo (the build machine's old one?)"; fi
else
    bad "cannot run the image's dklilo to compare the boot loader"
fi

# ---- 7. tools that were missing before ----------------------------------------------------------------------------
if [ "$compilers" = yes ]; then
    miss=
    for p in /usr/bin/cc /usr/bin/c++ /usr/bin/clang /usr/bin/rustc /usr/bin/cargo /usr/bin/zig /usr/bin/make /usr/bin/tree \
        /usr/lib/libm.a /usr/lib/libc.a /usr/lib/libunwind.so /usr/lib/libunwind.a /usr/lib/libc++.a /usr/include/c++/v1/string /usr/bin/nologin; do
        has "$p" || miss="$miss $p"
    done
    if [ -z "$miss" ]; then ok "the compilers, the libraries static links need, tree and nologin are there"
    else bad "missing (present is not the same as working: compiling is not checked here):$miss"; fi
fi

# ---- 7b. installing a boot loader from the live system --------------------------------------------------------------
# grub-install needs its modules for the target firmware (the 2026-11-24 images had none for x86_64 UEFI)
miss=
for p in /usr/sbin/grub-install /usr/lib/grub/x86_64-efi/modinfo.sh /usr/lib/grub/x86_64-efi/normal.mod \
    /usr/lib/grub/i386-pc/modinfo.sh /usr/lib/grub/i386-pc/normal.mod /usr/sbin/efibootmgr /usr/sbin/mkfs.fat; do
    has "$p" || has "/usr/bin/${p##*/}" || miss="$miss $p"
done
if [ -z "$miss" ]; then ok "grub-install has its BIOS and x86_64 EFI modules, with efibootmgr and mkfs.fat"
else bad "missing for installing GRUB:$miss"; fi

# ---- 7c. a server's guard is on, and ssh is there but waits to be set up -------------------------------------------
if [ "$server" = yes ]; then
    miss=
    for p in firewalld fail2ban auditd audit-rules; do has "/etc/dinit.d/boot.d/$p" || miss="$miss $p"; done
    if [ -z "$miss" ]; then ok "firewalld, fail2ban, auditd and the audit rules are enabled"
    else bad "not enabled:$miss"; fi
    if has /usr/sbin/sshd && ! has /etc/dinit.d/boot.d/sshd; then ok "sshd is installed and not enabled"
    else bad "sshd is missing, or enabled before anyone set it up"; fi
fi

# ---- 8. libraries whose main package was left out ------------------------------------------------------------------
if [ -d "$repo" ]; then
    fetch usr/lib/apk/db/installed
    db=$W/r/usr/lib/apk/db/installed
    if [ -s "$db" ]; then
        sed -n 's/^P://p' "$db" | sort > "$W/installed"
        # Only a -libs that names its main package in what it depends on: dkbuild adds that when the main package holds
        # files the library could need (SPEC.md 5.7), and leaves it out when it holds only programs and documents.
        awk '/^P:/ { p = substr($0, 3) }
             /^D:/ && p ~ /-libs$/ { m = p; sub(/-libs$/, "", m); n = split(substr($0, 3), d, " ")
                 for (i = 1; i <= n; i++) { x = d[i]; sub(/[=<>~].*/, "", x); if (x == m) print m } }' "$db" | while read -r m; do
            grep -qx -- "$m" "$W/installed" || echo "$m"
        done > "$W/nomain"
        if [ -s "$W/nomain" ]; then
            bad "$(wc -l < "$W/nomain") libraries are installed without the main package they depend on:"
            tr '\n' ' ' < "$W/nomain" | fold -s -w 100 | detail
            echo | detail
        else ok "no -libs package lacks a main package it depends on ($(grep -c . "$W/installed") packages installed)"; fi
    else bad "no apk database in the image: apk could not update it"; fi
    keys=$(awk '$1 == "-" && $2 ~ /^\/etc\/apk\/keys\/./' "$W/list" | wc -l)
    if [ "$keys" -gt 0 ]; then ok "apk has a signing key to trust"; else bad "no key in /etc/apk/keys: no repository could be trusted"; fi
else
    bad "no repository at $repo (--repo DIR): the installed packages were not checked"
fi

# ---- the verdict ---------------------------------------------------------------------------------------------------
say ""
say "NOT CHECKED here (needs a boot, a build or real hardware): that it boots with BIOS; the boot menu's keys; services;"
say "  /run/dinitctl; double mounts; hwclock; modules actually loading; mounting NTFS, ext2 and ext4; compiling C, C++,"
say "  static, Rust and Zig; the desktop starting; console switching; installing; UEFI; any real computer."
say ""
if [ $fails = 0 ]; then say "RESULT: the $passes file checks passed. This is not a tested ISO (see NOT CHECKED)."
else say "RESULT: $fails check(s) FAILED, $passes passed. Do not hand out this ISO."; fi
if [ $report = yes ]; then cp "$LOG" "$iso.check.txt" 2>/dev/null || echo "(could not write $iso.check.txt)" >&2; fi
[ $fails = 0 ]
