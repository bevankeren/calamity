# CALAMITY (`Titan`) — Live Architecture, Networking & Security Audit (`PlaceVersion 1295`)

Dokumen ini merangkum hasil observasi read-only pada client live (`PlaceId = 92364864530407`, `PlaceVersion = 1295`) serta audit statis terhadap dump murni **Composite** terbaru dari sesi `Game`:
- **Referensi Utama — Dump Composite (`2026-12-16T23:28:04Z`, `StandardServer`)**: `C:\Users\bevan\Downloads\calamity\scripts-Game-kaerinark-20261216T232804Z` — `2,140` script `.luau` (`100%` Composite, `0` Fission, `0` gagal decompile, `skipped = 1` server `Animate:Script` di `nil`; total `2,141` file termasuk `manifest.json`, `30,508,374` bytes) pada `JobId = fe4a975e-1864-493f-8534-a56038e6e6fa`.
- **Riwayat Pembanding Sebelumnya**: Dump #1 (`22:50:29Z`, `ReservedServer`, `2,131` script) dan Dump #2 (`23:09:58Z`, `StandardServer`, `2,151` script campuran Composite/Fission).

Seluruh angka, struktur paket, daftar remote, atribut runtime, dan nomor baris di bawah telah disinkronkan ke hasil decompile murni **Composite (`20261216T232804Z`)** tanpa asumsi atau nilai tebakan.

---

## 1. Topologi Universe, Place & Perbandingan Dua Dump (`PlaceVersion 1295`)

Build rilis berjalan pada Universe utama (`GameId = 10771959469`) yang terpisah dari Universe lobby pre-release (`CALAMITY EA`, `GameId = 10787103821` / `PlaceId = 86116326628319`).

| Nama Place | `PlaceId` | `GameId` (Universe) | Peran / Keterangan Terukur |
| :--- | :--- | :--- | :--- |
| **`CALAMITY`** | `113191753203169` | `10771959469` | Entry point / Menu utama publik |
| **`Game`** | `92364864530407` | `10771959469` | Server gameplay utama (`PlaceVersion = 1295`, `StandardServer` & `ReservedServer`) |
| **`Ranked`** | `106602008843053` | `10771959469` | Server pertandingan Ranked publik |
| **`MENU [DEV]`** | `97723354464307` | `10771959469` | Staging menu internal developer |
| **`RANKED [DEV]`** | `103153163704735` | `10771959469` | Staging Ranked internal developer |
| **`CALAMITY [DEV]`** | `106990542441360` | `10771959469` | Staging gameplay internal developer |

- **Grup Pengembang**: `Sushi Deluxe Studios` (`CreatorId = 819859458`).
- **Hasil Verifikasi Konsistensi Antar-Dump (`PlaceVersion = 1295`)**:
  - Seluruh dump (`ReservedServer` maupun `StandardServer`) berada pada **`PlaceVersion = 1295`** tanpa perubahan bytecode game.
  - Variasi jumlah total file antar-sesi (`2,131` -> `2,151` -> `2,140` script) murni berasal dari jumlah karakter pemain aktif yang sedang berada di `Workspace.World.Entities.<Username>.Animate` pada server saat pengambilan dump, sedangkan selisih konstan `skipped = 1` pada `scriptStore` berasal dari `1` instance `Animate:Script` (`RunContext.Legacy`) di `nil` yang tidak memiliki bytecode client.
  - Pada dump referensi murni **Composite (`20261216T232804Z`)**, seluruh `2,140` script ter-decompile bersih (`30.51 MB`, lebih ringkas `22.4%` dibanding dump campuran Fission `39.32 MB`) tanpa bug *register aliasing* maupun blok komentar metadata Fission.

---

## 2. Arsitektur Keamanan: Absennya Client Tamper Script vs Otoritas Server Penuh

Pemeriksaan runtime dan statis pada seluruh `2,140` script client memastikan bahwa `CALAMITY` **tidak memakai anti-cheat pendeteksi memori/hook tradisional di sisi client**, melainkan memusatkan seluruh validasi state dan jaringan di server:

1. **Inspeksi Runtime Client (`PlaceVersion = 1295`)**:
   - `0` instance `Actor` paralel aktif.
   - `0` script anti-cheat berjalan di `nil` parent (instance di `nil` hanyalah karakter pemain yang sedang stream-out/respawn beserta `Animate` bawaan).
   - `0` koneksi Lua pada `ScriptContext.Error`, `LogService.MessageOut`, `Humanoid:GetPropertyChangedSignal("WalkSpeed")`, `Humanoid.Changed`, maupun `HumanoidRootPart.ChildAdded`.
