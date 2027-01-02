class_name BuildingRuns
extends Node

## DistributedSuitInterior for a street cog building. The district owns who
## boarded, which floor they are on, and when the shop is taken back.
## Clients only play the elevator and the floor.

const BOARD_TIME := 15.0
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const _DEEP := preload("res://scenes/cog_nation/deep_offices.gd")
const _DUST := preload("res://scenes/battle/dust_up.gd")
const _BUILDINGS := preload("res://scenes/streets/street_buildings.gd")
const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _PARTY := preload("res://scenes/cog_hq/party_scale.gd")
const _BOARD := preload("res://scenes/cog_hq/protobot_board.gd")
const _PLATOON := preload("res://scenes/streets/toon_platoon.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _GAMES := preload("res://scenes/buildings/field_games.gd")
const _LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _DOORS := preload("res://scenes/interiors/shop_door.gd")
const CLOSE_TIME := 2.0
## getRideElevatorInterval is 4 seconds, then the doors take openTime.
const RIDE_TIME := 6.0
## ElevatorData openTime plus TOON_VICTORY_EXIT_TIME. Then animToToon.
const EXIT_TIME := 3.0
## The little scene after a mini-boss is beaten.
const WIN_TIME := 7.5
const LIBERATE_TIME := 8.0
const MAX_TOONS := 4
## CogdoMazeGame intro is not part of the 240 second maze clock.
const MAZE_INTRO := 24.0
const MAZE_LIMIT := 240.0
const MAZE_EXIT := 60.0
## CogdoMazeGameGlobals.FinishDurationSeconds.
const MAZE_FINISH := 5.0
## How long a toon who went sad stays in the visit, to fall over and leave.
const MAZE_SAD := 9.0
## __outroPenthouse. The cage, the walk, the thanks and the goodbye.
const RESCUE_TIME := 16.0
## SuitBuildingGlobals.SuitBuildingInfo, street buildings only (index is difficulty).
## The final floor's boss is in building_rules.gd.
const _BLDG: Array = [
	{"suit_min": 1, "suit_max": 3, "pool_min": 8, "pool_max": 10, "mult": [1.0]},
	{"suit_min": 2, "suit_max": 4, "pool_min": 8, "pool_max": 10, "mult": [1.0, 1.2]},
	{"suit_min": 3, "suit_max": 5, "pool_min": 8, "pool_max": 10, "mult": [1.0, 1.3, 1.6]},
	{"suit_min": 4, "suit_max": 6, "pool_min": 8, "pool_max": 10, "mult": [1.0, 1.4, 1.8]},
	{"suit_min": 5, "suit_max": 7, "pool_min": 8, "pool_max": 10, "mult": [1.0, 1.6, 1.8, 2.0]},
	{"suit_min": 6, "suit_max": 8, "pool_min": 10, "pool_max": 12, "mult": [1.0, 1.6, 2.0, 2.4]},
	{"suit_min": 7, "suit_max": 9, "pool_min": 10, "pool_max": 14, "mult": [1.0, 1.6, 1.8, 2.2, 2.4]},
	{"suit_min": 8, "suit_max": 10, "pool_min": 12, "pool_max": 16, "mult": [1.0, 1.8, 2.4, 3.0, 3.2]},
	{"suit_min": 9, "suit_max": 11, "pool_min": 14, "pool_max": 20, "mult": [1.4, 1.8, 2.6, 3.4, 4.0]},
]

## A floor's Cogs have sixteen numbers to share, and the boss needs one of them.
const _MOST_COGS := 15
## The maze has nine water coolers. This leaves room for more.
const _MOST_COOLERS := 64

var _runs: Array = []
var _next := 1
var _catalog: Array = []
var _catalog_gen := -1
var _dirty: Dictionary = {}
var _wait := 0.0
var _cogdo_gap := 0.0


static func room_origin(block: int) -> Vector3:
	return Vector3(120.0 + float(block) * 36.0, 320.0, 40.0)


## Where this visit's rooms are. A mini-boss can have several visits at once.
static func room_at(run: Dictionary) -> Vector3:
	return room_origin(int(run.get("block", 0))) + _PLACES.lift(run)


## Where the floor's fight stands. The shared gallery's two staircases come down to the middle
## of the room, and the outer Cogs of a full line stood hidden beside them. The front half is open.
static func fight_at(run: Dictionary) -> Vector3:
	var at := room_at(run)
	if String(run.get("mix", "")) != "" and room_kind(int(run.get("floor", 0)), int(run.get("floors", 1))) == "office":
		at.z += 10.0
	return at


## Floor 0 is suit_interior, the top floor is the boss office, and the
## floors between are the cubicle hall. Those models are the original rooms.
static func room_for(run: Dictionary, level: int) -> String:
	if is_deep(run):
		return _DEEP.room(String(run["place"]), level)
	return room_kind(level, int(run.get("floors", 1)))


## A Cog Stronghold: a mini-boss's kind of visit with more floors. See deep_offices.gd.
static func is_deep(run: Dictionary) -> bool:
	return not _DEEP.of(String(run.get("place", ""))).is_empty()


static func room_kind(level: int, floors: int) -> String:
	if level <= 0:
		return "lobby"
	if level + 1 >= maxi(floors, 1):
		return "office"
	return "hall"


func _ready() -> void:
	_ensure_catalog()


func _ensure_catalog() -> void:
	if _catalog_gen == CogCatalog.generation() and not _catalog.is_empty():
		return
	var rows: Variant = CogCatalog.data().get("cogs", [])
	if rows is Array:
		_catalog = rows
		_catalog_gen = CogCatalog.generation()


func _process(delta: float) -> void:
	if not ToonNet.is_authority():
		return
	for item in _runs:
		_tick(item, delta)
		if String(item.get("place", "")) != "" and _waiting(item) and _settle_mode(item):
			_mark(item)
	var kept: Array = []
	for item in _runs:
		var run: Dictionary = item
		if String(run.get("state", "")) == "gone":
			_dirty[_key(run)] = true
			if run.get("cogdo", false) == true:
				_forget_cogdo(run)
			continue
		kept.append(run)
	_runs = kept
	_wait -= delta
	if not _dirty.is_empty() and _wait <= 0.0:
		_wait = 0.4
		for key in _dirty.keys():
			_publish(String(key))
		_dirty.clear()
	_publish_cogdos(delta)


## The department a building shows on the street. An invasion fills the floors with its own Cogs,
## but the building stays as it was.
static func shown_track(building: Dictionary, _district: int) -> String:
	return String(building.get("track", "c"))


## The room each department's Field Office had last in each district.
var _last_layouts: Dictionary[String, int] = {}


## One of the five, but never the one that department had just before. A Field Office made from
## the Developer page can ask for one.
func _pick_layout(building: Dictionary, district: int) -> int:
	if not bool(building.get("cogdo", false)):
		return 1
	var key := "%d:%s" % [district, shown_track(building, district)]
	var last := int(_last_layouts.get(key, 0))
	var picked := randi_range(1, _RULES.LAYOUTS) if last == 0 else posmod(last - 1 + randi_range(1, _RULES.LAYOUTS - 1), _RULES.LAYOUTS) + 1
	var asked := int(building.get("layout", 0))
	if asked >= 1 and asked <= _RULES.LAYOUTS:
		picked = asked
	_last_layouts[key] = picked
	return picked


func board(district: int, slug: String, block: int, peer: int, toon_name: String, hp: int, max_hp: int) -> void:
	_ensure_catalog()
	if not ToonNet.is_authority() or peer < 0 or block == 0 or hp <= 0:
		return
	var place := _PLACES.at(slug, block)
	if place != "":
		_visit_place(place, district, peer, toon_name, hp, max_hp)
		return
	var building := _building(district, slug, block)
	if building.is_empty() or String(building.get("state", "")) == "clearing" or _BUILDINGS.office_shut(building):
		return
	var run := _run_for(district, slug, block)
	if run.is_empty():
		run = {
			"id": _next,
			"district": district,
			"slug": slug,
			"block": block,
			"track": shown_track(building, district),
			"mix": String(building.get("mix", "")),
			"difficulty": int(building.get("difficulty", 0)),
			"floors": maxi(int(building.get("floors", 1)), 1),
			"cogdo": bool(building.get("cogdo", false)),
			"office_stars": _BUILDINGS.office_stars(building, _zone_of(slug)),
			"title": String(building.get("title", "")),
			"floor": 0,
			"room": "lobby",
			"state": "boarding",
			"left": BOARD_TIME,
			## acceptExiter resets the clock once. depart holds the doors for the walk-in.
			"grace": 1.0,
			"depart": false,
			"bailed": false,
			"toons": [],
			"cogs": [],
			"fight": 0,
			# Every client builds the same CogdoMazeFactory layout from this seed.
			"maze_seed": randi_range(1, 1000000),
			# Which of the five rooms the minigame has. It goes out with the visit, so every Toon gets the same.
			"layout": _pick_layout(building, district),
			"exit": [0.0, 0.0, 0.0],
		}
		var traffic := _traffic()
		if traffic != null and traffic.has_method("block_pos"):
			var pos: Variant = traffic.call("block_pos", district, slug, block)
			if pos is Array:
				run["exit"] = pos
		_next += 1
		_runs.append(run)
	elif String(run.get("state", "")) != "boarding" or bool(run.get("depart", false)):
		return
	if _has(run, peer) or (run["toons"] as Array).size() >= MAX_TOONS:
		return
	(run["toons"] as Array).append({
		"id": peer,
		"name": toon_name,
		"hp": hp,
		"max_hp": max_hp,
		"seat": _open_seat(run),
	})
	## The last boarder gets TOON_BOARD_ELEVATOR_TIME before the doors close.
	run["grace"] = 1.0
	run["depart"] = false
	_mark(run)


## A Toon came in by a mini-boss's front door. Whoever is still in the waiting room shares it.
## What a Toon's game says about them on the way in to a mini-boss: how far they are in the story,
## and whether one of their Bounties is for him. It is only good for that one visit.
var _visitors: Dictionary = {}


func note_visitor(peer: int, payload: Dictionary) -> void:
	var place := String(payload.get("place", ""))
	if not _SCALE.HOME.has(place):
		return
	# Somebody who left the game before going in never comes for theirs.
	if ToonNet.networked() and multiplayer.multiplayer_peer != null:
		for other: int in _visitors.keys():
			if other != multiplayer.get_unique_id() and not multiplayer.get_peers().has(other):
				_visitors.erase(other)
	_visitors[peer] = {"place": place, "step": clampi(int(payload.get("step", 0)), 0, _SCALE.LAST_STEP), "bounty": bool(payload.get("bounty", false))}


func _visit_place(place: String, district: int, peer: int, toon_name: String, hp: int, max_hp: int) -> void:
	var about := _PLACES.of(place)
	var run := {}
	for item: Dictionary in _runs:
		if String(item.get("place", "")) != place or int(item.get("district", -1)) != district:
			continue
		if _has(item, peer) and String(item.get("state", "")) != "gone":
			if not is_deep(item) or not _is_sad(item, peer):
				return
			# They went sad in there and are back for more, while their friends are still at it.
			item["toons"] = (item["toons"] as Array).filter(func(toon: Dictionary) -> bool: return int(toon.get("id", 0)) != peer)
			_mark(item)
			continue
		# A Boarding Group has the waiting room to itself.
		var theirs := (item["toons"] as Array).map(func(toon: Dictionary) -> int: return _boarding_leader(int(toon.get("id", 0))))
		var ours := _boarding_leader(peer)
		if (theirs.max() != null and int(theirs.max()) >= 0 or ours >= 0) and not theirs.has(ours):
			continue
		if run.is_empty() and _waiting(item) and (item["toons"] as Array).size() < MAX_TOONS:
			run = item
	if run.is_empty():
		run = {
			"id": _next, "spot": _next, "place": place, "district": district, "slug": String(about["slug"]), "block": int(about["block"]),
			"track": String(about["track"]), "mix": "", "difficulty": 0, "floors": int(about.get("floors", 2)), "cogdo": false, "title": String(about["title"]),
			"floor": 0, "room": "lobby", "state": "resting", "left": 0.0, "grace": 0.0, "depart": false, "bailed": false,
			"toons": [], "aboard": [], "cogs": [], "fight": 0, "exit": [0.0, 0.0, 0.0],
		}
		_next += 1
		_runs.append(run)
	var toon := {"id": peer, "name": toon_name, "hp": hp, "max_hp": max_hp, "seat": _open_seat(run)}
	var told: Dictionary = _visitors.get(peer, {})
	_visitors.erase(peer)
	if String(told.get("place", "")) == place:
		toon["step"] = int(told["step"])
		toon["bounty"] = bool(told["bounty"])
	(run["toons"] as Array).append(toon)
	_mark(run)


func _is_sad(run: Dictionary, peer: int) -> bool:
	return (run["toons"] as Array).any(func(toon: Dictionary) -> bool: return int(toon.get("id", 0)) == peer and int(toon.get("hp", 0)) <= 0)


func _waiting(run: Dictionary) -> bool:
	return int(run.get("floor", 0)) == 0 and String(run.get("state", "")) in ["resting", "floorboard"] and not bool(run.get("depart", false))


## Somebody in the waiting room is at this boss's ToonTask in Hard Mode. See _harder.
func ask_harder(peer: int) -> void:
	if not ToonNet.is_authority():
		return
	for run: Dictionary in _runs:
		if String(run.get("place", "")) == "" or not _waiting(run):
			continue
		for toon: Dictionary in run["toons"]:
			if int(toon.get("id", 0)) == peer and not bool(toon.get("harder", false)):
				toon["harder"] = true
				_mark(run)


## The leader decides. One in Hard Mode brings the tougher boss, and whoever joins is told and can
## still go back out. A Hard Mode Toon who joins standard Toons fights the standard boss. A leader
## who set the mode of the group in the Group Finder gets that one.
func _harder(run: Dictionary) -> bool:
	var mode := _mode_of(int(run.get("host", 0)))
	if mode >= 0:
		return mode == 1
	return (run["toons"] as Array).any(func(toon: Dictionary) -> bool: return int(toon.get("id", 0)) == int(run.get("host", 0)) and bool(toon.get("harder", false)))


## True when the leader or the mode is not what it was.
func _settle_mode(run: Dictionary) -> bool:
	var was := [run.get("host"), run.get("hard"), run.get("mode_set")]
	run["host"] = _host(run)
	run["hard"] = _harder(run)
	run["mode_set"] = _mode_of(int(run["host"])) >= 0
	return was != [run["host"], run["hard"], run["mode_set"]]


## The mode somebody set for their Boarding Group, or for their group in the Group Finder.
func _mode_of(peer: int) -> int:
	var party := BoardingParty.live()
	var mode := party.mode_of(peer) if party != null else -1
	return mode if mode >= 0 else ToonSocial.mode_of(ToonNet.avatar_of(peer))


func _boarding_leader(peer: int) -> int:
	var party := BoardingParty.live()
	return party.leader_of(peer) if party != null else -1


## The leader of the group these Toons are in, or whoever came in first.
func _host(run: Dictionary) -> int:
	var toons: Array = run["toons"]
	for toon: Dictionary in toons:
		var boarding := _boarding_leader(int(toon.get("id", 0)))
		if boarding >= 0 and _has(run, boarding):
			return boarding
	for toon: Dictionary in toons:
		var leader := ToonSocial.leader_of(ToonNet.avatar_of(int(toon.get("id", 0))))
		for other: Dictionary in toons:
			if leader > 0 and ToonNet.avatar_of(int(other.get("id", 0))) == leader:
				return int(other["id"])
	return int((toons[0] as Dictionary).get("id", 0)) if not toons.is_empty() else 0


## Out by the front door again, from the waiting room.
func _leave_place(run: Dictionary, peer: int) -> void:
	if not _waiting(run):
		return
	run["toons"] = (run["toons"] as Array).filter(func(toon: Dictionary) -> bool: return int(toon.get("id", 0)) != peer)
	(run["aboard"] as Array).erase(peer)
	if (run["toons"] as Array).is_empty():
		run["state"] = "gone"
	_mark(run)


## DistributedElevatorExtAI.acceptExiter. The first hop restarts the countdown.
func hop(district: int, slug: String, block: int, peer: int) -> void:
	if not ToonNet.is_authority() or peer < 0 or block == 0:
		return
	var run := _run_with(district, slug, block, peer)
	if run.is_empty():
		return
	# Between floors a Toon can teleport away. The others go on without them.
	if _between_floors(run):
		run["toons"] = (run["toons"] as Array).filter(func(toon: Dictionary) -> bool: return int(toon.get("id", 0)) != peer)
		(run.get("aboard", []) as Array).erase(peer)
		_mark(run)
		return
	if String(run.get("place", "")) != "":
		_leave_place(run, peer)
		return
	if String(run.get("state", "")) != "boarding" or bool(run.get("depart", false)):
		return
	var kept: Array = []
	var found := false
	for item in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			found = true
			continue
		kept.append(item)
	if not found:
		return
	run["toons"] = kept
	if kept.is_empty():
		run["state"] = "gone"
	elif not bool(run.get("bailed", false)):
		run["bailed"] = true
		run["left"] = BOARD_TIME
		run["grace"] = 0.0
		run["depart"] = false
	_mark(run)


func _tick(run: Dictionary, delta: float) -> void:
	var state := String(run.get("state", ""))
	if state == "gone" or state == "":
		return
	_drop_missing(run)
	_drop_moved(run)
	if (run["toons"] as Array).is_empty() and state != "exit" and state != "liberating":
		run["state"] = "gone"
		_mark(run)
		return
	if state == "battle":
		var fights := get_node_or_null("../StreetFights")
		var status := "gone"
		if fights != null and fights.has_method("state_of"):
			status = String(fights.call("state_of", int(run.get("fight", 0))))
		if status != "gone":
			_copy_hp(run)
			run["stars"] = int(fights.call("stars_of", int(run.get("fight", 0))))
		else:
			_after_floor(run)
		return
	if state == "maze":
		run["maze_age"] = float(run.get("maze_age", 0.0)) + delta
		_drop_sad(run)
		_cogdo_end(run)
		return
	# CogdoExecutiveSuiteIntro lasts 7 seconds, then the battle floor starts.
	if state == "suite":
		run["left"] = maxf(float(run.get("left", 0.0)) - delta, 0.0)
		if float(run["left"]) > 0.0:
			_mark(run)
			return
		run["suite_done"] = true
		_begin_floor(run)
		return
	# DistributedSuitInterior enterResting. The toon walks to the far elevator.
	if state == "resting":
		return
	if state == "floorboard":
		_tick_floorboard(run, delta)
		return
	if state == "boarding":
		run["grace"] = maxf(float(run.get("grace", 0.0)) - delta, 0.0)
	run["left"] = maxf(float(run.get("left", 0.0)) - delta, 0.0)
	if float(run["left"]) > 0.0:
		## The clock and the door slide read left every frame.
		_mark(run)
		return
	if state == "boarding":
		var grace := float(run.get("grace", 0.0))
		if grace > 0.0 and not bool(run.get("depart", false)):
			run["depart"] = true
			run["left"] = grace
			run["grace"] = 0.0
			_mark(run)
			return
		run["state"] = "closing"
		run["depart"] = false
		run["left"] = CLOSE_TIME
	elif state == "closing":
		run["state"] = "riding"
		run["left"] = RIDE_TIME
		if bool(run.get("cogdo", false)):
			run["maze_team"] = (run["toons"] as Array).size()
		else:
			_plan_floor(run)
	elif state == "riding":
		_begin_floor(run)
	elif state == "mazeend":
		_ride_up(run)
	elif state == "rescue":
		run["state"] = "exit"
		run["left"] = EXIT_TIME
	elif state == "exit":
		_begin_liberate(run)
	elif state == "liberating":
		var traffic := _traffic()
		if traffic != null and traffic.has_method("retake_building"):
			traffic.call("retake_building", int(run.get("district", 0)), String(run.get("slug", "")), int(run.get("block", 0)))
		run["state"] = "gone"
	elif state == "victory" or state == "failed" or state == "won":
		run["state"] = "gone"
	_mark(run)


## DistCogdoMazeGameAI.enterFinish. The score is what they had when it ended.
func _finish_maze(run: Dictionary) -> void:
	run["state"] = "mazeend"
	run["left"] = MAZE_FINISH
	run["maze_done"] = true
	run["maze_time"] = maxf(float(run.get("maze_age", 0.0)) - MAZE_INTRO, 0.0)
	_publish_cogdo(run)
	_mark(run)


## DistributedCogdoInteriorAI.enterResting calls handleAllAboard by itself, so
## the party goes straight up to the penthouse.
## A toon who went sad in the last seconds of the maze does not come along.
func _ride_up(run: Dictionary) -> void:
	run["toons"] = (run["toons"] as Array).filter(func(toon: Dictionary) -> bool: return int(toon.get("hp", 0)) > 0 and not toon.has("sad_at"))
	if (run["toons"] as Array).is_empty():
		run["state"] = "gone"
		_mark(run)
		return
	run["floor"] = int(run.get("floor", 0)) + 1
	run["room"] = "penthouse"
	run["fight"] = 0
	run["acts"] = []
	_plan_floor(run)
	run["state"] = "riding"
	run["left"] = RIDE_TIME
	_mark(run)


## Picks the next floor's Cogs while the elevator is still moving, so they are already standing
## there when the doors open. Picked any later, they pop into an empty room.
func _plan_floor(run: Dictionary) -> void:
	run["plan"] = _floor_cogs(run)
	run["cogs"] = (run["plan"] as Dictionary).get("active", [])


## TTLocalizer.BattleBldgBossTaunt and CogdoBattleBldgBossTaunt, for the top floor only.
## A mini-boss has a scene of its own.
func _boss_line(run: Dictionary) -> String:
	if int(run.get("floor", 0)) + 1 < int(run.get("floors", 1)):
		return ""
	if String(run.get("place", "")) != "":
		# One of the helpers says this. The boss comes up later.
		return "%s does not see Toons without an appointment." % String((_PLACES.of(String(run["place"]))["boss"] as Dictionary)["name"]) if is_deep(run) else ""
	return "I don't take meetings with Toons." if bool(run.get("cogdo", false)) else "I'm the boss."


func _begin_floor(run: Dictionary) -> void:
	# CogdoLayout: floor 0 is the maze. The next floor is the executive battle.
	if bool(run.get("cogdo", false)) and int(run.get("floor", 0)) == 0 and not bool(run.get("maze_done", false)):
		run["state"] = "maze"
		run["left"] = 240.0
		run["room"] = "lobby"
		run["maze_age"] = 0.0
		run["acts"] = []
		run["maze_hp"] = {}
		run["maze_doors"] = []
		run["maze_drinks"] = {}
		run["maze_memos"] = []
		run["maze_open"] = -1.0
		var game := _GAMES.rules(String(run.get("track", "s")))
		if game != null:
			game.call("begin", run)
			run["left"] = float(game.get_script_constant_map().get("LIMIT", MAZE_LIMIT))
		_publish_acts(run)
		_mark(run)
		return
	if run.get("cogdo", false) == true and int(run.get("floor", 0)) > 0 and run.get("suite_done", false) != true:
		run["state"] = "suite"
		run["left"] = 7.0
		run["room"] = "penthouse"
		_mark(run)
		return
	var plan: Dictionary = run["plan"] if run.has("plan") else _floor_cogs(run)
	run.erase("plan")
	var cogs: Array = plan.get("active", [])
	if cogs.is_empty():
		run["state"] = "failed"
		run["left"] = 2.0
		_mark(run)
		return
	run["cogs"] = cogs
	run["room"] = String(plan.get("room", "lobby"))
	var fights := get_node_or_null("../StreetFights")
	if fights != null:
		fights.set("tough_next", bool(run.get("tough", false)))
	var origin := room_at(run)
	var place := String(run.get("place", ""))
	var story := int(run.get("floor", 0))
	var fight_id := 0
	if fights != null and fights.has_method("open_roster"):
		fight_id = int(fights.call(
			"open_roster",
			int(run.get("district", 0)),
			String(run.get("slug", "")),
			cogs,
			plan.get("reserves", []),
			run.get("toons", []),
			fight_at(run),
			0.0,
			# Two visits to one mini-boss are two buildings to the fights.
			int(run.get("block", 0)) if place == "" else 100000 + int(run["id"]),
			plan.get("out", [origin.x, origin.y, origin.z]),
			story + 1 >= int(run.get("floors", 1)),
			story,
			0,
			null,
			_boss_line(run),
			{"departments": _RULES.departments(String(run.get("mix", ""))), "office_stars": int(run.get("office_stars", 0))}
		))
	if fight_id == 0:
		run["state"] = "failed"
		run["left"] = 2.0
		_mark(run)
		return
	run["fight"] = fight_id
	if place != "":
		# The very same list the fight writes in, so the last word is still here when it is gone.
		run["facts"] = fights.call("facts_of", fight_id)
	run["state"] = "battle"
	run["left"] = 0.0
	_mark(run)


func _after_floor(run: Dictionary) -> void:
	var alive := false
	for item in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("hp", 0)) > 0:
			alive = true
	if not alive:
		run["state"] = "failed"
		run["left"] = 2.0
		_mark(run)
		return
	var story := int(run.get("floor", 0)) + 1
	if story >= int(run.get("floors", 1)):
		## The reward card has finished. The toons run out, then the shop returns.
		## In a Field Office they free the shopkeeper first.
		if String(run.get("place", "")) != "":
			run["state"] = "won"
			run["left"] = WIN_TIME
			run["fight"] = 0
			run["cogs"] = []
			_mark(run)
			return
		var office := bool(run.get("cogdo", false))
		run["saviors"] = _saviors(run)
		run["state"] = "rescue" if office else "exit"
		run["left"] = RESCUE_TIME if office else EXIT_TIME
		run["cogs"] = []
		run["fight"] = 0
		_mark(run)
		return
	run["cogs"] = []
	run["fight"] = 0
	run["state"] = "resting"
	run["left"] = 0.0
	_mark(run)


