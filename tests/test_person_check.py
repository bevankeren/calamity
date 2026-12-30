"""The game's "Still there?" check: the farm waits, the player is called, and the hub never answers it."""
import pathlib
import re

from lupa.lua54 import LuaRuntime

root = pathlib.Path(__file__).parent.parent
files = {p.name: p.read_text(encoding="utf-8").replace("\r\n", "\n") for p in (root / "src").glob("*.lua")}
guards = files["08_overlay_guards.lua"]
at = guards.index("	local askedAt = nil\n")
rt = LuaRuntime()
rt.execute("""
NOW, notes, hooks, OPEN = 0, 0, 0, false
os = { clock = function() return NOW end }
ClientCtx = { notify = function() notes = notes + 1 end, sendWebhook = function() hooks = hooks + 1 end }
LocalPlayer = { FindFirstChildOfClass = function() return { FindFirstChild = function(_, n) return OPEN and n == "StillThere" and {} or nil end } end }
""" + guards[at:guards.index("\n	end\n", at) + 6])
g = rt.globals()
check = g.ClientCtx.PersonCheck
assert not check() and g.notes == 0
g.OPEN = True
for g.NOW in (1, 2, 20):
    assert check()
assert g.notes == 1 and g.hooks == 1, "one call, not one per frame"
g.NOW = 40
assert check() and g.notes == 2 and g.hooks == 1, "again while nobody comes, but one webhook is enough"
g.OPEN = False
assert not check()
g.OPEN, g.NOW = True, 41
assert check() and g.notes == 3 and g.hooks == 2

for name, code in files.items():
    code = re.sub(r"--[^\n]*", "", code)
    assert not re.search(r"StillThere[^\n]*(FireServer|Activated|firesignal|Remotes)", code), name
    assert not re.search(r"KeyCode\.F[678]\b", code), name
engine = files["09_automation_engine.lua"]
assert "if ClientCtx.PersonCheck() and not Movement.isLocalInCombat(myChar) then" in engine
assert engine.index("missionState.liftedAt = now + prHold") < engine.index("now - (missionState.liftedAt or 0) > 2.5")
print("OK: person check")
