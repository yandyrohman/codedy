# CLAUDE.md

Guide for Claude Code in this repo. The owner speaks Indonesian; reply in Indonesian.
Everything in the repo itself (UI strings, comments, docs, commit messages) is in English.

## What this is

Codedy = an account dashboard (`bin/codedy-accounts`, Python + GTK4/libadwaita), an in-tab account
picker (`bin/codedy-pick`, curses), a root
helper (`bin/codedy-account`) and a vendored Ptyxis terminal (`terminal/`) for running Claude
Code, Antigravity (`agy`), Codex and OpenCode as root with multiple accounts per CLI.
Formerly "Teman Ngoding" (GNOME mascot); the mascot code is kept on the `mascot` branch.
No build step except the terminal; files are copied to system locations by `install.sh`.

## Installing (when asked to "install")

1. Check requirements and report what is missing first:
   ```bash
   which meson ninja google-chrome python3 sudo pkexec
   python3 -c "import gi; gi.require_version('Adw','1')"
   sudo test -x /root/.local/bin/claude && echo ok
   ```
   Missing CLIs are installed by `install.sh` (`SKIP_CLIS=1` skips, `UPDATE_CLIS=1` updates).
2. Run `./install.sh` as the desktop user, or `sudo TARGET_USER=yandi ./install.sh` from a root session.
   If sudo cannot prompt here, ask the user to run `! ./install.sh`.
3. Verify:
   ```bash
   systemctl status codedy-status.timer
   sudo systemctl start codedy-status.service && cat /run/codedy/status.json
   ```

## Important

- CLI ids `claude`, `gemini`, `codex`, `opencode` appear in `CLIS` of `bin/codedy-account` and
  `bin/codedy-accounts`, the `case` in `bin/codedy-run` / `bin/codedy-install-cli`, the desktop
  actions, and `CLI_NAMES`/`CLI_ORDER` in `bin/codedy-pick`. Adding a CLI = change all of these.
- Accounts: `default` = root's normal config; extra accounts in `/root/.codedy/accounts/<cli>/<id>/`
  (6 hex chars), see `prepare()` in `bin/codedy-account` for the env var / overlay per CLI. Overlays
  are symlinks back to root's files and are refreshed on every launch. Each Claude account has its own
  `.claude.json`, so `sync_claude_chrome()` copies root's Claude in Chrome switches into it on every
  launch (without them the account starts with no browser tools). `run_env()` also sets
  `CODEDY_CLI` / `CODEDY_ACCOUNT`, which Codedy Browser (`~/Projects/codedy-chrome`) reads to show
  which account is using Chrome. Claude in Chrome connects through
  the claude.ai bridge per account: only the account the extension is signed into sees the browser. Labels and the last used
  account live in the user's `~/.config/codedy/accounts.json`, not in root's folders.