## savedBy. The toons still standing when the last Cog fell get the credit for the
## building, even if one leaves before the shop is back.
func _saviors(run: Dictionary) -> Array:
	var found: Array = []
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("hp", 0)) > 0:
			var toon: Dictionary = item
			var peer := int(toon.get("id", 0))
			var savior := [ToonNet.avatar_of(peer), String(toon.get("name", "Toon"))]
			_PLATOON.look_at_savior(savior, peer)
			found.append(savior)
	return found


## animToToon. The suit tower gives the block back over TO_TOON_BLDG_TIME.
func _begin_liberate(run: Dictionary) -> void:
	var traffic := _traffic()
	if traffic != null and traffic.has_method("begin_liberate"):
		traffic.call("begin_liberate", int(run.get("district", 0)), String(run.get("slug", "")), int(run.get("block", 0)))
	_PLATOON.note(int(run.get("district", 0)), String(run.get("slug", "")), int(run.get("block", 0)), int(run.get("floors", 1)), run.get("saviors", []))
	run["state"] = "liberating"
	run["left"] = LIBERATE_TIME
	_mark(run)


## The far elevator's doors have shut. The next floor's ride starts. As in
## DistributedSuitInteriorAI.handleAllAboard, a toon who is not in the car is
## no longer part of the run, and their client puts them back on the street.
func _ride_next(run: Dictionary) -> void:
	var riding: Array = []
	for item in run.get("toons", []):
		if item is Dictionary and _aboard(run, int((item as Dictionary).get("id", 0))):
			riding.append(item)
	var left := (run["toons"] as Array).filter(func(toon: Dictionary) -> bool: return not _aboard(run, int(toon.get("id", 0))))
	if is_deep(run) and int(run.get("floor", 0)) > 0:
		left = left.filter(func(toon: Dictionary) -> bool: return int(toon.get("hp", 0)) > 0)
	if String(run.get("place", "")) != "" and not left.is_empty():
		# The others stay in the waiting room and can go down later.
		var stay := run.duplicate(true)
		stay["id"] = _next
		stay["state"] = "resting"
		stay["depart"] = false
		stay["aboard"] = []
		stay["toons"] = left.duplicate(true)
		_next += 1
		_runs.append(stay)
		run["spot"] = _next
		_next += 1
	run["toons"] = riding
	var story := int(run.get("floor", 0)) + 1
	run["floor"] = story
	run["room"] = room_for(run, story)
	run["cogs"] = []
	run["fight"] = 0
	run["state"] = "riding"
	run["left"] = RIDE_TIME
	run["depart"] = false
	run["aboard"] = []
	_plan_floor(run)
	_mark(run)


