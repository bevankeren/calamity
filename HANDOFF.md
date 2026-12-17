# CALAMITY — Project Handoff (`HANDOFF.md`)

## 1. Scope & Current Status
- **Status Saat Ini (`Live Build PlaceVersion = 1295`)**:
  - Folder project berada di `C:\Users\bevan\Documents\BeverlyHub\calamity` (`audits/`, `src/`, `tests/`, `build.ps1`, `AGENTS.md`, `.gitignore`).
  - **Pre-Release Reference (`EA PlaceVersion = 12`)**: 35 script dari lobby `CALAMITY EA` (`PlaceId = 86116326628319`, `GameId = 10787103821`) tersimpan di `audits/ea_v12_dump/` dan dirangkum di `audits/PRE_RELEASE_COMBAT_AUDIT.md`.
  - **Live Release Reference (`PlaceVersion = 1295`)**: Dump penuh `100%` **Composite** (`2,140` script `.luau`, `0` Fission, `0` gagal decompile, `30,508,374` bytes) dari `StandardServer` `Game` (`PlaceId = 92364864530407`, `GameId = 10771959469`, `JobId = fe4a975e-1864-493f-8534-a56038e6e6fa`) tersimpan di `C:\Users\bevan\Downloads\calamity\scripts-Game-kaerinark-20261216T232804Z`.
  - Audit arsitektur lengkap live build (`PlaceVersion = 1295`) telah didokumentasikan dan disinkronkan nomor barisnya terhadap dump Composite terbaru di `audits/LIVE_V1295_ARCHITECTURE_AUDIT.md`.
  - **Implementasi `Fluffy Calamity v1.4` (`src/01..10`, `main.lua`, `main_free.lua`, `loader.lua`, `loader_free.lua`, `tests/test_defense_matrix.py`)**: Selesai dibangun (`7,148` baris, `293.1 KB`, `Block check: OK`) dan terverifikasi live pada `PlaceId = 92364864530407` (`PlaceVersion = 1297`): memperbaiki crash `lacking capability Plugin` pada callback `Heartbeat`/`RenderStepped` (`identity 2 -> identity 8` `elevateThread()` + `CoreGui` `get3dOverlayParent()` untuk seluruh 3D `HandleAdornment`/`Highlight`), memisahkan `executeDefense` di atas renderer visual, menghapus `[0]` dari `UNIVERSAL_CANCEL_IDX`, serta mengkalibrasi presisi live `TripleKick`, `BulletBarrage` (5-hit), `Upkick`, `CrossesOfLight` (`T0` + `tallCylinder`), `Dismantle` (`Speed = 900` windup), `FireBlast` (`Index = 1` `0.84s` windup -> `Index = 2` launch), `StoneThrow`, jangkauan lunge M1, dan filter DoT Burn/Bleed pada telemetry.

## 2. Measured Facts vs Missing Live Inputs

