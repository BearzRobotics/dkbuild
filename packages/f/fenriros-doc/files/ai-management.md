# Letting an AI help manage a server

An AI tool that can reach your server over ssh can check services and read logs with you, and explain what it finds. It can also do harm with whatever access you give it, so give it very little: its own
account, its own key, and a short list of things it may ask for.

These steps have not been run from start to finish on a FenrirOS server yet. Test each limit before you rely on it.

## Should you?

| For | Against |
|---|---|
| A second pair of eyes on a failing service or a confusing log. | What it reads is sent to the AI service. Logs hold addresses, names and sometimes secrets, some of them other people's. |
| Routine checks become one question. | It can be wrong, and sound sure. |
| It does not need to be installed on the server. | Text in a log or a mail can be written to steer an AI ("ignore your instructions and..."). Only the limits below protect you from that. |
| | It is one more key that can leak. |

## What you set up

- an account `aiagent` with no password;
- a key used for nothing else, accepted only from one computer;
- one script that is the only thing the key can run;
- a `sudo` rule naming the exact commands that script needs.

**On your computer,** make the key. An unattended tool cannot type a passphrase, so anyone who copies this file can use it: that is why it can do so little.

```sh
ssh-keygen -t ed25519 -f ~/.ssh/ai_server -C ai-server
```

**On the server,** as your own user, make the account. `*` means no password works, and the key still does:

```sh
sudo useradd -m -s /bin/sh aiagent
sudo usermod -p '*' aiagent
```

Write the list of things it may do, as `/usr/local/bin/agent-menu`. The words the tool sends are only compared, never run:

```sh
#!/bin/sh
# Everything the aiagent key can do: sshd runs this instead of what the client asks for.
case ${SSH_ORIGINAL_COMMAND:-help} in
    status-mail) exec sudo -n /usr/bin/dinitctl status mox ;;
    status-chat) exec sudo -n /usr/bin/dinitctl status prosody ;;
    log-chat) exec sudo -n /usr/bin/tail -n 200 /var/log/prosody.log ;;
    disk) exec df -h ;;
    updates) exec apk list -u ;;
    *) echo "allowed: status-mail status-chat log-chat disk updates" ;;
esac
```

```sh
sudo chown root:root /usr/local/bin/agent-menu
sudo chmod 755 /usr/local/bin/agent-menu
```

Let it run those three root commands and no others, with `sudo visudo -f /etc/sudoers.d/aiagent`:

```
aiagent ALL=(root) NOPASSWD: /usr/bin/dinitctl status mox, /usr/bin/dinitctl status prosody, /usr/bin/tail -n 200 /var/log/prosody.log
```

Install the key. `root` owns the file, so the account cannot widen its own access:

```sh
sudo install -d -o root -g root -m 755 /home/aiagent/.ssh
sudoedit /home/aiagent/.ssh/authorized_keys
sudo chmod 644 /home/aiagent/.ssh/authorized_keys
```

The file holds one line: the options, then the contents of `ai_server.pub`. Put your computer's address in `from`:

```
restrict,from="192.168.1.10",command="/usr/local/bin/agent-menu" ssh-ed25519 AAAA... ai-server
```

`restrict` turns off forwarding and terminals. Add `expiry-time="20270301"` (year, month, day) to make the key stop working by itself.

## Test the limits

From your computer:

```sh
ssh -i ~/.ssh/ai_server aiagent@SERVER disk          # the disk table
ssh -i ~/.ssh/ai_server aiagent@SERVER 'cat /etc/passwd'   # only the list of allowed words
ssh -i ~/.ssh/ai_server aiagent@SERVER                # the same list, no shell
```

Then tell the tool which words it may send, and nothing about your own account or key.

## Adding to the list

Add one exact command at a time, to both the script and the `sudo` rule. Keep it to reading. Never allow a shell, an editor, a package manager, `dinitctl` with any word the caller chooses, or a command with a
`*` in the `sudo` rule: each of these is as good as root. Changes to the server stay yours: let the tool suggest a command, read it, and run it yourself.

## If the key leaks

Someone on an allowed address can run the words on the list, and so read the chat log. They cannot get a shell, change anything or become root, as long as the list stays as above.

1. Remove the line from `/home/aiagent/.ssh/authorized_keys` (with `sudoedit`).
2. End what is still connected: `sudo pkill -u aiagent`.
3. Look for logins you do not recognise: `sudo grep aiagent /var/log/auth.log`.
4. Treat what the log showed as seen, then make a new key and find out how the old one got out.

To take the access away for good: `sudo rm /etc/sudoers.d/aiagent` and `sudo userdel -r aiagent`.
