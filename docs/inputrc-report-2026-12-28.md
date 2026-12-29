# bash and ~/.inputrc on FenrirOS: test report (2026-12-28)

For John, who has had trouble getting `~/.inputrc` to work with bash. Everything below was tried on the test machine
(FenrirOS, bash 5.3, readline 8.3, SELinux enforcing) on the three places you type: a text console with a plain getty
(**tty**), dkconsole (**dktty**) and the terminal of the desktop (**dkde-term**). 26 inputrc set-ups, about 16 key tests
each, on all three terminals. The tools and the raw results are in `docs/bug-data/2026-12-28-inputrc/`.

## The short version

Readline itself works on all three terminals. Home, End, Delete, Ctrl+Left/Right, Alt+B/F, Alt+Backspace and the arrows
work with no `~/.inputrc` at all. When "inputrc does not work", it was one of these, most likely first:

1. **The shell is not bash.** New users on FenrirOS get **dksh** as their login shell (`/etc/default/useradd` says
   `SHELL=/usr/bin/dksh`, and so does root). dksh does not use readline, so `~/.inputrc` does nothing in it. dkde-term
   starts your login shell too. Check with `echo $0` or `getent passwd $USER`; `chsh -s /bin/bash` makes bash the
   login shell (log out and in), or type `bash` to try it first.
2. **The file was saved with Windows line endings (CRLF) or a byte order mark.** Readline then ignores those lines
   **without a word**: no setting applies and no key is bound (set-ups F and G). `file ~/.inputrc` says "with CRLF line
   terminators" or "(with BOM)". Fix it with `sed -i '1s/^\xEF\xBB\xBF//; s/\r$//' ~/.inputrc`.
3. **A mistake readline does not mention.** A misspelt setting gets a message (`readline: completion-ignore-cse:
   unknown variable name`), but a misspelt function (`backwards-word`), a `$if` with no `$endif`, a `$include` of a file
   that is not there, an unreadable `~/.inputrc` and `INPUTRC=` naming a missing file are all silent (set-ups Q, R, T,
   U, V).
4. **The key does not send anything readline can tell apart.** On the text console Ctrl+Backspace sends the same byte as
   Backspace, Ctrl+Delete the same as Delete, and Alt+Left/Right switch to another console before bash sees them. No
   inputrc can bind those there (see "What each terminal sends").
5. **The change was not loaded.** A running bash reads `~/.inputrc` once, when it starts. Open a new shell, or run
   `bind -f ~/.inputrc` (or press Ctrl+X Ctrl+R).
6. **A different HOME.** `su`, `su -`, `sudo -s` and `sudo -i` all set HOME to the other user's, so a root shell reads
   root's `~/.inputrc`, not yours.

To see what bash actually has, in the shell itself:

```sh
bind -v | grep completion-ignore-case     # a setting
bind -q backward-kill-word                # which keys run a function
bind -p | grep 'kill-word'                # everything bound to it
```

To see what a key sends, press **Ctrl+V** and then the key: the line shows it (`^[[1;5D` is `"\e[1;5D"` in inputrc).

## A ~/.inputrc that works on all three

```
$include /etc/inputrc
set completion-ignore-case on
set show-all-if-ambiguous on
# Ctrl+Backspace and Ctrl+Delete delete a word (dkconsole and dkde-term; the text console cannot send them)
"\C-h": backward-kill-word
"\e[3;5~": kill-word
# Ctrl+Home and Ctrl+End (dkconsole and dkde-term send their own codes)
"\e[1;5H": beginning-of-line
"\e[1;5F": end-of-line
# Up and Down search the history for what is already typed
"\e[A": history-search-backward
"\e[B": history-search-forward
```

The first two blocks were tested with real key presses on all three terminals (set-up J); the history-search lines
were checked to be bound (`bind -q`), and the search itself is readline's own. `"\C-h"` also changes **Ctrl+H**, which
then deletes a word instead of a letter; plain Backspace is not affected (it sends a different byte).

## Alt+P to paste, and macros on the function keys

Added the same day, after John said he pastes with **Alt+P** and keeps many macros on the **F keys**. Measured the same
way: real key presses on the three terminals, then the macros checked in bash with the bytes each terminal sends.

### Alt+P

Readline cannot paste from the clipboard: pasting is the terminal's job, and the terminal must be told that Alt+P is
paste. Unless it is told, Alt+P reaches bash as `\ep`, and bash's own Alt+P is a **history search**
(`non-incremental-reverse-search-history`), not paste. That is what John sees.

- **dkde-term**: in `~/.config/dkde/term.toml` (or Settings > Terminal):

  ```toml
  [shortcuts]
  paste = "<Alt>p"
  ```

  A new window reads it. Tested with real key presses: Alt+P pasted, and Ctrl+Shift+V still did. Leave
  `menu-mnemonics` off (the default): on, Alt+P opens the Panes menu instead.
