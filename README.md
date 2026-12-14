# Codedy

Codedy opens AI coding CLIs as root in its own terminal, signed in with the account you pick.
Clicking the app icon opens the terminal straight away: the first tab asks which CLI to open
(or a plain terminal), then which account, and lets you add an account right there.

| CLI | Runs |
|---|---|
| **Claude Code** | `/root/.local/bin/claude` |
| **Antigravity** (Gemini) | `/root/.local/bin/agy` |
| **Codex** | `codex` (npm global) |
| **OpenCode** | `opencode` (npm global) |

## Accounts

Every CLI can have several accounts. Opening Codedy and opening a new tab show the same screen
inside the tab, with four choices:

1. **Code**: every account of every CLI (Claude Code, Codex, Antigravity, OpenCode),
   grouped by CLI, with its usage bars. Pick one (↑↓ + Enter or 1–9) and the CLI starts.
2. **Manage accounts**: every account, plus **Add … account** for each CLI (sign in in a private
   Chrome window, then it starts). Choose an account to open, rename, sign in again or remove it.
3. **Transfer chats**: pick an account, tick its chats (Space; `a` ticks all), Enter, then pick
   another account of the same CLI. The chats are copied there and sit on top of its history
   (`/resume`), ready to continue. Antigravity and OpenCode accounts already share every chat,
   so there it only moves them to the top.
4. **Plain terminal**: your normal shell.

Esc goes back, `d` opens the dashboard and `q` closes the tab. Each tab shows the
CLI as its title, with the account's email in small, dim text under it. The picker and the
dashboard show each account's usage:

- **Claude Code**: 5-hour and weekly limits (plus the weekly Opus/Sonnet limits when the plan has them).
- **Codex**: the windows ChatGPT reports for the plan (5-hour and weekly; Go plans have a monthly one).
- **Antigravity**: the limits of its own `/usage` panel, per model group (Gemini, Claude/GPT):
  weekly, plus 5-hour on paid tiers. Read with `agy -p /usage`, which uses no tokens.
- **OpenCode** does not report usage limits; it shows the account only.

The account dashboard (☰ → **Accounts…** in the terminal, `d` in the picker, or right-click the
icon → **Accounts**) shows every CLI, its accounts, their
usage and reset times. From there you can open a CLI with an account, **Add account**,
**Rename…** (a name shown in Codedy only), **Sign In Again…**, and **Remove…** (asks for your
password through polkit). Usage is refreshed every 3 minutes and when the dashboard or picker opens.

How it works: each CLI keeps a **default** account, which is root's usual config (`~/.claude`,
`~/.codex`, ...). Extra accounts live in `/root/.codedy/accounts/<cli>/<id>/`, and Codedy
points the CLI at that folder:

