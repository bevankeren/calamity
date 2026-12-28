"""Rules that came out of the users' logs of 28 Dec 2026: when a parry is worth spending and how early it goes out.
Usage: python tests/test_parry_rules.py"""
import pathlib
import re

from lupa.lua54 import LuaRuntime

SRC = pathlib.Path(__file__).parent.parent / "src"
engine = (SRC / "06_parry_engine.lua").read_text(encoding="utf-8")
clips = (SRC / "03_anim_catalog.lua").read_text(encoding="utf-8")
learning = (SRC / "05b_hit_learning.lua").read_text(encoding="utf-8")
rt = LuaRuntime()
rt.execute('S = { parry = {} } AC_LIMITS = { guard = { baseParryWindowSec = 0.25 } } ParryEngine = {} '
           'math.clamp = function(v, a, b) return math.max(a, math.min(b, v)) end')
start = engine.index("	function ParryEngine.computeTriggerWindows(")
rt.execute(engine[start:engine.index("	-- Compute wall-clock remaining time for an AnimationTrack")])
g = rt.globals()
table = rt.table_from


def act(threat, **state):
    found = g.ParryEngine.chooseAction(table(threat), table(dict(ok=True, canBlock=True, canDodge=True, posture=0, **state)), table({}), 0.1, 0.25)
    return found if isinstance(found, tuple) else (found, None)


assert act({}, canParry=True)[0] == "Parry"
assert act({"lowYield": True}, canParry=True) == (None, "rarely lands"), "never the parry for a swing that rarely lands"
assert act({"lowYield": True}, canParry=False)[0] == "Block", "a guard costs nothing while the parry recharges"
assert act({"lowYield": True, "resp": "dodge"}, canParry=True)[0] == "Dodge"
for ping in (40, 150, 300, 420):
    early = g.ParryEngine.computeTriggerWindows(0.25, ping, table({}), False, 0)[0] * 1000 - ping
    assert 60 <= early <= 160, f"{ping} ms: the press arrives {early:.0f} ms early"

hit_times = learning[learning.index("	function HitLearn.hitTimes("):learning.index("	function HitLearn.reach(")]
rt.execute("HitLearn, MAX_SHIFT, learned = {}, 0.18, { m1 = { 0.37, 0.75 } } " + hit_times)
once = g.HitLearn.hitTimes("m1", table([0.35]), True)
assert list(once.values()) == [0.37], "an M1 hits once"
assert list(g.HitLearn.hitTimes("m1", table([0.35])).values()) == [0.37, 0.75], "other moves may learn a second hit"
assert "pos > track.Length - 0.04" in learning, "the last frame of a finished clip is no hit time"

roots = engine[engine.index('elseif sp == "plants_roots" then'):engine.index('elseif sp == "plants_buds" then')]
assert roots.count("spawnTimedThreat(") == 1 and "nearest" in roots, "one answer for Hanami's roots"
row = re.search(r'src = "Curse_FlyHead:Bite"[^\n]*', clips)[0]
assert "maxUp = 4" in row and "above > maxUp" in engine
print("OK: parry rules")
