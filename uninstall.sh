#!/usr/bin/env bash
# Removes the Claude KRunner plugin for the current user.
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
pkill -f "^/usr/bin/python3 $HOME/.local/bin/krunner-claude\$" 2>/dev/null || true
rm -f "$HOME/.local/bin/krunner-claude" \
      "$HOME/.local/share/krunner/dbusplugins/plasma-runner-claude.desktop" \
      "$HOME/.local/share/dbus-1/services/org.kde.krunner_claude.service"
kcm="$(qt_plugin_dir)/kf6/krunner/kcms/kcm_krunner_claude.so"
if [[ -e "$kcm" ]]; then
    echo "Removing the settings page $kcm (needs sudo)…"
    sudo rm -f "$kcm"
fi
gdbus call --session -d org.freedesktop.DBus -o /org/freedesktop/DBus \
  -m org.freedesktop.DBus.ReloadConfig >/dev/null 2>&1 || true
kquitapp6 krunner 2>/dev/null || true
echo "Uninstalled."