- Startup and every new tab run the same thing: `codedy-run` with no CLI, which shows the curses
  picker `bin/codedy-pick` in the tab. The picker retitles the tab per screen (`SCREEN_TITLES`:
  New Terminal / Choose Account / Manage Accounts / Edit Account; OSC 0 + the codedy termprop). Home screen (the icon's mascot as
  half-block pixel art, `MASCOT`, at the top left when the tab is at least 20 rows × 56 columns:
  the ">" eye blinks every 2.5–5 s, sometimes twice, the "_" blinks like a cursor; the screen
  redraws every 100 ms there; greeting by the hour with the desktop user's first name, plus date
  and time): Code (every account of every CLI, grouped, with
  5-hour/weekly bars, all aligned to one layout) / Manage accounts (every account + "Add <CLI>
  account" → `CLI new`; per account Open, Rename… (labels in prefs), Sign in again → `CLI login:ID`,
  Remove → `sudo codedy-account remove`) / Plain terminal (`shell -`). It writes "CLI ACCOUNT";
  `codedy-run` then runs `codedy-account exec` (or `login … --then-run`).
  Choices: number dim at column 4, title bold at `INDENT`; the selected one has an accent bar
  (`▌`, the mascot's green, colour 79) down its block (`marked()`), an accent title and its
  description at full strength (no reverse video).
  `codedy-run <cli>` (desktop actions) shows only that CLI's accounts. The dashboard's Open passes
  `--account` and skips the picker.
- Transfer chats (home screen, 3rd choice; picker screens `tsource` → `chats` → `tdest`, all titled
  "Manage Accounts" so the terminal needs no rebuild): pick the account the chats are in, tick chats
  (Space, `a` all/none, Enter = the ticked ones or the highlighted one), pick another account of the
  same CLI, confirm. The picker calls `sudo -n codedy-account history|transfer` (falls back to
  `sudo -v` outside curses). Transfer copies (the source keeps its chats) and stamps them "now", in
  list order, so they are on top of the target's /resume. Claude: `projects/<dir>/<id>.jsonl` + its
  `<id>/` folder + `file-history/<id>`; thinking entries are dropped (signatures are per account; the
  children of a dropped entry are re-linked to its parent) and `session-owner` is set to the target's
  `oauthAccount`. Codex: the rollout file under `sessions/` + its `threads` row (and rows of tables
  with `thread_id`) in `state_5.sqlite`, creator ids set from the target's `auth.json`; subagent
  threads (guardian reviews) are not listed. Antigravity and OpenCode accounts share root's history
  through the overlay, so there it only bumps `conversation_summaries` / `session.time_updated`.
  Tested: resumed a transferred chat with `claude -p --resume ID` / `codex exec resume --last` in the
  other account.
- Tab title + account line: `codedy-run` (and `codedy-account login --then-run`) send OSC 666
  termprops `vte.ext.codedy.title` / `vte.ext.codedy.account` (installed in `main.c`, handled in
  `ptyxis-tab.c`, property `codedy-account`). `ptyxis-window.c` (`codedy_tab_label_apply`) turns the
  AdwTabBar label into two lines with the account small and dim; `style.css` makes tabs 40px tall.
  `codedy-account exec` sends the account (label or email, empty when not signed in) and leaves a
  detached watcher that re-sends it every 3 s when it changes (sign-in inside the CLI, `/login`)
  and exits with the CLI.
  Visual tests of the tab bar: Xvfb + `GDK_BACKEND=x11` + `ffmpeg -f x11grab` (Broadway screenshots
  of the tab bar were stale). Test the picker with `codedy-pick <cli> --list`, or
  with finite keys through `script` (keypad mode: Down = `ESC O B`); never with `/dev/zero`.
- Usage: Claude via `https://api.anthropic.com/api/oauth/usage`, Codex via
  `https://chatgpt.com/backend-api/wham/usage` (fallback: `rate_limits` in Codex session logs),
  Antigravity via `agy -p /usage --output-format json` run in the account's env (no tokens used;
  groups Gemini and Claude/GPT, 5-hour bucket only on paid tiers). OpenCode: prepaid balance per
  provider key (`auth.json` + `apiKey` in `/root/.config/opencode/opencode.jsonc`, baseURL from that
  config, `provider_balance`): DeepSeek `GET /user/balance`, Netra through its MCP server
  (`api.netraruntime.com/mcp`, tool `netra_get_balance`, nano-USD), anything else OpenRouter-style
  `GET {baseURL}/credits`; Yupi AI is hidden on purpose; Anthropic has no per-key balance
  endpoint (billing needs an Admin key), so it gets no line. The account's detail line is just
  "API keys" (no count). Such windows carry `left` (text),
  a percent only when the total bought is known, and `reset_word: expires`; without a percent the
  picker and dashboard show the text with no bar. Providers without a known endpoint are skipped.
  Tokens are never refreshed by Codedy (that could sign a running CLI out); expired = last measured
  value from `/var/lib/codedy/usage.json`.
- Removing/signing out goes through `pkexec codedy-account remove`; signing in through a terminal
  (`codedy-run <cli> --login <id|new>`, needs sudo).
