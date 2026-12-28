"""Turns diagnostics files into parry findings.
Usage: python tools/analyze_diag.py <file or folder> ... [--script "Link Start"] [--json fixes.json]

"catalog fixes" comes from the hit samples: how far into the attacker's clip we were hit or parried, and where we stood
seen from it. --json writes the same with every number behind it, to hand to whoever edits the catalog."""
import collections
import json
import pathlib
import sys


def load(paths):
    for root in map(pathlib.Path, paths):
        for path in sorted(root.rglob("*.json")) if root.is_dir() else [root]:
            try:
                data = json.loads(path.read_text(encoding="utf-8"))
            except (ValueError, OSError) as error:
                print(f"skipped {path.name}: {error}", file=sys.stderr)
                continue
            if isinstance(data, dict) and "events" in data:
                yield data


def analyze(batches):
    report = {"moves": collections.defaultdict(collections.Counter), "elapsed": collections.defaultdict(list),
              "untimed": collections.Counter(), "unexplained": collections.Counter(), "causes": collections.Counter(),
              "outcomes": collections.Counter(), "errors": collections.Counter(), "users": set(), "fps": [], "rtt": [],
              "deaths": 0, "lost_events": 0, "defense": collections.defaultdict(collections.Counter),
              "clips": {}, "samples": collections.defaultdict(list), "clears": collections.defaultdict(list), "cuts": collections.Counter(), "unclear": collections.Counter()}
    moves, causes = report["moves"], report["causes"]
    seen_parts = set()
    for batch in batches:
        header = batch["header"]
        part = (header.get("session"), header.get("part"))
        if part[0] is not None and part in seen_parts:
            continue  # the same batch sent twice, or a partial copy of one that arrived whole
        seen_parts.add(part)
        report["users"].add(header["user"]["id"])
        report["lost_events"] += batch.get("dropped", 0) + batch.get("suppressed", 0)
        presses, ends = {}, {}
        for event in batch["events"]:
            if event.get("e") == "swing_end":
                ends[event.get("sid")] = event.get("outcome")
        for event in batch["events"]:
            kind = event.get("e")
            if kind == "env":
                report["fps"].append(event.get("fps", 0))
                report["rtt"].append(event.get("combatRtt") or 0)
            elif kind == "swing" and not event.get("hit"):
                report["untimed"][(event.get("id"), event.get("name"))] += 1
            elif kind == "swing_end":
                report["outcomes"][event.get("outcome")] += 1
            elif kind == "error":
                report["errors"][(header.get("version"), event.get("where"), event.get("text"))] += 1
            elif kind == "decide":
                moves[event.get("name")][event.get("act")] += 1
                if event.get("press") is not None:
                    presses[event["press"]] = event
            elif kind == "result":
                press = presses.get(event.get("press"))
                name = press.get("name") if press else "(no press matched)"
                moves[name]["result " + str(event.get("kind"))] += 1
                if event.get("kind") == "Parry" and event.get("elapsed") is not None:
                    report["elapsed"][name].append(event["elapsed"])
                if event.get("kind") == "Hit" and press:
                    if press.get("angle", 0) > 140:
                        causes["hit from behind the guard"] += 1
                    elif press.get("left", 1) - press.get("rtt", 0) < 0.04:
                        causes["pressed too late"] += 1
                    else:
                        causes["hit although pressed in time"] += 1
            elif kind in ("damage", "death"):
                report["deaths"] += kind == "death"
                suspects = event.get("suspects") or []
                if suspects:
                    first = suspects[0]
                    if not first.get("answered"):
                        causes["not answered: " + str(first.get("blocked") or ends.get(first.get("sid"), "unknown"))] += 1
                elif (event.get("me") or {}).get("hunger") == 0:
                    causes["no tracked attack, starving"] += 1
                else:
                    playing = event.get("playing") or []
                    causes["no tracked attack, " + ("something was playing" if playing else "nothing playing")] += 1
                    for track in playing:
                        report["unexplained"][(track.get("id"), track.get("name"))] += 1
            elif kind == "defense":  # scripts that keep their own parry log send its records as they are
                report["defense"][event.get("attack") or event.get("src") or "?"][str(event.get("ev") or event.get("kind"))] += 1
            elif kind == "clip":
                report["clips"][event.get("id")] = event
            elif kind == "sample":
                add_sample(report, event, header)
            elif kind == "clear":
                report["clears"][event.get("id")].append(event)
            elif kind == "cut":
                report["cuts"][event.get("id")] += 1
            elif kind == "miss":
                causes[str(event.get("cause"))] += 1
            elif kind == "skip":
                causes["skipped: " + str(event.get("note"))] += 1
            elif kind == "press_failed":
                causes["press refused: " + str(event.get("why"))] += 1
    return report


