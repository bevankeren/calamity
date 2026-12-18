# Bug Found During Live Auto-Farm & Grade Push Run (`v1.2`, `PlaceVersion 1308`)

Catatan seluruh bug dan celah otomasi yang ditemukan secara langsung saat menjalankan `Fluffy Calamity v1.2` di client live (`kaerinark @ Game`, `PlaceId = 92364864530407`, `PlaceVersion = 1308`). Belum di-patch ke `src/` selama run berjalan agar farm tidak terganggu; siap dieksekusi setelah run selesai.

---

## 1. `FarmAutoStats` Stuck Berlutut di Shrine (`InMenu = true` Deadlock)
- **Lokasi**: `src/09_automation_engine.lua` (`stepAutoStats` ~baris 1205–1245 & gate `InMenu` di `stepAutomation`).
- **Gejala Live**: Saat `FarmAutoStats = true` dengan `InvestmentPoints = 87`, karakter terbang ke Shrine `jujutsu_high`, berlutut (`LocalPlayer:GetAttribute("Kneeling") == "jujutsu_high"`), `Automation.status` macet di `"Kneeling at Shrine..."`, `queueNote` menjadi `"Auto Farm off"`, dan `InvestmentPoints` tetap `87` tanpa pernah memanggil `InvestStat` atau berdiri kembali.
- **Penyebab & Alasan**: Ketika karakter berlutut di Shrine, UI Shrine game otomatis menyetel `LocalPlayer:GetAttribute("InMenu") == true`. Di loop utama `stepAutomation`, pengecekan `InMenu == true` / `isMenuBlocked()` langsung keluar (`return`) **sebelum** memanggil `stepAutoStats`, sehingga cabang `Kneeling ~= nil` -> `InvestStat:InvokeServer(...)` -> `leaveShrineIfOwned()` tidak pernah dieksekusi.
- **Cara Penyelesaian**:
  1. Izinkan `stepAutoStats` tetap dipanggil saat `shrineKneelOwned == true` atau `LocalPlayer:GetAttribute("Kneeling") ~= nil` meskipun `LocalPlayer:GetAttribute("InMenu") == true`.
  2. Tambahkan watchdog timeout (mis. `> 8s` berlutut tanpa progres `InvestmentPoints` berkurang) yang otomatis memanggil `leaveShrineIfOwned()` (`Shrine:FireServer("leave")`) + `shrineBackoffTo = now + 15`.

---

## 2. Quest `"Kneel at a shrine"` Tidak Otomatis Keluar dari Shrine (`InMenu = true`)
- **Lokasi**: `src/09_automation_engine.lua` (`Clan & Quests` / handler interaksi Shrine quest).
- **Gejala Live**: Saat `Clan & Quests` menjalankan `"Quest: Kneel at a shrine"` di Shrine `kagenuma`, karakter berhasil memicu prompt Shrine (`Kneeling = "kagenuma"`, `InMenu = true`), tetapi tidak pernah mengirim `Shrine:FireServer("leave")` sehingga karakter tertahan di menu Shrine sampai di-`leave` manual.
- **Penyebab & Alasan**: Handler interaksi quest memicu `ProximityPrompt` Shrine tanpa menandai `shrineKneelOwned` atau menjadwalkan pelepasan `Shrine:FireServer("leave")` setelah jeda konfirmasi server (`~0.8s`), sehingga `InMenu = true` menghentikan loop farm.
- **Cara Penyelesaian**:
  1. Setiap kali handler quest memicu `ProximityPrompt` milik instance bertag `"Shrine"`, jadwalkan `task.delay(1.0, ...)` untuk mengirim `Titan.Remotes.Shrine:FireServer("leave")` jika `LocalPlayer:GetAttribute("Kneeling") ~= nil` (selama `FarmAutoStats` tidak sedang menginvestasikan stat).
  2. Di loop watchdog `stepAutomation`, jika `FarmEnabled == true` dan `LocalPlayer:GetAttribute("Kneeling") ~= nil` padahal `not shrineBusy`, otomatis kirim `Shrine:FireServer("leave")` setelah `1.5s`.

---

## 3. Belum Ada Auto-Vouch Promosi Grade saat `GradeExp` Penuh (`Route = "school"`)
- **Lokasi**: `src/09_automation_engine.lua` (ekstensi `Clan & Quests` / `Phone Jobs`).
- **Gejala Live**: `GradeExp` mentok di `4,830 / 4,830` (`Grade 2`, `Promo.Full = true`, `Promo.Have = 0 / 1`, `Promo.Ready = false`), tetapi bot terus mengulang quest/job biasa tanpa mencari NPC Kaisen `Semi-Grade 1+` untuk meminta vouch, sehingga Grade EXP baru tidak bertambah sampai vouch diambil manual via `KaisenTalk:InvokeServer("greet" / "option", id, "vouch")`.
- **Penyebab & Alasan**: `AutomationEngine` belum membaca status promosi dari `Titan.Remotes.Job:InvokeServer("Info")` (`r.Promo`), sehingga tidak tahu kapan `Promo.Full == true` dan `Promo.Have < Promo.Count` (`Promo.Min = "Semi-Grade 1"` / `"Grade 1"`).
- **Cara Penyelesaian**:
  1. Saat `GradeExp >= GradeExpNext` (dengan cooldown polling `~30s`), panggil `Titan.Remotes.Job:InvokeServer("Info")` dan cek `Promo.Route == "school" and Promo.Full and not Promo.Ready and (Promo.Have or 0) < (Promo.Count or 1)`.
  2. Scan `Workspace.World.Entities` untuk NPC dengan atribut `Kaisen ~= nil`, `KaisenState ~= "dead"`, dan `KaisenGrade >= minGradeNum` (peta grade: `Grade 4=1 .. Semi-Grade 1=4, Grade 1=5, Special Grade=6`), dekati bila perlu, lalu panggil `KaisenTalk:InvokeServer("greet", kaisenId)` diikuti `KaisenTalk:InvokeServer("option", kaisenId, "vouch")` bila pilihan `Option == "vouch"` tersedia (catat ID yang sudah dicoba agar tidak spam).

---

## 4. `ParryEngine` Tidak Memicu `DEF_BLK`/`DEF_DDG` Saat `AutoFarm` Aktif (Perlu Audit Lanjutan)
- **Lokasi**: `src/06_parry_engine.lua` & `src/09_automation_engine.lua`.
- **Gejala Live**: Selama farm berjalan dengan `ParryEnabled = true`, `ParryEngine.Telemetry.stats` mencatat `hit = 21` dengan `defBlk = 0, defDdg = 0, parry = 0` (`parryHud = "HIT vs <UUID> [UNHANDLED]"`).
- **Penyebab & Alasan (Hipotesis Awal, Perlu Verifikasi Audit)**: Kemungkinan posisi `Stay Below` / `Stay Behind` membuat `HitboxMath.evaluateMeleeOrBeam` menganggap karakter berada di luar kotak depan musuh (`facingDeg > 105°` atau `dy > maxDy`) padahal hitbox AoE/melee NPC di server tetap mengenai karakter, atau `defState` sedang terblokir oleh state aksi `AutoFarm`.
- **Cara Penyelesaian**:
  1. Ekspor `calamity_ap_telemetry.json` setelah beberapa hit saat farming untuk mengecek `forensic.nearbyAnims` & `skipReasons` (apakah `Outside predicted hitbox` atau `defState` gated).
  2. Sesuaikan jarak/offset `Stay Behind` / `Stay Below` atau `dy`/`facingDeg` tolerance khusus serangan AoE/NPC bila terbukti hitbox server tembus di belakang/bawah.

