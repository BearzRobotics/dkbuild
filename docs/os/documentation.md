# Reading the documentation

All of it is on the installed system; none of it needs a network.

## Manual pages with dkman

`man` is dkman. It reads ordinary manual pages and Markdown ones.

```sh
man ls                 # one page
dkman -b               # browse: type to search, preview on the right, Enter opens
dkman -b network       # the browser with a search already typed
man -k partition       # every page whose name or description matches
man -f passwd          # one-line descriptions, by section
man 5 fstab            # a given section (5: file formats)
```

`dkman -b` is the quickest way to find out what is there. In the browser the arrows select, PgUp and PgDn scroll the preview, Enter opens a page and Esc
leaves.

## What is installed

- [`man-pages`](https://fenriros.dev/packages/package/?name=man-pages&arch=x86_64) and [`man-pages-posix`](https://fenriros.dev/packages/package/?name=man-pages-posix&arch=x86_64): system calls, library functions and the POSIX commands.
- [`base-doc`](https://fenriros.dev/packages/package/?name=base-doc&arch=x86_64): the manuals of the base system's programs (shells, disk and network tools, apk, the boot loader) and this handbook.
- Every other package puts its manuals in a separate `-doc` package, so they take space only if you want them:

```sh
apk add git-doc
apk search -e '*-doc'        # what there is
```

## Other places

| Where | What |
|---|---|
| `/usr/share/fenriros/handbook/` | this handbook, as Markdown: `dkman -l /usr/share/fenriros/handbook/recovery.md`, or any editor |
| `/usr/share/doc/<package>/` | guides, examples, licences |
| `/usr/share/info/` | GNU info manuals |
| `command --help` | a short summary from almost every program |
