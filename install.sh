#!/bin/bash
# Install Codedy from this source tree (and clean up Teman Ngoding / Claude Buddy installs).
# Run as the desktop user:        ./install.sh
# or as root for a given user:   sudo TARGET_USER=yandi ./install.sh
# System parts (/usr/local, systemd, polkit) are installed through sudo.
set -euo pipefail

cd "$(dirname "$0")"
APP_ID=io.github.yandyrohman.Codedy
OLD_APP_ID=io.github.yandyrohman.TemanNgoding.Terminal

if [ "$(id -u)" -eq 0 ]; then
    TARGET_USER="${TARGET_USER:-${SUDO_USER:-}}"
    if [ -z "$TARGET_USER" ] || [ "$TARGET_USER" = root ]; then
        echo "As root, name the desktop user: TARGET_USER=name ./install.sh" >&2
        exit 1
    fi
    SUDO=""
    TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
    TARGET_UID="$(id -u "$TARGET_USER")"
    as_user() {
        runuser -u "$TARGET_USER" -- env HOME="$TARGET_HOME" \
            XDG_RUNTIME_DIR="/run/user/$TARGET_UID" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$TARGET_UID/bus" "$@"
    }
else
    TARGET_USER="$USER"
    TARGET_HOME="$HOME"
    SUDO="sudo"
    as_user() { "$@"; }
fi

# Install stdin to a destination (without /dev/stdin, which `install` cannot always read)
install_stdin() {
    local tmp
    tmp="$(mktemp)"
    cat > "$tmp"
    $SUDO install -m "$1" "$tmp" "$2"
    rm -f "$tmp"
}

echo "==> Remove Teman Ngoding / Claude Buddy (if present)"
for uuid in teman-ngoding@yandi claude-buddy@yandi; do
    as_user gnome-extensions disable "$uuid" 2>/dev/null || true
    as_user rm -rf "$TARGET_HOME/.local/share/gnome-shell/extensions/$uuid"
done
as_user rm -rf "$TARGET_HOME/.local/share/applications/$OLD_APP_ID.desktop" \
    "$TARGET_HOME/.local/share/applications/teman-ngoding.desktop" \
    "$TARGET_HOME/.local/share/applications/io.claude.buddy.desktop" \
    "$TARGET_HOME/.local/share/icons/hicolor/scalable/apps/teman-ngoding.svg" \
    "$TARGET_HOME/.local/share/icons/hicolor/scalable/apps/claude-buddy.svg" \
    "$TARGET_HOME/.config/teman-ngoding.json" "$TARGET_HOME/.config/claude-buddy.json" \
    "$TARGET_HOME/.cache/teman-ngoding-was-off"
for timer in teman-ngoding-status.timer claude-buddy-status.timer; do
    if [ -e "/etc/systemd/system/$timer" ]; then
        $SUDO systemctl disable --now "$timer" 2>/dev/null || true
    fi
done
$SUDO rm -rf /usr/local/bin/teman-ngoding-{launch,status,switch,run,terminal,install-cli} \
    /usr/local/bin/claude-buddy-{launch,status,switch} /usr/local/bin/claude-sudo \
    /usr/local/lib/claude-buddy /run/teman-ngoding /run/claude-buddy \
    /etc/systemd/system/teman-ngoding-status.{service,timer} \
    /etc/systemd/system/claude-buddy-status.{service,timer} \
    /etc/polkit-1/rules.d/49-teman-ngoding-status.rules /etc/polkit-1/rules.d/49-claude-buddy-status.rules

echo "==> User files"
APPS="$TARGET_HOME/.local/share/applications"
as_user mkdir -p "$APPS" "$TARGET_HOME/.local/share/icons/hicolor/scalable/apps"
# The main desktop file is named after the terminal's app id, so CLI windows and the
# icon pinned in the dock count as the same app.
as_user cp "desktop/$APP_ID.desktop" "desktop/$APP_ID.Accounts.desktop" "$APPS/"
as_user update-desktop-database -q "$APPS" 2>/dev/null || true
favs="$(as_user gsettings get org.gnome.shell favorite-apps 2>/dev/null || true)"
if [[ "$favs" == *"'$OLD_APP_ID.desktop'"* ]]; then
    as_user gsettings set org.gnome.shell favorite-apps "${favs//\'$OLD_APP_ID.desktop\'/\'$APP_ID.desktop\'}"
fi
as_user cp icons/codedy.svg "$TARGET_HOME/.local/share/icons/hicolor/scalable/apps/"
as_user gtk-update-icon-cache -q -t "$TARGET_HOME/.local/share/icons/hicolor" 2>/dev/null || true
# Terminal settings (font, palette, shortcuts) move to the new settings path once
old_settings="$(as_user dconf dump /io/github/yandyrohman/TemanNgoding/Terminal/ 2>/dev/null || true)"
new_settings="$(as_user dconf dump /io/github/yandyrohman/Codedy/ 2>/dev/null || true)"
if [ -n "$old_settings" ] && [ -z "$new_settings" ]; then
    printf '%s\n' "$old_settings" | as_user dconf load /io/github/yandyrohman/Codedy/ || true