---

## 5. `ProximityPrompt` dengan `HoldDuration >= 1s` (`ItemPrompt: Take the tool`) Stuck Tidak Terambil
- **Lokasi**: `src/09_automation_engine.lua` (`triggerPromptSafe` / `releaseActivePromptHold` pada objektif misi `MissionItem_Tool.Handle.ItemPrompt`).
- **Gejala Live**: Di tengah Assessment `Semi-Grade 1`, karakter berdiri tepat `3.7` stud dari `ItemPrompt` (`ActionText = "Take the tool"`, `HoldDuration = 1.0`, `Enabled = true`) selama `> 60` detik dengan status `"Completing objective: Cursed tool"` tanpa berhasil mengambil item. Saat dipicu manual via `fireproximityprompt(pr)` (dengan fallback `InputHoldBegin()` -> `task.wait(HoldDuration + 0.25)` -> `InputHoldEnd()`), item langsung terambil dan misi lanjut ke `"Delivering to van/exit"`.
- **Penyebab & Alasan**: `triggerPromptSafe` kemungkinan melepas hold (`releaseActivePromptHold`) lebih cepat dari `HoldDuration` saat posisi karakter sedikit bergeser/tween per frame, atau tidak menjalankan `fireproximityprompt(pr)` / fallback hold penuh selama `HoldDuration + 0.2s` secara terkunci sampai prompt selesai.
- **Cara Penyelesaian**:
  1. Pada `triggerPromptSafe(pr, now)`, tahan posisi karakter diam di dalam `MaxActivationDistance - 1.5` stud saat `HoldDuration > 0`.
  2. Utamakan `fireproximityprompt(pr)` lalu verifikasi apakah `pr.Enabled` berubah `false` / `pr.Parent == nil`; jika belum, kunci `activePromptHold` selama `pr.HoldDuration + 0.25s` tanpa di-interrupt oleh micro-reposition sampai hold selesai.

---

## 6. Misi Rescue / Escort Lambat, Ping-Pong & Routing Salah — **FIXED di `v1.3`**
- **Lokasi**: `src/09_automation_engine.lua` (blok Escort `lines 2985–3065`).
- **Gejala Live**: Misi Escort (`Leading ally to exit (628m)`) menghabiskan hampir 5 menit, gerakannya patah-patah (stop-and-go), dan sering memutar/mundur.
- **Penyebab & Alasan**:
  1. Bot memakai `Movement.stepTowardPoint` (`28 st/s`, `Y + 2.0`) yang terbang noclip lurus menembus tembok/lantai menuju exit sementara NPC ally harus jalan kaki mengikuti koridor/tangga -> ally nyangkut di balik tembok -> `escortAlly.dist > 44` -> bot balik lagi -> ping-pong terus-menerus.
  2. Radius scan musuh selama Escort terlalu lebar (`75` stud sekitar ally / `55` stud sekitar player tanpa batas beda lantai `|dy|`) sehingga bot terus ketarik keluar rute untuk lawan mob di ruangan/lantai lain.
  3. Hard pause di `escortAlly.dist > 26` bikin gerakan patah-patah.
- **Cara Penyelesaian (Diterapkan di `v1.3`)**:
  1. Ganti navigasi Escort ke **`PathfindingService`** ground-level (`Humanoid:MoveTo` + lompat otomatis di waypoint `Jump`) mengikuti koridor & tangga asli agar ally bisa sprint mulus di belakang kita tanpa mentok tembok.
  2. Kecepatan adaptif halus (`38 st/s` saat ally `<= 26` stud, `26 st/s` saat `26..36` stud, `14 st/s` saat `36..46` stud; hanya regroup jika `> 46` stud atau `|dy| > 14`), dan cek `findForwardMissionDoor` jika jalur tertutup pintu misi.
  3. Perketat radius combat Escort jadi `32` stud sekitar ally / `24` stud sekitar player dengan filter lantai `|dy| <= 14`.

---

### Status Patch `v1.3`
- **#1 (Shrine AutoStats watchdog)**, **#2 (Quest Kneel auto-leave)**, **#3 (Auto-Vouch Promosi Grade)**, **#5 (`triggerPromptSafe` non-canceling hold + `fireproximityprompt` fast-path)**, dan **#6 (Rescue/Escort `PathfindingService` overhaul)**: **FIXED di `v1.3`**.
- **#4 (`ParryEngine` saat `AutoFarm` aktif)**: Masih terbuka untuk audit telemetry lanjutan.

---

## 7. Target Blacklist Deadlock pada Quest Boss Tunggal (`The Homeroom Teacher`) — **FIXED di `v1.4`**
- **Lokasi**: `src/09_automation_engine.lua` (`engageEnemy` ~baris 1711).
- **Gejala Live**: Saat melawan `The Homeroom Teacher` di `Class Dismissed`, jika HP boss tidak turun selama `12s`, boss langsung masuk `targetBlacklist` selama `20s`, sementara bot berdiri diam dengan status `"Waiting for quest enemies: Class Dismissed"` padahal boss berdiri 3 stud di depannya.
- **Penyebab & Alasan**: `stuckTimeoutSec = 12s` mem-blacklist satu-satunya target tanpa mencoba re-unsheathe weapon lebih dulu, dan durasi blacklist `20s` terlalu panjang untuk quest boss tunggal.
- **Cara Penyelesaian (Diterapkan di `v1.4`)**:
  1. Pada setengah timeout (`6s` tanpa HP turun), kirim `GameAdapter.tapAction("Weapon")` untuk memastikan stance/senjata tidak tersarung.
  2. Batasi blacklist target dekat menjadi maksimal `8s`.

---

