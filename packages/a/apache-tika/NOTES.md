# apache-tika

Apache Tika's server (tika-server-standard), which extracts text and metadata from documents (PDF, Office, HTML,
images with OCR through Tesseract when it is installed, archives ...) over HTTP, the usual companion of RAG and
search stacks. The Apache project's own release distribution (tika-server-standard-VERSION.zip: the server jar and its
lib/ and plugins/ directories, pinned by sha256), not a source build: Tika builds with Maven and about 400
dependencies, which this tree has no store for (gradledeps keeps a Maven-layout store; a Maven resolve step like it
is not written). Needs a Java runtime (openjdk21).

Inert: a dinit service (files/tika) that is not enabled, listening on 127.0.0.1:9998, a system user (sysusers), no
configuration files.

## History (newest first)

- 4.3.0 r1 (2026-12-30): the 4.3.0 bump changed the url but not the source's `name` (still
  tika-server-standard-4.2.0.zip), so install's unzip found no 4.3.0 zip; the name follows. files/tika-server named
  the 4.2.0 jar too: it now says `@VERSION@`, which install fills in with `$version`, and install checks that the
  jar the script runs is in the package, so a later bump cannot miss it. Not built.
- 4.3.0 r1 (2026-12-25): 4.2.0 -> 4.3.0 (upstream minor release; the pre-rebuild update batch).
- 2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which
  is for the administrator: overrides and the boot.d links that enable a service).
