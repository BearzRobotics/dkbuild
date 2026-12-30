# stormcrawler

Apache StormCrawler: a collection of resources for building low-latency, scalable web crawlers on Apache Storm (Java):
the core library (fetching, parsing, URL filters, metrics, the spouts and bolts) and the external modules (OpenSearch,
Solr, SQL, AWS, Tika, WARC, AI, URLFrontier, ...). Library jars only, installed in /usr/share/java/stormcrawler/ (a
crawl is a Storm topology built on these jars: Apache Storm, not in the tree, runs it). Built from the release tag
with Maven 3.9.11 (a source of this recipe, the engine's `mavendeps`): the `restore` step builds the whole project
once with the network, into the shared Maven store, and the build repeats the same command offline against that store.
Java 25 (the project's maven.compiler.release); the tests are skipped (-DskipTests). Not built yet when written
(wip/queue): the first use of the engine's mavendeps; expect first-build fixes.

## History (newest first)

- 4.0.0 r1 (2026-12-30): the source's name said stormcrawler-3.7.0.tar.gz after the bump (only the cached file's
  name; the archive unpacks under its own folder): it says 4.0.0. Not built.
- 2026-12-25: 3.7.0 -> 4.0.0 (upstream major release; the user: majors before the world).
