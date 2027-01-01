"""The game's "Still there?" check: with S.guard.autoStill off the farm waits and the player is called;
with it on the hub answers the wanted label through Titan.Remotes.StillThere itself."""
import pathlib
import re

from lupa.lua54 import LuaRuntime

root = pathlib.Path(__file__).parent.parent
files = {p.name: p.read_text(encoding="utf-8").replace("\r\n", "\n") for p in (root / "src").glob("*.lua")}
guards = files["08_overlay_guards.lua"]
at = guards.index("	local askedAt = nil\n")
block = guards[at:guards.index("\tlocal Lighting", at)]
rt = LuaRuntime()
rt.execute("""
NOW, notes, hooks, OPEN = 0, 0, 0, false
S = { guard = { autoStill = false } }
isAliveEpoch = function() return true end
regConn = function(c) return c end
tasks = {}
task = { delay = function(d, fn) table.insert(tasks, { at = NOW + d, fn = fn }) end }
os = { clock = function() return NOW end }
fired = {}
local eventConns = {}
local remote = {
	IsA = function(_, c) return c == "RemoteEvent" end,
	OnClientEvent = { Connect = function(_, fn)
		table.insert(eventConns, fn)
		return { Disconnect = function() end }
	end },
	FireServer = function(_, v) table.insert(fired, v) end,
}
function BROADCAST(lookup, text)
	for _, fn in ipairs(eventConns) do fn(lookup, text) end
end
ReplicatedStorage = { FindFirstChild = function(_, n)
	if n ~= "Titan" then return nil end
	return { FindFirstChild = function(_, n2)
		if n2 ~= "Remotes" then return nil end
		return { FindFirstChild = function(_, n3)
			if n3 ~= "StillThere" then return nil end
			return remote
		end }
	end }
end }
local words = { Name = "Words", Text = "Press Alpha to keep earning EXP and yen.",
	IsA = function(_, c) return c == "TextLabel" end }
local gui = { Name = "StillThere", GetDescendants = function() return { words } end }
ClientCtx = { notify = function() notes = notes + 1 end, sendWebhook = function() hooks = hooks + 1 end }
LocalPlayer = { FindFirstChildOfClass = function()
	return { FindFirstChild = function(_, n) return OPEN and n == "StillThere" and gui or nil end }
end }
""" + block)
g = rt.globals()
check = g.ClientCtx.PersonCheck


def fired():
    return rt.eval("fired")


def run_due():
    rt.execute(f"NOW = {g.NOW} + 2")
    rt.execute("for i = #tasks, 1, -1 do local t = tasks[i] if t.at <= NOW then table.remove(tasks, i) t.fn() end end")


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
assert len(g.fired) == 0, "auto answer is off by default"

g.S.guard.autoStill = True
g.OPEN = True
g.NOW = 100
rt.globals().BROADCAST(rt.eval('{ [1] = "Beta", [2] = "Alpha", [3] = "Gamma" }'), "Alpha")
assert len(fired()) == 0, "waits a human pause before firing"
run_due()
assert len(fired()) == 1 and fired()[1] == "Alpha"
assert not check(), "farm keeps running while the check is answered automatically"

for name, code in files.items():
    code = re.sub(r"--[^\n]*", "", code)
    if name != "08_overlay_guards.lua":
        assert not re.search(r"StillThere[^\n]*(FireServer|Activated|firesignal|Remotes)", code), name
    assert not re.search(r"KeyCode\.F[678]\b", code), name
engine = files["09_automation_engine.lua"]
assert "if ClientCtx.PersonCheck() and not Movement.isLocalInCombat(myChar) then" in engine
assert engine.index("missionState.liftedAt = now + prHold") < engine.index("now - (missionState.liftedAt or 0) > 2.5")
print("OK: person check")