- **dkconsole**: in `~/.config/dkconsole/config.toml` (or `dkconsole config tui`), keeping the usual keys:

  ```toml
  [console]
  bind-paste = "alt+p, ctrl+shift+v, shift+insert"
  ```

  It applies from the next login on that console. Tested the same way: Alt+P pasted.
- **The text console** has no clipboard. There Alt+P can only paste readline's own kill ring (what Ctrl+K, Ctrl+U or
  Ctrl+W last cut): `"\ep": yank` in `~/.inputrc`.

Once the terminal takes Alt+P, bash never sees it, so its history search on Alt+P is gone (Ctrl+R still searches).

### Who takes which function key

Not every F key reaches bash. These are kept by something in between, so a macro bound to them never runs:

| Keys | tty | dkconsole | dkde-term |
|---|---|---|---|
| F1 to F12 | reach bash | F12 is the drop-down terminal; the rest reach bash | **F10 breaks the window's keyboard** (below); F11 is full screen; the rest reach bash |
| Shift+F1 to F5 | reach bash (as F13 to F17) | help, blank screen, screenshot, screen video, webcam | reach bash |
| Shift+F6 to F8 | reach bash (as F18 to F20) | reach bash | reach bash |
| Shift+F9 to F12 | **send nothing** | reach bash | reach bash |
| Ctrl+F1 to F12, Ctrl+Shift+F1 to F12 | **send nothing** | reach bash | reach bash |
| Alt+F1 to F12 | F1 to F9 switch console; F10 to F12 send nothing | switch console | reach bash, except **Alt+F4, which closes the window** |
| Ctrl+Alt+F1 to F12 | switch console | switch console | switch console (dkde) |

Most of these can be given back:

- **dkconsole**: each of its keys is a `bind-*` setting in `~/.config/dkconsole/config.toml`, and a user may change
  them: for example `bind-help = "ctrl+alt+h"`, `bind-blank = "none"`, `bind-screenshot = "printscreen"`,
  `bind-record = "none"`, `bind-webcam = "none"`, `bind-drop-down = "none"`. Switching console follows the kernel's keymap
  and stays.
- **dkde-term**: `fullscreen = ""` (or another key) under `[shortcuts]` in `~/.config/dkde/term.toml` frees F11.
- **dkde**: `"A-F4" = "none"` under `[keys]` in `~/.config/dkde/compositor.toml` stops Alt+F4 closing windows (read from
  dkde's source, 0.3.9-rc32; not tried).
- **The text console**: the kernel's keymap decides (`loadkeys`); nothing in inputrc can make Ctrl+F5 send anything there.

**F10 in dkde-term is a dkde bug.** GTK gives every window F10 for "go to the menu bar". dkde-term's menu bar is hidden
(the menus are behind the ☰ button), so GTK finds no menu bar and moves the keyboard into the **title bar** instead:
the "dksh" tab gets a focus ring, the cursor in the terminal turns hollow, and **no key reaches the terminal any more,
not even Esc**, until you click inside it (F11 also brings it back, and switches to full screen). One Tab more puts the
focus on the tab's close button, where Enter or Space closes the tab. Found on the test machine (dkde 0.3.9-rc28); the
code is the same in rc32. It is GTK's own key, not one of the `[shortcuts]`, so no setting frees it; leave F10 out of
macros in dkde-term until dkde fixes it. htop and mc quit on F10, so they would be hit the same way (not tried).

### What the F keys send

The text console differs from the other two only in F1 to F5 and the Shift keys:

| Key | tty (TERM=linux) | dkconsole and dkde-term (xterm-256color) |
|---|---|---|
| F1, F2, F3, F4 | `\e[[A`, `\e[[B`, `\e[[C`, `\e[[D` | `\eOP`, `\eOQ`, `\eOR`, `\eOS` |
| F5 | `\e[[E` | `\e[15~` |
| F6, F7, F8, F9, F10 | `\e[17~`, `\e[18~`, `\e[19~`, `\e[20~`, `\e[21~` | same |
| F11, F12 | `\e[23~`, `\e[24~` | same |
| Shift+F1 to F8 | `\e[25~`, `\e[26~`, `\e[28~`, `\e[29~`, `\e[31~`, `\e[32~`, `\e[33~`, `\e[34~` | F1 to F4: `\e[1;2P` to `\e[1;2S`; F5 on: the plain code with `;2` before the last letter (`\e[15;2~`, `\e[17;2~` ...) |
| Ctrl+F*n* | nothing | as Shift, with `;5` (`\e[1;5P`, `\e[17;5~`) |
| Ctrl+Shift+F*n* | nothing | `;6` |
| Alt+F*n* (dkde-term) | | `;3` (`\e[1;3P`, `\e[15;3~`) |
| Alt+P, Alt+Shift+P | `\ep`, `\eP` | same |

Readline binds no F key itself, so a macro on any key that reaches bash just works. Because F1 to F5 differ, give
those both codes with `$if term=linux`. This layout was checked in bash with each terminal's bytes (the same keys and
`$if`, with test words as the macros; every key ran its macro):