2. **Klarifikasi Seluruh Modul Bernama `*Guard*`, `*Watchdog*`, dan `*Hook*` di Client**:
   Audit penuh atas seluruh file di `PlayerScripts` dan `ReplicatedFirst` membuktikan bahwa semua modul dengan kata `Guard`, `Watchdog`, atau `Hook` adalah sistem visual atau pemulih bug/softlock gameplay, bukan pendeteksi modifikasi memori:
   - **`PlayerScripts/CopyGuard.luau`** (`baris 4-56`): Memeriksa setiap `0.25s` apakah part decal pakaian (`workspace.ClothBloodDrawn` dan `workspace.ClothHolesDrawn`) bergeser `> 1.2` studs dari `Weld.Part0`, lalu mengembalikan `CFrame`-nya.
   - **`PlayerScripts/InputWatchdog.luau`** (`baris 9-377`): Pemulih anti-softlock UI. Bila atribut `InMenu`/`InDialogue` tersangkut (`Stuck = 25s` atau pemain menekan tombol gerak `15` kali dalam `6s` tanpa elemen GUI aktif di bawah kursor), atau `TutorialSink` tertinggal `> 45s` di luar tutorial, script mereset `InMenu`/`InDialogue`, melepas `19` action `ContextActionService` (`CursedMenuHold`, `InventoryHold`, dll.), serta menaikkan atribut `LocalPlayer.InputFreed`. Hanya memindai `LocalPlayer.PlayerGui` (tidak menyentuh `CoreGui`) untuk mencatat `warn` lokal jika ada `GuiObject` opak (`>= 95% x 90%` layar, `BackgroundTransparency < 0.05`) menutupi layar selama `> 60s`, serta memulihkan `ProximityPromptService.Enabled = true` bila mati `>= 15s` tanpa `Claims.Held("PromptsOff")` atau `legitHold()` (`baris 291-377`).
   - **`PlayerScripts/LimpGuard.luau`** (`baris 10-62`): Mematikan `CanCollide` pada `Character.RagdollColliders` apabila atribut `Limp == true` bertahan `>= 0.2s` sementara `Humanoid.PlatformStand == false`, lalu memulihkannya saat `Limp` berakhir.
   - **`PlayerScripts/PixelTimeGuard.luau`** (`baris 13-35`): Memulihkan `Pixel.TimeScale` dan `Pixel.BitsTimeScale` kembali ke `1` apabila efek hitstop/slow-motion visual tersangkut di bawah `0.999` selama `> 8` detik.
   - **`PlayerScripts/GuardSight.luau`** (`baris 9-135`): Sistem penyamaran visual pada `RenderPriority.Camera.Value + 2` untuk karakter dengan atribut `GuardUnseen == true` — membuat karakter sendiri semi-transparan (`LocalTransparencyModifier = 0.6`), sedangkan karakter pemain lain dibuat tak terlihat penuh (`LocalTransparencyModifier = 1`, `HumanoidDisplayDistanceType.None`, dan mematikan `BillboardGui`, `SurfaceGui`, `ParticleEmitter`, `Trail`, `Beam`, `Light`).
   - **`ReplicatedFirst/TouchLayoutLast/Hook.luau`**: Tabel placeholder `{ Step = nil }` untuk tata letak kontrol sentuh perangkat mobile.
3. **Pusat Validasi Server**:
   - Seluruh otoritas gameplay kritis (validasi remote, rate-limit paket biner, perhitungan cooldown, durasi stun, preloading panjang animasi combat di `ServerStorage.AnimatorWarm`, hitbox/impact time senjata, ekonomi, dan status karakter) dijalankan penuh di server melalui `ServerScriptService.Systems.AntiCheat.Hook`, `Networker.SetScreen`, `Entity.Managers.Animator`, dan `Entity.Managers.Behavior`.

---

## 3. Hierarki Dunia & Replikasi Entity Live (`Workspace.World` & `EntityReplicator`)

