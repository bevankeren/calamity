# CALAMITY game research

Place `92364864530407`, GameId `10771959469`, PlaceVersion 1328, 22 to 23 December 2026.

Each fact has a source tag:
- **[D]** read in the client dump (2,000+ scripts, v1328)
- **[L]** measured live in the game
- **[?]** not known, or lives on the server where we can't read it

Numbers from `Config.luau` are the final values after its later overrides.

## 1. What this changes for the rewrite

1. **M1 timing data is not the problem.** The game ships its own hit times for 57 weapon swings. All 57 are in our catalog with the same value [D].
2. **The parry engine loses hits to state and position.** Causes found so far [L]:
   - a dash state that never clears, so the hub thinks it can't block
   - facing away, since a guard only covers the front
   - treating the whole stun as "can't act", when a short gap opens before the next M1
   - lunging hits from 9 to 13 studs that the reach check throws away
3. **A combo breaker is possible in two ways.** Guard in the stun gap (free), or the skill Burst (must be unlocked).
4. **Insta-Kill depends on network ownership.** Execute covers enemies that get knocked down first. Beheading is a chance effect, so it can't be used as a reliable kill.
5. **No client anti-cheat was found.** Checks run on the server, so the hub stays inside server limits and never touches unused remotes.

## 2. Defense

### Guard and parry [D] unless marked
| Rule | Value |
|---|---|
| Parry window | 0.25 s from the press, measured live [L] |
| Perfect window | first 0.10 s, only with Perfect Read |
| Clean Read | +40% parry window |
| Weave (Clean Read perk) | parries become dodges, attacker stunned 10% longer |
| Hold the Line (Iron Guard perk) | three blocks in a row stagger the attacker for 0.6 s |
| Walk speed while blocking | 30% |
| Covered side | front only |

One press starts the parry window, and holding after that is a normal block. A missed parry costs about 3.2 s. A successful parry resets the cooldown at once [L].

### Dodge [D]
- Invulnerable for 0.15 s, or 0.30 s on a perfect dodge.
- A perfect dodge needs the dash within 0.14 s of a hit, from an attacker within 16 studs. It can repeat after 1.2 s.
- In combat a dash has a 2 s cooldown, never under 1.4 s. Ghost Step adds a second charge.
- The `Dashing` state normally lasts 0.45 to 0.85 s. Sometimes the server's "ended" message never arrives [L]. The game itself ignores it after 0.8 s.

### Stun and M1 chains [L]
One recorded chain: hit at 0.435 s, stun ends at 0.937 s, next hit at 0.953 s. That is a 16 ms gap. A press takes about 52 ms to show on the server, so it has to be sent before the stun ends.

### Burst [D]
Knocks everyone near you away. Works while stunned, but not while held, grabbed or knocked down. Needs Curse 20, Output 30 and 5 points, plus Second Breath (4) and Iron Guard (1): **10 points in total**.

Measured on v1328 [L]:
- It only works after a fresh join. Bought mid-session it did nothing in 41 presses, and worked on the first press after changing server.
- It costs no cursed energy. Cooldown is 28.9 s and shows as `BurstCooldown`.
- It starts 71 ms after the press and clears the stun at once. The wave comes 0.2 to 0.45 s later.
- No attack landed during the wind-up in 8 of 8 uses.

### Getting parried [L]
In 7 raid recordings, 153 of our stuns came from an enemy parrying our punch and 59 from being hit. The stun lasts about 0.75 s. Idle enemies parried 5% of 3,173 punches, enemies in the middle of a swing 0 of 91.

### Useful defense nodes [D]
| Node | Cost | Effect |
|---|---|---|
| Clean Read | 1 | +40% parry window |
| Iron Guard | 1 | 25% less guard wear |
| Slip Step | 1 | 15% shorter dash cooldown |
| Second Breath | 4 | posture returns twice as fast |
| Kip-Up | 3 | 30% less time on the ground |
| Counter Kick | 4 | counter stance |
| Ghost Step | 5 | two dash charges |
| Burst | 5 | combo breaker |
| Perfect Read | 5 | perfect parry breaks guard |

The test character owns Clean Read, Iron Guard, Second Breath and Burst.

