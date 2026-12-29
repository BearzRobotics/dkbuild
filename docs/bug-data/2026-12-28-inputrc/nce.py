#!/usr/bin/env python3
"""What ncurses-examples' key programs show for F5, Shift+F1 and Alt+P (xterm bytes) on a pty."""
import os, pty, re, select, sys, time
P = "/usr/lib/ncurses-examples/"
def run(argv, keys, term="xterm-256color"):
    pid, fd = pty.fork()
    if pid == 0:
        os.execve(argv[0], argv, {"TERM": term, "PATH": "/usr/bin:/bin", "LANG": "C.UTF-8", "LINES": "40", "COLUMNS": "120"})
    out = b""
    def drain(t):
        nonlocal out
        end = time.time() + t
        while time.time() < end:
            r, _, _ = select.select([fd], [], [], 0.05)
            if r:
                try: out += os.read(fd, 65536)
                except OSError: return
    drain(1)
    for k in keys:
        os.write(fd, k); drain(0.6)
    try: os.kill(pid, 9)
    except ProcessLookupError: pass
    os.waitpid(pid, 0)
    return re.sub(rb"\x1b\[[0-9;?]*[A-Za-z]|\x1b[()][0-9A-B]|\x1b[=>]|\r", b" ", out).decode("utf-8", "replace")

t = run([P + "ncurses"], [b"a", b"\x1b[15~", b"\x1b[1;2P", b"\x1bp"])
print("== ncurses a:", " | ".join(sorted(set(re.findall(r"(KEY_[A-Z0-9_()]+|M-p|\^\[p|ESC[^ ]*|\\E\S*)", t)))))
t = run([P + "demo_altkeys"], [b"\x1bp", b"\x1b[15~"])
print("== demo_altkeys:", " ".join(t.split())[-300:])
t = run([P + "list_keys"], [], )
print("== list_keys:", " ".join(t.split())[:400])
