#!/usr/bin/env python3
"""rlt.py OUT.json: run bash under a pseudo-terminal with many inputrc set-ups, typing what each terminal really sends.

Each set-up gets a fresh HOME (its files are written there), and runs once for each terminal: the Linux console (a
getty on a VT), dkconsole (dktty) and dkde-term. The key bytes are the ones measured on the test machine with real
key presses (kbd.py, cap.py). For each test line bash runs, the result is what bash received as the command line
(printed by command_not_found_handle).
"""
import json, os, pty, re, select, shutil, sys, tempfile, time

# what each terminal sends: measured with real key presses (uinput) on the test machine, 2026-12-28
TERMS = {
    "tty (Linux console, agetty)": dict(TERM="linux", home=b"\x1b[1~", end=b"\x1b[4~", ctrl_bs=b"\x7f", ctrl_del=b"\x1b[3~",
                                        f1=b"\x1b[[A", ctrl_home=b"\x1b[1~", shift_tab=b"\x1b\t"),
    "dktty (dkconsole)": dict(TERM="xterm-256color", home=b"\x1b[H", end=b"\x1b[F", ctrl_bs=b"\x08", ctrl_del=b"\x1b[3;5~",
                              f1=b"\x1bOP", ctrl_home=b"\x1b[1;5H", shift_tab=b"\x1b[Z"),
    "dkde-term": dict(TERM="xterm-256color", home=b"\x1b[H", end=b"\x1b[F", ctrl_bs=b"\x08", ctrl_del=b"\x1b[3;5~",
                      f1=b"\x1bOP", ctrl_home=b"\x1b[1;5H", shift_tab=b"\x1b[Z"),
}
COMMON = dict(delete=b"\x1b[3~", insert=b"\x1b[2~", pageup=b"\x1b[5~", pagedown=b"\x1b[6~", up=b"\x1b[A", down=b"\x1b[B",
              left=b"\x1b[D", right=b"\x1b[C", ctrl_left=b"\x1b[1;5D", ctrl_right=b"\x1b[1;5C", alt_b=b"\x1bb", alt_f=b"\x1bf",
              bs=b"\x7f", alt_bs=b"\x1b\x7f", tab=b"\t", esc=b"\x1b", ctrl_a=b"\x01", ctrl_e=b"\x05", ctrl_h=b"\x08")

# (test name, keys, what a user wants to get)
EMACS_TESTS = [
    ("Home", ["zqbc", "home", "X"], "Xzqbc"),
    ("End", ["zqab", "ctrl_a", "Q", "end", "E"], "QzqabE"),
    ("Delete", ["zqabXc", "left", "left", "delete"], "zqabc"),
    ("Ctrl+Left", ["zq one two", "ctrl_left", "X"], "zq one Xtwo"),
    ("Ctrl+Right", ["zq one two", "ctrl_a", "ctrl_right", "X"], "zqX one two"),
    ("Alt+B", ["zq one two", "alt_b", "X"], "zq one Xtwo"),
    ("Alt+Backspace", ["zq one two", "alt_bs"], "zq one"),
    ("Ctrl+Backspace", ["zq one two", "ctrl_bs"], "zq one"),
    ("Ctrl+Delete", ["zq one two", "ctrl_a", "ctrl_right", "ctrl_del"], "zq two"),
    ("(a line for the next test)", ["zqbeta two"], "zqbeta two"),
    ("Up (history)", ["up"], "zqbeta two"),
    ("Page Up", ["pageup"], "zqalpha one"),
    ("F1 (unbound)", ["zqab", "f1", "c"], "zqabc"),
    ("Ctrl+Home", ["zqbc", "ctrl_home", "X"], "Xzqbc"),
    ("UTF-8 text", ["zq\u00e9\u00fc"], "zq\u00e9\u00fc"),
    ("completion, other case", ["zq fo", "tab"], "zq Foo-file"),
]
VI_TESTS = [
    ("vi: Esc 0 i", ["zq abc", "esc", "sleep", "0", "i", "X"], "Xzq abc"),
    ("vi: Home in insert mode", ["zqbc", "home", "X"], "Xzqbc"),
    ("vi: Ctrl+Left in insert mode", ["zq one two", "ctrl_left", "X"], "zq one Xtwo"),
    ("(a line for the next test)", ["zqbeta two"], "zqbeta two"),
    ("Up (history)", ["up"], "zqbeta two"),
]