## 3. Attacks and the right answer

### Weapon M1 [D]
| Weapon | Hit time (s) | Reach or range (studs) |
|---|---|---|
| Fist, Feral | 0.35 | 7 |
| Katana | 0.33 to 0.35 | 8 |
| Tanto | 0.33 to 0.37 | 7 |
| Staff | 0.30 to 0.37 | 8 |
| Axe | 0.37 to 0.42 | 9 |
| Playful Cloud | 0.32 to 0.42 | 9 |
| Inverted Spear | 0.32 to 0.42 | 7 |
| Kamutoke | 0.32 to 0.42 | 8.5 |
| Rapier | 0.37 to 0.38 | 8.5 |
| Split Soul | 0.37 to 0.38 | 9 |
| Thousand Miles | 0.28 to 0.32 | 9.8 |
| Glock | 0.22 to 0.35 | 72 |
| Dual Pistols | 0.10 to 0.20 | 78 |
| Bow | 0.23 | 140 |

Fist measured live: 0.356 to 0.385 s, plus Fist critical at 0.487 s.

Dual Pistols can hit 0.10 s after the animation starts. With ~50 ms RTT that leaves almost no time, so aim and distance have to be used as an early warning.

### Skills that need a special answer [D]
| Answer | Skills |
|---|---|
| Can't be parried, so dodge | Piercing Blood |
| Can't be stopped by block or parry, so leave the line | World-Cutting Slash |
| Block fails, parry works | Chains of Heaven, Shadow Swim's next hit |
| Block fails, dash or parry works | Frame Rush, Frame Barrage, Afterimage Ring, Lapse Blue, Rika Crush |
| Block fails, parry not stated | Aftershock, Rain Lightning, Drop Down Kick, Shade Step, Claw Slam, Pure Love |
| Breaks guard | Drop Kick, Barrage Slam, Three Stroke, Rending Palm, long Piercing Ox, held Output Charge, big Uzumaki |
| Second hit goes through guard | Divergent Fist, Cleave |
| Don't hit them | Counter Kick, Moon Guard |

Divergent Fist lands at about 0.88 s and again at 1.19 s [L].

### Measured move timings [L]
Seconds from the visual packet to the hit, from raid and open world recordings.

| Move | Packet | Hit |
|---|---|---|
| Rush | Go (0.18 to 0.20 after Start) | flies straight at 70 studs/s, so distance decides |
| Burst | Start | 0.41, **goes through an active parry** (6 of 6 hit), so dodge or leave 13 studs |
| Air kick | Spin | 0.55 to 0.62 |
| Charged Punch | Release (0.10 to 0.39 after Ready) | 0 to 0.43 by distance, reaches about 20 studs |
| Rending Moon | Set | 0.62 |
| Whirling Cut | Start | 0.50 |
| Divergent Fist | Gather | 0.87, second hit 1.20 |
| Drop Kick | Crouch | launches at 0.33, then flies |
| Sprint slash | RunAttack 1 | 0.17 to 0.27, late ones up to 0.49. `Face` names the target, lands from up to 19 studs |
| Batto Draw | Draw | 0.15 to 0.32, from 11 studs behind the start to 4 past the end, up to 11 studs sideways |

A block press is active after 57 ms (median, 90 ms at the 90th percentile, about 1,800 presses). Of 217 enemy feints, 4 were followed by a hit within 1.2 s.

### Ogi Zen'in [L]
| Move | Hit after its first packet | Notes |
|---|---|---|
| Extend | 0.51 | straight line |
| Draw | 0.74 to 0.79 | dash cut |
| Full | 0.80 to 0.83 | radius 15 |
| Thrust | 0.98 to 1.03 | glint shows about 0.70 before the hit |
| Surge | 1.05 to 1.15 | radius 7, the next touch sets you on fire |
| Burst | 0.41 | about 17 HP each, can't be parried |

Burning takes about 2 HP every 0.4 s, close to 50 HP in total. After Surge his next swing (0.4 to 3.7 s later) breaks any block, while a parry works.

### Blocking against "guard break" moves [L]
142 recorded blocks led to one direct guard break. Guard mostly breaks because posture runs out (cap 82 on the test character).

