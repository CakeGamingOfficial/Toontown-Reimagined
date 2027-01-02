extends RefCounted

## The boosts a Toon wins from Just for Fun tasks: more gag experience, more jellybeans or
## a faster suit promotion for an hour of play. The hour only runs while the Toon is in the
## world, so it stops on Pick a Toon, on the loading screen and when the game is closed.
##
## Two can run at once, and the boosters a guild has on count toward the two, but one of the
## Toon's own can always run. Any more wait their turn without losing time. A guild's booster and a Toon's own boost multiply.
##
## A row is {"kind", "of", "more", "left"}: "of" is the gag track or the suit's department,
## or -1 for all of them. "more" is the percent, and "left" the seconds.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _GUILD := preload("res://scenes/guilds/guild_boosts.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _BATTLE := preload("res://scenes/know_how/battle_skills.gd")
const _PATH := "user://toon_boosts.json"
const GAGS := _GUILD.GAGS
const BEANS := _GUILD.BEANS
const PROMOTION := _GUILD.PROMOTION
const HOUR := 3600.0
## How many can run at once.
const MOST := 2
const _ONE := 25
## The rare ones that work on every gag track, or on every suit.
const _ALL := 50
const _TRACKS := 7
const _DEPTS := 5
## The most time one boost can hold. Nobody wins this many, it only guards the save.
const _LONGEST := 100.0 * HOUR
## In the order of disguise_page.gd.
const _MERITS: PackedStringArray = ["Stock Options", "Jury Notices", "Cogbucks", "Merits", "Schematics"]
const _SUITS: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
## The place where Toons are picked and made is not the world.
const _NOT_WORLD: PackedStringArray = ["pick_a_toon", "make_a_toon"]
const _LOOK_EVERY := 1000
## A stall is not play. No look takes off more than this.
const _MOST_AT_ONCE := 2.0
## The time that is used up goes into the save along with the Toon's other saves.
const _SAVE_AFTER := 15.0

## Every Toon's rows by avatar id.
static var _toons: Dictionary[int, Array] = {}
static var _loaded := false
static var _last := 0
static var _played := false
static var _unsaved := 0.0
## What the district was told last.
static var _sent: Array = []
## Goes up each time a boost starts, ends, waits or goes on.
static var changes := 0


## A row with everything it needs, or {} when it makes no sense. The percent always follows
## from the sort of boost.
static func tidy(row: Dictionary) -> Dictionary:
	var kind: String = row["kind"] if row.get("kind") is String else ""
	var which: Variant = row.get("of", -1) if kind != BEANS else -1
	# A save that was damaged can hold anything.
	if not (which is int or which is float):
		return {}
	var of := int(which)
	if not kind in [GAGS, BEANS, PROMOTION] or of < -1 or of >= (_TRACKS if kind == GAGS else _DEPTS):
		return {}
	var time: Variant = row.get("left", HOUR)
	var left := float(time) if time is int or time is float else HOUR
	return {
		"kind": kind,
		"of": of,
		"more": _ALL if of < 0 and kind != BEANS else _ONE,
		"left": clampf(left if is_finite(left) else HOUR, 0.0, _LONGEST),
	}


## This Toon's boosts, the running ones first. Each has "on", which is false while it waits.
static func rows() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var places := _places()
	for row: Dictionary in _mine():
		var copy := row.duplicate()
		copy["on"] = found.size() < places
		found.append(copy)
	return found


## How many more boosts this Toon can win and use right away.
static func room() -> int:
	return maxi(_places() - _mine().size(), 0)


## Whether a boost would do anything for this Toon: a gag track they own that is not maxed,
## a finished suit that still has promotions to earn, or a jar, bank or vault with room in it.
static func can_use(row: Dictionary) -> bool:
	var wanted := tidy(row)
	if wanted.is_empty() or ToonRoster.avatar_id() <= 0:
		return false
	var of := int(wanted["of"])
	match String(wanted["kind"]):
		GAGS:
			var pockets := ToonLoadout.in_play()
			for track: int in _TRACKS:
				if (of < 0 or of == track) and pockets.track_open(track) and pockets.experience_of(track) < ToonLoadout.max_skill():
					return true
			return false
		PROMOTION:
			for dept: int in _DEPTS:
				if (of < 0 or of == dept) and DisguisePage.suit_complete(dept) and not DisguisePage.suit_maxed(dept):
					return true
			return false
	return bool(load("res://scenes/toons/jellybeans.gd").call("has_room"))