## 8. `PhoneState == "off"` Ditutupi Label `"Clocked in, waiting for call"` & Auto-Vouch Gagal Saat NPC Streamed-Out — **FIXED di `v1.4`**
- **Lokasi**: `src/09_automation_engine.lua` (`stepPhoneJobs` & blok `3B` Auto-Vouch).
- **Gejala Live**: Bot terus menampilkan `jobSummary = "Clocked in, waiting for call"` selama >3 menit tanpa panggilan Ijichi padahal `LocalPlayer:GetAttribute("PhoneState") == "off"`. Probe `Phone.OnClientEvent` membuktikan server menolak `Phone:FireServer("In")` dengan pesan: `"Vouch first: 1 more vouch for Grade 1. Ask Kenji Ikeda - they're marked on your screen, top left. No jobs until then."` Sementara Auto-Vouch `v1.3` hanya men-scan `Workspace.World.Entities` yang kosong karena NPC Kaisen sedang streamed-out (`StreamingEnabled`).
- **Penyebab & Alasan**: `stepPhoneJobs` tidak mendengarkan `Phone.OnClientEvent("State")` atau mengecek atribut `PhoneState`, dan Auto-Vouch tidak membaca pin koordinat `LocalPlayer:GetAttribute("GuideNext")` (JSON) yang dikirim server untuk NPC vouch yang sedang jauh.
- **Cara Penyelesaian (Diterapkan di `v1.4`)**:
  1. Pasang listener `Phone.OnClientEvent("State")` untuk menyimpan `phoneState` dan `phoneNote`. Jika `phoneNote` berisi `"vouch"`, tandai `"Phone blocked: needs Grade vouch"` dan yield agar Auto-Vouch langsung mengambil alih (bahkan saat `InCombat`).
  2. Upgrade Auto-Vouch agar membaca `LocalPlayer:GetAttribute("GuideNext")` JSON terlebih dahulu (`Pin = {x, y, z}` + `PinModel = "kaisen:<id>"`) sehingga bot bisa langsung terbang ke NPC Grade 1+/Special Grade yang ditandai server walau sedang streamed-out.

---

## 9. Low-HP Safe Retreat Terbang ke Langit (`Y = 320`) Mereset HP Boss ke 100% & Mengangkat Karakter Mati — **FIXED di `v1.4`**
- **Lokasi**: `src/09_automation_engine.lua` (blok `lowHpRetreating` ~baris 3719–3750).
- **Gejala Live**: Setiap kali HP turun `< 25%`, karakter melayang lurus ke langit (`Y = 86` -> `189` -> `320`), membuat `The Homeroom Teacher` kehilangan aggro dan **mereset HP kembali ke 100%**. Bahkan saat `hp = 0` (mati), karakter masih ikut terangkat ke `Y = 189`.
- **Penyebab & Alasan**: Logika lama menaikkan `Y` terus-menerus hingga `maxSafeY = 320` (jauh di luar radius leash/aggro boss) dan tidak mengecek `myHum.Health > 0`.
- **Cara Penyelesaian (Diterapkan di `v1.4`)**:
  1. Ganti arah retreat menjadi **underground pocket** di `Y = anchorY - 20` (dijaga di atas `voidFloorY + 14` dan di dalam `RaidArena` bila di raid) dengan offset horizontal `14` stud menjauh dari musuh (~`24` stud total: aman dari hitbox melee/AoE tetapi tetap di dalam radius aggro/leash agar **HP boss tidak pernah reset**).
  2. Wajibkan `myHum.Health > 0` agar karakter yang mati tidak pernah ikut terangkat, dan pulihkan hingga `>= 60%` HP sambil auto-bandage.

### Status Patch `v1.4`
- **#7 (Blacklist deadlock)**, **#8 (`PhoneState`/Vouch gate + `GuideNext` JSON Auto-Vouch)**, dan **#9 (Underground Low-HP Retreat anti-boss-reset)**: **FIXED di `v1.4`**.

---

## 10. `Charging Cursed Energy` Macet Tanpa Batas Waktu Saat `CursedCharging == false`
- **Lokasi**: `src/09_automation_engine.lua` (blok `4. Out-of-combat Sustain` ~baris 3973–3990).
- **Gejala Live**: Karakter berhenti total selama `> 60` detik dengan status `"Charging Cursed Energy (21%)..."` pada `CursedEnergy = 47.6 / 207`, sementara atribut server `LocalPlayer:GetAttribute("CursedCharging")` tetap `false` (tidak benar-benar nge-charge), sehingga EXP/menit jatuh ke `0`.
- **Penyebab & Alasan**: Ketika `ceRatio < 0.22` dan `not InCombat`, loop langsung `GameAdapter.setHoldAction("Charge", true)` lalu `return` setiap frame tanpa batas waktu (timeout) dan tanpa memeriksa apakah `CursedEnergy` benar-benar naik atau `CursedCharging == true`.
- **Cara Penyelesaian**:
  1. Catat `chargeStartedAt` dan `chargeStartCe`; jika dalam `3.5s` `CursedEnergy` tidak naik (atau `CursedCharging == false`) atau total durasi charge melewati `7.0s`, panggil `stopChargingCe()` dan pasang backoff `chargeBackoffUntil = now + 20.0` agar farm langsung lanjut bertarung/misi.

---

## 11. `stepBossFarm` Terbang ke Koordinat Kosong `{0, 8, -1}` (`Vector3.zero` Fallback) Saat Gate Boss Streamed-Out
- **Lokasi**: `src/09_automation_engine.lua` (`stepBossFarm` ~baris 2178–2206) & `Movement.getBossStatuses`.
- **Gejala Live**: `activeTask = "Boss Farm"` menampilkan `"Heading to Choso (10m)"` pada posisi `{0, 8, -1}` di tengah kosong tanpa ada musuh/gate di sekitarnya, lalu jatuh ke `Raids` / idle di `{0, 7, -1}`.
- **Penyebab & Alasan**: `b.pos` yang berasal dari `BossStatuses` / gate yang belum ter-stream menghasilkan vektor dekat origin (`(0, 0, 0)`), dan `stepBossFarm` tidak memvalidasi bahwa koordinat boss bukan titik kosong dekat origin (`Vector3.zero`) atau mem-verifikasi keberadaan prompt gate setelah tiba.
- **Cara Penyelesaian**:
  1. Filter entry boss dengan `b.pos.Magnitude < 25` (koordinat fallback dekat origin `0,0,0`) di `stepBossFarm`.
  2. Jika sudah tiba di `bestEntry.pos` (`bestDist <= 9.5`) selama `> 4.0s` tanpa menemukan boss hidup maupun prompt gate aktif, tandai boss tersebut cooldown sementara (`60s`) lalu yield `false` ke task prioritas berikutnya.

---

## 12. `stepCursedGrounds` Terjebak Mengulang Hotspot Kosong #1 Tanpa Blacklist & `Clan & Quests` Stuck `"Going to raise Veil (19m)"`
- **Lokasi**: `src/09_automation_engine.lua` (`stepCursedGrounds` ~baris 3315–3350 & `stepClanAndQuests` Veil handler).
- **Gejala Live**: `The Abandoned High School` memiliki `Negativity = 0.921` tertinggi tetapi `0` musuh hidup di radius `130` stud. `stepCursedGrounds` terbang ke sana, mengembalikan `"Cursed ground cleared"`, lalu di frame berikutnya kembali memilih `The Abandoned High School` lagi tanpa berpindah ke hotspot #2/#3 yang punya curse hidup — sementara `Clan & Quests` macet di `"Going to raise Veil (19m)"` di `{1014, 15, -62}` tanpa prompt Veil di sekitarnya.
- **Penyebab & Alasan**: `stepCursedGrounds` tidak menyimpan cooldown/blacklist untuk anchor Cursed Ground yang sudah dicek kosong (`emptyGroundCooldown[placeName] = now + 90`), sehingga selalu menempel pada hotspot tertinggi walau kosong.
- **Cara Penyelesaian**:
  1. Tambahkan `emptyGroundCooldown[place.Name] = now + 90` ketika tiba di `bestAnchor` (`d <= 14`) dan `scanNearestEnemy(..., 130)` kosong, agar `stepCursedGrounds` langsung rotasi ke hotspot #2, #3, dst. yang benar-benar ada curse hidup.
  2. Sebelum terbang jauh ke anchor `NegativityState`, cek apakah sudah ada curse hidup di `Workspace.World.Entities` dalam radius lebih luas agar tidak melewatkan curse yang sudah spawn di depan mata.

