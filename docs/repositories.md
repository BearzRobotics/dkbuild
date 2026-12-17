# Repositories: main, extra repos, stable and unstable (design, 2026-12-05)

Decided by the user 2026-12-05. Not built yet (roadmap, "Repositories").

## Channels as built (2026-12-15, the user): unstable is the repository, stable is a snapshot of it

**For now (2026-12-16, the user): `/stable/` serves the same files as `/unstable/`.** Until the first snapshot is promoted, `contrib/caddy/Caddyfile` points `/stable/` at `repo/`, so the images'
stable line works from the first beta and a system on "stable" in fact follows the newest packages. The addresses do not change when snapshots start: put the `root` of the stable block back
to `/mnt/dkbuild/stable/current` and run `contrib/promote-stable.dksh`. The announcement: the blog post "Stable is unstable, for now" on the website.

Simpler than the two-build-trees idea below, and what is in place now (the architecture; there is no stable snapshot yet, the user: "no point in a stable yet"):

- **unstable** is `repo/` exactly as dkbuild writes it. Served at `https://repo.fenriros.dev/unstable/x86_64/Packages.adb`. The old address `https://repo.fenriros.dev/x86_64/Packages.adb` is the
  same thing, so machines set up before the channels (the laptop, the desktop) keep working with no change.
- **stable** is a **snapshot**: `contrib/promote-stable.dksh` makes `stable/<stamp>/x86_64/` holding the index (`Packages.adb`, already signed by the project key) and exactly the `.apk` files it lists (hard links,
  so almost no disk), and switches the link `stable/current` to it. Served at `https://repo.fenriros.dev/stable/x86_64/Packages.adb`. No new signature is needed and a snapshot cannot lack a dependency, because the unstable repository is
  consistent when it is taken. `--rollback` points `current` back at the previous snapshot; `--list` shows them; the last five are kept.
- **When to promote:** by hand, when a world pass finished without failures and an ISO built from that repository booted and installed (the maintainer's decision; dkbuild never does it). The script refuses while a
  build holds `work/dkbuild.lock`, and checks that every file the index lists exists before it copies anything.
- **The images** list stable as the active repository and unstable as a **commented line with a warning** (what it is, that it can break the system, how to go back) in `/etc/apk/repositories`, on the live disc and on the
  installed system. A system follows one channel; turning unstable on is removing the `#`. **Order of work: promote a first stable snapshot before building an image from these files**, or `apk update` on it has nothing to read.
- On disk: `stable/` sits beside `repo/` on the same disk (hard links cannot cross disks). Caddy serves `stable/current` and `repo/` (`contrib/caddy/Caddyfile`, and the build-server template).
- Not done: `dkpkgs` data per channel (the browser shows unstable), and the per-package promotion of the older design below, which stays available as `contrib/repo-promote.dksh`.

The rest of this page (2026-12-05) is the earlier design, with two build trees on different branches; the snapshot way above replaces its channel part for now.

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
