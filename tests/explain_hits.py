"""Lists every hit we took in a live duel with the state the server had us in.

Usage: python explain_hits.py <save name> [executor workspace]
Reads calrec_<name>.txt (live_recorder.lua). For each hit: attack and its age, seconds since our last
press, which of our states were active, cooldowns, and whether we faced the attacker.
"""
import re
import sys

name = sys.argv[1]
root = sys.argv[2] if len(sys.argv) > 2 else "."
last, state, cds = {}, {}, {}
press = held = row = None
counts = {}
for line in open(f"{root}/calrec_{name}.txt", encoding="utf-8", errors="replace"):
    p = line.rstrip("\n").split("\t")
    if line.startswith("#") or len(p) < 3:
        continue
    t, kind = float(p[0]), p[1]
    if kind == "ANIM" and p[4] != "NT":
        last[p[2]] = (t, p[4], p[9])
    elif kind == "PRESS":
        held = p[2] == "1"
        press = t if held else press
    elif kind == "BEH":
        state[p[2]] = p[3] == "1" and t
    elif kind == "CD":
        cds[p[2]] = p[3] == "1"
    elif kind == "GEO":
        # logged right after its packet: where we stood from the attacker, and the angle it came from for us
        if row and p[4] == "ME":
            print(row, f"at=({p[5]},{p[7]}) angle={p[8]}")
        row = None
    elif kind == "VP" and "Character=ME" in p[2] and re.match(r"Combat/(Hits|Parry|PerfectDodge) ", p[2]):
        if row:
            print(row)
        row, what = None, p[2].split()[0][7:]
        typ = re.search(r"Type=(\S+)", p[2])
        what = typ.group(1) if typ else what
        counts[what] = counts.get(what, 0) + 1
        if what in ("Parry", "PerfectDodge", "BluntBlock", "SlashBlock"):
            continue
        who = re.search(r"(?:Attacker|Enemy)=(\S+)", p[2])
        a = who and last.get(who.group(1))
        on = [f"{k}+{t - v:.2f}" for k, v in state.items() if v]
        row = (f"{t:.3f} {what:10} {a and f'{a[1]} age {t - a[0]:.2f} startdist {a[2]}'} press+{press and round(t - press, 3)} "
              f"{'held' if held else ''} on={on} cd={[k for k, v in cds.items() if v]}")
print(counts)
