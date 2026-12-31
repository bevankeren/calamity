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
    found = g.ParryEngine.chooseAction(table(threat), table({"ok": True, "canBlock": True, "canDodge": True, "posture": 0, **state}), table({}), 0.1, 0.25)
    return found if isinstance(found, tuple) else (found, None)


assert act({}, canParry=True)[0] == "Parry"
assert act({"lowYield": True}, canParry=True) == (None, "rarely lands"), "never the parry for a swing that rarely lands"
assert act({"lowYield": True}, canParry=False)[0] == "Block", "a guard costs nothing while the parry recharges"
assert act({"lowYield": True, "resp": "dodge"}, canParry=True)[0] == "Dodge"
assert act({"resp": "block"}, canParry=True)[0] == "Block", "never parried in the logs: only guard"
assert act({"resp": "block"}, canParry=True, posture=95)[0] == "Dodge", "no guard left for it"
assert act({"resp": "block", "unparryable": True}, canParry=True)[0] == "Dodge"
assert act({}, canParry=True, guardRefused="ReversalRedState")[0] == "Dodge", "the server ignores a guard mid-technique"
dry = rt.table_from(dict(ok=True, canBlock=True, canDodge=False, canParry=True, posture=0, guardRefused="PunchCharge"))
assert "Parry" in (g.ParryEngine.chooseAction(table({}), dry, table({}), 0.1, 0.25) or ()), "no dash left: the guard goes up after the technique"
only = rt.table_from(dict(ok=True, canBlock=True, canDodge=True, canParry=True, posture=0, guardRefused="PunchCharge"))
assert "Parry" in (g.ParryEngine.chooseAction(table({}), only, table({"mode": "Parry Only"}), 0.1, 0.25) or ()), "Parry Only never dashes"

# which states refuse a guard, and letting go of a key the player holds himself
adapter = (SRC / "02_game_adapters.lua").read_text(encoding="utf-8")
rt.execute("""GameAdapter = { heldActions = { Charge = true } } sent = {} down = {}
function allowPacketNow() return true end
GameAdapter.VirtualKeys = { IsDown = function(k) return down[k] == true end, Press = function(k, on) sent[#sent + 1] = "key " .. k .. tostring(on) end }
GameAdapter.EntityPacket = { Input = { Fire = function(_, k, on) sent[#sent + 1] = "packet " .. k .. tostring(on) end } }
function body(...) local names = {} for _, n in ipairs({ ... }) do names[n] = {} end
	return { GetAllBehaviors = function() return names end, GetBehavior = function(_, n) return names[n] end } end
""" + adapter[adapter.index("	function GameAdapter.castingState("):adapter.index("	-- What we are doing, by the game's own names")])
refused = lambda *names: g.GameAdapter.guardRefused(g.body(*names))
assert refused("ReversalRedState", "Aiming") == "ReversalRedState" and refused("PunchCharge") == "PunchCharge"
assert refused("CriticalState", "Critical") == "CriticalState"
for free in (("ReversedCursedState",), ("SprintState",), ("CriticalState",), ("ChargingCE",), ()):
    assert refused(*free) is None, free
g.GameAdapter.letGo("Charge")
rt.execute("down.Crouch = true")
g.GameAdapter.letGo("Crouch")
assert list(g.sent.values()) == ["packet Chargefalse", "key Crouchfalse"], "our own key and the player's key"
assert g.GameAdapter.heldActions.Charge is None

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
# the first punch of a boss fight: pressed so that it lands 0.03 s after the prompt, whatever the ping, and corrected by what happened
auto = (SRC / "09_automation_engine.lua").read_text(encoding="utf-8")
assert "local pressAfter = grabbing and lands - 0.11 or lands - 0.03 + (InstaKill.punchShift[weapon] or 0)" in auto
rt.execute("""InstaKill = { punchShift = {} } ClientCtx = { getPingMs = function() return 80 end }
boss = { GetAttribute = function() return nil end } free, held = { Anchored = false }, { Anchored = true }
""" + auto[auto.index("	function InstaKill.watchFirstPunch("):auto.index("	local function stepInstaKill(")])
def punch(*frames, lands=0.33):
    rt.execute(f'InstaKill.punch = {{ weapon = "Tanto", at = 0, lands = {lands} }}')
    for at, body, hp in frames:
        g.InstaKill.watchFirstPunch(g.boss, g[body], hp, 100, False, at)
    return g.InstaKill.punchShift.Tanto or 0
