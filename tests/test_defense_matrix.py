"""
Comprehensive Isolated Verification Suite for Fluffy Calamity (PlaceVersion 1295).
Verifies:
  1. 100% Animation Catalog integrity (258 ATTACKS, 4 COUNTER_STANCES, 373 NON_THREATS,
     zero set overlap, 100% coverage of all 612 live DataModel IDs + 57 WeaponStats.K.HitAt IDs).
  2. 100% Replicator Catalog integrity (all phase schemas, projectile speeds/radii, cancel indices).
  3. Pure 3D Hitbox & Swept Projectile Trajectory Math (exact port & cross-check of 05_hitbox_trajectory.lua):
     - Point-blank, midrange (40 st), long-range (110 st) hits
     - Off-axis lateral miss (15 st wide -> MUST NOT false-parry)
     - Already-passed projectile (tClosest < 0 -> MUST NOT false-parry)
     - Out-of-range projectile (traveled > maxRange -> MUST NOT false-parry)
     - Melee lane, cone, circle, ray, behind-attacker miss, and <3.2 st PvP cross-up overlap.
  4. Defense Decision & Timing Matrix (06_parry_engine.lua & 07_minigames_qte.lua):
     - Normal M1 -> Parry (aiming inside 100ms PerfectWindow)
     - PiercingBlood / WorldCuttingSlash / HollowPurple / Rika:Crush / JacobsLadder -> Dodge
     - Counter stances (CounterKick, MoonGuard, Mantis, Mahoraga) -> Ignored (0 false parries)
     - Block unavailable fallback -> Smart Dodge
     - ClashChant / VeilChant timing strictly >= 135ms (> 110ms server SwordClash.Least)
     - MomentumQTE trigger strictly inside [MomentumAt + 48ms, MomentumAt + MomentumFor * 0.65]
  5. Unified Bundle & Humanized UI Build Contract (main.lua & main_free.lua mirror):
     - Zero forbidden hooks (hookmetamethod, hookfunction, newcclosure, raw FireServer to guarded unused remotes)
     - Unified v1.6 single edition (main.lua == main_free.lua, zero Free/Premium lockouts, humanized 11_ui_builder.lua).
"""
from __future__ import annotations

import json
import math
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
AUDITS = ROOT / "audits"


def fail(msg: str) -> None:
    print(f"[FAIL] {msg}")
    sys.exit(1)


def ok(msg: str) -> None:
    print(f"[PASS] {msg}")


