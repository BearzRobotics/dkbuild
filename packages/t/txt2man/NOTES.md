# txt2man

Shell and gawk scripts that turn plain text into man pages: `txt2man`, `src2man` (man pages from C comments) and
`bookman` (a book from man pages). Needed by GNU Solfege to make `solfege.1`.

`txt2man` needs gawk (it uses `gawk --re-interval`), so gawk is a run dependency. `bookman` also needs groff and
`ps2pdf` (ghostscript) for PostScript/PDF output; those are not run dependencies, as the other two scripts do not need
them (bookman prints an error naming what is missing).

## History (newest first)

- 1.7.1 r1 (2027-01-01, the user: voice/singing apps, for solfege's man page): written. Not built.
