extends Control

## Developer tools on the last Shticker Book page. Tools has the everyday magic
## words as switches and buttons. Tasks, Cogs, toons and gags can be looked up and
## changed in a form, and tasks and Cogs in their JSON too. Words runs any magic
## word, and Console shows what the game has been printing.
## Edits are saved on this machine and laid over the original records.

const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _DAY := preload("res://scenes/sky/day_cycle.gd")
const _INK := Color(0.16, 0.12, 0.3)
const TASKS := 0
const COGS := 1
const TOONS := 2
const GAGS := 3
const WORDS := 4
const TOOLS := 5
const CONSOLE := 6
const NAMES := 7
const OUTFITS := 8
const CATALOG := 9
const _SHOP := preload("res://scenes/shticker/dev_catalog.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _TRAITS := preload("res://scenes/pets/doodle_traits.gd")
const _DOODLE := preload("res://scenes/pets/doodle.gd")
const _PORTRAIT := preload("res://scenes/pets/doodle_portrait.gd")
const _TRICKS := preload("res://scenes/pets/doodle_trainer.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _WARDROBE := preload("res://scenes/shticker/dev_outfits.gd")
const _PARTS := preload("res://scenes/shticker/dev_parts.gd")
const _POSTER := preload("res://scenes/quests/quest_poster.gd")
const _REVIEW := preload("res://scenes/toons/name_review.gd")
const _LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _SECTIONS: PackedStringArray = ["Tasks", "Cogs", "Toons", "Gags", "Words", "Tools", "Console", "Names", "Outfits", "Catalog"]
const _ICONS: PackedStringArray = ["tasks", "cogs", "toons", "gags", "words", "tools", "console", "names", "outfits", "catalog"]
const _TINTS: Array[Color] = [
	Color(0.95, 0.68, 0.14), Color(0.52, 0.6, 0.74), Color(0.32, 0.76, 0.36), Color(0.94, 0.34, 0.3),
	Color(0.62, 0.42, 0.92), Color(1.0, 0.56, 0.18), Color(0.25, 0.62, 0.98),
	Color(0.95, 0.42, 0.68), Color(0.16, 0.74, 0.76),
	Color(0.88, 0.5, 0.28),
]
## Left to right along the top.
const _TAB_ORDER: Array[int] = [TOOLS, TASKS, COGS, TOONS, OUTFITS, CATALOG, GAGS, WORDS, NAMES, CONSOLE]
const _INTRO: PackedStringArray = [
	"Pick a task to change it, or press Take It to do it yourself.",
	"Pick a Cog, a street or the invasions to change them.",
	"Pick a toon to change its look, laff, gags and tasks.",
	"Pick a gag on the left, or click one in the chart.",
	"Pick a word, or type one, then press Run.",
	"These work on your toon and this place right away.",
	"Everything the game has printed, with the newest at the bottom.",
	"The Toon Council. Typed names wait here until you answer them.",
	"Every shirt, bottom and accessory there is. Click one to put it on your toon.",
	"Everything Clarabelle sells, and what she could sell. Pick one to change it.",
]
const _FIND: PackedStringArray = ["Find a task", "Find a Cog", "Find a toon", "Find a gag", "Find a word", "", "Find in the console", "", "", ""]
## Words that move the toon or show something the book would hide.
const _LEAVES: PackedStringArray = [
	"tp", "back", "reload", "oobe", "showzones", "showpaths", "win", "fireworks", "minigame", "factory",
	"boss", "suit", "setpos", "spawnbuilding", "district", "abortminigame", "skipgolf", "abortgolf",
]
const _SPEEDS: Array[float] = [0.25, 0.5, 1.0, 2.0, 4.0]
const _BEAN_STEPS: Array[int] = [100, 1000, 10000]
const _SPROCKET_STEPS: Array[int] = [10, 100, 1000]
const _FIELD_NAMES := {
	"first_name": ["First name", "The first part of the toon's name."],
	"last_name": ["Last name", "The rest of the toon's name."],
	"gender": ["Gender", "m or f."],
	"head": ["Head", "Three letters: the animal, then the head and muzzle sizes."],
	"torso": ["Body", "The body size, then s for shorts or d for a skirt."],
	"legs": ["Legs", "s, m or l."],
	"head_color": ["Head color", "A number from the toon color list."],
	"arm_color": ["Arm color", "A number from the toon color list."],
	"leg_color": ["Leg color", "A number from the toon color list."],
	"glove_hex": ["Main hex", "Six letters and numbers such as ff8800. It is used in place of the color above."],
	"glove_trim_hex": ["Trim hex", "Six letters and numbers such as ff8800. It is used in place of the color above."],
	"top_tex": ["Shirt", "Which shirt the toon has on."],
	"top_color": ["Shirt color", "A number from the clothing color list."],
	"bot_tex": ["Shorts or skirt", "Which shorts or skirt the toon has on."],
	"bot_color": ["Bottoms color", "A number from the clothing color list."],
	"hp": ["Laff now", "How much laff the toon has left."],
	"max_hp": ["Most laff", "The most laff the toon can have."],
	"carry": ["Gag pouch", "How many gags the toon can carry."],
	"name": ["Name", "The gag's name."],
	"min": ["Least damage", "What the gag does with no experience."],
	"max": ["Most damage", "What the gag does with the most experience."],
	"accuracy": ["Accuracy", "The chance to hit, out of 100."],
	"skill": ["Experience", "How much experience unlocks this gag."],
}
const _TOON_FIELDS: PackedStringArray = [
	"first_name", "last_name", "gender", "head", "torso", "legs",
	"head_color", "arm_color", "leg_color", "glove", "glove_color", "glove_hex", "glove_trim", "glove_trim_hex",
	"top_tex", "top_color", "bot_tex", "bot_color", "hp", "max_hp", "carry",
]
const _LOOKS: PackedStringArray = [
	"head", "torso", "legs", "head_color", "arm_color", "leg_color",
	"top_tex", "top_color", "bot_tex", "bot_color",
]
const _GAG_FIELDS: PackedStringArray = ["name", "min", "max", "accuracy", "skill"]
const _TASK_KINDS: PackedStringArray = [
	"cog", "trolley", "recover", "visit", "track", "friend", "phone",
	"building", "factory", "foreman", "mint", "supervisor", "skelecog",
	"gag", "vp", "cfo", "rescue", "cogpart", "revive", "cj", "ceo",
	"office", "course", "field", "v3", "laser", "waiter", "hall", "crd",
	"miniboss", "megaboss", "exp", "use",
	"catch", "race", "golf", "plant", "water", "flower",
	"trick", "doodle", "joke", "treat", "boat", "mazeflower", "geyser",
]
const _KIND_NAMES: PackedStringArray = [
	"Defeat cogs", "Ride the trolley", "Recover an item", "Visit someone",
	"Choose a gag track", "Make a friend", "Use the phone",
	"Defeat a cog building", "Go through a Sellbot Factory",
	"Defeat the Factory Foreman", "Go through a Cashbot Mint",
	"Defeat a Mint Supervisor", "Defeat Skelecogs", "Deliver gags",
	"Defeat the Vice President", "Defeat the Chief Financial Officer",
	"Rescue a toon", "Recover a cog suit part", "Defeat v2.0 cogs",
	"Defeat the Chief Justice", "Defeat the Chief Executive Officer",
	"Clear a Lawbot office", "Clear a Cog Golf Course",
	"Defeat a Field Office", "Defeat v3.0 cogs", "Defeat laser Skelecogs",
	"Defeat waiter cogs", "Clear a Protobot building", "Defeat the Chief Research Director",
	"Defeat any mini-boss", "Defeat any mega-boss", "Gain gag experience", "Use gags in battle",
	"Catch fish", "Finish kart races", "Finish rounds of MiniGolf",
	"Plant flowers or gag trees", "Water garden plants", "Pick flowers", "Do Doodle tricks", "Feed or scratch a Doodle",
	"Hear knock-knock jokes", "Pick up treasures", "Ride Donald's boat",
	"Ride the Daisy Gardens maze flower", "Ride the geyser in Chip 'n Dale's Park",
]
const _TASK_TEXT: PackedStringArray = [
	"headline", "caption", "speech", "holder_name", "turn_in",
]
const _TASK_NUMBER: PackedStringArray = [
	"goal", "hood", "zone", "npc", "from", "reward", "chance", "level",
	"floors", "mixed", "stars", "tier", "newbie", "laff",
]
## How high the plus goes for the numbers that have a top.
const _TASK_MOST := {
	"chance": 100, "level": _LEVELS.HIGH_TOP, "floors": 5, "mixed": _RULES.MAX_DEPTS, "stars": _RULES.MAX_STARS,
}
const _TASK_CHECK: PackedStringArray = ["show_count", "start", "same", "invasion"]
## Fields that stay on screen for every objective. The rest appear only
## for the objective that uses them. hood and zone appear when the place
## is one the location list does not know.
const _TASK_ALWAYS: PackedStringArray = [
	"key", "kind", "headline", "caption", "speech", "where", "goal",
	"reward", "reward_note", "laff", "npc", "from", "turn_in", "next", "tier",
	"show_count", "start", "same", "lines", "busy",
]
const _KIND_EXTRA := {
	"cog": ["cog", "dept", "level", "inside", "invasion"],
	"v3": ["dept", "level", "inside", "invasion"],
	"revive": ["dept", "level", "inside"],
	"laser": ["dept", "level", "inside", "invasion"],
	"waiter": ["dept", "level", "inside", "invasion"],
	"skelecog": ["dept", "level", "inside"],
	"recover": ["holder_type", "holder_name", "chance"],
	"building": ["track", "floors", "mixed"],
	"field": ["dept", "stars"],
	"gag": ["gag_track", "gag_level"],
	"exp": ["gag_track"],
	"use": ["gag_track"],
	"track": ["tracks"],
	"rescue": ["newbie"],
}
## The objectives that can be about any gag track.
const _ANY_TRACK: Array[String] = ["exp", "use"]
## Where a task can want its cogs beaten, and what that is called here.
const _INSIDE := {
	"": "Anywhere", "building": "Any cog building", "mixed": "A multi-department building", "field": "A Field Office",
	"facility": "Any cog HQ facility", "factory": "A Sellbot Factory", "mint": "A Cashbot Mint", "office": "A Lawbot Office",
	"course": "A Cog Golf Course", "hall": "A Protobot building",
}
const _OFFICE_DEPTS: PackedStringArray = ["Sellbot", "Cashbot", "Lawbot", "Bossbot", "Protobot"]
const _DEPT_CODES: PackedStringArray = ["", "c", "l", "m", "s", "p"]
const _DEPT_NAMES: PackedStringArray = ["any", "Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
## Poster wording used by the original tasks, and the hood or zone that
## makes that place count. apply false keeps a visit's building name from
## changing where the task is scored.
const _PLACES: Array[Dictionary] = [
	{"where": "Anywhere", "hood": 0, "zone": 0},
	{"where": "in The Playground", "apply": false},
	{"where": "In Toontown Central", "hood": 2000, "zone": 0},
	{"where": "On Silly Street", "hood": 0, "zone": 2100},
	{"where": "On Loopy Lane", "hood": 0, "zone": 2200},
	{"where": "On Punchline Place", "hood": 0, "zone": 2300},
	{"where": "In Donald's Dock", "hood": 1000, "zone": 0},
	{"where": "On Barnacle Boulevard", "hood": 0, "zone": 1100},
	{"where": "On Seaweed Street", "hood": 0, "zone": 1200},
	{"where": "On Lighthouse Lane", "hood": 0, "zone": 1300},
	{"where": "On Driftwood Drive", "hood": 0, "zone": 1400},
	{"where": "In The Brrrgh", "hood": 3000, "zone": 0},
	{"where": "On Walrus Way", "hood": 0, "zone": 3100},
	{"where": "On Sleet Street", "hood": 0, "zone": 3200},
	{"where": "On Polar Place", "hood": 0, "zone": 3300},
	{"where": "In Minnie's Melodyland", "hood": 4000, "zone": 0},
	{"where": "On Alto Avenue", "hood": 0, "zone": 4100},
	{"where": "On Baritone Boulevard", "hood": 0, "zone": 4200},
	{"where": "On Tenor Terrace", "hood": 0, "zone": 4300},
	{"where": "In Daisy Gardens", "hood": 5000, "zone": 0},
	{"where": "On Elm Street", "hood": 0, "zone": 5100},
	{"where": "On Maple Street", "hood": 0, "zone": 5200},
	{"where": "On Oak Street", "hood": 0, "zone": 5300},
	{"where": "In Donald's Dreamland", "hood": 9000, "zone": 0},
	{"where": "On Lullaby Lane", "hood": 0, "zone": 9100},
	{"where": "On Pajama Place", "hood": 0, "zone": 9200},
	{"where": "On Sleep Street", "hood": 0, "zone": 9300},
	{"where": "In Acorn Acres", "hood": 19000, "zone": 0},
	{"where": "On Hickory Hollow", "hood": 0, "zone": 19100},
	{"where": "On S'more Street", "hood": 0, "zone": 19200},
	{"where": "On Pancake Pass", "hood": 0, "zone": 19300},
	{"where": "In Funny Farm", "hood": 7000, "zone": 0},
	{"where": "On Barnyard Boulevard", "hood": 0, "zone": 7100},
	{"where": "On Haywire Highway", "hood": 0, "zone": 7200},
	{"where": "On Pitchfork Place", "hood": 0, "zone": 7300},
	{"where": "In Chip 'n Dale's Park", "hood": 6000, "zone": 0},
	{"where": "In Goofy Speedway", "hood": 8000, "zone": 0},
	{"where": "Under the Cabin", "hood": 0, "zone": 20300},
	{"where": "On Pipeline Pass", "hood": 0, "zone": 20100},
	{"where": "On Red Tape Row", "hood": 0, "zone": 20200},
	{"where": "In the Cog Nation city", "hood": 0, "zone": 20400},
	{"where": "In the Hideout", "hood": 20000, "zone": 0},
	{"where": "In Sellbot HQ", "hood": 11000, "zone": 0},
	{"where": "In the Oil Factory", "hood": 0, "zone": 11500},
	{"where": "In the Gear Factory", "hood": 0, "zone": 11600},
	{"where": "In the Wire Factory", "hood": 0, "zone": 11700},
	{"where": "In the Body Factory", "hood": 0, "zone": 11800},
	{"where": "In Cashbot HQ", "hood": 12000, "zone": 0},
	{"where": "In the Coin Mint", "hood": 12500, "zone": 0},
	{"where": "In the Dollar Mint", "hood": 12600, "zone": 0},
	{"where": "In the Bullion Mint", "hood": 12700, "zone": 0},
	{"where": "In the Gemstone Mint", "hood": 12800, "zone": 0},
	{"where": "In Lawbot HQ", "hood": 13000, "zone": 0},
	{"where": "In the Lawbot A Office", "hood": 0, "zone": 13300},
	{"where": "In the Lawbot B Office", "hood": 0, "zone": 13400},
	{"where": "In the Lawbot C Office", "hood": 0, "zone": 13500},
	{"where": "In the Lawbot D Office", "hood": 0, "zone": 13600},
	{"where": "In Protobot HQ", "hood": 14000, "zone": 0},
	{"where": "In Bossbot HQ", "hood": 10000, "zone": 0},
	{"where": "In the Front Two", "hood": 0, "zone": 10500},
	{"where": "In the Middle Four", "hood": 0, "zone": 10600},
	{"where": "In the Back Eight", "hood": 0, "zone": 10700},
	{"where": "In Side Six", "hood": 0, "zone": 10800},
]
const _TIPS := {
	"key": "Save stores the task under this number.",
	"kind": "What the toon has to do. This is the objective, such as defeating cogs, visiting an NPC, or clearing a factory.",
	"dept": "Which department counts, for cogs or for the Field Office. Any means every department.",
	"inside": "The sort of building the cogs have to be beaten in. A Field Office is not a cog building.",
	"where": "The place printed on the quest poster. Choosing a location also sets hood and zone, which decide where progress counts. A building name only changes the poster.",
	"headline": "The word at the top of the quest poster, such as WANTED, VISIT, or RECOVER.",
	"caption": "The short line on the poster, such as 4 Cogs or A Blackboard Eraser.",
	"speech": "The one line shown in the Shticker Book when the task has no longer speech.",
	"cog": "Which cog counts. Any cog means every cog.",
	"holder": "Who is carrying a recovered item. any, a cog code, a department letter, fish, or a cog level.",
	"holder_name": "The name in the recover line, such as The Cogs.",
	"holder_type": "One particular cog, every cog in a department, or a cog of at least this level.",
	"holder_cog": "The cog that drops the item. Any cog means every cog. Fish means a fish from a pond.",
	"holder_dept": "Every cog in this department can drop the item.",
	"holder_level": "Cogs of this level or higher can drop the item.",
	"track": "The department of the cog building. Any building means every department. Picking one clears Fewest departments, because a task can only ask for one or the other.",
	"turn_in": "Where the finished task is returned. hq is a Toon HQ. A number is that NPC's interior.",
	"goal": "How many times the objective must be finished.",
	"hood": "The playground or Cog HQ that counts. 0 means the hood is not the limit.",
	"zone": "The street, factory, mint, office, or golf course that counts. 0 lets hood decide. Both at 0 means anywhere.",
	"npc": "The NPC who gives or receives the task. 0 is a Toon HQ officer.",
	"from": "The NPC who is allowed to offer the task. 0 means any NPC for that tier.",
	"reward": "The number of the reward the game gives, such as 604 for jellybeans or 100 for laff. The poster says what it is.",
	"chance": "The percent chance that one defeat or catch recovers the item.",
	"level": "The minimum cog level that counts, up to 20. 0 means any level. Cogs of the four lowest ranks stop at level 10, and the rest reach 20.",
	"floors": "How many floors a cog building must have.",
	"mixed": "The fewest departments the building must have inside, from 2 to 5. It never matters which ones. 0 lets any building count.",
	"stars": "The fewest stars the Field Office must have, from 1 to 5. For cogs beaten inside one, it is the office they were in. 0 lets any Field Office count.",
	"tier": "Which task tier is allowed to offer this task.",
	"newbie": "The laff a helped toon must be at or under. 0 uses the usual limit for that place.",
	"laff": "Laff points given when the task is turned in.",
	"gag_track": "The gag track the task is about. Gaining experience and using gags can also count every track.",
	"gag_level": "The gag in that track.",
	"next": "The task handed out after this one. One number, or several separated by commas for a random choice.",
	"tracks": "The gag tracks a track-choice task lets the toon pick from.",
	"show_count": "The poster shows how far along the task is, such as 2 of 4.",
	"start": "A Toon HQ can offer this task at the start of its tier.",
	"same": "The toon must return to the same NPC who gave the task.",
	"invasion": "Only cogs beaten on a street or in a building while a cog invasion is on will count.",
	"lines": "What the NPC says when giving the task. Put one sentence on each line.",
	"busy": "What the NPC says before the task is finished. Put one sentence on each line.",
}
const _LABELS := {
	"key": "Task number",
	"kind": "What to do",
	"dept": "Department",
	"where": "Where it counts",
	"inside": "Beaten inside",
	"headline": "Title",
	"caption": "Line",
	"speech": "Book line",
	"cog": "Which cog",
	"holder": "Who has it",
	"holder_name": "Name on the poster",
	"holder_type": "Who drops it",
	"holder_cog": "Which cog has it",
	"holder_dept": "Which department",
	"holder_level": "Minimum cog level",
	"track": "Building department",
	"turn_in": "Turn in at",
	"goal": "How many",
	"hood": "Playground number",
	"zone": "Street number",
	"npc": "NPC number",
	"from": "Offered by",
	"reward": "Reward number",
	"chance": "Chance to find it",
	"level": "Minimum cog level",
	"floors": "Building floors",
	"mixed": "Fewest departments",
	"stars": "Fewest stars",
	"tier": "Task tier",
	"newbie": "Helped toon's laff",
	"laff": "Laff reward",
	"gag_track": "Gag track",
	"gag_level": "Which gag",
	"next": "Next task number",
	"tracks": "Tracks they can choose",
	"show_count": "Show progress, such as 2 of 4",
	"start": "Toon HQ can offer this first",
	"same": "Return to the same NPC",
	"invasion": "Only during an invasion",
	"lines": "When they give the task",
	"busy": "Before it is finished",
}
const _TASK := {
	"headline": "WANTED",
	"caption": "A Cog",
	"where": "Anywhere",
	"kind": "cog",
	"cog": "any",
	"goal": 1,
	"speech": "",
	"hood": 0,
	"zone": 0,
	"start": false,
	"from": 0,
	"npc": 0,
	"reward": 0,
	"next": 0,
}
const _COG := {
	"code": "",
	"name": "New Cog",
	"dept": "c",
	"body": "c",
	"type": 1,
	"scale": 1.0,
	"height": 5.0,
	"attacks": [],
}

## The pieces each tab is split into, so nothing needs much scrolling.
const _PIECES := {
	TASKS: ["Goal", "Poster", "Reward", "Speech"],
	COGS: ["Cog", "Attacks", "Streets", "Invasions"],
	TOONS: ["Look", "Colors", "Clothes", "Gloves", "Stats", "Gags", "Tasks", "Doodle"],
}
## Which piece of the Tasks tab a line is on. The rest are on Goal.
const _TASK_PIECE := {
	"headline": 1, "caption": 1, "speech": 1, "show_count": 1,
	"npc": 2, "from": 2, "turn_in": 2, "next": 2, "reward": 2, "reward_note": 2, "laff": 2, "tier": 2, "start": 2, "same": 2,
	"lines": 3, "busy": 3,
}
const _SPAWN_LINES: PackedStringArray = ["bossbot", "lawbot", "cashbot", "sellbot", "protobot"]
const _TRIPS := {
	2000: "Toontown Central", 1000: "Donald's Dock", 5000: "Daisy Gardens", 4000: "Minnie's Melodyland",
	3000: "The Brrrgh", 9000: "Donald's Dreamland", 19000: "Acorn Acres", 7000: "Funny Farm", 6000: "Chip 'n Dale's Park", 8000: "Goofy Speedway",
	11000: "Sellbot HQ", 12000: "Cashbot HQ", 13000: "Lawbot HQ", 10000: "Bossbot HQ", 14000: "Protobot HQ",
	17000: "Mini Golf",
}
const _TASK_ICONS := preload("res://scenes/quests/task_icons.gd")

const _TRY := {TASKS: "Take It", COGS: "Call It", TOONS: "Surprise Me", GAGS: "Get One"}

var _section := TOOLS
var _piece := {TASKS: 0, COGS: 0, TOONS: 0, GAGS: 0}
var _filter: OptionButton
var _badge: _PARTS.Badge
var _head_shot: _PARTS.HeadShot
var _mirror: _PARTS.Mirror
var _chart: _PARTS.Chart
var _poster: Control
## Everything as it was when it was opened, to tell when there is something to save.
var _clean := ""
## Clothes from the catalog, and fur of any color, that a new pick takes off.
var _dropped := {}
var _attacks_shown := 0
## The drawn controls that show what a line holds.
var _live: Array[Control] = []
var _tabs: Array[Control] = []
var _list: ItemList
var _key: LineEdit
var _body: TextEdit
var _task_scroll: ScrollContainer
var _task_rows: VBoxContainer
var _task_labels: Dictionary = {}
var _task_lines: Dictionary = {}
var _task_checks: Dictionary = {}
var _task_blocks: Dictionary = {}
var _task_field_rows: Dictionary = {}
var _kind_pick: OptionButton
var _dept_pick: OptionButton
var _where_pick: OptionButton
var _cog_pick: OptionButton
var _gag_track_pick: OptionButton
var _gag_level_pick: OptionButton
var _track_pick: OptionButton
var _inside_pick: OptionButton
var _holder_type_pick: OptionButton
var _holder_cog_pick: OptionButton
var _holder_dept_pick: OptionButton
var _holder_level: LineEdit
var _track_checks: Array[CheckButton] = []
var _next_edit: LineEdit
var _task_write := false
var _fields: Dictionary = {}
var _card: Control
var _find: LineEdit
## Every row of the open list, as [words, value]. The list shows the ones that match.
var _rows: Array[Array] = []
## The record that is open, so a list that fills again keeps its place.
var _picked: Variant = null
## Every button under the card, by name.
var _foot: Dictionary = {}
var _json_button: Control
var _copy_button: Control
var _json_open := false
var _word: LineEdit
var _tools: Control
var _names: Control
var _outfits: _WARDROBE
var _shop: _SHOP
var _portrait: _PORTRAIT
## The open toon's doodle as it is being changed, or empty without one.
var _pet: Dictionary = {}
var _log: RichTextLabel
var _errors_only := false
var _cog_choices: Array[Dictionary] = []
var _cog_at := 0
## The stars a Field Office made from Tools gets. 0 rolls them the way the Cogs do.
var _office_stars := 0
## The room of its minigame. 0 leaves it to the game.
var _office_room := 0
var _zones: Array[int] = []
var _zone_at := 1
## Which part of that place Go takes you to. 0 is the playground or courtyard.
var _area_at := 0
var _px := 14
var _status: Label
var _confirm := ""
var _page := Vector2.ZERO
var _task_id := 0
var _cog_code := ""
var _toon_slot := -1
var _gag_track := -1
var _gag_level := -1
var _cog_mode := 0
var _modes: Array[Control] = []
var _panel: ScrollContainer
var _panel_rows: VBoxContainer
var _panel_lines: Dictionary = {}
var _panel_groups: Dictionary = {}
var _cog_dept: _PARTS.Choices
var _attack_choice: _PARTS.Choices
var _attack_name: LineEdit
var _attack_heads: Array[LineEdit] = []
var _attack_cells: Dictionary = {}
var _attack_at := 0
## Says what the open attack does past the five levels in the table.
var _growth_note: Label
var _mix_level := 0
## Which part of the toon a color goes on.
var _paint_on := "all"
## Which color of the gloves the dots change.
var _glove_on := "glove_color"
var _reward_note: Label
var _attack_rows: Array = []
var _cog_write := false
var _spawn_zone := -1
var _has_book: CheckButton


func _ready() -> void:
	name = "Developer"
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	var title := Label.new()
	title.name = "Title"
	title.text = "Developer"
	title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(title)
	for index in _TAB_ORDER:
		var tab := _FORM.Tab.new(_SECTIONS[index], _TINTS[index])
		tab.picture = _FORM.icon(_ICONS[index])
		tab.pressed.connect(_pick_section.bind(index))
		add_child(tab)
		_tabs.append(tab)
	_card = Control.new()
	_card.mouse_filter = MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	add_child(_card)
	_find = LineEdit.new()
	_find.clear_button_enabled = true
	_find.text_changed.connect(_on_find)
	add_child(_find)
	_filter = OptionButton.new()
	_filter.focus_mode = Control.FOCUS_NONE
	_filter.fit_to_longest_item = false
	_filter.clip_text = true
	_filter.tooltip_text = "Show only some of the list."
	_filter.item_selected.connect(func(_index: int) -> void:
		_show_rows()
		_say("%d of %d shown." % [_list.item_count, _rows.size()])
	)
	add_child(_filter)
	_badge = _PARTS.Badge.new()
	add_child(_badge)
	_head_shot = _PARTS.HeadShot.new()
	add_child(_head_shot)
	_mirror = _PARTS.Mirror.new()
	add_child(_mirror)
	_portrait = _PORTRAIT.new()
	add_child(_portrait)
	_poster = _POSTER.new()
	_poster.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_poster)
	_list = ItemList.new()
	_list.focus_mode = Control.FOCUS_NONE
	_list.allow_reselect = true
	_list.item_selected.connect(_pick_row)
	add_child(_list)
	_body = TextEdit.new()
	_body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_body.text_changed.connect(_on_task_json)
	add_child(_body)
	_word = LineEdit.new()
	_word.placeholder_text = "~tp ttc"
	_word.text_submitted.connect(func(_text: String) -> void: _run_typed())
	add_child(_word)
	_json_button = _push("JSON", _FORM.BLUE, _toggle_json)
	_copy_button = _push("Copy", _FORM.GREY, _copy)
	_build_task_form()
	_key.text_changed.connect(func(_text: String) -> void: _touch())
	_foot["save"] = _push("Save", _FORM.GREEN, _on_save)
	_foot["run"] = _push("Run", _FORM.GREEN, _run_typed)
	_foot["undo"] = _push("Undo", _FORM.YELLOW, _on_undo)
	_foot["restore"] = _push("Restore", _FORM.YELLOW, _on_restore)
	_foot["copy"] = _push("Duplicate", _FORM.YELLOW, _on_duplicate)
	_foot["new"] = _push("New", _FORM.BLUE, _on_new)
	_foot["try"] = _push("Take It", _FORM.BLUE, _on_try)
	_foot["delete"] = _push("Delete", _FORM.RED, _on_delete)
	_foot["errors"] = _push("Errors Only", _FORM.YELLOW, _toggle_errors)
	_foot["copy_log"] = _push("Copy All", _FORM.YELLOW, _copy_log)
	_foot["clear"] = _push("Clear", _FORM.RED, _clear_log)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.clip_text = true
	_status.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_status)
	_build_dev_panel()
	_log = RichTextLabel.new()
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.focus_mode = Control.FOCUS_NONE
	add_child(_log)
	var console := _console()
	if console != null:
		console.connect("changed", _fill_console)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_on_tick)
	add_child(clock)


