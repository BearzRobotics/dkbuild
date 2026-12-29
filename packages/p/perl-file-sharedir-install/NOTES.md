# perl-file-sharedir-install

File-ShareDir-Install 0.14 from CPAN: the Makefile.PL helper that installs a module's shared files (the ones
File::ShareDir finds at run time). A build tool, so recipes take it as a hostdep. Its tests are not run (!check), as for
the other small CPAN recipes.

## History (newest first)

- 0.14 r1 (2026-12-28): new. XML-Parser 2.61 loads it in Makefile.PL (2.47 did not), and perl-xml-parser failed in the
  world: "Can't locate File/ShareDir/Install.pm". ledgersmb and znuny bundle the same tarball. Not built.
