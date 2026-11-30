# quizgate

A binary-level git wrapper that stops AI coding agents from running destructive git commands on their own.

Agents such as Claude Code or Cursor run with your terminal permissions, and they can add `--no-verify` to skip your git hooks. quizgate does not rely on hooks. It replaces `/usr/bin/git` with a small wrapper, so every git call passes a gate first:

- **Read-only commands** (`status`, `log`, `diff`, `fetch`, `add`, …) go straight through to the real git.
- **Destructive commands** (`commit`, `push`, `rebase`, `reset`, …) open a desktop popup with a simple question. A human answers it in seconds. A headless agent cannot, so the command times out and is not run.

## Install, verify, uninstall

Requires a Debian-based system (Debian, Ubuntu, Mint) with `/bin` merged into `/usr/bin`, and `zenity`.

```bash
sudo ./install.sh install      # install the gate
./install.sh verify            # check the installation (no sudo needed)
sudo ./install.sh uninstall    # remove the gate and put the real git back
```

After installing, try it:

```bash
git status                           # no popup
git commit --allow-empty -m test     # popup
```

## How it works

1. `/usr/bin/git` is a two-line wrapper that runs `quizgate --git "$@"`.
2. `quizgate` finds the git subcommand, skipping leading options such as `-C` and `-c`, and looks up aliases one level. Read-only commands, and editor checkpoints under `refs/agents/*`, run the real git at once. Everything else is asked about, including commands quizgate does not know.
3. Before asking, quizgate checks the installation: every part present, unchanged since install, and owned by root. If anything is wrong, the command is not run.
4. The popup asks a question from `/etc/quizgate/questions.txt` or a simple sum, about half of each. A wrong answer, cancel or timeout (60 seconds) stops the command with exit code 1.
5. Every call is logged to the system journal, with the calling process and its parent:

   ```bash
   journalctl -t quizgate
   ```

   Users see their own entries; with sudo or the `adm` group, everyone's.

The real git is moved with `dpkg-divert`, so a git package update installs to the moved path and keeps the gate in place.

### Settings

| Variable | Meaning | Default |
|---|---|---|
| `QUIZGATE_COUNT` | questions per command | 1 |
| `QUIZGATE_TIMEOUT` | seconds per question | 60 |

Anything other than a positive number falls back to the default, so neither can switch the questions off.

### Questions

`/etc/quizgate/questions.txt` is shared by all users and can only be changed with sudo. One question per line:

```
question|answer
How many days are there in a week?|7;seven
```

Several accepted answers are separated by `;`. Case and surrounding spaces do not matter. Lines starting with `#` are skipped. Without the file, only sums are asked.

## Files

| In this folder | Installed to | Owner, mode |
|---|---|---|
| `quizgate` | `/usr/local/bin/quizgate` | root, 755 |
| `lib/classify.sh`, `lib/log.sh`, `lib/quiz.sh`, `lib/verify.sh` | `/usr/local/lib/quizgate/` | root, 644 |
| (written by the installer) | `/usr/local/lib/quizgate/SHA256SUMS` | root, 644 |
| `bin/git` | `/usr/bin/git` | root, 755 |
| `questions.txt` | `/etc/quizgate/questions.txt`, only if not there yet | root, 644 |
| (the real git) | `/usr/bin/handleGitVersions`, via `dpkg-divert` | from the git package |

`uninstall` leaves `/etc/quizgate/` alone, so the questions survive a reinstall.

## Known limits

quizgate stops careless and hallucinated commands. It is not a barrier against an agent that sets out to get around it.

- **The real git is still reachable.** `/usr/bin/handleGitVersions` is on PATH where `/bin` is `/usr/bin`, and `/usr/lib/git-core/git` is a second copy that git itself needs. Anything with your shell can call either directly.
- **Root can change everything,** including the gate and its checksums.
- **A desktop is needed.** Without a display, as over SSH, destructive commands are refused.
- **Each read-only call costs about 6 ms extra.**

## Licence

GPL-3.0-or-later. See [LICENSE](LICENSE).