BASHRC = r'''PS1='PROMPT> '
HISTFILE=/dev/null
PROMPT_COMMAND='printf "##%s##\n" "$((++_n))"'
command_not_found_handle() { printf '@@%s@@\n' "$*"; return 127; }
zqv() { printf '@@SETTINGS %s@@\n' "$(bind -v | grep -E ' (editing-mode|completion-ignore-case|bell-style|input-meta|convert-meta|output-meta|show-mode-in-prompt|enable-bracketed-paste|keyseq-timeout|show-all-if-ambiguous) ' | sed 's/^set //' | tr '\n' ';')"; }
zqk() { printf '@@KEYS %s@@\n' "$(for f in beginning-of-line end-of-line backward-word backward-kill-word history-search-backward; do printf '%s=' "$f"; bind -q "$f" 2>&1 | sed -n 's/.* can be invoked via //p' | tr -d '\n'; printf ' '; done)"; }
history -s zqalpha one
history -s zqbeta two
'''

CRLF = lambda s: s.replace("\n", "\r\n")
INC = '$include /etc/inputrc\n'
CASES = [
    dict(name="A. No ~/.inputrc (only the system's /etc/inputrc)", files={}),
    dict(name="B. ~/.inputrc with one setting and no $include", files={".inputrc": "set completion-ignore-case on\n"}),
    dict(name="C. ~/.inputrc that includes /etc/inputrc first", files={".inputrc": INC + "set completion-ignore-case on\n"}),
    dict(name="D. an empty ~/.inputrc", files={".inputrc": ""}),
    dict(name="E. the usual internet recipe (Ctrl+arrows, history search on Up/Down), no $include",
         files={".inputrc": 'set completion-ignore-case on\nset show-all-if-ambiguous on\n"\\e[1;5D": backward-word\n"\\e[1;5C": forward-word\n'
                            '"\\e[A": history-search-backward\n"\\e[B": history-search-forward\n'}),
    dict(name="F. the same, saved with Windows line endings (CRLF)",
         files={".inputrc": CRLF(INC + 'set completion-ignore-case on\n"\\e[1;5D": backward-word\n"\\e[A": history-search-backward\n')}),
    dict(name="G. a UTF-8 byte order mark at the start (some Windows editors)",
         files={".inputrc": "\ufeffset completion-ignore-case on\n" + INC}),
    dict(name="H. comments after values, odd capitals, tabs and spaces",
         files={".inputrc": INC + "set completion-ignore-case on   # ignore case\n\tSet Bell-Style None\nset Show-All-If-Ambiguous ON\n"
                            '  "\\e[1;5D"  :   backward-word\n'}),
    dict(name="I. single quotes, and key names readline does not know",
         files={".inputrc": INC + "'\\e[1;5D': backward-word\nControl-Left: backward-word\nC-Right: forward-word\n"}),
    dict(name="J. Ctrl+Backspace and Ctrl+Delete delete words (the bindings that work)",
         files={".inputrc": INC + '"\\C-h": backward-kill-word\n"\\e[3;5~": kill-word\n"\\e[1;5H": beginning-of-line\n"\\e[1;5F": end-of-line\n'}),
    dict(name="K. vi mode, after $include", files={".inputrc": INC + "set editing-mode vi\nset show-mode-in-prompt on\n"}, vi=True),
    dict(name="L. vi mode before $include", files={".inputrc": "set editing-mode vi\n" + INC}, vi=True),
    dict(name="M. vi mode with the keys bound in the vi-insert keymap",
         files={".inputrc": INC + "set editing-mode vi\nset keymap vi-insert\n" + open("/etc/inputrc").read().split("# Home, End", 1)[1].split("\n", 1)[1]
                + "set keymap vi-command\n\"\\e[1~\": beginning-of-line\n\"\\e[H\": beginning-of-line\n"}, vi=True),
    dict(name="N. set -o vi in ~/.bashrc instead (inputrc untouched)", files={}, bashrc="set -o vi\n", vi=True),
    dict(name="O. $if term=linux and $if term=xterm",
         files={".inputrc": INC + '$if term=linux\n"\\e[1;5D": backward-word\n"\\C-h": backward-kill-word\n$endif\n'
                            '$if term=xterm\n"\\C-h": backward-kill-word\n"\\e[3;5~": kill-word\n$endif\n'}),
    dict(name="P. $if Bash, $if mode=emacs, $if version >= 8.0, nested, $else",
         files={".inputrc": INC + '$if Bash\n$if mode=emacs\n$if version >= 8.0\n"\\C-h": backward-kill-word\n$else\nset bell-style audible\n$endif\n$endif\n$endif\n'}),
    dict(name="Q. mistakes: unknown setting, unknown function, $if without $endif",
         files={".inputrc": INC + "set completion-ignore-cse on\n\"\\e[1;5D\": backwards-word\n$if term=linux\nset bell-style none\n"}),
    dict(name="R. $include with ~ and a file that is not there",
         files={".inputrc": "$include ~/.inputrc.d/keys\n$include /etc/inputrc.d/nothing\n", ".inputrc.d/keys": INC + '"\\C-h": backward-kill-word\n'}),
    dict(name="S. INPUTRC= set in the environment to another file", files={"rc/alt": INC + "set completion-ignore-case on\n"},
         env={"INPUTRC": "{HOME}/rc/alt"}),
    dict(name="T. INPUTRC= naming a file that is not there", files={}, env={"INPUTRC": "{HOME}/missing"}),
    dict(name="U. ~/.inputrc that cannot be read (chmod 000, user not root)", files={".inputrc": "set completion-ignore-case on\n"}, mode000=True, asuser=True),
    dict(name="V. ~/.inputrc a link to a file that is gone", files={}, dangling=True),
    dict(name="W. old guides: set meta-flag on, convert-meta on", files={".inputrc": "set meta-flag on\nset convert-meta on\nset output-meta off\n"}),
    dict(name="X. bindings with bind in ~/.bashrc instead", files={},
         bashrc="bind '\"\\e[1;5D\": backward-word'\nbind \"\\e[1;5C\": forward-word\nbind '\"\\C-h\": backward-kill-word'\n"),
    dict(name="Y. a macro and a shell command bound to keys",
         files={".inputrc": INC + '"\\C-xq": "zq macro"\n"\\C-xd": "\\C-a\\C-kzq date $(date +%Y)"\n'}, extra=[("macro C-x q", ["\x18q"], "zq macro")]),
    dict(name="Z. bash --login (a login shell) with ~/.inputrc", files={".inputrc": INC + "set completion-ignore-case on\n"}, args=["--login", "-i"]),
]


