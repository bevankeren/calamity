"""One broken part must not empty the rest of the menu, and a config set as autoload has to load."""
import pathlib
import re

from lupa.lua54 import LuaRuntime

text = (pathlib.Path(__file__).parent.parent / "src" / "11_ui_builder.lua").read_text(encoding="utf-8")


def cut(start, end):
    at = text.index(start)
    return text[at:text.index(end, at)]


# every tab and sub-tab is built inside a section
parts = re.findall(r'section\("([^"]+)", function\(\)', text)
assert parts == ["Combat", "Automation", "Boss Farm", "Raids", "Jobs & Quests", "Stats & Shrines",
                 "Movement", "Visuals", "Settings", "Themes & Configs"], parts
assert not re.search(r"^\t\tdo\r?$", text, re.M), "a part of the menu is built outside a section"

helper = cut("\t\tlocal failedParts = {}", "\t\t-- ====")
finish = cut("\t\t-- After a teleport the settings", "\t\tapplyHideName(S.ui.hideName)\n\t\tif type")


def run(broken=(), resume=None, teleport=True, manager=True, throws=False):
    rt = LuaRuntime()
    rt.execute("""
    built, logged, loads, notes, env, access = {}, {}, {}, {}, {}, {}
    warn = function() end
    getgenv = function() return env end
    ClientCtx = { elevateThread = function() access[coroutine.running()] = 8 end, Diag = { error = function(where, err) logged[#logged + 1] = where .. ": " .. tostring(err) end } }
    notify = function(_, body) notes[#notes + 1] = body end
    """)
    g = rt.globals()
    g.broken = rt.table_from({name: True for name in broken})
    g.env["__FluffyResume"] = resume
    if manager:
        g.teleport, g.throws = teleport, throws
        rt.execute("""
        SaveManager = {
            Load = function(_, name) loads[#loads + 1] = name return teleport, "none" end,
            LoadAutoloadConfig = function() if throws then error("bad file") end loads[#loads + 1] = "autoload" end,
        }""")
    build = "".join('section("%s", function() if broken["%s"] then error("boom") end built[#built + 1] = "%s" end)\n' % (n, n, n)
                    for n in ("Combat", "Automation", "Movement", "Visuals", "Settings"))
    rt.execute(helper + build + finish)
    return [list(g[k].values()) for k in ("built", "logged", "loads", "notes")] + [g.env["__FluffyResume"]]


built, logged, loads, notes, _ = run()
assert len(built) == 5 and not logged and not notes and loads == ["autoload"]

built, logged, loads, notes, _ = run(broken=["Movement"])
assert built == ["Combat", "Automation", "Visuals", "Settings"], "the tabs after a broken one still get built"
assert len(logged) == 1 and logged[0].startswith("menu: Movement: ") and "boom" in logged[0]
assert len(notes) == 1 and "Movement" in notes[0] and loads == ["autoload"]

_, _, loads, _, left = run(resume=True)
assert loads == ["Teleport"] and left is None, "after a teleport only the settings from before it"
_, _, loads, _, left = run(resume=True, teleport=False)
assert loads == ["Teleport", "autoload"] and left is None
assert run(manager=False)[2] == []
_, logged, _, notes, _ = run(throws=True)
assert len(logged) == 1 and logged[0].startswith("autoload: ") and not notes

# Some executors lower a thread's access when it calls into the game. Seen in users' logs as "lacking capability Plugin"
names = cut("\t\t\tlocal bossNames = {", "\t\t\tbindBooleanMap(gbBossCfg")
for elevate in (True, False):  # with and without a way to ask for it back
    rt = LuaRuntime()
    rt.execute("""
    access, logged, built = {}, {}, {}
    local function me() return (coroutine.running()) end
    warn = function() end
    task = { spawn = function(f, ...) local co = coroutine.create(f) access[co] = access[me()] coroutine.resume(co, ...) return co end }
    ClientCtx = { elevateThread = function() if CAN then access[me()] = 8 end end, Diag = { error = function(where) logged[#logged + 1] = where end } }
    Movement = { getBossStatuses = function() access[me()] = 2 return { { name = "Choso" }, { name = "Somebody New" } } end }
    table.find = function(t, x) for i, v in ipairs(t) do if v == x then return i end end end
    function add(what) assert(access[me()] == 8, "lacking capability Plugin") built[#built + 1] = what end
    access[me()] = 8
    """)
    g = rt.globals()
    g.CAN = elevate
    rt.execute(helper + 'section("Boss Farm", function() add("before")\n' + names + 'add(bossNames[#bossNames]) end)\nsection("Movement", function() add("movement") end)')
    assert list(g.built.values()) == ["before", "Somebody New", "movement"] and not list(g.logged.values()), (elevate, list(g.logged.values()))
    if elevate:  # a part that loses its access keeps the loss to itself
        rt.execute(helper + 'section("A", function() access[(coroutine.running())] = 2 end)\nsection("B", function() add("b") end)')
        assert list(g.built.values())[-1] == "b"
assert text.count("getBossStatuses(") == 1 and "task.spawn(pcall, Movement.getBossStatuses, false)" in text

print("OK: menu parts, access and autoload")