func _push(words: String, tint: Color, the_call: Callable) -> Control:
	var button := _FORM.Push.new(words, tint)
	button.pressed.connect(the_call)
	add_child(button)
	return button


func layout(page_size: Vector2) -> void:
	_page = page_size
	_px = maxi(int(page_size.y * 0.033), 12)
	_place()


## Puts everything the open section uses in its place.
func _place() -> void:
	if _page.y < 2.0 or _card == null:
		return
	var tint := _TINTS[_section]
	theme = _FORM.dress(tint, _px)
	var edge := _page.x * 0.018
	var wide := _page.x - edge * 2.0
	var tab_y := _page.y * 0.105
	var tab_h := _page.y * 0.118
	var gap := wide * 0.01
	var tab_w := (wide - gap * float(_tabs.size() + 1)) / float(_tabs.size())
	for index in _tabs.size():
		var tab := _tabs[index] as _FORM.Tab
		tab.put(Rect2(edge + gap + float(index) * (tab_w + gap), tab_y, tab_w, tab_h), _px)
		tab.choose(_TAB_ORDER[index] == _section)
	var buttons := _foot_buttons()
	var foot_h := _page.y * 0.078
	var foot_y := _page.y * 0.985 - foot_h
	var card_y := tab_y + tab_h - 3.0
	var card_end := _page.y * 0.985 if buttons.is_empty() else foot_y - _page.y * 0.014
	_card.position = Vector2(edge, card_y)
	_card.size = Vector2(wide, card_end - card_y)
	_card.queue_redraw()
	for id: String in _foot:
		(_foot[id] as Control).visible = buttons.has(id)
	var button_gap := wide * 0.012
	var button_w := minf((wide - button_gap * float(buttons.size() - 1)) / maxf(float(buttons.size()), 1.0), wide * 0.31)
	var row_w := button_w * float(buttons.size()) + button_gap * float(buttons.size() - 1)
	for index in buttons.size():
		(_foot[buttons[index]] as _FORM.Push).put(Rect2(edge + (wide - row_w) * 0.5 + float(index) * (button_w + button_gap), foot_y, button_w, foot_h), _px)
	# Two lines fit, for the longer answers.
	var strip_h := maxf(float(_px) * 2.7, _page.y * 0.08)
	_status.position = Vector2(edge + 8.0, card_end - strip_h - 8.0)
	_status.size = Vector2(wide - 16.0, strip_h)
	_status.add_theme_font_size_override("font_size", int(_px * 0.85) if _status.text.length() > 80 else _px)
	var room := Rect2(edge + 14.0, card_y + 14.0, wide - 28.0, _status.position.y - card_y - 21.0)
	var line_h := maxf(float(_px) * 1.75, _page.y * 0.055)
	var side_w := room.size.x * 0.345
	if _section == CONSOLE:
		_find.position = room.position
		_find.size = Vector2(room.size.x, line_h)
		_log.position = room.position + Vector2(0.0, line_h + 6.0)
		_log.size = room.size - Vector2(0.0, line_h + 6.0)
		return
	if _section == TOOLS:
		if _tools == null:
			return
		(_tools as _FORM.Sheet).put(room, _px, maxf(_page.y * 0.073, 25.0))
		return
	if _section == NAMES:
		if _names != null:
			(_names as _FORM.Sheet).put(room, _px, maxf(_page.y * 0.085, 28.0))
		return
	if _section == OUTFITS:
		if _outfits != null:
			_outfits.put(room, _px, line_h)
		return
	if _section == CATALOG:
		if _shop != null:
			_shop.put(room, _px, line_h)
		return
	var head_h := 0.0 if _section == TOONS else line_h + 6.0
	_find.position = room.position
	_find.size = Vector2(side_w * 0.5 - 2.0 if _filter.visible else side_w, line_h)
	_filter.position = room.position + Vector2(side_w * 0.5 + 2.0, 0.0)
	_filter.size = Vector2(side_w * 0.5 - 2.0, line_h)
	var badge_h := line_h * 2.7 if _badge.visible else 0.0
	_list.fixed_icon_size = Vector2i.ONE * int(_px * 1.15)
	_list.position = room.position + Vector2(0.0, head_h)
	_list.size = Vector2(side_w, room.size.y - head_h - badge_h)
	_badge.put(Rect2(room.position.x, room.end.y - badge_h + 5.0, side_w, maxf(badge_h - 5.0, 4.0)), _px)
	_place_editor(Rect2(room.position.x + side_w + 10.0, room.position.y, room.size.x - side_w - 10.0, room.size.y), line_h)


func _place_editor(room: Rect2, line_h: float) -> void:
	var top := room.position.y
	var below := Rect2(room.position + Vector2(0.0, line_h + 8.0), room.size - Vector2(0.0, line_h + 8.0))
	var record := _is_record()
	# The pieces of this tab, with the JSON at the end.
	var pieces: Array = _PIECES.get(_section, [])
	var tabs := pieces.size() + (1 if record else 0)
	var piece_w := (room.size.x - 4.0 * float(maxi(tabs - 1, 0))) / float(maxi(tabs, 1))
	# Eight names only fit when the long ones get more of the row.
	var letters := 0
	for words: String in pieces:
		letters += words.length() + 4
	var left := room.position.x
	for index in _modes.size():
		var mode := _modes[index] as _FORM.Push
		var mode_w := piece_w
		if _section == TOONS and index < pieces.size():
			mode_w = (room.size.x - 4.0 * float(pieces.size() - 1)) * float(String(pieces[index]).length() + 4) / float(letters)
		mode.put(Rect2(left, top, mode_w, line_h), _px)
		left += mode_w + 4.0
		var open := index == int(_piece.get(_section, 0)) and not _json_open
		mode.recolor(_FORM.YELLOW if open else _FORM.GREY.lightened(0.35))
		mode.mark(open)
	var json := _json_button as _FORM.Push
	json.put(Rect2(room.position.x + float(tabs - 1) * (piece_w + 4.0), top, piece_w, line_h), _px)
	json.recolor(_FORM.YELLOW if _json_open else _FORM.BLUE.lightened(0.3))
	json.mark(_json_open)
	(_copy_button as _FORM.Push).put(Rect2(room.end.x - room.size.x * 0.2 - 14.0, below.position.y + 6.0, room.size.x * 0.2, line_h), _px)
	var whole := room if tabs == 0 else below
	_word.position = room.position
	_word.size = Vector2(room.size.x, line_h)
	var body := below if _section == WORDS else whole
	_body.position = body.position
	_body.size = body.size
	# The poster and the toon stand beside the lines that change them.
	if _poster.visible:
		var wide := minf(whole.size.x * 0.46, whole.size.y * 230.0 / 180.0)
		_poster.position = Vector2(whole.end.x - wide, whole.position.y)
		_poster.call("layout", Vector2(wide, wide * 180.0 / 230.0))
		whole.size.x -= wide + 6.0
	elif _portrait.visible:
		var wide := whole.size.x * 0.27
		_portrait.position = Vector2(whole.end.x - wide, whole.position.y)
		_portrait.size = Vector2(wide, minf(whole.size.y, wide * 1.25))
		whole.size.x -= wide + 6.0
	elif _mirror.visible:
		var wide := whole.size.x * 0.27
		_mirror.put(Rect2(whole.end.x - wide, whole.position.y, wide, whole.size.y), _px, _TINTS[TOONS])
		whole.size.x -= wide + 6.0
	_task_scroll.position = whole.position
	_task_scroll.size = whole.size
	_panel.position = whole.position
	_panel.size = whole.size
	for rows: Node in [_task_rows, _panel_rows]:
		for row: Node in rows.get_children():
			_fit_row(row as Control, whole.size.x, line_h)


## Gives one line of a form its height, and its name and buttons their share of it.
func _fit_row(row: Control, wide: float, line_h: float) -> void:
	if row is _FORM.Row:
		(row as _FORM.Row).px = _px
		(row as _FORM.Row).tint = _TINTS[_section]
		row.custom_minimum_size = Vector2(0.0, line_h * 0.85)
		row.queue_redraw()
		return
	if row is _PARTS.Grid:
		(row as _PARTS.Grid).fit_line(_px, line_h, _TINTS[_section])
		return
	if not row is HBoxContainer:
		return
	for part: Node in row.get_children():
		var piece := part as Control
		if piece is _PARTS.Grid:
			(piece as _PARTS.Grid).fit_line(_px, line_h, _TINTS[_section])
		elif piece is _FORM.Push:
			(piece as _FORM.Push).px = _px
			piece.custom_minimum_size = Vector2(line_h if piece.size_flags_horizontal != Control.SIZE_EXPAND_FILL else 0.0, line_h)
			piece.queue_redraw()
		elif piece.has_meta("part"):
			piece.custom_minimum_size.x = wide * float(piece.get_meta("part"))
		elif piece is Label:
			piece.custom_minimum_size.x = wide * (0.42 if not _poster.visible else 0.3)


func _is_record() -> bool:
	return _section == TASKS or (_section == COGS and _cog_mode == 0)


func _foot_buttons() -> PackedStringArray:
	match _section:
		TASKS:
			return ["save", "undo", "restore", "copy", "new", "delete", "try"]
		COGS:
			if _cog_mode == 0:
				return ["save", "undo", "restore", "copy", "new", "delete", "try"]
			return ["save", "undo", "restore"]
		TOONS:
			return ["save", "undo", "new", "delete", "try"]
		GAGS:
			return ["save", "undo", "restore", "delete", "try"]
		WORDS:
			return ["run"]
		CONSOLE:
			return ["errors", "copy_log", "clear"]
	return []


func _draw_card() -> void:
	var tint := _TINTS[_section]
	var area := Rect2(Vector2.ZERO, _card.size)
	_ART.shape(_card, area.grow(-1.5), 14.0, tint.lightened(0.3), tint.darkened(0.05), _INK, 2.4)
	_ART.shape(_card, area.grow(-6.0), 10.0, Color.WHITE, _ART.PAPER.lerp(tint, 0.1))


## The strip at the bottom. Green is done, red wants another press, yellow needs a look.
func _say(words: String) -> void:
	_status.text = words
	# Two lines only fit in smaller words.
	_status.add_theme_font_size_override("font_size", int(_px * 0.85) if words.length() > 80 else _px)
	var tint := _FORM.YELLOW
	if words == _INTRO[_section]:
		tint = _TINTS[_section]
	elif words.begins_with("Press "):
		tint = _FORM.RED
	else:
		for done: String in ["Saved", "Made", "Restored", "Removed", "Cleared", "Copied", "New ", "Put back", "Put on"]:
			if words.begins_with(done):
				tint = _FORM.GREEN
	_status.add_theme_stylebox_override("normal", _BOX.make(tint.lightened(0.72), tint.lightened(0.55), tint.darkened(0.1), 2.0, 10.0, Vector2(12.0, 2.0), false))


## Showing the page again leaves a record that is being changed as it was.
func refresh() -> void:
	if _status.text == "":
		_show_section()
	elif _section == TOOLS:
		(_tools as _FORM.Sheet).paint()
	elif _section == CONSOLE:
		_fill_console()
	elif _section == NAMES:
		_build_names()
		_place()
	elif _section == OUTFITS:
		_outfits.paint()
	elif _section == CATALOG:
		_shop.paint()


# ---- The list and its search box ----

## `tags` are what the filter beside the search looks for.
func _add_row(words: String, value: Variant, picture: Texture2D = null, tags: Array = [], tint := Color.WHITE) -> void:
	_rows.append([words, value, picture, tags, tint])


## Fills the filter for the open list. Each choice is [words, tag].
func _set_filters(choices: Array) -> void:
	if _filter.has_meta("for") and _filter.get_meta("for") == choices:
		return
	_filter.set_meta("for", choices)
	_filter.clear()
	for choice: Array in choices:
		_filter.add_item(String(choice[0]))
		_filter.set_item_metadata(_filter.item_count - 1, choice[1])
	_filter.select(0)


func _show_rows() -> void:
	_list.clear()
	var wanted := _find.text.strip_edges()
	var only := str(_filter.get_item_metadata(_filter.selected)) if _filter.visible and _filter.selected > 0 else ""
	for row in _rows:
		if only != "" and not (row[3] as Array).has(only):
			continue
		if wanted != "" and not String(row[0]).containsn(wanted):
			continue
		_list.add_item(String(row[0]))
		var at := _list.item_count - 1
		_list.set_item_metadata(at, row[1])
		_list.set_item_tooltip(at, String(row[0]))
		if row[2] != null:
			_list.set_item_icon(at, row[2])
			_list.set_item_icon_modulate(at, row[4])
		if String(row[0]).ends_with("(deleted)") or String(row[0]).ends_with("(removed)"):
			_list.set_item_custom_fg_color(at, Color(0.7, 0.25, 0.25))
		if row[1] != null and row[1] == _picked:
			_list.select(at)
			_list.ensure_current_is_visible.call_deferred()


func _on_find(words: String) -> void:
	if _section == CONSOLE:
		_fill_console()
		return
	_show_rows()
	if words.strip_edges() != "":
		_say("%d of %d match." % [_list.item_count, _rows.size()])
	else:
		_say(_INTRO[_section])


# ---- The JSON and the buttons under the card ----

func _toggle_json() -> void:
	_json_open = not _json_open
	_show_parts()


func _copy() -> void:
	if _body.text.strip_edges() == "":
		_say("Pick something to copy first.")
		return
	DisplayServer.clipboard_set(_body.text)
	_say("Copied the JSON.")


