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

# ui is the lowest layer of the shell: it may know services and nothing above it.
ui_up = [os.path.relpath(f, ROOT) for f, t in text.items()
         if "/modules/ui/" in f and re.search(r'import "root:/modules', t)]
ok("ui imports nothing but services") if not ui_up else bad(f"ui importing modules: {ui_up}")

# Every type of our own that a file uses has to be reachable from that file's
# imports. A move that misses one fails here, not the first time somebody opens
# the panel that uses it (panels and Settings tabs only load when shown).
defs = {}
for f in qml:
    defs.setdefault(os.path.basename(f)[:-4], set()).add(os.path.relpath(os.path.dirname(f), ROOT))
for d, _, fs in os.walk(ROOT):
    if "qmldir" in fs:
        for line in open(os.path.join(d, "qmldir")):
            m = re.match(r'^(?:singleton\s+)?(\w+)\s+[\d.]+\s+(\S+)$', line.strip())
            if m: defs.setdefault(m.group(1), set()).add(os.path.relpath(d, ROOT))
unresolved = []
for f in qml:
    s_ = text[f]
    body = re.sub(r'//[^\n]*', '', s_)
    body = re.sub(r'/\*.*?\*/', '', body, flags=re.S)
    here = os.path.relpath(os.path.dirname(f), ROOT)
    unq = {here}; alias = {}
    for m in re.finditer(r'^import\s+"root:/([^"]+)"(?:\s+as\s+(\w+))?', s_, re.M):
        path = m.group(1).rstrip("/")
        if m.group(2): alias[m.group(2)] = path
        else: unq.add(path)
    local = set(re.findall(r"\bcomponent\s+(\w+)\s*:", body))
    rel = os.path.relpath(f, ROOT)
    for m in re.finditer(r"\b([A-Z]\w*)\.([A-Z]\w*)\b", body):
        a, t = m.group(1), m.group(2)
        if a in alias and t in defs and alias[a] not in defs[t]:
            unresolved.append(f"{rel}: {a}.{t}")
    for m in re.finditer(r"(?<![\w.])([A-Z]\w*)\s*\{", body):
        t = m.group(1)
        if t in defs and t not in local and not (defs[t] & unq):
            unresolved.append(f"{rel}: {t}")
unresolved = sorted(set(unresolved))
ok("every type a file uses is reachable from its imports") if not unresolved else bad(f"unresolved types: {unresolved[:6]}")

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
    # Anim/ColorAnim/Glide are the one place a duration and a curve are chosen, and
    # the motion kill-switch. A raw animation skips both. What is left on purpose:
    # the base classes themselves, infinite loops (a caret, a marquee: at zero
    # duration they would spin), Bezier curves, and the lock screen, which is
    # converted by hand with someone there to lock and unlock it.
    ("raw animations (use Anim / ColorAnim)",
     count(r"\b(NumberAnimation|ColorAnimation|PropertyAnimation|SmoothedAnimation)\s*\{"), 38),
    ("durations written as a number (use a Sizes.ms* token)",
     count(r"duration:\s*[0-9]+"), 34),
    # Every text box is a TextBox; the one place its placeholder, focus ring and
    # keys are decided.
    # Everything you can point at is a Control (hover, press, growth in one place).
    ("hand-made hover areas (hoverEnabled) outside modules/ui",
     count(r"hoverEnabled", skip="modules/ui/"), 85),
    # The one left is the lock screen's password: it captures keys and draws dots.
    ("hand-made TextInput / TextField outside modules/ui",
     count(r"\b(TextInput|TextField)\s*\{", skip="modules/ui/"), 1),
]
for what, now, ceil in RATCHETS:
    ok(f"{what}: {now} (ceiling {ceil})") if now <= ceil else bad(f"{what}: {now} > ceiling {ceil}")
    if now < ceil: print(f"     (lower the ceiling to {now})")
sys.exit(fail)
PY