### A. Struktur `Workspace.World` (`StandardServer`)
Objek gameplay utama di `Workspace` diorganisasikan di bawah `Workspace.World` (`Configuration`), berdampingan dengan folder visual client (`ClientFX`, `Destruction`, `ClothBloodDrawn`, `ClothHolesDrawn`, `CrispFaces`, `StoryClient`, `TenShadows`, `Locations`, `Map`):
- `Workspace.World.Entities` (`Configuration`): Menampung seluruh model karakter hidup, baik pemain maupun NPC/Curse.
- `Workspace.World.Debris` (`Configuration`): Partikel fisik/pecahan lingkungan (dikecualikan pada raycast bidikan kamera di `ClientInput`).
- `Workspace.World.Veils`, `DomainShards`, `Missions`, `Spars`, `LostLimbs`, `Interactables`, `Map`.

### B. Pemisahan Struktur Player vs NPC di `Workspace.World.Entities`
Seluruh model di dalam `Workspace.World.Entities` membawa tag `CollectionService` `"Entity"` serta atribut identitas `_lemonadeUniqueId` (`string`), namun dibedakan oleh struktur nama dan kelompok atributnya:

| Karakteristik | Karakter Pemain (`Player`) | Karakter NPC / Curse Spirit / Townsfolk |
| :--- | :--- | :--- |
| **Format `Model.Name`** | `<Username>` (cocok dengan `Players:GetPlayerFromCharacter(model)`) | UUIDv4 (`xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`) |
| **Binding `EntityReplicator`** | Hanya `LocalPlayer.Character` yang diikat penuh (`_bindLocal`: `Animator`, `Behavior`, `Controller`, packet listeners). Pemain lain hanya dipasangi `ItemReplicator.AttachReplicator`. | Hanya dipasangi `ItemReplicator.AttachReplicator` di client (`PreRender` untuk senjata, pakaian, wajah, dan kosmetik). |
| **Atribut Karakter Terukur** | `Posture` (`number`), `Weapon` (`string`), `HasWeapon` (`boolean`), `DealtDamage` (`boolean`), `state` (`string`), `busy` (`boolean`), `canRun` (`boolean`), `Clothing`, `ClothBlood`, `ClothHoles`, `St_<Status>` (`string`), `_lemonadeUniqueId`. | `Kaisen` (`string`), `KaisenName`, `KaisenTitle`, `KaisenGrade` (`number`), `KaisenState` (`string`), `KaisenAggression`, `KaisenAggro`, `KaisenHeat`, `KaisenFolk` (`boolean`), `KaisenTraits`, `KaisenYield`, `Faction`, `CursePersona`, `CursedEnergy`, `MaxCursedEnergy`, `Posture`, `Strength`, `Defense`, `Agility`, `Output`, `Reserves`, `Weapon`, `NoCE`, `DownKill`, `DownKillCap`. |
| **Atribut `Players.LocalPlayer`** | Menyimpan profil lengkap (`166` atribut): `Level`, `Exp`, `Grade`, `GradeExp`, `Clan`, `Health`, `Hunger`, `CursedEnergy`, `Strength`/`Defense`/`Agility`/`Intelligence`/`Barrier` (+ `*Bonus`, `*Gear`), `Hotbar`, `Hotbar2`, `Area`, `InWorld`, `InputFreed`, dll. | *(Tidak memiliki instance di service `Players`)* |

- **Replikasi Status Visual (`PlayerScripts/StatusLooks.luau`)**: Membaca atribut status aktif (seperti `St_Soaked`, `St_TraitHungry`, `Exposed`, dll.) yang dipetakan melalui `ReplicatedStorage.Titan.StatusBook`, lalu merender ikon `BillboardGui` (`StatusMarks`, `MaxDistance = 90` studs) beserta tumpukan (`Stacks`) dan efek tepi layar (`StatusScreen`).
- **Indra Pelacak Bawaan (`PlayerScripts/TrackingSense.luau` & `SenseFocus.luau`)**: Tombol `Keybinds.CursedSense` (`Enum.KeyCode.J`) mengaktifkan overlay pelacak khusus karakter Heavenly Restriction (`LocalPlayer:GetAttribute("Energy") == "none"`), menggunakan jangkauan `TrackingReach` (`1.5x` dengan skill `Tracking.Hunter.Key`) untuk menampilkan indikator `Heart` (`tr_heart`) / `Rot` (`tr_rot`) dan jejak `Scent`, serta `SenseFocus` (`40..52` studs) untuk objek `StoryResidue`.

---

## 4. Tiga Lapisan Jaringan (Networking Stack)

Game memisahkan komunikasi client-server ke dalam tiga sistem dengan mekanisme validasinya masing-masing.

### A. Lapis 1 — `ReplicatedStorage.Networking.Networker` (`Networker/init.luau`)
Digunakan untuk input combat utama, replikasi state `Entity`, visual combat, dan permintaan reset karakter melalui satu instance `Networking.Networker.RemoteEvent`.

