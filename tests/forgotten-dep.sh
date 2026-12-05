#!/bin/sh
# SPEC.md 12: a recipe that uses lz4 without declaring it must fail to build,
# and the same recipe with the dependency declared must build.
set -u
cd "$(dirname "$0")/.."
. tests/lib.sh
# Stage 1 builds on the DKRescue image, which has lz4.h whether or not a recipe declares it, so a forgotten
# dependency cannot fail there. Stage 2 (--stage2, SPEC.md 7.3) fills the build root from rootfs/stage2 (the base
# build set only) and the recipe's declared dependencies, so it can. Needs rootfs/stage2 (images/stage2-root.toml).
[ -d rootfs/stage2 ] || { echo "skipped: no rootfs/stage2 (dkbuild image images/stage2-root.toml, then bootstrap-root --dest rootfs/stage2)"; exit 0; }
T=tests/trees/forgotten-dep
newtree "$T"
mkdemo "$T/src"
# the test tree's repo: hard links of the packages the recipe may declare, the main index (so apk can solve), the main keys
mkdir -p "$T/repo/x86_64"
for f in repo/x86_64/lz4-*.apk repo/x86_64/Packages.adb; do ln -f "$f" "$T/repo/x86_64/" 2>/dev/null || cp "$f" "$T/repo/x86_64/"; done
cp keys/*.pub "$T/keys/"
mkdir -p "$T/packages/u/uselz4"
recipe() { # $1 = extra lines (builddeps)
    cat > "$T/packages/u/uselz4/package.toml" <<EOF
name    = "uselz4"
version = "1"
release = 1
summary = "Test recipe: uses lz4.h"
license = "MIT"
options = ["!check"]
$1

source = [
    { url = "$DEMO_URL", sha256 = "$DEMO_SHA" },
]

build = '''
printf '#include <lz4.h>\nint main(void){return 0;}\n' > t.c
\$CC t.c -o t
'''
install = '''
mkdir -p \$pkgdir/usr/bin
cp t \$pkgdir/usr/bin/
'''
EOF
}
recipe ""
if ./zig-out/bin/dkbuild --tree $T pkg --stage2 --key "$TEST_KEY" uselz4 >/dev/null 2>&1; then
    echo "FAIL: built without declaring lz4"; exit 1
fi
recipe 'builddeps = ["lz4-devel"]'
if ! ./zig-out/bin/dkbuild --tree $T pkg --stage2 --key "$TEST_KEY" uselz4 >/dev/null 2>&1; then
    echo "FAIL: did not build with lz4 declared"; exit 1
fi
echo "ok: forgotten dependency fails, declared dependency builds"
