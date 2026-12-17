-- Script path: game:GetService("ReplicatedStorage").BuildMaker.Titan.SkillBook
-- Decompile time: 8.84 ms

local u0 = {
    Upkick = {
        Icon = "rbxassetid://87504514060710",
        Text = "A rising kick. If it lands they get launched, and you jump up after them.",
    },
    ["Hook Shot"] = {
        Icon = "rbxassetid://91134779218863",
        Text = "A hooking grab. Grab them, charge your fist with cursed energy and send them flying.",
        Raw = "A hooking grab. Grab them, wind up a full-strength punch and send them flying.",
    },
    ["Bullet Barrage"] = {
        Icon = "rbxassetid://82559349185464",
        Text = "Step in with a fast flurry of punches. The last one's heavy and knocks them back.",
    },
    Repress = {
        Icon = "rbxassetid://94936820779819",
        Text = "Grab them, drag them along the ground and slam them into it.",
    },
    Rush = {
        Icon = "rbxassetid://136740884418398",
        Text = "A shoulder charge. After a short coil you burst where you're aiming, steering slightly as you go, and the first person you meet is driven along on your shoulder and thrown, or pinned to a wall for a moment if you drive them into one. A guard takes the hit and stops you dead, a parry staggers you.",
    },
    ["Divergent Fist"] = {
        Icon = "rbxassetid://120200322764963",
        Short = "Divergent",
        Text = "Wind up a heavy right punch loaded with cursed energy. The fist hits first, then a moment later the energy hits again, goes through any guard and throws them. If the first hit's blocked or dodged, there's no second one.",
        Raw = "Wind up a heavy right punch. The fist hits first, then a second impact hits a moment later, goes through any guard and throws them. If the first hit's blocked or dodged, there's no second one.",
    },
    ["Drop Kick"] = {
        Icon = "rbxassetid://127628911878665",
        Text = "Jump feet first where you're aiming. Anyone in the way eats a two-footed kick that breaks their guard and throws them, and you bounce off them. Hit a wall and it breaks.",
    },
    Flurry = {
        Icon = "rbxassetid://100546424013362",
        Text = "Step in with a straight. If it lands you follow up with a combo and a kick that launches them, then jump up and knock them back down.",
    },
    Uproot = {
        Icon = "rbxassetid://81846407426740",
        Text = "Rip a slab out of the ground and throw it where you're aiming. It hits whoever it reaches plus anyone near them, and breaks whatever it hits. You need ground under you.",
    },
    ["Counter Kick"] = {
        Icon = "rbxassetid://105810430576521",
        Text = "Brace for a second. If someone hits you then, you knock it away and counter with a kick, a straight and a last hit that knocks them back. If nothing comes, you're left open.",
    },
    ["Blood Meteorite"] = {
        Icon = "rbxassetid://91937930024676",
        Short = "Meteorite",
        Text = "Blood Manipulation. Shoot hardened blood shards from your palms one after another, each going wherever you're aiming. A volley costs about a tenth of your blood. You can walk while firing. Use it in the air and you hang upside down and shoot downward. You fire more with Flowing Red Scale on.",
    },
    ["Slicing Exorcism"] = {
        Icon = "rbxassetid://107765672274607",
        Short = "Slicing",
        Text = "Blood Manipulation. Your left hand whips out a long, thin stream of blood that gets wider as it flies, cutting everyone it hits and making them bleed. Press again right after and your right hand throws a slower spinning disc that cuts through anyone it hits, for no extra cursed energy and a bit more blood. Each throw costs under a tenth of your blood. Parries stop both.",
    },
    ["Piercing Blood"] = {
        Icon = "rbxassetid://89875311042792",
        Short = "Piercing",
        Text = "Blood Manipulation. Compress blood between your palms (Convergence) and fire it as one super thin, super fast line. It goes through everyone in its path, and only walls and the ground stop it. It bends toward anyone close to your aim, and for a moment after firing you can swing it around to cut people. Then the recoil flips you backward. Costs about a sixth of your blood, and you can't use it while Anemic. It can't be parried. Right-click as it starts to feint. Faster with Flowing Red Scale. Stronger with output, and it can take a limb.",
    },
    ["Flowing Red Scale"] = {
        Icon = "rbxassetid://95061441569898",
        Short = "Red Scale",
        Text = "Blood Manipulation. Crank up your heart rate and blood pressure. For fifteen seconds your Strength, Agility and Output go up (more with higher output), and spilled blood comes back to you faster. It drains blood the whole time and ends if you run out. Press again to turn it off. Can't use it while Anemic.",
    },
    Supernova = {
        Icon = "rbxassetid://74201440996766",
        Text = "Blood Manipulation. Blood orbs gather all around you while you brace, and only getting knocked down stops it. Then they burst into blood needles in every direction, hitting and poisoning anyone in range with a clear line to you. Costs a third of your blood, and you can't use it while Anemic. Right-click as it starts to feint. Needs a full Zone.",
    },
    ["Frame Rush"] = {
        Icon = "rbxassetid://104073329660224",
        Text = "Projection Sorcery. Split a second into 24 frames and run the path you planned. Each press plans a straight run toward where you're looking, with the frames drawn out in front of you for everyone to see, and you don't turn until you press again. Press again mid-run to speed up, up to five times, each with a sonic boom. Run through someone and your palm tags them: they freeze in a pane of glass behind you, and a second later it shatters and the hit lands, harder the faster you were going. Dashing dodges the tag and parrying turns it, but blocking does nothing. Run into a wall and you freeze for a second yourself.",
    },
    ["Divine Dogs"] = {
        Icon = "rbxassetid://126506674609722",
        Text = "Ten Shadows. A white dog and a black dog come out of the shadows next to you. One rushes whoever you're facing and claws them, then the other does, and they sink back into the shadows. They can be hurt while they're out, and if one dies you can't summon them for a long time. Hold it (Full Summoning) and they stay out and fight with you, circling whoever you're fighting, the white one biting and the black one clawing, until one dies or you press it again. Keeping them out drains your cursed energy.",
    },
    ["Rabbit Escape"] = {
        Icon = "rbxassetid://101566100479333",
        Short = "Rabbits",
        Text = "Ten Shadows. A pile of white rabbits pops up around you and hides you. For a few seconds nobody can see you and you're really fast. Attack and the rabbits rush whoever you're fighting, kicking them and clinging on. One hit kills a rabbit. Hold it (Full Summoning) and six stay out hopping around you, jumping at whoever you're fighting to kick them or clinging on to slow them, until they're all dead or you press it again. Keeping them out drains your cursed energy.",
    },
    ["Great Serpent"] = {
        Icon = "rbxassetid://96723695187052",
        Short = "Serpent",
        Text = "Ten Shadows. A huge serpent swims under the ground around you. Look at someone and it shoots over, bursts up under them, grabs them in its jaws, shakes them and throws them. Hold it (Full Summoning) and it stays out, hiding underground below you. It marks the spot under whoever you're fighting, and if they're still on it when it bursts up it grabs, bites and throws them, then snaps at anyone nearby before going back under. Press it again to send it back. Keeping it out drains your cursed energy.",
    },
    ["Max Elephant"] = {
        Icon = "rbxassetid://89369474644081",
        Short = "Elephant",
        Text = "Ten Shadows. A red mark shows up where you're looking. Press again to drop it there, or wait and it drops on its own. An elephant falls out of the sky onto the mark and crushes whoever's under it. Hold it (Full Summoning) and it lands next to you and follows you around, stomping anyone who gets close and spraying water at anyone further away, until it dies or you press it again. Keeping it out drains your cursed energy.",
    },
    Nue = {
        Icon = "rbxassetid://115666636168452",
        Text = "Ten Shadows. Tap it and a big lightning bird shoots out of your shadow and dives on whoever's under your crosshair, clawing and zapping them for a short stun, then it's gone. Hold it (Full Summoning) and it stays out flying above you, diving on whoever you're fighting and zapping groups that bunch up, until it dies or you press it again. Keeping it out drains your cursed energy. While it's out, press G and it grabs you and flies you around: steer with the camera, Space to go up, Ctrl to go down, click for lightning, G to let go.",
    },
    Toad = {
        Icon = "rbxassetid://108565408695059",
        Text = "Ten Shadows. Tap it and a toad pops out of your shadow and shoots its tongue at whoever's under your crosshair. It wraps them up and reels them in right in front of you, holds them a moment so you can hit them, then lets go and sinks. A well-timed dodge gets out of it, and it can't pull bosses. Hold it (Full Summoning) and it sits on your shoulder watching your back. When a hit's about to land, its tongue yanks you out of the way so it misses, then it needs a few seconds before it can do it again. It's got very little health. Keeping it out drains your cursed energy.",
    },
    ["Piercing Ox"] = {
        Icon = "rbxassetid://72847958187817",
        Short = "Ox",
        Text = "Ten Shadows. Tap it and a huge ox bursts out of the ground behind you and charges straight at whoever's under your crosshair, running over anyone in the way. It only goes in a straight line, and the longer the run, the harder it hits. A long charge knocks them down and breaks their guard. Hold it (Full Summoning) and it stays out with you, backing up, pawing the ground and charging whoever you're fighting over and over, until it dies or you press it again. Keeping it out drains your cursed energy.",
    },
    ["Round Deer"] = {
        Icon = "rbxassetid://109546430161796",
        Short = "Deer",
        Text = "Ten Shadows. Tap it and a big four-eyed deer with antlers comes up out of your shadow in front of you. Touch its nose for a moment (stand still) to heal a quarter of your health and clear burning, poison and bleeding. Getting hit while touching it cancels it, and in a fight each touch within a minute heals less than the last. Hold it (Full Summoning) and it stays out and follows you. Every few seconds it heals you and nearby party members a bit, sometimes its antlers snuff out a technique aimed at you, and curses near it get burned by its positive energy. It heals itself, but if it dies you can't summon it for a long time. Keeping it out drains your cursed energy. You have to tame it in its ritual first.",
    },
    Flood = {
        Icon = "rbxassetid://139454416813262",
        Text = "Ten Shadows. Max Elephant's water, no elephant. Do its hand sign and a high-pressure jet of water shoots where you're aiming, through everyone in the line. It pushes them back and soaks them: soaked people can't catch fire, and a Blood Manipulation user's thrown blood falls apart. Blocking just slides you back, and walls stop it. Needs Max Elephant tamed.",
    },
    ["Jacob's Ladder"] = {
        Icon = "rbxassetid://138888063206408",
        Short = "Ladder",
        Text = "Technique Extinguishment. Hold to charge. A trumpet of light shows up in your hand and a mark appears where you're looking, getting wider the longer you hold. How much you can charge depends on your output: only a little at first, the full thing at 200 output. Let go and a circle of light opens in the sky over the mark and a pillar of light comes down. Charge it for twenty seconds without getting hit, at 200 output and 100% control, and it kills any cursed spirit under it outright. Anything less still wrecks curses. It isn't only curses it hurts: anyone under it catches fire and keeps burning for as long as they're in the light, and they can barely walk out of it. Sorcerers can't use cursed energy for up to 34 seconds after it hits (players about 5, and they get most of it back after). Getting hit while charging resets it. A tap's cooldown is 40 s, a full charge's is 5 minutes.",
    },
    ["Judgement Cross"] = {
        Icon = "rbxassetid://88090114668257",
        Short = "Judgement",
        Text = "Technique Extinguishment. Raise your hands and light traces a giant cross in the air next to you, then fills it in. Grab it and throw it where you're aiming. It flies almost straight, impales the first person it hits, carries them off and pins them to a wall or the ground. After they get free it stays stuck in them as long as their cursed energy's locked: they bleed, can't use any, and you can see where they are. Anyone else in the way gets knocked aside. Blocking shatters it (and the guard might break too), and parrying turns it away. It takes a moment to build, and getting hit before you throw it breaks it.",
    },
    Unseal = {
        Icon = "rbxassetid://107938021935828",
        Text = "Technique Extinguishment. Your hand fills with light for four seconds and no barrier can hold you: you walk through veils and simple domains like you already do with domain walls. Press again where a barrier meets the ground and hold your palm there for a second and a half to break it. A closed domain shatters like it lost a clash, and a veil opens up. Touch an ally stuck in a technique (frozen in glass, tied up in blood, in a curse's grip, held in the void) and they're freed. Getting hit pulls your palm off the barrier.",
    },
    ["Angelic Flight"] = {
        Icon = "rbxassetid://108495772041745",
        Short = "Flight",
        Text = "Technique Extinguishment. Fly wherever you're looking, up and down included, leaving sparkles and feathers behind. Fly into someone and they get hit and knocked down, but the cooldown's longer. You can't take off while you're in a fight.",
    },
    ["Crosses of Light"] = {
        Icon = "rbxassetid://107741792278923",
        Short = "Crosses",
        Text = "Technique Extinguishment. A short blast on the trumpet of light. Glowing crosses form in rows around you, then fly one after another where you're aiming. Each one goes straight through everyone in the way (only walls stop them) and makes them bleed. A cross stays stuck in whoever it hits, and while it's there (five seconds, up to ten with more output) they can't use cursed energy. Blocking catches a cross, and parrying turns one away. Cursed spirits take way more damage from them. The first one to hit someone knocks them back a step.",
    },
    ["Summon Curse"] = {
        Icon = "rbxassetid://121376571125778",
        Short = "Summon",
        Text = "Cursed Spirit Manipulation. Tap it and a random one of your curses comes out of a black portal next to you and attacks whoever you're fighting. Hold it to open a list of your curses and pick one before it closes. Each one fights like it used to but runs on your stats, so it's weaker than it was and gets stronger as you do. If it dies while it's out, it's gone for good. Your grade decides how many you can have out at once. Beat a cursed spirit and hold E on the orb it drops to swallow it.",
    },
    ["Frame Barrage"] = {
        Icon = "rbxassetid://114618108100261",
        Short = "Barrage",
        Text = "Projection Sorcery. Reach for whoever's right in front of you and tag them with your palm. They're locked in place for twenty hits in under three seconds and can't fall until it's over. On the last hit they freeze in a pane of glass, and as you turn away it shatters and throws them. Dashing dodges the tag and parrying turns it, but blocking does nothing. If anyone hits you mid-barrage it ends and they're freed. If nobody's close enough you lunge forward and tag whoever you run into.",
    },
    ["Air Frames"] = {
        Icon = "rbxassetid://127112211252170",
        Text = "Projection Sorcery. Sweep your hand and the air in front of you freezes into four frames in a row. Press again, or wait a moment, and you punch straight through them. Each one bursts down the line, blasting anyone inside along it and up into the air. Blocking stops it.",
    },
    ["Afterimage Ring"] = {
        Icon = "rbxassetid://111105122154464",
        Short = "Ring",
        Text = "Projection Sorcery. Tag whoever's right in front of you and they freeze in place. Copies of you show up in a ring around them and you all punch them from every side at once. On the last punch every fist lands together and they freeze in a pane of glass. When it shatters they get thrown, and you slide out through where they were. Dashing dodges the tag and parrying turns it, but blocking does nothing. If anyone hits you during it, it ends and they're freed. If nobody's close enough you lunge and tag whoever you run into.",
    },
    ["Stone Throw"] = {
        Icon = "rbxassetid://120192834527503",
        Text = "Kick a stone up off the ground and pitch it. It goes far and fast and drops a little. You need ground under you.",
    },
    ["Drop Down Kick"] = {
        Icon = "rbxassetid://116584880788325",
        Short = "Drop Down",
        Text = "A low grab. If it catches someone, you flip over in the air and drop your heel on them, slamming them flat, guard or not.",
    },
    ["Barrage Slam"] = {
        Icon = "rbxassetid://70685259460029",
        Text = "Throw yourself sideways into a spinning wheel of punches that locks whoever's in front of you, and the last one slams them into the ground and breaks their guard. In the air it's a grab instead: whoever it catches gets swung over your head and thrown at the ground.",
    },
    ["Turbo Combo"] = {
        Icon = "rbxassetid://116677192989278",
        Text = "A double kick. If it lands you go into a long combo, slam them into the ground twice, and finish with a hit that knocks them back.",
    },
    Burst = {
        Icon = "rbxassetid://72460143877808",
        Text = "Bring both fists down and a shockwave knocks everyone near you away. Works while you're stunned, but not while you're held, grabbed or knocked down.",
    },
    ["Axe Kick"] = {
        Icon = "rbxassetid://83811614945369",
        Text = "A jumping heel drop that splits the ground in front of you. Whoever's under your heel gets slammed down, and anyone nearby gets hit by the shockwave. Can't be interrupted once it starts.",
    },
    ["Rending Palm"] = {
        Icon = "rbxassetid://73972737504153",
        Text = "Charge both palms, close the gap in one fast step and let out a cone of force that breaks guards and throws people.",
    },
    Aftershock = {
        Icon = "rbxassetid://87991814105361",
        Text = "A flying kick. If it lands they keep taking hits for a second and a half, and blocking doesn't help.",
    },
    Skyfall = {
        Icon = "rbxassetid://100499416235492",
        Text = "Blink in front of whoever's ahead of you, grab them, fly up and slam back down into the ground with them.",
    },
    Snapback = {
        Icon = "rbxassetid://127510107701098",
        Text = "An uppercut launches them up on a cord, leaves them hanging for a moment, then yanks them back down hard.",
    },
    Suplex = {
        Icon = "rbxassetid://101482557705813",
        Text = "A grab. If it catches them, you lift them over your head and slam them down in front of you.",
    },
    Piledriver = {
        Icon = "rbxassetid://139052742531330",
        Text = "A grab. If it catches them, you flip them upside down and drive them head first into the ground.",
    },
    ["Triple Kick"] = {
        Icon = "rbxassetid://129354960904482",
        Text = "Three kicks while walking forward. The last one knocks them back.",
    },
    ["Cyclone Sweep"] = {
        Icon = "rbxassetid://97433136093516",
        Text = "Drop into a spinning sweep. For two and a half seconds it keeps hitting anyone it touches and pulls them in. You can steer it, and it can't be interrupted.",
    },
    ["Batto Draw"] = {
        Icon = "rbxassetid://87265479706226",
        Text = "Katana. Grip the hilt, wait a beat, then dash past whoever's in the way. The cut lands a moment later.",
    },
    ["Evening Moon"] = {
        Icon = "rbxassetid://99257595849191",
        Text = "Katana. One swing sends out a crescent slash that goes through everyone until it hits a wall.",
    },
    ["Three Stroke"] = {
        Icon = "rbxassetid://94693080371642",
        Text = "Katana. Three heavy cuts, stepping in on each one. The last one breaks guards and knocks them back.",
    },
    ["Rising Cut"] = {
        Icon = "rbxassetid://133310259441727",
        Text = "Katana. An upward cut that carries whoever it catches into the air with you, then you slam them back down into the ground.",
    },
    ["Whirling Cut"] = {
        Icon = "rbxassetid://75298689449452",
        Text = "Katana. Spin in place with your blade out, hitting all around you.",
    },
    ["Moon Guard"] = {
        Icon = "rbxassetid://132034985366915",
        Text = "Katana. A counter stance. If someone hits you during it, you knock it away and cut them from behind before they recover.",
    },
    ["Full Moon"] = {
        Icon = "rbxassetid://116093320196357",
        Text = "Katana. Seven cuts in under three seconds on whoever's in front of you, then one last full-circle cut through them. Can't be interrupted.",
    },
    ["Rending Moon"] = {
        Icon = "rbxassetid://84355022071815",
        Text = "Katana. Crouch low and swing all the way around in one stroke, cutting everyone near you. The ground in front splits open in a long glowing line, and anyone on it gets cut again.",
    },
    ["Viper Fang"] = {
        Icon = "rbxassetid://109456008738250",
        Text = "Tanto. A low lunging stab that poisons them, a little even through a block.",
    },
    ["Shade Step"] = {
        Icon = "rbxassetid://74535193983332",
        Text = "Tanto. Vanish in a puff of ink and show up behind whoever's in front of you, stabbing them in the back through their guard. If nobody's there it's just a short blink.",
    },
    ["Blade Flurry"] = {
        Icon = "rbxassetid://124431613213227",
        Text = "Tanto. Blink onto them and hit a fast string of short cuts before they can fall.",
    },
    ["Claw Slam"] = {
        Icon = "rbxassetid://80854694118767",
        Short = "Claw",
        Text = "Axe. Big wind-up, then the hooked back of the axe head comes down on whoever's in front of you. It hooks around their guard, drags them in along the ground, and you heave them over your head and slam them down behind you.",
    },
    ["Triple Shot"] = {
        Icon = "rbxassetid://112554589227270",
        Short = "Triple",
        Text = "Bow. Draw three arrows at once and loose them in a spread: the middle one at whoever's under your aim, one on each side of it. Takes three arrows.",
    },
    ["Bow Rain"] = {
        Icon = "rbxassetid://117429729840682",
        Short = "Rain",
        Text = "Bow. Shoot an arrow high into the sky over where you're aiming. A red circle marks the spot, then fifteen arrows come down on it fast. Each one can be parried. Takes five arrows.",
    },
    ["Rapier Barrage"] = {
        Icon = "rbxassetid://110003661117135",
        Short = "Barrage",
        Text = "Rapier. Lunge in with a hard thrust, then stab seven more times. Every stab keeps them stuck where they are. It ends with a wide cut that knocks them back. A guard wears down under it, and a parry stops it.",
    },
    ["Double Shot"] = {
        Icon = "rbxassetid://115299513086629",
        Short = "Double",
        Text = "Glock. Aim at whoever's under your crosshair and shoot, spin the gun around, then shoot again. Both hit harder than a normal shot, and the second knocks them back.",
    },
    Cloudburst = {
        Icon = "rbxassetid://107449369520969",
        Short = "Burst",
        Text = "Playful Cloud. Reel the staff all the way back, flash forward to whoever you're looking at, and smack them flying to your right. They slam into any wall in the way. Getting hit while you wind up stops it, and it can be blocked or parried.",
    },
    ["Rain Lightning"] = {
        Icon = "rbxassetid://134626514123536",
        Short = "Rain",
        Text = "Kamutoke. Hold to charge, and a mark appears where you're looking, getting wider the longer you hold. Let go and one bolt of lightning comes down on whoever's under it, harder the longer you held. A guard doesn't stop it, and getting hit starts the charge over.",
    },
    ["Chains of Heaven"] = {
        Icon = "rbxassetid://135698834534203",
        Short = "Chains",
        Text = "Inverted Spear. Throw it straight out on its chain. It goes through everyone in the way and makes them bleed. Blocking doesn't stop it, only a parry does. Then you yank it back into your hand. You need the Chain of a Thousand Miles in your bag to throw it.",
    },
    ["Reversal Red"] = {
        Icon = "rbxassetid://124140488551433",
        Text = "Limitless, reversed. Build up a point of repelling force on your fingertip and fire it. Anything it touches gets blasted away, and whoever it hits directly loses a limb. Right-click while it's flying to set it off early, or right-click as it starts to feint. Stronger with output.",
    },
    ["Lapse Blue"] = {
        Icon = "rbxassetid://127407920018255",
        Text = "Limitless, amplified. A pull you can barely see. Aim at someone and they get dragged right to you, off balance and open for your next hit (dodging or parrying gets out of it, and bosses only budge a little). Aim at a spot and up to three people near it get pulled to you side by side. Fire Red while they're right in your face and time slows around them while it charges. Reaches further and pulls harder with output.",
    },
    ["Hollow Purple"] = {
        Icon = "rbxassetid://125410495205372",
        Text = "Limitless. Red in one hand, Blue in the other. Smash them together and fire the imaginary mass they make. It erases everything in its path, and anyone it touches loses a limb. Right-click while it's flying to set it off early, or right-click as it starts to feint. Grows with output: unstable at first, then hollow, then the full blast at its final stage. Needs a full Zone.",
    },
    Infinity = {
        Icon = "rbxassetid://115301683159800",
        Short = "Infinity",
        Text = "Limitless. Hold the key and a thin coat of Infinity wraps your body. Hits still land, but about a third lighter, and each one costs cursed energy (heavier hits cost more). It drops when you let go or run out. You can't attack, cast or charge while it's up. A domain's sure-hit, Domain Amplification, an adapted Mahoraga and World-Cutting Slash get through it. The Inverted Spear of Heaven goes through and breaks it.",
    },
    Teleport = {
        Icon = "rbxassetid://71988870827508",
        Text = "Limitless. Blink a short way in the direction you're moving, or straight ahead if you're standing still. Goes further with output.",
    },
    ["Unlimited Void"] = {
        Icon = "rbxassetid://106158339222109",
        Short = "Domain",
        Text = "Domain Expansion. Do the hand sign and your barrier closes a dome over everyone nearby, with an endless void inside. Anyone caught in it can't move or do anything while it lasts, and you hit harder. Simple Domain protects against it. Press again to drop it. Your technique burns out for a few seconds afterward. Needs a full Zone.",
    },
    Dismantle = {
        Icon = "rbxassetid://85907383240608",
        Text = "Shrine. Swipe your hand and a slash flies where you're aiming, cutting everyone in the way and leaving a gash in whatever it hits. Flick your mouse as you cast to pick the angle: sideways, straight down, or anything in between. Grows with output, and at its final stage it takes limbs.",
    },
    ["Web Dismantle"] = {
        Icon = "rbxassetid://125828593023904",
        Short = "Web",
        Text = "Throw out both hands and a web of slashes flies out, each hand's fan crossing the other's as they spread. Each strand cuts whoever it crosses, but nobody gets hit by more than four. Right-click as it starts to feint. Grows with output, and at its final stage it takes limbs.",
    },
    Fuga = {
        Icon = "rbxassetid://75860926454251",
        Short = "Fuga",
        Text = "Open: Fuga. Fire forms an arrow in your hands. Draw it like a bow, slow and steady, then let go. Wherever it hits explodes in fire. Anyone dead center dies, limbs get blown off, and everyone in the blast is thrown and set on fire. The wind blows people way out, then the vacuum sucks them back in, and trees and loose stuff get ripped up and thrown. Only getting knocked down stops the draw. Grows with output, and at its final stage the blast covers a huge area. Nothing can hurt you while you draw it. Needs a full Zone. Can't be used on missions.",
    },
    ["World-Cutting Slash"] = {
        Icon = "rbxassetid://109670177279188",
        Short = "World Cut",
        Text = "Shrine. Dismantle, but aimed at space itself. Hold the key to do the hand sign and say the words, \"Dragon Scales. Repulsion. Paired Falling Stars.\", while a thin line of light runs across the world along your aim where everyone can see it. Let go and everything on that line out to 250 studs gets cut. Blocks, parries and barriers don't stop it. It does heavy damage and takes a limb at any output, and anyone under half health gets cut in half (bosses lose a big chunk of health instead). Walls and trees split along it. Getting hit while you're talking cancels it. Costs half your Zone.",
    },
    ["Malevolent Shrine"] = {
        Icon = "rbxassetid://97095677845834",
        Short = "Domain",
        Text = "Domain Expansion: Malevolent Shrine. Put your hands together and your domain spreads out with your shrine behind you. Everyone inside gets cut over and over, wherever they are. Your Barrier decides the shape: low and it's a closed barrier nobody can cross, high enough and it's an open domain with no barrier that reaches way further. Press again to drop it. Needs a full Zone.",
    },
    ["Time Cell Moon Palace"] = {
        Icon = "rbxassetid://79677397376211",
        Short = "Domain",
        Text = "Domain Expansion: Time Cell Moon Palace. Your domain spreads out into a walkway of flesh leading up to a giant eye. Everyone inside has to follow your 24-frame rule. They lose health for every stud they move, and every attack or skill they start costs more. Your Barrier decides the shape: low and it fills the room you're in, higher and it's a closed barrier nobody can cross, high enough and it's an open domain with no barrier that reaches way further. Hold the key as you cast for a closed one where the rule takes more health. Press again to drop it. Needs a full Zone.",
    },
    ["Authentic Mutual Love"] = {
        Icon = "rbxassetid://120991158620036",
        Short = "Domain",
        Text = "Domain Expansion: Authentic Mutual Love. Your domain opens onto flat pale ground full of crosses, with knotted cords on the horizon and katanas falling out of the sky. Once it's fully open, hold the key and pick one of your copies. If that technique has a domain, your domain gets its sure-hit, and if it doesn't, its main move hits everyone inside every few seconds. Picking uses up the copy. Grab a katana off the ground and clicking with it casts a move from one of your copies. Needs a full Zone.",
    },
    ["Coffin of the Iron Mountain"] = {
        Icon = "rbxassetid://71375519436709",
        Short = "Domain",
        Text = "Domain Expansion: Coffin of the Iron Mountain. Your domain comes up as dark rock out of the ground, with lava breaking through the cracks, and everyone inside burns nonstop no matter what they do. Your Barrier decides the shape: low and it fills the room you're in, higher and it's a closed barrier nobody can cross, high enough and it's an open domain with a volcano behind you that reaches way further. Hold the key as you cast for a closed one with a stronger burn. Press again to drop it. Needs a full Zone.",
    },
    ["Fire Blast"] = {
        Icon = "rbxassetid://86543447319414",
        Short = "Fire Blast",
        Text = "Disaster Flames. Push out your hand, fire builds in your palm, then it shoots out as a blast where you're aiming. Whoever it hits gets thrown and set on fire, anyone near them gets caught in it, and the ground keeps burning. Use it while dodging and you throw it mid-flip instead, faster, flipping the way you dodged.",
    },
    Swap = {
        Icon = "rbxassetid://74760084983277",
        Text = "Boogie Woogie. Clap and you swap places with whoever you're looking at, and you each take the other's momentum and facing. Press again before the clap while looking at someone else and those two swap instead. Hold the key through the clap and nobody turns around, only places and momentum swap. Right-click before the clap to feint: your hands still clap and everyone hears it, but nothing moves. Stones you throw carry your cursed energy and glow. Press this while one's in the air or lying on the ground and you swap with the stone. Swap with a party member who's stuck in a grab and you take their place in it, along with whatever damage is left. Reaches further with output.",
    },
    Invert = {
        Icon = "rbxassetid://110269886086431",
        Text = "Inverse. While it's on, every hit you take is flipped: light punches do heavy damage and heavy hits barely do anything. Your own hits work normally. Nothing shows on you, so nobody knows which to use. Hits that are too weak or too strong for it land normally, and so do domain sure-hits and techniques as complicated as Limitless. Costs cursed energy to turn on and to keep on.",
    },
    ["Boogie Woogie: Revised"] = {
        Icon = "rbxassetid://113994585501138",
        Short = "Revised",
        Text = "Boogie Woogie. A vibraslap straps to your left forearm and you hit its ball with your right hand. The box rattles for a second, and every click swaps you with whoever you're looking at. No clap, no wind-up, just look from one person to the next, up to five times. Press again while it rattles to mark whoever you're looking at, and the next click swaps them with whoever you look at after. If a strike swaps nothing it's a bluff: everyone still hears it and you get your cursed energy back. Nobody inside an enemy's domain can be picked.",
    },
    Blast = {
        Icon = "rbxassetid://94235345869047",
        Text = "Cursed Energy Discharge. Tap it to touch your forehead and fire a small shot of cursed energy straight where you're looking. It's ready again almost right away and barely slows you. Hold it and you stand still and point while it charges on your forehead. The longer you hold, the bigger the beam that fires from your hair when you let go. You can only hold so long before it fires on its own, and your output decides how long that is.",
    },
    Compress = {
        Icon = "rbxassetid://107094623285236",
        Text = "Stand still and touch your forehead to compress cursed energy for your next Blast or Split. A compressed Blast (tapped or held) hits harder and flies faster, and a compressed Split turns into a barrage of small blasts in front of you. Tap for a little, hold to keep compressing. The more you compress, the whiter it glows, and at full it's pure white. It stays stored until you use it.",
    },
    Split = {
        Icon = "rbxassetid://75320774924195",
        Text = "Cursed Energy Discharge. Touch your forehead and the energy splits into a ring of small beams. Let go and they curve through the air toward wherever you're aiming, following your aim as you move it (as far as they can turn). Each one explodes where it lands and hurts anyone close. Tap for three. Hold and more build up in the ring one at a time, as many as your output allows. When you let go they shoot up into the sky as full beams, weaving around, and rain down on the spot you were aiming at, each one exploding. They fire on their own if you hold them too long. You stand still while using it, same as compressing. If you compressed first, it's a barrage instead: a burst of small blasts straight ahead, more of them, harder and faster, whiter the more you compressed.",
    },
    ["Granite Blast: Sweep"] = {
        Icon = "rbxassetid://105378090057835",
        Short = "Sweep",
        Text = "Cursed Energy Discharge. Hold it and you stand still while your hair lights up with cursed energy. Let go and it bursts out as a wide, flat wave that rolls along the ground in front of you, getting wider as it goes. Everyone it reaches gets thrown back. It hits softer than the held beam, but it doesn't miss anyone in its path. Walls, trees and loose stuff it crosses get knocked down. Jump over it or hide behind something it can't break to avoid it. Blocking works, but you slide back. Holding it longer makes it hit harder.",
    },
    ["Output Charge"] = {
        Icon = "rbxassetid://90078464403837",
        Short = "Charge",
        Text = "Cursed Energy Discharge. Cursed energy blasts out of your back and you shoulder-charge straight where you're looking. Anyone you run into gets hit and knocked aside, and you keep going. Projectiles and beams that hit you head-on get caught and crushed in your hand (not ultimates). If someone's charging at you too, whoever has more output wins. Hold it and the charge stops at the first person you hit and ends in a point-blank punch that breaks their guard. Sidestepping or parrying beats it.",
    },
    ["Heated Burst"] = {
        Icon = "rbxassetid://132951808988921",
        Short = "Heated Burst",
        Text = "Disaster Flames. Dash at whoever you're aiming at and stop right in front of them. You both freeze for a moment while their head glows white-hot, then a burst of flame shoots straight up off it. They're left burning and can barely walk until they dash out of it. It only takes the head off if the hit kills. Grows with output.",
    },
    ["Call Rika"] = {
        Icon = "rbxassetid://126466079081508",
        Short = "Call Rika",
        Text = "Rika. Call her and she comes up out of the ground next to you with a roar that knocks back anyone close. While she's out she throws a punch at whoever you're hitting every few seconds. Call again to send her back.",
    },
    Bite = {
        Icon = "rbxassetid://102204289173862",
        Text = "Rika. She lunges at whoever's closest and bites them, shakes them around, then flings them away bleeding badly. Only works while she's out. Stronger with output.",
    },
    Arsenal = {
        Icon = "rbxassetid://77116095289679",
        Text = "Rika. She lifts her arm and the flesh underneath opens up on the cursed tools she keeps for you. Take one and it's in your hand ready to go, and whatever you were holding goes back in. Only works while she's out, and getting hit closes it. She holds up to ten.",
    },
    ["Rika Crush"] = {
        Icon = "rbxassetid://114541219287447",
        Short = "Crush",
        Text = "Rika. She reaches for whoever's closest, grabs them in her claw, lifts them up, squeezes three times, crushes them in both hands and slams them into the floor. Dash away before her hand closes or parry it. Blocking won't help. Only works while she's out. Stronger with output.",
    },
    Cleave = {
        Icon = "rbxassetid://81409814872031",
        Text = "Blitz straight through whoever's in front of you (through bodies, not walls), and nothing can touch you while you do. A moment after you pass, the cuts land: a bunch of slashes, then one big one that goes through guards. Grows with output, and at its final stage it can take a limb.",
    },
    ["Reversed Cursed Technique"] = {
        Icon = "rbxassetid://78919644089502",
        Short = "Reversed CT",
        Text = "Multiply cursed energy by itself and it turns positive. It heals you while it's on (you can move freely, press again to stop) and regrows lost limbs, each one costing extra efficiency. Efficiency is the small bar next to its slot. It drains as you heal, the lower it is the slower you heal. It refills out of combat.",
    },
    Veil = {
        Icon = "rbxassetid://120863827043867",
        Text = "Chant it (hit the three keys as they show up) and a veil drops over everything around you. Nobody gets in or out except you, and you hit harder inside. Higher Barrier makes it wider. Press again to lift it.",
    },
    Learn = {
        Icon = "rbxassetid://138708923777240",
        Text = "Press it to get ready to learn, and again to stop. The next move that hits you or that you parry is yours to use twice before the fight ends, each use's cooldown 15% longer than the move's own, and hitting someone who has an art like Reversed Cursed Technique up teaches you that art instead. It only picks up a move you're close to having, no more than 5 Curse levels and under 25 Output short of it, and never a cursed technique's, a cursed tool's, a boss's or one already on your bar. A domain that forms around you gives you one cast of your own domain at 75% Zone.",
    },
    Sukuna = {
        Icon = "rbxassetid://97095677845834",
        Text = "Press it at 10% health or less to wake Sukuna, once a life. Your cursed energy and RCT efficiency fill up, half your health comes back, and his moves fill a third bar until the fight ends, more of them the more of his fingers you've eaten. Shrine users get no bar, because their own Shrine hits harder for each finger instead.",
    },
    ["Simple Domain"] = {
        Icon = "rbxassetid://77718226189652",
        Text = "A small domain around your feet. A domain's sure-hit stops at its edge, for you and anyone standing in it with you. It drains cursed energy while it's up, and it drops if you press again, run out, or step out of it. Higher Barrier makes it a bit wider.",
    },
    ["Domain Amplification"] = {
        Icon = "rbxassetid://106158339222109",
        Short = "Amplification",
        Text = "Your domain wrapped tight around your body instead of spread out. Any technique that touches you gets canceled. You can't use your own technique while it's up, and it eats cursed energy fast.",
    },
    ["Hollow Wicker Basket"] = {
        Icon = "rbxassetid://125002298793907",
        Short = "Wicker Basket",
        Text = "The old anti-domain, from before Simple Domain. Hold the key and you hold up a hand sign while a woven basket of cursed energy closes around you. No domain's sure-hit gets through it, and like a simple domain it strains the domain's barrier. It drains cursed energy while it's up, and you can't move, attack or use anything else until you let go. Tap it instead and it stays up until you press it again. A guard break or getting knocked down tears it apart.",
    },
    ["Lapse Leap"] = {
        Icon = "rbxassetid://112096051529171",
        Short = "Leap",
        Text = "Limitless. Open a point of Blue where you're aiming and let it pull you there in a long, fast lunge through the air, over walls too. When you land it collapses on whoever's around you. Press again mid-air to drop early. If there's nowhere to land it doesn't open and costs nothing.",
    },
    ["Maximum: Meteor"] = {
        Icon = "rbxassetid://78926444087941",
        Short = "Meteor",
        Text = "Disaster Flames' Maximum. You blink up into the air and rock tears out of the ground below, flying up into a burning meteor over your head. Hold the key to keep charging: the longer you hold it, the bigger it gets and the harder it hits. Let go and you hurl it down wherever you're aiming. Everyone it lands on gets crushed, knocked flat and set on fire, and it stays there burning for a few seconds before it breaks apart. Nothing can touch you while you're up there, and the fall doesn't hurt. Costs half your Zone. Can't be used on missions.",
    },
    ["Ember Insects"] = {
        Icon = "rbxassetid://89264101337683",
        Short = "Insects",
        Text = "Disaster Flames. Bow your head with your hands together and fire vents out of the top of your head. Big insects with needle stingers pop out, hover over you, then dart at whoever you're aiming at, with a few going for people near them. They sting and latch on, then let out a scream that staggers them and blow up all at once, throwing them and setting them on fire. Blocking stops them short and takes the blast. Dodging as they arrive sets them off harmlessly. Stronger with output.",
    },
    ["Volcanic Hail"] = {
        Icon = "rbxassetid://112031576949627",
        Short = "Hail",
        Text = "Disaster Flames. Put your hands to your head and a little volcano pushes up out of the ground where you're looking, throwing anyone standing there off it and setting them on fire. It spits lava bombs into the air that rain down around it for a few seconds, each one landing on a glowing mark on the ground. Anyone they land on gets burned and set on fire. If you get hit before it spits the first time, it crumbles.",
    },
    ["Crimson Binding"] = {
        Icon = "rbxassetid://137100919702171",
        Short = "Binding",
        Text = "Blood Manipulation. Pull out a pack of your blood and lob it where you're aiming. It splats on whoever it hits, sticks to a wall or the floor, or hangs in the air where you aimed. Then you close your hand and it bursts into a net that whips out and wraps up everyone nearby, holding them in place for two seconds. While they're tied up they can't block, parry or dodge your hits. If you get hit while it's in the air you can't close your hand, and it just pops. Parrying knocks the pack away or tears off the net, and anyone using a move that can't be interrupted gets cut by the net instead.",
    },
    ["Blood Edge"] = {
        Icon = "rbxassetid://108113176186593",
        Short = "Edge",
        Text = "Blood Manipulation. Your blood forms a short spinning blade over your hand and you charge where you're aiming, through anyone in the way, steering as you go and cutting three times on the run. Anyone a cut catches gets pushed along in front of you so the next cut lands too, and the third one throws them when you plant your feet. Every cut that lands makes them bleed. Blocking stops you right there and the rest of the cuts wear down the guard. Parrying turns a cut away and ends it. Walls stop the run. Faster with Flowing Red Scale. Stronger with output.",
    },
    ["Maximum: Uzumaki"] = {
        Icon = "rbxassetid://127694962401138",
        Short = "Uzumaki",
        Text = "Cursed Spirit Manipulation's Maximum. You need at least ten curses stored to use it, and curses that are still resting don't count. A black whirlpool opens behind you and every curse you've got (the ones you have out first, then your strongest, up to sixty) pours out of it and winds into one giant spiral of their bodies over your shoulders. Then it fires where you're looking as a storm that slams through everyone in its path and blows up where it stops. The more curses go into it, the bigger, longer and harder it hits, and with twenty-five or more it breaks guards. You move slowly while it forms. Every curse used can't be summoned for two minutes. Costs half your Zone.",
    },
    ["Queen of Curses"] = {
        Icon = "rbxassetid://104907329509527",
        Short = "Queen",
        Text = "Rika. With her out and your Zone full, she fully manifests and gets bigger for ten seconds. During that she fights on her own, snapping at the nearest enemy, and every Rika move is free and hits harder. Uses your whole Zone.",
    },
    ["Pure Love"] = {
        Icon = "rbxassetid://87433603257107",
        Short = "Pure Love",
        Super = true,
        Text = "Rika. Only once her bond with you is at its deepest (Pure Love). With her out and your Zone full, raise your hand: she rises behind you, wraps herself over you, and a mass of pink and white cursed energy gathers in your palm. Hold the key to keep gathering it (wider, further, harder), let go and it fires where you're aiming as a beam that starts thin and swells to full width. Everyone it reaches is hit through their guard and pushed along it, hit again the whole time they're in it. Trees in its way go down; anyone it kills is burned away to ash. Right-click while it's gathering to call it off. If it meets a Cursed Energy Discharge beam head on they lock: whichever puts out more pushes the other back, and the loser's beam is blown apart. Uses your whole Zone.",
    },
    Mahoraga = {
        Icon = "rbxassetid://91447501702953",
        Short = "Mahoraga",
        Text = "Ten Shadows. Eight-Handled Sword Divergent Sila Divine General Mahoraga. The strongest shikigami, and nobody's ever tamed it. Hold it with both fists out. As you keep holding, the light goes out, shadow spreads into a ring of black thorns, wolves come up howling, and a tied-up cocoon swells behind you until it bursts and Mahoraga stands up. Let go early and it all sinks back down. Everyone inside the ring when it breaks is part of the ritual: he goes after all of them, and nobody outside can touch him. If he drops you while anyone else is still in, he keeps going until they're all down. Beat him with nobody else in it and he's yours. His wheel hangs over your head from then on, and slowly adapts to whatever keeps hurting you. After that a tap brings him out of your shadow to fight with you for a while, and holding it (Full Summoning) keeps him out, but it costs a ton of cursed energy.",
    },
    ["Shadow Swim"] = {
        Icon = "rbxassetid://90110560022912",
        Short = "Swim",
        Text = "Ten Shadows. Tap it and you sink into your own shadow. Down there nobody can see or hit you and you can't attack, but you move fast, and only through dark ground: the shade of a roof, a tree or a wall, the night, anywhere underground. Lamplight and open sunlight show as walls around you, and if you stay in the light the shadow throws you out. Tap it again, jump or click to come up, and your next hit comes out of the shadow: 30% harder, and it can't be blocked, only parried. You can stay under 6 seconds, it drains your cursed energy while you're down, and it takes longer to come back in a fight.",
    },
    ["Chimera Shadow Garden"] = {
        Icon = "rbxassetid://113131532823219",
        Short = "Garden",
        Super = true,
        Text = "Ten Shadows' Domain Expansion. It's incomplete, so no barrier and no sure-hit. Put your hands together: a tied-up effigy of light rises over you and liquid shadow floods the ground for fifty studs around, traced in a red wireframe. While you're standing in it your Ten Shadows moves are free and hit 20% harder, and Full Summoning can keep four out at once. Your tamed shikigami come up out of each enemy's shadow and hit them one after another, and the toad holds them in place. Jump to sink into the shadow and come up behind the nearest enemy, facing them. Dash to go through the shadow and come out of an enemy's if one's near where you'd land. Every few seconds the first heavy or killing hit on you lands on a shadow fake instead. Max Elephant drops out of the shadow overhead right away. Anyone with no cursed energy sinks to their knees and can't jump. It drains your cursed energy every second until you're out, or press again to end it early. Cast inside someone else's domain it can't win, but it keeps their sure-hit off you as long as you last. HOLD the key while casting with 200 Barrier and it CLOSES: the shadow rolls up into a dome around everyone nearby, and inside it's nothing but the garden. Closed, it works like any barrier (it can win clashes, and people inside can break it by fighting you), and its sure-hit is the shikigami: they never miss anyone inside without a simple domain. Needs a full Zone.",
    },
}
local u116 = {Icon = "rbxassetid://138708923777240", Text = ""}

return {
    Pages = u0,
    Get = function(a1) -- Line: 516; upvalues: u0 (val), u116 (val); types: a1: string
        local v1 = u0[a1] or u116

        if v1.Raw then
            local LocalPlayer = game:GetService("Players").LocalPlayer

            if LocalPlayer and LocalPlayer:GetAttribute("Energy") == "none" then
                local v2 = table.clone(v1)
                v2.Text = v1.Raw

                return v2
            end
        end

        return v1
    end,
    Has = function(a1) -- Line: 530; upvalues: u0 (val); types: a1: string
        return u0[a1] ~= nil
    end,
}