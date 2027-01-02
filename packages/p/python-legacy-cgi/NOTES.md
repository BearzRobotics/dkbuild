# python-legacy-cgi

legacy-cgi: the `cgi` and `cgitb` modules Python 3.13 removed from the standard library (PEP 594), kept as a
drop-in package by a volunteer. WebOb (`from cgi import parse_header`, `FieldStorage`) and Mnemosyne's web
server (`cgi.FieldStorage`) import it; WebOb's own metadata requires it on Python >= 3.13. Pure Python, hatchling.
The test suite is not run (`!check`): pytest is not among the build tools and the two modules are the old
standard library's, tested there.

## History (newest first)

- 2.6.4 r1 (2027-01-01, package request: github.com/BearzRobotics/dkbuild/issues/1): written for python-webob and mnemosyne. Not built.