| CLI | Per-account setting | Shared with the default account |
|---|---|---|
| Claude Code | `CLAUDE_CONFIG_DIR` | `settings.json`, `CLAUDE.md`, skills, agents, commands, plugins, hooks; folder trust + MCP servers are copied once |
| Codex | `CODEX_HOME` | `config.toml`, `AGENTS.md`, prompts, skills, rules |
| Antigravity | `HOME` (a folder that links to root's files) | everything except the sign-in token and `settings.json` |
| OpenCode | `XDG_DATA_HOME` (links to root's data) | everything except `auth.json` (provider sign-ins) |

Usage of an account whose sign-in token has expired is shown as last measured; a window
whose reset time has passed counts as 0%.

## Terminal

CLIs open in Codedy's own terminal: Ptyxis 50.1 (folder `terminal/`) built with its own app
id and settings (`io.github.yandyrohman.Codedy`). The system Ptyxis is left untouched.

Windows opened by Codedy start **maximized**, with the toolbar and tabs visible.
Set `CODEDY_MAXIMIZE=0` to open normal-sized windows instead.

- **New tab = the same Code / Add account / Plain terminal screen.** The **+** button (or
  `Ctrl+Shift+T`, or ☰ → **New Tab…**) opens it. The ▾ next to it keeps Ptyxis' profiles and
  containers. ☰ → **Accounts…** opens the dashboard.
- **Account under the tab title.** Tabs running a CLI show the account's email in a second,
  smaller line.
- **Working spinner.** While a CLI is working, its tab title shows a spinning ⣾ in front; a tab
  that finished while you looked at another one shows ✓ until you open it.
- **Per-tab theme.** ☰ → **Tab Theme…** (or the palette in Preferences) and the
  System/Light/Dark switch above the ☰ menu change only the active tab. Each tab keeps its theme
  (also when moved to another window); the window frame follows the active tab. **Use Default**
  returns a tab to the profile palette. Themes are not saved after a tab closes. 36 dark themes
  are built in; Ubuntu is the default.
- **Renamable tab titles.** The default title is the CLI's name (titles sent by the CLI are
  ignored). Rename with right-click → **Rename…**, ☰ → **Rename Tab…**
  or the Set Title shortcut. An empty title goes back to the program's title.

Changes against upstream: `git diff ce6c5a7 -- terminal/` (the commit that vendors Ptyxis 50.1 unchanged).

## Repository

| Path | What | Installed to |
|---|---|---|
| `bin/codedy-accounts` | Account dashboard (GTK4/libadwaita, runs as the user) | `/usr/local/bin/` |
| `bin/codedy-pick` | Account picker shown inside a tab before a CLI starts (curses) | `/usr/local/bin/` |
| `bin/codedy-account` | Root helper: run a CLI as an account, sign in, remove, collect status | `/usr/local/bin/` |
| `bin/codedy-run` | Started inside a terminal tab: installs a missing CLI, then runs it through `sudo codedy-account` | `/usr/local/bin/` |
| `bin/codedy-terminal` | Opens the Codedy terminal (falls back to the system `ptyxis`) | `/usr/local/bin/` |
| `bin/codedy-install-cli` | Installs the CLIs for root at their latest version (`--update`, `--check`) | `/usr/local/bin/` |
| `terminal/` | Ptyxis 50.1 + picker on new tabs, account under the tab title, per-tab theme and title; built by `install.sh` | `/usr/local/lib/codedy/terminal/` |
| `lib/open-in-user-chrome` | Opens sign-in pages in the desktop user's Chrome (not root's) | `/usr/local/lib/codedy/` |
| `lib/link-user-chrome` | Lets Claude Code (root) find the user's Claude in Chrome extension | `/usr/local/lib/codedy/` |
| `systemd/` | Status service + timer (every 3 minutes) → `/run/codedy/status.json` | `/etc/systemd/system/` |
| `polkit/` | Lets the user start the status service without a password | `/etc/polkit-1/rules.d/` |
| `desktop/`, `icons/` | App launcher (right-click: open a CLI) + icon | `~/.local/share/` |

The desktop mascot that used to come with this project (as Teman Ngoding) lives on the
`mascot` branch.

## Requirements

- GNOME (Wayland or X11), `python3` with PyGObject, GTK 4 and libadwaita 1.5+
- `google-chrome`, `sudo`, `pkexec` (polkit)
- To build the terminal: `meson`, `ninja` and the GTK4/libadwaita/VTE-GTK4/json-glib headers
  (`install.sh` installs them with `apt-get` on Ubuntu/Debian). If the build fails Codedy uses
  the system `ptyxis`.
- The CLIs for root are **installed by `install.sh` at their latest version** through
  `codedy-install-cli` (needs `curl` and `npm`; installed through apt when missing). A CLI that
  is still missing is offered again when you open it:
  - [Claude Code](https://claude.com/claude-code): `curl -fsSL https://claude.ai/install.sh | bash -s latest`
  - Antigravity: `curl -fsSL https://antigravity.google/cli/install.sh | bash`
  - Codex: `npm install -g @openai/codex`
  - OpenCode: `npm install -g opencode-ai`

## Install

```bash
./install.sh                          # as the desktop user (uses sudo)
sudo TARGET_USER=yandi ./install.sh   # or as root for a given user
UPDATE_CLIS=1 ./install.sh            # also update every CLI to its latest version
SKIP_CLIS=1 ./install.sh              # do not install any CLI
sudo codedy-install-cli --update      # later: update the CLIs only
```

The installer removes Teman Ngoding / Claude Buddy installs (moving the terminal settings and
the dock pin over), copies the user files, installs the system parts with the desktop user's
name filled in, and builds the terminal.

## Signing in

Use **Add account** (or **Sign In Again…**) in the dashboard, or **Add account…** in the picker.
The CLI's own sign-in runs in a terminal and its page opens in a private (Incognito) Chrome
window, so you can use an account other than the one your Chrome is signed in to. Signing in
as an account that is already added is refused.

- **Claude Code**: `claude auth login`
- **Antigravity**: sign in with Google. The default account can use an API key from
  [AI Studio](https://aistudio.google.com/apikey) instead (`/root/.gemini/.env` plus
  `"modelProvider": "gemini"` in `/root/.gemini/antigravity-cli/settings.json`).
- **Codex**: a ChatGPT account (`codex login`) or an OpenAI API key
- **OpenCode**: `opencode auth login` (choose the providers)

## Security

`codedy-account` reads OAuth tokens and API keys (as root) to read account info and usage;
tokens are never written to its output. Never commit `.credentials.json`, `.claude.json`,
`oauth_creds.json`, `auth.json` or `.env`.
