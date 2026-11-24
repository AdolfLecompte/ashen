#!/usr/bin/env bash
# The UI face ships with the shell. A fresh install must not depend on a font
# package for it: the family is asked for by name and a miss is a generic fallback.
set -uo pipefail
cd "$(dirname "$0")/../.."
fail=0
say() { printf '%-4s %s\n' "$1" "$2"; }
ok()  { say ok "$1"; }
bad() { say FAIL "$1"; fail=1; }

DIR=quickshell/.config/quickshell/ashen/fonts
SIZES=quickshell/.config/quickshell/ashen/services/Sizes.qml
PREFS=quickshell/.config/quickshell/ashen/services/Prefs.qml

# file, licence, family the picker asks for
while IFS='|' read -r ttf lic fam; do
    [ -s "$DIR/$ttf" ] && ok "$ttf is there" || bad "$ttf MISSING"
    # A TrueType font starts 00 01 00 00; anything else is a failed download.
    [ "$(head -c4 "$DIR/$ttf" 2>/dev/null | od -An -tx1 | tr -d ' \n')" = 00010000 ] \
        && ok "$ttf is a TrueType file" || bad "$ttf is not a TrueType file"
    grep -q "SIL Open Font License" "$DIR/$lic" 2>/dev/null \
        && ok "$lic travels with it" || bad "$lic MISSING or not the OFL"
    grep -q "FontLoader { source: Quickshell.shellPath(\"fonts/$ttf\") }" "$SIZES" \
        && ok "$ttf is loaded by Sizes" || bad "$ttf is not loaded by Sizes"
done <<'LIST'
Geist-Variable.ttf|OFL-Geist.txt|Geist
Manrope-Variable.ttf|OFL-Manrope.txt|Manrope
PlusJakartaSans-Variable.ttf|OFL-PlusJakartaSans.txt|Plus Jakarta Sans
LIST

# The default has to be one of the three that ship.
def="$(sed -n 's/.*property string uiFont: "\([^"]*\)".*/\1/p' "$PREFS" | head -1)"
case "$def" in Geist|Manrope|"Plus Jakarta Sans") ok "default face ($def) ships with the shell" ;;
                *) bad "default face '$def' does not ship" ;; esac

# The package copies the whole shell folder, so the fonts go with it.
grep -q 'cp -r quickshell/.config/quickshell/ashen' PKGBUILD \
    && ok "PKGBUILD copies the shell folder, fonts included" || bad "PKGBUILD no longer copies the shell folder"

exit $fail
