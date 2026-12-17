# BeverlyHub — CALAMITY (`Titan`)

Workspace dokumentasi & proyek **CALAMITY** (grup `Sushi Deluxe Studios` `819859458`):
- **Live Release (`PlaceVersion = 1297`)**: `GameId = 10771959469` — `CALAMITY` Menu (`113191753203169`), `Game` (`92364864530407`), `Ranked` (`106602008843053`).
- **External Pure Composite Dump (`PlaceVersion = 1295`)**: `C:\Users\bevan\Downloads\calamity\scripts-Game-kaerinark-20261216T232804Z` (`2,140` script `.luau`, `100%` Composite, `30.51 MB`).
- **Pre-Release EA Lobby (`PlaceVersion = 12`)**: `GameId = 10787103821`, `PlaceId = 86116326628319`.

## Struktur Folder
- `audits/ea_v12_dump/` — Full decompile 35 script dari pre-release lobby `CALAMITY EA` (`PlaceVersion = 12`, `992,374` bytes), termasuk 27 shared `Titan` modules.
- `audits/PRE_RELEASE_COMBAT_AUDIT.md` — Referensi mekanik Parry (`0.30s` base / `0.10s` Perfect Parry), Feint, Dodge I-Frames, `SwordClash` (`Least = 0.11s`), matriks skill Unparryable / Bypass-Block / Guard-Break / Counter Stance, dan runtime Attributes.
- `audits/LIVE_V1295_ARCHITECTURE_AUDIT.md` — Dokumentasi arsitektur live build (`GameId = 10771959469`, `PlaceId = 92364864530407`, `PlaceVersion = 1295`) tersinkron dengan dump murni Composite `20261216T232804Z`: pemetaan 6 Place, model keamanan server-authoritative, struktur `Workspace.World.Entities` (Player vs NPC), 3 lapisan jaringan (`Networker`, `Titan.Net` + `107` remote, `SwiftPacket`), state machine combat/QTE/timing server, enforcer fisika client, dan konfigurasi moderasi.
- `HANDOFF.md` — Status terkini verifikasi live `PlaceVersion = 1295` dan referensi artefak decompile.
- `AGENTS.md` — Aturan workspace, daftar `UserId` staff/dev, dan safety gate.
- `build.ps1` — Builder modular `src/*.lua` -> `main.lua` / `main_free.lua` dengan `LuauBlockVerifier`.
- `src/01_core_state.lua` .. `src/10_ui_builder.lua` — Suite modular zero-hook **Fluffy Calamity (`v1.4`)**: Auto-Parry + 3D Projectile/Beam/AoE Defense (`638` unique Animation IDs termasuk `251` event-synced `ATTACKS` dengan `29` multi-hit + `108` `VisualPacket` replicator specs dengan normalisasi nama folder live & `T0`/ranged windup compensation, seluruh logika cerdas built-in otomatis), Combat Minigames (`Clash`, `Barrier Chant`, `Beat Combo`), **`CoreGui` `myHrp`-adorneed 3D Hitbox Visualizer** (`identity-8` thread guard), **Custom Tactical UI Cursor Overlay** (`CalamityCursorOverlay`), **Native `CALAMITY` `Sarpanch` + `MissionMarkers.Art` ESP & Quest Navigator**, **Combat Telemetry & Forensic `UNHANDLED_HIT` Logger** (dengan filter DoT Burn/Bleed), Staff Protection, dan UI 3-Tab bersih untuk buyer (`Combat`, `Visuals`, `Settings`).
- `main.lua` & `main_free.lua` — Hasil kompilasi `build.ps1` (`7,148` baris, `293.1 KB`, `Block check: OK`) beserta `loader.lua` / `loader_free.lua`.
- `tests/test_defense_matrix.py` — Pengujian terisolasi katalog animasi (`0` overlap), `105` spesifikasi `VisualPacket`, matematika lintasan proyektil 3D TTC, batas aman QTE (`>= 135ms`), dan audit zero-hook bundle.
