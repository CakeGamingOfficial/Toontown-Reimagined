extends RefCounted

## The cheesy effects, as Toon.applyCheesyEffect had them: what each one is called, how big it
## makes a Toon, where it shows, and the words about it. cheesy_look.gd puts one on a Toon.

const NORMAL := 0
const BIG_HEAD := 1
const SMALL_HEAD := 2
const BIG_LEGS := 3
const SMALL_LEGS := 4
const BIG_TOON := 5
const SMALL_TOON := 6
const FLAT_PORTRAIT := 7
const FLAT_PROFILE := 8
const TRANSPARENT := 9
const NO_COLOR := 10
const INVISIBLE := 11
const PUMPKIN := 12
const BIG_WHITE := 13
const SNOWMAN := 14
const GREEN := 15
## The original gave this one the Snowman's number by mistake, so nobody could ever wear it.
const VIRTUAL := 16
const LAST := 16

const NAMES: Dictionary[int, String] = {
	BIG_HEAD: "Big Head",
	SMALL_HEAD: "Small Head",
	BIG_LEGS: "Big Legs",
	SMALL_LEGS: "Small Legs",
	BIG_TOON: "Big Toon",
	SMALL_TOON: "Small Toon",
	FLAT_PORTRAIT: "Flat Portrait",
	FLAT_PROFILE: "Flat Profile",
	TRANSPARENT: "Transparent",
	NO_COLOR: "No Color",
	INVISIBLE: "Invisible",
	PUMPKIN: "Pumpkin Head",
	BIG_WHITE: "Big White",
	SNOWMAN: "Snowman Head",
	GREEN: "Green Toon",
	VIRTUAL: "Virtual Toon",
}
## The end of "For the next hour, you ...".
const WORDS: Dictionary[int, String] = {
	BIG_HEAD: "will have a big head",
	SMALL_HEAD: "will have a small head",
	BIG_LEGS: "will have big legs",
	SMALL_LEGS: "will have small legs",
	BIG_TOON: "will be a big Toon",
	SMALL_TOON: "will be a small Toon",
	FLAT_PORTRAIT: "will be flat from front to back",
	FLAT_PROFILE: "will be flat from side to side",
	TRANSPARENT: "will be see-through",
	NO_COLOR: "will have no color",
	INVISIBLE: "will be invisible, all but your clothes",
	PUMPKIN: "will have a pumpkin for a head",
	BIG_WHITE: "will be a big white Toon",
	SNOWMAN: "will have a snowman's head",
	GREEN: "will be a green Toon",
	VIRTUAL: "will be a virtual Toon",
}
## Other things somebody might call one, for the magic word.
const _CALLED: Dictionary[String, int] = {
	"flat": FLAT_PORTRAIT,
	"portrait": FLAT_PORTRAIT,
	"profile": FLAT_PROFILE,
	"seethrough": TRANSPARENT,
	"nocolour": NO_COLOR,
	"white": NO_COLOR,
	"bigandwhite": BIG_WHITE,
	"pumpkin": PUMPKIN,
	"snowman": SNOWMAN,
	"green": GREEN,
	"virtual": VIRTUAL,
}

const _BIG := 1.5
const _SMALL := 0.5
## The trolley games and the races build Toons of their own, so they need no row. These are the
## places with the walking Toon in them where effects stay off.
const _OFF: Array[String] = [
	"sellbot_vp", "cashbot_cfo", "lawbot_cj", "bossbot_ceo", "protobot_crd",
	"sellbot_factory", "cashbot_mint", "lawbot_office", "bossbot_course",
	"protobot_blueprint", "protobot_works", "protobot_chamber", "protobot_concept",
	"trolley_ride", "kart_race",
]
## The hoods an effect can be tied to. 0 is everywhere, and this is everywhere but the first.
const _NOT_CENTRAL := 1
const _CENTRAL := 2000


## A number another version of the game sent may be one this one does not have.
static func known(id: int) -> int:
	return id if id > NORMAL and id <= LAST else NORMAL


static func height(id: int) -> float:
	if id == BIG_TOON or id == BIG_WHITE:
		return _BIG
	return _SMALL if id == SMALL_TOON else 1.0


## Width, depth and height, in the Toon's own Z-up space.
static func body_scale(id: int) -> Vector3:
	match id:
		FLAT_PORTRAIT:
			return Vector3(1.0, 0.05, 1.0)
		FLAT_PROFILE:
			return Vector3(0.05, 1.0, 1.0)
	return Vector3.ONE * height(id)


static func head_scale(id: int) -> float:
	if id == BIG_HEAD:
		return 2.5
	return 0.5 if id == SMALL_HEAD else 1.0


static func legs_scale(id: int) -> float:
	if id == BIG_LEGS:
		return 1.4
	return 0.6 if id == SMALL_LEGS else 1.0


static func flat(id: int) -> bool:
	return id == FLAT_PORTRAIT or id == FLAT_PROFILE


## The ones that come and go in a puff of dust, half a second after it starts.
static func dusty(id: int) -> bool:
	return id == PUMPKIN or id == SNOWMAN or id == GREEN


## False in the boss fights, the Cog facilities and a Field Office.
static func shows_in(scene_path: String, field_office: bool) -> bool:
	return not field_office and not _OFF.has(scene_path.get_file().get_basename())


static func fits_hood(wanted: int, hood: int) -> bool:
	if wanted == _NOT_CENTRAL:
		return hood != _CENTRAL
	return wanted == 0 or wanted == hood


## An effect by its number or by name. 0 when there is no such thing.
static func named(said: String) -> int:
	var key := said.to_lower().replace(" ", "").replace("-", "").replace("_", "")
	if key.is_valid_int():
		return known(int(key))
	if _CALLED.has(key):
		return _CALLED[key]
	for id: int in NAMES:
		if NAMES[id].to_lower().replace(" ", "") == key:
			return id
	# A few letters are enough when only one name starts with them.
	var found := NORMAL
	for id: int in NAMES:
		if key != "" and NAMES[id].to_lower().replace(" ", "").begins_with(key):
			if found != NORMAL:
				return NORMAL
			found = id
	return found


## "20 minutes", "1 hour", "2 days". Anything in between is rounded to the nearest one.
static func time_words(minutes: int) -> String:
	if minutes < 60:
		return "%d minute%s" % [maxi(minutes, 1), "" if minutes <= 1 else "s"]
	if minutes < 1440:
		var hours := roundi(minutes / 60.0)
		if hours < 24:
			return "%d hour%s" % [hours, "" if hours == 1 else "s"]
	var days := maxi(roundi(minutes / 1440.0), 1)
	return "%d day%s" % [days, "" if days == 1 else "s"]


## For a task card: "Big Head for 1 hour".
static func reward_words(id: int, minutes: int) -> String:
	return "%s for %s" % [NAMES.get(known(id), "Cheesy effect"), time_words(minutes)]


## For whoever hands it over: "For the next hour, you will have a big head!"
static func given_words(id: int, minutes: int) -> String:
	if known(id) == NORMAL:
		return ""
	return "For the next %s, you %s!" % [time_words(minutes).trim_prefix("1 "), WORDS[id]]