### Status Patch `v1.5`
- **#10 (`Charging Cursed Energy` anti-stall timeout + 22s backoff)**, **#11 (`stepBossFarm` filter koordinat origin `Magnitude < 25`)**, dan **#12 (`stepCursedGrounds` rotasi hotspot kosong 90s + scan curse terdekat 220 stud)**: **FIXED di `v1.5`**.

---

## 13. Underground Low-HP Retreat (`< 25%`, offset `14` stud) Terlalu Telat Saat Kena Poison/Burst & Terkena `Unstuck` ke Permukaan
- **Lokasi**: `src/09_automation_engine.lua` (blok `lowHpRetreating` ~baris 3720–3765).
- **Gejala Live**: Di misi Phone Job, `kaerinark` sempat masuk `Low HP (0%), healing underground` di `Y = -15`, lalu `Unstuck` mendorong karakter naik ke `Y = -5` (`d = 14` stud dari musuh `Y = 6`), dan karena threshold `< 25%` terlalu tipis terhadap `St_Poisoned` + burst, karakter keburu `KnockedDown = true` (`hp = 0.19`) sehingga tidak bisa bandage.
- **Penyebab & Alasan**:
  1. Threshold retreat `< 25%` HP terlalu mepet untuk serangan DoT (`St_Poisoned`) atau burst NPC misi.
  2. Offset horizontal `14` stud terlalu dekat (`d = 14` saat `Unstuck` naik ke `Y = -5`), sehingga musuh masih bisa mengenai AoE/poison.
- **Cara Penyelesaian**:
  1. Naikkan threshold retreat menjadi `< 35%` HP (pulih ke `>= 70%`) agar tidak keburu `KnockedDown` oleh poison/burst.
  2. Perlebar offset horizontal underground menjadi `24` stud dengan kedalaman `anchorY - 14` (~`28` stud total: masih di dalam leash boss agar HP boss tidak reset, tetapi jauh di luar jarak pukulan/poison meskipun `Unstuck` mendorong sedikit ke atas).
  3. Tahan posisi diam (zero jitter) begitu tiba di pocket (`<= 2.5` stud) dan hanya geser anchor jika musuh berpindah `> 14` stud agar Bandaging & regen HP tidak terinterupsi, serta jangan spam Bandaging saat `KnockedDown == true`.

### Status Patch `v1.6`
- **#13 (Underground Low-HP Retreat `< 35% -> 70%`, offset `24` stud, `anchorY - 14`, anti-jitter hold & `KnockedDown` guard)**: **FIXED di `v1.6`**.

---

## 14. `"Triggering final boss"` Berdiri Diam di `bossRoomPos` Lama & Mengabaikan `MissionMarkers.Extra.invasion`
- **Lokasi**: `src/09_automation_engine.lua` (`stepActiveMission` ~baris 2800–2824 & pembacaan target misi).
- **Gejala Live**: Di misi Phone Job, bot berdiri diam (`movedIn1_5s = 0`) selama `> 60` detik di `{6300, 399, 152}` dengan status `"Triggering final boss"`, sementara boss asli misi (`Natsu Ogura`, `102/328 HP`) berada `326` stud jauhnya di `MissionMarkers.Extra.invasion.anchor = {6113, 401, -116}`. Begitu karakter dipindahkan ke `invasion.anchor`, bot langsung bertarung melawan `Natsu Ogura (31% HP)`.
- **Penyebab & Alasan**: Ketika daftar target misi kosong, cabang fallback `bossRoomPos` langsung berdiri diam di ruang boss statis tanpa pernah memeriksa `MissionMarkers.Extra` (seperti key `invasion` dengan `kind == "boss"` / `"curse"`).
- **Cara Penyelesaian**:
  1. Masukkan entri `MissionMarkers.Extra` yang berjenis `"boss"` / `"curse"` (khususnya `invasion`) ke dalam kandidat target `stepActiveMission` sebelum jatuh ke fallback statis `bossRoomPos`.
  2. Tambahkan timeout pada `"Triggering final boss"` (`> 8s` tanpa musuh spawn di `bossRoomPos`) untuk langsung meng-scan ulang `MissionMarkers.Extra` dan `Workspace.World.Entities` radius luas.

### Status Patch `v1.7`
- **#14 (`MissionMarkers.Extra.invasion` roaming Curse User boss tracker di `stepActiveMission` sebelum fallback `bossRoomPos`)**: **FIXED di `v1.7`**.

---

## 15. `leaveShrineIfOwned()` Tidak Menutup Bindable `CursedMenu.Shrine:Fire("close")` Saat `ShrineOpen == true`
- **Lokasi**: `src/09_automation_engine.lua` (`leaveShrineIfOwned` & `runShrineStatSession`).
- **Gejala Live**: Setelah Auto-Stats menghabiskan sebagian poin di Shrine `shimonuma`, `Kneeling = "shimonuma"` dan `InMenu = true` bertahan hingga `PlayerScripts.CursedMenu.Shrine:Fire("close")` ikut ditembakkan bersama `Shrine:FireServer("leave")`. Begitu `Shrine:Fire("close")` dikirim, `InMenu` langsung `false` dan `kaerinark` langsung melesat ke `Mission: Main City (60m)`.
- **Penyebab & Alasan**: Klien `Shrine/init.luau` membuka UI lewat `CursedMenu.Shrine:Fire("open")` yang menjaga `InMenu = true` & `ShrineOpen = true`; hanya mengirim `Shrine:FireServer("leave")` tanpa `CursedMenu.Shrine:Fire("close")` membuat UI Shrine tetap terbuka.
- **Cara Penyelesaian**:
  1. Di `leaveShrineIfOwned()`, tembakkan `LocalPlayer.PlayerScripts.CursedMenu.Shrine:Fire("close")` terlebih dahulu sebelum `Shrine:FireServer("leave")`.

---

## 16. Ping-Pong Lift / Pintu Multi-Lantai (`Main City` / `Undercity`) Karena Radius Scan Misi Terlalu Sempit (`190` Stud)
- **Lokasi**: `src/09_automation_engine.lua` (`stepActiveMission` ~baris 2771 & `doorUseCooldown`).
- **Gejala Live**: Di misi `Main City` (`Exorcise the strongest curse` + `Exorcise the curse in the guild room`), bot bolak-balik naik-turun lift (`Y = 63 -> 19 -> -54 -> 63`) selama `2` menit penuh (`0 EXP`) dengan status `"Heading to lift / door"`, padahal ada 5 curse misi hidup (`444 HP`, `240 HP`, `126 HP`, `92 HP`, `70 HP`) di lantai tersebut pada jarak `202..281` stud.
- **Penyebab & Alasan**:
  1. `scanNearestEnemy(..., 190)` di cabang `stepActiveMission` terlalu sempit untuk dungeon multi-lantai luas seperti `Main City`/`Undercity`, sehingga musuh `202..281` stud terlewat dan bot langsung jatuh ke cabang `findForwardMissionDoor` (lift).
  2. `doorUseCooldown` hanya `6.0s`, sehingga begitu tiba di lantai lain dan musuh di lantai itu berada `> 190` stud, bot langsung naik lift balik ke lantai awal (ping-pong terus-menerus).
