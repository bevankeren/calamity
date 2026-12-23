# Calamity rework: progress and how to resume

Updated 2026-12-23. Game version: PlaceVersion 1328. Hub version: 3.9, pushed. **Paused by the owner on 2026-12-23.**

## Resume here: Reroll Farm

Goal: one click that copies the owner's video ("Fastest Way To Farm Rerolls In Calamity!") 1:1. The owner wants no differences and no jobs while levelling.

**Where the account stands**

- Slot 1: the video build. Perma death, Zenin, No Cursed Energy, curse user, 26 of 26 points. Last seen at level 13 with 3 lives and full health, in the middle of the quest "Ripped From the Inside". The client closed during that fight, so check the lives before starting.
- Slot 1 has the special Onguard. The video has Calm, but says any special works that doesn't lock out No Cursed Energy.
- Slot 2: empty and waiting for a build. It still carries Chosen by the Sparks (Legendary). The owner chose to keep it, so never roll or take a special there.
- 4 special rolls in the bank. None were spent.

**The route**

| Level | What the video does | Hub |
|---|---|---|
| Start | One job from Kagemura, then a shrine | Works. Tried with "The cleanup" only; drop, collection, lift and hit are written but not tried |
| 1 to 20 | Map quests only, Intelligence first, Heavenly Restriction skills | Works up to 13 on this build: level 5 to 13 took 7 minutes, no life lost. Level 20 was only reached on the earlier Sorcerer test character, partly with jobs |
| About 20 | Buys a katana | Written, not tried |
| 20 to 40 | Map quests, grade promotions | Not tried. Promotions work for sorcerers, for a curse user they are unknown |
| 40 to 50 | Ton Room raid | Written, not tried |
| 50 to 60 | Map quests, beats Mei Mei, makes her axe | Fight and crafting written, not tried. Nothing gathers iron ore, wood or the mammoth plate |
| 60 | Disciplinary Pit until 250,000 yen, dies three times, reincarnates | Written, not tried. Needs the Auto Reincarnate toggle |
| Reborn | Double EXP, opens sealed objects, absorbs cores and fragments, same route again | Written, not tried |

**Do these first**

1. "The Sleeping Bag" in the quest `ftent` stayed at 100% health for almost two minutes while the farm attacked it. Find out why. Stay Below at 5 studs may miss this one.
2. Continue slot 1 with `tests/live_reroll.lua` and watch the katana at level 20.
3. Decide with the owner whether to stop at 20: a wipe at Curse 20 already paid one roll (bank 3 to 4), so repeating 1 to 20 could beat the full route per hour. Not measured. Whether levels count again after a rebirth is open.

## Status

| Part | State | Checked live |
|---|---|---|
| Travel | Teleport by default, flying as fallback | Jumps up to 1,926 studs, in the open world and in missions |
| Auto Side Quests | New (`src/09b_side_quests.lua`) | 11 story quests, NPC bounties, one clan delivery by hand |
| Auto Phone Jobs | Reworked, does side quests until the phone rings | Item, Undercity, curse user and body jobs all finished, at least two rated S. A dropped body stalled the sewer job for minutes, fixed in v3.7 |
| Wanted Bounties | Rewritten, the old version could never take one | One finished, second one engaged |
| Cursed Grounds | Rewritten, overworld places only | Finds and clears curses |
| Stat points and grade vouches | Fixed | Points spent, promoted to Grade 3 |
| Reroll Farm | Follows the video route, opens the map quests on a fresh curse user (v3.9) | See "Resume here" above |
| Food | Eats from the bag, Auto Buy Food is optional and off | Bought and ate live. Whether hunger 0 stops healing is not confirmed |
| Auto Raid | Unchanged, gains from the new attach default | Disciplinary Pit: 17,143 XP in 132 s, health rose to full |
| Boss Farm | Gate positions fixed, Mei Mei and Maki added | Choso only |
| Auto Parry, Combo Breaker | Unchanged this round | See the numbers below |
| Escort jobs | Leg planning rewritten | One finished and paid, a 1.2 km one was closing in steadily |
| Clan work | New | A delivery done by hand. The automatic version hasn't run a full job yet |
| Insta-Kill, ESP, minigames, guards | Not touched this round | No errors in the log, not tested one by one |

## Bugs worth remembering