```
$include /etc/inputrc
# F6 to F12 send the same on every terminal
"\e[17~": "git status\n"
"\e[24~": "ls -l\n"
$if term=linux
# the text console
"\e[[A": "cd ~\n"
"\e[[E": "make\n"
"\e[25~": "history 20\n"
$else
# dkconsole and dkde-term
"\eOP": "cd ~\n"
"\e[15~": "make\n"
"\e[1;2P": "history 20\n"
"\e[17;5~": "git diff\n"
$endif
```

The `\n` at the end runs the command; leave it out to type the text and stop. To find what a key sends: press
**Ctrl+V** and then the key (as above), or run `/usr/lib/ncurses-examples/demo_altkeys` from ncurses-examples (on
John's image). It prints each key's name as you press it (`ESC-p` for Alt+P, `KEY_F(5)` for F5); `q` quits.
`/usr/lib/ncurses-examples/list_keys` lists the codes the terminal's terminfo entry says each key sends.

## How it was tested

- **What each key sends** was recorded with real key presses: a virtual keyboard (the kernel's uinput) pressed each key
  while a program on that terminal wrote down the raw bytes. On the text console the bytes come from the kernel's
  keymap; in dkconsole and dkde-term from the terminal itself.
- **Each inputrc set-up** then ran in a real interactive bash on a pseudo-terminal, with that terminal's TERM and the
  measured bytes typed in. A test passes when the command line bash ran is what you would want; `bind -v` and `bind -q`
  give what readline ended up with, and anything readline printed at start-up was kept.
- **End to end**: set-up J was typed with real key presses into bash on the text console, in dkconsole and in dkde-term.
  All three gave exactly the lines the pseudo-terminal tests gave.

## What each terminal sends

| Key | tty (TERM=linux) | dktty (TERM=xterm-256color) | dkde-term (TERM=xterm-256color) |
|---|---|---|---|
| Home / End | `\e[1~` / `\e[4~` | `\e[H` / `\e[F` | `\e[H` / `\e[F` |
| Delete, Insert, Page Up, Page Down | `\e[3~`, `\e[2~`, `\e[5~`, `\e[6~` | same | same |
| Ctrl+Left / Ctrl+Right | `\e[1;5D` / `\e[1;5C` | same | same |
| Shift+Left | `\e[1;2D` | same | same |
| Alt+B, Alt+F, Alt+. | `\eb`, `\ef`, `\e.` | same | same |
| Backspace | `^?` | `^?` | `^?` |
| **Ctrl+Backspace** | `^?` (same as Backspace) | `^H` | `^H` |
| Alt+Backspace | `\e^?` | same | same |
| **Ctrl+Delete** | `\e[3~` (same as Delete) | `\e[3;5~` | `\e[3;5~` |
| **Ctrl+Home / Ctrl+End** | `\e[1~` / `\e[4~` (same as Home/End) | `\e[1;5H` / `\e[1;5F` | `\e[1;5H` / `\e[1;5F` |
| Ctrl+Up | `\e[1;5A` | same | same |
| Shift+Tab | `\e\t` | `\e[Z` | `\e[Z` |
| F1 | `\e[[A` | `\eOP` | `\eOP` |
| Shift+Home | `\e[1~` (same as Home) | nothing (dkconsole keeps it) | `\e[1;2H` |
| **Alt+Left / Alt+Right** | switch to the previous or next console | nothing (dkconsole keeps them) | `\e[1;3D` / `\e[1;3C` |

## Results by set-up

"Works" means every key test that the terminal can send at all gave the wanted line. The keys that cannot work (row 4
of the short version) and F1 on the text console fail in every set-up and are left out here.

| Set-up | Result |
|---|---|
| A. No `~/.inputrc` | Works. `/etc/inputrc` is read: no bell, Page Up/Down go to the first/last history line. |
| B. `~/.inputrc` with one setting, no `$include` | The setting applies; `/etc/inputrc` is no longer read, so the bell is back and Page Up searches history instead. Home, End and Ctrl+arrows still work (readline knows them itself). |
| C. `$include /etc/inputrc` first, then settings | Works: both apply. |
| D. An empty `~/.inputrc` | `/etc/inputrc` is no longer read (as B). |
| E. The usual internet recipe, no `$include` | Works; the bell is back (as B). |
| F. Saved with **Windows line endings** | **Nothing in it applies, silently.** |
| G. **Byte order mark** at the start | **The first line is ignored, silently**; the rest applies. |
| H. Comments after values, odd capitals, tabs, spaces around `:` | Works. `set completion-ignore-case on # note` and `Set Bell-Style None` are fine. |
| I. Single quotes, `Control-Left:` | `'\e[1;5D'` is accepted without a message (whether it binds could not be told apart here: readline binds Ctrl+Left itself). **`Control-Left: backward-word` binds Ctrl+L** (readline reads it as Control-L), so Ctrl+L stops clearing the screen. Readline has no names for arrow keys; use the codes. |
| J. Ctrl+Backspace, Ctrl+Delete, Ctrl+Home/End bound | Works on dktty and dkde-term; on the text console those keys still send plain Backspace, Delete and Home. |
| K–N. vi mode (in inputrc before or after `$include`, keys in the vi-insert keymap, `set -o vi` in `~/.bashrc`) | All work, Home and Ctrl+Left in insert mode too. `set show-mode-in-prompt on` works. |
| O. `$if term=linux` / `$if term=xterm` | Work: `term=xterm` matches xterm-256color (dkconsole and dkde-term), `term=linux` the text console. |
| P. `$if Bash`, `$if mode=emacs`, `$if version >= 8.0`, nested, `$else` | Work. |
| Q. Mistakes | `completion-ignore-cse` gets a message; `backwards-word` and a missing `$endif` are **silent**. |
| R. `$include ~/.inputrc.d/keys`, and a missing file | `~` works; the missing include is **silent**. |
| S. `INPUTRC=` another file | Works; that file replaces `~/.inputrc`. |
| T. `INPUTRC=` a missing file | **Silent**, and `/etc/inputrc` is not read either. |
| U. `~/.inputrc` unreadable (mode 000) | **Silent**: readline falls back to `/etc/inputrc`. |
| V. `~/.inputrc` a broken link | **Silent**: falls back to `/etc/inputrc`. |
| W. Old guides: `set meta-flag on`, `convert-meta on`, `output-meta off` | Accented letters still arrive correctly (readline 8.3 in a UTF-8 locale). How they look on the screen was not checked. |
| X. `bind` in `~/.bashrc` | `bind '"\C-h": backward-kill-word'` works (Ctrl+Backspace deletes a word on dktty and dkde-term). **`bind "\e[1;5C": forward-word`** (double quotes, no inner quotes) fails with `readline: forward-word: no key sequence terminator`. |
| Y. A macro (`"\C-xq": "zq macro"`) | Works. |
| Z. `bash --login` | Works: a login shell reads inputrc the same way. |

## What /etc/inputrc does

FenrirOS's `/etc/inputrc` (from the readline package, r5) turns off the bell, keeps 8-bit input and output, makes Page
Up and Page Down go to the first and last history line, Insert quote the next key, and binds the Home/End/Delete and
Ctrl+arrow codes of the console and of xterm-style terminals. Readline 8.3 already knows most of those keys itself, so
leaving it out (set-ups B, D, E) costs less than older guides say: mainly the quiet bell and Page Up/Down.

## Found on the way (not inputrc)

- **dkconsole consoles without a login.** On the test machine every dktty VT (2 to 9) had stopped: dkconsole had
  crashed three times during the big upgrade and switched to its fallback getty, and SELinux refused it that getty,
  because apk had just written a new `/sbin/agetty` that was not labelled yet. The policy now allows it
  (selinux-policy-targeted, not built yet). A console in that state comes back with
  `sudo dkconsole recovery reset --vt N` and `sudo dinitctl start dkttyN`, or a reboot. On the test machine VT 3
  was reset and works; 2 and 4 to 9 are still latched.
- **F10 in dkde-term moves the keyboard into the title bar** (see "Who takes which function key"): a dkde bug.
- **bash is being made static again** (bash 5.3-r11, not built yet), so it starts even when a library is damaged.
  inputrc behaves the same: readline is built in, and still reads `~/.inputrc` and `/etc/inputrc`.

## Not tested

- How the line looks on the screen (colours, prompt, the octal codes `output-meta off` may show); the tests read what
  bash received, not the screen.
- Bracketed paste, `colored-stats`, other programs that use readline (python, gdb, psql).
- Ctrl+Alt+F*n* (switching console) was not pressed, nor Alt+F4, F7 and F8; dkconsole's Shift+F1, F2, F4 and F5 were
  left out (they change the screen) and are taken from its settings, F12 in dkde-term was measured once.
- Keyboard layouts other than US, and other terminal emulators (foot, kitty, xterm: they are not in DKDE).
