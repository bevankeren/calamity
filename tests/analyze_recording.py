"""Measures real hit times from recordings made by live_recorder.lua.

Usage: python analyze_recording.py calrec_a.txt [calrec_b.txt ...] [--json out.json]

Every Combat/Hits or Combat/Parry packet names attacker and victim, so each hit is matched to the
attack animation that attacker started last. Prints, per animation: number of hits, median and
spread of the time from animation start to hit, and the distance to the victim when it is us.
"""
import collections
import json
import re
import statistics
import sys

MAX_AGE = 2.5  # seconds between an animation and its hit


def read(path):
    for line in open(path, encoding="utf-8", errors="replace"):
        parts = line.rstrip("\n").split("\t")
        if not line.startswith("#") and len(parts) > 2:
            yield float(parts[0]), parts[1], parts[2:]


def field(text, name):
    m = re.search(r"(?:^| )" + name + r"=(\S+)", text)
    return m and m.group(1)


def collect(paths):
    hits = collections.defaultdict(list)
    names, plays = {}, collections.Counter()
    for path in paths:
        last = {}
        for t, kind, rest in read(path):
            if kind == "ANIM":
                who, anim, name = rest[0], rest[1], rest[2]
                if name == "NT":
                    continue
                names[anim] = name
                plays[anim] += 1
                last[who] = dict(t=t, anim=anim, length=float(rest[3]), speed=float(rest[4]),
                                 rel=tuple(map(float, rest[6:9])), seen=0)
            elif kind == "VP":
                text = rest[0]
                if text.startswith("Combat/Hits "):
                    attacker, victim = field(text, "Attacker"), field(text, "Character")
                elif text.startswith("Combat/Parry "):
                    attacker, victim = field(text, "Enemy"), field(text, "Character")
                else:
                    continue
                a = last.get(attacker)
                if a and 0 < t - a["t"] <= MAX_AGE:
                    if a.get("lastHit") and t - a["lastHit"] < 0.05:
                        continue  # one swing hitting several victims
                    a["seen"] += 1
                    a["lastHit"] = t
                    hits[a["anim"]].append(dict(dt=t - a["t"], n=a["seen"], speed=a["speed"], victim=victim, rel=a["rel"], by=attacker))
    return hits, names, plays


def main():
    args = sys.argv[1:]
    out = None
    if "--json" in args:
        i = args.index("--json")
        out = args[i + 1]
        del args[i:i + 2]
    hits, names, plays = collect(args)
    rows = []
    for anim, hs in hits.items():
        first = [h["dt"] for h in hs if h["n"] == 1]
        if first:
            rows.append((len(first), anim, names[anim], statistics.median(first), min(first), max(first),
                         collections.Counter(h["n"] for h in hs), statistics.median(h["speed"] for h in hs)))
    for n, anim, name, med, lo, hi, order, speed in sorted(rows, reverse=True):
        print(f"{name:42} {anim:>16} plays={plays[anim]:3} hits={n:3} first={med:.3f} [{lo:.3f}..{hi:.3f}] speed={speed:.2f} order={dict(order)}")
    if out:
        json.dump(hits, open(out, "w"))


if __name__ == "__main__":
    main()
