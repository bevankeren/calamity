-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillTree.Extensions.Restriction
-- Decompile time: 1.95 ms

return {
    hr_body = {
        {
            {
                Key = "heavy",
                Name = "Monster Strength",
                Text = "Your heavy hits break guards. On a player only your heavy (R) does, and a charged punch or the last hit of a combo wears the guard down by half.",
                Tags = {},
            },
            {
                Key = "bulwark",
                Name = "Bulwark",
                Text = "Light hits can't stun you (any M1 that isn't the last one in a combo). A player's still do, for half as long.",
                Tags = {},
            },
            {
                Key = "light",
                Name = "Featherweight",
                Text = "Higher air jumps, and you can kick off a wall next to you in the air (Space), even in a fight.",
                Tags = {},
            },
        },
        {
            {
                Key = "grip",
                Name = "Iron Grip",
                Text = "Your grabs can't be Burst out of.",
                Tags = {"Grab"},
            },
            {
                Key = "momentum",
                Name = "Momentum",
                Text = "Each hit in a combo does a bit more than the last one.",
                Tags = {},
            },
        },
    },
    hr_stride = {
        {
            {
                Key = "sprint",
                Name = "Sprinter",
                Text = "The longer you sprint, the faster you go.",
                Tags = {},
            },
            {
                Key = "wall",
                Name = "Wall Runner",
                Text = "Sprint along walls - in a fight too.",
                Tags = {},
            },
            {
                Key = "pounce",
                Name = "Pounce",
                Text = "From a sprint, leap at whoever you're looking at (G).",
                Tags = {},
            },
        },
        {
            {
                Key = "slide",
                Name = "Slide",
                Text = "Crouch while sprinting to slide under hits, in a fight too. The start of the slide dodges whatever's coming.",
                Tags = {},
            },
            {
                Key = "chase",
                Name = "Chase",
                Text = "When someone dashes away from you, you're faster for 2 s.",
                Tags = {},
            },
        },
    },
    hr_hide = {
        {
            {
                Key = "scar",
                Name = "Scar Tissue",
                Text = "Every hit you take makes the next one do a bit less, for 5 s.",
                Tags = {},
            },
            {
                Key = "shrug",
                Name = "Shrug",
                Text = "The first hit you take every 10 s does 25% less (15% if it's a player's).",
                Tags = {},
            },
            {Key = "root", Name = "Unmoved", Text = "Projectiles can't throw you.", Tags = {}},
        },
        {
            {Key = "spite", Name = "Spite", Text = "Under 30% health you hit harder.", Tags = {}},
            {
                Key = "numb",
                Name = "Numb",
                Text = "Bleed, burn and poison last half as long on you.",
                Tags = {},
            },
        },
    },
    hr_tools = {
        {
            {
                Key = "two",
                Name = "Two Tools",
                Text = "Carry a second tool and swap to it instantly (C). It comes out already drawn.",
                Tags = {},
            },
            {
                Key = "throw",
                Name = "Thrower",
                Text = "Throw your tool (C) and press again to pull it back. You fight bare-handed while it's out.",
                Tags = {},
            },
            {
                Key = "spear",
                Name = "Spear of Heaven",
                Text = "Cursed tool hits go through technique defenses like Infinity, Inverse, Curse Armour, or a technique knocking the hit away.",
                Tags = {},
            },
        },
        {
            {
                Key = "chain",
                Name = "Chain",
                Text = "Your tool's on a chain, so your swings reach 50% further.",
                Tags = {},
            },
            {
                Key = "disarm",
                Name = "Disarm",
                Text = "A parry has a 35 % chance (25 % on a player) to knock their weapon out of their hand for 5 s (2.5 s for a player). Once every 20 s.",
                Tags = {},
            },
        },
    },
    hr_mend = {
        {
            {Key = "regen", Name = "Regenerate", Text = "Out of combat you heal very fast.", Tags = {}},
            {
                Key = "wind",
                Name = "Second Wind",
                Text = "Once per fight, dropping to 10% health heals you 6% right away.",
                Tags = {},
            },
            {Key = "limb", Name = "Limb Graft", Text = "A lost limb grows back in seconds.", Tags = {}},
        },
    },
    hr_unread = {
        {
            {
                Key = "ghost",
                Name = "Ghost",
                Text = "Nothing can sense you while you stand still.",
                Tags = {},
            },
            {
                Key = "ambush",
                Name = "Ambush",
                Text = "Your first hit on someone facing away breaks their guard.",
                Tags = {},
            },
            {
                Key = "hunter",
                Name = "Hunter's Eye",
                Text = "Your tracking senses (J) reach 1.5x as far, for scents, heartbeats and tracks.",
                Tags = {},
            },
        },
    },
    hr_breaker = {
        {
            {
                Key = "walkout",
                Name = "Walk Out",
                Text = "No barrier can keep you in, not even a sealed boss mist. The closed city's veil still does.",
                Tags = {},
            },
            {
                Key = "crash",
                Name = "Barrier Crash",
                Text = "Hitting a domain's barrier from outside wears it down 4x as fast.",
                Tags = {},
            },
            {
                Key = "null",
                Name = "Null Body",
                Text = "Simple domains can't stop you. Their Counter Field never parries you and their blade never cuts you walking in. Veils don't stop you either.",
                Tags = {},
            },
        },
    },
    hr_killer = {
        {
            {
                Key = "blitz",
                Name = "Blitz",
                Text = "With your Strike ready, your heavy blinks you onto whoever you're facing first.",
                Tags = {},
            },
            {
                Key = "execute",
                Name = "Execute",
                Text = "A Heavenly Strike on someone under 25% health finishes them. It doesn't work on players, and bosses just take a big hit.",
                Tags = {},
            },
            {
                Key = "hunt",
                Name = "Sorcerer Hunter",
                Text = "NPCs' techniques cast near you take longer to come out. A player's are only a split second slower.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Heavenly Pact",
            Text = "Once per fight, your Zone fills up on its own when you drop under half health.",
            Tags = {},
        },
    },
}