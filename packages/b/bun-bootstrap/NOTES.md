# bun-bootstrap

The seed for building Bun from source (`bun`, selfhost): upstream's Bun 1.4.4 for x86_64 musl, repackaged.
Why a seed: Bun's build runs its code generators and bundler with a Bun (`bun install`, `bun build`, scripts that
use Bun's own APIs; scripts/build/tools.ts findBun says so, and CI pins 1.4.4 for the 1.5.0 build:
scripts/build/ci-images/spec.ts `pins.bun`). Node cannot stand in for them. Only the first build of `bun` uses this
one (stage0deps); every later build runs on the previous `bun` package, as `rust` does on rust-bootstrap. It
installs under /usr/lib/bun-bootstrap, so it never conflicts with `bun`, and nothing depends on it at run time:
leave it out of images. A prebuilt binary, accepted by the maintainer only as a seed of this kind (2026-12-21).
It is dynamically linked to GCC's libstdc++ and libgcc_s (upstream's musl build): the `bun` wrapper in
/usr/lib/bun-bootstrap/bin puts /usr/lib/gcc16/lib on the library path for it (the path of the `gcc` package's
C++ runtime, see gcc's recipe notes, r5) and runs the real binary. The build of `bun` puts that bin/ on its PATH.

## History

Newest first.

- 2026-12-27: r1 first build failed in its install check: it ran the wrapper from $pkgdir, which execs
  /usr/lib/bun-bootstrap/libexec/bun, not there before the package is installed. The check runs that binary from
  $pkgdir with the wrapper's library path, and checks the wrapper names it.
- 2026-12-27: moved from wip/queue to packages/ with bun (for rscode). The notes moved out of package.toml.