## The clock runs until every toon is in the car or it reaches 0. Either way
## depart is set, which holds the car for the last walk-in and shuts the doors.
func _tick_floorboard(run: Dictionary, delta: float) -> void:
	run["left"] = maxf(float(run.get("left", 0.0)) - delta, 0.0)
	run["grace"] = maxf(float(run.get("grace", 0.0)) - delta, 0.0)
	if (run.get("aboard", []) as Array).is_empty():
		_reopen_floor(run)
		return
	if not bool(run.get("depart", false)):
		if _all_aboard(run) or float(run["left"]) <= 0.0:
			run["depart"] = true
			run["left"] = float(run["grace"]) + CLOSE_TIME
	elif float(run["left"]) <= 0.0:
		_ride_next(run)
		return
	_mark(run)


func _reopen_floor(run: Dictionary) -> void:
	run["state"] = "resting"
	run["left"] = 0.0
	run["depart"] = false
	run["aboard"] = []
	_mark(run)


func _aboard(run: Dictionary, peer: int) -> bool:
	return (run.get("aboard", []) as Array).has(peer)


## A toon who went sad on this floor is not coming, so nobody waits for them.
func _all_aboard(run: Dictionary) -> bool:
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if int(toon.get("hp", 0)) > 0 and not _aboard(run, int(toon.get("id", 0))):
			return false
	return true