- `ipairs({ maybeNil, ... })` stops at the first missing entry. That hid every mission prompt in places without a `Doors` folder. Use `present(...)`.
- The server ignores a talk sent right after a teleport. Wait 0.6 s.
- A model that isn't streamed in reports the map origin as its position.
- Aina talks at shrines when there's news. Her scene only ends by standing up.
- `NegativityState` also lists mission places. Check `Site == "overworld"`.
- After arriving at a shop, wait about 1.5 s before buying, or it answers "far".
- If health stops moving completely, check the connection first. A dropped client keeps running the hub on frozen data.
- `GetPartBoundsInRadius` skips some NPCs, Kagemura among them. Get his `StandingTalk` prompt from the model tagged `BM_Vendor`.
- The farm closes every open dialogue. Talks that run in the game's own window need `Side.holdDialogue`.
- The menu request is refused with `fighting` while anything still chases us. Go to Jujutsu High (-1420, 65, 815) and wait about 25 s.
- The boss arena is on the `Out` side of a mist gate. The fight only starts when you enter from the other side.

## Auto Parry numbers

Raids on 2026-12-23, build before the last three fixes: 97 attacks defended, 38 hits taken. 10 of those hits came while already stunned or guard broken.

- A block is active 57 ms after the press (median of about 1,800).
- 56% of 298 parries landed in the first 0.1 s, the Perfect window.
- 4 hits after 217 enemy feints.
- Our biggest leak is getting our own punches parried: 153 stuns, against 59 from being hit.

## Changed but not properly tested live

1. Batto Draw danger area: 11 studs behind the start, 19 wide. Never tried in game.
2. Sprint slash locks on when `Face` names us. About one minute of raid time.
3. Burst when stunned with another hit coming. About one minute of raid time.
4. Burst right after a guard break. Not seen firing yet.
5. The farm no longer spends Burst as an attack.
6. Insta-Kill skips a target after three refusals.
7. The Combo Breaker and auto face toggles haven't been checked visually.

## What to do next, in order

1. Clan work: watch the other kinds live (curse, track, post, scouts, collect, fetch, missing, find). Only a delivery was seen.
2. v3.8 keeps hitting one enemy until it's down. Measure whether group fights really end sooner.
3. Threads (missing people) pay 0.8 of a level and aren't automated yet.
4. World bosses with Boss Farm: Naoya 42, Hanami 45, Jogo 50, Toji 50, Mei Mei 50, Maki 50, Yuta 55. Then Ogi in the Ton Room.
5. Reroll Farm: see "Resume here" at the top.
6. Curse Points: 73 unspent on the test character. Clean Read (+40% parry window, 1 point) is the best buy. **Nothing bought, needs the owner's yes.**
7. Auto Parry checks with numbers: standing, strafing, sprinting, back turned, projectiles, several enemies, high ping.

If the game has updated since, compare a new dump first.

## How to test

- Build, test and copy a dev version: `bash tests/tools/dev.sh`. It writes `cal_dev.lua` to the executor workspace and reloads itself after a teleport.
- Copy `tests/live_*.lua` to the executor workspace before using them. `live_swap.lua` goes there as `cal_swap.lua`.
- Farm test with a log: `_G.CalSide = { autoClanQuests = true, autoPhoneJobs = true }`, then `live_side.lua`. It writes `cal_side_log.txt`. `live_features.lua` runs travel, grounds, bounties and bosses in turn.
- Reroll Farm with a log: copy `live_side.lua` and `live_reroll.lua` to the executor workspace and run the second one.
- Record a raid: `_G.CalRaid = { arena = "Ton Room", save = "r1", minutes = 45 }`, then run `live_raid.lua`.
- Stand in front of an enemy without hitting back: `live_duel.lua`. Several styles in a row: `live_chain.lua`.
- Read recordings: `python tests/tools/cause.py r1` sorts hits by cause, `hits.py r1` shows what led to each one, `press.py` measures press delay and feints, `perfect.py` counts Perfect parries.
- The recordings (`calrec_*.txt`, 22 MB) are in the executor workspace, not in this repository.

## Things that cost us time

- A newly bought skill only works after a fresh join.
- Teleporting straight into the game place fails. Go to the start place 113191753203169, press a key, choose the slot, then PLAY.
- **The slot screen has Wipe buttons and Robux unlocks.** Click only the card itself (`Card2.TextButton` for slot 2).
- After losing a raid the hub starts a new one. Turn Auto Raid off to stop it.
- Never call the remotes listed in section 8 of `GAME_RESEARCH.md`.
- Never turn Auto Parry off near enemies in the open world.
