#!/bin/sh
# dkinitramfs against a real kernel: builds the initramfs from the kernel, modules and programs of a built live ISO (generator, init and program list from this tree), then boots it in QEMU (kernel and initramfs given
# directly, no boot loader) with the root on small test disks, and checks what it prints. No root needed: the disks are made with mke2fs -d and sfdisk.
#
#   sh tests/initramfs.sh ISO
#
# Needs xorriso, unsquashfs, qemu-system-x86_64, mke2fs, sfdisk, zstd, and dksh 0.16.0-alpha.9 or newer (DKSH=PATH for another one):
# it runs the generator and goes into the image in place of the ISO's own, which may be older. KVM is used when /dev/kvm is usable.
set -u
iso=${1:?usage: initramfs.sh ISO}
cd "$(dirname "$0")/.." || exit 1
[ -f "$iso" ] || { echo "no ISO: $iso" >&2; exit 2; }
for t in xorriso unsquashfs qemu-system-x86_64 mke2fs sfdisk zstd; do command -v "$t" > /dev/null 2>&1 || { echo "needs $t" >&2; exit 2; }; done
W=work/initramfs-test
rm -rf "$W"; mkdir -p "$W"
fail=0
ok() { echo "ok    $*"; }
bad() { echo "FAIL  $*"; fail=$((fail + 1)); }
GEN=packages/d/dkinitramfs/files/dkinitramfs
DKSH=$(command -v "${DKSH:-dksh}")
if [ -z "$DKSH" ] || ! "$DKSH" -c 'sys.requires("0.16.0-alpha.9")' > /dev/null 2>&1; then echo "needs dksh 0.16.0-alpha.9 or newer (DKSH=PATH)" >&2; exit 2; fi

echo "== the kernel and what the generator needs, from $(basename "$iso")"
xorriso -osirrox on -indev "$iso" -extract /live/rootfs.sfs "$W/rootfs.sfs" -extract /boot/vmlinuz "$W/vmlinuz" > /dev/null 2>&1
[ -s "$W/rootfs.sfs" ] && [ -s "$W/vmlinuz" ] || { echo "the ISO lacks live/rootfs.sfs or boot/vmlinuz" >&2; exit 2; }
chmod u+rw "$W/rootfs.sfs" "$W/vmlinuz"
unsquashfs -no-xattrs -q -f -d "$W/root" "$W/rootfs.sfs" usr/lib usr/bin usr/sbin usr/share/keymaps usr/share/terminfo > /dev/null 2>&1
chmod -R u+rwX "$W/root"
release=$(ls "$W/root/usr/lib/modules" | head -n 1)
[ -n "$release" ] && [ -x "$W/root/usr/bin/dash" ] || { echo "no modules or dash in the root" >&2; exit 2; }
echo "release $release"
cp "$DKSH" "$W/root/usr/bin/dksh"
F=packages/d/dkinitramfs/files
# only this package's hooks: the others have their own tests
rm -rf "$W/root/usr/lib/dkinitramfs"; mkdir -p "$W/root/usr/lib/dkinitramfs/hooks/post-mount.d"
cp "$F/init" "$F/programs" "$W/root/usr/lib/dkinitramfs/"
cp "$F/selinux-hook.dksh" "$W/root/usr/lib/dkinitramfs/hooks/post-mount.d/50-selinux.dksh"
# hooks of both kinds, in /etc as an administrator's: what they print is checked at the first boot
E=$W/root/etc/dkinitramfs/hooks
mkdir -p "$E/pre-mount.d" "$E/post-mount.d" "$E/build.d"
echo marker > "$W/root/etc/dktest-marker"
# shellcheck disable=SC2016  # the hooks' own text: they expand it when they run
{
    echo 'add_file /etc/dktest-marker /etc/dktest-from-sh' > "$E/build.d/50-test"
    echo 'addFile("/etc/dktest-marker", "/etc/dktest-from-dksh")' > "$E/build.d/60-test.dksh"
    printf '%s\n' 'onPreMount(fn() {' '	say("DKTEST-DKSH-PRE root=${root}")' '})' 'onPostMount(fn() {' '	say("DKTEST-DKSH-POST dev=${rootDev}")' '})' > "$E/pre-mount.d/70-test.dksh"
    printf '%s\n' 'onPreMount(fn() {' '	error("deliberately broken")' '})' > "$E/pre-mount.d/75-broken.dksh"
    echo 'echo "DKTEST-SH-HOOK dev=$dev rwmode=$rwmode"' > "$E/post-mount.d/80-test"
}

