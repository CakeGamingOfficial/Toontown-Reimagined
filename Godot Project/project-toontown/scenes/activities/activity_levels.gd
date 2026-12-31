extends RefCounted

## Racing, golf and fishing levels. Every race, round and catch gives experience, and
## a better result gives more. Levels 5, 10 and 20 give a Laff point each. Racing and golf
## trophies used to do that, so a Toon who won cups before levels came along keeps that Laff,
## starts at the level those cups were worth, and is not paid for it a second time.

const RACING := "racing"
const GOLF := "golf"
const FISHING := "fishing"
const ALL: PackedStringArray = [RACING, GOLF, FISHING]
const NAMES := {RACING: "Racing", GOLF: "Golf", FISHING: "Fishing"}
const TOP := 20
const LAFF_LEVELS: PackedInt32Array = [5, 10, 20]

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _GOLF_BOOK := "res://scenes/golf/golf_records.gd"
const _PATH := "user://activity_levels.json"
## Level 2 takes this much, and each level after it takes _MORE extra.
const _FIRST := 100
const _MORE := 50
## What a race time is worth, on a track that takes four minutes to qualify on.
const _SLOWEST := 15.0
const _FASTEST := 110.0
const _SHORT_TRACK := 240.0
const _PLACES: PackedStringArray = ["1st", "2nd", "3rd", "4th"]
const _PRIX: PackedInt32Array = [150, 100, 60, 30]
## A fish by how rare it is, from 1 to 10.
const _FISH: PackedInt32Array = [4, 6, 9, 13, 18, 25, 35, 50, 70, 100]
## A hole by its score: two under par or better, one under, par, one over, two over, and worse.
const _HOLE: PackedInt32Array = [60, 45, 30, 18, 10, 5]

static var _loaded := false
static var _book: Dictionary = {}
## Level ups that nothing on the screen has told the player about.
static var _news: Array[Dictionary] = []


## All the experience it takes to reach a level.
static func need(level: int) -> int:
	var steps := clampi(level, 1, TOP) - 1
	return _FIRST * steps + _MORE * steps * (steps - 1) / 2


static func level_at(points: int) -> int:
	var level := 1
	while level < TOP and points >= need(level + 1):
		level += 1
	return level


static func points(which: String) -> int:
	return int(_row().get(which, 0))


static func level(which: String) -> int:
	return level_at(points(which))


## How far along the next level is: what the Toon has, and what it takes.
static func progress(amount: int) -> Vector2i:
	var now := level_at(amount)
	if now >= TOP:
		return Vector2i(1, 1)
	return Vector2i(amount - need(now), need(now + 1) - need(now))


## Each line is what the Toon did and what it is worth. `told` means the screen that asked
## will show the level up itself.
static func earn(which: String, lines: Array, told := true) -> Dictionary:
	var row := _row()
	if row.is_empty() or not ALL.has(which):
		return {}
	var gained := 0
	for line: Array in lines:
		gained += int(line[1])
	var before := int(row.get(which, 0))
	var after := mini(before + gained, need(TOP))
	row[which] = after
	_save()
	var laff := _pay(which)
	var result := {"which": which, "lines": lines, "gained": gained, "before": before, "after": after, "level": level_at(after), "up": level_at(after) > level_at(before), "laff": laff}
	if bool(result["up"]) and not told:
		_tell(which, laff)
	return result


## Pays any Laff that is owed, such as to a Toon who starts out at a high level.
static func settle() -> void:
	for which: String in ALL:
		var laff := _pay(which)
		if laff > 0:
			_tell(which, laff)


static func take_news() -> Array[Dictionary]:
	var news := _news
	_news = []
	return news


static func up_words(result: Dictionary) -> String:
	return "Level %d!%s" % [result["level"], _laff_words(int(result["laff"]))]


## A race is worth what the time was worth: a little for only just qualifying, and the most
## for reaching the track's record time. Longer tracks are worth more. Then comes
## the place, for every racer the Toon beat.
static func race_lines(seconds: float, to_qualify: float, best_time: float, qualified: bool, place: int, racers: int, new_best: bool, record: bool) -> Array:
	var lines := []
	if qualified:
		var fast := clampf((to_qualify - seconds) / maxf(to_qualify - best_time, 1.0), 0.0, 1.0)
		var long := sqrt(to_qualify / _SHORT_TRACK)
		lines.append(["Your time", int(roundf(lerpf(_SLOWEST, _FASTEST, fast) * long))])
	else:
		lines.append(["Too slow to qualify", 5])
	var beaten := clampi(racers - place, 0, 3)
	if beaten > 0:
		lines.append(["%s place" % _PLACES[clampi(place, 1, _PLACES.size()) - 1], 25 * beaten])
	if record:
		lines.append(["Track record", 40])
	elif new_best:
		lines.append(["New best time", 20])
	return lines