## Every boost this Toon could use, for rolling one: the usual ones, or the rare ones that
## work on everything.
static func choices(rare: bool) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in every():
		if (int(row["more"]) == _ALL) == rare and can_use(row):
			found.append(row)
	return found


## Every boost there is.
static func every() -> Array[Dictionary]:
	var found: Array[Dictionary] = [tidy({"kind": BEANS})]
	for track: int in range(-1, _TRACKS):
		found.append(tidy({"kind": GAGS, "of": track}))
	for dept: int in range(-1, _DEPTS):
		found.append(tidy({"kind": PROMOTION, "of": dept}))
	return found


## Gives this Toon a boost. The same one again adds its time to the one they have.
static func start(row: Dictionary) -> void:
	var fresh := tidy(row)
	if fresh.is_empty() or float(fresh["left"]) <= 0.0 or ToonRoster.avatar_id() <= 0:
		return
	for have: Dictionary in _mine():
		if have["kind"] == fresh["kind"] and have["of"] == fresh["of"]:
			have["left"] = minf(float(have["left"]) + float(fresh["left"]), _LONGEST)
			_changed()
			return
	_mine().append(fresh)
	_changed()


## Takes them all away, for testing.
static func clear() -> void:
	if _mine().is_empty():
		return
	_mine().clear()
	_changed()


## "Throw experience"
static func title(row: Dictionary) -> String:
	var of := int(row.get("of", -1))
	match String(row.get("kind", "")):
		GAGS:
			return "gag experience" if of < 0 else "%s experience" % ToonLoadout.TRACK_NAMES[clampi(of, 0, _TRACKS - 1)]
		PROMOTION:
			return "Cog suit promotion" if of < 0 else "%s %s" % [_SUITS[clampi(of, 0, _DEPTS - 1)], _MERITS[clampi(of, 0, _DEPTS - 1)]]
	return "jellybeans"


## "+25% Throw experience for 1 hour"
static func words(row: Dictionary) -> String:
	var whole := tidy(row)
	if whole.is_empty():
		return ""
	return "+%d%% %s for %s" % [int(whole["more"]), title(whole), time_words(float(whole["left"]))]


## "1 hour 5 minutes"
static func time_words(left: float) -> String:
	if left < 60.0:
		var last := maxi(ceili(left), 0)
		return "%d second%s" % [last, "" if last == 1 else "s"]
	var minutes := ceili(left / 60.0)
	var said: PackedStringArray = []
	for part: Array in [[minutes / 60, "hour"], [minutes % 60, "minute"]]:
		if int(part[0]) > 0:
			said.append("%d %s%s" % [part[0], part[1], "" if int(part[0]) == 1 else "s"])
	return " ".join(said)


## Whether this Toon is in a battle beside another Toon, for the Good Company skill.
static var in_company := false


## What this Toon's experience in a gag track is multiplied by.
static func gags(track: int) -> float:
	return _times(GAGS, track) + (_BATTLE.COMPANY_MORE if in_company and _KNOW.knows("company") else 0.0)


## The Bean Counter skill adds to a boost, and does not multiply it.
static func beans() -> float:
	return _times(BEANS, -1) + _KNOW.more_beans() / 100.0


## What a suit's merits, Cogbucks and the rest are multiplied by.
static func promotion(dept: int) -> float:
	return _times(PROMOTION, dept) + _KNOW.more_promotion() / 100.0


## Of two that fit, the larger one counts.
static func _times(kind: String, of: int) -> float:
	var mine := _mine()
	if mine.is_empty():
		return 1.0
	return _best(mine.slice(0, _places()), kind, of)


static func _best(running: Array, kind: String, of: int) -> float:
	var more := 0
	for row: Dictionary in running:
		if row["kind"] == kind and (int(row["of"]) < 0 or int(row["of"]) == of):
			more = maxi(more, int(row["more"]))
	return 1.0 + more / 100.0


## How many of this Toon's own boosts can run now. The guild's boosters are counted first, but
## they last for hours of play, so one place is always left for the Toon.
static func _places() -> int:
	var places := MOST
	for kind: String in [GAGS, BEANS, PROMOTION]:
		if _GUILD.seconds(kind) > 0:
			places -= 1
	return maxi(places, 1)


