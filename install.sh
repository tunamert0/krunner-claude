#!/usr/bin/env bash
# Installs the Claude KRunner plugin for the current user.
# The optional Configure page (a small compiled module) is installed system-wide with sudo,
# because Plasma only looks for settings modules in the system Qt plugin folder.
# Options: --no-settings (skip the settings page), --no-deps-check (skip the requirement check),
#          --yes (install missing requirements without asking).
set -euo pipefail
qt_plugin_dir() {
    local d
    for q in qtpaths6 /usr/lib/qt6/bin/qtpaths6 /usr/lib/qt6/bin/qtpaths qmake6 /usr/lib/qt6/bin/qmake; do
        d="$("$q" -query QT_INSTALL_PLUGINS 2>/dev/null || true)"
        [[ -z "$d" ]] && d="$("$q" --query QT_INSTALL_PLUGINS 2>/dev/null || true)"
        [[ -n "$d" && -d "$d" ]] && { echo "$d"; return; }
    done
    for d in /usr/lib/qt6/plugins /usr/lib64/qt6/plugins /usr/lib/x86_64-linux-gnu/qt6/plugins /usr/lib/aarch64-linux-gnu/qt6/plugins; do
        [[ -d "$d" ]] && { echo "$d"; return; }
    done
    echo /usr/lib/qt6/plugins
}
here="$(cd "$(dirname "$0")" && pwd)"
bin="$HOME/.local/bin/krunner-claude"
settings=1; deps_check=1; deps_args=()
for a in "$@"; do
    case "$a" in
        --no-settings) settings=0 ;;
        --no-deps-check) deps_check=0 ;;
        --yes) deps_args+=(--yes) ;;
    esac
done

# --- requirements: explain what's missing and offer to install it ---
if (( deps_check )); then
    "$here/check-deps.sh" "${deps_args[@]}" || exit 1
    echo "Installing the plugin…"
fi

install -Dm755 "$here/krunner-claude" "$bin"

# --- Configure page (System Settings > Plasma Search > Claude > Configure) ---
config_line=""
if (( settings )); then
    build="$(mktemp -d)"
    trap 'rm -rf "$build"' EXIT
    if "$here/kcm/build.sh" "$build" >/dev/null; then
        plugdir="$(qt_plugin_dir)"
        target="$plugdir/kf6/krunner/kcms/kcm_krunner_claude.so"
        if cmp -s "$build/kcm_krunner_claude.so" "$target" 2>/dev/null; then
            echo "Settings page already up to date."
        else
            echo "Installing the settings page to $target (needs sudo)…"
            sudo install -Dm755 "$build/kcm_krunner_claude.so" "$target"
        fi
        config_line="X-KDE-ConfigModule=kf6/krunner/kcms/kcm_krunner_claude"
    else
        echo "Couldn't build the settings page (see above); installing without the Configure button."
        echo "Settings can still be edited by hand in ~/.config/krunner-clauderc."
    fi
fi

install -Dm644 /dev/stdin "$HOME/.local/share/krunner/dbusplugins/plasma-runner-claude.desktop" <<EOF
[Desktop Entry]
Name=Claude
Comment=Send a prompt to the Claude app (cl, clo, cls, clh)
X-KDE-PluginInfo-Version=1.2.1
Icon=claude-desktop
X-KDE-ServiceTypes=Plasma/Runner
Type=Service
X-KDE-PluginInfo-Name=krunner_claude
X-KDE-PluginInfo-EnabledByDefault=true
X-Plasma-API=DBus
X-Plasma-DBusRunner-Service=org.kde.krunner_claude
X-Plasma-DBusRunner-Path=/runner
X-Plasma-Request-Actions-Once=true
X-Plasma-Runner-Syntaxes=clo :q:,cls :q:,clh :q:,cl :q:
$config_line
EOF

install -Dm644 /dev/stdin "$HOME/.local/share/dbus-1/services/org.kde.krunner_claude.service" <<EOF
[D-BUS Service]
Name=org.kde.krunner_claude
Exec=$bin
EOF

# make the session bus see the new activatable service
gdbus call --session -d org.freedesktop.DBus -o /org/freedesktop/DBus \
  -m org.freedesktop.DBus.ReloadConfig >/dev/null 2>&1 || true

# restart the runner and krunner so they pick up the new version
pkill -f "python3? $bin\$" 2>/dev/null || true
kquitapp6 krunner 2>/dev/null || true
echo "Installed. Open KRunner and type: cl write a short poem"