### Coverage of visual attack packets
The hub has 146 packet specs and all still exist in v1328. The dump has 261 visual modules. The ones without a spec look like art, environment and after-hit effects by name. I opened nine of the unclear ones and found no attack warning that we miss.

### What decides a parry (v1339 to v1341, 2026-12-28) [L] unless marked
- A parry that meets nothing costs 1.5 s of cooldown, one that lands clears it at once. After a wasted one the next swings can only be blocked, each block fills posture, and at 82 the guard breaks. Both lost Toji fights went that way.
- Of 973 M1 parries in 89 recordings 617 met no hit. From beyond 10 studs 28 of 371 did, from within 6 studs 158 of 209.
- The clips carry the hit time as a marker (`Hit`, `HitFrame`, `AttackFrame`). 34 of 40 clips with both agree with the measured hits within 50 ms, the old catalog did for 31. All markers of our clips: `audits/v1341_hit_markers.json`. `Titan.WeaponStats.K.HitAt` holds the same for M1s.
- `90971471295897` is `TojiReach`: he reaches for the next weapon. Not an attack.
- Glock: the `Shot` packet arrives with the hit (5 of 5). Only `Target` warns, 0.22 to 0.32 s ahead.
- Our guard came up 96% of the time after our own swing, 74% during it. While `ReversalRedState` is on it did not (0 of 4), `ChargingCE` 0 of 1.
- Toji takes 25% of our health per hit, so four hits are a loss at any level.

## 4. Enemies

### AI by grade (4 to Special) [D]
| | Curses | Curse users |
|---|---|---|
| Reaction time | 0.42 to 0.10 s | 0.40 s down to 0.21 s at Semi-Grade 1 |
| Run speed | 22 to 37 | 22 to 30 at Semi-Grade 1 |
| Aggro range | 90 | 100 |
| Leash | 170 | 180 |
| Base exp | 60 to 1,000 | 90 to 480 at Semi-Grade 1 |

- Curses and curse users attack sorcerers. "Kaisen" sorcerers only fight back when provoked.
- Vengeful curses have a 1.6% chance to appear and give 2 to 4 times the exp.
- You must have dealt damage in the last 15 s to get kill credit.

### Bosses [D]
| Boss | Level | Place | Start |
|---|---|---|---|
| Choso | 40 | The Cave, (1271, 26, 2228) | mist gate |
| Naoya | 42 | Zen'in Estate, (942, 99, -665) | challenge |
| Hanami | 45 | Amber Woods, (-2855, 30, 524) | mist gate |
| Jogo | 50 | Old Mine, (850, 30, -2404) | mist gate |
| Toji | 50 | river, (-626, 4, -146) | challenge |
| Mei Mei | 50 | Pale Wood, (1236, 39, -2886) | challenge |
| Maki | 50 | Old Manor lake, (-1560, 27, -206) | challenge |
| Yuta | 55 | south of Kagenuma, (152, 5, 2342) | challenge |
| Ogi | 40 | wave 15 of the Ton Room raid | raid |
| Mahoraga | - | Ten Shadows ritual | ritual |

Special encounters: Giant Centipede (1,300 HP), Spider Mother (1,250 HP), Ice Serpent, Reaper Mantis.

Only the fighter's party can join a challenge. The test character is level 40, so every boss except Choso and Ogi is above its recommended level. Exact server hit times for boss moves are unknown [?] and must be recorded.

## 5. Damage and kills

- One hit from a player can take at most 25% of your max health. Black Flash is capped at 35% and ultimates at 45% [D].
- Bosses lose at most 20% from Black Flash and 30% from an ultimate [D].
- Black Flash takes a share of max health: 65, 52, 44, 39, 35 and 26% from grade 4 to Special, 13% on a boss [D]. A normal punch with one took 166 of 1,066 HP off Ogi, against 3.5 on average [L].
- PvP multipliers: physical 1.5, M1 1.25, technique 1.1 [D].

