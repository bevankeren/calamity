-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillTree.Extensions.Defense
-- Decompile time: 2.57 ms

return {
    def_read = {
        {
            {
                Key = "deflect",
                Name = "Deflect",
                Text = "A parried projectile flies back where it came from.",
                Tags = {},
            },
            {
                Key = "weave",
                Name = "Weave",
                Text = "Your parries become dodges, and the attacker's stunned 25% longer.",
                Tags = {},
            },
            {Key = "flow", Name = "Flowing Parry", Text = "A parry gives your dash back.", Tags = {}},
        },
        {
            {
                Key = "read",
                Name = "Tell",
                Text = "After a parry, their next move's windup glows for you.",
                Tags = {},
                TextWith = {["def_read.weave"] = "After a dodge, their next move's windup glows for you."},
            },
            {
                Key = "punish",
                Name = "Punish",
                Text = "Your first blow after a parry can't be blocked.",
                Tags = {},
                TextWith = {["def_read.weave"] = "Your first blow after a dodge can't be blocked."},
            },
        },
    },
    def_guard = {
        {
            {
                Key = "line",
                Name = "Hold the Line",
                Text = "Block three hits in a row and the attacker staggers.",
                Tags = {},
            },
            {
                Key = "spikes",
                Name = "Spiked Guard",
                Text = "Hitting your guard hurts them a little.",
                Tags = {},
            },
            {
                Key = "hard",
                Name = "Hard Body",
                Text = "Grabs only do half damage if they catch you blocking.",
                Tags = {},
            },
        },
        {
            {
                Key = "shove",
                Name = "Shove",
                Text = "Attack while blocking to shove them back.",
                Tags = {},
            },
            {
                Key = "brace",
                Name = "Brace",
                Text = "If a hit would knock you back while blocking, you just slide back instead and keep your guard up.",
                Tags = {},
            },
        },
    },
    def_slip = {
        {
            {
                Key = "rebound",
                Name = "Rebound",
                Text = "A perfect dodge gives your dash back.",
                Tags = {},
            },
            {
                Key = "side",
                Name = "Side Step",
                Text = "Shorter dashes that come back twice as fast.",
                Tags = {},
            },
            {
                Key = "air",
                Name = "Air Dash",
                Text = "Dashing in the air keeps you level, and you get one air dash even if it's on cooldown.",
                Tags = {},
            },
        },
        {
            {
                Key = "after",
                Name = "Afterimage",
                Text = "A perfect dodge leaves an afterimage they keep swinging at for a moment. Once every 6 s.",
                Tags = {},
            },
            {
                Key = "turn",
                Name = "Turnabout",
                Text = "A perfect dodge puts you behind them.",
                Tags = {},
            },
        },
    },
    def_counter = {
        {
            {
                Key = "throw",
                Name = "Counter Throw",
                Text = "Answer with a throw instead of kicks.",
                Tags = {"Grab"},
            },
            {
                Key = "long",
                Name = "Long Set",
                Text = "The stance lasts twice as long, but the counter does less damage.",
                Tags = {},
            },
            {
                Key = "manji",
                Name = "Manji",
                Text = "Counter with one kick to the face that slams them into the floor.",
                Tags = {"Slam"},
            },
        },
        {
            {Key = "ruin", Name = "Ruin", Text = "The last kick breaks their guard.", Tags = {}},
            {
                Key = "launch",
                Name = "Up and Away",
                Text = "The last kick launches them.",
                Tags = {"Launch"},
            },
        },
    },
    def_breath = {
        {
            {
                Key = "breather",
                Name = "Breather",
                Text = "Each dash brings back 10% of your posture.",
                Tags = {},
            },
            {
                Key = "catch",
                Name = "Catch Your Breath",
                Text = "Stand still for a second and your posture is full.",
                Tags = {},
            },
            {
                Key = "roar",
                Name = "Roar",
                Text = "When your posture fills back up, everyone close gets pushed away.",
                Tags = {},
            },
        },
    },
    def_kipup = {
        {
            {Key = "roll", Name = "Tech Roll", Text = "Roll any direction as you get up.", Tags = {}},
            {
                Key = "spring",
                Name = "Spring Kick",
                Text = "Get up with a kick that launches whoever's over you.",
                Tags = {"Launch"},
            },
            {
                Key = "dead",
                Name = "Play Dead",
                Text = "Stay down for up to 12 s, taking half damage while you're down.",
                Tags = {},
            },
        },
    },
    def_perfect = {
        {
            {
                Key = "flash",
                Name = "Spark",
                Energy = true,
                Text = "After a Perfect parry, your next blow within 1.5 s has a 30% chance to be a Black Flash. Once every 12 s.",
                Tags = {},
            },
            {
                Key = "slow",
                Name = "Still Water",
                Text = "After a Perfect parry, every enemy within 20 studs moves at about a third speed for 1.6 s.",
                Tags = {},
            },
            {
                Key = "chain",
                Name = "Chain Read",
                Text = "A Perfect parry makes your next parry window twice as long.",
                Tags = {},
            },
        },
    },
    def_burst = {
        {
            {
                Key = "refund",
                Name = "Second Burst",
                Text = "Hit nobody and half the cooldown comes back.",
                Was = 2,
                Tags = {},
            },
            {Key = "rise", Name = "Rising Burst", Text = "You go up with it, out of reach.", Tags = {}},
            {
                Key = "guard",
                Name = "Guard Burst",
                Text = "Works while blocking too, not just when stunned.",
                Tags = {},
            },
        },
        {
            {
                Key = "expel",
                Name = "Expulsion",
                Text = "Burst also clears bad effects off you, like bleeding, burning and poison.",
                Tags = {},
            },
            {
                Key = "wide",
                Name = "Shockwave",
                Text = "Twice as wide, and it knocks them down.",
                Was = 1,
                Tags = {"Slam"},
            },
        },
    },
    def_ghost = {
        {
            {
                Key = "flicker",
                Name = "Flicker",
                Text = "Each dash leaves you unseen for half a second. In a fight, once every 3 s.",
                Tags = {},
            },
            {Key = "phase", Name = "Phase", Text = "Your dash passes through people.", Tags = {}},
            {
                Key = "drift",
                Name = "Drift",
                Text = "You keep your dash speed coming out of it and slow down into a run instead of stopping.",
                Tags = {},
            },
        },
    },
    def_unbroken = {
        {
            {
                Key = "never",
                Name = "Never Broken",
                Text = "Once per fight, the first time your guard would break, it holds.",
                Tags = {},
            },
            {
                Key = "revenge",
                Name = "Revenge",
                Text = "When your guard breaks, your next blow breaks theirs.",
                Tags = {},
            },
            {
                Key = "stone",
                Name = "Stone Skin",
                Text = "You take less damage while your guard's broken.",
                Tags = {},
            },
        },
    },
    def_skin = {
        {
            {Key = "ward", Name = "Ward", Text = "Techniques deal less damage to you.", Tags = {}},
            {
                Key = "tough",
                Name = "Toughness",
                Text = "Physical blows deal less damage to you.",
                Tags = {},
            },
            {
                Key = "clean",
                Name = "Clean Blood",
                Text = "Bleed, burn and poison last half as long on you.",
                Tags = {},
            },
        },
    },
}