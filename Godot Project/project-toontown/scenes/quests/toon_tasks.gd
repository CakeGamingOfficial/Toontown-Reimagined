class_name ToonTasks
extends RefCounted

## The ToonTask journal. Quest 101 is Tutorial Tom's Flunky. The Toontown
## Central chain continues 110, 145, the friend and phone tasks, then Flippy's
## gag training. After that, HQ and the shopkeepers offer the original Central
## quests from ttc_quests.json. The last of those is the gag-training finale.
## Battle code reports a defeat with note_cog_defeat. A cleared cog building
## reports note_building. Fishing reports a catch with note_fish. Beating the
## Sellbot Factory Foreman reports note_factory and note_foreman. Beating a
## Cashbot Mint supervisor reports note_mint and note_supervisor. A defeated
## Skelecog reports note_cog_defeat with the skeleton flag. A Skelecog task
## can name a department; the current ones do not, so they still count every
## Skelecog. Defeating the Chief Justice reports note_cj, and the Chief
## Executive Officer reports note_ceo. Defeating the boss of a D.A. Office
## reports note_office, and the Club President of a Cog Golf Course reports
## note_course. Defeating a Field Office reports note_field. None of
## the current tasks use those objectives. Turning a finished task in
## assigns whatever it points at next. Minnie's Melodyland follows Daisy Gardens.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _SAVES := preload("res://scenes/toons/toon_saves.gd")
const COG := "cog"
const TROLLEY := "trolley"
const RECOVER := "recover"
const VISIT := "visit"
const TRACK := "track"
const FRIEND := "friend"
const PHONE := "phone"
const BUILDING := "building"
const FACTORY := "factory"
const FOREMAN := "foreman"
const MINT := "mint"
const SUPERVISOR := "supervisor"
const SKELE := "skelecog"
const GAG := "gag"
const VP := "vp"
const CFO := "cfo"
const RESCUE := "rescue"
const PART := "cogpart"
const REVIVE := "revive"
const CJ := "cj"
const CEO := "ceo"
const OFFICE := "office"
const COURSE := "course"
const FIELD := "field"
## One of the four buildings in Protobot HQ, and the Chief Research Director.
const HALL := "hall"
const CRD := "crd"
## The last helper of the main story, and the reward tier of the playground it ends in.
const _STORY_TIER := 50
const _STORY_LANE := "ff.finale"
## Any mini-boss in the Cog Gallery, and any of the five big bosses.
const MINI_BOSS := "miniboss"
const MEGA_BOSS := "megaboss"
## The department of each big boss, and the level they count as for a task. So they help
## with level 12+ Cogs and below, and never with level 13 or higher.
const _BIG_BOSS: Dictionary = {VP: "s", CFO: "m", CJ: "l", CEO: "c", CRD: "p"}
const _BIG_LEVEL := 12
## Gag experience, and gags used in battle. A task without a gag_track counts every track.
const EXP := "exp"
const USE := "use"
## QuestPoster hides the reward on the tasks before Clarabelle.
const _NO_POSTER_REWARD := [101, 110, 121, 131, 141, 145, 150, 160, 161, 162, 163]

# NPCToons ids the Toontown Central chain visits, and the interior zone the
# quest map uses for that building.
## The last seven are the Toon Resistance: Lord Lowden Clear, the leader at each Cog HQ, and Doug Tunnels.
const _NPC_ZONE := {2001: 2513, 2002: 2514, 2005: 2518, 2018: 2513, 2019: 2513, 2020: 2513, 2119: 2629, 2311: 2809,
	90000: 2513, 90001: 11000, 90002: 12000, 90003: 13000, 90004: 10000, 90005: 14000, 90006: 20100}
const _NPC_NAME := {
	2002: "Banker Bob",
	2001: "Flippy",
	2005: "Librarian Larry",
	2018: "Doctor Dimm",
	2019: "Doctor Surlee",
	2020: "Professor Prepostera",
	2119: "Honey Haha",
	2311: "Franz Neckvein",
	90000: "Lord Lowden Clear",
	90001: "Noah Sale",
	90002: "Loosie Change",
	90003: "Justin Case",
	90004: "Birdie Fore",
	90005: "Tess Tube",
	90006: "Doug Tunnels",
}
const _NPC_WHERE := {
	2002: "Toontown Bank\nToontown Central",
	2001: "Toon Hall\nToontown Central",
	2005: "Toontown Library\nToontown Central",
	2018: "Toon Hall\nToontown Central",
	2019: "Toon Hall\nToontown Central",
	2020: "Toon Hall\nToontown Central",
	2119: "The Laughin' Place\nSilly Street",
	2311: "The Punch Line Gym\nPunchline Place",
	90000: "Toon Hall\nToontown Central",
	90001: "Resistance Outpost\nSellbot HQ",
	90002: "Resistance Outpost\nCashbot HQ",
	90003: "Resistance Outpost\nLawbot HQ",
	90004: "Resistance Outpost\nBossbot HQ",
	90005: "Resistance Outpost\nProtobot HQ",
	90006: "Broom Closet\nPipeline Pass",
}

## What only the Cog HQ and Silly Meter tasklines pay: something to wear under a name, an outfit that is not
## for sale, and experience for every gag track this Toon has.
const TITLES: Dictionary = {5001: "Factory Wrecker", 5002: "Mint Breaker", 5003: "Paper Shredder", 5004: "Hole in One", 5005: "Back to the Drawing Board",
	5006: "Lab Assistant", 5007: "Certified Silly", 5008: "Honorary Ranger",
	5011: "Beta Tester", 5012: "Toon Pioneer", 5013: "Party Animal", 5014: "Lucky Duck", 5015: "Super Fan", 5016: "Contest Winner"}
## The ones only a code gives. See scenes/codes/code_prizes.gd.
const CODE_TITLES: Array[int] = [5011, 5012, 5013, 5014, 5015, 5016]
const OUTFITS: Dictionary = {5101: "Factory Outfit", 5102: "Mint Outfit", 5103: "Office Outfit", 5104: "Golf Outfit", 5105: "Lab Outfit", 5106: "Three Lab Coats", 5107: "Ranger Uniform"}
## Notes for a trick, which give any Doodle this Toon has a head start at it.
const TRICKS: Dictionary = {5301: [6, "Speak"]}
const BOOSTS: Dictionary = {5201: 200, 5202: 500, 5203: 1000, 5204: 1500, 5205: 2000}
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")

const _PATH := "user://toon_tasks.json"

const CATALOG := {
	101: {
		"headline": "WANTED",
		"caption": "A Flunky",
		"where": "Anywhere",
		"kind": COG,
		"cog": "f",
		"goal": 1,
		"show_count": true,
		"speech": "I need to defeat a Flunky.",
		"next": 110,
		"turn_in": "hq",
	},
	110: {
		"headline": "TROLLEY",
		"caption": "Ride on The Trolley",
		"where": "in The Playground",
		"kind": TROLLEY,
		"cog": "",
		"goal": 1,
		"show_count": false,
		"speech": "I need to ride the trolley.",
		"next": 145,
		"turn_in": "hq",
	},
	145: {
		"headline": "RECOVER",
		"caption": "A Blackboard Eraser",
		"where": "In Toontown Central",
		"kind": RECOVER,
		"cog": "any",
		"hood": 2000,
		"chance": 100,
		"goal": 1,
		"show_count": false,
		"speech": "I need to recover a blackboard eraser from the Cogs.",
		"next": 150,
		"turn_in": "hq",
	},
	150: {
		"headline": "FRIEND",
		"caption": "Make a friend",
		"where": "Anywhere",
		"kind": FRIEND,
		"cog": "",
		"goal": 1,
		"show_count": false,
		"speech": "I need to make a friend.",
		"lines": ["You have been doing great work.", "I think you are ready to make a friend.", "Go make a friend and come back to me."],
		"busy": ["Come back after you have made a friend."],
		"next": 175,
		"turn_in": "hq",
	},
	175: {
		"headline": "CLARABELLE",
		"caption": "Call Clarabelle",
		"where": "Anywhere",
		"kind": PHONE,
		"cog": "",
		"goal": 1,
		"show_count": false,
		"speech": "I need to call Clarabelle.",
		"lines": ["Nice work.", "Now you should call Clarabelle on the phone in your house.", "She will send you your first catalog."],
		"busy": ["Come back after you have called Clarabelle."],
		"next": 0,
		"turn_in": "hq",
		"laff": 1,
		"reward": 100,
	},
	# Tier 1 has one starting task. HQ sends the toon to Flippy. He and the
	# shopkeepers hand out the rest. A list of next ids is random.choice.
	164: {
		"headline": "VISIT",
		"caption": "Flippy",
		"where": "Toon Hall\nToontown Central",
		"kind": VISIT,
		"npc": 2001,
		"goal": 1,
		"show_count": false,
		"speech": "I need to visit Flippy.",
		"lines": ["You look like you could use some new gags.", "Go see Flippy. Maybe he can help you out.", "He is in Toon Hall, on the playground."],
		"next": 165,
		"turn_in": "2513",
	},
	165: {
		"headline": "WANTED",
		"caption": "4 Cogs",
		"where": "Anywhere",
		"kind": COG,
		"cog": "any",
		"npc": 2001,
		"same": true,
		"goal": 4,
		"show_count": true,
		"speech": "I need to defeat 4 Cogs.",
		"lines": ["Looks like you need to practice training your gags.", "Every time you hit a Cog with one of your gags, your experience increases.", "When you get enough experience, you will be able to use an even better gag.", "Go practice your gags by defeating 4 Cogs."],
		"busy": ["The Cogs are out in the streets, through the tunnels."],
		"next": [166, 167, 168, 169],
		"turn_in": "2513",
	},
	166: {
		"headline": "WANTED",
		"caption": "4 Bossbots",
		"where": "Anywhere",
		"kind": COG,
		"cog": "any",
		"dept": "c",
		"npc": 2001,
		"same": true,
		"goal": 4,
		"show_count": true,
		"speech": "I need to defeat 4 Bossbots.",
		"lines": ["Nice work defeating those Cogs.", "The Cogs come in five types: Lawbots, Cashbots, Sellbots, Bossbots, and Protobots.", "You can tell them apart by their coloring and their name labels.", "For practice go defeat 4 Bossbots."],
		"busy": ["Come back after you defeat 4 Bossbots."],
		"next": [170, 171, 172],
		"turn_in": "2513",
	},
	167: {
		"headline": "WANTED",
		"caption": "4 Lawbots",
		"where": "Anywhere",
		"kind": COG,
		"cog": "any",
		"dept": "l",
		"npc": 2001,
		"same": true,
		"goal": 4,
		"show_count": true,
		"speech": "I need to defeat 4 Lawbots.",
		"lines": ["Nice work defeating those Cogs.", "The Cogs come in five types: Lawbots, Cashbots, Sellbots, Bossbots, and Protobots.", "You can tell them apart by their coloring and their name labels.", "For practice go defeat 4 Lawbots."],
		"busy": ["Come back after you defeat 4 Lawbots."],
		"next": [170, 171, 172],
		"turn_in": "2513",
	},
	168: {
		"headline": "WANTED",
		"caption": "4 Sellbots",
		"where": "Anywhere",
		"kind": COG,
		"cog": "any",
		"dept": "s",
		"npc": 2001,
		"same": true,
		"goal": 4,
		"show_count": true,
		"speech": "I need to defeat 4 Sellbots.",
		"lines": ["Nice work defeating those Cogs.", "The Cogs come in five types: Lawbots, Cashbots, Sellbots, Bossbots, and Protobots.", "You can tell them apart by their coloring and their name labels.", "For practice go defeat 4 Sellbots."],
		"busy": ["Come back after you defeat 4 Sellbots."],
		"next": [170, 171, 172],
		"turn_in": "2513",
	},
	169: {
		"headline": "WANTED",
		"caption": "4 Cashbots",
		"where": "Anywhere",
		"kind": COG,
		"cog": "any",
		"dept": "m",
		"npc": 2001,
		"same": true,
		"goal": 4,
		"show_count": true,
		"speech": "I need to defeat 4 Cashbots.",
		"lines": ["Nice work defeating those Cogs.", "The Cogs come in five types: Lawbots, Cashbots, Sellbots, Bossbots, and Protobots.", "You can tell them apart by their coloring and their name labels.", "For practice go defeat 4 Cashbots."],
		"busy": ["Come back after you defeat 4 Cashbots."],
		"next": [170, 171, 172],
		"turn_in": "2513",
	},
	170: {
		"headline": "VISIT",
		"caption": "Librarian Larry",
		"where": "Toontown Library\nToontown Central",
		"kind": VISIT,
		"npc": 2005,
		"goal": 1,
		"show_count": false,
		"speech": "I need to visit Librarian Larry.",
		"lines": ["Nice work. Now you know the difference between the 5 types of Cogs.", "I think you are ready to start training for your third gag track.", "Go talk to Librarian Larry. He can give you some expert advice.", "He is in the Toontown Library, on the playground."],
		"next": 400,
		"turn_in": "2518",
	},
	171: {
		"headline": "VISIT",
		"caption": "Franz Neckvein",
		"where": "The Punch Line Gym\nPunchline Place",
		"kind": VISIT,
		"npc": 2311,
		"goal": 1,
		"show_count": false,
		"speech": "I need to visit Franz Neckvein.",
		"lines": ["Nice work. Now you know the difference between the 5 types of Cogs.", "I think you are ready to start training for your third gag track.", "Go talk to Franz Neckvein. He can give you some expert advice.", "He is at The Punch Line Gym, on Punchline Place."],
		"next": 400,
		"turn_in": "2809",
	},
	172: {
		"headline": "VISIT",
		"caption": "Honey Haha",
		"where": "The Laughin' Place\nSilly Street",
		"kind": VISIT,
		"npc": 2119,
		"goal": 1,
		"show_count": false,
		"speech": "I need to visit Honey Haha.",
		"lines": ["Nice work. Now you know the difference between the 5 types of Cogs.", "I think you are ready to start training for your third gag track.", "Go talk to Honey Haha. She can give you some expert advice.", "She is at The Laughin' Place, on Silly Street."],
		"next": 400,
		"turn_in": "2629",
	},
	400: {
		"headline": "TRAINING",
		"caption": "Sound or Toon-up",
		"where": "Anywhere",
		"kind": TRACK,
		"same": true,
		"goal": 1,
		"show_count": false,
		"speech": "I need to choose between Sound and Toon-up.",
		"lines": ["Throw and Squirt are great, but you will need more gags to fight higher level Cogs.", "When you team up with other Toons, you can combine attacks for even more damage.", "For your next track, choose between Sound and Toon-up.", "Sound damages all Cogs. Toon-up heals other Toons.", "When you are ready to decide, come back here and choose."],
		"choice": ["Back so soon? Okay, are you ready to choose?"],
		"after": ["Good decision. Now before you can use those gags, you must train for them.", "Each task gives you a single frame of your gag attack animation.", "When you collect all 15, you can use your new gags.", "You can check your progress in the Shticker Book."],
		"next": 0,
		"turn_in": "2513",
	},
}

## RequiredRewardTrackDict. Tier 0 is the phone's +1 Laff. Tier 1 is the gag
## track choice. Tier 2 is the rest of Toontown Central, in this order.
const _TIER0: Array[int] = [100]
const _TIER1: Array[int] = [400]
const _TIER2: Array[int] = [100, 801, 200, 802, 803, 101, 804, 805, 102, 806, 807, 100, 808, 809, 101, 810, 811, 500, 812, 813, 700, 814, 815, 300]
## TT_TIER + 3. Reward 900 is the final frame of the gag track.
const _TIER3: Array[int] = [900]
## Donald's Dock. Tier 4 is the Lure or Drop choice. Tier 5 is the rest of
## the playground. Tier 6 is that track's final frame.
const _TIER4: Array[int] = [400]
const _TIER5: Array[int] = [100, 801, 802, 201, 803, 804, 101, 805, 806, 102, 807, 808, 100, 809, 810, 101, 811, 812, 701, 813, 814, 815, 301]
const _TIER6: Array[int] = [900]
## Daisy Gardens. One tier: laff, a Small Bag, a third ToonTask, a jellybean
## jar, and teleport access. There is no gag-track choice here.
const _TIER7: Array[int] = [100, 202, 101, 102, 100, 101, 501, 702, 302]
## Minnie's Melodyland. Tier 8 is Trap, plus Toon-up or Sound, whichever is
## still missing. Tier 9 trains that track. Tier 10 is its final frame.
const _TIER8: Array[int] = [400]
const _TIER9: Array[int] = [100, 801, 802, 203, 803, 804, 101, 805, 806, 102, 807, 808, 100, 809, 810, 101, 811, 812, 703, 813, 814, 815, 303]
const _TIER10: Array[int] = [900]
## The Brrrgh, Donald's Dreamland, Lawbot HQ suit parts, Bossbot HQ suit parts,
## then the elder loop. These match RequiredRewardTrackDict.
const _LATER: Dictionary = {
	11: [400],
	12: [100, 801, 802, 704, 803, 804, 101, 805, 806, 502, 807, 808, 102, 809, 810, 204, 811, 812, 100, 813, 814, 101, 815, 304],
	13: [900],
	14: [4000, 100, 205, 101, 102, 705, 103, 305, 4001, 4002],
	15: [100, 206, 101, 4003, 4004, 4005, 102, 4006, 4007, 4008, 706, 103, 4009, 4010, 4011, 4000, 4001, 4002],
	16: [4006, 4007, 4008, 100, 4000, 4001, 4002, 4003, 101, 4004, 4005, 4009, 102, 103, 4010, 4011],
	17: [4009, 4010, 4011, 100, 4000, 4001, 101, 4002, 4003, 102, 4004, 4005, 102, 4006, 4007, 707, 207, 4008],
	18: [4100], 19: [4101], 20: [4102], 21: [4103], 22: [4104], 23: [4105], 24: [4106],
	25: [4107], 26: [4108], 27: [4109], 28: [4110], 29: [4111], 30: [4112], 31: [4113],
	32: [4200], 33: [4201], 34: [4202], 35: [4203], 36: [4204], 37: [4205], 38: [4206],
	39: [4207], 40: [4208], 41: [4209], 42: [4210], 43: [4211], 44: [4212], 45: [4213],
	46: [4214], 47: [4215], 48: [4216],
	49: [4000, 4001, 4002, 4003, 4004, 4005, 4006, 4007, 4008, 4009, 4010, 4011],
}
## TeleportReward. 300 through 305 are the original playground rewards.
## 306 through 309 are reserved for the later Cog HQ taskline. 310 is the end of Acorn Acres
## and 311 the end of Funny Farm.
const _TELEPORT_ZONE: Dictionary = {
	300: 2000,
	301: 1000,
	302: 5000,
	303: 4000,
	304: 3000,
	305: 9000,
	306: 11000,
	307: 12000,
	308: 13000,
	309: 10000,
	310: 19000,
	311: 7000,
}
## Going to Funny Farm, Goofy Speedway or Acorn Acres once is enough to teleport there.
## The playground of Cog Nation. hideout.gd gives it to a Toon who walks in, and until then it is a secret.
const HIDEOUT := 20000
const _VISIT_ACCESS: Array[int] = [7000, 8000, 19000]
## On the new taskline a ToonTask pays for these. Toons who had been there before keep it.
const _TASK_ACCESS: Array[int] = [19000, 7000]
## The old tasks gave more Laff from The Brrrgh on than the new taskline does. What is over
## counts toward the playgrounds after it, so nobody is paid for the same Laff twice.
const _KEEPS_OVER: Array[int] = [3000, 19000, 7000]
## How many stories a Cog building needs for Lil Oldman's tally.
const _TALL := 4
## No ToonTask pays for Protobot HQ either. A level 50 Protobot suit does, and a
## suit that was already there counts.
const _PROTOBOT_HQ := 14000
const _PROTOBOT_SUIT := 4
const _ZONE_NAME: Dictionary = {
	1000: "Donald's Dock",
	2000: "Toontown Central",
	3000: "The Brrrgh",
	4000: "Minnie's Melodyland",
	5000: "Daisy Gardens",
	7000: "Funny Farm",
	9000: "Donald's Dreamland",
	10000: "Bossbot HQ",
	19000: "Acorn Acres",
	11000: "Sellbot HQ",
	12000: "Cashbot HQ",
	13000: "Lawbot HQ",
	14000: "Protobot HQ",
}
const _BONUS := preload("res://scenes/quests/task_bonus.gd")
## What an Uber Toon gets for a Laff point that is over their limit.
const LAFF_BEANS := 100
const _QUEST_FILE := "res://scenes/quests/ttc_quests.json"
const _DOCK_FILE := "res://scenes/quests/dd_quests.json"
const _GARDEN_FILE := "res://scenes/quests/dg_quests.json"
const _MELODY_FILE := "res://scenes/quests/mm_quests.json"
const _REST_FILE := "res://scenes/quests/rest_quests.json"
const _PROTO_FILE := "res://scenes/quests/proto_quests.json"
const _DIALOG := preload("res://scenes/quests/quest_dialog.gd")
const _TASK_ICONS := preload("res://scenes/quests/task_icons.gd")
const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")
const _SIDE := preload("res://scenes/quests/side_tasks.gd")
const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _HOMES := preload("res://scenes/buildings/boss_places.gd")
const _LINE := preload("res://scenes/quests/taskline/line_tasks.gd")
const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _WORDS := preload("res://scenes/quests/taskline/task_words.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const _BUILDING := {
	2513: "Toon Hall",
	2516: "School House",
	2518: "Toontown Library",
	1508: "Clothing Shop",
	2521: "Clothing Shop",
	3509: "Clothing Shop",
	4506: "Clothing Shop",
	5503: "Clothing Shop",
	9506: "Clothing Shop",
}
const _TRACKS := ["Toon-up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]
## The Brrrgh's gag track choices, one for each pair a Toon can be missing.
const _BRRRGH_CHOICES: Array[int] = [5001, 5002, 5003, 5004, 5005, 5006, 5007, 5008]
## Throw, Squirt, and one track from each of the four playgrounds that train one.
const ALL_TRACKS := 6
## The last tier goes on for good, so its tasks can be taken again.
const _LAST_TIER := 49
## What can happen in a battle or at the end of a facility, for the victory screen.
const _WON_BY: Array[String] = ["cog", "building", "hit", "damage", "aim", "win", "heal", "combo", "boss", EXP, USE, FACTORY, FOREMAN, MINT, SUPERVISOR, OFFICE, COURSE, HALL, FIELD, RESCUE, PART, VP, CFO, CJ, CEO, CRD, MEGA_BOSS, MINI_BOSS]
const _HEAL := 0
const _TRAP := 1
const _LURE := 2
const _SOUND := 3
const _DROP := 6
## Quests the toontorial hands out itself. One of these in the journal means
## HQ is still waiting, even when the id is below the Central reward quests.
## A new Toon's ToonTask slots, the most there can be, and what each reward opens.
const SLOT_START := 2
const SLOT_MAX := 9
## The taskline opens them one at a time. Reward 513 is the third slot and 519 the ninth.
const _ONE_SLOT := 510
const _SLOT_REWARD: Dictionary = {500: 4, 501: 6, 502: 9}
## The tier of the taskline that pays each of those rewards.
const _SLOT_TIER: Dictionary = {500: 2, 501: 7, 502: 12}

const _SCRIPTED: Array[int] = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172, 400]

static var _pool: Dictionary = {}
static var _extra_npcs: Dictionary = {}
static var _by_reward: Dictionary = {}
static var _pool_ready := false
static var _dev_quests: Dictionary = {}
static var _dev_deleted: Dictionary = {}
const _DEV_QUESTS := "user://dev_tasks.json"

## The playground journal. Friend and phone progress write through this, so a
## second copy loaded from disk cannot overwrite them.
static var _live: ToonTasks
## ~taskcredit, ~autotask, and ~taskdrops. Each goes back when the game closes.
static var credit_scale := 1.0
static var one_tick := false
static var sure_drops := false
static var _credit_left: Dictionary = {}

var has_book := false
var met_flippy := false
# DistributedToon.trackProgressId is -1 when no gag track is in training.
# trackProgress is the bit field getTrackProgressAsArray reads, lowest bit first.
var track_id := -1
var track_progress := 0
## QuestRewardCounter. Tier 0 until the phone's +1 Laff, then 1 until the gag
## track is chosen, then 2 for the rest of Toontown Central.
var reward_tier := 0
var reward_history: Array[int] = []
## How many ToonTasks fit in the book, from SLOT_START up to SLOT_MAX. The Daily, Weekly
## and Just for Fun tasks have slots of their own and are not counted here.
var quest_carry := SLOT_START
var clothing_tickets := 0
## Bounty Badges, to spend at a Bounty Board.
var badges: int = 0
## What _abilities found out about this Toon.
var _can: Dictionary = {}
## The cheesy effect this Toon has on: {"id", "hood", "until"}, or empty for none.
var effect: Dictionary = {}
var teleport: Array[int] = []
var in_playground := false
## Hood id from DistributedToonAI.setLocation. 2000 is Toontown Central.
var last_hood := 0
var visited: Array[int] = []

var _slot := -1
## A made-up gag track that is ready to use right away. -1 when there is none.
var _makeup_track := -1
var _active: Array[Dictionary] = []
var _done: Array[int] = []
## The Daily, Weekly and Just for Fun tasks, by slot name. stamp is the day or week a task
## belongs to. done means it was turned in. A fun one can have an extra prize. The saved resets,
## the tasks on offer and the Bounties are in here too, so one word saves all of it.
var _specials: Dictionary = {}
## The task the bottom tracker and its arrow follow. 0 means the first one.
var tracked_id := 0
## Where this Toon is in the taskline. at is the next step of each helper, last is the sort
## of task they gave last, and offered is what they have picked out for that step. laff is
## what the old tasks already paid here, so the same Laff is not left out or paid twice.
## off is there for a Toon who went back to the old ToonTasks with ~taskline off.
var line: Dictionary = {}
## Battle progress waits for the end of the round before it is saved.
var _unsaved := false
## How many reports are being counted right now, and whether one of them asked for a save.
var _counting := 0
var _save_due := false
## Reward lines live on the class. note_cog_defeat and the victory screen each
## load their own journal, so an instance array would be thrown away.
static var _battle_notes: PackedStringArray = PackedStringArray()
static var _quest_gains: Array = []
static var _note_slot := -2


