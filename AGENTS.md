# Notes for AI agents (and for people reading over their shoulder)

FenrirOS is built by one maintainer with AI help (see CONTRIBUTING.md and https://fenriros.dev/contribute/). These rules are the project's, not a particular tool's. Any agent working in this
repository follows them; the maintainer's decision always wins.

**Also read `ai/AGENTS.md`**: the general engineering standards (Zig, correctness, ownership, testing, documentation) shared by the maintainer's projects. This file adds what is specific to dkbuild and the distribution; where they differ, this file wins here. Documentation follows `ai/DOCUMENTATION.md`.

## What this repository is

`dkbuild` builds FenrirOS packages from TOML recipes (`packages/<letter>/<name>/package.toml`) in a sandbox, makes an apk repository and ISO images. Start with `docs/recipe-brief.md`
(how a recipe is written), `docs/handoff.md` (current state) and `docs/repositories.md`.

## Rules

1. **Do not start builds.** Write recipes, run `dkbuild check NAME` and `dkbuild fetch NAME`, read logs. The maintainer runs `dkbuild pkg/world`. `dkbuild enqueue` only when asked.
2. **Offline builds.** The network is used only when fetching sources. Everything a build would download (crates, npm packages, git submodules, firmware) is a `source` entry with a sha256 or is vendored.
3. **Build the library, do not disable the feature.** Package an optional dependency instead of `--disable-X`, unless there is a stated reason (licence, platform) written in the recipe.
4. **Libraries ship `-static` too.** Never `--disable-static` without a stated reason.
5. **Every change to upstream source is explained**, next to the sed in the build script or in the recipe's `NOTES.md` for a `.patch` (both fine) and followed by a `grep -q`/`test` that proves it took effect.
6. **Releases only.** No pre-releases or git snapshots unless the maintainer opts a package in. Say so in the recipe when one is.
7. **Servers ship inert**: no enabled services, no default credentials, no active sites or cron jobs. Setup is a separate, explicit step.
8. **Shell**: our own scripts are POSIX `sh` checked with `shellcheck -s dash`, or `dksh`. Upstream scripts are not rewritten.
9. **No docker** as a requirement. Native, venv, podman or Incus.
10. **Fix the cause, with the smallest change.** Do not polish symptoms. Read the log, find the root cause, change as little as possible, say why in a comment.
11. **Do not touch** `repo/`, `cache/`, `work/`, `logs/`: they are build outputs. Never push, tag or publish without being asked.
12. **Nothing private in outside requests**: no user names, e-mail addresses or hostnames in searches, URLs or payloads.

## Doing a task

- Look at a similar recipe first; copy its conventions (header comment, release bump when a recipe changes); history and background notes go in `NOTES.md` beside `package.toml` (see `docs/recipe-brief.md`).
- Check `ls packages/*/NAME` before creating a directory; other work may be in progress.
- Report what you did and what you could not check. Nothing you wrote has been built until the maintainer's build says so: do not claim it works.
- Commits end with the co-author line your tool prescribes, so the history shows what was written with AI help.
