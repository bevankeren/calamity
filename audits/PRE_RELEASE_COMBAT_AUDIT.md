# CALAMITY (`Titan`) — Pre-Release Combat & Auto-Parry Audit (`EA PlaceVersion 12`)

Sumber data: 35 script asli `CALAMITY EA` (`PlaceId = 86116326628319`, `GameId = 10787103821`, `PlaceVersion = 12`) yang di-dump ke `audits/ea_v12_dump/`. Seluruh angka di bawah berasal langsung dari bytecode `ReplicatedStorage.BuildMaker.Titan.*`.

---

## 1. Mekanik Dasar Parry, Perfect Parry, Block, Feint & Dodge

| Mekanik | Nilai Terukur | Sumber File | Catatan Penting buat Auto-Parry |
| :--- | :--- | :--- | :--- |
| **Cara Trigger Parry** | Angkat Guard (`Block`) tepat sebelum serangan masuk | `SkillTree.luau:1218` | *"Your parry window when you put your guard up is 40% longer."* Parry menyatu dengan input raise-guard (mirip Deepwoken/Type Soul), bukan tombol terpisah kecuali skill `Counter Kick` / Katana Counter. |
| **Base Parry Window** | `~0.30s` (`300ms`) | `Extensions/Technique.luau:500` | *"Press Swap right as a hit comes in (0.3 s window, like a parry)"*. Wajib dikonfirmasi lagi di `Combat` module saat rilis. |
| **Perfect Parry Window** | `0.10s` (`100ms`) pertama | `SkillTree.luau:1299` (`def_perfect`) | *"Parry in the first tenth of a second for a Perfect parry. It breaks their guard outright."* |
| **Modifier Parry Window** | `+40%` (`def_read`), `2.0x` (`def_perfect.chain`, `Flow.luau:138`, `FlowClarity`) | `SkillTree.luau:1217`, `Defense.luau:198`, `Flow.luau:551` | Player yang ambil `def_read` punya window `1.4x`. Habis Perfect Parry (`Chain Read`) atau Black Flash, window berikutnya jadi `2x`. |
| **Penalti Miss Parry (`ks_counter`)** | `1.5x` lockout (`+50%` lebih lama) | `Keystones.luau:56,202` | Kalau user pakai keystone *Riposte* (`ks_counter`), salah pencet / kena bait feint bikin lockout guard `50%` lebih lama. Feint-detection wajib ketat. |
| **Feint Support** | `Parry = true, Feint = true` (Right-Click saat windup) | `Config.luau:1802-1803`, `SkillTree.luau:60` | Bahkan Domain (`Unlimited Void` `0.2s` run) dan `Shoulder Charge` (`str_rush`) bisa di-feint lewat klik kanan. Auto-Parry wajib batal/tahan kalau attacker feint di tengah windup. |
| **Weave (`def_read.weave`)** | Mengubah Parry menjadi Dodge + `+25%` stun ke musuh | `Extensions/Defense.luau:15-16` | Kalau local player ambil extension `weave`, input parry otomatis dihitung dodge oleh game. |
| **Dodge / Slide I-Frames** | `IFrames = 0.4s` (Mob/Config Dodge), `Slide.IFrames = 0.3s` (`Gap = 3s`) | `Config.luau:1482`, `Heavenly/ForksB.luau:35` | Cooldown Dash saat `InCombat` adalah `2.0s` (turun sampai min `1.4s`; `def_slip.side` bikin 2x lebih cepat; `def_slip.rebound` refund dash saat Perfect Dodge). |
| **Zone Gain per Parry** | `+6` Zone | `Zone.luau:24` | Mengisi meter `Zone` (`0..100`) menuju Black Flash / Awakening / Domain. |
| **Sword Clash QTE** | `Keys = {Q,E,R,F,Z,X,C,V}`, `Reach = 9`, `Window = 0.3s`, `KeyWindow = 0.8s`, **`Least = 0.11s`** | `Config.luau:1230-1268` | **Anti-Cheat Floor**: Input QTE `< 110ms` ditolak/dianggap tidak valid. Gunakan human delay `130ms - 220ms`. |

---

## 2. Matriks Klasifikasi Serangan (Parry vs Dodge vs Counter-Bait)

### A. UNPARRYABLE — Tidak Bisa Di-Parry & Tidak Bisa Di-Block (WAJIB DODGE / HINDAR)
1. **`Piercing Blood`** (`Blood Manipulation`, `SkillBook.luau:61`): Garis darah lurus cepat, menembus semua target, hanya berhenti di tembok (atau *Infinity*).
2. **Skill dengan Extension `Cut Through`** (`Shrine`, `Extensions/Technique.luau:215`): *"Blocks and parries don't stop it. It cuts the first person and keeps going into whoever's behind them."*
3. **Skill dengan Extension `No Escape` (`sure`)** (`Rika`, `Extensions/Technique.luau:1578`): *"It can't be parried."*
4. **Skill dengan Binding Vow `MUnparry`** (`Vows.luau:1383-1388`): Musuh bisa pasang Binding Vow *"Can't be parried"* (biaya 4 poin Vow, sering dipasangkan dengan drawback `Announce` yang memberi tanda ke lawan). Saat rilis, cek attribute/VFX vow `MUnparry` di karakter/serangan musuh!
5. **Grab Dekat `Rika Crush`** (`Rika`, `SkillBook.luau:427`): *"Dash away before her hand closes or you're in it."*

