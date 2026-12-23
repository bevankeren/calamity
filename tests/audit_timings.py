"""Recorded enemy skills vs the catalog: seconds from each packet phase to the first contact on anyone.

Usage: python -I tests/audit_timings.py <folder with calrec_*.txt>
"""
import glob, re, statistics as st, sys

ROOT = re.sub(r"[\\/]tests[\\/][^\\/]*$", "", __file__)
CAT = open(ROOT + "/src/04_replicator_catalog.lua", encoding="utf-8").read()
SKIP = ("Combat/Hits", "Combat/KnockBack", "Combat/Swing", "Combat/Feint", "Combat/Parry", "Movement/")
rows = {}
for f in glob.glob(sys.argv[1] + "/calrec_*.txt"):
    ev = [l.rstrip("\n").split("\t") for l in open(f, encoding="utf-8", errors="replace") if l[0] != "#"]
    vps = [(float(e[0]), e[2]) for e in ev if len(e) > 2 and e[1] == "VP"]
    for i, (t, s) in enumerate(vps):
        c = re.search(r"\bCharacter=([\w-]+)", s)
        if not c or c[1] == "ME" or "Victim=" in s or s.startswith(SKIP):
            continue
        key, idx = s.split(" ")[0], re.search(r"\bIndex=(\w+)", s)
        hit = again = None
        for t2, s2 in vps[i + 1:i + 600]:
            if t2 - t > 2.5:
                break
            if s2.startswith("Combat/Hits") and "Attacker=" + c[1] in s2 or s2.startswith(key + " ") and "Character=" + c[1] in s2 and "Victim=" in s2:
                hit = t2 - t
                break
        rows.setdefault((key, idx[1] if idx else "-"), []).append(hit)
for (key, idx), v in sorted(rows.items()):
    h = sorted(x for x in v if x is not None)
    if len(h) < 2:
        continue
    block = re.search(r'\["(?:Abilities/|Weapons/)?' + re.escape(key) + r'"\] = \{(.*?)\n\t\t\},', CAT, re.S)
    line = block and re.search(r"\n\s*\[?\"?" + idx + r"\"?\]?\s*= (\{.*)", block[1])
    want = "not in catalog" if not block else (line[1][:95] if line else "(no such phase)")
    print(f"{key:32}{idx:9} thrown {len(v):3} hit {len(h):3}  p10 {h[len(h)//10]:.2f} med {st.median(h):.2f} p90 {h[int(.9*(len(h)-1))]:.2f} | {want}")