- **Batching & Flush Client (`Networker/init.luau:515-555, 639-652`)**:
  - Setiap pemanggilan `Packet:Fire(...)` menulis `PacketId` (`u8`) diikuti payload biner ke antrean `buffer` lokal (`tbl_2`).
  - Coroutine `clientFlush` mengirim gabungan buffer ke server setiap `1/60` detik (`0.016666...s`) pada `RunService.Heartbeat`.
  - Apabila buffer tertahan tanpa terkirim selama `> 10` detik, paket otomatis dibuang di client dan tidak dikirim terlambat (`init.luau:522-526`).
- **Screening & Rate-Limit Server (`Networker/init.luau:402-493, 655-659`)**:
  - Server mendaftarkan fungsi inspeksi melalui `Networker.SetScreen(callback)` yang menandai tiga kategori anomali:
    1. **`"Malformed"`**: Argumen pertama bukan tipe `buffer`, argumen `instances` bukan `table`, atau deserialisasi melempar runtime error (`init.luau:403-406, 490-492`).
    2. **`"Unknown"`**: Byte `PacketId` (`u8`) tidak ditemukan di tabel `lookup` server (`init.luau:436-441`).
    3. **`"Flood"`**: Akumulasi biaya byte per pemain dalam satu frame server melebihi **`8,000` bytes**, di mana setiap `FireServer` dihitung minimal **`800` bytes** (`math.max(buffer.len(buf), 800)` pada `init.luau:408-421`). Artinya, lebih dari `10` pemanggilan `RemoteEvent:FireServer` mentah dalam satu frame server akan langsung memicu flag `"Flood"`.
- **Tabel Packet ID Terverifikasi (Atribut `Networking.Networker.RemoteEvent`)**:

| `PacketId` (`u8`) | Nama Atribut / Paket | Modul Definisi | Skema Payload | Arah & Fungsi |
| :---: | :--- | :--- | :--- | :--- |
| `0` | `ReplicateAnimation` (`ReplicateBehavior`) | `Networking/Packets/EntityPacket.luau:7` | `String, { Any }` | Server -> Client: Sinkronisasi state `Behavior` & cooldown pada `LocalPlayer` |
| `1` | `ReplicateController` | `Networking/Packets/EntityPacket.luau:8` | `String, { Any }` | Server -> Client: Sinkronisasi mover/parameter kontrol gerak pada `LocalPlayer` |
| `2` | `ReplicateAnimator` | `Networking/Packets/EntityPacket.luau:9` | `String, { Any }` | Server -> Client: Sinkronisasi pemutaran animasi pada `LocalPlayer` |
| `3` | `Input` | `Networking/Packets/EntityPacket.luau:10` | `String, Boolean8, Any` | Client -> Server: Pengiriman aksi (`M1`, `Block`, `Dash`, `Aim`, `Ability`, dll.) |
| `4` | `HotbarAbility` | `Networking/Packets/EntityPacket.luau:11` | `NumberU8` | Client -> Server: Aktivasi slot hotbar (`1..10`) |
| `5` | `Visuals` | `Networking/Packets/VisualPacket.luau:6` | `Any` | Server -> Client: Replikasi VFX/SFX (spatial culling `<= 350` studs untuk combat/movement) |
| `6` | `ResetRequest` | `Networking/Packets/HealthPacket.luau:7` | *(kosong)* | Client -> Server: Permintaan reset karakter (`ResetControl.luau:9-34`) |
| `7` | `ResetDenied` | `Networking/Packets/HealthPacket.luau:8` | *(kosong)* | Server -> Client: Penolakan reset (misal saat `InCombat`) |

### B. Lapis 2 — `ReplicatedStorage.Titan.Net` (`Titan/Net.luau`) & Katalog `107` `Titan.Remotes`
Mengelola tepat **`107` remote** (**`75` `RemoteEvent`** dan **`32` `RemoteFunction`**) di bawah folder `ReplicatedStorage.Titan.Remotes`.

- **Wrapper Anti-Cheat Server (`Titan/Net.luau:42-118`)**:
  - Fungsi `Net.Guard(remote, rule, callback)` memuat `ServerScriptService.Systems.AntiCheat.Hook` dan mendaftarkan seluruh remote melalui `Hook.Remote(remote, rule, callback)`.
  - Jika `Hook.Loaded` belum aktif di lingkungan Studio, `Net.Guard` melempar error eksplisit bahwa remote terhubung tanpa guard (`Net.luau:92-97`).
