# perl-file-sharedir

File-ShareDir 1.118 from CPAN: finds the shared files a Perl distribution installed (the run-time half of
File::ShareDir::Install). Needs Class::Inspector (perl-class-inspector). Its tests are not run (!check), as for the
other small CPAN recipes.

## History (newest first)

- 1.118 r1 (2026-12-30): new. XML::Parser 2.61's Expat.pm has `use File::ShareDir ();` (2.47 did not), so without it
  `require XML::Parser` fails, and intltool's configure stopped at "XML::Parser perl module is required for
  intltool" in the world. perl-xml-parser takes it as a rundep. The sha256 is the one metacpan publishes for the
  release. Not built.
