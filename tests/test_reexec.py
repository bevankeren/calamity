"""Running the script again takes the old menu away, also when the first run is still downloading."""
import pathlib
import re

from lupa.lua54 import LuaRuntime

root = pathlib.Path(__file__).parent.parent
core = (root / "src" / "01_core_state.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
first = core[core.index("-- Unload previous instance cleanly"):core.index("local setIdentityFn")]
at = core.index("	local libSrc = safeFetchCode(LIB_URL")
load = core[at:core.index("-- ====", at)]
load = "do\n" + load
register = core[core.index("if ENV.__FluffyCalamityEpoch == EPOCH then\n	ENV.__FluffyCalamityCtx"):]
register = register[:register.index("\nend\n") + 5]


def world(proxy=False):
    rt = LuaRuntime()
    rt.execute("""
    menus, order = {}, {}
    shared = {}
    ENVT = {}
    if PROXY then ENVT = setmetatable({}, { __index = ENVT, __newindex = ENVT }) end
    function getgenv() return ENVT end
    task = { wait = function() end, cancel = function() end }
    function count() local n = 0 for _ in pairs(menus) do n = n + 1 end return n end
    function newLibrary() local l = { Unloaded = false } menus[l] = true function l:Unload() l.Unloaded = true menus[l] = nil end return l end
    local g = {}
    loadstring = function(what) return function() if what == "lib" then return newLibrary() end return {} end end
    """.replace("PROXY", "true" if proxy else "false"))
    body = first + """
    local LIB_URL, TM_URL, SM_URL, LIB_PIN = "lib", "tm", "sm", ""
    local Library, ThemeManager, SaveManager
    local function safeFetchCode(url) coroutine.yield(url) return url == "lib" and "lib" or url end
    """ + load.replace('not libSrc:find("ObsidianOverlay", 1, true)', "false") + """
    local ClientCtx = { Library = Library, Unloaded = false }
    function ClientCtx.Unload() if ClientCtx.Unloaded then return end ClientCtx.Unloaded = true Library:Unload() end
    """ + register + "\nreturn 'done'"
    return rt, body


def step(rt, co):
    ok, value = rt.eval("function(i) local ok, value = coroutine.resume(RUNS[i]) return ok, value end")(co)
    assert ok, value
    return value


for proxy in (False, True):
    rt, body = world(proxy)
    new = lambda: rt.eval("function(src) RUNS = RUNS or {} RUNS[#RUNS + 1] = coroutine.create(assert(load(src))) return #RUNS end")(body)
    count = lambda: rt.globals()["count"]()
    a = new()
    while step(rt, a) != "done":
        pass
    assert count() == 1
    b = new()
    while step(rt, b) != "done":
        pass
    assert count() == 1, "one after the other"
    for pause in range(1, 4):  # the second run starts while the first waits for the library, then for each add-on
        rt, body = world(proxy)
        a, b = new(), new()
        for _ in range(pause):
            step(rt, a)
        left = [a, b]
        while left:
            for co in list(left):
                if step(rt, co) in ("done", None):
                    left.remove(co)
        assert count() == 1, f"both at once, first run at download {pause}"
        assert rt.eval("getgenv().__FluffyCalamityCtx ~= nil and not getgenv().__FluffyCalamityCtx.Unloaded")

ui = (root / "src" / "11_ui_builder.lua").read_text(encoding="utf-8")
assert "if not isAliveEpoch() then return end" in ui[:ui.index("xpcall(function()")]
assert re.search(r'^\t\tstyle +=\s*"Hover Above"', core, re.M) and re.search(r'^\t\tbossStyle +=\s*"Hover Above"', core, re.M)
print("OK: running it again")