## The playground journal receives friend and phone progress.
static func bind(tasks: ToonTasks) -> void:
	_live = tasks
	# Read now, on arriving, so the next midnight doesn't have to.
	if tasks != null and tasks.in_playground:
		_SPECIAL.warm(tasks.step())
		tasks._abilities(true)
		tasks._open_bosses.clear()
		tasks._bosses_for(_BOUNTIES.DAY)


## The journal the playground is using. A fresh load would miss unsaved progress.
static func live() -> ToonTasks:
	if is_instance_valid(_live):
		return _live
	return for_selected()


static func for_selected() -> ToonTasks:
	var tasks := ToonTasks.new()
	tasks._slot = ToonRoster.selected_index()
	tasks._load()
	return tasks


static func for_slot(index: int) -> ToonTasks:
	var tasks := ToonTasks.new()
	tasks._slot = index
	tasks._load()
	return tasks


## Make a Toon and deleting a slot both start the journal over.
static func reset_slot(index: int) -> void:
	if index < 0 or index >= ToonRoster.SLOT_COUNT:
		return
	var tasks := ToonTasks.new()
	tasks._slot = index
	tasks.save()


## Tom hands over the Laff meter before the first task. After that it stays up.
func has_laff_meter() -> bool:
	return has_book or not _active.is_empty() or not _done.is_empty()


## HQ's choice list: up to two tasks that carry a storyline on, and side tasks in the other
## places. When no storyline can go on, all three are side tasks. The forced chain fills the
## journal by itself, and an empty journal after the phone offers Flippy.
const _STORY_CHOICES := 2
const _CHOICES := 3


func offers() -> Array[Dictionary]:
	var shown := _line_offers(0)
	if not _line_covers():
		# A Cog HQ's task can be there next to the old ones.
		for card in _old_offers():
			if shown.size() < _STORY_CHOICES:
				shown.append(card)
	shown.append_array(_side_offers(_CHOICES - shown.size(), not shown.is_empty()))
	return shown


## Side tasks for the open places on HQ's list. The same ones wait until one is taken, so asking
## again changes nothing. One never takes the last slot while a storyline waits for it: HQ
## Officers can't take a task back, so that could keep a Toon from going on for a long time.
func _side_offers(many: int, story_waits: bool) -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	var free := quest_carry - _active.size()
	if many <= 0 or free <= 0 or not in_playground or _chain_active():
		return shown
	if not _line_covers() and (reward_tier < 2 or not _done.has(400)) and reward_tier <= _LAST_TIER:
		return shown
	var on_story := _active.any(func(entry: Dictionary) -> bool: return not _SIDE.is_side(int(entry["id"])))
	if free == 1 and not on_story and (story_waits or not open_lanes().is_empty()):
		return shown
	var now := step()
	var offer: Dictionary = line.get("side", {})
	var waiting: Array = offer.get("ids", [])
	var ids: Array[int] = []
	# These were made for the playground this Toon was in then.
	if int(offer.get("step", -1)) == now:
		for item: Variant in waiting:
			if _SIDE.is_side(int(item)) and _known(int(item)) and not _is_active(int(item)):
				ids.append(int(item))
	if ids.size() < _CHOICES:
		var held: Array[int] = []
		for entry in _active:
			if _SIDE.is_side(int(entry["id"])):
				held.append(int(entry["id"]))
		var can := _abilities(true)
		while ids.size() < _CHOICES:
			var next := _SIDE.draw(now, can, held, ids, _EFFECTS[now][0])
			if next == 0:
				break
			ids.append(next)
		line["side"] = {"step": now, "ids": ids.duplicate()}
		save()
	for quest_id in ids.slice(0, many):
		shown.append(_offer_card(quest_id))
	return shown


## What a side task pays on top of the jellybeans every ToonTask does.
func _side_extra(info: Dictionary) -> Dictionary:
	var extra: Dictionary = (info["extra"] as Dictionary).duplicate()
	if extra["kind"] == "effect":
		extra["minutes"] = int(_EFFECTS[int(info["size"])][1])
	return extra


func _old_offers() -> Array[Dictionary]:
	if _active.size() >= quest_carry or not _done.has(145):
		return []
	if _chain_active():
		return []
	if not _done.has(400) and reward_tier < 2:
		if not _done.has(150):
			return [_offer_card(150)]
		if not _done.has(175):
			return [_offer_card(175)]
		if not _done.has(164):
			return [_offer_card(164)]
		return []
	if reward_tier < 2:
		return []
	return _reward_offers(0)


## A shopkeeper's choice list. Same pool as HQ, limited to quests that toon gives.
func offers_for(npc_id: int) -> Array[Dictionary]:
	if npc_id == 0:
		return offers()
	var line_cards := _line_offers(npc_id)
	if _line_covers() or not line_cards.is_empty():
		return line_cards
	if _active.size() >= quest_carry or not _done.has(400) or reward_tier < 2:
		return []
	if _chain_active():
		return []
	return _reward_offers(npc_id)


func assign(quest_id: int, from_npc: int = 0, pay: int = 0) -> void:
	# The special ones have slots of their own.
	if _SPECIAL.is_special(quest_id) or not _known(quest_id) or _is_active(quest_id):
		return
	if _done.has(quest_id) and not _repeats(quest_id):
		return
	if bool(_info(quest_id).get("hold", false)):
		return
	var info: Dictionary = _info(quest_id)
	var to_npc := int(info.get("npc", 0))
	if bool(info.get("same", false)):
		to_npc = from_npc
	var progress := 0
	if String(info.get("kind", "")) == FRIEND and FriendsBook.toon_friend_count() > 0:
		progress = int(info["goal"])
	if pay == 0:
		pay = int(info.get("reward", 0))
	var row := {"id": quest_id, "progress": progress, "to_npc": to_npc}
	if pay > 0:
		row["pay"] = pay
	if info.has("parts"):
		row["more"] = _PARTS.fresh(info)
		_count_tally(info, row)
	_active.append(row)
	if _SIDE.is_side(quest_id) and line.get("side") is Dictionary:
		line["side"]["ids"] = (line["side"]["ids"] as Array).filter(func(item: Variant) -> bool: return int(item) != quest_id)
	_mend_pay()
	if tracked_id == 0:
		tracked_id = quest_id
	save()


func active_ids() -> Array[int]:
	var ids: Array[int] = []
	for entry in _every():
		ids.append(int(entry["id"]))
	return ids


## ~quest finish. Progress reaches the goal, so the poster is ready to turn in.
## quest_id 0 finishes every task in the journal.
func finish_active(quest_id: int = 0) -> PackedStringArray:
	var finished: PackedStringArray = []
	var changed := false
	for entry in _every():
		var id := int(entry["id"])
		if quest_id != 0 and id != quest_id:
			continue
		var info := _info(id)
		if info.is_empty():
			continue
		var goal := int(info.get("goal", 1))
		if int(entry.get("progress", 0)) < goal:
			entry["progress"] = goal
			if info.has("parts"):
				_PARTS.fill(info, entry["more"])
			changed = true
		finished.append(String(info.get("caption", str(id))))
	if changed:
		save()
	return finished


## ~quest 164. The journal keeps this task and drops whatever was there.
func replace_with(quest_id: int) -> String:
	if not _known(quest_id):
		return ""
	if _SPECIAL.is_special(quest_id):
		return put_special(quest_id)
	_active.clear()
	var kept: Array[int] = []
	for done_id in _done:
		if int(done_id) != quest_id:
			kept.append(int(done_id))
	_done = kept
	assign(quest_id)
	if not _is_active(quest_id):
		return ""
	return String(_info(quest_id).get("caption", str(quest_id)))


## ~quest set 2 175. Slot is 1 for the first poster. The other tasks stay.
func set_slot(slot: int, quest_id: int) -> String:
	if slot < 1 or slot > SLOT_MAX or not _known(quest_id):
		return ""
	if _SPECIAL.is_special(quest_id):
		return put_special(quest_id)
	var index := slot - 1
	if index > _active.size():
		return ""
	var kept: Array[int] = []
	for done_id in _done:
		if int(done_id) != quest_id:
			kept.append(int(done_id))
	_done = kept
	var existing := -1
	for i in _active.size():
		if int(_active[i]["id"]) == quest_id:
			existing = i
			break
	if existing == index:
		return String(_info(quest_id).get("caption", str(quest_id)))
	if existing >= 0:
		_active.remove_at(existing)
		if existing < index:
			index -= 1
	if index > _active.size():
		return ""
	var info := _info(quest_id)
	var to_npc := int(info.get("npc", 0))
	var progress := 0
	if String(info.get("kind", "")) == FRIEND and FriendsBook.toon_friend_count() > 0:
		progress = int(info["goal"])
	var pay := int(info.get("reward", 0))
	var row := {"id": quest_id, "progress": progress, "to_npc": to_npc}
	if pay > 0:
		row["pay"] = pay
	if info.has("parts"):
		row["more"] = _PARTS.fresh(info)
	if index == _active.size():
		_active.append(row)
	else:
		_active[index] = row
	save()
	return String(info.get("caption", str(quest_id)))


## FriendQuest is done once a toon is on the friends list.
static func notify_friend() -> void:
	if _live != null and is_instance_valid(_live):
		_live.note_friend()


func note_friend() -> void:
	if FriendsBook.toon_friend_count() <= 0:
		return
	_fill_kind(FRIEND)


## PhoneQuest finishes when Clarabelle's catalog closes.
func note_phone() -> void:
	_fill_kind(PHONE)
	_tell([{"kind": PHONE}])


## Things that happened, for the parts of taskline tasks. See task_parts.gd for the kinds.
## Battles pass wait, and call flush when the round is over.
func note_events(events: Array[Dictionary], wait := false) -> void:
	if events.is_empty():
		return
	# The same reason as in note_cog_defeat: the book reads the playground's copy.
	if is_instance_valid(_live) and _live != self:
		_live.note_events(events, wait)
		return
	for event in events:
		# The gags a Toon learned last. With no gag training at all, any gag will do.
		if String(event.get("kind", "")) == "use":
			event["newest"] = track_id < 0 or int(event.get("track", -1)) == _newest_track()
	_tell(events, wait)
	_note_gags(USE, events, wait)
	for event in events:
		if String(event.get("kind", "")) in ["joke", "treat", "boat"]:
			_count_play(String(event["kind"]))


func flush() -> void:
	if is_instance_valid(_live) and _live != self:
		_live.flush()
	elif _unsaved:
		save()


## Stopping by somebody a task sends this Toon to along the way.
func note_visit(npc_id: int) -> void:
	note_events([{"kind": VISIT, "npc": npc_id}])


## The right punchline for a shopkeeper who had lost it.
func note_quiz(npc_id: int) -> void:
	note_events([{"kind": "quiz", "npc": npc_id}])


## The gags somebody asked for, once they have them.
func note_gags(npc_id: int) -> void:
	note_events([{"kind": "gags", "npc": npc_id}])


## Every part of a taskline task that is waiting for something of these kinds.
func open_parts(kinds: Array) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in _active:
		var info := _info(int(entry["id"]))
		if not info.has("parts"):
			continue
		var more: Dictionary = entry["more"]
		for index: int in (info["parts"] as Array).size():
			var part: Dictionary = info["parts"][index]
			if String(part["kind"]) in kinds and _PARTS.is_open(info, more, index):
				found.append({"id": int(entry["id"]), "index": index, "part": part, "more": more, "left": _PARTS.goal_of(info, index) - _PARTS.count_of(more, index)})
	return found


## Every building and Field Office task without parts that is not done yet, each written as a
## part. The taskline's own are in open_parts.
func simple_places() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in _plain():
		var info := _info(int(entry["id"]))
		var part := _PARTS.simple_part(info)
		if not part.is_empty() and int(entry["progress"]) < int(info.get("goal", 1)):
			found.append({"id": int(entry["id"]), "part": part})
	return found


## Keeps an eye on everything hot or fragile this Toon carries. The parts that were just
## spoiled, each with its task.
func watch_carried(battle: bool) -> Array[Dictionary]:
	var spoiled: Array[Dictionary] = []
	var changed := false
	for entry in _active:
		var info := _info(int(entry["id"]))
		if not info.has("parts"):
			continue
		var told := _PARTS.carry(info, entry["more"], int(Time.get_unix_time_from_system()))
		var gone: Array = told["lost"]
		if battle:
			gone.append_array(_PARTS.shatter(info, entry["more"]))
		changed = changed or bool(told["changed"]) or not gone.is_empty()
		for index: int in gone:
			spoiled.append({"id": int(entry["id"]), "part": info["parts"][index]})
	if changed:
		save()
	return spoiled


## A Toon came back for a new one. What the giver says, or nothing when nothing is needed.
## 0 is an HQ Officer, who can replace anything HQ handed out.
func renew_carried(npc_id: int) -> PackedStringArray:
	var said := PackedStringArray()
	for entry in _active:
		var info := _info(int(entry["id"]))
		if not info.has("parts"):
			continue
		for index: int in (info["parts"] as Array).size():
			var part: Dictionary = info["parts"][index]
			if _PARTS.lost(entry["more"], index) == "" or not _gives(info, part, npc_id):
				continue
			said.append(_WORDS.again(part, _PARTS.lost(entry["more"], index)))
			_PARTS.renew(entry["more"], index)
	if not said.is_empty():
		save()
	return said


## Whether somebody is waiting to give this Toon a new one.
func needs_new(npc_id: int) -> bool:
	for entry in _active:
		var info := _info(int(entry["id"]))
		if not info.has("parts"):
			continue
		for index: int in (info["parts"] as Array).size():
			if _PARTS.lost(entry["more"], index) != "" and _gives(info, info["parts"][index], npc_id):
				return true
	return false


func _gives(info: Dictionary, part: Dictionary, npc_id: int) -> bool:
	return int(part.get("giver", 0)) == npc_id or (npc_id == 0 and int(info.get("from", 0)) == 0)


## Gives back the names of whatever turned up.
func _tell(events: Array[Dictionary], wait := false) -> PackedStringArray:
	var turned_up: PackedStringArray = []
	# What a battle turns up is listed after it. A fish shows its own card.
	var fishing := String(events[0].get("kind", "")) == "fish"
	_GUILD.saw(events)
	_keep_notes()
	for event in events:
		if String(event.get("kind", "")) == "sad":
			_PARTS.fell = true
	var changed := false
	for entry in _active:
		var info := _info(int(entry["id"]))
		if not info.has("parts"):
			continue
		var before := int(entry["progress"])
		var how := {"scale": credit_scale, "instant": one_tick, "sure": sure_drops, "now": int(Time.get_unix_time_from_system())}
		for event in events:
			if info.has("now") and _PARTS.progress(info, entry["more"]) >= _PARTS.goal(info):
				# The last one filled this part, and the next part may count this one already.
				info = _move_along(entry, info, before, String(events[0].get("kind", "")) in _WON_BY)
				before = 0
				changed = true
			var told := _PARTS.apply(info, entry["more"], event, how)
			changed = changed or bool(told["changed"])
			turned_up.append_array(PackedStringArray(told["found"]))
			if fishing:
				continue
			for item: String in told["found"]:
				_battle_notes.append("Items Recovered: %s" % item)
			for item: String in told["missed"]:
				_battle_notes.append("Items Not Recovered: %s" % item)
		entry["progress"] = _PARTS.progress(info, entry["more"])
		if info.has("now") and int(entry["progress"]) >= _PARTS.goal(info):
			info = _move_along(entry, info, before, String(events[0].get("kind", "")) in _WON_BY)
			before = 0
		if int(entry["progress"]) > before and String(events[0].get("kind", "")) in _WON_BY:
			_remember_gain(int(entry["id"]), before, int(entry["progress"]), info)
	if changed and wait:
		_unsaved = true
	elif changed:
		save()
	return turned_up


## Puts the next part of a task in the place of one that is done, without a trip back. It
## pays the same jellybeans a trip back would have. What the new task is.
func _move_along(entry: Dictionary, info: Dictionary, before: int, won: bool) -> Dictionary:
	var next_id := _follow(info)
	if not _known(next_id):
		return info
	var old_id := int(entry["id"])
	var goal := _PARTS.goal(info)
	var ahead := _held_title(_card({"id": next_id, "progress": 0}))
	if won:
		if goal > before:
			_remember_gain(old_id, before, goal, info)
		_battle_notes.append("Next ToonTask: %s" % ahead)
	ToonSocial.hold_notice("Toon HQ: Well done! Here is your next ToonTask: %s." % ahead)
	if info.has("told"):
		news.append(String(info["told"]))
	if not _done.has(old_id):
		_done.append(old_id)
	preload("res://scenes/toons/jellybeans.gd").earn(doubled(_BONUS.beans(info)))
	var next := _info(next_id)
	entry["id"] = next_id
	entry["progress"] = 0
	entry["to_npc"] = int(next.get("npc", 0))
	entry["more"] = _PARTS.fresh(next)
	if not next.has("parts"):
		entry.erase("more")
	entry.erase("misses")
	if tracked_id == old_id:
		tracked_id = next_id
	return next


func note_cog_defeat(cog: String, hood: int = 0, dept: String = "", level: int = -1, skeleton: bool = false, revives: int = 0, department_boss: bool = false, helpers: Array = [], how: Dictionary = {}) -> void:
	# The battle used to update a second copy of the journal. The book kept
	# reading the playground copy, then leaving the street saved that older
	# copy over the defeat.
	if is_instance_valid(_live) and _live != self:
		_live.note_cog_defeat(cog, hood, dept, level, skeleton, revives, department_boss, helpers, how)
		return
	_keep_notes()
	var code := cog.to_lower()
	# QuestManagerAI.toonKilledCogs. A VP, CFO, CJ, or CEO is not a CogQuest.
	# Skelecogs, v2.0s, lasers, and waiters keep their suit code and do count.
	# The five big ones are told about when the whole fight is won. See _note_kind.
	if department_boss or _BIG_BOSS.has(code):
		return
	CogGallery.note(code, bool(how.get("henchman", false)))
	_count_cog(code, hood, dept, level, skeleton, revives, helpers, how)


## Every task that this one Cog counts for.
func _count_cog(code: String, hood: int, dept: String, level: int, skeleton: bool, revives: int, helpers: Array, how: Dictionary) -> void:
	_save_once(_count_cog_now.bind(code, hood, dept, level, skeleton, revives, helpers, how))


func _count_cog_now(code: String, hood: int, dept: String, level: int, skeleton: bool, revives: int, helpers: Array, how: Dictionary) -> void:
	var event := {"kind": COG, "code": code, "dept": dept, "level": level, "skeleton": skeleton, "revives": revives, "place": hood, "street": str(_branch_id(hood))}
	event.merge(how)
	_tell([event])
	# The Counts Twice skill is for Cogs to defeat, and not for items or Bounties.
	if event.has("doubled"):
		how["doubled"] = true
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		var kind := String(info["kind"])
		if not _place_ok(info, hood):
			continue
		var gain := _gain(info, helpers)
		if gain <= 0:
			continue
		if bool(how.get("twice", false)) and kind != RECOVER and not _SPECIAL.is_special(quest_id) and _cog_fits(info, code, dept, level, skeleton, revives, how) and int(info["goal"]) - int(entry["progress"]) > 1:
			gain *= 2
			how["doubled"] = true
		if kind == REVIVE:
			if not _cog_fits(info, code, dept, level, skeleton, revives, how):
				continue
			if int(entry["progress"]) >= int(info["goal"]):
				continue
			var before_v2 := int(entry["progress"])
			_credit(entry, info, gain)
			_remember_gain(quest_id, before_v2, int(entry["progress"]), info)
			changed = true
		elif kind == COG:
			if not _cog_fits(info, code, dept, level, skeleton, revives, how):
				continue
			if int(entry["progress"]) >= int(info["goal"]):
				continue
			var before := int(entry["progress"])
			_credit(entry, info, gain)
			_remember_gain(quest_id, before, int(entry["progress"]), info)
			changed = true
		elif kind == SKELE or _PARTS.SORTS.has(kind):
			if not _cog_fits(info, code, dept, level, skeleton, revives, how):
				continue
			if int(entry["progress"]) >= int(info["goal"]):
				continue
			var before_bone := int(entry["progress"])
			_credit(entry, info, gain)
			_remember_gain(quest_id, before_bone, int(entry["progress"]), info)
			changed = true
		elif kind == RECOVER:
			if String(info.get("holder", "any")) == "fish":
				continue
			if int(entry["progress"]) >= int(info["goal"]):
				continue
			if not _holder_ok(info, code, dept, level):
				continue
			var found := _recover_roll(entry, int(info.get("chance", 100)))
			var item_name := String(info.get("caption", "item"))
			if found:
				var before := int(entry["progress"])
				_credit(entry, info, 1)
				_remember_gain(quest_id, before, int(entry["progress"]), info)
				_battle_notes.append("Items Recovered: %s" % item_name)
			else:
				_battle_notes.append("Items Not Recovered: %s" % item_name)
			changed = true
	if changed:
		save()


## Whether a task for Cogs, Skelecogs or v2.0s counts this one. how says the rest about
## the Cog, for tasks about v3.0s, laser Skelecogs, waiters and invasions.
static func _cog_fits(info: Dictionary, code: String, dept: String, level: int, skeleton: bool, revives: int, how: Dictionary = {}) -> bool:
	var kind := String(info.get("kind", ""))
	if kind == REVIVE and revives <= 0:
		return false
	if not kind in [COG, SKELE, REVIVE] and not _PARTS.SORTS.has(kind):
		return false
	if not _PARTS.sort_ok(info, how):
		return false
	# SkelecogTrackQuest. Current Skelecog tasks name no department.
	if kind == SKELE and not skeleton:
		return false
	var want_dept := String(info.get("dept", ""))
	if want_dept != "" and want_dept != dept:
		return false
	if kind == COG:
		var wanted := String(info.get("cog", "any"))
		if wanted != code and wanted != "any" and wanted != "":
			return false
	var least := int(info.get("level", 0))
	var top := int(info.get("top", 0))
	return (least <= 0 or level >= least) and (top <= 0 or level <= top)


## The facilities each boss task can be done in.
const _BOSS_PLACES: Dictionary = {
	FACTORY: [11500, 11800], FOREMAN: [11500, 11800], PART: [11500, 11800],
	MINT: [12500, 12800], SUPERVISOR: [12500, 12800],
	OFFICE: [13300, 13600], COURSE: [10500, 10800], HALL: [14200, 14600],
}


## How a Cog that is still standing helps a task: 0 for not at all, 1 for a sure step, and
## 2 when it only might, such as an item it may not be holding. A v2.0 falls for good as a
## Skelecog. The boss of a facility also counts for the facility.
func _cog_helps(info: Dictionary, cog: Dictionary, place: int) -> int:
	if info.has("parts"):
		return _cog_helps_parts(info, cog, place)
	if not _place_ok(info, place):
		return 0
	var kind := String(info.get("kind", ""))
	var code := String(cog.get("code", "")).to_lower()
	if _BOSS_PLACES.has(kind):
		var ends: Array = _BOSS_PLACES[kind]
		if not bool(cog.get("boss", false)) or place < int(ends[0]) or place > int(ends[1]):
			return 0
		return 2 if kind == PART else 1
	if _BIG_BOSS.has(code):
		return 0
	var dept := String(cog.get("dept", ""))
	var level := int(cog.get("level", -1))
	if kind == RECOVER:
		return 2 if String(info.get("holder", "any")) != "fish" and _holder_ok(info, code, dept, level) else 0
	var lives := maxi(int(cog.get("revives", 0)), 1 if bool(cog.get("had_revives", false)) else 0)
	var bones := bool(cog.get("skeleton", false)) or int(cog.get("revives", 0)) > 0
	return 1 if _cog_fits(info, code, dept, level, bones, lives, cog) else 0


func _cog_helps_parts(card: Dictionary, cog: Dictionary, place: int) -> int:
	var more := _PARTS.kept(card, card.get("more"))
	var lives := maxi(int(cog.get("revives", 0)), 1 if bool(cog.get("had_revives", false)) else 0)
	var fallen := {
		"code": String(cog.get("code", "")).to_lower(), "dept": String(cog.get("dept", "")), "level": int(cog.get("level", -1)),
		"skeleton": bool(cog.get("skeleton", false)) or int(cog.get("revives", 0)) > 0, "revives": lives,
		"version": cog.get("version", 0), "light": cog.get("light", false), "serves": cog.get("serves", false), "invasion": cog.get("invasion", false),
		"inside": cog.get("inside", []), "office_stars": cog.get("office_stars", 0),
	}
	var best := 0
	for index: int in (card["parts"] as Array).size():
		var part: Dictionary = card["parts"][index]
		if not String(part["kind"]) in _PARTS.FROM_COGS or not _PARTS.is_open(card, more, index):
			continue
		if not _PARTS.counts_in(part, place) or not _PARTS.cog_ok(part, fallen):
			continue
		if not _PARTS.picky(part):
			return 1
		best = 2
	return best


## How many steps of the picked task these Cogs are worth when they fall.
func cogs_ahead(card: Dictionary, cogs: Array, place: int, helpers: Array) -> int:
	if bool(card.get("ready", false)):
		return 0
	var found := 0
	for cog: Dictionary in cogs:
		if _cog_helps(card, cog, place) == 1:
			found += _gain(card, helpers)
	return clampi(found, 0, int(card.get("goal", 1)) - int(card.get("progress", 0)))