## Opens the record again the way it was last saved.
func _on_undo() -> void:
	_confirm = ""
	_dropped = {}
	if _section == TASKS and _task_id > 0:
		_open_task(_task_id)
	elif _section == COGS and _cog_mode == 0 and _cog_code != "":
		_open_cog(_cog_code)
	elif _section == COGS and _cog_mode == 1 and _spawn_zone >= 0:
		_fill_spawn_form(_spawn_zone)
	elif _section == COGS and _cog_mode == 2:
		_fill_invasion_form(CogRules.invasion_form())
	elif _section == TOONS and _toon_slot >= 0:
		_show_toon(_toon_slot)
	elif _section == GAGS and _gag_track >= 0:
		_show_gag(_gag_track, _gag_level)
	else:
		_say("Pick something first.")
		return
	_say("Put back the way it was last saved.")


## Brings back what the game came with, even after a delete.
func _on_restore() -> void:
	_confirm = ""
	if _section == GAGS:
		if _gag_track < 0:
			_say("Pick a gag first.")
			return
		ToonLoadout.restore_gag(_gag_track, _gag_level)
		_fill_gags()
		_show_gag(_gag_track, _gag_level)
		_say("Restored the original gag.")
	elif _section == TASKS:
		if _task_id <= 0:
			_say("Pick a task first.")
		elif ToonTasks.restore_quest(_task_id):
			_fill_tasks()
			_open_task(_task_id)
			_say("Restored task %d to how the game came." % _task_id)
		else:
			_say("Task %d is one of yours, so there is no original." % _task_id)
	elif _section == COGS and _cog_mode > 0:
		if _cog_mode == 1 and _spawn_zone < 0:
			_say("Pick a street or Cog HQ first.")
			return
		if _cog_mode == 1:
			CogRules.clear_spawn(_spawn_zone)
			_fill_spawn_form(_spawn_zone)
		else:
			CogRules.clear_invasion()
			_fill_invasion_form(CogRules.invasion_form())
		ToonNet.share_dev("rules", CogRules.bundle())
		_say("Restored the Cogs here to how the game came." if _cog_mode == 1 else "Restored the invasions to how the game came.")
	elif _section == COGS:
		if _cog_code == "":
			_say("Pick a Cog first.")
		elif int(_piece[COGS]) == 1:
			CogRules.clear_attack(_cog_code)
			ToonNet.share_dev("rules", CogRules.bundle())
			_fill_cogs()
			_open_cog(_cog_code)
			_say("Restored the attacks %s came with." % _cog_code)
		elif CogCatalog.restore_cog(_cog_code):
			_fill_cogs()
			_open_cog(_cog_code)
			_say("Restored %s to how the game came. To put its attacks back too, press Restore on Attacks." % _cog_code)
		else:
			_say("%s is one of yours, so there is no original." % _cog_code)


func _on_duplicate() -> void:
	_confirm = ""
	if _body.text.strip_edges() == "":
		_say("Pick something to duplicate first.")
		return
	if _section == TASKS:
		var next := _next_task()
		_task_id = next
		_picked = null
		_key.text = str(next)
		_say("New task %d is a copy. Save stores it." % next)
		_clean = ""
		_show_badge()
		return
	var parsed: Variant = JSON.parse_string(_body.text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_say("A cog is a JSON object.")
		return
	var cog: Dictionary = parsed
	var taken := {}
	for row: Variant in CogCatalog.cog_rows():
		if row is Dictionary:
			taken[String((row as Dictionary).get("code", ""))] = true
	var code := String(cog.get("code", "cog")) + "2"
	while taken.has(code):
		code += "2"
	cog["code"] = code
	cog["name"] = String(cog.get("name", "Cog")) + " Copy"
	_cog_code = ""
	_picked = null
	_key.text = code
	_cog_write = true
	_body.text = JSON.stringify(cog, "\t")
	_cog_write = false
	_fill_cog_identity(cog)
	_clean = ""
	_say("New Cog %s is a copy. Save stores it." % code)


func _next_task() -> int:
	var ids := ToonTasks.quest_ids()
	return 1 if ids.is_empty() else ids[ids.size() - 1] + 1


func _open_task(quest_id: int) -> void:
	_task_id = quest_id
	_picked = quest_id
	_key.text = str(quest_id)
	var record := ToonTasks.quest_record(quest_id)
	_task_write = true
	_body.text = JSON.stringify(record, "\t") if not record.is_empty() else ""
	_task_write = false
	_fill_task_form(record)
	if record.is_empty():
		_say("Task %d is deleted. Restore brings it back." % quest_id)
	_keep_clean()


func _open_cog(code: String) -> void:
	_cog_code = code
	_picked = code
	_key.text = code
	var cog := {}
	for item: Variant in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			cog = item
			break
	_cog_write = true
	_body.text = JSON.stringify(cog, "\t") if not cog.is_empty() else ""
	_cog_write = false
	_fill_cog_form(cog)
	if cog.is_empty():
		_say("%s is deleted. Restore brings it back." % code)
	_keep_clean()


# ---- Tools ----

func _build_tools() -> void:
	var sheet := _FORM.Sheet.new(_TINTS[TOOLS])
	_tools = sheet
	add_child(sheet)
	sheet.pointed.connect(func(at: Control, over: bool) -> void:
		var hint := String(at.get("hint"))
		if over and hint != "":
			_say(hint)
	)
	for zone: int in MagicWords.places():
		_zones.append(zone)
	_zones.sort()
	for item: Variant in CogCatalog.cog_rows():
		if item is Dictionary:
			_cog_choices.append(item)
	_cog_choices.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.get("name", "")) < String(b.get("name", "")))
	sheet.head("Right Now")
	for which: String in ["metrics", "place"]:
		var row := _FORM.Row.new("", "")
		row.split = 1.0
		row.paint = _paint_stats.bind(row, which)
		sheet.add(row)
	sheet.head("Your Toon")
	_word_switch("Can't Be Hurt", "Cogs can't take any laff from you.", "~immortal", MagicWords.ignores_damage)
	_word_switch("One-Hit Gags", "Any gag that hits defeats the Cog.", "~instantkill", MagicWords.instant_kill)
	_word_switch("Extra Fast", "Makes your toon run much faster.", "~run", func() -> bool: return MagicWords.run_scale() > 1.0)
	_word_switch("Walk Through Walls", "Nothing blocks your toon.", "~noclip", MagicWords.noclip)
	_word_switch("Ghost", "You look see-through, and other players can't see you.", "~ghost", MagicWords.ghosting)
	_word_switch("Free Camera", "Flies the camera with WASD, and Q and E for down and up. Closes the book.", "~oobe", MagicWords.detached_camera)
	sheet.press_line("Fill Up", "Heals you, or fills the gags you own. Max also gives this toon everything there is. ~maxtoon all does it for the whole account, wardrobe too.", ["Heal", "Gags", "Max"], [_heal, _run_word.bind("~restock"), _ask_max])
	var beans: Array[Callable] = []
	var amounts: PackedStringArray = []
	for amount in _BEAN_STEPS:
		amounts.append("+%d" % amount)
		beans.append(_run_word.bind("~beans %d" % amount))
	sheet.press_line("Jellybeans", "Fills your jar first, then the bank, then the vault.", amounts, beans)
	var sprockets: Array[Callable] = []
	var bundles: PackedStringArray = []
	for amount in _SPROCKET_STEPS:
		bundles.append("+%d" % amount)
		sprockets.append(_run_word.bind("~sprockets %d" % amount))
	sheet.press_line("Sprockets", "What Field Offices pay. There is no limit on how many you can hold.", bundles, sprockets)
	var common: Array[Dictionary] = [{"word": "beans", "name": "Beans"}]
	for track: int in ToonLoadout.TRACK_COUNT:
		common.append({"word": ToonLoadout.TRACK_NAMES[track].to_lower(), "name": ToonLoadout.TRACK_NAMES[track]})
	_boost_line(sheet, "Boosts", "25% more jellybeans or gag experience for an hour of play. Two run at once, and the rest wait. Press again to add an hour.", common, 0.16)
	var suits: Array[Dictionary] = []
	for dept in _OFFICE_DEPTS:
		suits.append({"word": dept.to_lower(), "name": dept})
	_boost_line(sheet, "Suit Boosts", "25% faster promotions for that Cog suit, for an hour of play.", suits, 0.24)
	_boost_line(sheet, "Rare Boosts", "50% for every gag track or every suit. None takes away all of your boosts.", [{"word": "gags", "name": "All Gags"}, {"word": "promotion", "name": "All Suits"}, {"word": "off", "name": "None"}], 0.0)
	sheet.head("Bounties & Special ToonTasks")
	sheet.press_line("Bounty Badges", "What Bounties pay. They are for the Badge Shop at a Bounty Board.", ["+1", "+10", "+100"], [_run_word.bind("~badges 1"), _run_word.bind("~badges 10"), _run_word.bind("~badges 100")])
	sheet.press_line("Pick a Bounty", "Gives you one with any boss, even one you never met. ~bounty weekly critic rounds picks a certain one.", ["Daily", "Weekly", "Mega-Boss"], [_run_word.bind("~bounty daily"), _run_word.bind("~bounty weekly"), _run_word.bind("~bounty mega")])
	sheet.press_line("Win a Bounty", "Beats the one you have, so you can turn it in. Partly beats the weekly one without its challenge.", ["Daily", "Weekly", "Partly", "Mega"], [_run_word.bind("~bounty win daily"), _run_word.bind("~bounty win weekly"), _run_word.bind("~bounty part weekly"), _run_word.bind("~bounty win mega")])
	sheet.press_line("Empty a Bounty", "Takes it away, so you can pick another one.", ["Daily", "Weekly", "Mega-Boss"], [_run_word.bind("~bounty clear daily"), _run_word.bind("~bounty clear weekly"), _run_word.bind("~bounty clear mega")])
	sheet.press_line("ToonTask Resets", "Resets for your Daily and Weekly ToonTasks. 3 of each is the most.", ["+1", "Fill"], [_run_word.bind("~resets 1"), _run_word.bind("~resets 3")])
	sheet.press_line("Skip Ahead", "Your Daily and Weekly ToonTasks and Bounties think that a new day or week started.", ["New Day", "New Week"], [_run_word.bind("~newday"), _run_word.bind("~newweek")])
	sheet.head("Cheesy Effects")
	sheet.press_line("Size", "Changes how big the whole toon is. Each one lasts an hour, and pressing it again adds another.", ["Big", "Small", "Flat Front", "Flat Side"], [_run_word.bind("~effect 5"), _run_word.bind("~effect 6"), _run_word.bind("~effect 7"), _run_word.bind("~effect 8")])
	sheet.press_line("Head", "A different head for an hour. The pumpkin and the snowman come in a puff of dust.", ["Big", "Small", "Pumpkin", "Snowman"], [_run_word.bind("~effect 1"), _run_word.bind("~effect 2"), _run_word.bind("~effect 12"), _run_word.bind("~effect 14")])
	sheet.press_line("Legs", "Longer or shorter legs for an hour.", ["Big", "Small"], [_run_word.bind("~effect 3"), _run_word.bind("~effect 4")])
	sheet.press_line("Color", "Colors the toon for an hour. Big White is a big toon with no color.", ["No Color", "Green", "Big White", "Virtual"], [_run_word.bind("~effect 10"), _run_word.bind("~effect 15"), _run_word.bind("~effect 13"), _run_word.bind("~effect 16")])
	sheet.press_line("See-Through", "Invisible leaves only the clothes.", ["Transparent", "Invisible"], [_run_word.bind("~effect 9"), _run_word.bind("~effect 11")])
	sheet.press_line("Take It Off", "Puts the toon back to normal.", ["Normal"], [_run_word.bind("~effect off")])
	sheet.head("Travel")
	sheet.pick_line("Area", "The playground, Cog HQ or other place to travel to.", func() -> String:
		var words := String(MagicWords.places()[_zones[_zone_at]])
		return words.trim_prefix("the ").capitalize() if _zones[_zone_at] >= 16000 else words
	, func(by: int) -> void:
		_zone_at = posmod(_zone_at + by, _zones.size())
		_area_at = 0
		sheet.paint()
	)
	sheet.pick_line("Place", "The street or lobby there that Go takes you to.", func() -> String: return String(MagicWords.areas(_zones[_zone_at])[_area_at][0]), func(by: int) -> void: _area_at = posmod(_area_at + by, MagicWords.areas(_zones[_zone_at]).size()))
	sheet.press_line("Go There", "Go throws a hole to that place. Mark remembers this spot, and Back returns to it.", ["Go", "Mark", "Back"], [_go, _run_word.bind("~mark"), _run_word.bind("~back")])
	sheet.press_line("This Place", "Reload starts this place over. Win ends the battle you are in.", ["Reload", "Win Battle"], [_run_word.bind("~reload"), _run_word.bind("~win")])
	sheet.head("World")
	sheet.pick_line("Game Speed", "Slows everything down or speeds it up.", func() -> String: return "%s times" % String.num(Engine.time_scale, 2) if not is_equal_approx(Engine.time_scale, 1.0) else "Normal", func(by: int) -> void:
		var at := 2
		for index in _SPEEDS.size():
			if absf(_SPEEDS[index] - Engine.time_scale) < absf(_SPEEDS[at] - Engine.time_scale):
				at = index
		_run_word("~timescale %s" % str(_SPEEDS[clampi(at + by, 0, _SPEEDS.size() - 1)]))
	)
	sheet.pick_line("Time of Day", "Moves the sun. Needs Day and Night turned on in Options.", func() -> String:
		var hour := int(_DAY.clock_hour())
		if _DAY.clock_hour() < 0.0:
			return "Real Time"
		return "%d %s" % [12 if hour % 12 == 0 else hour % 12, "AM" if hour < 12 else "PM"]
	, func(by: int) -> void:
		# The real clock sits between 11 PM and midnight.
		var hour := posmod((int(_DAY.clock_hour()) if _DAY.clock_hour() >= 0.0 else 24) + by, 25)
		_run_word("~settime off" if hour == 24 else "~settime %d" % hour)
	)
	sheet.pick_line("Invasion Cog", "Which Cog invades when you press Start.", func() -> String: return String(_cog_choices[_cog_at].get("name", "")) if not _cog_choices.is_empty() else "None", func(by: int) -> void: _cog_at = posmod(_cog_at + by, maxi(_cog_choices.size(), 1)))
	sheet.press_line("Invasion", "Starts 1,000 of that Cog, or ends the invasion that is going.", ["Start", "Stop"], [_start_invasion, _run_word.bind("~invasion stop")])
	sheet.pick_line("Field Office Stars", "How many stars the next line's Field Office gets. Any rolls them the way the Cogs would on that street.", func() -> String: return _RULES.star_words(_office_stars) if _office_stars > 0 else "Any", func(by: int) -> void: _office_stars = posmod(_office_stars + by, _RULES.MAX_STARS + 1))
	sheet.pick_line("Field Office Room", "Which of the five rooms the next Field Office's minigame has. Any picks one, but never the same one twice in a row.", func() -> String: return "Room %d" % _office_room if _office_room > 0 else "Any", func(by: int) -> void: _office_room = posmod(_office_room + by, _RULES.LAYOUTS + 1))
	var offices: Array[Callable] = []
	for dept in _OFFICE_DEPTS:
		offices.append(_make_office.bind(dept.to_lower()))
	sheet.press_line("Field Office", "Turns the shop closest to you into that department's Field Office. Only works on a street. Closes the book.", _OFFICE_DEPTS, offices).split = 0.24
	sheet.press_line("Look at", "Street blocks show which parts of a street are drawn. Closes the book.", ["Street Blocks", "Cog Paths"], [_run_word.bind("~showzones"), _run_word.bind("~showpaths")])


func _boost_line(sheet: _FORM.Sheet, words: String, tip: String, boosts: Array[Dictionary], split: float) -> void:
	var names: PackedStringArray = []
	var actions: Array[Callable] = []
	for boost: Dictionary in boosts:
		names.append(String(boost["name"]))
		actions.append(_run_word.bind("~boost %s" % boost["word"]))
	var row := sheet.press_line(words, tip, names, actions)
	if split > 0.0:
		row.split = split


func _word_switch(words: String, tip: String, word: String, read: Callable) -> void:
	(_tools as _FORM.Sheet).switch_line(words, tip, read, func(_on: bool) -> void: _run_word(word), true)


func _paint_stats(row: Control, which: String) -> void:
	var line := row as _FORM.Row
	var words := ""
	if which == "metrics":
		words = "%d FPS     %d drawn at once     %d nodes     %d MB of pictures" % [
			int(Engine.get_frames_per_second()), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		]
	else:
		var scene := get_tree().current_scene
		words = ("%s     %s" % [scene.scene_file_path.get_file().get_basename().capitalize() if scene != null else "Nowhere", _HOLIDAYS.invasion_status()]).strip_edges()
	if line.caption != words:
		line.caption = words
		line.queue_redraw()


# ---- Names ----

## Built again after every answer, because the list of names changes.
func _build_names() -> void:
	if _names != null:
		_names.queue_free()
	var sheet := _FORM.Sheet.new(_TINTS[NAMES])
	_names = sheet
	add_child(sheet)
	sheet.pointed.connect(func(at: Control, over: bool) -> void:
		var hint := String(at.get("hint"))
		if over and hint != "":
			_say(hint)
	)
	sheet.head("Type-A-Name")
	sheet.switch_line("Review Typed Names", "On makes typed names wait here first. Off uses them right away.", _REVIEW.on, func(wanted: bool) -> void:
		_REVIEW.turn(wanted)
		_say("Typed names now wait for your answer." if wanted else "Typed names are used right away.")
	)
	sheet.head("Waiting for an Answer")
	var slots := _REVIEW.waiting()
	if slots.is_empty():
		sheet.add(_FORM.Row.new("No names are waiting.", "Names typed in Create-A-Toon show up here while the review is on."))
	for slot in slots:
		var toon := ToonRoster.get_slot(slot)
		sheet.press_line(toon.wish_name, "Playing as %s for now. The Toon hears your answer the next time it is picked on Pick a Toon." % toon.display_name(), ["Approve", "Reject"], [_answer_name.bind(slot, true), _answer_name.bind(slot, false)])
	var told := false
	for slot in ToonRoster.SLOT_COUNT:
		var toon := ToonRoster.get_slot(slot)
		if toon == null or toon.wish_state not in [_REVIEW.APPROVED, _REVIEW.REJECTED]:
			continue
		if not told:
			told = true
			sheet.head("Answered")
		var line := "%s: %s" % [toon.wish_name, "approved" if toon.wish_state == _REVIEW.APPROVED else "rejected"]
		sheet.press_line(line, "Undo puts this name back on the waiting list.", ["Undo"], [_unanswer_name.bind(slot)])


func _answer_name(slot: int, approved: bool) -> void:
	var wish := ToonRoster.get_slot(slot).wish_name
	_REVIEW.answer(slot, approved)
	_show_names_again()
	_say("%s was %s." % [wish, "approved" if approved else "rejected"])


func _unanswer_name(slot: int) -> void:
	_REVIEW.reopen(slot)
	_show_names_again()
	_say("%s is waiting again." % ToonRoster.get_slot(slot).wish_name)


func _show_names_again() -> void:
	# The button that was pressed is still finishing its click.
	_build_names.call_deferred()
	_place.call_deferred()


## Everything on screen that Save would keep, as one string.
func _signature() -> String:
	var parts := PackedStringArray([_key.text, _body.text, str(_dropped)])
	for edits: Dictionary in [_fields, _panel_lines]:
		for field: String in edits:
			parts.append((edits[field] as LineEdit).text)
	for row: Dictionary in _attack_rows:
		parts.append(_attack_words(row))
	parts.append(JSON.stringify(_pet))
	parts.append(str(_has_book != null and _has_book.button_pressed))
	return "|".join(parts)


func _keep_clean() -> void:
	_clean = _signature()
	_touch()


func _dirty() -> bool:
	if _section == CATALOG:
		return _shop != null and _shop.dirty()
	return _section < WORDS and _signature() != _clean


## Shows a change everywhere it can be seen: the pictures, the choices and Save.
func _touch() -> void:
	if _badge == null or _section >= WORDS:
		return
	for part in _live:
		part.queue_redraw()
	if _section == TOONS and _mirror.visible:
		_mirror.show_toon(_draft_style())
	if _section == TOONS and _portrait.visible and not _pet.is_empty():
		_portrait.show_pet(_pet["dna"])
	if _section == TASKS and _poster.visible:
		_show_poster()
	_show_badge()
	(_foot["save"] as _FORM.Push).recolor(_FORM.GREEN if _dirty() else _FORM.GREY)


## False, with a warning, when leaving would lose changes. Asking twice is a yes.
func _may_leave(for_what: String) -> bool:
	if not _dirty() or _confirm == "leave:" + for_what:
		return true
	_confirm = "leave:" + for_what
	_say("Press that again to leave without saving your changes.")
	return false


