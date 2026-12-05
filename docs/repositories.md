# Repositories: main, extra repos, stable and unstable (design, 2026-12-05)

Decided by the user 2026-12-05. Not built yet (roadmap, "Repositories").

## Channels: stable and unstable

- **stable** and **unstable** are two build trees of the SAME recipes. Unstable is built from a different branch (newer versions); stable is what normal
  users get. An update that breaks something only reaches people who chose the bleeding edge.
- Neither is on by default in a way that mixes them: a system uses one channel. Unstable is chosen at install (or by editing `/etc/apk/repositories`);
  apk tags (`@unstable url`) allow single packages from it (to be tested with our apk before it is documented as supported).
- **Promotion** is a maintainer decision, made outside dkbuild: unstable packages are copied into the stable repo by `contrib/repo-promote.sh`
  (below). dkbuild never copies between channels by itself.

## Repos inside a channel (free, non-free, ...)

1. Recipes get an optional field `repo` (default `main`). A recipe with no `repo` is in main, so nothing existing changes (the field is not part of
   the hash of a recipe that leaves it out).
2. Each repo has its own directory, `Packages.adb` and key: `repo/<arch>/` is main (as now); another repo is `repo-<name>/<arch>/`
   (`repo-nonfree/x86_64/Packages.adb`), signed with `keys/dkbuild-<name>.rsa`.
3. The public keys ship in packages: `fenriros-keys` (main, in base) and `fenriros-keys-<name>` (for example `fenriros-keys-nonfree`). Installing the
   package is the opt-in: it adds the key and a commented-out repository line (`# https://.../repo-nonfree/x86_64/Packages.adb`) that the user enables.
4. apk trusts any key in `/etc/apk/keys`, so a repo without its own key falls back to the main key. That keeps the default simple: no key, it is main.
5. A package in main must not depend on a package in another repo (checked by `dkbuild check`); the other direction is fine.

## Promotion script (`contrib/repo-promote.sh`)

`contrib/repo-promote.sh UNSTABLE_REPO_DIR STABLE_REPO_DIR NAME...` copies the newest `.apk` files of each named package and its subpackages, refuses when
a dependency would be missing in stable (it lists what), and prints the `apk mkndx` and signing steps to run in the build tree's sandbox
(`dkbuild --tree STABLE_TREE reindex` once that command exists). It never deletes from stable.

## Build work (in this order)

1. `repo` field in `recipe.zig`, checked names, the cross-repo dependency check.
2. Publish, index, prune and `discs` per repo.
3. Per-repo keys and the `fenriros-keys-*` packages; installer and `dkbuild image` take `repositories` lines for them.
4. `dkbuild reindex` (so promotion can finish without a build), then the promotion script's last step.
5. Unstable tree: a second `--tree` on another branch, with its own `repo/` link and key.
