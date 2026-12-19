#!/usr/bin/env python3
"""The third stage of the ISO checks (after tests/iso-check.sh and tests/iso-boot.sh): install from a live ISO in
QEMU, boot what was installed, and ask it.

    python3 -I tests/iso-install.py [--profile NAME] out/archive/FenrirOS-v0-dkde-devel-YYYYMMDD-HHMM.iso [bios] [dual] [sdboot]

The profile comes from the image's name (the table of tests/iso-profile.sh); a server's install is also asked for its guard.

  bios  BIOS, a blank disk, the whole disk, dklilo.
  dual  UEFI, GRUB, installed into the free space of a disk laid out like a Windows computer. The "Windows" is a
        stand-in: its partitions and file names, no Microsoft code. Checked: nothing of it changes and GRUB lists it.
  sdboot  UEFI, systemd-boot, a blank disk, the whole disk (the ISO needs the systemd-boot package). Checked: the boot entries, the initramfs line, rootwait.

All when none is named. The ISO needs dkinstaller with --answers, and for dual one that installs into free space
(0.0.9 or later). For trying the checks on an older ISO, INSTALLER=path/to/dkrescue-install runs that installer instead
of the ISO's own; the report says so, and such a run says nothing about the ISO's installer. The live system is booted from a SATA CD: which
virtual drives the loader must read reliably is tests/iso-boot.sh's job, not this one's, so a live boot that fails
is retried (LIVE_TRIES, 5). Needs KVM, qemu-system-x86_64, OVMF, sfdisk, mkfs.vfat, mtools, mkntfs and ntfscp, about
4 GB of memory and 15 GB under work/. NOT tested: real hardware, a real Windows (or starting it), Secure Boot, a
network. Logs: work/iso-install/<iso name>/. The report goes beside the ISO as <iso>.install.txt.
Exit status: 0 every check passed, 1 a check failed, 2 the test could not run.
"""
import base64, hashlib, os, re, shutil, subprocess, sys, time

OVMF_CODE = "/usr/share/OVMF/OVMF_CODE_4M.fd"
OVMF_VARS = "/usr/share/OVMF/OVMF_VARS_4M.fd"
# the password of the throwaway test user and root is "test"
HASH = "$6$I4t7sqKWmGtopxks$SCHm4tvsQu4PvjNZsmR0s.I0gdjeb2jJGlvkdUMdJxviyy9CQJ1WyAmdDSUosIAT6bvM14K3/nPBV/bztjGHb1"
MAC = "00:11:22:33:44:55"  # not a virtual machine vendor's, so eudev's generator saves a rule for it
ESP, MSR, WIN, REC = (2048, 204800), (206848, 32768), (239616, 16777216), (17016832, 1048576)

report = []


def say(line):
    print(line, flush=True)
    report.append(line)


def check(good, what, detail=""):
    say(f"CHECK {'ok  ' if good else 'FAIL'} {what}" + (f": {detail}" if detail and not good else ""))


PROFILES = ("server", "cli-devel", "desktop", "desktop-devel", "full")
server = False  # set by main() from the profile


def profile_of(iso):
    image = os.path.basename(iso).removesuffix(".iso")
    image = re.sub(r"^FenrirOS-v\d*-", "", image)
    image = re.sub(r"-\d{8}-\d{4}(-\d*)?$", "", image)
    return {"server": "server", "buildserver": "cli-devel", "dkde-devel-cli": "cli-devel", "dkde": "desktop",
            "dkde-devel": "desktop-devel", "uj": "desktop-devel"}.get(image, "full")


def answers(bootloader, partitioning):
    return f'''[install]
bootloader = "{bootloader}"
disk = "sda"
partitioning = "{partitioning}"
confirm_erase = "/dev/sda"
when_done = "poweroff"

[system]
hostname = "isotest"
root_hash = "{HASH}"
user = "tester"
user_hash = "{HASH}"
timezone = "America/Chicago"
keymap = "us"
'''