assert abs(punch((0.40, "free", 100), (0.43, "free", 98))) < 1e-9, "on time: leave it"
assert punch((0.40, "free", 100), (0.60, "free", 98)) == 0.02, "late: press the prompt later, at most this much"
assert abs(punch((0.40, "free", 100), (1.00, "free", 98))) < 1e-9, "missed, the second punch hit: 0.02 s earlier"
assert g.InstaKill.punch is None

# an arena boss: walk up, swing so that the punch lands 0.08 s after the usual release, learn the real one
rt.execute("""
V = {} V.__index = function(v, k) if k == "Magnitude" then return math.sqrt(v.X ^ 2 + v.Y ^ 2 + v.Z ^ 2) end if k == "Unit" then return v end end
V.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__mul = function(a, b) if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
Vector3 = { new = function(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V) end } Vector3.zero = Vector3.new(0, 0, 0)
CFrame = { lookAt = function(at) return at end }
hold, bossHeld, swings = true, true, {}
Enum = { CameraType = { Custom = 1, Scriptable = 2 } } camera = { CameraType = 1 } Workspace = { CurrentCamera = camera }
LocalPlayer = { GetAttribute = function(_, k) if k == "BossHold" then return hold end return "Jogo" end }
me = { Parent = { GetAttribute = function() return "Tanto" end } }
GameAdapter = { getLocalCharacter = function() return me.Parent, me end, strikeAt = function() swings[#swings + 1] = clock end }
jogo = { GetAttribute = function(_, k) if k == "Boss" then return "Jogo" end return bossHeld end }
body = { Anchored = true, Position = Vector3.new(0, 0, 0), CFrame = { LookVector = Vector3.new(0, 0, -1), Position = Vector3.new(0, 0, 0) } }
hum, this = { Health = 1388 }, {}
function bossWord(s) return (tostring(s or ""):lower():gsub("[^%a]", "")) end
""" + auto[auto.index("	InstaKill.heldFor = {"):auto.index("	function InstaKill.armBoss(m)")])
rt.execute("""InstaKill.firstPunch = function() return 0.333 end
InstaKill.grabTill, InstaKill.grabReady, InstaKill.grab, InstaKill.method = 0, function() end, function() return false end, function() return "Punch" end
InstaKill.isSteady = function() return true end
InstaKill.ownsGrab, S = function() return false end, { farm = { instaKill = true, instaKillMethod = "Auto" } }
ClientCtx.getPingMs = ClientCtx.getPingMs or function() return 0 end
for i = 0, 100 do clock = i / 100
	if clock >= 0.6 then hold, bossHeld, body.Anchored = false, false, false end
	InstaKill.stepArena(this, jogo, hum, body, 1388, clock)
end""")
swings = list(g.swings.values())
assert abs(swings[0] - 0.19) < 0.02, f"held 0.5 s, seen after 0.40 s: swing at 0.18, was {swings[0]}"
assert abs(g.InstaKill.heldFor.jogo - 0.55) < 1e-6, "half way to what it was"
assert g.me.CFrame.Z == -3, "right in front of it"
# with a grab: no punch, and one press, after the arena had time to load
rt.execute("""presses, swings, hold, bossHeld, body.Anchored, this = {}, {}, true, true, true, {}
ClientCtx.getPingMs = function() return 100 end
InstaKill.ownsGrab, InstaKill.method = function() return true end, function() return "Auto" end
InstaKill.grabReady = function(now) return now >= (nextAt or 0) and "Hook Shot" or nil end
InstaKill.grab = function(_, _, now, again) presses[#presses + 1] = now nextAt = now + (again or 1.5) InstaKill.grabTill = now + 0.7 return true end
for i = 0, 150 do clock = i / 100
	if clock >= 0.2 then camera.CameraType = 2 end if clock >= 1.2 then hold, bossHeld, body.Anchored, camera.CameraType = false, false, false, 1 end
	InstaKill.stepArena(this, jogo, hum, body, 1388, clock)
end""")
presses = list(g.presses.values())
assert len(g.swings) == 0, "a punch only gets in the way of the grab"
assert abs(presses[0] - 0.9) < 0.011 and len(presses) == 1, f"once, 0.9 s after the hold began: {presses}"
rt.execute("""ends, hold = {}, true InstaKill.sceneKnobs = {} InstaKill.scenePress, InstaKill.sceneFrom, InstaKill.grabAt = nil, nil, nil
nextAt = 0
for i = 0, 100 do local now = i / 100
	if i == 35 then InstaKill.scenePress, InstaKill.grabAt = now, now end
	if i == 45 then InstaKill.grabAt = nil end
	InstaKill.steerScene(now) if InstaKill.sceneKnobs.EndEarly == 99 then ends[#ends + 1] = now end
end hold = false InstaKill.steerScene(2) between = InstaKill.sceneKnobs.EndEarly
hold, InstaKill.scenePress, InstaKill.method = true, nil, function() return "Punch" end InstaKill.steerScene(3) punch = InstaKill.sceneKnobs.EndEarly
InstaKill.method = function() return "Auto" end""")
assert abs(list(g.ends.values())[0] - 0.45) < 0.011, "the scene ends 0.1 s after the press"
assert g.between == 0.05 and g.punch == 99, "it waits for the grab, and without one it ends at once"

