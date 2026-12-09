#!/bin/sh
# Tests of packages/k/kernel-keep/files/kernel-keep in a scratch directory standing for /: no root, no apk. Run: sh tests/kernel-keep.sh
set -u
cd "$(dirname "$0")/.." || exit 1
KK=$(pwd)/packages/k/kernel-keep/files/kernel-keep
T=$(mktemp -d "${TMPDIR:-/tmp}/kernel-keep-test.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
fail=0
ok() { echo "ok    $*"; }
bad() { echo "FAIL  $*"; fail=$((fail + 1)); }
export KERNEL_KEEP_ROOT=$T
export KERNEL_KEEP_LIST="cat $T/list"
export KERNEL_KEEP_RUNNING=none

# install a package version the way apk does: remove the old package's files, write the new ones (content = the version), the list names them
install_kernel() { # IMAGE-NAME RELEASE VERSION  (what the new package ships)
    rm -rf "$T"/boot/vmlinuz-"$1"-FenrirOS "$T"/boot/System.map-"$1"-FenrirOS "$T"/boot/config-"$1"-FenrirOS
    mkdir -p "$T/boot" "$T/usr/lib/modules/$2-FenrirOS"
    printf 'kernel %s\n' "$3" > "$T/boot/vmlinuz-$1-FenrirOS"
    printf 'map %s\n' "$3" > "$T/boot/System.map-$1-FenrirOS"
    printf 'config %s\n' "$3" > "$T/boot/config-$1-FenrirOS"
    printf 'modules %s\n' "$3" > "$T/usr/lib/modules/$2-FenrirOS/modules.dep"
    printf 'linux-%s contains:\nboot/vmlinuz-%s-FenrirOS\nboot/System.map-%s-FenrirOS\nboot/config-%s-FenrirOS\nusr/lib/modules/%s-FenrirOS/modules.dep\n' "$3" "$1" "$1" "$1" "$2" > "$T/list.new"
}
# an upgrade: stash (old files still there), apk replaces the files (old package's removed), finish
upgrade() { # OLD-IMAGE-NAME OLD-RELEASE  NEW-IMAGE-NAME NEW-RELEASE NEW-VERSION
    sh "$KK" stash linux
    rm -rf "$T"/boot/vmlinuz-"$1"-FenrirOS "$T"/boot/System.map-"$1"-FenrirOS "$T"/boot/config-"$1"-FenrirOS "$T/usr/lib/modules/$2-FenrirOS"
    install_kernel "$3" "$4" "$5"
    cp "$T/list.new" "$T/list"
    sh "$KK" finish linux
}
content() { cat "$T/$1" 2>/dev/null | tr '\n' ' '; }
check() { # NAME FILE EXPECTED
    got=$(content "$2")
    [ "$got" = "$3 " ] && ok "$1" || bad "$1: $2 has [$got], wanted [$3]"
}
absent() { [ ! -e "$T/$2" ] && ok "$1" || bad "$1: $2 exists"; }

# 1. a fresh install: nothing retained, no .old
install_kernel 7.3 7.3.6 7.3.6; cp "$T/list.new" "$T/list"
sh "$KK" finish linux
absent "fresh install: no .old" boot/vmlinuz-7.3-FenrirOS.old
check "fresh install: the kernel is where the package put it" boot/vmlinuz-7.3-FenrirOS "kernel 7.3.6"

# 2. upgrade in the same series: 7.3.6 -> 7.3.7
upgrade 7.3 7.3.6 7.3 7.3.7 7.3.7
check "7.3.7: the newest keeps the series name" boot/vmlinuz-7.3-FenrirOS "kernel 7.3.7"
check "7.3.7: the old kernel stays under its release" boot/vmlinuz-7.3.6-FenrirOS "kernel 7.3.6"
check "7.3.7: its map stays" boot/System.map-7.3.6-FenrirOS "map 7.3.6"
check "7.3.7: its config stays" boot/config-7.3.6-FenrirOS "config 7.3.6"
check "7.3.7: its modules stay" usr/lib/modules/7.3.6-FenrirOS/modules.dep "modules 7.3.6"
check "7.3.7: the new modules are there" usr/lib/modules/7.3.7-FenrirOS/modules.dep "modules 7.3.7"
check "7.3.7: the .old link is the previous kernel" boot/vmlinuz-7.3-FenrirOS.old "kernel 7.3.6"
absent "7.3.7: no stash left over" boot/vmlinuz-7.3-FenrirOS.keep-stash
absent "7.3.7: no module stash left over" usr/lib/modules/7.3.6-FenrirOS.keep-stash

# 3. upgrade again: 7.3.7 -> 7.3.8: 7.3.6 goes, 7.3.7 stays
upgrade 7.3 7.3.7 7.3 7.3.8 7.3.8
check "7.3.8: the newest" boot/vmlinuz-7.3-FenrirOS "kernel 7.3.8"
check "7.3.8: 7.3.7 is kept" boot/vmlinuz-7.3.7-FenrirOS "kernel 7.3.7"
absent "7.3.8: 7.3.6 is removed" boot/vmlinuz-7.3.6-FenrirOS
absent "7.3.8: its modules are removed" usr/lib/modules/7.3.6-FenrirOS
check "7.3.8: .old is 7.3.7" boot/vmlinuz-7.3-FenrirOS.old "kernel 7.3.7"

# 4. a rebuild of the same release replaces it and keeps nothing extra
upgrade 7.3 7.3.8 7.3 7.3.8 7.3.8-r2
check "rebuild: replaced in place" boot/vmlinuz-7.3-FenrirOS "kernel 7.3.8-r2"
check "rebuild: 7.3.7 is still the previous kernel" boot/vmlinuz-7.3-FenrirOS.old "kernel 7.3.7"
absent "rebuild: no second copy of 7.3.8" boot/vmlinuz-7.3.8-FenrirOS

# 5. a new series: 7.3.8 -> 7.4.0; the old name still boots (the newest)
upgrade 7.3 7.3.8 7.4 7.4.0 7.4.0
check "7.4: the newest has its series name" boot/vmlinuz-7.4-FenrirOS "kernel 7.4.0"
check "7.4: the old series name still boots the newest" boot/vmlinuz-7.3-FenrirOS "kernel 7.4.0"
check "7.4: 7.3.8 (the rebuild) is kept" boot/vmlinuz-7.3.8-FenrirOS "kernel 7.3.8-r2"
absent "7.4: 7.3.7 is removed" boot/vmlinuz-7.3.7-FenrirOS
check "7.4: .old is 7.3.8" boot/vmlinuz-7.4-FenrirOS.old "kernel 7.3.8-r2"
# the next upgrade keeps the old name pointing at the newest
upgrade 7.4 7.4.0 7.4 7.4.1 7.4.1
check "7.4.1: the old series name follows the newest" boot/vmlinuz-7.3-FenrirOS "kernel 7.4.1"
check "7.4.1: .old is 7.4.0" boot/vmlinuz-7.4-FenrirOS.old "kernel 7.4.0"
absent "7.4.1: 7.3.8 is removed" boot/vmlinuz-7.3.8-FenrirOS

# 6. the running kernel is never removed
KERNEL_KEEP_RUNNING=7.4.0-FenrirOS upgrade 7.4 7.4.1 7.4 7.4.2 7.4.2
check "running kernel: 7.4.0 is kept though it is beyond the limit" boot/vmlinuz-7.4.0-FenrirOS "kernel 7.4.0"
check "running kernel: 7.4.1 is kept too" boot/vmlinuz-7.4.1-FenrirOS "kernel 7.4.1"
check "running kernel: the newest" boot/vmlinuz-7.4-FenrirOS "kernel 7.4.2"

# 7. a larger limit keeps more
KERNEL_KEEP_RUNNING=none sh "$KK" prune linux
rm -rf "$T/boot" "$T/usr" "$T/var"; install_kernel 7.5 7.5.0 7.5.0; cp "$T/list.new" "$T/list"; sh "$KK" finish linux
KERNEL_KEEP_KEEP=3 upgrade 7.5 7.5.0 7.5 7.5.1 7.5.1
KERNEL_KEEP_KEEP=3 upgrade 7.5 7.5.1 7.5 7.5.2 7.5.2
KERNEL_KEEP_KEEP=3 upgrade 7.5 7.5.2 7.5 7.5.3 7.5.3
check "limit 3: 7.5.2 is kept" boot/vmlinuz-7.5.2-FenrirOS "kernel 7.5.2"
check "limit 3: 7.5.1 is kept" boot/vmlinuz-7.5.1-FenrirOS "kernel 7.5.1"
absent "limit 3: 7.5.0 is removed" boot/vmlinuz-7.5.0-FenrirOS
# the limit is never below two
KERNEL_KEEP_KEEP=1 upgrade 7.5 7.5.3 7.5 7.5.4 7.5.4
check "limit 1 means 2: the previous kernel is kept" boot/vmlinuz-7.5.3-FenrirOS "kernel 7.5.3"

# 8. two packages (linux and linux-lts) count separately
rm -rf "$T/boot" "$T/usr" "$T/var"
install_kernel 7.3 7.3.9 7.3.9; cp "$T/list.new" "$T/list"; sh "$KK" finish linux
KERNEL_KEEP_LIST="cat $T/list-lts"; export KERNEL_KEEP_LIST
mkdir -p "$T/boot" "$T/usr/lib/modules/6.18.1-FenrirOS"; printf 'kernel lts\n' > "$T/boot/vmlinuz-6.18-FenrirOS"; printf 'm\n' > "$T/usr/lib/modules/6.18.1-FenrirOS/modules.dep"
printf 'boot/vmlinuz-6.18-FenrirOS\nusr/lib/modules/6.18.1-FenrirOS/modules.dep\n' > "$T/list-lts"
sh "$KK" stash linux-lts; sh "$KK" finish linux-lts
check "lts: its kernel is untouched by linux's rules" boot/vmlinuz-6.18-FenrirOS "kernel lts"
[ -d "$T/var/lib/kernel-keep/linux" ] && [ -d "$T/var/lib/kernel-keep/linux-lts" ] && ok "separate state per package" || bad "state directories"

# 9. nothing to stash, nothing installed: harmless
rm -rf "$T/boot" "$T/usr" "$T/var"; : > "$T/list"
KERNEL_KEEP_LIST="cat $T/list"; export KERNEL_KEEP_LIST
sh "$KK" stash linux && sh "$KK" finish linux && ok "an empty system: stash and finish do nothing" || bad "empty system"

# 10. the boot entries: dklilo is asked to add the missing kernels, only when it can, and never stops anything
rm -rf "${T:?}/boot" "${T:?}/usr" "${T:?}/var" "${T:?}/bin"; mkdir -p "$T/bin" "$T/boot"
install_kernel 7.6 7.6.0 7.6.0; cp "$T/list.new" "$T/list"
cat > "$T/bin/dklilo" <<'FAKE'
#!/bin/sh
case $1 in
    help) [ -f "$KERNEL_KEEP_ROOT/has-add-missing" ] && echo "  config [--add-missing]"; exit 0 ;;
    config) echo "$*" >> "$KERNEL_KEEP_ROOT/dklilo.calls"; [ -f "$KERNEL_KEEP_ROOT/dklilo.fail" ] && exit 1; exit 0 ;;
