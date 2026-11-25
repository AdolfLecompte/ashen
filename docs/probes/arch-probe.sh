#!/usr/bin/env bash
# The shape of the shell, asserted so it cannot quietly rot. Two kinds of check:
#   · hard rules: always true, never allowed to break;
#   · ratchets: how much hand-rolled code is still out there. They may go DOWN as a
#     family is moved onto its base class and must never go UP -- lower the number
#     here in the same commit that removes the code.
set -uo pipefail
cd "$(dirname "$0")/../.."
python3 - <<'PY'
import os, re, sys
ROOT = "quickshell/.config/quickshell/ashen"
fail = 0
def ok(m):  print(f"ok   {m}")
def bad(m):
    global fail
    fail = 1; print(f"FAIL {m}")

qml = [os.path.join(d, f) for d, _, fs in os.walk(ROOT) for f in fs if f.endswith(".qml")]
text = {f: open(f).read() for f in qml}
mods = {f: t for f, t in text.items() if "/modules/" in f}

# ── Hard rules ─────────────────────────────────────────────────────────────
# Services are state and never know about the screen.
up = [f for f in text if "/services/" in f and "root:/modules" in text[f]]
ok("no service imports the UI") if not up else bad(f"services importing the UI: {up}")

# A file nothing refers to is dead weight somebody has to read and keep working.
alltxt = "\n".join(text.values())
dead = []
for f in qml:
    name = os.path.basename(f)[:-4]
    if f.endswith("/shell.qml"): continue
    outside = len(re.findall(r"\b" + re.escape(name) + r"\b", alltxt)) - len(re.findall(r"\b" + re.escape(name) + r"\b", text[f]))
    if outside == 0: dead.append(os.path.relpath(f, ROOT))
ok("no QML file is unreferenced") if not dead else bad(f"unreferenced: {dead}")

# ── Ratchets: (what, count now, ceiling) ───────────────────────────────────
def count(rx, only=None, skip=None):
    n = 0
    for f, t in mods.items():
        rel = os.path.relpath(f, ROOT)
        if only and not rel.startswith(only): continue
        if skip and rel.startswith(skip): continue
        n += len(re.findall(rx, t))
    return n

RATCHETS = [
    # Anim/ColorAnim are the one place a duration and a curve are chosen, and the
    # motion kill-switch. A raw animation skips both.
    ("raw animations (use Anim / ColorAnim)",
     count(r"\b(NumberAnimation|ColorAnimation|PropertyAnimation|SmoothedAnimation)\s*\{"), 177),
    ("durations written as a number (use a Sizes.ms* token)",
     count(r"duration:\s*[0-9]+"), 79),
    # Every text box is a TextBox; the one place its placeholder, focus ring and
    # keys are decided.
    # Everything you can point at is a Control (hover, press, growth in one place).
    ("hand-made hover areas (hoverEnabled) outside modules/ui",
     count(r"hoverEnabled", skip="modules/ui/"), 89),
    # The one left is the lock screen's password: it captures keys and draws dots.
    ("hand-made TextInput / TextField outside modules/ui",
     count(r"\b(TextInput|TextField)\s*\{", skip="modules/ui/"), 1),
]
for what, now, ceil in RATCHETS:
    ok(f"{what}: {now} (ceiling {ceil})") if now <= ceil else bad(f"{what}: {now} > ceiling {ceil}")
    if now < ceil: print(f"     (lower the ceiling to {now})")
sys.exit(fail)
PY
