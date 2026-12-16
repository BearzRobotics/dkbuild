# Choosing between tools with the same name: dkalternatives

Some names can be served by more than one package. Which one answers is a choice, and `dkalternatives` makes it. It is a dksh script (package `dkalternatives`, which needs `dksh`).

    dkalternatives list              # every name: mode, the provider in use, the providers (priority; * = not installed)
    dkalternatives show go           # one name: providers, priorities, the links it owns
    dkalternatives set go gccgo      # use gccgo for go and gofmt
    dkalternatives auto go           # back to the provider with the highest priority
    dkalternatives priority go gccgo 200    # change a priority; `reset` removes the change
    dkalternatives check             # are the links as chosen? --fix repairs them
    dkalternatives tui               # the same in a menu
    dkalternatives --help

Changing a choice needs root (`sudo dkalternatives set go gccgo`): it changes links in `/usr/bin` and files in `/etc`, and without root the tool says so before it asks anything. `list`, `show` and `check` only read. `--dry-run` shows a change without root. A bare `dkalternatives` on a terminal opens the menus (`tui`); with nothing to choose between it says so.

Options: `--root DIR` (work on a system tree, for example a mounted installation), `-q`, `-n` (show what would change), `--json` (for scripts). `man dkalternatives` has everything.

## What there is today

| Name | Providers | Default |
|---|---|---|
| `go` (`go`, `gofmt`) | `gc` (the Go package, priority 100), `gccgo` (GCC's Go; it appears when `gcc-links-go` is installed, priority 10) | `gc` |

The Go package keeps its files in `/usr/lib/go` because Go finds its standard library from the place its own binary is in; `/usr/bin/go` and `/usr/bin/gofmt` are links into it, and `dkalternatives` changes them.

## The plain GCC names

GCC lives in `/usr/lib/gcc16` with versioned drivers, so it never answers to `cc` or `c++` unless you ask. The `gcc-links` package puts the plain names in `/usr/bin`: `gcc`, `g++`, `gfortran`, `gdc`, `gccgo`, `gm2`, `gcobol` and `gccrs`, each a link into `/usr/lib/gcc16/bin`. The languages other than C and C++ come with their own subpackages (`gcc-links-fortran`, `-d`, `-go`, `-m2`, `-cobol`, `-rust`), installed with the matching GCC language package. `cc`, `c++` and `cpp` are not linked: FenrirOS compiles with clang by default.

## How it works

- A provider is a file `/usr/lib/dkalternatives/NAME/PROVIDER` shipped by its package, with `PRIORITY=`, optional `VERSION=` (breaks a tie), `LINKS=` (`link:target` pairs), `FOLLOW=` (links that follow the main one) and `HOOK=` (a program run after a switch).
- Your choice is `/etc/dkalternatives/NAME`; priority changes are in `/etc/dkalternatives/priority.d/NAME/PROVIDER`; what was made is recorded in `/var/lib/dkalternatives/NAME`.
- It never replaces a file that is not a link. The package that is the default provider ships its own links, so a build root has them without any script running.
- After an install, upgrade or removal of a provider, the package triggers `dkalternatives update` and your choice is applied again.

## If it goes wrong

- `dkalternatives check --fix` makes the links match the choice again; `dkalternatives auto` drops your choices.
- A link that is not a link (a real file at `/usr/bin/go`) is reported and left alone: remove it yourself and run `dkalternatives update`.
- `dksysconf utils` (see `tools.md`) is separate: it switches the whole GNU or Zig tool set, one name belongs to one tool there.
