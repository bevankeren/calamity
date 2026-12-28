"""The hit learner on its own: carry-over between game versions, reach that freak samples can't stretch, clip markers.
Usage: python tests/test_hit_learning.py"""
import json
import pathlib

from lupa.lua54 import LuaRuntime

SRC = pathlib.Path(__file__).parent.parent / "src" / "05b_hit_learning.lua"
FILES = {
    "Fluffy/calamity/hit_times_1328.json": {"old": {"t": [0.79] * 4, "d": [5, 6, 7, 40]}, "both": {"t": [0.3] * 4, "d": [5] * 4}},
    "Fluffy/calamity/hit_times_1341.json": {"both": {"t": [0.5] * 3, "d": [6] * 3}, "few": {"t": [0.2], "d": [3]}},
    "Fluffy/calamity/hit_times_9999.json": {"future": {"t": [0.1] * 5, "d": [5] * 5}},
}
CLIPS = {"111": [("In", 0.17), ("Out", 0.27)], "222": [("Teleport", 0.467), ("AttackFrame", 0.617)], "333": [], "444": [("Hit1", 0.2), ("Hit2", 0.5)]}

rt = LuaRuntime(unpack_returned_tuples=True)
g = rt.globals()


def table(value):
    return rt.table_from({k: table(v) for k, v in value.items()}) if isinstance(value, dict) else rt.table_from([table(v) for v in value]) if isinstance(value, list) else value


g.decode, g.readfile = lambda _, text: table(json.loads(text)), lambda p: json.dumps(FILES[p])
g.py_isfile, g.py_list = lambda p: p in FILES, lambda: rt.table_from(list(FILES))
g.markers = lambda animId: rt.table_from([rt.table_from([n, t]) for n, t in CLIPS[animId]])
rt.execute("""
isfile, isfolder, listfiles = function(p) return py_isfile(p) end, function() return true end, function() return py_list() end
table.clone = function(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
math.clamp = function(x, a, b) return math.max(a, math.min(b, x)) end
ClientCtx = { elevateThread = function() end }
task = { spawn = function(f) f() end }
regConn, regCleanup = function() end, function() end
writefile, makefolder = function() end, function() end
RunService = { Heartbeat = { Connect = function() end } }
local function clip(id)
    local frames = {}
    for _, m in ipairs(markers(id)) do frames[#frames + 1] = { Time = m[2], GetMarkers = function() return { { Name = m[1] } } end } end
    return { IsA = function() return true end, GetKeyframes = function() return frames end }
end
game = { PlaceVersion = 1341, GetService = function(_, name)
    if name == "HttpService" then return { JSONDecode = decode, JSONEncode = function() return "" end } end
    return { GetAnimationClipAsync = function(_, url) return clip(url:match("%d+")) end }
end }
""")
rt.execute(SRC.read_text(encoding="utf-8"))
L = g.ClientCtx.HitLearn
times = lambda animId: list(L.hitTimes(animId, None).values()) if L.hitTimes(animId, None) else None
assert times("old") == [0.79], "a new version starts from what the old one taught"
assert times("both") == [0.5], "the newest version wins"
assert times("few") is None and times("future") is None, "one sample proves nothing, a later version is not ours"
assert L.reach("old", 6) == 7 and L.reach("old", 2) == 5 and L.reach("old", 9) == 9, "40 studs is a freak, 3 past the catalog is the most"
marks = lambda animId: (L.clipHitTimes(animId), L.clipHitTimes(animId))[1]
assert list(marks("111").values()) == [], "reaching for a weapon is no attack"
assert list(marks("222").values()) == [0.617] and marks("333") is False and list(marks("444").values()) == [0.2, 0.5]
print("OK: hit learning")