static func circuit_lines(qualified: bool, place: int, swept: bool) -> Array:
	var at := clampi(place, 1, _PLACES.size()) - 1
	var lines := [["%s place" % _PLACES[at], _PRIX[at]]]
	if qualified:
		lines.append(["Qualified in every race", 50])
	if swept:
		lines.append(["Won every race", 100])
	return lines


## A fish from 1, the most common, to 10, the rarest. The first of a kind is worth double.
## `code` is FishTank.catch_code.
static func fish_lines(rarity: int, code: int) -> Array:
	var worth := _FISH[clampi(rarity, 1, _FISH.size()) - 1]
	var lines := [["Caught a fish", worth]]
	if code == 9:
		lines.append(["New species", worth])
	return lines


## One hole. A better score gives more, and every hole played adds to the round.
static func hole_worth(strokes: int, over: int) -> int:
	if strokes == 1:
		return 85
	return _HOLE[clampi(over + 2, 0, _HOLE.size() - 1)]


static func _laff_words(laff: int) -> String:
	if laff <= 0:
		return ""
	return " +%d Laff Point%s!" % [laff, "" if laff == 1 else "s"]


static func _tell(which: String, laff: int) -> void:
	_news.append({"which": which, "level": level(which), "laff": laff})


static func _pay(which: String) -> int:
	var row := _row()
	if row.is_empty():
		return 0
	var paid: Dictionary = row["paid"]
	var had := int(paid.get(which, 0))
	var owed := 0
	for mark: int in LAFF_LEVELS:
		owed += int(level(which) >= mark)
	if owed <= had:
		return 0
	paid[which] = owed
	_save()
	var loadout := ToonLoadout.in_play()
	if loadout == null:
		return 0
	var maximum := mini(loadout.max_hp + owed - had, ToonLoadout.MAX_LAFF)
	if maximum <= loadout.max_hp:
		return 0
	var more := maximum - loadout.max_hp
	loadout.set_hp(maximum, maximum)
	loadout.save()
	ToonNet.set_battle_laff(loadout.hp, loadout.max_hp)
	ToonNet.persist_laff(ToonRoster.avatar_id(), loadout.hp, loadout.max_hp)
	return more


static func _row() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
		_book = parsed if parsed is Dictionary else {}
	var who := ToonRoster.avatar_id()
	if who <= 0:
		return {}
	var key := str(who)
	if not _book.has(key):
		_book[key] = _start()
		_save()
	return _book[key]


## What a Toon did before there were levels still counts.
static func _start() -> Dictionary:
	var races: Array = KartGarage.history()
	var driven := 0
	for index: int in 3:
		driven += int(races[index]) * 80 + int(races[index + 3]) * 40
	driven += int(races[11]) * 100 + int(races[6]) * 100 + int(races[10]) * 100
	var race_cups := KartGarage.old_cups()
	var golf: GDScript = load(_GOLF_BOOK)
	var rounds: PackedInt32Array = golf.call("history")
	var golf_cups: int = golf.call("old_cups")
	var played := rounds[0] * 60 + rounds[5] * 30 + rounds[4] * 10 + rounds[2] * 25
	return {
		RACING: _at_least(driven, race_cups),
		GOLF: _at_least(played, golf_cups),
		FISHING: _at_least(_TANK.collected() * 40, 0),
		"paid": {RACING: race_cups, GOLF: golf_cups, FISHING: 0},
	}


static func _at_least(amount: int, cups: int) -> int:
	var least := need(LAFF_LEVELS[cups - 1]) if cups > 0 else 0
	return clampi(amount, least, need(TOP))


static func _save() -> void:
	_SAFE.write(_PATH, JSON.stringify(_book))


## For ~level. Moves the Toon to the start of a level, and pays Laff the first time only.
static func set_level(which: String, wanted: int) -> void:
	var row := _row()
	if row.is_empty():
		return
	row[which] = need(wanted)
	_save()
	settle()
