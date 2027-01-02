# python-pa-ringbuffer

pa_ringbuffer: pure Python. It gives the cffi declarations of PortAudio's `pa_ringbuffer.h` (`cdef()`) and a
`RingBuffer` class over a compiled copy (`init(ffi, lib)`); the C code itself is compiled into the module that uses
it (python-rtmixer). Needed by python-rtmixer at build time (for the declarations) and at run time.

## History (newest first)

- 0.1.4 r1 (2027-01-01, the user: voice/singing apps; for friture's rtmixer): written. Not built.
