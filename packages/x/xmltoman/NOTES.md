# xmltoman

xmltoman and xmlmantohtml: Perl scripts (XML::Parser) that turn manual pages written in xmltoman's XML into roff or
HTML. avahi writes its manual pages this way; most come made in its release tarball, but avahi-discover.1 and bssh.1
are only there as XML, so avahi-ui needs xmltoman to have them. Upstream is the GitHub project the Debian and Fedora
packages follow (0.6, the current release; the old SourceForge project stopped at 0.4).

- 2026-12-31: new (for avahi-ui r3's manual pages). The build makes the two scripts' own manual pages with
  ./xmltoman, so a broken XML::Parser fails the build. Not built.
