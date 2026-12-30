"""Auto Tutorial knows every instruction of the recorded run, Kaitun does things in the right order and makes the right character."""
import pathlib
import re

from lupa.lua54 import LuaRuntime

root = pathlib.Path(__file__).parent.parent
src = (root / "src" / "09d_kaitun.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
assert src.startswith("-- [premium]\n") and src.rstrip().endswith("-- [/premium]")


def cut(start, end):
    at = src.index(start)
    return src[at:src.index(end, at) + len(end)]


rt = LuaRuntime()
rt.execute("Tutor, Kaitun = {}, {}")
rt.execute(cut("	Tutor.RULES = {", "\n	}\n") + cut("	function Tutor.pick(text)", "\n	end\n") + cut("	function Tutor.air(text)", "\n	end\n") + cut("	function Tutor.talking(", " end\n"))
rt.execute(cut("	Kaitun.SKILL,", "\n") + cut("	function Kaitun.decide(state)", "\n	end\n"))
g = rt.globals()

# what stood on screen, as the game wrote it on 30 December 2026 (v1349), and what had to be done
SEEN = [
    ("Moving  -  1 of 7 Get up.", None),
    ("Moving  -  1 of 7 Hold SHIFT to run.", "run"),
    ("Moving  -  1 of 7 Jump the pillar.", "pillar"),
    ("Moving  -  1 of 7 Run, then ALT to slide.", "slide"),
    ("Moving  -  1 of 7 Slide under it with SHIFT then ALT", "slide"),
    ("Moving  -  1 of 7 Low and fast.", None),
    ("Moving  -  1 of 7 Too far to jump. Run at the wall, Space beside it, hold W", "wall"),
    ("Moving  -  1 of 7 Follow the light.", "onward"),
    ("Sensing curses  -  2 of 7 Curses leave cursed energy behind. J Sense it. Follow the marks to the curse. The brightest one is next. Follow the marks", "marks"),
    ("Sensing curses  -  2 of 7 Follow the marks", "marks"),
    ("Sensing curses  -  2 of 7 It's close.", None),
    ("", None),
    ("Basic M1s  -  1 of 8 Press Z to raise your fists.", "fists"),
    ("Basic M1s  -  1 of 8 Click to strike. Land four in a row.", "punch"),
    ("Basic M1s  -  1 of 8 Four in a row", "punch"),
    ("Blocking  -  2 of 8 Hold F and stay behind your guard until it stops.", "guard"),
    ("Blocking  -  2 of 8 Blocked", "guard"),
    ("Blocking  -  2 of 8 You let go. Keep it held through all four.", "guard"),
    ("Parrying  -  3 of 8 F Press it just as the blow lands. That's a parry.", "parry"),
    ("Parrying  -  3 of 8 Your turn, full speed. F as its blow lands.", "parry"),
    ("Dashing  -  4 of 8 Q Dash. Out of the blow before it lands.", "dash"),
    ("Dashing  -  4 of 8 Full speed now. Q as it swings.", "dash"),
    ("Dashing  -  4 of 8 Too soon - it followed you. Dash as it swings.", "dash"),
    ("Too soon - it followed you. Dash as it swings.", None),
    ("Perfect dodge  -  5 of 8 Closer to the blow this time. Q right as it lands.", "dash"),
    ("M1 holding  -  6 of 8 Hold and don't let go.", "hold"),
    ("M1 holding  -  6 of 8 Keep holding. Wait for the glint on your fist.", "hold"),
    ("Air combos  -  7 of 8 Start a string. Three hits. Land three", "air"),
    ("Air combos  -  7 of 8 Hold Space now. The fourth blow sends it up.", "air"),
    ("Air combos  -  7 of 8 It's up. Space Go after it.", "air"),
    ("Air combos  -  7 of 8 Keep clicking. Three hits, and the fourth spikes it down. In the air", "air"),
    ("Criticals  -  8 of 8 Its guard is up. Clicks stop there. R A critical goes straight through.", "critical"),
    ("Criticals  -  8 of 8 Its guard's gone. Exorcise it.", "punch"),
    ("Criticals  -  8 of 8 It dropped what it was carrying. E Pick it up. Pick up what it dropped", "pickup"),
    ("Criticals  -  8 of 8 M Open your menu.", "menu"),
    ("Criticals  -  8 of 8 Click Inventory.", "menu"),
    ("Cursed energy  -  4 of 7 Hold C to charge your cursed energy. Your skills and your technique all run on that bar. Fill it up. Cursed energy", "charge"),
    ("People  -  5 of 7 Someone's hiding down here. E Talk to them. They watched you fight that curse. Talk to them", "talk"),
    ("The shrine  -  6 of 7 Follow the light to the shrine.", "kneel"),
    ("The shrine  -  6 of 7 A shrine. E Kneel at it. Kneel at the shrine", "kneel"),
    ("Grade 2 curse  -  7 of 7 Follow her light down. Face what waits below", "onward"),
    ("Grade 2 curse  -  7 of 7 Exorcise it", "punch"),
]
for text, want in SEEN:
    assert g.Tutor.pick(text.lower()) == want, (text, g.Tutor.pick(text.lower()), want)
# The same on a phone. Titan's Tutorial.deviceLine and touchAirLine swap the keys for the names of the buttons on screen
TOUCH = [
    ("Moving  -  1 of 7 Hold RUN to run.", "run"),
    ("Moving  -  1 of 7 Run, then CROUCH to slide.", "slide"),
    ("Moving  -  1 of 7 Slide under it with RUN then CROUCH", "slide"),
    ("Moving  -  1 of 7 Too far to jump. Run at the wall, JUMP beside it, hold FORWARD", "wall"),
    ("Sensing curses  -  2 of 7 Curses leave cursed energy behind. SENSE Sense it. Follow the marks to the curse. The brightest one is next. Follow the marks", "marks"),
    ("Basic M1s  -  1 of 8 Tap COMBAT to raise your fists.", "fists"),
    ("Basic M1s  -  1 of 8 Tap to strike. Land four in a row.", "punch"),
    ("Blocking  -  2 of 8 Hold BLOCK and stay behind your guard until it stops.", "guard"),
    ("Parrying  -  3 of 8 BLOCK Press it just as the blow lands. That's a parry.", "parry"),
    ("Dashing  -  4 of 8 DASH Dash. Out of the blow before it lands.", "dash"),
    ("Perfect dodge  -  5 of 8 Closer to the blow this time. DASH right as it lands.", "dash"),
    ("M1 holding  -  6 of 8 HIT Hold and don't let go.", "hold"),
    ("Air combos  -  7 of 8 Tap the gold LAUNCH button.", "air"),
    ("Air combos  -  7 of 8 Tap FOLLOW to jump after the enemy.", "air"),
    ("Air combos  -  7 of 8 Follow up with HIT to keep the combo going.", "air"),
    ("Air combos  -  7 of 8 Tap four times to spike them down. In the air", "air"),
    ("Criticals  -  8 of 8 Its guard is up. Hits stop there. HEAVY A critical goes straight through.", "critical"),
    ("Criticals  -  8 of 8 It dropped what it was carrying. TAP Pick it up. Pick up what it dropped", "pickup"),
    ("Criticals  -  8 of 8 MENU Open your menu.", "menu"),
    ("Cursed energy  -  4 of 7 Hold CHARGE to charge your cursed energy. Fill it up. Cursed energy", "charge"),
    ("People  -  5 of 7 Someone's hiding down here. TAP Talk to them. Talk to them", "talk"),
    ("The shrine  -  6 of 7 A shrine. TAP Kneel at it. Kneel at the shrine", "kneel"),
]
TOUCH += [("Fighting  -  3 of 7 A sorcerer who didn't make it. Their blade's still here. TAP Take it.", "pickup")]  # stuck there on a phone
for text, want in TOUCH:
    assert g.Tutor.pick(text.lower()) == want, (text, g.Tutor.pick(text.lower()), want)
for text, want in {
    "Start a string. Three hits. Land three": "strike", "Hold Space now. The fourth blow sends it up.": "launch", "It's up. Space Go after it.": "follow",
    "Keep clicking. Three hits, and the fourth spikes it down. In the air": "strike",
    "Keep holding Space and throw it.": "launch", "Keep holding JUMP and throw it.": "launch",
    "Hold Jump now. The fourth blow sends it up.": "launch", "Tap LAUNCH after the third hit.": "launch", "Tap the gold LAUNCH button.": "launch",
    "It's up. JUMP Go after it.": "follow", "Tap FOLLOW to jump after the enemy.": "follow",
    "Follow up with HIT to keep the combo going.": "strike", "Tap four times to spike them down. In the air": "strike",
}.items():
    assert g.Tutor.air(("Air combos  -  7 of 8 " + text).lower()) == want, text
assert not g.Tutor.talking(None, "cave", None), "seen live on v1351: stood still on the way to the shrine, for good"
assert g.Tutor.talking(True, None, None) and g.Tutor.talking(None, "cave", True) and not g.Tutor.talking(None, None, True)
actions = {w for _, w in SEEN if w}
made = set(re.findall(r"function DO\.(\w+)\(", src))
assert actions == made, actions ^ made
assert {r[2] for r in g.Tutor.RULES.values()} <= made, "every rule needs somebody who does it"


def decide(**state):
    new = dict(tutorial=False, cave=False, world=True, life="infinite", energy=None, level=1, owned=False)
    return g.Kaitun.decide(rt.table_from({k: v for k, v in {**new, **state}.items() if v is not None}))


assert decide(tutorial=True, world=False) == "tutorial"
assert decide(world=False) == "wait" and decide(cave=True, level=3) == "wait"
assert decide(life="perma") == "perma" and decide(life="perma", owned=True, level=60) == "perma", "three lives are gone in minutes"
assert decide(life=None) == "perma", "not known is not infinite"
assert decide() == "level" and decide(level=2) == "level" and decide(level=3) == "skill"
assert decide(level=2, energy="none") == "level" and decide(level=3, energy="none") == "skill", "Hook Shot asks for no Output there"
assert decide(owned=True, harden=True) == "harden" and decide(level=2, harden=True) == "level", "Hook Shot first"
rt.execute(cut("	function Kaitun.midJob(", "\n	end\n"))
job = g.Kaitun.midJob
assert job("skill", "forest", 10) and job("farm", "forest", 10) and job("harden", "forest", 299)
assert not job("skill", None, 10) and not job("skill", "forest", 301) and not job("level", "forest", 10) and not job("tutorial", "forest", 1)
rt.execute(cut("	function Kaitun.needsDefense(", " end\n"))
need = g.Kaitun.needsDefense
assert need(36, 50, 14) and not need(36, 50, 13) and not need(50, 50, 900) and need(50, 100, 60), "one trip that fills it, not one per level"
assert decide(level=3, owned=True) == "farm" and decide(level=1, owned=True) == "farm"

# ---------------------------------------------------------------- the menu
rt.execute(cut("	Kaitun.BUILD = {", "\n	}\n") + cut("	function Kaitun.pickSlot(", "\n	end\n") + cut("	function Kaitun.betterSpecial(", "\n	end\n")
           + cut("	local function has(", "\n	end\n") + cut("	function Kaitun.sameBuild(", "\n	end\n"))


def lua(x):
    if isinstance(x, dict):
        return rt.table_from({k: lua(v) for k, v in x.items() if v is not None})
    return rt.table_from([lua(v) for v in x]) if isinstance(x, list) else x


def made(i, path="Sorcerer", life="infinite", level=60):
    return dict(index=i, unlocked=True, created=True, customized=True, buildSet=True, summary=dict(path=path, lifeMode=life, level=level))


def empty(i, unlocked=True):
    return dict(index=i, unlocked=unlocked, created=False, customized=False, buildSet=False)


def begun(i, life=None, **more):
    return dict(index=i, unlocked=True, created=True, customized=False, buildSet=False, summary={**dict(path="Sorcerer", lifeMode=life, spent=0, perks=[], flaws=[]), **more})


def pick(slots, **known):
    got = g.Kaitun.pickSlot(lua(slots), lua(known))
    return got if isinstance(got, tuple) else (got,) if got is None else got


assert pick([empty(1), empty(2)]) == ("create", 1)
assert pick([made(1), empty(2), empty(3, False)]) == ("create", 2), "somebody's main stays out of it"
assert pick([made(1), made(2), empty(3, False), empty(4, False)]) == (None,), "a slot that costs Robux is not ours to open"
assert pick([empty(1), made(2, "Toji", level=3)]) == ("play", 2), "one is enough"
assert pick([made(1, "Toji", level=5), made(2, "Toji", level=40)]) == ("play", 2)
assert pick([made(1, "Toji", "perma"), empty(2)]) == ("create", 2)
assert pick([made(1), empty(2)], slot=1) == ("play", 1), "back to the character it was farming with"
assert pick([made(1, life="perma"), empty(2)], slot=1) == ("create", 2)
for more in (dict(perks=["GORILLA BUILD"]), dict(flaws=["GLASS JAW"]), dict(clan="Gojo", spent=6), dict(path="Maki"), dict(technique="Shrine")):
    assert pick([begun(1, **more), empty(2)]) == ("create", 2) and pick([begun(1, **more)]) == (None,), "somebody's half-made character is theirs"
assert pick([begun(1, "infinite"), made(2)]) == ("create", 1), "seen live: wiped, infinite lives chosen, nothing else"
assert pick([empty(1), begun(2)], making=2) == ("create", 2), "ours is finished first"
assert pick([begun(1, "perma")], making=1) == (None,)

rt.execute("RANK = { A = 1, B = 2, C = 3, Bad = 1 } function Fits(id) return id ~= 'Bad' end function Rank(id) return RANK[id] end")
better = lambda new, old: g.Kaitun.betterSpecial(new, old, g.Fits, g.Rank)
assert better("C", None) and better("A", "B") and not better("C", "B") and not better("B", "B")
assert not better("Bad", None) and not better("Bad", "C") and better("C", "Bad"), "a special that rules the path out is no use"

build = dict(clan="Zenin", path="Toji", perks=["IronBody", "SecondWind", "QuickStudy", "Scavenger"], flaws=["ShortWinded", "Sluggish", "BrittleGuard", "CurseMagnet"])
assert g.Kaitun.sameBuild(lua(build))
for wrong in (dict(clan="None"), dict(path="Sorcerer"), dict(perks=build["perks"][:3]), dict(flaws=build["flaws"] + ["Frail"]), dict(perks=build["perks"][:3] + ["AllIn"])):
    assert not g.Kaitun.sameBuild(lua({**build, **wrong})), wrong

# the whole creation against a stand-in for the menu server, with the costs of the game
menu = src[src.index("	local NOTE = "):src.index("	function Kaitun.menu()")]
for never in ("Wipe", "SpecialBuy", "PromptProductPurchase", "SelectSlot", "Technique", '"perma")\n'):
    assert never not in re.sub(r"--.*", "", menu), never
rt.execute("""
S, ClientCtx, LocalPlayer = { farm = { kaitun = true } }, {}, { UserId = 7 }
function isAliveEpoch() return true end
task = { wait = function() end }
FILE = nil
function readfile() return FILE end function writefile(_, t) FILE = t end function isfolder() return true end
HttpService = { JSONDecode = function(_, t) assert(t) return t end, JSONEncode = function(_, t) return t end }
COST = { Zenin = 6, Toji = 11, SecondWind = 5, IronBody = 4, Scavenger = 2, QuickStudy = 2 }
GAIN = { Sluggish = 3, BrittleGuard = 3, CurseMagnet = 2, ShortWinded = 2 }
function start(rolls, special)
	SLOT = { index = 3, special = special, perks = {}, flaws = {}, clan = "None", path = "Sorcerer", used = 0, look = "face" }
	ROLLS, LEFT, LOG, REFUSE, FILE = rolls, 20, {}, nil, nil
end
local function yes() return { ok = true, slot = SLOT } end
local function no(why) return { ok = false, why = why } end
local Server = {}
function Server.Select(i) return i == 3 and SLOT or nil end
function Server.LifeMode(m) SLOT.lifeMode = m return SLOT end
function Server.SpecialRoll() if not SLOT.lifeMode then return no("life") end if SLOT.specialPending or SLOT.used >= 3 then return no("empty") end SLOT.used = SLOT.used + 1 SLOT.specialPending = ROLLS[SLOT.used] return yes() end
function Server.SpecialTake(take) if take then SLOT.special = SLOT.specialPending end SLOT.specialPending = nil return yes() end
function Server.SpecialLock() if SLOT.specialPending then return no("pending") end if SLOT.used < 3 then return no("free") end SLOT.specialLocked = true return yes() end
function Server.Allegiance(a) SLOT.allegiance = a return yes() end
local function pay(id) if LEFT < COST[id] then return no("over") end LEFT = LEFT - COST[id] return yes() end
function Server.Clan(id) SLOT.clan = id return pay(id) end
function Server.Path(id) if SLOT.special == "Bad" then return no("special") end SLOT.path = id return pay(id) end
function Server.Flaw(id, on) assert(on == true) table.insert(SLOT.flaws, id) LEFT = LEFT + GAIN[id] return yes() end
function Server.Perk(id, on) assert(on == true) table.insert(SLOT.perks, id) return pay(id) end
function Server.LockBuild() SLOT.buildSet = true return yes() end
function Server.Look(l) SLOT.look = l return true end
function Server.Finish() if not SLOT.buildSet or not SLOT.specialLocked then return nil end SLOT.customized = true return SLOT end
local remote = { InvokeServer = function(_, what, ...) table.insert(LOG, what) if REFUSE == what then return no("no") end return Server[what](...) end }
ReplicatedStorage = { FindFirstChild = function() return { FindFirstChild = function() return { FindFirstChild = function() return remote end } end } end,
	Sorcerer = { Look = { Sanitize = function(l) return l end },
		Specials = { Fits = function(_, id) return id ~= "Bad" end, FreeLeft = function(s) return 3 - s.used end,
			Tiers = { { Id = "Top" }, { Id = "Mid" }, { Id = "Low" } }, List = { A = { Tier = "Top" }, B = { Tier = "Mid" }, C = { Tier = "Low" }, Bad = { Tier = "Top" } } } } }
function require(m) return m end
""")
rt.execute(cut("	local function has(", "\n	end\n") + menu.replace("function Kaitun.play", "function Kaitun.unused"))


def create(rolls, special=None, refuse=None):
    g.start(lua(rolls), special)
    g.REFUSE = refuse
    ok, err = rt.eval("function() local ok, e = pcall(Kaitun.create, 3) return ok, e end")()
    return ok, err, g.SLOT, list(g.LOG.values())


ok, err, slot, log = create(["C", "Bad", "B"])
assert ok, err
assert slot.customized and slot.special == "B" and slot.lifeMode == "infinite" and g.LEFT == 0 and g.Kaitun.sameBuild(slot)
assert log[0] == "Select" and log[-1] == "Finish" and log.count("SpecialRoll") == 3 and log.index("LockBuild") > log.index("Perk")
assert g.FILE["7"].slot == 3 and g.FILE["7"].making is None
ok, err, slot, log = create(["Bad", "Bad", "Bad"], special="Bad")
assert not ok and "rules out" in err and "LockBuild" not in log and "SpecialLock" not in log, "a slot left alone rather than half ruined"
for what in ("SpecialRoll", "Clan", "Path", "Perk", "Flaw"):
    ok, err, slot, log = create(["A", "A", "A"], refuse=what)
    assert not ok and what in err and "LockBuild" not in log and g.FILE["7"].making == 3, what
g.S.farm.kaitun = False
ok, err, slot, log = create(["A", "A", "A"])
assert not ok and not log, "switched off means nothing is sent"

free = (root / "main_free.lua").read_text(encoding="utf-8")
assert "str_hook" not in free and "AutoTutorial" not in free and "Tutor." not in free
assert "SecondWind" not in free and "MenuCutscene" not in free
print("OK: tutorial, character creation and kaitun")
