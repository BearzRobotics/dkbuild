#!/usr/bin/env python3
# dkbuild licenses: which recipes are free software, which are not, and which licences cannot be classified.
# Embedded in dkbuild and run by `dkbuild licenses` with the host's python3. Reads the recipes (tomllib); changes nothing; no network.
#
# A recipe's `license` is an SPDX expression. Each id is looked up in FREE (licences the FSF or the OSI accept); `A AND B` is free when
# both are, `A OR B` when either is, `A WITH exception` is judged by A. licenses.toml (project root) holds the reviewed verdicts that the
# licence text cannot give: `[name]` with status = "free" or "nonfree" and a reason; it wins over the licence. It is kept apart from the
# recipes because a recipe change, even a metadata line, is an input of its package's hash. An id this list does not know is "unknown": it
# is reported, never guessed, so that it gets a reviewed line in licenses.toml (or the list grows by one).
#   dkbuild licenses [--json FILE] [--check]
import json
import os
import re
import sys
import tomllib

sys.dont_write_bytecode = True

FREE = set("""
0BSD AAL AFL-3.0 AGPL-3.0 AGPL-3.0-only AGPL-3.0-or-later APSL-2.0 Apache-1.1 Apache-2.0 Artistic-1.0 Artistic-1.0-Perl
Artistic-2.0 BSD-1-Clause BSD-2-Clause BSD-3-Clause-Attribution BSD-4-Clause-UC BSD-4.3TAHOE BSD-2-Clause-Patent BSD-3-Clause BSD-3-Clause-Clear BSD-3-Clause-LBNL BSD-4-Clause BSL-1.0
BlueOak-1.0.0 CC-BY-3.0 CC-BY-4.0 CC-BY-SA-3.0 CC-BY-SA-4.0 CC0-1.0 CDDL-1.0 CDDL-1.1 CECILL-2.1 CPAL-1.0 CPL-1.0 ECL-2.0 EFL-2.0
EPL-1.0 EPL-2.0 EUPL-1.1 EUPL-1.2 FSFAP FSFUL FSFULLR FTL GPL-1.0-or-later GPL-2.0 GPL-2.0-only GPL-2.0-or-later GPL-2.0+
GPL-3.0 GPL-3.0-only GPL-3.0-or-later GPL-3.0+ HPND IJG ICU ISC Intel Libpng LGPL-2.0 LGPL-2.0-only LGPL-2.0-or-later LGPL-2.1
LGPL-2.1-only LGPL-2.1-or-later LGPL-2.1+ LGPL-3.0 LGPL-3.0-only LGPL-3.0-or-later LPPL-1.3c MIT MIT-0 MIT-CMU MPL-1.1 MPL-2.0 MS-PL
MS-RL MulanPSL-2.0 NCSA NTP OFL-1.1 OLDAP-2.8 OSL-3.0 PHP-3.01 PSF-2.0 Python-2.0 Qhull Ruby SGI-B-2.0 SMLNJ Sleepycat TCL
UPL-1.0 Unicode-3.0 Unicode-DFS-2016 Unlicense Vim W3C WTFPL X11 Zlib ZPL-2.1 curl bzip2-1.0.6 libtiff libpng-2.0 blessing
OpenSSL OpenSSL-standalone HPND-sell-variant NIST-PD Beerware GFDL-1.3 GFDL-1.3-only GFDL-1.3-or-later GFDL-1.2 GFDL-1.2-only
GFDL-1.2-or-later GFDL-1.1 GFDL-1.1-only GFDL-1.1-or-later ImageMagick Imlib2 JasPer-2.0 Minpack Sendmail-8.23 CC-PDDC TU-Berlin-2.0 Zlib-acknowledgement PostgreSQL Python-2.0.1 SSH-OpenSSH MirOS Info-ZIP CNRI-Python Qt-GPL-exception-1.0 Bitstream-Vera Ubuntu-font-1.0 Zope
""".split())
# spellings that are plainly a free licence but not an SPDX id: counted as free, and listed so the recipe can be corrected
LOOSE = {
    "MIT License": "MIT", "BSD": "BSD-3-Clause", "BSD License": "BSD-3-Clause", "BSD 3-Clause License": "BSD-3-Clause",
    "Apache Software License": "Apache-2.0", "Apache 2.0": "Apache-2.0", "GPLv3": "GPL-3.0-only", "LGPL v3": "LGPL-3.0-only",
    "GNU Affero General Public License v3": "AGPL-3.0-only", "GNU Lesser General Public License v3 (LGPLv3)": "LGPL-3.0-only",
}

