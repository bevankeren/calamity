"""The dashboard hears from us only when somebody asked for it, and never about anybody else."""
import json
import pathlib

from lupa.lua54 import LuaRuntime

root = pathlib.Path(__file__).parent.parent
src = (root / "src" / "04c_trackstat.lua").read_text(encoding="utf-8")
assert 'endpoint = ""' in src or 'endpoint = "https://' in src, "keys only travel encrypted"
KEY = "flk_" + "a1" * 24


def start(saved=None, endpoint="https://track.test", status=200):
    rt = LuaRuntime(unpack_returned_tuples=True)
    g = rt.globals()
    g.files = rt.table_from({"Fluffy/trackstat.json": json.dumps(saved)} if saved is not None else {})
    g.encode = lambda t: json.dumps(dict(t))
    g.decode = lambda s: rt.table_from(json.loads(s))
    g.status = status
    rt.execute("""
    sent, tasks, attrs, clock = {}, {}, { Level = 60, Yen = 1234.5, InWorld = true }, 0
    os = { clock = function() return clock end }
    task = { wait = function() coroutine.yield() end, spawn = function(f, ...) local t = coroutine.create(f) coroutine.resume(t, ...) return t end }
    HttpService = { JSONEncode = function(_, t) return encode(t) end, JSONDecode = function(_, s) return decode(s) end }
    readfile = function(p) return files[p] or error("no file") end
    writefile = function(p, s) files[p] = s end
    isfolder = function() return true end
    request = function(r) sent[#sent + 1] = r if status == 0 then error("down") end return { StatusCode = status } end
    LocalPlayer = { Name = "Me", UserId = 7, GetAttribute = function(_, k) return attrs[k] end }
    Players = { GetPlayers = function() return { LocalPlayer, { Name = "Stranger99", DisplayName = "Bob" } } end }
    regTask, isAliveEpoch = function(t) return t end, function() return true end
    ClientCtx = { Version = "4.4", Edition = "Premium", Cleanups = {}, SideQuests = { xpPerHour = function() return 99.9 end },
        Automation = { isFarmRunning = function() return farming end, status = "Tracking Stranger99 near Bob" } }
    farming = true
    """)
    rt.execute(src.replace('endpoint = ""', f'endpoint = "{endpoint}"'))
    return rt, g, g.ClientCtx.Trackstat


rt, g, t = start(endpoint="")
assert not t.ready and (t.set(True), t.on)[1] is False and t.step(5) is False, "no server, no feature"

rt, g, t = start()
assert t.ready and not t.on and t.step(5) is False and len(g.sent) == 0, "off until switched on"
t.set(True)
assert "key" in t.state and t.step(5) is False and len(g.sent) == 0, "no key, nothing leaves"
t.setKey("  nonsense ")
assert t.step(5) is False
t.setKey(" " + KEY + "\n")
g.attrs.InWorld = None
assert t.step(5) is False, "not from the menu, there are no stats yet"
g.attrs.InWorld = True
assert t.step(5) is True and t.state == "Connected"
r = g.sent[1]
assert r.Url == "https://track.test/api/report" and r.Headers["Authorization"] == "Bearer " + KEY
assert json.loads(r.Body) == {"game": "Calamity", "version": "4.4 Premium", "user_id": 7, "name": "Me", "level": 60, "yen": 1234, "xph": 99,
                              "farming": True, "status": "Tracking a player near a player", "bye": False}
assert t.step(30) is False and t.step(61) is True, "once a minute"
assert json.loads(g.files["Fluffy/trackstat.json"]) == {"key": KEY, "on": True}, "it is remembered"
list(g.ClientCtx.Cleanups.values())[0]()
assert json.loads(g.sent[len(g.sent)].Body)["bye"] is True

# next start: straight on, with the same key
rt, g, t = start(saved={"key": KEY, "on": True})
assert t.on and t.step(1) is True
g.farming = False
assert t.step(62) is True and json.loads(g.sent[2].Body)["status"] == "Not farming"
t.set(False)
assert t.step(999) is False and t.state == "Off"

# a dead server is asked less and less, a wrong key hardly ever
rt, g, t = start(saved={"key": KEY, "on": True}, status=0)
asked = [now for now in range(1, 3000) if (rt.execute(f"clock = {now}"), t.step(now))[1]]
gaps = [b - a for a, b in zip(asked, asked[1:])]
assert gaps[:3] == [120, 240, 480] and max(gaps) == 600 and "reach" in t.state
rt, g, t = start(saved={"key": KEY, "on": True}, status=401)
assert t.step(1) and "not valid" in t.state and t.step(300) is False
t.setKey("flk_" + "b2" * 24)
assert t.step(2) is True, "a new key is tried right away"

ui = (root / "src" / "11_ui_builder.lua").read_text(encoding="utf-8")
assert '"TrackstatOn", "TrackstatKey"' in ui, "the key must not end up in a shared config"
prem, free = ((root / n).read_text(encoding="utf-8") for n in ("main.lua", "main_free.lua"))
assert "S.farm.bossHopVersion = 1347" in prem and "S.farm.bossHopVersion = 1347" not in free
print("OK: trackstat client and boss hop version")
