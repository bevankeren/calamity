-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillTree
-- Decompile time: 58.20 ms

local Curse, Max, Skill, Tags_2, v1, v2, v3, v4, v5, v6
local Players = game:GetService("Players")
local u1299 = {
    Points = {Start = 5, PerLevel = 2, MilestoneEvery = 10, MilestoneExtra = 6},
    Technique = {
        Limitless = {
            {
                Id = "lim_red",
                Skill = "Reversal Red",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {1, 1},
            },
            {
                Id = "lim_blue",
                Skill = "Lapse Blue",
                Curse = 4,
                Output = 15,
                Cost = 2,
                Pos = {3, 1},
            },
            {
                Id = "lim_teleport",
                Skill = "Teleport",
                Curse = 10,
                Output = 35,
                Cost = 3,
                Needs = {"lim_blue"},
                Pos = {3, 2},
            },
            {
                Id = "lim_purple",
                Skill = "Hollow Purple",
                Curse = 32,
                Output = 150,
                Cost = 10,
                Needs = {"lim_red", "lim_blue"},
                Pos = {2, 3},
            },
            {
                Id = "lim_infinity",
                Skill = "Infinity",
                Curse = 14,
                Output = 50,
                Cost = 5,
                Needs = {"lim_blue"},
                Pos = {2, 2},
            },
            {
                Id = "lim_void",
                Passive = "VoidFlash",
                Value = 1,
                Name = "Unlimited Void: 0.2 Seconds",
                Icon = "rbxassetid://106158339222109",
                Footer = "FEINT YOUR DOMAIN: THE 0.2 SECOND RUN",
                Text = "Feint Unlimited Void (right click) while you're still making the sign and the void opens for only 0.2 seconds. You get half the Zone back. Everyone within 40 studs freezes where they stand, with a mark over their head, and townsfolk pass out and get up fine. Then you run for 5 seconds, steering with your keys, and anyone you run into gets snatched: you blink through them, the hit breaks their guard and leaves deep wounds, and a hit that would finish them takes their head. Right click or press the key again to stop running. They stay frozen a couple of seconds more.",
                Curse = 40,
                Output = 180,
                Cost = 8,
                Needs = {"art_domain"},
                Pos = {2, 4},
            },
        },
        Shrine = {
            {
                Id = "shr_dismantle",
                Skill = "Dismantle",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "shr_web",
                Skill = "Web Dismantle",
                Curse = 8,
                Output = 30,
                Cost = 3,
                Needs = {"shr_dismantle"},
                Pos = {1, 2},
            },
            {
                Id = "shr_cleave",
                Skill = "Cleave",
                Curse = 12,
                Output = 45,
                Cost = 4,
                Needs = {"shr_dismantle"},
                Pos = {3, 2},
            },
            {
                Id = "shr_fuga",
                Skill = "Fuga",
                Curse = 32,
                Output = 150,
                Cost = 10,
                Needs = {"shr_web", "shr_cleave"},
                Pos = {2, 3},
            },
            {
                Id = "shr_wcs",
                Skill = "World-Cutting Slash",
                Curse = 42,
                Output = 200,
                Cost = 10,
                Needs = {"shr_fuga"},
                Pos = {2, 4},
            },
        },
        ["Disaster Flames"] = {
            {
                Id = "dis_blast",
                Skill = "Fire Blast",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "dis_burst",
                Skill = "Heated Burst",
                Curse = 10,
                Output = 35,
                Cost = 4,
                Needs = {"dis_blast"},
                Pos = {2, 2},
            },
            {
                Id = "dis_insects",
                Skill = "Ember Insects",
                Curse = 16,
                Output = 55,
                Cost = 5,
                Needs = {"dis_burst"},
                Pos = {2, 3},
            },
            {
                Id = "dis_meteor",
                Skill = "Maximum: Meteor",
                Curse = 26,
                Output = 100,
                Cost = 8,
                Needs = {"dis_blast"},
                Pos = {1, 3},
            },
            {
                Id = "dis_hail",
                Skill = "Volcanic Hail",
                Curse = 12,
                Output = 45,
                Cost = 4,
                Needs = {"dis_blast"},
                Pos = {3, 2},
            },
        },
        ["Boogie Woogie"] = {
            {
                Id = "bw_swap",
                Skill = "Swap",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "bw_revised",
                Skill = "Boogie Woogie: Revised",
                Curse = 24,
                Output = 90,
                Cost = 6,
                Needs = {"bw_swap"},
                Pos = {2, 2},
            },
        },
        Inverse = {
            {
                Id = "inv_invert",
                Skill = "Invert",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
        },
        ["Cursed Energy Discharge"] = {
            {
                Id = "ced_blast",
                Skill = "Blast",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "ced_compress",
                Skill = "Compress",
                Curse = 8,
                Output = 30,
                Cost = 3,
                Needs = {"ced_blast"},
                Pos = {1.67, 2.6},
            },
            {
                Id = "ced_split",
                Skill = "Split",
                Curse = 10,
                Output = 35,
                Cost = 4,
                Needs = {"ced_blast"},
                Pos = {3, 2},
            },
            {
                Id = "ced_sweep",
                Skill = "Granite Blast: Sweep",
                Curse = 14,
                Output = 50,
                Cost = 4,
                Needs = {"ced_blast"},
                Pos = {2.33, 2.6},
            },
        },
        ["Blood Manipulation"] = {
            {
                Id = "bld_meteorite",
                Skill = "Blood Meteorite",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {1, 1},
            },
            {
                Id = "bld_scale",
                Skill = "Flowing Red Scale",
                Curse = 4,
                Output = 15,
                Cost = 2,
                Pos = {3, 1},
            },
            {
                Id = "bld_slicing",
                Skill = "Slicing Exorcism",
                Curse = 8,
                Output = 30,
                Cost = 3,
                Needs = {"bld_meteorite"},
                Pos = {1, 2},
            },
            {
                Id = "bld_piercing",
                Skill = "Piercing Blood",
                Curse = 12,
                Output = 45,
                Cost = 4,
                Needs = {"bld_scale"},
                Pos = {3, 2},
            },
            {
                Id = "bld_supernova",
                Skill = "Supernova",
                Curse = 32,
                Output = 150,
                Cost = 10,
                Needs = {"bld_slicing", "bld_piercing"},
                Pos = {2, 3},
            },
            {
                Id = "bld_binding",
                Skill = "Crimson Binding",
                Curse = 14,
                Output = 45,
                Cost = 4,
                Needs = {"bld_slicing"},
                Pos = {1, 3},
            },
            {
                Id = "bld_edge",
                Skill = "Blood Edge",
                Curse = 6,
                Output = 20,
                Cost = 2,
                Needs = {"bld_meteorite"},
                Pos = {2, 2},
            },
        },
        ["Projection Sorcery"] = {
            {
                Id = "prj_rush",
                Skill = "Frame Rush",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "prj_barrage",
                Skill = "Frame Barrage",
                Curse = 8,
                Output = 30,
                Cost = 3,
                Needs = {"prj_rush"},
                Pos = {2, 2},
            },
            {
                Id = "prj_air",
                Skill = "Air Frames",
                Curse = 18,
                Output = 65,
                Cost = 5,
                Needs = {"prj_barrage"},
                Pos = {1, 3},
            },
            {
                Id = "prj_ring",
                Skill = "Afterimage Ring",
                Curse = 14,
                Output = 45,
                Cost = 4,
                Needs = {"prj_barrage"},
                Pos = {3, 3},
            },
        },
        ["Ten Shadows"] = {
            {
                Id = "ts_dogs",
                Skill = "Divine Dogs",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "ts_rabbits",
                Skill = "Rabbit Escape",
                Curse = 5,
                Output = 20,
                Cost = 2,
                Needs = {"ts_dogs"},
                Pos = {3, 3},
            },
            {
                Id = "ts_serpent",
                Skill = "Great Serpent",
                Curse = 12,
                Output = 55,
                Cost = 4,
                Needs = {"ts_dogs"},
                Pos = {0.6, 2},
            },
            {
                Id = "ts_elephant",
                Skill = "Max Elephant",
                Curse = 20,
                Output = 90,
                Cost = 6,
                Needs = {"ts_serpent"},
                Pos = {1.2, 4},
            },
            {
                Id = "ts_nue",
                Skill = "Nue",
                Curse = 8,
                Output = 35,
                Cost = 3,
                Needs = {"ts_dogs"},
                Pos = {2, 1.5},
            },
            {
                Id = "ts_mahoraga",
                Skill = "Mahoraga",
                Curse = 35,
                Output = 150,
                Cost = 10,
                Needs = {"ts_elephant"},
                Pos = {1.2, 5},
            },
            {
                Id = "ts_toad",
                Skill = "Toad",
                Curse = 3,
                Output = 10,
                Cost = 2,
                Needs = {"ts_dogs"},
                Pos = {3, 2.5},
            },
            {
                Id = "ts_ox",
                Skill = "Piercing Ox",
                Curse = 16,
                Output = 70,
                Cost = 5,
                Needs = {"ts_serpent"},
                Pos = {0.3, 3},
            },
            {
                Id = "ts_deer",
                Skill = "Round Deer",
                Curse = 22,
                Output = 85,
                Cost = 6,
                Needs = {"ts_serpent"},
                Pos = {1, 2.5},
            },
            {
                Id = "ts_flood",
                Skill = "Flood",
                Curse = 20,
                Output = 80,
                Cost = 5,
                Needs = {"ts_elephant"},
                Pos = {1.4, 4.5},
            },
            {
                Id = "ts_garden",
                Skill = "Chimera Shadow Garden",
                Curse = 30,
                Output = 120,
                Cost = 8,
                Needs = {"ts_elephant"},
                Pos = {2.2, 4.5},
            },
            {
                Id = "ts_swim",
                Skill = "Shadow Swim",
                Curse = 7,
                Output = 25,
                Cost = 3,
                Ritual = false,
                Needs = {"ts_rabbits"},
                Pos = {3.6, 4},
            },
        },
        ["Cursed Spirit Manipulation"] = {
            {
                Id = "csm_summon",
                Skill = "Summon Curse",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "csm_uzumaki",
                Skill = "Maximum: Uzumaki",
                Curse = 26,
                Output = 100,
                Cost = 8,
                Needs = {"csm_summon"},
                Pos = {2, 2},
            },
            {
                Id = "csm_taste",
                Passive = "AcquiredTaste",
                Value = 1,
                Name = "Acquired Taste",
                Icon = "rbxassetid://83425434055780",
                Footer = "NO UNPLEASANT TASTE",
                Text = "You've stopped noticing the taste. Eating curses never gives you Unpleasant Taste.",
                Curse = 14,
                Output = 50,
                Cost = 3,
                Needs = {"csm_summon"},
                Pos = {1, 2},
            },
            {
                Id = "csm_extract",
                Passive = "TechniqueExtraction",
                Value = 1,
                Name = "Technique Extraction",
                Icon = "rbxassetid://109837476762893",
                Footer = "ONE USE OF A CURSE'S TECHNIQUE",
                Text = "When you or one of your curses puts down a cursed spirit of Semi-Grade 1 or higher that has a cursed technique, you tear one of its moves out of it. It goes on your hotbar and you can use it once.",
                Curse = 22,
                Output = 80,
                Cost = 5,
                Needs = {"csm_summon"},
                Pos = {3, 2},
            },
        },
        ["Technique Extinguishment"] = {
            {
                Id = "ext_crosses",
                Skill = "Crosses of Light",
                Curse = 1,
                Output = 1,
                Cost = 1,
                Pos = {2, 1},
            },
            {
                Id = "ext_flight",
                Skill = "Angelic Flight",
                Curse = 4,
                Output = 15,
                Cost = 2,
                Needs = {"ext_crosses"},
                Pos = {1, 2},
            },
            {
                Id = "ext_ladder",
                Skill = "Jacob's Ladder",
                Curse = 12,
                Output = 40,
                Cost = 4,
                Needs = {"ext_crosses"},
                Pos = {2, 2},
            },
            {
                Id = "ext_unseal",
                Skill = "Unseal",
                Curse = 16,
                Output = 60,
                Cost = 4,
                Needs = {"ext_flight"},
                Pos = {1, 3},
            },
            {
                Id = "ext_judgement",
                Skill = "Judgement Cross",
                Curse = 20,
                Output = 70,
                Cost = 5,
                Needs = {"ext_crosses"},
                Pos = {3, 2},
            },
        },
        Rika = {
            {
                Id = "rik_call",
                Skill = "Call Rika",
                Curse = 1,
                Output = 1,
                Cost = 2,
                Pos = {2, 1},
            },
            {
                Id = "rik_bite",
                Skill = "Bite",
                Curse = 6,
                Output = 20,
                Cost = 3,
                Needs = {"rik_call"},
                Pos = {1, 2},
            },
            {
                Id = "rik_arsenal",
                Skill = "Arsenal",
                Curse = 10,
                Output = 35,
                Cost = 4,
                Needs = {"rik_call"},
                Pos = {3, 2},
            },
            {
                Id = "rik_crush",
                Skill = "Rika Crush",
                Curse = 18,
                Output = 60,
                Cost = 6,
                Needs = {"rik_bite"},
                Pos = {2, 3},
            },
            {
                Id = "rik_purelove",
                Skill = "Pure Love",
                Curse = 32,
                Output = 140,
                Cost = 10,
                Bond = 85,
                Needs = {"rik_crush"},
                Pos = {2, 4},
            },
        },
    },
}
local v7 = nil
local v8 = nil

for i, j in u1299.Technique["Ten Shadows"], v7, v8 do
    if j.Skill and j.Ritual == nil and j.Id ~= "ts_garden" then
        Skill = if j.Id ~= "ts_flood" then j.Skill else "Max Elephant"
        j.Ritual = Skill
    end
end

u1299.Restricted = {
    {
        Id = "hr_body",
        Passive = "HRPhysical",
        Value = 0.1,
        Name = "Heavenly Body",
        Icon = "rbxassetid://97661354317398",
        Footer = "+10% PHYSICAL BLOWS",
        Text = "Physical hits do 10% more.",
        Curse = 1,
        Output = 0,
        Cost = 1,
        Pos = {2, 1},
    },
    {
        Id = "hr_stride",
        Passive = "HRSpeed",
        Value = 0.08,
        Name = "Predator's Stride",
        Icon = "rbxassetid://91924062744069",
        Footer = "+8% SPEED",
        Text = "You walk and sprint 8% faster.",
        Curse = 3,
        Output = 0,
        Cost = 2,
        Needs = {"hr_body"},
        Pos = {1, 2},
    },
    {
        Id = "hr_hide",
        Passive = "HRHide",
        Value = 0.1,
        Name = "Thick Hide",
        Icon = "rbxassetid://86620226818924",
        Footer = "-10% DAMAGE TAKEN",
        Text = "You take 10% less damage from everything.",
        Curse = 3,
        Output = 0,
        Cost = 2,
        Needs = {"hr_body"},
        Pos = {3, 2},
    },
    {
        Id = "hr_tools",
        Passive = "HRTools",
        Value = 0.2,
        Name = "Tool Master",
        Icon = "rbxassetid://87168567515039",
        Footer = "+20% WITH A CURSED TOOL",
        Text = "Your hits do another 20% while you've got a cursed tool out.",
        Curse = 7,
        Output = 0,
        Cost = 3,
        Needs = {"hr_stride"},
        Pos = {1, 3},
    },
    {
        Id = "hr_mend",
        Passive = "HRMend",
        Value = 1,
        Name = "Flesh Mends",
        Icon = "rbxassetid://125001006189313",
        Footer = "x2 MENDING",
        Text = "You heal on your own twice as fast, and lost limbs grow back in half the time.",
        Curse = 9,
        Output = 0,
        Cost = 3,
        Needs = {"hr_hide"},
        Pos = {3, 3},
    },
    {
        Id = "hr_unread",
        Passive = "HRUnread",
        Value = 1,
        Name = "Nothing To Read",
        Icon = "rbxassetid://96328762738412",
        Footer = "CURSES FEEL YOU HALF AS FAR",
        Text = "Curses notice you from half as far, and your first hit on one that hasn't spotted you does double.",
        Curse = 14,
        Output = 0,
        Cost = 4,
        Needs = {"hr_tools"},
        Pos = {1, 4},
    },
    {
        Id = "hr_breaker",
        Passive = "HRBreaker",
        Value = 1,
        Name = "Barrier Breaker",
        Icon = "rbxassetid://127946420174808",
        Footer = "x2 ON A DOMAIN FROM INSIDE",
        Text = "Inside a domain nothing lands on you, and every hit you land on the caster wears their barrier down twice as fast.",
        Curse = 18,
        Output = 0,
        Cost = 5,
        Needs = {"hr_mend"},
        Pos = {3, 4},
    },
    {
        Id = "hr_killer",
        Passive = "HRKiller",
        Value = 0.15,
        Name = "Sorcerer Killer",
        Icon = "rbxassetid://94810351970317",
        Footer = "+15% BLOWS, STRIKES SPEND 70%",
        Text = "Physical hits do 15% more, and a Heavenly Strike only uses 70% of your Zone.",
        Curse = 32,
        Output = 0,
        Cost = 10,
        Needs = {"hr_unread", "hr_breaker"},
        Pos = {2, 5},
    },
}
u1299.Arts = {
    {
        Id = "art_simple",
        Skill = "Simple Domain",
        Curse = 8,
        Output = 20,
        Cost = 3,
        Pos = {1, 1},
    },
    {
        Id = "art_veil",
        Skill = "Veil",
        Curse = 0,
        Output = 0,
        Cost = 0,
        Pos = {3, 1},
    },
    {
        Id = "art_rct",
        Skill = "Reversed Cursed Technique",
        Curse = 18,
        Output = 70,
        Cost = 5,
        Pos = {2, 2},
    },
    {
        Id = "art_domain",
        Name = "Domain Expansion",
        Icon = "rbxassetid://106158339222109",
        Text = "Your technique has no domain to expand yet.",
        Curse = 36,
        Output = 170,
        Cost = 12,
        SkillBy = {
            Limitless = "Unlimited Void",
            Shrine = "Malevolent Shrine",
            ["Projection Sorcery"] = "Time Cell Moon Palace",
            ["Disaster Flames"] = "Coffin of the Iron Mountain",
            Rika = "Authentic Mutual Love",
        },
        Needs = {"art_simple", "art_rct"},
        Pos = {2, 3},
    },
    {
        Id = "art_amp",
        Skill = "Domain Amplification",
        Name = "Domain Amplification",
        Icon = "rbxassetid://106158339222109",
        Text = "Your domain wrapped tight around your body instead of spread out. Any technique that touches you gets canceled. You can't use your own technique while it's up, and it eats cursed energy fast.",
        Curse = 22,
        Output = 90,
        Cost = 5,
        Needs = {"art_simple"},
        Pos = {1, 2},
    },
    {
        Id = "art_blossom",
        Kind = "passive",
        Name = "Falling Blossom Emotion",
        Icon = "rbxassetid://83784978054746",
        Text = "The big three clans' own anti-domain art. When a domain's sure-hit touches you, your cursed energy answers it on its own and turns it aside, for a little cursed energy each time. You keep moving and fighting while it does.",
        Curse = 20,
        Output = 60,
        Cost = 4,
        Clans = {"Gojo", "Zenin", "Kamo"},
        Pos = {2, 1},
    },
    {
        Id = "art_wicker",
        Skill = "Hollow Wicker Basket",
        Name = "Hollow Wicker Basket",
        Icon = "rbxassetid://125002298793907",
        Text = "The old anti-domain, from before Simple Domain. Hold the sign and a woven basket of cursed energy closes round you: no sure-hit gets through it. You can't move or fight while you hold it.",
        Curse = 14,
        Output = 40,
        Cost = 3,
        Needs = {"art_veil"},
        Pos = {3, 2},
    },
}
u1299.Flow = {
    {
        Id = "flw_reinforce",
        Kind = "passive",
        Name = "Reinforcement",
        Art = "t_charged_strike",
        Icon = "rbxassetid://103931732260023",
        Text = "Cursed energy in your body makes your hits a little harder. Pick how you want to use it.",
        Curse = 2,
        Output = 5,
        Cost = 1,
        Pos = {2, 1},
    },
    {
        Id = "flw_focus",
        Kind = "passive",
        Name = "Focus",
        Art = "t_steady_flow",
        Icon = "rbxassetid://103931732260023",
        Text = "Charging fills your cursed energy 10% faster. It also unlocks one upgrade: Meditate (charge faster standing still), Battle Flow (landed hits fill it) or Steady (it fills on its own).",
        Curse = 6,
        Output = 15,
        Cost = 2,
        Needs = {"flw_reinforce"},
        Pos = {1, 2},
    },
    {
        Id = "flw_well",
        Kind = "passive",
        Name = "Deep Well",
        Art = "t_deep_well",
        Icon = "rbxassetid://103931732260023",
        Text = "You hold 10% more cursed energy.",
        Curse = 10,
        Output = 25,
        Cost = 3,
        Needs = {"flw_reinforce"},
        Pos = {3, 2},
    },
    {
        Id = "flw_sense",
        Kind = "passive",
        Name = "Sense",
        Art = "t_far_sight",
        Icon = "rbxassetid://103931732260023",
        Text = "Your sense (J) reaches 60 studs further.",
        Curse = 8,
        Output = 20,
        Cost = 2,
        Needs = {"flw_focus"},
        Pos = {1, 3},
    },
    {
        Id = "flw_output",
        Kind = "passive",
        Name = "Output Control",
        Art = "t_stat_output",
        Icon = "rbxassetid://103931732260023",
        Text = "Holding your output back (H) makes moves cheaper, 10% off, and under 50% output the cost drops with it. Under 30% your hits can't kill, they leave people on 1 health.",
        Curse = 14,
        Output = 40,
        Cost = 3,
        Needs = {"flw_well"},
        Pos = {3, 3},
    },
    {
        Id = "flw_zone",
        Kind = "passive",
        Name = "The Zone",
        Art = "t_in_the_zone",
        Icon = "rbxassetid://103931732260023",
        Text = "A Black Flash fills your Zone. This picks what happens after one.",
        Curse = 24,
        Output = 90,
        Cost = 6,
        Needs = {"flw_sense", "flw_output"},
        Pos = {2, 4},
    },
}
u1299.Strength = {
    {
        Id = "str_rush",
        Skill = "Rush",
        Curse = 1,
        Output = 1,
        Cost = 1,
        Pos = {2, 1},
    },
    {
        Id = "str_upkick",
        Skill = "Upkick",
        Curse = 2,
        Output = 5,
        Cost = 1,
        Pos = {1, 2},
    },
    {
        Id = "str_hook",
        Skill = "Hook Shot",
        Curse = 3,
        Output = 5,
        Cost = 2,
        Pos = {3, 2},
    },
    {
        Id = "str_barrage",
        Skill = "Bullet Barrage",
        Curse = 6,
        Output = 10,
        Cost = 2,
        Pos = {1, 3},
    },
    {
        Id = "str_repress",
        Skill = "Repress",
        Curse = 9,
        Output = 15,
        Cost = 3,
        Needs = {"str_hook"},
        Pos = {3, 3},
    },
    {
        Id = "str_divergent",
        Skill = "Divergent Fist",
        Curse = 14,
        Output = 25,
        Cost = 4,
        Needs = {"str_barrage"},
        Pos = {1, 4},
    },
    {
        Id = "str_dropkick",
        Skill = "Drop Kick",
        Curse = 16,
        Output = 30,
        Cost = 4,
        Needs = {"str_rush"},
        Pos = {3, 4},
    },
    {
        Id = "str_uproot",
        Skill = "Uproot",
        Curse = 22,
        Output = 50,
        Cost = 6,
        Needs = {"str_stone"},
        Pos = {3, 5},
    },
    {
        Id = "str_flurry",
        Skill = "Flurry",
        Curse = 28,
        Output = 80,
        Cost = 8,
        Needs = {"str_slam"},
        Pos = {1, 5},
    },
    {
        Id = "str_stone",
        Skill = "Stone Throw",
        Curse = 4,
        Output = 5,
        Cost = 2,
        Pos = {2, 2},
    },
    {
        Id = "str_dropdown",
        Skill = "Drop Down Kick",
        Curse = 12,
        Output = 20,
        Cost = 3,
        Needs = {"str_hook"},
        Pos = {2, 3},
    },
    {
        Id = "str_slam",
        Skill = "Barrage Slam",
        Curse = 18,
        Output = 40,
        Cost = 5,
        Needs = {"str_barrage"},
        Pos = {2, 4},
    },
    {
        Id = "str_turbo",
        Skill = "Turbo Combo",
        Curse = 34,
        Output = 110,
        Cost = 9,
        Needs = {"str_triple"},
        Pos = {2, 5},
    },
    {
        Id = "str_triple",
        Skill = "Triple Kick",
        Curse = 3,
        Output = 5,
        Cost = 2,
        Pos = {1, 1},
    },
    {
        Id = "str_axe",
        Skill = "Axe Kick",
        Curse = 7,
        Output = 10,
        Cost = 2,
        Needs = {"str_upkick"},
        Pos = {3, 1},
    },
    {
        Id = "str_palm",
        Skill = "Rending Palm",
        Curse = 24,
        Output = 60,
        Cost = 6,
        Needs = {"str_divergent"},
        Pos = {3, 6},
    },
    {
        Id = "str_aftershock",
        Skill = "Aftershock",
        Curse = 27,
        Output = 75,
        Cost = 6,
        Needs = {"str_dropkick"},
        Pos = {3, 7},
    },
    {
        Id = "str_suplex",
        Skill = "Suplex",
        Curse = 29,
        Output = 85,
        Cost = 6,
        Needs = {"str_repress"},
        Pos = {1, 6},
    },
    {
        Id = "str_piledriver",
        Skill = "Piledriver",
        Curse = 31,
        Output = 95,
        Cost = 7,
        Needs = {"str_suplex"},
        Pos = {1, 7},
    },
    {
        Id = "str_skyfall",
        Skill = "Skyfall",
        Curse = 35,
        Output = 115,
        Cost = 8,
        Needs = {"str_suplex"},
        Pos = {2, 6},
    },
    {
        Id = "str_snapback",
        Skill = "Snapback",
        Curse = 37,
        Output = 125,
        Cost = 8,
        Needs = {"str_hook"},
        Pos = {2, 7},
    },
    {
        Id = "str_cyclone",
        Skill = "Cyclone Sweep",
        Curse = 42,
        Output = 150,
        Cost = 10,
        Needs = {"str_turbo", "str_axe"},
        Pos = {2, 8},
    },
}
u1299.Blades = {
    {
        Id = "bl_batto",
        Skill = "Batto Draw",
        Curse = 6,
        Output = 10,
        Cost = 2,
        Pos = {1, 1},
    },
    {
        Id = "bl_guard",
        Skill = "Moon Guard",
        Curse = 8,
        Output = 15,
        Cost = 2,
        Pos = {2, 1},
    },
    {
        Id = "bl_whirl",
        Skill = "Whirling Cut",
        Curse = 10,
        Output = 18,
        Cost = 2,
        Pos = {2, 2},
    },
    {
        Id = "bl_moon",
        Skill = "Evening Moon",
        Curse = 12,
        Output = 25,
        Cost = 3,
        Needs = {"bl_batto"},
        Pos = {1, 2},
    },
    {
        Id = "bl_three",
        Skill = "Three Stroke",
        Curse = 18,
        Output = 45,
        Cost = 4,
        Needs = {"bl_guard"},
        Pos = {1, 3},
    },
    {
        Id = "bl_rising",
        Skill = "Rising Cut",
        Curse = 22,
        Output = 55,
        Cost = 5,
        Needs = {"bl_whirl"},
        Pos = {2, 3},
    },
    {
        Id = "bl_fullmoon",
        Skill = "Full Moon",
        Curse = 34,
        Output = 110,
        Cost = 8,
        Needs = {"bl_three", "bl_rising"},
        Pos = {2, 4},
    },
    {
        Id = "bl_rend",
        Skill = "Rending Moon",
        Curse = 24,
        Output = 65,
        Cost = 5,
        Needs = {"bl_moon"},
        Pos = {1, 4},
    },
    {
        Id = "bl_viper",
        Skill = "Viper Fang",
        Curse = 5,
        Output = 8,
        Cost = 2,
        Pos = {3, 1},
    },
    {
        Id = "bl_shade",
        Skill = "Shade Step",
        Curse = 14,
        Output = 30,
        Cost = 3,
        Needs = {"bl_viper"},
        Pos = {3, 2},
    },
    {
        Id = "bl_flurry",
        Skill = "Blade Flurry",
        Curse = 26,
        Output = 70,
        Cost = 5,
        Needs = {"bl_shade"},
        Pos = {3, 3},
    },
    {
        Id = "bl_chains",
        Skill = "Chains of Heaven",
        Curse = 18,
        Output = 45,
        Cost = 4,
        Needs = {"bl_viper"},
        Pos = {3, 4},
    },
    {
        Id = "bl_claw",
        Skill = "Claw Slam",
        Curse = 16,
        Output = 40,
        Cost = 5,
        Pos = {4, 1},
    },
    {
        Id = "bw_triple",
        Skill = "Triple Shot",
        Curse = 8,
        Output = 15,
        Cost = 3,
        Pos = {5, 1},
    },
    {
        Id = "bw_rain",
        Skill = "Bow Rain",
        Curse = 20,
        Output = 50,
        Cost = 5,
        Needs = {"bw_triple"},
        Pos = {5, 2},
    },
    {
        Id = "rp_barrage",
        Skill = "Rapier Barrage",
        Curse = 10,
        Output = 20,
        Cost = 3,
        Pos = {6, 1},
    },
    {
        Id = "gk_double",
        Skill = "Double Shot",
        Curse = 8,
        Output = 15,
        Cost = 3,
        Pos = {7, 1},
    },
    {
        Id = "pc_burst",
        Skill = "Cloudburst",
        Curse = 12,
        Output = 25,
        Cost = 3,
        Pos = {8, 1},
    },
}
u1299.Defense = {
    {
        Id = "def_read",
        Style = "Parry",
        Passive = "Parry",
        Value = 0.4,
        Name = "Clean Read",
        Icon = "rbxassetid://137396814745308",
        Footer = "+40% PARRY WINDOW",
        Text = "Your parry window when you put your guard up is 40% longer.",
        Curse = 2,
        Output = 1,
        Cost = 1,
        Pos = {1, 1},
    },
    {
        Id = "def_guard",
        Style = "Iron",
        Passive = "GuardWear",
        Value = 0.25,
        Name = "Iron Guard",
        Icon = "rbxassetid://98692603791691",
        Footer = "-25% GUARD WEAR",
        Text = "Blocking hits drains your posture 25% slower.",
        Curse = 2,
        Output = 1,
        Cost = 1,
        Pos = {2, 1},
    },
    {
        Id = "def_slip",
        Style = "Evasion",
        Passive = "Dash",
        Value = 0.15,
        Name = "Slip Step",
        Icon = "rbxassetid://115661523938601",
        Footer = "-15% DASH COOLDOWN",
        Text = "Your dash comes back 15% sooner.",
        Curse = 2,
        Output = 1,
        Cost = 1,
        Pos = {3, 1},
    },
    {
        Id = "def_counter",
        Style = "Parry",
        Skill = "Counter Kick",
        Curse = 16,
        Output = 25,
        Cost = 4,
        Needs = {"def_read"},
        Pos = {1, 2},
    },
    {
        Id = "def_breath",
        Style = "Iron",
        Passive = "Breath",
        Value = 1,
        Name = "Second Breath",
        Icon = "rbxassetid://133549261732478",
        Footer = "x2 POSTURE BACK",
        Text = "Your posture comes back twice as fast.",
        Curse = 14,
        Output = 20,
        Cost = 4,
        Needs = {"def_guard"},
        Pos = {2, 2},
    },
    {
        Id = "def_kipup",
        Style = "Evasion",
        Passive = "StandUp",
        Value = 0.3,
        Name = "Kip-Up",
        Icon = "rbxassetid://133734389814761",
        Footer = "-30% TIME DOWN",
        Text = "When you get knocked down, you're back up 30% faster.",
        Curse = 11,
        Output = 15,
        Cost = 3,
        Needs = {"def_slip"},
        Pos = {3, 2},
    },
    {
        Id = "def_perfect",
        Style = "Parry",
        Kind = "passive",
        Name = "Perfect Read",
        Art = "t_unshaken",
        Icon = "rbxassetid://137396814745308",
        Text = "Parry in the first tenth of a second for a Perfect parry. It breaks their guard outright.",
        Curse = 24,
        Output = 50,
        Cost = 5,
        Needs = {"def_counter"},
        Pos = {1, 3},
    },
    {
        Id = "def_burst",
        Style = "Iron",
        Skill = "Burst",
        Curse = 20,
        Output = 30,
        Cost = 5,
        Needs = {"def_breath"},
        Pos = {2, 3},
    },
    {
        Id = "def_ghost",
        Style = "Evasion",
        Kind = "passive",
        Name = "Ghost Step",
        Art = "t_long_stride",
        Icon = "rbxassetid://115661523938601",
        Text = "Your dash holds two charges.",
        Curse = 22,
        Output = 45,
        Cost = 5,
        Needs = {"def_kipup"},
        Pos = {3, 3},
    },
    {
        Id = "def_unbroken",
        Style = "Iron",
        Passive = "GuardBreak",
        Value = 0.4,
        Name = "Unbroken",
        Icon = "rbxassetid://99560540190818",
        Footer = "-40% GUARD BROKEN",
        Text = "Your guard stays broken 40% less time.",
        Curse = 34,
        Output = 80,
        Cost = 9,
        Needs = {"def_burst"},
        Pos = {2, 4},
    },
    {
        Id = "def_skin",
        Passive = "Ward",
        Value = 0.1,
        Name = "Reinforced Body",
        Icon = "rbxassetid://103931732260023",
        Footer = "-10% TECHNIQUE TAKEN",
        Text = "Cursed techniques do 10% less damage to you.",
        Curse = 24,
        Output = 50,
        Cost = 6,
        NeedsAny = {"def_perfect", "def_unbroken", "def_ghost"},
        Pos = {2, 5},
    },
    {
        Id = "def_sleeper",
        Style = "Evasion",
        Passive = "Chokeout",
        Value = 1,
        Name = "Sleeper Hold",
        Icon = "rbxassetid://115661523938601",
        Footer = "EASIER CHOKEOUTS",
        Text = "Your chokehold from behind is way harder to break, and you can grab from further away.",
        Curse = 24,
        Output = 40,
        Cost = 4,
        Needs = {"def_ghost"},
        Pos = {3, 4},
    },
}
u1299.Given = {ext_ladder = {"ext_crosses"}, ext_flight = {"ext_crosses"}}
u1299.Moved = {}
u1299.Paths = {
    {
        Id = "Curse",
        Name = "Curse",
        Line = "Your technique, and the arts of cursed energy.",
        Branches = {
            {
                Id = "Technique",
                Name = "Technique",
                Line = "",
                Technique = true,
                Cols = 3,
                Rows = 3,
            },
            {
                Id = "Arts",
                Name = "Arts",
                Line = "Anyone can learn these, in time.",
                Cols = 3,
                Rows = 3,
                Nodes = u1299.Arts,
            },
        },
    },
    {
        Id = "Strength",
        Name = "Strength",
        Line = "Fighting moves, no technique needed.",
        Branches = {
            {
                Id = "Melee",
                Name = "Martial Arts",
                Line = "",
                Cols = 3,
                Rows = 8,
                Nodes = u1299.Strength,
            },
            {
                Id = "Blades",
                Name = "Blade Arts",
                Line = "",
                Cols = 3,
                Rows = 4,
                Nodes = u1299.Blades,
            },
        },
    },
    {
        Id = "Defense",
        Name = "Defense",
        Line = "Blocking, parrying and dodging.",
        Branches = {
            {
                Id = "Guard",
                Name = "Guard",
                Line = "",
                Cols = 3,
                Rows = 5,
                Nodes = u1299.Defense,
            },
        },
    },
}
u1299.CurseBranches = u1299.Paths[1].Branches
u1299.CurseLine = u1299.Paths[1].Line
u1299.RestrictedBranches = {
    {
        Id = "Restriction",
        Name = "Heavenly Restriction",
        Line = "No cursed energy at all. This is what you get instead.",
        Cols = 3,
        Rows = 5,
        Nodes = u1299.Restricted,
    },
}
u1299.ById = {}
u1299.BySkill = {}
u1299.Effects = {}

local function index(a1, a2, a3, a4)
    -- Line: 356
    -- upvalues: u1299 (val)
    -- types: a1: table, a2: string, a3: string, a4: string?
    local v1 = nil
    local v2 = nil
    local v3, v4, v5 = a2, a3, a4

    for i, j in a1, v1, v2 do
        j.Path = v3
        j.Branch = v4
        j.ForTechnique = v5
        u1299.ById[j.Id] = j

        if j.Skill then
            u1299.BySkill[j.Skill] = j
        end

        if j.SkillBy then
            for k, n in j.SkillBy do
                u1299.BySkill[n] = j
            end
        end

        if j.Passive then
            u1299.Effects[j.Passive] = true
        end
    end
end

for k, n in u1299.Technique do
    index(n, "Curse", "Technique", k)
end

index(u1299.Arts, "Curse", "Arts")
index(u1299.Flow, "Curse", "Flow")
index(u1299.Restricted, "Curse", "Restriction")

for m, i5 in u1299.Restricted do
    i5.Restricted = true
end

index(u1299.Strength, "Strength", "Melee")
index(u1299.Blades, "Strength", "Blades")
index(u1299.Defense, "Defense", "Guard")

u1299.LateCurve = {From = 26, Stretch = 1.875, Max = 58}

for i6, i7 in u1299.ById do
    Curse = i7.Curse

    if type(Curse) == "number" and u1299.LateCurve.From < Curse and i7.CurseWas == nil then
        i7.CurseWas = Curse
        Max = u1299.LateCurve.Max
        v1 = math.floor(u1299.LateCurve.From + (Curse - u1299.LateCurve.From) * u1299.LateCurve.Stretch + 0.5)
        i7.Curse = math.min(Max, v1)
    end
end

function u1299.SkillOf(a1, a2) -- Line: 399; types: a2: string?
    if a1.Skill then
        return a1.Skill
    end

    if a1.SkillBy then
        return a2 and a1.SkillBy[a2] or nil
    end

    return nil
end

function u1299.NodesOf(a1, a2) -- Line: 410; upvalues: u1299 (val); types: a2: string?
    if a1.Technique then
        return a2 and u1299.Technique[a2] or {}
    end

    return a1.Nodes or {}
end

function u1299.MaxOutputNeeded(a1, a2) -- Line: 421
    local v1 = (a1.Output or 0) + 100
    local OutputCap = a2.OutputCap
    local StatCap = a2.StatCap

    if OutputCap and StatCap and OutputCap < StatCap then
        return (math.min(v1, OutputCap))
    end

    return v1
end

function u1299.OutputNeeded(a1, a2) -- Line: 430
    local v1 = a1.Output or 0
    local OutputCap = a2.OutputCap
    local StatCap = a2.StatCap

    if OutputCap and StatCap and OutputCap < StatCap then
        return (math.min(v1, OutputCap))
    end

    return v1
end

function u1299.ViewOf(a1) -- Line: 440; upvalues: Players (val), u1299 (val); types: a1: userdata
    local v1, v2
    local v3 = {}
    local Attribute = a1:GetAttribute("TreeOwned")

    if type(Attribute) == "string" then
        for i in string.gmatch(Attribute, "[^,]+") do
            v3[i] = true
        end
    end

    local Attribute_2 = a1:GetAttribute("TechniqueOwn") or a1:GetAttribute("Technique")

    if a1 == Players.LocalPlayer then
        v1 = a1:GetAttribute("Energy") == "none"
        v2 = u1299.Paths[1]
        local RestrictedBranches = if not v1 then u1299.CurseBranches else u1299.RestrictedBranches
        v2.Branches = RestrictedBranches
        u1299.Paths[1].Line = if not v1 then
            u1299.CurseLine
        else
            "No cursed energy, but your body's way past human."
    end

    v1 = {}
    v1.Level = tonumber((a1:GetAttribute("Level"))) or 1
    v1.Output = math.max(0, (tonumber((a1:GetAttribute("Output"))) or 0) + (tonumber((a1:GetAttribute("OutputBonus"))) or 0))
    v1.Points = tonumber((a1:GetAttribute("CursePoints"))) or 0
    v1.Owned = v3
    v1.Technique = if type(Attribute_2) ~= "string" then
        nil
    else
        if Attribute_2 == "" then nil else Attribute_2
    v1.Energy = a1:GetAttribute("Energy")
    v1.Clan = a1:GetAttribute("Clan")
    local Specials = script.Parent:FindFirstChild("Specials")
    local success, err = pcall(function() -- Line: 468; upvalues: Specials (val)
        if Specials then
            return (require(Specials))
        end

        return nil
    end)
    v1.Given = if not success then
        {}
    else
        if not err then {} else if not err.Gives then {} else err.Gives(a1)
    v1.Bond = tonumber((a1:GetAttribute("RikaBond")))
    v1.OutputCap = tonumber((a1:GetAttribute("OutputCap")))
    v1.StatCap = tonumber((a1:GetAttribute("StatCap")))
    v1.UpgradesOpen = a1:GetAttribute("TreeUpgradesOpen") == true
    v2 = {}
    local Attribute_10 = a1:GetAttribute("TamedShadows")

    if type(Attribute_10) == "string" then
        for j in string.gmatch(Attribute_10, "[^,]+") do
            v2[j] = true
        end
    end

    v1.Tamed = v2

    return v1
end

function u1299.Check(a1, a2) -- Line: 495; upvalues: u1299 (val)
    if a2.Owned[a1.Id] then
        return "owned"
    end

    if a2.Given and a2.Given[a1.Id] then
        return "given"
    end

    if a1.Later then
        return "later"
    end

    if a1.ForTechnique and a1.ForTechnique ~= a2.Technique then
        return "technique"
    end

    if a1.Path == "Curse" and a2.Energy == "none" and not a1.Restricted then
        return "noenergy"
    end

    if a1.Restricted and a2.Energy ~= "none" then
        return "technique"
    end

    if a1.SkillBy and not u1299.SkillOf(a1, a2.Technique) then
        return "nodomain"
    end

    if a1.Clans and not table.find(a1.Clans, a2.Clan or "") then
        return "clan"
    end

    if a1.Bond and (tonumber(a2.Bond) or 0) < a1.Bond then
        return "bond"
    end

    if a2.Level < (a1.Curse or 1) then
        return "curse"
    end

    if a2.Output < u1299.OutputNeeded(a1, a2) then
        return "output"
    end

    for i, j in a1.Needs or {} do
        if not a2.Owned[j] then
            return "needs"
        end
    end

    if a1.NeedsAny then
        local v1 = false

        for k, n in a1.NeedsAny do
            if a2.Owned[n] then
                v1 = true
                break
            end
        end

        if not v1 then
            return "needs"
        end
    end

    if a2.Points < (a1.Cost or 0) then
        return "cp"
    end

    return nil
end

function u1299.PointsAt(a1) -- Line: 555; upvalues: u1299 (val); types: a1: number
    local Points = u1299.Points

    if a1 <= 1 then
        return Points.Start
    end

    local PerLevel = Points.PerLevel

    return PerLevel + (if a1 % Points.MilestoneEvery ~= 0 then 0 else Points.MilestoneExtra)
end

function u1299.Earned(a1) -- Line: 564; upvalues: u1299 (val); types: a1: number
    local v1 = 0

    for i = 1, (math.floor(a1)) do
        v1 = v1 + u1299.PointsAt(i)
    end

    return v1
end

local function playerOf(a1) -- Line: 574; upvalues: Players (val)
    if typeof(a1) == "Instance" then
        if a1:IsA("Player") then
            return a1
        end

        if a1:IsA("Model") then
            return Players:GetPlayerFromCharacter(a1)
        end

        return nil
    end

    if type(a1) == "table" then
        local Player = a1.Player

        if typeof(Player) == "Instance" and Player:IsA("Player") then
            return Player
        end
    end

    return nil
end

function u1299.Of(a1, a2) -- Line: 590; upvalues: playerOf (val); types: a2: string
    local v1 = playerOf(a1)

    if not v1 then
        return 0
    end

    return tonumber((v1:GetAttribute("Tree" .. a2))) or 0
end

u1299.Keys = {Cost = 5, Levels = {30, 45, 60}}
u1299.Extensions = {}
u1299.Ext = {}
u1299.ExtsOf = {}
u1299.Key = {}
u1299.KeyList = {}
u1299.Tags = {}
local Extensions = script:FindFirstChild("Extensions")

if Extensions and Extensions:IsA("ModuleScript") then
    for i8, i9 in (require(Extensions)) do
        u1299.Extensions[i8] = i9
    end
end

local v9 = nil
local v10 = nil

for i10, i11 in u1299.Extensions, v9, v10 do
    v8 = {}

    for i12 = 1, 3 do
        v2 = if i12 ~= 3 then i11[i12] else if not i11.M then nil else {i11.M}

        if v2 then
            v3 = {}
            v4 = nil
            v5 = nil

            for i13, i14 in v2, v4, v5 do
                v6 = table.clone(i14)
                v6.Id = i10 .. "." .. i14.Key
                v6.Node = i10
                v6.Tier = i12
                Tags_2 = v6.Tags or {}
                v6.Tags = Tags_2
                u1299.Ext[v6.Id] = v6

                table.insert(v3, v6)
            end

            v8[i12] = v3
        end
    end

    u1299.ExtsOf[i10] = v8
end

local Keystones = script:FindFirstChild("Keystones")

if Keystones and Keystones:IsA("ModuleScript") then
    v9 = require(Keystones)
    local Tags = v9.Tags or {}
    u1299.Tags = Tags

    for i15, i16 in v9.List or {} do
        u1299.Key[i16.Id] = i16
        table.insert(u1299.KeyList, i16)
    end
end

function u1299.ExtCost(a1, a2) -- Line: 651; types: a2: number
    local v1 = a1.Cost or 0

    if a2 == 1 then
        if v1 <= 3 then
            return 1
        end

        return 2
    end

    if a2 == 2 then
        if v1 <= 3 then
            return 2
        end

        return 3
    end

    if v1 <= 4 then
        return 4
    end

    if v1 <= 8 then
        return 5
    end

    return 6
end

function u1299.ExtCurse(a1, a2) -- Line: 661; types: a2: number
    return (math.min(60, (a1.Curse or 1) + (if a2 ~= 1 then if a2 ~= 2 then 12 else 6 else 2)))
end

function u1299.RealTier(a1, a2) -- Line: 674; upvalues: u1299 (val); types: a1: string, a2: number
    local v1 = u1299.ExtsOf[a1]

    for i, j in v1 and v1[a2] or {} do
        if not j.Extra then
            return true
        end
    end

    return false
end

function u1299.TierBefore(a1, a2) -- Line: 685; upvalues: u1299 (val); types: a1: string, a2: number
    local v1

    if a2 == 2 then
        v1 = u1299.ExtsOf[a1]

        for i6, i7 in v1 and v1[1] or {} do
            if not i7.Extra then
                if true then
                    return 1
                end

                return 0
            end
        end

        if false then
            return 1
        end

        return 0
    end

    if a2 ~= 3 then
        return 0
    end

    v1 = u1299.ExtsOf[a1]

    for i, j in v1 and v1[2] or {} do
        if not j.Extra then
            if true then
                return 2
            end

            v1 = u1299.ExtsOf[a1]

            for k, n in v1 and v1[1] or {} do
                if not n.Extra then
                    if true then
                        return 1
                    end

                    return 0
                end
            end

            if false then
                return 1
            end

            return 0
        end
    end

    if false then
        return 2
    end

    v1 = u1299.ExtsOf[a1]

    for m, i5 in v1 and v1[1] or {} do
        if not i5.Extra then
            if true then
                return 1
            end

            return 0
        end
    end

    if false then
        return 1
    end

    return 0
end

function u1299.Tiered(a1, a2) -- Line: 695; upvalues: u1299 (val); types: a1: table, a2: string
    local v1 = true

    if u1299.Picked(a1, a2, 1) == nil then
        v1 = u1299.Picked(a1, a2, 2) ~= nil
    end

    return v1
end

function u1299.Picked(a1, a2, a3) -- Line: 700; upvalues: u1299 (val); types: a1: table, a2: string, a3: number
    local v1 = u1299.ExtsOf[a2]
    local v2 = v1 and v1[a3]

    if v2 then
        for i, j in v2 do
            if a1[j.Id] and not j.Extra then
                return j.Key
            end
        end
    end

    return nil
end

function u1299.KeySlots(a1) -- Line: 714; upvalues: u1299 (val); types: a1: number
    local v1 = 0

    for i, j in u1299.Keys.Levels do
        if j <= a1 then
            v1 = v1 + 1
        end
    end

    return v1
end

function u1299.KeyCurse(a1) -- Line: 724; upvalues: u1299 (val)
    return (math.max(a1.Curse or 1, u1299.Keys.Levels[1]))
end

function u1299.Find(a1) -- Line: 729; upvalues: u1299 (val); types: a1: string
    local v1 = u1299.ById[a1]

    if v1 then
        return v1, "node"
    end

    v1 = u1299.Ext[a1]

    if v1 then
        return v1, "ext"
    end

    v1 = u1299.Key[a1]

    if v1 then
        return v1, "key"
    end

    return nil, nil
end

function u1299.PriceOf(a1) -- Line: 746; upvalues: u1299 (val); types: a1: string
    local v1, v2 = u1299.Find(a1)

    if v2 == "node" then
        return v1.Cost or 0
    end

    if v2 ~= "ext" then
        if v2 == "key" then
            return u1299.Keys.Cost
        end

        return 0
    end

    local v3 = u1299.ById[v1.Node]

    if v3 then
        return (u1299.ExtCost(v3, v1.Tier))
    end

    return 0
end

function u1299.TagsOf(a1, a2) -- Line: 760; upvalues: u1299 (val); types: a1: string, a2: table
    local v1, v2
    local v3 = {}
    local v4 = u1299.Extensions[a1]

    for i, j in v4 and v4.Tags or {} do
        v3[j] = true
    end

    local v5 = u1299.ExtsOf[a1] or {}
    local v6 = nil
    local v7 = nil

    for k, n in v5, v6, v7 do
        v1 = nil
        v2 = nil

        for m, i5 in n, v1, v2 do
            if a2[i5.Id] then
                for i6, i7 in i5.Tags do
                    v3[i7] = true
                end
            end
        end
    end

    return v3
end

function u1299.TagCount(a1, a2, a3) -- Line: 779; upvalues: u1299 (val); types: a1: table, a2: string, a3: string?
    local v1
    local v2 = 0
    local v3 = nil
    local v4 = nil
    local v5, v6, v7 = a3, a1, a2

    for i in a1, v3, v4 do
        v1 = u1299.ById[i]

        if v1 then
            if not v1.ForTechnique then
                if u1299.TagsOf(i, v6)[v7] then
                    v2 = v2 + 1
                end
            elseif v1.ForTechnique == v5 and u1299.TagsOf(i, v6)[v7] then
                v2 = v2 + 1
            end
        end
    end

    return v2
end

local function anyOf(a1, a2) -- Line: 790; types: a1: table, a2: table
    for i, j in a2 do
        if a1[j] then
            return true
        end
    end

    return false
end

function u1299.Gated(a1) -- Line: 802; upvalues: u1299 (val)
    local v1 = a1 and u1299.ById[a1.Node]
    local v2 = false

    if v1 ~= nil then
        v2 = v1.ForTechnique ~= nil
    end

    return v2
end

function u1299.CheckExt(a1, a2) -- Line: 811; upvalues: u1299 (val)
    local v1

    if a2.Owned[a1.Id] then
        return "owned"
    end

    if a2.Given and a2.Given[a1.Id] then
        return "given"
    end

    local v2 = u1299.ById[a1.Node]

    if not v2 then
        return "unknown"
    end

    if v2.Later then
        return "later"
    end

    if not a2.Owned[v2.Id] then
        return "node"
    end

    if a1.Energy and a2.Energy == "none" then
        return "noenergy"
    end

    if not v2.Ritual then
        if not a1.Extra then
            for i6, i7 in u1299.ExtsOf[a1.Node][a1.Tier] do
                if i7 ~= a1 and not i7.Extra and a2.Owned[i7.Id] then
                    return "forked"
                end
            end
        end

        v1 = u1299.TierBefore(a1.Node, a1.Tier)

        if v1 > 0 and not u1299.Picked(a2.Owned, a1.Node, v1) then
            return "tier"
        end

        if a1.Bond and (tonumber(a2.Bond) or 0) < a1.Bond then
            return "bond"
        end

        if a2.Level < u1299.ExtCurse(v2, a1.Tier) then
            return "curse"
        end

        if a1.Tier == 3 and (a2.Output or 0) < u1299.MaxOutputNeeded(v2, a2) then
            return "output"
        end

        for i8, i9 in a1.Needs or {} do
            if not a2.Owned[i9] then
                return "needs"
            end
        end

        for i10, i11 in a1.Pair or {} do
            if not a2.Owned[i11] then
                return "pair"
            end
        end

        if a2.Points < u1299.ExtCost(v2, a1.Tier) then
            return "cp"
        end

        return nil
    end

    if a2.Tamed and a2.Tamed[v2.Ritual] then
        if not a1.Extra then
            for i, j in u1299.ExtsOf[a1.Node][a1.Tier] do
                if j ~= a1 and not j.Extra and a2.Owned[j.Id] then
                    return "forked"
                end
            end
        end

        v1 = u1299.TierBefore(a1.Node, a1.Tier)

        if v1 > 0 and not u1299.Picked(a2.Owned, a1.Node, v1) then
            return "tier"
        end

        if a1.Bond and (tonumber(a2.Bond) or 0) < a1.Bond then
            return "bond"
        end

        if a2.Level < u1299.ExtCurse(v2, a1.Tier) then
            return "curse"
        end

        if a1.Tier == 3 and (a2.Output or 0) < u1299.MaxOutputNeeded(v2, a2) then
            return "output"
        end

        for k, n in a1.Needs or {} do
            if not a2.Owned[n] then
                return "needs"
            end
        end

        for m, i5 in a1.Pair or {} do
            if not a2.Owned[i5] then
                return "pair"
            end
        end

        if a2.Points < u1299.ExtCost(v2, a1.Tier) then
            return "cp"
        end

        return nil
    end

    return "ritual"
end

function u1299.CheckKey(a1, a2) -- Line: 878; upvalues: u1299 (val)
    if a2.Owned[a1.Id] then
        return "owned"
    end

    if a1.Energy and a2.Energy == "none" then
        return "noenergy"
    end

    if a1.Techs and not table.find(a1.Techs, a2.Technique or "") then
        return "technique"
    end

    if a2.Level < u1299.KeyCurse(a1) then
        return "curse"
    end

    local v1 = 0

    for i in a2.Owned do
        if u1299.Key[i] then
            v1 = v1 + 1
        end
    end

    if u1299.KeySlots(a2.Level) <= v1 then
        return "slots"
    end

    if a1.Tag
        and (u1299.TagCount(a2.Owned, a1.Tag, a2.Technique)) < (a1.Count or 1) then
        return "tags"
    end

    if a1.Needs then
        for j, k in a1.Needs do
            if a2.Owned[k] then
                if false then
                    return "needs"
                end

                if a2.Points < u1299.Keys.Cost then
                    return "cp"
                end

                return nil
            end
        end

        if true then
            return "needs"
        end
    end

    if a2.Points < u1299.Keys.Cost then
        return "cp"
    end

    return nil
end

function u1299.CheckAny(a1, a2) -- Line: 913; upvalues: u1299 (val); types: a1: string
    local v1, v2 = u1299.Find(a1)

    if v2 == "node" then
        return u1299.Check(v1, a2)
    end

    if v2 == "ext" then
        return u1299.CheckExt(v1, a2)
    end

    if v2 == "key" then
        return u1299.CheckKey(v1, a2)
    end

    return "unknown"
end

function u1299.Settle(a1, a2) -- Line: 928; upvalues: u1299 (val); types: a1: table
    local v1, v2, v3, v4, v5, v6, v7
    local v8 = {}
    local Technique = a2 and a2.Technique
    local v9 = true
    local v10 = a1

    while v9 do
        v9 = false
        v6 = nil
        v7 = nil

        for i in v10, v6, v7 do
            v1, v2 = u1299.Find(i)
            v3 = true

            if v2 == "node" then
                for i7, i8 in v1.Needs or {} do
                    if not v10[i8] then
                        v3 = false
                    end
                end

                if v3 and v1.NeedsAny then
                    for i9, i10 in v1.NeedsAny do
                        if v10[i10] then
                            if false then
                                v10[i] = nil
                                table.insert(v8, i)

                                v9 = true
                            end

                            break
                        end
                    end

                    v3 = false
                end
            elseif v2 == "ext" then
                v4 = u1299.TierBefore(v1.Node, v1.Tier)
                v5 = false

                if v10[v1.Node] ~= nil then
                    v5 = true

                    if v4 ~= 0 then
                        v5 = u1299.Picked(v10, v1.Node, v4) ~= nil
                    end
                end

                v3 = v5

                for n, m in v1.Needs or {} do
                    if not v10[m] then
                        v3 = false
                    end
                end

                for i5, i6 in v1.Pair or {} do
                    if not v10[i6] then
                        v3 = false
                    end
                end
            elseif v2 == "key" then
                if v1.Tag
                    and (u1299.TagCount(v10, v1.Tag, Technique)) < (v1.Count or 1) then
                    v3 = false
                end

                if v1.Needs then
                    for j, k in v1.Needs do
                        if v10[k] then
                            if false then
                                v3 = false
                            end

                            if not v3 then
                                v10[i] = nil
                                table.insert(v8, i)

                                v9 = true
                            end

                            break
                        end
                    end

                    if true then
                        v3 = false
                    end
                end
            end

            if not v3 then
                v10[i] = nil
                table.insert(v8, i)

                v9 = true
            end
        end
    end

    return v8
end

u1299.Retired = {
    ["art_domain.focus"] = true,
    ["art_domain.pulse"] = true,
    ["art_domain.linger"] = true,
    ["art_domain.collapse"] = true,
    ["art_domain.m"] = true,
    ["art_rct.limb"] = true,
    ["art_rct.shell"] = true,
    ["art_rct.m"] = true,
    ["art_simple.mobile"] = true,
    ["art_simple.shelter"] = true,
    ["art_simple.m"] = true,
    ["art_amp.steady"] = true,
    ["art_veil.oneway"] = true,
    ["art_veil.lure"] = true,
    ["art_veil.sealed"] = true,
    ["art_veil.chant"] = true,
    ["art_veil.ward"] = true,
    ks_monk = true,
    ["flw_well.lean"] = true,
    ["flw_output.finesse"] = true,
    ["flw_output.over"] = true,
    ["flw_output.mercy"] = true,
    ["flw_zone.chain"] = true,
    ["def_read.stagger"] = true,
    ["def_counter.mirror"] = true,
    ["def_guard.wall"] = true,
    ["def_guard.anchor"] = true,
    ["def_breath.iron"] = true,
    ["def_burst.breaker"] = true,
    ["def_slip.perfect"] = true,
}
v9 = {
    str_triple = "advance spin rise fast heavy",
    str_rush = "feint shoulder long carry check",
    str_axe = "long double air fissure crush",
    str_upkick = "ground spiral moon chase spike",
    str_stone = "skip hand heavy curve lit",
    str_hook = "reel body aim bounce wind",
    str_barrage = "walk gatling counter launch shred",
    str_dropdown = "long double air crater bounce",
    str_repress = "wall drag pin quake release",
    str_divergent = "late double point ruin launch guard",
    str_slam = "ground reach roll crush bounce",
    str_dropkick = "missile stomp rebound wall pin",
    str_flurry = "ground long air choice flash m",
    str_uproot = "shield shatter roll pillar crack",
    str_turbo = "grab wall long choice pass m",
    str_suplex = "german tornado running bridge toss",
    str_palm = "focus wide delay pull repel",
    str_skyfall = "high meteor far zone toss",
    str_aftershock = "stomp long detonate spread stagger m",
    str_piledriver = "leap quick sky crater stun m",
    str_snapback = "long double pull slam juggle",
    str_cyclone = "tornado vortex blade fling dizzy m",
    bl_batto = "iai long double late bleed",
    bl_guard = "long deflect walk flash disarm",
    bl_viper = "twin throw long strong numb",
    bl_moon = "volley ground slow bleed return",
    bl_whirl = "twin walk wide deflect bleed",
    bl_shade = "ink double hold back venom",
    bl_three = "five one step expose launch",
    bl_rising = "up double fall crater air",
    bl_flurry = "chain long ink venom bleed m",
    bl_rend = "long twin spin burn rift",
    bl_fullmoon = "wide walk swift bleed echo m",
}
v10 = nil
local v11 = nil

for i17, i18 in v9, v10, v11 do
    for i19 in string.gmatch(i18, "%S+") do
        u1299.Retired[i17 .. "." .. i19] = true
    end
end

v9 = {
    lim_red = "max twin collapse",
    lim_blue = "orbit tether",
    lim_purple = "lance drift bloom remnant wake",
    shr_dismantle = "volley ground delay",
    shr_web = "tight",
    shr_cleave = "measure verdict",
    shr_fuga = "rain blade",
    dis_blast = "spray meteor",
    dis_burst = "pounce grip through",
    bw_swap = "silent",
    inv_invert = "twoway",
    ced_blast = "sniper spread",
    bld_meteorite = "shot orbit",
    bld_scale = "stack focus",
    bld_slicing = "whip",
    bld_piercing = "rapid",
    bld_supernova = "focus",
    prj_rush = "turn lock",
    prj_barrage = "long short coffin",
    ts_dogs = "pack return",
    ts_rabbits = "decoy burrow breed",
    ts_serpent = "guard",
    ts_elephant = "flood charge quick",
    csm_summon = "armour",
    ext_ladder = "call seal sanct",
    rik_call = "partial full",
    rik_bite = "drag",
    rik_arsenal = "wield",
    rik_crush = "toss",
    art_domain = "compact direct",
}
v10 = nil
v11 = nil

for i20, i21 in v9, v10, v11 do
    for i22 in string.gmatch(i21, "%S+") do
        u1299.Retired[i20 .. "." .. i22] = true
    end
end

u1299.Retired.ts_full = true
u1299.Retired.inv_guard = true
u1299.Retired["inv_guard.m"] = true
u1299.Retired.inv_fall = true
u1299.Retired["inv_fall.m"] = true
u1299.Retired.ced_charge = true
u1299.Retired["ced_charge.m"] = true
u1299.Retired.lim_leap = true
u1299.Retired["lim_leap.second"] = true
u1299.Retired["lim_leap.strike"] = true
u1299.Retired["lim_leap.m"] = true
u1299.Retired["lim_blue.leap"] = true
u1299.Retired.art_rto = true
u1299.Retired["art_rto.purity"] = true
u1299.Retired["art_rto.efficiency"] = true
u1299.Retired["art_rto.extinguish"] = true
u1299.Retired.rik_queen = true
u1299.Retired["rik_queen.m"] = true

for i23, i24 in {} do
    u1299.Retired[i24] = true
end

u1299.Retired["ts_dogs.total"] = true

function u1299.Tidy(a1, a2) -- Line: 1075; upvalues: u1299 (val); types: a1: table, a2: string?
    local v1, v2, v3, v4
    local v5 = {}

    for i in a1 do
        if u1299.Retired[i] then
            table.insert(v5, i)
        end
    end

    for j, k in v5 do
        a1[k] = nil
    end

    local v6 = {}
    local ExtsOf = u1299.ExtsOf
    local v7 = nil
    local v8 = nil
    local v9, v10 = a1, a2

    for n, m in ExtsOf, v7, v8 do
        for i5 = 1, 2 do
            v2 = {}
            v3 = m[i5] or {}

            for i6, i7 in v3 do
                if v9[i7.Id] and not i7.Extra then
                    table.insert(v2, i7)
                end
            end

            if #v2 > 1 then
                v3 = v2[1]

                for i8, i9 in v2 do
                    if i9.Was == nil then
                        v3 = i9
                        break
                    end
                end

                for i10, i11 in v2 do
                    if i11 ~= v3 then
                        table.insert(v6, i11.Id)
                    end
                end
            end
        end
    end

    local v11 = v6
    v7 = nil
    v8 = nil

    for i12, i13 in v11, v7, v8 do
        v9[i13] = nil
        table.insert(v5, i13)
    end

    repeat
        v11 = {}
        v8 = nil
        v4 = nil

        for i14 in v9, v8, v4 do
            v6 = u1299.Ext[i14]
            v1 = if not v6 then 0 else u1299.TierBefore(v6.Node, v6.Tier)

            if v6 and v1 > 0 and u1299.Picked(v9, v6.Node, v1) == nil then
                table.insert(v11, i14)
            end
        end

        for i15, i16 in v11 do
            v9[i16] = nil
            table.insert(v5, i16)
        end
    until #v11 == 0

    if v10 ~= nil and #v5 > 0 then
        local v12
        v11 = if v10 == "" then nil else v10
        v7 = {}

        for i17 in v9 do
            v12 = u1299.Key[i17]

            if v12
                and v12.Tag
                and (u1299.TagCount(v9, v12.Tag, v11)) < (v12.Count or 1) then
                table.insert(v7, i17)
            end
        end

        for i18, i19 in v7 do
            v9[i19] = nil
            table.insert(v5, i19)
        end
    end

    return v5
end

local u1133 = setmetatable(
    {},
    {__mode = "k"}
)

function u1299.OwnedOf(a1) -- Line: 1151; upvalues: playerOf (val), u1133 (val)
    local v1 = playerOf(a1)

    if not v1 then
        return {}
    end

    local Attribute = v1:GetAttribute("TreeOwned")
    local v2 = u1133[v1]

    if v2 and v2.raw == Attribute then
        return v2.set
    end

    v2 = {}

    if type(Attribute) == "string" then
        for i in string.gmatch(Attribute, "[^,]+") do
            v2[i] = true
        end
    end

    u1133[v1] = {raw = Attribute, set = v2}

    return v2
end

function u1299.Mod(a1, a2, a3) -- Line: 1172; upvalues: u1299 (val); types: a2: string, a3: number
    return u1299.Picked(u1299.OwnedOf(a1), a2, a3)
end

function u1299.HasKey(a1, a2) -- Line: 1176; upvalues: u1299 (val); types: a2: string
    return u1299.OwnedOf(a1)[a2] == true
end

function u1299.TagCountOf(a1, a2) -- Line: 1180; upvalues: playerOf (val), u1299 (val); types: a2: string
    local v1 = playerOf(a1)
    local Attribute = v1 and v1:GetAttribute("Technique")

    return u1299.TagCount(u1299.OwnedOf(a1), a2, if type(Attribute) ~= "string" then nil else Attribute)
end

u1299.Casts = {Invert = {Node = "inv_invert", Tier = 1, Keys = {quick = 4, pulse = 3}}}
u1299.Again = {
    Teleport = "TeleportAgain",
    ["Piercing Blood"] = "BloodTether",
    ["Summon Curse"] = "CurseCommand",
    ["Call Rika"] = "RikaOut",
    ["Web Dismantle"] = "ShrineSplit",
    ["Lapse Blue"] = "LapseBlue",
    ["Hollow Purple"] = "PurpleForming",
}
u1299.FreeIn = {
    ["Divine Dogs"] = "ShadowPool",
    ["Rabbit Escape"] = "ShadowPool",
    ["Great Serpent"] = "ShadowPool",
    ["Max Elephant"] = "ShadowPool",
    Nue = "ShadowPool",
    Toad = "ShadowPool",
    ["Piercing Ox"] = "ShadowPool",
    Mahoraga = "ShadowPool",
    ["Round Deer"] = "ShadowPool",
    Flood = "ShadowPool",
    ["Call Rika"] = "RikaQueen",
    Bite = "RikaQueen",
    Arsenal = "RikaQueen",
    ["Rika Crush"] = "RikaQueen",
}

function u1299.CastOf(a1, a2, a3)
    -- Line: 1230
    -- upvalues: u1299 (val), playerOf (val)
    -- types: a2: string, a3: number
    local v1
    local v2 = u1299.Again[a2]
    local v3 = u1299.FreeIn[a2]

    if not v2 and not v3 then
        v3 = u1299.Casts[a2]
        v2 = if not v3 then nil else u1299.Mod(a1, v3.Node, v3.Tier)
        v1 = if not v3 then nil else if not v2 then nil else v3.Keys[v2]

        if type(v1) == "number" then
            return v1
        end

        return a3
    end

    v1 = playerOf(a1)
    local Character = if not v1 then
        if typeof(a1) ~= "Instance" then nil else if not a1:IsA("Model") then nil else a1
    else
        v1.Character

    if Character then
        if v2 and Character:GetAttribute(v2) == true then
            return 0
        end

        if v3 and Character:GetAttribute(v3) == true then
            return 0
        end
    end

    v3 = u1299.Casts[a2]
    v2 = if not v3 then nil else u1299.Mod(a1, v3.Node, v3.Tier)
    v1 = if not v3 then nil else if not v2 then nil else v3.Keys[v2]

    if type(v1) == "number" then
        return v1
    end

    return a3
end

return u1299