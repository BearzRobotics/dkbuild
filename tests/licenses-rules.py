#!/usr/bin/env python3
# The rules of `dkbuild licenses` (src/scripts/licenses.py): SPDX expressions, loose spellings, unknown ids. No network. Run: python3 -B tests/licenses-rules.py
import importlib.util
import os
import sys

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("l", os.path.join(os.path.dirname(__file__), "..", "src", "scripts", "licenses.py"))
l = importlib.util.module_from_spec(spec)
spec.loader.exec_module(l)
bad = 0
def eq(what, got, want):
    global bad
    ok = got == want
    bad += not ok
    print(('ok  ' if ok else 'FAIL'), what, '->', got, '' if ok else f'(wanted {want})')
eq('MIT', l.judge('MIT')[0], 'free')
eq('AND of free', l.judge('GPL-2.0-or-later AND BSD-3-Clause')[0], 'free')
eq('OR: one free side is enough', l.judge('MIT OR custom:x')[0], 'free')
eq('AND with an unknown id', l.judge('MIT AND custom:x')[0], 'unknown')
eq('WITH exception judged by the licence', l.judge('GPL-3.0-only WITH Qt-GPL-exception-1.0')[0], 'free')
eq('parentheses', l.judge('MIT AND (MIT OR GPL-2.0-only)')[0], 'free')
eq('plus form', l.judge('GPL-2.0+')[0], 'free')
eq('custom is never guessed', l.judge('custom')[0], 'unknown')
eq('NOASSERTION is not a licence', l.judge('NOASSERTION')[0], 'unknown')
eq('empty', l.judge('')[0], 'unknown')
eq('loose spelling is free and noted', l.judge('MIT License')[1].startswith('not an SPDX id'), True)
eq('a non-commercial licence is not on the list', l.judge('CC-BY-NC-SA-3.0')[0], 'unknown')
print('failures:', bad)
sys.exit(bad > 0)