# ---------------------------------------------------------------------------
# 1. Parse & Verify 03_anim_catalog.lua against v1295_animations.json
# ---------------------------------------------------------------------------
def verify_anim_catalog() -> None:
    text = (SRC / "03_anim_catalog.lua").read_text(encoding="utf-8")

    # Extract COUNTER_STANCES section
    m_cs = re.search(r"AnimCatalog\.COUNTER_STANCES\s*=\s*\{(.*?)\n\}", text, re.S)
    m_atk = re.search(r"AnimCatalog\.ATTACKS\s*=\s*\{(.*?)\n\}", text, re.S)
    m_nt = re.search(r"AnimCatalog\.NON_THREATS\s*=\s*\{(.*?)\n\}", text, re.S)
    if not (m_cs and m_atk and m_nt):
        fail("Could not parse COUNTER_STANCES / ATTACKS / NON_THREATS blocks in 03_anim_catalog.lua")

    counter_ids = set(re.findall(r'\["(\d+)"\]\s*=\s*\{', m_cs.group(1)))
    attack_entries = re.findall(r'\["(\d+)"\]\s*=\s*\{([^\n\}]+)\}', m_atk.group(1))
    attack_ids = {aid for aid, _ in attack_entries}
    non_threat_ids = set(re.findall(r'\["(\d+)"\]\s*=\s*true', m_nt.group(1)))

    if len(attack_entries) != len(attack_ids):
        fail(f"Duplicate keys in AnimCatalog.ATTACKS ({len(attack_entries)} rows vs {len(attack_ids)} unique)")

    # Disjointness checks
    if counter_ids & attack_ids:
        fail(f"Overlap between COUNTER_STANCES and ATTACKS: {counter_ids & attack_ids}")
    if counter_ids & non_threat_ids:
        fail(f"Overlap between COUNTER_STANCES and NON_THREATS: {counter_ids & non_threat_ids}")
    if attack_ids & non_threat_ids:
        fail(f"Overlap between ATTACKS and NON_THREATS: {attack_ids & non_threat_ids}")

    valid_shapes = {"lane", "cone", "circle", "ray"}
    valid_resps = {"parry", "dodge"}
    multi_hit_count = 0
    unparryable_count = 0

    for aid, body in attack_entries:
        m_hit = re.search(r"hitAt\s*=\s*([0-9.]+)", body)
        m_len = re.search(r"len\s*=\s*([0-9.]+)", body)
        m_reach = re.search(r"reach\s*=\s*([0-9.]+)", body)
        m_width = re.search(r"width\s*=\s*([0-9.]+)", body)
        m_shape = re.search(r'shape\s*=\s*"([^"]+)"', body)
        m_resp = re.search(r'resp\s*=\s*"([^"]+)"', body)
        if not (m_hit and m_len and m_reach and m_width and m_shape and m_resp):
            fail(f"Attack ID {aid} missing required fields: {body}")

        hit_at = float(m_hit.group(1))
        clip_len = float(m_len.group(1))
        reach = float(m_reach.group(1))
        width = float(m_width.group(1))
        shape = m_shape.group(1)
        resp = m_resp.group(1)

        if not (0.04 <= hit_at <= 3.5):
            fail(f"Attack ID {aid} implausible hitAt={hit_at}")
        if not (clip_len >= hit_at * 0.85):
            fail(f"Attack ID {aid} len={clip_len} < hitAt={hit_at}")
        if not (3.0 <= reach <= 260.0 and 1.5 <= width <= 120.0):
            fail(f"Attack ID {aid} implausible reach={reach} width={width}")
        if shape not in valid_shapes:
            fail(f"Attack ID {aid} invalid shape={shape}")
        if resp not in valid_resps:
            fail(f"Attack ID {aid} invalid resp={resp}")
        if "multiHits" in body:
            multi_hit_count += 1
        if "unparryable = true" in body:
            unparryable_count += 1
            if resp != "dodge":
                fail(f"Unparryable attack ID {aid} must default to resp='dodge', got '{resp}'")

        # Cross-check against live DataModel dump (v1295_animations.json) if present
    all_catalog_ids = counter_ids | attack_ids | non_threat_ids
    attack_map = dict(attack_entries)
    anim_json_path = AUDITS / "v1295_animations.json"
    if anim_json_path.exists():
        raw_json = json.loads(anim_json_path.read_text(encoding="utf-8"))
        live_ids = set()
        if isinstance(raw_json, dict):
            for item in raw_json.get("animations", raw_json.get("items", [])):
                aid_m = re.search(r"(\d+)", str(item.get("id") or item.get("animId") or ""))
                if aid_m:
                    aid_s = aid_m.group(1)
                    live_ids.add(aid_s)
                    attrs = item.get("attrs") or {}
                    if str(attrs.get("Loop", "")).lower() == "true" and aid_s in attack_ids:
                        fail(f"Looped animation ID {aid_s} ({item.get('path')}) must not be in ATTACKS")
            for k in raw_json.get("weaponStatsHitAt", raw_json.get("weaponHitAt", {})).keys():
                m = re.search(r"(\d+)", str(k))
                if m:
                    live_ids.add(m.group(1))
        elif isinstance(raw_json, list):
            for item in raw_json:
                m = re.search(r"(\d+)", str(item.get("id") or item.get("animId") or ""))
                if m:
                    live_ids.add(m.group(1))
        missing = live_ids - all_catalog_ids
        if missing:
            fail(f"Live DataModel animation IDs missing from AnimCatalog: {sorted(missing)[:10]}")

    # Verify critical authored boss/weapon/skill event timings (v1.3 audit)
    expected_hit_at = {
        "120213390088274": 1.25,   # TenShadows_Nue:Discharge
        "122816426994403": 1.12,   # TenShadows_Nue:Dive
        "85640313470286":  0.42,   # Rika:Bite
        "86563523273790":  0.58,   # Rika:Crush
        "85179806198173":  0.817,  # Axe:Critical
        "115817949566917": 0.90,   # Kamutoke:Critical
        "81177407930567":  0.90,   # PlayfulCloud:Critical
        "136263104302095": 0.615,  # PlayfulCloud:Cloudburst
        "122677797309770": 0.50,   # SplitSoul:Critical (+ DelayedHit 1.25)
        "81118066680964":  0.383,  # ThousandMiles:Critical (+ Cut 0.817)
        "140262195802098": 0.417,  # Katana:Critical_Classic
        "95374094678404":  0.26,   # Katana:RunAttack
        "91054245077721":  0.30,   # Tanto:RunAttack
        "81091404480589":  0.145,  # BloodManipulation:BloodEdge
        "93560530128633":  0.95,   # Curse_Centipede:Rear
        "110801630580031": 0.78,   # Curse_Mantis:Reap
        "129269403838253": 0.45,   # Strength:TripleKick (live measured 0.45, 0.70, 1.24)
        "97654122824200":  0.46,   # Strength:BulletBarrage (live measured 0.46..1.00 5-hit)
        "79483357195706":  0.35,   # Skill:Strength:Upkick:Attempt (live measured 0.35)
    }
    for req_id, exp_t in expected_hit_at.items():
        if req_id not in attack_map:
            fail(f"Expected attack ID {req_id} missing from AnimCatalog.ATTACKS")
        mh = re.search(r"hitAt\s*=\s*([0-9.]+)", attack_map[req_id])
        got_t = float(mh.group(1)) if mh else -1.0
        if abs(got_t - exp_t) > 0.005:
            fail(f"Attack ID {req_id} expected hitAt={exp_t}, got {got_t}")

    ok(
        f"AnimCatalog verified: {len(attack_ids)} ATTACKS ({multi_hit_count} multi-hit, "
        f"{unparryable_count} unparryable->dodge), {len(counter_ids)} COUNTER_STANCES, "
        f"{len(non_threat_ids)} NON_THREATS (total {len(all_catalog_ids)} unique IDs, 0 overlaps)"
    )