def add_sample(report, event, header):
    """Only a moment with one attacker playing one attack says for sure which clip hit us."""
    found = []
    for foe in event.get("attackers") or []:
        if foe.get("attacking"):
            clips = foe.get("clips") or []
            real = [c for c in clips if c.get("known") != "NON_THREATS"] or clips
            found += [(foe, clip) for clip in real]
    if len(found) != 1:
        report["unclear"][f"{event.get('outcome')}: " + ("no attack clip near" if not found else "several at once")] += 1
        return
    foe, clip = found[0]
    report["samples"][clip["id"]].append({
        "outcome": event.get("outcome"), "at": clip.get("at") or 0, "len": clip.get("len"), "known": clip.get("known"), "who": foe.get("who"),
        "dist": foe.get("dist") or 0, "ahead": foe.get("ahead") or 0, "side": abs(foe.get("side") or 0), "up": foe.get("up") or 0,
        "trail": clip.get("trail") or {}, "state": foe.get("state") or {}, "press": event.get("sincePress"), "facing": foe.get("facing") or 0,
        "scale": foe.get("scale"), "ping": event.get("ping"), "version": header.get("version"), "place": header.get("placeVersion"),
    })


def quantile(values, part):
    ordered = sorted(values)
    return ordered[min(int(part * len(ordered)), len(ordered) - 1)] if ordered else 0.0


def groups(times, gap=0.12):
    """the separate hits of one clip"""
    out = []
    for t in sorted(times):
        if out and t - out[-1][-1] <= gap:
            out[-1].append(t)
        else:
            out.append([t])
    return out


def phase(sample):
    """the boss phase, or whatever the game calls it"""
    state = {k: v for k, v in sample["state"].items() if k != "hp"}
    return ", ".join(f"{k}={v}" for k, v in sorted(state.items()))


def behaviour(fix, seen, hits, cleared, cuts, reach):
    """what is about the script or the enemy's behaviour, not about a number in the catalog"""
    late = [s for s in hits if isinstance(s["trail"].get("entered"), (int, float)) and 0 <= s["at"] - s["trail"]["entered"] < 0.2]
    far = [s for s in hits if reach and (s["trail"].get("cast") or {}).get("dist", 0) > reach + 2]
    behind = [s for s in hits if s["facing"] > 90]
    held = [s for s in seen if (s["trail"].get("held") or 0) > 0.1]
    fix["behaviour"] = {"lateEntry": len(late), "outOfRangeAtCast": len(far), "attackerBehindUs": len(behind), "held": len(held), "cutBeforeHit": cuts,
                        "passedInside": sum(bool(c.get("inside")) for c in cleared), "passedOutside": sum(c.get("inside") is False for c in cleared)}
    if len(late) > 1:
        fix["advice"].append(f"{len(late)} of {len(hits)} hits: we entered the hitbox less than 0.2 s before it landed, predict the way in instead of checking the range at the cast")
    elif len(far) > 1:
        fix["advice"].append(f"{len(far)} of {len(hits)} hits: out of range at the cast, in range at the hit, keep the attack tracked")
    if len(behind) > 1:
        fix["advice"].append(f"{len(behind)} of {len(hits)} hits came from behind, turn before the guard")
    if held:
        fix["advice"].append(f"held in {len(held)} of {len(seen)}: up to {max(s['trail']['held'] for s in held):.2f} s, time it by clip position, not by seconds since the cast")
    if cuts > 1:
        fix["advice"].append(f"stopped before its hit {cuts} times: a feint, wait for it to pass")
    speeds = collections.defaultdict(list)
    for s in seen:
        if s["trail"].get("fast"):
            speeds[phase(s)].append(s["trail"]["fast"])
    fix["speeds"] = {name or "no phase": round(quantile(v, 0.5), 2) for name, v in speeds.items()}
    if len(speeds) > 1 and max(fix["speeds"].values()) - min(fix["speeds"].values()) > 0.1:
        fix["advice"].append("speed changes with the phase: " + ", ".join(f"{k} {v}x" for k, v in fix["speeds"].items()))
    # untouched although inside, and we did not guard or dodge
    idle = [c for c in cleared if c.get("inside") and c.get("sincePress", 99) > 1]  # absent: never pressed
    if len(idle) >= 6 and len(idle) > 2 * len(hits):
        fix["advice"].append(f"passed {len(idle)} times inside its hitbox without touching us (closest {min(c['dist'] for c in idle):.1f} studs, hits {len(hits)}): hitbox may be too large, or it was aimed at someone else")