class VM:
    """QEMU with the serial console on a pair of pipes."""

    def __init__(self, work, name, args):
        self.log = f"{work}/{name}.log"
        pipe = f"{work}/serial"
        for end in (".in", ".out"):
            if os.path.exists(pipe + end):
                os.unlink(pipe + end)
            os.mkfifo(pipe + end)
        open(self.log, "wb").close()
        self.reader = subprocess.Popen(["sh", "-c", 'exec cat "$1" >>"$2"', "sh", pipe + ".out", self.log])
        self.fd = os.open(pipe + ".in", os.O_RDWR)
        self.q = subprocess.Popen(["qemu-system-x86_64", "-name", "dkbuild-install-test", "-accel", "kvm", "-cpu", "host",
                                   "-m", "4096", "-smp", "4", "-vga", "std", "-display", "none", "-no-reboot",
                                   "-serial", f"pipe:{pipe}"] + args, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)

    def text(self):
        raw = open(self.log, "rb").read().decode(errors="replace")
        return re.sub(r"\x1b\[[0-9;?=]*[a-zA-Z]", "", raw).replace("\r", "")

    def wait(self, pattern, seconds):
        for _ in range(seconds):
            found = re.search(pattern, self.text())
            if found or self.q.poll() is not None:
                return found or re.search(pattern, self.text())
            time.sleep(1)
        return None

    def send(self, line, pause=1.0):
        os.write(self.fd, (line + "\r").encode())
        time.sleep(pause)

    def upload(self, path, content):
        data = base64.b64encode(content.encode()).decode()
        self.send(f": > {path}.b64", 0.3)
        for i in range(0, len(data), 76):
            self.send(f"echo {data[i:i + 76]} >> {path}.b64", 0.1)
        self.send(f"base64 -d {path}.b64 > {path}", 0.5)

    def stop(self, grace=0):
        for _ in range(grace):
            if self.q.poll() is not None:
                break
            time.sleep(1)
        ended = self.q.poll() is not None
        if not ended:
            self.q.kill()
        self.q.wait()
        self.reader.kill()
        self.reader.wait()
        os.close(self.fd)
        return ended


def sata(disk):
    return ["-machine", "q35", "-drive", f"file={disk},format=raw,if=none,id=d0", "-device", "ide-hd,drive=d0,bus=ide.0"]


def firmware(work, fresh):
    if fresh:
        shutil.copy(OVMF_VARS, f"{work}/vars.fd")
    return ["-drive", f"if=pflash,format=raw,readonly=on,file={OVMF_CODE}",
            "-drive", f"if=pflash,format=raw,file={work}/vars.fd"]