rt.execute("""presses, swings, hold, bossHeld, body.Anchored, camera.CameraType, this, nextAt = {}, {}, true, true, true, 1, {}, 99 InstaKill.grabTill = 0
InstaKill.ARENAS.jogo = "shielded"
for i = 0, 100 do clock = i / 100
	if clock >= 0.6 then hold, bossHeld, body.Anchored = false, false, false end
	InstaKill.stepArena(this, jogo, hum, body, 1388, clock)
end InstaKill.ARENAS.jogo = "scene" """)
assert abs(g.InstaKill.grabNext - (0.6 + 3.63 - 0.1)) < 0.02 and len(g.swings) > 0, "Naoya: punch now, the grab once he can be held"
rt.execute("""hold, bossHeld, body.Anchored, camera.CameraType, this, nextAt = true, true, true, 2, {}, 0
InstaKill.bossSpot = { LookVector = Vector3.new(1, 0, 0), Position = Vector3.new(67, 0, 0) }
InstaKill.grab = function(_, at) aimed = aimed or at.X return true end
InstaKill.stepArena(this, jogo, hum, body, 1388, 0) InstaKill.stepArena(this, jogo, hum, body, 1388, 0.95) during = me.CFrame.X
hold, bossHeld, body.Anchored = false, false, false InstaKill.stepArena(this, jogo, hum, body, 1388, 1.0) after = me.CFrame.X InstaKill.bossSpot = nil""")
assert g.aimed == 67 and g.during == 70 and g.after == 0, "the boss's real place during the scene, its body after that"
assert g.InstaKill.inArena("Ryomen Sukuna") and g.InstaKill.inArena("Naoya Zenin") and not g.InstaKill.inArena("Mei Mei")
adapters = (SRC / "02_game_adapters.lua").read_text(encoding="utf-8")
assert '"%s", "") .. "Cooldown"' not in adapters, "HasCooldown adds the word itself"

# grabs: only one that is ready, and nothing in between until it has landed
rt.execute("""me.Position = Vector3.new(0, 0, 0) ready, cast = { ["Hook Shot"] = true }, {}
S.farm = { instaKillMethod = "Auto" } bag = { FindFirstChild = function(_, n) return n == "Hook Shot" end }
LocalPlayer.FindFirstChildOfClass = function() return bag end
GameAdapter.isMoveReady = function(n) return ready[n] == true end
busy = {} GameAdapter.getLocalBehavior = function() return { GetBehavior = function(_, n) return busy[n] end } end
GameAdapter.fireHotbarMove = function(n) cast[#cast + 1] = n return true end
""" + auto[auto.index("	InstaKill.GRABS = {"):auto.index("	-- Some bosses start in an arena, 26 to 140")])
rt.execute("GameAdapter.lastM1FireAt = os.clock() punched = InstaKill.canGrab() GameAdapter.lastM1FireAt = -100")
assert g.punched is False, "the punch we just sent is still going on the server"
rt.execute("busy.Swing = true early = InstaKill.grab(me, Vector3.new(0, 0, 3), 9) busy.Swing = nil")
assert g.early is False and len(g.cast) == 0, "not in the middle of our own punch"
rt.execute("first = InstaKill.grab(me, Vector3.new(0, 0, 3), 10) again = InstaKill.grab(me, Vector3.new(0, 0, 3), 10.5) "
           "ready = {} later = InstaKill.grab(me, Vector3.new(0, 0, 3), 20)")