- **Cara Penyelesaian**:
  1. Perlebar radius `scanNearestEnemy` di `stepActiveMission` dari `190` menjadi `420` stud (prioritaskan musuh di lantai yang sama `|dy| <= 24` terlebih dahulu sebelum lintas lantai).
  2. Naikkan `doorUseCooldown` untuk lift/pintu misi dari `6.0s` menjadi `20.0s` agar tidak bisa ping-pong bolak-balik naik-turun lift yang sama.

### Status Patch `v1.8`
- **#15 (`leaveShrineIfOwned` menutup `CursedMenu.Shrine:Fire("close")` sebelum `Shrine:FireServer("leave")`)** dan **#16 (cegah ping-pong lift/pintu `Main City`/`Undercity`: bunuh curse satu lantai `180st/|dy|<=22` dulu, `doorUseCooldown 18s`, scan misi `420st`)**: **FIXED di `v1.8`**.

---

## 17. `findMissionPromptNear` Radius `24` Stud Melewatkan Prompt `BodyLift` (`32` Stud dari Marker Zona)
- **Lokasi**: `src/09_automation_engine.lua` (`stepActiveMission` ~baris 3043 & `3203`).
- **Gejala Live**: Di misi `The south bank`, bot berhenti diam (`movedIn1_5s = 0`) di `5m` dari marker zona dengan status `"Completing objective: The south bank"`, padahal prompt misi aktif (`BodyLift`, `ActionText = "Lift"`, `HoldDuration = 1.2`) berada `32` stud jauhnya (`> 24` stud).
- **Penyebab & Alasan**: `findMissionPromptNear(target.model, tPos, 24)` terlalu sempit untuk objektif zona luas (seperti `The south bank`) ketika posisi prompt `BodyLift` / `ItemPrompt` bergeser `25–50` stud dari titik tengah marker.
- **Cara Penyelesaian**:
  1. Perlebar radius `findMissionPromptNear` dari `24` menjadi `55` stud untuk objektif `search` / `body` / `item` / `help` ketika prompt tidak ditemukan di radius `24` stud.

---

## 18. Antar Body/Item ke Van (`carrying == true`, `kind == "exit"`) Merayap `8 st/s` Karena `lift = 0` Mentok Pohon & Tembok
- **Lokasi**: `src/09_automation_engine.lua` (`stepActiveMission` ~baris 3190–3194).
- **Gejala Live**: Saat membawa `Goda` menuju `The van (429m)`, kecepatan efektif jatuh ke `12` stud / `1.5s` (`~8 st/s`), memakan hampir 1 menit penuh hanya untuk perjalanan 429m.
- **Penyebab & Alasan**: `Movement.stepTowardPoint(..., travelSpd, dt, 0)` memakai `lift = 0` di ketinggian permukaan (`Y + 2.0`), sehingga sepanjang perjalanan jarak jauh tubuh karakter terus membentur pohon, bukit, dan bangunan (`WallGuard` menarik balik tiap frame).
- **Cara Penyelesaian**:
  1. Ketika `carrying == true` dan `goalDist > 40`, pakai `lift = 18` (terbang mulus di atas pohon/bukit lalu turun halus mendekati van), bukan `lift = 0`.

### Status Patch `v1.9`
- **#17 (`findMissionPromptNear` fallback radius `55` stud untuk `BodyLift`/item jauh)** dan **#18 (`carrying` ke van memakai `lift = 24` saat `goalDist > 36` supaya tidak mentok tebing/pohon)**: **FIXED di `v1.9`**.

---

## 19. `feintOwnSwing` Race Condition `0ms` Membuat Server Diam-Diam Menjatuhkan `Block` & `Dash` Saat Player Sedang M1 — **FIXED di `v2.0`**
- **Lokasi**: `src/02_game_adapters.lua` (`pressBlock`, `fireDodge`) & `src/06_parry_engine.lua` (`stepEngine`, `executeDefense`).
- **Gejala Live (`PlaceVersion 1308`)**: Pengukuran langsung `beh:GetBehavior("Parry"/"Blocking"/"Dashing")` pada server asli saat `kaerinark` sedang M1 (`Swing ~= nil`): `tapFeint()` -> `Block`/`Dash` dengan jeda `0ms`, `30ms`, `60ms` menghasilkan `postParry = false, postBlocking = false, postDash = false` (dibuang diam-diam oleh server!); baru diterima server di jeda `>= 100ms` (`postParry = true, postBlocking = true, postDash = true`). Sementara klien tetap menandai `ourBlockHeld = true` & mencatat `DEF_BLK` palsu!
- **Penyebab & Alasan**: `v1.9` menunggu hingga `eta <= winSec` baru mengirim `tapFeint()` dan `Block(true)`/`Dash(true)` di frame yang sama (`0ms`). Server membatalkan `Swing` tetapi mengabaikan input defensif yang tiba sebelum `Swing` selesai dibatalkan (`~100ms` / 1 RTT).
- **Cara Penyelesaian (Diterapkan di `v2.0`)**:
  1. **Layer A — Proactive Pre-Feint**: Di `stepEngine()`, saat `defState.swinging == true`, panggil `GameAdapter.tapFeint()` lebih awal pada `eta <= winSec + clamp(ping + 55ms, 115ms, 210ms)` sehingga saat `eta` menyentuh `winSec`, `Swing` di server sudah `nil`. Jika ancaman tiba mendadak saat feint masih in-flight (`< 112ms`) dan masih ada margin di atas `feintWaitFloor`, tahan sesaat (`feint_wait`) alih-alih membuang `Block`/`Dash` ke kehampaan.
  2. **Layer B — Emergency Server-Confirm Re-Pulse (`105ms`)**: Di `pressBlock` & `fireDodge`, jika terpaksa menembak saat `swinging == true`, cek `beh` setelah `105ms` — bila server ternyata menjatuhkan pulse `0ms`, re-pulse `Block`/`Dash` sekali lagi secara bersih.
  3. Perlebar `Automation.shouldYieldToDefense` (`pingExtra = pingSec + 0.12s`) agar AutoFarm berhenti memulai M1 baru sebelum jendela pre-feint + parry.