esac
FAKE
chmod 755 "$T/bin/dklilo"
OLDPATH=$PATH; PATH=$T/bin:$PATH
calls() { [ -f "$T/dklilo.calls" ] && wc -l < "$T/dklilo.calls" | tr -d ' ' || echo 0; }
sh "$KK" finish linux
[ "$(calls)" = 0 ] && ok "entries: no dklilo.conf, dklilo is not called" || bad "entries: called without a configuration"
: > "$T/boot/dklilo.conf"; sh "$KK" finish linux
[ "$(calls)" = 0 ] && ok "entries: a dklilo without --add-missing is not called" || bad "entries: called though dklilo lacks the command"
: > "$T/has-add-missing"; sh "$KK" finish linux
[ "$(calls)" = 1 ] && ok "entries: dklilo is asked once" || bad "entries: calls=$(calls)"
grep -q -- "config --add-missing --yes --config $T/boot/dklilo.conf --boot $T/boot" "$T/dklilo.calls" && ok "entries: the right command line" || bad "entries: $(cat "$T/dklilo.calls")"
KERNEL_KEEP_ENTRIES=no sh "$KK" finish linux
[ "$(calls)" = 1 ] && ok "entries: ADD_ENTRIES=no is respected" || bad "entries: called though switched off"
mkdir -p "$T/etc"; printf 'ADD_ENTRIES=no\n' > "$T/etc/kernel-keep.conf"; sh "$KK" finish linux
[ "$(calls)" = 1 ] && ok "entries: the configuration file switches it off" || bad "entries: called though the file says no"
rm -f "$T/etc/kernel-keep.conf"; : > "$T/dklilo.fail"
sh "$KK" finish linux 2> "$T/err"; rc=$?
[ "$rc" = 0 ] && grep -q "could not add" "$T/err" && ok "entries: a failing dklilo only prints a message, the upgrade goes on" || bad "entries: rc=$rc $(cat "$T/err")"
PATH=$OLDPATH