def catalog_fixes(samples, clips, clears, cuts):
    fixes = []
    for clip_id in [*samples, *(i for i in clears if i not in samples)]:
        seen, cleared = samples.get(clip_id, []), clears.get(clip_id, [])
        known = next((s["known"] for s in reversed(seen) if s["known"]), None) or clips.get(clip_id, {}).get("known")
        entry = known if isinstance(known, dict) else {}
        more = entry.get("multiHits") or []
        listed = [t for t in [entry.get("hitAt"), *(more if isinstance(more, list) else more.values())] if isinstance(t, (int, float))]
        hits = [s for s in seen if s["outcome"] == "hit"]
        fix = {"id": clip_id, "name": entry.get("name") or clips.get(clip_id, {}).get("name"), "who": (seen or cleared)[-1].get("who"), "samples": len(seen),
               "outcomes": dict(collections.Counter(s["outcome"] for s in seen)), "length": seen[-1]["len"] if seen else None, "catalog": known, "measured": [], "advice": []}
        if known is None:
            fix["advice"].append("not in the catalog, add it")
        elif isinstance(known, str) and len(hits) > 1:
            fix["advice"].append(f"listed in {known}, but it hit us {len(hits)} times")
        for group in groups([s["at"] for s in seen]):
            middle, spread = quantile(group, 0.5), quantile(group, 0.9) - quantile(group, 0.1)
            nearest = min(listed, key=lambda t: abs(t - middle), default=None)
            fix["measured"].append({"hitAt": round(middle, 3), "n": len(group), "spread": round(spread, 3), "catalog": nearest})
            if len(group) < 4 or spread > 0.12:
                continue  # too few or too uneven to act on
            if nearest is not None and 0.04 < abs(middle - nearest) <= 0.25:
                fix["advice"].append(f"hit time {nearest} -> {middle:.3f} (n={len(group)}, spread {spread:.3f})")
            elif listed and abs(middle - nearest) > 0.25:
                fix["advice"].append(f"a hit is missing at {middle:.3f} (n={len(group)})")
        if hits:
            box = fix["hitbox"] = {"n": len(hits), "ahead": round(quantile([s["ahead"] for s in hits], 0.95), 1), "side": round(quantile([s["side"] for s in hits], 0.95), 1),
                                   "dist": round(quantile([s["dist"] for s in hits], 0.95), 1)}
            if len(hits) >= 4:
                if isinstance(entry.get("reach"), (int, float)) and box["dist"] > entry["reach"] + 1:
                    fix["advice"].append(f"hit us from {box['dist']} studs, reach is {entry['reach']} (n={len(hits)})")
                if isinstance(entry.get("width"), (int, float)) and entry.get("shape") in (None, "lane", "box") and 2 * box["side"] > entry["width"] + 1:
                    fix["advice"].append(f"hit us {box['side']} studs to the side, width is {entry['width']} (n={len(hits)})")
        behaviour(fix, seen, hits, cleared, cuts.get(clip_id, 0), entry.get("reach"))
        fixes.append(fix)
    return sorted(fixes, key=lambda f: (-len(f["advice"]), -f["samples"]))


def mean(values):
    return sum(values) / len(values) if values else 0.0


def table(title, counter, show=str, limit=20):
    if counter:
        print("\n" + title)
        for key, count in counter.most_common(limit):
            print(f"  {count:4d}  {show(key)}")


def option(args, name):
    if name not in args:
        return None
    at = args.index(name)
    value = args[at + 1]
    del args[at:at + 2]
    return value


def main(paths):
    script, out = option(paths, "--script"), option(paths, "--json")
    r = analyze(b for b in load(paths) if script is None or b["header"].get("script") == script)
    fixes = catalog_fixes(r["samples"], r["clips"], r["clears"], r["cuts"])
    print(f"users {len(r['users'])}, fps {mean(r['fps']):.0f}, combat rtt {mean(r['rtt']) * 1000:.0f} ms, "
          f"deaths {r['deaths']}, events lost {r['lost_events']}")
    print("\nper attack (parried / blocked / hit, mean guard age of parries)")
    for name, seen in sorted(r["moves"].items(), key=lambda item: -item[1]["result Hit"]):
        print(f"  {name}: {seen['result Parry']} / {seen['result Block']} / {seen['result Hit']}"
              f", {mean(r['elapsed'][name]) * 1000:.0f} ms, late {seen['late']}")
    for name, seen in sorted(r["defense"].items(), key=lambda item: -sum(item[1].values()))[:40]:
        print(f"  {name}: " + ", ".join(f"{ev} {n}" for ev, n in seen.most_common()))
    advised = [f for f in fixes if f["advice"]]
    print(f"\ncatalog fixes ({len(advised)} of {len(fixes)} clips seen)")
    for fix in advised[:60]:
        print(f"  {fix['id']}  {fix['name'] or '?'}  ({fix['who']}, {fix['samples']} samples)")
        for line in fix["advice"]:
            print(f"      {line}")
    table("samples that name no single attack", r["unclear"])
    if out:
        pathlib.Path(out).write_text(json.dumps(fixes, indent=1), encoding="utf-8")
        print(f"\nwrote {len(fixes)} clips to {out}")
    table("why hits landed", r["causes"])
    table("how swings ended", r["outcomes"])
    pair = lambda key: f"{key[0]}  {key[1]}"
    table("attacks with no timing (add these to the catalog)", r["untimed"], pair)
    table("playing when unexplained damage came", r["unexplained"], pair)
    table("script errors (version, module, message)", r["errors"], lambda key: " | ".join(map(str, key)))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
