#!/usr/bin/env python3
"""Test helper for the inputrc report (run as root on the test machine).

  kbd.py chvt N                 switch to virtual terminal N
  kbd.py onvt N CMD...          run CMD on /dev/ttyN as its controlling terminal (like openvt), in the background
  kbd.py keys SPEC...           press keys on a virtual keyboard (uinput): words like home, ctrl+left, alt+b, text:abc,
                                sleep:0.5; each key is pressed and released with a short gap
"""
import fcntl, os, struct, sys, time

EV_SYN, EV_KEY = 0, 1
UI_SET_EVBIT, UI_SET_KEYBIT = 0x40045564, 0x40045565
UI_DEV_SETUP, UI_DEV_CREATE, UI_DEV_DESTROY = 0x405C5503, 0x5501, 0x5502
VT_ACTIVATE, VT_WAITACTIVE = 0x5606, 0x5607

NAMED = {"esc": 1, "backspace": 14, "tab": 15, "enter": 28, "ctrl": 29, "shift": 42, "alt": 56, "space": 57,
         "f1": 59, "f2": 60, "f3": 61, "f4": 62, "f5": 63, "f6": 64, "f7": 65, "f8": 66, "f9": 67, "f10": 68,
         "f11": 87, "f12": 88, "home": 102, "up": 103, "pageup": 104, "left": 105,
         "right": 106, "end": 107, "down": 108, "pagedown": 109, "insert": 110, "delete": 111, "kp5": 76}
ROWS = {"1234567890-=": 2, "qwertyuiop[]": 16, "asdfghjkl;'`": 30, "\\zxcvbnm,./": 43}
SHIFTED = {'!': '1', '@': '2', '#': '3', '$': '4', '%': '5', '^': '6', '&': '7', '*': '8', '(': '9', ')': '0',
           '_': '-', '+': '=', '{': '[', '}': ']', ':': ';', '"': "'", '~': '`', '|': '\\', '<': ',', '>': '.', '?': '/'}
CHARS = {}
for row, first in ROWS.items():
    for i, c in enumerate(row):
        CHARS[c] = first + i
CHARS[" "] = 57


def char_key(c):
    if c in CHARS:
        return [], CHARS[c]
    if c.isalpha() and c.lower() in CHARS:
        return ["shift"], CHARS[c.lower()]
    if c in SHIFTED:
        return ["shift"], CHARS[SHIFTED[c]]
    if c == "\n":
        return [], NAMED["enter"]
    raise SystemExit(f"kbd.py: no key for {c!r}")


class Keyboard:
    def __init__(self):
        self.fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
        fcntl.ioctl(self.fd, UI_SET_EVBIT, EV_KEY)
        for code in range(1, 256):
            fcntl.ioctl(self.fd, UI_SET_KEYBIT, code)
        setup = struct.pack("HHHH80sI", 0x03, 0x1234, 0x5678, 1, b"dktest-inputrc keyboard", 0)
        fcntl.ioctl(self.fd, UI_DEV_SETUP, setup)
        fcntl.ioctl(self.fd, UI_DEV_CREATE)
        time.sleep(2)  # let the console, dkconsole or the compositor pick the new device up

    def emit(self, typ, code, value):
        now = time.time()
        os.write(self.fd, struct.pack("llHHi", int(now), int((now % 1) * 1e6), typ, code, value))

    def tap(self, mods, code):
        for m in mods:
            self.emit(EV_KEY, NAMED[m], 1)
            self.emit(EV_SYN, 0, 0)
        self.emit(EV_KEY, code, 1)
        self.emit(EV_SYN, 0, 0)
        time.sleep(0.03)
        self.emit(EV_KEY, code, 0)
        self.emit(EV_SYN, 0, 0)
        for m in reversed(mods):
            self.emit(EV_KEY, NAMED[m], 0)
            self.emit(EV_SYN, 0, 0)
        time.sleep(0.08)

    def close(self):
        time.sleep(0.3)
        fcntl.ioctl(self.fd, UI_DEV_DESTROY)
        os.close(self.fd)


def keys(specs):
    kb = Keyboard()
    try:
        for spec in specs:
            if spec.startswith("sleep:"):
                time.sleep(float(spec[6:]))
            elif spec.startswith("text:"):
                for c in spec[5:]:
                    kb.tap(*char_key(c))
            else:
                *mods, key = spec.split("+")
                kb.tap(mods, NAMED[key] if key in NAMED else char_key(key)[1])
    finally:
        kb.close()


def chvt(n):
    fd = os.open("/dev/tty0", os.O_RDWR)
    fcntl.ioctl(fd, VT_ACTIVATE, n)
    fcntl.ioctl(fd, VT_WAITACTIVE, n)
    os.close(fd)


def onvt(n, argv):
    if os.fork():
        return
    os.setsid()
    fd = os.open(f"/dev/tty{n}", os.O_RDWR)
    fcntl.ioctl(fd, 0x540E, 1)  # TIOCSCTTY
    for i in (0, 1, 2):
        os.dup2(fd, i)
    os.environ["TERM"] = "linux"
    os.execvp(argv[0], argv)


if __name__ == "__main__":
    cmd, args = sys.argv[1], sys.argv[2:]
    if cmd == "chvt":
        chvt(int(args[0]))
    elif cmd == "onvt":
        onvt(int(args[0]), args[1:])
    elif cmd == "keys":
        keys(args)
    else:
        raise SystemExit(__doc__)
