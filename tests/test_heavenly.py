"""Auto Heavenly Restriction with a made-up quest book and journal: what it does on each kind of step.
Usage: python tests/test_heavenly.py"""
import pathlib

from lupa.lua54 import LuaRuntime

text = (pathlib.Path(__file__).parent.parent / "src" / "09b_side_quests.lua").read_text(encoding="utf-8")
body = text[text.index("	local HEAVENLY_GATES"):text.index("	-- ---------------------------------------------------------------- bounties")]


def fresh(attrs="", quest="nil", entries=""):
    rt = LuaRuntime()
    rt.execute(f"""
    attrs = {{ Path = "Maki", Level = 60, {attrs} }}
    book = {{ q = {{ {{ id = "zen1", k = "search" }}, {quest} }} }}
    journal = {{ entries = {{ {entries} }} }}
    sent, story, status, asked, off, escaped, busy = {{}}, nil, nil, 0, 0, false, false
    LocalPlayer = {{ GetAttribute = function(_, k) return attrs[k] end }}
    Movement = {{ setFarmDriving = function() end }}
    ClientCtx = {{ notify = function() end, Toggles = {{ FarmAutoHeavenly = {{ SetValue = function() off = off + 1 end }} }} }}
    kit = {{
        remote = function() return {{ FireServer = function(_, ...) sent[#sent + 1] = table.concat({{ ... }}, "|") end }} end,
        holding = function() return false end, setTask = function() end, setStatus = function(t) status = t end,
        stepStory = function(_, _, _, _, _, id) story = id return true end,
    }}
    decode = function() return book end
    askJournal = function() asked = asked + 1 end
    trackQuest = function() end
    stepEscape = function() escaped = true return true end
    stepRest = function() return false end
    Side = {{}}
    """)
    rt.execute("stepEscape = function() return false end")
    rt.execute(body)
    g = rt.globals()
    g.step = lambda now: g.Side.stepHeavenly(None, None, None, 0, now)
    return g


# a normal step goes to the quest engine, and only for the chapter, never the other active quest
g = fresh(quest='{ id = "awk1", k = "talk" }')
assert g.step(100) is True or g.step(100)[0]
assert g.story == "awk1" and len(g.sent) == 0

# the report goes through the journal, once per answer
g = fresh(quest='{ id = "awk1", k = "report" }', entries='{ Id = "lead:clan:kamo1", Act = { Verb = "take" } }, { Id = "quest:awk1", Act = { Verb = "word" } }')
g.step(100)
g.step(100.1)
assert list(g.sent.values()) == ["act|word|quest:awk1"], list(g.sent.values())
assert g.story is None

# a new chapter is taken, somebody else's quest is left alone
g = fresh(entries='{ Id = "lead:clan:kamo1", Act = { Verb = "take" } }, { Id = "lead:clan:awk2", Act = { Verb = "take" } }')
g.step(100)
assert list(g.sent.values()) == ["act|take|lead:clan:awk2"]
g = fresh(entries='{ Id = "lead:clan:kamo1", Act = { Verb = "take" } }')
ran, why = g.step(100)
assert not ran and "Waiting" in why and len(g.sent) == 0

# a lower last chapter is never passed
for quest, entries in (("nil", '{ Id = "lead:clan:awk4", Act = { Verb = "take" } }'), ('{ id = "awk4", k = "go" }', "")):
    g = fresh(quest=quest, entries=entries)
    g.Side.lastChapter = 3
    assert not g.step(100)[0] and len(g.sent) == 0 and g.story is None

# reasons not to run
assert "Maki" in fresh('Path = "Toji"').step(100)[1]
assert "level 25" in fresh("Level = 12").step(100)[1]
assert "higher level" in fresh("Level = 32").step(100)[1]
g = fresh("Awakened = true", '{ id = "awk4", k = "report" }')
assert not g.step(100)[0] and g.off == 1 and len(g.sent) == 0

# low health backs off, but not in the middle of a boss fight
for fight, story in (("", None), ('InBossFight = "Naoya"', "awk4")):
    g = fresh(fight, '{ id = "awk4", k = "boss" }')
    g.stepEscape = lambda *a: True
    g.step(100)
    assert g.story == story, (fight, g.story)

print("heavenly: OK")