### Ways to kill quickly
| Method | How it works | Limits |
|---|---|---|
| Ownership kill | Sets the enemy's humanoid to dead while our client simulates it | Fails when the server or another player owns the enemy |
| Execute (B) | Finishes an enemy that is knocked down | Config has `ExecuteFrom = 2`, so grade 4 probably dies without a down state [?] |
| Finisher | 20% chance, 15 s cooldown | Can't be forced |
| Black Flash | About 0.5 to 1% per punch at best. Spark, a perk of Perfect Read, gives 30% on the next hit after a Perfect parry | Once every 12 s. Counter Kick 4, Perfect Read 5, Spark 2 points. Not tested |
| Beheading | 60% chance once the server allows it | Techniques never behead. Server decides [?] |
| Jacob's Ladder | Kills any cursed spirit | Needs 200 output, 100% control and a 20 s charge |
| Fuga | Kills at dead center | Needs a full Zone, blocked on missions |

**What the live tests showed [L]:** the server owns enemy bodies by design, so the ownership kill doesn't work: 0 of 3,636 checks in a raid gave us control, knocked down and ragdolled enemies included. The working route is Execute: the enemy needs `KnockedDown = true` and you need to be within 5.2 studs. `Limp` is only the ragdoll of a heavy hit and also appears on healthy enemies. The hub skips a target after three refusals.

## 6. Movement [D]
- **Teleporting works [L].** Single jumps of 61, 183 and 1,926 studs were kept. After the long one the server let us kneel at the far shrine, which it only allows close by. Jumps inside missions work too. The ground has to stream in first, and safe zones can't be entered in combat.
- Sprint is about 30 studs/s. Fast run reaches 42, momentum moves 80 to 110, and Nue flight 74 to 96.
- `WallGuard` sweeps from the last position to the new one each physics step and pushes you back out of walls. This is one source of the "rubberband" feel.
- `FloatFree` removes body movers when the server flags a stuck character, or for 15 s after Lapse Blue.
- `MovementTell` tells the server when moves such as dashing, sliding or wall running start and stop.
- Jump cooldown is 2.5 times longer in combat.

## 7. Activities [D]
| Activity | Notes |
|---|---|
| Missions | Body, crowd, curse user, escort and item jobs in 9 places |
| Raids | Ton Room (15 waves, Ogi), Disciplinary Pit (endless), Cursed Warehouse (10 waves, Hanami). Up to 4 players |
| Invasions | Enemies enter your mission. Bounty raises the chance |
| World events | Town attack, ambush, abduction, clan raid. 120 to 320 yen |
| Bounty | Hunters come after you from 2,500 yen |
| Duels | 1v1, 2v2, 3v3. First to 3 rounds |
| Jobs | Sorcerer, Executioner, Freelance, Contractor, Killer |

Progression: max level 60, 17 stat points per level, six grades. The slot we test on has infinite lives, so dying costs no life [L].

### What each activity pays [D] unless marked
`Titan/Pay.luau` gives every activity as a share of one whole level, before scaling by level and rating.

| Activity | Share of a level | Seen live [L] |
|---|---|---|
| Phone job | 0.95 | 17,659 XP at level 21 (S rating, item job), 24,015 at level 23 (Undercity, S rating) |
| Story quest | 0.80 | 2,371 at level 10, 5,922 at level 16, 7,973 at level 24 |
| Thread (missing person) | 0.80 | not tested |
| Clan work | 0.70 | 4,139 for a delivery at level 19, done in about 10 s |
| Bounty on an NPC | 0.40 | about 8,800 XP at level 29, in 30 s |
| World event | 0.30 | not tested |
| Curse user / curse kill | 0.13 / 0.065 | about 330 per curse at level 13 |
| Task from Gojo or an NPC | 0.07 | not used |

Bringing in a wanted person (3.0) and Underworld operations (2.2) pay more on paper. The hub leaves them out: they need a curse user route or target people.

