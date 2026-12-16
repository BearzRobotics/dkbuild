# Screenshots for the website (shot list, 2026-12-15)

Taken on a built ISO (the next one), not before. Use one wallpaper and one theme for all of them, 1280x800 or 1920x1080, no personal files, names or network names on screen.

## dkde (Print Screen saves a PNG, or `dkde-snip`)

1. **The desktop**: taskbar, start menu open, two or three windows. The first picture on the site.
2. **dkde-calc**: the calculator with a few calculations visible (the one you asked for). Show whichever modes it has side by side if they fit.
3. **dkde-files**: two tabs open, a search by name with a wildcard, the terminal panel open below.
4. **dkde-edit**: a file with syntax highlighting. **dkde-settings**: one page.
5. Optional, pick two for variety: **dkde-charmap** (the RE_iO Script / Rosquin Glyphs block), **dkde-calendar** (liturgical calendar), **dkde-hex**, **dkde-clock**, **dkde-pdf**.

## dkde-term / dkterm

6. **dkde-term** with two tabs and a split pane: dkterm running `dksh` in one, `dkman -b` (the fuzzy browser) in the other, or `util-terminal` pictures (`icat`) in one.

## dkconsole (no desktop: on a virtual terminal, Print Screen / Shift+F3 saves a PNG to `~/Pictures`)

7. **The login prompt** on tty2 with the picture and status bar.
8. **A logged-in console**: `dkscripture` quote at login, then `icat` or `iview` showing a picture, and `fm` (the two-panel file manager) if there is room.

## dksh (in dkde-term; the two scripts are in this folder)

9. **A simple script that works**: `dksh docs/screenshots/words.dksh /etc/services`, or any text file. Shows the C/Zig-style syntax and interpolation.
10. **A script with a mistake**: `dksh docs/screenshots/oops.dksh`. It stops before running anything and shows the line, the underlined word, `help: there is a similar name: items` and `more: dksh --explain E0001`. (Tested: the output is exactly that, exit status 2.)
11. **A structured pipe** at the prompt, where `ls` has its description file: `ls |> where(.size > 1024) |> sortBy(.name)` (a table, not text).

## Notes

- Do the dksh pictures in the dkde terminal with the same colours as the rest.
- Before publishing, look at each picture for host names, user names, IP addresses and file names.
- Put the files in `fenriros-web/assets/img/` as PNG, named for what they show (`dkde-calc.png`, `dksh-error.png`).
