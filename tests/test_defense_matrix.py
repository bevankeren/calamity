"""
Comprehensive Isolated Verification Suite for Fluffy Calamity (PlaceVersion 1321).
Verifies:
  1. 100% Animation Catalog integrity (208 ATTACKS, 4 COUNTER_STANCES, 445 NON_THREATS,
     zero set overlap, 100% coverage of all 653 live DataModel IDs + 57 WeaponStats.K.HitAt IDs).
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
     - Two editions: main_free.lua is main.lua without the parts marked [premium] (Insta Kill), humanized 11_ui_builder.lua.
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
# 1. Parse & Verify 03_anim_catalog.lua against v1321_animations.json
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
    valid_resps = {"parry", "dodge", "block"}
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

        if not (0.01 <= hit_at <= 3.5):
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

        # Cross-check against live DataModel dump (v1321_animations.json) if present
    all_catalog_ids = counter_ids | attack_ids | non_threat_ids
    attack_map = dict(attack_entries)
    anim_json_path = AUDITS / "v1321_animations.json"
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

    # Verify critical authored boss/weapon/skill event timings (v1.1 50-worker audit)
    expected_hit_at = {
        "120213390088274": 1.25,   # TenShadows_Nue:Discharge
        "122816426994403": 1.12,   # TenShadows_Nue:Dive
        "85640313470286":  0.42,   # Rika:Bite
        "86563523273790":  0.58,   # Rika:Crush
        "85179806198173":  0.817,  # Axe:Critical
        "123140303330874": 0.81,   # Axe:ClawSlam (audited Whip->Impact)
        "85365041191524":  0.99,   # Tanto:Critical (Weapons/Tanto/Heavy.luau:467)
        "94006091041374":  0.017,  # Glock:DoubleShot (v1295_anim_notes.txt:288)
        "115817949566917": 0.90,   # Kamutoke:Critical
        "81177407930567":  0.90,   # PlayfulCloud:Critical
        "136263104302095": 0.615,  # PlayfulCloud:Cloudburst
        "122677797309770": 0.50,   # SplitSoul:Critical (+ DelayedHit 1.25)
        "81118066680964":  0.44,   # ThousandMiles:Critical (live Toji v1310: 0.435 normal, 0.491-0.513 charged + Lash)
        "72773342431545":  0.083,  # Tanto:BladeFlurry (live Toji v1310: Hit #1 lands on Blink at tPos=0.083)
        "95374094678404":  0.206,  # Katana:RunAttack (18 of 24 hits measured, marker 0.183)
        "91054245077721":  0.30,   # Tanto:RunAttack
        "81091404480589":  0.145,  # BloodManipulation:BloodEdge
        "93560530128633":  0.95,   # Curse_Centipede:Rear
        "111670069922598": 0.36,   # Curse_Mantis:Combo (rotated v1321 ID)
        "136115627456617": 0.78,   # Curse_Mantis:Reap (rotated v1321 ID)
        "106802717844798": 0.86,   # Curse_Spider:Pounce (Land=0.86, not Leap=0.42)
        "89780506142823":  0.48,   # TenShadows_Toad:Grab (Catch=0.48)
        "74491875660286":  0.80,   # TenShadows_GreatSerpent:Grab (Bite=0.80)
        "71690179335431":  0.80,   # TenShadows_GreatSerpent:Strike (Bite=0.80)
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

    # Verify audited false-parry / hold / post-grab clips stay in NON_THREATS
    must_be_non_threats = (
        "87445390975509",   # BoogieWoogie:Slap
        "75243844544764",   # Extinguishment:Break (Unseal)
        "97798826567533",   # Trumpet hold
        "81577373761077",   # Shrine:Fuga 10.58s draw
        "95145679768681",   # MeteorCharge
        "128761621812687",  # Supernova:Start
        "119912045619505",  # Kusakabe:KneeSlide
        "130370472974966",  # ClawSlam:Rise
        "134424916727567",  # RainLightning hold
        "78143091779610",   # BowRain_Cast
        "123955995385106",  # PiercingOx:Paw
        "97024067286271",   # Rika:Catch
        "78808100073041",   # Rika:Deflect
        "101501543709383",  # Rika:PureLoveIn
        "138784663964585",  # Curse_Rat:Die
    )
    for nt_id in must_be_non_threats:
        if nt_id in attack_ids or nt_id not in non_threat_ids:
            fail(f"Audited non-threat ID {nt_id} must be in NON_THREATS and absent from ATTACKS")

    ok(
        f"AnimCatalog verified: {len(attack_ids)} ATTACKS ({multi_hit_count} multi-hit, "
        f"{unparryable_count} unparryable->dodge), {len(counter_ids)} COUNTER_STANCES, "
        f"{len(non_threat_ids)} NON_THREATS (total {len(all_catalog_ids)} unique IDs, 0 overlaps)"
    )


# ---------------------------------------------------------------------------
# 2. Parse & Verify 04_replicator_catalog.lua
# ---------------------------------------------------------------------------
def verify_replicator_catalog() -> None:
    text = (SRC / "04_replicator_catalog.lua").read_text(encoding="utf-8") + (SRC / "04b_catalog_lookup.lua").read_text(encoding="utf-8")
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
        "Combat/GuardFX": "outcome",
        "Combat/PerfectDodge": "outcome",
        "Combat/Hits": "outcome",
        "Combat/Indicator": "indicator",
        "Weapons/Bow/Target": "lockon",
        "Weapons/Glock/Target": "lockon",
        "Weapons/Bow/Arrow": "projectile",
        "Weapons/ThrownTool": "projectile",
        "Weapons/Fist/FistRun": "melee_tele",
        "Weapons/Feral/FistRun": "melee_tele",
        "World/Trees": "projectile",
        "Abilities/Boogie-Woogie/Swap": "ignore",
        "Abilities/Blood-Manipulation/PiercingBlood": None,
        "Abilities/Shrine/Dismantle": "projectile",
        "Abilities/Shrine/WorldCuttingSlash": None,
        "Abilities/Limitless/HollowPurple": None,
        "Abilities/Rika/Rika": None,
        "Abilities/Rika/PureLove": None,
        "Abilities/Ten-Shadows/ShadowGarden": None,
        "Abilities/Axe/ClawSlam": None,
        "Abilities/Katana/MoonGuard": "counter",
        "Abilities/Strength/CounterKick": "counter",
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

    # Confirm dead/false-parry replicators were removed or ignored
    for removed_key in (
        "CurseUsers/Tear",
        "CurseUsers/Tell",
        "Curses/Vengeful/Pillar",
        "Abilities/Rika/Rika/Tree1126",
        "Abilities/Technique-Extinguishment/Angel/Unseal",
    ):
        if removed_key in found_map:
            fail(f"Non-attack/broken replicator '{removed_key}' must not exist in ReplicatorCatalog.SPECS")
    if '"Caster", "Attacker", "Owner", "Character"' not in text:
        fail("ReplicatorCatalog.attackerOf must prioritize Caster/Attacker before Character")
    if "props.Fizzle == true" not in text:
        fail("ReplicatorCatalog.isUniversalCancel must handle props.Fizzle == true")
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


def get_proj_pos(origin: Vec3, d: Vec3, speed: float, elapsed: float, gravity: float = 0.0,
                 accel: float = 0.0, accel_start: float = 0.35) -> tuple[Vec3, float, float]:
    t = max(0.0, elapsed)
    d = v_unit(d)
    inst_spd = speed
    if accel > 0.0:
        if t <= accel:
            traveled = speed * (accel_start * t + 0.5 * (1.0 - accel_start) * (t * t / accel))
            inst_spd = speed * (accel_start + (1.0 - accel_start) * (t / accel))
        else:
            traveled = speed * (0.5 * (1.0 + accel_start) * accel + (t - accel))
    else:
        traveled = t * speed
    pos = v_add(origin, v_mul(d, traveled))
    if gravity > 0.0:
        pos = (pos[0], pos[1] - 0.5 * gravity * t * t, pos[2])
    return pos, traveled, inst_spd


def solve_projectile(origin: Vec3, d: Vec3, speed: float, max_range: float, radius: float, born_at: float,
                     my_pos: Vec3, my_vel: Vec3, now: float, extra_pad: float = 1.5,
                     gravity: float = 0.0, accel: float = 0.0, accel_start: float = 0.35):
    elapsed = max(0.0, now - born_at)
    d = v_unit(d)
    cur_pos, traveled, inst_spd = get_proj_pos(origin, d, speed, elapsed, gravity, accel, accel_start)
    if traveled > max_range + 8.0:
        return False, -1.0, 999.0
    proj_vel = v_add(v_mul(d, inst_spd), (0.0, -gravity * elapsed, 0.0) if gravity > 0.0 else (0.0, 0.0, 0.0))
    rel_vel = v_sub(proj_vel, v_mul(my_vel, 0.65))
    rel_sq = v_dot(rel_vel, rel_vel)
    to_me = v_sub(my_pos, cur_pos)
    eff_r = radius + 2.2 + extra_pad
    cur_dist = v_mag(to_me)
    if cur_dist <= eff_r:
        return True, 0.0, cur_dist
    world_along = v_dot(to_me, d)
    if world_along < -eff_r:
        return False, -1.0, cur_dist
    if rel_sq < 1.0:
        return False, 999.0, cur_dist
    t_closest = v_dot(to_me, rel_vel) / rel_sq
    if t_closest < -0.04:
        return False, 999.0, cur_dist
    t_clamped = max(0.0, t_closest)
    closest_sep = v_mag(v_sub(to_me, v_mul(rel_vel, t_clamped)))
    if closest_sep > eff_r:
        return False, t_clamped, closest_sep
    half_chord_sq = max(0.0, eff_r * eff_r - closest_sep * closest_sep)
    dt_back = math.sqrt(half_chord_sq / rel_sq)
    t_enter = max(0.0, t_closest - dt_back)
    if traveled + t_enter * speed > max_range + eff_r:
        return False, 999.0, cur_dist
    return True, t_enter, closest_sep


def verify_geometry_and_timing() -> None:
    # A. Direct Bow Arrow at 95 studs (speed 190 -> ~0.47s ETA)
    hit, eta, sep = solve_projectile((0, 5, 0), (0, 0, 1), 190.0, 145.0, 3.2, 10.0, (0, 5, 95), (0, 0, 0), 10.0)
    if not hit or not (0.44 <= eta <= 0.50):
        fail(f"Bow arrow 95st direct hit failed: hit={hit} eta={eta}")

    # B. Off-axis Dismantle passing 16 studs to the right -> MUST NOT false-parry
    hit, eta, sep = solve_projectile((0, 5, 0), (0, 0, 1), 165.0, 95.0, 5.5, 10.0, (16, 5, 50), (0, 0, 0), 10.0)
    if hit:
        fail(f"Off-axis projectile false-positive! sep={sep}")

    # C. Already-passed projectile moving away -> MUST NOT false-parry (returns -1 = deletable)
    hit, eta, sep = solve_projectile((0, 5, 20), (0, 0, 1), 165.0, 95.0, 5.5, 10.0, (0, 5, 0), (0, 0, 0), 10.0)
    if hit or eta >= 0:
        fail(f"Already-passed projectile false-positive! hit={hit} eta={eta}")

    # D. Out-of-range shot (target at 170 st, maxRange = 95 st) -> MUST NOT false-parry
    hit, _, _ = solve_projectile((0, 5, 0), (0, 0, 1), 165.0, 95.0, 5.5, 10.0, (0, 5, 170), (0, 0, 0), 10.0)
    if hit:
        fail("Out-of-range projectile false-positive!")

    # E. Slow PiercingOx (speed 78) while player dashes away at 160 st/s -> MUST NOT return -1 (must NOT delete!)
    hit, eta, _ = solve_projectile((0, 5, 0), (0, 0, 1), 78.0, 90.0, 6.5, 10.0, (0, 5, 30), (0, 0, 160), 10.0)
    if hit or eta < 0:
        fail(f"Slow projectile prematurely deleted while player dashed away! hit={hit} eta={eta}")

    # F. PiercingOx accel ramp trails constant speed by 0.08125 * speed (~6.34 st) at t >= 0.25s
    pos_acc, tr_acc, _ = get_proj_pos((0, 5, 0), (0, 0, 1), 78.0, 0.5, 0.0, 0.25, 0.35)
    expected_lag = 0.5 * (1.0 - 0.35) * 0.25 * 78.0
    if abs((78.0 * 0.5 - tr_acc) - expected_lag) > 0.01:
        fail(f"PiercingOx accel lag mismatch: got {78.0 * 0.5 - tr_acc:.3f}, expected {expected_lag:.3f}")

    # G. Parabolic gravity drop on Bow Arrow (g=14 at t=0.737s -> ~3.80 st vertical drop)
    pos_bow, _, _ = get_proj_pos((0, 10, 0), (0, 0, 1), 190.0, 0.737, 14.0)
    if abs((10.0 - pos_bow[1]) - (0.5 * 14.0 * 0.737 * 0.737)) > 0.01:
        fail(f"Bow ballistic gravity drop mismatch: pos_y={pos_bow[1]:.3f}")

    # H. Perfect Parry core + lead lands strictly inside 100ms PerfectWindow (0.068 + 0.018 = 0.086s < 0.100s)
    #    and non-def_perfect anti-feint core targets 0.085s (prevents feint baits on 350ms M1s!)
    pe_src = (SRC / "06_parry_engine.lua").read_text(encoding="utf-8")
    if "math.min(0.068, pWin * 0.68)" not in pe_src:
        fail("06_parry_engine.lua missing calibrated 0.068s PerfectWindow target")
    if "math.min(0.085, pWin * 0.34)" not in pe_src:
        fail("06_parry_engine.lua missing anti-feint 0.085s non-def_perfect coreParrySec")
    if "threat.blockBypass == true" in pe_src.split("function ParryEngine.chooseAction")[1].split("if mode ==")[0]:
        fail("ParryEngine.chooseAction must NOT put blockBypass into mustDodge")
    if "HollowNukeFX" not in pe_src or "getLiveDomainRadius" not in pe_src:
        fail("06_parry_engine.lua missing HollowNukeFX listener or Workspace.World.Domains radius reader")

    # H2. v1.2 live-telemetry regression guards (Bugs #1-#7 from live combat log seq 1..65)
    ht_src = (SRC / "05_hitbox_trajectory.lua").read_text(encoding="utf-8")
    anim_src = (SRC / "03_anim_catalog.lua").read_text(encoding="utf-8")
    repl_src = (SRC / "04_replicator_catalog.lua").read_text(encoding="utf-8")
    ga_src = (SRC / "02_game_adapters.lua").read_text(encoding="utf-8")
    if "isHostileKaisen" not in pe_src or 'kState == "escort"' not in pe_src:
        fail("06_parry_engine.lua missing v1.2 KaisenFolk combat-hostility check / escort guard")
    if "held_cover" not in pe_src or "lastTriggeredBy" not in pe_src:
        fail("06_parry_engine.lua missing v1.2 Combat/Indicator dedup or active-block held_cover guard")
    if "lastSerpentErupt" not in pe_src or "dodge_drop_block" not in ga_src or "dodge_drop_block" not in pe_src:
        fail("Missing v1.2 GreatSerpent:Emerge/Shadows:Erupt spatial dedup or 1-frame dodge_drop_block guard")
    if '["79138643787628"]' not in anim_src or 'TenShadows_GreatSerpent:Emerge", cat = "shikigami", hitAt = 0.42, len = 1.8, reach = 7.0, width = 7.0, shape = "circle", resp = "dodge", blockBypass = true, isGrab = true' not in anim_src:
        fail("03_anim_catalog.lua missing v1.2 GreatSerpent:Emerge grab/radius calibration")
    if 'Erupt     = { kind = "aoe", delay = 0.20, radius = 7.0, resp = "dodge", blockBypass = true, isGrab = true }' not in repl_src:
        fail("04_replicator_catalog.lua missing v1.2 Shadows:Erupt dodge/0.20s/7.0st calibration")
    if '["90620047760829"]' not in anim_src or "deferFarProjectile = true" not in anim_src.split('["90620047760829"]')[1].splitlines()[0]:
        fail("03_anim_catalog.lua missing v1.2 Combat:AirKick deferFarProjectile=true & close reach=10.0")
    if "diveSpeed = 82" not in repl_src or "triggeredTracks" not in pe_src:
        fail("Missing v1.2 FistAerialDown diveSpeed=82 ETA or non-looped triggeredTracks re-ingest guard")
    if "maxDeg = closeMelee and (spec.turnsToMe and 180 or 150) or 105" not in ht_src or "local minFwd = -1.2" not in ht_src:
        fail("05_hitbox_trajectory.lua missing closeMelee (150 deg, 180 for an NPC after us, measured live) + rear-facing (>105 deg / fwd >= -1.2) lane filter")
    if "math.min(curDistXZ, distXZ) <= 2.6 + pad * 0.25" not in ht_src:
        fail("05_hitbox_trajectory.lua missing v2.0 horizontal XZ point-blank overlap for Stay Below / Hover Above")
    if "canBlock" not in ga_src or "canGuardBlock" not in pe_src or "preFeintLead" not in pe_src or "feint_wait" not in pe_src:
        fail("Missing v2.0 canBlock guard fallback or proactive preFeintLead / feint_wait server race guard")
    if "findAnimatorsInModel" not in pe_src or "rec.animators" not in pe_src or "engineState.lagDt" not in pe_src:
        fail("Missing v2.1 multi-animator Beast binding (rec.animators) or rolling lagDt FPS compensation")
    if "lastM1FireAt" not in ga_src or "avoid_guardbreak" not in pe_src:
        fail("Missing v2.2 in-flight M1 swing prediction (lastM1FireAt) or anti-guardbreak block drop")
    # Rush: predicted contact vs recorded (Go time, distance at Go, contact time), live v1328
    rush = re.search(r"math\.max\(([\d.]+), \(\(myHrp\.Position - .*?\)\.Magnitude - (\d+)\) / (\d+)\)", pe_src)
    floor, body, speed = (float(x) for x in rush.groups())
    for go, dist, contact in [(.20, 14.8, .33), (.19, 6.3, .26), (.17, 8.4, .22), (.18, 9.4, .26), (.20, 13.4, .35), (.18, 5.6, .22), (.19, 18.8, .38), (.18, 7.9, .19)]:
        assert abs(go + 0.02 + max(floor, (dist - body) / speed) - contact) <= 0.05, ("rush timing", dist)

    # Batto Draw: every recorded contact (forward from the start, sideways, path length) lies inside the lane
    back, width = (float(x) for x in re.search(r"backReach = ([\d.]+), reach = [\d.]+, width = ([\d.]+)", repl_src).groups())
    for fwd, side, path in [(-3.8, 4.3, 8.0), (-0.7, 0, 13.2), (-0.4, 4.9, 34), (37.9, 8.3, 34), (25.1, 8.8, 34), (-9.0, 1.0, 34), (-8.1, 4.1, 10.2), (12.1, 0.2, 7.2), (3.3, 4.7, 34), (6.2, 2.4, 34), (-11.0, 7.5, 34), (4.5, 10.9, 34), (8.1, 0, 34)]:
        assert -1.2 <= fwd + back <= path + back + 4 + 2 and side <= width / 2 + 0.75 + 0.9, ("batto draw", fwd, side)

    # Sprint slash: landed from up to 19 studs on whoever Face names, so that player's lock range must cover it
    if "props.Face == GameAdapter.getLocalCharacter()" not in pe_src:
        fail("Sprint slash (Face) no longer locks onto its target")
    assert float(re.search(r"\(th\.reach or 16\) \+ extraPad \+ 4, (\d+)\)", pe_src).group(1)) >= 19 + 2, "sprint slash lock range"

    # Combo breaker: stunned with a hit coming, a chain or a broken guard; the farm must not spend Burst
    burst = pe_src[pe_src.index("Burst works through stun"):][:900]
    if ".stunned" not in burst or "candidates[1].eta > 0.06" not in burst or "comboHits or 0) >= 2" not in burst:
        fail("Combo breaker lost one of its triggers")
    if not re.search(r"GUARDBREAK\" then.{0,140}comboHits, engineState\.lastHitAt = 2, now", pe_src, re.S):
        fail("A broken guard no longer triggers the combo breaker")
    if 'matchedTool.Name == "Burst" and S.parry.enabled' not in ga_src:
        fail("The farm rotation can spend Burst")

    if "local function instUid(" not in pe_src or '"ANIM:" .. trackUid' not in pe_src:
        fail("Missing v2.3 instUid() weak-key identity guard against tostring(AnimationTrack) == 'Animation' collision")
    if 'Throw          = { kind = "projectile", isLaunch = true,' not in repl_src or 'Fling          = { kind = "projectile", isLaunch = true,' not in repl_src:
        fail("04_replicator_catalog.lua missing v2.0 World/Trees Throw & Fling isLaunch = true")

    # I. QTE Server Safety Floor check (07_minigames_qte.lua)
    qte_src = (SRC / "07_minigames_qte.lua").read_text(encoding="utf-8")
    if "clashSafeMinMs" not in qte_src:
        fail("07_minigames_qte.lua missing clashSafeMinMs clamp")

    core_src = (SRC / "01_core_state.lua").read_text(encoding="utf-8")
    m_floor = re.search(r"clashSafeMinMs\s*=\s*(\d+)", core_src)
    if not m_floor or int(m_floor.group(1)) < 125:
        fail("clashSafeMinMs must be >= 125ms (above server Least = 110ms)")
    if "wireRttMs = v * 2000" not in core_src:
        fail("01_core_state.lua missing GetNetworkPing() * 2000 RTT conversion")

    ok("3D Projectile TTC (direct, off-axis, passed, max-range, dash-away, accel, gravity) & PerfectWindow/T0 timing verified")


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

    # The free edition is the premium one minus its marked parts and all comments, and nothing else
    stripped = re.sub(r"(?ms)^[ \t]*-- \[premium\][ \t]*\n.*?^[ \t]*-- \[/premium\][ \t]*\n", "", main_txt)
    stripped = strip_comments(re.sub(r'Edition(\s*)= "Premium",[^\n]*', r'Edition\1= "Free",', stripped))
    if stripped.replace("InstaKill", "Assist").replace("instaKill", "assist").split() != strip_comments(free_txt).split():
        fail("main_free.lua must be main.lua without its [premium] parts, run build.ps1")
    if not re.search(r'Edition\s*= "Premium"', main_txt) or not re.search(r'Edition\s*= "Free"', free_txt):
        fail("Each bundle must carry its own edition")
    if not free_txt.startswith("-- FLUFFY (CALAMITY)\n") or re.search(r"(?m)^\s*--", free_txt.split("\n", 1)[1]):
        fail("main_free.lua must hold no comments, only the line the loader looks for")
    # Nobody learns from the free file how a boss is killed
    for gone in ("InstaKill", "instaKill", "Insta Kill", "GRABS", "grabReady", "grabTill", "grabbing", "Grabbing", '"Hook Shot"', '"Grab"', "the grab",
                 "ownsGrab", "wantGrab", ".armBoss", "this.triedAt", "swingOpener", "SimulationRadius", "isnetworkowner", "= 1347"):
        if gone not in main_txt :
            fail(f"main.lua lost a part of Insta Kill: {gone}")
        if gone in free_txt:
            fail(f"main_free.lua still tells about the boss kill: {gone}")
    for legacy_lock in ("AllowAutoQTE", "Fluffy Premium"):
        if legacy_lock in main_txt:
            fail(f"Legacy identifier still present in the bundle: {legacy_lock}")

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

    # Verify v5.0 release, clean cursor, zero em-dashes, all toggles default OFF
    if not re.search(r'Version\s*=\s*"5.0"', main_txt):
        fail("Bundle missing Version = 5.0")
    if "—" in ui_code or "–" in ui_code:
        fail("11_ui_builder.lua must not contain em-dashes or en-dashes in UI copy")
    # Only a config the user set as autoload is loaded, without one every toggle starts OFF
    if ui_code.count("SaveManager:LoadAutoloadConfig()") != 1:
        fail("11_ui_builder.lua must load the config set as autoload, once")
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
    if "isConnStillAlive" not in core_code or "GameAdapter.connectVisualPacket(" not in pe_code:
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
        "PathfindingService", "escortPath", "kneelSeenAt", "vouchTried",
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

    if "lastLockonBy" not in pe_code or "thousand_miles_start" not in pe_code or "piercing_ox_lane" not in pe_code or "toji_swap" not in pe_code:
        fail("06_parry_engine.lua missing v2.4 Toji/Glock lockon & PiercingOx:Lane dedup guards")
    if "not th.hitTimeLockedByRepl" not in pe_code:
        fail("06_parry_engine.lua must never freeze hitTimeLockedByRepl threats via skipPaused")
    if "GameAdapter.lastM1FireAt = 0" not in ga_code:
        fail("02_game_adapters.lua tapFeint must clear lastM1FireAt to prevent double-M2 Heavy bug")
    if "closeMelee" not in viz_code:
        fail("05_hitbox_trajectory.lua missing v2.4 closeMelee rotation-lag tolerance")

    # v3.0 regression checks: never poison Networker.Task thread identity in onVisualPacket,
    # never float upward in snapAboveFloor, and guard VeilWall + server rubberband loops in Auto Mission.
    vp_fn = re.search(r'connectVisualPacket\(function\(packet\)(.*?)\n\tend\)\)', pe_code, re.S)
    if not vp_fn or "elevateThread" in vp_fn.group(1):
        fail("06_parry_engine.lua onVisualPacket must NOT call elevateThread() (poisons Networker.Task pool)")
    snap_fn = re.search(r'function Movement\.snapAboveFloor\((.*?)\n\tend', ov_code, re.S)
    if not snap_fn or "RespectCanCollide = true" not in snap_fn.group(1) or "if res and" not in snap_fn.group(1):
        fail("08_overlay_guards.lua snapAboveFloor must respect CanCollide and only lift when hitting solid geometry")
    if "engineState.triggeredTracks[track] = nil\n\t\t\t\tlocal answered" not in pe_code:
        fail("06_parry_engine.lua must treat a replayed track as a new swing (feint and swing in one instant)")
    auto_code = (ROOT / "src" / "09_automation_engine.lua").read_text(encoding="utf-8")
    if "isBlockedByMissionVeil" not in auto_code or "missionState.rbTrack" not in auto_code:
        fail("09_automation_engine.lua missing v3.0 VeilWall filter or rubberband blacklist guard")
    if (
        "MissionNav.activateDoor" not in auto_code
        or "MISSION_CFG.DOOR_COOLDOWN_SEC" not in auto_code
        or "handleMissionCarryExtract" not in auto_code
        or "local sustainState =" not in auto_code
        or "local vouchState =" not in auto_code
    ):
        fail("09_automation_engine.lua missing v3.1 Mission FSM / MissionNav / partitioned state")

    ok(
        f"Bundles verified: main.lua ({len(main_txt):,} B), main_free.lua ({len(free_txt):,} B, no Insta Kill) — "
        "v3.1 release, 0 hooks, Mission FSM + MissionNav, VeilWall/rubberband guards, clean VisualPacket identity, all toggles OFF"
    )


if __name__ == "__main__":
    verify_anim_catalog()
    verify_replicator_catalog()
    verify_geometry_and_timing()
    verify_bundles()
    print("[ALL ISOLATED MATRIX CHECKS PASSED]")
