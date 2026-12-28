"""Checks catalog data files against the Beverly catalog standard. Usage: python tools/check_catalog.py <data file.lua> ...

A data file holds tables and nothing else: no functions, no Roblox calls. Per AnimationId there is one entry in one
list. Exits 1 on a problem. Needs lupa (pip install lupa)."""
import pathlib
import re
import sys

from lupa.lua54 import LuaRuntime, lua_type

SHAPES = {None, "lane", "circle", "cone", "ray", "sphere", "box", "lockon"}


def strip(text):
    text = re.sub(r"--\[(=*)\[.*?\]\1\]", "", text, flags=re.S)
    return re.sub(r'"(?:\\.|[^"\\\n])*"|--[^\n]*', lambda m: '""' if m[0][0] == '"' else "", text)


def tables(value, path):
    """every table below value whose keys are AnimationIds"""
    if lua_type(value) != "table":
        return
    keys = list(value.keys())
    if keys and all(isinstance(k, str) and re.fullmatch(r"\d{6,}", k) for k in keys):
        yield path, value
        return
    for key in keys:
        if isinstance(key, str):
            yield from tables(value[key], f"{path}.{key}")


def check(path):
    text = path.read_text(encoding="utf-8")
    problems, count = [], 0
    code = strip(text)
    if re.search(r"\bfunction\b", code):
        problems.append("contains a function, move it to the lookup file")
    if re.search(r"\b(game|workspace|require)\b\s*[:.(]", code):
        problems.append("reads the game, a data file must not")
    written = re.findall(r'^\s*\["(\d{6,})"\]\s*=', text, re.M)
    rt = LuaRuntime(unpack_returned_tuples=True)
    rt.execute('ClientCtx = {} rawset(_G, "__ClientCtxNS", ClientCtx)')
    rt.execute(text)
    seen = {}
    for name, table in tables(rt.eval("ClientCtx"), path.stem):
        overrides = name.rsplit(".", 1)[-1].endswith("TIMING")  # corrections for ids that are linked at load
        for key in table.keys():
            count += 1
            if not overrides:
                if key in seen:
                    problems.append(f"{key} is in {seen[key]} and {name}")
                seen[key] = name
            entry = table[key]
            if lua_type(entry) != "table":
                continue
            extra = entry["multiHits"]
            hits = [entry["hitAt"]] + (list(extra.values()) if extra is not None else []) if entry["hitAt"] is not None else [entry[i] for i in range(1, len(entry) + 1)]
            hits = [h for h in hits if isinstance(h, (int, float))]
            label = f"{key} ({entry['name'] or entry['src'] or entry['n']})"
            if extra is not None or entry["hitAt"] is None:
                if hits != sorted(hits):
                    problems.append(f"{label}: hit times are not in order {hits}")
            if any(h < 0 for h in hits):
                problems.append(f"{label}: negative hit time")
            if hits and isinstance(entry["len"], (int, float)) and hits[0] > entry["len"]:
                problems.append(f"{label}: first hit {hits[0]} after the end {entry['len']}")
            if entry["shape"] not in SHAPES:
                problems.append(f"{label}: unknown shape {entry['shape']}")
    for key in {k for k in written if written.count(k) > 1} if len(written) < 4000 else ():
        problems.append(f"{key} is written {written.count(key)} times in the file")
    return count, problems


def main():
    failed = False
    for path in map(pathlib.Path, sys.argv[1:]):
        count, problems = check(path)
        print(f"{path.name}: {count} ids, {len(problems)} problems")
        for line in problems:
            print("  " + line)
        failed |= bool(problems)
    sys.exit(failed or len(sys.argv) < 2)


if __name__ == "__main__":
    main()
