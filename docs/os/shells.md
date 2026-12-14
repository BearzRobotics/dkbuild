# Shells

FenrirOS has four shells. They do different jobs, and you can use more than one: the one you type at is not the one that runs the system's scripts.

| Shell | Path | What it is for |
|---|---|---|
| dksh | `/usr/bin/dksh` | the default login shell of new users |
| bash | `/bin/bash` | root's shell, and there for anyone who prefers it |
| dash | `/bin/sh` | runs the system's scripts (`#!/bin/sh`) |
| util-unix sh | `/opt/util-unix/bin/sh` | optional: a strict POSIX shell written in Zig |

dash and dksh are statically linked, and so is util-unix's sh (Zig builds static unless it links dynamic libraries), so they can be used for recovery when the
system's libraries are damaged (recovery.md). **bash is dynamically linked**: it loads builtins at run time (`enable -f`), and a static musl program cannot load a
library. The same is true of zsh and ksh93 (below). If the C library is the problem, use dash.

## Which one to use

| You want | Use |
|---|---|
| a comfortable prompt, and a scripting language for your own scripts | dksh |
| to paste commands from the internet, or run scripts written for bash | bash |
| a script that runs on every system and in boot scripts, package scripts and cron | `#!/bin/sh` (dash) |
| to check that a script is strictly POSIX, with good error messages | util-unix sh (`sh --check`) |
| a repair shell that starts when nothing else does | any of the four, as `init=` (recovery.md has a table) |

|  | dksh | bash | dash | util-unix sh |
|---|---|---|---|---|
| Language | its own (not POSIX) | bash (POSIX and more) | POSIX | POSIX.1-2024 |
| Completion, history, line editing | yes, with colouring as you type | yes (readline) | no | yes (emacs and vi modes, `fc`) |
| Job control | yes | yes | yes | yes |
| Startup files | `/etc/dksh`, `~/.config/dksh` | `/etc/profile`, `~/.bash_profile`, `~/.bashrc` | `/etc/profile`, `~/.profile`, `$ENV` | `/etc/profile`, `~/.profile`, `$ENV` |
| Reads `/etc/profile`, `/etc/profile.d` | `/etc/profile.d` only (through `profile.dksh`) | yes | yes | yes |
| Packaged | default | default | default (`/bin/sh`) | `apk add util-unix` |

## Trying a shell, and changing your login shell

You never need to change your login shell to try one: type its name (`dksh`, `bash`, `/opt/util-unix/bin/sh`) and `exit` to come back. To switch for good:

```sh
chsh -s /bin/bash                  # for yourself; takes effect at the next login
sudo chsh -s /usr/bin/dksh alice   # for someone else
cat /etc/shells                    # the shells chsh accepts
```

`chsh` accepts only a shell listed in `/etc/shells`. A shell you add yourself needs a line there first. The way back is always `chsh -s /bin/bash`; keep a
second root session open when you change a login shell on a machine you cannot reach (ssh), and try it on a throwaway user first:

```sh
sudo useradd -m -s /usr/bin/dksh test
sudo su - test                     # an interactive login
sudo su - test -c 'echo $PATH'     # a non-interactive login
```

## Which file runs when

A **login** shell is the one you get at a console login, `su -`, `sudo -i` and `ssh host`. An **interactive** shell is one you type commands into.
`ssh host command`, `scp`, `rsync` and `su user -c command` start your login shell as `$SHELL -c command`: dksh reads no startup files then, and bash reads only what
its own rules say (not `/etc/profile`).

| Shell | Login | Interactive, not login |
|---|---|---|
| dash and util-unix sh | `/etc/profile`, then `~/.profile` | the file named by `$ENV`: `~/.shrc` if it exists, else `/etc/shrc` |
| bash | `/etc/profile`, then `~/.bash_profile` (which reads `~/.profile` and `~/.bashrc`) | `/usr/share/bash/bashrc`, then `~/.bashrc` (which reads `~/.shrc`) |
| dksh | `/etc/dksh/profile.dksh`, then `~/.config/dksh/profile.dksh` | `/etc/dksh/dkshrc.dksh` and `/etc/dksh/dkshrc.d/*.dksh`, then `~/.config/dksh/dkshrc.dksh` |

What the system puts in them:

