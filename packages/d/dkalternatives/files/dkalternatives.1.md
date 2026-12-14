% DKALTERNATIVES(1) Version 0.1.0 | FenrirOS Manual
% Dakota Keeler and contributors
% 2026-12-13

NAME
dkalternatives - choose which package's program a name in /usr/bin points to

SYNOPSIS
dkalternatives [--root DIR] [--quiet] list [NAME]

dkalternatives [--root DIR] [--quiet] set NAME PROVIDER

dkalternatives [--root DIR] [--quiet] auto [NAME]...

dkalternatives [--root DIR] [--quiet] update [NAME]...

dkalternatives [--root DIR] tui

DESCRIPTION
Some programs have more than one source on FenrirOS. **go** and **gofmt** come from Go itself and also from GCC's Go front end (**gccgo**); **cc** and **c++** may one day be clang's or GCC's. Only one package can own a path such as */usr/bin/go*, so each package that offers a program says so in a small file, and **dkalternatives** makes the links and remembers your choice.

An *alternative* is a name (**go**) that groups the *providers* of one choice (**gc**, **gccgo**). Each provider has a priority and a list of links that switch together (**go** and **gofmt**, so the two never come from different Go toolchains).

    /usr/bin/go  ---->  /usr/lib/go/bin/go          provider gc      (priority 100)
                  \\-->  /usr/lib/gcc16/bin/go       provider gccgo   (priority 10)

Without a choice of yours the installed provider with the highest priority is used (**auto** mode). **dkalternatives set** fixes a provider (**manual** mode) until **dkalternatives auto**. A provider whose files are not installed is never used, whatever the choice: remove gccgo and **go** falls back to the best installed provider.

Package triggers call **dkalternatives update** when a provider is installed, upgraded or removed, so the links follow the packages without anyone running a command. A manual choice is kept.

COMMANDS
list [NAME]
: Show each alternative (or NAME): the mode (**auto** or **manual**), the provider in use (**-** when the links match none), and every provider with its priority. A provider that is not installed has a **\*** after it.

set NAME PROVIDER
: Use PROVIDER for NAME from now on. Fails (exit 1) when NAME or PROVIDER is unknown, or when what PROVIDER's links point to is not installed. Writes */etc/dkalternatives/NAME* and makes the links.

auto [NAME]...
: Remove the manual choice and use the best installed provider. With no NAME, for every alternative.

update [NAME]...
: Make the links for the current choice again, for every alternative if none is named, and clear links of this tool that lead nowhere because the last provider is gone. This is what the package triggers run. A manual choice is kept.

tui
: Choose from menus: first an alternative, then one of its providers or **automatic**. On a terminal the menus are full-screen lists (arrow keys and Enter, Esc to go back or finish); at the text level (a pipe, **TERM=dumb**, **DKSH_TERM_LEVEL=text**) they are numbered lists that read a number or the start of a name. It makes the same changes as **set** and **auto**; it needs root to change anything outside **--root**.

OPTIONS
--root DIR
: Work inside DIR (an image's target root or a chroot) instead of **/**. Links keep absolute targets, which lead into that root.

-q, --quiet
: Print nothing when something changes (the triggers use this). Errors are still printed.

-h, --help
: Print the usage and exit 0.

EXIT STATUS
0
: Done (also when nothing needed to change).

1
: An alternative or provider is unknown, a provider is not installed, or a link could not be made. A path that is not a symbolic link is never replaced: it is reported and the other links are still made.

2
: Wrong command line.

FILES
/usr/lib/dkalternatives/NAME/PROVIDER
: Shipped by the provider's package. A shell-style assignment file:

        PRIORITY=100
        LINKS="/usr/bin/go:/usr/lib/go/bin/go /usr/bin/gofmt:/usr/lib/go/bin/gofmt"

    PRIORITY is an integer (higher wins, equal priorities go by provider name). LINKS is a space separated list of **LINK:TARGET** pairs; the targets are absolute paths and must exist for the provider to count as installed. Paths with spaces or colons are not supported.

/etc/dkalternatives/NAME
: Your choice: the provider's name on one line. Absent in auto mode.

/var/lib/dkalternatives/NAME
: The links this tool made for NAME, one per line, so that it can remove them when the last provider goes.

EXAMPLES
See what there is to choose from:

    dkalternatives list

Use GCC's Go tool for **go** and **gofmt**, then go back:

    dkalternatives set go gccgo
    dkalternatives auto go

Apply the links inside an image being built:

    dkalternatives --root /target update

DIAGNOSTICS
**dkalternatives: /usr/bin/gofmt is a file, not a link: left alone**
: Something other than a symbolic link is at the link path (a hand-installed program). Move it away and run **dkalternatives update**.

**dkalternatives: 'gccgo' is not installed**
: Install the package that provides it (for gccgo: **gcc-go** and **gcc-links**).

NOTES
The default provider's package also ships its own links, so it works where no script runs (a build root, a rescue system); **dkalternatives** replaces them when you choose another provider, and the provider's post-upgrade script applies your choice again after an upgrade puts the link back. A package must not ship the same link as a second provider.

SEE ALSO
**dksh**(1), **ln**(1)

AUTHOR
Dakota Keeler and contributors.
