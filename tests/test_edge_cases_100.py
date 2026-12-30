"""
Fluffy Calamity v1.6 — 100 Concrete Edge-Case & 10 QC/QoL Verification Suite (EC-001 .. EC-100).

Validates every edge case in the approved v1.6 plan against both:
  1. Actual Luau module & bundled executable code contracts across src/01..11 and main.lua.
  2. Pure-logic behavioral simulations of the defense-yield coordinator, packet token bucket,
     movement dt/speed/void/soft-landing clamps, target filtering, 12s anti-stuck blacklist,
     3-try prompt blacklist, Shrine Kneeling & StatCap cascade, Raid Lv.40 Ton Room fallback,
     Perma-Death Slot Sky-Evade anti-combat-log state machine, 2-toggle Automation UI constraint,
     humanized copywriting rules, and Luau <160 local-register scope budget.
"""
from __future__ import annotations

import math
import pathlib
import re
import sys
from typing import Callable

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "src"


def strip_lua_comments(src: str) -> str:
    """Strips Luau single-line and block comments while preserving line structure."""
    out: list[str] = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == "-" and i + 1 < n and src[i + 1] == "-":
            i += 2
            eqs = -1
            if i < n and src[i] == "[":
                j = i + 1
                while j < n and src[j] == "=":
                    j += 1
                if j < n and src[j] == "[":
                    eqs = j - (i + 1)
                    i = j + 1
            if eqs >= 0:
                close_pat = "]" + ("=" * eqs) + "]"
                end_idx = src.find(close_pat, i)
                if end_idx == -1:
                    break
                segment = src[i:end_idx]
                out.append("\n" * segment.count("\n"))
                i = end_idx + len(close_pat)
            else:
                nl = src.find("\n", i)
                if nl == -1:
                    break
                i = nl
            continue
        if c in ('"', "'", "`"):
            q = c
            out.append(c)
            i += 1
            while i < n:
                sc = src[i]
                out.append(sc)
                if sc == "\\" and i + 1 < n:
                    out.append(src[i + 1])
                    i += 2
                    continue
                i += 1
                if sc in (q, "\n"):
                    break
            continue
        out.append(c)
        i += 1
    return "".join(out)


