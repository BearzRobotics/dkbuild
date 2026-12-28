# foo2zjs

foo2zjs: drivers for printers that speak ZjStream, ZjStream-LAVA, OAK,
QPDL, SLX, HIPERC, HBPL and DDST (many HP LaserJet 1000-series, Minolta,
Samsung, Oki, Xerox, Dell, Lexmark models). OpenPrinting's master at
2026-08-19. Not packaged: the firmware some USB models load at power-on
(its getweb script downloads it from the vendors).

## History (newest first)

- 20200505_git20260819 r9 (2026-12-28): links made by the Makefile with $(PREFIX) in their target
  (/usr/bin/foo2zjs-icc2ps -> /destdir/usr/bin/psicc, /usr/lib/cups/filter/command2foo2lava-pjl ->
  /destdir/usr/bin/command2foo2lava-pjl) point at /usr: PREFIX is the package directory here, so they led nowhere
  (dktest on the test machine). psicc comes from lcms2, now a run-time dependency. Not built.