## The picture and the line about whatever is open.
func _show_badge() -> void:
	if not _badge.visible:
		return
	var tint := _TINTS[_section]
	if _section == TASKS:
		var parsed: Variant = JSON.parse_string(_body.text) if _body.text != "" else null
		if not parsed is Dictionary:
			_badge.show_it("No task open", "Pick one above, or press New.", _FORM.icon("tasks"), tint)
			return
		var task: Dictionary = parsed
		var prize := _reward_words(task)
		_reward_note.text = prize if prize != "" else "That number gives nothing the poster can show."
		_badge.show_it("Task %s" % _key.text, _task_blurb(task), _task_icon(task), tint)
		var mine := ToonTasks.live() != null and ToonTasks.live().active_ids().has(int(_key.text))
		(_foot["try"] as _FORM.Push).say("Finish It" if mine else "Take It")
	elif _section == COGS:
		var code := _line("code")
		_show_attack_names()
		if code == "":
			_badge.show_it("No Cog open", "Pick one above, or press New.", _FORM.icon("cogs"), tint)
			return
		var dept := String(_cog_dept.read.call())
		var head := _head_shot.of(code)
		var first := _first_level()
		_badge.show_it(_line("name"), "%s, levels %d to %d, %d attacks" % [_DEPT_NAMES[_DEPT_CODES.find(dept)], first, _top_level(), _attacks_shown], head if head != null else _PARTS.DEPT_ICONS.get(dept), _PARTS.DEPT_TINTS.get(dept, tint))
	elif _section == GAGS:
		if _gag_track < 0:
			_badge.show_it("No gag open", "Pick one above.", _FORM.icon("gags"), tint)
			return
		var edit := func(field: String) -> String: return (_fields[field] as LineEdit).text
		var does := "Heals" if _gag_track == ToonLoadout.TOON_UP else "Does"
		var off := bool(ToonLoadout.gag_record(_gag_track, _gag_level).get("off", false))
		var about := "Taken out of the game. Restore brings it back." if off else "%s, level %d. %s %s to %s." % [ToonLoadout.TRACK_NAMES[_gag_track], _gag_level + 1, does, edit.call("min"), edit.call("max")]
		_badge.show_it(edit.call("name"), about, BattleMenu.icon_for(_gag_track, _gag_level), ToonLoadout.TRACK_COLORS[_gag_track])


func _task_icon(task: Dictionary) -> Texture2D:
	var kind := String(task.get("kind", ""))
	if kind == "gag":
		return BattleMenu.icon_for(int(task.get("gag_track", 0)), int(task.get("gag_level", 0)))
	var picture := _TASK_ICONS.of(task)
	return picture if picture != null else _FORM.icon("tasks")


## The real poster, with the changes that are not saved yet.
func _show_poster() -> void:
	var parsed: Variant = JSON.parse_string(_body.text) if _body.text != "" else null
	var card: Dictionary = (parsed as Dictionary).duplicate() if parsed is Dictionary else {"headline": "WANTED", "caption": "Pick a task", "kind": "cog"}
	card["id"] = int(_key.text)
	card["goal"] = maxi(int(card.get("goal", 1)), 1)
	card["reward_line"] = _reward_words(card)
	_poster.call("show_task", card, true)
	_poster.call("layout", _poster.size)


## A reward is a number the game looks up. This is what it gives, in words.
func _reward_words(task: Dictionary) -> String:
	var journal := ToonTasks.live()
	if journal == null:
		journal = ToonTasks.for_selected()
	return journal._poster_reward(int(_key.text), int(task.get("reward", 0))) if journal != null else ""


## Tries out what is open, in the game.
func _on_try() -> void:
	if _section == TOONS:
		_surprise()
		return
	if _dirty():
		_say("Save it first, then try it.")
		return
	if _section == TASKS:
		var journal := ToonTasks.live()
		if _task_id <= 0 or journal == null:
			_say("Pick a task first." if _task_id <= 0 else "You can take a task once you are in the game.")
			return
		var mine := journal.active_ids()
		if mine.has(_task_id):
			_run_word("~quest finish %d" % _task_id)
			_show_badge()
			return
		# The Daily, Weekly and Just for Fun tasks have slots of their own.
		var held := journal.entries().size()
		var most := clampi(journal.quest_carry, 1, ToonTasks.SLOT_MAX)
		if held >= most and _confirm != "take":
			_confirm = "take"
			_say("Press Take It again to swap this in for your last task.")
			return
		_confirm = ""
		_run_word("~quest set %d %d" % [mini(held + 1, most), _task_id])
		_show_badge()
	elif _section == COGS:
		if _cog_code == "":
			_say("Pick a Cog first.")
			return
		_run_word("~suit %s" % _cog_code)
	elif _section == GAGS:
		if _gag_track < 0:
			_say("Pick a gag first.")
			return
		var toon := get_tree().current_scene.get_node_or_null("PlaygroundToon") if get_tree().current_scene != null else null
		var pouch: ToonLoadout = toon.call("battle_loadout") if toon != null and toon.has_method("battle_loadout") else ToonLoadout.for_selected()
		_say(pouch.grant_one(_gag_track, _gag_level) if pouch != null else "No gag pouch here.")


func _surprise() -> void:
	if _toon_slot < 0 or ToonRoster.get_slot(_toon_slot) == null:
		_say("Pick a toon first.")
		return
	var look := ToonStyle.random_body((_fields["gender"] as LineEdit).text)
	for field in _LOOKS:
		(_fields[field] as LineEdit).text = str(look.get(field))
	for part: String in ["head", "arm", "leg", "top", "bottom"]:
		_dropped[part] = true
	_fill_gloves(ToonStyle.fresh_gloves(0))
	_touch()
	_say("A new look! Save keeps it, and Undo puts the old one back.")


func _on_tick() -> void:
	if _section < WORDS and is_visible_in_tree():
		(_foot["save"] as _FORM.Push).recolor(_FORM.GREEN if _dirty() else _FORM.GREY)
	if _section == TOOLS and _tools != null and is_visible_in_tree():
		(_tools as _FORM.Sheet).paint()


func _heal() -> void:
	var loadout := ToonLoadout.for_selected()
	if loadout == null:
		_say("No toon to heal.")
		return
	_run_word("~hp %d" % loadout.max_hp)


## Max changes the toon for good, so it asks once.
func _ask_max() -> void:
	if _confirm != "max":
		_confirm = "max"
		_say("Press Max again to give this toon %d laff and every gag, suit and teleport. This can't be undone." % ToonLoadout.MAX_LAFF)
		return
	_confirm = ""
	_run_word("~max")


func _go() -> void:
	_run_word(String(MagicWords.areas(_zones[_zone_at])[_area_at][1]))


func _make_office(dept: String) -> void:
	var stars := " %d" % _office_stars if _office_stars > 0 else ""
	var room := " room %d" % _office_room if _office_room > 0 else ""
	_run_word("~spawnbuilding fieldoffice %s%s%s" % [dept, stars, room])


func _start_invasion() -> void:
	if _cog_choices.is_empty():
		_say("There are no Cogs to send.")
		return
	_run_word("~invasion start %s 1000" % String(_cog_choices[_cog_at].get("code", "f")))


# ---- Words ----

func _run_typed() -> void:
	var words := _word.text.strip_edges()
	if words == "" or words == "~":
		_say("Pick a word or type one first.")
		return
	_run_word(words if words.begins_with("~") else "~" + words)


## Runs a magic word and shows its answer here. A word that moves the toon closes the book.
func _run_word(words: String) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if _LEAVES.has(MagicWords.action_of(words)):
		var book: Node = get_parent()
		while book != null and not book.has_method("can_leave"):
			book = book.get_parent()
		if book != null:
			book.call("close")
	var answer := MagicWords.invoke(scene, words)
	var console := _console()
	if console != null:
		console.call("note", "%s  %s" % [words, answer])
	_say(answer)
	if _section == TOOLS:
		(_tools as _FORM.Sheet).paint()


# ---- Console ----

func _console() -> Node:
	return get_node_or_null("/root/DevConsole")


func _fill_console() -> void:
	if _section != CONSOLE or not is_visible_in_tree():
		return
	var console := _console()
	_log.clear()
	if console == null:
		return
	var rows: Array[Dictionary] = console.call("lines", _errors_only, _find.text.strip_edges())
	for row in rows:
		var bad := bool(row.get("bad", false))
		if bad:
			_log.push_color(Color(0.78, 0.13, 0.13))
		_log.add_text(String(row.get("text", "")))
		if bad:
			_log.pop()
		_log.newline()
	if rows.is_empty():
		_log.add_text("Nothing here.")


func _toggle_errors() -> void:
	_errors_only = not _errors_only
	(_foot["errors"] as _FORM.Push).say("Show All" if _errors_only else "Errors Only")
	_fill_console()


func _copy_log() -> void:
	DisplayServer.clipboard_set(_log.get_parsed_text())
	_say("Copied what is showing.")


func _clear_log() -> void:
	var console := _console()
	if console != null:
		console.call("clear_lines")
	_say("Cleared the console.")


# ---- The task form ----

func _build_task_form() -> void:
	_task_scroll = ScrollContainer.new()
	_task_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_task_scroll)
	_task_rows = VBoxContainer.new()
	_task_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task_rows.add_theme_constant_override("separation", 4)
	_task_scroll.add_child(_task_rows)
	_key = _task_line("key")
	_key.placeholder_text = "Task number"
	_kind_pick = _task_choice("kind")
	for index in _TASK_KINDS.size():
		_kind_pick.add_item(_KIND_NAMES[index])
		_kind_pick.set_item_metadata(index, _TASK_KINDS[index])
	_kind_pick.item_selected.connect(_on_kind_picked)
	_add_task_edit("headline")
	_add_task_edit("caption")
	_add_task_edit("speech")
	_where_pick = _task_choice("where")
	for index in _PLACES.size():
		_where_pick.add_item(String(_PLACES[index]["where"]))
		_where_pick.set_item_metadata(index, index)
	_where_pick.item_selected.connect(_on_where_picked)
	_add_task_edit("goal")
	(_task_lines["goal"] as LineEdit).placeholder_text = "1"
	_cog_pick = _task_choice("cog")
	_fill_cog_menu(_cog_pick, "Any cog", false)
	_cog_pick.item_selected.connect(_on_cog_picked)
	_dept_pick = _task_choice("dept")
	for index in _DEPT_CODES.size():
		_dept_pick.add_item("Any department" if index == 0 else _DEPT_NAMES[index])
		_dept_pick.set_item_metadata(index, _DEPT_CODES[index])
	_dept_pick.item_selected.connect(_on_dept_picked)
	_add_task_edit("level")
	(_task_lines["level"] as LineEdit).placeholder_text = "0 is any level"
	_inside_pick = _task_choice("inside")
	for code: String in _INSIDE:
		_inside_pick.add_item(String(_INSIDE[code]))
		_inside_pick.set_item_metadata(_inside_pick.item_count - 1, code)
	_inside_pick.item_selected.connect(_on_inside_picked)
	_holder_type_pick = _task_choice("holder_type")
	_holder_type_pick.add_item("One cog")
	_holder_type_pick.set_item_metadata(0, "type")
	_holder_type_pick.add_item("A whole department")
	_holder_type_pick.set_item_metadata(1, "track")
	_holder_type_pick.add_item("A cog level")
	_holder_type_pick.set_item_metadata(2, "level")
	_holder_type_pick.item_selected.connect(_on_holder_type_picked)
	_holder_cog_pick = _task_choice("holder_cog")
	_fill_cog_menu(_holder_cog_pick, "Any cog", true)
	_holder_cog_pick.item_selected.connect(_on_holder_cog_picked)
	_holder_dept_pick = _task_choice("holder_dept")
	for index in range(1, _DEPT_CODES.size()):
		_holder_dept_pick.add_item(_DEPT_NAMES[index])
		_holder_dept_pick.set_item_metadata(_holder_dept_pick.item_count - 1, _DEPT_CODES[index])
	_holder_dept_pick.item_selected.connect(_on_holder_dept_picked)
	_holder_level = _task_line("holder_level")
	_holder_level.placeholder_text = "3"
	_holder_level.text_changed.connect(_on_holder_level)
	_add_task_edit("holder_name")
	(_task_lines["holder_name"] as LineEdit).placeholder_text = "The Cogs"
	_add_task_edit("chance")
	(_task_lines["chance"] as LineEdit).placeholder_text = "100"
	_track_pick = _task_choice("track")
	_track_pick.add_item("Any building")
	_track_pick.set_item_metadata(0, "any")
	for index in range(1, _DEPT_CODES.size()):
		_track_pick.add_item(_DEPT_NAMES[index])
		_track_pick.set_item_metadata(_track_pick.item_count - 1, _DEPT_CODES[index])
	_track_pick.item_selected.connect(_on_track_picked)
	_add_task_edit("floors")
	(_task_lines["floors"] as LineEdit).placeholder_text = "1"
	_add_task_edit("mixed")
	(_task_lines["mixed"] as LineEdit).placeholder_text = "0 is any building"
	_add_task_edit("stars")
	(_task_lines["stars"] as LineEdit).placeholder_text = "0 is any number"
	_gag_track_pick = _task_choice("gag_track")
	_fill_gag_tracks(false)
	_gag_track_pick.item_selected.connect(_on_gag_track_picked)
	_gag_level_pick = _task_choice("gag_level")
	_fill_gag_levels(0)
	_gag_level_pick.item_selected.connect(_on_gag_level_picked)
	_add_track_checks()
	_add_task_edit("newbie")
	_add_task_edit("hood")
	_add_task_edit("zone")
	_add_task_edit("npc")
	(_task_lines["npc"] as LineEdit).placeholder_text = "0 is a Toon HQ officer"
	_add_task_edit("from")
	(_task_lines["from"] as LineEdit).placeholder_text = "0"
	_add_task_edit("turn_in")
	(_task_lines["turn_in"] as LineEdit).placeholder_text = "hq"
	_next_edit = _task_line("next")
	_next_edit.placeholder_text = "One number, or several"
	_next_edit.text_changed.connect(_on_task_next)
	_add_task_edit("reward")
	_reward_note = Label.new()
	_reward_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_task_rows.add_child(_reward_note)
	_task_field_rows["reward_note"] = _reward_note
	_add_task_edit("laff")
	_add_task_edit("tier")
	for field in _TASK_CHECK:
		var check := CheckButton.new()
		check.text = String(_LABELS.get(field, field))
		check.focus_mode = Control.FOCUS_NONE
		check.clip_text = true
		check.toggled.connect(_on_task_check.bind(field))
		_tip(check, field)
		_task_rows.add_child(check)
		_task_checks[field] = check
		_task_field_rows[field] = check
	for field in ["lines", "busy"]:
		var block := _task_block(field)
		block.text_changed.connect(_on_task_block.bind(field))
		_task_blocks[field] = block
	_apply_task_rows()


func _heading(text: String) -> Control:
	var row := _FORM.Row.new(text)
	row.heading = true
	return row


func _add_task_edit(field: String) -> void:
	var edit := _task_line(field)
	if _TASK_NUMBER.has(field):
		edit.text_changed.connect(_on_task_number.bind(field))
		if field in ["goal", "level", "chance", "floors", "mixed", "stars", "laff", "tier", "newbie"]:
			_add_knobs(edit, 5 if field == "chance" else 1, 0, int(_TASK_MOST.get(field, 100000)))
	else:
		edit.text_changed.connect(_on_task_text.bind(field))
	_task_lines[field] = edit


func _add_track_checks() -> void:
	var box := VBoxContainer.new()
	box.add_child(_task_caption("tracks"))
	for track in ToonLoadout.TRACK_COUNT:
		var check := CheckButton.new()
		check.text = ToonLoadout.TRACK_NAMES[track]
		check.focus_mode = Control.FOCUS_NONE
		check.clip_text = true
		check.toggled.connect(_on_track_choice.bind(track))
		box.add_child(check)
		_track_checks.append(check)
	_tip(box, "tracks")
	_task_rows.add_child(box)
	_task_field_rows["tracks"] = box


func _task_choice(title: String) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_child(_task_caption(title))
	var pick := OptionButton.new()
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.focus_mode = Control.FOCUS_NONE
	_tip(pick, title)
	row.add_child(pick)
	_task_rows.add_child(row)
	_task_field_rows[title] = row
	return pick


func _task_line(title: String) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_child(_task_caption(title))
	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 24)
	edit.add_theme_constant_override("minimum_character_width", 1)
	_tip(edit, title)
	row.add_child(edit)
	_task_rows.add_child(row)
	_task_field_rows[title] = row
	return edit


func _task_block(title: String) -> TextEdit:
	var row := HBoxContainer.new()
	row.add_child(_task_caption(title))
	var edit := TextEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 68)
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.placeholder_text = "One sentence on each line"
	_tip(edit, title)
	row.add_child(edit)
	_task_rows.add_child(row)
	_task_field_rows[title] = row
	return edit


func _task_caption(title: String) -> Label:
	var label := Label.new()
	label.text = String(_LABELS.get(title, title))
	label.custom_minimum_size = Vector2(172, 24)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	_tip(label, title)
	_task_labels[title] = label
	return label


func _tip(node: Control, field: String) -> void:
	var text := String(_TIPS.get(field, ""))
	if text.is_empty():
		return
	node.tooltip_text = text


func _pick_section(index: int) -> void:
	if index != _section and not _may_leave("tab %d" % index):
		return
	_dropped = {}
	_section = index
	_json_open = false
	_find.text = ""
	_show_section()


func _show_section() -> void:
	_confirm = ""
	_picked = null
	_rows.clear()
	_task_write = true
	_list.clear()
	_body.text = ""
	_key.text = ""
	_task_write = false
	if _section == TOOLS and _tools == null:
		_build_tools()
	if _section == NAMES:
		_build_names()
	if _section == OUTFITS and _outfits == null:
		_outfits = _WARDROBE.new(_TINTS[OUTFITS])
		_outfits.said.connect(_say)
		add_child(_outfits)
	if _section == CATALOG and _shop == null:
		_shop = _SHOP.new(_TINTS[CATALOG])
		_shop.said.connect(_say)
		add_child(_shop)
	_find.placeholder_text = _FIND[_section]
	if _section == COGS and _cog_mode > 0:
		_find.placeholder_text = "Find a place" if _cog_mode == 1 else "Find a kind"
	if _TRY.has(_section):
		(_foot["try"] as _FORM.Push).say(String(_TRY[_section]))
	(_foot["delete"] as _FORM.Push).say("Remove" if _section == GAGS else "Delete")
	_show_parts()
	match _section:
		TASKS:
			_task_id = 0
			if _cog_pick.item_count <= 1:
				_task_write = true
				_fill_cog_menu(_cog_pick, "Any cog", false)
				_fill_cog_menu(_holder_cog_pick, "Any cog", true)
				_task_write = false
			_fill_task_form({})
			_fill_tasks()
		COGS:
			_cog_code = ""
			_show_cog_mode()
		TOONS:
			_picked = ToonRoster.selected_index()
			_fill_toons()
			if ToonRoster.get_slot(ToonRoster.selected_index()) != null:
				_show_toon(ToonRoster.selected_index())
		GAGS:
			_fill_gags()
			_show_gag(maxi(_gag_track, 0), maxi(_gag_level, 0))
			_picked = _gag_track * 10 + _gag_level
			_show_rows()
		WORDS:
			_fill_words()
		TOOLS:
			(_tools as _FORM.Sheet).paint()
		NAMES:
			(_names as _FORM.Sheet).paint()
		CONSOLE:
			_fill_console()
	# A form with nothing in it says little, so the first of the list opens.
	if _section in [TASKS, COGS] and _picked == null and _list.item_count > 0 and not (_section == COGS and _cog_mode == 2):
		_keep_clean()
		_list.select(0)
		_pick_row(0)
	_say(_INTRO[_section])
	if _section == OUTFITS:
		_outfits.open()
	elif _section == CATALOG:
		_shop.open()
	_keep_clean()


## Shows the parts the open section uses.
func _show_parts() -> void:
	var record := _is_record()
	var json := record and _json_open
	var piece := int(_piece.get(_section, 0))
	_body.visible = json or _section == WORDS
	_body.editable = record
	_json_button.visible = record
	_copy_button.visible = json
	_copy_button.move_to_front()
	_badge.visible = record or _section == GAGS
	_filter.visible = record or _section == GAGS
	_poster.visible = _section == TASKS and piece == 1 and not json
	_mirror.visible = _section == TOONS and piece < 5
	_portrait.visible = _section == TOONS and piece == 7 and not _pet.is_empty()
	_task_scroll.visible = _section == TASKS and not json
	_panel.visible = (_section == COGS and not json) or _section == TOONS or _section == GAGS
	var pieces: Array = _PIECES.get(_section, [])
	for index in _modes.size():
		_modes[index].visible = index < pieces.size()
		if index < pieces.size():
			(_modes[index] as _FORM.Push).say(String(pieces[index]))
	_task_scroll.scroll_vertical = 0
	_panel.scroll_vertical = 0
	_word.visible = _section == WORDS
	_find.visible = _section != TOOLS and _section != NAMES and _section != TOONS and _section < OUTFITS
	if _names != null:
		_names.visible = _section == NAMES
	if _outfits != null:
		_outfits.visible = _section == OUTFITS
	if _shop != null:
		_shop.visible = _section == CATALOG
	_list.visible = _section <= WORDS
	_log.visible = _section == CONSOLE
	if _tools != null:
		_tools.visible = _section == TOOLS
	_apply_dev_groups()
	_apply_task_rows()
	_place()
	_touch()


func _fill_tasks() -> void:
	_rows.clear()
	var filters: Array = [["All", ""], ["Yours now", "mine"], ["Edited", "edited"]]
	for index in _TASK_KINDS.size():
		filters.append([_KIND_NAMES[index], _TASK_KINDS[index]])
	_set_filters(filters)
	var mine: Array[int] = ToonTasks.live().active_ids() if ToonTasks.live() != null else ([] as Array[int])
	for quest_id in ToonTasks.quest_ids():
		var info := ToonTasks.quest_record(quest_id)
		var caption := String(info.get("caption", ""))
		if caption.is_empty():
			caption = _kind_title(String(info.get("kind", "")))
		var edited := ToonTasks.quest_edited(quest_id)
		var tags: Array = [String(info.get("kind", "")), "edited" if edited else "", "mine" if mine.has(quest_id) else ""]
		_add_row("%d  %s%s" % [quest_id, caption, " (edited)" if edited else ""], quest_id, _task_icon(info), tags)
	for quest_id in ToonTasks.deleted_quests():
		_add_row("%d  (deleted)" % quest_id, quest_id, null, ["edited"])
	_show_rows()


