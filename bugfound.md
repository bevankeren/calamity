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