- **`/etc/profile`** sets `PATH`, `umask 022`, `LANG` (`C.UTF-8` unless set), `PAGER=less`, `LESS=-R` and `EDITOR`/`VISUAL` (`msedit` unless set), points `ENV` at your `~/.shrc`
  (or `/etc/shrc`), and then reads every `*.sh` in `/usr/lib/profile.d` (the packages') and `/etc/profile.d` (yours).
- **`/etc/shrc`** has the interactive settings that dash and bash share: the colour aliases (`ls`, `grep`, `diff`, `ip`) and the prompt. dash has no prompt escapes, so the
  file builds the same prompt without them.
- **New users** get `.profile`, `.shrc`, `.bashrc` and `.bash_profile` from `/etc/skel`, and root has the same files. The skeleton `.bashrc` reads `~/.shrc` and sets the history to
  10000 lines in memory and 20000 in the file, without duplicates.
- **bash completion** is a hook: every `*.sh` in `/etc/bash/bashrc.d` and `/usr/share/bash/bashrc.d` is read by interactive bash. A package that has completions drops its file there.

Settings that a package puts in `/etc/profile.d` or `/usr/lib/profile.d` as `.sh` reach every shell; dksh reads them through `profile.dksh` (see below), with limits.

## dksh

dksh is a shell and a scripting language in one. **It is not a POSIX shell**: simple commands work as everywhere, but `if ...; then ... fi`,
`export NAME=value` and similar do not. Run instructions written for other shells in `sh` or `bash`, or save them as a script that starts with
`#!/bin/sh` or `#!/bin/bash`.

At the prompt you get completion, history, colouring as you type, error messages with hints, job control, and data that stays structured through a
pipeline. Scripts end in `.dksh`; `dksh -n file` checks one without running it and `dksh fmt file` formats it. It is one static binary with no libc, so it
starts even when `/usr/lib` is damaged. It is a young shell (0.x) with little use outside FenrirOS: if something misbehaves, `exit` to bash is always there, and root's shell is bash.

| File | Read by |
|---|---|
| `/etc/dksh/profile.dksh` | login shells: `PATH`, language, editor, pager, then the snippets in `/usr/lib/profile.d` and `/etc/profile.d` |
| `/etc/dksh/dkshrc.dksh` and `/etc/dksh/dkshrc.d/*.dksh` | interactive shells, every user |
| `~/.config/dksh/profile.dksh` and `~/.config/dksh/dkshrc.dksh` | your login and your interactive shells |

New users get commented-out starter versions of the two user files from `/etc/skel/.config/dksh/`; the system's settings apply until you uncomment one. Drop your own
`*.dksh` files into `/etc/dksh/dkshrc.d/` to extend the system ones.

dksh does not read `/etc/profile` (it is `sh` syntax); `/etc/dksh/profile.dksh` is FenrirOS's copy of it and sets the same things. Keep the two in step if you change one for the system.
The snippets that packages put in `/usr/lib/profile.d` (theirs) and `/etc/profile.d` (yours) reach dksh logins in two ways, in this order:

1. `NAME.dksh` files are sourced, in the order of their names, the packages' first. A snippet sets `env.NAME` and may use the whole language.
2. `NAME.sh` files (what most packages ship) run in one `sh`, and every variable they set or changed is taken over: the `PATH` folders of `rustup` or `claude-code`, `JAVA_HOME`, the `XDG_DATA_DIRS` of flatpak.
   A `NAME.sh` that has a `NAME.dksh` beside it is skipped. A snippet that fails or prints is ignored.

What the second way cannot carry: an unset variable, a function, an alias, or a value that spans several lines. Use a `.dksh` snippet for those. Desktop sessions read the same file.
Put your own settings in `/etc/profile.d/NAME.dksh` for every user, or in `~/.config/dksh/profile.dksh` for yourself: `PATH`, `umask`, `ulimit`, `EDITOR`.

### The one real catch: tools that send `sh` syntax to your login shell

`ssh host 'command'` hands the string to your login shell. In dksh plain commands, `&&`, `;`, `|`, `$(...)`, `2>&1`, `~`, `$HOME`, `NAME=value command` and the `[ ... ]` program all
work. These do not, because they are `sh`-only syntax:

| Written by a tool or by habit | In dksh |
|---|---|
| `export VAR=value` | `env.VAR = "value"` |
| `echo msg >&2` | `printErr("msg")`; for a program, `sh -c 'cmd >&2'` |
| `$((1 + 2))` | `${1 + 2}` |
| `${var:-default}` | `${env.var orelse "default"}` |
| `[[ ... ]]` | `[ ... ]`, `test`, or an expression such as `isFile("x")` |
| `if ...; then ...; fi`, `for ...; do ...; done` | dksh's `if` and `for` |

Most tools are fine: Ansible, make, git hooks and cron all use `/bin/sh` explicitly. If one breaks, make it call `sh -c '...'` itself, or run `ssh host sh -c '...'`
(or `bash -c`). A script with a `#!/usr/bin/bash` line always runs under bash, whatever your login shell is. `help coming` in dksh starts pages for people coming from bash,
zsh, fish and nushell, and a bash habit typed at the prompt usually gets a `help:` line with the dksh way.

Learn it with `man dksh`, `man dksh-language`, `man dksh-scripting`, and the guides in `/usr/share/doc/dksh/` (`shell.md`, `language.md`,
`advanced-scripting.md`).

## bash

GNU bash 5.3, with readline, history and completion for most commands. Settings: `/etc/profile`, `/etc/shrc`, `/usr/share/bash/bashrc`, `~/.bash_profile`, `~/.bashrc`. It is root's shell
because instructions for repairs are almost always written for it. A script that uses arrays, `[[ ]]`, `${var//x/y}`, `<(...)` or `local` in functions needs `#!/bin/bash`, not `#!/bin/sh`.
See `man bash`.

## dash

Small, fast and POSIX. `/bin/sh` is dash, so boot scripts, package scripts and `#!/bin/sh` scripts run under it. It has no completion and little comfort at the prompt: use it
for scripts, and as the smallest shell for `init=/bin/sh`. **Do not point `/bin/sh` at dksh**: system scripts would break. See `man dash`.

## util-unix sh

Part of the optional util-unix tools (tools.md):

```sh
apk add util-unix
/opt/util-unix/bin/sh        # an interactive shell
```

A strict POSIX.1-2024 shell, written in Zig, as a library and as a program. Interactively it has emacs and vi editing, history (`HISTSIZE`, `HISTFILE`, `fc`), tab completion
and job control. What it adds to a plain `sh` is for people who write scripts:

```sh
S=/opt/util-unix/bin/sh              # (plain `sh` is dash unless util-unix-default puts /opt/util-unix/bin first on your PATH)
$S --check script.sh                 # parse and run the static checks, run nothing: exit 0 clean, 1 findings, 2 syntax error
$S --explain SH1007                  # the long explanation of a diagnostic, with a bad and a good example
$S --posix script.sh                 # no extensions
$S --diagnostics=json script.sh      # or posix (dash's wording), rich, gcc
```

Its manual pages are in `/opt/util-unix/share/man` (Markdown, for dkman), not in `/usr`. `dksysconf utils use zig --shell` makes it `/bin/sh` for the whole system. That is
experimental; tools.md says how to switch back.

## Scripts: which line to start with

| First line | Runs under | Use it for |
|---|---|---|
| `#!/bin/sh` | dash | portable scripts; what the system's own scripts use |
| `#!/bin/bash` | bash | scripts that use bash's extras |
| `#!/usr/bin/dksh` | dksh | scripts in the dksh language (`.dksh`) |

The shell you type at does not matter for a script with a `#!` line: it runs under the shell it names.

## When something is wrong

- **`chsh` refuses the shell:** it is not in `/etc/shells`.
- **A variable from `/etc/profile.d` is missing in dksh:** only variables that a `NAME.sh` set or changed are taken over (not unsets, functions, aliases or multi-line values), and a `NAME.sh` beside a `NAME.dksh` is skipped. Put it in a `.dksh` snippet or in `~/.config/dksh/profile.dksh`. The import needs dksh 0.14.0-r3 or newer.
- **A tool over ssh fails with a syntax error after switching to dksh:** it sent `sh` syntax to your login shell. See "The one real catch".
- **You cannot log in at all:** at the boot menu, add `init=/bin/bash` (recovery.md), then `chsh -s /bin/bash yourname`.

## More shells in the repository

Install them with `apk add NAME`. Each adds itself to `/etc/shells` when installed and removes itself when removed, so `chsh -s /usr/bin/NAME` works at once.
None of them is `/bin/sh`, and none is meant to replace dash for the system's scripts.

| Package | Shell | Linking | What that means |
|---|---|---|---|
| `zsh` | Z shell | dynamic | loads its own modules and third-party ones with `zmodload` |
| `ksh93` | KornShell 93 (ksh93u+m) | dynamic | loads builtin libraries with `builtin -f` |
| `mksh` | MirBSD Korn shell | static | no run-time loading; starts when libraries are damaged |
| `oksh` | OpenBSD ksh, installed as `oksh` | static | the same |
| `fish` | friendly interactive shell | static | the same; not POSIX |
| `nushell` | `nu`, structured data | static | plugins are separate programs, so they still work |
| `tcsh` | C shell (`csh` is a link) | static | the same |
| `yash` | POSIX shell with extras | dynamic | not usable when libraries are damaged |
| `elvish` | expressive shell | static | not POSIX |
| `ion` | the Redox shell | static | not POSIX |
| `oils` | `osh` (bash-compatible) and `ysh` | static | `osh` and `ysh` are links to `oils-for-unix` |
| `brush` | bash-compatible shell written in Rust | dynamic | not usable when libraries are damaged |
| `powershell` | `pwsh` | dynamic (needs .NET) | not usable for recovery |

A static shell does not need a library to start. Whether a shell is static or dynamic does not change what you type, only what it can load afterwards and
whether it survives a damaged C library.
