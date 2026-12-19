# Calamity Workspace Rules (`AGENTS.md`)

Follow these rules for every code or feature change in this repository (`C:\Users\bevan\Documents\BeverlyHub\calamity`):

## 1. Release & Versioning Workflow

1. **Always bump the version on every change**
   - Increment the minor version by `+0.1` on every change (for example: `1.0` -> `1.1` -> `1.2`).
   - Update `ClientCtx.Version` in `src/01_core_state.lua` so the in-game UI badge reflects the new version immediately.

2. **Always rebuild before committing**
   - Run `powershell -ExecutionPolicy Bypass -File .\build.ps1` and confirm exit code `0` and `Block check: OK`.
   - Keep generated outputs (`main.lua`, `main_free.lua`) in sync with `src/`.

3. **Always commit and push to GitHub after every change**
   - Stage the modified `src/` files, rebuilt `main.lua` / `main_free.lua`, and any updated workspace files.
   - Commit with the new version noted in the commit message (e.g. `v1.1: ...`) and push to `origin main` (`https://github.com/bevankeren/calamity.git`) so `loader.lua` and `Auto Re-Execute` (`queue_on_teleport`) always pull the latest build.

## 2. Project Architecture (Same Standard as `linkstart`, `eldforge`, `shinobiorigins`)

- Keep all source code modular under `src/` (`01_core_state.lua` .. `10_ui_builder.lua`). Never edit `main.lua` or `main_free.lua` directly; edit `src/` and run `build.ps1`.
- Centralize all build-dependent values (`PlaceId`, `PlaceVersion`, remote paths, animation IDs, timing windows, anti-cheat bounds, staff IDs) in one named config block with verified build provenance.
- Never invent remotes, animation IDs, offsets, or anti-cheat thresholds. Keep unmeasured values explicitly marked unknown until verified on the live client via MCP.

## 3. Verified Live Release & Pre-Release Ground Truth (`PlaceVersion 1321`)

- **Live Universe (`GameId = 10771959469`)**:
  - `CALAMITY` Menu: `PlaceId = 113191753203169` (`PlaceVersion = 2404`)
  - `Game` (Main Gameplay): `PlaceId = 92364864530407` (`PlaceVersion = 1321`)
  - `Ranked`: `PlaceId = 106602008843053`
  - Staging Dev Places: `97723354464307` (`MENU [DEV]`), `103153163704735` (`RANKED [DEV]`), `106990542441360` (`CALAMITY [DEV]`).
- **Live Pure Composite Dump (`PlaceVersion = 1321`)**: `C:\Users\bevan\Downloads\scripts-Game-kaerinark-20261219T191409Z` (`2,161` `.luau` scripts). Baseline `PlaceVersion = 1295` (`2,140` scripts, `30,508,374` bytes) tetap di `C:\Users\bevan\Downloads\calamity\scripts-Game-kaerinark-20261216T232804Z` & documented in `audits/LIVE_V1295_ARCHITECTURE_AUDIT.md`; baseline animasi v1321 di `audits/v1321_animations.json`.
- **Pre-Release EA Lobby (`PlaceVersion = 12`)**: `GameId = 10787103821`, `PlaceId = 86116326628319` (`audits/ea_v12_dump/`, 35 scripts).
- **Group & Staff Guard (`Sushi Deluxe Studios`, `CreatorId = 819859458`)**:
  - Group staff rank threshold: `Rank >= 100` (`Tester = 100`, `Staff = 199`, `Asset Dev = 249`, `Calamity = 249`, `TC Developer = 250`, `Admin = 254`, `Co-Owner = 254`, `Owner = 255`).
  - Core dev `UserId`s (`ReplicatedStorage.EarlyAccess.Team`):
    `1931322923` (`celestialclozy`), `1738633046` (`Imnotgonnalikethis`), `955206640` (`dragonmaster3906ALT`), `1043063009` (`DonHydraPlayz`), `1782643` (`irix`), `3207108852` (`kixanimates`), `2679510600` (`AM9FT`), `3251335368` (`Javnaww`), `1509653611` (`Kckylan`), `93430296` (`jittabug`).

## 4. Verified `PlaceVersion 1321` Networking, Physics & QTE Guardrails

1. **Version Guard**:
   - Validate `game.GameId == 10771959469` (and verify `game.PlaceVersion` against `1321` on `PlaceId = 92364864530407`) before activating live hooks/automation.
2. **`Networker` Binary Packet Screening (`ReplicatedStorage.Networking.Networker`)**:
   - Server `Networker.SetScreen` flags `"Malformed"`, `"Unknown"` (`PacketId` outside `0..7`), and **`"Flood"`** (`> 8,000` virtual bytes/frame, where each raw `FireServer` call counts as `math.max(buffer.len(buf), 800)` bytes -> max `10` raw `FireServer` calls/frame). Always dispatch actions through the live `EntityPacket.Input` / `VirtualKeys` batcher (`1/60s` flush) instead of spamming raw `RemoteEvent:FireServer`.
   - Remember `Block` is **edge-triggered** (`Input:Fire("Block", true/false, {})`); only `M1` and `M2` run `0.1s` hold-refresh on `PreRender`.
3. **`Titan.Net` (`107` Remotes) & Honeypot/Unused Remotes**:
   - All `75` `RemoteEvent`s and `32` `RemoteFunction`s under `Titan.Remotes` are wrapped by `ServerScriptService.Systems.AntiCheat.Hook.Remote`. Never invoke unreferenced server-guarded remotes (`GiveYen`, `SetLevel`).
   - `DynamicMovement` `SwiftPacket` `PlayVisual` enforces `:RateLimit(30, 1)` and string length `<= 64`.
4. **UI & Physics Enforcers (`PlayerScripts`)**:
   - Parent custom UI under `CoreGui` / `gethui()` (never leave opaque full-screen frames in `LocalPlayer.PlayerGui` where `InputWatchdog` logs `> 60s` screen-cover warnings).
   - Respect `FloatFree` (destroys unauthorized body movers on `Character` / `Terrain`), `WallGuard` (post-simulation solid-wall sweep), `SafeZoneBarrier` (`InCombat` bounce-back), `JumpCooldown` (`1.0s` idle / `2.5s` `InCombat`), and `MovementTell` (replicates 12 movement state attributes to server).
5. **QTE & Combat Timing Floors**:
   - `Titan.Remotes.ClashChant` (`SwordClash`): server enforces **`Least = 0.11` (`110ms`)** minimum reaction time (`KeyWindow = 0.8s`); clamp automated responses to human-plausible delays (`>= 125ms`).
   - `MomentumQTE`: synchronized to `workspace:GetServerTimeNow()` (`MomentumAt`, `MomentumFor` default `0.35s`, `Early = 0.05s`).