- `install.sh` replaces the user name `yandi` (in `lib/*`, the polkit rule) with the installing user.
- Codex runs with `--approve-for-me`, `TERM=xterm` and empty `COLORTERM` (it caches the terminal
  background once at start; 16 colours make it follow the tab theme). Antigravity runs with
  `--dangerously-skip-permissions` (the owner's choice).
- **Never commit** `.credentials.json`, `.claude.json`, `oauth_creds.json`, `auth.json`, `.env` or
  `status.json`. Tokens are only read by `codedy-account` (root) and never written to output.
- Never test a TUI headless by feeding it `/dev/zero` (Codex ate all RAM once). Build the terminal
  with `nice ninja -j4`.

## Developing

Scripts in `bin/`, `lib/`, `systemd/`, `polkit/` → reinstall with `./install.sh`.
The dashboard can be tested without a session through GTK's Broadway backend:
`gtk4-broadwayd :7 & GDK_BACKEND=broadway BROADWAY_DISPLAY=:7 bin/codedy-accounts`, then open
`http://127.0.0.1:8087` (headless Chrome `--screenshot` works).

## Terminal (`terminal/`)

Ptyxis 50.1 from https://gitlab.gnome.org/chergert/ptyxis, vendored unchanged (ce6c5a7) and then
modified. Built with app id / gschema `io.github.yandyrohman.Codedy` (settings path
`/io/github/yandyrohman/Codedy/`) into `/usr/local/lib/codedy/terminal`, so the system `ptyxis`
is not replaced. `bin/codedy-terminal` sets `GSETTINGS_SCHEMA_DIR`/`XDG_DATA_DIRS` and runs it.

- New tab: the "+" at the right end of the tab bar (AdwTabBar `end-action-widget`), the new-tab
  shortcut and ☰ → New Tab call `win.new-tab-picker` (`codedy_open_tab`: a tab running
  `codedy-run`, i.e. the picker). The gear at the header's left (`new_terminal_button`) is
  `win.manage-accounts`: a tab running `codedy-run --manage` (picker starts on Manage accounts);
  the profiles/containers menu next to it is always hidden. Tabs are 260px (`CODEDY_TAB_WIDTH`):
  they expand, and `codedy_tab_width_layout_cb` sizes `codedy_tab_spacer` (before "+", which
  sits at the right end, in the tab bar's end-action box) to take the rest. It runs on the frame clock's "layout" signal after GTK's
  own layout (connected in realize), measures the normal tabs' `tabboxchild`ren (widest = a fully
  open tab, so it follows open/close animations) and uses only values from that one allocation
  (scrolled + spacer width = room); resizing the spacer makes GDK repeat layout in the same frame,
  so nothing lags a frame (a tick callback did, and tabs wobbled). The room given is exactly what
  libadwaita's tabs take at base width 260 (a tab is floor((base + 3) × progress) − 3; partly open
  ones are rescaled from the pass's base), so base stays 260 and no negative excess takes 1px off
  the first tabs (that was a jitter). At most two corrections per frame
  (`codedy_tab_spacer_frame`/`_fixes`): GDK gives up after 4 layouts and skips painting the window
  (looked frozen). The spacer is capped at room minus the scrolled window's minimum (in libadwaita's
  fixed-width mode while closing with the mouse that minimum is the tabs' total; more would raise
  the window's minimum width and resize the window). Many tabs scroll (AdwTab's natural width is
  118 + CSS): libadwaita fades the tab box's content box at the edges, so the tab box is
  `overflow: hidden` and its side padding is covered by the scrolled window's `undershoot`
  gradients (bar colour); otherwise titles showed through. Opening/closing tabs (narrower
  than the widest) get opacity (width ratio)³, so a closing tab doesn't slide over its neighbour.
  The pinned tabs' scrolled window comes first and is not the one to measure; libadwaita's non-expanding cap (220px) can't be changed.
  ☰ → Accounts… = `win.open-accounts`. Ctrl+Shift+Left / Ctrl+Shift+Right switch to the tab on the left /
  right (fixed `GtkShortcut`s in `ptyxis-window.ui` → `page.previous`/`page.next`, wrapping), besides Ctrl+Page Up/Down.
  Ctrl+Shift+Home / Ctrl+Shift+End move the active tab left / right (schema defaults of
  `move-tab-left`/`move-tab-right`, upstream had Ctrl+Shift+Page Up/Down).
  Ctrl+Shift+Down / Ctrl+Shift+Up give the active tab the next / previous theme in Change Theme…'s order
  (`win.cycle-palette`, wrapping). Ctrl+Shift+R = Set Title… (schema default of `set-title`, upstream had none).
- Copilot key (Shift+Super+F23, GNOME binding `<Shift><Super>XF86TouchpadOff`; XF86Assistant/F23 never match) = GNOME custom keybinding `codedy`
  (set by `install.sh`) → `codedy-open`: opens a window only when no Codedy terminal runs, else nothing.
- Per-tab theme: `palette-override` and `style-override` on `PtyxisTab`; `win.session-palette(-dialog)`
  and `win.interface-style` act on the active tab and are synced on tab switch
  (`ptyxis_window_sync_tab_theme`). Preferences' palette uses `session.palette` → the active tab
  of the window Preferences is transient for.