echo "== the generator"
export SOURCE_DATE_EPOCH=1700000000
if "$DKSH" "$GEN" --root "$W/root" --release "$release" --name test --output "$W/initrd.img" --verbose 2> "$W/gen.err"; then ok "dkinitramfs wrote an image ($(wc -c < "$W/initrd.img") bytes; $(sed -n 's/.*: \([0-9]*\) modules.*/\1/p' "$W/gen.err" | head -n 1) modules)"
else bad "dkinitramfs failed: $(cat "$W/gen.err")"; exit 1; fi
"$DKSH" "$GEN" --root "$W/root" --release "$release" --name test --output "$W/initrd2.img" 2> /dev/null
[ "$(sha256sum < "$W/initrd.img")" = "$(sha256sum < "$W/initrd2.img")" ] && ok "the same inputs give the same image" || bad "two runs differ"
"$DKSH" "$GEN" --root "$W/root" --release "$release" --list > "$W/list" 2> /dev/null
for f in init dev/console usr/bin/dksh etc/dktest-from-sh etc/dktest-from-dksh hooks/pre-mount.d/70-test.dksh hooks/post-mount.d/80-test hooks/post-mount.d/50-selinux.dksh usr/bin/dash usr/bin/sh usr/bin/edit usr/bin/msedit usr/sbin/modprobe usr/sbin/switch_root usr/lib/libblkid.so.1 etc/modules.devices "usr/lib/modules/$release/modules.dep" "usr/lib/modules/$release/modules.dep.bin" hooks/pre-mount.d; do
    grep -qx "$f" "$W/list" && ok "the image has $f" || bad "the image lacks $f"
done
grep -q "^usr/lib/modules/$release/kernel/" "$W/list" && ok "the image has kernel modules" || bad "the image has no kernel modules"
if "$DKSH" "$GEN" --root "$W/root" --release nonexistent --output "$W/x.img" > /dev/null 2>&1; then bad "an unknown release was accepted"; else ok "an unknown release is refused"; fi

echo "== test disks"
mkdir -p "$W/tiny/bin" "$W/tiny/sbin" "$W/tiny/dev" "$W/tiny/proc" "$W/tiny/sys" "$W/tiny/run" "$W/tiny/etc"
cp "$W/root/usr/bin/dash" "$W/tiny/bin/sh"
cp "$W/root/usr/bin/mount" "$W/tiny/bin/mount"   # both static
cat > "$W/tiny/sbin/init" <<'INIT'
#!/bin/sh
/bin/mount -t proc proc /proc
read -r cmdline < /proc/cmdline
echo "DKTEST-INIT-OK $cmdline"
echo "DKTEST-ARGS [$*] FOO=${FOO:-unset}"
# what modprobe.blacklist= left in /run for the installed system (dash has no cat)
bl=''; if [ -f /run/modprobe.d/kernel-cmdline-blacklist.conf ]; then while read -r l; do bl="$bl$l;"; done < /run/modprobe.d/kernel-cmdline-blacklist.conf; fi
echo "DKTEST-BLACKLIST [$bl]"
# the hand-over: init must have /dev/console as its input and output
console=no
[ /proc/$$/fd/0 -ef /dev/console ] && [ /proc/$$/fd/1 -ef /dev/console ] && console=yes
echo "DKTEST-CONSOLE $console"
echo o > /proc/sysrq-trigger
read -r _ < /dev/console
INIT
chmod 755 "$W/tiny/sbin/init"
UUID=11111111-2222-3333-4444-555555555555
PUUID=01234567-89ab-cdef-0123-456789abcdef   # not symmetric: a wrong byte order must not pass
mke2fs -q -t ext4 -L dkroot -U "$UUID" -d "$W/tiny" "$W/ext4.img" 64M
truncate -s 80M "$W/gpt.img"
printf 'label: gpt\nstart=2048, type=L, uuid=%s\n' "$PUUID" | sfdisk -q "$W/gpt.img" 2> /dev/null
mke2fs -q -t ext4 -L dkpart -E offset=$((2048 * 512)) -d "$W/tiny" "$W/gpt.img" 60M
mkdir -p "$W/empty/dev"; mke2fs -q -t ext4 -L noinit -d "$W/empty" "$W/noinit.img" 16M
ok "ext4, GPT and no-init disks made"