### Quest rules [L]
- Story quests are taken with `StoryAct("talk", person)`, then the action named in the chosen answer, for example `StoryAct("quest", "ftent|ftent.take")`. A talk sent 0.1 s after a teleport is ignored, 0.6 s is enough.
- Several story quests can be active at once. `StoryAct("track", id)` switches between them.
- Clan work is refused while a story quest is active. Options in order: `cw_work`, `cw_work:take`, then `cw_give` at the recipient and `cw_report` at the giver. New work after 90 s.
- Clan members stand at the estate or at the road posts in `Kaisen/Clans.luau`. Killed ones are gone for 8 to 12 minutes.
- Standing at the last mark of a residue trail finishes that step.
- A job call comes about 11 s after clocking in. The ride out takes about 27 s, the way back about 30 s, both set by the server.
- Mission places list their hiding spots in `MissionKit.Spots` and `BossSpots`, each with a `Zone`. The job's `Stages[n].Zones` says which ones count now.

- Bounties: `BountyTake("take", key)` next to a noticeboard (Kagenuma: 134.5, 0.2, 1177.5), up to three posters. Keys start with `n:` for NPCs and `p:` for players. The journal entry `bounty:taken:<key>` has the last seen position in `At`.
- A quest curse carries its owner's id in `StoryQuestFoe`. Killing someone else's pays nothing.
- Codex pages have XP that must be claimed: `Journal("claimall")`.

### Special rerolls and rebirth [D] unless marked
- `Specials.Config`: `RollsPerCurse = 20`, 3 free rolls. Odds: Mythic 0.5%, Legendary 4.5%, Rare 20%, Uncommon 25%, Common 50%. The menu says perma death rolls are banked when the character is wiped. Seen: a perma death character wiped at Curse 20 raised the bank from 3 to 4 [L]. A finished character shows `bank=0` even when rolls are there, the real number only shows while making one [L].
- The special survives a wipe: `Specials.Carry` keeps it while `KeepAlways` isn't false. Chosen by the Sparks stayed through two wipes [L]. It rules out the No Cursed Energy and Low Cursed Energy paths.
- Menu calls go through `MenuCutscene.Remotes.Slot`: `Select`, `LifeMode` (answers with the slot, no `ok`), `Allegiance`, `Path`, `Clan`, `Flaw`, `Perk`, `SpecialTake`, `LockBuild`, `Look`, `Finish`, `Wipe`. Then `Play` starts the game [L].
- Build from the video: Zenin, Toji path (11 points for a Zenin), perks IronBody, HeavyHands, QuickStudy, flaws Infamous, CurseMagnet, OwesMeiMei, Ravenous, side Curse User, 26 of 26 points.
- A new character has no map quests. They open after one finished job (`Open = { Jobs = 1 }`) and Aina's first scene at a shrine: kneel for about 7 s, then `StoryAct("aina", "1")` while still kneeling. Doing both opened 11 at once [L].
- Kagemura (Black Market, 415, 16.5, -2495.5): the prompt `StandingTalk` makes the server send `Standing("Talk", { Id, Choices })`. Answer with `Standing("Pick", Id, Key)`: "Got any work?" to start, "It's done." to report. The job is in the attribute `UnderworldJob`, same shape as `ClanJob`. The cleanup took a new character from level 1 to 5 [L].
- **Half a Restriction (awk1 to awk4), chapters 1 to 3 played through by `Side.stepHeavenly` on v1346 [L].** The journal hands out each chapter and takes the report: `Journal("act", entry.Act.Verb, entry.Id)`, nobody from the clan is needed. Chapter 4 starts fine; its Ton Room raid runs on a server of its own (v1346, one player) and a loss puts us back on a random public server with the step unchanged. Level 60, Tanto, 150 HP: lost at wave 3 of 15 after 225 s. The `hr_*` skills stay locked (`technique`) for Maki until the quest is done.
- **Scarce energy (Maki) leaks about 1 per second from 3 s after charging stops [L],** and Cursed Sense drains it too. Charging 0 to 42 takes 4 s. Raising a veil needs all 42 and the `VeilChant` keys, without the chant nothing happens.
- Heavenly Restriction skills are bought with `TreeBuy(id)` while kneeling: `hr_body`, `hr_stride`, `hr_hide`, `hr_body.bulwark`, `hr_mend`, `hr_mend.limb`, `hr_tools` all went through [L]. One can be undone for 500 yen.
- Katana: `WeaponShop("buy", "katana")`, 14,000 yen in every town. Crafting: `Crafting("make", id, count)`, weapons only near a weapon smith. Mei Mei's Axe (`meimei_axe`): 10 cursed steel, 3 `meimei_feather`, 6 `kukuru_steel` (Ton Room), 1 `mammoth_plate`, 24,000 yen. One cursed steel: 4 iron ore, 3 cursed ichor, 4 wood, 250 yen [D].
- Intelligence gives 0.4% EXP per point (`Stats.ExpGain`). Only Reserves, Output and Barrier are capped at 0 for that path.
- The map quests from the video are the ones in `Story/Pack_Finds`, ids starting with `f`. Highway Robbery paid 11,172 EXP at level 17 [L].
- Perma death: 3 lives, one back every 5 levels. The last death at Curse 20 or higher allows one rebirth, +1% EXP per level reached, up to 60%. The video says yen and items stay [?].
- `Tengen` sends `"Life"` with `Reincarnate = "open" | "spent" | "low"`. The answer is `Tengen("Choose", "reincarnate")`. `"rest"` deletes the character.
- Double EXP for 30 minutes costs 250,000 yen: `Store("yen", "DoubleExp")`. `Store("buy", ...)` is the Robux route.
- Setting our own humanoid's health to 0 counts as a real death on the server. Yen and EXP stayed on an infinite lives slot [L].
- EXP items: curse fragment 150, spirit core 700, special grade fragment 4,000 but it costs a third of your health.