### B. BYPASS BLOCK BIASA — Tembus Hold-Block, TAPI Masih Bisa Di-Parry / Dodge
Jangan pernah tahan block pasif terhadap serangan ini; harus **timed Parry** atau **Dodge**:
1. **`Inverted Spear` Chain Throw** (`SkillBook.luau:299`): *"Blocking doesn't stop it, only a parry does."*
2. **`Lapse Blue` Pull** (`Limitless`, `SkillBook.luau:307`): *"dodging or parrying gets out of it"*.
3. **`Frame Rush` & `Afterimage Ring`** (`Projection Sorcery`, `SkillBook.luau:149,158`): Palm tag jarak dekat yang mengunci target untuk 20 hit / ring punch.
4. **Chanted `Reversal Red`** (`Extensions/Technique.luau:37`): Chant `"Phase. Paramita. Pillar of Light."` selama `~1.5s` (diam di tempat) -> `+60%` damage & **tembus guard**.
5. **Post-Dash Hit (`ks_ghost`)** (`Keystones.luau:151`): Serangan pertama musuh dalam `0.6s` (PvP) / `1.0s` (PvE) setelah dash **tidak bisa di-block, tapi masih bisa di-parry**.
6. **Post-Swap Hit (`Boogie Woogie` ext)** (`Extensions/Technique.luau:514`): Serangan dalam `1.0s` setelah clap swap tidak bisa di-block.
7. **Post-Parry/Dodge `Punish` (`def_read.punish`)** (`Extensions/Defense.luau:30-35`): Pukulan pertama musuh setelah mereka berhasil parry/dodge kita tidak bisa di-block.
8. **Shadow Emerge Hit (`Ten Shadows` ext)** (`Extensions/Technique.luau:1051`): Pukulan pertama keluar dari bayangan tidak bisa di-block.
9. **Skill dengan Binding Vow `"Can't be blocked"`** (`Vows.luau:1374-1378`).

### C. GUARD-BREAKERS & MULTI-HIT / DELAYED HIT (Bahaya Kalau Salah Timing)
Kalau telat parry dan berubah jadi block biasa, serangan ini langsung memecahkan posture dan bikin status **`Exposed`** (`+20%` damage masuk, `StatusWords.luau:142`):
- **Delayed Double-Hit (Wajib Track Hit ke-2!)**:
  - **`Divergent Fist`** (`Cursed Energy`, 2nd impact lag).
  - **Perk `BlackSpark` ("LATE PUNCH")** (`Lineage.luau:112-120`): Tiap pukulan ke-`N` musuh punya **ledakan CE kedua tepat `0.5s` (`500ms`) setelah hit pertama**!
  - **Blitz Slash** (`SkillBook.luau:431`): Musuh dash menembus badan kita (invulnerable saat lewat), lalu **tebasannya baru meledak sesaat setelah lewat**.
- **Direct Guard-Breakers**:
  - `Drop Kick` (`SkillBook.luau:34`), finisher `Spinning Wheel / Barrage Slam` (`SkillBook.luau:171`), `Rending Palm` cone (`SkillBook.luau:187`), tebasan ke-3 `Katana` three heavy cuts (`SkillBook.luau:227`), `Piercing Ox` (kalau sudah lari cukup jauh), point-blank `Reversal Red` (`<= 8` studs, `Technique.luau:10`), full-charge `CE Discharge Blast` (`Technique.luau:637`), 3 shard berturut-turut (`Technique.luau:690`), Cursed Tool berlapis CE Rika (`Technique.luau:1551`), dan Heavy `R` dari Heavenly Restriction (`Restriction.luau:10`, `HeavyPosture = 55`).
  - Backstab dari Heavenly Restriction (`Restriction.luau:162`): *"Your first hit on someone facing away breaks their guard."*

### D. COUNTER STANCES MUSUH (JANGAN PUKUL & JANGAN SALAH DETEKSI SEBAGAI SWING!)
1. **`Counter Kick`** (`def_counter`, `SkillBook.luau:44-47`): Brace selama `~1.0s` (`2.0s` kalau pakai extension `Long Set`). Kalau tidak dipukul, musuh terbuka lebar setelah durasi habis.
2. **`Katana` Counter Stance** (`SkillBook.luau:239`): Stance tangkis pedang; kalau dipukul, langsung tebas dari belakang.
3. **`Simple Domain: Counter Field`** (`Extensions/Arts.luau:8-10`): Hit pertama yang masuk ke area Simple Domain lawan langsung otomatis ter-parry oleh domainnya (kecuali kita `Toji` / `MakiAwakened` dengan extension `Restriction.luau:190`).
4. **`Learn` Stance (`UnmatchedProdigy`)** (`SkillBook.luau:444`): Stance siap meng-copy skill pertama yang mengenai dia atau yang berhasil dia parry.

---

## 3. Daftar Attribute Runtime & Status Effect (`Stats`, `Flow`, `Zone`, `StatusWords`)

- **Player / Character Attributes**:
  `Grade`, `Strength`, `Defense`, `Agility`, `Intelligence`, `Output`, `Barrier`, `Reserves`, `<Stat>Bonus`, `OutputControl`, `CursedEnergy`, `MaxCursedEnergy`, `Zone`, `ZoneOverdrive`, `Energy` (`"none"` / `"scarce"`), `Special`, `SpecialTier`, `Partial`, `Awakened`, `WornGear`, `SenseActive`, `FlowFreeUntil`, `FlowSpark`, `FlowFirstBlow`, `FlowClarity`, `SparkFlashes`, `DomainVersion`, `AdaptInfo` (`Mahoraga` wheel stacks format `kind:turns:pct:active`).
- **Status Buruk (`StatusWords.luau`)**:
  `Exposed` (guard pecah, `+20%` dmg taken), `Dazed` (`0.7x` walk, no sprint), `Weakened` (`-25%` dmg dealt), `Sealed` (technique mati), `Drained` (`-3` CE/s, tak bisa charge CE), `Marked` (`+15%` dmg dari marker), `Poisoned`, `Terrified`.