func _fill_cogs() -> void:
	_rows.clear()
	var filters: Array = [["All", ""], ["Edited", "edited"]]
	for index in range(1, _DEPT_CODES.size()):
		filters.append([_DEPT_NAMES[index] + "s", _DEPT_CODES[index]])
	_set_filters(filters)
	var rows := CogCatalog.cog_rows()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("name", "")) < String(b.get("name", ""))
	)
	for item in rows:
		var cog: Dictionary = item
		var code := String(cog.get("code", ""))
		var edited := CogCatalog.cog_edited(code) or not CogRules.attack_for(code).is_empty()
		var dept := String(cog.get("dept", ""))
		_add_row("%s%s" % [String(cog.get("name", "")), " (edited)" if edited else ""], code, _PARTS.DEPT_ICONS.get(dept), [dept, "edited" if edited else ""], (_PARTS.DEPT_TINTS.get(dept, Color.WHITE) as Color).darkened(0.1))
	for cog in CogCatalog.deleted_cogs():
		_add_row("%s  %s (deleted)" % [String(cog.get("name", "")), String(cog.get("code", ""))], String(cog.get("code", "")), null, ["edited"])
	_show_rows()


func _fill_toons() -> void:
	_rows.clear()
	for index in ToonRoster.SLOT_COUNT:
		var style := ToonRoster.get_slot(index)
		var label := "Empty slot"
		if style != null:
			label = style.display_name()
		_add_row("%d  %s%s" % [index + 1, label, " (you)" if index == ToonRoster.selected_index() else ""], index)
	_show_rows()


func _fill_gags() -> void:
	_rows.clear()
	var filters: Array = [["All", ""], ["Edited", "edited"]]
	for track in ToonLoadout.TRACK_COUNT:
		filters.append([ToonLoadout.TRACK_NAMES[track], "track %d" % track])
	_set_filters(filters)
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LEVEL_COUNT:
			var record := ToonLoadout.gag_record(track, level)
			var mark := " (removed)" if bool(record.get("off", false)) else ""
			var edited := ToonLoadout.gag_edited(track, level)
			if mark == "" and edited:
				mark = " (edited)"
			_add_row(String(record.get("name", "")) + mark, track * 10 + level, BattleMenu.icon_for(track, level), ["track %d" % track, "edited" if edited else ""])
	_show_rows()


func _fill_words() -> void:
	_rows.clear()
	for item: Dictionary in MagicWords.directory():
		_add_row("~%s" % String(item.get("word", "")), String(item.get("word", "")))
	_show_rows()
	_word.text = ""
	_body.text = "Pick a word on the left to see what it does and how to use it."


func _show_word(word: String) -> void:
	for item: Dictionary in MagicWords.directory():
		if String(item.get("word", "")) != word:
			continue
		var usage := String(item.get("usage", ""))
		var names := PackedStringArray()
		for alias: String in item.get("aliases", []):
			names.append("~" + alias)
		_body.text = "%s\n\nUsage: %s\n\nCommand Alias(es): %s" % [String(item.get("about", "")), usage, "   ".join(names)]
		# The first example is ready to run or change.
		_word.text = usage.split(",")[0].split(" or ")[0].strip_edges() if usage.begins_with("~") else "~" + word
		_word.caret_column = _word.text.length()
		return


func _pick_row(index: int) -> void:
	var wanted: Variant = _list.get_item_metadata(index)
	if _dirty() and _section < WORDS and not (_section == COGS and _cog_mode == 2):
		if wanted == _picked:
			return
		if not _may_leave("row %s" % str(wanted)):
			_list.deselect_all()
			for at in _list.item_count:
				if _picked != null and _list.get_item_metadata(at) == _picked:
					_list.select(at)
			return
	_confirm = ""
	_dropped = {}
	_picked = wanted
	_say(_INTRO[_section])
	match _section:
		TASKS:
			_open_task(int(_picked))
		COGS:
			if _cog_mode == 0:
				_open_cog(String(_picked))
			elif _cog_mode == 1:
				_spawn_zone = int(_picked)
				_fill_spawn_form(_spawn_zone)
		TOONS:
			_show_toon(int(_picked))
		GAGS:
			var packed := int(_picked)
			@warning_ignore("integer_division")
			_show_gag(packed / 10, packed % 10)
		WORDS:
			_show_word(String(_picked))


func _show_toon(index: int) -> void:
	_toon_slot = index
	_pet = _KENNEL.of_slot(index)
	_show_parts()
	var style := ToonRoster.get_slot(index)
	if style == null:
		for field in _TOON_FIELDS:
			(_fields[field] as LineEdit).text = ""
		_fill_account(-1)
		_keep_clean()
		return
	(_fields["first_name"] as LineEdit).text = style.first_name
	(_fields["last_name"] as LineEdit).text = style.last_name
	(_fields["gender"] as LineEdit).text = style.gender
	(_fields["head"] as LineEdit).text = style.head
	(_fields["torso"] as LineEdit).text = style.torso
	(_fields["legs"] as LineEdit).text = style.legs
	(_fields["head_color"] as LineEdit).text = str(style.head_color)
	(_fields["arm_color"] as LineEdit).text = str(style.arm_color)
	(_fields["leg_color"] as LineEdit).text = str(style.leg_color)
	# The wardrobe wins over the look, so those are the gloves the toon really has on.
	_fill_gloves(CatalogCloset.gloves(str(style.av_id)) if style.av_id > 0 else style.gloves())
	(_fields["top_tex"] as LineEdit).text = str(style.top_tex)
	(_fields["top_color"] as LineEdit).text = str(style.top_color)
	(_fields["bot_tex"] as LineEdit).text = str(style.bot_tex)
	(_fields["bot_color"] as LineEdit).text = str(style.bot_color)
	var loadout := ToonLoadout.for_slot(index)
	(_fields["hp"] as LineEdit).text = str(loadout.hp)
	(_fields["max_hp"] as LineEdit).text = str(loadout.max_hp)
	(_fields["carry"] as LineEdit).text = str(loadout.max_carry)
	_fill_account(index)
	_fill_pet()
	_keep_clean()


func _show_gag(track: int, level: int) -> void:
	_gag_track = track
	_gag_level = level
	var record := ToonLoadout.gag_record(track, level)
	for field in _GAG_FIELDS:
		(_fields[field] as LineEdit).text = str(record.get(field, ""))
	_chart.track = track
	_chart.level = level
	_chart.fit_line(_chart.px, _chart._line, _TINTS[GAGS])
	_keep_clean()


func _on_save() -> void:
	if _section == 0:
		_save_task()
	elif _section == 1:
		if _cog_mode == 1:
			_save_spawn()
		elif _cog_mode == 2:
			_save_invasion()
		else:
			_save_cog()
	elif _section == 2:
		_save_toon()
	elif _section == 3:
		_save_gag(false)


func _on_delete() -> void:
	if _section == 0:
		_delete_task()
	elif _section == 1:
		if _cog_mode == 0:
			_delete_cog()
		else:
			_say("Switch to Cog to delete one.")
	elif _section == 2:
		_delete_toon()
	elif _section == 3:
		_save_gag(true)


func _on_new() -> void:
	_confirm = ""
	if _section == 0:
		var next := _next_task()
		_task_id = next
		_picked = null
		_key.text = str(next)
		_task_write = true
		_body.text = JSON.stringify(_TASK, "\t")
		_task_write = false
		_fill_task_form(_TASK)
		_clean = ""
		_touch()
		_say("New task %d. Save stores it." % next)
	elif _section == 1:
		if _cog_mode != 0:
			_say("Change the form, then Save.")
			return
		_cog_code = ""
		_key.text = ""
		_body.text = JSON.stringify(_COG, "\t")
		_fill_cog_form(_COG)
		_clean = ""
		_touch()
		_say("New cog. Set its code, then Save.")
	elif _section == 2:
		_new_toon()