### Mist gates [L]
The gate model has `Center`, `Out` and `Boss` as attributes even while it isn't streamed in. The arena is on the `Out` side. Standing at `Center - Out * 5.5` and using the prompt starts the cutscene and the fight. From the arena side it only lets you out.

| Boss | Gate center |
|---|---|
| Choso | (287, -126, 2781), HP 1,585 for one player |
| Jogo | (850, 25, -2396) |
| Hanami | (-2855, 24, 532) |

### Attaching below a target [L]
Fist damage per second by depth: 4 studs 3.9, 5 studs 9.9, 6 studs 5.0, 7 studs 2.1, 8 studs 1.9 (11 to 18 s each). No damage taken at any depth. With Auto Parry on it dealt 11.4 per second, with it off 7.8.

## 8. Network and safety

- Client input goes through a buffer packet called `Input` (name, down, extra).
- The server drops input above about 8,000 virtual bytes a frame, roughly 10 raw remote calls.
- Every Titan remote goes through `ServerScriptService.Systems.AntiCheat.Hook`. Its rules are server side [?].
- No client script looks for executors, hooks or changed memory. `CopyGuard`, `LimpGuard`, `PixelTimeGuard` and `InputWatchdog` fire no remotes.

### Remotes the hub must never call
No game script calls these: `AdminCommand`, `SetLevel`, `GiveYen`, `SelectSlot`, `SaveSettings`, `GetProfile`, `ProfileChanged`. They may be old, admin only or bait. `AdminPanel` and Cmdr are staff tools, so they are off limits too.

### Rules for the hub
1. Send only inputs a player can send, in the same order.
2. Keep speeds within what the game's own movement reaches.
3. Wait at least 0.11 s on clash and chant keys.
4. No hooks. Nothing on the client needs one, and a hook only adds risk.

This lowers the risk but doesn't remove it. Server checks and player reports can't be seen from here.

## 9. Strong mechanics worth testing later
All from the game's own rules, none tested yet:
- **Guard in the stun gap:** a parry between chained M1s resets its own cooldown.
- **Clean Read:** the best value in the tree, +40% parry window for 1 point. Its Flowing Parry perk gives the dash back on every parry.
- **Perfect Read:** each perfect parry breaks the enemy's guard. 166 of 298 recorded parries (56%) already landed in the first 0.1 s, before the hub aims for it [L].
- **Chosen by the Sparks (Legendary trait):** Black Flash 1.5 times as likely. Unlocks Afterglow (4 times as likely for 6 s after one, until you get hit) and The Record [D].
- **Toad, full summon:** pulls you out of a hit every few seconds.
- **Shadow Swim:** can't be hit for up to 6 s, then the next hit is 30% harder and can't be blocked.
- **Round Deer:** heals a quarter of max health and clears burning, poison and bleeding.
- **Vengeful curses:** 2 to 4 times the exp, so the farm should pick them first.

