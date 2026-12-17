-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillTree.Extensions.Flow
-- Decompile time: 1.07 ms

return {
    flw_reinforce = {
        {
            {
                Key = "fist",
                Name = "Fist",
                Text = "Every hit burns a little cursed energy to hit harder.",
                Tags = {},
            },
            {
                Key = "shell",
                Name = "Shell",
                Text = "A quarter of the damage you take comes out of your cursed energy instead of your health. From a player it's an eighth.",
                Tags = {},
            },
            {
                Key = "legs",
                Name = "Legs",
                Text = "Your dash and air jumps carry you further.",
                Tags = {},
            },
        },
        {
            {
                Key = "spill",
                Name = "Spill",
                Text = "Hits you land at full cursed energy send a shockwave out past them.",
                Tags = {},
            },
            {
                Key = "lean",
                Name = "Last Reserve",
                Text = "Reinforcement costs nothing while you're under half health.",
                Tags = {},
            },
        },
    },
    flw_focus = {
        {
            {
                Key = "meditate",
                Name = "Meditate",
                Text = "Charging while you stand still fills it 50% faster.",
                Tags = {},
            },
            {
                Key = "battle",
                Name = "Battle Flow",
                Text = "Landing hits fills it a little: 2.5 per hit, 1 per technique hit.",
                Tags = {},
            },
            {
                Key = "steady",
                Name = "Steady",
                Text = "It fills on its own, 1 a second, even mid-fight, and never drains.",
                Tags = {},
            },
        },
    },
    flw_well = {
        {
            {
                Key = "reservoir",
                Name = "Reservoir",
                Text = "A small second bar that only fills out of combat. It tops up your cursed energy when you run dry.",
                Tags = {},
            },
            {
                Key = "overflow",
                Name = "Overflow",
                Text = "Keep charging once you're full to store a Spark, and your next move is free. It shows next to your cursed energy bar.",
                Tags = {},
            },
            {
                Key = "siphon",
                Name = "Siphon",
                Text = "Every M1 you land gives back 1% of your cursed energy.",
                Tags = {},
            },
        },
    },
    flw_sense = {
        {
            {
                Key = "trace",
                Name = "Trace",
                Text = "While sensing, footprints are way easier to see and last longer, and on a job you can sense hidden stuff from twice as far. Point at a trail and it stays lit, with the newest print pulsing.",
                Tags = {},
            },
            {
                Key = "read",
                Name = "Read",
                Text = "While sensing, you can see everyone's cursed energy in range.",
                Tags = {},
            },
            {
                Key = "hide",
                Name = "Hide",
                Text = "While sensing, nobody can sense you back, unless you used cursed energy in the last 3 s.",
                Tags = {},
            },
        },
    },
    flw_zone = {
        {
            {
                Key = "finish",
                Name = "Finishing Blow",
                Text = "The lower their health, the better your Black Flash odds. Twice as likely at half health, up to three times when they're almost down. On a player, up to 1.75 times.",
                Tags = {},
            },
            {
                Key = "spark",
                Name = "First Spark",
                Text = "Your first hit in a fight is way more likely to Black Flash.",
                Tags = {},
            },
            {
                Key = "heavy",
                Name = "Distortion",
                Text = "Black Flashes on charged or heavy hits do even more.",
                Tags = {},
            },
        },
        {
            {
                Key = "free",
                Name = "In the Zone",
                Text = "After a Black Flash, your moves cost no cursed energy for 3 s.",
                Tags = {},
            },
            {
                Key = "clear",
                Name = "Clarity",
                Text = "After a Black Flash, your next parry window is twice as long.",
                Tags = {},
            },
        },
    },
}