- **Inventaris Lengkap `75` `RemoteEvent` (`Titan.Remotes`)**:
  `Announce`, `Arsenal`, `Bandaging`, `Bathhouse`, `Belongings`, `BlackMarketOpen`, `BossRoom`, `CarryBox`, `Challenge`, `Chokeout`, `CityVeil`, `ClanStanding`, `ClanWarn`, `ClanWork`, `ClashChant`, `CombatFeedback`, `Completion`, `Contracts`, `Crucible`, `CurseExorcised`, `CurseFeast`, `CursedNotice`, `CursedSpirits`, `Cutscene`, `DeathCard`, `Duels`, `EncounterEvent`, `FastRun`, `FoodSeat`, `GiveYen`, `Goodwill`, `Guide`, `GuildDoorPush`, `GuildPush`, `GuildRaid`, `HeightenedSenses`, `InvasionEvent`, `InventoryCurse`, `InventoryEvent`, `Journal`, `Library`, `Lives`, `Messages`, `MissionAction`, `MissionEvent`, `MistGate`, `MovementTell`, `MutualLove`, `NpcNotice`, `NueRide`, `Party`, `Phone`, `PhoneCall`, `PickupEvent`, `Preload`, `ProfileChanged`, `QuickUse`, `Raids`, `Servers`, `SetLevel`, `SeveredHead`, `ShadowSwim`, `Shrine`, `SkillsLooked`, `Spar`, `Standing`, `StationShed`, `Store`, `TenShadows`, `Tengen`, `TownsfolkAction`, `TownsfolkEvent`, `TradingNews`, `Tutorial`, `VeilChant`.
- **Inventaris Lengkap `32` `RemoteFunction` (`Titan.Remotes`)**:
  `AdminCommand`, `AdminPanel`, `Bank`, `BlackMarket`, `BountyTake`, `Crafting`, `FoodShop`, `GetProfile`, `Guild`, `GuildDoor`, `InvestStat`, `Job`, `KaisenInfo`, `KaisenTalk`, `PlaceTalk`, `Play`, `SaveSettings`, `SelectSlot`, `SenseTrail`, `SetHotbar`, `Settings`, `StoryAct`, `Tailor`, `Threads`, `TitleEquip`, `Trading`, `TreeBuy`, `TreeRespec`, `UseItem`, `Vow`, `WeaponShop`, `YenDrop`.
- **Remote Tanpa Pemanggil Client**:
  - `GiveYen` dan `SetLevel` eksis di `Titan.Remotes`, tetapi memiliki **`0` referensi pemanggil** di seluruh `2,140` script client dan dilindungi oleh `Net.Guard` di server.

### C. Lapis 3 — `SwiftPacket` (`DynamicMovement/Modules/Shared/Packets.luau`)
Digunakan khusus oleh subsistem parkour/pergerakan dinamis untuk mereplikasi `16` jenis efek visual gerak (`RunVfx`, `RunVfxStop`, `CloudVfx`, `LandVfx`, `DashSmoke`, `FrontDash`, `GlideVfx`, `SideDash`, `ZiplineStart`, `ZiplineStop`, `MixSlideJump`, `MixExtraJump`, `MixWallRun`, `MixWallJump`, `MixClimb`, `MixClimbJump`):
- Paket `PlayVisual` dideklarasikan dengan `:RateLimit(30, 1)` (maksimal 30 paket per detik) serta `:Validate` di server yang memeriksa `player.Character ~= nil` dan panjang string `<= 64` karakter (`Packets.luau:10-15`).

---

## 5. Sistem Input, Combat State Machine, QTE & Timing Server

### A. Pengiriman Intent Input (`Entity/Control/ClientInput/init.luau` & `Utilities/Enums/Keybinds.luau`)
Client tidak menghitung damage atau mengirim event "hit" ke server, melainkan hanya meneruskan state tombol dan arah bidikan melalui `EntityPacket.Input`:
- **Pemetaan Tombol Default (`Keybinds.luau:3-19`)**:
  - `M1 = MouseButton1`, `M2 = MouseButton2` (termasuk Feint saat windup), `Block = F`, `Critical = R`, `Weapon = Z`, `Dash = Q`, `Sprint = LeftShift`, `Crouch = LeftAlt`, `Jump = Space`, `Charge = C`, `Carry = V`, `Execute = B`, `HotbarSwap = T`, `OutputControl = H`, `CursedSense = J`.
