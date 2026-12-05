#!/usr/bin/env python3
"""Compare the same apk file in two repositories, file by file (apk adbdump hashes).
    pkgcmp.py DIR_A DIR_B FILE.apk...      each FILE.apk must be in both; prints the paths whose content differs.
Needs rootfs/stage2 (its apk reads the packages) and user namespaces. Exit 0 if every file is identical, 1 if not."""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
R = os.path.join(ROOT, "rootfs", "stage2")


def dump(d, f):
    sh = f"mkdir -p {R}/dkcmp && mount --bind {d} {R}/dkcmp && chroot {R} /usr/bin/apk adbdump /dkcmp/{f}"
    out = subprocess.run(["unshare", "-Urm", "sh", "-c", sh], capture_output=True, text=True).stdout
    files, d_name, name = {}, "", None
    for l in out.splitlines():
        m = re.match(r"  - name: (.*)$", l)
        if m:
            d_name = m.group(1)
            continue
        m = re.match(r"      - name: (.*)$", l)
        if m:
            name = d_name + "/" + m.group(1)
            files[name] = None
            continue
        m = re.match(r"        hash: (.*)$", l)
        if m and name:
            files[name] = m.group(1)
    return files


def main():
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    a, b, bad = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]), 0
    for f in sys.argv[3:]:
        fa, fb = dump(a, f), dump(b, f)
        diff = [k for k in sorted(set(fa) | set(fb)) if fa.get(k) != fb.get(k)]
        if diff:
            bad = 1
            print(f"DIFFERENT {f}: {len(diff)} of {len(set(fa) | set(fb))} files")
            for k in diff[:15]:
                print("    " + k)
        else:
            print(f"same      {f}: {len(fa)} files")
    return bad


sys.exit(main())
