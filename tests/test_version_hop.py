"""Guards.versionHop with a made-up server list: which servers it picks and how it goes on after a refusal.
Usage: python tests/test_version_hop.py"""
import json
import pathlib
import re

from lupa.lua54 import LuaRuntime

text = (pathlib.Path(__file__).parent.parent / "src" / "08_overlay_guards.lua").read_text(encoding="utf-8")
body = text[text.index("	local VISITED_FILE, vHop ="):text.index("	function Guards.refreshStaffAction()")]


def run(servers, replies=(), limit=1339, visited=None, ping=80):
    rt = LuaRuntime(unpack_returned_tuples=True)
    g = rt.globals()
    g.enc, g.dec = lambda v: json.dumps(dict(v.items())), lambda s: rt.table_from(json.loads(s))
    g.store, g.ping = json.dumps(visited or {}), ping
    rt.execute("""
    fired, clock = {}, 100
    os = { clock = function() return clock end, time = function() return 1000 end }
    isfolder, makefolder = function() return true end, function() end
    readfile, writefile = function() return store end, function(_, s) store = s end
    HttpService = { JSONDecode = function(_, s) return dec(s) end, JSONEncode = function(_, v) return enc(v) end }
    game = { JobId = "me" } task = { delay = function(_, f) f() end }
    isAliveEpoch, regConn = function() return true end, function(c) return c end
    remote = { OnClientEvent = { Connect = function(_, f) handler = f return { Disconnect = function() end } end },
        FireServer = function(_, a, b) fired[#fired + 1] = a .. (b and ":" .. b or "") end }
    local function box(inner) return { FindFirstChild = function(_, n) return inner[n] end } end
    ReplicatedStorage = box({ Titan = box({ Remotes = box({ Servers = remote }) }) })
    Guards = {}
    ClientCtx = { getPingMs = function() return ping end }
    unstuck = 0 GameAdapter = { unstick = function() unstuck = unstuck + 1 end }
    """)
    rt.execute(body)
    g.Guards.versionHop(limit)
    g.handler("list", rt.table_from({"Servers": rt.table(*[rt.table_from(s) for s in servers])}))
    for reply in replies:
        g.handler("hop", rt.table_from(reply))
    global UNSTUCK
    UNSTUCK = g.unstuck
    return list(g.fired.values()), g.Guards.versionHop(limit), json.loads(g.store)


def server(job, version, players, **more):
    return dict(Job=job, Version=version, Players=players, Max=25, Mode="infinite", **more)


LIST = [server("me", 1339, 9, Here=True), server("new", 1344, 2), server("busy", 1339, 14), server("calm", 1339, 3), server("full", 1339, 25),
        server("empty", 1339, 0), server("private", 1339, 4, Private=True), dict(server("perma", 1339, 2), Mode="perma"), server("older", 1330, 6)]
fired, status, seen = run(LIST)
assert fired == ["list", "join:calm"] and "v1339" in status and set(seen) == {"me", "calm"}, (fired, status, seen)
gone = dict(Kind="failed", Why="gone")
assert run(LIST, [gone, gone])[0] == ["list", "join:calm", "join:older", "join:busy"], "the next one after a refusal"
assert run(LIST, [gone, gone, gone])[1].startswith("No free server")
assert run(LIST, [dict(Kind="refused", Why="fighting")])[1] .startswith("Can't leave yet")
assert set(run(LIST, [dict(Kind="refused", Why="calm")])[2]) == {"me"}, "that server stays on the list"
assert run(LIST, visited={"calm": 990})[0][-1] == "join:older", "not back to where we just were"
assert run(LIST, limit=0)[0][-1] == "join:new", "0 takes any version"
assert run([server("me", 1347, 9, Here=True), server("new", 1347, 2)])[0][-1] == "join:new", "no server that old is left: any will do"
run(LIST, [dict(Kind="refused", Why="busy")])
assert UNSTUCK == 1, "a stuck guard is let go"
assert run(LIST, ping=370)[2]["me"] == 1000 + 3600 and run(LIST)[2]["me"] == 1000, "slow servers are left alone for an hour"

# nobody gets to leave in a fight: rise out of it, and stay up long enough for the change to go through
engine = (pathlib.Path(__file__).parent.parent / "src" / "09_automation_engine.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
at = engine.index("	function bossState.keepClear(")
rt = LuaRuntime()
rt.execute("""
bossState, fighting, driving, goal = {}, false, false, nil
S = { move = { tweenSpeed = 90 } }
local V = {} V.__index = V V.__add = function(a, b) return setmetatable({ y = a.y + b.y }, V) end
Vector3 = { new = function(_, y) return setmetatable({ y = y }, V) end }
Movement = { isLocalInCombat = function() return fighting end, setFarmDriving = function(on) driving = on end,
    stepTowardPoint = function(_, _, to) goal = to.y end }
body = { Position = Vector3.new(0, 20, 0) }
""" + engine[at:engine.index("\n	end\n", at) + 6] + """
function go(fight, now, y) fighting, goal, driving = fight, nil, false body.Position = Vector3.new(0, y, 0) return bossState.keepClear({}, body, 0.02, now), goal end
""")
go = rt.globals().go
assert go(False, 1, 20)[0] is False, "nothing is after us, so stay put"
assert go(True, 2, 20) == (True, 170) and go(True, 3, 100) == (True, 170), "one place, not higher and higher"
assert go(False, 10, 170) == (True, 170) and go(False, 16, 170)[0] is False
assert go(True, 20, 30) == (True, 180), "the next fight is a new one"
assert engine.count("bossState.keepClear(myChar, myHrp, dt, now)") == 4
print("OK: version hop")
