# 🍀 Clover

**English** | [简体中文](README.zh-CN.md)

Use several Claude Code accounts on one Mac, side by side, without mixing them up. `cl` starts Claude Code as the account you pick, and a menu bar panel shows every account's usage.

## Why Clover

**Simple.** Five everyday commands: `cl`, `cl run`, `cl add`, `cl rm`, `cl ls`, plus `cl uninstall`. Everything else, from logging in and resuming to MCP and plugins, is the official `claude`, because `cl` passes every argument through unchanged.

**No side effects.**
- Each account has its own login, settings and MCP servers. Conversations, skills and `CLAUDE.md` are shared, from `main`, so one account can pick up where another stopped. Several accounts can run at once, even in the same folder.
- Clover never edits Claude Code's files. All it adds are links to `main`'s skills, `CLAUDE.md` and conversations in the other accounts, and the only thing it moves is an account's earlier conversations, into `main`, once.
- No token is read, stored or refreshed, and Clover sends no requests of its own. Logins and usage checks go through the official `claude`.
- No daemon, no background polling, no changes to your shell profile. Clover keeps no data of its own beyond what macOS stores for any app, and `cl uninstall` removes everything it added.

**Small.**

| | Measured |
| --- | --- |
| Download | 815 KB (app 1.6 MB) |
| Memory | about 25 MB |
| CPU with the panel closed | about 0% |
| Time `cl` adds before Claude Code starts | about 7 ms; then it *becomes* `claude`, leaving no process behind |
| Usage refresh | only when you open the panel, at most once a minute, no tokens used |

Measured on an Apple Silicon Mac with macOS 26.7, two accounts.

## Requirements

- **macOS 26 (Tahoe) or later**
- **Apple Silicon only** (M1 or newer). Intel Macs are not supported.
- [Claude Code](https://code.claude.com/docs/en/setup)

## Install

1. Download `Clover-<version>-macos-arm64.zip` from [Releases](https://github.com/Leovenn/clover/releases) and unzip it.
2. Move `Clover.app` to Applications.
3. Clover isn't notarized by Apple, so macOS blocks it the first time. Clear the download flag once, then open it:

   ```sh
   xattr -dr com.apple.quarantine /Applications/Clover.app
   open /Applications/Clover.app
   ```

4. Put the `cl` command on your `PATH`:

   ```sh
   mkdir -p ~/.local/bin
   ln -sf /Applications/Clover.app/Contents/MacOS/cl ~/.local/bin/cl
   ```

   Any directory on your `PATH` works. The link follows the app when you update it.

To check the download, compare it with the `.sha256` file from the release: `shasum -a 256 -c Clover-<version>-macos-arm64.zip.sha256`.

To update, replace `Clover.app` in Applications with the new one.

## Usage

```sh
cl                    # pick an account, then start Claude Code
cl run work           # start Claude Code as the account "work"
cl run work -c        # anything after the name goes to claude unchanged
cl add work           # add an account, then log in inside Claude Code (/login)
cl rm work            # log out and move the account's folder to the Trash
cl ls                 # list accounts
cl uninstall          # remove Clover and every account except main
```

Your existing `~/.claude` is the account `main`. Running `claude` directly still uses it, exactly as before.

Every account sees every conversation: `cl run personal -r` lists the ones started as `work` too, and `cl run personal -r <id>` resumes one by its ID.

## Shared with main

Every account has `main`'s skills and `CLAUDE.md`. Each time `cl` starts an account, it links the account to whatever `~/.claude/skills` and `~/.claude/CLAUDE.md` hold, and drops the links to anything `main` no longer has. Add or remove a skill in `main`, through any tool, and the other accounts follow on their next start. Because they are links, an edit shows up in every account at once.

An account's own skill or `CLAUDE.md` wins over `main`'s of the same name. `skills/synced`, which Claude Code fills from claude.ai for each login, is never shared.

Conversations live in `~/.claude/projects`, and every account's `projects` is a link to it. An account that kept conversations of its own before has them moved there on its next start, once no Claude is running on it. Where `main` already has a file of the same name, `main`'s stays and the account's goes to the Trash, except a project's memory index `MEMORY.md`, which gets the account's entries added.

Continuing a conversation on an account other than the one that started it, Claude Code 2.1.339 or later asks first, and can continue in a copy. The first reply on the new account rebuilds the prompt cache, so it uses more of that account's usage, and some models can't reuse the earlier thinking, which the API leaves out without an error. `/rewind` checkpoints stay with the account that made them.

## Menu bar

Click the clover to see each account's 5-hour and weekly usage, when each one resets, and whether the account is logged in. Readings refresh when you open the panel, at most once a minute, and cost no tokens. Nothing runs while the panel is closed.

## How it works

Claude Code reads everything from the directory in `CLAUDE_CONFIG_DIR`, and it names the account's Keychain item after that directory. Clover keeps one directory per account in `~/.clover-accounts/<name>`, sets the variable for the account you pick, and removes variables like `ANTHROPIC_API_KEY` that would override it.

Usage comes from `claude -p /usage`, a local command that doesn't call the model.

## Uninstall

Run `cl uninstall`. It logs every account except `main` out through Claude Code, moves their folders to the Trash, and removes the app. Every conversation stays in `main`. Dragging the app to the Trash instead leaves those logins in the Keychain.

## Note

Whether you may use several accounts depends on Anthropic's terms for each of them, and on your organization's policy. Clover doesn't raise or merge limits. It is not affiliated with Anthropic.

## License

[MIT](LICENSE)