func _save_task() -> void:
	if not _key.text.is_valid_int():
		_say("The task number has to be a whole number.")
		return
	var parsed: Variant = JSON.parse_string(_body.text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_say("A task is a JSON object, with its fields in quotes.")
		return
	var quest_id := int(_key.text)
	var error := ToonTasks.store_quest(quest_id, parsed)
	if not error.is_empty():
		_say(error)
		return
	_task_id = quest_id
	_picked = quest_id
	_fill_tasks()
	_keep_clean()
	_say("Saved task %d." % quest_id)


func _delete_task() -> void:
	if not _key.text.is_valid_int():
		_say("Pick a task to delete.")
		return
	var quest_id := int(_key.text)
	if _confirm != "task:%d" % quest_id:
		_confirm = "task:%d" % quest_id
		_say("Press Delete again to remove task %d." % quest_id)
		return
	ToonTasks.remove_quest(quest_id)
	_confirm = ""
	_picked = quest_id
	_fill_tasks()
	_open_task(quest_id)
	_say("Removed task %d. Restore brings back one the game came with." % quest_id)


func _on_task_json() -> void:
	if _task_write or _cog_write:
		return
	var parsed: Variant = JSON.parse_string(_body.text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	if _section == 0:
		_fill_task_form(parsed)
	elif _section == 1 and _cog_mode == 0:
		_fill_cog_identity(parsed)


func _fill_task_form(record: Dictionary) -> void:
	_task_write = true
	_select_option(_kind_pick, _shown(record.get("kind", "cog")), true)
	_select_option(_dept_pick, _shown(record.get("dept", "")), true)
	var cog_code := _shown(record.get("cog", "any"))
	if cog_code.is_empty():
		cog_code = "any"
	_select_option(_cog_pick, cog_code, true)
	var building := _shown(record.get("track", "any"))
	if building.is_empty():
		building = "any"
	_select_option(_track_pick, building, true)
	_select_option(_inside_pick, _shown(record.get("inside", "")), true)
	_show_where(_shown(record.get("where", "")))
	_show_holder(record)
	_show_gags(record)
	_show_track_checks(record)
	for field in _task_lines.keys():
		var edit: LineEdit = _task_lines[field]
		if _TASK_NUMBER.has(String(field)) and not record.has(field):
			edit.text = ""
		else:
			edit.text = _shown(record.get(field, ""))
	_next_edit.text = _joined(record.get("next", ""))
	for field in _task_checks.keys():
		var check: CheckButton = _task_checks[field]
		check.button_pressed = bool(record.get(field, false))
	for field in _task_blocks.keys():
		var block: TextEdit = _task_blocks[field]
		block.text = _lined(record.get(field, []))
	_task_write = false
	_apply_task_rows()
	_refresh_summary(record)


func _shown(value: Variant) -> String:
	if value is int:
		return str(value)
	if value is float:
		var number := float(value)
		if is_equal_approx(number, snappedf(number, 1.0)):
			return str(int(number))
		return str(number)
	return str(value)


func _select_option(pick: OptionButton, wanted: String, by_meta: bool) -> void:
	for index in pick.item_count:
		var found := ""
		if by_meta:
			found = str(pick.get_item_metadata(index))
		else:
			found = pick.get_item_text(index)
		if found == wanted:
			pick.select(index)
			return
	var shown := wanted if wanted != "" else "any"
	pick.add_item(shown)
	var last := pick.item_count - 1
	pick.set_item_metadata(last, wanted)
	pick.select(last)


func _joined(value: Variant) -> String:
	if value is Array:
		var parts := PackedStringArray()
		for item in value as Array:
			# JSON reads every number back with a point in it.
			parts.append(str(int(item)) if item is float and is_equal_approx(item, roundf(item)) else str(item))
		return ", ".join(parts)
	return _shown(value)


func _lined(value: Variant) -> String:
	if value is Array:
		var parts := PackedStringArray()
		for item in value as Array:
			parts.append(_shown(item))
		return "\n".join(parts)
	return ""


func _on_kind_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	_write_task("kind", String(_kind_pick.get_item_metadata(index)), false)
	var parsed: Variant = JSON.parse_string(_body.text)
	if typeof(parsed) == TYPE_DICTIONARY:
		_task_write = true
		_show_gags(parsed)
		_task_write = false
	_apply_task_rows()


func _on_dept_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var code := String(_dept_pick.get_item_metadata(index))
	if code.is_empty():
		_write_task("dept", "", true)
		return
	_write_task("dept", code, false)


func _on_inside_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var code := String(_inside_pick.get_item_metadata(index))
	_write_task("inside", code, code.is_empty())
	# Only a Field Office has stars to ask for.
	if code != "field":
		_task_write = true
		(_task_lines["stars"] as LineEdit).text = ""
		_task_write = false
		_write_task("stars", 0, true)
	_apply_task_rows()


func _on_cog_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var code := String(_cog_pick.get_item_metadata(index))
	_write_task("cog", "any" if code.is_empty() else code, false)


func _on_track_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var code := String(_track_pick.get_item_metadata(index))
	_write_task("track", "any" if code.is_empty() else code, false)
	# A task asks for a department or for a number of them, never both.
	if code != "any" and code != "":
		_task_write = true
		(_task_lines["mixed"] as LineEdit).text = ""
		_task_write = false
		_write_task("mixed", 0, true)


func _on_gag_track_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var track := int(_gag_track_pick.get_item_metadata(index))
	if track < 0:
		_write_task("gag_track", track, true)
		return
	var current := -1
	var levels := true
	var parsed: Variant = JSON.parse_string(_body.text)
	if typeof(parsed) == TYPE_DICTIONARY:
		current = int((parsed as Dictionary).get("gag_track", -1))
		levels = String((parsed as Dictionary).get("kind", "")) not in _ANY_TRACK
	_write_task("gag_track", track, false)
	# These are about a whole track, so there is no gag to pick.
	if current == track or not levels:
		return
	_task_write = true
	_fill_gag_levels(track)
	if _gag_level_pick.item_count > 0:
		_gag_level_pick.select(0)
	_task_write = false
	_write_task("gag_level", 0, false)


func _on_gag_level_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	_write_task("gag_level", int(_gag_level_pick.get_item_metadata(index)), false)


func _on_holder_type_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var mode := String(_holder_type_pick.get_item_metadata(index))
	var current := "type"
	var parsed: Variant = JSON.parse_string(_body.text)
	if typeof(parsed) == TYPE_DICTIONARY:
		current = String((parsed as Dictionary).get("holder_type", "type"))
		if current.is_empty():
			current = "type"
	if current == mode:
		_apply_task_rows()
		return
	var holder := "any"
	if mode == "track":
		holder = "c"
	elif mode == "level":
		holder = "1"
	_write_fields({"holder": holder, "holder_type": mode})
	_task_write = true
	if mode == "track":
		_select_option(_holder_dept_pick, holder, true)
	elif mode == "level":
		_holder_level.text = holder
	else:
		_select_option(_holder_cog_pick, holder, true)
	_task_write = false
	_apply_task_rows()


func _on_holder_cog_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var code := String(_holder_cog_pick.get_item_metadata(index))
	_write_fields({
		"holder": "any" if code.is_empty() else code,
		"holder_type": "type",
	})


func _on_holder_dept_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	_write_fields({
		"holder": String(_holder_dept_pick.get_item_metadata(index)),
		"holder_type": "track",
	})


func _on_holder_level(text: String) -> void:
	var clean := text.strip_edges()
	if not clean.is_valid_int():
		return
	_write_fields({"holder": clean, "holder_type": "level"})


func _on_track_choice(_on: bool, _index: int) -> void:
	if _task_write or _section != 0:
		return
	var ids: Array = []
	for track in _track_checks.size():
		if _track_checks[track].button_pressed:
			ids.append(track)
	if ids.is_empty():
		_write_task("tracks", "", true)
		return
	_write_task("tracks", ids, false)


func _show_where(text: String) -> void:
	while _where_pick.item_count > _PLACES.size():
		_where_pick.remove_item(_PLACES.size())
	if text.is_empty():
		_where_pick.selected = -1
		return
	for index in _PLACES.size():
		if String(_PLACES[index]["where"]) == text:
			_where_pick.select(index)
			return
	_where_pick.add_item(text)
	_where_pick.set_item_metadata(_where_pick.item_count - 1, -1)
	_where_pick.select(_where_pick.item_count - 1)


func _on_where_picked(index: int) -> void:
	if _task_write or _section != 0:
		return
	var where := _where_pick.get_item_text(index)
	var place_index := int(_where_pick.get_item_metadata(index))
	if place_index < 0 or place_index >= _PLACES.size():
		_write_task("where", where, false)
		_apply_task_rows()
		return
	var place: Dictionary = _PLACES[place_index]
	if not bool(place.get("apply", true)):
		_write_task("where", where, false)
		_apply_task_rows()
		return
	_task_write = true
	(_task_lines["hood"] as LineEdit).text = str(int(place["hood"]))
	(_task_lines["zone"] as LineEdit).text = str(int(place["zone"]))
	_task_write = false
	_write_fields({
		"where": String(place["where"]),
		"hood": int(place["hood"]),
		"zone": int(place["zone"]),
	})
	_apply_task_rows()


func _on_task_text(text: String, field: String) -> void:
	_write_task(field, text, false)


func _on_task_number(text: String, field: String) -> void:
	var clean := text.strip_edges()
	if clean.is_empty():
		_write_task(field, "", true)
		return
	if not clean.is_valid_int():
		return
	_write_task(field, int(clean), false)
	if field == "mixed" and int(clean) > 0 and not _task_write:
		_task_write = true
		_select_option(_track_pick, "any", true)
		_task_write = false
		_write_task("track", "any", false)


func _on_task_next(text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_empty():
		_write_task("next", "", true)
		return
	var pieces := clean.split(",")
	if pieces.size() == 1 and pieces[0].strip_edges().is_valid_int():
		_write_task("next", int(pieces[0]), false)
		return
	var ids: Array = []
	for piece in pieces:
		var bit := piece.strip_edges()
		if bit.is_valid_int():
			ids.append(int(bit))
	_write_task("next", ids, false)


func _on_task_check(on: bool, field: String) -> void:
	_write_task(field, on, false)


func _on_task_block(field: String) -> void:
	var block: TextEdit = _task_blocks[field]
	var rows: Array = []
	for line in block.text.split("\n"):
		if not String(line).strip_edges().is_empty():
			rows.append(String(line))
	if rows.is_empty():
		_write_task(field, "", true)
		return
	_write_task(field, rows, false)


func _write_task(field: String, value: Variant, drop: bool) -> void:
	if _task_write or _section != 0:
		return
	var parsed: Variant = JSON.parse_string(_body.text)
	var record: Dictionary = {}
	if typeof(parsed) == TYPE_DICTIONARY:
		record = parsed as Dictionary
	elif not _body.text.strip_edges().is_empty():
		_say("The JSON is not an object, so the form cannot update it.")
		return
	if drop:
		record.erase(field)
	else:
		record[field] = value
	_task_write = true
	_body.text = JSON.stringify(record, "\t")
	_task_write = false
	_refresh_summary(record)


func _write_fields(changes: Dictionary) -> void:
	if _task_write or _section != 0:
		return
	var parsed: Variant = JSON.parse_string(_body.text)
	var record: Dictionary = {}
	if typeof(parsed) == TYPE_DICTIONARY:
		record = parsed as Dictionary
	elif not _body.text.strip_edges().is_empty():
		_say("The JSON is not an object, so the form cannot update it.")
		return
	for field in changes.keys():
		record[field] = changes[field]
	_task_write = true
	_body.text = JSON.stringify(record, "\t")
	_task_write = false
	_refresh_summary(record)


func _fill_cog_menu(pick: OptionButton, any_label: String, fish: bool) -> void:
	pick.clear()
	pick.add_item(any_label)
	pick.set_item_metadata(0, "any")
	if fish:
		pick.add_item("Fish")
		pick.set_item_metadata(1, "fish")
	var named: Array = []
	for item in CogCatalog.cog_rows():
		if item is Dictionary:
			named.append(item)
	named.sort_custom(func(a, b) -> bool:
		return String((a as Dictionary).get("name", "")).nocasecmp_to(String((b as Dictionary).get("name", ""))) < 0
	)
	for item in named:
		var cog: Dictionary = item
		var code := String(cog.get("code", ""))
		if code.is_empty():
			continue
		pick.add_item(String(cog.get("name", code)))
		pick.set_item_metadata(pick.item_count - 1, code)


func _fill_gag_levels(track: int) -> void:
	_gag_level_pick.clear()
	if track < 0 or track >= ToonLoadout.GAG_NAMES.size():
		track = 0
	var names: Array = ToonLoadout.GAG_NAMES[track]
	for level in names.size():
		_gag_level_pick.add_item(String(names[level]))
		_gag_level_pick.set_item_metadata(level, level)


func _show_holder(record: Dictionary) -> void:
	var mode := String(record.get("holder_type", "type"))
	if mode.is_empty():
		mode = "type"
	_select_option(_holder_type_pick, mode, true)
	var holder := _shown(record.get("holder", "any"))
	if holder.is_empty():
		holder = "any"
	if mode == "track":
		_select_option(_holder_dept_pick, holder, true)
	elif mode == "level":
		_holder_level.text = holder
	else:
		_select_option(_holder_cog_pick, holder, true)


## Only some tasks can be about any track at all.
func _fill_gag_tracks(any: bool) -> void:
	_gag_track_pick.clear()
	if any:
		_gag_track_pick.add_item("Any gag track")
		_gag_track_pick.set_item_metadata(0, -1)
	for track in ToonLoadout.TRACK_COUNT:
		_gag_track_pick.add_item(ToonLoadout.TRACK_NAMES[track])
		_gag_track_pick.set_item_metadata(_gag_track_pick.item_count - 1, track)


func _show_gags(record: Dictionary) -> void:
	var any := String(record.get("kind", "")) in _ANY_TRACK
	_fill_gag_tracks(any)
	var track := int(record.get("gag_track", -1 if any else 0))
	_select_option(_gag_track_pick, str(track), true)
	_fill_gag_levels(track)
	_select_option(_gag_level_pick, str(int(record.get("gag_level", 0))), true)


func _show_track_checks(record: Dictionary) -> void:
	var chosen: Variant = record.get("tracks", [])
	for track in _track_checks.size():
		var on := false
		if chosen is Array:
			for item in chosen as Array:
				if str(item).is_valid_int() and int(item) == track:
					on = true
					break
		elif str(chosen).is_valid_int():
			on = int(chosen) == track
		_track_checks[track].button_pressed = on


func _apply_task_rows() -> void:
	var kind := "cog"
	if _kind_pick.selected >= 0:
		kind = String(_kind_pick.get_item_metadata(_kind_pick.selected))
	var extra: Array = _KIND_EXTRA.get(kind, [])
	var custom := _where_is_custom()
	var holder_row := _holder_row()
	var piece := int(_piece[TASKS])
	for field in _task_field_rows.keys():
		var row: Control = _task_field_rows[field]
		var the_name := String(field)
		if int(_TASK_PIECE.get(the_name, 0)) != piece:
			row.visible = false
		elif the_name == "hood" or the_name == "zone":
			row.visible = custom
		elif the_name == "holder_cog" or the_name == "holder_dept" or the_name == "holder_level":
			row.visible = kind == "recover" and the_name == holder_row
		elif the_name == "stars" and extra.has("inside"):
			row.visible = _inside_pick.selected >= 0 and String(_inside_pick.get_item_metadata(_inside_pick.selected)) == "field"
		elif _TASK_ALWAYS.has(the_name):
			row.visible = true
		else:
			row.visible = extra.has(the_name)


func _where_is_custom() -> bool:
	var index := _where_pick.selected
	if index < 0:
		return true
	var place_index := int(_where_pick.get_item_metadata(index))
	return place_index < 0 or place_index >= _PLACES.size()


func _holder_row() -> String:
	var mode := "type"
	if _holder_type_pick.selected >= 0:
		mode = String(_holder_type_pick.get_item_metadata(_holder_type_pick.selected))
	if mode == "track":
		return "holder_dept"
	if mode == "level":
		return "holder_level"
	return "holder_cog"


func _kind_title(kind: String) -> String:
	var index := _TASK_KINDS.find(kind)
	if index >= 0:
		return _KIND_NAMES[index]
	if kind.is_empty():
		return "Task"
	return kind


func _refresh_summary(_record: Dictionary) -> void:
	_touch()


func _task_blurb(record: Dictionary) -> String:
	var words := _kind_title(String(record.get("kind", "cog")))
	var goal := int(record.get("goal", 1))
	if goal > 1:
		words += ", %d times" % goal
	var where := String(record.get("where", "")).strip_edges()
	return "%s. %s." % [words, where if where != "" else "Anywhere"]


func _build_dev_panel() -> void:
	for index in 8:
		_modes.append(_push("", _FORM.YELLOW, _pick_piece.bind(index)))
	_panel = ScrollContainer.new()
	_panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_panel)
	_panel_rows = VBoxContainer.new()
	_panel_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_rows.add_theme_constant_override("separation", 4)
	_panel.add_child(_panel_rows)
	_build_toon_panel()
	_build_pet_panel()
	_build_gag_panel()
	_build_cog_panel()


func _build_toon_panel() -> void:
	for field: String in ["first_name", "last_name"]:
		_fields[field] = _field_line("look", field)
	for field: String in _LOOKS + PackedStringArray(["gender"]):
		_fields[field] = _hold("look " + field)
	_choices("look", "Gender", "", ["Boy", "Girl"], ["m", "f"], _toon_part.bind("gender"), _set_toon_part.bind("gender"))
	var animals := PackedStringArray()
	for code in ToonStyle.SPECIES:
		animals.append(String(ToonStyle.SPECIES_NAME[code]))
	_choices("look", "Animal", "", animals, Array(ToonStyle.SPECIES), func() -> String: return _toon_part("head").left(1), _pick_animal, 5)
	_choices("look", "Snout", "The length of the snout or bill.", ["Short", "Long"], ["s", "l"], func() -> String: return _toon_part("head").substr(1, 1), _pick_head.bind(1))
	_choices("look", "Ears", "The length of the ears.", ["Short", "Long"], ["s", "l"], func() -> String: return _toon_part("head").substr(2, 1), _pick_head.bind(2))
	_choices("look", "Body", "How long the body is.", ToonStyle.SIZE_NAME, Array(ToonStyle.SIZES),
		func() -> String: return _toon_part("torso").left(1),
		func(code: String) -> void: _set_toon_part(code + _toon_part("torso").substr(1), "torso"))
	_choices("look", "Legs", "How long the legs are.", ToonStyle.SIZE_NAME, Array(ToonStyle.SIZES), _toon_part.bind("legs"), _set_toon_part.bind("legs"))
	_choices("paint", "Color the", "What the colors below go on.", ["All", "Head", "Arms", "Legs"], ["all", "head", "arm", "leg"],
		func() -> String: return _paint_on,
		func(part: String) -> void:
			_paint_on = part
			_touch())
	_dots("paint", "Color", ToonStyle.FUR, _paint_now, _pick_paint)
	_choices("clothes", "Shirt", "None is lit while the toon wears one from the catalog.", ToonStyle.SHIRTS.slice(0, 3), [0, 1, 2],
		func() -> int: return -1 if _from_catalog("top") else mini(int(_toon_part("top_tex")), 2),
		func(which: int) -> void:
			_dropped["top"] = true
			_set_toon_part(which, "top_tex"))
	_dots("clothes", "Shirt color", ToonStyle.CLOTHES, func() -> int: return int(_toon_part("top_color")) if _toon_part("top_color") != "" else -1, _set_toon_part.bind("top_color"))
	_choices("clothes", "Bottoms", "None is lit while the toon wears one from the catalog.", ["Plain Shorts", "Cuffed Shorts", "Belted Shorts", "Skirt"], ["0", "1", "2", "d"], _bottom_now, _pick_bottom, 2)
	_dots("clothes", "Their color", ToonStyle.CLOTHES, func() -> int: return int(_toon_part("bot_color")) if _toon_part("bot_color") != "" else -1, _set_toon_part.bind("bot_color"))
	_build_glove_panel()
	_panel_head("stats", "Laff and Pouch")
	for field: String in ["hp", "max_hp", "carry"]:
		_fields[field] = _field_line("stats", field)
		_add_knobs(_fields[field], 5, 0 if field == "hp" else 1, ToonLoadout.MAX_CARRY if field == "carry" else 9999)
	_panel_head("stats", "Jellybeans")
	for row: Array in [
		["pouch", "In the jar", "Jellybeans this toon is carrying.", 50],
		["limit", "Jar size", "How many jellybeans the jar can hold.", 50],
		["bank", "In the bank", "Jellybeans in the bank.", 500],
		["vault", "In the vault", "Jellybeans in the bean vault.", 500],
		["vault_tier", "Vault size", "Which bean vault this toon owns. 0 is the smallest.", 1],
	]:
		_add_knobs(_panel_line("stats", row[0], row[1], row[2], "text"), int(row[3]), 0, 99999999)
	_panel_note("pouch", "Click a gag to add one, and right-click to take one away. A gray gag is not owned yet. The number on the right is experience.")
	for track in ToonLoadout.TRACK_COUNT:
		var gag := ToonLoadout.TRACK_NAMES[track]
		_hold("%s gags" % gag)
		_hold("%s owned" % gag)
		var edit := _panel_line("pouch", "%s exp" % gag, gag, "Experience in %s. More of it unlocks the next gag." % gag, "text")
		edit.size_flags_horizontal = Control.SIZE_FILL
		edit.set_meta("part", 0.15)
		var row := edit.get_parent()
		(row.get_child(0) as Control).set_meta("part", 0.17)
		var pocket := _PARTS.Pocket.new(track, _gag_now.bind(track), _set_gag_now.bind(track))
		row.add_child(pocket)
		row.move_child(pocket, 1)
		_live.append(pocket)
	_push_row("pouch", [["Unlock Every Gag", _FORM.GREEN, _own_gags], ["Empty the Pouch", _FORM.YELLOW, _empty_gags]])
	var slots := PackedStringArray()
	for count in range(ToonTasks.SLOT_START, ToonTasks.SLOT_MAX + 1):
		slots.append(str(count))
	_choices("journal", "Task slots", "How many tasks this toon can carry at once.", slots, Array(slots), _line.bind("quest_carry"), _put_line.bind("quest_carry"))
	_hold("quest_carry")
	_panel_line("journal", "active", "Tasks now", "Each task as its number, a colon, then progress. Example: 101:0, 120:2", "text")
	_panel_line("journal", "done", "Finished tasks", "The numbers of the tasks this toon has finished.", "text")
	var tracks: PackedStringArray = ["None Yet"]
	var numbers: Array = ["-1"]
	for track in ToonLoadout.TRACK_COUNT:
		tracks.append(ToonLoadout.TRACK_NAMES[track])
		numbers.append(str(track))
	_hold("track_id")
	_choices("journal", "Training", "The gag track this toon chose to train.", tracks, numbers, _line.bind("track_id"), _put_line.bind("track_id"), 4)
	_add_knobs(_panel_line("journal", "reward_tier", "Reward tier", "How far this toon is through the task rewards.", "text"), 1, 0, 100)
	_add_knobs(_panel_line("journal", "clothing_tickets", "Clothing tickets", "How many clothing tickets the toon has.", "text"), 1, 0, 9999)
	_hold("teleport")
	var trips := _choices("journal", "Teleports to", "Where this toon can teleport.", PackedStringArray(_TRIPS.values()), _TRIPS.keys(),
		func() -> Array: return _ints(_line("teleport")), _flip_number.bind("teleport"), 3)
	trips.many = true
	var book_row := HBoxContainer.new()
	_has_book = CheckButton.new()
	_has_book.text = "Has the Shticker Book"
	_has_book.focus_mode = Control.FOCUS_NONE
	_has_book.tooltip_text = "Whether HQ Harry has given this toon the book."
	_has_book.toggled.connect(func(_on: bool) -> void: _touch())
	book_row.add_child(_has_book)
	_panel_rows.add_child(book_row)
	_keep("journal", book_row)


func _build_glove_panel() -> void:
	for field: String in ["glove", "glove_color", "glove_trim"]:
		_fields[field] = _hold("look " + field)
	_choices("gloves", "Color the", "What the colors below go on. Classic gloves have no trim.", ["Main", "Trim"], ["glove_color", "glove_trim"],
		func() -> String: return _glove_on,
		func(field: String) -> void:
			_glove_on = field
			_touch())
	_dots("gloves", "Color", ToonStyle.FUR, _glove_paint_now, _pick_glove_paint)
	for field: String in ["glove_hex", "glove_trim_hex"]:
		_fields[field] = _field_line("gloves", field)
		(_fields[field] as LineEdit).max_length = 7
		(_fields[field] as LineEdit).placeholder_text = "ff8800"
	_push_row("gloves", [["The Colors They Come In", _FORM.YELLOW, func() -> void: _pick_gloves(_toon_part("glove"))]])
	var names: PackedStringArray = ["Classic"]
	var designs: Array = [""]
	for row: Dictionary in _GLOVE_BOOK.all():
		names.append(String(row["name"]))
		designs.append(String(row["design"]))
	_choices("gloves", "Pair", "Every pair there is. This toon does not have to own it.", names, designs, _toon_part.bind("glove"), _pick_gloves, 3)


## Puts gloves in the lines of the page, the way ToonStyle.gloves() gives them.
func _fill_gloves(worn: Dictionary) -> void:
	(_fields["glove"] as LineEdit).text = String(_GLOVE_BOOK.by_id(int(worn["id"])).get("design", ""))
	(_fields["glove_color"] as LineEdit).text = str(int(worn["main"]))
	(_fields["glove_hex"] as LineEdit).text = String(worn["main_hex"])
	(_fields["glove_trim"] as LineEdit).text = str(int(worn["trim"]))
	(_fields["glove_trim_hex"] as LineEdit).text = String(worn["trim_hex"])


## The gloves in the lines of the page.
func _gloves_now() -> Dictionary:
	return {
		"id": int(_GLOVE_BOOK.by_design(_toon_part("glove")).get("id", 0)),
		"main": int(_toon_part("glove_color")), "main_hex": _toon_part("glove_hex"),
		"trim": int(_toon_part("glove_trim")), "trim_hex": _toon_part("glove_trim_hex"),
	}


## Another pair starts in the colors it comes in.
func _pick_gloves(design: String) -> void:
	if ToonRoster.get_slot(_toon_slot) == null:
		_say("Pick a toon first, or press New.")
		return
	_fill_gloves(ToonStyle.fresh_gloves(int(_GLOVE_BOOK.by_design(design).get("id", 0))))
	_touch()


func _glove_paint_now() -> int:
	var hex := "glove_hex" if _glove_on == "glove_color" else "glove_trim_hex"
	if _toon_part(hex).strip_edges() != "" or _toon_part(_glove_on) == "" or (_glove_on == "glove_trim" and _toon_part("glove") == ""):
		return -1
	return int(_toon_part(_glove_on))


func _pick_glove_paint(color: int) -> void:
	if _glove_on == "glove_trim" and _toon_part("glove") == "":
		_say("Classic gloves have no trim.")
		return
	if bool(_GLOVE_BOOK.by_design(_toon_part("glove")).get("fixed", false)):
		_say("This pair only comes in its own colors.")
		return
	(_fields["glove_hex" if _glove_on == "glove_color" else "glove_trim_hex"] as LineEdit).text = ""
	_set_toon_part(color, _glove_on)


# ---- Doodles ----

func _build_pet_panel() -> void:
	_panel_note("no doodle", "This toon has no doodle yet.")
	_push_row("no doodle", [["Give a Doodle", _FORM.GREEN, _new_pet]])
	var called := _panel_line("doodle", "pet name", "Name", "What the doodle is called.", "text")
	called.max_length = 24
	called.text_changed.connect(func(words: String) -> void:
		if not _pet.is_empty():
			_pet["name"] = words
			_touch()
	)
	_choices("doodle", "Gender", "Changes the eyes.", ["Boy", "Girl"], [1, 0], _gene.bind(8), _set_gene.bind(8))
	var looks := _DOODLE.catalog()
	_choices("doodle", "Body", "The pattern on the body.", ["Dots", "Stripes", "Tiger", "Tummy", "Turtle", "Giraffe", "Leopard"], range(7), _gene.bind(4), _set_gene.bind(4), 3)
	_choices("doodle", "Head", "", ["None", "Feathers"], [-1, 0], _gene.bind(0), _set_gene.bind(0))
	_choices("doodle", "Ears", "", ["None", "Horns", "Antennae", "Dog", "Cat", "Rabbit"], range(-1, 5), _gene.bind(1), _set_gene.bind(1), 3)
	_choices("doodle", "Nose", "", ["None", "Clown", "Dog", "Oval", "Pig"], range(-1, 4), _gene.bind(2), _set_gene.bind(2), 3)
	_choices("doodle", "Tail", "", ["None", "Cat", "Long", "Bird", "Bunny"], range(-1, 4), _gene.bind(3), _set_gene.bind(3), 3)
	_dots("doodle", "Color", _paints(looks["colors"]), _gene.bind(5), _set_gene.bind(5))
	_dots("doodle", "Eyes", _paints(looks["eye_colors"]), _gene.bind(7), _set_gene.bind(7))
	_choices("doodle", "Shade", "How light the ears, nose and tail are next to the body.", ["1", "2", "3", "4", "5", "6", "7", "8", "9"], range(9), _gene.bind(6), _set_gene.bind(6))
	_choices("doodle", "Mood", "How it feels when you save. Moods wear off by themselves.", ["Keep", "Neutral", "Excited", "Playful", "Hungry", "Lonely", "Bored", "Sad", "Tired"],
		["", "neutral", "excitement", "playfulness", "hunger", "loneliness", "boredom", "sadness", "fatigue"],
		func() -> String: return String(_pet.get("feel", "")),
		func(feel: String) -> void:
			_pet["feel"] = feel
			_touch(), 3)
	_panel_head("doodle", "Tricks, out of 100")
	for trick in _TRICKS.NAMES.size():
		var edit := _panel_line("doodle", "pet trick %d" % trick, _TRICKS.NAMES[trick], "How well the doodle knows this trick, from 0 to 100.", "text")
		edit.text_changed.connect(func(words: String) -> void:
			if not _pet.is_empty():
				(_pet["tricks"] as Array)[trick] = clampf(words.to_float() / 100.0, 0.0, 1.0)
				_touch()
		)
		_add_knobs(edit, 10, 0, 100)
	_push_row("doodle", [["Learn Every Trick", _FORM.GREEN, _train_pet.bind(1.0)], ["Forget Tricks", _FORM.YELLOW, _train_pet.bind(0.0)]])
	_panel_head("doodle", "Personality")
	for trait_name in _TRAITS.trait_names():
		var short := trait_name.trim_suffix("Threshold").capitalize()
		_choices("doodle", short, "", _TRAITS.words_of(trait_name), range(5),
			func() -> int: return _TRAITS.step_of(_pet.get("traits", []), trait_name),
			_set_trait.bind(trait_name), 3)
	_push_row("doodle", [["Surprise Me", _FORM.BLUE, _roll_pet], ["Take Doodle Away", _FORM.RED, _drop_pet]])


func _paints(rows: Array) -> Array[Color]:
	var made: Array[Color] = []
	for row: Array in rows:
		made.append(Color(float(row[0]), float(row[1]), float(row[2])))
	return made


func _gene(at: int) -> int:
	return int((_pet["dna"] as Array)[at]) if not _pet.is_empty() else -9


func _set_gene(value: int, at: int) -> void:
	(_pet["dna"] as Array)[at] = value
	_touch()


func _set_trait(step: int, trait_name: String) -> void:
	var rows: Array = _pet["traits"]
	var row := _TRAITS.row_at(trait_name, step)
	for index in rows.size():
		if String((rows[index] as Dictionary).get("name", "")) == trait_name:
			rows[index] = row
			_touch()
			return
	rows.append(row)
	_touch()


func _train_pet(known: float) -> void:
	for trick in _TRICKS.NAMES.size():
		(_pet["tricks"] as Array)[trick] = known
	_fill_pet()
	_touch()


func _new_pet() -> void:
	if ToonRoster.get_slot(_toon_slot) == null:
		_say("Pick a toon first, or press New.")
		return
	_pet = {"name": "Doodle", "dna": [], "zone": 2000, "traits": [], "mood": {}, "tricks": [], "mood_at": Time.get_unix_time_from_system()}
	_roll_pet()
	_fill_pet()
	_show_parts()
	_say("Here is a doodle. Change what you like, then press Save.")


## Any look and personality a pet shop could have.
func _roll_pet() -> void:
	var looks := _DOODLE.catalog()
	var colors: Array = looks["generic_colors"]
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	_pet["dna"] = [dice.randi_range(-1, 0), dice.randi_range(-1, 4), dice.randi_range(-1, 3), dice.randi_range(-1, 3), dice.randi_range(0, 6),
		int(colors[dice.randi() % colors.size()]), dice.randi_range(0, 8), dice.randi_range(0, 5), dice.randi_range(0, 1)]
	_pet["traits"] = _TRAITS.roll(dice, [2000, 1000, 5000, 4000, 3000, 9000][dice.randi() % 6])["rows"]
	_touch()


func _drop_pet() -> void:
	if _confirm != "pet":
		_confirm = "pet"
		_say("Press Take Doodle Away again, then Save, to take this doodle away.")
		return
	_confirm = ""
	_pet = {}
	_show_parts()
	_say("No doodle now. Save keeps it that way, and Undo brings it back.")


## Fills in what an older doodle does not have, and shows its lines.
func _fill_pet() -> void:
	if _pet.is_empty():
		return
	var tricks: Array = _pet.get("tricks", [])
	while tricks.size() < _TRICKS.NAMES.size():
		tricks.append(0.0)
	_pet["tricks"] = tricks
	if (_pet.get("traits", []) as Array).is_empty():
		# The same roll the doodle gives itself. See doodle.gd.
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(String(_pet.get("name", "Doodle")))
		_pet["traits"] = _TRAITS.roll(dice, int(_pet.get("zone", 2000)))["rows"]
	_set_line("pet name", String(_pet.get("name", "")))
	for trick in _TRICKS.NAMES.size():
		_set_line("pet trick %d" % trick, str(roundi(float(tricks[trick]) * 100.0)))


func _save_pet() -> void:
	var before := _KENNEL.of_slot(_toon_slot)
	var record := _pet.duplicate(true)
	if record.is_empty() and before.is_empty():
		return
	if not record.is_empty():
		if String(record["name"]).strip_edges() == "":
			record["name"] = String(before.get("name", "Doodle"))
		var feel := String(record.get("feel", ""))
		record.erase("feel")
		if feel != "":
			var mood := _TRAITS.blank_mood()
			if feel != "neutral":
				mood[feel] = 1.0
			record["mood"] = mood
		elif not before.is_empty():
			record["mood"] = before.get("mood", {})
		record["mood_at"] = Time.get_unix_time_from_system() if feel != "" else before.get("mood_at", Time.get_unix_time_from_system())
	_KENNEL.put_slot(_toon_slot, record)
	_pet = _KENNEL.of_slot(_toon_slot)
	_fill_pet()
	if _toon_slot != ToonRoster.selected_index() or get_tree().current_scene == null:
		return
	var toon := get_tree().current_scene.get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("refresh_doodle"):
		toon.call("refresh_doodle")


func _build_gag_panel() -> void:
	_chart = _PARTS.Chart.new(_damage_of, func(level: int) -> void:
		if level != _gag_level and _may_leave("row %d" % (_gag_track * 10 + level)):
			_picked = _gag_track * 10 + level
			_show_gag(_gag_track, level)
			_show_rows()
			_say(_INTRO[GAGS])
	)
	_panel_rows.add_child(_chart)
	_keep("gag", _chart)
	_live.append(_chart)
	for field in _GAG_FIELDS:
		_fields[field] = _field_line("gag", field)
		if field != "name":
			_add_knobs(_fields[field], {"accuracy": 5, "skill": 10}.get(field, 1), 0, 100 if field == "accuracy" else ToonLoadout.max_skill())


func _build_cog_panel() -> void:
	_panel_line("identity", "name", "Name", "The name printed on the Cog.", "text")
	_panel_line("identity", "code", "Short code", "How the game names the Cog, such as f for the Flunky.", "text")
	_hold("dept", "text")
	_hold("body", "text")
	_cog_dept = _choices("identity", "Department", "", _DEPT_NAMES.slice(1), Array(_DEPT_CODES.slice(1)), _line.bind("dept"), _put_line.bind("dept"), 3)
	_choices("identity", "Body", "Which of the three Cog bodies it has.", ["Tall", "Medium", "Round"], ["a", "b", "c"], _line.bind("body"), _put_line.bind("body"))
	_add_knobs(_panel_line("identity", "type", "Rank", "Where it stands in its department, from 1 to 8.", "int"), 1, 1, 8)
	_add_knobs(_panel_line("identity", "scale", "Size", "How large the Cog is drawn.", "float"), 0.05, 0.05, 10.0)
	_add_knobs(_panel_line("identity", "height", "Name height", "How high up the name tag floats.", "float"), 0.25, 0.25, 40.0)
	# Each attack keeps its numbers in lines that are not shown. The table below
	# writes into the ones for the open attack.
	for index in 6:
		var row := {}
		for part: String in ["name", "hp", "acc", "freq"]:
			row[part] = _hold("")
		_attack_rows.append(row)
	_attack_choice = _choices("combat", "Attack", "The attack that is open. An empty one is free for something new.", [], [],
		func() -> int: return _attack_at,
		func(index: int) -> void:
			_attack_at = index
			_show_attack()
			_touch(), 2)
	_attack_name = _panel_line("combat", "", "Name", "Clear the name to drop this attack.", "text")
	_panel_lines.erase("")
	_attack_name.text_changed.connect(_on_attack_name)
	_attack_heads = _cells("Cog level", "The Cog's first five levels. It can go higher than these.", "")
	_cells("Damage", "How much laff it takes at each level.", "hp")
	_cells("Chance to hit", "Out of 100, at each level. Higher levels use the last one.", "acc")
	_cells("Picked", "How often the Cog picks this attack, next to its others. Higher levels use the last one.", "freq")
	_growth_note = _panel_note("combat", "")
	_choices("combat", "Shares at", "Which level the bar below is for.", ["1st", "2nd", "3rd", "4th", "5th"], [0, 1, 2, 3, 4],
		func() -> int: return _mix_level,
		func(level: int) -> void:
			_mix_level = level
			_touch())
	_mix("combat", _attack_mix)
	_hold("attack_base")
	_panel_head("spawn", "Which Cogs Walk Here")
	_mix("spawn", _spawn_mix)
	for index in _SPAWN_LINES.size():
		var field := _SPAWN_LINES[index]
		_add_knobs(_panel_line("spawn", field, _place_title(field), "The chance, out of 100, that a Cog here is a %s." % _place_title(field), "text"), 5, 0, 100)
	_push_row("spawn", [["Make 100", _FORM.GREEN, _even_out], ["All the Same", _FORM.YELLOW, _all_alike]])
	_hold("levels")
	var steps := PackedStringArray()
	var levels: Array = []
	for level in range(1, _LEVELS.HIGH_TOP + 1):
		steps.append(str(level))
		levels.append(level)
	_choices("spawn", "Cog levels", "Press every level that can show up here. Above level 10, only Cogs of the four highest ranks come.", steps, levels,
		func() -> Array: return _ints(_line("levels")), _flip_number.bind("levels"), 10).many = true
	_add_knobs(_panel_line("spawn", "min", "Fewest Cogs", "The fewest Cogs this place tries to keep out.", "text"), 1, 0, 100)
	_add_knobs(_panel_line("spawn", "max", "Most Cogs", "The most Cogs this place tries to keep out.", "text"), 1, 0, 100)
	_panel_head("invasion", "What They Wear")
	_mix("invasion", _invasion_mix)
	for index in CogRules.SUITS.size():
		var suit: Dictionary = CogRules.SUITS[index]
		_add_knobs(_panel_line("invasion", "rarity_%d" % index, String(suit["name"]), "How often, next to the others. 0 never comes. The game uses %d." % int(suit["rarity"]), "text"), 5, 0, 1000)
	_panel_head("invasion", "Who Comes")
	_mix("invasion", _who_mix)
	for row in CogRules.WHO:
		_add_knobs(_panel_line("invasion", "who_%s" % row[0], row[1], "How often, next to the others. 0 never comes. The game uses %d." % row[2], "text"), 1, 0, 1000)
	_panel_head("invasion", "Level Invasions")
	_mix("invasion", _band_mix)
	for index in CogRules.INVASION_LEVELS.size():
		_add_knobs(_panel_line("invasion", "band_%d" % index, _band_name(index), "How often, next to the others. 0 never comes. The game uses %d." % CogRules.INVASION_LEVELS[index][2], "text"), 1, 0, 1000)


func _band_name(index: int) -> String:
	return "Levels %d to %d" % [CogRules.INVASION_LEVELS[index][0], CogRules.INVASION_LEVELS[index][1]]


## A line nobody sees. The drawn controls keep what was picked in it, so Save and
## Undo work the same as for a typed line.
func _hold(field: String, kind := "") -> LineEdit:
	var edit := LineEdit.new()
	edit.visible = false
	add_child(edit)
	if field != "":
		_panel_lines[field] = edit
	if kind != "":
		edit.text_changed.connect(_on_cog_text.bind(field, kind))
	return edit


func _field_line(group: String, field: String) -> LineEdit:
	return _panel_line(group, group + " " + field, String(_FIELD_NAMES[field][0]), String(_FIELD_NAMES[field][1]), "text")


## The minus and plus after a number.
func _add_knobs(edit: LineEdit, step: float, low: float, high: float) -> void:
	for way: int in [-1, 1]:
		var knob := _FORM.Push.new("-" if way < 0 else "+", _FORM.YELLOW)
		knob.tooltip_text = "%s %s" % ["Take away" if way < 0 else "Add", String.num(step)]
		knob.pressed.connect(func() -> void:
			var now := clampf(edit.text.to_float() + step * float(way), low, high)
			edit.text = String.num(snappedf(now, 0.001)) if step < 1.0 else str(int(now))
			edit.text_changed.emit(edit.text)
			_touch()
		)
		edit.get_parent().add_child(knob)


## Puts a drawn control after a name, on a line of its own.
func _panel_control(group: String, title: String, hint: String, control: _PARTS.Grid) -> void:
	var row := HBoxContainer.new()
	row.add_child(_panel_caption(title, hint))
	control.tooltip_text = hint
	row.add_child(control)
	_panel_rows.add_child(row)
	_keep(group, row)
	_live.append(control)


func _choices(group: String, title: String, hint: String, names: PackedStringArray, codes: Array, read: Callable, write: Callable, across := 0) -> _PARTS.Choices:
	var made := _PARTS.Choices.new(names, codes, read, write, across)
	_panel_control(group, title, hint, made)
	return made


func _dots(group: String, title: String, colors: Array[Color], read: Callable, write: Callable) -> void:
	_panel_control(group, title, "", _PARTS.Dots.new(colors, read, write))


func _mix(group: String, read: Callable) -> void:
	var bar := _PARTS.Mix.new(read)
	_panel_rows.add_child(bar)
	_keep(group, bar)
	_live.append(bar)


func _push_row(group: String, buttons: Array) -> void:
	var row := HBoxContainer.new()
	for button: Array in buttons:
		var push := _FORM.Push.new(button[0], button[1])
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		push.pressed.connect(button[2])
		row.add_child(push)
	_panel_rows.add_child(row)
	_keep(group, row)


## Five numbers of the open attack, one for each level. No part makes the headings.
func _cells(title: String, hint: String, part: String) -> Array[LineEdit]:
	var row := HBoxContainer.new()
	row.add_child(_panel_caption(title, hint))
	var made: Array[LineEdit] = []
	for index in 5:
		var edit := LineEdit.new()
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
		edit.add_theme_constant_override("minimum_character_width", 1)
		edit.tooltip_text = hint
		edit.editable = part != ""
		if part != "":
			edit.text_changed.connect(func(_text: String) -> void: _on_attack_cell(part))
		row.add_child(edit)
		made.append(edit)
	_panel_rows.add_child(row)
	_keep("combat", row)
	if part != "":
		_attack_cells[part] = made
	return made


# ---- What the drawn controls read and write ----

func _toon_part(field: String) -> String:
	return (_fields[field] as LineEdit).text


func _set_toon_part(value: Variant, field: String) -> void:
	if ToonRoster.get_slot(_toon_slot) == null:
		_say("Pick a toon first, or press New.")
		return
	(_fields[field] as LineEdit).text = str(value)
	_touch()


func _put_line(value: Variant, field: String) -> void:
	_set_line(field, str(value))
	(_panel_lines[field] as LineEdit).text_changed.emit(str(value))
	_touch()


## Adds a number to a list line, or takes it out.
func _flip_number(value: int, field: String) -> void:
	var now := _ints(_line(field))
	if now.has(value):
		now.erase(value)
	else:
		now.append(value)
		now.sort()
	_put_line(_joined(now), field)


## Keeps the snout and ears when the new animal comes with them.
func _pick_animal(code: String) -> void:
	var heads := ToonStyle.heads_for(code)
	var same := code + _toon_part("head").substr(1)
	_set_toon_part(same if heads.has(same) else heads[0], "head")


func _pick_head(size_code: String, at: int) -> void:
	var head := _toon_part("head")
	if head.length() < 3:
		_say("Pick a toon first, or press New.")
		return
	head[at] = size_code
	if not ToonStyle.heads_for(head.left(1)).has(head):
		_say("A %s only comes with short ears." % String(ToonStyle.SPECIES_NAME[head.left(1)]))
		return
	_set_toon_part(head, "head")


## The lit color, or none when the toon has one that is not on the list.
func _paint_now() -> int:
	var part := "head" if _paint_on == "all" else _paint_on
	var style := ToonRoster.get_slot(_toon_slot)
	if style == null or (style.custom_hex(part) != "" and not _dropped.has(part)):
		return -1
	return int(_toon_part(part + "_color"))


func _pick_paint(color: int) -> void:
	var parts: PackedStringArray = PackedStringArray(["head", "arm", "leg"]) if _paint_on == "all" else PackedStringArray([_paint_on])
	for part in parts:
		_dropped[part] = true
		_set_toon_part(color, part + "_color")


func _from_catalog(part: String) -> bool:
	var style := ToonRoster.get_slot(_toon_slot)
	return style == null or (not _dropped.has(part) and (style.top_map if part == "top" else style.bottom_map) != "")


func _bottom_now() -> String:
	if _from_catalog("bottom"):
		return ""
	return "d" if _toon_part("torso").ends_with("d") else str(mini(int(_toon_part("bot_tex")), 2))


func _pick_bottom(which: String) -> void:
	_dropped["bottom"] = true
	_set_toon_part(_toon_part("torso").left(1) + ("d" if which == "d" else "s"), "torso")
	_set_toon_part("0" if which == "d" else which, "bot_tex")


func _gag_now(level: int, track: int) -> Array:
	var gag := ToonLoadout.TRACK_NAMES[track]
	var counts := _ints(_line("%s gags" % gag))
	var owned := _ints(_line("%s owned" % gag))
	return [counts[level] if level < counts.size() else 0, level < owned.size() and int(owned[level]) != 0]


func _set_gag_now(level: int, amount: int, owned: bool, track: int) -> void:
	var gag := ToonLoadout.TRACK_NAMES[track]
	for row: Array in [["%s gags" % gag, amount], ["%s owned" % gag, 1 if owned else 0]]:
		var now := _ints(_line(row[0]))
		if level >= now.size():
			return
		now[level] = row[1]
		_set_line(row[0], _joined(now))
	_touch()


func _own_gags() -> void:
	if ToonRoster.get_slot(_toon_slot) == null:
		_say("Pick a toon first.")
		return
	for gag in ToonLoadout.TRACK_NAMES:
		_set_line("%s owned" % gag, "1, 1, 1, 1, 1, 1, 1")
		_set_line("%s exp" % gag, str(ToonLoadout.max_skill()))
	_touch()
	_say("Every gag is unlocked. Save keeps it.")


func _empty_gags() -> void:
	if ToonRoster.get_slot(_toon_slot) == null:
		_say("Pick a toon first.")
		return
	for gag in ToonLoadout.TRACK_NAMES:
		_set_line("%s gags" % gag, "0, 0, 0, 0, 0, 0, 0")
	_touch()
	_say("The pouch is empty. Save keeps it.")


func _damage_of(level: int) -> Array:
	if level == _gag_level:
		return [_toon_part("min").to_int(), _toon_part("max").to_int()]
	var record := ToonLoadout.gag_record(_gag_track, level)
	return [int(record.get("min", 0)), int(record.get("max", 0))]


func _attack_words(row: Dictionary) -> String:
	var words := ""
	for part: String in ["name", "hp", "acc", "freq"]:
		words += (row[part] as LineEdit).text + ";"
	return words


func _show_attack() -> void:
	var row: Dictionary = _attack_rows[_attack_at]
	_attack_name.text = (row["name"] as LineEdit).text
	for part: String in _attack_cells:
		var numbers := _ints((row[part] as LineEdit).text)
		var cells: Array[LineEdit] = _attack_cells[part]
		for index in cells.size():
			cells[index].text = str(numbers[index]) if index < numbers.size() else ""


func _on_attack_name(text: String) -> void:
	var row: Dictionary = _attack_rows[_attack_at]
	(row["name"] as LineEdit).text = text
	# A new attack starts with numbers that work.
	if text != "" and (row["hp"] as LineEdit).text == "":
		(row["hp"] as LineEdit).text = "5, 6, 7, 8, 9"
		(row["acc"] as LineEdit).text = "75, 75, 75, 75, 75"
		(row["freq"] as LineEdit).text = "20, 20, 20, 20, 20"
		_show_attack()
		_attack_name.caret_column = text.length()
	_touch()


func _on_attack_cell(part: String) -> void:
	var numbers: Array = []
	for cell: LineEdit in _attack_cells[part]:
		numbers.append(cell.text.to_int())
	((_attack_rows[_attack_at] as Dictionary)[part] as LineEdit).text = _joined(numbers)
	_touch()


## Names the attack buttons and the levels over the table.
func _show_attack_names() -> void:
	var names := PackedStringArray()
	var codes: Array = []
	_attacks_shown = 0
	for index in _attack_rows.size():
		var called := (_attack_rows[index]["name"] as LineEdit).text.strip_edges()
		if called != "":
			_attacks_shown += 1
		names.append(called if called != "" else "(empty)")
		codes.append(index)
	_attack_choice.names = names
	_attack_choice.values = codes
	_attack_choice._settle()
	for index in _attack_heads.size():
		_attack_heads[index].text = str(_first_level() + index)
	_growth_note.text = _growth_words()


## What the open attack grows to. The damage keeps climbing by its own average step.
func _growth_words() -> String:
	var first := _first_level()
	var top := _top_level()
	var row: Dictionary = _attack_rows[_attack_at]
	var damage := _ints((row["hp"] as LineEdit).text)
	if damage.is_empty() or (row["name"] as LineEdit).text.strip_edges() == "" or top < first + damage.size():
		return "Damage keeps growing at the same pace past the fifth level."
	return "Past level %d, damage keeps growing at the same pace, up to %d at level %d. The chances stay the same." % [first + damage.size() - 1, _LEVELS.hit(damage, top - first), top]


func _top_level() -> int:
	return _LEVELS.top_level(maxi(int(_line("type")), 1))


## A Cog's own lowest level. Its attack numbers start there.
func _first_level() -> int:
	return int(_line("attack_base")) + 1 if _line("attack_base") != "" else maxi(int(_line("type")), 1)


func _attack_mix() -> Array:
	var parts: Array = []
	for index in _attack_rows.size():
		var row: Dictionary = _attack_rows[index]
		var called := (row["name"] as LineEdit).text.strip_edges()
		var numbers := _ints((row["freq"] as LineEdit).text)
		if called != "" and _mix_level < numbers.size():
			parts.append([ToonLoadout.TRACK_COLORS[index], numbers[_mix_level], called])
	return parts


func _spawn_mix() -> Array:
	var parts: Array = []
	for index in _SPAWN_LINES.size():
		var code := _DEPT_CODES[index + 1]
		parts.append([_PARTS.DEPT_TINTS[code], int(_line(_SPAWN_LINES[index])), _place_title(_SPAWN_LINES[index])])
	return parts


const _MIX_TINTS: Array[Color] = [
	_FORM.BLUE, _FORM.GREEN, _FORM.YELLOW, _FORM.RED,
	Color(0.62, 0.4, 0.9), Color(1.0, 0.45, 0.75), Color(0.3, 0.8, 0.85), Color(0.95, 0.6, 0.2),
]


func _invasion_mix() -> Array:
	var parts: Array = []
	for index in CogRules.SUITS.size():
		parts.append([_MIX_TINTS[index], int(_line("rarity_%d" % index)), String(CogRules.SUITS[index]["name"])])
	return parts


func _who_mix() -> Array:
	var parts: Array = []
	for index in CogRules.WHO.size():
		parts.append([_MIX_TINTS[index], int(_line("who_%s" % CogRules.WHO[index][0])), CogRules.WHO[index][1]])
	return parts


func _band_mix() -> Array:
	var parts: Array = []
	for index in CogRules.INVASION_LEVELS.size():
		parts.append([_MIX_TINTS[index], int(_line("band_%d" % index)), _band_name(index)])
	return parts


## Stretches the chances here to add up to 100.
func _even_out() -> void:
	var total := 0
	var most := 0
	for index in _SPAWN_LINES.size():
		total += int(_line(_SPAWN_LINES[index]))
		if int(_line(_SPAWN_LINES[index])) > int(_line(_SPAWN_LINES[most])):
			most = index
	if total <= 0:
		_all_alike()
		return
	var left := 100
	for field in _SPAWN_LINES:
		var share := roundi(float(_line(field)) * 100.0 / float(total))
		_set_line(field, str(share))
		left -= share
	_set_line(_SPAWN_LINES[most], str(int(_line(_SPAWN_LINES[most])) + left))
	_touch()


func _all_alike() -> void:
	for field in _SPAWN_LINES:
		_set_line(field, "0" if field == "protobot" else "25")
	_touch()


## The toon the way the page has it now.
func _draft_style() -> ToonStyle:
	var saved := ToonRoster.get_slot(_toon_slot) if _toon_slot >= 0 else null
	if saved == null:
		return null
	var style := ToonStyle.from_dict(saved.to_dict())
	_dress(style)
	return style


func _dress(style: ToonStyle) -> void:
	style.first_name = _toon_part("first_name").strip_edges()
	style.last_name = _toon_part("last_name").strip_edges()
	style.gender = _toon_part("gender")
	for field: String in ["head", "torso", "legs"]:
		style.set(field, _toon_part(field))
	for field: String in _LOOKS.slice(3):
		style.set(field, int(_toon_part(field)))
	style.put_on_gloves(_gloves_now())
	for part: String in ["head", "arm", "leg"]:
		if _dropped.has(part):
			style.clear_painted(part)
	if _dropped.has("top"):
		style.top_map = ""
		style.sleeve_map = ""
	if _dropped.has("bottom"):
		style.bottom_map = ""


func _panel_head(group: String, text: String) -> void:
	var row := _heading(text)
	_panel_rows.add_child(row)
	_keep(group, row)


func _panel_note(group: String, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_rows.add_child(label)
	_keep(group, label)
	return label


func _panel_caption(title: String, hint: String) -> Label:
	var label := Label.new()
	label.text = title
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.tooltip_text = hint
	label.set_meta("part", 0.29)
	return label


func _panel_line(group: String, field: String, title: String, hint: String, kind: String) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_child(_panel_caption(title, hint))
	var edit := LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.tooltip_text = hint
	edit.add_theme_constant_override("minimum_character_width", 1)
	row.add_child(edit)
	_panel_rows.add_child(row)
	_keep(group, row)
	_panel_lines[field] = edit
	if group == "identity":
		edit.text_changed.connect(_on_cog_text.bind(field, kind))
	edit.text_changed.connect(func(_text: String) -> void: _touch())
	return edit


func _keep(group: String, node: Control) -> void:
	if not _panel_groups.has(group):
		_panel_groups[group] = []
	(_panel_groups[group] as Array).append(node)


## Opens one piece of a tab. Streets and invasions have lists of their own.
func _pick_piece(index: int) -> void:
	var mode := maxi(index - 1, 0) if _section == COGS else 0
	if _section == COGS and mode != _cog_mode:
		if not _may_leave("piece %d" % index):
			return
		_cog_mode = mode
		_piece[COGS] = index
		_json_open = false
		_find.text = ""
		_show_section()
		return
	_piece[_section] = index
	_json_open = false
	_show_parts()


func _apply_dev_groups() -> void:
	if _panel_groups.is_empty():
		return
	var open: Array = []
	if _section == GAGS:
		open = ["gag"]
	elif _section == COGS:
		open = [["identity", "combat", "spawn", "invasion"][int(_piece[COGS])]]
	elif _section == TOONS:
		open = [["look", "paint", "clothes", "gloves", "stats", "pouch", "journal", "doodle" if not _pet.is_empty() else "no doodle"][int(_piece[TOONS])]]
	for group: String in _panel_groups:
		for node: CanvasItem in _panel_groups[group]:
			node.visible = open.has(group)


func _show_cog_mode() -> void:
	CogRules.note_shared(ToonNet.latest("dev:rules"))
	if _cog_mode == 1:
		_fill_places()
	elif _cog_mode == 2:
		_fill_invasions()
	else:
		_fill_cogs()


func _fill_places() -> void:
	_rows.clear()
	for item in CogRules.places(StreetSuits.STREETS, StreetSuits.HOOD):
		if not item is Dictionary:
			continue
		var place: Dictionary = item
		var zone := int(place.get("zone", 0))
		_add_row(_place_title(String(place.get("name", ""))), zone)
	_show_rows()


func _fill_invasions() -> void:
	_rows.clear()
	var form := CogRules.invasion_form()
	var suits: Array = form.get("suits", [])
	for index in suits.size():
		_add_row("%s  %d" % [String(CogRules.SUITS[index]["name"]), int(suits[index])], index)
	_show_rows()
	_fill_invasion_form(form)


func _place_title(slug: String) -> String:
	var titled := PackedStringArray()
	for word in slug.split(" ", false):
		titled.append(word.substr(0, 1).to_upper() + word.substr(1))
	return " ".join(titled)


func _fill_cog_form(record: Dictionary) -> void:
	_fill_cog_identity(record)
	_fill_combat(record)


func _fill_cog_identity(record: Dictionary) -> void:
	_cog_write = true
	_set_line("code", _shown(record.get("code", "")))
	_set_line("name", _shown(record.get("name", "")))
	_set_line("body", _shown(record.get("body", "")))
	_set_line("type", _shown(record.get("type", "")))
	_set_line("scale", _shown(record.get("scale", "")))
	_set_line("height", _shown(record.get("height", "")))
	_set_line("dept", _shown(record.get("dept", "")))
	_cog_write = false


func _fill_combat(record: Dictionary) -> void:
	var table := CogRules.attack_table(String(record.get("code", "")))
	_set_line("attack_base", _shown(table.get("base", 0)) if not table.is_empty() else "")
	var attacks: Array = table.get("attacks", [])
	for index in _attack_rows.size():
		var row: Dictionary = _attack_rows[index]
		var attack: Dictionary = {}
		if index < attacks.size() and attacks[index] is Dictionary:
			attack = attacks[index]
		(row["name"] as LineEdit).text = String(attack.get("name", ""))
		(row["hp"] as LineEdit).text = _joined(attack.get("hp", [])) if not attack.is_empty() else ""
		(row["acc"] as LineEdit).text = _joined(attack.get("acc", [])) if not attack.is_empty() else ""
		(row["freq"] as LineEdit).text = _joined(attack.get("freq", [])) if not attack.is_empty() else ""
	_attack_at = 0
	_show_attack()


func _fill_spawn_form(zone: int) -> void:
	for item in CogRules.places(StreetSuits.STREETS, StreetSuits.HOOD):
		if item is Dictionary and int((item as Dictionary).get("zone", -1)) == zone:
			var place: Dictionary = item
			var tracks: Array = place.get("tracks", [])
			_set_line("bossbot", str(tracks[0]).trim_suffix(".0") if tracks.size() > 0 else "0")
			_set_line("lawbot", str(tracks[1]).trim_suffix(".0") if tracks.size() > 1 else "0")
			_set_line("cashbot", str(tracks[2]).trim_suffix(".0") if tracks.size() > 2 else "0")
			_set_line("sellbot", str(tracks[3]).trim_suffix(".0") if tracks.size() > 3 else "0")
			_set_line("protobot", str(tracks[4]).trim_suffix(".0") if tracks.size() > 4 else "0")
			_set_line("levels", _joined(place.get("levels", [])))
			_set_line("min", str(int(place.get("min", 0))))
			_set_line("max", str(int(place.get("max", 0))))
			_keep_clean()
			return


func _fill_invasion_form(form: Dictionary) -> void:
	for index in CogRules.SUITS.size():
		_set_line("rarity_%d" % index, str(int(form["suits"][index])))
	for row in CogRules.WHO:
		_set_line("who_%s" % row[0], str(int(form["who"].get(row[0], 0))))
	for index in CogRules.INVASION_LEVELS.size():
		_set_line("band_%d" % index, str(int(form["levels"][index])))
	_keep_clean()


func _fill_account(index: int) -> void:
	if _panel_lines.is_empty():
		return
	if index < 0:
		for field in _panel_lines.keys():
			if String(field) in ["pouch", "bank", "vault", "limit", "vault_tier", "quest_carry", "track_id", "reward_tier", "clothing_tickets", "teleport", "active", "done"] or (String(field).contains(" ") and not String(field).begins_with("look ") and not String(field).begins_with("gag ")):
				_set_line(String(field), "")
		if _has_book != null:
			_has_book.button_pressed = false
		return
	var beans := _BEANS.read_slot(index)
	_set_line("pouch", str(int(beans.get("pouch", 0))))
	_set_line("bank", str(int(beans.get("bank", 0))))
	_set_line("vault", str(int(beans.get("vault", 0))))
	_set_line("limit", str(int(beans.get("limit", 0))))
	_set_line("vault_tier", str(int(beans.get("vault_tier", 0))))
	var loadout := ToonLoadout.for_slot(index)
	for track in ToonLoadout.TRACK_COUNT:
		var gag := ToonLoadout.TRACK_NAMES[track]
		var counts: Array = []
		var owned: Array = []
		for level in ToonLoadout.LEVEL_COUNT:
			counts.append(loadout.count_of(track, level))
			owned.append(1 if loadout.unlocked(track, level) else 0)
		_set_line("%s exp" % gag, str(loadout.experience_of(track)))
		_set_line("%s gags" % gag, _joined(counts))
		_set_line("%s owned" % gag, _joined(owned))
	var journal := ToonTasks.live() if index == ToonRoster.selected_index() else ToonTasks.for_slot(index)
	var record := journal.snapshot()
	_set_line("quest_carry", str(int(record.get("quest_carry", 1))))
	_set_line("track_id", str(int(record.get("track_id", -1))))
	_set_line("reward_tier", str(int(record.get("reward_tier", 0))))
	_set_line("clothing_tickets", str(int(record.get("clothing_tickets", 0))))
	_set_line("teleport", _joined(record.get("teleport", [])))
	_set_line("done", _joined(record.get("done", [])))
	var tasks := PackedStringArray()
	for entry in record.get("active", []):
		if entry is Dictionary:
			tasks.append("%d:%d" % [int((entry as Dictionary).get("id", 0)), int((entry as Dictionary).get("progress", 0))])
	_set_line("active", ", ".join(tasks))
	if _has_book != null:
		_has_book.button_pressed = bool(record.get("has_book", false))


func _on_cog_text(text: String, field: String, kind: String) -> void:
	if _cog_write or _section != 1:
		return
	if field == "code":
		_key.text = text.strip_edges()
	if kind == "int":
		if text.strip_edges().is_empty():
			_write_cog(field, 0, true)
			return
		_write_cog(field, int(text), false)
	elif kind == "float":
		if text.strip_edges().is_empty():
			return
		_write_cog(field, float(text), false)
	else:
		_write_cog(field, text, false)


func _write_cog(field: String, value: Variant, drop: bool) -> void:
	if _cog_write or _section != 1:
		return
	var parsed: Variant = JSON.parse_string(_body.text)
	var record: Dictionary = {}
	if typeof(parsed) == TYPE_DICTIONARY:
		record = parsed
	elif not _body.text.strip_edges().is_empty():
		_say("The JSON is not an object, so the form cannot update it.")
		return
	if drop:
		record.erase(field)
	else:
		record[field] = value
	_cog_write = true
	_body.text = JSON.stringify(record, "\t")
	_cog_write = false


func _save_spawn() -> void:
	if _spawn_zone < 0:
		_say("Pick a street or Cog HQ.")
		return
	var tracks: Array = [float(_line("bossbot")), float(_line("lawbot")), float(_line("cashbot")), float(_line("sellbot"))]
	if float(_line("protobot")) > 0.0:
		tracks.append(float(_line("protobot")))
	var total := 0.0
	for chance: float in tracks:
		total += chance
	CogRules.store_spawn(_spawn_zone, {
		"tracks": tracks,
		"levels": _ints(_line("levels")),
		"min": int(_line("min")),
		"max": int(_line("max")),
	})
	ToonNet.share_dev("rules", CogRules.bundle())
	_fill_places()
	var note := "Saved spawn rules for zone %d. They apply the next time that place loads." % _spawn_zone
	if not is_equal_approx(total, 100.0):
		note += " The chances add up to %.2f, not 100. Make 100 evens them out." % total
	_keep_clean()
	_say(note)


func _save_invasion() -> void:
	var who := {}
	for row in CogRules.WHO:
		who[row[0]] = maxi(int(_line("who_%s" % row[0])), 0)
	var suits: Array = []
	for index in CogRules.SUITS.size():
		suits.append(maxi(int(_line("rarity_%d" % index)), 0))
	var levels: Array = []
	for index in CogRules.INVASION_LEVELS.size():
		levels.append(maxi(int(_line("band_%d" % index)), 0))
	CogRules.store_invasion({"who": who, "levels": levels, "suits": suits})
	ToonNet.share_dev("rules", CogRules.bundle())
	_fill_invasions()
	_keep_clean()
	_say("Saved the invasion chances. The next random invasion uses them.")


func _save_combat(code: String) -> void:
	if code.is_empty():
		return
	var typed := not _line("attack_base").is_empty()
	for item in _attack_rows:
		var shown: Dictionary = item
		if not (shown["name"] as LineEdit).text.strip_edges().is_empty():
			typed = true
	if not typed:
		return
	var table := CogRules.attack_table(code)
	if table.is_empty():
		table = {"base": 0, "attacks": []}
	var base_text := _line("attack_base")
	if not base_text.is_empty():
		table["base"] = int(base_text)
	var previous: Array = table.get("attacks", [])
	var attacks: Array = []
	for index in _attack_rows.size():
		var row: Dictionary = _attack_rows[index]
		var attack_name := (row["name"] as LineEdit).text.strip_edges()
		if attack_name.is_empty():
			continue
		var attack: Dictionary = {}
		if index < previous.size() and previous[index] is Dictionary:
			attack = (previous[index] as Dictionary).duplicate(true)
		attack["name"] = attack_name
		if String(attack.get("key", "")).is_empty():
			attack["key"] = attack_name.replace(" ", "").replace("!", "")
		attack["hp"] = _ints((row["hp"] as LineEdit).text)
		attack["acc"] = _ints((row["acc"] as LineEdit).text)
		attack["freq"] = _ints((row["freq"] as LineEdit).text)
		attacks.append(attack)
	table["attacks"] = attacks
	CogRules.store_attack(code, table)
	ToonNet.share_dev("rules", CogRules.bundle())


func _save_account(loadout: ToonLoadout) -> void:
	_BEANS.write_slot(_toon_slot, int(_line("pouch")), int(_line("bank")), int(_line("vault")), int(_line("limit")), int(_line("vault_tier")))
	for track in ToonLoadout.TRACK_COUNT:
		var gag := ToonLoadout.TRACK_NAMES[track]
		loadout.set_experience(track, int(_line("%s exp" % gag)))
		var counts := _ints(_line("%s gags" % gag))
		var owned := _ints(_line("%s owned" % gag))
		for level in ToonLoadout.LEVEL_COUNT:
			var amount := int(counts[level]) if level < counts.size() else 0
			var has_gag := true
			if level < owned.size():
				has_gag = int(owned[level]) != 0
			loadout.set_gag(track, level, amount, has_gag)
	var journal := ToonTasks.live() if _toon_slot == ToonRoster.selected_index() else ToonTasks.for_slot(_toon_slot)
	var record := journal.snapshot()
	record["quest_carry"] = clampi(int(_line("quest_carry")), ToonTasks.SLOT_START, ToonTasks.SLOT_MAX)
	record["track_id"] = int(_line("track_id"))
	record["reward_tier"] = int(_line("reward_tier"))
	record["clothing_tickets"] = maxi(int(_line("clothing_tickets")), 0)
	record["has_book"] = _has_book.button_pressed if _has_book != null else bool(record.get("has_book", false))
	record["teleport"] = _ints(_line("teleport"))
	record["done"] = _ints(_line("done"))
	var kept: Dictionary = {}
	for entry in record.get("active", []):
		if entry is Dictionary:
			kept[int((entry as Dictionary).get("id", 0))] = entry
	var active: Array = []
	var raw := _line("active")
	if not raw.is_empty():
		for piece in raw.split(","):
			var token := piece.strip_edges()
			if token.is_empty():
				continue
			var parts := token.split(":")
			var quest_id := int(parts[0])
			var progress := int(parts[1]) if parts.size() > 1 else 0
			var row := {"id": quest_id, "progress": progress, "to_npc": 0, "pay": 0, "misses": 0}
			if kept.has(quest_id) and kept[quest_id] is Dictionary:
				var old: Dictionary = kept[quest_id]
				row["to_npc"] = int(old.get("to_npc", 0))
				row["pay"] = int(old.get("pay", 0))
				row["misses"] = int(old.get("misses", 0))
			active.append(row)
	record["active"] = active
	journal.apply_dict(record)
	journal.save()


func _line(field: String) -> String:
	var edit: Variant = _panel_lines.get(field)
	if edit is LineEdit:
		return (edit as LineEdit).text.strip_edges()
	return ""


func _set_line(field: String, text: String) -> void:
	var edit: Variant = _panel_lines.get(field)
	if edit is LineEdit:
		(edit as LineEdit).text = text


func _ints(text: String) -> Array:
	var rows: Array = []
	for part in text.split(",", false):
		var piece := part.strip_edges()
		if piece.is_empty():
			continue
		rows.append(int(piece))
	return rows


func _save_cog() -> void:
	var parsed: Variant = JSON.parse_string(_body.text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_say("A cog is a JSON object.")
		return
	var cog: Dictionary = parsed
	var code := _key.text.strip_edges()
	if not code.is_empty():
		cog["code"] = code
	var error := CogCatalog.store_cog(cog)
	if not error.is_empty():
		_say(error)
		return
	if not _cog_code.is_empty() and _cog_code != String(cog.get("code", "")):
		CogCatalog.remove_cog(_cog_code)
	_cog_code = String(cog.get("code", ""))
	_save_combat(_cog_code)
	_picked = _cog_code
	_fill_cogs()
	_keep_clean()
	_say("Saved Cog %s. Damage applies on its next attack. A new cog uses the new look." % _cog_code)


func _delete_cog() -> void:
	var code := _key.text.strip_edges()
	if code.is_empty():
		_say("Pick a cog to delete.")
		return
	if _confirm != "cog:%s" % code:
		_confirm = "cog:%s" % code
		_say("Press Delete again to remove %s." % code)
		return
	CogCatalog.remove_cog(code)
	_confirm = ""
	_body.text = ""
	_key.text = ""
	_picked = code
	_fill_cogs()
	_open_cog(code)
	_say("Removed %s from the cog list." % code)


func _save_toon() -> void:
	if _toon_slot < 0:
		_say("Pick a toon slot.")
		return
	var style := ToonRoster.get_slot(_toon_slot)
	if style == null:
		_say("That slot is empty. New makes a toon there.")
		return
	var gender := (_fields["gender"] as LineEdit).text.strip_edges()
	var head := (_fields["head"] as LineEdit).text.strip_edges()
	var torso := (_fields["torso"] as LineEdit).text.strip_edges()
	var legs := (_fields["legs"] as LineEdit).text.strip_edges()
	if gender != "m" and gender != "f":
		_say("Pick Boy or Girl first.")
		return
	if head.length() != 3 or torso.length() < 2 or legs.length() != 1:
		_say("Head is three letters, torso is a size and shorts or skirt, and legs is s, m, or l.")
		return
	for field: String in ["glove_hex", "glove_trim_hex"]:
		var hex := _toon_part(field).strip_edges().trim_prefix("#")
		if hex != "" and (hex.length() != 6 or not hex.is_valid_html_color()):
			_say("%s takes six letters and numbers, such as ff8800." % String(_FIELD_NAMES[field][0]))
			return
	_dress(style)
	_dropped = {}
	ToonRoster.update_slot(_toon_slot, style)
	# The wardrobe keeps the gloves too. Without this it would put the old ones back on.
	MagicWords.put_on_gloves(style.av_id, style.gloves())
	_fill_gloves(style.gloves())
	if _toon_slot == ToonRoster.selected_index() and get_tree().current_scene != null:
		MagicWords.show_gloves(get_tree().current_scene)
	var loadout := ToonLoadout.for_slot(_toon_slot)
	var hp := int((_fields["hp"] as LineEdit).text)
	var maximum := maxi(int((_fields["max_hp"] as LineEdit).text), 1)
	loadout.set_hp(mini(hp, maximum), maximum)
	loadout.max_carry = clampi(int((_fields["carry"] as LineEdit).text), 1, ToonLoadout.MAX_CARRY)
	_save_account(loadout)
	loadout.save()
	_save_pet()
	_write_live_laff(loadout)
	_fill_toons()
	_keep_clean()
	if _toon_slot == ToonRoster.selected_index():
		_say("Saved %s. Laff, gags, jellybeans, tasks and the doodle are in use now. New gloves show right away, and any other new look the next time this slot is played." % style.display_name())
	else:
		_say("Saved %s. It applies the next time that slot is played." % style.display_name())


func _write_live_laff(loadout: ToonLoadout) -> void:
	if _toon_slot != ToonRoster.selected_index() or get_tree().current_scene == null:
		return
	var toon := get_tree().current_scene.get_node_or_null("PlaygroundToon")
	if toon == null or not toon.has_method("battle_loadout"):
		return
	var live = toon.call("battle_loadout")
	if live is ToonLoadout:
		var pocket := live as ToonLoadout
		pocket.set_hp(loadout.hp, loadout.max_hp)
		pocket.max_carry = loadout.max_carry
		for track in ToonLoadout.TRACK_COUNT:
			pocket.set_experience(track, loadout.experience_of(track))
			for level in ToonLoadout.LEVEL_COUNT:
				pocket.set_gag(track, level, loadout.count_of(track, level), loadout.unlocked(track, level))
		pocket.save()
		ToonNet.set_battle_laff(loadout.hp, loadout.max_hp)


func _delete_toon() -> void:
	if _toon_slot < 0:
		_say("Pick a toon slot.")
		return
	if _confirm != "toon:%d" % _toon_slot:
		_confirm = "toon:%d" % _toon_slot
		_say("Press Delete again to clear slot %d. That also clears its tasks and gags." % (_toon_slot + 1))
		return
	ToonRoster.clear_slot(_toon_slot)
	_confirm = ""
	_fill_toons()
	_show_toon(_toon_slot)
	_say("Cleared slot %d." % (_toon_slot + 1))


func _new_toon() -> void:
	var slot := _toon_slot
	if slot < 0 or ToonRoster.get_slot(slot) != null:
		slot = -1
		for index in ToonRoster.SLOT_COUNT:
			if ToonRoster.get_slot(index) == null:
				slot = index
				break
	if slot < 0:
		_say("All six toon slots are full.")
		return
	var style := ToonStyle.new()
	style.first_name = "New"
	style.last_name = "Toon"
	ToonRoster.set_slot(slot, style)
	_toon_slot = slot
	_picked = slot
	_fill_toons()
	_show_toon(slot)
	_say("Made a toon in slot %d." % (slot + 1))


func _save_gag(removed: bool) -> void:
	if _gag_track < 0:
		_say("Pick a gag.")
		return
	var record := {
		"name": (_fields["name"] as LineEdit).text.strip_edges(),
		"min": int((_fields["min"] as LineEdit).text),
		"max": int((_fields["max"] as LineEdit).text),
		"accuracy": int((_fields["accuracy"] as LineEdit).text),
		"skill": int((_fields["skill"] as LineEdit).text),
		"off": removed,
	}
	var error := ToonLoadout.store_gag(_gag_track, _gag_level, record)
	if not error.is_empty():
		_say(error)
		return
	_fill_gags()
	_keep_clean()
	_say("Removed that gag from use." if removed else "Saved that gag.")
