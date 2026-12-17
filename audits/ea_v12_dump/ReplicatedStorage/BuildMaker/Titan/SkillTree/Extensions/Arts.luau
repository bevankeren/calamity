-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillTree.Extensions.Arts
-- Decompile time: 1.75 ms

return {
    art_simple = {
        {
            {
                Key = "counter",
                Name = "Counter Field",
                Text = "The first hit that comes into it after you put it up gets parried for you.",
                Tags = {},
            },
            {
                Key = "durable",
                Name = "Durable",
                Text = "Costs half the cursed energy to hold while a domain's sure-hit is pushing on it, and stays up for 3 s after you step out.",
                Tags = {},
            },
            {
                Key = "wide",
                Name = "Wide",
                Text = "Twice as wide, but it drains cursed energy twice as fast.",
                Tags = {},
            },
            {
                Key = "shadow",
                Name = "New Shadow Style",
                Text = "Miwa and Kusakabe's school. With a katana, tanto or rapier drawn, anyone who steps into your simple domain gets cut by a quick-draw, once each time they come in.",
                Tags = {"Bleed"},
            },
        },
        {
            {
                Key = "auto",
                Name = "Autonomous",
                Text = "Goes up on its own when you get caught in a domain with a sure-hit.",
                Tags = {},
            },
            {
                Key = "thief",
                Name = "Sure-Hit Thief",
                Text = "Every sure-hit it blocks fills your Zone a little (once a second at most).",
                Tags = {},
            },
        },
    },
    art_amp = {
        {
            {
                Key = "coat",
                Name = "Full Coat",
                Text = "Stays up until you drop it, draining cursed energy the whole time. You can't charge while it's up, and every player's technique it breaks costs you extra.",
                Tags = {},
            },
            {
                Key = "fists",
                Name = "In the Fists",
                Text = "It only goes on your hits, but each one cancels the technique on whoever it hits, even Infinity and Inverse.",
                Tags = {},
            },
            {
                Key = "pulse",
                Name = "Pulse",
                Text = "One press cancels every technique within 10 studs of you, then it ends.",
                Tags = {},
            },
        },
        {
            {
                Key = "dispel",
                Name = "Dispel",
                Text = "Any summon or shikigami that touches it gets sent away.",
                Tags = {},
            },
            {
                Key = "feedback",
                Name = "Feedback",
                Text = "Every technique it cancels gives you 5 cursed energy back.",
                Tags = {},
            },
            {
                Key = "toggle",
                Name = "Off and On",
                Text = "Using your technique while it's up turns it off for the move, then back on after.",
                Tags = {},
            },
        },
        M = {
            Key = "m",
            Name = "Nullify",
            Text = "Your hits through it shut off their technique for 3 s. On a player it's 1.5 s, then not again for 5 s.",
            Tags = {},
        },
    },
    art_veil = {
        {
            {
                Key = "barred",
                Name = "Barred",
                Text = "Set the veil against one person: whoever's under your crosshair as it drops can't get in, and gets put out if they're inside. Everyone else walks in and out.",
                Tags = {},
                Needs = {"art_simple"},
            },
            {
                Key = "shutin",
                Name = "Shut In",
                Text = "Set the veil so nobody inside can leave until it comes down, you included. It lasts 30 seconds at most, drops if you're knocked down, and you hit 1.2x as hard inside it.",
                Tags = {},
                Needs = {"art_simple"},
            },
        },
    },
    art_rct = {
        {
            {
                Key = "burst",
                Name = "Burst Mend",
                Text = "One press heals you right away: 31% of your max health at full efficiency, for 20 s of efficiency. It also regrows a lost limb for the usual extra 5 s.",
                Tags = {},
            },
            {
                Key = "replace",
                Name = "Limb Replacement",
                Text = "Lost limbs grow back instantly and cost half the usual efficiency.",
                Tags = {},
            },
            {
                Key = "efficient",
                Name = "Efficient",
                Text = "RCT wears down your efficiency 10% slower.",
                Tags = {},
            },
        },
        {
            {
                Key = "overflow",
                Name = "Overflow",
                Text = "Overhealing turns into a shield for 6 s, up to 15% of your max health.",
                Tags = {},
            },
            {
                Key = "strike",
                Name = "Positive Strike",
                Text = "For 8 s after healing, your next hit carries positive energy. It does 1.8x damage to curses, and if it hits a party member it heals them for 15% of their max health instead.",
                Tags = {},
            },
            {
                Key = "calm",
                Name = "Calm Mind",
                Text = "Your efficiency refills during fights too, at a third of the normal speed.",
                Tags = {},
            },
        },
    },
    art_domain = {
        {
            {Key = "swift", Name = "Swift Seal", Text = "The hand sign takes half as long.", Tags = {}},
            {Key = "lasting", Name = "Lasting", Text = "Lasts 1.5x as long.", Tags = {}},
            {
                Key = "sturdy",
                Name = "Sturdy",
                Text = "Your domain's barrier takes 50% more damage before it breaks.",
                Tags = {},
            },
        },
        {
            {
                Key = "recover",
                Name = "Quick Recovery",
                Text = "The technique burnout after your domain ends is half as long.",
                Tags = {},
            },
            {
                Key = "perform",
                Name = "Enhanced Performance",
                Text = "In your own domain your technique does 1.35x damage instead of 1.15x, and you take about 17% less.",
                Tags = {},
            },
            {
                Key = "spare",
                Name = "Spare",
                Text = "Touch an ally inside your domain and the sure-hit leaves them alone.",
                Tags = {},
            },
        },
        M = {
            Key = "max",
            Name = "Maximum Output: Domain Expansion",
            Text = "Your domain at full power. The barrier's twice as tough and the sure-hit is 1.5x as strong.",
            Tags = {},
        },
    },
}