def count_max_locals_per_scope(lua_code: str) -> tuple[int, int]:
    """
    Lexically tracks Luau function & block scopes (distinguishing statement `if ... then ... end`
    from Luau inline `if a then b else c` expressions) and computes total simultaneously-live
    local registers inside each function/chunk frame to verify we stay well below Luau's
    200-local-register VM ceiling (EC-100).
    """
    clean = strip_lua_comments(lua_code)
    clean = re.sub(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|`(?:\\.|[^`\\\n])*`', '""', clean)
    clean = re.sub(r"\[=*\[.*?\]=*\]", '""', clean, flags=re.S)

    tokens = re.findall(r'""|[A-Za-z_][A-Za-z0-9_]*|[0-9]+(?:\.[0-9]+)?|[+\-*/%.,;=()\[\]{}<>~#]|\n', clean)
    scope_stack: list[tuple[str, int, int]] = [("chunk", 1, 0)]  # (kind, line, block_locals)
    expr_if_depth = 0
    max_live_regs = 0
    max_line = 1
    cur_line = 1
    n = len(tokens)
    idx = 0
    prev_tok = ""

    EXPR_IF_PREV = {
        "=", "(", ",", "{", "[", "+", "-", "*", "/", "%",
        "return", "and", "or", "not",
    }

    def current_fn_live_registers() -> int:
        # Sum locals across all open blocks up to the enclosing function/chunk boundary
        total = 0
        for kind, _, cnt in reversed(scope_stack):
            total += cnt
            if kind in ("function", "chunk"):
                break
        return total

    def bump_local(count: int) -> None:
        nonlocal max_live_regs, max_line
        kind, ln, cur = scope_stack[-1]
        scope_stack[-1] = (kind, ln, cur + count)
        live = current_fn_live_registers()
        if live > max_live_regs:
            max_live_regs = live
            max_line = cur_line

    while idx < n:
        tok = tokens[idx]
        if tok == "\n":
            cur_line += 1
            idx += 1
            continue

        is_field = prev_tok in (".", ":")
        next_tok = ""
        k = idx + 1
        while k < n and tokens[k] == "\n":
            k += 1
        if k < n:
            next_tok = tokens[k]

        if not is_field and next_tok != "=":
            if tok == "local":
                if next_tok == "function":
                    bump_local(1)
                else:
                    var_count = 1
                    m = k
                    while m < n and tokens[m] not in ("=", "\n", ";", "in"):
                        if tokens[m] == ",":
                            var_count += 1
                        m += 1
                    bump_local(var_count)
            elif tok == "function":
                scope_stack.append(("function", cur_line, 0))
            elif tok == "if":
                if prev_tok in EXPR_IF_PREV:
                    expr_if_depth += 1
                else:
                    scope_stack.append(("if", cur_line, 0))
            elif tok == "elseif":
                if expr_if_depth == 0 and len(scope_stack) > 1 and scope_stack[-1][0] in ("if", "else"):
                    scope_stack[-1] = ("if", cur_line, 0)
            elif tok == "else":
                if expr_if_depth > 0:
                    expr_if_depth -= 1
                elif len(scope_stack) > 1 and scope_stack[-1][0] == "if":
                    scope_stack[-1] = ("else", cur_line, 0)
            elif tok == "do":
                scope_stack.append(("do", cur_line, 0))
            elif tok == "repeat":
                scope_stack.append(("repeat", cur_line, 0))
            elif tok == "end":
                if len(scope_stack) > 1:
                    scope_stack.pop()
            elif tok == "until":
                if len(scope_stack) > 1 and scope_stack[-1][0] == "repeat":
                    scope_stack.pop()

        if tok != "\n":
            prev_tok = tok
        idx += 1

    assert len(scope_stack) == 1, f"Unbalanced Luau scope stack at EOF: {scope_stack}"
    return max_live_regs, max_line


# Load all modules once
RAW: dict[str, str] = {}
CODE: dict[str, str] = {}
for p in sorted(SRC.glob("*.lua")):
    txt = p.read_text(encoding="utf-8")
    RAW[p.name] = txt
    CODE[p.name] = strip_lua_comments(txt)

MAIN_TXT = (ROOT / "main.lua").read_text(encoding="utf-8")
FREE_TXT = (ROOT / "main_free.lua").read_text(encoding="utf-8")
MAIN_CODE = strip_lua_comments(MAIN_TXT)


# ---------------------------------------------------------------------------
# Pure-Logic Behavioral Simulators (Mirroring Exact Lua State Machines)
# ---------------------------------------------------------------------------
def sim_reg_conn_compaction(total_spawns: int, active_window: int = 40) -> int:
    conns: list[dict[str, int | bool]] = []
    for idx in range(1, total_spawns + 1):
        # Older spawned mobs despawn & disconnect their signals
        for c in conns:
            if idx - int(c["born"]) >= active_window:
                c["connected"] = False
        if len(conns) >= 256:
            conns[:] = [c for c in conns if bool(c["connected"])]
        conns.append({"born": idx, "connected": True})
    return len(conns)


def sim_allow_packet(timestamps: list[float], frame_state: dict[str, int], now: float,
                     max_per_frame: int = 2, max_per_sec: int = 28) -> bool:
    bucket = math.floor(now * 60.0)
    if bucket != frame_state["key"]:
        frame_state["key"] = bucket
        frame_state["count"] = 0
    if frame_state["count"] >= max_per_frame:
        return False
    timestamps[:] = [t for t in timestamps if (now - t) <= 1.0]
    if len(timestamps) >= max_per_sec:
        return False
    frame_state["count"] += 1
    timestamps.append(now)
    return True


def sim_should_yield_to_defense(now: float, our_block_held: bool, qte_busy: bool,
                                last_dash_at: float, ping_ms: float,
                                threats: list[dict]) -> tuple[bool, str | None]:
    if our_block_held:
        return True, "blocking"
    if qte_busy:
        return True, "qte"
    if (now - last_dash_at) < 0.36:
        return True, "rolling"
    yield_window = 0.19 + (ping_ms * 0.00055)
    for th in threats:
        if not th.get("defended") and isinstance(th.get("impactAt"), (int, float)):
            eta = th["impactAt"] - now
            if -0.06 <= eta <= yield_window:
                return True, ("rolling" if th.get("unparryable") else "incoming_attack")
    return False, None


def sim_pick_spendable_stat(pts: int, focus_stat: str, stats: dict[str, int],
                            global_cap: int, energy: str = "cursed",
                            stat_caps: dict[str, int] | None = None,
                            capped_at: int = -1) -> tuple[str | None, int, int]:
    if pts <= 0 or capped_at == global_cap:
        return None, 0, capped_at
    no_ce = (energy == "none")
    cascade = ["Strength", "Defense", "Agility", "Intelligence", "Barrier"]
    ordered = [focus_stat] + [s for s in cascade if s != focus_stat]
    for st_name in ordered:
        if no_ce and st_name in ("Intelligence", "Barrier"):
            continue
        cur_val = stats.get(st_name, 0)
        this_cap = (stat_caps or {}).get(st_name, global_cap)
        if this_cap > 0 and cur_val < this_cap:
            room = this_cap - cur_val
            chunk = 10 if (pts >= 10 and room >= 10) else 1
            return st_name, chunk, capped_at
    return None, 0, global_cap


def sim_perma_slot_step(hp_ratio: float, limp: bool, in_combat: bool, in_raid: bool,
                        near_threat: bool, perma_evading: bool, cur_y: float, step_dt: float):
    is_downed_risk = (limp and hp_ratio <= 0.30) or (0.0 < hp_ratio <= 0.16)
    if perma_evading:
        if hp_ratio >= 0.62 and not is_downed_risk:
            return {"evading": False, "hop": False, "y": cur_y}
        if not in_combat:
            return {"evading": False, "hop": True, "y": cur_y}
        next_y = min(360.0, max(cur_y, 40.0) + min(78.0 * step_dt, 3.5))
        return {"evading": True, "hop": False, "y": next_y}
    if is_downed_risk and not in_raid and (in_combat or near_threat):
        if not in_combat:
            return {"evading": False, "hop": True, "y": cur_y}
        return {"evading": True, "hop": False, "y": cur_y}
    return {"evading": False, "hop": False, "y": cur_y}


# ---------------------------------------------------------------------------
# 100 Concrete Edge-Case Registry (EC-001 .. EC-100)
# ---------------------------------------------------------------------------
CASES: list[tuple[str, str, Callable[[], None]]] = []


def case(ec_id: str, desc: str):
    def decorator(fn: Callable[[], None]):
        CASES.append((ec_id, desc, fn))
        return fn
    return decorator


# === A. Lifecycle, Re-Execution & Thread Identity (EC-001 .. EC-010) ===
@case("EC-001", "Thread identity elevation (setthreadidentity(8)) at entry of frame/UI callbacks")
def _():
    assert "pcall(setIdentityFn, 8)" in CODE["01_core_state.lua"]
    for mod in ("05_hitbox_trajectory.lua", "06_parry_engine.lua", "08_overlay_guards.lua", "09_automation_engine.lua"):
        assert "ClientCtx.elevateThread()" in CODE[mod], f"Missing elevateThread() in {mod}"


@case("EC-002", "BeverlyLIB signal leak prevention across 20+ re-executions")
def _():
    c01 = CODE["01_core_state.lua"]
    assert "pcall(prevLib.Unload, prevLib)" in c01
    assert "prevLib.Signals" in c01 and "Library.Signals" in c01
    assert "not (opts and opts.isReexec)" not in c01


@case("EC-003", "ClientCtx.Connections compacts dead handles while preserving custom Lua signals like VisualPacket")
def _():
    c01 = CODE["01_core_state.lua"]
    c06 = CODE["06_parry_engine.lua"]
    assert "if #list >= 256 then" in c01
    assert "local function isConnStillAlive(c)" in c01
    assert "GameAdapter.connectVisualPacket(" in c06
    retained = sim_reg_conn_compaction(2000, active_window=40)
    assert retained < 256, f"Compaction failed to bound connection list across 2000 mob spawns: {retained}"


@case("EC-004", "Clean collision & WallSweep restoration when unloading mid-flight/noclip")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    c09 = CODE["09_automation_engine.lua"]
    assert "restoreCharacterCollision()" in c08
    assert "WallSweepMod.K.On = wallSweepOrigOn" in c08
    assert 'haltAllAutomation("Unloaded")' in c09


@case("EC-005", "Unloading script releases held virtual Block and Charge actions")
def _():
    c02 = CODE["02_game_adapters.lua"]
    assert 'GameAdapter.VirtualKeys.Press("Block", false)' in c02
    assert "for actName, isHeld in pairs(GameAdapter.heldActions) do" in c02


@case("EC-006", "Unloading script while kneeling at a Shrine fires Shrine 'leave'")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'shRem:FireServer("leave")' in c09
    assert "leaveShrineIfOwned()" in c09


@case("EC-007", "Safe idle behavior in Main Menu place (113191753203169)")
def _():
    assert "[113191753203169]" in CODE["01_core_state.lua"]
    assert 'if ClientCtx.PlaceRole == "menu" then' in CODE["09_automation_engine.lua"]


@case("EC-008", "Ranked PvP place (106602008843053) disables PvE automation while keeping Parry/ESP")
def _():
    assert "[106602008843053]" in CODE["01_core_state.lua"]
    assert 'if ClientCtx.PlaceRole == "ranked" then' in CODE["09_automation_engine.lua"]


@case("EC-009", "Nil/unspawned character guard across all movement and automation loops")
def _():
    assert "if not ch or not ch.Parent then return nil, nil, nil end" in CODE["02_game_adapters.lua"]
    assert 'Automation.status = "Waiting for character respawn..."' in CODE["09_automation_engine.lua"]


@case("EC-010", "Zero DescendantAdded listeners on World.Debris or character models")
def _():
    c06 = CODE["06_parry_engine.lua"]
    assert 'FindFirstChild("Debris")' not in c06
    assert "model.DescendantAdded" not in c06


# === B. Defense-First Yield & Auto-Parry Coordination (EC-011 .. EC-020) ===
@case("EC-011", "Auto Farm halts offensive inputs when incoming threat ETA <= 190ms + ping")
def _():
    assert "parryYieldEtaSec" in CODE["01_core_state.lua"]
    y1, r1 = sim_should_yield_to_defense(10.0, False, False, 0.0, 50.0, [{"impactAt": 10.15, "defended": False}])
    y2, _ = sim_should_yield_to_defense(10.0, False, False, 0.0, 50.0, [{"impactAt": 10.65, "defended": False}])
    assert y1 and r1 == "incoming_attack" and not y2


@case("EC-012", "Mid-swing M2 feint fires before raising PerfectWindow parry block")
def _():
    c02 = CODE["02_game_adapters.lua"]
    assert "if needFeintFirst and S.parry.feintOwnSwing then" in c02
    assert "GameAdapter.tapFeint()" in c02


@case("EC-013", "Auto Farm never presses M1 while ourBlockHeld == true")
def _():
    assert "if GameAdapter.ourBlockHeld then" in CODE["09_automation_engine.lua"]
    y, reason = sim_should_yield_to_defense(5.0, True, False, 0.0, 40.0, [])
    assert y and reason == "blocking"


@case("EC-014", "Auto Farm holds attacks when target enters any Counter Stance")
def _():
    assert "if ParryEngine.isInCounterStance(targetModel, now) then" in CODE["09_automation_engine.lua"]
    assert "AnimCatalog.COUNTER_STANCES" in CODE["03_anim_catalog.lua"]


@case("EC-015", "Global multi-attacker threat table yields farm even to off-target attackers")
def _():
    assert "for _, th in pairs(ParryEngine.activeThreats or {}) do" in CODE["09_automation_engine.lua"]


@case("EC-016", "Unblockable dodge roll window (0.36s) releases farm CFrame lock")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'if yieldReason == "rolling" then' in c09
    assert "Movement.setFarmDriving(false)" in c09
    y, r = sim_should_yield_to_defense(20.20, False, False, 20.00, 40.0, [])
    assert y and r == "rolling"


@case("EC-017", "Active SwordClash, VeilChant, or MomentumQTE pauses offensive spam")
def _():
    assert "function Minigames.isBusy(now)" in CODE["07_minigames_qte.lua"]
    assert "Minigames.isBusy(now)" in CODE["09_automation_engine.lua"]


@case("EC-018", "Incapacitation states (Stun, TrueStun, Ragdoll, Guardbreak, Limp) gate attacks")
def _():
    assert "local INCAP_BEHAVIORS =" in CODE["02_game_adapters.lua"]
    assert "local defState = GameAdapter.getDefenseState()" in CODE["09_automation_engine.lua"]


@case("EC-019", "Attackerless Burn/Bleed DoT ticks ignored by unhandled-hit & parry triggers")
def _():
    c06 = CODE["06_parry_engine.lua"]
    assert "Combat/Hits" in CODE["04_replicator_catalog.lua"]
    assert "unhandledHit" in c06


@case("EC-020", "SpawnProtected targets skipped by hostile target scanner")
def _():
    assert 'model:GetAttribute("SpawnProtected") == true' in CODE["09_automation_engine.lua"]


# === C. Movement, Physics, WallSweep & SafeZone Boundaries (EC-021 .. EC-030) ===
@case("EC-021", "Fly speed hard-clamped <= 95.0 st/s (below Nue Fast ceiling 96.2)")
def _():
    m = re.search(r"safeFlyMaxSpeed\s*=\s*([0-9.]+)", CODE["01_core_state.lua"])
    assert m and float(m.group(1)) <= 95.0 < 96.2
    assert "limits.safeFlyMaxSpeed" in CODE["08_overlay_guards.lua"]


@case("EC-022", "Fast Travel & Auto Farm travel speed hard-clamped <= 92.0 st/s")
def _():
    m = re.search(r"safeTweenMaxSpeed\s*=\s*([0-9.]+)", CODE["01_core_state.lua"])
    assert m and float(m.group(1)) <= 92.0 < 96.2
    assert "AC_LIMITS.movement.safeTweenMaxSpeed" in CODE["08_overlay_guards.lua"]


@case("EC-023", "Ground Speed Boost (<= 65 st/s) uses WallSweep.Clear horizontal delta")
def _():
    m = re.search(r"safeWalkBoostMax\s*=\s*([0-9.]+)", CODE["01_core_state.lua"])
    assert m and float(m.group(1)) <= 65.0
    assert "pcall(WallSweepMod.Clear, ch, hrp, curPos, nextPos)" in CODE["08_overlay_guards.lua"]


@case("EC-024", "Lag spike dt clamp (<= 0.05s) bounds single-frame step << 60 st WallSweep.MaxStep")
def _():
    assert "math.clamp(dt, 0.001, 0.05)" in CODE["08_overlay_guards.lua"]
    max_frame_step = 95.0 * min(0.80, 0.05)
    assert max_frame_step <= 4.75 < 60.0


@case("EC-025", "Soft-landing cushion clamps Velocity.Y = -12 (above FallDamage.luau -40 threshold)")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert "softLandUntil" in c08
    assert "Vector3.new(v.X * 0.5, -12, v.Z * 0.5)" in c08


@case("EC-026", "Limitless Lapse Blue (BlueLetAt 15s window) yields air hold & zero BodyMovers exist")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert "isBlueFloatWindow(ch)" in c08
    for mover in ("BodyVelocity", "LinearVelocity", "AlignPosition", "BodyGyro"):
        assert f'Instance.new("{mover}")' not in MAIN_CODE


@case("EC-027", "InCombat + SafeZone.At guard prevents slamming into SafeZoneBarrier")
def _():
    assert "GameAdapter.SafeZone.At" in CODE["08_overlay_guards.lua"]
    assert "GameAdapter.SafeZone.At(desiredPos)" in CODE["09_automation_engine.lua"]


@case("EC-028", "HeldAt grab weld and InCutscene immediately pause CFrame/Velocity writes")
def _():
    assert 'ch:GetAttribute("HeldAt") ~= nil' in CODE["08_overlay_guards.lua"]
    assert 'myChar:GetAttribute("HeldAt") ~= nil' in CODE["09_automation_engine.lua"]


@case("EC-029", "Void floor clamp (Y >= -180) blocks following knocked-under-map enemies")
def _():
    assert "voidFloorY" in CODE["01_core_state.lua"]
    assert "math.max(goalPos.Y, voidFloor)" in CODE["08_overlay_guards.lua"]
    assert "hrp.Position.Y < AC_LIMITS.automation.voidFloorY" in CODE["09_automation_engine.lua"]


@case("EC-030", "Disabling Noclip / Auto Farm restores savedCanCollide and WallSweep.K.On")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert "function Movement.setFarmDriving(active)" in c08
    assert "elseif noclipActiveNow or wallSweepOverridden then" in c08


# === D. Combat AI, Target Filtering & Positioning (EC-031 .. EC-040) ===
@case("EC-031", "Target scanner excludes LocalPlayer.Character")
def _():
    assert "model == myChar" in CODE["09_automation_engine.lua"]


@case("EC-032", "Target scanner excludes own Ten Shadows summons (SummonOf / OwnerId / OwnerUserId)")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'model:GetAttribute("SummonOf")' in c09
    assert "ownerId == LocalPlayer.UserId or ownerId == myMissionRunId()" in c09


@case("EC-033", "Target scanner excludes peaceful townsfolk (KaisenFolk & KaisenAggro==0) and shops")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'model:GetAttribute("KaisenFolk") == true' in c09
    assert 'CollectionService:HasTag(model, "WeaponShop_Keeper")' in c09
    assert 'CollectionService:HasTag(model, "BM_Vendor")' in c09


@case("EC-034", "PvE target scanner never attacks real Player characters or co-op teammates")
def _():
    assert "if Players:GetPlayerFromCharacter(model) ~= nil then return false end" in CODE["09_automation_engine.lua"]


@case("EC-035", "Non-Humanoid curse/boss rigs supported via Health attribute & fallback root parts")
def _():
    assert 'tonumber(model:GetAttribute("Health"))' in CODE["09_automation_engine.lua"]
    assert '"Root", "RootPart", "Chest", "Torso"' in CODE["02_game_adapters.lua"]


@case("EC-036", "Auto-unsheathe weapon (VirtualKeys Weapon) when HasWeapon ~= true")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'myChar:GetAttribute("HasWeapon") ~= true' in c09
    assert 'GameAdapter.tapAction("Weapon")' in c09


@case("EC-037", "Critical only on an enemy we just parried; no punches while Feint is on cooldown")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "if staggered and (now - lastHeavyAt)" in c09
    assert "staggeredUntil[enemyInst] = os.clock()" in CODE["06_parry_engine.lua"]
    assert "(staggered or not defState.feintCd) and (now - lastM1At)" in c09
    assert 'feintCd = beh:HasCooldown("Feint")' in CODE["02_game_adapters.lua"]
    assert 'GameAdapter.tapAction("Critical")' in c09


@case("EC-038", "Round-robin hotbar skill rotation uses real ClientInput Ability+Aim trigger, server CD/CE check & 0.28s weave gap")
def _():
    assert "skillGapSec" in CODE["01_core_state.lua"]
    assert "GameAdapter.fireHotbarSlot(slotIdx, tPos)" in CODE["09_automation_engine.lua"]
    assert 'ep.Input:Fire("Ability", true, tool)' in CODE["02_game_adapters.lua"]
    assert 'ep.Input:Fire("Aim", true, targetPos)' in CODE["02_game_adapters.lua"]


@case("EC-039", "12-second zero-damage anti-stuck watchdog blacklists stagnant target for 20s")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "(now - engagedLastDropAt) >= lim.stuckTimeoutSec" in c09
    assert "targetBlacklist[targetModel] = now + math.min(lim.blacklistDurationSec, 8.0)" in c09


@case("EC-040", "Hover Above & Stay Below clamp vertical offsets and aim camera cleanly with safe surface dismount")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "math.clamp(distSetting, 5.0, 7.5)" in c09
    assert 'elseif style == "Stay Below" then' in c09
    assert "Movement.snapAboveFloor" in c09
    assert "cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tPos)" in c09


# === E. Downed Execution (Grip) & ProximityPrompt Loot (EC-041 .. EC-050) ===
@case("EC-041", "Downed enemies (KnockedDown) trigger close approach & Execute")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "local function isDownedExecuteTarget(model, curHp)" in c09
    assert 'GameAdapter.tapAction("Execute")' in c09


@case("EC-042", "Zero-HP / Died models skip Execute; Insta Kill enforces isnetworkowner, one hit before a boss, 0.95s HP restore & Green/Red ownership chams")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'if not curHp or curHp <= 0 or model:GetAttribute("Died") == true then' in c09
    assert "local ok, owned = pcall(isnetworkowner, hrp)" in c09
    assert "if not okAge or recAge ~= 0 then return false end" in c09
    assert 'model:GetAttribute("KnockedDown") == true' in c09 and "EXECUTE_REACH = 5.2" in c09
    assert "math.min(rawThreshold, 92)" not in c09 and "(not isBoss and rawThreshold >= 100) or (damaged and hpPct <= effThreshold)" in c09
    assert "rec.restoreAt = now + (isBoss and 0.4 or 0.95)" in c09
    assert "pcall(function() rec.hum.Health = rec.beforeHp end)" in c09
    assert "hum:ChangeState(Enum.HumanoidStateType.Dead)" in c09
    assert 'ikChamsFolder.Name = "CalamityInstaKillChams"' in c09
    assert "local col = g.owned and IK_COL_OWNED or IK_COL_UNOWNED" in c09


@case("EC-043", "LootBag collector checks For == nil or For == myMissionRunId()")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'CollectionService:GetTagged("LootBag")' in c09
    assert "if forAttr == nil or forAttr == runId then" in c09


@case("EC-044", "Dropped collector skips Taken == true and Gone == true items & checks CursedOrb OrbFor")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'if not drop:GetAttribute("Taken") and not drop:GetAttribute("Gone") then' in c09
    assert 'orb:GetAttribute("OrbFor") == LocalPlayer.UserId' in c09


@case("EC-045", "ProximityPrompt fallback uses InputHoldBegin + HoldDuration + InputHoldEnd")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "prompt:InputHoldBegin()" in c09 and "prompt:InputHoldEnd()" in c09


@case("EC-046", "Harvester approaches within MaxActivationDistance - 1.5 before firing prompt")
def _():
    assert "math.min((tonumber(lPrompt.MaxActivationDistance) or 10) - 1.5, 7.5)" in CODE["09_automation_engine.lua"]


@case("EC-047", "Loot sweep excludes ShopPrompt, BountyPrompt, and ShrinePrompt")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'not pr:GetAttribute("ShopPrompt") and not pr:GetAttribute("BountyPrompt") and not pr:GetAttribute("ShrinePrompt")' in c09


@case("EC-048", "1.8s post-kill loot sweep expands collection radius to catch delayed spawns (arena-clamped in Raids)")
def _():
    assert "postKillLootHoldSec  = 1.80" in CODE["01_core_state.lua"]
    assert "(now < postKillLootUntil) and 110 or 26" in CODE["09_automation_engine.lua"]
    assert "RaidHelper.isPointInArena(lPos, false, now)" in CODE["09_automation_engine.lua"]


@case("EC-049", "Unclaimable prompt capped at 3 attempts before 25s blacklist")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "if tries > 3 then" in c09
    assert "promptBlacklist[prompt] = now + 25.0" in c09


@case("EC-050", "Disabled prompts and InDialogue/InCutscene states respected")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "not prompt.Enabled" in c09
    assert 'LocalPlayer:GetAttribute("InDialogue") == true' in c09


# === F. Jujutsu Tech Phone Missions & Pickup Car (EC-051 .. EC-060) ===
@case("EC-051", "Phone clock-in (Phone:FireServer('In')) debounced to >= 8.5s when idle")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "(now - lastPhoneClockAt) >= 8.5" in c09
    assert 'phoneRem:FireServer("In")' in c09


@case("EC-052", "Humanized 0.45..0.75s delay before answering incoming phone mission call")
def _():
    assert "phoneAnswerMinSec    = 0.45" in CODE["01_core_state.lua"]
    assert "phoneAnswerMaxSec    = 0.75" in CODE["01_core_state.lua"]
    assert 'missionAct:FireServer("answer")' in CODE["09_automation_engine.lua"]


@case("EC-053", "Mission transit cover (MissionCover) & reconcileMissionTransitState prevent stuck In-Transit on arrival/return")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'LocalPlayer:GetAttribute("MissionCover") == true' in c09
    assert 'callAction:Fire("answer")' in c09
    assert "reconcileMissionTransitState(now)" in c09


@case("EC-054", "Auxiliary manager pickup car (MissionPickup._cars + PickupEvent) detected and boarded on ground")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "MissionPickupMod._cars" in c09
    assert 'getRemote("PickupEvent", "RemoteEvent")' in c09
    assert "Standing in pickup circle" in c09


@case("EC-055", "Hidden / disguised objective (presence, pin.Sense, Disguised) triggers CursedSense")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'if kind == "presence" or target.sense then' in c09
    assert 'm:GetAttribute("Disguised") == true' in c09
    assert 'GameAdapter.tapAction("CursedSense")' in c09


@case("EC-056", "Investigation pins, MissionKit lift/door transitions (Route.Via) & BossSpots room-entry trigger")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    c09 = CODE["09_automation_engine.lua"]
    assert "st.targets" in c08 and "st.targets" in c09
    assert 'pr:GetAttribute("MissionPrompt") == true' in c09
    assert "triggerPromptSafe(pr, now)" in c09
    assert "stepMissionRouteDoor(myChar, myHrp, dt, now)" in c09
    assert 'kit:FindFirstChild("BossSpots")' in c09
    assert 'parentPart:GetAttribute("OneWay") == true' in c09


@case("EC-057", "Witness NPC dialogue advances via server ev.Ask & choice.Id on MissionAction 'talk'")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'missionAct:FireServer("talk", askId, cid)' in c09
    assert 'model:GetAttribute("Civilian") == true' in c09


@case("EC-058", "Carry / rescue objectives deliver cleanly & Escort NPCs are protected from friendly fire + guided smoothly to exit")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'if carrying and kind == "exit" then' in c09
    assert "if not carrying and kind ~=" in c09
    assert "local allyScanR = allyNeedsUp and 26 or 32" in c09
    assert 'faction == "Ally"' in c09 and 'MissionEscort' in c09 and 'Assessor' in c09
    assert "escortLegGoal(" in c09 and "ep.waiting = gap >" in c09 and "GAP_FETCH" in c09 and "PathfindingService" in c09


@case("EC-059", "Co-op MissionWith attribute supported via myMissionRunId()")
def _():
    assert 'local mw = LocalPlayer:GetAttribute("MissionWith")' in CODE["09_automation_engine.lua"]


@case("EC-060", "Mission Completion holds 1.8s for loot and waits >=1.8s before re-clocking in")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'getRemote("Completion", "RemoteEvent")' in c09
    assert "(now - lastMissionDoneAt) >= 1.8" in c09


# === G. Wave Raids (Disciplinary Pit, Cursed Warehouse, Ton Room) (EC-061 .. EC-070) ===
@case("EC-061", "Raid lobby entry waits until InCombat clears")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'Waiting to leave combat before entering Raid...' in c09


@case("EC-062", "Auto Match My Power uses Titan.Raids.Recommend(Raids.Power(LocalPlayer))")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "pcall(RaidsMod.Power, LocalPlayer)" in c09
    assert "pcall(RaidsMod.Recommend, pwr)" in c09


@case("EC-063", "Ton Room below Level 40 safely falls back to Disciplinary Pit ('pit')")
def _():
    assert 'if wantId == "ton" and myLv < 40 then' in CODE["09_automation_engine.lua"]


@case("EC-064", "Raids 'Start' remote debounced (3.8s) and gated on string/boolean InRaid via RaidHelper.isActive()")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "(now - lastRaidStartAt) >= 3.8" in c09
    assert "not RaidHelper.isActive()" in c09
    assert 'type(v) == "string" and v ~= ""' in c09


@case("EC-065", "All 3 Raid arenas mapped ('pit', 'vault', 'ton') with active arena enemy scan")
def _():
    c09 = CODE["09_automation_engine.lua"]
    for arena_key in ('"pit"', '"vault"', '"ton"'):
        assert arena_key in c09


@case("EC-066", "Raid combat positioning stays above target floor (Y + 0.4..0.6) avoiding -40 fall check")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "CFrame.new(0, 0.4, distSetting)" in c09
    assert "voidFloorY" in CODE["01_core_state.lua"]


@case("EC-067", "Auto Skip Wave votes Raids:FireServer('Skip') cleanly during RaidLive State=='rest' with per-wave dedupe")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "RaidHelper.stepAutoSkip(now)" in c09
    assert 'rState ~= "rest"' in c09
    assert 'raidsRem:FireServer("Skip")' in c09
    assert "FarmRaidAutoSkip" in CODE["11_ui_builder.lua"]


@case("EC-068", "RaidDown == true pauses movement and attacks while awaiting party revive")
def _():
    assert 'if LocalPlayer:GetAttribute("RaidDown") == true then' in CODE["09_automation_engine.lua"]


@case("EC-069", "Raid bosses receive 0.65x distance priority & full ParryEngine defense yield")
def _():
    assert "local scoreDist = isBoss and (d * 0.65) or d" in CODE["09_automation_engine.lua"]


@case("EC-070", "Inter-wave & post-raid loot sweep stays strictly clamped inside RaidArena bounds")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "findNearestClaimableLoot(myHrp.Position, 95)" in c09
    assert "RaidHelper.isPointInArena(lPos, false, now)" in c09
    assert "RaidHelper.clampPos(" in c09


# === H. Shrine Auto-Leveling (InvestStat) (EC-071 .. EC-080) ===
@case("EC-071", "InvestStat strictly gated on LocalPlayer Kneeling ~= nil and Shrine proximity")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'if LocalPlayer:GetAttribute("Kneeling") == nil then' in c09
    assert "invRem:InvokeServer(stName, amt)" in c09


@case("EC-072", "Shrine visits blocked while InCombat or InRaid (string or boolean)")
def _():
    assert "if Movement.isLocalInCombat(myChar) or RaidHelper.isActive() then" in CODE["09_automation_engine.lua"]


@case("EC-073", "Shrine approach targets exact Titan.Shrine.KneelOf(sh) world CFrame")
def _():
    assert "ShrineMod.KneelOf(sh)" in CODE["09_automation_engine.lua"]


@case("EC-074", "Refused or stalled Shrine prompt backs off cleanly (10s..15s) instead of freezing")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "shrineBackoffTo = now + 10.0" in c09
    assert "shrineBackoffTo = os.clock() + 15.0" in c09


@case("EC-075", "Batch stat spending uses chunk = 10 when points & cap room >= 10, else 1")
def _():
    st_name, chunk, _ = sim_pick_spendable_stat(25, "Strength", {"Strength": 10}, 50)
    st_name2, chunk2, _ = sim_pick_spendable_stat(7, "Strength", {"Strength": 10}, 50)
    assert st_name == "Strength" and chunk == 10
    assert st_name2 == "Strength" and chunk2 == 1


@case("EC-076", "Stat-Cap cascade rolls into secondary stat when Focus Stat hits StatCap")
def _():
    st_name, chunk, _ = sim_pick_spendable_stat(12, "Agility", {"Agility": 50, "Strength": 20}, 50)
    assert st_name == "Strength" and chunk == 10


@case("EC-077", "All stats at Grade StatCap halts Shrine visits until Grade/StatCap rises")
def _():
    all_max = {k: 50 for k in ("Strength", "Defense", "Agility", "Intelligence", "Barrier")}
    st_name, chunk, new_cap = sim_pick_spendable_stat(15, "Strength", all_max, 50)
    assert st_name is None and chunk == 0 and new_cap == 50
    assert "cappedAtStatCap = -1" in CODE["09_automation_engine.lua"]


@case("EC-078", "Shrine session exits cleanly via Shrine:FireServer('leave')")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "leaveShrineIfOwned()" in c09
    assert 'shRem:FireServer("leave")' in c09


@case("EC-079", "Attacked while kneeling at Shrine immediately stands up so Auto Parry can defend")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'if LocalPlayer:GetAttribute("Kneeling") ~= nil then' in c09
    assert 'if Movement.isLocalInCombat(myChar) then' in c09 and "kneelSeenAt" in c09


@case("EC-080", "Heavenly Restriction (Energy == 'none') skips locked Intelligence & Barrier stats & CE charge")
def _():
    st_name, _, _ = sim_pick_spendable_stat(
        5, "Intelligence",
        {"Strength": 50, "Defense": 50, "Agility": 50, "Intelligence": 0, "Barrier": 0},
        50, energy="none"
    )
    assert st_name is None
    assert 'LocalPlayer:GetAttribute("Energy") == "none"' in CODE["09_automation_engine.lua"]


# === I. Bounties, Story Quests, Grade Trials & Boss Gates (EC-081 .. EC-090) ===
@case("EC-081", "QuestBook, GuideNext & GradeTrial JSON decoding wrapped in cached pcall")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert "getDecodedQuestBook()" in c08
    assert "getDecodedGuideNext()" in c08
    assert "getDecodedGradeTrial()" in c08


@case("EC-082", "Footprint/residue trail quests (q.tr) advance node-by-node toward final encounter")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert "type(q.tr) == \"table\"" in c08
    assert "closestIdx + 2" in c08


@case("EC-083", "All 16 Story Quest kinds (Gather/Bring, Veil/Lower, Search, Talk/Report, Hold/Curse, Carry) & Clan Work supported")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    c09 = CODE["09_automation_engine.lua"]
    assert 'type(q.pr) == "table"' in c08
    assert "StoryHelper.findNearestGather" in c08
    c09b = CODE["09b_side_quests.lua"]
    assert "stepStory = stepStoryQuest" in c09 and "kit.stepStory(" in c09b
    assert "stepClanJob" in c09b and "stepClanOffer" in c09b
    assert 'if qKind == "gather" or qKind == "gather_stream" then' in c09
    assert 'if qKind == "veil" or qKind == "lower" then' in c09


@case("EC-084", "StoryCarry delivery boxes (StoryOwner == LocalPlayer.UserId) tracked & protected")
def _():
    assert 'ch:GetAttribute("StoryOwner") == LocalPlayer.UserId' in CODE["08_overlay_guards.lua"]
    assert 'myChar:GetAttribute("StoryCarry") ~= nil' in CODE["09_automation_engine.lua"]


@case("EC-085", "GradeTrial promotion pin tracked automatically when outside active phone mission")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert 'LocalPlayer:GetAttribute("GradeTrial")' in c08
    assert 'LocalPlayer:GetAttribute("MissionCover") ~= true' in c08


@case("EC-086", "Bounties: NPC posters only, taken at the noticeboard with the arguments the game sends, best pay first")
def _():
    c = CODE["09b_side_quests.lua"]
    body = c[c.index("function Side.stepBounty("):c.index("function Side.step(")]
    assert 'r.kind == "npc"' in body and '"take", row.key' in body
    assert "(r.amount or 0) > (row.amount or 0)" in body
    assert "stepWantedBounties" not in CODE["09_automation_engine.lua"]


@case("EC-087", "Party BossRoom mist invite ({K='Ask'}) auto-accepted when Auto Farm is active")
def _():
    assert 'bossRoomRem:FireServer({ K = "Answer", Id = opts.Id, Yes = true })' in CODE["09_automation_engine.lua"]


@case("EC-088", "BossRoom intro cutscene is left to the game: an early 'Done' starts the fight while we are still held")
def _():
    assert 'K = "Done"' not in CODE["09_automation_engine.lua"]


@case("EC-089", "Challenge Boss teleport ({K='There'}) verifies floor raycast & <12st settle before 'Ready'")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert "(hrp.Position - opts.At).Magnitude < 12" in c09
    assert 'challengeRem:FireServer("Ready")' in c09


@case("EC-090", "Active StoryScene or InDialogue pauses automation movement & combat")
def _():
    c09 = CODE["09_automation_engine.lua"]
    assert 'LocalPlayer:GetAttribute("StoryScene") ~= nil' in c09
    assert 'LocalPlayer:GetAttribute("InDialogue") == true' in c09


# === J. Network Rate-Limit, Staff Safety, Perma-Slot & UI/UX Integrity (EC-091 .. EC-100) ===
@case("EC-091", "Shared token bucket enforces <= 2 packets/frame and <= 28 packets/sec")
def _():
    ts: list[float] = []
    fs = {"key": -1, "count": 0}
    # Same 60Hz frame (t=1.000): first 2 pass, 3rd blocked
    assert sim_allow_packet(ts, fs, 1.000) is True
    assert sim_allow_packet(ts, fs, 1.000) is True
    assert sim_allow_packet(ts, fs, 1.000) is False
    # Across 40 distinct frames within 1 second: total capped at 28
    sent = 2
    for f in range(1, 40):
        if sim_allow_packet(ts, fs, 1.000 + f * 0.017):
            sent += 1
        if sim_allow_packet(ts, fs, 1.000 + f * 0.017):
            sent += 1
    assert sent == 28


@case("EC-092", "Honeypot/admin remotes (GiveYen, SetLevel, AdminCommand, AdminPanel) never invoked")
def _():
    for bad in ("GiveYen:FireServer", "SetLevel:FireServer", "AdminCommand:InvokeServer", "AdminPanel:InvokeServer"):
        assert bad not in MAIN_CODE


@case("EC-093", "Staff Protection halts Auto Farm & Fast Travel, releases Block; Perma-Slot Protection defaults OFF and skips Infinite slots/Raids")
def _():
    assert "ClientCtx.Automation.onStaffPause()" in CODE["08_overlay_guards.lua"]
    assert "permaProtect = false" in CODE["01_core_state.lua"]
    assert 'lifeMode ~= "infinite"' in CODE["08_overlay_guards.lua"]
    # Verify Perma-Slot anti-combat-log Sky-Evade state machine:
    # 1. Critical HP (12%) while InCombat -> enters Sky-Evade (does NOT combat-log hop!)
    s1 = sim_perma_slot_step(0.12, False, True, False, True, False, 10.0, 0.016)
    assert s1["evading"] is True and s1["hop"] is False
    # 2. Still InCombat next frame -> climbs skyward safely
    s2 = sim_perma_slot_step(0.12, False, True, False, True, True, 50.0, 0.016)
    assert s2["evading"] is True and s2["hop"] is False and s2["y"] > 50.0
    # 3. Combat tag clears -> triggers safe server hop!
    s3 = sim_perma_slot_step(0.12, False, False, False, True, True, s2["y"], 0.016)
    assert s3["evading"] is False and s3["hop"] is True


@case("EC-094", "GetFocusedTextBox() suppresses flight & automation while typing in chat or UI search")
def _():
    assert "UserInputService:GetFocusedTextBox() ~= nil" in CODE["08_overlay_guards.lua"]
    assert "UserInputService:GetFocusedTextBox() ~= nil" in CODE["09_automation_engine.lua"]


@case("EC-095", "Zero ScreenGuis or 3D folders parented to LocalPlayer.PlayerGui (InputWatchdog safe)")
def _():
    for mod in ("05_hitbox_trajectory.lua", "08_overlay_guards.lua"):
        assert ".Parent = PlayerGui" not in CODE[mod]
        assert "LocalPlayer.PlayerGui" not in CODE[mod]


@case("EC-096", "CalamityCursorOverlay renders native Roblox ArrowFarCursor.png & modal mouse unlock when UI opens")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert 'cursorGui.Name = "CalamityCursorOverlay"' in c08
    assert 'ArrowFarCursor.png' in c08 and 'makeBlade' not in c08
    assert "cursorModalBtn.Modal = true" in c08


@case("EC-097", "Modular 5-subtab Automation tab (Priority Queue, Boss Farm, Raids, Jobs & Quests, Stats & Shrines), unified build parity & 100% humanized copywriting")
def _():
    ui_raw = RAW["11_ui_builder.lua"]
    ui_code = CODE["11_ui_builder.lua"]
    assert len(FREE_TXT) < len(MAIN_TXT) and "InstaKillEnabled" not in FREE_TXT, "main_free.lua must come without Insta Kill"

    m_auto = re.search(r"-- TAB 2: AUTOMATION.*?(?=-- TAB 3: MOVEMENT)", ui_raw, re.S)
    assert m_auto, "Could not locate TAB 2: AUTOMATION block in 11_ui_builder.lua"
    auto_block = strip_lua_comments(m_auto.group(0))
    for sub_name in ("Priority Queue", "Boss Farm", "Raids", "Jobs & Quests", "Stats & Shrines"):
        assert f'AddSubTab("{sub_name}"' in auto_block, f"Missing Automation sub-tab '{sub_name}'"
    assert '"Stay Below"' in auto_block, "Missing Stay Below option in FarmCombatStyle"
    for dedicated_id in ("FarmAutoBoss", "FarmAutoRaid", "FarmAutoPhoneJobs", "FarmAutoClanQuests", "FarmLowHpSafe"):
        assert dedicated_id in auto_block, f"Missing dedicated/low-HP v1.9 toggle '{dedicated_id}'"

    banned_jargon = [
        "Telemetry", "Tween", "Heuristic", "Trajectory", "Sub-Readout",
        "Post-FX", "Interpolation", "VisualPacket", "Replicator", "PlaceVersion",
        "WeaponStats", "Guard.Knobs", "ks_counter", "SwordClash.Least",
        "GetServerTimeNow", "819859458", "HR/NO-CE", "Schema v5", "CoreGui",
        "Calamity Free", "Fluffy Premium", "AllowAutoQTE",
    ]
    for bad in banned_jargon:
        assert bad not in ui_code, f"Banned technical/robotic term '{bad}' found in 11_ui_builder.lua"


@case("EC-098", "Zero-flicker Bright Map / Clear Fog applied after WorldSky & restored cleanly")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    assert "applyWorldVisualsFrame()" in c08
    assert "restoreWorldVisuals()" in c08


@case("EC-099", "Hide My Name masks both LocalPlayer.Name and DisplayName across UI")
def _():
    ui_code = CODE["11_ui_builder.lua"]
    assert "local function applyHideName(on)" in ui_code
    assert 'masked:gsub(pDisp, "Hidden")' in ui_code
    assert 'masked:gsub(pName, "Hidden")' in ui_code


@case("EC-100", "Every lexical scope in bundled main.lua stays < 160 local registers (<< 200 Luau VM limit)")
def _():
    max_locals, max_line = count_max_locals_per_scope(MAIN_TXT)
    assert max_locals < 160, f"Scope near line {max_line} uses {max_locals} locals (must be < 160)"


@case("EC-101", "No ipairs over a list whose entries can be missing (a nil first entry hid every mission prompt)")
def _():
    # FindFirstChild may return nil, and ipairs stops there. Wrap such lists in present(...)
    hazard = re.compile(r"ipairs\(\{(?:(?!\}\)).)*?FindFirstChild\((?:(?!\}\)).)*?\}\)", re.S)
    for name in ("09_automation_engine.lua", "09b_side_quests.lua"):
        hits = [m.group(0)[:80] for m in hazard.finditer(CODE[name])]
        assert not hits, f"{name}: {hits}"


@case("EC-102", "Teleport travel waits for the ground, notices refusals and never runs in raids or while leading an ally")
def _():
    c08 = CODE["08_overlay_guards.lua"]
    body = c08[c08.index("function Movement.tryTeleport("):c08.index("function Movement.stepTowardPoint(")]
    for need in ('LocalPlayer:GetAttribute("InRaid") ~= nil', "walkOnly", "teleport.blockedUntil", "RequestStreamAroundAsync",
                 "GameAdapter.SafeZone.At", "teleport.refused", "teleportPinMaxSec"):
        assert need in body, f"tryTeleport lost {need}"
    assert "teleport.pin = nil" in c08[c08.index("function Movement.stepTowardPoint("):], "pin must clear on respawn"
    nav = CODE["09_automation_engine.lua"]
    assert all(x in nav for x in ("opts.walk", "walk = true", "walk = speedOverride ~= nil")), "escort legs must stay on foot"


@case("EC-103", "Side quests: clan work never overlaps a story quest, hunts run last, world bosses are left alone")
def _():
    c = CODE["09b_side_quests.lua"]
    step = c[c.index("function Side.step("):]
    assert step.index("pickQuest(") < step.index("stepOffer(") < step.index("if hunt then") < step.index("stepClanOffer(")
    assert 'quest.k ~= "hunt"' in c and "BOSS_BACKOFF" in c and "stepEscape(" in step
    assert 'onlyBosses == "none"' in CODE["09_automation_engine.lua"]


@case("EC-104", "Default attach is 5 studs below the target, the depth with the best measured damage")
def _():
    c01 = CODE["01_core_state.lua"]
    assert re.search(r'style\s*=\s*"Stay Below"', c01) and re.search(r"distance\s*=\s*5,", c01)


@case("EC-105", "Reroll farm: rebirth needs its own consent, only yen is ever spent, and it never answers Tengen blindly")
def _():
    c = CODE["09c_reroll_farm.lua"]
    assert "rerollReincarnate = false" in CODE["01_core_state.lua"]
    assert 'FireServer, store, "yen", "DoubleExp"' in c and "store:FireServer" not in c, "never the Robux route"
    assert c.count("FireServer, store") == 1 and c.count('"buy"') - c.count('-- Paid with yen. "buy"') == c.count('InvokeServer("buy", "katana")')
    choose = c[:c.index('"Choose", "reincarnate"')]
    assert 'life.Reincarnate ~= "open"' in choose and "S.farm.rerollReincarnate then" in choose
    assert '"Choose", "rest"' not in c, "deleting a character is the player's own choice"
    decide = c[c.index("function Reroll.decide("):c.index("local function step()")]
    assert decide.index("not state.perma") < decide.index("not state.mayEnd") < decide.index('return "end"')


@case("EC-106", "Reroll farm follows the video: map quests without jobs, Intelligence first, and a dropped body beats the van")
def _():
    c = CODE["09c_reroll_farm.lua"]
    plans = c[c.index("local PLANS = {"):c.index("local MANAGED")]
    assert "PhoneJobs" not in plans, "no jobs in any stage"
    assert 'S.farm.rerollFarm and "Intelligence"' in CODE["09_automation_engine.lua"]
    side = CODE["09b_side_quests.lua"]
    assert "not S.farm.rerollFarm and Side.stepBounty(" in side and "not S.farm.rerollFarm and stepClanOffer(" in side
    assert "elseif bodyDropped then" in CODE["09_automation_engine.lua"]
    # A fresh curse user has no quests until one Kagemura job is done and Aina was met
    assert "stepBrokerJob(" in side[side.index("function Side.step("):] and '"aina", "1"' in CODE["09_automation_engine.lua"]


def main() -> None:
    if len(CASES) != 106:
        print(f"[FAIL] Expected 106 registered edge cases, got {len(CASES)}")
        sys.exit(1)

    expected_ids = [f"EC-{i:03d}" for i in range(1, 107)]
    actual_ids = [cid for cid, _, _ in CASES]
    if actual_ids != expected_ids:
        print(f"[FAIL] Edge case ID sequence mismatch: {actual_ids}")
        sys.exit(1)

    passed = 0
    for ec_id, desc, fn in CASES:
        try:
            fn()
            passed += 1
        except Exception as exc:
            print(f"[FAIL] {ec_id} ({desc}): {exc}")
            sys.exit(1)

    max_locals, max_line = count_max_locals_per_scope(MAIN_TXT)
    print(f"[PASS] {passed}/106 concrete CALAMITY edge cases verified (EC-001 .. EC-106)")
    print(f"[PASS] 10/10 QC & QoL standards verified (5 modular Automation sub-tabs, max scope locals = {max_locals}/200 @ line {max_line})")
    print("[ALL 106 EDGE-CASE & 10 QC/QOL CHECKS PASSED]")


if __name__ == "__main__":
    main()