## DistributedElevatorInt. The first toon into the far car starts its
## countdown. The others board one at a time while it runs.
func next_floor(district: int, slug: String, block: int, peer: int) -> void:
	if not ToonNet.is_authority() or peer < 0 or block == 0:
		return
	var run := _run_with(district, slug, block, peer)
	if run.is_empty() or not _has(run, peer):
		return
	var state := String(run.get("state", ""))
	if state == "resting":
		run["state"] = "floorboard"
		run["left"] = BOARD_TIME
		run["depart"] = false
		run["aboard"] = []
	elif state != "floorboard" or bool(run.get("depart", false)) or _aboard(run, peer):
		return
	(run["aboard"] as Array).append(peer)
	run["grace"] = 1.0
	_mark(run)


## Hop off puts that toon back in the room. The clock keeps running for anyone
## still in the car. With nobody left in it, the car waits again.
func floor_hop(district: int, slug: String, block: int, peer: int) -> void:
	if not ToonNet.is_authority() or peer < 0 or block == 0:
		return
	var run := _run_with(district, slug, block, peer)
	if run.is_empty() or String(run.get("state", "")) != "floorboard" or bool(run.get("depart", false)):
		return
	if not _aboard(run, peer):
		return
	(run["aboard"] as Array).erase(peer)
	if (run["aboard"] as Array).is_empty():
		_reopen_floor(run)
		return
	_mark(run)


func _floor_cogs(run: Dictionary) -> Dictionary:
	if is_deep(run):
		return _deep_cogs(run)
	if String(run.get("place", "")) != "":
		var plan := _boss_cogs(run)
		if not run.has("tough"):
			run["tough"] = bool(run.get("hard", false))
		if bool(run["tough"]):
			for row: Dictionary in (plan["active"] as Array) + (plan["reserves"] as Array):
				if bool(row.get("boss", false)):
					row["harder"] = true
		return plan
	var story := int(run.get("floor", 0))
	var top := story + 1 >= int(run.get("floors", 1))
	var office := bool(run.get("cogdo", false))
	var depts := _RULES.departments(String(run.get("mix", "")))
	var levels := _office_levels(run, story) if office else _building_levels(run, story, depts, top)
	levels.sort()
	if top:
		levels.append(_RULES.star_boss(int(run.get("office_stars", 1))) if office else _RULES.boss_level(int(run.get("difficulty", 0)), depts))
	var num_active := randi_range(mini(_RULES.least_at_start(depts), levels.size()), mini(4, levels.size()))
	# The boss is second in line, or first when it starts alone.
	var leader := mini(1, num_active - 1) if top else -1
	if top and levels.size() > 1:
		var boss_at := levels.size() - 1
		var spot := num_active - 1 - leader
		var swapped := levels[spot]
		levels[spot] = levels[boss_at]
		levels[boss_at] = swapped
	var active_levels: Array = []
	for index in range(num_active - 1, -1, -1):
		active_levels.append(levels[index])
	var reserve_levels: Array = []
	for index in range(num_active, levels.size()):
		reserve_levels.append(levels[index])
	var chances: Array = []
	for _index in reserve_levels.size():
		chances.append(randi_range(1, 100))
	chances.sort()
	var kind := "penthouse" if office else room_kind(story, int(run.get("floors", 1)))
	var origin := room_origin(int(run.get("block", 0)))
	var active: Array = []
	for index in active_levels.size():
		var made := _suit(run, int(active_levels[index]), index, _stand(origin, kind, index, String(run.get("mix", "")) != "", String(run.get("track", "")) == "p"), story, office and index == leader)
		if not made.is_empty():
			active.append(made)
	var heads := _stand_headings(kind, active.size())
	for index in active.size():
		(active[index] as Dictionary)["from_h"] = float(heads[index])
	var reserves: Array = []
	for index in reserve_levels.size():
		var made := _suit(run, int(reserve_levels[index]), active.size() + index, _out_seat(origin, kind, index), story)
		if made.is_empty():
			continue
		made["join"] = int(chances[index])
		made["from_h"] = 180.0
		reserves.append(made)
	var out := origin + Vector3(0.0, 0.0, -_room_depth(kind))
	return {"active": active, "reserves": reserves, "room": kind, "out": [out.x, out.y, out.z]}


## The levels on one floor of a Cog building, before its boss. More departments bring more
## Cogs, and higher ones.
func _building_levels(run: Dictionary, story: int, depts: int, top: bool) -> Array[int]:
	var info: Dictionary = _BLDG[clampi(int(run.get("difficulty", 0)), 0, _BLDG.size() - 1)]
	var levels := _spend_pool(info, story, _RULES.more_cogs(depts))
	# A shared building's fight never starts with only a few Cogs.
	while levels.size() + int(top) < _RULES.least_at_start(depts):
		levels.append(randi_range(int(info["suit_min"]), int(info["suit_max"])))
	for index in levels.size():
		levels[index] = _RULES.floor_level(levels[index], depts, top)
	return levels


## A Field Office has as many Cogs as a Cog building of about its strength. Its stars set
## their levels.
func _office_levels(run: Dictionary, story: int) -> Array[int]:
	var stars := int(run.get("office_stars", 1))
	var levels := _spend_pool(_BLDG[clampi(_RULES.pool_row(stars), 0, _BLDG.size() - 1)], story, 1.0)
	var span := _RULES.star_cogs(stars)
	for index in levels.size():
		levels[index] = randi_range(span.x, span.y)
	return levels