def judge(expr):
    """(status, note): status is free, nonfree or unknown."""
    expr = expr.strip()
    if expr in LOOSE:
        return "free", f"not an SPDX id: {expr!r} is read as {LOOSE[expr]}"
    toks = re.findall(r"\(|\)|[^\s()]+", expr)
    pos = 0
    unknown = []

    def atom():
        nonlocal pos
        if pos >= len(toks):
            return None
        t = toks[pos]
        if t == "(":
            pos += 1
            v = orexpr()
            if pos < len(toks) and toks[pos] == ")":
                pos += 1
            return v
        pos += 1
        if pos < len(toks) and toks[pos].upper() == "WITH":
            pos += 2
        t = t.rstrip("+") if t.rstrip("+") in FREE and t not in FREE else t
        if t in FREE:
            return True
        unknown.append(t)
        return None

    def andexpr():
        nonlocal pos
        vals = [atom()]
        while pos < len(toks) and toks[pos].upper() == "AND":
            pos += 1
            vals.append(atom())
        if any(v is None for v in vals):
            return None
        return all(vals)

    def orexpr():
        nonlocal pos
        vals = [andexpr()]
        while pos < len(toks) and toks[pos].upper() == "OR":
            pos += 1
            vals.append(andexpr())
        if any(v is True for v in vals):
            return True
        return None if any(v is None for v in vals) else False

    v = orexpr()
    if v is True:
        return "free", ""
    return "unknown", "unclassified: " + ", ".join(dict.fromkeys(unknown)) if unknown else "unclassified"

def recipes(root):
    pk = os.path.join(root, "packages")
    for letter in sorted(os.listdir(pk)):
        d = os.path.join(pk, letter)
        if not os.path.isdir(d):
            continue
        for name in sorted(os.listdir(d)):
            f = os.path.join(d, name, "package.toml")
            if os.path.isfile(f):
                try:
                    with open(f, "rb") as fh:
                        yield name, tomllib.load(fh)
                except Exception as e:  # a broken recipe is `dkbuild check`'s to report
                    print(f"licenses: {f}: {e}", file=sys.stderr)

def reviewed(root):
    f = os.path.join(root, "licenses.toml")
    if not os.path.isfile(f):
        return {}
    with open(f, "rb") as fh:
        return tomllib.load(fh)

def classify(root):
    out = []
    rev = reviewed(root)
    for name, r in recipes(root):
        lic = str(r.get("license", ""))
        v = rev.get(name)
        if v:
            status, note = v.get("status", "unknown"), str(v.get("reason", ""))
            if status not in ("free", "nonfree"):
                status, note = "unknown", f"licenses.toml: status of {name} must be free or nonfree"
        else:
            status, note = judge(lic)
        names = [r.get("name", name)] + [f"{r.get('name', name)}-{k}" for k in (r.get("subpackages") or {})]
        out.append({"recipe": name, "names": names, "license": lic, "status": status, "reason": note})
    return out

def main(argv):
    if len(argv) < 2:
        print("usage: licenses.py ROOT [--json FILE] [--check]", file=sys.stderr)
        return 2
    root, args = argv[1], argv[2:]
    jpath, check = None, False
    i = 0
    while i < len(args):
        if args[i] == "--json" and i + 1 < len(args):
            jpath = args[i + 1]
            i += 2
        elif args[i] == "--check":
            check = True
            i += 1
        else:
            print(f"licenses: unknown argument {args[i]!r}", file=sys.stderr)
            return 2
    rows = classify(root)
    by = {"free": [], "nonfree": [], "unknown": []}
    for r in rows:
        by[r["status"]].append(r)
    print(f"{len(rows)} recipes: {len(by['free'])} free, {len(by['nonfree'])} non-free, {len(by['unknown'])} unclassified")
    loose = [r for r in by["free"] if r["reason"].startswith("not an SPDX")]
    if by["nonfree"]:
        print("\nnon-free (licenses.toml):")
        for r in by["nonfree"]:
            print(f"  {r['recipe']:28} {r['license']:34} {r['reason']}")
    if by["unknown"]:
        print("\nunclassified (review each, then add a verdict to licenses.toml):")
        for r in by["unknown"]:
            print(f"  {r['recipe']:28} {r['license']:34} {r['reason']}")
    if loose:
        print(f"\n{len(loose)} read as free from a spelling that is not an SPDX id (fix the recipe): " + " ".join(r["recipe"] for r in loose))
    if jpath:
        flat = []
        for r in rows:
            for n in r["names"]:
                flat.append({"package": n, "license": r["license"], "status": r["status"], "reason": r["reason"] if r["status"] != "free" else ""})
        flat.sort(key=lambda x: x["package"])
        with open(jpath, "w") as fh:
            json.dump(flat, fh, indent=1, ensure_ascii=False)
            fh.write("\n")
        print(f"\nwrote {jpath} ({len(flat)} package names)")
    return 1 if check and by["unknown"] else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv))