- **Siklus Input & `VirtualKeys`**:
  - Tombol ditekan/dilepas memicu `Input:Fire(actionName, isDown, args)` (`ClientInput/init.luau:390`), kecuali saat pemain memiliki atribut `InMenu` atau `InDialogue == true` (`ClientInput/init.luau:409`). Modul `Utilities/Enums/VirtualKeys.luau` (`baris 8-22`, terhubung di `ClientInput/init.luau:423-444`) menyediakan jalur input virtual resmi (`VirtualKeys.Press(name, isDown)` dan `VirtualKeys.Tap(name)` dengan pulsa `0.06s`).
  - **Hanya `M1` dan `M2`** (`tbl_2 = { M1 = true, M2 = true }` pada `ClientInput/init.luau:197-200, 391`) yang disimpan di `lookup` dan diperbarui setiap `0.1s` di `RunService.PreRender` (`ClientInput/init.luau:446-483`). **`Block` bersifat edge-triggered** (`Input:Fire("Block", true, {})` saat tekan, `Input:Fire("Block", false, {})` saat lepas, tanpa refresh `0.1s`).
  - Generator argumen aksi (`ClientInput/*.luau`): `Dash.luau` (`baris 7-33`) mengirim arah `"W" | "A" | "S" | "D" | nil`; `M1.luau` (`baris 49-82`) mengirim `"Default" | "Assassinate" | "Aerial" | "AerialSuper" | "RunAttack"` saat tekan dan `Camera.CFrame.LookVector` saat lepas (`ClientInput/init.luau:380-388`).
  - Saat entity memiliki behavior `Aiming`, `Looking`, atau `Pointing`, client mengirimkan target `Input:Fire("Aim", true, targetPos)` setiap `0.05s` (`20 Hz`) hasil raycast `600` studs dari kamera (mengabaikan `Character` dan `Workspace.World.Debris`) atau proyeksi `LookVector * 50,000` (`ClientInput/init.luau:103-143, 488-557`). Saat memiliki behavior `SlashAim`, client mengirim sudut tebasan `Input:Fire("Slash", true, angle)` hingga `30 Hz` (`ClientInput/init.luau:693-755`).
  - Saat `Tool` beratribut `WeaponClass` masuk ke karakter, client memanggil `Humanoid:UnequipTools()` dan mengirim `Input:Fire("Ability", true, tool)` (`ClientInput/init.luau:41-58`).

### B. Otoritas State, Preload Animasi Server, Hitbox & Timing (`Behavior`, `Animator`, `WeaponStats`, `Guard`, `PerfectDodge`, `Config`)
1. **Preload Durasi Animasi di Server (`Entity/Managers/Animator/init.luau:34-95`)**:
   - Saat server menyala, `Animator` membangun rig sementara `ServerStorage.AnimatorWarm` untuk memuat seluruh animasi di `ReplicatedStorage.Animations` (menunggu hingga `>= 90%` klip memiliki `Length > 0`, batas waktu `20s`) sehingga server mengetahui panjang animasi asli tanpa bergantung pada laporan client.
2. **State & Cooldown (`Entity/Managers/Behavior/init.luau`)**:
   - Seluruh state aktif (`Action`, `Stun`, `TrueStun`, `Swing`, `InCombat`, `Sprint`, dll.) beserta `*Cooldown` dikelola dengan timer `LifeTime` yang dikurangi setiap `RunService.PreSimulation` (`Behavior/init.luau:10, 28-54`).
   - Penskalaan durasi cooldown (`CooldownScale` dan `CooldownStretch` pada `Behavior/init.luau:77-122`) hanya dieksekusi bila `RunService:IsServer() == true`, dengan batas minimum `Config.Cooldowns.Least = 0.35s` dan pengali `Skills = 1.25` (`Config.luau:2153-2177`). Pengecekan pengecualian hyper-armor boss ditangani oleh `BossBody` (`Behavior/init.luau:126-133`).
