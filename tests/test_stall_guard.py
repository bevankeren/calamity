"""The boss farm's stall guard with a made-up clock: when it steps in, and when it keeps out of the way.
Usage: python tests/test_stall_guard.py"""
import pathlib

from lupa.lua54 import LuaRuntime

text = (pathlib.Path(__file__).parent.parent / "src" / "09_automation_engine.lua").read_text(encoding="utf-8")
body = text[text.index("	local function stepStallGuard("):text.index("	local function stepBossFarm(")].replace("local function stepStallGuard", "function stepStallGuard")


def fresh(hop=True):
    rt = LuaRuntime()
    rt.execute("""
    table.clear = function(t) for k in pairs(t) do t[k] = nil end end
    raid, fight, unstuck, logged, sustainState = false, nil, 0, 0, {}
    RaidHelper = { isActive = function() return raid end }
    LocalPlayer = { GetAttribute = function() return fight end }
    bossState, targetBlacklist = { opener = {}, last = {} }, { x = 1 }
    GameAdapter = { unstick = function() unstuck = unstuck + 1 end }
    Guards = { versionHop = function(v) return "hop " .. v end }
    Automation = { status = "Fighting Reaper Mantis" }
    ClientCtx = { Diag = { log = function() logged = logged + 1 end } }
    S = { farm = { bossHopVersion = 1339 } }
    """)
    rt.globals().S.farm.bossHop = hop
    rt.execute(body)
    return rt.globals()


g = fresh()
assert g.stepStallGuard(0, True) is None and g.stepStallGuard(149, True) is None
assert g.stepStallGuard(151, True) == "hop 1339" and g.bossState.opener is None and g.unstuck == 1 and g.targetBlacklist.x is None
assert g.stepStallGuard(152, True) == "hop 1339" and g.unstuck == 1 and g.logged == 1, "cleans up once, keeps trying to leave"
g.bossState.wonAt, g.bossState.stalled = 153, None  # a win
assert g.stepStallGuard(200, True) is None
g = fresh()
g.stepStallGuard(0, True)
g.fight = "Jogo"
assert g.stepStallGuard(200, True) is None and g.sustainState.giveUpAt is None, "never out of a running boss fight"
assert g.stepStallGuard(241, True) is None and g.sustainState.giveUpAt == 241, "but one that lasts 4 minutes is stuck"
g.fight = None
assert g.stepStallGuard(201, False) is None and g.stepStallGuard(202, True) is None, "switching the farm off starts the clock over"
g = fresh(hop=False)
g.stepStallGuard(0, True)
assert g.stepStallGuard(151, True) is None and g.unstuck == 1 and g.stepStallGuard(200, True) is None, "without Auto Hop it only lets go"
g = fresh()
g.stepStallGuard(0, True)
g.bossState.remnantAt = 148
assert g.stepStallGuard(152, True) is None and g.stepStallGuard(159, True) == "hop 1339", "an unopened remnant comes first"

# five wins in a row that never became "the last boss": every opened remnant starts the clock over, once
remnant = text[text.index("	local function findRemnant("):text.index("	-- One that won't open within 10 s")].replace("local function", "function")
remnant = remnant.replace(text[text.index("		-- \"Slain\" also marks a boss"):text.index("		local remnant, prompt, at, dist, taken = findRemnant(")], "") + " end"
rt = LuaRuntime()
rt.execute("""
LocalPlayer, bossState = { UserId = 7 }, { losses = { maki = 1, toji = 1 }, beaten = {}, refusedKey = "maki" }
bodies = {} CollectionService = { GetTagged = function() return bodies end }
function findFirstEnabledPrompt() end
function open() bodies[#bodies + 1] = { GetAttribute = function(_, k) return k == "Took_7" or nil end } end
""" + remnant.replace("myHrp.Position", "nil"))
r = rt.globals()
r.stepRemnant(None, None, 0, 10)
assert r.bossState.wonAt is None
r.open()
r.stepRemnant(None, None, 0, 20)
assert r.bossState.wonAt == 20 and r.bossState.losses.maki is None and r.bossState.losses.toji == 1
r.stepRemnant(None, None, 0, 30)
assert r.bossState.wonAt == 20, "it still lies there: the same win"
print("OK: stall guard")