# 11. the initramfs: written for the newest kernel, kept with the retained ones, linked as .old, followed by old names
rm -rf "${T:?}/boot" "${T:?}/usr" "${T:?}/var" "${T:?}/bin" "${T:?}/dklilo.calls" "${T:?}/dkinitramfs.calls" "${T:?}/dkinitramfs.fail" "${T:?}/etc"; mkdir -p "$T/bin"
cat > "$T/bin/dkinitramfs" <<'FAKE'
#!/bin/sh
# the real one writes a temporary file and renames it: a retained hard link keeps the old content
while [ $# -gt 0 ]; do case $1 in --root) r=$2 ;; --release) rel=$2 ;; --name) n=$2 ;; esac; shift 2; done
[ -f "$KERNEL_KEEP_ROOT/dkinitramfs.fail" ] && exit 1
echo "$rel $n $r" >> "$KERNEL_KEEP_ROOT/dkinitramfs.calls"
printf 'initrd for %s\n' "$rel" > "$r/boot/initrd.img-$n.part" && mv "$r/boot/initrd.img-$n.part" "$r/boot/initrd.img-$n"
FAKE
chmod 755 "$T/bin/dkinitramfs"
OLDPATH=$PATH; PATH=$T/bin:$PATH
unset KERNEL_KEEP_ENTRIES
install_kernel 7.7 7.7.0 7.7.0; cp "$T/list.new" "$T/list"; sh "$KK" finish linux
check "initramfs: written for the first kernel, named after its image" boot/initrd.img-7.7-FenrirOS "initrd for 7.7.0-FenrirOS"
grep -q "^7.7.0-FenrirOS 7.7-FenrirOS $T\$" "$T/dkinitramfs.calls" && ok "initramfs: asked with the release, the image's suffix and the root" || bad "initramfs: calls $(cat "$T/dkinitramfs.calls")"
upgrade 7.7 7.7.0 7.7 7.7.1 7.7.1
check "initramfs: the newest kernel's is new" boot/initrd.img-7.7-FenrirOS "initrd for 7.7.1-FenrirOS"
check "initramfs: the replaced kernel's is kept under its release" boot/initrd.img-7.7.0-FenrirOS "initrd for 7.7.0-FenrirOS"
check "initramfs: initrd.img-X.old is the previous kernel's" boot/initrd.img-7.7-FenrirOS.old "initrd for 7.7.0-FenrirOS"
absent "initramfs: no stash left over" boot/initrd.img-7.7-FenrirOS.keep-stash
upgrade 7.7 7.7.1 7.7 7.7.2 7.7.2
absent "initramfs: the oldest one goes with its kernel" boot/initrd.img-7.7.0-FenrirOS
check "initramfs: the previous one is 7.7.1" boot/initrd.img-7.7-FenrirOS.old "initrd for 7.7.1-FenrirOS"
upgrade 7.7 7.7.2 7.8 7.8.0 7.8.0
check "initramfs: a new series has its own" boot/initrd.img-7.8-FenrirOS "initrd for 7.8.0-FenrirOS"
check "initramfs: an entry for the old series name finds the newest one" boot/initrd.img-7.7-FenrirOS "initrd for 7.8.0-FenrirOS"
check "initramfs: initrd.img-7.8.old is 7.7.2's" boot/initrd.img-7.8-FenrirOS.old "initrd for 7.7.2-FenrirOS"
n=$(wc -l < "$T/dkinitramfs.calls" | tr -d ' ')
KERNEL_KEEP_INITRAMFS=no upgrade 7.8 7.8.0 7.8 7.8.1 7.8.1
[ "$(wc -l < "$T/dkinitramfs.calls" | tr -d ' ')" = "$n" ] && ok "initramfs: ADD_INITRAMFS=no is respected" || bad "initramfs: generated though switched off"
: > "$T/dkinitramfs.fail"
upgrade 7.8 7.8.1 7.8 7.8.2 7.8.2 2> "$T/err2"; rc=$?
[ "$rc" = 0 ] && grep -q "could not make the initramfs" "$T/err2" && ok "initramfs: a failing dkinitramfs only prints a message" || bad "initramfs: rc=$rc $(cat "$T/err2")"
rm -f "$T/dkinitramfs.fail"
PATH=$OLDPATH
rm -f "$T/bin/dkinitramfs"; PATH=$T/bin:$PATH
upgrade 7.8 7.8.2 7.8 7.8.3 7.8.3 && ok "initramfs: without dkinitramfs installed nothing happens" || bad "initramfs: failed without the generator"
PATH=$OLDPATH

# `initramfs`: the packaged kernel's image is remade, only where there is one; the manifest says which
printf '#!/bin/sh\necho "$*" >> %s/remade\n[ ! -e %s/dkinitramfs.fail ]\n' "$T" "$T" > "$T/bin/dkinitramfs"; chmod 755 "$T/bin/dkinitramfs"
mkdir -p "$T/usr/lib/kernel-keep"; cp "$T/list" "$T/usr/lib/kernel-keep/linux.manifest"
rm -f "$T/boot/initrd.img-7.8-FenrirOS" "$T/remade"
PATH=$T/bin:$PATH
sh "$KK" initramfs
[ ! -e "$T/remade" ] && ok "initramfs command: none is made where there was none" || bad "initramfs command: made one: $(cat "$T/remade")"
: > "$T/boot/initrd.img-7.8-FenrirOS"; : > "$T/boot/initrd.img-7.8.3-mine"
sh "$KK" initramfs
[ "$(wc -l < "$T/remade" | tr -d ' ')" = 1 ] && grep -q -- "--release 7.8.3-FenrirOS --name 7.8-FenrirOS" "$T/remade" && ok "initramfs command: only the packaged kernel's is remade" || bad "initramfs command: $(cat "$T/remade" 2>/dev/null)"
: > "$T/dkinitramfs.fail"
if sh "$KK" initramfs 2> /dev/null; then bad "initramfs command: a failure was not reported"; else ok "initramfs command: a failure is the exit status"; fi
rm -f "$T/dkinitramfs.fail"
PATH=$OLDPATH

echo; [ "$fail" -eq 0 ] && echo "all kernel-keep tests passed" || echo "$fail kernel-keep test(s) FAILED"
exit "$fail"