- Tab title: right-click → Rename… → `win.set-title` (`ptyxis-title-dialog`; the menu selects the
  clicked tab first; Cancel/Save in its header, Enter saves, the title applies only on save, the
  entry is focused on map because AdwDialog focuses its first button). Right-click → Change Theme…
  = `win.session-palette-dialog`. ☰ has no follow-system/light/dark selector (the owner's choice;
  `win.interface-style` still exists). Double-click does nothing (the owner's choice). The tab bar is shown even with
  one tab (`update_visible_and_maybe_close`), so the account line and spinner are always visible.
  Tab titles are left-aligned (`codedy_tab_label_apply`: xalign 0 + width-chars 1000, because AdwTab
  centres a title narrower than the tab). The window/header title is always "Codedy"
  (`ptyxis-window.ui` AdwWindowTitle without subtitle, `bind_title_cb`). Browser-like tabs
  (`ptyxis-window-dressing.c` + `style.css`): every tab has 12px transparent side borders. The active
  tab (also a single tab) and the hover pill are painted from non-overlapping gradient layers only
  (GTK clips all background layers alike; drawn corners are smoother than inset shadows): body with
  rounded top running into the terminal plus concave 12×18px "feet" in the side borders (ending
  2px up, level with the terminal-coloured band, so no corner; the normal tabbox, marked
  `codedy-tabs` from C, has 16px/12px side padding so the first tab's foot is not clipped; the
  empty pinned tabbox has none, or it pushes the tabs right) (tabs have
  `margin: 0 -12px` so neighbours overlap the feet; tabboxchild overflow is set visible in C or it
  clips them, the AdwTab's own overflow hidden so a closing tab's title doesn't spill out); hover pill level with the active tab's body
  (same width and top, 6px short of the bottom, 10px corners; tab padding-bottom is 6px more than
  the top so titles sit mid-pill). `tabboxchild` radius 0, tab transitions off (they left ghosts).
  Tabs and their buttons have `has-tooltip` forced off (`codedy_tab_silence_tooltips`, AdwTab
  re-enables it on title changes); the "+" is a 44px square `button.codedy-new-tab`, as tall as the hover pill.
  The bar's bottom 2px are terminal-coloured (no seam at fractional scales). The line under the
  title is the account for CLIs and the folder (tab subtitle) for plain "Terminal" tabs
  (`ptyxis_tab_dup_codedy_detail`).
- Busy spinner (`ptyxis-tab.c`, `codedy_contents_changed_cb`): CLI tabs (codedy title not one of
  the picker's screen titles, "Codedy" or "Terminal": `not_cli` in `codedy_title_changed_cb`) get a braille spinner before the title while the screen keeps changing for
  over 1 s not caused by typing (`commit` signal); 1.5 s quiet ends it, and a tab that finished
  while hidden shows "✓ " until it is mapped again.
- Bottom edge at fractional scales: a maximized window at 5/3 starts at 53.33 device px (GNOME's 32px
  top bar), so its last row of pixels was only partly painted and what lies behind showed through as a
  line along the bottom of the screen. When maximized, tiled or fullscreen (`codedy_edge_fill`, set in
  `ptyxis_window_toplevel_state_changed_cb`) the window's overflow is visible and
  `ptyxis_window_snapshot` paints the terminal background a few px past its bottom and right edges.
  GNOME screenshots are one pixel short (2879×1799), so they do not show that row.
- `restore-session` defaults to false (every launch is a clean window). No pinned tabs: Pin/Unpin are
  gone from the tab menu, `tab.pin` is disabled, and pinned tabs saved by older versions are
  neither kept nor restored (`ptyxis-session.c`).
- Themes: only the built-in palettes in `terminal/src/palettes/` (listed in `ptyxis.gresource.xml`),
  all dark and `Primary=true`, ordered by their `Order=` key. Default `ubuntu`. Without
  `TitlebarBackground` the titlebar is the background shaded 1.25×, which on near-black themes
  equals the terminal: `codedy_distinct_titlebar` (`ptyxis-palette.c`) tints it towards the
  foreground to WCAG contrast 1.15 when it is below 1.085 (Ubuntu ≈ 1.09 stays as is). New themes need a
  clearly different background and a unique `Order=`. Every theme follows Ubuntu: white foreground,
  Ubuntu's 16 ANSI colours (lightened per theme to ≥ 3:1 on its background; Color0 = background ×0.6),
  cursor keeps an accent. Backgrounds are OKLCH: 12 hues 30° apart × 3 tiers (rich L.31 C.105,
  deep L.235 C.085, muted L.28 C.04) plus Ubuntu, Graphite, Noir, so no two look alike (the owner
  complained when they did). No coloured foregrounds
  or bright backgrounds (the owner found them hard to read).
- `install.sh` rebuilds only when the hash of `terminal/` changes (`.source-hash` in the prefix).
- Upstream upgrade: replace `terminal/` with the new tag, then reapply `git diff ce6c5a7 -- terminal/`.

## Uninstall

```bash
rm -rf ~/.local/share/applications/io.github.yandyrohman.Codedy{,.Accounts}.desktop \
       ~/.local/share/icons/hicolor/scalable/apps/codedy.svg ~/.config/codedy
sudo systemctl disable --now codedy-status.timer
sudo rm -rf /usr/local/bin/codedy-{run,terminal,install-cli,account,accounts,pick,open} \
            /usr/local/lib/codedy /run/codedy /var/lib/codedy \
            /etc/systemd/system/codedy-status.{service,timer} \
            /etc/polkit-1/rules.d/49-codedy-status.rules
sudo systemctl daemon-reload
```
Extra accounts are in `/root/.codedy`. Confirm with the user before running any of this.
