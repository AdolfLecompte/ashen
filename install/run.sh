#!/usr/bin/env bash
# Ashen — the installer.
#
# Called by install/boot.sh after the clone, and usable on its own from a
# checkout. Running it again is how Ashen updates.
#
# NOT `set -e`: the whole point is that a package that fails does not end the
# run. Failures are collected and reported, never thrown.
set -uo pipefail

ASHEN_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASHEN_LOG="${ASHEN_LOG:-$HOME/.cache/ashen-install.log}"
ASHEN_DRY=0
for a in "$@"; do
    case "$a" in
        --dry-run) ASHEN_DRY=1 ;;
        -h|--help) echo "usage: run.sh [--dry-run]"; exit 0 ;;
    esac
done
export ASHEN_REPO ASHEN_LOG ASHEN_DRY

# shellcheck source=/dev/null
source "$ASHEN_REPO/install/lib/tui.sh"
# shellcheck source=/dev/null
source "$ASHEN_REPO/install/lib/logo.sh"
# shellcheck source=/dev/null
source "$ASHEN_REPO/install/lib/pkgs.sh"
# shellcheck source=/dev/null
source "$ASHEN_REPO/install/lib/dots.sh"
# shellcheck source=/dev/null
source "$ASHEN_REPO/install/lib/sddm.sh"
# shellcheck source=/dev/null
source "$ASHEN_REPO/install/lib/choices.sh"

# A dry run touches nothing at all -- not even its own log, which is still a
# file appearing in a home that asked for a rehearsal.
if [ "$ASHEN_DRY" -eq 1 ]; then
    ASHEN_LOG=/dev/null
else
    mkdir -p "$(dirname "$ASHEN_LOG")"
    : >"$ASHEN_LOG"
fi

# The five things this does, named up front. Drawn once and rewritten in place
# (lib/tui.sh); on a pipe or a dry run the same calls print plain headings.
TUI_PKG_STEP=0

command -v pacman >/dev/null || {
    echo "ashen: not an Arch-based system (no pacman)." >&2
    exit 1
}

# Root once, refreshed in the background: a per-package prompt would ask 50 times.
if [ "$ASHEN_DRY" -eq 0 ]; then
    sudo -v || { echo "ashen: need sudo to install packages." >&2; exit 1; }
    while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
fi

# Only a terminal is borrowed: on a pipe the escapes are just noise in a log.
[ "$ASHEN_DRY" -eq 0 ] && [ -t 1 ] && _tui_open

# The mark first, not only at the end: what you are installing should be on the
# screen while it installs, and a curl into bash has shown nothing until now.
printf '\n'
if [ -t 1 ]; then ashen_logo_tinted; else ashen_logo; fi
printf '\n'

# Asked before anything installs, so the rest runs unattended.
choices_ask

tui_steps "packages" "dotfiles" "login screen" "services" "folders"

tui_step 0 run
pkgs_sync
pkgs_drop_pulseaudio
pkgs_swap_qt6ct
pkgs_install "sudo pacman -S" "${PKGS_OFFICIAL[@]}"

# base-devel and git are in place now, which is what building a helper needs.
tui_note 0 "AUR helper"
pkgs_bootstrap_helper
if helper=$(pkgs_aur_helper); then
    pkgs_retry_from_aur "$helper"
    pkgs_install "$helper" "${PKGS_AUR[@]}"
elif [ "$ASHEN_DRY" -eq 1 ]; then
    printf '  would install from the AUR: %s\n' "${PKGS_AUR[*]}"
else
    tui_say "${C_BAD}✗${RESET} no AUR helper and yay-bin could not be built; skipped: ${PKGS_AUR[*]}"
fi

# A step that went wrong says so: every step used to end on a tick.
tui_note 0 "${#PKG_OK[@]} new · ${#PKG_HAVE[@]} there · ${#PKG_FAILED[@]} failed"
if [ "${#PKG_FAILED[@]}" -eq 0 ]; then tui_step 0 ok; else tui_step 0 bad; fi
tui_step 1 run
ok=1
tui_run dots_place || ok=0
tui_run choices_apply || ok=0
if [ "$ok" -eq 1 ]; then tui_step 1 ok; else tui_step 1 bad; fi
tui_step 2 run
if tui_run sddm_install; then tui_step 2 ok; else tui_step 2 bad; fi
tui_step 3 run
ok=1
tui_run pkgs_services || ok=0
tui_run pkgs_video_group || ok=0
if [ "$ok" -eq 1 ]; then tui_step 3 ok; else tui_step 3 bad; fi
tui_step 4 run
# Named, not guessed: whatever the system locale calls the user's folders, the
# wallpaper picker and the screenshot keybind look here.
for d in "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots" "$HOME/Videos"; do
    if [ "$ASHEN_DRY" -eq 1 ]; then printf '  would create   %s\n' "$d"
    else mkdir -p "$d"; fi
done

tui_step 4 ok

pkgs_report

# The mark is drawn ONCE, at the top, where it stays on screen for the whole
# install. Printing it again at the end was the same logo twice on one screen.
# Reboot, not "log out": this install changed the LOGIN SCREEN, enabled three
# system services and put the user in the video group. A logout shows none of
# that, and a first run that looks half-applied is how somebody concludes it
# failed. The welcome card comes up on its own the first time the shell starts.
printf '\n       %sreboot%s, and Ashen greets you at the login screen\n\n' "$BOLD" "$RESET"

# The UI face (Geist) ships inside the shell folder, so the dotfiles step is what
# installs it, on a first run and on an update alike. Said out loud if it did not land.
if [ "$ASHEN_DRY" -eq 0 ] && [ ! -s "$HOME/.config/quickshell/ashen/fonts/Geist-Variable.ttf" ]; then
    printf '       %s✗%s the Geist font is missing from the shell folder; see %s\n\n' "$C_BAD" "$RESET" "$ASHEN_LOG"
fi

# Asked, never assumed: rebooting ends the session the user is reading this in.
# A no still restarts a running shell, so an update shows the new font and look now.
if [ "$ASHEN_DRY" -eq 0 ]; then
    if tui_confirm "Reboot now?"; then
        systemctl reboot
    elif pgrep -x quickshell >/dev/null; then
        "$ASHEN_REPO/scripts/ashen" restart >/dev/null 2>&1 \
            && printf '       shell restarted\n\n' \
            || printf '       could not restart the shell; run: ashen restart\n\n'
    fi
fi