def install(iso, work, disk, toml, uefi):
    """Boot the live ISO and run the installer with an answers file. True when it reports success."""
    tries = int(os.environ.get("LIVE_TRIES", "5"))
    other = os.environ.get("INSTALLER")
    command = "dkrescue-install"
    if other:
        # the program reaches the live system as a raw disk, which it sees as sdb
        tool = f"{work}/installer.img"
        shutil.copy(other, tool)
        size = os.path.getsize(tool)
        with open(tool, "r+b") as f:
            f.truncate((size // (1 << 20) + 2) << 20)
        command = "/tmp/other-installer"
    for attempt in range(1, tries + 1):
        if uefi:
            args = sata(disk) + firmware(work, True) + ["-nic", "none",
                    "-drive", f"file={iso},format=raw,if=none,id=cd0,media=cdrom,readonly=on",
                    "-device", "ide-cd,drive=cd0,bus=ide.1,bootindex=0"]
        else:
            args = ["-nic", "none", "-drive", f"file={disk},format=raw,if=ide,index=0", "-cdrom", iso, "-boot", "d"]
        if other:
            args += (["-drive", f"file={tool},format=raw,if=none,id=tool", "-device", "ide-hd,drive=tool,bus=ide.2"] if uefi
                     else ["-drive", f"file={tool},format=raw,if=ide,index=1"])
        vm = VM(work, "install", args)
        if vm.wait(r"login:", 200):
            break
        vm.stop()
        say(f"CHECK info live boot attempt {attempt} of {tries} reached no login prompt")
    else:
        check(False, "the live system booted to a login prompt")
        return False
    try:
        time.sleep(20)
        vm.send("live", 5)
        vm.send("stty -echo")
        vm.upload("/tmp/answers.toml", toml)
        if other:
            vm.send(f"sudo head -c {size} /dev/sdb > {command}; chmod +x {command}", 5)
        vm.send(f"sudo {command} --answers /tmp/answers.toml --yes-really-erase sda; echo INSTALL-''EXIT=$?")
        done = vm.wait(r"INSTALL-EXIT=(\d+)|reboot: Power down", 1500)
        good = bool(done) and done.group(1) in (None, "0") and "Installation complete" in vm.text()
        check(good, "the installer finished and reported success", "see install.log")
        return good
    finally:
        vm.stop(grace=60)


GUEST = r'''
ok() { echo "CHECK ok   $*"; }
bad() { echo "CHECK FAIL $*"; }
sleep 15
# what the first login adds to the home (~/.local/state) is not a fault: only what is missing or differs is
diff -r -x .cache /etc/skel /home/tester 2>&1 | grep -v '^Only in /home/tester[/:]' >/tmp/skel.diff
if [ ! -s /tmp/skel.diff ]; then ok "the new user's home has every default file"
else bad "the new user's home lacks default files: $(head -n 3 /tmp/skel.diff | tr '\n' ' ')"; fi
[ "$(stat -c %U /home/tester)" = tester ] && ok "the home directory belongs to its user" || bad "wrong owner of the home directory"
failed=$(dinitctl list | grep -E '^\[ *[{(]? *X')
[ -z "$failed" ] && ok "no service is marked failed" || bad "failed services: $(echo "$failed" | tr '\n' ' ')"
for s in udevd syslogd; do
    dinitctl status $s | grep -q 'State: STARTED' && ok "service $s is up" || bad "service $s is not up"
done
logger -p user.notice iso-install-user; logger -p auth.info iso-install-auth; sleep 2
grep -qs iso-install-user /var/log/messages && ok "a message reaches /var/log/messages" || bad "nothing in /var/log/messages"
grep -qs 'Linux version' /var/log/kern.log && ok "kernel messages are in /var/log/kern.log" || bad "no kernel messages in /var/log/kern.log"
if grep -qs iso-install-auth /var/log/auth.log && [ "$(stat -c %a:%U /var/log/auth.log)" = 600:root ]; then ok "auth.log is written and only root reads it"
else bad "auth.log: $(stat -c %a:%U /var/log/auth.log 2>&1)"; fi
[ "$(cat /sys/class/net/eth0/address 2>/dev/null)" = @MAC@ ] && ok "the network card is eth0" || bad "no eth0 with the card's address: $(ls /sys/class/net | tr '\n' ' ')"
grep -qs '@MAC@.*NAME="eth0"' /etc/udev/rules.d/70-persistent-net.rules && ok "the name eth0 is saved for the card" || bad "no saved rule for eth0"
[ -z "$(awk '$2 ~ /:0202$/' /proc/net/udp /proc/net/udp6)" ] && ok "nothing listens on the syslog network port" || bad "UDP port 514 is open"
# dksysconf (when the image has it): the rules load, and a full run as root (real chroot-free run on /, setcap, usermod, the caches) ends without a failed task
if [ -x /usr/sbin/dksysconf ]; then
    dksysconf check >/tmp/dks-check.log 2>&1; rc=$?
    [ $rc != 2 ] && ok "dksysconf: the rule files load (check status $rc)" || bad "dksysconf: rule error: $(head -n 3 /tmp/dks-check.log | tr '\n' ' ')"
    dksysconf run --all >/tmp/dks-run.log 2>&1; rc=$?
    [ $rc = 0 ] && ok "dksysconf run --all: every task ran or was skipped, none failed" || bad "dksysconf run --all status $rc: $(grep -i -E 'FAILED|error' /tmp/dks-run.log | head -n 4 | tr '\n' ' ')"
fi
# SELinux (when the image has a policy and the kernel has SELinux): the policy is loaded by the initramfs or the selinux service, and says which
if [ -f /etc/selinux/config ] && grep -qw selinuxfs /proc/filesystems; then
    [ -e /sys/fs/selinux/enforce ] && ok "SELinux: selinuxfs is mounted, mode $(cat /sys/fs/selinux/enforce) (1 enforcing, 0 permissive)" || bad "SELinux: no /sys/fs/selinux/enforce; the log says: $(cat /var/log/selinux-load.log 2>&1 | tail -n 2 | tr '\n' ' ')"
    ctx=$(tr -d '\000' < /proc/1/attr/current 2>/dev/null)
    case $ctx in ''|kernel) bad "SELinux: pid 1 has context '$ctx' (the policy was loaded after init started, or not at all)" ;; *) ok "SELinux: init runs as $ctx" ;; esac
fi
'''
GUEST_SERVER = r'''
for s in firewalld fail2ban auditd; do
    dinitctl status $s | grep -q 'State: STARTED' && ok "service $s is up" || bad "service $s is not up"
done
'''
GUEST_DUAL = r'''
[ -d /sys/firmware/efi ] && ok "the installed system runs under UEFI" || bad "not a UEFI boot"
entries=$(grep -E "^menuentry |^submenu " /boot/grub/grub.cfg | cut -d"'" -f2)
echo "$entries" | grep -q '^Windows Boot Manager' && ok "GRUB's menu lists Windows" || bad "no Windows entry in grub.cfg (entries: $(echo "$entries" | tr '\n' ';'))"
update-grub >/tmp/ug.log 2>&1 || bad "update-grub failed: $(tail -n 3 /tmp/ug.log)"
entries=$(grep -E "^menuentry |^submenu " /boot/grub/grub.cfg | cut -d"'" -f2)
echo "$entries" | grep -q '^Windows Boot Manager' && ok "Windows is still listed after update-grub" || bad "no Windows entry after update-grub"
echo "$entries" | grep -q '^FenrirOS (on /dev/' && bad "the running system lists itself as another system" || ok "the running system does not list itself as another system"
'''


GUEST_SD = r'''
[ -d /sys/firmware/efi ] && ok "the installed system runs under UEFI" || bad "not a UEFI boot"
set -- /boot/loader/entries/*.conf
[ -f "$1" ] && ok "systemd-boot has boot entries ($#)" || bad "no entries in /boot/loader/entries"
[ -f /boot/loader/loader.conf ] && ok "loader.conf is there" || bad "no /boot/loader/loader.conf"
for e in "$@"; do
    k=$(sed -n 's/^linux[ \t]*//p' "$e" | head -n 1)
    [ -n "$k" ] && [ -f "/boot$k" ] && ok "$(basename "$e"): the kernel file $k exists" || bad "$(basename "$e"): kernel '$k' not found in /boot"
    grep -q '^options .*root=PARTUUID=' "$e" && ok "$(basename "$e"): root is given by partition id" || bad "$(basename "$e"): no root=PARTUUID in $(grep '^options' "$e")"
    grep -q '^options .*rootwait' "$e" && ok "$(basename "$e"): rootwait" || bad "$(basename "$e"): no rootwait"
    if ls /boot/initrd.img-* >/dev/null 2>&1; then
        i=$(sed -n 's/^initrd[ \t]*//p' "$e" | grep initrd.img | head -n 1)
        [ -n "$i" ] && [ -f "/boot$i" ] && ok "$(basename "$e"): the initramfs line names an existing file ($i)" || bad "$(basename "$e"): an initramfs exists but the entry has no initrd line for it"
    fi
done
'''


def first_boot(work, disk, uefi, name):
    """Boot the installed disk, log in as the new user and run the checks as root."""
    nic = ["-netdev", "user,restrict=on,id=n0", "-device", f"e1000,netdev=n0,mac={MAC}"]
    args = (sata(disk) + firmware(work, False) if uefi else ["-drive", f"file={disk},format=raw,if=ide,index=0"]) + nic
    vm = VM(work, "boot", args)
    try:
        if not vm.wait(r"isotest login:", 200):
            check(False, "the installed system booted to a login prompt", "see boot.log")
            return
        check(True, "the installed system booted to a login prompt")
        time.sleep(15)
        vm.send("tester", 4)
        vm.send("test", 6)
        vm.send("stty -echo")
        script = (GUEST + {"dual": GUEST_DUAL, "sdboot": GUEST_SD}.get(name, "") + (GUEST_SERVER if server else "")).replace("@MAC@", MAC) + "\necho SCRIPT-COMPLETE\n"
        vm.upload("/tmp/check.sh", script)
        vm.send("echo test | sudo -S -p '' sh /tmp/check.sh; echo CHECKS-''END")
        finished = vm.wait(r"\nCHECKS-END", 300)
        lines = [line for line in vm.text().split("\n") if line.startswith("CHECK ")]
        for line in lines:
            say(line)
        # the script ends with its own marker: one CHECK line from a script that died after it does not count
        complete = any(line.strip() == "SCRIPT-COMPLETE" for line in vm.text().split("\n"))
        check(bool(finished) and bool(lines) and complete, "the checks ran to the end", "see boot.log")
        vm.send("echo test | sudo -S -p '' poweroff")
    finally:
        vm.stop(grace=60)


def run(*argv, **kw):
    subprocess.run(argv, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, **kw)


def digest(disk, start, count):
    h = hashlib.sha256()
    with open(disk, "rb") as f:
        f.seek(start * 512)
        left = count * 512
        while left:
            block = f.read(min(left, 1 << 22))
            h.update(block)
            left -= len(block)
    return h.hexdigest()


WINDOWS_FILES = ("EFI/Microsoft/Boot/bootmgfw.efi", "EFI/Microsoft/Boot/BCD", "EFI/Boot/bootx64.efi")


def windows_files(work, disk):
    got = {}
    for name in WINDOWS_FILES:
        out = f"{work}/esp.file"
        if os.path.exists(out):
            os.unlink(out)
        r = subprocess.run(["mcopy", "-n", "-i", f"{disk}@@{ESP[0] * 512}", f"::/{name}", out], capture_output=True)
        got[name] = open(out, "rb").read() if r.returncode == 0 else None
    return got


def windows_table(disk):
    dump = subprocess.run(["sfdisk", "-d", disk], capture_output=True, text=True, check=True).stdout
    starts = {str(p[0]) for p in (ESP, MSR, WIN, REC)}
    return [line for line in dump.split("\n") if (m := re.search(r"start= *(\d+)", line)) and m[1] in starts]


def fake_windows(work, disk):
    """The partition layout and the file names of a Windows UEFI computer; the contents are placeholders."""
    layout = "label: gpt\n" + "".join(
        f'start={p[0]}, size={p[1]}, type={t}, name="{n}"\n' for p, t, n in (
            (ESP, "C12A7328-F81F-11D2-BA4B-00A0C93EC93B", "EFI system partition"),
            (MSR, "E3C9E316-0B5C-4DB8-817D-F92DF00215AE", "Microsoft reserved partition"),
            (WIN, "EBD0A0A2-B9E5-4433-87C0-68B6B72699C7", "Basic data partition"),
            (REC, "DE94BBA4-06D1-4D40-A16A-BFD50179D6AC", "Recovery")))
    run("sfdisk", "-q", disk, input=layout.encode())
    esp = f"{work}/esp.img"
    with open(esp, "wb") as f:
        f.truncate(ESP[1] * 512)
    run("mkfs.vfat", "-F", "32", "-n", "SYSTEM", esp)
    run("mmd", "-i", esp, "::/EFI", "::/EFI/Microsoft", "::/EFI/Microsoft/Boot", "::/EFI/Boot")
    for name in WINDOWS_FILES:
        with open(f"{work}/stand-in", "w") as f:
            f.write(f"stand-in for {name}\n")
        run("mcopy", "-i", esp, f"{work}/stand-in", f"::/{name}")
    images = [(esp, ESP)]
    for label, part in (("Windows", WIN), ("Recovery", REC)):
        img = f"{work}/{label}.img"
        with open(img, "wb") as f:
            f.truncate(part[1] * 512)
        run("mkntfs", "-F", "-Q", "-q", "-L", label, img)
        run("ntfscp", "-q", img, f"{work}/stand-in", "keep-me.txt")
        images.append((img, part))
    for img, part in images:
        run("dd", f"if={img}", f"of={disk}", "bs=512", f"seek={part[0]}", "conv=notrunc,sparse")
        os.unlink(img)


def scenario(name, iso, base):
    first_line = len(report)
    work = f"{base}/{name}"
    os.makedirs(work)
    disk = f"{work}/disk.img"
    with open(disk, "wb") as f:
        f.truncate(40 * 1024 ** 3)
    uefi = name in ("dual", "sdboot")
    if name == "dual":
        fake_windows(work, disk)
        before = ([digest(disk, *p) for p in (MSR, WIN, REC)], windows_table(disk), windows_files(work, disk))
        if len(before[1]) != 4 or None in before[2].values():
            raise RuntimeError("the stand-in Windows disk was not made right")
    installed = install(iso, work, disk, {"dual": answers("grub", "free-space"), "sdboot": answers("systemd-boot", "auto")}.get(name, answers("dklilo", "auto")), uefi)
    if name == "dual":
        check([digest(disk, *p) for p in (MSR, WIN, REC)] == before[0], "the Windows, reserved and recovery partitions are unchanged")
        check(windows_table(disk) == before[1], "the four old partition table entries are unchanged")
        after = windows_files(work, disk)
        changed = [n for n in WINDOWS_FILES if after[n] != before[2][n]]
        check(not changed, "Windows's files on the EFI System Partition are unchanged", ", ".join(changed))
    if installed:
        first_boot(work, disk, uefi, name)
    if not any(line.startswith("CHECK FAIL") for line in report[first_line:]):
        os.unlink(disk)  # kept after a failure, to look at


def main():
    global server
    argv = sys.argv[1:]
    profile = None
    if argv[:1] == ["--profile"]:
        profile, argv = (argv[1:2] or [""])[0], argv[2:]
    names = argv[1:] or ["bios", "dual", "sdboot"]
    if not argv or (profile is not None and profile not in PROFILES) or any(n not in ("bios", "dual", "sdboot") for n in names):
        print(__doc__, file=sys.stderr)
        return 2
    iso = os.path.abspath(argv[0])
    profile = profile or profile_of(iso)
    server = profile == "server"
    tools = ["qemu-system-x86_64", "sfdisk", "mkfs.vfat", "mmd", "mcopy", "mkntfs", "ntfscp"]
    missing = [t for t in tools if not shutil.which(t)] + [p for p in (iso, OVMF_CODE, OVMF_VARS) if not os.path.isfile(p)]
    if missing:
        print("cannot run, missing: " + ", ".join(missing), file=sys.stderr)
        return 2
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    base = f"{root}/work/iso-install/{os.path.basename(iso).removesuffix('.iso')}"
    shutil.rmtree(base, ignore_errors=True)
    with open(iso, "rb") as f:
        say(f"ISO     {iso}\nsha256  {hashlib.file_digest(f, 'sha256').hexdigest()}\nprofile {profile}")
    if os.environ.get("INSTALLER"):
        say(f"NOTE    installed with {os.environ['INSTALLER']}, NOT with the ISO's own installer")
    for name in names:
        say("")
        say(f"== {name}")
        try:
            scenario(name, iso, base)
        except (OSError, RuntimeError, subprocess.CalledProcessError) as e:
            say(f"could not run {name}: {e}")
            return 2
    fails = sum(line.startswith("CHECK FAIL") for line in report)
    say("")
    say("NOT CHECKED: real hardware; a real Windows, or starting it; Secure Boot; a network; the desktop.")
    say(f"RESULT: {fails} install check(s) FAILED. Do not hand out this ISO." if fails else
        f"RESULT: {sum(line.startswith('CHECK ok') for line in report)} install checks passed.")
    try:
        # a run with another installer, or of only one scenario, does not replace the ISO's full report
        full = not os.environ.get("INSTALLER") and set(names) == {"bios", "dual", "sdboot"}
        with open(iso + (".install.txt" if full else ".install-partial.txt"), "w") as f:
            f.write("\n".join(report) + "\n")
    except OSError as e:
        print(f"(could not write {iso}.install.txt: {e})", file=sys.stderr)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
