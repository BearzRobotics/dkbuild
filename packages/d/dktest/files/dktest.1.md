% DKTEST(1) Version 1 | FenrirOS Manual
% Dakota Keeler and contributors
% 2026-12-26

NAME
dktest - test the FenrirOS packages installed on this system

SYNOPSIS
dktest [--profile NAME]... [--no-generic] [--no-tests] [--headers] [-v]... [--json FILE] [--timeout SECONDS] [PACKAGE...]

dktest --list [--profile NAME]... [PACKAGE...]

dktest --lint [FILE...]

DESCRIPTION
**dktest** checks that the packages on this system work: that their programs start, find their libraries and do their job. It only tests what is installed. It changes nothing outside a private temporary directory, uses no network, and runs nothing as root unless you run it as root.

With no arguments it tests every installed package. Name packages to test only those, or pick a **--profile**. A package you name that is not installed is listed as NOT INSTALLED.

There are two kinds of check.

**Generic checks** are made from each package's own file list, so every package gets them without anyone writing a test:

- **libraries**: each program and each library in a lib directory loads with every library it needs. musl's loader lists them; nothing of the program runs. A missing library fails, and so does a program with a symbol nothing provides. A library whose only trouble is symbols it does not link itself is a warning (shown with **-v**): a plugin gets them from the program that loads it.
- **interpreters**: each script in a bin directory names an interpreter that is there (for **#!/usr/bin/env NAME**, a NAME on PATH).
- **links**: each symbolic link the package installs leads somewhere. A link into /etc that leads nowhere is a warning: it names a configuration file that is written when the package is set up.
- **pkg-config**: each .pc file resolves with all it requires (when pkg-config is installed).
- **script targets**: the absolute paths on each shell script's exec lines are there: the program a wrapper runs, the jar it hands to java. Only paths in /usr, /opt, /bin, /sbin and /lib that the shell would not expand are checked.
- **modules**: the package's main Perl modules (in vendor_perl) and Python modules (in site-packages; for each top-level name, the modules nearest to it) load, in a private directory. A module that is not there, or a library a module opens by name that is not there, fails: the package names too few dependencies. A module that stops for another reason (no display, no device) is a warning. A package whose Python modules are in another python's directory fails: it was built for another python3 and needs a rebuild.
- **headers**, only with **--headers**: each C and C++ header in /usr/include compiles on its own, as `#include <...>` with the cflags of the package's pkg-config files (a .h as C, then as C++). This is a heavy load, one compiler run per header (hours for a full system), so it is not done unless asked, and dktest warns before it starts. Headers that do not compile are warnings, always shown; a header that says with #error that it is only to be included through another is counted, not reported.

**Package tests** are written for each package in TOML (see TEST FILES). Each test is a few lines of **sh** run in a new empty directory that is also its HOME and TMPDIR, with standard input from /dev/null, LC_ALL=C.UTF-8, NO_COLOR=1 and TERM=dumb. A test passes when its exit status and output are what the file says.

OPTIONS
**-p**, **--profile** NAME
: test the packages of a profile; may be given more than once. Profiles are base, dev, desktop and server (in /usr/share/dktest/profiles), and your own in /etc/dktest/profiles. A NAME with a / is a file.

**-l**, **--list**
: say which packages and test files would run, and run nothing.

**--no-generic**, **--no-tests**
: leave out the generic checks, or the package tests.

**-v**, **--verbose**
: also show what passed, warnings and skipped tests. **-vv** also shows the output of each test.

**--json** FILE
: also write every result to FILE as JSON.

**--timeout** SECONDS
: the longest a test may run (default 60) unless it sets its own. A test that runs longer fails; what it started is stopped.

**--recipes** DIR
: read the tests from a dkbuild tree (DIR/packages/*/*/test.toml) instead of the installed ones: for writing tests.

**--lint** [FILE...]
: check test files (by default all of them) and run nothing.

**--headers**
: also compile every installed C/C++ header on its own (see **headers** above). A heavy load: one compiler run per header, hours for a full system. Use it with packages or a profile (**dktest --headers -p dev**, **dktest --headers zlib-ng-compat-devel**).

TEST FILES
The tests of package NAME are in /usr/share/dktest/tests/NAME.toml. They come from the recipe (packages/<letter>/NAME/test.toml in dkbuild). A file of the same name in /etc/dktest/tests.d replaces the shipped one, and other files there add tests of your own.

This is /usr/share/dktest/tests/llvm.toml, the tests of the recipe llvm. Its programs are in the subpackage llvm-clang, so the file names that package, and the tests run when llvm-clang is installed.

```
package = "llvm-clang"

[[test]]
name = "clang compiles and runs C"
run = '''
cat > hello.c <<'END'
#include <stdio.h>

int main(void)
{
    printf("hello\n");
    return 0;
}
END
clang -o hello hello.c
./hello
'''
expect = "hello"
```

The test writes a small C program in its own empty directory, compiles it and runs it. It passes when the program prints exactly **hello**.

Without **package**, a file runs when the package of its own name is installed.

The keys of a test:

**name** (required)
: what the test shows, in a few words; unique in the file.

**run** (required)
: sh commands. Use **'''** for several lines.

**expect**
: the whole standard output (one trailing newline is ignored).

**contains**
: a string, or a list of strings, that the output must contain.

**matches**
: a regular expression the output must match (lines are matched with ^ and $).

**status**
: the exit status it must end with (default 0). Status 77 means "does not apply here" and skips the test, unless 77 is the status wanted.

**stdin**
: text given on standard input.

**timeout**
: seconds, instead of **--timeout**.

**needs**
: a list of packages; the test is skipped unless all are installed.

**root**
: true when the test needs root; it is skipped otherwise.

PROFILES
A profile is a TOML file with **description**, **packages** (package names) and **meta** (meta packages: what each depends on is tested too, as **apk info -R** lists it). Packages it names that are not installed are listed, not tested.

EXIT STATUS
**0** everything passed (warnings and skipped tests included), **1** something failed, **2** dktest could not run (a wrong option, a profile or file that is not there).

FILES
/usr/share/dktest/tests/*.toml, /usr/share/dktest/profiles/*.toml
: shipped tests and profiles.

/etc/dktest/tests.d/*.toml, /etc/dktest/profiles/*.toml
: your own.

SEE ALSO
apk(8), dksh(1), docs/dktest.md in the dkbuild repository