### Measured Facts (`PlaceVersion = 12` EA Lobby)
- **Universe / Place**: `GameId = 10787103821`, `PlaceId = 86116326628319`, hanya ada 1 Place di Universe dan dijadwalkan rilis pada **`2026-12-16T22:00:00Z` (`17 Desember 2026, 05:00 WIB`)**.
- **Group & Staff**: `Sushi Deluxe Studios` (`CreatorId = 819859458`), rank staff `>= 100`, 10 `UserId` developer inti tercatat di `AGENTS.md` dan `audits/ea_v12_dump/ReplicatedStorage/EarlyAccess/Team.luau`.
- **Combat & Parry Rules**:
  - Parry menyatu dengan raise-guard (`Block`), base window `~0.30s`, **Perfect Parry `0.10s` pertama** (`def_perfect` -> langsung guard-break penyerang).
  - `ks_counter` memperpanjang lockout `1.5x` saat parry miss; feint didukung penuh (`Config.luau:1802-1803`).
  - `SwordClash` QTE punya batas bawah reaksi server **`Least = 0.11s` (`110ms`)** dengan `KeyWindow = 0.8s` pada tombol `Q,E,R,F,Z,X,C,V`.
  - Binding Vow bisa memasang modifier `MUnparry` (*Can't be parried*), *Can't be blocked*, dan *Breaks guard* ke skill musuh (`Vows.luau:1374-1398`).

### Verified Live Release Facts (`GameId = 10771959469`, `PlaceVersion = 1295`)
1. **Topologi Universe Live**:
   - Terpisah dari Universe EA (`10787103821`), memiliki 6 Place: `CALAMITY` (`113191753203169`), `Game` (`92364864530407`), `Ranked` (`106602008843053`), `MENU [DEV]` (`97723354464307`), `RANKED [DEV]` (`103153163704735`), dan `CALAMITY [DEV]` (`106990542441360`).
2. **Model Validasi & Jaringan**:
   - Tidak menggunakan script anti-tamper memori di client (`CopyGuard`, `InputWatchdog`, `LimpGuard`, `PixelTimeGuard`, dan `GuardSight` terverifikasi sebagai modul visual/anti-softlock UI).
   - Tiga lapisan jaringan: `ReplicatedStorage.Networking.Networker` (`PacketId` `0..7` berbasis `buffer` dengan screening server `"Malformed"`, `"Unknown"`, dan `"Flood"` `> 8,000` byte virtual/frame), `ReplicatedStorage.Titan.Net` (`75` `RemoteEvent` + `32` `RemoteFunction` = `107` remote di bawah `ServerScriptService.Systems.AntiCheat.Hook.Remote`), serta `SwiftPacket` pada `DynamicMovement` (`:RateLimit(30, 1)`).
3. **Hierarki Dunia & Timing Combat**:
   - Seluruh entitas hidup berada di `Workspace.World.Entities` dengan tag `"Entity"` dan atribut `_lemonadeUniqueId` (pemain dinamai `<Username>`, NPC dinamai UUIDv4 dengan atribut `Kaisen*`).
   - Hitbox, cooldown (`Config.Cooldowns.Least = 0.35s`), durasi animasi (`ServerStorage.AnimatorWarm`), tabel **`57` `AnimationId` unik** impact senjata (`WeaponStats.K.HitAt`: `41` dasar + `16` Cursed Tool `SplitSoul`/`ThousandMiles`/`Kamutoke`, `53` terpetakan di `ReplicatedStorage.Animations.Weapons` & `Models.Weapons`), dispatch telegraph/feint/skill melalui `VisualPacket` (`{ Visual = ModuleScript, Props = table }`), serta QTE (`ClashChant` `Least = 0.11s`, `VeilChant`, dan `MomentumQTE`) dikelola secara server-authoritative. Detail penuh lihat `audits/LIVE_V1295_ARCHITECTURE_AUDIT.md`.

## 3. Deliverable Architecture & Verification (`v1.4`)
- **Modular Source (`src/`)**:
  - `01_core_state.lua` — Re-exec unloader, `elevateThread()` (`identity 8` guard untuk `Heartbeat`/`RenderStepped`), `getOverlayParent()` (2D `ScreenGui`) vs `get3dOverlayParent()` (`CoreGui` langsung untuk 3D `HandleAdornment`/`Highlight`), Universe/PlaceVersion 1297 guard, `AC_LIMITS`, `STAFF_META`, `BeverlyLIB` loader (`Version = "1.4"`).
  - `02_game_adapters.lua` — Zero-hook bindings ke `EntityPacket`, `VisualPacket`, `EntityReplicator`, `VirtualKeys`, `Guard`, `PerfectDodge`, `WeaponStats`, `SkillTree`; `getModelRoot` untuk custom rig (`HumanoidRootPart`, `PrimaryPart`, `"Root"`, `"Chest"`, dll.); `pressBlock`/`releaseBlock` dengan clean rising-edge `VirtualKeys` pulse & `0.22s` flurry extension; wall-checked `solveRollDirection` (`W`/`A`/`S`/`D`) + `fireDodge` & `fireHotbarMove`.
  - `03_anim_catalog.lua` — `638` unique Animation IDs (`251` event-synced & live-calibrated `ATTACKS` termasuk `29` multi-hit & `11` inherent unparryable->dodge, `4` `COUNTER_STANCES`, `383` `NON_THREATS`, `0` overlap).
  - `04_replicator_catalog.lua` — `108` `VisualPacket` (`Replicator.*`) specs dengan normalisasi spasi->hyphen folder live (`keyOf`), `UNIVERSAL_CANCEL_IDX` aman tanpa `[0]`, `Dismantle` (`Speed = 900` `windupReach = 92`), `CrossesOfLight` (`tallCylinder`, multi-volley tanpa false cancel di `Stick`/`End`), `FireBlast` (`0.84s` windup), `TripleKick`, `BulletBarrage`, `Upkick`, `StoneThrow`, dan boss/summon encounters (`Nue`, `Rika`, `Mahoraga`, `Mantis`).
  - `05_hitbox_trajectory.lua` — Pure 3D math (`pointToSegment`, `solveProjectileThreat` dengan Y-compression untuk overhead fan projectiles, `evaluateMeleeOrBeam` dual current/predicted lunge OBB) & `CoreGui` `myHrp`-adorneed 3D Hitbox Visualizer.
  - `06_parry_engine.lua` — Dual-channel Auto-Parry/Auto-Dodge engine (`executeDefense` dieksekusi sebelum `pcall(renderThreats)`), kompensasi server timestamp `Props.T0` & dynamic `Windup`/`Release`/`Blow`, `lastGateReason` skip diagnostics, dan Forensic `UNHANDLED_HIT` logger dengan filter DoT Burn/Bleed & ambient Idle tracks.
  - `07_minigames_qte.lua` — Native `ChantV2` slot solver untuk `ClashChant` & `VeilChant` (hard floor `>= 135ms` di atas server `Least = 110ms`) serta server-synced `MomentumQTE` (`workspace:GetServerTimeNow()`).
  - `08_overlay_guards.lua` — `Sushi Deluxe Studios` (`819859458`) Staff Guard, Anti-AFK, `CalamityCursorOverlay` (`DisplayOrder = 2147483645`), dan Native `CALAMITY` `Sarpanch` + `MissionMarkers.Art` Status HUD, Quest Navigator (`CoreGui` `myHrp`-adorneed hairline beacon & trail rings), dan 2D Corner-Bracket/Chams/Loot ESP.
  - `09_logo_asset.lua` & `10_ui_builder.lua` — Brand logo loader & `BeverlyLIB` Obsidian-Platinum UI (`3` modules, `2` sub-tabs, `16` toggles/checkboxes + `Combat Telemetry & Logger` groupbox).
- **Build & Test Commands**:
  - Build: `powershell -ExecutionPolicy Bypass -File .\build.ps1` -> exit code `0` (`main.lua` & `main_free.lua`, `7,148` baris, `293.1 KB`, `Block check: OK`).
  - Isolated Matrix Suite: `python .\tests\test_defense_matrix.py` -> exit code `0` (`[ALL ISOLATED MATRIX CHECKS PASSED]`).
  - Live In-Game Verification: Hot-reloaded via `roblox-executor-mcp` pada `PlaceId = 92364864530407` (`PlaceVersion = 1297`), terverifikasi `0` console errors, `CoreGui.CalamityHitboxViz` menampilkan `6` adornment aktif di `Heartbeat` identity 2, dan `executeDefense` memicu + melepas `Block` secara bersih.