def run_case(case, term_name, t):
    home = tempfile.mkdtemp(prefix="rlt.")
    os.chmod(home, 0o755)
    for rel, text in case.get("files", {}).items():
        p = os.path.join(home, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8", newline="") as f:
            f.write(text)
    if case.get("dangling"):
        os.symlink(os.path.join(home, "gone-inputrc"), os.path.join(home, ".inputrc"))
    open(os.path.join(home, "Foo-file"), "w").close()
    with open(os.path.join(home, ".bashrc"), "w") as f:
        f.write(BASHRC + case.get("bashrc", ""))
    if case.get("args") and "--login" in case["args"]:
        with open(os.path.join(home, ".bash_profile"), "w") as f:
            f.write(". ~/.bashrc\n")
    uid = None
    if case.get("asuser"):
        import pwd
        pw = pwd.getpwnam("test")
        uid = (pw.pw_uid, pw.pw_gid)
        for root, dirs, files in os.walk(home):
            for n in dirs + files:
                os.lchown(os.path.join(root, n), *uid)
        os.chown(home, *uid)
    if case.get("mode000"):
        os.chmod(os.path.join(home, ".inputrc"), 0)
    env = {"HOME": home, "TERM": t["TERM"], "PATH": "/usr/bin:/bin", "LANG": "C.UTF-8", "LC_ALL": "C.UTF-8", "USER": "test"}
    for k, v in case.get("env", {}).items():
        env[k] = v.replace("{HOME}", home)
    args = ["bash"] + case.get("args", ["-i"])
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(home)
        if uid:
            os.setgid(uid[1])
            os.setuid(uid[0])
        os.execve("/bin/bash", args, env)
    out = bytearray()

    def pump(secs, until=None):
        end = time.time() + secs
        while time.time() < end:
            r, _, _ = select.select([fd], [], [], 0.05)
            if r:
                try:
                    out.extend(os.read(fd, 65536))
                except OSError:
                    return
                if until and re.search(until, out):
                    return

    pump(3, rb"PROMPT> ")
    startup = out.decode("utf-8", "replace")
    keys = dict(COMMON, **t)
    tests = (VI_TESTS if case.get("vi") else EMACS_TESTS) + case.get("extra", [])
    for name, seq, want in tests:
        for k in seq:
            if k == "sleep":
                time.sleep(0.7)
                continue
            os.write(fd, keys[k] if k in keys else k.encode("utf-8"))
            time.sleep(0.08)
        os.write(fd, b"\r")
        pump(2, rb"##\d+##[^#]*PROMPT> $")
    for cmd in ("zqv", "zqk"):
        os.write(fd, cmd.encode() + b"\r")
        pump(2, rb"##\d+##[^#]*PROMPT> $")
    os.write(fd, b"exit\r")
    pump(1)
    try:
        os.kill(pid, 9)
    except ProcessLookupError:
        pass
    os.waitpid(pid, 0)
    os.close(fd)
    text = out.decode("utf-8", "replace")
    # the output after each Enter, up to the next prompt marker
    parts = re.split(r"##\d+##", text)[1:]
    results = []
    for (name, seq, want), part in zip(tests, parts):
        m = re.search(r"@@(.*?)@@", part, re.S)
        got = m.group(1) if m else "(empty line)"
        results.append(dict(test=name, want=want, got=got, ok=got == want))
    m = re.search(r"@@SETTINGS (.*?)@@", text)
    settings = m.group(1) if m else "?"
    m = re.search(r"@@KEYS (.*?)@@", text)
    bound = m.group(1) if m else "?"
    errors = [l.strip() for l in re.sub(r"\x1b\[[0-9;?]*[a-zA-Z]", "", startup).splitlines() if "readline" in l or "bind" in l or "line " in l]
    shutil.rmtree(home, ignore_errors=True)
    return dict(case=case["name"], term=term_name, results=results, settings=settings, keys=bound, errors=errors)


def main():
    all_results = []
    only = sys.argv[2] if len(sys.argv) > 2 else None
    for case in CASES:
        if only and not case["name"].startswith(only):
            continue
        for term_name, t in TERMS.items():
            all_results.append(run_case(case, term_name, t))
            print(f"{case['name'][:60]:60} {term_name:30} "
                  f"{sum(r['ok'] for r in all_results[-1]['results'])}/{len(all_results[-1]['results'])}", flush=True)
    with open(sys.argv[1], "w") as f:
        json.dump(all_results, f, indent=1, ensure_ascii=False)


main()