accel="-accel tcg"; [ -r /dev/kvm ] && [ -w /dev/kvm ] && accel="-accel kvm -cpu host"
# run NAME 'DRIVE-OPTIONS' 'KERNEL-APPEND' [seconds]: the serial log is $W/NAME.log
run() {
    name=$1; drive=$2; append=$3; secs=${4:-60}
    # shellcheck disable=SC2086
    timeout "$secs" qemu-system-x86_64 $accel -m 1024 -display none -monitor none -no-reboot -serial "file:$W/$name.log" \
        -kernel "$W/vmlinuz" -initrd "$W/initrd.img" -append "console=ttyS0 panic=-1 $append" $drive > /dev/null 2>&1
    return 0
}
expect() { # NAME PATTERN WHAT
    if grep -aq -- "$2" "$W/$1.log"; then ok "$3"; else bad "$3 (see $W/$1.log)"; tail -n 6 "$W/$1.log" | sed 's/^/        /'; fi
}
VIRTIO="-drive file=$W/ext4.img,if=virtio,format=raw"
echo "== booting"
run dev "$VIRTIO" "root=/dev/vda rootwait"; expect dev "DKTEST-INIT-OK" "root=/dev/vda (virtio)"
expect dev "DKTEST-CONSOLE yes" "the new init has /dev/console"
expect dev "DKTEST-DKSH-PRE root=/dev/vda" "a dksh pre-mount hook runs and sees root"
expect dev "DKTEST-DKSH-POST dev=/dev/vda" "a dksh hook's post-mount function runs and sees the device"
expect dev "DKTEST-SH-HOOK dev=/dev/vda rwmode=ro" "an sh post-mount hook runs with dev and rwmode"
expect dev "hook 75-broken.dksh: deliberately broken" "a hook that fails is reported, and the boot goes on"
run uuid "$VIRTIO" "root=UUID=$UUID rootwait"; expect uuid "DKTEST-INIT-OK" "root=UUID= (virtio)"
run label "$VIRTIO" "root=LABEL=dkroot rootwait"; expect label "DKTEST-INIT-OK" "root=LABEL= (virtio)"
run nvme "-drive file=$W/ext4.img,if=none,id=n0,format=raw -device nvme,drive=n0,serial=dk1" "root=UUID=$UUID rootwait"; expect nvme "DKTEST-INIT-OK" "root=UUID= on NVMe"
run sata "-device ahci,id=ahci -drive file=$W/ext4.img,if=none,id=s0,format=raw -device ide-hd,drive=s0,bus=ahci.0" "root=LABEL=dkroot rootwait"; expect sata "DKTEST-INIT-OK" "root=LABEL= on SATA (AHCI)"
run usb "-device qemu-xhci -drive file=$W/ext4.img,if=none,id=u0,format=raw -device usb-storage,drive=u0" "root=UUID=$UUID rootwait" 90; expect usb "DKTEST-INIT-OK" "root=UUID= on a USB stick (rootwait)"
run part "-drive file=$W/gpt.img,if=virtio,format=raw" "root=PARTUUID=$PUUID rootwait"; expect part "DKTEST-INIT-OK" "root=PARTUUID= (GPT partition)"
run args "$VIRTIO" "root=UUID=$UUID rootwait FOO=bar single -- --quiet -t extra"; expect args "DKTEST-ARGS \\[single --quiet -t extra\\] FOO=bar" "the kernel's leftover arguments and variables reach the real init"
run bl "$VIRTIO" "root=UUID=$UUID rootwait modprobe.blacklist=foo:bar,baz_qux"; expect bl "DKTEST-BLACKLIST \\[blacklist foo;blacklist bar;blacklist baz_qux;\\]" "modprobe.blacklist= (with : and ,) reaches the installed system in /run/modprobe.d"
run rw "$VIRTIO" "root=UUID=$UUID rootwait rw"; expect rw "DKTEST-INIT-OK" "rw is accepted"
run fstype "$VIRTIO" "root=/dev/vda rootfstype=ext4 rootwait"; expect fstype "DKTEST-INIT-OK" "rootfstype= is used"
echo "== what it says when it cannot"
run missing "$VIRTIO" "root=UUID=00000000-0000-0000-0000-000000000000 rootdelay=3" 40; expect missing "cannot find the root device" "a root that is not there: the reason"; expect missing "a shell follows" "a root that is not there: a shell, not a hang or a panic"
run noroot "$VIRTIO" "rootwait" 30; expect noroot "no root= on the kernel command line" "no root=: the reason"
run noinit "-drive file=$W/noinit.img,if=virtio,format=raw" "root=/dev/vda rootwait" 40; expect noinit "has no /sbin/init" "a root without /sbin/init: the reason"
# every common storage driver is built into the kernel (ahci, nvme, virtio_blk, usb-storage); VMware's PVSCSI is a module
PVSCSI="-device pvscsi,id=pv -drive file=$W/ext4.img,if=none,id=p0,format=raw -device scsi-hd,drive=p0,bus=pv.0"
run pvscsi "$PVSCSI" "root=LABEL=dkroot rootwait"; expect pvscsi "DKTEST-INIT-OK" "root=LABEL= on PVSCSI (a driver that is a module, loaded by init)"
run blpv "$PVSCSI" "root=LABEL=dkroot rootdelay=6 modprobe.blacklist=vmw_pvscsi" 50; expect blpv "cannot find the root device" "modprobe.blacklist=vmw_pvscsi keeps that driver out (the root on PVSCSI is not found)"
run brk "$VIRTIO" "root=UUID=$UUID rootwait rd.break=mount" 30; expect brk "rd.break=mount" "rd.break=mount stops before mounting"
echo; [ "$fail" -eq 0 ] && echo "all dkinitramfs tests passed" || echo "$fail dkinitramfs test(s) FAILED"
exit "$fail"