## Rolls Cogs until the floor's pool of levels runs out.
func _spend_pool(info: Dictionary, story: int, scale: float) -> Array[int]:
	var mults: Array = info.get("mult", [1.0])
	var mult := float(mults[mini(story, mults.size() - 1)])
	var pool := _round_fairly(float(randi_range(int(float(info["pool_min"]) * mult), int(float(info["pool_max"]) * mult))) * scale)
	var suit_min := int(info["suit_min"])
	var suit_max := int(info["suit_max"])
	var levels: Array[int] = []
	while pool >= suit_min and levels.size() < _MOST_COGS:
		var picked := randi_range(suit_min, mini(pool, suit_max))
		levels.append(picked)
		pool -= picked
	return levels


## 11.5 is 11 half of the time and 12 the other half, so a small bonus is never lost.
func _round_fairly(amount: float) -> int:
	var whole := floori(amount)
	return whole + int(randf() < amount - float(whole))


## One floor of a Cog Stronghold. See deep_offices.gd for what is on it.
func _deep_cogs(run: Dictionary) -> Dictionary:
	var id := String(run["place"])
	var about := _PLACES.of(id)
	var boss: Dictionary = about["boss"]
	var story := int(run.get("floor", 0))
	var party := clampi((run["toons"] as Array).size(), 1, MAX_TOONS)
	var origin := room_at(run)
	var deep := Vector3(0.0, 0.0, -_DEEP.depth(_DEEP.room(id, story)))
	var number := 11000000 + posmod(int(run["id"]), 9000) * 100 + story * 12
	var active: Array = []
	var reserves: Array = []
	for want: Dictionary in _DEEP.plan(id, story, party):
		var index := active.size() + reserves.size()
		var first := int(want["wave"]) == 0
		var spot := _stand(origin, "office", active.size(), false, true) if first else origin + deep + (_out_seat(Vector3.ZERO, "", reserves.size()) + Vector3(0.0, 0.0, _room_depth("")))
		var cog := _cog_by_code(String(boss["code"])) if bool(want["boss"]) else _deep_cog(String(about["track"]), int(want["type"]))
		if cog.is_empty():
			continue
		cog["level"] = int(want["level"])
		# Everybody in here works for the Chairman, the boss too.
		cog["henchman"] = true
		if bool(want["boss"]):
			cog["level"] = _PARTY.level(int(boss["level"]), party)
		elif bool(want["bare"]):
			StreetSuits.dress_skeleton(cog)
		elif bool(want["twice"]):
			StreetSuits.dress_v2(cog)
		var row := _cog_row(cog, number + index, spot)
		if bool(want["boss"]):
			var big := float(boss["size"])
			var more: Vector2i = boss["more_hp"]
			row.merge({
				"name": String(boss["name"]), "titled": true, "boss": true, "harder": true, "keeps_size": true, "size": big,
				"height": float(cog.get("height", 8.0)) * big, "more_hp": more.x + more.y * (party - 1),
			}, true)
		if first:
			active.append(row)
			continue
		row["wave"] = int(want["wave"])
		row["join"] = 100
		row["from_h"] = 180.0
		reserves.append(row)
	var heads := _stand_headings("office", active.size())
	for index: int in active.size():
		(active[index] as Dictionary)["from_h"] = float(heads[index])
	var out := origin + deep
	return {"active": active, "reserves": reserves, "room": _DEEP.room(id, story), "out": [out.x, out.y, out.z]}


func _deep_cog(track: String, type: int) -> Dictionary:
	var same := _catalog.filter(func(cog: Variant) -> bool: return cog is Dictionary and String((cog as Dictionary).get("dept", "")) == track and int((cog as Dictionary).get("type", 0)) == type)
	return (same.pick_random() as Dictionary).duplicate() if not same.is_empty() else _pick_cog(track, type).duplicate()


## A mini-boss sends its crew first: two of them for one Toon, never more at a time than
## there are Toons, and one more for each friend. Then it comes up itself, with a helper
## for each friend.
func _boss_cogs(run: Dictionary) -> Dictionary:
	# Only when somebody in the lift has a Bounty on him. Anyone else fights the boss of the story.
	run["scale"] = _SCALE.of(String(run["place"]), run["toons"])
	if String(run["place"]) == _PLACES.CRITIC:
		return _show_cogs(run)
	if String(run["place"]) == _PLACES.AUDITOR:
		return _night_cogs(run)
	if String(run["place"]) == _PLACES.LAWBOT:
		return _night_cogs(run, 9000000, "in_snap")
	if String(run["place"]) == _PLACES.MANAGER:
		return _night_cogs(run, 9500000, "in_timber")
	if String(run["place"]) == _PLACES.BLANKET:
		return _night_cogs(run, 10500000, "in_leak")
	if String(run["place"]) == _PLACES.PRESSURE:
		return _night_cogs(run, 11000000, "in_steam")
	if String(run["place"]) == _PLACES.SWEEP:
		return _night_cogs(run, 12000000, "in_dust")
	if String(run["place"]) == _PLACES.LOCKOUT:
		return _night_cogs(run, 13000000, "in_lock")
	if String(run["place"]) == _PLACES.MASTERMIND:
		return _night_cogs(run, 10000000, "")
	var about := _PLACES.of(String(run["place"]))
	var boss: Dictionary = about["boss"]
	var crew: Vector2i = about["crew"]
	var party := clampi((run["toons"] as Array).size(), 1, MAX_TOONS)
	var origin := room_at(run)
	var active: Array = []
	var reserves: Array = []
	for index in party * 2 + 1:
		var leads := index == party + 1
		var cog := _cog_by_code(String(boss["code"])) if leads else _pick_crew(run, String(about["track"]), randi_range(crew.x, crew.y))
		if cog.is_empty():
			continue
		cog = cog.duplicate()
		cog["level"] = _boss_level(run, boss) if leads else _crew_level(run, int(cog.get("type", 1)), randi_range(crew.x, crew.y))
		var first := index < party
		var spot := _stand(origin, "office", active.size(), false, true) if first else _out_seat(origin, "office", index)
		var row := _cog_row(cog, 800000 + posmod(int(run["id"]), 9000) * 10 + index, spot)
		if leads:
			for key: String in ["name", "outfit"]:
				row[key] = String(boss[key])
			row["titled"] = true
			row["boss"] = true
			var more: Vector2i = boss.get("more_hp", Vector2i.ZERO)
			row["more_hp"] = more.x + more.y * (party - 1)
			_SCALE.put_on(row, run["scale"])
		if first:
			active.append(row)
			continue
		row["wave"] = 1 if index < party + 1 else 2
		row["join"] = 100
		row["from_h"] = 180.0
		reserves.append(row)
	var heads := _stand_headings("office", active.size())
	for index in active.size():
		(active[index] as Dictionary)["from_h"] = float(heads[index])
	var out := origin + Vector3(0.0, 0.0, -_room_depth("office"))
	return {"active": active, "reserves": reserves, "room": "office", "out": [out.x, out.y, out.z]}


## The Critic is there from the start, at his desk. A few Cogs are on the floor with him, more
## wait for the acts to come, and nine sit in the seats for the finale. See tough_crowd.gd.
func _show_cogs(run: Dictionary) -> Dictionary:
	var about := _PLACES.of(String(run["place"]))
	var boss: Dictionary = about["boss"]
	var party := clampi((run["toons"] as Array).size(), 1, MAX_TOONS)
	var origin := room_at(run)
	# Every other mini-boss has ten numbers for its Cogs, and this one needs more.
	var number := 8000000 + posmod(int(run["id"]), 9000) * 50
	var levels: Array = _CROWD.levels(party)
	var active: Array = []
	var reserves: Array = []
	for index: int in _CROWD.on_stage(party) * _CROWD.ACT_COUNT:
		var first := index < _CROWD.on_stage(party)
		var spot := _stand(origin, "office", index, false, true) if first else _out_seat(origin, "office", index)
		var range_of: Vector2i = levels[0]
		var row := _show_row(run, String(about["track"]), randi_range(range_of.x, range_of.y), number + 1 + index, spot)
		if first:
			active.append(row)
			continue
		row["from_h"] = 180.0
		reserves.append(row)
	var heads := _stand_headings("office", active.size())
	for index in active.size():
		(active[index] as Dictionary)["from_h"] = float(heads[index])
	var seats := range(_PLACES.SEATS)
	seats.shuffle()
	for index: int in _CROWD.GUESTS:
		var seat := int(seats[index])
		var row := _show_row(run, String(about["track"]), int(levels[1]), number + 30 + index, origin + _PLACES.seat_at(seat))
		row["seat"] = seat
		row["from_h"] = _PLACES.SEAT_FACES
		reserves.append(row)
	var star := _cog_by_code(String(boss["code"]))
	star["level"] = _boss_level(run, boss)
	var desk := origin + _PLACES.DESK
	var lead := _cog_row(star, number, desk)
	for key: String in ["name", "outfit"]:
		lead[key] = String(boss[key])
	var more: Vector2i = boss["more_hp"]
	lead.merge({
		"titled": true, "boss": true, "immune": true, "more_hp": more.x + more.y * (party - 1),
		"perch": [desk.x, desk.y, desk.z, _PLACES.DESK_FACES], "from_h": _PLACES.DESK_FACES,
	})
	_SCALE.put_on(lead, run["scale"])
	active.append(lead)
	var out := origin + Vector3(0.0, 0.0, -_room_depth("office"))
	return {"active": active, "reserves": reserves, "room": "office", "out": [out.x, out.y, out.z], "crowd": randi()}