Toad, Round Deer and other shikigami must be tamed first.

## 10. Still unknown
- Real hitbox sizes, and hit times of every boss except Ogi. These need live recordings.
- Whether the server allows a block during the last milliseconds of a stun.
- What the server anti-cheat measures.
- Whether Chosen by the Sparks also raises the 30% from Spark.

## Boss fights: what the server allows (measured live on v1339, 28 Dec 2026)

- **Whose body it is:** on v1339 a boss's body is ours from the moment the fight starts, for 1.6 s in the median (183 of 191 fights). From v1343 on it is ours for about 0.1 to 0.4 s, sometimes not at all. That is still enough (v1347, 30 Dec 2026): Sukuna, Mei Mei, Yuta, Higuruma, Maki, Megumi, Naoya, Hanami and Choso died and left their remnant, most of them within a few tries. Toji was hit in time twice and got away: once at 253 ms, once his body was never ours. The earlier "can't finish bosses there" came from 16 fights with punches that landed 0.2 s or more too late.
- **What the kill needs there:** one hit of ours in this fight, then the kill in the same frame. Without a hit the boss dies too (Naoya, Jogo), but nobody is paid and it is away for minutes. A boss that still waits (`BossHeld`) can't be hurt, but a punch that lands on it starts the fight, 0.33 s after the press with a Tanto plus the ping. So the prompt goes out 0.03 s before that punch lands.
- **Sukuna** stands there anchored without `BossHeld` for 2 s after his cutscene and takes damage: hit him then.
- **Choso, Hanami, Jogo, Naoya** start in an arena 26 to 140 studs away and stay `BossHeld` until they are let go. During that time (`BossHold` on us) the server accepts both walking up to the boss and a punch, so the punch goes out about 0.4 s before the release. Naoya is held 3.65 s plus the ping. The other three are let go one ping after our own client reports the end of the scene, so with `BossCutscene.Knobs.EndEarly` we choose the moment ourselves. The scene moves the boss's body up to 67 studs away for 0.2 s, on our client only: aim at `BossSpot` from the `BossRoom` event.
- **Ping after a long trip** is 200 to 600 ms for 3 to 5 s, then back to normal. A punch needs it below 110 ms. A grab doesn't care: 15 of 16 waiting bosses at 280 to 365 ms.
- **No use for the opening:** Dual Pistols (0.57 s from press to damage, 1 of 5 hit) and the aerial punch (the server plays the normal one). Tanto: 0.39 to 0.41 s from press to visible damage at 70 ms.
- **A grab gives us the body.** The server hands every loose body back to its owner whenever a part is added to it, except while it is joined to another character (`JoinedToAnother`, Entity/Managers/Controller). Hook Shot (2 points, Output 5, fists only) joins the two: Jogo was ours for 1.45 s in the middle of a fight, Maki and Megumi for 1.6 to 2 s. Megumi's own window was already over when the grab brought him back. The grab does the damage a paid kill needs.
- **When a grab works:** in the fist stance (`HasWeapon`), out of safe zones, not while we punch, block, dash or are stunned, not on a boss that is still `BossHeld` when it lands. During `BossHold` it is refused for the first 0.35 s (Sukuna: until 0.9 s after it ends) and taken after that, a refusal costs no cooldown. It lands about 0.42 s after the press and recharges for 19 s. It opens the fight, pressed 0.23 s before the prompt. In an arena its animation has to start 0.15 to 0.31 s before the release: at 0.35 to 0.49 s 0 of 6 held. In the middle of a fight 9 of 11 held once the server had taken them. Pressing it again and again while it runs makes it miss (10 of 18 fights won on one server, else 10 of 11).
- **Naoya can't be hurt or grabbed from 0.3 to 3.9 s after the release** (19 fights). A grab right after that won 2 of 3.
- **`Behavior:HasCooldown(name)` adds "Cooldown" itself.** Up to 4.1 the hub added it as well, so skills with a space in their name never counted as recharging.
- **Challenge again:** a boss that waits to be challenged (Maki, Megumi, ...) turns us down until 240 s after our last fight with it ended, won or lost, even though it stands there again sooner. Mist gate bosses and Gojo have no such wait after a loss.
- **Last fight still on us:** no challenge while `InBossFight` or `CombatTheme = "ThemeBoss"` is set on the player, up to 6 s after a kill.
- **Cutscene bosses:** the fight starts with our `{K = "Done"}` on `BossRoom`. Sent early, the boss's body comes free while the game still holds us for about 4 s. The game sends it itself.
- **Shorter cutscenes:** `require(Utilities.Visuals.BossCutscene).Knobs.EndEarly = 99` makes a cutscene end by itself after 0.24 s (6 to 10 s otherwise) in the right order: we are freed, then `Done`.
- **Gojo:** `StoryAct:InvokeServer("talk", "gojo")`, then `("task", "gojo|duel")`, from Curse 50. The same talk offers leaving the school (`promo:st_leave`), never answer that.
- **Megumi:** the journal gives the cave entrance, he sits at `Map.Setup.ChallengeGrounds.Megumi`, 270 studs further in.
- **Knocked down:** 5 to 9 s on the ground, then up with 1 HP. `ResetRequest` is denied in combat. After a death the respawn takes 6 s (`RespawnSeconds`).
- **Server change refused:** `calm` = just fought, `busy` = held by a guard or dash that never ended (send Block up, dash once), `gone` = the list is old.

