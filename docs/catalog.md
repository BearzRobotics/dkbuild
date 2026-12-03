# dkde-catalog.json

The repository publishes `dkde-catalog.json` next to `Packages.adb` (and `dkde-catalog.json.sig`): the list of applications the packages offer, so dkde's Software app can show what the repository has
without unpacking a package. Asked for by the dkde session (2026-12-02), made in `src/catalog.zig`.

## The file

A JSON list, one entry per line, sorted by package then name. One entry for each desktop entry (`usr/share/applications/*.desktop`) of each package that ships one:

```json
[
  {"package":"dkde","name":"Calculator","summary":"Perform calculations","categories":["Utility","Calculator"],"icon":"accessories-calculator"},
  {"package":"htop","name":"Htop","summary":"Show System Processes","categories":["System","Monitor","ConsoleOnly"],"icon":"htop"}
]
```

- `package`: the apk package that ships the file (a subpackage's own name when the entry is in a subpackage).
- `name`, `summary`, `categories`, `icon`: the desktop entry's `Name`, `Comment`, `Categories` (a list; `\;` does not split) and `Icon`. The plain keys only, never `Name[de]`. `summary` is the entry's `Comment`, else the package's own description.
  `icon` is the theme name or path as the file gives it (usually a theme name), not an image.
- Left out: entries with `NoDisplay=true` or `Hidden=true`, a `Type` other than `Application`, no `Name`, and packages with no desktop entry. An entry a program must not show (a terminal-only one has the category `ConsoleOnly`
  or `Terminal=true` in the file, not read here) is the reader's choice: `htop` is in the list.
- The same repository gives the same bytes. A package rebuilt replaces its entries; a package whose apk is gone from the repository drops out.

## The signature

`dkde-catalog.json.sig` is the base64 (one line) of an RSA SHA-256 signature of the exact bytes of `dkde-catalog.json`, made with the repository's signing key: the key apk checks `Packages.adb` with, so the public key is
already on every system (`/etc/apk/keys/dkbuild-signing.rsa.pub`). To check by hand:

```
base64 -d dkde-catalog.json.sig > sig.bin
openssl dgst -sha256 -verify /etc/apk/keys/dkbuild-signing.rsa.pub -signature sig.bin dkde-catalog.json     # prints "Verified OK"
```

The signature is written before the catalog is renamed into place, so a reader that sees a new catalog finds a signature that matches it. A reader should check the signature before trusting the list.

## How it is made

- **A build** (`dkbuild pkg`, `world`): when a package is published its file tree is read, a record `repo/<arch>/.catalog/<package>.json` is written (even an empty list: "looked, found none"), and the catalog is rewritten from
  every record whose package still has an apk in `repo/<arch>/`. A failure is a warning: the repository itself is complete without it.
- **Backfill** (`dkbuild catalog --rebuild [--key FILE]`): for packages built before this existed (no record). In the build sandbox, `apk adbdump` lists each package's paths without unpacking it, and only a package with
  `usr/share/applications` is extracted (just that directory is kept). Then the catalog is written. About 90 seconds for four packages on this machine, most of it the sandbox starting; the repository of 3,600 packages is
  a few hundred extractions. Records already there are not redone. `dkbuild catalog` without `--rebuild` only rewrites and re-signs the catalog from the records.
- No tree lock: it reads the repository and writes records and the catalog by renaming, as a build does; run it while nothing else writes the same repository if you can.

## Checked (2026-12-02)

- 9 unit tests (`src/catalog.zig`): the desktop entry parser (escapes, lists, NoDisplay, Hidden, Type, localised keys, the summary fallback), the JSON (valid, escaped), the file name to package name, scanning a package tree, the
  merge (sorted, a removed package dropped, a rebuilt one replaced, the same bytes twice), and which packages have no record.
- A real run on a copy of four packages of the repository (htop, zlib-ng-compat, vim, dkde): 18 entries, the right package for each, the signature verified with the repository's public key, and verification failed after one byte
  was added.
- Not checked: the whole repository (the backfill has not been run on it); dkde's Software app reading it.