assert (g.first, g.again, g.later) == (True, False, False) and list(g.cast.values()) == ["Hook Shot"]
assert abs(g.InstaKill.grabTill - 10.8) < 1e-9, "0.7 s and the ping of 100 ms"
rt.execute("InstaKill.grabAt = 10 ready = { ['Hook Shot'] = true } InstaKill.checkGrab(10.2) early = InstaKill.grabNext InstaKill.checkGrab(10.4) late = InstaKill.grabNext")
assert g.early > 10 and g.late == 0, "ignored by the server: free to press again"
rt.execute("InstaKill.grabAt, InstaKill.grabNext = 10, 11.5 busy.HookShotState = true InstaKill.checkGrab(10.4) busy.HookShotState = nil InstaKill.checkGrab(10.9)")
assert g.InstaKill.grabNext == 11.5, "taken: no second press"
method = rt.eval('function(m, owned) S.farm.instaKillMethod = m bag.FindFirstChild = function(_, n) return owned and n == "Hook Shot" end return InstaKill.method() end')
assert [method(m, True) for m in ("Auto", "Grab", "Punch")] == ["Auto", "Grab", "Punch"]
assert [method(m, False) for m in ("Auto", "Grab", "Punch")] == ["Punch"] * 3, "no grab owned: always the punch"
rt.execute('ready = { ["Hook Shot"] = true } S.farm.instaKillMethod = "Punch" none = InstaKill.grab(me, Vector3.new(0, 0, 3), 50)')
assert g.none is False
rt.execute("""LocalPlayer = { GetAttribute = function() return "Naoya Zenin" end } dashed = nil S.farm.instaKillMethod = "Auto"
GameAdapter.lastDashFireAt, GameAdapter.fireDodge = 0, function(dir) dashed = dashed or clock GameAdapter.lastDashFireAt = clock return true end
InstaKill.shieldAt, InstaKill.shieldDashed, stillAt = 100, nil, nil
for i = 0, 400 do clock = 100 + i / 100 if InstaKill.stepShield(clock) then stillAt = stillAt or clock end end""")
assert abs(g.dashed - 102.4) < 0.011 and abs(g.stillAt - 101.9) < 0.011, (g.dashed, g.stillAt)
rt.execute("""pingNow, steady = 300, {} ClientCtx.getPingMs = function() return pingNow end
InstaKill.linkAt, InstaKill.usualPing, InstaKill.hitchAt, InstaKill.slowAt, InstaKill.slowBefore, InstaKill.usualGap = nil, nil, -100, -100, -100, 0.017
local now = 0
for i = 1, 600 do
	now = now + (i == 100 and 0.2 or (i == 200 or i == 210) and 0.06 or 0.016) pingNow = (i >= 300 and i < 330) and 600 or 300
	InstaKill.watchLink(now) steady[i] = InstaKill.isSteady(now)
end""")
steady = g.steady
assert steady[90] and not steady[101] and steady[155], "a stutter counts for 0.8 s"
assert steady[201] and not steady[211] and steady[290], "one slow frame is nothing, two in a row are"
assert not steady[301] and steady[598], "so does a jump of the ping"
# a guard lost inside our own swing goes up again when the swing is over
rt.execute(adapter[adapter.index("	function GameAdapter.raiseAgain("):adapter.index("	-- Edge-triggered Block Raise (Parry)")])
again = g.GameAdapter.raiseAgain
assert again(0, True, False, 0.105, 0.08, 0.1) == "raise", "the first retry goes out as before"
assert again(1, True, True, 0.2, 0.08, 0.1) == "wait" and again(1, False, True, 0.12, 0.08, 0.1) == "raise"
assert again(1, False, True, 0.15, 0.2, 0.1) == "wait", "on a high ping the last guard may still be on its way"
assert again(1, False, False, 0.2, 0.08, 0.1) == "stop", "sent after the swing: it counts, don't drop it"
assert again(1, False, True, 0.2, 0.08, -0.01) == "stop" and again(2, False, True, 0.3, 0.08, 0.1) == "stop"
print("OK: parry rules")