## The Night Auditor's night shift: two clerks and one more for each Toon, never more at a time
## than there are Toons. Then he comes up with a helper for each Toon, up to three, and one last
## clerk waits until he turns the lights off. See night_audit.gd. The Abominable Lawbot's court
## works the same way, and his last bailiff waits for the cold snap. See cold_snap.gd.
## first_number has to be different for each boss.
func _night_cogs(run: Dictionary, first_number := 8500000, waits := "in_dark") -> Dictionary:
	var about := _PLACES.of(String(run["place"]))
	var boss: Dictionary = about["boss"]
	var crew: Vector2i = about["crew"]
	var party := clampi((run["toons"] as Array).size(), 1, MAX_TOONS)
	var origin := room_at(run)
	# He needs more than the ten numbers the other mini-bosses have.
	var number := first_number + posmod(int(run["id"]), 9000) * 50
	var shift := party + 2
	var helpers := mini(party, 3)
	var last := ceili(float(shift) / float(party))
	var active: Array = []
	var reserves: Array = []
	# The Mastermind grows his last helpers himself, two crops of them. See think_tank.gd.
	var tubes := 2 * helpers if waits == "" else int(about.get("waiting", 1))
	for index: int in shift + helpers + 1 + tubes:
		var leads := index == shift
		var first := index < party
		var spot := _stand(origin, "office", active.size(), false, true) if first else _out_seat(origin, "office", index)
		var row: Dictionary
		if leads:
			var star: Dictionary = _BOARD.MASTERMIND.duplicate() if String(run["place"]) == _PLACES.MASTERMIND else _cog_by_code(String(boss["code"])).duplicate()
			star["level"] = _boss_level(run, boss)
			row = _cog_row(star, number + index, spot)
			if boss.has("size"):
				row["size"] = float(boss["size"])
				row["height"] = float(star["height"]) * float(boss["size"])
				row["head_tall"] = float(star.get("head_tall", 0.0)) * float(boss["size"])
			for key: String in ["name", "outfit"]:
				row[key] = String(boss[key])
			var more: Vector2i = boss["more_hp"]
			row.merge({"titled": true, "boss": true, "more_hp": more.x + more.y * (party - 1)}, true)
			_SCALE.put_on(row, run["scale"])
			if String(run["place"]) == _PLACES.MANAGER:
				# He doesn't take the lift. He is in his chair the whole time.
				var stands := origin + _PLACES.CHAIR_STANDS
				row["pos"] = [stands.x, stands.y, stands.z]
			if String(run["place"]) in [_PLACES.PRESSURE, _PLACES.LOCKOUT]:
				# He comes out of his own furnace, once the door lets go of him. The Lockout's is a vault.
				var pops := origin + _PLACES.FURNACE_STANDS
				row["pos"] = [pops.x, pops.y, pops.z]
			if String(run["place"]) == _PLACES.SWEEP:
				# He slides all the way down the room first, until he is nose to nose with the Toons.
				var stops := origin + _PLACES.SWEEP_STANDS
				row["pos"] = [stops.x, stops.y, stops.z]
			if String(run["place"]) == _PLACES.MASTERMIND:
				# He has been behind his scarecrow all along.
				var hides := origin + _PLACES.CROW_STANDS
				row["pos"] = [hides.x, hides.y, hides.z]
		else:
			row = _show_row(run, String(about["track"]), randi_range(crew.x, crew.y), number + index, spot)
		if first:
			active.append(row)
			continue
		row["wave"] = floori(float(index) / float(party)) if index < shift else last
		if index > shift + helpers:
			if waits == "":
				row["in_tube"] = 2
				row["batch"] = 1 if index <= shift + helpers * 2 else 2
			else:
				row[waits] = true
				if waits == "in_dust":
					_DUST.make_dusty(row)
		row["join"] = 100
		row["from_h"] = 180.0
		if leads and String(run["place"]) == _PLACES.MANAGER:
			row["from_h"] = _PLACES.CHAIR_FACES
		if leads and String(run["place"]) in [_PLACES.PRESSURE, _PLACES.LOCKOUT]:
			row["from_h"] = _PLACES.FURNACE_FACES
		if leads and String(run["place"]) == _PLACES.MASTERMIND:
			row["from_h"] = _PLACES.CROW_FACES
		reserves.append(row)
	var heads := _stand_headings("office", active.size())
	for index: int in active.size():
		(active[index] as Dictionary)["from_h"] = float(heads[index])
	var out := origin + Vector3(0.0, 0.0, -_room_depth("office"))
	return {"active": active, "reserves": reserves, "room": "office", "out": [out.x, out.y, out.z]}


## "least" is the lowest level this kind of Cog can have, for when the group gets smaller.
func _show_row(run: Dictionary, track: String, level: int, number: int, spot: Vector3) -> Dictionary:
	var cog := _pick_crew(run, track, level).duplicate()
	var least := int(cog.get("type", 1))
	cog["level"] = _crew_level(run, least, level)
	var row := _cog_row(cog, number, spot)
	row["least"] = least
	return row


func _suit(run: Dictionary, level: int, index: int, spot: Vector3, story: int, leads := false) -> Dictionary:
	var cog := _invade(StreetSuits.row_track(run), run, level, leads)
	if cog.is_empty():
		return {}
	return _cog_row(cog, 700000 + int(run.get("block", 0)) * 80 + story * 16 + index, spot)


func _cog_row(cog: Dictionary, number: int, spot: Vector3) -> Dictionary:
	var row := {
		"id": number,
		"code": String(cog.get("code", "f")),
		"name": String(cog.get("name", "Cog")),
		"dept": String(cog.get("dept", "c")),
		"body": String(cog.get("body", "c")),
		"height": float(cog.get("height", 4.0)),
		"level": int(cog.get("level", 1)),
		"type": int(cog.get("type", 1)),
		"skeleton": bool(cog.get("skeleton", false)),
		"revives": int(cog.get("revives", 0)),
		"version": int(cog.get("version", 0)),
		"laser": bool(cog.get("laser", false)),
		"beam": int(cog.get("beam", 0)),
		"waiter": bool(cog.get("waiter", false)),
		"henchman": bool(cog.get("henchman", false)),
		"pos": [spot.x, spot.y, spot.z],
	}
	if String(cog.get("model", "")) != "":
		row["model"] = String(cog["model"])
		row["walk"] = String(cog.get("walk", ""))
		row["neutral"] = String(cog.get("neutral", ""))
		row["landing"] = String(cog.get("landing", ""))
		row["scale"] = float(cog.get("scale", 1.0))
	return row


## The Cog on the front of a department's Field Offices leads the fight in it, even below its
## usual levels.
func _mascot(track: String, level: int) -> Dictionary:
	var cog := _cog_by_code(String(_RULES.MASCOTS.get(track, "")))
	if cog.is_empty():
		return {}
	cog["level"] = level
	return cog


## SuitPlannerInteriorAI.__setupSuitInfo. An invasion, a holiday one too, brings its own Cogs to
## every floor and to a Field Office's fight. The floor's level stays, unless the invaders are
## all of a higher one. leads is the Cog in charge of a Field Office.
func _invade(track: String, run: Dictionary, level: int, leads: bool) -> Dictionary:
	var plan: Dictionary = _HOLIDAYS.plan_at(int(run.get("district", 0)), _zone_of(String(run.get("slug", ""))))
	var shown := maxi(level, int(plan.get("level", 0)))
	if bool(plan.get("all", false)):
		track = String(StreetSuits.ALL_DEPTS.pick_random())
	elif String(plan.get("dept", "")) != "":
		track = String(plan["dept"])
	var chosen := _cog_by_code(String(plan.get("code", "")))
	if not chosen.is_empty():
		shown = _LEVELS.fit(int(chosen.get("type", 1)), shown)
	elif leads:
		chosen = _mascot(track, shown)
	if chosen.is_empty():
		chosen = _pick_cog(track, shown).duplicate()
	if chosen.is_empty():
		return {}
	StreetSuits.dress_plan(chosen, plan)
	chosen["level"] = shown
	return chosen


func _cog_by_code(code: String) -> Dictionary:
	for item in _catalog:
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return (item as Dictionary).duplicate()
	return {}


