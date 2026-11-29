#!/usr/bin/env bash
# Checks what the Claude KRunner plugin needs, explains what's missing, and offers to install it.
# Run by install.sh; can also be run on its own. Nothing is installed without a "y".
#   --yes          answer yes to every question (for scripts)
#   --check-only   only report, never ask or install
# Exit code: 0 = the plugin can run, 1 = required parts are still missing.
set -uo pipefail

assume_yes=0; check_only=0
for a in "$@"; do
    case "$a" in
        --yes) assume_yes=1 ;;
        --check-only) check_only=1 ;;
    esac
done

bold=""; dim=""; reset=""
if [[ -t 1 ]]; then bold=$'\e[1m'; dim=$'\e[2m'; reset=$'\e[0m'; fi
ok()   { echo "  ✓ $1"; }
miss() { echo "  ✗ $1"; }
note() { echo "    ${dim}$1${reset}"; }

# ask "question" default(y|n) -> returns 0 for yes
ask() {
    local q="$1" def="$2" ans hint="[y/N]"
    [[ "$def" == y ]] && hint="[Y/n]"
    (( check_only )) && return 1
    (( assume_yes )) && return 0
    if [[ ! -t 0 ]]; then [[ "$def" == y ]]; return; fi
    read -r -p "$q $hint " ans || ans=""
    ans="${ans:-$def}"
    [[ "$ans" =~ ^[Yy] ]]
}

# --- which distro family ---------------------------------------------------------
distro="unknown"; codename=""
if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    codename="${VERSION_CODENAME:-}"
    case " ${ID:-} ${ID_LIKE:-} " in
        *" arch "*) distro=arch ;;
        *" fedora "*) distro=fedora ;;
        *" ubuntu "*|*" neon "*) distro=ubuntu ;;
        *" debian "*) distro=debian ;;
    esac
fi

case "$distro" in
    arch)   install_cmd=(sudo pacman -S --needed --noconfirm)
            pkg_python="python-dbus python-gobject"; pkg_ydotool="ydotool"
            pkg_build="gcc pkgconf qt6-base kcmutils" ;;
    ubuntu|debian)
            install_cmd=(sudo apt install -y)
            pkg_python="python3-dbus python3-gi"; pkg_ydotool="ydotool"
            pkg_build="g++ pkg-config qt6-base-dev qt6-base-dev-tools libkf6kcmutils-dev libkf6config-dev libkf6coreaddons-dev" ;;
    fedora) install_cmd=(sudo dnf install -y)
            pkg_python="python3-dbus python3-gobject"; pkg_ydotool="ydotool"
            pkg_build="gcc-c++ pkgconf qt6-qtbase-devel kf6-kcmutils-devel kf6-kconfig-devel kf6-kcoreaddons-devel" ;;
    *)      install_cmd=(); pkg_python="dbus-python PyGObject"; pkg_ydotool="ydotool"
            pkg_build="a C++ compiler, pkg-config, Qt 6 and KF6 KCMUtils development files" ;;
esac
debian_backports=0
[[ "$distro" == debian && "$codename" == trixie ]] && debian_backports=1

# --- checks ----------------------------------------------------------------------
have() { command -v "$1" >/dev/null 2>&1; }

python_ok() { have python3 && python3 -c 'import dbus, gi; from gi.repository import GLib' >/dev/null 2>&1; }

build_ok() {
    have g++ && have pkg-config && pkg-config --exists Qt6Widgets || return 1
    local moc="" c
    for c in /usr/lib/qt6/moc /usr/lib/qt6/libexec/moc /usr/lib64/qt6/libexec/moc \
             /usr/lib/x86_64-linux-gnu/qt6/libexec/moc /usr/lib/aarch64-linux-gnu/qt6/libexec/moc; do
        [[ -x "$c" ]] && moc="$c"
    done
    [[ -n "$moc" ]] || return 1
    for c in /usr/include/KF6 /usr/include/x86_64-linux-gnu/KF6 /usr/include/aarch64-linux-gnu/KF6; do
        [[ -f "$c/KCMUtils/kcmodule.h" ]] && return 0
    done
    return 1
}

