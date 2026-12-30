"""When a boss counts as hurt by us: a hit of a point, or any hit while our grab holds it. Numbers from v1347."""
import pathlib

from lupa.lua54 import LuaRuntime

src = (pathlib.Path(__file__).parent.parent / "src" / "09_automation_engine.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
at = src.index("	function InstaKill.isHurt(")
rt = LuaRuntime()
rt.execute("InstaKill, ClientCtx, PING = {}, { getPingMs = function() return PING end }, 250\n" + src[at:src.index("\n	end\n", at) + 6])
g = rt.globals()
hurt = g.InstaKill.isHurt
assert not hurt(1514, 1514, 0.5, 10) and not hurt(1513.2, 1514, 0.5, 10), "nothing pressed: that is old bleeding"
assert hurt(1512.9, 1514, 30, 10), "a whole point is a hit from any distance"
g.PING, g.InstaKill.pressedAt = 463, 23.69
assert hurt(1513.2, 1514, 0.6, 24.36) and hurt(1513.2, 1514, 0.6, 25.7), "Higuruma, No Cursed Energy, Strength 1"
assert not hurt(1514, 1514, 0.6, 24.3), "held, but not hit yet: killed like that nobody is paid"
assert not hurt(1513.2, 1514, 3.0, 24.36), "the grab missed"
assert not hurt(1513.2, 1514, 0.6, 27), "the grab is long over"
g.PING, g.InstaKill.pressedAt = 251, 9.85
assert hurt(1584.2, 1585, 0.4, 10.5)
assert src.count("InstaKill.isHurt(") == 3 and "armed.full - 1" not in src and "tries == 0 and hum.Health > full - 1" not in src
free = (pathlib.Path(__file__).parent.parent / "main_free.lua").read_text(encoding="utf-8")
assert "isHurt" not in free
print("OK: grab hits")