## DistributedSuitInterior.SuitHs. Two or fewer cogs all face 170.
func _stand_headings(kind: String, count: int) -> Array:
	var heads: Array = []
	if count <= 2:
		for _index in count:
			heads.append(170.0)
		return heads
	var authored: Array = [75.0, 170.0, -91.0, -44.0]
	if kind == "hall":
		authored = [170.0, 56.0, -52.0, 10.0]
	elif kind == "office" or kind == "penthouse":
		authored = [170.0, 120.0, 12.0, 38.0]
	for index in count:
		heads.append(float(authored[mini(index, authored.size() - 1)]))
	return heads


func _stand(origin: Vector3, kind: String, index: int, shared: bool = false, proto: bool = false) -> Vector3:
	var spots: Array[Vector3] = [
		Vector3(0.0, 0.0, -15.0), Vector3(10.0, 0.0, -20.0),
		Vector3(-7.0, 0.0, -24.0), Vector3(-10.0, 0.0, 0.0),
	]
	if kind == "hall":
		spots = [
			Vector3(0.0, 0.0, -18.0), Vector3(10.0, 0.0, -12.0),
			Vector3(-9.0, 0.0, -11.0), Vector3(-3.0, 0.0, -13.0),
		]
	elif kind == "penthouse":
		# BossOffice_SuitPositions. The fourth stands clear of the bookcase.
		spots = [
			Vector3(0.0, 0.0, -15.0), Vector3(10.0, 0.0, -20.0),
			Vector3(-10.0, 0.0, -6.0), Vector3(-10.0, 0.0, -30.0),
		]
	elif kind == "office":
		spots = [
			Vector3(0.0, 0.0, -15.0), Vector3(10.0, 0.0, -20.0),
			Vector3(-10.0, 0.0, -6.0), Vector3(-17.0, 11.0, -34.0),
		]
		if shared:
			# The gallery's stairs reach further into the room, so the first
			# three stand between them. The fourth is on the upper deck. The boss is
			# the second, close to the middle so its close-up is clear of the stairs.
			spots = [
				Vector3(0.0, 0.0, -15.0), Vector3(3.5, 0.0, -20.0),
				Vector3(-5.5, 0.0, -9.0), Vector3(-16.0, 12.0, -30.0),
			]
		elif proto:
			# The launch room is flat, so nobody waits up on a balcony.
			spots[3] = Vector3(-10.0, 0.0, -28.0)
	return origin + spots[mini(index, spots.size() - 1)]


func _out_seat(origin: Vector3, kind: String, index: int) -> Vector3:
	var seats: Array[Vector3] = [
		Vector3(-1.5, 0.1, -5.0), Vector3(1.5, 0.1, -5.0),
		Vector3(-2.5, 0.1, -3.0), Vector3(2.5, 0.1, -3.0),
	]
	return origin + Vector3(0.0, 0.0, -_room_depth(kind)) + seats[index % seats.size()]


func _room_depth(kind: String) -> float:
	if kind == "hall":
		return 40.0
	if kind == "office":
		return 37.5
	if kind == "penthouse":
		return 49.06
	return 30.0


## A random Cog of this department for a level. If the department has none of the tier that
## was picked, it is one of the closest tier it does have.
func _pick_cog(dept: String, level: int) -> Dictionary:
	var tier := _LEVELS.pick_type(level)
	var found: Array = []
	var gap := 0
	for item: Variant in _catalog:
		if not (item is Dictionary) or String((item as Dictionary).get("dept", "")) != dept:
			continue
		var off := absi(int((item as Dictionary).get("type", 1)) - tier)
		if found.is_empty() or off < gap:
			found.clear()
			gap = off
		if off == gap:
			found.append(item)
	return {} if found.is_empty() else found.pick_random()


func _boss_level(run: Dictionary, boss: Dictionary) -> int:
	return int((run["scale"] as Dictionary).get("level", boss["level"]))


## One of a mini-boss's Cogs. For a Bounty they are raised with him, and any Cog that can be that
## level may come.
func _pick_crew(run: Dictionary, dept: String, level: int) -> Dictionary:
	var scale: Dictionary = run["scale"]
	return _pick_usual(dept, level) if scale.is_empty() else _pick_cog(dept, maxi(level + int(scale["crew_up"]), 1))


func _crew_level(run: Dictionary, type: int, level: int) -> int:
	var scale: Dictionary = run["scale"]
	return clampi(level, type, type + 4) if scale.is_empty() else _LEVELS.fit(type, level + int(scale["crew_up"]))


## For the mini-bosses' crews, which only have Cogs at their usual levels.
func _pick_usual(dept: String, level: int) -> Dictionary:
	var fits: Array = []
	var same: Array = []
	for item in _catalog:
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		if String(cog.get("dept", "")) != dept:
			continue
		same.append(cog)
		var type := int(cog.get("type", 1))
		if level >= type and level <= type + 4:
			fits.append(cog)
	var pool: Array = fits if not fits.is_empty() else same
	if pool.is_empty():
		return {}
	return pool[randi() % pool.size()]


func _copy_hp(run: Dictionary) -> void:
	var fights := get_node_or_null("../StreetFights")
	if fights == null or not fights.has_method("toon_hp"):
		return
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		var hp := int(fights.call("toon_hp", int(run.get("fight", 0)), int(toon.get("id", 0))))
		if hp >= 0:
			toon["hp"] = hp


func _drop_missing(run: Dictionary) -> void:
	if not ToonNet.networked():
		return
	var here: Array = [1]
	if multiplayer.multiplayer_peer != null:
		for peer in multiplayer.get_peers():
			here.append(int(peer))
		here.append(multiplayer.get_unique_id())
	var kept: Array = []
	var changed := false
	for item in run.get("toons", []):
		var toon: Dictionary = item
		if here.has(int(toon.get("id", 0))):
			kept.append(toon)
		else:
			changed = true
	if changed:
		run["toons"] = kept
		var aboard: Array = []
		for peer: int in run.get("aboard", []):
			if here.has(peer):
				aboard.append(peer)
		run["aboard"] = aboard
		_mark(run)


## The Cogs on this floor are beaten and everybody is free to walk. A mini-boss's waiting room is
## not this yet.
func _between_floors(run: Dictionary) -> bool:
	return String(run.get("state", "")) in ["resting", "floorboard"] and (String(run.get("place", "")) == "" or int(run.get("floor", 0)) > 0)


## A Toon who switched districts between floors is not in this building any more.
func _drop_moved(run: Dictionary) -> void:
	if not _between_floors(run):
		return
	for item: Dictionary in (run["toons"] as Array).duplicate():
		var peer := int(item.get("id", 0))
		if int(ToonNet.latest("toon:%d" % peer).get("district", run["district"])) != int(run["district"]):
			(run["toons"] as Array).erase(item)
			(run.get("aboard", []) as Array).erase(peer)
			_mark(run)


func _building(district: int, slug: String, block: int) -> Dictionary:
	var traffic := _traffic()
	if traffic == null or not traffic.has_method("building_rows"):
		return {}
	for item in traffic.call("building_rows", district, slug):
		if item is Dictionary and int((item as Dictionary).get("block", 0)) == block:
			return item
	return {}


func occupied(district: int, slug: String, block: int) -> bool:
	if _busy(_run_for(district, slug, block)):
		return true
	var snap := ToonNet.latest("runs:%d:%s" % [district, slug])
	var raw: Variant = snap.get("rows", [])
	if not (raw is Array):
		return false
	for item in raw:
		if not (item is Dictionary):
			continue
		var run: Dictionary = item
		if int(run.get("block", 0)) == block and _busy(run):
			return true
	return false


func _busy(run: Dictionary) -> bool:
	if run.is_empty():
		return false
	var state := String(run.get("state", ""))
	return state != "" and state != "victory" and state != "failed" and state != "gone"


## The visit this Toon is on. A mini-boss's building can have more than one.
func _run_with(district: int, slug: String, block: int, peer: int) -> Dictionary:
	for run: Dictionary in _runs:
		if int(run.get("district", -1)) == district and String(run.get("slug", "")) == slug and int(run.get("block", 0)) == block and String(run.get("state", "")) != "gone" and _has(run, peer):
			return run
	return {}


func _run_for(district: int, slug: String, block: int) -> Dictionary:
	for item in _runs:
		var run: Dictionary = item
		if int(run.get("district", -1)) == district and String(run.get("slug", "")) == slug and int(run.get("block", 0)) == block and String(run.get("state", "")) != "gone":
			return run
	return {}


func _open_seat(run: Dictionary) -> int:
	var used := {}
	var index := 0
	for item in run.get("toons", []):
		if item is Dictionary and (item as Dictionary).has("seat"):
			used[int((item as Dictionary).get("seat", index))] = true
		else:
			used[index] = true
		index += 1
	for seat in MAX_TOONS:
		if not used.has(seat):
			return seat
	return index


func _has(run: Dictionary, peer: int) -> bool:
	for item in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			return true
	return false


