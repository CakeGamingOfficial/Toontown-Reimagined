extends RefCounted

## Every ToonTask pays some jellybeans on top of its own reward. The harder a
## task is, the more it pays, and that is worked out from what the task asks
## for, so a new task gets a fair amount by itself.

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _LEAST := 5
const _MOST := 1000
const _STEP := 5
## Hard Mode asks for more, and pays this much extra on top of what the added work is worth.
const _HARD := 1.5
const _HARD_MOST := 2000

## The lowest level each cog shows up at.
const _COG_LEVEL := {
	"f": 1, "p": 2, "ym": 3, "mm": 4, "ds": 5, "hh": 6, "cr": 7, "tbc": 8,
	"bf": 1, "b": 2, "dt": 3, "ac": 4, "bs": 5, "sd": 6, "le": 7, "bw": 8,
	"sc": 1, "pp": 2, "tw": 3, "bc": 4, "nc": 5, "mb": 6, "ls": 7, "rb": 8,
	"cc": 1, "tm": 2, "nd": 3, "gh": 4, "ms": 5, "tf": 6, "m": 7, "mh": 8,
	"rd": 1, "td": 2, "lr": 3, "bt": 4, "te": 5, "ts": 6, "tk": 7, "cl": 8, "mt": 8,
}
const _DEPTS: Array[String] = ["s", "m", "l", "c", "p"]
## About how strong the cogs are in each place. A task that says Anywhere can
## be done on the easiest street.
const _PLACE_LEVEL := {
	2000: 2, 1000: 3, 5000: 3, 4000: 4, 3000: 7, 9000: 6, 19000: 8, 7000: 9,
	11000: 6, 11500: 6, 11600: 7, 11700: 8, 11800: 9, 12000: 8, 12500: 9, 12600: 10, 12700: 11, 12800: 12,
	13000: 9, 14000: 9, 10000: 11, 20000: 11,
}
const _MINT := {12500: 110, 12600: 140, 12700: 170, 12800: 200}
## One of each of these. A building depends on its floors instead.
const _ONE := {
	"factory": 100, "foreman": 100, "office": 140, "course": 200, "field": 60, "hall": 200,
	"vp": 250, "cfo": 300, "cj": 400, "ceo": 500, "crd": 500,
	"miniboss": 100, "megaboss": 350,
	"revive": 25, "rescue": 40, "cogpart": 15, "trolley": 10, "friend": 10,
	"catch": 4, "race": 15, "golf": 40, "plant": 8, "water": 3, "flower": 8,
	"trick": 4, "doodle": 3, "joke": 3, "treat": 3, "boat": 8,
	"mazeflower": 8, "geyser": 8,
}


static func beans(info: Dictionary) -> int:
	# Choosing a gag track is a prize already, with nothing to do for it.
	if info.is_empty() or String(info.get("kind", "")) == "track":
		return 0
	var worth := _worth(info)
	# Helping newer toons means finding one and keeping them on their feet.
	if int(info.get("newbie", 0)) > 0:
		worth *= 1.5
	var most := _MOST
	if bool(info.get("hard", false)):
		worth *= _HARD
		most = _HARD_MOST
	return clampi(roundi(worth / float(_STEP)) * _STEP, _LEAST, most)


static func _worth(info: Dictionary) -> float:
	# A taskline task has worked out how many Cogs it is worth.
	if info.has("worth"):
		return float(info["worth"]) * _cog(info, int(info.get("hood", 0)), "", "")
	var kind := String(info.get("kind", ""))
	var goal := float(maxi(int(info.get("goal", 1)), 1))
	var place := int(info.get("hood", 0))
	if place == 0:
		place = int(info.get("zone", 0))
	if kind == "cog":
		return goal * _cog(info, place, String(info.get("cog", "")), String(info.get("dept", "")))
	if kind == "skelecog":
		return goal * _cog(info, place, "", "") * 1.3
	# A v3.0 has to be beaten three times. The other two are hard to find.
	if kind in ["v3", "laser", "waiter"]:
		return goal * _cog(info, place, "", String(info.get("dept", ""))) * (3.0 if kind == "v3" else 1.5)
	if kind == "recover":
		var chance := clampf(float(info.get("chance", 100)) / 100.0, 0.05, 1.0)
		var tries := goal / chance
		var holder := String(info.get("holder", ""))
		if holder == "fish":
			return tries * 3.0
		if holder.is_valid_int():
			return tries * _level_worth(int(holder))
		if String(info.get("holder_type", "")) == "track":
			return tries * _cog(info, place, "", holder)
		return tries * _cog(info, place, holder, "")
	if kind == "building" or kind == "field":
		var part := _PARTS.simple_part(info)
		var fewest := _PARTS.least_depts(part)
		var each := float(_ONE["field"]) if kind == "field" else 10.0 + 10.0 * float(maxi(int(part.get("floors", 1)), _RULES.least_floors(fewest)))
		if part.has("dept") and fewest < 2:
			each *= 1.15
		if place != 0:
			each *= 1.15
		return goal * each * _PARTS.toughness(part)
	if kind == "mint" or kind == "supervisor":
		return goal * float(_MINT.get(place, 110))
	if kind == "exp":
		return goal * (0.6 if int(info.get("gag_track", -1)) >= 0 else 0.5)
	# Gags do not have to hit, so using them is worth less than beating Cogs.
	if kind == "use":
		return goal * (1.2 if int(info.get("gag_track", -1)) >= 0 else 1.0)
	if kind == "gag":
		return goal * 5.0 * float(int(info.get("gag_level", 0)) + 1)
	return goal * float(_ONE.get(kind, _LEAST))


## One cog. A stronger one is worth more, and so is one you have to look for.
static func _cog(info: Dictionary, place: int, code: String, dept: String) -> float:
	var level := maxi(int(info.get("level", 0)), 1)
	level = maxi(level, int(_PLACE_LEVEL.get(place, _PLACE_LEVEL.get(place - place % 1000, 1))))
	var search := 1.0
	if _COG_LEVEL.has(code):
		level = maxi(level, int(_COG_LEVEL[code]))
		search = 1.25
	elif _DEPTS.has(dept):
		search = 1.15
	# Beating them in a certain sort of building means getting into one first.
	if info.has("inside"):
		search *= 1.2
	return _level_worth(level) * search


static func _level_worth(level: int) -> float:
	return 2.0 + 0.5 * float(level)