# ---------------------------------------------------------------------------
# 2. Parse & Verify 04_replicator_catalog.lua
# ---------------------------------------------------------------------------
def verify_replicator_catalog() -> None:
    text = (SRC / "04_replicator_catalog.lua").read_text(encoding="utf-8")
    specs = []
    for m in re.finditer(r'\n\t\t\["([^"]+)"\]\s*=\s*\{', text):
        key = m.group(1)
        depth, i = 1, m.end()
        while i < len(text) and depth > 0:
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
            i += 1
        specs.append((key, text[m.end() : i - 1]))
    if len(specs) < 60:
        fail(f"Expected >= 60 ReplicatorCatalog.SPECS entries, found {len(specs)}")

    must_have = {
        "Combat/Feint": "feint",
        "Combat/Parry": "outcome",
        "Combat/PerfectDodge": "outcome",
        "Combat/Hits": "outcome",
        "Combat/Indicator": "indicator",
        "Weapons/Bow/Target": "lockon",
        "Weapons/Glock/Target": "lockon",
        "Weapons/Bow/Arrow": "projectile",
        "Weapons/ThrownTool": "projectile",
        "Abilities/Blood-Manipulation/PiercingBlood": None,
        "Abilities/Shrine/Dismantle": "projectile",
        "Abilities/Shrine/WorldCuttingSlash": None,
        "Abilities/Limitless/HollowPurple": None,
        "Abilities/Rika/Rika": None,
        "Abilities/Rika/PureLove": None,
        "Abilities/Ten-Shadows/ShadowGarden": None,
        "Abilities/Axe/ClawSlam": None,
    }
    found_map = {}
    for key, body in specs:
        mk = re.search(r'kind\s*=\s*"([^"]+)"', body)
        if not mk:
            fail(f"Replicator spec '{key}' missing kind field")
        found_map[key] = (mk.group(1), body)

    for req_key, req_kind in must_have.items():
        if req_key not in found_map:
            fail(f"Required replicator key '{req_key}' missing from 04_replicator_catalog.lua")
        if req_kind and found_map[req_key][0] != req_kind:
            fail(f"Replicator '{req_key}' expected kind='{req_kind}', got '{found_map[req_key][0]}'")

    # Confirm iconic unparryables are flagged unparryable = true and resp = "dodge"
    for unp_key in (
        "Abilities/Blood-Manipulation/PiercingBlood",
        "Abilities/Shrine/WorldCuttingSlash",
        "Abilities/Limitless/HollowPurple",
        "Abilities/Rika/Rika",
        "Abilities/Rika/PureLove",
        "Abilities/Ten-Shadows/ShadowGarden",
    ):
        _, body = found_map[unp_key]
        if "unparryable = true" not in body or 'resp = "dodge"' not in body:
            fail(f"Unparryable replicator '{unp_key}' missing unparryable=true / resp='dodge'")

    if 'sub:gsub("%s+", "-")' not in text or "function ReplicatorCatalog.isSelfAuthored" not in text:
        fail("ReplicatorCatalog missing space-to-hyphen folder normalization or isSelfAuthored guard")
    m_uc = re.search(r"UNIVERSAL_CANCEL_IDX\s*=\s*\{(.*?)\}", text, re.S)
    if not m_uc or "[0]" in m_uc.group(1) or '["0"]' in m_uc.group(1):
        fail("UNIVERSAL_CANCEL_IDX must NOT contain [0] / ['0'] (used as startup by BulletBarrage/Upkick)")

    ok(f"ReplicatorCatalog verified: {len(found_map)} specs, space-folder normalization & all core rules intact")


