# Shells

| Shell | Path | What it is for |
|---|---|---|
| dksh | `/usr/bin/dksh` | the default login shell of new users |
| bash | `/bin/bash` | root's shell, and there for anyone who prefers it |
| dash | `/bin/sh` | runs the system's scripts (`#!/bin/sh`) |
| util-unix sh | `/opt/util-unix/bin/sh` | optional: a strict POSIX shell written in Zig |

dash, bash and dksh are statically linked, and so is util-unix's sh (Zig builds static unless it links dynamic libraries), so all of them can be used for recovery (recovery.md).

## Changing your login shell

```sh
chsh -s /bin/bash                  # for yourself; takes effect at the next login
sudo chsh -s /usr/bin/dksh alice   # for someone else
cat /etc/shells                    # the shells chsh accepts
```

## dksh

dksh is a shell and a scripting language in one. **It is not a POSIX shell**: simple commands work as everywhere, but `if ...; then ... fi`,
`export NAME=value` and similar do not. Run instructions written for other shells in `sh` or `bash`, or save them as a script that starts with
`#!/bin/sh` or `#!/bin/bash`.

At the prompt you get completion, history, colouring as you type, error messages with hints, job control, and data that stays structured through a
pipeline. Scripts end in `.dksh`; `dksh -n file` checks one without running it and `dksh fmt file` formats it.

| File | Read by |
|---|---|
| `/etc/dksh/profile.dksh` | login shells: `PATH`, language, editor, pager |
| `/etc/dksh/dkshrc.dksh` and `/etc/dksh/dkshrc.d/*.dksh` | interactive shells, every user |
| `~/.config/dksh/dkshrc.dksh` | your interactive shells |

dksh does not read `/etc/profile` or `/etc/profile.d`, so settings that packages put there reach desktop sessions but not console or ssh logins.

Learn it with `man dksh`, `man dksh-language`, `man dksh-scripting`, and the guides in `/usr/share/doc/dksh/` (`shell.md`, `language.md`,
`advanced-scripting.md`).

## bash

GNU bash, with completion for most commands. Settings: `/etc/profile`, `/etc/shrc`, `~/.bashrc`. See `man bash`.

## dash

Small, fast and POSIX. `/bin/sh` is dash, so boot scripts, package scripts and `#!/bin/sh` scripts run under it. **Do not point `/bin/sh` at dksh**: system
scripts would break. See `man dash`.

## util-unix sh

Part of the optional util-unix tools (tools.md):

```sh
apk add util-unix
util-unix sh               # or /opt/util-unix/bin/sh
```

`dksysconf utils use zig --shell` makes it `/bin/sh` for the whole system. That is experimental; tools.md says how to switch back.
