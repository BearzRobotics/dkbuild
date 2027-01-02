# python-pyro5

Pyro5 (Python Remote Objects): a Python process exposes objects through a daemon, others call their methods
through proxies, found directly by URI or through a name server. Commands: `pyro5-ns` (name server), `pyro5-nsc`
(name server client), `pyro5-echoserver`, `pyro5-check-config`, `pyro5-httpgateway`. MusE's Python bridge
(`muse5 -y`, share/pybridge/museplauncher.py) uses it.

- Version: 5.17, the newest release on PyPI; its sdist is used (setuptools, setup.cfg).
- Depends on serpent (its default serializer, python-serpent). msgpack, its optional serializer, is in rundeps:
  packaged, imported only when asked for.
- Licence: MIT (LICENSE).

## Network defaults

Nothing is started at install. By default (Pyro5/configure.py: `HOST = "localhost"`, `NS_HOST = "localhost"`) a
daemon and the name server bind localhost, and `start_ns`/`start_ns_loop` start no UDP broadcast responder when the
name server is on a loopback address. Checked on the build host (2027-01-02): `Pyro5.api.Daemon()` bound `::1`,
`start_ns()` bound `::1` port 9090 with no broadcast server. A user opens it to the network only by passing a host,
setting `PYRO_HOST`/`PYRO_NS_HOST`, or `pyro5-ns -n <address>`. Pyro5 has no authentication of its own (only
optional SSL with client certificates, `SSL_REQUIRECLIENTCERT`): an exposed object is callable by anyone who can
reach the socket, which on localhost means any local user.

## Tests

Upstream's suite runs in check without the 13 tests marked `network`: TestBCSetup and the name-server lookups in
test_naming.py that bind the machine's non-loopback address (`get_ip_address("", workaround127=True)`) or use UDP
broadcast, and test_socketutil's testGetIP and testBroadcast. The build sandbox has only loopback (src/sandbox.zig),
where they fail. Tried on the build host (2027-01-02, not a package build) in a network namespace with loopback
only: the whole suite gave 6 failed, 7 errors, all of them in those tests; with `-m 'not network'`: 453 passed,
1 skipped, 13 deselected.

## History (newest first)

- 5.17 r1 (2027-01-02, the user: every plugin for the audio apps): written for MusE's Python bridge. Not built.
