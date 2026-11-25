#!/usr/bin/env bash
# Opens every panel and every Settings tab of the RUNNING shell and says what the
# log complained about. Panels and tabs only load when shown, so a broken import
# in one of them is silent until somebody opens it: run this after moving or
# renaming types. Not part of all.sh -- it needs the shell up, and it opens things
# on your screen. Never run it with the session locked.
set -uo pipefail
qs -c ashen ipc show >/dev/null 2>&1 || { echo "the shell is not running"; exit 2; }
for t in settings wallpaper launcher clipboard notifications calendar media timer volume network battery process usage usb bluetooth; do
    qs -c ashen ipc call "$t" toggle >/dev/null 2>&1; sleep 1.6
    qs -c ashen ipc call "$t" toggle >/dev/null 2>&1; sleep 0.6
done
for t in look bar desktop panels display sound input network system about; do
    qs -c ashen ipc call settings tab "$t" >/dev/null 2>&1; sleep 2.2
done
qs -c ashen ipc call settings toggle >/dev/null 2>&1; sleep 1
errs=$(timeout 5 qs -c ashen log 2>&1 | grep -iE "ERROR|unavailable|not a type|TypeError|ReferenceError|Cannot assign" | grep -v hostKey | sort -u)
if [ -z "$errs" ]; then echo "ok   every panel and tab loads"; exit 0; fi
printf '%s\n' "$errs"; exit 1