## 20. Tidak Ada Fallback `canBlock` (Static Guard) Saat `Parry` & `Dodge` Keduanya Cooldown — **FIXED di `v2.0`**
- **Lokasi**: `src/02_game_adapters.lua` (`getDefenseState`) & `src/06_parry_engine.lua` (`chooseAction`, `executeDefense`).
- **Gejala Live**: Di kombo 4-hit M1 (`M1_1..M1_4`) dan log live `seq 25`/`seq 36`, setelah `Parry` masuk cooldown ~2s (`beh:HasCooldown("Parry") == true`) dan `Dash` dipakai di Hit #2, Hit #3 dan Hit #4 di-`SKIP` (`All defenses on cooldown`) padahal `beh:HasCooldown("Block") == false` dan server masih mengizinkan `Blocking = true`!
- **Penyebab & Alasan**: `getDefenseState()` menggabungkan `not blockCd and not parryCd` menjadi satu flag `canParry` tanpa memisahkan `canBlock`.
- **Cara Penyelesaian (Diterapkan di `v2.0`)**: Pisahkan `canBlock` di `getDefenseState()`; tambahkan fallback `action = "Block"` (`guardOnly = true`, +45ms lead, `guard_extended` hold) untuk serangan parryable non-guardbreak/non-grab/non-blockBypass saat `posture < 82`.

