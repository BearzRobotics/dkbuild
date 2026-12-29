#!/usr/bin/env python3
"""F-key macros in a sample ~/.inputrc, checked in bash on a pty with the bytes each terminal sends (measured with
uinput key presses: TERM=linux for the text console, xterm-256color for dkconsole and dkde-term)."""
import os, pty, select, sys, tempfile, time

INPUTRC = r'''$include /etc/inputrc
# F6 to F12 send the same on every terminal
"\e[17~": "zqfsix\n"
"\e[24~": "zqftwelve\n"
$if term=linux
# the text console: F1 to F5, and Shift+F1 to F8 (sent as F13 to F20)
"\e[[A": "zqfone\n"
"\e[[E": "zqffive\n"
"\e[25~": "zqshiftfone\n"
$else
# dkconsole and dkde-term (xterm): F1 to F5, Shift and Ctrl
"\eOP": "zqfone\n"
"\e[15~": "zqffive\n"
"\e[1;2P": "zqshiftfone\n"
"\e[17;5~": "zqctrlfsix\n"
$endif
'''
KEYS = {  # name: (linux bytes, xterm bytes or None if the key sends nothing there)
    "F1": (b"\x1b[[A", b"\x1bOP"), "F5": (b"\x1b[[E", b"\x1b[15~"), "F6": (b"\x1b[17~", b"\x1b[17~"),
    "F12": (b"\x1b[24~", b"\x1b[24~"), "Shift+F1": (b"\x1b[25~", b"\x1b[1;2P"), "Ctrl+F6": (None, b"\x1b[17;5~"),
}
EXPECT = {"F1": "zqfone", "F5": "zqffive", "F6": "zqfsix", "F12": "zqftwelve", "Shift+F1": "zqshiftfone", "Ctrl+F6": "zqctrlfsix"}

def run(term):
    home = tempfile.mkdtemp(prefix="fkm-")
    open(home + "/.inputrc", "w").write(INPUTRC)
    open(home + "/.bashrc", "w").write("PS1='P> '\nHISTFILE=/dev/null\n"
        "command_not_found_handle() { printf '%s\\n' \"$1\" >> \"$HOME/log\"; return 127; }\n")
    pid, fd = pty.fork()
    if pid == 0:
        os.execve("/bin/bash", ["bash", "-i"], {"HOME": home, "TERM": term, "PATH": "/usr/bin:/bin", "LANG": "C.UTF-8"})
    def drain(t):
        end = time.time() + t
        while time.time() < end:
            r, _, _ = select.select([fd], [], [], 0.05)
            if r:
                try: os.read(fd, 4096)
                except OSError: return
    drain(1.5)
    sent = []
    for name, (lin, xt) in KEYS.items():
        b = lin if term == "linux" else xt
        if b is None: continue
        os.write(fd, b); drain(0.5); sent.append(name)
    os.write(fd, b"exit\n"); drain(0.5)
    os.waitpid(pid, 0)
    got = open(home + "/log").read().split() if os.path.exists(home + "/log") else []
    for name in sent:
        print(f"{term:15} {name:9} {'ok' if EXPECT[name] in got else 'FAILED'}")
    for f in ("log", ".inputrc", ".bashrc"):
        if os.path.exists(f"{home}/{f}"): os.remove(f"{home}/{f}")
    os.rmdir(home)

for t in ("linux", "xterm-256color"):
    run(t)
