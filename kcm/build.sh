#!/usr/bin/env bash
# Builds kcm_krunner_claude.so (the Configure page) with g++ and Qt's moc. No CMake needed.
# Usage: kcm/build.sh <output-dir>
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
out="${1:?usage: build.sh <output-dir>}"
mkdir -p "$out"

moc=""
for c in "$(qtpaths6 --query QT_HOST_LIBEXECS 2>/dev/null)/moc" /usr/lib/qt6/moc \
         /usr/lib/qt6/libexec/moc /usr/lib64/qt6/libexec/moc \
         /usr/lib/x86_64-linux-gnu/qt6/libexec/moc /usr/lib/aarch64-linux-gnu/qt6/libexec/moc; do
    [[ -x "$c" ]] && { moc="$c"; break; }
done
[[ -n "$moc" ]] || { echo "moc (Qt 6) not found" >&2; exit 1; }

kf6=""
for c in /usr/include/KF6 /usr/include/x86_64-linux-gnu/KF6 /usr/include/aarch64-linux-gnu/KF6; do
    [[ -f "$c/KCMUtils/kcmodule.h" ]] && { kf6="$c"; break; }
done
[[ -n "$kf6" ]] || { echo "KF6 KCMUtils headers not found (install the KCMUtils development package)" >&2; exit 1; }

incs=(-I"$out" -I"$src" $(pkg-config --cflags-only-I Qt6Widgets)
      -I"$kf6" -I"$kf6/KCMUtils" -I"$kf6/KCMUtilsCore" -I"$kf6/KCoreAddons"
      -I"$kf6/KConfigCore" -I"$kf6/KConfig")

# moc needs the include paths too, to expand K_PLUGIN_CLASS_WITH_JSON into plugin metadata
"$moc" "${incs[@]}" -DQT_PLUGIN "$src/kcm_krunner_claude.cpp" -o "$out/kcm_krunner_claude.moc"
g++ -std=c++17 -O2 -fPIC -shared -DQT_PLUGIN -DQT_NO_DEBUG -o "$out/kcm_krunner_claude.so" \
    "$src/kcm_krunner_claude.cpp" "${incs[@]}" $(pkg-config --cflags-only-other Qt6Widgets) \
    $(pkg-config --libs Qt6Widgets) -lKF6KCMUtils -lKF6KCMUtilsCore -lKF6CoreAddons -lKF6ConfigCore
echo "$out/kcm_krunner_claude.so"