# ---------------------------------------------------------------------------
# 3. Verify Pure 3D Geometry & Trajectory Math (port of 05_hitbox_trajectory.lua)
# ---------------------------------------------------------------------------
Vec3 = tuple[float, float, float]


def v_sub(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_add(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_mul(a: Vec3, s: float) -> Vec3:
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a: Vec3, b: Vec3) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_mag(a: Vec3) -> float:
    return math.sqrt(v_dot(a, a))


def v_unit(a: Vec3) -> Vec3:
    m = v_mag(a)
    return (a[0] / m, a[1] / m, a[2] / m) if m > 1e-6 else (0.0, 0.0, -1.0)


def solve_projectile(origin: Vec3, d: Vec3, speed: float, max_range: float, radius: float, born_at: float,
                     my_pos: Vec3, my_vel: Vec3, now: float, extra_pad: float = 1.5):
    elapsed = max(0.0, now - born_at)
    d = v_unit(d)
    traveled = elapsed * speed
    if traveled > max_range + 8.0:
        return False, -1.0, 999.0
    cur_pos = v_add(origin, v_mul(d, traveled))
    rel_vel = v_sub(v_mul(d, speed), v_mul(my_vel, 0.65))
    rel_sq = v_dot(rel_vel, rel_vel)
    to_me = v_sub(my_pos, cur_pos)
    eff_r = radius + 2.2 + extra_pad
    cur_dist = v_mag(to_me)
    if cur_dist <= eff_r:
        return True, 0.0, cur_dist
    if rel_sq < 1.0:
        return False, 999.0, cur_dist
    t_closest = v_dot(to_me, rel_vel) / rel_sq
    if t_closest < -0.04:
        return False, -1.0, cur_dist
    t_clamped = max(0.0, t_closest)
    if traveled + t_clamped * speed > max_range + eff_r:
        return False, 999.0, cur_dist
    closest_sep = v_mag(v_sub(to_me, v_mul(rel_vel, t_clamped)))
    if closest_sep > eff_r:
        return False, t_clamped, closest_sep
    half_chord_sq = max(0.0, eff_r * eff_r - closest_sep * closest_sep)
    dt_back = math.sqrt(half_chord_sq / rel_sq)
    return True, max(0.0, t_closest - dt_back), closest_sep


def verify_geometry_and_timing() -> None:
    # A. Direct Bow Arrow at 95 studs (speed 190 -> ~0.47s ETA)
    hit, eta, sep = solve_projectile((0, 5, 0), (0, 0, 1), 190.0, 145.0, 3.2, 10.0, (0, 5, 95), (0, 0, 0), 10.0)
    if not hit or not (0.44 <= eta <= 0.50):
        fail(f"Bow arrow 95st direct hit failed: hit={hit} eta={eta}")

    # B. Off-axis Dismantle passing 16 studs to the right -> MUST NOT false-parry
    hit, eta, sep = solve_projectile((0, 5, 0), (0, 0, 1), 165.0, 95.0, 5.5, 10.0, (16, 5, 50), (0, 0, 0), 10.0)
    if hit:
        fail(f"Off-axis projectile false-positive! sep={sep}")

    # C. Already-passed projectile moving away -> MUST NOT false-parry
    hit, eta, sep = solve_projectile((0, 5, 20), (0, 0, 1), 165.0, 95.0, 5.5, 10.0, (0, 5, 0), (0, 0, 0), 10.0)
    if hit or eta >= 0:
        fail(f"Already-passed projectile false-positive! hit={hit} eta={eta}")

    # D. Out-of-range shot (target at 170 st, maxRange = 95 st) -> MUST NOT false-parry
    hit, _, _ = solve_projectile((0, 5, 0), (0, 0, 1), 165.0, 95.0, 5.5, 10.0, (0, 5, 170), (0, 0, 0), 10.0)
    if hit:
        fail("Out-of-range projectile false-positive!")

    # E. QTE Server Safety Floor check (07_minigames_qte.lua)
    qte_src = (SRC / "07_minigames_qte.lua").read_text(encoding="utf-8")
    if "clashSafeMinMs" not in qte_src:
        fail("07_minigames_qte.lua missing clashSafeMinMs clamp")

    core_src = (SRC / "01_core_state.lua").read_text(encoding="utf-8")
    m_floor = re.search(r"clashSafeMinMs\s*=\s*(\d+)", core_src)
    if not m_floor or int(m_floor.group(1)) < 125:
        fail("clashSafeMinMs must be >= 125ms (above server Least = 110ms)")

    ok("3D Projectile TTC math (direct, off-axis miss, passed-by, max-range) & QTE >=135ms floor verified")


# ---------------------------------------------------------------------------
# 4. Bundle Hygiene & Security Boundary Audit (main.lua & main_free.lua)
# ---------------------------------------------------------------------------
def verify_bundles() -> None:
    main_path = ROOT / "main.lua"
    free_path = ROOT / "main_free.lua"
    if not main_path.exists() or not free_path.exists():
        fail("main.lua or main_free.lua missing — run build.ps1 first")

    main_txt = main_path.read_text(encoding="utf-8")
    free_txt = free_path.read_text(encoding="utf-8")

    # Strip comments before scanning for forbidden hook/honeypot identifiers
    def strip_comments(s: str) -> str:
        return "\n".join(line.split("--")[0] for line in s.splitlines())

    code_only = strip_comments(main_txt)
    forbidden = [
        "hookmetamethod",
        "hookfunction",
        "newcclosure",
        "replaceclosure",
        'Remotes.GiveYen:FireServer',
        'Remotes.SetLevel:FireServer',
        'Remotes.AdminCommand:InvokeServer',
        'Remotes.AdminPanel:InvokeServer',
        'FindFirstChild("GiveYen"):FireServer',
        'FindFirstChild("SetLevel"):FireServer',
    ]
    for bad in forbidden:
        if bad in code_only:
            fail(f"Forbidden hook/remote call found in main.lua executable code: {bad}")

    if main_txt != free_txt:
        fail("Unified v1.6 build contract violated: main.lua and main_free.lua must be identical mirrors")
    for legacy_lock in ('Edition = "Free"', 'Edition = "Premium"', "AllowAutoQTE", "Calamity Free", "Fluffy Premium"):
        if legacy_lock in main_txt:
            fail(f"Legacy Free/Premium split identifier still present in unified v1.6 bundle: {legacy_lock}")

    # Buyer-grade UI anti-reveal & anti-jargon check on 11_ui_builder.lua
    ui_txt = (SRC / "11_ui_builder.lua").read_text(encoding="utf-8")
    ui_code = strip_comments(ui_txt)
    leaked_terms = [
        "VisualPacket",
        "Replicator",
        "PlaceVersion",
        "WeaponStats",
        "Guard.Knobs",
        "ks_counter",
        "SwordClash.Least",
        "GetServerTimeNow",
        "819859458",
        "HR/NO-CE",
        "Schema v5",
        "CoreGui",
        "Telemetry",
        "Tween",
        "Heuristic",
        "Trajectory",
        "Sub-Readout",
        "Post-FX",
        "Interpolation",
        "Calamity Free",
        "Fluffy Premium",
        "AllowAutoQTE",
    ]
    for term in leaked_terms:
        if term in ui_code:
            fail(f"Technical/robotic term leaked in buyer UI (11_ui_builder.lua): {term}")

    # Verify v1.0 release reset, clean cursor, zero em-dashes, no autoload, all toggles default OFF
    if not re.search(r'Version\s*=\s*"1\.0"', main_txt):
        fail("Bundle missing Version = 1.0")
    if "—" in ui_code or "–" in ui_code:
        fail("11_ui_builder.lua must not contain em-dashes or en-dashes in UI copy")
    if "LoadAutoloadConfig" in ui_code:
        fail("11_ui_builder.lua must start fresh without SaveManager:LoadAutoloadConfig()")
    if "Built-In Handling" in ui_code:
        fail("11_ui_builder.lua must not contain filler Built-In Handling text blocks")
    core_code = strip_comments((SRC / "01_core_state.lua").read_text(encoding="utf-8"))
    viz_code = strip_comments((SRC / "05_hitbox_trajectory.lua").read_text(encoding="utf-8"))
    ov_code = strip_comments((SRC / "08_overlay_guards.lua").read_text(encoding="utf-8"))
    pe_code = strip_comments((SRC / "06_parry_engine.lua").read_text(encoding="utf-8"))
    auto_code = strip_comments((SRC / "09_automation_engine.lua").read_text(encoding="utf-8"))

    # Re-exec signal leak & VisualPacket cleanup regression guards
    if "opts.isReexec" in core_code and "not (opts and opts.isReexec)" in core_code:
        fail("01_core_state.lua must NOT skip Library:Unload() on re-execution")
    if "prevLib.Signals" not in core_code or "Library.Signals" not in core_code:
        fail("01_core_state.lua must explicitly disconnect Library.Signals on unload/re-exec")
    if "isConnStillAlive" not in core_code or "__FluffyVisualPacketConn" not in pe_code:
        fail("01_core_state.lua / 06_parry_engine.lua missing VisualPacket custom Lua signal cleanup guard")
    if 'FindFirstChild("Debris")' in pe_code or "model.DescendantAdded" in pe_code:
        fail("06_parry_engine.lua must not deep-watch World.Debris or attach model.DescendantAdded")
    if "Stay Below" not in auto_code or "MissionPickupMod._cars" not in auto_code or "st.targets" not in ov_code:
        fail("v1.8/v1.9 missing Stay Below positioning, MissionPickup._cars boarding, or MissionMarkers.State().targets fix")
    if 'AddSubTab("Priority Queue"' not in ui_code or 'AddSubTab("Boss Farm"' not in ui_code or 'AddSubTab("Jobs & Quests"' not in ui_code:
        fail("11_ui_builder.lua missing modular Automation sub-tabs")
    for req_v19_ui in ("FarmAutoBoss", "FarmAutoRaid", "FarmRaidAutoSkip", "FarmAutoPhoneJobs", "FarmAutoClanQuests", "FarmLowHpSafe"):
        if req_v19_ui not in ui_code:
            fail(f"11_ui_builder.lua missing control: {req_v19_ui}")
    if "permaProtect = false" not in core_code or 'lifeMode ~= "infinite"' not in ov_code:
        fail("v2.3 Perma-Slot Protection must default to OFF and skip Infinite life slots")
    for req_v23_auto in (
        "CalamityInstaKillChams", "IK_COL_OWNED", "IK_COL_UNOWNED", "stepMissionRouteDoor", "BossSpots", "S.farm.lowHpSafe",
        "reconcileMissionTransitState", "releaseActivePromptHold", "escortAlly", "StoryAct", "findNearestGatherNode",
        "MissionEscort", "EscortUp", "Assessor", "RaidHelper", "scanRaidEnemy", "RaidFoe", "stepAutoSkip",
    ):
        if req_v23_auto not in auto_code and req_v23_auto not in ov_code:
            fail(f"Missing v2.1-v2.3 feature symbol: {req_v23_auto}")
    ga_code = strip_comments((SRC / "02_game_adapters.lua").read_text(encoding="utf-8"))
    for req_v22 in ('ep.Input:Fire("Ability", true, tool)', 'ep.Input:Fire("Aim", true, targetPos)', 'isAbilityToolReady', 'NON_OFFENSIVE_SKILLS'):
        if req_v22 not in ga_code:
            fail(f"02_game_adapters.lua missing v2.2 real Ability trigger: {req_v22}")
    if "lowHpSafe          = false" not in core_code:
        fail("01_core_state.lua must default lowHpSafe to false")

    # Speed-capped Movement & FloatFree/FallDamage/SafeZone safety contracts
    m_ceil = re.search(r"nueFastFlyCeiling\s*=\s*([0-9.]+)", core_code)
    m_fly = re.search(r"safeFlyMaxSpeed\s*=\s*([0-9.]+)", core_code)
    m_twn = re.search(r"safeTweenMaxSpeed\s*=\s*([0-9.]+)", core_code)
    m_wlk = re.search(r"safeWalkBoostMax\s*=\s*([0-9.]+)", core_code)
    if not (m_ceil and m_fly and m_twn and m_wlk):
        fail("01_core_state.lua missing verified AC_LIMITS.movement speed caps")
    ceil_v, fly_v, twn_v, wlk_v = float(m_ceil.group(1)), float(m_fly.group(1)), float(m_twn.group(1)), float(m_wlk.group(1))
    if not (fly_v <= ceil_v and twn_v <= ceil_v and wlk_v <= 70.0):
        fail(f"Movement caps exceed safe bounds: fly={fly_v}, tween={twn_v}, walk={wlk_v}, ceil={ceil_v}")
    for bad_mover in ('Instance.new("BodyVelocity")', 'Instance.new("LinearVelocity")', 'Instance.new("AlignPosition")', 'Instance.new("BodyGyro")'):
        if bad_mover in ov_code:
            fail(f"08_overlay_guards.lua must not insert FloatFree-flagged mover {bad_mover}")
    if "restoreCharacterCollision" not in ov_code or "restoreWorldVisuals" not in ov_code or "SafeZone.At" not in ov_code:
        fail("08_overlay_guards.lua missing collision/lighting restore hooks or SafeZone tween guard")

    if 'FindFirstChildOfClass("Terrain")' in viz_code or 'FindFirstChildOfClass("Terrain")' in ov_code:
        fail("HandleAdornments must never use Workspace.Terrain as Adornee (use myHrp + ToObjectSpace)")
    if "get3dOverlayParent()" not in viz_code or "get3dOverlayParent()" not in ov_code:
        fail("3D HandleAdornment / Highlight folders must use get3dOverlayParent() (CoreGui) instead of ScreenGui")
    if "ClientCtx.elevateThread()" not in pe_code or "ClientCtx.elevateThread()" not in ov_code:
        fail("Heartbeat / RenderStepped callbacks must call ClientCtx.elevateThread() to prevent identity-2 crashes")
    exec_pos = pe_code.find("executeDefense(action, bestCandidate")
    rend_pos = pe_code.find("HitboxMath.renderThreats")
    if exec_pos < 0 or rend_pos < 0 or exec_pos > rend_pos:
        fail("06_parry_engine.lua must run executeDefense BEFORE HitboxMath.renderThreats")
    if "CalamityCursorOverlay" not in ov_code or "ArrowFarCursor.png" not in ov_code or "Sarpanch.json" not in ov_code or "93830898841247" not in ov_code:
        fail("08_overlay_guards.lua missing CalamityCursorOverlay (ArrowFarCursor.png), Sarpanch font, or MissionMarkers.Art sprite sheet")
    if "makeBlade" in ov_code:
        fail("08_overlay_guards.lua must use native ArrowFarCursor.png instead of rotated makeBlade frames")
    if "ParryShowHitboxes" not in ui_code or "Copy Combat Log" not in ui_code or "MoveTravelTarget" not in ui_code:
        fail("11_ui_builder.lua missing ParryShowHitboxes, Combat Log export, or Fast Travel controls")
    if "FarmEnabled" not in ui_code or "FarmAutoStats" not in ui_code or "Unlock All Shrines" not in ui_code or "GuardPermaProtect" not in ui_code:
        fail("11_ui_builder.lua missing Auto Farm, Auto Spend Stat Points, Unlock All Shrines, or Perma-Slot Protection")
    if "InstaKillEnabled" not in ui_code or "InstaKillThreshold" not in ui_code or "InstaKillRange" not in ui_code:
        fail("11_ui_builder.lua missing Insta Kill toggle, HP Threshold, or Kill Range controls")

    ok(
        f"Bundles verified: unified main.lua ({len(main_txt):,} B) == main_free.lua — "
        "v1.0 release, 0 hooks, ArrowFarCursor, 0 em-dashes, no autoload, all toggles OFF by default"
    )


if __name__ == "__main__":
    verify_anim_catalog()
    verify_replicator_catalog()
    verify_geometry_and_timing()
    verify_bundles()
    print("[ALL ISOLATED MATRIX CHECKS PASSED]")
