# zookeeper

Apache ZooKeeper: the coordination service (configuration, naming, leader election, locks) distributed systems are
built on (Java). Built from the release tag with Maven 3.9.11 (a source of this recipe, the engine's mavendeps: the
restore step builds once with the network into the shared Maven store, the build repeats the command offline). The
server and the command-line tools (zkServer.sh, zkCli.sh) from the binary assembly. Needed by Marginalia Search
(wip/queue/search-stack/NOTES.md) and a common dependency of Hadoop/Kafka/Solr clusters. Installed inert
(docs/requests.md): dinit service shipped, not enabled; a standalone configuration on 127.0.0.1:2181 (no
authentication: ZooKeeper's default; the admin web server is off); the _zookeeper user and empty data/log directories.
Not built yet when written (wip/queue): expect first-build fixes.

## History (newest first)

- 3.10.0 r1 (2026-12-30): the source's name said zookeeper-3.9.7.tar.gz after the bump (only the cached file's
  name; the archive unpacks under its own folder): it says 3.10.0. Not built.
- 2026-12-25: 3.9.7 -> 3.10.0 (upstream minor release; the pre-rebuild update batch).
- 2026-12-20 (the user): the dinit service files are installed in /usr/lib/dinit.d (they were in /etc/dinit.d, which
  is for the administrator: overrides and the boot.d links that enable a service).