## 21. `HitboxMath.evaluateMeleeOrBeam` Pakai Jarak 3D untuk Point-Blank Overlap (`Stay Below` / `Hover Above` / Bug #4) — **FIXED di `v2.0`**
- **Lokasi**: `src/05_hitbox_trajectory.lua` (`evaluateMeleeOrBeam` baris 198).
- **Gejala Live**: Pada posisi eksak `Stay Below` (`dy = 4.5` stud, `0.45` stud di belakang musuh, `facingDeg = 180°`), jarak Euclidean 3D `curDist = 4.52 > 3.15` sehingga gagal lolos point-blank check, jatuh ke `facingDeg > 105` -> di-`SKIP` (`Outside predicted hitbox`) padahal hitbox melee musuh tetap tembus ke bawah! (Ini akar penyebab langsung **Bug #4**!)
- **Penyebab & Alasan**: Pengecekan point-blank memakai 3D `math.min(curDist, predDist)` padahal `dy <= 7.5` sudah membatasi tinggi vertikal secara terpisah.
- **Cara Penyelesaian (Diterapkan di `v2.0`)**: Ganti ke jarak horizontal `math.min(curDistXZ, distXZ) <= 2.6 + pad * 0.25 and dy <= 7.5` (menangkap `Stay Below`, `Hover Above`, dan aerial PvP cross-up 100%, sambil tetap menolak back-stab jarak jauh `distXZ > 3.15`).

## 22. `World/Trees` (`Throw` & `Fling`) Hilang `isLaunch = true` — **FIXED di `v2.0`**
- **Lokasi**: `src/04_replicator_catalog.lua` baris 385–386.
- **Gejala Live**: Paket `World/Trees` dengan `Index = "Throw"` dan `Index = "Fling"` masuk `handleVisualPacket` tapi `isLaunch = false` -> 100% lemparan pohon terbuang diam-diam.
- **Penyebab & Alasan**: Cabang `Throw` & `Fling` bertipe `kind = "projectile"` tetapi tidak menandai `isLaunch = true` dan parent tidak memiliki `launchIdx`.
- **Cara Penyelesaian (Diterapkan di `v2.0`)**: Tambahkan `isLaunch = true` pada kedua cabang `Throw` dan `Fling`.

### Status Patch `v2.0`
- **#4 & #21 (`Stay Below`/`Hover Above` horizontal XZ overlap)**, **#19 (`feintOwnSwing` proactive pre-feint + 105ms server-confirm re-pulse)**, **#20 (`canBlock` static guard fallback)**, dan **#22 (`World/Trees` `isLaunch = true`)**: **FIXED di `v2.0`** (terverifikasi live di `Behavior` server asli `PlaceVersion 1308`, plus kalibrasi `baseParryWindowSec = 0.25s` sesuai `Parry.LifeTime` server!).

---

## 23. `ParryEngine` Buta 100% Terhadap Channel A Semua Beast Curse Karena Hanya Mengikat Root `Humanoid.Animator` yang Kosong — **FIXED di `v2.1`**
- **Lokasi**: `src/06_parry_engine.lua` (`findAnimatorInModel`, `attachEntity`, `captureForensicSnapshot`, periodic track sweep).
- **Gejala Live (`PlaceVersion 1308`)**: Saat 4 FlyHead Curse asli menyerang `kaerinark` di `3..12` stud, `forensic.nearbyAnims` kosong (`{}`), `Curse_FlyHead:Bite` (`hitAt = 0.44s`) tidak pernah terdeteksi, dan bot terpaksa bereaksi telat hanya dari `Curses/Beasts:Dive` (`169ms` sebelum hit). Inspeksi DataModel live membuktikan setiap Beast Curse (`852c15dd-...`) punya **2 Animator**: `Humanoid.Animator` (`tracks = {}` kosong!) dan **`Beast.AnimationController.Animator`** (tempat semua animasi serangan asli diputar!).
- **Penyebab & Alasan**: `findAnimatorInModel` menemukan `Humanoid.Animator` lebih dulu lalu langsung `return`, dan `attachEntity` hanya memanggil `watchNestedBeast(beastChild)` di cabang `else` (tidak pernah tereksekusi) serta hanya menyimpan satu `rec.animator`.
- **Cara Penyelesaian (Diterapkan di `v2.1`)**: Ganti menjadi **`rec.animators = {}`** (multi-animator per entity) via `findAnimatorsInModel(model)` yang memprioritaskan & mengikat **seluruh** `Animator` (root `Humanoid`, root `AnimationController`, `Beast.AnimationController`, dan child `Model` rig lain), selalu memantau `ChildAdded` untuk `Beast` tanpa syarat, serta menyapu semua `rec.animators` di loop `30ms` dan `captureForensicSnapshot`.

## 24. Low-FPS VFX Spike (`10–25 FPS`) Menggeser Real Server Parry Lead Dari `+104ms` ke `+9ms` — **FIXED di `v2.1`**
- **Lokasi**: `src/06_parry_engine.lua` (`stepEngine`, `computeTriggerWindows`).
- **Gejala Live (`137`-skill VFX audit)**: Di `30–60 FPS` (`n = 71`), `avgTrigMs = 95ms`, `avgLeadMs = +104ms` (`1/71` late). Saat VFX berat menjatuhkan FPS ke `10–25 FPS` (`n = 52`), `avgTrigMs` melonjak `+70ms` ke `165ms` dan `avgLeadMs` anjlok ke `+9ms` (`8/52` late).
- **Penyebab & Alasan**: Kompensasi `dtPad` lama hanya membaca 1 frame terakhir dan dibatasi `45ms`.
- **Cara Penyelesaian (Diterapkan di `v2.1`)**: Tambahkan estimator rolling `engineState.lagDt = math.max(lagDt * 0.90, min(rawDt, 0.14))` dengan `dtPad = clamp(max(0, lagDt - 0.020) * 1.15, 0, 0.115)` (0ms perubahan di 60 FPS, menyerap penuh lag spike hingga `+115ms` di 10–25 FPS).

## 25. `Abilities/Strength/Repress` Top-Level `kind = "melee_tele"` Padahal Semua Branch `cancel`/`ignore` — **FIXED di `v2.1`**
- **Lokasi**: `src/04_replicator_catalog.lua` baris 1243.
- **Penyebab & Cara Penyelesaian**: Ubah top-level `kind` ke `"ignore"` karena windup `Strength:Repress` ditangani via Channel A `AnimCatalog` dan Replicator-nya hanya mengirim `cancel`/`ignore`.

### Status Patch `v2.1`
- **#23 (Multi-Animator Beast Curse `Beast.AnimationController.Animator` binding)**, **#24 (Rolling `lagDt` Low-FPS compensation)**, dan **#25 (`Strength/Repress` `kind = "ignore"`)**: **FIXED di `v2.1`**.

---

## 26. Peak-Hold `lagDt` (`+115ms`) Melebarkan `winMs` ke `296ms` Saat GC Stutter & Memicu Feint Bait — **FIXED di `v2.2`**
- **Lokasi**: `src/06_parry_engine.lua` (`stepEngine`, `computeTriggerWindows`, `executeDefense`).
- **Gejala Live (`PlaceVersion 1310` duel vs `f64ebd15`)**: Saat duel nyata menghasilkan 11 PARRY asli server, beberapa single-frame GC stutter memicu `lagDt` naik mendadak ke `winMs = 289..296ms` pada M1 `350ms`, sehingga terkena 2x feint bait (`seq 20, 28`) dan 1x blok terlalu cepat (`seq 34`). Semua 11 PARRY sukses terjadi pada `winMs = 175..236ms`.
- **Cara Penyelesaian (Diterapkan di `v2.2`)**: Ganti peak-hold `lagDt` menjadi EMA halus (`0.78 / 0.22`) dengan `dtPad` cap `45ms` (nol perubahan di 45–60 FPS, tanpa lonjakan GC stutter) + naikkan `dynHold` (`+0.160s` parry / `+0.185s` static guard) agar block tidak terlepas `6ms` sebelum impact.

## 27. Blind Spot `0..90ms` In-Flight M1 Sebelum Server Mereplikasi `Behavior("Swing")` — **FIXED di `v2.2`**
- **Lokasi**: `src/02_game_adapters.lua` (`getDefenseState`, `tapAction`, `InputBegan`).
- **Gejala Live (`phase2_midSwingFeint` `seq 1 & 3`)**: Ketika `M1` ditekan `50ms` sebelum ancaman masuk `winSec`, server sudah memproses `Swing` tapi `beh:GetBehavior("Swing")` belum ter-replikasi balik ke klien (`swing = false`), sehingga `Block(true)` dikirim tanpa `feintOwnSwing` dan dibuang server.
- **Cara Penyelesaian (Diterapkan di `v2.2`)**: Catat `GameAdapter.lastM1FireAt` dari klik `MouseButton1` & `tapAction("M1")`, lalu prediksi `swinging = true` selama `< 0.24s` setelah M1 dikirim.

## 28. Static Guard (`canBlock`) Tidak Dilepas Saat Serangan `guardbreak` Datang Ketika `canParry == false` — **FIXED di `v2.2`**
- **Lokasi**: `src/06_parry_engine.lua` (`stepEngine`).
- **Gejala Live (`phase1` `seq 11`)**: `Fist:Critical` (`guardbreak = true`) mendarat saat static block masih ditahan (`Parry` & `Dodge` CD) sehingga memicu `Guardbroken` + 2 hit stun gratis.
- **Cara Penyelesaian (Diterapkan di `v2.2`)**: Jika `ourBlockHeld == true`, `not defState.canParry`, `heldAge >= effParryWin - 0.045`, dan ancaman `guardbreak`/`unparryable`/`isGrab` sudah masuk `parryTrigSec + 0.04`, otomatis lepas block (`avoid_guardbreak`).

### Status Patch `v2.2`
- **#26 (EMA `lagDt` cap `45ms` + `dynHold` margin)**, **#27 (`lastM1FireAt` in-flight M1 swing prediction)**, dan **#28 (`avoid_guardbreak` static guard drop)**: **FIXED di `v2.2`**.

---

## 29. BUG RAKSASA: `tostring(track)` di Roblox Mengembalikan `"Animation"` untuk SEMUA `AnimationTrack` -> Tabrakan Key Global `"Animation#1"`! — **FIXED di `v2.3`**
- **Lokasi**: `src/06_parry_engine.lua` baris 806 (`local key = tostring(track) .. "#" .. tostring(hitIdx)`) dan baris 1484, 2116, 2121, 2160, 2214, 2275, 2325 (`tostring(attacker)`).
- **Gejala Live (`PlaceVersion 1310` 205-anim audit & log combat awal `seq 1..7`)**: `8` animasi dasar (`Katana:M1_1`, `Fist:M1_4`, `Feral:M1_2`, `Feral:M1_4`, `DualPistols:M1_3`, `Glock:M1_4`, `Tanto:Aerial`, `TenShadows_Mahoraga:Combo`) gagal total (`FAIL_NO_TRIGGER`, tanpa log `SKIP`) secara acak, persis seperti `seq 1..7 UNHANDLED_HIT` pada log combat asli. Verifikasi langsung di live client membuktikan `tostring(t1) == "Animation"` dan `tostring(t2) == "Animation"` (`COLLISION = true`).
- **Penyebab & Alasan**: Berbeda dengan tabel Lua, `tostring(Instance)` di Roblox Luau mengembalikan `.Name` (yaitu `"Animation"` untuk setiap `AnimationTrack`, dan nama yang sama untuk 2 mob/shikigami bernama identik). Akibatnya, saat 2 musuh menyerang bersamaan (2v1), saat combo M1 cepat (`M1_1` masih fade-out ketika `M1_2` mulai), atau saat ada player lain M1 di dekat kita, `ParryEngine.activeThreats["Animation#1"]` sudah terisi -> `not ParryEngine.activeThreats[key]` bernilai `false` -> serangan masuk langsung terbuang diam-diam!
- **Cara Penyelesaian (Diterapkan di `v2.3`)**: Tambahkan helper `instUid(obj)` berbasis weak-key table (`engineState.instanceIds`, `__mode = "k"`) untuk menghasilkan UID unik per `Instance` (`I1, I2, ...`) tanpa memory leak, dan ganti semua key `ANIM:`, `REPL:`, `LOCK:`, `PWIND:`, dan `IND:` menggunakan `instUid(...)`.

### Status Patch `v2.3`
- **#29 (`instUid()` weak-key unique identity menghilangkan 100% tabrakan key `tostring(track)` / `tostring(attacker)` di 2v1, combo M1 cepat, dan server ramai)**: **FIXED di `v2.3`**.

---

## 30. Glock / DualPistols `Weapons/Glock/Target` Membeku di `skipPaused = true` Sampai `etaMs = -14ms` — **FIXED di `v2.4`**
- **Lokasi**: `src/06_parry_engine.lua` (`spec.kind == "lockon"` & `stepEngine` `rawSpd < 0.05`).
- **Gejala Live (`PlaceVersion 1310` Boss Fight Toji `seq 376–383`)**: Setiap kali Toji menembak `Glock:M1_2/3`, animasi pistol pause (`spd = 0`, `tPos = 0.30`) selama `~290–305ms` sambil mengirim `Weapons/Glock/Target`. Karena `lockon` menggabungkan threat ke `th.track` yang sedang pause, `if rawSpd < 0.05 then skipPaused = true` membekukan threat sampai peluru sudah ditembak (`etaMs = -11ms..-24ms`), membuat semua tembakan pistol tembus.
- **Cara Penyelesaian (Diterapkan di `v2.4`)**: `Weapons/Glock/Target` & `Bow/Target` tidak lagi merge ke `th.track` yang pause—melainkan membatalkan/menekan `weapon_ranged` ANIM kompetitor dan membuat threat `LOCKON` mandiri (`lockedOnMe = true`, `defaultTime = 0.29`), plus `skipPaused` dilarang membekukan threat yang sudah `hitTimeLockedByRepl` / `lockedOnMe`.

## 31. Animasi Server-Only Ganti Senjata Toji (`90971471295897`) Membuang Cooldown Parry & Dodge 7x — **FIXED di `v2.4`**
- **Lokasi**: `src/03_anim_catalog.lua` (`NON_THREATS`), `src/04_replicator_catalog.lua` (`Bosses/Toji:Swap`), `src/06_parry_engine.lua` (`Dynamic Action Fallback`).
- **Gejala Live (`seq 344, 356, 367, 383–385, 390, 408, 426`)**: `Bosses/Toji:Swap` (`ageMs = 0`) memutar animasi `90971471295897` (`Action3`, `len = 0.567s`) yang tidak ada di `ReplicatedStorage`. *Dynamic Action Fallback* mengiranya serangan (bahkan memakai `WEAPON_RANGE["Glock"] = 72` stud!) dan membuang cooldown Parry/Dodge 7 kali.
- **Cara Penyelesaian (Diterapkan di `v2.4`)**: Masukkan `90971471295897` ke `AnimCatalog.NON_THREATS`, tambahkan guard `lastTojiSwap` (`0.30s`) pada `Bosses/Toji:Swap`, dan batasi *Dynamic Action Fallback* ke `WEAPON_REACH` melee saja (tidak pernah memakai `WEAPON_RANGE` senjata api).

## 32. `Tanto:BladeFlurry` Toji Hit #1 Mendarat di `tPos = 0.083` (`Blink`), Bukan `0.30` — **FIXED di `v2.4`**
- **Lokasi**: `src/03_anim_catalog.lua` (`72773342431545`) & `src/04_replicator_catalog.lua` (`Abilities/Tanto/BladeFlurry`).
- **Gejala Live (`seq 347` & `seq 393–401`)**: Hit #1 `Tanto:BladeFlurry` langsung mendarat pada `tPos = 0.083` (`83ms` usai `Start`, persis di `Blink`), disusul `Cut` di `0.233, 0.350, 0.454, 0.583, 0.683`. Katalog lama (`0.30`) telat `217ms` sehingga korban selalu kena stunlock Hit #1.
- **Cara Penyelesaian (Diterapkan di `v2.4`)**: Koreksi `hitAt = 0.083`, `multiHits = { 0.233, 0.35, 0.454, 0.583, 0.683, 0.797, 0.915, 1.031 }`, `Start delay = 0.085`, `Blink delay = 0.015`.

## 33. `ThousandMiles:Critical` Charged Toji Kepagian `497ms` & Duplikat `PiercingOx:Lane` (`Len = 20`) — **FIXED di `v2.4`**
- **Lokasi**: `src/04_replicator_catalog.lua` (`Weapons/ThousandMiles/Heavy`, `Abilities/Ten-Shadows/PiercingOx`) & `src/06_parry_engine.lua` (`thousand_miles_start`, `piercing_ox_lane`).
- **Gejala Live (`seq 358–365, 386–388, 418–425`)**: `Weapons/ThousandMiles/Heavy:Start` mengunci `delay = 0.383s` padahal versi charged Toji menahan cambuk hingga `769–797ms` (`tPos = 0.49–0.51`, `Lash` baru keluar `~105ms` sebelum `Struck`). Selain itu Toji meminjam efek `PiercingOx:Lane` (`Len = 20`) di milidetik yang sama dengan `Start` -> melahirkan threat hantu kedua yang membakar Parry `12ms` setelah sukses parry (`seq 419 -> 420`).
- **Cara Penyelesaian (Diterapkan di `v2.4`)**: `ThousandMiles/Heavy:Start` menjadi `ignore` + `thousand_miles_start` (tidak mengunci `0.383` dan membatalkan `PiercingOx:Lane` pendek `<= 30st` yang muncul bersamaan), `piercing_ox_lane` menekan strip pendek Toji, `ThousandMiles:Critical` dikalibrasi ke `hitAt = 0.44` + `Lash delay = 0.11`.

## 34. Double-Feint `M2` Saat `swinging == true` karena `tapFeint()` Tidak Reset `lastM1FireAt` — **FIXED di `v2.4`**
- **Lokasi**: `src/02_game_adapters.lua` (`getDefenseState`, `tapFeint`) & `src/06_parry_engine.lua` (`executeDefense`, `stepEngine`).
- **Gejala Live (`seq 98, 133, 140, 149, 158, 165, 213, 235`)**: Usai Layer A pre-feint membatalkan M1, `now - lastM1FireAt < 0.24` tetap memaksa `swinging = true`, sehingga `pressBlock()` mengirim `M2` kedua tepat saat raise Block dan merusak pertahanan.
- **Cara Penyelesaian (Diterapkan di `v2.4`)**: `tapFeint()` langsung me-reset `lastM1FireAt = 0` dan cooldown `0.24s`; prediksi `lastM1FireAt` hanya aktif jika `lastM1FireAt > lastFeintFireAt`.

## 35. Toleransi Rotasi Close-Melee `lane` (`<= 5.8st`) & Filter DoT Bleed Toji (`5.4` HP) — **FIXED di `v2.4`**
- **Lokasi**: `src/05_hitbox_trajectory.lua` (`evaluateMeleeOrBeam`) & `src/06_parry_engine.lua` (`hookLocalHealthDiagnostics`).
- **Gejala Live (`seq 116–117`, `seq 267–268`, `seq 368/371/373/375/376`)**: Ayunan M1 jarak `5.0` stud sempat ditolak `Outside predicted hitbox` saat `LookVector` client telat berputar, dan tick Bleed Toji `-5.4` HP tiap `0.52s` lolos filter `<= 4.8` sebagai false `UNHANDLED_HIT`.
- **Cara Penyelesaian (Diterapkan di `v2.4`)**: Untuk melee jarak dekat (`XZ <= 5.8st`), longgarkan batas sudut `lane` ke `130°` / `fwd >= -2.0` / `halfW + 1.35`, naikkan `Staff:M1` `reach = 8.5`, dan naikkan ambang filter DoT berkala `0.42..0.62s` menjadi `<= 7.5`.

### Status Patch `v2.4`
- **#30–#35 (Seluruh 6 temuan Boss Fight Toji `PlaceVersion 1310`: Glock pause-freeze, Toji Swap `90971471295897`, BladeFlurry `0.083s`, ThousandMiles + PiercingOx:Lane, Double-Feint `M2`, close-melee `lane` & Bleed DoT filter)**: **FIXED di `v2.4`**.
