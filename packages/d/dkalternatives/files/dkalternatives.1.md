% DKALTERNATIVES(1) Version 0.2.0 | FenrirOS Manual
% Dakota Keeler and contributors
% 2026-12-13

NAME
dkalternatives - choose which package's program a name in /usr/bin points to

SYNOPSIS
dkalternatives [--root DIR] [--quiet] [--dry-run] [--json] list [NAME]

dkalternatives [--root DIR] [--json] show NAME

dkalternatives [--root DIR] [--quiet] [--dry-run] set NAME PROVIDER

dkalternatives [--root DIR] [--quiet] [--dry-run] auto [NAME]...

dkalternatives [--root DIR] [--dry-run] priority NAME PROVIDER [N | reset]

dkalternatives [--root DIR] [--json] [--fix] check [NAME]...

dkalternatives [--root DIR] [--quiet] update [NAME]...

dkalternatives [--root DIR] [tui]

DESCRIPTION
Some programs have more than one source on FenrirOS. **go** and **gofmt** come from Go itself and also from GCC's Go front end (**gccgo**); **cc** and **c++** may one day be clang's or GCC's. Only one package can own a path such as */usr/bin/go*, so each package that offers a program says so in a small file, and **dkalternatives** makes the links and remembers your choice.

An *alternative* is a name (**go**) that groups the *providers* of one choice (**gc**, **gccgo**). Each provider has a priority and a list of links that switch together (**go** and **gofmt**, so the two never come from different Go toolchains).

    /usr/bin/go  ---->  /usr/lib/go/bin/go          provider gc      (priority 100)
                  \\-->  /usr/lib/gcc16/bin/go       provider gccgo   (priority 10)

Without a choice of yours the installed provider with the highest priority is used (**auto** mode); among equal priorities the higher **VERSION** wins, so two versions of a compiler need no hand-set priorities, and then the provider name decides. **dkalternatives set** fixes a provider (**manual** mode) until **dkalternatives auto**. A provider whose files are not installed is never used, whatever the choice: remove gccgo and **go** falls back to the best installed provider.

Package triggers call **dkalternatives update** when a provider is installed, upgraded or removed, so the links follow the packages without anyone running a command. A manual choice is kept.

Changing a choice needs root, because it changes links in /usr/bin and files in /etc: **sudo dkalternatives set go gccgo**. **list**, **show**, **check** and **priority** without a number only read. **--dry-run** shows a change without root, and **--root** works on a folder you own. Without a command, on a terminal, **tui** opens.

COMMANDS
list [NAME]
: Show each alternative (or NAME): the mode (**auto** or **manual**), the provider in use (**-** when the links match none), and every provider with its priority (**set** after a priority changed with **priority**). A provider that is not installed has a **\*** after it. With **--json**: an array of objects with **name**, **mode**, **manual**, **inUse**, **wanted** and **providers** (each with **id**, **priority**, **basePriority**, **overridden**, **version**, **installed**, **links**, **follow**, **hook**).

show NAME
: One alternative in full: every provider with its priority and version, its links and the state of each (**ok**, **missing**, **wrong:TARGET** or **notlink:TYPE**), its follow links, and its hook. With **--json** the same object as **list --json**, for one name.

set NAME PROVIDER
: Use PROVIDER for NAME from now on. Fails (exit 1) when NAME or PROVIDER is unknown, or when what PROVIDER's links point to is not installed. Writes */etc/dkalternatives/NAME* and makes the links.

auto [NAME]...
: Remove the manual choice and use the best installed provider. With no NAME, for every alternative.

priority NAME PROVIDER [N | reset]
: Change a provider's priority on this machine without editing the package's file: it is kept in */etc/dkalternatives/priority.d/NAME/PROVIDER* and wins over the file's **PRIORITY**. With no N it prints the priority in effect; **reset** removes the change. N is a whole number (it may be negative). The automatic choice is recomputed; a manual choice stays.