3. **Timing Impact Senjata (`Titan/WeaponStats.luau`)**:
   - Server mencocokkan `AnimationId` serangan terhadap tabel `WeaponStats.K.HitAt` yang memetakan **`57` `AnimationId` unik** (`41` entri dasar pada `WeaponStats.luau:29-71` ditambah `16` entri Cursed Tool `SplitSoul` [`4`], `ThousandMiles` [`4`], dan `Kamutoke` [`8`] pada `WeaponStats.luau:108-122`) ke titik waktu benturan eksak (`0.10s` hingga `0.4167s`), dengan fallback `HitGuess = 0.33s`, durasi aktif `HitLength = 0.08s`, batas minimum `Least = 0.06s`, dan jeda kombo `StringRest = 0.5s`. Statistik live juga dapat di-override server via JSON pada `ReplicatedStorage.WeaponStatsLive:GetAttribute("Data")` (`WeaponStats.luau:408-424`).
   - Di DataModel `ReplicatedStorage` (`721` total instance `Animation`), `53` dari `57` `AnimationId` tersebut terpetakan langsung ke `ReplicatedStorage.Animations.Weapons.*` (`24` animasi: `Fist`, `Feral`, `Glock`, `Katana`, `Staff`, `Tanto`) dan `ReplicatedStorage.Models.Weapons.*` (`29` ID unik / `32` instance pada model senjata lainnya; `4` sisanya adalah ID alternatif `Kamutoke` pada baris `121`).
   - Jangkauan maksimum senjata jarak jauh ditetapkan pada `Glock = 72`, `DualPistols = 78`, dan `Bow = 140` studs (`WeaponStats.luau:72-76`).
4. **Konstanta Guard, Parry, Perfect Dodge & Tiga Mekanik QTE**:
   - **`Titan/Guard.luau` (`Knobs`, baris `7-98`)**: `PerfectWindow = 0.1s` (`100ms`), `BlockWalk = 0.3`, `Dodge = 0.15s`, `PerfectDodge = 0.3s`, `DeflectReach = 140`, `DeflectSpeed = 160`, `DeflectAgain = 0.5s`.
   - **`Titan/PerfectDodge.luau` (baris `4-16`)**: `Window = 0.14s`, `Again = 1.2s`, `Reach = 16`, `Safe = 0.45s`, `Grace = 1.0s`, `Open = 0.75s`.
   - **QTE 1 & 2 — `SwordClash` (`ClashChant`) & `VeilChant` (`Titan/Config.luau:1226-1264`, `PlayerScripts/CursedVeil/init.luau:1786-1817`)**: Memakai remote `Titan.Remotes.ClashChant` dan `Titan.Remotes.VeilChant`. Untuk `SwordClash`, daftar tombol adalah `{Q, E, R, F, Z, X, C, V}` dengan `Reach = 9` studs, `Window = 0.3s`, `KeyWindow = 0.8s`, dan batas minimum waktu reaksi server **`Least = 0.11s` (`110ms`)**.
   - **QTE 3 — `MomentumQTE` (`PlayerScripts/MomentumQTE.luau:14-543`)**: QTE berbasis atribut server pada karakter bertag `"MomentumBeat"` (`MomentumAt`, `MomentumFor` default `0.35s`, `MomentumMove` nama skill hotbar, dan hasil validasi server `MomentumEnd` bernilai `"hit"`, `"early"`, atau `"miss"`). Berjalan sinkron terhadap `workspace:GetServerTimeNow()` dengan toleransi awal `Early = 0.05s` dan batas jarak tampilan `Far = 140` studs.

### C. Replikasi Visual Combat (`Networking/Packets/VisualPacket.luau` & `Utilities/Visuals/Replicator/*`)
- Setiap event `VisualPacket.OnClientEvent` (`PacketId = 5`) mendispatch tabel `{ Visual = <ModuleScript>, Props = <table> }` melalui `Utilities/Visuals/Replicator/init.luau:86-102` ke `248` modul visual (`139` `Abilities`, `38` `Weapons`, `31` `Combat`, `11` `Curses`, `7` `Movement`, `6` `Encounters`, `3` `Bosses`, `3` `CurseUsers`, dll.) dengan kunci standar yang dipetakan di `Utilities/Visuals/Silhouette.luau:81-99`: pelaku (`Character`, `Caster`, `Attacker`, `By`), target (`Victim`, `Target`, `Body`, `Spirit`, `Model`), dan posisi (`At`, `Position`, `Center`, `Spot`).
- Server menerapkan spatial culling `NEAR = 350` studs pada `VisualPacket:Fire(...)` untuk event `PlaySound`, `Combat/{Hits, HitFlash, Indicator, Trail, Swing}`, dan `Movement/{Dash, AirJump, Wall}` sehingga paket visual hanya dikirim ke pemain dalam radius `350` studs (plus karakter penyerang) apabila jumlah penerima `<= 50%` populasi server (`VisualPacket.luau:25-95`).
- `Combat/Indicator.luau` (`baris 23-113`): Menampilkan highlight merah + `crit_flash` + suara `CriticalNotify`/`Critical` untuk `Spot == "Critical"`, atau kilatan `glint` + jalur tebasan `SwingPath.Start` pada ujung `Blade` / bagian tubuh untuk serangan standar.
- `Combat/Feint.luau` (`baris 9-25`): Memutar `Sounds.Combat.Feint` dan sprite `dust_puff` pada karakter penyerang tepat saat serangan dibatalkan (sinyal pembatalan windup langsung dari server).
- `Combat/Parry.luau` (`baris 12-58`): Memutar sprite `parry_flash`, partikel bintang, kilatan cahaya, suara `Sounds.Combat.Parry`, serta efek `ScreenShake` bagi kedua pihak yang terlibat.

