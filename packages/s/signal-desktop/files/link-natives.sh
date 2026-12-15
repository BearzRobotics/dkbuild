#!/bin/sh
# link-natives.sh NODE_MODULES RINGRTC_STUB
# Puts this system's native modules in a node_modules tree of Signal Desktop (see the recipe header):
# the modules the npm packages ship as prebuilt glibc binaries are replaced by links to the packages
# libsignal-node and signal-sqlcipher-node, and RingRTC's native loader by the stub (no calling).
set -e
nm=$1
stub=$2
test -d "$nm/@signalapp/libsignal-client-linux"
test -d "$nm/@signalapp/sqlcipher"
test -f "$nm/@signalapp/ringrtc/dist/ringrtc/Native.js"
test -f "$stub"

# prebuilt glibc modules of the npm packages (the testing build is for the upstream test suites)
rm -rf "$nm/@signalapp/libsignal-client-linux/prebuilds" "$nm/@signalapp/libsignal-client-linux/testing"
ln -s /usr/lib/libsignal-node/prebuilds "$nm/@signalapp/libsignal-client-linux/prebuilds"
rm -rf "$nm/@signalapp/sqlcipher/prebuilds"
ln -s /usr/lib/signal-sqlcipher-node/prebuilds "$nm/@signalapp/sqlcipher/prebuilds"

# calling: the loader of libringrtc is replaced
cp "$stub" "$nm/@signalapp/ringrtc/dist/ringrtc/Native.js"
cmp "$stub" "$nm/@signalapp/ringrtc/dist/ringrtc/Native.js"

# prebuilt macOS and Windows modules, useless here
for d in "$nm/@indutny/mac-screen-share/prebuilds" "$nm/@indutny/simple-windows-notifications/prebuilds"; do
    rm -rf "$d"
done