## Every task in the book that this Cog helps, as its words and whether it only might.
func tasks_for_cog(cog: Dictionary, place: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var cards := entries()
	for entry in _specials_open():
		cards.append(_card(entry))
	for card: Dictionary in cards:
		if bool(card.get("ready", false)):
			continue
		var helps := _cog_helps(card, cog, place)
		if helps == 0:
			continue
		var title := String(card.get("caption", "ToonTask"))
		var goal := int(card.get("goal", 1))
		if goal > 1:
			title += " (%d of %d)" % [int(card.get("progress", 0)), goal]
		found.append({"title": title, "maybe": helps == 2})
	return found


## FactoryQuest. Defeating the Factory Foreman counts. Walking out does not.
func note_factory(zone: int, helpers: Array = []) -> void:
	preload("res://scenes/achievements/achievements.gd").note("facility")
	_tell([{"kind": FACTORY, "place": zone}])
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != FACTORY:
			continue
		if not _place_ok(info, zone):
			continue
		var gain := _gain(info, helpers)
		if gain <= 0:
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var before := int(entry["progress"])
		_credit(entry, info, gain)
		_remember_gain(quest_id, before, int(entry["progress"]), info)
		changed = true
	if changed:
		save()


func note_vp(zone: int = 11000, helpers: Array = []) -> void:
	_note_kind(VP, zone, helpers)


func note_cfo(zone: int = 12000, helpers: Array = []) -> void:
	_note_kind(CFO, zone, helpers)


func note_rescue(zone: int = 11000, helpers: Array = []) -> void:
	_note_kind(RESCUE, zone, helpers)


func note_part(zone: int, helpers: Array = []) -> void:
	_note_kind(PART, zone, helpers)


func note_cj(zone: int = 13000, helpers: Array = []) -> void:
	_note_kind(CJ, zone, helpers)


func note_ceo(zone: int = 10000, helpers: Array = []) -> void:
	_note_kind(CEO, zone, helpers)


## zone is the office itself (13300 through 13600). Lawbot HQ, 13000, matches
## every office. One office matches only that office.
func note_office(zone: int, helpers: Array = []) -> void:
	preload("res://scenes/achievements/achievements.gd").note("facility")
	_note_kind(OFFICE, zone, helpers)


## zone is the course itself (10500, 10600, or 10700). Bossbot HQ, 10000,
## matches every course. One course matches only that course.
func note_course(zone: int, helpers: Array = []) -> void:
	preload("res://scenes/achievements/achievements.gd").note("facility")
	_note_kind(COURSE, zone, helpers)


## zone is the street the field office stands on. A playground task matches
## the whole playground. A street task matches only that street. A task can also
## want an office of one department, or one with enough stars.
func note_field(zone: int, helpers: Array = [], dept: String = "s", stars: int = 1) -> void:
	_note_kind(FIELD, zone, helpers, {"dept": dept.to_lower(), "stars": stars})


## zone is the building itself (14200, 14300, 14400 or 14600). Protobot HQ, 14000, matches
## all four.
func note_hall(zone: int, helpers: Array = []) -> void:
	preload("res://scenes/achievements/achievements.gd").note("facility")
	_note_kind(HALL, zone, helpers)


func note_crd(zone: int = 14000, helpers: Array = []) -> void:
	_note_kind(CRD, zone, helpers)


## id is the mini-boss without the "boss_" of the Cog Gallery, such as "foreman".
func note_mini_boss(id: String, zone: int, helpers: Array = []) -> void:
	note_events([{"kind": "boss", "boss": id, "place": zone}] as Array[Dictionary])
	_open_bosses.clear()
	if not CogGallery.mini_boss(_HOMES.gallery_id(id)).is_empty():
		_note_kind(MINI_BOSS, zone, helpers)


## What a Toon's gags were worth in experience, one number for each track. A full track counts
## too, though the Toon keeps none of it.
func note_exp(gained: Array, zone: int) -> void:
	if is_instance_valid(_live) and _live != self:
		_live.note_exp(gained, zone)
		return
	var events: Array[Dictionary] = []
	for track in gained.size():
		if int(gained[track]) > 0:
			events.append({"kind": EXP, "track": track, "amount": int(gained[track]), "place": zone})
	if events.is_empty():
		return
	_tell(events)
	_note_gags(EXP, events)


## The simpler tasks about gags. The events of one call all happen in the same place.
func _note_gags(kind: String, events: Array[Dictionary], wait := false) -> void:
	var ours := events.filter(func(event: Dictionary) -> bool: return String(event.get("kind", "")) == kind)
	if ours.is_empty():
		return
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != kind or not _place_ok(info, int(ours[0].get("place", 0))):
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var wanted := int(info.get("gag_track", -1))
		var total := 0
		for event: Dictionary in ours:
			if wanted < 0 or wanted == int(event["track"]):
				total += int(event.get("amount", 1))
		if total <= 0:
			continue
		var before := int(entry["progress"])
		_credit(entry, info, total)
		_remember_gain(quest_id, before, int(entry["progress"]), info)
		changed = true
	if changed and wait:
		_unsaved = true
	elif changed:
		save()


## about is what else there is to say about it, such as a Field Office's stars.
func _note_kind(kind: String, zone: int, helpers: Array = [], about: Dictionary = {}) -> void:
	_save_once(_note_kind_now.bind(kind, zone, helpers, about))


func _note_kind_now(kind: String, zone: int, helpers: Array, about: Dictionary) -> void:
	_keep_notes()
	_tell([{"kind": kind, "place": zone}.merged(about)])
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != kind:
			continue
		if not _place_ok(info, zone):
			continue
		if kind == FIELD and not _PARTS.field_ok(info, about):
			continue
		var gain := _gain(info, helpers)
		if gain <= 0:
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var before := int(entry["progress"])
		_credit(entry, info, gain)
		_remember_gain(quest_id, before, int(entry["progress"]), info)
		changed = true
	if changed:
		save()
	if _BIG_BOSS.has(kind):
		note_bounty(kind, {})
		_note_kind(MEGA_BOSS, zone, helpers)
		# A mega-boss is also a Cog of its department.
		_count_cog(kind, zone, String(_BIG_BOSS[kind]), _BIG_LEVEL, false, 0, helpers, {})


## MintQuest. The supervisor battle counts. Walking out of the mint does not.
func note_mint(zone: int, helpers: Array = []) -> void:
	preload("res://scenes/achievements/achievements.gd").note("facility")
	_tell([{"kind": MINT, "place": zone}])
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != MINT:
			continue
		if not _place_ok(info, zone):
			continue
		var gain := _gain(info, helpers)
		if gain <= 0:
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var before := int(entry["progress"])
		_credit(entry, info, gain)
		_remember_gain(quest_id, before, int(entry["progress"]), info)
		changed = true
	if changed:
		save()


## SupervisorQuest. The same win that clears the mint.
func note_supervisor(zone: int, helpers: Array = []) -> void:
	_tell([{"kind": SUPERVISOR, "place": zone}])
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != SUPERVISOR:
			continue
		if not _place_ok(info, zone):
			continue
		var gain := _gain(info, helpers)
		if gain <= 0:
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var before := int(entry["progress"])
		_credit(entry, info, gain)
		_remember_gain(quest_id, before, int(entry["progress"]), info)
		changed = true
	if changed:
		save()


## ForemanQuest. The same win that clears the factory.
func note_foreman(zone: int, helpers: Array = []) -> void:
	_tell([{"kind": FOREMAN, "place": zone}])
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != FOREMAN:
			continue
		if not _place_ok(info, zone):
			continue
		var gain := _gain(info, helpers)
		if gain <= 0:
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var before := int(entry["progress"])
		_credit(entry, info, gain)
		_remember_gain(quest_id, before, int(entry["progress"]), info)
		changed = true
	if changed:
		save()


## The tall Cog buildings this Toon took back before a task that asks for them was handed out.
func _count_tally(info: Dictionary, row: Dictionary) -> void:
	if not bool(info.get("tally", false)):
		return
	for _building in int(line.get("tall", 0)):
		_PARTS.apply(info, row["more"], {"kind": BUILDING, "dept": "s", "floors": _TALL, "place": 2000}, {})
	row["progress"] = _PARTS.progress(info, row["more"])


## Kept from the first task of The Brrrgh on. Its last task counts them.
func _keep_tally(floors: int) -> void:
	var file := _line_file()
	if floors < _TALL or file.is_empty():
		return
	for home: Dictionary in file["lanes"]:
		for spot: Dictionary in home["steps"]:
			for version: Dictionary in spot.get("versions", []):
				if bool(version.get("tally", false)):
					line["tall"] = int(line.get("tall", 0)) + 1
					save()
					return


## QuestManagerAI.toonKilledBuilding. One building, of this department and height.
func note_building(the_track: String, floors: int, zone: int, helpers: Array = []) -> void:
	_keep_notes()
	var dept := the_track.to_lower()
	_keep_tally(floors)
	preload("res://scenes/achievements/achievements.gd").note("building")
	if floors >= 5 and helpers.is_empty():
		preload("res://scenes/achievements/achievements.gd").note("solo")
	_tell([{"kind": BUILDING, "dept": dept, "floors": floors, "place": zone}])
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != BUILDING:
			continue
		if not _place_ok(info, zone):
			continue
		if not _PARTS.building_ok(_PARTS.simple_part(info), dept):
			continue
		if floors < int(info.get("floors", 1)):
			continue
		var gain := _gain(info, helpers)
		if gain <= 0:
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var before := int(entry["progress"])
		_credit(entry, info, gain)
		_remember_gain(quest_id, before, int(entry["progress"]), info)
		changed = true
	if changed:
		save()


## RecoverItemQuest from a fish. The pond calls this when a fish is reeled in.
## Gives back the names of the ToonTask items that came up with it.
func note_fish(zone: int = 0, genus: int = -1, species: int = -1) -> PackedStringArray:
	var found := _tell([{"kind": "fish", "place": zone}, {"kind": "catch", "place": zone, "genus": genus, "species": species}])
	note_play(_SPECIAL.CATCH)
	var changed := false
	for entry in _plain():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != RECOVER:
			continue
		if String(info.get("holder", "")) != "fish":
			continue
		if not _place_ok(info, zone):
			continue
		if int(entry["progress"]) >= int(info["goal"]):
			continue
		var chance := int(info.get("chance", 100))
		if not sure_drops and randf() * 100.0 > float(chance):
			continue
		_credit(entry, info, 1)
		var item := String(info.get("caption", "Item"))
		if int(info["goal"]) > 1:
			item = "%s (%d of %d)" % [item.trim_prefix("%d " % int(info["goal"])), int(entry["progress"]), int(info["goal"])]
		found.append(item)
		changed = true
		# findItemInWater returns the first item. One catch recovers one task.
		break
	if changed:
		save()
	return found


## The first finished task an HQ officer can take.
func ready_hq() -> Dictionary:
	for entry in _active:
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		# Bringing something to HQ is finished by walking in, like any visit.
		if not is_complete(quest_id) and not _by_talking(_info(quest_id)):
			continue
		var card := _card(entry)
		if String(card.get("turn_in", "")) != "hq" and not card.has("also_hq"):
			continue
		return card
	return {}


## An unfinished task that turns in at HQ. The officer says the progress line
## instead of offering another task.
func pending_hq() -> int:
	for entry in _active:
		var quest_id := int(entry["id"])
		if not _known(quest_id) or is_complete(quest_id):
			continue
		var card := _card(entry)
		if String(card.get("kind", "")) == TRACK:
			continue
		if String(card.get("turn_in", "")) == "hq":
			return quest_id
	return 0


## TrackChoiceQuest aimed at HQ. The officer asks for the choice instead of
## saying the task is still unfinished.
func hq_track_choice() -> int:
	if _fix_choice():
		save()
	for entry in _active:
		var quest_id := int(entry["id"])
		var info: Dictionary = _info(quest_id)
		if String(info.get("kind", "")) != TRACK:
			continue
		var dest := _dest(entry)
		if dest == 0 or dest == 1000:
			return quest_id
	return makeup_choice()


## The tracks whose first gag this Toon can use.
## The track this Toon finished training last. While a new one is being trained, that is the
## one before it.
func _newest_track() -> int:
	var owned := _owned_tracks()
	if owned.has(track_id):
		return track_id
	if owned.has(int(line.get("trained", -1))):
		return int(line["trained"])
	# Toons from before this was written down. Lure and Drop come from Donald's Dock.
	for the_track: int in [_DROP, _LURE, _SOUND, _HEAL]:
		if owned.has(the_track):
			return the_track
	return track_id


## The track a "newest gag track" task wants, or -1 for any. The picture on the card asks.
func _track_to_practice() -> int:
	return -1 if track_id < 0 else _newest_track()


func _owned_tracks() -> Array[int]:
	var found: Array[int] = []
	var loadout := ToonLoadout.for_slot(_slot) if _slot >= 0 else ToonLoadout.for_selected()
	for the_track in ToonLoadout.TRACK_COUNT:
		if loadout.unlocked(the_track, 0):
			found.append(the_track)
	return found


## chooseTrackChoiceQuest for The Brrrgh. Both choices are tracks the Toon is
## still missing, and Trap comes first for a Toon who has passed on it so far.
func _brrrgh_choice() -> int:
	var owned := _owned_tracks()
	var best := _BRRRGH_CHOICES[0]
	var best_score := -1
	for quest_id in _BRRRGH_CHOICES:
		var score := 0
		for the_track in choice_tracks(quest_id):
			if not owned.has(int(the_track)):
				score += 11 if int(the_track) == _TRAP else 10
		if score > best_score:
			best = quest_id
			best_score = score
	return best


## A choice handed out before it looked at the Toon can name a track the Toon
## already has. That one is swapped for the right pair.
func _fix_choice() -> bool:
	for entry in _active:
		var quest_id := int(entry["id"])
		if not _BRRRGH_CHOICES.has(quest_id):
			continue
		var right := _brrrgh_choice()
		if right == quest_id:
			return false
		var owned := _owned_tracks()
		for the_track in choice_tracks(quest_id):
			if owned.has(int(the_track)):
				entry["id"] = right
				if tracked_id == quest_id:
					tracked_id = right
				return true
	return false


## The Brrrgh once offered tracks a Toon already had, and training one of those
## again left the Toon a track short. HQ offers that Toon the choice again.
func makeup_choice() -> int:
	if reward_tier < 12:
		return 0
	for entry in _active:
		if String(_info(int(entry["id"])).get("kind", "")) == TRACK:
			return 0
	var owned := _owned_tracks()
	if owned.size() >= ALL_TRACKS:
		return 0
	# Tiers 12 and 13 are the training itself. A new track there is not owned yet.
	# On the new taskline The Brrrgh has its own choice, and its own training after it.
	if (reward_tier < 14 or _line_covers()) and not owned.has(track_id):
		return 0
	if _line_covers() and not _line_chose(_line_file()):
		return 0
	return _brrrgh_choice()


## The track a made-up choice opened at once. The playground hands out the gag.
func take_makeup_track() -> int:
	var the_track := _makeup_track
	_makeup_track = -1
	return the_track


func _repeats(quest_id: int) -> bool:
	return _SIDE.is_side(quest_id) or int(_info(quest_id).get("tier", 0)) == _LAST_TIER


## Minnie's Melodyland offers Trap, or Lure to a Toon who picked Drop over it, and whichever
## of Toon-up and Sound this Toon is still missing.
func _missing_pair() -> Array:
	var owned := _owned_tracks()
	var pair: Array = []
	var first := _LURE if owned.has(_DROP) and not owned.has(_LURE) else _TRAP
	# A Toon who has some of these already is offered the next ones on the list.
	for the_track: int in [first, _HEAL, _SOUND, _TRAP, _LURE, _DROP]:
		if pair.size() < 2 and not owned.has(the_track) and not pair.has(the_track):
			pair.append(the_track)
	return pair if pair.size() == 2 else [_TRAP, _HEAL]


## The poster and the words of a choice that depends on the Toon.
func _show_choice(card: Dictionary) -> void:
	for part: Dictionary in card.get("parts", []):
		if part.has("newest"):
			card["newest_track"] = _track_to_practice
	if not bool(card.get("by_toon", false)):
		return
	var pair := _missing_pair()
	card["tracks"] = pair
	card["caption"] = "%s or %s" % [ToonLoadout.TRACK_NAMES[int(pair[0])], ToonLoadout.TRACK_NAMES[int(pair[1])]]


## The two gag tracks this choice offers. Toontown Central is Toon-up and Sound.
func choice_tracks(quest_id: int) -> Array:
	var info: Dictionary = _info(quest_id)
	if bool(info.get("by_toon", false)):
		return _missing_pair()
	var raw: Variant = info.get("tracks", [])
	var tracks: Array = []
	if typeof(raw) == TYPE_ARRAY:
		for item in raw:
			tracks.append(int(item))
	if tracks.size() < 2:
		return [0, 3]
	return tracks


## RewardPanel shows these once, after the gag experience, then clears them.
func take_battle_notes() -> String:
	_keep_notes()
	if _battle_notes.is_empty():
		return ""
	var text := "\n".join(_battle_notes)
	_battle_notes = PackedStringArray()
	return text


## One row per task that advanced in this battle. before is the count at the
## first credit, after is the count when the victory screen opens.
func take_quest_gains() -> Array:
	_keep_notes()
	var pending := _quest_gains.duplicate(true)
	_quest_gains = []
	return pending


## Every task this Toon holds, for the victory screen: the ToonTasks and then the Daily, Weekly
## and Just for Fun ones. before is lower than after for the ones this battle moved. A
## goal of nought is a task with nothing to count.
func victory_rows() -> Array:
	var gains := {}
	for gain: Dictionary in take_quest_gains():
		gains[int(gain["id"])] = gain
	var cards := entries()
	for entry in _specials_open():
		cards.append(_card(entry))
	var rows: Array = []
	for card in cards:
		var goal := int(card["goal"])
		var now := int(card["progress"])
		var row := {
			"title": _held_title(card),
			"before": now,
			"after": now,
			"goal": goal if goal > 1 or bool(card.get("show_count", false)) else 0,
			"ready": bool(card["ready"]),
			"note": _held_note(card),
			"picture": _TASK_ICONS.of(card),
			"line": _TASK_ICONS.line(card),
			"moved": gains.has(int(card["id"])),
		}
		if row["moved"]:
			row["before"] = mini(int(gains[int(card["id"])]["before"]), now)
		rows.append(row)
	return rows


func _held_title(card: Dictionary) -> String:
	var caption := String(card.get("caption", "ToonTask"))
	var kind := String(card.get("kind", ""))
	if kind == VISIT and not caption.begins_with("Visit "):
		return "Visit " + caption
	if kind in [TRACK, FRIEND, PHONE, TROLLEY, GAG]:
		return caption
	return _reward_title(card).replace("Defeat A ", "Defeat a ").replace("Recover A ", "Recover a ")


## The small line under a task that has no count to show.
func _held_note(card: Dictionary) -> String:
	if bool(card["ready"]):
		if card.has("special"):
			return "Done! Turn it in to an HQ Officer"
		var who := String(card.get("return_name", ""))
		return "Done! Return to " + (who if who != "" else "an HQ Officer")
	return ", ".join(String(card.get("brief", card.get("where", ""))).split("\n", false))


func _keep_notes() -> void:
	if _note_slot == _slot:
		return
	_note_slot = _slot
	_battle_notes = PackedStringArray()
	_quest_gains = []


func _remember_gain(quest_id: int, before: int, after: int, info: Dictionary) -> void:
	_keep_notes()
	for item in _quest_gains:
		var gain: Dictionary = item
		if int(gain.get("id", 0)) != quest_id:
			continue
		gain["after"] = after
		return
	_quest_gains.append({
		"id": quest_id,
		"title": _reward_title(info),
		"before": before,
		"after": after,
		"goal": int(info.get("goal", 1)),
		"word": String(info.get("done_word", _WORDS.DONE_WORD.get(String(info.get("kind", "")), "defeated"))),
	})


## RewardPanel.getQuestIntervalList. "Defeat 3 Cogs : 2 of 3 defeated".
func _reward_title(info: Dictionary) -> String:
	if info.has("title"):
		return String(info["title"])
	var caption := String(info.get("caption", "task"))
	if caption.begins_with("A "):
		caption = "a " + caption.substr(2)
	var kind := String(info.get("kind", ""))
	if kind == RECOVER:
		var holder := String(info.get("holder_name", "The Cogs"))
		if holder.is_empty():
			holder = "The Cogs"
		return "Recover %s from %s" % [caption, holder]
	if kind == EXP or kind == USE:
		var verb := "Gain " if kind == EXP else "Use "
		return caption if caption.begins_with(verb) else verb + caption
	if _PARTS.PLAYS.has(kind) or _WORDS._is_deed(info):
		return caption
	return "Defeat %s" % caption


func use_clothing_ticket() -> bool:
	if clothing_tickets <= 0:
		return false
	clothing_tickets -= 1
	save()
	return true


## DeliverItemQuest is carried from the moment it is given until the NPC takes it.
func carrying_delivery() -> bool:
	for entry in _active:
		var info: Dictionary = _info(int(entry["id"]))
		if String(info.get("headline", "")) == "DELIVER":
			return true
	return false


## Finishing a trolley ride calls this. Nothing else marks quest 110 complete.
func note_trolley(beans := 0) -> void:
	_tell([{"kind": TROLLEY}, {"kind": "beans", "amount": beans}])
	preload("res://scenes/achievements/achievements.gd").note("trolley")
	note_play(TROLLEY)
	save()


## One more of something fun, such as a trolley ride, a kart race or a picked flower. The
## kinds are PLAYS in task_parts.gd.
func note_play(kind: String, many := 1) -> void:
	# Fish have an event of their own, with the pond they came from.
	if kind != _SPECIAL.CATCH and kind != TROLLEY:
		var events: Array[Dictionary] = []
		for _one in many:
			events.append({"kind": kind})
		_tell(events)
	_count_play(kind, many)


## Whether a task is waiting for one of these. Treasures ask, since a Toon who feels fine
## leaves them alone otherwise.
func wants_play(kind: String) -> bool:
	return not open_parts([kind]).is_empty() or _plain().any(func(entry: Dictionary) -> bool:
		var info := _info(int(entry["id"]))
		return String(info.get("kind", "")) == kind and int(entry["progress"]) < int(info["goal"]))


func _count_play(kind: String, many := 1) -> void:
	var changed := false
	for entry in _plain():
		var info := _info(int(entry["id"]))
		if String(info.get("kind", "")) != kind or int(entry["progress"]) >= int(info["goal"]):
			continue
		_credit(entry, info, many)
		changed = true
	if changed:
		save()


## The tasks that count one thing, which is all of them but the taskline's.
func _plain() -> Array[Dictionary]:
	return _every().filter(func(entry: Dictionary) -> bool:
		return not _info(int(entry["id"])).has("parts")
	)


## Everything that can still make progress: the ToonTasks, then the special ones.
func _every() -> Array[Dictionary]:
	return _active + _specials_open()


func _specials_open() -> Array[Dictionary]:
	_freshen()
	var open: Array[Dictionary] = []
	for slot: String in _SPECIAL.SLOTS:
		if _specials.has(slot) and not bool((_specials[slot] as Dictionary).get("done", false)):
			open.append(_specials[slot])
	return open


## A new day or week brings a new task, one more reset and new Bounties. Whatever is finished
## waits to be turned in first. This runs many times a second, so nothing is saved here: the
## same day always makes the same changes.
func _freshen() -> void:
	if not in_playground:
		return
	for slot: String in [_SPECIAL.DAILY, _SPECIAL.WEEKLY]:
		var now := _SPECIAL.stamp(slot)
		_count_resets(slot, now)
		var old: Dictionary = _specials.get(slot, {})
		_mend_stamp(old, now)
		if not old.is_empty() and (int(old["stamp"]) >= now or (not bool(old["done"]) and _filled(old))):
			continue
		_specials[slot] = _new_special(slot, now)
	var rows: Dictionary = _specials.get("bounty", {})
	for slot: String in rows:
		var row: Dictionary = rows[slot]
		if String(row["boss"]) == "":
			continue
		var now := _BOUNTIES.stamp(slot)
		_mend_stamp(row, now)
		if int(row["stamp"]) >= now or _bounty_owes(row):
			continue
		rows[slot] = {"boss": "", "last": String(row["boss"])}


## A clock that was turned back leaves a day or week that is still to come, and that one is
## waited for, so nothing is paid twice. One this far ahead only comes from a clock that was
## badly wrong, and nobody should wait for that.
const _FAR_AHEAD := 7


static func _mend_stamp(row: Dictionary, now: int) -> void:
	if int(row.get("stamp", now)) > now + _FAR_AHEAD:
		row["stamp"] = now


func _filled(entry: Dictionary) -> bool:
	return int(entry["progress"]) >= int(_info(int(entry["id"])).get("goal", 1))


## One more reset for every day or week that went by, played or not. Turning the clock back
## and forward again gives none.
func _count_resets(slot: String, now: int) -> void:
	if not _specials.has("resets"):
		_specials["resets"] = {}
	var all: Dictionary = _specials["resets"]
	if not all.has(slot):
		all[slot] = {"have": 1, "stamp": now}
	var row: Dictionary = all[slot]
	_mend_stamp(row, now)
	if now > int(row["stamp"]):
		row["have"] = mini(int(row["have"]) + now - int(row["stamp"]), _SPECIAL.MOST_RESETS)
		row["stamp"] = now


func _new_special(slot: String, which: int) -> Dictionary:
	var turn := which + int((_specials.get("ahead", {}) as Dictionary).get(slot, 0))
	return {"id": _SPECIAL.pick(slot, turn, step(), _abilities()), "progress": 0, "stamp": which, "done": false}


## What a special task may need from this Toon. It is in several files, so it is looked up on
## arriving and when something is about to be chosen, and kept in between.
func _abilities(again := false) -> Dictionary:
	if not again and not _can.is_empty():
		return _can
	var mine := _slot < 0 or _slot == ToonRoster.selected_index()
	var loadout := ToonLoadout.in_play() if mine else ToonLoadout.for_slot(_slot)
	var tracks: Array[int] = []
	for the_track in ToonLoadout.TRACK_COUNT:
		if loadout.unlocked(the_track, 0):
			tracks.append(the_track)
	var plots: Array = (preload("res://scenes/estate/garden.gd")._record() as Dictionary).get("plots", [])
	# An Uber Toon at their limit has all the Laff they will ever have, so that is enough for any
	# boss they have already beaten.
	var boss_laff := ToonLoadout.MAX_LAFF if loadout.laff_cap > 0 and loadout.max_hp >= loadout.laff_cap else loadout.max_hp
	_can = {
		"laff": loadout.max_hp,
		"boss_laff": boss_laff,
		"tracks": tracks,
		"golf": visited.has(17000),
		"kart": KartGarage.has_kart(),
		"doodle": preload("res://scenes/pets/doodle_kennel.gd").has_pet(),
		"garden": plots.any(func(plot: Variant) -> bool: return plot is Dictionary and not (plot as Dictionary).is_empty()),
		"mini": not _BOUNTIES.open_to(_BOUNTIES.DAY, self, boss_laff).is_empty(),
		"mega": not _BOUNTIES.open_to(_BOUNTIES.MEGA, self, boss_laff).is_empty(),
	}
	return _can


## The Daily, Weekly and Just for Fun cards, always in that order. There are none until the
## Toon is out of the Toontorial, and no Just for Fun one until it is picked at an HQ. "special"
## on a card is its slot. collected is a task that was already turned in.
func special_cards() -> Array[Dictionary]:
	_freshen()
	var cards: Array[Dictionary] = []
	for slot: String in _SPECIAL.SLOTS:
		if not _specials.has(slot):
			continue
		var card := _card(_specials[slot])
		card["collected"] = bool((_specials[slot] as Dictionary)["done"])
		cards.append(card)
	return cards


# ---- Cheesy effects ----

## Somebody was given an effect, or had theirs taken off. The Toon in the world changes to it.
signal effect_changed
const _CHEESY := preload("res://scenes/toons/cheesy.gd")
## The longest an effect the Toon keeps adding to can get, in seconds. The original's longest
## reward was as long.
const _EFFECT_MOST := 43200 * 60


## Puts a cheesy effect on for this many minutes of real time. More of the same one adds to
## what is left, and another one takes its place. hood ties it to one place, as in cheesy.gd.
## An id of 0 takes it off.
func give_effect(id: int, minutes: int, hood := 0) -> void:
	id = _CHEESY.known(id)
	if id == _CHEESY.NORMAL or minutes <= 0:
		if effect.is_empty():
			return
		effect = {}
	else:
		var now := int(ToonNet.now())
		var from := now
		if effect_now() == id:
			from = int(effect["until"])
			# Time won for everywhere is not lost to a reward for one place.
			if int(effect.get("hood", 0)) == 0:
				hood = 0
		effect = {"id": id, "hood": hood, "until": mini(from + minutes * 60, now + _EFFECT_MOST)}
	save()
	effect_changed.emit()


## The effect this Toon has on, or 0. One that ran out is as good as gone, so nothing has to
## be saved when that happens.
func effect_now() -> int:
	return _CHEESY.known(int(effect.get("id", 0))) if effect_left() > 0 else 0


## Seconds until it wears off.
func effect_left() -> int:
	return maxi(int(effect.get("until", 0)) - int(ToonNet.now()), 0)


# ---- Part 2: resets, Just for Fun, turning in, Bounties and badges (CORE) ----

## How far along the storyline this Toon is: 0 in Toontown Central up to 7 in Funny Farm, and 8
## once the story is over.
func step() -> int:
	# The Cog HQ and Silly Meter storylines have no tiers. They are not steps of the way.
	var files: Array[Dictionary] = _LINE.files().filter(func(file: Dictionary) -> bool: return not (file["tiers"] as Array).is_empty())
	if files.is_empty():
		return 0
	if ending_seen() or reward_tier > int((files.back()["tiers"] as Array).max()):
		return files.size()
	for index in files.size():
		if (files[index]["tiers"] as Array).any(func(t: Variant) -> bool: return int(t) == reward_tier):
			return index
	return 0


## The saved resets of the Daily or the Weekly Task, up to 3.
func resets_left(slot: String) -> int:
	_freshen()
	return int(((_specials.get("resets", {}) as Dictionary).get(slot, {}) as Dictionary).get("have", 0))


## The tasks a reset can swap this one for: two about Cogs and one that isn't. They stay the
## same until one is taken or the day is over. Empty when there is nothing to reset, which is
## also so for a task that is finished.
func reset_choices(slot: String) -> Array[int]:
	var found: Array[int] = []
	if not slot in [_SPECIAL.DAILY, _SPECIAL.WEEKLY] or resets_left(slot) <= 0 or not _specials.has(slot):
		return found
	var entry: Dictionary = _specials[slot]
	if bool(entry["done"]) or _filled(entry):
		return found
	var now := _SPECIAL.stamp(slot)
	var offer := _offer_of(slot)
	if int(offer.get("stamp", 0)) != now:
		var rows: Array = []
		for quest_id: int in _SPECIAL.choices(slot, step(), _abilities(true), 2, 1, [_SPECIAL.row_of(int(entry["id"]))]):
			rows.append({"id": quest_id, "extra": {}})
		offer = {"stamp": now, "rows": rows}
		_offers()[slot] = offer
		save()
	for row: Dictionary in offer["rows"]:
		found.append(int(row["id"]))
	return found


## Uses up a reset and starts one of its choices from nothing.
func use_reset(slot: String, quest_id: int) -> bool:
	if not reset_choices(slot).has(quest_id):
		return false
	_specials["resets"][slot]["have"] = resets_left(slot) - 1
	_offers().erase(slot)
	_put_in(slot, {"id": quest_id, "progress": 0, "stamp": _SPECIAL.stamp(slot), "done": false})
	save()
	return true


## The Just for Fun tasks an HQ Officer has for this Toon, each as {"id", "extra"}. Three
## different ones, and the same three until one of them is turned in, so walking away or
## giving one up doesn't bring better prizes. Empty while the Toon has one.
func fun_offers() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not in_playground or _specials.has(_SPECIAL.FUN):
		return found
	var now := step()
	var offer := _offer_of(_SPECIAL.FUN)
	# These were made for the playground this Toon was in then.
	if offer.is_empty() or int(offer["stamp"]) != now:
		var can := _abilities(true)
		var with_cogs := 1 + randi() % 2
		var ids := _SPECIAL.choices(_SPECIAL.FUN, now, can, with_cogs, 3 - with_cogs, [_fun_last])
		var extras := _roll_extras(ids.size(), now, bool(can["kart"]))
		var rows: Array = []
		for index: int in ids.size():
			rows.append({"id": ids[index], "extra": extras[index]})
		offer = {"stamp": now, "rows": rows}
		_offers()[_SPECIAL.FUN] = offer
		save()
	for row: Dictionary in offer["rows"]:
		found.append(row.duplicate(true))
	return found


func take_fun(quest_id: int) -> bool:
	for row: Dictionary in fun_offers():
		if int(row["id"]) != quest_id:
			continue
		var entry := {"id": quest_id, "progress": 0, "stamp": 0, "done": false}
		if not (row["extra"] as Dictionary).is_empty():
			entry["extra"] = row["extra"]
		_put_in(_SPECIAL.FUN, entry)
		save()
		return true
	return false


## Gives up the Just for Fun task. The officer still has the same three.
func drop_fun() -> bool:
	if not _specials.has(_SPECIAL.FUN):
		return false
	_forget(int((_specials[_SPECIAL.FUN] as Dictionary)["id"]))
	_specials.erase(_SPECIAL.FUN)
	save()
	return true


## The cards of the special tasks that are ready to turn in.
func ready_specials() -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for entry in _specials_open():
		if _filled(entry):
			cards.append(_card(entry))
	return cards


## What a ToonTask pays in jellybeans while the Double Jellybeans event is on.
static func doubled(beans: int) -> int:
	return beans * _HOLIDAYS.double_beans()


## Pays for a finished special task, once. "beans" is what was really paid with any boost,
## "extra" is what came on top in words such as "Clothing Ticket", or empty, and "slot" is
## empty when there was nothing to pay.
func turn_in_special(quest_id: int) -> Dictionary:
	for entry in _specials_open():
		if int(entry["id"]) != quest_id or not _filled(entry):
			continue
		var info := _info(quest_id)
		var slot := String(info["special"])
		var extra: Dictionary = entry.get("extra", {})
		_forget(quest_id)
		# It is closed before anything is paid, so nothing can pay twice.
		if slot == _SPECIAL.FUN:
			_fun_last = _SPECIAL.row_of(quest_id)
			_specials.erase(slot)
			_offers().erase(slot)
		else:
			entry["done"] = true
			_offers().erase(slot)
			_freshen()
			# Nothing else keeps count of these. An achievement and a pair of gloves need it.
			preload("res://scenes/achievements/achievements.gd").note("task_" + slot)
		var paid := _BEANS.earn(doubled(int(info["prize"])))
		_give_extra(extra)
		# give_effect saves the whole journal by itself.
		if String(extra.get("kind", "")) != "effect":
			save()
		return {"beans": paid, "extra": extra_words(extra).trim_prefix("Reward: "), "slot": slot}
	return {"beans": 0, "extra": "", "slot": ""}


## "Reward: Clothing Ticket", or empty for a task that only pays jellybeans.
func extra_words(extra: Dictionary) -> String:
	match String(extra.get("kind", "")):
		"clothing":
			return "Reward: Clothing Ticket"
		"beans":
			return "Reward: %d jellybeans" % doubled(int(extra["amount"]))
		"racing":
			return "Reward: %d Racing Tickets" % int(extra["amount"])
		"effect":
			return "Reward: " + _CHEESY.reward_words(int(extra["id"]), int(extra["minutes"]))
		"boost":
			return "Reward: " + _BOOSTS.words(extra["boost"])
	return ""


func _give_extra(extra: Dictionary) -> void:
	match String(extra.get("kind", "")):
		"clothing":
			clothing_tickets += 1
		"beans":
			_BEANS.earn(doubled(int(extra["amount"])))
		"racing":
			KartGarage.set_tickets(KartGarage.tickets() + int(extra["amount"]))
		"effect":
			give_effect(int(extra["id"]), int(extra["minutes"]))
		"boost":
			_BOOSTS.start(extra["boost"])


## The racing tickets for each step of the way.
const _TICKETS: Array[int] = [25, 30, 40, 50, 60, 70, 80, 90, 100]
## The cheesy effects for each step of the way, and how many minutes they last.
const _EFFECTS: Array[Array] = [
	[[5, 6], 20], [[1, 2], 20], [[1, 2, 3, 4, 5, 6], 60], [[1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 120],
	[[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 1440], [[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 1440],
	[[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 1440], [[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 1440],
	[[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 2880],
]
## Effects that only come with a holiday: the pumpkin with Halloween, the snowman and the big
## white Toon with the Winter Holiday, and the green one with Toons go GREEN!
const _HOLIDAY_EFFECTS: Dictionary = {26: [12], 4: [13, 14], 105: [15]}
## One boost in this many is a rare one, for every gag track or every suit.
const _RARE := 8


## A different sort of extra for each task on offer, as far as there are enough.
func _roll_extras(many: int, now: int, kart: bool) -> Array[Dictionary]:
	var kinds: Array[String] = ["clothing", "effect"]
	if kart:
		kinds.append("racing")
	var boosts: Array[Dictionary] = []
	if _BOOSTS.room() > 0:
		boosts = _BOOSTS.choices(randi() % _RARE == 0)
		if boosts.is_empty():
			boosts = _BOOSTS.choices(false)
	if not boosts.is_empty():
		kinds.append("boost")
	kinds.shuffle()
	var ids: Array = (_EFFECTS[now][0] as Array).duplicate()
	for holiday: int in _HOLIDAY_EFFECTS:
		if _HOLIDAYS.running(holiday):
			ids.append_array(_HOLIDAY_EFFECTS[holiday])
	ids.shuffle()
	var found: Array[Dictionary] = []
	for index: int in many:
		match kinds[index] if index < kinds.size() else "effect":
			"clothing":
				found.append({"kind": "clothing"})
			"racing":
				found.append({"kind": "racing", "amount": _TICKETS[now]})
			"boost":
				found.append({"kind": "boost", "boost": boosts.pick_random()})
			_:
				found.append({"kind": "effect", "id": int(ids.pop_back()), "minutes": int(_EFFECTS[now][1])})
	return found


## The row number of the Just for Fun task that was turned in last. It isn't offered again
## right away.
var _fun_last := -1


func _offers() -> Dictionary:
	if not _specials.has("offers"):
		_specials["offers"] = {}
	return _specials["offers"]


func _offer_of(slot: String) -> Dictionary:
	return (_specials.get("offers", {}) as Dictionary).get(slot, {})


## A new task in one of the special slots. The arrow stays with the slot.
func _put_in(slot: String, entry: Dictionary) -> void:
	var old := int((_specials.get(slot, {}) as Dictionary).get("id", 0))
	var followed := tracked_id == 0 or (old != 0 and tracked_id == old)
	_forget(old)
	_specials[slot] = entry
	if followed:
		tracked_id = int(entry["id"])


## Nothing of a special task stays behind when it goes.
func _forget(quest_id: int) -> void:
	_credit_left.erase("%d:%d" % [_slot, quest_id])
	if tracked_id == quest_id:
		tracked_id = 0


## ~quest and ~special. Puts one of the special tasks in its own slot.
func put_special(quest_id: int) -> String:
	var slot := _SPECIAL.slot_of(quest_id)
	var info := _info(quest_id)
	if slot == "" or info.is_empty():
		return ""
	var entry := {"id": quest_id, "progress": 0, "stamp": 0 if slot == _SPECIAL.FUN else _SPECIAL.stamp(slot), "done": false}
	if slot == _SPECIAL.FUN:
		entry["extra"] = _roll_extras(1, step(), KartGarage.has_kart())[0]
	_put_in(slot, entry)
	save()
	return String(info["caption"])


## ~resets. How many there are now.
func give_resets(slot: String, many: int) -> int:
	var have := resets_left(slot)
	if (_specials.get("resets", {}) as Dictionary).has(slot):
		have = clampi(have + many, 0, _SPECIAL.MOST_RESETS)
		_specials["resets"][slot]["have"] = have
		save()
	return have


## ~newday. Everything that goes by the day thinks it is from yesterday, and tomorrow's task
## comes early.
func new_day() -> void:
	_turn_page(_SPECIAL.DAILY, [_BOUNTIES.DAY])


## ~newweek. A new week also starts a new day.
func new_week() -> void:
	_turn_page(_SPECIAL.WEEKLY, [_BOUNTIES.WEEK, _BOUNTIES.MEGA])
	new_day()


func _turn_page(slot: String, bounties: Array) -> void:
	_freshen()
	var found: Array = [_specials.get(slot), (_specials.get("resets", {}) as Dictionary).get(slot), _offer_of(slot)]
	for one: String in bounties:
		found.append_array([_bounty_row(one), _offer_of(one)])
	for row: Variant in found:
		if row is Dictionary and (row as Dictionary).has("stamp"):
			row["stamp"] = int(row["stamp"]) - 1
	if not _specials.has("ahead"):
		_specials["ahead"] = {}
	_specials["ahead"][slot] = int((_specials["ahead"] as Dictionary).get(slot, 0)) + 1
	_abilities(true)
	_open_bosses.clear()
	_freshen()
	save()


# The Bounties. bounties.gd has the bosses, the pay and the challenges.

## The bosses this Toon could pick for each slot. Emptied when that may have changed.
var _open_bosses: Dictionary = {}


## Looks at the Toon's bosses, suits and Laff again, after something else changed them.
func look_again() -> void:
	_can = {}
	_open_bosses.clear()


func _bounty_row(slot: String) -> Dictionary:
	return (_specials.get("bounty", {}) as Dictionary).get(slot, {})


## Whether a Bounty was picked and winning it now would still pay something.
static func _bounty_open(row: Dictionary) -> bool:
	return String(row.get("boss", "")) != "" and int(row["paid"]) < 100 and not (bool(row["won"]) and bool(row["met"]))


## Whether a Bounty was won and still has to be paid.
static func _bounty_owes(row: Dictionary) -> bool:
	return String(row.get("boss", "")) != "" and bool(row["won"]) and (int(row["paid"]) == 0 or (int(row["paid"]) < 100 and bool(row["met"])))


## The bosses for a slot. The files behind it are only read when something may have changed,
## since a card asks several times a second.
func _bosses_for(slot: String, again := false) -> Array[String]:
	if again or _open_bosses.is_empty():
		var laff := int(_abilities(again)["boss_laff"])
		for one: String in _BOUNTIES.SLOTS:
			_open_bosses[one] = _BOUNTIES.open_to(one, self, laff)
	return _open_bosses[slot]


## The Bounties to pick from, each as {"boss", "step", "rule", "track"}. They stay the same
## until one is picked or the day or week is over. Empty while the slot has one, also one
## that was beaten and paid today or this week.
func bounty_choices(slot: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	_freshen()
	if not in_playground or not _BOUNTIES.SLOTS.has(slot) or String(_bounty_row(slot).get("boss", "")) != "":
		return found
	var now := _BOUNTIES.stamp(slot)
	var offer := _offer_of(slot)
	if int(offer.get("stamp", 0)) != now:
		# Whoever has nothing to pick may ask again and again, so that reads no file.
		var bosses := _bosses_for(slot)
		if not bosses.is_empty():
			bosses = _bosses_for(slot, true)
		var rows := _BOUNTIES.roll(slot, bosses, String(_bounty_row(slot).get("last", "")), step(), _abilities()["tracks"])
		if rows.is_empty():
			return found
		offer = {"stamp": now, "rows": rows}
		_offers()[slot] = offer
		save()
	for row: Dictionary in offer["rows"]:
		# Each Toon is paid by how far they are when they pick it.
		found.append(row.merged({"step": step()}, true))
	return found


func take_bounty(slot: String, index: int) -> bool:
	var rows := bounty_choices(slot)
	if index < 0 or index >= rows.size():
		return false
	_start_bounty(slot, rows[index])
	return true


func _start_bounty(slot: String, row: Dictionary) -> void:
	if not _specials.has("bounty"):
		_specials["bounty"] = {}
	var boss := String(row["boss"])
	var old := _bounty_row(slot)
	_specials["bounty"][slot] = {
		"boss": boss, "step": int(row["step"]), "stamp": _BOUNTIES.stamp(slot), "rule": String(row["rule"]), "track": int(row["track"]),
		"limit": _BOUNTIES.limit(boss, 1) if String(row["rule"]) == _BOUNTIES.ROUNDS else 0,
		"won": false, "met": false, "paid": 0, "last": String(old.get("boss", "")) if String(old.get("boss", "")) != "" else String(old.get("last", "")),
	}
	_offers().erase(slot)
	if tracked_id == 0:
		tracked_id = _BOUNTIES.id_of(slot)
	save()


## Whether a fight against this boss would still help one of this Toon's Bounties.
func has_bounty(boss: String) -> bool:
	_freshen()
	for slot: String in _BOUNTIES.SLOTS:
		var row := _bounty_row(slot)
		if String(row.get("boss", "")) == boss and _bounty_open(row):
			return true
	return false


## A boss was beaten. facts is what the server saw of the fight, for the weekly challenge.
## See Bounties.rule_met.
func note_bounty(boss: String, facts: Dictionary) -> void:
	# The same reason as in note_cog_defeat: the book reads the playground's copy.
	if is_instance_valid(_live) and _live != self:
		_live.note_bounty(boss, facts)
		return
	_freshen()
	var changed := false
	for slot: String in _BOUNTIES.SLOTS:
		var row := _bounty_row(slot)
		if String(row.get("boss", "")) != boss or not _bounty_open(row):
			continue
		var met := _BOUNTIES.rule_met(String(row["rule"]), int(row["track"]), boss, facts)
		if bool(row["won"]) and not met:
			continue
		row["won"] = true
		row["met"] = met
		changed = true
	# A first win can also open new Bounties.
	_open_bosses.clear()
	if changed:
		save()


## The cards of the Bounties that were won and not paid yet.
func ready_bounties() -> Array:
	_freshen()
	var cards: Array = []
	for slot: String in _BOUNTIES.SLOTS:
		if _bounty_owes(_bounty_row(slot)):
			cards.append(bounty_card(slot))
	return cards


## Pays for a Bounty that was won. A Weekly Bounty without its challenge pays a part, and
## "rest" says that the rest can still be won this week. "beans" is 0 when there was nothing
## to pay.
func turn_in_bounty(slot: String) -> Dictionary:
	_freshen()
	var row := _bounty_row(slot)
	if not _bounty_owes(row):
		return {"beans": 0, "badges": 0, "rest": false}
	var met := bool(row["met"])
	var owed := _BOUNTIES.owed(slot, int(row["step"]), int(row["paid"]), met)
	# It is closed before anything is paid, so nothing can pay twice.
	row["paid"] = 100 if met else _BOUNTIES.PART
	row["won"] = met
	if met and tracked_id == _BOUNTIES.id_of(slot):
		tracked_id = 0
	_freshen()
	var rest := not met and String(_bounty_row(slot).get("boss", "")) != ""
	badges += int(owed["badges"])
	var paid := _BEANS.earn(int(owed["beans"]))
	save()
	return {"beans": paid, "badges": int(owed["badges"]), "rest": rest}


## Everything the page, the tracker and the board show about a Bounty. "state" is one of
##   locked  nothing to pick yet, and "words" says why
##   empty   one can be picked at a Bounty Board
##   going   picked, and the boss still has to be beaten
##   ready   beaten, and it can be turned in
##   rest    a Weekly Bounty that paid a part. The challenge still pays "prize" and "badges"
##   done    paid. "wait" is the seconds until the next one
## "prize" and "badges" are what it pays next. The rest of the keys are the ones a ToonTask's
## card has, so the arrow and the pages can show it the same way.
func bounty_card(slot: String) -> Dictionary:
	if not _BOUNTIES.SLOTS.has(slot):
		return {}
	_freshen()
	var row := _bounty_row(slot)
	var boss := String(row.get("boss", ""))
	var card := {
		"slot": slot, "boss": boss, "name": "", "picture": "", "state": "empty", "words": "", "rule": "", "rule_words": "", "rule_sentence": "", "prize": 0, "badges": 0,
		"wait": _BOUNTIES.time_left(slot), "id": _BOUNTIES.id_of(slot), "special": slot, "kind": "bounty", "headline": String(_BOUNTIES.NAMES[slot]),
		"caption": "", "where": "", "goal": 1, "progress": 0, "show_count": false, "ready": false, "step": int(row.get("step", 0)),
		"late": false,
	}
	if boss == "":
		if not in_playground or (_offer_of(slot).is_empty() and _bosses_for(slot).is_empty()):
			card["state"] = "locked"
			card["words"] = _BOUNTIES.locked_words(slot, step()) if in_playground else "Finish the Toontorial first!"
		else:
			card["words"] = "Pick a Bounty!"
		card["caption"] = card["words"]
		return card
	var paid := int(row["paid"])
	var met := bool(row["met"])
	if _bounty_owes(row):
		card["state"] = "ready"
	elif paid >= 100:
		card["state"] = "done"
	else:
		card["state"] = "rest" if paid > 0 else "going"
	# One that is still going shows what it can pay.
	var owed := _BOUNTIES.owed(slot, int(row["step"]), 0 if paid >= 100 else paid, met or card["state"] != "ready")
	card["name"] = _BOUNTIES.name_of(boss)
	card["picture"] = _BOUNTIES.picture_of(boss)
	card["words"] = _BOUNTIES.words(boss)
	card["caption"] = card["words"]
	card["where"] = _BOUNTIES.place_of(boss)
	card["rule"] = String(row["rule"])
	card["track"] = int(row["track"])
	card["rule_words"] = _BOUNTIES.rule_words(String(row["rule"]), int(row["track"]), boss)
	card["rule_sentence"] = _BOUNTIES.rule_sentence(String(row["rule"]), int(row["track"]), boss)
	card["met"] = met
	# Its week is over, so turning it in without the challenge is the end of it.
	card["late"] = int(row["stamp"]) < _BOUNTIES.stamp(slot)
	card["prize"] = int(owed["beans"])
	card["badges"] = int(owed["badges"])
	card["ready"] = card["state"] == "ready"
	if bool(card["ready"]):
		card["progress"] = 1
		card["turn_in"] = "hq"
		card["bonus_beans"] = card["prize"]
		var home := _poster_place(0, {})
		card["building"] = String(home["building"])
		card["location"] = String(home["location"])
	return card


## ~bounty. Picks this boss without asking whether the Toon may.
func pick_bounty(slot: String, boss: String, rule := "", track := -1) -> bool:
	if not _BOUNTIES.is_boss(slot, boss):
		return false
	_start_bounty(slot, {"boss": boss, "step": step(), "rule": rule, "track": track})
	return true


## ~bounty. Beats it, with its challenge or without.
func win_bounty(slot: String, met := true) -> bool:
	var row := _bounty_row(slot)
	if not _bounty_open(row):
		return false
	row["won"] = true
	row["met"] = met or String(row["rule"]) == ""
	save()
	return true


## ~bounty. Empties the slot, so another one can be picked.
func clear_bounty(slot: String) -> void:
	if _bounty_row(slot).is_empty():
		return
	_forget(_BOUNTIES.id_of(slot))
	_specials["bounty"][slot] = {"boss": "", "last": String(_bounty_row(slot).get("boss", ""))}
	_offers().erase(slot)
	save()


func add_badges(many: int) -> void:
	if is_instance_valid(_live) and _live != self:
		_live.add_badges(many)
		return
	badges = maxi(badges + many, 0)
	save()


func take_badges(many: int) -> bool:
	if is_instance_valid(_live) and _live != self:
		return _live.take_badges(many)
	if many < 0 or badges < many:
		return false
	badges -= many
	save()
	return true


func specials_saved() -> Dictionary:
	return _specials.duplicate(true)


## A whole number from a save. Anything that isn't one counts as other.
static func _number(raw: Variant, other := 0) -> int:
	if raw is int or raw is bool:
		return int(raw)
	return int(raw) if raw is float and absf(raw) < 1e15 else other


static func _text(raw: Variant, other := "") -> String:
	return raw if raw is String else other


## Whether a saved challenge is one a Toon can do. One that isn't would never pay in full.
static func _fits_rule(rule: String, track: int) -> bool:
	if rule == _BOUNTIES.FINISH:
		return _BOUNTIES._FINISHERS.has(track)
	return rule in ["", _BOUNTIES.NOSAD, _BOUNTIES.ROUNDS, _BOUNTIES.TRACKS, _BOUNTIES.NOHELP]


## Puts back what a save or the district had. Anything that makes no sense is left out, and
## so are keys nobody knows. JSON has turned every number into a float.
func _keep_specials(raw: Variant) -> void:
	_specials.clear()
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var root: Dictionary = raw
	for slot: String in _SPECIAL.SLOTS:
		if not root.get(slot) is Dictionary:
			continue
		var row: Dictionary = root[slot]
		var quest_id := _number(row.get("id"))
		if _SPECIAL.slot_of(quest_id) != slot or _SPECIAL.info(quest_id).is_empty():
			continue
		_specials[slot] = {
			"id": quest_id,
			"progress": maxi(_number(row.get("progress")), 0),
			"stamp": _number(row.get("stamp")),
			"done": _number(row.get("done")) != 0,
		}
		var extra := _kept_extra(row.get("extra"))
		if slot == _SPECIAL.FUN and not extra.is_empty():
			_specials[slot]["extra"] = extra
	if root.get("resets") is Dictionary:
		_specials["resets"] = {}
		for slot: String in [_SPECIAL.DAILY, _SPECIAL.WEEKLY]:
			var row: Variant = (root["resets"] as Dictionary).get(slot)
			if row is Dictionary:
				_specials["resets"][slot] = {"have": clampi(_number((row as Dictionary).get("have")), 0, _SPECIAL.MOST_RESETS), "stamp": _number((row as Dictionary).get("stamp"))}
	if root.get("ahead") is Dictionary:
		_specials["ahead"] = {}
		for slot: String in [_SPECIAL.DAILY, _SPECIAL.WEEKLY]:
			if (root["ahead"] as Dictionary).has(slot):
				_specials["ahead"][slot] = _number((root["ahead"] as Dictionary)[slot])
	if root.get("offers") is Dictionary:
		_specials["offers"] = {}
		for slot: String in (_SPECIAL.SLOTS as Array) + (_BOUNTIES.SLOTS as Array):
			var kept := _kept_offer(slot, (root["offers"] as Dictionary).get(slot))
			if not kept.is_empty():
				_specials["offers"][slot] = kept
	if root.get("bounty") is Dictionary:
		_specials["bounty"] = {}
		for slot: String in _BOUNTIES.SLOTS:
			var kept := _kept_bounty(slot, (root["bounty"] as Dictionary).get(slot))
			if not kept.is_empty():
				_specials["bounty"][slot] = kept


static func _kept_offer(slot: String, raw: Variant) -> Dictionary:
	if not raw is Dictionary or not (raw as Dictionary).get("rows") is Array:
		return {}
	var rows: Array = []
	for item: Variant in (raw as Dictionary)["rows"]:
		if _BOUNTIES.SLOTS.has(slot):
			var row: Dictionary = item if item is Dictionary else {}
			var rule := _text(row.get("rule"), "?")
			var the_track := _number(row.get("track"), -1)
			if _BOUNTIES.is_boss(slot, _text(row.get("boss"))) and _fits_rule(rule, the_track):
				rows.append({"boss": _text(row["boss"]), "step": _number(row.get("step")), "rule": rule, "track": the_track})
			continue
		var quest_id := _number((item as Dictionary).get("id")) if item is Dictionary else 0
		if _SPECIAL.slot_of(quest_id) == slot and not _SPECIAL.info(quest_id).is_empty():
			rows.append({"id": quest_id, "extra": _kept_extra((item as Dictionary).get("extra"))})
	return {"stamp": _number((raw as Dictionary).get("stamp")), "rows": rows} if not rows.is_empty() else {}


static func _kept_bounty(slot: String, raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var row: Dictionary = raw
	var boss := _text(row.get("boss"))
	# No challenge pays in full, so a damaged one is not read as none.
	var rule := _text(row.get("rule"), "?")
	var the_track := _number(row.get("track"), -1)
	if not _BOUNTIES.is_boss(slot, boss) or not _fits_rule(rule, the_track):
		return {"boss": "", "last": _text(row.get("last"))}
	var paid := _number(row.get("paid"))
	return {
		"boss": boss,
		"step": clampi(_number(row.get("step")), 0, _SPECIAL.BANDS - 1),
		"stamp": _number(row.get("stamp")),
		"rule": rule,
		"track": the_track,
		"limit": _number(row.get("limit")),
		"won": _number(row.get("won")) != 0,
		"met": _number(row.get("met")) != 0,
		"paid": paid if paid in [0, _BOUNTIES.PART, 100] else 100,
		"last": _text(row.get("last")),
	}


## What a Just for Fun task pays on top, or empty for anything it can't be.
static func _kept_extra(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var extra: Dictionary = raw
	match _text(extra.get("kind")):
		"clothing":
			return {"kind": "clothing"}
		"racing":
			return {"kind": "racing", "amount": clampi(_number(extra.get("amount")), 1, _TICKETS[-1])}
		"effect":
			var id := _number(extra.get("id"))
			return {"kind": "effect", "id": id, "minutes": clampi(_number(extra.get("minutes")), 1, 2880)} if id > 0 and id <= 16 else {}
		"boost":
			var row := _BOOSTS.tidy(extra["boost"]) if extra.get("boost") is Dictionary else {}
			return {"kind": "boost", "boost": row} if not row.is_empty() else {}
	return {}


## JSON turns whole numbers into floats, and an old save has no effect at all.
static func _kept_effect(raw: Variant) -> Dictionary:
	if not raw is Dictionary or _number((raw as Dictionary).get("id")) <= 0:
		return {}
	var row: Dictionary = raw
	return {"id": _number(row["id"]), "hood": _number(row.get("hood")), "until": _number(row.get("until"))}


## The slots this Toon's rewards have opened. Older saves were counted 1 to 4.
func _slots_earned() -> int:
	var slots := SLOT_START
	for reward_id: int in _SLOT_REWARD:
		var tier := int(_SLOT_TIER[reward_id])
		# The new taskline opens them one at a time, so passing that tier says nothing here.
		if reward_tier > tier and _line_walked(tier):
			continue
		if reward_tier > tier or (reward_tier == tier and reward_history.has(reward_id)):
			slots = int(_SLOT_REWARD[reward_id])
	return slots


## Whether this Toon went through this part of the old rewards on the new taskline.
func _line_walked(tier: int) -> bool:
	var file := _LINE.file_for(tier, true)
	if file.is_empty() or int(file["hood"]) == 2000:
		return false
	return (line.get("joined", []) as Array).any(func(hood: Variant) -> bool: return int(hood) == int(file["hood"]))


func _settle_slots(stored: int) -> void:
	quest_carry = clampi(maxi(stored, _slots_earned()), SLOT_START, SLOT_MAX)


## QuestManagerAI.completeQuest. The laff meter fills whether this was the
## last step or one part of a longer task.
func _full_heal() -> void:
	var loadout := ToonLoadout.for_selected()
	if loadout == null:
		return
	loadout.set_hp(loadout.max_hp, loadout.max_hp)
	loadout.save()
	ToonNet.set_battle_laff(loadout.hp, loadout.max_hp)


## npc_id is who is standing in front of the toon. HQ passes 0.
## A visit is finished by arriving. A track choice is finished by choose_track.
## The returned id is the task this NPC just handed out.
func turn_in(quest_id: int, npc_id: int = 0) -> int:
	var entry := _entry(quest_id)
	# turn_in_special pays those, and only once.
	if _SPECIAL.is_special(quest_id) or entry.is_empty() or not _known(quest_id):
		return 0
	var info: Dictionary = _info(quest_id)
	if String(info["kind"]) == TRACK:
		return 0
	var dest := _dest(entry)
	# HQ calls with npc 0. QuestDict stores that destination as ToonHQ, 1000.
	var hq_turn_in := npc_id == 0 and (dest == 0 or dest == 1000 or info.has("also_hq"))
	if not hq_turn_in and dest != 0 and npc_id != dest:
		return 0
	var finished := _by_talking(info) or _kind_done(entry, info)
	if not finished:
		return 0
	var pay := int(entry.get("pay", 0))
	if pay == 0:
		pay = int(info.get("reward", 0))
	var next_id := _follow(info)
	# A list pick, or a task already turned in at HQ, is skipped so the chain
	# still reaches the toon who gives the next part.
	var guard := 0
	while next_id != 0 and _done.has(next_id) and guard < 8:
		guard += 1
		if not _known(next_id):
			next_id = 0
			break
		next_id = _follow(_info(next_id))
	# The taskline has its own way to start a new Toon off.
	if next_id != 110 and _SCRIPTED.has(next_id) and _line_covers():
		next_id = 0
	_remove(quest_id)
	# A side task can come back, so nothing has to remember it.
	if not _done.has(quest_id) and not _SIDE.is_side(quest_id):
		_done.append(quest_id)
	# The end of a storyline can open another Bounty.
	_open_bosses.clear()
	preload("res://scenes/achievements/achievements.gd").note("tasks")
	# Every step pays its own jellybeans, by how hard that step was.
	preload("res://scenes/toons/jellybeans.gd").earn(doubled(_BONUS.beans(info)))
	# A reward is paid when the task does not point at another one.
	# The id chosen at HQ is what a generic Central quest pays.
	if next_id == 0 and pay > 0:
		_collect({"reward": pay, "line": info.has("lane")})
	# First on the list, so it does not become the last place this Toon has been.
	var ride := int(info.get("ride", 0))
	if ride != 0:
		if not visited.has(ride):
			visited.push_front(ride)
		# One free trip, for a place that a later task pays for.
		if _TASK_ACCESS.has(ride) and not teleport.has(ride):
			line["ride"] = ride
	if _SIDE.is_side(quest_id):
		_give_extra(_side_extra(info))
	elif next_id == 0 and info.has("lane"):
		_line_finish(info)
	elif next_id == 0:
		_line_settle(pay)
	# QuestManagerAI.completeQuest calls toonUp(maxHp) for a finished task
	# and for each step of a chain.
	_full_heal()
	save()
	if next_id != 0:
		assign(next_id, npc_id, pay)
	return next_id


## Quest 400. The NPC presents Sound and Toon-up, then the training film starts.
func choose_track(quest_id: int, the_track: int) -> void:
	var entry := _entry(quest_id)
	var makeup := entry.is_empty() and quest_id != 0 and quest_id == makeup_choice()
	if (entry.is_empty() and not makeup) or not _known(quest_id):
		return
	var info: Dictionary = _info(quest_id)
	if String(info["kind"]) != TRACK:
		return
	var allowed: Array = choice_tracks(quest_id)
	if not allowed.has(the_track):
		return
	if the_track < 0 or the_track >= ToonLoadout.TRACK_COUNT:
		return
	if _owned_tracks().has(track_id):
		line["trained"] = track_id
	track_id = the_track
	if makeup:
		# The training was already done once, so none of it is asked for again.
		if reward_tier >= 14:
			_makeup_track = the_track
		save()
		return
	track_progress = 0
	_remove(quest_id)
	if not _done.has(quest_id):
		_done.append(quest_id)
	_collect({"reward": 400, "line": info.has("lane")})
	if info.has("lane"):
		_line_finish(info)
	_full_heal()
	save()


## The task aimed at this NPC, finished or not. Empty when they have nothing.
func for_npc(npc_id: int) -> Dictionary:
	if npc_id == 0:
		return {}
	if _fix_choice():
		save()
	var waiting: Dictionary = {}
	for entry in _active:
		var stop := _stop_here(entry, npc_id)
		if not stop.is_empty():
			var stop_card := _card(entry)
			stop_card["ready"] = false
			stop_card["stop"] = stop.get("say", ["Thanks for stopping by!"])
			if String(stop["kind"]) == "quiz":
				stop_card["quiz"] = true
			elif String(stop["kind"]) == "gags":
				stop_card["bring"] = {"track": int(stop["tracks"][0]), "many": int(stop.get("bring", 1))}
			return stop_card
	for entry in _active:
		if _dest(entry) != npc_id:
			continue
		var quest_id := int(entry["id"])
		var info: Dictionary = _info(quest_id)
		if info.is_empty():
			continue
		var kind := String(info["kind"])
		var card := _card(entry)
		card["ready"] = _by_talking(info) or kind == TRACK or _kind_done(entry, info)
		if bool(card["ready"]):
			return card
		waiting = card
	return waiting


## A visit is done by arriving. A task that sends you to somebody along the way is not.
func _by_talking(info: Dictionary) -> bool:
	return String(info.get("kind", "")) == VISIT and not info.has("parts")


## The part of a task that this Toon came to see somebody for, if there is one.
func _stop_here(entry: Dictionary, npc_id: int) -> Dictionary:
	var info := _info(int(entry["id"]))
	if not info.has("parts"):
		return {}
	for index: int in (info["parts"] as Array).size():
		var part: Dictionary = info["parts"][index]
		if String(part["kind"]) in _PARTS.TALKS and int(part.get("npc", 0)) == npc_id and _PARTS.is_open(info, entry["more"], index) and _PARTS.lost(entry["more"], index) == "":
			return part
	return {}


func quest_pages(quest_id: int) -> PackedStringArray:
	if _SIDE.is_side(quest_id):
		return _pages(quest_id, "lines")
	if _LINE.is_line(quest_id):
		var said := _pages(quest_id, "lines")
		if said.is_empty() and _known(quest_id):
			said.append("I have a ToonTask for you.")
			var info := _info(quest_id)
			said.append("Could you %s?" % (_WORDS.spoken(info) if info.has("title") else "go and see %s" % info["caption"]))
		return said
	var place := _place_fill(quest_id)
	var spoken := _DIALOG.assign_pages(quest_id, _av_name(), String(place["name"]), String(place["building"]), String(place["street"]), String(place["where"]), _objective(quest_id))
	if not spoken.is_empty():
		return spoken
	return _pages(quest_id, "lines")


func busy_pages(quest_id: int) -> PackedStringArray:
	if _LINE.is_line(quest_id):
		var said := _pages(quest_id, "busy")
		if said.is_empty() and _info(quest_id).has("title"):
			said.append("Come back when you are done. You still need to %s." % _WORDS.spoken(_info(quest_id)))
		return said
	var place := _place_fill(quest_id)
	var spoken := _DIALOG.busy_pages(quest_id, _av_name(), String(place["name"]), String(place["building"]), String(place["street"]), String(place["where"]))
	if not spoken.is_empty():
		return spoken
	return _pages(quest_id, "busy")


func choice_pages(quest_id: int) -> PackedStringArray:
	var pages := PackedStringArray()
	if _entry(quest_id).is_empty() and quest_id == makeup_choice():
		pages.append("Hold on. The last gag track you trained was one you already had!")
		pages.append("That was our mix-up, so you get to choose again.")
	pages.append_array(_pages(quest_id, "choice"))
	return pages


func after_pages(quest_id: int) -> PackedStringArray:
	if _LINE.is_line(quest_id):
		var said := _pages(quest_id, "after")
		if said.is_empty():
			said.append("Great work, %s!" % _av_name())
		var prize := _with_bonus(quest_id, _reward_line(quest_id))
		if _KNOW.pays(_info(quest_id), self):
			prize = (prize + "\nYou also get a Know-How point!").strip_edges()
		if prize != "":
			said.append(prize)
		return said
	var place := _place_fill(quest_id)
	var spoken := _DIALOG.complete_pages(quest_id, _av_name(), String(place["name"]), String(place["building"]), String(place["street"]), String(place["where"]), _with_bonus(quest_id, _reward_line(quest_id)))
	if not spoken.is_empty():
		return spoken
	var pages := _pages(quest_id, "after")
	var bonus := _with_bonus(quest_id, "")
	if not pages.is_empty() and bonus != "":
		pages.append(bonus)
	return pages


## Titles this Toon has earned, in the order the HQs come in.
func titles() -> Array[int]:
	var had: Array[int] = []
	for reward_id: int in TITLES:
		if (line.get("titles", []) as Array).any(func(item: Variant) -> bool: return int(item) == reward_id):
			had.append(reward_id)
	return had


## A title from a code. It goes on right away.
func give_title(number: int) -> void:
	if not CODE_TITLES.has(number):
		return
	if not titles().has(number):
		var had: Array = line.get("titles", [])
		had.append(number)
		line["titles"] = had
	line["title"] = number
	save()


## The words under this Toon's name, or nothing.
func title_text() -> String:
	return String(TITLES.get(int(line.get("title", 0)), ""))


## Puts on the title before or after this one. Nothing at all is one of the choices.
func turn_title(by: int) -> void:
	var choices: Array[int] = [0]
	choices.append_array(titles())
	line["title"] = choices[posmod(choices.find(int(line.get("title", 0))) + by, choices.size())]
	save()


## The toon who takes the task back says how many jellybeans came with it.
func _with_bonus(quest_id: int, the_line: String) -> String:
	if not _known(quest_id):
		return the_line
	var beans := preload("res://scenes/toons/jellybeans.gd").boosted(doubled(_BONUS.beans(_info(quest_id))))
	# One number for all of them, like on the poster.
	var more := _bean_reward(quest_id, _spoken_reward(quest_id)) if the_line != "" else 0
	if more > 0:
		return "You get %d jellybeans!" % (_BEANS.boosted(more) + beans)
	if beans <= 0:
		return the_line
	if the_line == "":
		return "You get %d jellybeans!" % beans
	return "%s\nYou also get %d jellybeans!" % [the_line, beans]


func is_complete(quest_id: int) -> bool:
	if not _known(quest_id):
		return false
	for entry in _every():
		if int(entry["id"]) != quest_id:
			continue
		return _kind_done(entry, _info(quest_id))
	return false


func entries() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for entry in _active:
		if not _known(int(entry["id"])):
			continue
		shown.append(_card(entry))
	return shown


func tracked() -> int:
	return tracked_id


## The poster the toon clicked in the book. The tracker follows this task.
func track(quest_id: int) -> void:
	if quest_id == tracked_id or (_entry(quest_id).is_empty() and String(bounty_card(_BOUNTIES.slot_of(quest_id)).get("boss", "")) == ""):
		return
	tracked_id = quest_id
	save()


## The chosen task, or the first one when nothing has been picked yet.
func tracked_card() -> Dictionary:
	var bounty := bounty_card(_BOUNTIES.slot_of(tracked_id))
	if String(bounty.get("state", "")) in ["going", "ready", "rest"]:
		return bounty
	var cards := entries()
	for entry in _specials_open():
		cards.append(_card(entry))
	if cards.is_empty():
		return {}
	for card in cards:
		if int(card.get("id", 0)) == tracked_id:
			return card
	return cards[0]


## The original tasks, said the same clear way as the rest.
func _plain_words(card: Dictionary) -> void:
	var kind := String(card.get("kind", ""))
	var caption := String(card.get("caption", ""))
	if kind == RECOVER and String(card.get("holder", "")) == "fish":
		card["pond"] = true
		card["headline"] = "FISHING"
		card["caption"] = "Fish Up " + (caption.left(1).to_lower() + caption.substr(1) if caption.begins_with("A ") or caption.begins_with("Some ") else caption)
		card["where"] = "In any pond\n" + String(card.get("where", ""))
	elif String(card.get("headline", "")) == "WANTED" and kind in [COG, SKELE, REVIVE] and not caption.begins_with("Defeat "):
		card["caption"] = "Defeat " + (caption.left(1).to_lower() + caption.substr(1) if caption.begins_with("A ") else caption)
	card["how"] = _WORDS.how(card, [])


static func _clock(seconds: int) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _card(entry: Dictionary) -> Dictionary:
	var quest_id := int(entry["id"])
	var info: Dictionary = _info(quest_id)
	var progress := int(entry["progress"])
	var goal := int(info["goal"])
	if String(info.get("kind", "")) == GAG:
		progress = mini(_gag_held(info), goal)
	var card: Dictionary = info.duplicate()
	_show_choice(card)
	card["id"] = quest_id
	card["progress"] = progress
	card["goal"] = goal
	card["ready"] = _kind_done(entry, info)
	if String(info.get("kind", "")) == GAG and goal > 1:
		card["show_count"] = true
	if info.has("parts"):
		var more := _PARTS.kept(info, entry.get("more"))
		_PARTS.expire(info, more, int(Time.get_unix_time_from_system()))
		card["more"] = more
		card["progress"] = _PARTS.progress(info, more)
		if not bool(card["ready"]):
			var left := _WORDS.checklist(info, more["counts"], true)
			if left != "" and not (info["parts"][0] as Dictionary).has("zones"):
				# The list can already name all that the place line does.
				var place_words := String(info["where"])
				var said := true
				for word: String in place_words.replace("\n", " ").trim_prefix("From ").replace("then ", "").replace(" and ", ", ").split(", ", false):
					said = said and left.contains(word.strip_edges().trim_prefix("and ").trim_prefix("a "))
				said = said or (place_words.replace("\n", " ") == "From each of the five departments" and left.contains("Sellbot"))
				card["where"] = left if said else (left + "\n" + place_words).strip_edges()
			card["brief"] = _WORDS.brief(info, more["counts"])
			card["how"] = _WORDS.how(info, more["counts"])
			var spare := _PARTS.time_left(info, more, int(Time.get_unix_time_from_system()))
			if spare >= 0:
				card["clock"] = _clock(spare)
				var rest := String(card["brief"])
				if rest.get_slice(" ", 0) in ["In", "At", "On", "From", "With"]:
					rest = rest.left(1).to_lower() + rest.substr(1)
				card["brief"] = ("%s left %s" if rest.left(1) == rest.left(1).to_lower() else "%s left, %s") % [card["clock"], rest]
	elif not bool(card["ready"]):
		_plain_words(card)
	if bool(card["ready"]):
		card["progress"] = goal
	# Any HQ Officer takes these.
	if info.has("special"):
		card["turn_in"] = "hq"
		card["bonus_beans"] = doubled(int(info["prize"]))
		if entry.has("extra"):
			card["extra"] = entry["extra"]
			card["reward_line"] = extra_words(entry["extra"])
		var home := _poster_place(0, {})
		card["building"] = String(home["building"])
		card["location"] = String(home["location"])
		return card
	var pay := int(entry.get("pay", 0))
	if pay == 0:
		pay = int(info.get("reward", 0))
	# The reward chosen at the start of a chain is paid by its last step.
	if pay > 0 and _pays(info):
		card["pay"] = pay
		_stamp_reward(card, pay)
	card["reward_line"] = _poster_reward(quest_id, pay)
	card["know"] = _KNOW.pays(info, self)
	if _SIDE.is_side(quest_id):
		card["reward_line"] = extra_words(_side_extra(info))
	_count_beans(card, info, pay)
	var dest := _dest(entry)
	if info.has("parts") and not bool(card["ready"]):
		card.erase("also_hq")
		# The arrow and the Teleport button go to whoever is next on the way.
		for index: int in (info["parts"] as Array).size():
			var part: Dictionary = info["parts"][index]
			if not String(part["kind"]) in _PARTS.TALKS or not _PARTS.is_open(info, card["more"], index):
				continue
			dest = int(part["npc"])
			card["on_the_way"] = true
			var wrong := _PARTS.lost(card["more"], index)
			if wrong != "":
				# A new one is waiting with whoever gave it out, and going back is free.
				dest = int(part.get("giver", 0))
				card["free_trip"] = true
				card["brief"] = _WORDS.back_for(part, dest)
				card["urgent"] = true
			elif part.has("hot"):
				var left := _PARTS.hot_left(info, card["more"], index, int(Time.get_unix_time_from_system()))
				card["clock"] = _clock(left)
				card["brief"] = "%s left for %s" % [card["clock"], npc_name(dest)]
				card["urgent"] = true
			break
		for index: int in (info["parts"] as Array).size():
			var zone := int((info["parts"][index] as Dictionary).get("zone", 0))
			if zone == 0 or not _PARTS.is_open(info, card["more"], index):
				continue
			if posmod(zone, 1000) != 0 or (zone >= 10000 and zone != 19000):
				card["zone"] = zone
				if (info["parts"][index] as Dictionary).has("zones"):
					card["zones"] = info["parts"][index]["zones"]
			else:
				# It can be in another playground than the rest of the task.
				card["hood"] = zone
			break
	# dest is the toon you visit or hand the task back to. The template npc
	# stays 0 on a quest you return to whoever gave it.
	if dest > 1000:
		card["npc"] = dest
	var npc := {}
	if dest > 0 and dest != 1000:
		npc = _npc_row(dest)
	if dest == 0 or dest == 1000:
		if card.has("free_trip") or String(info.get("kind", "")) != VISIT or int(info.get("npc", 0)) in [0, 1000]:
			card["turn_in"] = "hq"
	elif not npc.is_empty():
		card["turn_in"] = str(int(npc.get("zone", dest)))
		card["return_name"] = String(npc.get("name", ""))
		card["return_npc"] = dest
		card["return_where"] = String(npc.get("where", ""))
		if String(info["kind"]) == VISIT or String(info["kind"]) == TRACK or String(info["kind"]) == GAG:
			card["where"] = String(npc.get("where", card.get("where", "")))
	var place := _poster_place(dest, npc)
	card["building"] = String(place["building"])
	card["location"] = String(place["location"])
	return card


func _entry(quest_id: int) -> Dictionary:
	for entry in _every():
		if int(entry["id"]) == quest_id:
			return entry
	return {}


func _dest(entry: Dictionary) -> int:
	var stored := int(entry.get("to_npc", 0))
	if stored != 0:
		return stored
	if not _known(int(entry.get("id", 0))):
		return 0
	return int(_info(int(entry["id"])).get("npc", 0))


func _follow(info: Dictionary) -> int:
	var nxt: Variant = info.get("next", 0)
	if typeof(nxt) == TYPE_ARRAY:
		var options: Array = nxt
		if options.is_empty():
			return 0
		if _BRRRGH_CHOICES.has(int(options[0])):
			return _brrrgh_choice()
		return int(options[randi() % options.size()])
	return int(nxt)


func _kept(quest_id: int, progress: int, to_npc: int, pay: int = 0, misses: int = 0, more: Variant = null) -> Dictionary:
	# The taskline says who takes each task. One that was split up since may go to somebody else now.
	if _known(quest_id) and (to_npc == 0 or _LINE.is_line(quest_id)):
		to_npc = int(_info(quest_id).get("npc", 0))
	var row := {"id": quest_id, "progress": progress, "to_npc": to_npc}
	if pay > 0:
		row["pay"] = pay
	if misses > 0:
		row["misses"] = misses
	if _info(quest_id).has("parts"):
		row["more"] = _PARTS.kept(_info(quest_id), more)
		row["progress"] = _PARTS.progress(_info(quest_id), row["more"])
	return row


func _av_name() -> String:
	var style := ToonRoster.selected_style()
	if style == null:
		return "Toon"
	var called := style.display_name()
	return called if not called.is_empty() else "Toon"


func _objective(quest_id: int) -> String:
	var lines := _pages(quest_id, "lines")
	var text := ""
	if not lines.is_empty():
		text = lines[0]
	elif _known(quest_id):
		text = String(_info(quest_id).get("speech", ""))
	if text.is_empty():
		return ""
	var last := text.substr(text.length() - 1, 1)
	if last != "." and last != "!" and last != "?":
		text += "."
	return text


## Building, street, and neighborhood, the three lines on a quest poster.
func _poster_place(dest: int, npc: Dictionary) -> Dictionary:
	if dest == 0 or dest == 1000:
		return {"building": "Toon HQ", "location": "Any Street\nAny Neighborhood"}
	var zone := int(npc.get("zone", 0))
	var bits := String(npc.get("where", "")).split("\n", false)
	var building := bits[0] if not bits.is_empty() else ""
	if _BUILDING.has(zone):
		building = String(_BUILDING[zone])
	var branch := _LINKS.branch_of(zone)
	var hood_zone := _LINKS.hood_of(branch)
	var street := String(_TITLES._PLACE.get(branch, ""))
	var hood := String(_TITLES._HOOD.get(hood_zone, ""))
	if bits.size() > 1 and bits[1] != hood and bits[1] != "Playground":
		street = bits[1]
	if street.is_empty() and branch == hood_zone:
		street = "Playground"
	var location := street
	if not hood.is_empty() and hood != street:
		location = street + "\n" + hood if not street.is_empty() else hood
	return {"building": building, "location": location}


func _place_fill(quest_id: int) -> Dictionary:
	var blank := {"name": "", "building": "", "street": "", "where": ""}
	var dest := 0
	var entry := _entry(quest_id)
	if not entry.is_empty():
		dest = _dest(entry)
	elif _known(quest_id):
		dest = int(_info(quest_id).get("npc", 0))
	if dest == 0:
		return blank
	var the_npc_name := "HQ Officer"
	var building := "Toon HQ"
	var street := "in any neighborhood"
	if dest != 1000:
		var row := _npc_row(dest)
		the_npc_name = String(row.get("name", ""))
		if the_npc_name.is_empty():
			return blank
		var zone := int(row.get("zone", 0))
		var bits := String(row.get("where", "")).split("\n", false)
		building = bits[0] if not bits.is_empty() else ""
		var street_name := bits[1] if bits.size() > 1 else ""
		if _BUILDING.has(zone):
			building = String(_BUILDING[zone])
		var playground := zone >= 2500 and zone < 2600
		if playground or street_name == "" or street_name == "Toontown Central" or street_name == "Playground":
			street = "in the Toontown Central playground"
		else:
			street = "on %s in Toontown Central" % street_name
	var phrase := "%s's building is called" % the_npc_name
	var paragraph := "\u0007%s \"%s\"...\u0007...which is %s." % [phrase, building, street]
	return {"name": the_npc_name, "building": building, "street": street, "where": paragraph}


## The reward id a chain pays, taken from the step that actually finishes it.
func _chain_reward(quest_id: int) -> int:
	var seen := {}
	var current := quest_id
	var guard := 0
	while guard < 12:
		guard += 1
		if bool(seen.get(current, false)) or not _known(current):
			return 0
		seen[current] = true
		var info := _info(current)
		if String(info.get("kind", "")) == TRACK:
			return 400
		var pay := int(info.get("reward", 0))
		var nxt: Variant = info.get("next", 0)
		if typeof(nxt) == TYPE_ARRAY:
			var options: Array = nxt
			if options.is_empty():
				return pay
			current = int(options[0])
			continue
		if int(nxt) == 0:
			return pay
		current = int(nxt)
	return 0


func _pays(info: Dictionary) -> bool:
	var nxt: Variant = info.get("next", 0)
	if typeof(nxt) == TYPE_ARRAY:
		return (nxt as Array).is_empty()
	return int(nxt) == 0


## The reward this task pays on turn-in. 0 until the chain's last step.
func reward_due(quest_id: int) -> int:
	return _spoken_reward(quest_id)


func _spoken_reward(quest_id: int) -> int:
	if not _known(quest_id):
		return 0
	var info := _info(quest_id)
	if String(info.get("kind", "")) == TRACK:
		return 400
	if not _pays(info):
		return 0
	var entry := _entry(quest_id)
	var pay := int(entry.get("pay", 0))
	if pay == 0:
		pay = int(info.get("reward", 0))
	return pay


func _track_name() -> String:
	if track_id < 0 or track_id >= _TRACKS.size():
		return _TRACKS[0]
	return _TRACKS[track_id]


## How many ToonTasks a reward lets a Toon have, or 0 for any other reward.
func _slot_count(reward_id: int) -> int:
	if reward_id > _ONE_SLOT + SLOT_START and reward_id <= _ONE_SLOT + SLOT_MAX:
		return reward_id - _ONE_SLOT
	return int(_SLOT_REWARD.get(reward_id, 0))


func _carry_limit(reward_id: int) -> int:
	if reward_id == 200:
		return 25
	if reward_id == 201:
		return 30
	if reward_id == 202:
		return 35
	if reward_id == 203:
		return 45
	if reward_id == 204:
		return 60
	if reward_id == 205:
		return 80
	if reward_id == 206:
		return 100
	if reward_id == 207:
		return 120
	return 0


func _carry_name(limit: int) -> String:
	if limit >= 120:
		return "Large Backpack"
	if limit >= 100:
		return "Medium Backpack"
	if limit >= 80:
		return "Small Backpack"
	if limit >= 60:
		return "Large Bag"
	if limit >= 45:
		return "Medium Bag"
	if limit >= 35:
		return "Small Bag"
	if limit >= 30:
		return "Large Pouch"
	return "Medium Pouch"


func _bean_limit(reward_id: int) -> int:
	if reward_id == 700:
		return 300
	if reward_id == 701:
		return 350
	if reward_id == 702:
		return 400
	if reward_id == 703:
		return 500
	if reward_id == 704:
		return 650
	if reward_id == 705:
		return 800
	if reward_id == 706:
		return 900
	if reward_id == 707:
		return 1000
	return 0


## QuestPoster.rewardText. The journal shows it while the card is pointed at.
func _poster_reward(quest_id: int, reward_id: int) -> String:
	if reward_id <= 0 or _NO_POSTER_REWARD.has(quest_id):
		return ""
	var the_track := _track_name()
	if reward_id >= 100 and reward_id <= 109:
		var left := reward_id - 99
		var loadout := ToonLoadout.in_play() if _slot == ToonRoster.selected_index() else ToonLoadout.for_slot(_slot)
		if loadout.laff_cap > 0:
			left = mini(left, loadout.laff_cap - loadout.max_hp)
		if left <= 0:
			return "Reward: %d jellybeans" % doubled((reward_id - 99) * LAFF_BEANS)
		return "Reward: %d point Laff boost" % left
	var carry := _carry_limit(reward_id)
	if carry > 0:
		return "Reward: %s (%d)" % [_carry_name(carry), carry]
	var teleport_zone := _teleport_zone(reward_id)
	if teleport_zone != 0:
		return "Reward: Teleport access to %s" % _zone_name(teleport_zone)
	if reward_id == 400:
		return "Reward: Gag training"
	if _slot_count(reward_id) > 0:
		return "Reward: Carry %d ToonTasks" % _slot_count(reward_id)
	var suit := _suit_part_name(reward_id)
	if not suit.is_empty():
		return "Reward: %s" % suit
	var payout := _money(reward_id)
	if payout > 0:
		return "Reward: %d jellybeans" % doubled(payout)
	var beans := _bean_limit(reward_id)
	if beans > 0:
		return "Reward: Carry %d jellybeans" % beans
	if reward_id >= 801 and reward_id <= 815:
		return "Reward: \"%s\" track animation frame %d" % [the_track, reward_id - 800]
	if reward_id == 900:
		return "Reward: Final %s track training" % the_track
	if reward_id == 1000:
		return "Reward: Clothing Ticket"
	if TITLES.has(reward_id):
		return "Reward: The title \"%s\"" % TITLES[reward_id]
	if OUTFITS.has(reward_id):
		return "Reward: %s" % OUTFITS[reward_id]
	if BOOSTS.has(reward_id):
		return "Reward: %d EXP for every gag track" % BOOSTS[reward_id]
	if TRICKS.has(reward_id):
		return "Reward: A head start at the %s Doodle trick" % TRICKS[reward_id][1]
	return ""


func _reward_line(quest_id: int) -> String:
	if _SIDE.is_side(quest_id):
		var extra := _side_extra(_info(quest_id))
		match String(extra["kind"]):
			"beans":
				return "You get %d jellybeans!" % _BEANS.boosted(doubled(int(extra["amount"])))
			"clothing":
				return "You get a Clothing Ticket!"
		return _CHEESY.given_words(int(extra["id"]), int(extra["minutes"]))
	var reward_id := _spoken_reward(quest_id)
	var the_track := _track_name()
	if reward_id >= 100 and reward_id <= 109:
		return "Your Laff limit has been increased by %d." % (reward_id - 99)
	var carry := _carry_limit(reward_id)
	if carry > 0:
		return "You get a %s. You can now carry %d gags." % [_carry_name(carry), carry]
	var teleport_zone := _teleport_zone(reward_id)
	if teleport_zone != 0:
		return "You now have teleport access to %s." % _zone_name(teleport_zone)
	if reward_id == 400:
		if reward_tier >= 14 and not _LINE.is_line(quest_id):
			return "You may now carry and use \"%s\" gags." % the_track
		return "You can now train for \"%s\" gags." % the_track
	if _slot_count(reward_id) > 0:
		return "You can now have %d ToonTasks." % _slot_count(reward_id)
	var suit := _suit_part_name(reward_id)
	if not suit.is_empty():
		return "You get a %s for your Cog disguise." % suit
	var payout := _money(reward_id)
	if payout > 0:
		return "You get %d jellybeans!" % preload("res://scenes/toons/jellybeans.gd").boosted(doubled(payout))
	var beans := _bean_limit(reward_id)
	if beans > 0:
		return "You can now carry %d jellybeans." % beans
	if reward_id >= 801 and reward_id <= 815:
		return "You now have frame %d of the %s track animation." % [reward_id - 800, the_track]
	if reward_id == 900:
		return "You may now carry and use \"%s\" gags." % the_track
	if reward_id == 1000:
		return "You can change your clothes"
	if TITLES.has(reward_id):
		return "You are now a \"%s\"! It is under your name for everybody to see." % TITLES[reward_id] if reward_id < 5004 or reward_id == 5006 else "You get the title \"%s\"! It is under your name for everybody to see." % TITLES[reward_id]
	if reward_id == 5106:
		return "You get three lab coats, and the shorts that go with them! Nobody can buy these. They are in the wardrobe at your house."
	if TRICKS.has(reward_id):
		return "Your Doodle gets a big head start at the %s trick!" % TRICKS[reward_id][1]
	if OUTFITS.has(reward_id):
		return "You get the %s! Nobody can buy one. It is in the wardrobe at your house." % OUTFITS[reward_id]
	if BOOSTS.has(reward_id):
		return "Every gag track you have gets %d experience!" % BOOSTS[reward_id]
	return ""


func _pages(quest_id: int, key: String) -> PackedStringArray:
	var lines := PackedStringArray()
	if not _known(quest_id):
		return lines
	var info := _info(quest_id)
	var raw: Variant = info.get(key, [])
	# Some lines are different for a Toon who has seen what they are about.
	for other: Dictionary in info.get("knows", []):
		if other.has(key) and _did_any(other["tasks"]):
			raw = other[key]
			break
	if typeof(raw) != TYPE_ARRAY:
		return lines
	for the_line in raw:
		if String(the_line) == "{tracks}":
			for the_track: Variant in choice_tracks(quest_id):
				lines.append(_WORDS.TRACK_TALK[int(the_track)])
			continue
		lines.append(String(the_line).replace("{task}", _WORDS.spoken(_info(quest_id)) if _info(quest_id).has("title") else ""))
	return lines


## Whether this Toon has done any of these taskline tasks, by their own numbers.
func _did_any(numbers: Array) -> bool:
	for quest_id in _done:
		if _LINE.is_line(quest_id) and numbers.any(func(number: Variant) -> bool: return int(number) == _LINE.number_of(quest_id)):
			return true
	return false


func grant_book() -> void:
	has_book = true
	save()


## The corner button stays hidden until Harry has turned in the Flunky task.
## An older visit used to set has_book during Tom's briefing, before that reward.
func book_ready() -> bool:
	return has_book and _done.has(101)


func grant_speedchat() -> void:
	met_flippy = true
	save()


## TutorialStreet.handleEnterTunnel sends stopTutorial, then the toon arrives
## in Toontown Central. Reaching the playground is what finishes the toontorial.
## After that, the journal stays on disk when the game closes.
func note_playground() -> void:
	in_playground = true
	last_hood = 2000
	save()


## setLocation writes the playground or Cog HQ the toon is standing in.
## The estate uses a dynamic zone, so going home does not replace lastHood.
## A party zone is dynamic too, so the Party Grounds leave the last playground.
func note_hood(hood: int) -> void:
	if not in_playground:
		return
	var canonical := hood - posmod(hood, 1000)
	if canonical == 16000 or canonical == 18000:
		preload("res://scenes/achievements/achievements.gd").note("home" if canonical == 16000 else "party")
	if canonical < 1000 or canonical == 16000 or canonical == 18000:
		return
	# The rest of Cog Nation has no playground to go back to until the Hideout is found.
	if canonical == HIDEOUT and not teleport.has(HIDEOUT):
		return
	if int(line.get("ride", 0)) == canonical:
		line.erase("ride")
		save()
	if canonical == last_hood:
		_remember(canonical)
		return
	last_hood = canonical
	_remember(canonical)
	save()


## MapPage.backToSafeZone teleports to lastHood. A visit home leaves that hood
## in place. An older save may have stored the estate itself; skip that.
func return_hood() -> int:
	if _returnable(last_hood):
		return last_hood
	var found := 0
	for hood in visited:
		if _returnable(hood):
			found = hood
	if found != 0:
		return found
	if in_playground:
		return 2000
	return 0


## Where a sad toon wakes up. Always a playground: a Cog HQ counts as the last
## place visited, but a sad toon must not land back among the Cogs.
func playground_hood() -> int:
	if _playground(last_hood):
		return last_hood
	for index in range(visited.size() - 1, -1, -1):
		if _playground(int(visited[index])):
			return int(visited[index])
	return 2000


func _playground(hood: int) -> bool:
	return (hood >= 1000 and hood < 10000) or hood == 19000 or (hood == HIDEOUT and teleport.has(HIDEOUT))


func _returnable(hood: int) -> bool:
	return hood >= 1000 and hood != 16000 and hood != 18000 and (hood != HIDEOUT or teleport.has(HIDEOUT))


func has_visited(hood: int) -> bool:
	return visited.has(hood - posmod(hood, 1000))


## MapPage.__buttonCallback. The name is a trip only after this hood is on the list.
func has_teleport(zone_id: int) -> bool:
	var hood := zone_id - posmod(zone_id, 1000)
	if hood == _PROTOBOT_HQ and DisguisePage.suit_maxed(_PROTOBOT_SUIT):
		return true
	if teleport.has(hood) or int(line.get("ride", 0)) == hood:
		return true
	return _VISIT_ACCESS.has(hood) and visited.has(hood) and not (_TASK_ACCESS.has(hood) and _line_covers())


## addTeleportAccess. A quest reward and a later Cog HQ both call this.
## The caller saves the journal.
func grant_teleport(zone_id: int) -> void:
	var hood := zone_id - posmod(zone_id, 1000)
	if hood < 1000 or teleport.has(hood):
		return
	teleport.append(hood)


func _remember(hood: int) -> void:
	var canonical := hood - posmod(hood, 1000)
	if canonical < 1000 or visited.has(canonical):
		return
	visited.append(canonical)


## One task at a time in the toontorial. SpeedChat's MY TASKS reads these lines.
func task_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for entry in _every():
		var quest_id := int(entry["id"])
		if not _known(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		var speech := String(info.get("speech", ""))
		if speech != "" and not lines.has(speech):
			lines.append(speech)
	for slot: String in _BOUNTIES.SLOTS:
		var row := _bounty_row(slot)
		if _bounty_open(row):
			var words := _BOUNTIES.words(String(row["boss"]))
			lines.append("I need to %s." % (words.left(1).to_lower() + words.substr(1)))
	if lines.is_empty():
		lines.append("I need to get a ToonTask.")
	return lines


func task_entries() -> Array:
	var rows: Array = []
	for entry in _active:
		# The district hands this row back on every new playground. A task without
		# its reward here would lose it, and pay nothing when it was finished.
		rows.append({
			"id": int(entry["id"]),
			"progress": int(entry["progress"]),
			"to_npc": int(entry.get("to_npc", 0)),
			"pay": int(entry.get("pay", 0)),
			"misses": int(entry.get("misses", 0)),
		})
		if entry.has("more"):
			rows.back()["more"] = (entry["more"] as Dictionary).duplicate(true)
	return rows


func training_track() -> int:
	return track_id


## Frame index 0 is the first training task. Fifteen bits, matching
## getTrackProgressAsArray's default length.
func training_step(index: int) -> bool:
	if index < 0 or index > 14:
		return false
	return (track_progress & (1 << index)) != 0


## Reward 900 is the sixteenth training frame. The track can be used after it.
func training_done() -> bool:
	return track_id >= 0 and (track_progress & (1 << 15)) != 0


func finished_ids() -> Array:
	var rows: Array = []
	for quest_id in _done:
		rows.append(int(quest_id))
	return rows


func snapshot() -> Dictionary:
	var active: Array = []
	for entry in _active:
		active.append({
			"id": int(entry["id"]),
			"progress": int(entry.get("progress", 0)),
			"to_npc": int(entry.get("to_npc", 0)),
			"pay": int(entry.get("pay", 0)),
			"misses": int(entry.get("misses", 0)),
		})
		if entry.has("more"):
			active.back()["more"] = (entry["more"] as Dictionary).duplicate(true)
	return {
		"has_book": has_book,
		"met_flippy": met_flippy,
		"track_id": track_id,
		"track_progress": track_progress,
		"reward_tier": reward_tier,
		"reward_history": reward_history.duplicate(),
		"quest_carry": quest_carry,
		"specials": _specials.duplicate(true),
		"line": line.duplicate(true),
		"clothing_tickets": clothing_tickets,
		"badges": badges,
		"effect": effect.duplicate(),
		"teleport": teleport.duplicate(),
		"in_playground": in_playground,
		"last_hood": last_hood,
		"visited": visited.duplicate(),
		"active": active,
		"done": _done.duplicate(),
		"tracked": tracked_id,
	}


func apply_dict(record: Dictionary) -> void:
	has_book = bool(record.get("has_book", has_book))
	met_flippy = bool(record.get("met_flippy", met_flippy))
	track_id = int(record.get("track_id", track_id))
	track_progress = int(record.get("track_progress", track_progress))
	reward_tier = int(record.get("reward_tier", reward_tier))
	clothing_tickets = maxi(int(record.get("clothing_tickets", clothing_tickets)), 0)
	badges = maxi(int(record.get("badges", badges)), 0)
	if record.has("effect"):
		effect = _kept_effect(record["effect"])
	# An older district row has no checklist. Leave the journal's copy alone.
	if record.has("reward_history"):
		reward_history.clear()
		for reward_id in record.get("reward_history", []):
			reward_history.append(int(reward_id))
	if record.get("line") is Dictionary:
		line = (record["line"] as Dictionary).duplicate(true)
	_settle_tier()
	# So has one from before the Daily, Weekly and Just for Fun tasks.
	if record.has("specials"):
		_keep_specials(record["specials"])
	_settle_slots(int(record.get("quest_carry", quest_carry)))
	# An older district row has no teleport list. Leave the journal's copy alone.
	if record.has("teleport"):
		teleport.clear()
		for zone_id in record.get("teleport", []):
			teleport.append(int(zone_id))
	in_playground = bool(record.get("in_playground", in_playground))
	last_hood = int(record.get("last_hood", last_hood))
	visited.clear()
	for hood in record.get("visited", []):
		_remember(int(hood))
	_done.clear()
	for finished in record.get("done", []):
		_done.append(int(finished))
	# An older district row has only the task and its count. The rest of what
	# this journal knew about the same task still holds.
	var had: Dictionary = {}
	for entry in _active:
		had[int(entry["id"])] = entry
	_active.clear()
	for entry in record.get("active", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var quest_num := int(entry.get("id", 0))
		if not _known(quest_num):
			continue
		var old: Dictionary = had.get(quest_num, {})
		_active.append(_kept(
			quest_num,
			int(entry.get("progress", 0)),
			int(entry.get("to_npc", old.get("to_npc", 0))),
			int(entry.get("pay", old.get("pay", 0))),
			int(entry.get("misses", old.get("misses", 0))),
			entry.get("more", old.get("more"))
		))
	_mend_pay()
	# The last training frame can be what lets the new taskline begin, the same as in _load.
	_line_start()
	tracked_id = int(record.get("tracked", 0))


## A boss can count for several tasks and a Bounty at once, and each of them saves. This makes
## one save of it, before it returns. The work is a call of its own, so if something in it goes
## wrong it still comes back here and what was counted is saved. It must never wait for anything.
func _save_once(work: Callable) -> void:
	_counting += 1
	work.call()
	_counting -= 1
	if _counting == 0 and _save_due:
		save()


## The same for an HQ Officer who pays for several things. Every payment also tells the district
## about the whole Toon, and once at the end is enough for that too.
func pay_together(work: Callable) -> void:
	ToonNet.silence_keep(true)
	_save_once(work)
	ToonNet.silence_keep(false)
	ToonNet.keep_toon()


func save() -> void:
	if _counting > 0:
		_save_due = true
		return
	_save_due = false
	_unsaved = false
	if _slot < 0 or _slot >= ToonRoster.SLOT_COUNT:
		return
	var active: Array = []
	for entry in _active:
		var row := {
			"id": int(entry["id"]),
			"progress": int(entry["progress"]),
			"to_npc": int(entry.get("to_npc", 0)),
		}
		if int(entry.get("pay", 0)) > 0:
			row["pay"] = int(entry["pay"])
		if int(entry.get("misses", 0)) > 0:
			row["misses"] = int(entry["misses"])
		if entry.has("more"):
			row["more"] = entry["more"]
		active.append(row)
	var mine := {
		"has_book": has_book,
		"met_flippy": met_flippy,
		"track_id": track_id,
		"track_progress": track_progress,
		"reward_tier": reward_tier,
		"reward_history": reward_history.duplicate(),
		"quest_carry": quest_carry,
		"specials": _specials.duplicate(true),
		"line": line.duplicate(true),
		"clothing_tickets": clothing_tickets,
		"badges": badges,
		"effect": effect.duplicate(),
		"teleport": teleport.duplicate(),
		"in_playground": in_playground,
		"last_hood": last_hood,
		"visited": visited.duplicate(),
		"active": active,
		"done": _done.duplicate(),
		"tracked": tracked_id,
	}
	if not _SAVES.keep(_PATH, _slot, mine):
		return
	# keep_toon reads this back. It gets the new text even while the disk is still busy.
	ToonNet.keep_toon()


func _known(quest_id: int) -> bool:
	if _SPECIAL.is_special(quest_id):
		return not _SPECIAL.info(quest_id).is_empty()
	if _SIDE.is_side(quest_id):
		return not _SIDE.info(quest_id).is_empty()
	if _LINE.is_line(quest_id):
		return not _LINE.info(quest_id).is_empty()
	_load_pool()
	if _dev_deleted.has(quest_id):
		return false
	return _dev_quests.has(quest_id) or CATALOG.has(quest_id) or _pool.has(quest_id)


func _info(quest_id: int) -> Dictionary:
	if _SPECIAL.is_special(quest_id):
		return _SPECIAL.info(quest_id)
	if _SIDE.is_side(quest_id):
		return _SIDE.info(quest_id)
	if _LINE.is_line(quest_id):
		return _LINE.info(quest_id)
	_load_pool()
	if _dev_deleted.has(quest_id):
		return {}
	if _dev_quests.has(quest_id):
		return _dev_quests[quest_id]
	if CATALOG.has(quest_id):
		return CATALOG[quest_id]
	if _pool.has(quest_id):
		return _pool[quest_id]
	return {}


static func quest_ids() -> Array[int]:
	_load_pool()
	var have: Dictionary = {}
	for quest_id in CATALOG.keys():
		have[int(quest_id)] = true
	for quest_id in _pool.keys():
		have[int(quest_id)] = true
	for quest_id in _dev_quests.keys():
		have[int(quest_id)] = true
	for quest_id in _dev_deleted.keys():
		have.erase(int(quest_id))
	var found: Array[int] = []
	for quest_id in have.keys():
		found.append(int(quest_id))
	found.sort()
	return found


static func quest_record(quest_id: int) -> Dictionary:
	_load_pool()
	if _dev_deleted.has(quest_id):
		return {}
	var info: Dictionary = {}
	if _dev_quests.has(quest_id):
		info = _dev_quests[quest_id]
	elif CATALOG.has(quest_id):
		info = CATALOG[quest_id]
	elif _pool.has(quest_id):
		info = _pool[quest_id]
	return info.duplicate(true)


static func store_quest(quest_id: int, record: Dictionary) -> String:
	_load_pool()
	if quest_id <= 0:
		return "Use a task number above 0."
	if record.is_empty():
		return "A task needs its fields."
	_dev_quests[quest_id] = record.duplicate(true)
	_dev_deleted.erase(quest_id)
	_write_dev_quests()
	return ""


## Tasks taken out on the Developer page that the game came with.
static func deleted_quests() -> Array[int]:
	_load_pool()
	var found: Array[int] = []
	for quest_id: int in _dev_deleted:
		if CATALOG.has(quest_id) or _pool.has(quest_id):
			found.append(quest_id)
	found.sort()
	return found


static func quest_edited(quest_id: int) -> bool:
	_load_pool()
	return _dev_quests.has(quest_id)


## Puts back the task the game came with. False when it never came with one.
static func restore_quest(quest_id: int) -> bool:
	_load_pool()
	if not CATALOG.has(quest_id) and not _pool.has(quest_id):
		return false
	_dev_quests.erase(quest_id)
	_dev_deleted.erase(quest_id)
	_write_dev_quests()
	return true


static func remove_quest(quest_id: int) -> void:
	_load_pool()
	_dev_quests.erase(quest_id)
	_dev_deleted[quest_id] = true
	_write_dev_quests()


func _kind_done(entry: Dictionary, info: Dictionary) -> bool:
	if String(info.get("kind", "")) == FRIEND and FriendsBook.toon_friend_count() > 0:
		return true
	if String(info.get("kind", "")) == GAG:
		return _gag_held(info) >= int(info.get("goal", 1))
	_measure(entry, info)
	return int(entry.get("progress", 0)) >= int(info.get("goal", 1))


## A task about the Cog suit is done as soon as the suit is, and it stays done after a promotion.
func _measure(entry: Dictionary, info: Dictionary) -> void:
	if not info.has("parts") or not entry.has("more"):
		return
	for index: int in (info["parts"] as Array).size():
		var part: Dictionary = info["parts"][index]
		if not String(part["kind"]) in _PARTS.SUITS or _PARTS.part_done(info, entry["more"], index):
			continue
		var dept := DisguisePage.DEPT_LETTERS.find(String(part["dept"]))
		if not DisguisePage.suit_complete(dept) or (String(part["kind"]) == "merits" and not DisguisePage.ready_for_promotion(dept)):
			continue
		(entry["more"]["counts"] as Array)[index] = _PARTS.goal_of(info, index)
		entry["progress"] = _PARTS.progress(info, entry["more"])
		_unsaved = true


## DeliverGagQuest is finished by carrying the gags, not by using them.
func _gag_held(info: Dictionary) -> int:
	var loadout := ToonLoadout.for_selected()
	if loadout == null:
		return 0
	return loadout.count_of(int(info.get("gag_track", 0)), int(info.get("gag_level", 0)))


func _fill_kind(kind: String) -> void:
	var changed := false
	for entry in _active:
		var info := _info(int(entry["id"]))
		if info.is_empty() or String(info.get("kind", "")) != kind:
			continue
		var goal := int(info["goal"])
		if int(entry["progress"]) >= goal:
			continue
		entry["progress"] = goal
		changed = true
	if changed:
		save()


func _chain_active() -> bool:
	for entry in _active:
		if _SCRIPTED.has(int(entry["id"])):
			return true
	return false


func _offer_card(quest_id: int, pay: int = -1) -> Dictionary:
	var info: Dictionary = _info(quest_id)
	var card: Dictionary = info.duplicate()
	_show_choice(card)
	card["id"] = quest_id
	card["progress"] = 0
	card["goal"] = int(info.get("goal", 1))
	card["ready"] = false
	if pay < 0:
		pay = int(info.get("reward", 0))
	# A starting step often lists no reward of its own. The poster shows the
	# reward waiting at the end of its chain, the way getFinalRewardId does.
	if pay <= 0:
		pay = _chain_reward(quest_id)
	if pay > 0:
		card["pay"] = pay
		_stamp_reward(card, pay)
	card["reward_line"] = _poster_reward(quest_id, maxi(pay, 0))
	card["know"] = _KNOW.pays(info, self)
	if _SIDE.is_side(quest_id):
		card["reward_line"] = extra_words(_side_extra(info))
	_count_beans(card, info, maxi(pay, 0))
	if info.has("parts"):
		card["how"] = _WORDS.how(info, [])
	else:
		_plain_words(card)
	return card


## The one number of jellybeans on a card. A reward that is jellybeans as well goes in there, and
## not on the ribbon. A chain pays it with the last step, so the ones before only say what is coming.
func _count_beans(card: Dictionary, info: Dictionary, pay: int) -> void:
	var beans := doubled(_BONUS.beans(info))
	if String(card["reward_line"]) != "" and (_SIDE.is_side(int(card["id"])) or _pays(info)):
		var more := _bean_reward(int(card["id"]), pay)
		# So much Laff that this Toon has no room for any of it is paid in jellybeans.
		if more == 0 and pay >= 100 and pay <= 109 and String(card["reward_line"]).ends_with(" jellybeans"):
			more = doubled((pay - 99) * LAFF_BEANS)
		if more > 0:
			beans += more
			card["reward_line"] = ""
	card["bonus_beans"] = beans


## How many jellybeans the reward itself is, or 0 when it is something else.
func _bean_reward(quest_id: int, pay: int) -> int:
	if not _SIDE.is_side(quest_id):
		return doubled(_money(pay))
	var extra := _side_extra(_info(quest_id))
	return doubled(int(extra["amount"])) if extra["kind"] == "beans" else 0


func _required(tier: int) -> Array[int]:
	if tier == 0:
		return _TIER0.duplicate()
	if tier == 1:
		return _TIER1.duplicate()
	if tier == 2:
		return _TIER2.duplicate()
	if tier == 3:
		return _TIER3.duplicate()
	if tier == 4:
		return _TIER4.duplicate()
	if tier == 5:
		return _TIER5.duplicate()
	if tier == 6:
		return _TIER6.duplicate()
	if tier == 7:
		return _TIER7.duplicate()
	if tier == 8:
		return _TIER8.duplicate()
	if tier == 9:
		return _TIER9.duplicate()
	if tier == 10:
		return _TIER10.duplicate()
	# The last tier goes on for good, and a Toon who finished the new taskline is past it.
	var raw: Variant = _LATER.get(mini(tier, _LAST_TIER), [])
	var found: Array[int] = []
	if typeof(raw) == TYPE_ARRAY:
		for item in raw:
			found.append(int(item))
	return found


## chooseBestQuests. Up to three tasks, one for each of the next rewards still due.
func _reward_offers(npc_id: int) -> Array[Dictionary]:
	_load_pool()
	var used: Dictionary = {}
	var shown: Array[Dictionary] = []
	for reward_id in _next_rewards():
		var quest_id := _pick_quest(reward_id, npc_id, used)
		if quest_id == 0:
			continue
		used[quest_id] = true
		shown.append(_offer_card(quest_id, reward_id))
	return shown


func _next_rewards() -> Array[int]:
	var picked: Array[int] = []
	var left := _rewards_left()
	for index in mini(3, left.size()):
		picked.append(left[index])
	return picked


## Everything this tier still owes. A reward that a task in the journal is
## already going to pay is spoken for, so no second task offers it.
func _rewards_left() -> Array[int]:
	var pending: Array[int] = []
	for reward_id in reward_history:
		pending.append(reward_id)
	for entry in _active:
		if int(entry.get("pay", 0)) > 0:
			pending.append(int(entry["pay"]))
	var left: Array[int] = []
	# The last tier goes round for good, and nobody needs the same suit part twice.
	var parts: Array = []
	if reward_tier >= _LAST_TIER and (_slot < 0 or _slot == ToonRoster.selected_index()):
		parts = DisguisePage._dept_row(DisguisePage._read_disk().get("parts", []))
	for reward_id in _required(reward_tier):
		var found := pending.find(reward_id)
		if found >= 0:
			pending.remove_at(found)
			continue
		var part := _suit_part(reward_id)
		if not parts.is_empty() and not part.is_empty() and int(parts[int(part["dept"])]) & int(part["bit"]) != 0:
			continue
		left.append(reward_id)
	return left


## Playing online used to drop the reward HQ had promised for a task. A task
## that names no reward of its own gets the next one this tier still owes.
func _mend_pay() -> bool:
	if reward_tier < 2:
		return false
	var changed := false
	for entry in _active:
		if int(entry.get("pay", 0)) > 0 or str(_info(int(entry["id"])).get("final", "")) != "any":
			continue
		var left := _rewards_left()
		if left.is_empty():
			break
		entry["pay"] = left[0]
		changed = true
	return changed


## Quest 4002 is Trap or Sound. Quest 4001 is Trap or Toon-up. Sound is track 3.
func _melody_choice() -> int:
	var loadout := ToonLoadout.for_selected()
	var toonup := loadout != null and loadout.unlocked(ToonLoadout.TOON_UP, 0)
	var sound := loadout != null and loadout.unlocked(3, 0)
	if toonup or not sound:
		return 4002
	return 4001


func _pick_quest(reward_id: int, npc_id: int, used: Dictionary) -> int:
	# chooseTrackChoiceQuest. Toon-up already owned offers Trap or Sound.
	# Sound already owned offers Trap or Toon-up.
	if reward_id == 400 and reward_tier == 8:
		var chosen := _melody_choice()
		if chosen != 0 and not bool(used.get(chosen, false)) and not _is_active(chosen) and not _done.has(chosen):
			return chosen
	var specific := _candidates(str(reward_id), npc_id, used, false)
	if not specific.is_empty():
		return specific[randi() % specific.size()]
	var generic := _candidates("any", npc_id, used, false)
	if generic.is_empty():
		generic = _candidates("any", npc_id, used, true)
	if generic.is_empty():
		return 0
	return generic[randi() % generic.size()]


func _candidates(key: String, npc_id: int, used: Dictionary, reuse: bool) -> Array[int]:
	var found: Array[int] = []
	var raw: Variant = _by_reward.get(key, [])
	if typeof(raw) != TYPE_ARRAY:
		return found
	for item in raw:
		var quest_id := int(item)
		if bool(used.get(quest_id, false)) or _is_active(quest_id):
			continue
		if not reuse and _done.has(quest_id):
			continue
		var info: Dictionary = _info(quest_id)
		if info.is_empty() or not bool(info.get("start", false)):
			continue
		if not _giver_ok(info, npc_id):
			continue
		# Central quests have no tier. Dock quests are offered only on their tier.
		var quest_tier := int(info.get("tier", -1))
		if reward_tier <= 3:
			if quest_tier >= 4:
				continue
		elif quest_tier != mini(reward_tier, _LAST_TIER):
			continue
		found.append(quest_id)
	return found


func _giver_ok(info: Dictionary, npc_id: int) -> bool:
	var src := int(info.get("from", 0))
	if src == -1:
		return false
	if src == 1000 and npc_id != 0:
		return false
	if src > 1000 and src != npc_id:
		return false
	var dest := int(info.get("npc", 0))
	if dest != 0 and dest == npc_id:
		return false
	if dest > 1000 and not _npc_live(dest):
		return false
	var kind := String(info.get("kind", ""))
	return kind == COG or kind == RECOVER or kind == VISIT or kind == BUILDING or kind == FACTORY or kind == FOREMAN or kind == MINT or kind == SUPERVISOR or kind == SKELE or kind == GAG or kind == TRACK or kind == VP or kind == CFO or kind == RESCUE or kind == PART or kind == REVIVE or kind == CJ or kind == CEO or kind == OFFICE or kind == COURSE or kind == FIELD or kind == HALL or kind == CRD or kind in [MINI_BOSS, MEGA_BOSS, EXP, USE] or _PARTS.SORTS.has(kind) or _PARTS.PLAYS.has(kind)


## For the words on a task, which have no journal to ask.
static func npc_name(npc_id: int) -> String:
	_load_pool()
	if _extra_npcs.has(npc_id):
		return String((_extra_npcs[npc_id] as Dictionary).get("name", ""))
	return String(_NPC_NAME.get(npc_id, "an HQ Officer" if npc_id in [0, 1000] else ""))


func _npc_live(npc_id: int) -> bool:
	if npc_id in [2001, 2005]:
		return true
	var row := _npc_row(npc_id)
	return bool(row.get("live", false))


func _npc_row(npc_id: int) -> Dictionary:
	_load_pool()
	if _extra_npcs.has(npc_id):
		return _extra_npcs[npc_id]
	if _NPC_NAME.has(npc_id):
		return {
			"name": String(_NPC_NAME[npc_id]),
			"where": String(_NPC_WHERE[npc_id]),
			"zone": int(_NPC_ZONE[npc_id]),
			"live": true,
		}
	return {}


func _newbie_cap(info: Dictionary) -> int:
	return int(info.get("newbie", 0))


## NewbieQuest.getNumNewbies. A normal task adds 1. "Help a Toon with N
## laff or less" adds one for each other Toon in the fight at or under N.
## The Toon's own laff is not part of that count.
func _gain(info: Dictionary, helpers: Array) -> int:
	var cap := _newbie_cap(info)
	if cap <= 0:
		return 1
	var count := 0
	for item in helpers:
		if int(item) > 0 and int(item) <= cap:
			count += 1
	return count


## Every bit of task credit lands here, so ~taskcredit and ~autotask reach all
## of them. A multiplier such as 0.5 saves up the part left over.
func _credit(entry: Dictionary, info: Dictionary, gain: int) -> void:
	var goal := int(info.get("goal", 1))
	var earned := float(gain) * credit_scale
	if earned <= 0.0:
		return
	if one_tick:
		entry["progress"] = goal
		return
	# The journal is read back whole, so the part left over is kept here.
	var key := "%d:%d" % [_slot, int(entry["id"])]
	earned += float(_credit_left.get(key, 0.0))
	var whole := floori(earned + 0.0001)
	entry["progress"] = mini(int(entry["progress"]) + whole, goal)
	if int(entry["progress"]) >= goal or earned - float(whole) < 0.0001:
		_credit_left.erase(key)
	else:
		_credit_left[key] = earned - float(whole)


## A task names a zone, or a playground when it has none.
func _place_ok(info: Dictionary, zone: int) -> bool:
	var loc := int(info.get("zone", 0))
	return _PARTS.place_ok(loc if loc != 0 else int(info.get("hood", 0)), zone)


func _branch_id(zone: int) -> int:
	return _PARTS.branch_of(zone)


func _holder_ok(info: Dictionary, code: String, dept: String, level: int) -> bool:
	var holder := String(info.get("holder", "any"))
	if holder == "" or holder == "any":
		return true
	if holder == "fish":
		return false
	var holder_type := String(info.get("holder_type", "type"))
	if holder_type == "track":
		return holder == dept
	if holder_type == "level":
		return level >= int(holder)
	return holder == code


## RecoverItemQuest.testRecover. A long dry streak raises the chance to 100.
func _recover_roll(entry: Dictionary, chance: int) -> bool:
	if sure_drops:
		entry["misses"] = 0
		return true
	var misses := int(entry.get("misses", 0))
	var roll := float(chance)
	if roll <= 0.0:
		roll = 100.0
	var average := 100.0 / roll
	if float(misses) >= average * 1.5:
		roll = 100.0
	elif float(misses) > average * 0.5:
		var diff := float(misses) - average * 0.5
		var luck := 1.0 + absf(diff / (average * 0.5))
		roll *= luck
	if randf() * 100.0 <= roll:
		entry["misses"] = 0
		return true
	entry["misses"] = misses + 1
	return false


static func _load_pool() -> void:
	if _pool_ready:
		return
	_pool_ready = true
	_read_quest_file(_QUEST_FILE)
	_read_quest_file(_DOCK_FILE)
	_read_quest_file(_GARDEN_FILE)
	_read_quest_file(_MELODY_FILE)
	_read_quest_file(_REST_FILE)
	_read_quest_file(_PROTO_FILE)
	_read_dev_quests()


static func _read_quest_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var root: Dictionary = parsed
	var quests: Dictionary = root.get("quests", {})
	for key in quests.keys():
		var raw: Variant = quests[key]
		if typeof(raw) == TYPE_DICTIONARY:
			_pool[int(key)] = raw
	var people: Dictionary = root.get("npcs", {})
	for key in people.keys():
		var raw: Variant = people[key]
		if typeof(raw) == TYPE_DICTIONARY:
			var npc_id := int(key)
			if not _extra_npcs.has(npc_id) or bool(raw.get("live", false)):
				_extra_npcs[npc_id] = raw
	var rewards: Dictionary = root.get("by_reward", {})
	for key in rewards.keys():
		var incoming: Variant = rewards[key]
		if typeof(incoming) != TYPE_ARRAY:
			continue
		var have: Array = _by_reward.get(key, [])
		for item in incoming:
			have.append(int(item))
		_by_reward[key] = have


static func _read_dev_quests() -> void:
	_dev_quests = {}
	_dev_deleted = {}
	if not _SAFE.has(_DEV_QUESTS):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_DEV_QUESTS))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var root: Dictionary = parsed
	var quests: Dictionary = root.get("quests", {})
	for key in quests.keys():
		var raw: Variant = quests[key]
		if typeof(raw) == TYPE_DICTIONARY:
			_dev_quests[int(key)] = raw
	for item in root.get("deleted", []):
		_dev_deleted[int(item)] = true


static func _write_dev_quests() -> void:
	var quests: Dictionary = {}
	for quest_id in _dev_quests.keys():
		quests[str(int(quest_id))] = _dev_quests[quest_id]
	var deleted: Array = []
	for quest_id in _dev_deleted.keys():
		deleted.append(int(quest_id))
	_SAFE.write(_DEV_QUESTS, JSON.stringify({"quests": quests, "deleted": deleted}, "\t"))


func _money(reward_id: int) -> int:
	var payouts := {
		600: 10, 601: 20, 602: 40, 603: 60, 604: 100, 605: 150, 606: 200, 607: 250,
		608: 300, 609: 400, 610: 500, 611: 600, 612: 700, 613: 800, 614: 900,
		615: 1000, 616: 1100, 617: 1200, 618: 1300, 619: 1400, 620: 1500,
		621: 1750, 622: 2000, 623: 2500,
	}
	return int(payouts.get(reward_id, 0))


func _grant_money(reward_id: int) -> void:
	var amount := _money(reward_id)
	if amount <= 0:
		return
	preload("res://scenes/toons/jellybeans.gd").earn(doubled(amount))


func _suit_part(reward_id: int) -> Dictionary:
	var bits := {
		4000: [2, 1], 4001: [2, 2], 4002: [2, 4], 4003: [2, 8], 4004: [2, 16], 4005: [2, 32],
		4006: [2, 64], 4007: [2, 1024], 4008: [2, 2048], 4009: [2, 4096], 4010: [2, 16384], 4011: [2, 32768],
		4100: [1, 1], 4101: [1, 2], 4102: [1, 4], 4103: [1, 8], 4104: [1, 16], 4105: [1, 32],
		4106: [1, 64], 4107: [1, 1024], 4108: [1, 2048], 4109: [1, 4096], 4110: [1, 8192],
		4111: [1, 16384], 4112: [1, 32768], 4113: [1, 65536],
		4200: [0, 1], 4201: [0, 2], 4202: [0, 4], 4203: [0, 8], 4204: [0, 16], 4205: [0, 32],
		4206: [0, 64], 4207: [0, 128], 4208: [0, 256], 4209: [0, 512], 4210: [0, 1024],
		4211: [0, 2048], 4212: [0, 4096], 4213: [0, 8192], 4214: [0, 16384], 4215: [0, 32768], 4216: [0, 65536],
	}
	var found: Variant = bits.get(reward_id, [])
	if typeof(found) != TYPE_ARRAY or (found as Array).size() < 2:
		return {}
	var row: Array = found
	return {"dept": int(row[0]), "bit": int(row[1])}


func _suit_part_name(reward_id: int) -> String:
	var part := _suit_part(reward_id)
	if part.is_empty():
		return ""
	var depts: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot"]
	var names := {
		1: "upper left leg", 2: "lower left leg", 4: "left foot",
		8: "upper right leg", 16: "lower right leg", 32: "right foot",
		64: "left shoulder", 128: "right shoulder", 256: "chest", 512: "health meter",
		1024: "pelvis", 2048: "upper left arm", 4096: "lower left arm", 8192: "left hand",
		16384: "upper right arm", 32768: "lower right arm", 65536: "right hand",
	}
	var dept := depts[int(part["dept"])]
	var piece := String(names.get(int(part["bit"]), "suit part"))
	return "%s %s" % [dept, piece]


func _grant_suit_part(reward_id: int) -> void:
	var part := _suit_part(reward_id)
	if part.is_empty():
		return
	DisguisePage.grant_part(int(part["dept"]), int(part["bit"]))


func _teleport_zone(reward_id: int) -> int:
	return int(_TELEPORT_ZONE.get(reward_id, 0))


func _zone_name(zone_id: int) -> String:
	var hood := zone_id - posmod(zone_id, 1000)
	return String(_ZONE_NAME.get(hood, "Toontown Central"))


func _stamp_reward(info: Dictionary, reward_id: int) -> void:
	# RewardDict 100-109 are MaxHpReward, and the amount is the id minus 99.
	if reward_id >= 100 and reward_id <= 109:
		info["laff"] = reward_id - 99
	var carry := _carry_limit(reward_id)
	if carry > 0:
		info["carry"] = carry
	var beans := _bean_limit(reward_id)
	if beans > 0:
		info["beans"] = beans
	elif reward_id >= 801 and reward_id <= 815:
		info["frame"] = reward_id - 800
	elif reward_id == 900:
		info["unlock_track"] = true


func _collect(info: Dictionary) -> void:
	var reward_id := int(info.get("reward", 0))
	if reward_id == 0:
		return
	# The old checklist is only for the old tasks.
	var on_line := bool(info.get("line", false))
	if not on_line:
		reward_history.append(reward_id)
	if reward_id >= 801 and reward_id <= 815 and track_id >= 0:
		track_progress = track_progress | (1 << (reward_id - 801))
	# The sixteenth frame. Bit 15 stays set so the film still reads finished
	# after this tier's reward list is cleared.
	if reward_id == 900 and track_id >= 0:
		track_progress = track_progress | (1 << 15)
	if _slot_count(reward_id) > 0:
		quest_carry = maxi(quest_carry, _slot_count(reward_id))
	if reward_id == 1000:
		clothing_tickets += 1
	grant_teleport(_teleport_zone(reward_id))
	_grant_money(reward_id)
	if TITLES.has(reward_id):
		var had: Array = line.get("titles", [])
		had.append(reward_id)
		line["titles"] = had
		line["title"] = reward_id
	if OUTFITS.has(reward_id):
		for item: Dictionary in _CLOSET.prize_clothes(reward_id):
			_CLOSET.earn(item)
	if TRICKS.has(reward_id) and not _line_owned(reward_id):
		_CLOSET.buy(ToonRoster.selected_style(), {"kind": "trick", "id": int(TRICKS[reward_id][0]), "name": String(TRICKS[reward_id][1]), "price": 500, "gender": ""})
	_grant_suit_part(reward_id)
	if not on_line:
		_advance_tier()


## incrementReward. A finished tier drops its checklist so the next playground
## can use the same reward ids again.
func _advance_tier() -> void:
	var guard := 0
	while guard < 4:
		guard += 1
		# The last lesson was just learned, and the new taskline was waiting for that.
		if bool(_line_file().get("after_training", false)):
			return
		var need := _required(reward_tier)
		if need.is_empty() or not _history_covers(need):
			return
		reward_history.clear()
		if reward_tier >= 49:
			return
		reward_tier += 1


func _history_covers(need: Array[int]) -> bool:
	var pending: Array[int] = []
	for owned in reward_history:
		pending.append(owned)
	for needed in need:
		var found := pending.find(needed)
		if found < 0:
			return false
		pending.remove_at(found)
	return true


## Saves from before each tier started empty still hold Central's rewards.
## Those must not count as Donald's Dock's copy of the same ids.
func _settle_tier() -> bool:
	var changed := false
	if track_id >= 0 and (track_progress & (1 << 15)) == 0:
		var frames := track_progress & ((1 << 15) - 1)
		# On the new taskline the last lesson is still to come after fifteen frames.
		var learning := _line_covers() and _line_chose(_line_file())
		if reward_history.has(900) or (reward_tier >= 4 and frames == (1 << 15) - 1 and not learning):
			track_progress = track_progress | (1 << 15)
			changed = true
	if reward_tier >= 4 and (reward_history.has(300) or (reward_tier < 6 and reward_history.has(900))):
		reward_history.clear()
		changed = true
	var before := reward_tier
	_advance_tier()
	if reward_tier != before:
		changed = true
	return changed


func _is_active(quest_id: int) -> bool:
	for entry in _active:
		if int(entry["id"]) == quest_id:
			return true
	return false


func _remove(quest_id: int) -> void:
	var kept: Array[Dictionary] = []
	for entry in _active:
		if int(entry["id"]) != quest_id:
			kept.append(entry)
	_active = kept


func _load() -> void:
	_active = []
	_done = []
	visited = []
	has_book = false
	met_flippy = false
	track_id = -1
	track_progress = 0
	reward_tier = 0
	reward_history = []
	quest_carry = SLOT_START
	_specials = {}
	line = {}
	_can = {}
	clothing_tickets = 0
	badges = 0
	effect = {}
	teleport = []
	in_playground = false
	last_hood = 0
	if _slot < 0:
		return
	var stored := _SAVES.row(_PATH, _slot)
	if stored.is_empty():
		return
	has_book = bool(stored.get("has_book", false))
	met_flippy = bool(stored.get("met_flippy", false))
	track_id = int(stored.get("track_id", -1))
	track_progress = int(stored.get("track_progress", 0))
	reward_tier = maxi(int(stored.get("reward_tier", 0)), 0)
	clothing_tickets = maxi(int(stored.get("clothing_tickets", 0)), 0)
	badges = maxi(int(stored.get("badges", 0)), 0)
	effect = _kept_effect(stored.get("effect"))
	reward_history.clear()
	for reward_id in stored.get("reward_history", []):
		reward_history.append(int(reward_id))
	teleport.clear()
	for zone_id in stored.get("teleport", []):
		teleport.append(int(zone_id))
	in_playground = bool(stored.get("in_playground", false))
	last_hood = int(stored.get("last_hood", 0))
	if in_playground and last_hood == 0:
		last_hood = 2000
	if stored.get("line") is Dictionary:
		line = (stored["line"] as Dictionary).duplicate(true)
	for quest_id in stored.get("done", []):
		_done.append(int(quest_id))
	for item in stored.get("visited", []):
		_remember(int(item))
	if visited.is_empty() and in_playground:
		_remember(last_hood)
	for entry in stored.get("active", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var quest_id := int(entry.get("id", 0))
		if not _known(quest_id) or (_done.has(quest_id) and not _repeats(quest_id)):
			continue
		_active.append(_kept(quest_id, int(entry.get("progress", 0)), int(entry.get("to_npc", 0)), int(entry.get("pay", 0)), int(entry.get("misses", 0)), entry.get("more")))
	tracked_id = int(stored.get("tracked", 0))
	var repaired := false
	# Finishing the Flunky task is what ends the toontorial. A save that kept
	# that and lost the playground flag must not start Tom's lesson over.
	if _done.has(101) and not in_playground:
		in_playground = true
		if last_hood == 0:
			last_hood = 2000
		repaired = true
	if _done.has(101) and not _done.has(110) and not _is_active(110):
		_active.append({"id": 110, "progress": 0})
		repaired = true
	var on_line := _line_covers()
	if not on_line and _done.has(110) and not _done.has(145) and not _is_active(145):
		_active.append({"id": 145, "progress": 0})
		repaired = true
	# Saves from before the friend and phone tasks were handed out.
	if not on_line and _done.has(145) and not _done.has(164) and not _done.has(400) and not _chain_active():
		if not _done.has(150) and not _is_active(150):
			var progress := 1 if FriendsBook.toon_friend_count() > 0 else 0
			_active.append({"id": 150, "progress": progress, "to_npc": 0})
			repaired = true
		elif _done.has(150) and not _done.has(175) and not _is_active(175):
			_active.append({"id": 175, "progress": 0, "to_npc": 0})
			repaired = true
	if reward_history.is_empty() and _done.has(400) and reward_tier < 2:
		reward_tier = 2
		reward_history.append(100)
		reward_history.append(400)
		repaired = true
	elif reward_history.is_empty() and _done.has(175) and reward_tier < 1:
		reward_tier = 1
		reward_history.append(100)
		repaired = true
	if _settle_tier():
		repaired = true
	_settle_slots(int(stored.get("quest_carry", SLOT_START)))
	_keep_specials(stored.get("specials"))
	if _fix_choice():
		repaired = true
	if _mend_pay():
		repaired = true
	if _line_start():
		repaired = true
	if repaired:
		save()


## Whether the new taskline has taken over from the old rewards where this Toon is now.
func _line_covers() -> bool:
	return not _line_file().is_empty()


func _line_file() -> Dictionary:
	var file := _LINE.file_for(reward_tier, line_wanted())
	# This playground has no gag training, so a Toon halfway through some finishes it first.
	if bool(file.get("after_training", false)):
		if track_id >= 0 and not training_done():
			return {}
		# Nor with the task in the book that ends with choosing a gag.
		for entry in _active:
			if int(_info(int(entry["id"])).get("tier", 0)) == 11:
				return {}
	return file


## Whether the taskline of the playground with this reward tier is there for this Toon.
func knows_line(tier: int) -> bool:
	return not _LINE.file_for(tier, line_wanted()).is_empty()


## Whether this Toon has the ToonTask for a mini-boss, beaten already or not.
func has_boss(id: String) -> bool:
	for entry in _active:
		for part: Dictionary in _info(int(entry["id"])).get("parts", []):
			if String(part.get("boss", "")) == id:
				return true
	return false


## The party in Toon Hall, which ends the main story, has been played for this Toon.
func ending_seen() -> bool:
	return bool(line.get("party", false))


func note_ending() -> void:
	if ending_seen():
		return
	line["party"] = true
	preload("res://scenes/achievements/achievements.gd").note("ending")
	save()


## The last laugh, which ends the Cog HQs, is another scene in Toon Hall.
func laugh_seen() -> bool:
	return bool(line.get("laugh_seen", false))


func note_laugh() -> void:
	if not laugh_seen():
		line["laugh_seen"] = true
		save()


## The cabin in Chip 'n Dale's Park, and everything under it, waits for a Toon who has
## finished the main story, up to the party, and the Cog HQs, up to the last laugh.
func nation_open() -> bool:
	return ending_seen() and laugh_seen()


## How many locks are still on the Broom Closet of Pipeline Pass. Each of its three keys takes
## one off. There are none for a Toon who has turned the taskline off.
func closet_locks() -> int:
	return 0 if lane_step("chair.closet") < 0 else 3 - closet_keys()


## The keys of the Broom Closet this Toon has brought back. Each one is from a boss of Cog Nation.
func closet_keys() -> int:
	return clampi(int(line.get("closet_keys", 0)), 0, 3)


## Whether the Rangers are still shut in, for a Toon who has not been in to see them yet. It stays
## shut after the last lock is gone, until somebody opens it.
func closet_shut() -> bool:
	return lane_step("chair.closet") >= 0 and not bool(line.get("closet_open", false))


## The door is open. The ToonTask that asked for it is done, too.
func open_closet() -> void:
	line["closet_open"] = true
	note_events([{"kind": "open", "place": 20100}] as Array[Dictionary])
	save()


## What this Toon found out by finishing a part of a task, until task_events.gd can show it.
var news: PackedStringArray = []


var _crd_look := -1
var _crd_beaten := false


## The Chief Research Director sees nobody until the main story is finished. That only
## counts once the taskline goes that far, and never for a Toon who has beaten him before.
func crd_waits() -> bool:
	if not knows_line(_STORY_TIER) or ending_seen() or lane_done(_STORY_LANE):
		return false
	# Other players ask several times a second, and the count is in a file.
	if Time.get_ticks_msec() > _crd_look:
		_crd_look = Time.get_ticks_msec() + 3000
		_crd_beaten = int(CogGallery._counts().get("boss_crd", 0)) > 0
	return not _crd_beaten


func _line_at(lane_id: String) -> int:
	return int((line.get("at", {}) as Dictionary).get(lane_id, 0))


func _line_put(what: String, lane_id: String, value: Variant) -> void:
	if not line.has(what):
		line[what] = {}
	(line[what] as Dictionary)[lane_id] = value


## How far this Toon is with a Cog HQ's helper, or -1 while that taskline is off.
func lane_step(lane_id: String) -> int:
	var home := _LINE.lane(lane_id)
	if home.is_empty() or not _line_on(home["file"]):
		return -1
	return _line_at(lane_id)


## Hard Mode: the same taskline, asking for more. It is chosen in Make a Toon, and
## a Toon that has it keeps it for good.
func hard_on() -> bool:
	return bool(line.get("hard", false))


## For a brand new Toon, before it has any ToonTasks. There is no way to turn it off again.
func start_hard() -> void:
	line["hard"] = true
	save()


## Whether this Toon is at a mini-boss's ToonTask in Hard Mode.
func hard_boss(id: String) -> bool:
	for entry in _active:
		if not _LINE.is_hard(int(entry["id"])):
			continue
		for part: Dictionary in _info(int(entry["id"])).get("parts", []):
			if String(part.get("boss", "")) == id:
				return true
	return false


## How far this Toon is through every part of the taskline, for the ToonTasks page: the
## playgrounds in order, then the Cog HQs and the Silly Meter.
func line_progress() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var here := _line_file()
	for file in _LINE.files():
		# Nobody hears of Cog Nation before the tunnel opens.
		if bool((file.get("opens", {}) as Dictionary).get("nation", false)) and not nation_open():
			continue
		var tiers: Array = file["tiers"]
		var found := _LINE.count(file, line.get("at", {}))
		var open := is_same(file, here)
		if tiers.is_empty():
			open = _line_on(file) and _hq_open(file)
		elif reward_tier > int(tiers.max()):
			found.x = found.y
		elif reward_tier < int(tiers.min()):
			found.x = 0
		var hard := _LINE.count(file, line.get("hards", {})).x
		rows.append({
			"hood": int(file["hood"]), "side": bool(file.get("side", false)), "playground": not tiers.is_empty(),
			"done": found.x, "all": found.y, "open": open and found.x < found.y, "hard": hard >= found.y and found.y > 0,
		})
	return rows


## The new taskline is on for everybody, unless this Toon turned it off with ~taskline off.
func line_wanted() -> bool:
	return not bool(line.get("off", false))


func _line_on(file: Dictionary) -> bool:
	return bool(file.get("ready", false)) or line_wanted()


## Whether a Cog HQ's taskline has begun for this Toon: far enough in the playgrounds, and
## finished with the HQ before it.
func _hq_open(file: Dictionary) -> bool:
	var opens: Dictionary = file.get("opens", {})
	if bool(opens.get("nation", false)) and not nation_open():
		return false
	return reward_tier >= int(opens.get("tier", 0)) and (String(opens.get("after", "")) == "" or lane_done(String(opens["after"])))


## What a Resistance leader says when the next task has to wait for something.
func leader_note(npc_id: int) -> PackedStringArray:
	for file in _LINE.files():
		if not file.has("opens") or not _line_on(file):
			continue
		var opens: Dictionary = file["opens"]
		for home: Dictionary in file["lanes"]:
			if lane_done(String(home["id"])):
				continue
			var spot := _LINE.step(String(home["id"]), _line_at(String(home["id"])))
			if bool(spot.get("story", false)) and _LINE.gives(home, _line_at(String(home["id"])), npc_id) and crd_waits():
				return PackedStringArray(spot["waits"] as Array)
			if int(spot.get("also", -1)) == npc_id and not _hq_open(file) and (String(opens.get("after", "")) == "" or lane_done(String(opens["after"]))):
				return PackedStringArray(opens["hint"] as Array)
	return PackedStringArray()


## How far this Toon is with a side taskline, or -1 while it is off or has not begun.
func side_step(lane_id: String) -> int:
	var home := _LINE.lane(lane_id)
	if home.is_empty() or not _line_on(home["file"]) or not _hq_open(home["file"]):
		return -1
	return _line_at(lane_id)


## The day after the Silly Meter reaches the top. Doodles talk and the estate is bouncy.
func silly_day() -> bool:
	return float(line.get("silly_until", 0.0)) > Time.get_unix_time_from_system()


func note_silly() -> void:
	line["silly_until"] = Time.get_unix_time_from_system() + 86400.0
	save()


## What the giver of a side taskline says while its next chapter is still closed.
func chapter_note(npc_id: int) -> PackedStringArray:
	for file in _LINE.files():
		if not bool(file.get("side", false)) or not _line_on(file) or not _hq_open(file):
			continue
		for home: Dictionary in file["lanes"]:
			var spot := _LINE.step(String(home["id"]), _line_at(String(home["id"])))
			if reward_tier < int(spot.get("tier", 0)) and _LINE.gives(home, _line_at(String(home["id"])), npc_id):
				return PackedStringArray(spot["waits"] as Array)
	return PackedStringArray()


## A helper with nothing left to give. A Toon who is past the playground did all of it.
func lane_done(lane_id: String) -> bool:
	var home := _LINE.lane(lane_id)
	if home.is_empty():
		return false
	var tiers: Array = (home["file"] as Dictionary)["tiers"]
	if not tiers.is_empty() and reward_tier > int(tiers.max()):
		return true
	return _line_at(lane_id) >= (home["steps"] as Array).size()


## The helpers who can give this Toon a task now, those with the most left to do first, so
## nobody is crowded off the officer's list for good.
func open_lanes(npc_id: int = -1) -> Array[Dictionary]:
	var open: Array[Dictionary] = []
	var here := _line_file()
	var busy: Dictionary = {}
	for entry in _active:
		busy[String(_info(int(entry["id"])).get("lane", ""))] = true
	for file in _LINE.files():
		# A Cog HQ has no tiers of its own. It runs next to the playgrounds.
		if not is_same(file, here) and not ((file["tiers"] as Array).is_empty() and _line_on(file) and _hq_open(file)):
			continue
		for home: Dictionary in file["lanes"]:
			var lane_id := String(home["id"])
			if busy.has(lane_id) or lane_done(lane_id) or (npc_id >= 0 and not _LINE.gives(home, _line_at(lane_id), npc_id)):
				continue
			var spot := _LINE.step(lane_id, _line_at(lane_id))
			if (bool(spot.get("story", false)) and crd_waits()) or reward_tier < int(spot.get("tier", 0)):
				continue
			if (home.get("needs", []) as Array).all(func(other: Variant) -> bool: return lane_done(String(other))):
				open.append(home)
	var order: Dictionary = {}
	for index in open.size():
		var home := open[index]
		order[String(home["id"])] = float(_line_at(String(home["id"]))) / (home["steps"] as Array).size() + index * 0.0001
		# The way into a Cog HQ comes first, or three busy helpers could hide it.
		if ((home["file"] as Dictionary)["tiers"] as Array).is_empty():
			order[String(home["id"])] = 2.0 if bool((home["file"] as Dictionary).get("side", false)) else -1.0
	open.sort_custom(func(one: Dictionary, two: Dictionary) -> bool:
		return float(order[String(one["id"])]) < float(order[String(two["id"])])
	)
	return open


func _line_offers(npc_id: int) -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	if _active.size() >= quest_carry or _chain_active():
		return shown
	var changed := false
	var lanes := open_lanes(npc_id)
	var most := _CHOICES
	if npc_id == 0:
		most = _STORY_CHOICES
		# With only two places, every open Cog HQ would hide the playground Toons are in.
		for index: int in range(1, lanes.size()):
			if not ((lanes[index]["file"] as Dictionary)["tiers"] as Array).is_empty():
				if lanes.slice(0, index).all(func(home: Dictionary) -> bool: return ((home["file"] as Dictionary)["tiers"] as Array).is_empty()):
					lanes.insert(1, lanes.pop_at(index))
				break
	for home in lanes:
		var lane_id := String(home["id"])
		var at := _line_at(lane_id)
		var spot := _LINE.step(lane_id, at)
		var room := most - shown.size()
		if room <= 0 or (npc_id != 0 and bool(spot.get("two", false)) and room < 2 and not shown.is_empty()):
			break
		var had: Array = (line.get("offered", {}) as Dictionary).get(lane_id, [])
		var ids: Array[int] = []
		for item: Variant in had:
			if _known(int(item)):
				ids.append(_LINE.sized(int(item), hard_on()))
		if ids.is_empty():
			ids = _line_draw(lane_id, at)
			# The same tasks wait here until one is done, so asking again changes nothing.
			_line_put("offered", lane_id, ids)
			changed = true
		# Lord Lowden Clear does not send anybody to himself. He goes on to the next part.
		if npc_id != 0 and int(spot.get("also", 0)) == npc_id:
			for index in ids.size():
				var after: Array = _LINE.info(ids[index]).get("next", [])
				ids[index] = int(after[0]) if not after.is_empty() else ids[index]
		for quest_id in ids.slice(0, room):
			shown.append(_offer_card(quest_id, _line_pay(int(spot.get("pay", 0)))))
	if changed:
		save()
	return shown


## Picks what a helper offers. Not the sort of task they gave last, and nothing this Toon
## has done for them before, for as long as the pool has anything else.
func _line_draw(lane_id: String, at: int) -> Array[int]:
	var did: Dictionary = {}
	for quest_id in _done:
		if _LINE.is_line(quest_id):
			did[_LINE.number_of(quest_id)] = true
	var last := String((line.get("last", {}) as Dictionary).get(lane_id, ""))
	var pool: Array[int] = []
	for number in _LINE.versions(lane_id, at):
		if not _LINE.picks(number).is_empty():
			pool.append(number)
	var drawn: Array[int] = []
	for turn in 2 if bool(_LINE.step(lane_id, at).get("two", false)) else 1:
		var sorts: Array[String] = [last]
		for quest_id in drawn:
			sorts.append(_LINE.sort_of(_LINE.number_of(quest_id)))
		var fits := pool.filter(func(the_number: int) -> bool: return not did.has(the_number) and not sorts.has(_LINE.sort_of(the_number)))
		if fits.is_empty():
			fits = pool.filter(func(the_number: int) -> bool: return not sorts.slice(1).has(_LINE.sort_of(the_number)))
		if fits.is_empty() and turn == 0:
			fits = pool
		if fits.is_empty():
			break
		var number: int = fits[randi() % fits.size()]
		pool.erase(number)
		drawn.append(_LINE.sized(_LINE.pick(number), hard_on()))
	return drawn


## The reward a step really pays. Frames fill the first gap in the film, and a prize this
## Toon already has leaves only the jellybeans.
func _line_pay(reward_id: int) -> int:
	if reward_id == 801:
		for frame in 15:
			if track_progress & (1 << frame) == 0:
				return 801 + frame
		return 0
	if _line_owned(reward_id):
		return 0
	# A step that pays jellybeans pays about half as many again in Hard Mode.
	var beans := _money(reward_id) if hard_on() else 0
	if beans > 0:
		while reward_id < 623 and _money(reward_id) < ceili(beans * 1.5):
			reward_id += 1
	return reward_id


## Whether a prize that can only be had once is already this Toon's.
func _line_owned(reward_id: int) -> bool:
	if _slot_count(reward_id) > 0:
		return quest_carry >= _slot_count(reward_id)
	if _teleport_zone(reward_id) > 0:
		return teleport.has(_teleport_zone(reward_id))
	if reward_id == 900:
		return training_done()
	if _carry_limit(reward_id) > 0:
		return ToonLoadout.for_slot(_slot).max_carry >= _carry_limit(reward_id)
	if TITLES.has(reward_id):
		return titles().has(reward_id)
	if TRICKS.has(reward_id):
		return CatalogCloset.catalog_tokens().has("trick:%d:0" % int(TRICKS[reward_id][0]))
	if _bean_limit(reward_id) > 0:
		return int((load("res://scenes/toons/jellybeans.gd") as GDScript).call("read_slot", _slot).get("limit", 0)) >= _bean_limit(reward_id)
	return false


func _line_finish(info: Dictionary) -> void:
	var lane_id := String(info["lane"])
	var home := _LINE.lane(lane_id)
	var at := _line_at(lane_id)
	# A task from a magic word only moves the helper along when it was their next one.
	if home.is_empty() or not _line_in_step(lane_id, at, int(info["n"])):
		return
	_line_put("at", lane_id, at + 1)
	if info.has("key"):
		line["closet_keys"] = maxi(int(line.get("closet_keys", 0)), int(info["key"]))
	if bool(info.get("opens", false)):
		line["closet_open"] = true
	if bool(info.get("hard", false)):
		_line_put("hards", lane_id, int((line.get("hards", {}) as Dictionary).get(lane_id, 0)) + 1)
	_line_put("last", lane_id, String(info["sort"]))
	(line.get("offered", {}) as Dictionary).erase(lane_id)
	# A Toon from the old taskline may already have the prizes that come next.
	_line_place(home["file"])


func _line_in_step(lane_id: String, at: int, number: int) -> bool:
	for first in _LINE.versions(lane_id, at):
		var next := first
		var guard := 0
		while guard < 16:
			if next == number:
				return true
			guard += 1
			var ways := _LINE.picks(next)
			var after: Array = [] if ways.is_empty() else _LINE.info(ways[0]).get("next", [])
			if after.is_empty():
				break
			next = _LINE.number_of(int(after[0]))
	return false


## When every helper is done, this Toon belongs to the next playground.
func _line_move_on(file: Dictionary) -> bool:
	if (file["tiers"] as Array).is_empty() or not (file["tiers"] as Array).has(reward_tier):
		return false
	for home: Dictionary in file["lanes"]:
		if _line_at(String(home["id"])) < (home["steps"] as Array).size():
			return false
	reward_history.clear()
	reward_tier = int(file["next_tier"])
	line.erase("over")
	if _KEEPS_OVER.has(int(file["hood"])) and int(line.get("laff", 0)) > 0:
		line["over"] = int(line["laff"])
	line.erase("laff")
	# The old beginner tasks are behind a Toon who came this way. Later
	# playgrounds look for them before they hand anything out.
	if int(file["hood"]) == 2000:
		for quest_id in _SCRIPTED:
			if not _done.has(quest_id):
				_done.append(quest_id)
	_line_start()
	return true


## The first time the taskline takes over, a Toon who was already playing gets a fair spot.
func _line_start() -> bool:
	# Somebody still being made has nothing yet, and their pockets can be the last Toon's.
	if _done.is_empty() and reward_tier == 0 and not in_playground:
		return false
	var file := _line_file()
	if file.is_empty() or (line.get("joined", []) as Array).has(float(file["hood"])) or (line.get("joined", []) as Array).has(int(file["hood"])):
		return false
	var joined: Array = line.get("joined", [])
	# What this Toon had before the taskline took over stays theirs.
	line["limits"] = limits_earned()
	if not bool(line.get("kept", false)):
		line["kept"] = true
		for hood in _TASK_ACCESS:
			if visited.has(hood) and int(line.get("ride", 0)) != hood:
				grant_teleport(hood)
	var over := int(line.get("over", 0))
	if int(file["hood"]) == 19000 and not joined.has(3000) and not joined.has(3000.0):
		over = _brrrgh_over()
	joined.append(int(file["hood"]))
	line["joined"] = joined
	var laff := 0
	var earned: Array[int] = reward_history.duplicate()
	# The checklist is wiped after each tier, so the finished ones are counted here.
	for tier: Variant in file["tiers"]:
		if int(tier) < reward_tier:
			earned.append_array(_required(int(tier)))
	for reward_id in earned:
		if reward_id >= 100 and reward_id <= 109:
			laff += reward_id - 99
	line["laff"] = laff + over
	_line_place(file)
	return true


## How much more Laff the old tasks of The Brrrgh paid than the new ones do.
func _brrrgh_over() -> int:
	var file := _LINE.file_for(14, true)
	var over := 0
	for tier: Variant in file.get("tiers", []):
		for reward_id in _required(int(tier)):
			over += reward_id - 99 if reward_id >= 100 and reward_id <= 109 else 0
	for home: Dictionary in file.get("lanes", []):
		for spot: Dictionary in home["steps"]:
			var pay := int(spot.get("pay", 0))
			over -= pay - 99 if pay >= 100 and pay <= 109 else 0
	return maxi(over, 0)


## Whether this Toon has picked the gags that this playground trains.
func _line_chose(file: Dictionary) -> bool:
	for home: Dictionary in file["lanes"]:
		var steps: Array = home["steps"]
		for index in steps.size():
			if int((steps[index] as Dictionary).get("pay", 0)) == 400:
				return _line_at(String(home["id"])) > index
	return true


## The playground whose new taskline this Toon is on, or 0.
func line_hood() -> int:
	return int(_line_file().get("hood", 0))


## An old task that was still in the book paid out.
func _line_settle(paid: int) -> void:
	var file := _line_file()
	if file.is_empty():
		return
	# It was the last one of its playground, so the next taskline begins here.
	if _line_start():
		return
	if paid >= 100 and paid <= 109 and not _done.is_empty():
		line["laff"] = int(line.get("laff", 0)) + paid - 99
	_line_place(file)


## Skips every step whose prize the old tasks already paid. It stops at the first one that
## still has something to give, so no prize is lost.
func _line_place(file: Dictionary) -> void:
	# The old tasks never paid what a Cog HQ does.
	if (file["tiers"] as Array).is_empty():
		return
	var frames := 0
	for frame in 15:
		frames += 1 if track_progress & (1 << frame) != 0 else 0
	for home: Dictionary in file["lanes"]:
		var lane_id := String(home["id"])
		var steps: Array = home["steps"]
		var frame := 0
		for index in steps.size():
			var spot: Dictionary = steps[index]
			var pay := int(spot.get("pay", 0))
			frame += 1 if pay == 801 else 0
			if index < _line_at(lane_id):
				continue
			if not _line_had(home, index, frame <= frames):
				break
			if pay >= 100 and pay <= 109:
				line["laff"] = maxi(int(line.get("laff", 0)) - (pay - 99), 0)
			_line_put("at", lane_id, index + 1)
			(line.get("offered", {}) as Dictionary).erase(lane_id)
	_line_move_on(file)


func _line_had(home: Dictionary, index: int, filmed: bool) -> bool:
	var spot: Dictionary = (home["steps"] as Array)[index]
	var pay := int(spot.get("pay", 0))
	for old: Variant in spot.get("done_by", []):
		if _done.has(int(old)):
			return pay == 0 or pay == 400 or (pay >= 100 and pay <= 109) or _line_owned(pay)
	if spot.has("done_by") or pay == 400:
		return false
	# The film of the last playground's gags is still full until this one's are chosen.
	if (pay == 801 or pay == 900) and not _line_chose(home["file"]):
		return false
	if pay == 801:
		return filmed
	if pay >= 100 and pay <= 109:
		return int(line.get("laff", 0)) >= pay - 99
	if pay > 0:
		return _line_owned(pay)
	# Nothing but jellybeans here. It goes along with the prize that comes after it.
	return index + 1 < (home["steps"] as Array).size() and _line_had(home, index + 1, filmed)


## ~taskline. Puts a helper on one of their steps, from 1, and drops the task they had out.
func line_go(lane_id: String, number: int) -> bool:
	var home := _LINE.lane(lane_id)
	if home.is_empty() or number < 1 or number > (home["steps"] as Array).size() + 1:
		return false
	for entry in _active.duplicate():
		if String(_info(int(entry["id"])).get("lane", "")) == lane_id:
			_remove(int(entry["id"]))
	_line_put("at", lane_id, number - 1)
	(line.get("offered", {}) as Dictionary).erase(lane_id)
	save()
	return true


## ~taskline on and off. Off leaves the place in it alone.
func line_try(on: bool) -> void:
	line.erase("trying")
	if on:
		line.erase("off")
	else:
		line["off"] = true
	_line_start()
	save()


## Limits the old rewards already opened, now that the same rewards are worth more.
func limits_earned() -> Dictionary:
	var paid: Array[int] = reward_history.duplicate()
	for tier in mini(reward_tier, _LAST_TIER):
		# The new taskline hands these out itself, and not in the same places.
		if not _line_walked(tier):
			paid.append_array(_required(tier))
	var kept: Dictionary = line.get("limits", {})
	var found := {"carry": int(kept.get("carry", 0)), "beans": int(kept.get("beans", 0))}
	for reward_id in paid:
		found["carry"] = maxi(int(found["carry"]), _carry_limit(reward_id))
		found["beans"] = maxi(int(found["beans"]), _bean_limit(reward_id))
	return found