## What the first user logs say about parries (653 batches, 19 users, 28 Dec 2026)

- **Best moment:** a press that reaches the server 60 to 160 ms before the hit parries 84 to 92%, at any ping. 0 to 40 ms: 48%. After the hit: 8 to 27%.
- **Our own swing:** 30% parried, 67% hit. With the feint finished 81%, with the feint still on its way 13%. Charging cursed energy: 17%.
- **A technique or charged punch of our own** (logs 2026-12-29, v4.1, 72 users): the server ignores a guard, 65 of about 2,800 parried. A feint before it changes nothing. A dash there is hit one time in six. Crouched: 1 of 34. Reversed cursed energy, sprint and a finished critical do not get in the way.
- **Never parried, only blocked:** Serpent Whip, Spider Pounce, Fire Blast, Disaster Plants Answer. **Neither:** Rat Breath (36 guards on time, 36 hits). Batto Draw breaks the guard.
- **Free and pressed in time:** 92% parried (2,851), so what is left is not timing.
- **Height:** from 7 studs above us 52 of 647 presses met a hit, level with us two of three. Flying heads already at 4 studs: 21 of 318.
- **Clip times:** hits show up 25 ms after the marker of the clip (Fist M1: 0.350 against 0.375, n=1,452). A clip that ended rests on its last frame, a hit seen there belongs to something else.
- **`JudgementCross` at 0.36 s** is Hanami holding the pose while her roots run, not a hit. **`Cleave:1`** hits 0.8 to 1.0 s later are the cuts after it caught us, not the contact.
- Unanswered hits: 72% came from batches without a single press, where Auto Parry was off.

### v1349, "better anti cheat" (30 December 2026) [L]
- Client scripts that changed since v1347: `Entity/Managers/Controller`, `Titan/Config`, `ServerModes`, `SkillBook`, the touch controls and a few screens. New: `StillThere`. The part of Controller that hands out bodies reads the same as before.
- Hook Shot still gives us a boss for about 1.4 s. The server no longer accepts its death: 0 of 8 boss fights on v1349 (levels 3 and 37), 4 of 4 with the same level 3 account on v1347. Tried once or twice each: state `Dead` only, health 0 only, both, both from 1.0 s on, body under the map.
- `slain=true` on a boss also shows up when we lose, so only the yen tells a win.
- `StillThere`: the server sends three labels and the wanted one, the client answers with F6, F7 or F8. Without an answer EXP and yen stop. Read in the code, not seen yet.
- Flight, teleport (222 studs) and shrine purchases worked for a few minutes, no kick.
- Staying below a boss is no shelter: Sukuna took 106 health in 23 s, Toji 110 in 13 s. With Strength 1 our punches dealt about 1.4 a second.
