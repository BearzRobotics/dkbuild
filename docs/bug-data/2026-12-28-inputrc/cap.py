#!/usr/bin/env python3
"""cap.py OUT SECONDS: put this terminal in raw mode and write every chunk of input it gets, with the time, to OUT."""
import os, select, sys, termios, time, tty

out, secs = sys.argv[1], float(sys.argv[2])
fd = sys.stdin.fileno()
old = termios.tcgetattr(fd)
tty.setraw(fd)
start = time.time()
chunks = []
try:
    with open(out + ".ready", "w") as f:
        f.write(os.environ.get("TERM", "") + "\n")
    while time.time() - start < secs:
        r, _, _ = select.select([fd], [], [], 0.2)
        if r:
            chunks.append((time.time() - start, os.read(fd, 64)))
finally:
    termios.tcsetattr(fd, termios.TCSADRAIN, old)
    with open(out, "w") as f:
        f.write("TERM=" + os.environ.get("TERM", "") + "\n")
        for t, b in chunks:
            f.write(f"{t:7.3f} {b!r}\n")