ydotool_socket_ok() {
    local s
    for s in "${YDOTOOL_SOCKET:-}" "${XDG_RUNTIME_DIR:-/nonexistent}/.ydotool_socket" /tmp/.ydotool_socket; do
        [[ -n "$s" && -S "$s" && -w "$s" ]] && return 0
    done
    return 1
}

claude_app_ok() {
    have xdg-mime && [[ -n "$(xdg-mime query default x-scheme-handler/claude 2>/dev/null)" ]]
}

report() {
    echo "${bold}Checking what the plugin needs…${reset}"
    if python_ok; then ok "Python 3 with dbus-python and PyGObject"
    else miss "Python 3 with dbus-python and PyGObject (required: the plugin can't run without them)"; fi

    if have ydotool; then
        if ydotool_socket_ok; then ok "ydotool, running"
        else miss "ydotool is installed but its service isn't running (Chat mode can't press Enter)"; fi
    else
        miss "ydotool (optional: without it, Chat mode fills in the prompt and you press Enter)"
    fi

    if build_ok; then ok "Build tools for the settings page"
    else miss "Build tools for the settings page (optional: without them there's no Configure button)"; fi

    if claude_app_ok; then ok "Claude desktop app"
    else miss "Claude desktop app not found (no claude:// link handler); get it from https://claude.ai/download"; fi
}

report

# --- offer to install what's missing ------------------------------------------------
pkgs=()
python_ok || pkgs+=($pkg_python)
have ydotool || (( debian_backports )) || pkgs+=($pkg_ydotool)
build_ok || pkgs+=($pkg_build)

if (( ${#pkgs[@]} )); then
    echo
    if (( ${#install_cmd[@]} )); then
        echo "To install the missing packages:"
        echo "  ${bold}${install_cmd[*]} ${pkgs[*]}${reset}"
        if ask "Install them now?" n; then
            if [[ "$distro" == ubuntu || "$distro" == debian ]]; then sudo apt update || true; fi
            "${install_cmd[@]}" "${pkgs[@]}" || echo "Installing failed; continuing with what's there."
        fi
    else
        echo "Unknown distribution. Please install: ${pkgs[*]}"
    fi
fi

if ! have ydotool && (( debian_backports )); then
    echo
    echo "On Debian 13, ydotool 1.0 comes from trixie-backports:"
    echo "  ${bold}echo \"deb http://deb.debian.org/debian trixie-backports main\" | sudo tee /etc/apt/sources.list.d/backports.list${reset}"
    echo "  ${bold}sudo apt update && sudo apt install -t trixie-backports ydotool${reset}"
    if ask "Enable trixie-backports and install ydotool now?" n; then
        echo "deb http://deb.debian.org/debian trixie-backports main" | sudo tee /etc/apt/sources.list.d/backports.list >/dev/null \
            && sudo apt update && sudo apt install -y -t trixie-backports ydotool \
            || echo "Installing ydotool failed; continuing without it."
    fi
fi

# --- start the ydotool service if it's installed but not running ------------------
if have ydotool && ! ydotool_socket_ok; then
    echo
    if [[ "$distro" == fedora ]]; then
        echo "Fedora runs ydotool as a system service that your user can't reach by default."
        echo "See \"Then start the ydotool service\" → Fedora in the README for the two commands."
    elif systemctl --user cat ydotool.service >/dev/null 2>&1; then
        echo "To start ydotool now and at every login:"
        echo "  ${bold}systemctl --user enable --now ydotool.service${reset}"
        if ask "Start it now?" y; then
            systemctl --user enable --now ydotool.service && sleep 1
            ydotool_socket_ok && ok "ydotool is running" || miss "ydotool still isn't reachable; see the README"
        fi
    else
        echo "Start the ydotool daemon (ydotoold) so the plugin can press Enter; see the README."
    fi
fi

echo
if python_ok; then
    exit 0
else
    echo "${bold}The plugin can't run without dbus-python and PyGObject.${reset}"
    echo "Install them (see above), then run ./install.sh (again)."
    exit 1
fi
