-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillTree.Extensions.Technique
-- Decompile time: 18.94 ms

return {
    lim_red = {
        {
            {
                Key = "palm",
                Name = "Point Blank",
                Text = "Fire Red at someone within about 8 studs and it breaks their guard and throws them twice as far.",
                Tags = {},
            },
            {
                Key = "bounce",
                Name = "Homing Red",
                Text = "Aim it up and the orb arcs over whoever's in front of you and hits them in the back.",
                Tags = {},
            },
        },
        {
            {
                Key = "repel",
                Name = "Repulsion",
                Text = "The burst also throws back everyone near the person it hits, and knocks projectiles out of the air on the way.",
                Tags = {},
            },
            {
                Key = "through",
                Name = "Red Through Blue",
                Text = "Shoot Red into your own Lapse Blue and you get a small Purple.",
                Tags = {},
                Needs = {"lim_blue"},
            },
            {
                Key = "chant",
                Name = "Incantation",
                Text = "Hold the key to chant \"Phase. Paramita. Pillar of Light.\" (about 1.5 s, you can't move). That Red hits 60% harder and goes through guards. Get hit mid-chant and it fizzles, but you get half the cursed energy back.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Red",
            Text = "Every Red is the max burst now. It's about 1.6x bigger, hits harder, and pins whoever it hits to the nearest wall (within 30 studs).",
            Tags = {},
        },
    },
    lim_blue = {
        {
            {
                Key = "anchor",
                Name = "Anchor",
                Text = "Pull a spot and it stays there for 4 s: anyone who comes near it gets yanked right to you (once each).",
                Tags = {},
            },
            {
                Key = "pair",
                Name = "Pair",
                Text = "Pull someone, then press again on someone else within 1.5 s. The second one gets yanked to you too, straight into the first.",
                Tags = {},
            },
        },
        {
            {
                Key = "crush",
                Name = "Crush Point",
                Text = "Everyone the pull catches gets smashed together and into the ground.",
                Tags = {"Slam"},
            },
            {
                Key = "debris",
                Name = "Debris Storm",
                Text = "Rocks, branches and loose props get pulled in too and pile up on whoever it caught. Each piece hits, and they're stuck for a moment.",
                Tags = {},
            },
            {
                Key = "fist",
                Name = "Blue on the Fist",
                Text = "Your heavy punch (R) has a small Blue on it that pulls them back in for the next hit. Land a Black Flash with it and it pulls in everyone nearby.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Blue",
            Text = "Hold the key to charge up the giant orb. It follows your aim and sucks in everyone and everything loose within about 30 studs, rips up the ground, eats projectiles, and breaks every guard when it collapses. The orb costs 25 more cursed energy and has a longer cooldown.",
            Tags = {},
        },
    },
    lim_teleport = {
        {
            {
                Key = "double",
                Name = "Double Fold",
                Text = "Press again within a second to blink again, any direction.",
                Tags = {},
            },
            {
                Key = "behind",
                Name = "Fold Behind",
                Text = "Blink at someone close and you end up behind them, facing them.",
                Tags = {},
            },
            {
                Key = "far",
                Name = "Long Fold",
                Text = "Hold to place a mark, let go and you get there a moment later. Up to 180 studs in a fight, about 500 out of one if you can see it.",
                Tags = {},
            },
        },
        {
            {
                Key = "gust",
                Name = "Displacement",
                Text = "Anyone near where you leave or where you land gets thrown.",
                Tags = {},
            },
            {
                Key = "carry",
                Name = "Carry",
                Text = "Whoever you're holding comes with you. Out of a fight, party members standing right next to you come too.",
                Tags = {"Grab"},
            },
            {
                Key = "still",
                Name = "Fold Guard",
                Text = "For half a second after you land you take less damage and can't be knocked back.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Teleport",
            Text = "Three charges that refill on their own, and every blink goes twice as far.",
            Tags = {},
        },
    },
    lim_purple = {
        {
            {
                Key = "quick",
                Name = "Quick Draw",
                Was = 2,
                Text = "Bringing Red and Blue together takes half as long.",
                Tags = {},
            },
            {
                Key = "steady",
                Name = "Steady Hands",
                Text = "Hits, stuns and grabs can't interrupt the cast anymore.",
                Tags = {},
            },
            {
                Key = "omni",
                Name = "Omnidirectional",
                Text = "Press again while it forms and it goes off right there as one huge sphere instead of flying.",
                Tags = {},
            },
        },
        {
            {
                Key = "mass",
                Name = "Imaginary Mass",
                Text = "It drags in anyone within about 12 studs of its path as it goes.",
                Tags = {},
            },
            {
                Key = "erase",
                Name = "Erasure",
                Text = "If the edge clips someone, they lose that limb even if they survive.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Purple (200%)",
            Text = "You say the full incantation as you cast (\"Nine Ropes. Polarized Light. Crow and Declaration. Between Front and Back.\"). It's twice as big and goes twice as far.",
            Tags = {},
        },
    },
    lim_infinity = {
        M = {
            Key = "m",
            Name = "Maximum Output: Infinity",
            Text = "Infinity stops being a thin coat and becomes a barrier. Hits, bodies and projectiles stop at arm's length and never touch you. It also grows to about 14 studs and shoves everyone out, and anyone it shoves into a wall gets pinned there.",
            Tags = {},
        },
    },
    shr_dismantle = {
        {
            {
                Key = "barrage",
                Name = "Barrage",
                Text = "Hold the key to keep cutting, up to 4 slashes. The first is a full cut, then three light ones (15%, 10% and 5% of it) that cost less to match.",
                Tags = {},
            },
            {Key = "unseen", Name = "Unseen", Text = "No trail and no sound until it lands.", Tags = {}},
        },
        {
            {
                Key = "wound",
                Name = "Open Wound",
                Text = "Everyone it cuts starts bleeding (one wound each).",
                Tags = {"Bleed"},
            },
            {
                Key = "sever",
                Name = "Sever",
                Text = "Cutting someone who's Exposed will probably take a limb off, no matter your output.",
                Tags = {},
            },
            {
                Key = "through",
                Name = "Cut Through",
                Text = "Blocks and parries don't stop it. It cuts the first person and keeps going into whoever's behind them.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Dismantle",
            Text = "Every Dismantle is the giant cut now. It's 1.5x as long, hits harder, goes through walls and splits any tree or breakable thing in its way.",
            Tags = {},
        },
    },
    shr_web = {
        {
            {
                Key = "split",
                Name = "Split Strands",
                Text = "Press again while it flies and every strand splits in two.",
                Tags = {},
            },
            {
                Key = "wall",
                Name = "Wide Weave",
                Text = "The web is twice as wide and cuts down any projectile that runs into it.",
                Tags = {},
            },
            {
                Key = "cage",
                Name = "Cage",
                Text = "Hold the key to throw the web in a ring around you instead, cutting everyone within about 10 studs.",
                Tags = {},
            },
        },
        {
            {
                Key = "snare",
                Name = "Snare",
                Text = "Anyone hit by 3 or more strands gets stuck in place for a second.",
                Tags = {},
            },
            {
                Key = "linger",
                Name = "Lingering Web",
                Text = "The web stays where it stops for 3 s. Walking into it cuts.",
                Tags = {"Bleed"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Web Dismantle",
            Text = "1.5x the strands, each one twice as big, and it goes through walls.",
            Tags = {},
        },
    },
    shr_cleave = {
        {
            {
                Key = "long",
                Name = "Long Blitz",
                Text = "Goes twice as far and through everyone in the way.",
                Tags = {},
            },
            {
                Key = "back",
                Name = "Return",
                Text = "After you blitz through, you spin around and blitz straight back. The trip back cuts them again at a quarter strength.",
                Tags = {},
            },
            {
                Key = "spider",
                Name = "Spiderweb",
                Text = "Hold the key to put your palm on the floor. The ground around you gets cut up in a web out to about 16 studs and bursts. Anyone standing on it gets cut and knocked down, but anyone in the air is fine.",
                Tags = {"Slam"},
            },
        },
        {
            {
                Key = "ruin",
                Name = "Ruin",
                Text = "The last cut breaks their guard and leaves them Exposed.",
                Tags = {},
            },
            {
                Key = "fist",
                Name = "Cleaving Fist",
                Text = "Your punches cut too. Every hit you land slices, and your heavy punch (R) hits them with a whole Cleave at a quarter strength.",
                Tags = {"Bleed"},
            },
            {
                Key = "combo",
                Name = "Dismantle and Cleave",
                Text = "Land a Dismantle within 2 s of a Cleave and both hit again at a quarter strength.",
                Tags = {},
                Needs = {"shr_dismantle"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Cleave",
            Text = "The cut scales to whoever it hits. Curses and curse users under a quarter health just die (not bosses), and everyone else loses a big chunk of health, cursed energy guard or not (players 5% max).",
            Tags = {},
        },
    },
    shr_fuga = {
        Tags = {"Burn"},
        {
            {Key = "quick", Name = "Quick Loose", Text = "Draws in half the time.", Tags = {}},
            {Key = "swift", Name = "Swift Arrow", Text = "The arrow flies twice as fast.", Tags = {}},
        },
        {
            {
                Key = "storm",
                Name = "Firestorm",
                Text = "The ground where it lands burns for 10 s, and nobody burning in it can heal.",
                Tags = {"Burn"},
            },
            {
                Key = "vacuum",
                Name = "Implosion",
                Text = "The vacuum hits first and pulls everyone nearby into the middle before it blows.",
                Tags = {},
            },
            {
                Key = "open",
                Name = "Open",
                Text = "Fire it inside your own Malevolent Shrine and the blast fills the whole domain.",
                Tags = {"Burn"},
                Needs = {"art_domain"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Fuga",
            Text = "25% bigger, and the fires burn twice as long.",
            Tags = {"Burn"},
        },
    },
    shr_wcs = {
        M = {
            Key = "m",
            Name = "Maximum Output: World-Cutting Slash",
            Text = "Just the hand sign, no chant. Casts in about half the time and reaches twice as far.",
            Tags = {},
        },
    },
    dis_blast = {
        Tags = {"Burn"},
        {
            {
                Key = "ignite",
                Name = "Ignition",
                Text = "Hold the key while aiming at someone and a little volcano pops up under them. It rumbles for 0.6 s, then erupts, launching them and setting them on fire.",
                Tags = {"Launch", "Burn"},
            },
            {
                Key = "trail",
                Name = "Fire Trail",
                Text = "The ground it flies over burns for 6 s.",
                Tags = {"Burn"},
            },
        },
        {
            {
                Key = "flash",
                Name = "Flashpoint",
                Text = "Hit someone who's already burning and they explode, hitting everyone around them.",
                Tags = {"Burn"},
            },
            {
                Key = "smoke",
                Name = "Smokescreen",
                Text = "The blast leaves smoke behind. Nobody can lock onto you while you're in it.",
                Tags = {},
            },
            {
                Key = "kindle",
                Name = "Kindling",
                Text = "Every Fire Blast that lands takes 2 s off Heated Burst.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Fire Blast",
            Text = "Fire Blast burns purple now. It's bigger, hits harder and the burn lasts longer.",
            Tags = {"Burn"},
        },
    },
    dis_burst = {
        Tags = {"Burn"},
        {
            {
                Key = "spread",
                Name = "Flare-up",
                Was = 2,
                Text = "The burst spreads to anyone close by.",
                Tags = {"Burn"},
            },
            {
                Key = "daze",
                Name = "Cinder",
                Was = 2,
                Text = "They can't use their technique for 3 s. It won't work on the same person again for 12 s.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Heated Burst",
            Text = "The burst turns purple and twice as big, and the headache lasts twice as long.",
            Tags = {"Burn"},
        },
    },
    dis_insects = {
        {
            {
                Key = "hunt",
                Name = "Hunting Swarm",
                Text = "The insects chase whoever you're looking at, even around corners.",
                Tags = {},
            },
            {
                Key = "linger",
                Name = "Lingering Swarm",
                Text = "Insects that miss hang around for 5 s and dive at anyone who gets close.",
                Tags = {},
            },
        },
        {
            {
                Key = "screech",
                Name = "Screech",
                Text = "Their screech staggers anyone they reach before they blow up.",
                Tags = {},
            },
            {
                Key = "sting",
                Name = "Stinger",
                Text = "Their sting sets people on fire before they blow up.",
                Tags = {"Burn"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Ember Insects",
            Text = "Twice as many insects, and each one explodes on its own.",
            Tags = {},
        },
    },
    dis_meteor = {
        M = {
            Key = "m",
            Name = "Maximum Output: Meteor",
            Text = "Twice as big, and it sticks around for 30 s after landing as a burning rock you can climb or hide behind.",
            Tags = {},
        },
    },
    dis_hail = {
        {
            {
                Key = "aim",
                Name = "Aimed Hail",
                Text = "Half of each volley (5 bombs max) drops on whoever you're looking at.",
                Tags = {},
            },
            {
                Key = "twin",
                Name = "Twin Cones",
                Text = "Press again within a second to drop a second cone that fires half as many bombs. A wall of fire runs between the two.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Volcanic Hail",
            Text = "The cone's twice as big and drops twice as many bombs.",
            Tags = {},
        },
    },
    bw_swap = {
        {
            {Key = "rapid", Name = "Rapid Clap", Text = "Two charges.", Tags = {}},
            {Key = "far", Name = "Long Clap", Text = "Twice the reach.", Tags = {}},
            {
                Key = "slap",
                Name = "Slap Clap",
                Text = "Press Swap right as a hit comes in (0.3 s window, like a parry) and slapping their hand counts as your clap. You swap with whoever you're looking at, who lands in front of the swing, or with the attacker, ending up behind them.",
                Tags = {},
            },
        },
        {
            {
                Key = "steal",
                Name = "Stolen Momentum",
                Text = "You take their momentum, so they're left standing still for a moment.",
                Tags = {},
            },
            {
                Key = "strike",
                Name = "Swap Strike",
                Text = "Your next blow within 1 s of a swap can't be blocked.",
                Tags = {},
            },
            {
                Key = "throw",
                Name = "Anything Thrown",
                Text = "Swap with any projectile you've thrown, not just stones.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Swap",
            Text = "Twice the reach. Clap again within 1 s to add a third target, and all three swap at once.",
            Tags = {},
        },
    },
    bw_revised = {
        {
            {
                Key = "vow",
                Name = "The Vow",
                Text = "Hold the strike instead for two swaps at twice Swap's reach. Each one moves a group: you and up to two party members swap with the same number of targets or stones.",
                Tags = {},
            },
            {
                Key = "rattle",
                Name = "Long Rattle",
                Text = "The rattle lasts 2 s, up to 8 swaps.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Revised",
            Text = "No limit. For the whole rattle, every click on a valid target is a swap.",
            Tags = {},
        },
    },
    inv_invert = {
        {
            {
                Key = "quick",
                Name = "Quick Toggle",
                Text = "Switching it on and off is instant and cheap.",
                Tags = {},
            },
            {Key = "steady", Name = "Steady", Text = "Keeping it on is free.", Tags = {}},
            {Key = "pulse", Name = "Pulse", Text = "Double-tap for a cheap 1.5 s window.", Tags = {}},
        },
        {
            {
                Key = "mirror",
                Name = "Mirror",
                Text = "When you flip a heavy hit to light, the attacker takes a bit of the damage back.",
                Tags = {},
            },
            {
                Key = "overturn",
                Name = "Overturn",
                Text = "Heavy hits you flip to light can't stun you or knock you down either.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Total Inversion",
            Text = "Hold the key as you turn it on. For 5 s it flips anything, even a domain's sure-hit, something as complicated as Limitless, or hits that are normally too heavy. Costs a full Zone.",
            Tags = {},
        },
    },
    ced_blast = {
        {
            {
                Key = "rapid",
                Name = "Burst Fire",
                Text = "Tapping fires three shots in a row. The second and third are light, and only the first gets your compression.",
                Tags = {},
            },
            {
                Key = "seek",
                Name = "Seeker",
                Was = 2,
                Text = "Tapped shots curve toward the nearest enemy.",
                Tags = {},
            },
        },
        {
            {
                Key = "recoil",
                Name = "Recoil",
                Text = "Hold back while the beam fires and it launches you backward.",
                Tags = {},
            },
            {
                Key = "burnout",
                Name = "Burnout",
                Text = "Anyone the beam hits can't charge cursed energy for 3 s.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Blast",
            Text = "The beam's twice as big and doesn't fire on its own at full charge anymore. Keep holding and it keeps growing up to a max size and hits a little harder.",
            Tags = {},
        },
    },
    ced_compress = {
        {
            {Key = "walk", Name = "Pocket", Text = "You can compress while you walk.", Tags = {}},
            {Key = "bank", Name = "Bank", Text = "Hold up to two compressed Blasts.", Tags = {}},
            {
                Key = "flash",
                Name = "Flash Compress",
                Text = "Compressing goes twice as fast.",
                Tags = {},
            },
        },
        {
            {
                Key = "white",
                Name = "Pure White",
                Text = "A fully compressed Blast breaks guards and explodes where it lands.",
                Tags = {},
            },
            {
                Key = "any",
                Name = "Pressure",
                Text = "The compression also goes into your next punch combo, so every hit bursts.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Compress",
            Text = "You can compress past pure white now. A full compression hits 40% harder than pure white.",
            Tags = {},
        },
    },
    ced_split = {
        {
            {
                Key = "cluster",
                Name = "Cluster",
                Text = "Each beam bursts into three small blasts where it lands.",
                Tags = {},
            },
            {
                Key = "sharp",
                Name = "Sharp Turns",
                Text = "The beams turn way tighter, around corners and cover.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Split",
            Text = "Twice the beams at 25% less damage each, and the held rain covers twice the area.",
            Tags = {},
        },
    },
    ced_sweep = {
        M = {
            Key = "m",
            Name = "Maximum Output: Sweep",
            Text = "Twice as deep, and the arc goes up to 120 degrees.",
            Tags = {},
        },
    },
    bld_meteorite = {
        Tags = {"Bleed"},
        {
            {
                Key = "heavy",
                Name = "Hardened",
                Text = "Shards hit harder, and 3 in a row break a guard.",
                Tags = {},
            },
            {
                Key = "steer",
                Name = "Steered Shots",
                Text = "Shards curve toward wherever you're aiming mid-flight.",
                Tags = {},
            },
        },
        {
            {
                Key = "splinter",
                Name = "Splinter",
                Text = "Shards burst into smaller ones where they hit.",
                Tags = {"Bleed"},
            },
            {
                Key = "home",
                Name = "Blood Return",
                Text = "Shards that miss come back to you as blood.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Blood Meteorite",
            Text = "Twice the shards, and they're bigger and faster.",
            Tags = {"Bleed"},
        },
    },
    bld_scale = {
        {
            {
                Key = "pulse",
                Name = "Pulse",
                Text = "While it's on, your dashes go further and recharge faster.",
                Tags = {},
            },
            {
                Key = "slow",
                Name = "Steady Pulse",
                Text = "Stays on until you turn it off, and burns blood half as fast.",
                Tags = {},
            },
        },
        {
            {Key = "thick", Name = "Thick Blood", Text = "You don't bleed while it's on.", Tags = {}},
            {
                Key = "armour",
                Name = "Blood Armour",
                Text = "Your blood hardens on your skin, so the first hit you take while it's on does nothing.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Stack",
            Text = "Flowing Red Scale: Stack. Double the boost, and red scales creep over your skin.",
            Tags = {},
        },
    },
    bld_slicing = {
        Tags = {"Bleed"},
        {
            {
                Key = "twin",
                Name = "Twin Streams",
                Text = "You sweep with both hands for two streams that cross.",
                Tags = {"Bleed"},
            },
            {
                Key = "disc",
                Name = "Disc First",
                Text = "The disc goes out first, faster, and comes back to you.",
                Tags = {},
            },
        },
        {
            {
                Key = "deep",
                Name = "Deep Cut",
                Text = "Doubles any bleeding they already had.",
                Tags = {"Bleed"},
            },
            {
                Key = "saw",
                Name = "Saw Trap",
                Text = "The disc stops where it lands and keeps sawing for 3 s.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Slicing Exorcism",
            Text = "The stream goes twice as far, the disc is twice as big, and both cut through walls.",
            Tags = {"Bleed"},
        },
    },
    bld_piercing = {
        {
            {
                Key = "hold",
                Name = "Hold the Line",
                Text = "Keep the line going as long as your blood holds out, and sweep it around.",
                Tags = {},
            },
            {
                Key = "split",
                Name = "Fork",
                Text = "Splits into five lines at the end of its range.",
                Tags = {},
            },
        },
        {
            {
                Key = "converge",
                Name = "Convergence",
                Text = "Hold it longer before letting go and it breaks guards and takes a limb every time. A healthy player keeps theirs about half the time.",
                Tags = {},
            },
            {
                Key = "tether",
                Name = "Blood Tether",
                Text = "For 2 s after it hits someone, press again to yank them over to you.",
                Tags = {},
            },
            {
                Key = "twin",
                Name = "Twin Convergence",
                Text = "With Flowing Red Scale on it fires twice. The second shot goes wherever you're aiming by then.",
                Tags = {},
                Needs = {"bld_scale"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Piercing Blood",
            Text = "It goes the speed of sound, so it hits the moment you fire, and it's twice as long and goes through walls.",
            Tags = {},
        },
    },
    bld_supernova = {
        Tags = {"Poison"},
        {
            {
                Key = "delay",
                Name = "Held Nova",
                Text = "Keep holding through the brace and the orbs stay around you. Let go within 5 s to pop them.",
                Tags = {},
            },
            {Key = "walk", Name = "Walking Nova", Text = "You can walk while you brace.", Tags = {}},
        },
        {
            {
                Key = "toxic",
                Name = "Contagion",
                Text = "The poison spreads to anyone they touch.",
                Tags = {"Poison"},
            },
            {
                Key = "drink",
                Name = "Haemostasis",
                Text = "Every needle that lands gives you some blood back.",
                Tags = {},
            },
            {
                Key = "star",
                Name = "Blood Star",
                Text = "Needles stuck in the ground burst again 2 s later.",
                Tags = {"Poison"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Wing King",
            Text = "Four wasp wings of blood come out of your back while you brace. The orbs fly to whoever you're aiming at, surround them and burst from every side with twice the needles, so blocking doesn't help.",
            Tags = {"Poison"},
        },
    },
    bld_binding = {
        {
            {
                Key = "wide",
                Name = "Wide Net",
                Text = "The net covers about twice the area and holds everyone under it.",
                Tags = {},
            },
            {
                Key = "barb",
                Name = "Barbed",
                Text = "The net cuts them while they're stuck.",
                Tags = {"Bleed"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Crimson Binding",
            Text = "Twice the area, and they're held twice as long (players still 2 s).",
            Tags = {},
        },
    },
    prj_rush = {
        {
            {
                Key = "ghost",
                Name = "Afterimages",
                Text = "Every speed-up leaves an afterimage behind that hits whoever's there.",
                Tags = {},
            },
            {
                Key = "boom",
                Name = "Sonic Boom",
                Text = "At full speed you knock down anyone you run past.",
                Tags = {},
            },
        },
        {
            {
                Key = "shatter",
                Name = "Shatter",
                Text = "When the glass breaks, the shards cut anyone nearby.",
                Tags = {"Bleed"},
            },
            {
                Key = "carry",
                Name = "Momentum",
                Text = "Each speed-up makes your next Frame Barrage faster to cast.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Frame Rush",
            Text = "Two more speed-ups (7 total, nothing in the game's faster), and the plan drawings turn blue.",
            Tags = {},
        },
    },
    prj_barrage = {
        {
            {
                Key = "travel",
                Name = "Traveling",
                Text = "You drag them along while you're hitting them.",
                Tags = {},
            },
            {
                Key = "fast",
                Name = "Fast Forward",
                Text = "The barrage lands all its hits 1.5x faster.",
                Tags = {},
            },
        },
        {
            {
                Key = "up",
                Name = "Shatter Up",
                Text = "The glass breaks upward and launches them.",
                Tags = {"Launch"},
            },
            {
                Key = "throw",
                Name = "Far Throw",
                Text = "The last hit sends them twice as far.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Frame Barrage",
            Text = "The last hit does 70% more damage, and the breaking glass cuts anyone nearby.",
            Tags = {"Bleed"},
        },
    },
    prj_air = {
        {
            {
                Key = "path",
                Name = "Frame Path",
                Text = "As you punch you move through each pane as it bursts, leaving an afterimage in every one, and you come out at the last frame.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Air Frames",
            Text = "Six panes instead of four, and each burst throws them further.",
            Tags = {},
        },
    },
    prj_ring = {
        M = {
            Key = "m",
            Name = "Maximum Output: Afterimage Ring",
            Text = "Eight copies instead of five, and the last hit does 70% more.",
            Tags = {},
        },
    },
    ts_dogs = {
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and the dogs come out and stay, flanking and biting, until they die or you press the key again. Summoning them costs cursed energy and keeping them out drains a bit every second.",
                Tags = {},
            },
            {
                Key = "track",
                Name = "Tracker",
                Text = "The dogs sniff out anyone hiding near you and mark them.",
                Tags = {},
            },
        },
        {
            {
                Key = "bite",
                Name = "Shadow Bite",
                Text = "Their bites make people bleed.",
                Tags = {"Bleed"},
            },
            {
                Key = "flank",
                Name = "Flank",
                Text = "The dogs come in from both sides at once, so blocking only stops one of them.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Divine Dogs",
            Text = "Twice as big and twice as tough. They hit 40% harder and their bites knock people down.",
            Tags = {},
        },
    },
    ts_rabbits = {
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and six rabbits stay out, kicking and clinging onto anyone nearby, until they die or you press the key again.",
                Tags = {},
            },
            {
                Key = "blind",
                Name = "Swarm",
                Text = "The rabbits pile onto whoever you're facing and blind them for 3 s.",
                Tags = {},
            },
            {
                Key = "cover",
                Name = "Cover",
                Text = "Projectiles and beams that go into the swarm just get swallowed up.",
                Tags = {},
            },
        },
        {
            {
                Key = "ambush",
                Name = "Ambush",
                Text = "Your first hit coming out of it can't be blocked.",
                Tags = {},
            },
            {
                Key = "long",
                Name = "Long Swarm",
                Text = "The escape lasts twice as long, and the rabbits hang on about 1.5x as long.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Rabbit Escape",
            Text = "Eight rabbits instead of six, all over the place around you.",
            Tags = {},
        },
    },
    ts_serpent = {
        Tags = {"Grab"},
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and it stays out, hiding under you. It grabs anyone who steps on the spot you mark.",
                Tags = {},
            },
            {
                Key = "hold",
                Name = "Constrictor",
                Text = "It keeps them in its jaws for 3 s instead of letting go right away.",
                Tags = {"Grab"},
            },
            {
                Key = "line",
                Name = "Burrower",
                Text = "It comes up under everyone in a line toward where you're looking.",
                Tags = {},
            },
        },
        {
            {
                Key = "swallow",
                Name = "Swallow",
                Text = "It drags them underground for 2 s and spits them out somewhere far off.",
                Tags = {},
            },
            {Key = "venom", Name = "Venom Fangs", Text = "Its bite poisons them.", Tags = {"Poison"}},
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Great Serpent",
            Text = "It comes up twice as big, bites 30% harder and catches two at once.",
            Tags = {"Grab"},
        },
    },
    ts_elephant = {
        Tags = {"Slam"},
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and it stays out, stomping and spraying water, until it dies or you press the key again.",
                Tags = {},
            },
            {
                Key = "splash",
                Name = "Big Splash",
                Text = "Its landing soaks everyone nearby. Soaked people can't burn, and a Soaked Blood user's thrown blood falls apart.",
                Tags = {},
            },
            {
                Key = "quake",
                Name = "Aftershock",
                Was = 2,
                Text = "The landing knocks down everyone nearby.",
                Tags = {"Slam"},
            },
        },
        {
            {
                Key = "pool",
                Name = "Shadow Pool",
                Text = "The ground under it turns to shadow. Ten Shadows moves are free there for 6 s.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Max Elephant",
            Text = "Twice as big and heavy, and its landing hits a ring twice as wide.",
            Tags = {"Slam"},
        },
    },
    ts_nue = {
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and it flies above you, diving and zapping things on its own. Press G to ride it, but not in a fight.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Nue",
            Text = "Its lightning chains to anyone near whoever it hits, and it flies twice as fast while you ride it.",
            Tags = {},
        },
    },
    ts_toad = {
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and it sits on your shoulder, yanking you out of the way of hits about to land.",
                Tags = {},
            },
            {
                Key = "rescue",
                Name = "Rescue",
                Text = "The tongue can grab party members too and pull them out of trouble.",
                Tags = {},
            },
            {
                Key = "slam",
                Name = "Slam",
                Text = "If there's a wall nearby, the tongue smacks them into it before reeling them in.",
                Tags = {"Slam"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Toad",
            Text = "The tongue reaches twice as far and catches two at once.",
            Tags = {},
        },
    },
    ts_ox = {
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and it stays out, marking a red lane and charging down it over and over.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Piercing Ox",
            Text = "It runs twice as far and smashes through walls instead of stopping at them.",
            Tags = {},
        },
    },
    ts_mahoraga = {
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and he comes out fully and stays.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Mahoraga",
            Text = "His wheel spins twice as fast, so he adapts in half the time.",
            Tags = {},
        },
    },
    ts_deer = {
        {
            {
                Key = "full",
                Name = "Full Summoning",
                Extra = true,
                Text = "Hold the key and it stays out. Every 6 s it heals you and nearby party members a bit, and every 12 s its antlers cancel one technique aimed at you.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Round Deer",
            Text = "Its heal is half again as strong and reaches every party member near it.",
            Tags = {},
        },
    },
    ts_flood = {
        M = {
            Key = "m",
            Name = "Maximum Output: Flood",
            Text = "The beam is twice as long and twice as thick, and it knocks down whoever it hits.",
            Tags = {},
        },
    },
    ts_garden = {
        M = {
            Key = "m",
            Name = "Maximum Output: Chimera Shadow Garden",
            Text = "Twice as wide, with towers of shadow around the edge. Enemies inside get hit 25% more often, sometimes by two shikigami at once, and your jump and shadow fake recharge faster.",
            Tags = {},
        },
    },
    ts_swim = {
        {
            {
                Key = "deep",
                Name = "Deep Water",
                Text = "You can stay under twice as long (6 s at most in a fight), and it drains half as much cursed energy.",
                Tags = {},
            },
            {
                Key = "undertow",
                Name = "Undertow",
                Text = "Come up within 10 studs of an enemy and you come up right behind them, facing them.",
                Tags = {},
            },
        },
        {
            {
                Key = "geyser",
                Name = "Ink Geyser",
                Text = "Coming up bursts the shadow open: everyone within 7 studs is hit and thrown up.",
                Tags = {},
            },
            {
                Key = "lurk",
                Name = "Lurker",
                Text = "You move 35% faster under, and you can cross about a second of light before it throws you out.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Shadow Swim",
            Text = "The shadow spreads wider and darker around you as you move. Four more seconds under (not in a fight), 15% faster, and the first three hits after you come up all come out of the shadow.",
            Tags = {},
        },
    },
    csm_summon = {
        {
            {
                Key = "chosen",
                Name = "Favorite",
                Text = "Tapping sends out the last curse you picked instead of a random one.",
                Tags = {},
            },
            {
                Key = "horde",
                Name = "Horde",
                Text = "Each summon brings one of your weaker curses along too, at 30% strength. Four out at once max.",
                Tags = {},
            },
        },
        {
            {
                Key = "fuel",
                Name = "Uzumaki Fuel",
                Text = "Pull a curse back in to make your next technique move hit harder.",
                Tags = {},
            },
            {
                Key = "orders",
                Name = "One Target",
                Text = "Press again to send all your curses at whoever you're looking at.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Summon Curse",
            Text = "The portal's twice as wide, and your curses come out 25% stronger and tougher.",
            Tags = {},
        },
    },
    csm_uzumaki = {
        M = {
            Key = "m",
            Name = "Maximum Output: Uzumaki",
            Text = "The storm is a third bigger, hits 30% harder, throws them further and always breaks guards.",
            Tags = {},
        },
    },
    ext_crosses = {
        M = {
            Key = "m",
            Name = "Maximum Output: Crosses of Light",
            Text = "Seven crosses in two rows, and any that hits blinds them for a moment.",
            Tags = {},
        },
    },
    ext_flight = {
        {
            {Key = "glide", Name = "Glide", Text = "The flight goes twice as far.", Tags = {}},
            {
                Key = "dive",
                Name = "Dive",
                Text = "Dive straight down where you're looking and crash into anyone nearby.",
                Tags = {"Slam"},
            },
            {
                Key = "carry",
                Name = "Carry",
                Text = "Bring a party member along. They hang onto your hand and fly just below and behind you.",
                Tags = {},
            },
        },
        {
            {
                Key = "feathers",
                Name = "Second Wingbeat",
                Text = "Press it again right after you fly and your wings beat once more for a second flight, before the cooldown starts.",
                Tags = {},
            },
            {
                Key = "halo",
                Name = "Halo",
                Text = "Hold the key and you keep flying wherever you look, up to 6 seconds. It uses cursed energy, and a fight ends it.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Angelic Flight",
            Text = "You fly twice as far and twice as fast, and your wings and halo light up.",
            Tags = {},
        },
    },
    ext_ladder = {
        {
            {
                Key = "choir",
                Name = "Choir",
                Text = "The pillar follows where you're looking the whole time.",
                Tags = {},
            },
            {
                Key = "far",
                Name = "Far Call",
                Text = "You can call it down twice as far away.",
                Tags = {},
            },
        },
        {
            {
                Key = "purge",
                Name = "Purge",
                Text = "The pillar also breaks any domain or simple domain it touches.",
                Tags = {},
            },
            {
                Key = "rain",
                Name = "Rain of Crosses",
                Text = "Press Crosses of Light while it charges and the light comes down as a rain of crosses instead. Same damage, stabs everyone under it.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Jacob's Ladder",
            Text = "A huge circle of light with an array drawn in it opens in the sky, and the pillar comes down twice as wide. It seals cursed energy for longer too.",
            Tags = {},
        },
    },
    ext_judgement = {
        M = {
            Key = "m",
            Name = "Maximum Output: Judgement Cross",
            Text = "A cross twice as big, and it carries them twice as far.",
            Tags = {},
        },
    },
    ext_unseal = {
        M = {
            Key = "m",
            Name = "Maximum Output: Unseal",
            Text = "The light lasts twice as long, and barriers break the second you touch them, no holding needed.",
            Tags = {},
        },
    },
    rik_call = {
        {
            {
                Key = "guard",
                Name = "Guardian",
                Text = "She knocks away hits aimed at you more often (every 3 s at most against a player).",
                Tags = {},
            },
            {
                Key = "lift",
                Name = "Lift",
                Text = "While she's out, she carries you on your dash, so it goes twice as far.",
                Tags = {},
            },
        },
        {
            {
                Key = "love",
                Name = "Lash Out",
                Text = "If you take a big hit, she lashes out on her own.",
                Tags = {},
            },
            {
                Key = "leash",
                Name = "Leash",
                Text = "Press again to sic her on whoever you're looking at.",
                Tags = {},
            },
            {
                Key = "sack",
                Name = "Sack",
                Text = "If a party member's knocked nearby, she scoops them up in a sack of cursed energy and brings them to you.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Call Rika",
            Bond = 100,
            Text = "Hold Call Rika and she leaves your side to fight on her own. She punches whoever you're fighting, and Bite and Crush come from wherever she is. She can be hit and beaten out there, it drains your cursed energy, and she can't guard you while she's gone. Hold it again to bring her back. At your side, her hits do 30% more and nothing can knock her back.",
            Tags = {},
        },
    },
    rik_bite = {
        Tags = {"Bleed", "Grab"},
        {
            {
                Key = "frenzy",
                Name = "Frenzy",
                Text = "She bites two more times while shaking them.",
                Tags = {"Bleed"},
            },
            {
                Key = "feed",
                Name = "Fed",
                Text = "Each bite gives you a bit of cursed energy back.",
                Tags = {},
            },
        },
        {
            {Key = "deep", Name = "Deep Bite", Text = "The bleeding is twice as bad.", Tags = {"Bleed"}},
            {Key = "aim", Name = "Fling", Text = "She throws them where you're looking.", Tags = {}},
            {
                Key = "mimic",
                Name = "Mimicry",
                Text = "Needs Arsenal. If she bites a sorcerer she copies their technique. Its mark shows on your Arsenal slot, and your next Arsenal casts a weaker version of it, once.",
                Tags = {},
                Needs = {"rik_arsenal"},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Bite",
            Text = "She bites with her whole jaw. 40% harder, and it rips off whatever limb it catches.",
            Tags = {"Bleed"},
        },
    },
    rik_arsenal = {
        {
            {
                Key = "quick",
                Name = "Quick Draw",
                Text = "Swapping is instant, and your first swing after a swap hits harder.",
                Tags = {},
            },
            {
                Key = "spare",
                Name = "Spare Hand",
                Text = "She keeps a second tool ready and hands it to you when you parry.",
                Tags = {},
            },
        },
        {
            {
                Key = "cursed",
                Name = "Cursed Edge",
                Text = "Tools you get from her carry her cursed energy, so their hits count as technique damage.",
                Tags = {},
            },
            {
                Key = "hoard",
                Name = "Hoard",
                Text = "She holds fifteen, and you can draw two at once, one per hand.",
                Tags = {},
            },
            {
                Key = "mega",
                Name = "Megaphone",
                Text = "Hold Arsenal and she hands you Inumaki's megaphone. \"Don't move.\" freezes everyone in a cone in front of you who can hear it (players 1 s, NPCs 2 s, bosses barely). Each one you catch costs you some health.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Arsenal",
            Text = "Any tool you draw from her is coated in her cursed energy for 10 s. It hits 40% harder and breaks guards (once every 3 s).",
            Tags = {},
        },
    },
    rik_crush = {
        Tags = {"Grab", "Slam"},
        {
            {
                Key = "squeeze",
                Name = "Squeeze",
                Text = "She holds them as long as you hold the key, up to 3 s, and you can hit them meanwhile.",
                Tags = {"Grab"},
            },
            {
                Key = "both",
                Name = "Both Hands",
                Text = "She grabs two people, one in each hand.",
                Tags = {"Grab"},
            },
        },
        {
            {
                Key = "shatter",
                Name = "Shatter",
                Text = "Slamming them into the floor breaks the ground and hits everyone nearby.",
                Tags = {"Slam"},
            },
            {Key = "sure", Name = "No Escape", Text = "It can't be parried.", Tags = {}},
        },
        M = {
            Key = "m",
            Name = "Maximum Output: Rika Crush",
            Text = "40% harder, and any Grade 3 or weaker curse she crushes just gets torn apart.",
            Tags = {"Slam"},
        },
    },
    rik_purelove = {
        M = {
            Key = "m",
            Name = "Maximum Output: Pure Love",
            Text = "The beam from the night at Jujutsu Tech takes longer to gather, then comes out more than twice as wide, reaches further, hits 30% harder, pours longer and tears the ground open along its whole length.",
            Tags = {},
        },
    },
}