---

## 6. Kontrol Fisika Client, Pembatas Gerak & Sistem Moderasi

Lima `LocalScript` di `PlayerScripts` bekerja bersama atribut server untuk menjaga aturan fisika, gerak, dan zona pertarungan:

| Script (`PlayerScripts`) | Siklus / Trigger | Mekanisme yang Dijalankan |
| :--- | :--- | :--- |
| **`FloatFree.luau`** (`baris 5-138`) | Atribut `FloatFreeAt` atau `BlueLetAt` + `Heartbeat` | Menghancurkan seluruh body mover (`LinearVelocity`, `BodyVelocity`, `BodyPosition`, `AlignPosition`, `VectorForce`, `BodyForce`, `BodyThrust`) di dalam `Character` maupun `workspace.Terrain` yang terhubung ke karakter, melepas `HumanoidRootPart.Anchored` (bila `HeldAt == nil`), memaksa `AssemblyLinearVelocity = (0, -30, 0)`, dan mengubah state `Humanoid` ke `Freefall` bila karakter tertahan di udara `>= 0.4s` pasca `BlueLetAt`. |
| **`WallGuard.luau`** (`baris 23-97`) | `RunService.PostSimulation` | Menjalankan raycast sweep (`WallSweep.Step` dan `WallSweep.Put`) dari posisi frame sebelumnya ke posisi baru terhadap semua part `Anchored` yang collidable (kecuali `Seat`, atribut `WallGuardIgnore`, tag `VeilWall`, atau model `Humanoid`) untuk mengembalikan karakter yang menembus geometri solid. |
| **`SafeZoneBarrier.luau`** (`baris 64-120`) | `RunService.PreSimulation` | Memeriksa `SafeZone.At(Position)`. Jika pemain berstatus `InCombat` (dan tidak memiliki atribut `Sparring`) mencoba masuk ke safe zone dalam jarak perpindahan `<= 300` studs, posisi `HumanoidRootPart.CFrame` dikembalikan ke posisi terakhir di luar zona dan kecepatan menuju zona dipantulkan (`-1.4x`). |
| **`JumpCooldown.luau`** (`baris 6-52`) | `Humanoid.StateChanged` (`Jumping`) | Mematikan `Enum.HumanoidStateType.Jumping` selama `1.0s` di luar pertarungan (`Config.Survival.JumpCooldown`), atau **`2.5s`** saat memiliki behavior `InCombat` (`Config.InCombat.Jump = 2.5`). |
| **`MovementTell.luau`** (`baris 6-71`) | `GetAttributeChangedSignal` | Melaporkan perubahan 12 atribut status gerak (`dashing`, `boosting`, `leaping`, `sliding`, `vaulting`, `WallRunning`, `WallJumping`, `Climbing`, `ziplining`, `Swinging`, `SkyDiving`, `DoubleJumped`) ke server lewat `Titan.Remotes.MovementTell`. |

### Sistem Moderasi (`ReplicatedStorage/CmdrClient/Commands/ban.luau`)
Perintah moderasi admin (`Group = "DefaultAdmin"`) terintegrasi langsung dengan API `BanAsync` Roblox (maksimal 50 `playerIds` sekali eksekusi, durasi negatif untuk ban permanen) dengan konfigurasi bawaan:
- **`Apply to universe = true`**: Ban berlaku di seluruh Place dalam Universe `10771959469` (`CALAMITY`, `Game`, `Ranked`, dll.).
- **`Exclude alt accounts = false`**: Deteksi dan pemblokiran akun alternatif Roblox aktif secara default.
- **`Apply device block`** (opsional, default `false`): Memblokir perangkat pemain agar tidak dapat bergabung kembali selama 24 jam.