# ---- The clock ----

## Every frame. Once a second the running boosts lose the time that was played.
static func tick() -> void:
	var now := Time.get_ticks_msec()
	if now - _last < _LOOK_EVERY:
		return
	var gone := minf((now - _last) / 1000.0, _MOST_AT_ONCE)
	_last = now
	var before := _played
	_played = _in_world()
	if not _played:
		if before and _unsaved > 0.0:
			keep()
		return
	if _mine().is_empty():
		return
	if before:
		_use_up(gone)
	# A guild's booster that starts or ends moves the others.
	if saved() != _sent:
		_changed()


static func _use_up(gone: float) -> void:
	var mine := _mine()
	_unsaved += gone
	for index: int in range(mini(_places(), mine.size()) - 1, -1, -1):
		var row: Dictionary = mine[index]
		row["left"] = float(row["left"]) - gone
		if float(row["left"]) <= 0.0:
			mine.remove_at(index)
			_changed()


static func _in_world() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null or ToonLoading.busy() or not ToonNet.playing():
		return false
	return not _NOT_WORLD.has(tree.current_scene.scene_file_path.get_file().get_basename()) and ToonRoster.avatar_id() > 0


# ---- What the district knows ----

## The boosts that are running, for the district. It only asks whether they are on.
static func saved() -> Array:
	var running: Array = []
	for row: Dictionary in _mine().slice(0, _places()):
		running.append({"kind": row["kind"], "of": row["of"]})
	return running


## Goes with the Toon's other saves, so there is no save of its own while time runs.
static func keep_with_toon() -> Array:
	if _unsaved >= _SAVE_AFTER:
		keep()
	return saved()


## On the district: what each Toon says is running. A changed game could say anything, so
## there are never more than two, and the percent is worked out here.
static var _told: Dictionary[int, Array] = {}


static func hear(av: int, said: Variant) -> void:
	var running: Array = []
	if said is Array:
		for item: Variant in said as Array:
			var row := tidy(item) if item is Dictionary else {}
			if not row.is_empty() and running.size() < MOST:
				running.append(row)
	if running.is_empty():
		_told.erase(av)
	else:
		_told[av] = running


## On the district: what each of this Toon's gag tracks is multiplied by.
static func told_gags(av: int) -> Array[float]:
	var times: Array[float] = []
	times.resize(_TRACKS)
	times.fill(1.0)
	if not _told.has(av):
		return times
	var hall: GDScript = load("res://scenes/guilds/guild_hall.gd")
	var places := MOST
	for kind: String in [GAGS, BEANS, PROMOTION]:
		if bool(hall.call("boosted", av, kind)):
			places -= 1
	# As in _places.
	var running := _told[av].slice(0, maxi(places, 1))
	for track: int in _TRACKS:
		times[track] = _best(running, GAGS, track)
	return times


# ---- The save ----

static func _changed() -> void:
	changes += 1
	_sent = saved()
	keep()
	ToonNet.keep_toon()


static func keep() -> void:
	if not _loaded:
		return
	_unsaved = 0.0
	var whole := {}
	for av: int in _toons:
		if not _toons[av].is_empty():
			whole[str(av)] = _toons[av]
	_SAFE.write_soon(_PATH, JSON.stringify({"toons": whole}))


## The rows of the Toon being played.
static func _mine() -> Array:
	var av := ToonRoster.avatar_id()
	if av <= 0:
		return []
	_open()
	if not _toons.has(av):
		_toons[av] = []
	return _toons[av]


static func _open() -> void:
	if _loaded:
		return
	_loaded = true
	if not _SAFE.has(_PATH):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
	var toons: Variant = (parsed as Dictionary).get("toons") if parsed is Dictionary else null
	if not (toons is Dictionary):
		return
	for key: String in toons:
		var kept: Array = []
		if toons[key] is Array:
			for item: Variant in toons[key] as Array:
				var row := tidy(item) if item is Dictionary else {}
				if not row.is_empty() and float(row["left"]) > 0.0:
					kept.append(row)
		_toons[key.to_int()] = kept


## A deleted or replaced Toon takes their boosts with them.
static func reset_slot(index: int) -> void:
	var style := ToonRoster.get_slot(index)
	if style == null or style.av_id <= 0:
		return
	_open()
	if _toons.erase(style.av_id):
		changes += 1
		keep()