fi
# The Copilot key (Shift+Super+F23; GNOME sees XF86TouchpadOff) opens Codedy unless it is already open
KB_PATH=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/codedy/
KB_SCHEMA=org.gnome.settings-daemon.plugins.media-keys.custom-keybinding
kbs="$(as_user gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings 2>/dev/null || true)"
if [ -n "$kbs" ] && [[ "$kbs" != *"'$KB_PATH'"* ]]; then
    case "$kbs" in
        *'[]') kbs="['$KB_PATH']" ;;
        *) kbs="${kbs%]}, '$KB_PATH']" ;;
    esac
    as_user gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings "$kbs" || true
fi
as_user gsettings set "$KB_SCHEMA:$KB_PATH" name 'Codedy' 2>/dev/null || true
as_user gsettings set "$KB_SCHEMA:$KB_PATH" command '/usr/local/bin/codedy-open' 2>/dev/null || true
as_user gsettings set "$KB_SCHEMA:$KB_PATH" binding '<Shift><Super>XF86TouchpadOff' 2>/dev/null || true

echo "==> System files (${SUDO:-root})"
$SUDO install -m 755 bin/codedy-run bin/codedy-terminal bin/codedy-install-cli \
    bin/codedy-account bin/codedy-accounts bin/codedy-pick bin/codedy-open /usr/local/bin/
$SUDO install -d -m 755 /usr/local/lib/codedy/bin
# These scripts name the desktop user; use the one installing
sed "s|:-yandi}|:-$TARGET_USER}|" lib/open-in-user-chrome \
    | install_stdin 755 /usr/local/lib/codedy/open-in-user-chrome
sed "s|:-yandi}|:-$TARGET_USER}|" lib/link-user-chrome \
    | install_stdin 755 /usr/local/lib/codedy/link-user-chrome
for name in sensible-browser www-browser x-www-browser xdg-open google-chrome google-chrome-stable; do
    $SUDO ln -sf ../open-in-user-chrome "/usr/local/lib/codedy/bin/$name"
done
$SUDO install -m 644 systemd/codedy-status.service systemd/codedy-status.timer /etc/systemd/system/
sed "s|subject.user == \"yandi\"|subject.user == \"$TARGET_USER\"|" polkit/49-codedy-status.rules \
    | install_stdin 644 /etc/polkit-1/rules.d/49-codedy-status.rules

$SUDO systemctl daemon-reload
$SUDO systemctl enable --now codedy-status.timer
$SUDO systemctl start codedy-status.service || true

echo "==> AI CLIs for root (latest versions)"
# Claude Code, Antigravity, Codex, OpenCode. Installed ones are skipped;
# UPDATE_CLIS=1 ./install.sh updates them all, SKIP_CLIS=1 skips this step.
if [ "${SKIP_CLIS:-0}" = 1 ]; then
    echo "   Skipped (SKIP_CLIS=1)."
else
    cli_args=()
    [ "${UPDATE_CLIS:-0}" = 1 ] && cli_args+=(--update)
    $SUDO /usr/local/bin/codedy-install-cli "${cli_args[@]}" \
        || echo "   Some CLIs are not installed yet; Codedy offers them again when opened." >&2
fi

echo "==> Codedy terminal (Ptyxis with a CLI + account picker, per-tab theme and title)"
# Built from terminal/ and installed apart from the system Ptyxis (own app id and settings).
# Skipped when the source has not changed since the last build.
TERM_PREFIX=/usr/local/lib/codedy/terminal
TERM_HASH="$(find terminal -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1)"
if [ -x "$TERM_PREFIX/bin/ptyxis" ] && [ "$(cat "$TERM_PREFIX/.source-hash" 2>/dev/null)" = "$TERM_HASH" ]; then
    echo "   Up to date, skipped."
else
    TERM_PKGS=(meson ninja-build gcc pkg-config gettext desktop-file-utils appstream
               libgtk-4-dev libadwaita-1-dev libjson-glib-dev libvte-2.91-gtk4-dev libportal-gtk4-dev)
    if ! { command -v meson && command -v ninja && pkg-config --exists gtk4 libadwaita-1 json-glib-1.0 vte-2.91-gtk4; } >/dev/null 2>&1; then
        if command -v apt-get >/dev/null; then
            echo "   Installing build dependencies: ${TERM_PKGS[*]}"
            $SUDO apt-get install -y "${TERM_PKGS[@]}" || true
        else
            echo "   Building the terminal needs meson, ninja and GTK4/libadwaita/VTE-GTK4/json-glib headers." >&2
        fi
    fi
    TERM_BUILD="$(mktemp -d)"
    if meson setup "$TERM_BUILD" terminal --prefix="$TERM_PREFIX" --buildtype=release \
            -Dapp-id="$APP_ID" -Dgschema-id="$APP_ID" \
            -Dgschema-path=/io/github/yandyrohman/Codedy/ >/dev/null \
        && nice ninja -C "$TERM_BUILD" -j4 >/dev/null \
        && $SUDO meson install -C "$TERM_BUILD" --no-rebuild --quiet >/dev/null; then
        echo "$TERM_HASH" | install_stdin 644 "$TERM_PREFIX/.source-hash"
        echo "   Installed to $TERM_PREFIX"
    else
        echo "   Could not build the terminal; Codedy uses the system Ptyxis for now." >&2
    fi
    rm -rf "$TERM_BUILD"
fi
# The old Teman Ngoding terminal build goes once Codedy has its own
if [ -x "$TERM_PREFIX/bin/ptyxis" ]; then
    $SUDO rm -rf /usr/local/lib/teman-ngoding
fi

echo "Done! Open Codedy from the app grid."
