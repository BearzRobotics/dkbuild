# capnproto

Cap'n Proto: a serialization format and RPC system, and KJ, its C++ toolkit library. Installs the `capnp` compiler
and its `capnpc-c++` plugin (programs), and the libraries libcapnp, libcapnp-rpc, libcapnp-json, libcapnpc,
libcapnp-websocket, libkj, libkj-async, libkj-http, libkj-gzip, libkj-tls, libkj-test (shared in -libs, static in
-static). Needed by sonic-visualiser (Piper, its Vamp plugin server protocol: `capnp compile` at build time, libcapnp
at run time).

Built with autotools, not CMake as Chimera does: the CMake build makes either shared or static libraries
(BUILD_SHARED_LIBS), libtool makes both. Fibers need getcontext/makecontext, which musl lacks; configure finds them in
libucontext (-lucontext). Chimera's llvm23-transitive.patch (two missing includes) is done with seds.

The test suite (`make check`) uses sockets on the loopback interface, which the sandbox has.

## History (newest first)

- 1.6.1 r1 (2027-01-01, the user: voice/singing apps; for sonic-visualiser): written. Not built.
