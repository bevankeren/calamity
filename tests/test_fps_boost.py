"""Ultra FPS Boost takes the looks away and nothing a farm or a parry needs."""
import pathlib

from lupa.lua54 import LuaRuntime

src = (pathlib.Path(__file__).parent.parent / "src" / "08b_fps_boost.lua").read_text(encoding="utf-8")
rt = LuaRuntime()
rt.execute(r"""
clock, beats, Enum = 0, {}, { Material = { SmoothPlastic = "smooth" } }
os = { clock = function() clock = clock + cost return clock end }
cost = 0
table.clear = function(t) for k in pairs(t) do t[k] = nil end end
local function signal() local s = { list = {} }
    function s:Connect(f) local c = { f = f } s.list[#s.list + 1] = c function c:Disconnect() c.f = nil end return c end
    function s:Fire(...) for _, c in ipairs(s.list) do if c.f then c.f(...) end end end return s end
local BASE = { Part = true, MeshPart = true, Terrain = true }
function new(class, parent, props)
    local o = { ClassName = class, Name = class, kids = {}, DescendantAdded = signal(), ChildAdded = signal(), CanCollide = true, Transparency = 0, TextureID = "" }
    for k, v in pairs(props or {}) do o[k] = v end
    function o:IsA(c) return c == class or c == "BasePart" and BASE[class] == true end
    function o:GetChildren() return o.kids end
    function o:GetDescendants() local out = {} for _, k in ipairs(o.kids) do out[#out + 1] = k for _, d in ipairs(k:GetDescendants()) do out[#out + 1] = d end end return out end
    function o:FindFirstChild(n) for _, k in ipairs(o.kids) do if k.Name == n then return k end end end
    function o:FindFirstChildOfClass(c) for _, k in ipairs(o.kids) do if k.ClassName == c then return k end end end
    function o:FindFirstAncestorOfClass(c) local p = o.Parent while p do if p.ClassName == c then return p end p = p.Parent end end
    function o:IsDescendantOf(a) local p = o.Parent while p do if p == a then return true end p = p.Parent end return false end
    function o:Destroy() o.gone = true end
    if parent then o.Parent = parent parent.kids[#parent.kids + 1] = o parent.ChildAdded:Fire(o)
        local p = parent while p do p.DescendantAdded:Fire(o) p = p.Parent end end
    return o
end
Workspace, ReplicatedStorage, materials, lighting = new("Workspace"), new("RS"), new("MS"), new("Lighting")
Workspace.Terrain = new("Terrain", Workspace, { Material = "grass" })
LocalPlayer = new("Player") menus = new("PlayerGui", LocalPlayer)
game = { GetService = function(_, n) return n == "MaterialService" and materials or lighting end }
RunService = { Heartbeat = signal() }
regConn = function(c) return c end
ClientCtx = { Cleanups = {} }
map = new("Folder", Workspace, { Name = "Map" })
wall = new("MeshPart", map, { TextureID = "x", Material = "slate", CastShadow = true })
grass = new("Part", map, { CanCollide = false, Material = "grass" })
trigger = new("Part", map, { CanCollide = false, Transparency = 1 })
boss = new("Model", Workspace) torso = new("Part", boss, { Material = "plastic", CanCollide = false, CastShadow = true })
anim, prompt = new("Animator", boss), new("ProximityPrompt", boss, { Enabled = true })
spark = new("ParticleEmitter", ReplicatedStorage, { Enabled = true, Texture = "x" })
skin, look = new("MaterialVariant", materials, { ColorMap = "x" }), new("SurfaceAppearance", wall)
hold, hud = new("ScreenGui", menus, { Name = "QuestIconsHold" }), new("ScreenGui", menus, { Name = "TitanHUD" })
held, shown = new("ImageLabel", hold, { Image = "x" }), new("ImageLabel", hud, { Image = "x" })
""")
rt.execute(src)
g = rt.globals()
boost = g.ClientCtx.FpsBoost
beat = rt.eval("function() RunService.Heartbeat:Fire(0) end")

assert g.wall.TextureID == "x" and boost.left() == 0, "off until it is asked for"
boost.set(True)
beat()
assert boost.left() == 0
assert g.wall.TextureID == "" and g.wall.Material == "smooth" and g.wall.CastShadow is False and g.look.gone
assert g.wall.Transparency == 0 and g.wall.CanCollide, "walls stay where they are"
assert g.grass.Transparency == 1 and g.trigger.Transparency == 1
assert g.torso.Transparency == 0 and g.torso.Material == "plastic", "fighters stay visible"
assert g.prompt.Enabled and not g.anim.gone and g.Workspace.Terrain.Material == "grass"
assert g.spark.Texture == "" and g.spark.Enabled is False and g.skin.ColorMap == ""
assert g.held.Image == "" and g.shown.Image == "x", "only the invisible holders lose their images"

# what streams in later goes the same way, a new holder too
rt.execute('late = new("Decal", boss, { Texture = "x" }) h2 = new("ScreenGui", menus, { Name = "NewPin" }) i2 = new("ImageLabel", h2, { Image = "x" })')
beat()
assert g.late.Texture == "" and g.i2.Image == ""

# a big load is spread over frames
rt.execute('cost = 0.001 for _ = 1, 50 do new("Decal", boss, { Texture = "x" }) end')
beat()
assert 40 < boost.left() < 50, boost.left()
rt.execute("cost = 0")
boost.set(False)
rt.execute('after = new("Decal", boss, { Texture = "x" })')
beat()
assert g.after.Texture == "x" and boost.left() == 0 and boost.on is False

# the frame limit: never 0, untouched until somebody picks one, and back to what it was
core = (pathlib.Path(__file__).parent.parent / "src" / "01_core_state.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
code = core[core.index("local function limitFps("):core.index("	pcall(function()\n		RunService:Set3dRenderingEnabled", core.index("function ClientCtx.applyPerf()"))] + "end"
rt.execute('ENV, S, caps, cap = {}, { perf = { lowPower = false, fpsCap = 0 } }, {}, 60 '
           'setfpscap = function(v) cap = v caps[#caps + 1] = v end getfpscap = function() return cap end\n' + code)
perf = rt.eval("function(low, own) S.perf.lowPower, S.perf.fpsCap = low, own ClientCtx.applyPerf() return cap end")
assert perf(False, 0) == 60 and len(g.caps) == 0, "loading a config must not touch the limit"
assert [perf(True, 0), perf(False, 0), perf(False, 144), perf(True, 144), perf(False, 144), perf(False, 0)] == [25, 60, 144, 25, 144, 60]
rt.execute("getfpscap = nil")
assert [perf(True, 0), perf(False, 0)] == [25, 240]
assert 0 not in list(g.caps.values()) and "setfpscap(0)" not in core
print("OK: ultra fps boost and frame limit")