## The street's number, which its playground comes from.
func _zone_of(slug: String) -> int:
	return _DOORS.street_zone(slug + ".tscn")


func _traffic() -> Node:
	return get_parent()


func _key(run: Dictionary) -> String:
	return "%d:%s" % [int(run.get("district", 0)), String(run.get("slug", ""))]


func cogdo_act(district: int, slug: String, run_id: int, peer: int, op: String, suit: int, x: float, y: float, h: float) -> void:
	if not ToonNet.is_authority():
		return
	var run := _run_by_id(district, slug, run_id)
	if run.is_empty():
		return
	var state := String(run.get("state", ""))
	# The Toon-Up from the maze lands during the ride up.
	if state != "maze" and not (op == "laff" and (state == "mazeend" or state == "riding" or state == "suite")):
		return
	# Laff changes in the maze, and the battle upstairs starts from this list.
	if op == "laff":
		_note_laff(run, peer, suit, int(x))
		return
	if op == "sad":
		_note_laff(run, peer, 0, 0)
		return
	if op == "hit" and (_GAMES.rules(String(run.get("track", "s"))) != null or not _take_hit(run, suit)):
		return
	if op == "memo" and not _take_memo(run, suit):
		return
	if op == "door" and not _take_door(run, peer):
		return
	if op == "drink" and not _take_drink(run, peer, suit):
		return
	var game := _GAMES.rules(String(run.get("track", "s")))
	var game_age := maxf(float(run.get("maze_age", 0.0)) - MAZE_INTRO, 0.0)
	var was_open := float(run.get("maze_open", -1.0)) >= 0.0
	if game != null:
		if not op in ["memo", "door", "drink", "bump"] and not bool(game.call("take", run, peer, op, suit, x, y, h, game_age)):
			return
	elif op != "hit" and op != "memo" and op != "door" and op != "drink" and op != "gag" and op != "throw" and op != "bump":
		return
	var acts: Array = run.get("acts", [])
	# The next step, so no screen has played it yet.
	var stamp := (floorf(game_age / 0.05 + 0.01) + 1.0) * 0.05
	acts.append([op, peer, suit, stamp, x, y, h])
	# In Sellbot's maze every screen counts the Big Cogs itself. The others are told.
	if game != null and not was_open and float(run.get("maze_open", -1.0)) >= 0.0:
		acts.append(["open", 0, 0, stamp, 0.0, 0.0, 0.0])
	run["acts"] = acts
	_publish_acts(run)
	_publish_cogdo(run)
	if op == "door":
		_cogdo_end(run)


func _note_laff(run: Dictionary, peer: int, hp: int, most: int) -> void:
	for item in run.get("toons", []):
		if not (item is Dictionary) or int((item as Dictionary).get("id", 0)) != peer:
			continue
		var toon: Dictionary = item
		if most > 0:
			toon["max_hp"] = most
		toon["hp"] = clampi(hp, 0, int(toon.get("max_hp", 1)))
		if int(toon["hp"]) <= 0 and not toon.has("sad_at"):
			toon["sad_at"] = float(run.get("maze_age", 0.0))
		_mark(run)


func _drop_sad(run: Dictionary) -> void:
	var kept: Array = []
	for item in run.get("toons", []):
		var toon: Dictionary = item
		if toon.has("sad_at") and float(run.get("maze_age", 0.0)) - float(toon["sad_at"]) > MAZE_SAD:
			continue
		kept.append(toon)
	if kept.size() != (run["toons"] as Array).size():
		run["toons"] = kept
		_mark(run)


func _run_by_id(district: int, slug: String, run_id: int) -> Dictionary:
	for item in _runs:
		var run: Dictionary = item
		if int(run.get("district", 0)) == district and String(run.get("slug", "")) == slug and int(run.get("id", -1)) == run_id:
			return run
	return {}


func _take_hit(run: Dictionary, suit: int) -> bool:
	if suit < 0:
		return false
	var hp_map: Dictionary = run.get("maze_hp", {})
	var key := str(suit)
	var have := 1
	if suit < 4:
		have = _RULES.maze_big_hits(_RULES.maze_team(run))
	have = int(hp_map.get(key, have))
	if have <= 0:
		return false
	have -= 1
	hp_map[key] = have
	run["maze_hp"] = hp_map
	if suit < 4 and float(run.get("maze_open", -1.0)) < 0.0 and _bosses_down(hp_map):
		run["maze_open"] = float(run.get("maze_age", 0.0))
	return true


func _bosses_down(hp_map: Dictionary) -> bool:
	for index in 4:
		if int(hp_map.get(str(index), 2)) > 0:
			return false
	return true


func _take_memo(run: Dictionary, memo_id: int) -> bool:
	var taken: Array = run.get("maze_memos", [])
	if taken.has(memo_id):
		return false
	taken.append(memo_id)
	run["maze_memos"] = taken
	return true


## A water cooler gives each Toon one drink for the whole visit.
func _take_drink(run: Dictionary, peer: int, cooler: int) -> bool:
	if cooler < 0 or cooler >= _MOST_COOLERS or not _standing(run, peer):
		return false
	var drinks: Dictionary = run.get("maze_drinks", {})
	var mine: Array = drinks.get(str(peer), [])
	if mine.has(cooler):
		return false
	mine.append(cooler)
	drinks[str(peer)] = mine
	run["maze_drinks"] = drinks
	return true


func _standing(run: Dictionary, peer: int) -> bool:
	return (run.get("toons", []) as Array).any(func(toon: Dictionary) -> bool: return int(toon.get("id", 0)) == peer and int(toon.get("hp", 0)) > 0)


func _take_door(run: Dictionary, peer: int) -> bool:
	# The exit opens when the last big Cog falls.
	if float(run.get("maze_open", -1.0)) < 0.0:
		return false
	var doors: Array = run.get("maze_doors", [])
	if doors.has(peer):
		return false
	if not _standing(run, peer):
		return false
	doors.append(peer)
	run["maze_doors"] = doors
	return true


## The game is over when every toon still standing is in the exit, or the time
## runs out. Running out does not end the visit; it only costs them.
func _cogdo_end(run: Dictionary) -> void:
	if String(run.get("state", "")) != "maze":
		return
	var age := float(run.get("maze_age", 0.0))
	var open_at := float(run.get("maze_open", -1.0))
	var doors: Array = run.get("maze_doors", [])
	var waiting := 0
	var standing := 0
	for item in run.get("toons", []):
		var toon: Dictionary = item
		if int(toon.get("hp", 0)) <= 0:
			continue
		standing += 1
		if not doors.has(int(toon.get("id", 0))):
			waiting += 1
	if standing == 0:
		return
	if waiting == 0:
		_finish_maze(run)
	elif open_at >= 0.0 and age >= open_at + MAZE_EXIT:
		_finish_maze(run)
	elif open_at < 0.0 and age >= MAZE_INTRO + MAZE_LIMIT:
		_finish_maze(run)


func _publish_cogdos(delta: float) -> void:
	_cogdo_gap -= delta
	if _cogdo_gap > 0.0:
		return
	_cogdo_gap = 0.05
	for item in _runs:
		var run: Dictionary = item
		if run.get("cogdo", false) == true and String(run.get("state", "")) == "maze":
			_publish_cogdo(run)


func _publish_cogdo(run: Dictionary) -> void:
	ToonNet.publish("cogdo:%d:%s:%d" % [int(run.get("district", 0)), String(run.get("slug", "")), int(run.get("id", 0))], {
		"age": float(run.get("maze_age", 0.0)),
	})


## Once everybody is out, nobody needs the minigame's clock or its list any more.
func _forget_cogdo(run: Dictionary) -> void:
	var channel := "cogdo:%d:%s:%d" % [int(run.get("district", 0)), String(run.get("slug", "")), int(run.get("id", 0))]
	ToonNet.forget(channel)
	ToonNet.forget(channel + ":acts")


## Everything that has happened in a minigame so far, only sent when something is added to it.
## The clock above goes out twenty times a second, and this list gets long.
func _publish_acts(run: Dictionary) -> void:
	ToonNet.publish("cogdo:%d:%s:%d:acts" % [int(run.get("district", 0)), String(run.get("slug", "")), int(run.get("id", 0))], {
		"acts": run.get("acts", []),
	})


func _mark(run: Dictionary) -> void:
	if String(run.get("place", "")) != "" and _waiting(run):
		_settle_mode(run)
	_dirty[_key(run)] = true
	_wait = 0.0


func _publish(key: String) -> void:
	var rows: Array = []
	var parts := key.split(":", false, 1)
	if parts.size() < 2:
		return
	var district := int(parts[0])
	var slug := parts[1]
	for item in _runs:
		var run: Dictionary = item
		if int(run.get("district", -1)) == district and String(run.get("slug", "")) == slug and String(run.get("state", "")) != "gone":
			rows.append(run)
	ToonNet.publish("runs:" + key, {"rows": rows})