check [NAME]...
: Compare the links on disk with the choice and report what is wrong: a link that is missing or points elsewhere, a link path that is not a symbolic link, a provider chosen by hand that is no longer installed, links that lead nowhere because no provider is installed, and (on the running system) a link path owned by an apk package that offers no provider of that name. Exit 1 when anything is reported. **--fix** repairs what can be repaired by making the links again (not a file in the way, and not another package's ownership). With **--json**: an array of objects with **name**, **ok** and **problems**.

update [NAME]...
: Make the links for the current choice again, for every alternative if none is named, and clear links of this tool that lead nowhere because the last provider is gone. This is what the package triggers run. A manual choice is kept.

tui
: Choose from menus: first an alternative, then one of its providers or **automatic**. On a terminal the menus are full-screen lists (arrow keys and Enter, Esc to go back or finish); at the text level (a pipe, **TERM=dumb**, **DKSH_TERM_LEVEL=text**) they are numbered lists that read a number or the start of a name. It makes the same changes as **set** and **auto**; it needs root to change anything outside **--root**.

OPTIONS
--root DIR
: Work inside DIR (an image's target root or a chroot) instead of **/**. Links keep absolute targets, which lead into that root.

-q, --quiet
: Print nothing when something changes (the triggers use this). Errors are still printed.

-n, --dry-run
: **set**, **auto**, **priority** and **update**: print what would change (**would link LINK -> TARGET**, **would remove LINK**, **NAME: would use PROVIDER**) and change nothing; no choice or priority is written and no hook runs.

--json
: **list**, **show** and **check**: machine-readable output on standard output (UTF-8 JSON, indented, one document).

--fix
: **check**: repair what it reports where it can.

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

    PRIORITY is an integer (higher wins). VERSION (optional) breaks a tie: parts are split at **.** **-** **\_** **+** **~**, two numbers compare as numbers, anything else as text, and a missing part is lower (1.2 before 1.2.1); equal versions go by provider name. LINKS is a space separated list of **LINK:TARGET** pairs, absolute paths on both sides, which switch together: every provider of one name should list the same LINK paths, because a link that the provider switched away from and that the new one does not name is left as it is. The targets must exist for the provider to count as installed. Paths with spaces or colons are not supported.

    Two more optional keys:

        FOLLOW="/usr/share/man/man1/go.1.gz:/usr/lib/go/share/man/man1/go.1.gz"
        HOOK=/usr/libexec/dkalternatives/go-switched

    FOLLOW lists secondary links (man pages, completions) in the same form: made when their target exists, removed when the provider in use does not have them, and never a reason for a provider to count as installed. HOOK is an absolute path to an executable that runs after the provider has been switched to (not when nothing changed, not with **--root**, not with **--dry-run**), with **DKALT_NAME** and **DKALT_PROVIDER** in its environment; a hook that fails is reported as a warning and does not undo the switch.

/etc/dkalternatives/priority.d/NAME/PROVIDER
: A priority set with **dkalternatives priority**: one integer on one line.

/etc/dkalternatives/NAME
: Your choice: the provider's name on one line. Absent in auto mode.

/var/lib/dkalternatives/NAME
: The links this tool made for NAME, one per line (**L** and the path for a LINKS link, **F** for a FOLLOW link), so that it can remove them when the last provider goes or a follow link is no longer wanted.

EXAMPLES
See what there is to choose from:

    dkalternatives list

Use GCC's Go tool for **go** and **gofmt**, then go back:

    dkalternatives set go gccgo
    dkalternatives auto go

See what a switch would do, then do it, and look at the result:

    dkalternatives --dry-run set go gccgo
    dkalternatives set go gccgo
    dkalternatives show go

Put one provider ahead of another on this machine without touching package files, then undo it:

    dkalternatives priority go gccgo 200
    dkalternatives priority go gccgo reset

Find and repair links that drifted (a package upgrade put one back):

    dkalternatives check
    dkalternatives check --fix

Machine-readable state for a script:

    dkalternatives --json list go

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
