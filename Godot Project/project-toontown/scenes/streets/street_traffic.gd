extends Node

## Street suits keep walking after you leave. Entering a shop or another
## street unloads the block, and this holds the population until you come back.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PLATOON := preload("res://scenes/streets/toon_platoon.gd")
const WALK_SPEED := 4.8
const FROM_SKY := 6.5
const SKY_HEIGHT := FROM_SKY * WALK_SPEED
const TOTAL_MAX_SUITS := 50
## clearOutToonInterior, then the drop starts. The cog is already inside.
const _CLEAR_OUT := 4.0
## How long a Cog building takes to land, in milliseconds. street_buildings.gd
## plays the drop for this long.
const _LANDED := 9000
## A Field Office that is shut gives its shop back by itself after this long, in milliseconds.
## Nobody can beat it, and ToonTasks send Toons into those shops.
const _SHUT_STAYS := 15 * 60 * 1000
## How long a building takes to turn back into a shop, as in building_runs.gd.
const _TURN_BACK := 8000
const _DEPTS: PackedStringArray = ["c", "l", "m", "s"]
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _BUILDINGS := preload("res://scenes/streets/street_buildings.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")

## Cogs on a street with nobody on it only move this often, in seconds. They
## still walk just as far. Every street moving on every frame was a quarter of the work.
const _QUIET_STEP := 0.1
## How many streets get their building plan on each frame after the game starts.
const _PLAN_STEP := 3
## How often a district that is still missing its first shared buildings is looked at, in seconds.
const _SEED_STEP := 3.0

var _streets: Dictionary = {}
## How long each quiet street has been waiting for its next move.
var _late: Dictionary = {}
var _turn := 0
var _blocks: Dictionary = {}
var _plans: Dictionary = {}
## The streets that still have to be planned after the start, as [district, slug].
var _plan_left: Array = []
var _plans_begun := false
## Districts that have not been given their first shared buildings yet.
var _county_checked := {}
var _unseeded: Array[int] = []
var _seed_wait := 0.0
## The street files that say which shops there are, by street.
static var _street_files: Dictionary = {}
var _doors: Dictionary = {}
var _actors: Dictionary = {}
## A street the local scene is showing. The data sim must not plan that one too.
var _live: Dictionary = {}
const _STATE_PATH := "user://street_state.json"
var _remembered := false
var _dirty := false
var _save_wait := 2.0
## The save is put together one street per frame. All of them at once held the
## server still for a moment, every time.
var _save_left: Array = []
var _save_text: Dictionary = {}
var _save_blocks := ""
var _live_text: Dictionary = {}
## Which piece of the save comes next, after the streets. 0 when none is under way.
var _save_step := 0
## Set while the Reload button is putting the same suits back. The street
## that is closing must not park an empty roster over them.
var _keep_spawns := false
## A parked street whose saved invasion was already gone when this process started.
var _invasion_adopted: Dictionary = {}
var _dress_left: Dictionary = {}


func _ready() -> void:
	var pool := Node3D.new()
	pool.name = "CogPool"
	add_child(pool)
	var sim := Node.new()
	sim.name = "SuitSim"
	add_child(sim)
	var fights: Node = load("res://scenes/battle/street_fights.gd").new()
	fights.name = "StreetFights"
	add_child(fights)
	var factory: Node = load("res://scenes/cog_hq/factory_board.gd").new()
	factory.name = "FactoryBoard"
	add_child(factory)
	var mint: Node = load("res://scenes/cog_hq/mint_board.gd").new()
	mint.name = "MintBoard"
	add_child(mint)
	var office: Node = load("res://scenes/cog_hq/office_board.gd").new()
	office.name = "OfficeBoard"
	add_child(office)
	var course: Node = load("res://scenes/cog_hq/course_board.gd").new()
	course.name = "CourseBoard"
	add_child(course)
	var watch: Node = load("res://scenes/cog_nation/light_watch.gd").new()
	watch.name = "LightWatch"
	add_child(watch)
	var trips: Node = _TRIPS.new()
	trips.name = "FacilityTrips"
	add_child(trips)
	var runs: Node = load("res://scenes/buildings/building_runs.gd").new()
	runs.name = "BuildingRuns"
	add_child(runs)
	var party: Node = load("res://scenes/cog_hq/boarding_party.gd").new()
	party.name = "BoardingParty"
	add_child(party)
	var group_ui: Node = load("res://scenes/toons/boarding_group.gd").new()
	group_ui.name = "BoardingGroup"
	add_child(group_ui)


func keep_actor(code: String, suit: Node) -> void:
	if suit == null or not is_instance_valid(suit) or code.is_empty():
		return
	var held := 0
	for key in _actors:
		var list: Array = _actors[key]
		held += list.size()
	if held >= TOTAL_MAX_SUITS:
		suit.queue_free()
		return
	var waiting: Array = _actors.get(code, [])
	waiting.append(suit)
	_actors[code] = waiting
	var holder := get_node_or_null("CogPool")
	if holder != null and suit.get_parent() != holder:
		if suit.is_inside_tree():
			suit.reparent(holder)
		else:
			if suit.get_parent() != null:
				suit.get_parent().remove_child(suit)
			holder.add_child(suit)


func take_actor(code: String) -> Node:
	var waiting: Array = _actors.get(code, [])
	if waiting.is_empty():
		return null
	var suit: Variant = waiting.pop_back()
	_actors[code] = waiting
	if suit is Node and is_instance_valid(suit):
		var node := suit as Node
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		return node
	return null


func hold(district: int, slug: String, record: Dictionary) -> void:
	if _keep_spawns or slug.is_empty():
		return
	remember_state()
	var key := _key(district, slug)
	record["district"] = district
	record["slug"] = slug
	_live.erase(key)
	_streets[key] = record
	_touch()


func claim(district: int, slug: String) -> Dictionary:
	_keep_spawns = false
	remember_state()
	var key := _key(district, slug)
	_live[key] = true
	if not _streets.has(key):
		return {}
	var record: Dictionary = _streets[key]
	_streets.erase(key)
	return record


## doSummonSingleCog. The live street draws it. Any other street keeps the
## suit in the parked record so the players standing there can play it.
func summon(district: int, slug: String, query: String, level: int, near: Vector3) -> void:
	if not ToonNet.is_authority() or slug.is_empty():
		return
	var scene := get_tree().current_scene
	if scene != null:
		var live := scene.get_node_or_null("StreetSuits")
		if live != null and bool(live.get("visuals")) and String(live.get("street_slug")) == slug and int(live.get("district_id")) == district:
			live.call("summon_named", query, level, near)
			return
	var key := _key(district, slug)
	if not _streets.has(key):
		ensure(district, slug)
	if not _streets.has(key):
		return
	var record: Dictionary = _streets[key]
	var parsed := StreetSuits.parse_summon(query)
	if String(parsed.get("conflict", "")) != "":
		return
	var cog := StreetSuits.match_cog(record.get("catalog", []), String(parsed["name"]))
	if cog.is_empty():
		return
	StreetSuits.dress_summon(cog, parsed, _zone_of(slug))
	var cog_type := int(cog.get("type", 1))
	var rolled := cog_type
	var levels: Array = record.get("levels", [])
	if level > 0:
		rolled = level
	elif not levels.is_empty():
		rolled = int(levels[randi() % levels.size()])
	cog["level"] = _COG_LEVELS.fit(cog_type, rolled)
	var route: PackedInt32Array = record.get("route", PackedInt32Array())
	var points: Array = record.get("points", [])
	if route.size() < 2:
		return
	inject_suit(district, slug, cog, _nearest_slot(points, route, near))


## Sends a Cog down right at a spot. See StreetSuits.drop_job. False when it is too crowded.
func drop_in(district: int, slug: String, at: Vector3) -> bool:
	if not ToonNet.is_authority():
		return false
	var live := _live_suits() as StreetSuits
	if live != null and live.street_slug == slug and live.district_id == district:
		return live.drop_in(at)
	var key := _key(district, slug)
	if not _streets.has(key):
		return false
	var record: Dictionary = _streets[key]
	var cogs: Array = record.get("cogs", [])
	if cogs.size() >= StreetSuits.CROWDED:
		return false
	var points: Array = record.get("points", [])
	var routes: Array = record.get("routes", [])
	var sent := StreetSuits.drop_job(at, points, routes, _pick(record, 0))
	if sent.is_empty():
		return false
	var job := _fresh(sent["cog"], points, routes[int(sent["route_id"])], int(sent["slot"]))
	job.merge(sent, true)
	cogs.append(job)
	record["cogs"] = cogs
	record.erase("sig")
	_publish_street(key)
	return true


func inject_suit(district: int, slug: String, cog: Dictionary, slot: int) -> void:
	var key := _key(district, slug)
	if not _streets.has(key):
		return
	var record: Dictionary = _streets[key]
	var points: Array = record.get("points", [])
	var route: PackedInt32Array = record.get("route", PackedInt32Array())
	if route.is_empty() or slot < 0 or slot >= route.size():
		return
	var cogs: Array = record.get("cogs", [])
	_loops = record.get("routes", [])
	slot = _roomy_slot(points, route, cogs, slot)
	var ground := _point_at(points, route[slot])
	var net_id := int(cog.get("do_id", 0))
	if net_id == 0:
		net_id = ToonNet.next_id()
		cog["do_id"] = net_id
	cogs.append({
		"cog": cog,
		"do_id": net_id,
		"slot": slot,
		"edges": 0,
		"phase": 0,
		"fly": 0.0,
		"walk": 0.0,
		"idle": 0.0,
		"goal": ground,
		"ground": ground,
		"position": ground + Vector3(0.0, SKY_HEIGHT, 0.0),
		"yaw": 0.0,
		"till": FROM_SKY * 0.5,
		"impact": 0.0,
		"pathed": false,
		"from_building": false,
	})
	record["cogs"] = cogs
	record.erase("sig")
	_publish_street(key)


## A client asked for a street this process is not standing on. Plan it as data
## until a scene claims the record and draws it.
func ensure(district: int, slug: String, _peer := 0) -> void:
	if not ToonNet.is_authority():
		return
	if slug == "sellbot_factory" or slug.begins_with("sellbot_factory:"):
		var board := get_node_or_null("FactoryBoard")
		if board != null and board.has_method("ensure"):
			board.call("ensure", district, slug)
		return
	if _TRIPS.is_slug(slug):
		get_node("FacilityTrips").call("ensure", slug)
		return
	remember_state()
	if not _real(district):
		return
	var key := _key(district, slug)
	if _live.has(key):
		return
	if _streets.has(key):
		_publish_street(key)
		return
	if not StreetSuits.STREETS.has(slug):
		return
	var sim := get_node_or_null("SuitSim")
	var node_name := "%d_%s" % [district, slug]
	if sim == null or sim.get_node_or_null(node_name) != null:
		return
	var node := StreetSuits.new()
	node.name = node_name
	node.json_path = str(StreetSuits.STREETS[slug])
	node.street_slug = slug
	node.visuals = false
	node.district_id = district
	sim.add_child(node)


## A player's game sends the number of its district, and one made up would get its own streets.
func _real(district: int) -> bool:
	var known := ToonNet.district_ids()
	return district == 0 or known.is_empty() or known.has(district)


func building_rows(district: int, slug: String) -> Array:
	var found: Variant = _blocks.get(_key(district, slug), [])
	if found is Array:
		return found
	return []


func keep_buildings(district: int, slug: String, rows: Array) -> void:
	var key := _key(district, slug)
	var kept := rows
	_blocks[key] = kept
	ToonNet.publish("buildings:" + key, {"rows": kept})
	_PLATOON.lose(district, slug, kept)
	if district != 0:
		_touch()


## Plans every street of every district, a few each frame. Without a plan a street that was
## only read from the save never loses another shop, and the floors and shared buildings are
## shared out over the whole district.
func _plan_streets(delta: float) -> void:
	if not _plans_begun:
		_plans_begun = true
		for district in ToonNet.district_ids():
			for slug: String in StreetSuits.ZONE_SLUG.values():
				_plan_left.append([district, slug])
			if not _HOLIDAYS.is_county(district):
				_unseeded.append(district)
	if not _plan_left.is_empty():
		for step in mini(_PLAN_STEP, _plan_left.size()):
			var next: Array = _plan_left.pop_front()
			prepare_buildings(int(next[0]), String(next[1]), _street_file(String(next[1])), false)
		return
	if _unseeded.is_empty():
		return
	_seed_wait -= delta
	if _seed_wait > 0.0:
		return
	for district: int in _unseeded:
		if _HOLIDAYS.building_track(district) == "":
			_unseeded.erase(district)
			_seed_shared(district, true)
			return
	_seed_wait = _SEED_STEP


## The shared buildings a district always has stand from the start. They go to streets that
## still want a building, or to the least crowded one when no street does.
## seen is for when players may be watching: the buildings then drop in like any other.
func _seed_shared(district: int, seen := false) -> void:
	var hoods := _hoods()
	hoods.shuffle()
	for hood in hoods:
		for size in _missing_sizes(district, hood):
			if _RULES.HOOD_SIZES.has(size):
				_seed_one(district, hood, size, seen)
	# An area's bigger ones each go to a random playground of it, and not all to the same one.
	for turn in _RULES.MAX_DEPTS:
		hoods.shuffle()
		for hood in hoods:
			for size in _missing_sizes(district, hood):
				if not _RULES.HOOD_SIZES.has(size) and _seed_one(district, hood, size, seen):
					break


func _seed_one(district: int, hood: int, size: int, seen: bool) -> bool:
	var streets := _streets_of(hood)
	streets.shuffle()
	var over := {}
	for slug in streets:
		var target := int((_plans.get(_key(district, slug), {}) as Dictionary).get("target", 0))
		over[slug] = maxi(_taken(district, slug).size() + 1 - target, 0)
	streets.sort_custom(func(a: String, b: String) -> bool: return int(over[a]) < int(over[b]))
	for slug in streets:
		var picked := _draft(district, slug, _taken(district, slug), size)
		if _RULES.departments(String(picked.get("mix", ""))) != size:
			continue
		if seen:
			start_takeover(district, slug, picked)
			return true
		var rows: Array = building_rows(district, slug).duplicate()
		rows.append(_cog_building_row(picked, "suit", _zone_of(slug)))
		keep_buildings(district, slug, rows)
		return true
	return false


func _hoods() -> Array[int]:
	var found: Array[int] = []
	for zone: int in StreetSuits.ZONE_SLUG:
		if not found.has(_RULES.hood_of(zone)):
			found.append(_RULES.hood_of(zone))
	return found


func _streets_of(hood: int) -> Array[String]:
	var found: Array[String] = []
	for zone: int in StreetSuits.ZONE_SLUG:
		if _RULES.hood_of(zone) == hood:
			found.append(String(StreetSuits.ZONE_SLUG[zone]))
	return found


func _zone_of(slug: String) -> int:
	var zone: Variant = StreetSuits.ZONE_SLUG.find_key(slug)
	return int(zone) if zone != null else 0


## The shops, Cog levels and number of buildings of a street, from its own file.
static func _street_file(slug: String) -> Dictionary:
	if not _street_files.has(slug):
		var path := str(StreetSuits.STREETS.get(slug, "")).replace("_suits.json", "_buildings.json")
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_street_files[slug] = parsed if parsed is Dictionary else {}
	return _street_files[slug]


## The street remembers its quota. Buildings are not taken until a cog arrives. A Cog
## County's street fills up when somebody comes to it.
func prepare_buildings(district: int, slug: String, data: Dictionary, visited := true) -> void:
	if not ToonNet.is_authority():
		return
	remember_state()
	var key := _key(district, slug)
	# A mini-boss's building is always there, so the Cogs leave that shop alone.
	var blocks := _PLACES.free_blocks(slug, data.get("blocks", []))
	var target := 0
	var cogdo_target := 0
	if district != 0:
		target = _BUILDINGS.target_count(blocks.size(), int(data.get("bmin", 0)), int(data.get("bmax", 0)))
		cogdo_target = _BUILDINGS.cogdo_quota(target)
		if _HOLIDAYS.is_county(district):
			target = blocks.size()
			cogdo_target = 0
	if not _plans.has(key):
		_plans[key] = {
			"target": target,
			"cogdo_target": cogdo_target,
			"blocks": blocks,
			"tracks": StreetSuits.shares_of(slug, data.get("tracks", [])),
			"levels": data.get("levels", []),
		}
	else:
		var saved: Dictionary = _plans[key]
		saved["target"] = target
		saved["cogdo_target"] = cogdo_target
		saved["tracks"] = StreetSuits.shares_of(slug, data.get("tracks", []))
		saved["levels"] = data.get("levels", [])
		if (saved.get("blocks", []) as Array).is_empty():
			saved["blocks"] = blocks
		saved["blocks"] = _PLACES.free_blocks(slug, saved["blocks"])
		_plans[key] = saved
	if not _blocks.has(key):
		_blocks[key] = []
	_blocks[key] = _PLACES.free_blocks(slug, _blocks[key])
	_rename_rows(_blocks[key], blocks)
	for row: Variant in _blocks[key]:
		if row is Dictionary:
			(row as Dictionary)["office_stars"] = _BUILDINGS.office_stars(row, _zone_of(slug))
	if visited and _HOLIDAYS.is_county(district):
		_fill_cog_district(district, slug)
	keep_buildings(district, slug, building_rows(district, slug))


## A Cog building saves its shop's name. If the shop has been renamed since, the
## saved building takes the new name.
func _rename_rows(rows: Array, blocks: Array) -> void:
	var titles := {}
	for item in blocks:
		if item is Dictionary:
			titles[int((item as Dictionary).get("block", 0))] = String((item as Dictionary).get("title", ""))
	for item in rows:
		if not (item is Dictionary):
			continue
		var title := String(titles.get(int((item as Dictionary).get("block", 0)), ""))
		if title != "":
			(item as Dictionary)["title"] = title


## newSuitShouldAttemptTakeover. One walking cog is reserved per building still needed.
func claim_takeover(district: int, slug: String) -> Dictionary:
	if not ToonNet.is_authority() or district == 0:
		return {}
	var key := _key(district, slug)
	if not _plans.has(key):
		return {}
	var plan: Dictionary = _plans[key]
	if _HOLIDAYS.is_county(district):
		var blocks: Array = plan.get("blocks", [])
		plan["target"] = blocks.size()
		_plans[key] = plan
	var target := int(plan.get("target", 0))
	if _taken(district, slug).size() >= target:
		return {}
	return _draft(district, slug, _taken(district, slug))


## The plans of the Cogs on their way to take over a shop here. One that is beaten, flies off
## or dances away no longer counts, so its shop is open again.
func claims(district: int, slug: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var cogs: Array = (_streets.get(_key(district, slug), {}) as Dictionary).get("cogs", [])
	var suits := _live_suits()
	if suits != null and int(suits.get("district_id")) == district and String(suits.get("street_slug")) == slug:
		cogs = suits.call("roster")
	for item: Variant in cogs:
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		var take: Variant = cog.get("takeover", {})
		if not (take is Dictionary) or (take as Dictionary).is_empty() or int(cog.get("phase", 1)) in [2, 4]:
			continue
		if String(cog.get("take_stage", "")) != "inside":
			found.append(take)
	return found


## The shops that are Cog buildings or have a Cog coming for them.
func _taken(district: int, slug: String) -> Dictionary:
	var used := {}
	for item: Variant in building_rows(district, slug) + claims(district, slug):
		if item is Dictionary:
			used[int((item as Dictionary).get("block", 0))] = true
	return used


## Every Cog building on a street that the Toons are not already taking back, and every one
## that is on its way.
func _holdings(district: int, slug: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for item: Variant in building_rows(district, slug):
		if item is Dictionary and String((item as Dictionary).get("state", "suit")) != "liberating":
			found.append(item)
	found.append_array(claims(district, slug))
	return found


## How many ordinary buildings of 1 to 5 floors the district has.
func _floor_counts(district: int) -> Array[int]:
	var counts: Array[int] = []
	counts.resize(_RULES.FLOOR_SHARE.size())
	for slug: String in StreetSuits.ZONE_SLUG.values():
		for row in _holdings(district, slug):
			if not bool(row.get("cogdo", false)):
				counts[clampi(int(row.get("floors", 1)), 1, counts.size()) - 1] += 1
	return counts


## The sizes of shared building this playground should have and doesn't. Four and five
## departments are for a whole group of playgrounds.
func _missing_sizes(district: int, hood: int) -> Array[int]:
	var missing: Array[int] = []
	if district == 0 or _HOLIDAYS.is_county(district) or _HOLIDAYS.building_track(district) != "":
		return missing
	var groups: Array[Dictionary] = [{"hoods": [hood], "sizes": _RULES.HOOD_SIZES}]
	for area: Dictionary in _RULES.AREAS:
		if (area["hoods"] as Array).has(hood):
			groups.append(area)
	for group in groups:
		var have := {}
		for other: int in group["hoods"]:
			for slug in _streets_of(other):
				for row in _holdings(district, slug):
					if not bool(row.get("cogdo", false)):
						have[_RULES.departments(String(row.get("mix", "")))] = true
		for size: int in group["sizes"]:
			if not have.has(size):
				missing.append(size)
	return missing


## How many of a Cog County's shops are Field Offices, where one fits.
const _COUNTY_OFFICES := 1.0 / 3.0


## What the Cogs make of the next shop they take on this street: one of the shared buildings
## the playground should always have, a Field Office, or an ordinary building that may be
## shared. One Cog or one department that invades takes every shop for itself, and when all
## five do they share each building. A Cog County has Field Offices in about a third of its
## shops, and doesn't care who is invading. A size asks for exactly that many departments.
## Empty when there is no shop for it.
func _draft(district: int, slug: String, used: Dictionary, size: int = 0, counts: Array[int] = []) -> Dictionary:
	var plan: Dictionary = _plans.get(_key(district, slug), {})
	var levels: Array = plan.get("levels", [])
	var tracks: Array = plan.get("tracks", [])
	var picked := _shop_plan(plan, used)
	if picked.is_empty():
		return {}
	var heights := counts if not counts.is_empty() else _floor_counts(district)
	var zone := _zone_of(slug)
	var county := _HOLIDAYS.is_county(district)
	var forced := _HOLIDAYS.building_track(district)
	var everyone := not county and bool(_HOLIDAYS.plan_for(district).get("all", false))
	if forced != "":
		picked["track"] = forced
	elif everyone:
		tracks = [1, 1, 1, 1, 1]
		picked["track"] = StreetSuits.ALL_DEPTS.pick_random()
	var missing: Array[int] = []
	if size == 0:
		missing = _missing_sizes(district, _RULES.hood_of(zone)).filter(
			func(wanted: int) -> bool: return not (everyone and wanted == 1) and _BUILDINGS.pick_height(levels, heights, _RULES.least_floors(wanted)) > 0)
	if size == 0 and missing.is_empty() and _RULES.office_fits(slug, int(picked["block"])):
		if randf() < _COUNTY_OFFICES if county else _office_next(district, slug):
			_make_office(picked, levels, zone)
			return picked
	if forced != "":
		size = 1
	elif not missing.is_empty():
		size = missing.pick_random()
	elif size == 0:
		size = _BUILDINGS.shared_size(everyone)
		while everyone and size > 2 and _BUILDINGS.pick_height(levels, heights, _RULES.least_floors(size)) == 0:
			size -= 1
	picked["mix"] = _BUILDINGS.shared_mix(String(picked["track"]), tracks, size)
	var floors := _BUILDINGS.pick_height(levels, heights, _RULES.least_floors(_RULES.departments(picked["mix"])))
	if floors == 0:
		# The street has no Cog strong enough for that many departments.
		picked["mix"] = ""
		floors = _BUILDINGS.pick_height(levels, heights)
	picked["floors"] = maxi(floors, 1)
	picked["level"] = _BUILDINGS.level_for(levels, int(picked["floors"]))
	picked["difficulty"] = int(picked["level"]) - 1
	return picked


## A free shop, and the department that comes for it.
func _shop_plan(plan: Dictionary, used: Dictionary) -> Dictionary:
	var shop := _BUILDINGS.open_shop(plan.get("blocks", []), used)
	if shop.is_empty():
		return {}
	var row := StreetSuits.pick_dept(plan.get("tracks", []))
	return {
		"block": int(shop.get("block", 0)),
		"track": _DEPTS[row] if row < _DEPTS.size() else "p",
		"title": String(shop.get("title", "")),
		"pos": shop.get("pos", []),
		"mix": "",
		"cogdo": false,
		"office_stars": 0,
	}


## The Cog on its way is not always the level the plan asked for, such as an invading one. The
## building goes by the Cog's own level, but a level invasion makes none taller than usual. A
## Field Office has its stars already.
func settle_claim(district: int, plan: Dictionary, level: int) -> void:
	if level < 1 or level == int(plan.get("level", 0)) or bool(plan.get("cogdo", false)) or _HOLIDAYS.plan_for(district).has("level"):
		return
	plan["level"] = level
	plan["difficulty"] = level - 1
	var least := _RULES.least_floors(_RULES.departments(String(plan.get("mix", ""))))
	var here: Array = [level]
	if _BUILDINGS.pick_height(here, _floor_counts(district), least) == 0:
		plan["mix"] = ""
		least = 1
	plan["floors"] = _BUILDINGS.pick_height(here, _floor_counts(district), least)


## A ToonTask asks for a Cog building. When the playground has none that would do, the Cogs
## take over a small one on the street of the Toon who asked, or one as tall as the task needs.
## A task about shared buildings gets one with that many departments. here is for a task
## that only counts on this one street.
func task_building(district: int, slug: String, depts: String, floors: int = 1, departments: int = 1, here := false) -> void:
	if not ToonNet.is_authority() or district == 0 or not StreetSuits.STREETS.has(slug):
		return
	var key := _key(district, slug)
	if not _plans.has(key):
		return
	if departments > 1 and _HOLIDAYS.building_track(district) != "":
		return
	var near: Array = [slug] if here else Array(_streets_of(_RULES.hood_of(_zone_of(slug))))
	for other: String in near:
		for item: Variant in building_rows(district, other):
			if item is Dictionary and _task_wants(item, depts, floors, departments):
				return
	var plan: Dictionary = _plans[key]
	var tracks: Array = plan.get("tracks", [])
	var fits := ""
	for index in mini(tracks.size(), _DEPTS.size()):
		if float(tracks[index]) > 0.0 and (depts == "" or depts.contains(_DEPTS[index])):
			fits += _DEPTS[index]
	if depts.contains("p"):
		fits += "p"
	var picked := _shop_plan(plan, _taken(district, slug))
	if picked.is_empty() or fits == "":
		return
	if not fits.contains(String(picked["track"])):
		picked["track"] = fits[randi() % fits.length()]
	picked["mix"] = _BUILDINGS.shared_mix(String(picked["track"]), tracks, departments)
	var wanted := randi_range(1, 2) if floors <= 1 else mini(floors, 5)
	picked["floors"] = maxi(wanted, _RULES.least_floors(departments))
	picked["difficulty"] = _BUILDINGS.difficulty_for_floors(int(picked["floors"]))
	start_takeover(district, slug, picked)


func _task_wants(row: Dictionary, depts: String, floors: int, departments: int = 1) -> bool:
	if bool(row.get("cogdo", false)) or not String(row.get("state", "suit")) in ["suit", "becoming", "clearing"] or int(row.get("floors", 1)) < floors:
		return false
	var has := String(row.get("mix", ""))
	if _RULES.departments(has) < departments:
		return false
	if has == "":
		has = String(row.get("track", ""))
	if depts == "":
		return true
	for letter in depts:
		if has.contains(letter):
			return true
	return false


## DistributedBuilding.enterBecomingToon. The tower is still up while it shrinks.
func begin_liberate(district: int, slug: String, block: int) -> void:
	if not ToonNet.is_authority():
		return
	var rows: Array = []
	var changed := false
	for item in building_rows(district, slug):
		if not (item is Dictionary):
			continue
		var row: Dictionary = (item as Dictionary).duplicate()
		if int(row.get("block", 0)) != block:
			rows.append(row)
			continue
		if String(row.get("state", "")) != "liberating":
			row["state"] = "liberating"
			row["since"] = int(Time.get_unix_time_from_system() * 1000.0)
			changed = true
		rows.append(row)
	if changed:
		keep_buildings(district, slug, rows)


## The toons cleared the top floor. The shop comes back and another takeover can start.
func retake_building(district: int, slug: String, block: int) -> void:
	if not ToonNet.is_authority():
		return
	var rows: Array = []
	for item in building_rows(district, slug):
		if item is Dictionary and int((item as Dictionary).get("block", 0)) == block:
			continue
		rows.append(item)
	keep_buildings(district, slug, rows)
	if _HOLIDAYS.is_county(district):
		_replace_cog_building(district, slug, block)


## A Cog County keeps every shop as a Cog building or a Field Office. Toon HQs are not in the
## block list. A street from before there were Field Offices here starts over once.
func _fill_cog_district(district: int, slug: String) -> void:
	var plan: Dictionary = _plans.get(_key(district, slug), {})
	var blocks: Array = plan.get("blocks", [])
	if blocks.is_empty():
		return
	var key := _key(district, slug)
	if not _county_checked.has(key):
		_county_checked[key] = true
		_blocks[key] = building_rows(district, slug).filter(func(row: Dictionary) -> bool: return bool(row.get("county", false)))
	var used := _taken(district, slug)
	var counts := _floor_counts(district)
	var rows: Array = building_rows(district, slug).duplicate()
	var added := false
	while true:
		var picked := _draft(district, slug, used, 0, counts)
		if picked.is_empty():
			break
		used[int(picked["block"])] = true
		if not bool(picked["cogdo"]):
			counts[int(picked["floors"]) - 1] += 1
		rows.append(_county_row(picked, "suit", slug))
		added = true
	if added:
		keep_buildings(district, slug, rows)


func _replace_cog_building(district: int, slug: String, block: int) -> void:
	var plan: Dictionary = _plans.get(_key(district, slug), {})
	var used := {}
	for item: Variant in plan.get("blocks", []) + building_rows(district, slug):
		if item is Dictionary:
			used[int((item as Dictionary).get("block", 0))] = true
	if not building_rows(district, slug).any(func(row: Variant) -> bool: return row is Dictionary and int((row as Dictionary).get("block", 0)) == block):
		used.erase(block)
	var picked := _draft(district, slug, used)
	if picked.is_empty():
		return
	var rows: Array = building_rows(district, slug).duplicate()
	var row := _county_row(picked, "becoming", slug)
	row["since"] = int(Time.get_unix_time_from_system() * 1000.0)
	rows.append(row)
	keep_buildings(district, slug, rows)


## Marked, so a street that was filled before its district was a Cog County can be told apart.
func _county_row(picked: Dictionary, state: String, slug: String) -> Dictionary:
	var row := _cog_building_row(picked, state, _zone_of(slug))
	row["county"] = true
	return row


func _publish_buildings() -> void:
	var keys: Array = _blocks.keys()
	for key in keys:
		var the_name := String(key)
		if the_name.begins_with("0:"):
			continue
		var at := the_name.find(":")
		if at < 1:
			continue
		var rows: Variant = _blocks.get(the_name, [])
		if rows is Array:
			keep_buildings(int(the_name.substr(0, at)), the_name.substr(at + 1), rows)


## CogdoRatio 0.5 of the street's building quota. FieldOfficeNumFloors is 1 game floor, and
## CogdoLayout adds the executive battle.
func _office_next(district: int, slug: String) -> bool:
	var target := int((_plans.get(_key(district, slug), {}) as Dictionary).get("target", 0))
	if target <= 0:
		return false
	var wanted := _BUILDINGS.cogdo_quota(target)
	var offices := 0
	var ordinary := 0
	for row in _holdings(district, slug):
		if bool(row.get("cogdo", false)):
			offices += 1
		else:
			ordinary += 1
	var need_office := maxi(wanted - offices, 0)
	var need_building := maxi(target - wanted - ordinary, 0)
	var total := need_office + need_building
	return total > 0 and randi() % total < need_office


## A Field Office belongs to the department of the Cog that takes the shop. That Cog is one
## level above the street's strongest, and its level says how many stars there can be.
func _make_office(picked: Dictionary, levels: Array, zone: int) -> void:
	var level := _BUILDINGS.office_level(levels)
	picked["cogdo"] = true
	picked["mix"] = ""
	picked["floors"] = 2
	picked["level"] = level
	picked["difficulty"] = level - 1
	picked["office_stars"] = _RULES.roll_stars(level, zone)


func _cog_building_row(plan: Dictionary, state: String, zone: int) -> Dictionary:
	var mix := String(plan.get("mix", ""))
	return {
		"block": int(plan.get("block", 0)),
		"track": String(plan.get("track", "c")),
		"difficulty": int(plan.get("difficulty", 0)),
		"floors": maxi(int(plan.get("floors", 1)), _RULES.least_floors(_RULES.departments(mix))),
		"title": String(plan.get("title", "")),
		"cogdo": bool(plan.get("cogdo", false)),
		"mix": mix,
		"office_stars": _BUILDINGS.office_stars(plan, zone),
		"layout": int(plan.get("layout", 0)),
		"state": state,
	}


## A building another player's game asks for. Only what a building can be gets through, and
## the shop has to be one the Cogs can take. Empty when it isn't. A Cog Summons is only for
## an ordinary building of one department.
func clean_plan(slug: String, plan: Dictionary, summons: bool) -> Dictionary:
	var block := int(plan.get("block", 0))
	for item: Variant in _PLACES.free_blocks(slug, _street_file(slug).get("blocks", [])):
		if not (item is Dictionary) or int((item as Dictionary).get("block", 0)) != block:
			continue
		var track := _BUILDINGS.track_named(String(plan.get("track", "")).left(1))
		var mix := String(plan.get("mix", "")).left(_RULES.MAX_DEPTS)
		var cogdo := not summons and bool(plan.get("cogdo", false))
		if cogdo and not _RULES.office_fits(slug, block):
			return {}
		if cogdo or summons or not _BUILDINGS.is_mix(mix):
			mix = ""
		return {
			"block": block,
			"track": track if track != "" else "c",
			"mix": mix,
			"cogdo": cogdo,
			"floors": 2 if cogdo else clampi(int(plan.get("floors", 1)), 1, 5),
			"difficulty": clampi(int(plan.get("difficulty", 0)), 0, 9 if cogdo else 8),
			"office_stars": clampi(int(plan.get("office_stars", 0)), 0, _RULES.MAX_STARS) if cogdo else 0,
			"layout": clampi(int(plan.get("layout", 0)), 0, _RULES.LAYOUTS) if cogdo else 0,
			"title": String((item as Dictionary).get("title", "")),
		}
	return {}


func block_pos(district: int, slug: String, block: int) -> Array:
	var plan: Dictionary = _plans.get(_key(district, slug), {})
	for item in plan.get("blocks", []):
		if item is Dictionary and int((item as Dictionary).get("block", 0)) == block:
			var pos: Variant = (item as Dictionary).get("pos", [])
			if pos is Array:
				return pos
	return [0.0, 0.0, 0.0]


## The cog reached the door. The shop locks, then the drop starts 4 seconds later.
func start_takeover(district: int, slug: String, plan: Dictionary) -> void:
	if not ToonNet.is_authority() or not _real(district):
		return
	var block := int(plan.get("block", 0))
	if _PLACES.at(slug, block) != "":
		return
	var rows: Array = building_rows(district, slug).duplicate()
	for item in rows:
		if item is Dictionary and int((item as Dictionary).get("block", 0)) == block:
			return
	var row := _cog_building_row(plan, "clearing", _zone_of(slug))
	row["clear_left"] = _CLEAR_OUT
	rows.append(row)
	keep_buildings(district, slug, rows)


static func door_steps(from_slot: int, door_slot: int, count: int) -> int:
	if count < 2:
		return 2
	var steps := posmod(door_slot - from_slot, count)
	if steps < 2:
		steps += count
	return steps


static func nearest_route(points: Array, route: PackedInt32Array, building: Vector3) -> int:
	var best := 0
	var best_distance := INF
	var flat := Vector2(building.x, building.z)
	for index in route.size():
		var point := _route_point(points, route[index])
		var distance := flat.distance_squared_to(Vector2(point.x, point.z))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


static func stand_outside(sidewalk: Vector3, building: Vector3) -> Vector3:
	# STAND_OUTSIDE_DOOR is 2.5. The sidewalk point is already outside, so the
	# last step toward the shop stays short of the building center.
	var flat := Vector2(building.x - sidewalk.x, building.z - sidewalk.z)
	var dist := flat.length()
	if dist < 0.001:
		return sidewalk
	var travel := minf(dist - 2.5, 8.0)
	if travel <= 0.0:
		return sidewalk
	var dir := flat / dist
	return Vector3(sidewalk.x + dir.x * travel, lerpf(sidewalk.y, building.y, travel / dist), sidewalk.z + dir.y * travel)


static func read_pos(value: Variant) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and (value as Array).size() >= 3:
		var nums: Array = value
		return Vector3(float(nums[0]), float(nums[1]), float(nums[2]))
	return Vector3.ZERO


static func _route_point(points: Array, index: int) -> Vector3:
	if index < 0 or index >= points.size():
		return Vector3.ZERO
	var value: Variant = points[index]
	if value is Vector3:
		return value
	return Vector3.ZERO


## A client asked for buildings on a street this process is not standing on.
func ensure_buildings(district: int, slug: String) -> void:
	if not ToonNet.is_authority():
		return
	if district == 0:
		keep_buildings(district, slug, [])
		return
	if not _real(district):
		return
	if StreetSuits.ZONE_SLUG.values().has(slug) and not _street_file(slug).is_empty():
		prepare_buildings(district, slug, _street_file(slug))


func _process(delta: float) -> void:
	if not ToonNet.is_authority():
		return
	remember_state()
	if ToonNet.latest(_PLATOON.CHANNEL).is_empty():
		_PLATOON.share()
	_plan_streets(delta)
	_tick_buildings(delta)
	if not _streets.is_empty():
		var keys := _streets.keys()
		# The quiet ones take turns, so they never all move on the same frame.
		var turns := ceili(keys.size() * delta / _QUIET_STEP)
		var first := _turn % keys.size()
		_turn = first + turns
		for index in keys.size():
			var key: Variant = keys[index]
			var late := float(_late.get(key, 0.0)) + delta
			if posmod(index - first, keys.size()) >= turns and not ToonNet.street_watched("suits:" + String(key)):
				_late[key] = late
				continue
			_late[key] = 0.0
			_advance(_streets[key] as Dictionary, late)
			_publish_street(String(key))
		_dirty = true
	elif _live_suits() != null:
		_dirty = true
	if not _save_left.is_empty():
		var next: Variant = _save_left.pop_back()
		if _streets.has(next):
			_save_text[next] = JSON.stringify(_pack(_streets[next]))
		if _save_left.is_empty():
			_save_step = 1
		return
	# What is left is done one piece a frame, so a save is never felt.
	if _save_step == 1:
		_save_live()
		_save_step = 2
		return
	if _save_step == 2:
		_save_blocks = _blocks_text()
		_save_step = 3
		return
	if _save_step == 3:
		_save_step = 0
		_write_state()
		_save_wait = 2.0
		return
	if not _dirty:
		return
	_save_wait -= delta
	if _save_wait > 0.0:
		return
	_dirty = false
	_save_text.clear()
	_save_left = _streets.keys()
	if _save_left.is_empty():
		_save_step = 1


func _exit_tree() -> void:
	if _remembered and ToonNet.is_authority():
		_save_text.clear()
		_live_text.clear()
		_save_blocks = ""
		_write_state()


func _tick_buildings(delta: float) -> void:
	var now := int(Time.get_unix_time_from_system() * 1000.0)
	for key in _blocks.keys():
		var rows: Array = _blocks[key]
		var changed := false
		var gone: Array = []
		for item in rows:
			if not (item is Dictionary):
				continue
			var row: Dictionary = item
			var state := String(row.get("state", "suit"))
			if _BUILDINGS.office_shut(row):
				var been := absi(now - int(row.get("since", 0)))
				if state == "suit" and been >= _SHUT_STAYS:
					row["state"] = "liberating"
					row["since"] = now
					changed = true
					continue
				if state == "liberating" and been >= _TURN_BACK:
					gone.append(row)
					continue
			if state == "becoming" and absi(now - int(row.get("since", 0))) >= _LANDED:
				# The tower is down. Its Cogs can start coming out.
				row["state"] = "suit"
				changed = true
				continue
			if state != "clearing":
				continue
			row["clear_left"] = float(row.get("clear_left", _CLEAR_OUT)) - delta
			if float(row["clear_left"]) > 0.0:
				continue
			row["state"] = "becoming"
			row["since"] = now
			row.erase("clear_left")
			changed = true
		if not gone.is_empty():
			rows = rows.filter(func(row: Variant) -> bool: return not gone.has(row))
			changed = true
		if not changed:
			continue
		var parts := String(key).split(":")
		var slug := parts[1] if parts.size() > 1 else ""
		keep_buildings(int(parts[0]), slug, rows)


func _advance(record: Dictionary, delta: float) -> void:
	var points: Array = record.get("points", [])
	var route: PackedInt32Array = record.get("route", PackedInt32Array())
	if points.is_empty() or route.size() < 2:
		return
	var cogs: Array = record.get("cogs", [])
	var kept: Array = []
	var district := int(record.get("district", 1))
	var slug := String(record.get("slug", ""))
	_loops = record.get("routes", [])
	_spread_out(cogs, points, route, district, slug, delta)
	for index in cogs.size():
		var cog: Dictionary = cogs[index]
		if _step_cog(cog, points, _way(cog, route), cogs, index, delta, district, slug):
			kept.append(cog)
	record["cogs"] = kept
	_tick(record, points, route, delta)


## The loops of the street that is being moved on. A Cog HQ has several.
var _loops: Array = []


func _way(cog: Dictionary, route: PackedInt32Array) -> PackedInt32Array:
	var loop := int(cog.get("route_id", 0))
	return _loops[loop] if loop >= 0 and loop < _loops.size() else route


## How fast the Cogs who are too close behind another one walk. See StreetCog.pace_behind.
var _pace: Dictionary = {}


func _spread_out(cogs: Array, points: Array, route: PackedInt32Array, district: int, slug: String, delta: float) -> void:
	_pace.clear()
	_keep_room(cogs, points, route, delta)
	var fights := get_node_or_null("StreetFights")
	var battles := fights != null and bool(fights.call("slug_active", district, slug))
	var lanes: Dictionary = {}
	for cog: Dictionary in cogs:
		if int(cog.get("phase", 1)) != 1 or bool(cog.get("joining", false)) or String(cog.get("take_stage", "lane")) == "door":
			continue
		var id := int(cog.get("do_id", 0))
		if battles and bool(fights.call("cog_paused", id)):
			continue
		var way := _way(cog, route)
		var slot := _slot_on(cog, points, way)
		var at := _vec_at(cog, "position", _point_at(points, way[slot]))
		var goal := _point_at(points, way[(slot + 1) % way.size()])
		var lane := Vector2i(int(cog.get("route_id", 0)), slot)
		if not lanes.has(lane):
			lanes[lane] = []
		(lanes[lane] as Array).append([id, at, Vector2(goal.x - at.x, goal.z - at.z).length(), false])
	for slot: Vector2i in lanes:
		var many: int = (_loops[slot.x] as PackedInt32Array).size() if slot.x > 0 and slot.x < _loops.size() else route.size()
		for mine: Array in lanes[slot]:
			var pace := 1.0
			for other: Array in lanes[slot]:
				if int(other[0]) != int(mine[0]) and StreetCog.leads(float(other[2]), int(other[0]), float(mine[2]), int(mine[0])):
					pace = minf(pace, StreetCog.pace_behind((mine[1] as Vector3).distance_to(other[1]), bool(other[3])))
			for other: Array in lanes.get(Vector2i(slot.x, (slot.y + 1) % many), []):
				pace = minf(pace, StreetCog.pace_behind((mine[1] as Vector3).distance_to(other[1]), bool(other[3])))
			if pace < 1.0:
				_pace[int(mine[0])] = minf(pace, float(_pace.get(int(mine[0]), 1.0)))


## No two Cogs on top of each other. StreetSuits does the same on the street you are on.
func _keep_room(cogs: Array, points: Array, route: PackedInt32Array, delta: float) -> void:
	var fights := get_node_or_null("StreetFights")
	var rows: Array = []
	for cog: Dictionary in cogs:
		var phase := int(cog.get("phase", 1))
		var id := int(cog.get("do_id", 0))
		var stage := String(cog.get("take_stage", "lane"))
		if phase > 2 or stage == "inside":
			continue
		var way := _way(cog, route)
		var slot := _slot_on(cog, points, way)
		var at := _vec_at(cog, "position", _point_at(points, way[slot]))
		if phase != 1:
			rows.append([id, _vec_at(cog, "ground", at) if phase == 0 else at, Vector3.ZERO, StreetCog.Room.STANDS])
		elif fights != null and bool(fights.call("cog_paused", id)):
			continue
		elif stage == "door":
			rows.append([id, at, read_pos(cog.get("door_goal", at)), StreetCog.Room.BUSY])
		else:
			rows.append([id, at, _point_at(points, way[slot if bool(cog.get("joining", false)) else (slot + 1) % way.size()]), StreetCog.Room.WALKS])
	var waiting := StreetCog.who_waits(rows)
	for cog: Dictionary in cogs:
		var id := int(cog.get("do_id", 0))
		if not waiting.has(id):
			cog.erase("waited")
			continue
		_pace[id] = 0.0
		var time := float(cog.get("waited", 0.0)) + delta
		cog["waited"] = time
		if time >= (StreetCog.STUCK if int(waiting[id]) == 1 else StreetCog.PATIENCE):
			cog.erase("waited")
			cog["phase"] = 2
			cog["fly"] = 0.0
			cog["ground"] = _vec_at(cog, "position", Vector3.ZERO)
			cog["pathed"] = false


func _step_cog(cog: Dictionary, points: Array, route: PackedInt32Array, _cogs: Array, _index: int, delta: float, district: int, slug: String) -> bool:
	var phase := int(cog.get("phase", 1))
	var fights := get_node_or_null("StreetFights")
	if phase == 1 and fights != null and fights.has_method("cog_paused") and bool(fights.call("cog_paused", int(cog.get("do_id", 0)))):
		return true
	# Like the original, a Cog that walks into a battle joins it if there
	# is room and otherwise flies away; it never walks through.
	if phase == 1 and fights != null and fights.has_method("walk_into_battle") and String(cog.get("take_stage", "lane")) != "door":
		var here := _vec_at(cog, "position", Vector3.ZERO)
		var outcome := String(fights.call("walk_into_battle", district, slug, int(cog.get("do_id", 0)), here))
		if outcome == "joined":
			return true
		if outcome == "leave":
			cog["phase"] = 2
			cog["fly"] = 0.0
			cog["ground"] = here
			cog["pathed"] = false
			return true
	if phase == 0:
		if bool(cog.get("from_building", false)):
			var walking := _step_exit(cog, delta)
			if int(cog.get("phase", 0)) == 1 and not bool(cog.get("pathed", false)):
				_assign_path(cog, points, route)
			return walking
		var staying := _step_fly(cog, delta, false)
		if int(cog.get("phase", 0)) == 1 and not bool(cog.get("pathed", false)):
			_assign_path(cog, points, route)
		return staying
	if phase == 2:
		return _step_fly(cog, delta, true)
	if phase == 4:
		# DanceThenFlyAway. fly is the dance clock until the takeoff.
		cog["fly"] = float(cog.get("fly", 0.0)) + delta
		if float(cog["fly"]) >= StreetCog.DANCE_SECONDS:
			cog["phase"] = 2
			cog["fly"] = 0.0
		return true
	if phase == 3:
		return _step_enter(cog, delta)
	var take: Dictionary = cog.get("takeover", {})
	if not take.is_empty() and String(cog.get("take_stage", "lane")) == "door":
		return _step_door(cog, take, delta, district, slug)
	var slot := _slot_on(cog, points, route)
	var origin := _point_at(points, route[slot])
	if bool(cog.get("joining", false)):
		return _step_join(cog, origin, delta)
	var nxt := (slot + 1) % route.size()
	var goal := _point_at(points, route[nxt])
	cog["goal"] = goal
	var pos := _vec_at(cog, "position", origin)
	pos = _on_segment(origin, goal, pos)
	var pace := float(_pace.get(int(cog.get("do_id", 0)), 1.0))
	if pace <= 0.0:
		return true
	var flat := Vector2(pos.x, pos.z)
	var target := Vector2(goal.x, goal.z)
	var remaining := flat.distance_to(target)
	if remaining < 0.08:
		cog["position"] = goal
		slot = nxt
		cog["slot"] = slot
		cog["edges"] = int(cog.get("edges", 1)) - 1
		if int(cog["edges"]) <= 0:
			if not take.is_empty():
				cog["take_stage"] = "door"
				cog["position"] = goal
				cog["door_goal"] = stand_outside(goal, read_pos(take.get("pos", [])))
				return true
			if bool(cog.get("building_suit", false)) and _vec_at(cog, "return_door", Vector3.ZERO).length_squared() > 1.0 and _block_still_suit(district, slug, int(cog.get("return_block", -1))):
				cog["phase"] = 3
				cog["fly"] = 0.0
				cog["enter_from"] = goal
				cog["position"] = goal
				return true
			cog["phase"] = 2
			cog["fly"] = 0.0
			cog["ground"] = goal
			cog["pathed"] = false
			return true
		var following := (slot + 1) % route.size()
		var next_point := _point_at(points, route[following])
		cog["goal"] = next_point
		var toward := Vector2(next_point.x - goal.x, next_point.z - goal.z)
		if toward.length_squared() > 0.0001:
			var flat_toward := toward.normalized()
			cog["yaw"] = atan2(-flat_toward.x, -flat_toward.y)
		return true
	var step := minf(WALK_SPEED * pace * delta, remaining)
	var walk := (target - flat) / remaining
	pos.x += walk.x * step
	pos.z += walk.y * step
	var span := Vector2(origin.x, origin.z).distance_to(target)
	if span > 0.001:
		pos.y = lerpf(origin.y, goal.y, 1.0 - remaining / span)
	cog["position"] = pos
	cog["yaw"] = atan2(-walk.x, -walk.y)
	cog["walk"] = float(cog.get("walk", 0.0)) + delta * 24.0
	return true


## A Cog that just came out of a building walks from its door over to the lane,
## the same as in the original. The door can be 40 feet from the lane.
func _step_join(cog: Dictionary, lane: Vector3, delta: float) -> bool:
	if float(_pace.get(int(cog.get("do_id", 0)), 1.0)) <= 0.0:
		return true
	var pos := _vec_at(cog, "position", lane)
	var flat := Vector2(pos.x, pos.z)
	var target := Vector2(lane.x, lane.z)
	var remaining := flat.distance_to(target)
	var step := WALK_SPEED * delta
	cog["walk"] = float(cog.get("walk", 0.0)) + delta * 24.0
	if remaining <= maxf(step, 0.08):
		cog["position"] = lane
		cog["joining"] = false
		return true
	var walk := (target - flat) / remaining
	pos.x += walk.x * step
	pos.z += walk.y * step
	pos.y = lerpf(pos.y, lane.y, step / remaining)
	cog["position"] = pos
	cog["yaw"] = atan2(-walk.x, -walk.y)
	return true


func _step_door(cog: Dictionary, take: Dictionary, delta: float, district: int, slug: String) -> bool:
	var goal := read_pos(cog.get("door_goal", Vector3.ZERO))
	var pos := _vec_at(cog, "position", goal)
	var flat := Vector2(pos.x, pos.z)
	var target := Vector2(goal.x, goal.z)
	var remaining := flat.distance_to(target)
	if remaining < 0.08:
		cog["position"] = goal
		start_takeover(district, slug, take)
		return false
	var step := minf(WALK_SPEED * delta, remaining)
	var walk := (target - flat) / remaining
	pos.x += walk.x * step
	pos.z += walk.y * step
	pos.y = lerpf(pos.y, goal.y, step / remaining)
	cog["position"] = pos
	cog["yaw"] = atan2(-walk.x, -walk.y)
	cog["walk"] = float(cog.get("walk", 0.0)) + delta * 24.0
	return true


func _on_segment(origin: Vector3, goal: Vector3, pos: Vector3) -> Vector3:
	var start := Vector2(origin.x, origin.z)
	var end := Vector2(goal.x, goal.z)
	var here := Vector2(pos.x, pos.z)
	var edge := end - start
	var length := edge.length_squared()
	var along := 0.0
	if length > 0.0001:
		along = clampf((here - start).dot(edge) / length, 0.0, 1.0)
	var on_path := start.lerp(end, along)
	if here.distance_squared_to(on_path) > 0.12:
		pos.x = on_path.x
		pos.z = on_path.y
	pos.y = lerpf(origin.y, goal.y, along)
	return pos


func _nearest_slot(points: Array, route: PackedInt32Array, near: Vector3) -> int:
	var best := 0
	var best_distance := INF
	var flat := Vector2(near.x, near.z)
	for index in route.size():
		var point := _point_at(points, route[index])
		var distance := flat.distance_squared_to(Vector2(point.x, point.z))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


func _point_at(points: Array, index: int) -> Vector3:
	if index < 0 or index >= points.size():
		return Vector3.ZERO
	return _as_vec(points[index])


func _vec_at(cog: Dictionary, key: String, fallback: Vector3) -> Vector3:
	if not cog.has(key):
		return fallback
	var value := _as_vec(cog[key])
	if value == Vector3.ZERO and not (cog[key] is Vector3) and not (cog[key] is Array):
		return fallback
	return value


func _established(district: int, slug: String) -> Array:
	var kept: Array = []
	for item in building_rows(district, slug):
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var state := String(row.get("state", "suit"))
		if state == "becoming" or state == "clearing":
			continue
		kept.append(row)
	return kept


func _return_door(district: int, slug: String, track: String, fallback: Dictionary) -> Dictionary:
	var choices: Array = []
	var book := _door_book(slug)
	for item in _established(district, slug):
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if String(row.get("track", "")) != track:
			continue
		var doors: Array = book.get(int(row.get("block", 0)), [])
		for door in doors:
			if door is Dictionary:
				var copy: Dictionary = (door as Dictionary).duplicate()
				copy["block"] = int(row.get("block", -1))
				choices.append(copy)
	if choices.is_empty():
		return fallback
	var picked: Variant = choices[randi() % choices.size()]
	if picked is Dictionary:
		return picked
	return fallback


func _block_still_suit(district: int, slug: String, block: int) -> bool:
	if block < 0:
		return true
	for item in _established(district, slug):
		if item is Dictionary and int((item as Dictionary).get("block", -1)) == block:
			return true
	return false


func _door_for(slug: String, block: int) -> Dictionary:
	var book: Dictionary = _door_book(slug)
	var doors: Array = book.get(block, [])
	if doors.is_empty():
		return {}
	var door: Variant = doors[randi() % doors.size()]
	if door is Dictionary:
		return door
	return {}


func _door_book(slug: String) -> Dictionary:
	if _doors.has(slug):
		return _doors[slug]
	var book := {}
	if StreetSuits.STREETS.has(slug):
		var path := str(StreetSuits.STREETS[slug]).replace("_suits.json", "_buildings.json")
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				for item in (parsed as Dictionary).get("blocks", []):
					if item is Dictionary:
						var block: Dictionary = item
						var doors: Array = block.get("doors", [])
						if not doors.is_empty():
							book[int(block.get("block", 0))] = doors
	_doors[slug] = book
	return book


func _building_suits(cogs: Array) -> int:
	var count := 0
	for item in cogs:
		if item is Dictionary and bool((item as Dictionary).get("building_suit", false)):
			count += 1
	return count


## pointCollision. Two suits do not come out of one door on top of each other.
func _exit_clear(exit: Vector3, cogs: Array) -> bool:
	for item in cogs:
		var cog: Dictionary = item
		var at := _vec_at(cog, "position", Vector3.ZERO)
		if bool(cog.get("from_building", false)):
			at = _vec_at(cog, "exit", at)
		if Vector2(at.x - exit.x, at.z - exit.z).length() < StreetSuits.EXIT_ROOM:
			return false
	return true


func _queue_building_suits(record: Dictionary, points: Array, route: PackedInt32Array, cogs: Array) -> void:
	var district := int(record.get("district", 1))
	var slug := String(record.get("slug", ""))
	var rows := _established(district, slug)
	var have := _building_suits(cogs)
	var target := mini(int(float(rows.size()) * StreetSuits.SUIT_BUILDING_NUM_SUITS), TOTAL_MAX_SUITS - (cogs.size() - have))
	var burst := int((target - have + 3) / 4)
	while burst > 0:
		if rows.is_empty():
			return
		var row: Dictionary = rows[randi() % rows.size()]
		var door := _door_for(slug, int(row.get("block", 0)))
		if door.is_empty():
			return
		var track := StreetSuits.row_track(row)
		var dest := _return_door(district, slug, track, door)
		var cog := _pick_track(record, track)
		if cog.is_empty():
			return
		var exit := _as_vec(door.get("exit", []))
		if not _exit_clear(exit, cogs):
			burst -= 1
			continue
		var span := StreetCog.exit_span(_as_vec(door.get("pos", [])), exit)
		var slot := _nearest_slot(points, route, exit)
		var job := _fresh(cog, points, route, slot)
		job["from_building"] = true
		job["building_suit"] = true
		job["door"] = door.get("pos", [])
		job["exit"] = door.get("exit", [])
		job["return_door"] = dest.get("pos", [])
		job["return_exit"] = dest.get("exit", [])
		job["return_block"] = int(dest.get("block", row.get("block", -1)))
		job["position"] = span["start"]
		job["yaw"] = span["yaw"]
		job["ground"] = span["end"]
		job["goal"] = span["end"]
		cogs.append(job)
		burst -= 1


func _pick_track(record: Dictionary, track: String) -> Dictionary:
	var cog := _pick(record, 0)
	if cog.is_empty():
		return {}
	var level := int(cog.get("level", 1))
	var catalog: Array = record.get("catalog", [])
	var dept := StreetSuits.dept_row(track)
	var cog_type := int(cog.get("type", level))
	var index := dept * 8 + cog_type - 1
	if index < 0 or index >= catalog.size():
		return cog
	var source: Dictionary = catalog[index]
	var swapped := source.duplicate() as Dictionary
	swapped["level"] = level
	return _invaded(record, swapped)


func _step_exit(cog: Dictionary, delta: float) -> bool:
	var fly := float(cog.get("fly", 0.0)) + delta
	cog["fly"] = fly
	var span := StreetCog.exit_span(_vec_at(cog, "door", Vector3.ZERO), _vec_at(cog, "exit", Vector3.ZERO))
	var start: Vector3 = span["start"]
	var outside: Vector3 = span["end"]
	cog["position"] = start.lerp(outside, clampf(fly / StreetCog.FROM_BUILDING, 0.0, 1.0))
	cog["yaw"] = span["yaw"]
	cog["walk"] = float(cog.get("walk", 0.0)) + delta * 24.0
	if fly < StreetCog.FROM_BUILDING:
		return true
	cog["from_building"] = false
	cog["joining"] = true
	cog["phase"] = 1
	cog["fly"] = 0.0
	cog["position"] = outside
	cog["ground"] = outside
	return true


func _step_enter(cog: Dictionary, delta: float) -> bool:
	var fly := float(cog.get("fly", 0.0)) + delta
	cog["fly"] = fly
	var start := _vec_at(cog, "enter_from", _vec_at(cog, "position", Vector3.ZERO))
	var door := _vec_at(cog, "return_door", Vector3.ZERO)
	var flat := Vector2(start.x, start.z)
	var target := Vector2(door.x, door.z)
	var dist := flat.distance_to(target)
	var dur := maxf(dist / StreetCog.WALK_SPEED, 0.35)
	var along := clampf(fly / dur, 0.0, 1.0)
	cog["position"] = start.lerp(door, along)
	var toward := target - flat
	if toward.length_squared() > 0.0001:
		var flat_toward := toward.normalized()
		cog["yaw"] = atan2(-flat_toward.x, -flat_toward.y)
	cog["walk"] = float(cog.get("walk", 0.0)) + delta * 24.0
	return fly < dur


func _step_fly(cog: Dictionary, delta: float, leaving: bool) -> bool:
	var fly := float(cog.get("fly", 0.0)) + delta
	cog["fly"] = fly
	var ground := _vec_at(cog, "ground", Vector3.ZERO)
	var till := float(cog.get("till", 1.0))
	if till < 0.2:
		till = 0.2
	if leaving:
		var impact := float(cog.get("impact", 0.0))
		if fly < impact:
			cog["position"] = ground
		else:
			var along := clampf((fly - impact) / till, 0.0, 1.0)
			cog["position"] = ground + Vector3(0.0, SKY_HEIGHT * along, 0.0)
		return fly < FROM_SKY
	if fly < till:
		var along := fly / till
		cog["position"] = ground + Vector3(0.0, SKY_HEIGHT * (1.0 - along), 0.0)
	else:
		cog["position"] = ground
	if fly >= FROM_SKY:
		cog["phase"] = 1
		cog["fly"] = 0.0
	return true


func _tick(record: Dictionary, points: Array, route: PackedInt32Array, delta: float) -> void:
	_retire_invasion(record)
	_retire_dress(record, delta)
	# adjustSuitPopulation drifts the street every five minutes. Upkeep is separate.
	_drift(record, delta)
	var left := float(record.get("upkeep", 10.0)) - delta
	if left > 0.0:
		record["upkeep"] = left
		return
	record["upkeep"] = randf_range(10.0, 12.0)
	var cogs: Array = record.get("cogs", [])
	var desired := int(record.get("desired", record.get("count", 0)))
	var district := int(record.get("district", 1))
	var slug := String(record.get("slug", ""))
	# upkeepSuitPopulation counts the suits from the sky and the suits from cog
	# buildings apart, and each street has its own limit.
	var from_buildings := _building_suits(cogs)
	var target := mini(StreetSuits.crowd_of(desired, district, _zone_of(slug)), TOTAL_MAX_SUITS - from_buildings)
	var burst := int((target - (cogs.size() - from_buildings) + 3) / 4)
	var county_take := 1 if _HOLIDAYS.is_county(district) else 0
	while burst > 0 or county_take > 0:
		# With no room to land, they come with the next group.
		if _open_slot(points, route, cogs) < 0:
			break
		var plan := claim_takeover(district, slug)
		if plan.is_empty():
			county_take = 0
		else:
			county_take = 0
		if plan.is_empty() and burst <= 0:
			break
		var loop := StreetSuits.pick_loop(_loops, _zone_of(slug)) if plan.is_empty() else 0
		var way := _way({"route_id": loop}, route)
		var slot := _open_slot(points, way, cogs)
		if slot < 0 and plan.is_empty():
			burst -= 1
			continue
		var cog := _pick(record, loop) if plan.is_empty() else _pick_planned(record, plan)
		if cog.is_empty():
			break
		if not plan.is_empty():
			settle_claim(district, plan, int(cog.get("level", 0)))
		var job := _fresh(cog, points, way, maxi(slot, 0))
		job["route_id"] = loop
		if not plan.is_empty():
			job["takeover"] = plan
			job["take_stage"] = "lane"
		cogs.append(job)
		if burst > 0:
			burst -= 1
	_queue_building_suits(record, points, route, cogs)
	record["cogs"] = cogs


func _retire_invasion(record: Dictionary) -> void:
	var district := int(record.get("district", 1))
	var key := _key(district, String(record.get("slug", "")))
	var sig := _HOLIDAYS.invasion_sig(district, _zone_of(String(record.get("slug", ""))))
	var previous := String(record.get("invasion", ""))
	if not bool(_invasion_adopted.get(key, false)):
		# Saved walkers include the ordinary street cogs. The first look
		# after a restart only remembers which invasion is up now.
		_invasion_adopted[key] = true
		record["invasion"] = sig
		return
	if previous == sig:
		return
	record["invasion"] = sig
	if previous == "" and not StreetSuits.always_clears(sig) and not _stale_invasion(record, sig):
		return
	var fights := get_node_or_null("StreetFights")
	var kept: Array = []
	for item in record.get("cogs", []):
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		var busy := false
		if fights != null and fights.has_method("cog_paused"):
			busy = bool(fights.call("cog_paused", int(cog.get("do_id", 0))))
		if busy:
			kept.append(cog)
	record["cogs"] = kept


## Sends home any Cog still dressed for an invasion that is over. A saved street
## or a long battle can keep one past the end.
func _retire_dress(record: Dictionary, delta: float) -> void:
	var district := int(record.get("district", 1))
	var slug := String(record.get("slug", ""))
	var key := _key(district, slug)
	var left := float(_dress_left.get(key, StreetSuits.DRESS_CHECK)) - delta
	_dress_left[key] = left if left > 0.0 else StreetSuits.DRESS_CHECK
	if left > 0.0:
		return
	var plan: Dictionary = _HOLIDAYS.plan_at(district, _zone_of(slug))
	var fights := get_node_or_null("StreetFights")
	for job: Dictionary in record.get("cogs", []):
		var phase := int(job.get("phase", 1))
		if phase == 2 or phase == 3:
			continue
		var worn: Variant = job.get("cog", {})
		if not (worn is Dictionary) or not StreetSuits.overdressed(worn as Dictionary, plan, _zone_of(slug)):
			continue
		if fights != null and bool(fights.call("cog_paused", int(job.get("do_id", 0)))):
			continue
		job["phase"] = 2
		job["fly"] = 0.0
		job["ground"] = _vec_at(job, "position", Vector3.ZERO)
		job["pathed"] = false


func _stale_invasion(record: Dictionary, sig: String) -> bool:
	var parts := sig.split("|")
	var code := parts[0] if not parts.is_empty() else ""
	var dept := parts[2] if parts.size() > 2 else ""
	if code == "" and dept == "":
		return false
	for item in record.get("cogs", []):
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var nested: Variant = row.get("cog", {})
		var cog: Dictionary = nested if nested is Dictionary else row
		var cog_code := String(cog.get("code", row.get("code", "")))
		if code != "" and cog_code != code:
			return true
		if code == "" and dept != "" and String(cog.get("dept", "")) != dept:
			return true
	return false


## adjustSuitPopulation adds -2..2, weighted toward zero, and clamps to the street.
func _drift(record: Dictionary, delta: float) -> void:
	if not record.has("base"):
		return
	var street_max := int(record.get("street_max", 0))
	if street_max == 0:
		return
	var left := float(record.get("adjust_left", 300.0)) - delta
	if left > 0.0:
		record["adjust_left"] = left
		return
	record["adjust_left"] = randf_range(300.0, 310.0)
	var choices: Array[int] = [-2, -1, -1, 0, 0, 0, 1, 1, 2]
	var adjust := int(record.get("adjust", 0)) + choices[randi() % choices.size()]
	var base := int(record.get("base", 1))
	var street_min := int(record.get("street_min", 1))
	var wanted := base + adjust
	if wanted < street_min:
		adjust = street_min - base
	elif wanted > street_max:
		adjust = street_max - base
	record["adjust"] = adjust
	record["desired"] = base + adjust
	record["count"] = base + adjust


func _slot_on(cog: Dictionary, points: Array, route: PackedInt32Array) -> int:
	var slot := int(cog.get("slot", 0))
	if slot >= 0 and slot < route.size():
		return slot
	# A cog parked from a stair loop can carry a slot past this route.
	slot = _nearest_slot(points, route, _vec_at(cog, "position", _vec_at(cog, "ground", Vector3.ZERO)))
	cog["slot"] = slot
	return slot


func _assign_path(cog: Dictionary, points: Array, route: PackedInt32Array) -> void:
	if route.size() < 2:
		cog["phase"] = 2
		return
	var slot := _slot_on(cog, points, route)
	var take: Dictionary = cog.get("takeover", {})
	if not take.is_empty():
		var door_slot := nearest_route(points, route, read_pos(take.get("pos", [])))
		var door_next := (slot + 1) % route.size()
		var door_point := _point_at(points, route[door_next])
		var door_ground := _point_at(points, route[slot])
		var door_toward := Vector2(door_point.x - door_ground.x, door_point.z - door_ground.z)
		cog["edges"] = door_steps(slot, door_slot, route.size())
		cog["goal"] = door_point
		cog["ground"] = door_ground
		cog["pathed"] = true
		cog["take_stage"] = "lane"
		if door_toward.length_squared() > 0.0001:
			var door_flat := door_toward.normalized()
			cog["yaw"] = atan2(-door_flat.x, -door_flat.y)
		return
	if bool(cog.get("building_suit", false)):
		var dest := _vec_at(cog, "return_exit", Vector3.ZERO)
		if dest.length_squared() > 1.0:
			var back_ground := _point_at(points, route[slot])
			var back_slot := nearest_route(points, route, dest)
			var back_next := (slot + 1) % route.size()
			var back_goal := _point_at(points, route[back_next])
			cog["edges"] = door_steps(slot, back_slot, route.size())
			cog["goal"] = back_goal
			cog["ground"] = back_ground
			cog["pathed"] = true
			var back_toward := Vector2(back_goal.x - back_ground.x, back_goal.z - back_ground.z)
			if back_toward.length_squared() > 0.0001:
				var back_flat := back_toward.normalized()
				cog["yaw"] = atan2(-back_flat.x, -back_flat.y)
			return
	var ground := _point_at(points, route[slot])
	var ahead := randi_range(1, route.size() - 1)
	var path_points := ahead + 1
	if path_points < 40:
		path_points = (route.size() - ahead) + 1
	if path_points > 300:
		path_points = 300
	var nxt := (slot + 1) % route.size()
	var goal := _point_at(points, route[nxt])
	var toward := Vector2(goal.x - ground.x, goal.z - ground.z)
	cog["edges"] = path_points - 1
	cog["goal"] = goal
	cog["ground"] = ground
	cog["pathed"] = true
	if toward.length_squared() > 0.0001:
		var flat := toward.normalized()
		cog["yaw"] = atan2(-flat.x, -flat.y)


func _fresh(cog: Dictionary, points: Array, route: PackedInt32Array, slot: int) -> Dictionary:
	var ground := _point_at(points, route[slot])
	return {
		"cog": cog,
		"do_id": ToonNet.next_id(),
		"slot": slot,
		"edges": 0,
		"phase": 0,
		"fly": 0.0,
		"walk": 0.0,
		"idle": 0.0,
		"goal": ground,
		"ground": ground,
		"position": ground + Vector3(0.0, SKY_HEIGHT, 0.0),
		"yaw": 0.0,
		"till": FROM_SKY * 0.5,
		"impact": 0.0,
		"pathed": false,
		"from_building": false,
	}


# DistributedSuitPlannerAI.pathCollision: a new Cog may not start where
# another Cog will be within PATH_COLLISION_BUFFER (5 seconds) either way.
# At walking speed that is about 24 units, so pick a landing spot at least
# that far from every other Cog. If the street is too crowded for that,
# take the spot with the most room.
const PATH_COLLISION_BUFFER := 5.0


## Where the other Cogs will be by the time a new one has landed. They walk 31 feet meanwhile.
func _spots_in(points: Array, route: PackedInt32Array, others: Array, seconds: float) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for other: Dictionary in others:
		var phase := int(other.get("phase", 1))
		if phase > 2:
			continue
		if phase == 2:
			spots.append(_vec_at(other, "ground", Vector3.ZERO))
			continue
		var way := _way(other, route)
		var slot := _slot_on(other, points, way)
		var from := _point_at(points, way[slot])
		var walked := seconds
		if phase == 0:
			walked = float(other.get("fly", 0.0))
		else:
			from = _vec_at(other, "position", from)
			# It may have to wait right here, for the very Cog that comes down.
			spots.append(from)
		spots.append(StreetCog.point_ahead(points, way, slot, from, walked * WALK_SPEED))
	return spots


func _open_slot(points: Array, route: PackedInt32Array, others: Array) -> int:
	var count := route.size()
	if count < 1:
		return 0
	if others.is_empty():
		return randi() % count
	var clear := PATH_COLLISION_BUFFER * WALK_SPEED
	var spots := _spots_in(points, route, others, FROM_SKY)
	var best := randi() % count
	var best_gap := -1.0
	var roomy: Array[int] = []
	var slot := randi() % count
	for _step in count:
		var here := _point_at(points, route[slot])
		var gap := INF
		for at in spots:
			gap = minf(gap, Vector2(here.x - at.x, here.z - at.z).length())
		if gap >= clear:
			roomy.append(slot)
		if gap > best_gap:
			best_gap = gap
			best = slot
		slot = (slot + 1) % count
	if not roomy.is_empty():
		return roomy[randi() % roomy.size()]
	return best if best_gap >= StreetCog.LAND_APART else -1


## The point nearest to the one asked for where a Cog can land without landing on another.
func _roomy_slot(points: Array, route: PackedInt32Array, others: Array, slot: int) -> int:
	var spots := _spots_in(points, route, others, FROM_SKY)
	for far in route.size():
		for way: int in [1, -1]:
			var at := posmod(slot + far * way, route.size())
			var here := _point_at(points, route[at])
			if spots.all(func(spot: Vector3) -> bool: return Vector2(here.x - spot.x, here.z - spot.z).length() >= StreetCog.LAND_APART):
				return at
	return slot


func _pick(record: Dictionary, loop: int) -> Dictionary:
	var levels: Array = record.get("levels", [])
	var catalog: Array = record.get("catalog", [])
	if levels.is_empty() or catalog.is_empty():
		return {}
	var level := int(levels[randi() % levels.size()])
	var cog_type := _COG_LEVELS.pick_type(level, int(record.get("max_type", 6)))
	var dept := StreetSuits.loop_dept(_zone_of(String(record.get("slug", ""))), loop, record.get("tracks", []))
	var index := dept * 8 + cog_type - 1
	if index < 0 or index >= catalog.size():
		return {}
	var source: Dictionary = catalog[index]
	var cog := source.duplicate() as Dictionary
	cog["level"] = level
	return _invaded(record, cog)


func _invaded(record: Dictionary, cog: Dictionary, keep := false) -> Dictionary:
	return StreetSuits.invade(cog, int(record.get("district", 1)), record.get("catalog", []), _zone_of(String(record.get("slug", ""))), keep)


func _pick_planned(record: Dictionary, plan: Dictionary) -> Dictionary:
	var catalog: Array = record.get("catalog", [])
	if catalog.is_empty():
		return {}
	var level := int(plan.get("level", 1))
	var cog_type := _COG_LEVELS.pick_type(level, int(record.get("max_type", 6)))
	var dept := StreetSuits.dept_row(String(plan.get("track", "c")))
	var index := dept * 8 + cog_type - 1
	if index < 0 or index >= catalog.size():
		return {}
	var source: Dictionary = catalog[index]
	var cog := source.duplicate() as Dictionary
	cog["level"] = level
	return _invaded(record, cog, true)


func _key(district: int, slug: String) -> String:
	return "%d:%s" % [district, slug]


func _district_of(key: String) -> int:
	var at := key.find(":")
	if at < 0:
		return 1
	return int(key.substr(0, at))


func _publish_street(key: String) -> void:
	if not _streets.has(key):
		return
	var record: Dictionary = _streets[key]
	var rows: Array = record.get("cogs", [])
	var sig := _sig(rows)
	if record.has("sig") and String(record["sig"]) == sig:
		return
	record["sig"] = sig
	ToonNet.publish("suits:" + key, {"rows": rows})


## The street the player is standing on keeps its suits on StreetSuits.
## Every other street in the district is the parked record.
func cog_rows(district: int, slug: String) -> Array:
	if slug == "sellbot_factory" or slug.begins_with("sellbot_factory:"):
		var board := get_node_or_null("FactoryBoard")
		if board != null and board.has_method("rows"):
			return board.call("rows", district, slug)
		return []
	if _TRIPS.is_slug(slug):
		return get_node("FacilityTrips").call("rows", slug)
	var scene := get_tree().current_scene
	if scene != null:
		var suits := scene.get_node_or_null("StreetSuits")
		if suits != null and int(suits.get("district_id")) == district and str(suits.get("street_slug")) == slug and bool(suits.get("visuals")):
			var live: Array = []
			for child in suits.get_children():
				if child.has_method("capture"):
					live.append(child.call("capture"))
			return live
	var record: Variant = _streets.get(_key(district, slug), {})
	if record is Dictionary:
		return (record as Dictionary).get("cogs", [])
	return []


func park_cog(district: int, slug: String, cog_id: int, point: Array) -> void:
	var key := _key(district, slug)
	if not _streets.has(key) or point.size() < 3:
		return
	var record: Dictionary = _streets[key]
	for item in record.get("cogs", []):
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		if int(cog.get("do_id", 0)) != cog_id:
			continue
		cog["position"] = Vector3(float(point[0]), float(point[1]), float(point[2]))
		record.erase("sig")
		_streets[key] = record
		_publish_street(key)
		return


## A Toon met this Cog while it flew in or away, or used a building's door. It stops for the
## battle, and is no different from one that was met on its walk.
func stop_cog(district: int, slug: String, cog_id: int, point: Array) -> void:
	var suits := _live_suits()
	if suits != null and int(suits.get("district_id")) == district and str(suits.get("street_slug")) == slug and bool(suits.get("visuals")):
		for child in suits.get_children():
			if int(child.get_meta("do_id", 0)) == cog_id and child.has_method("stop_here"):
				child.call("stop_here")
				break
	var key := _key(district, slug)
	if not _streets.has(key):
		return
	var record: Dictionary = _streets[key]
	for cog: Dictionary in record.get("cogs", []):
		if int(cog.get("do_id", 0)) != cog_id:
			continue
		cog["phase"] = 1
		cog["fly"] = 0.0
		cog["from_building"] = false
		cog["joining"] = true
		cog["pathed"] = false
		cog["position"] = _as_vec(point)
		cog["ground"] = cog["position"]
		record.erase("sig")
		_publish_street(key)
		return


## A cog that outlasted its battle. It dances where it stands, then leaves.
## The street on screen owns its suits; any other street is only a record.
func dance_cog(district: int, slug: String, cog_id: int, point: Array) -> void:
	var suits := _live_suits()
	if suits != null and int(suits.get("district_id")) == district and str(suits.get("street_slug")) == slug and bool(suits.get("visuals")):
		for child in suits.get_children():
			if int(child.get_meta("do_id", 0)) == cog_id and child.has_method("dance_then_fly"):
				if not bool(child.get_meta("playback", false)):
					child.call("dance_then_fly")
				break
	var key := _key(district, slug)
	if not _streets.has(key):
		return
	var record: Dictionary = _streets[key]
	for item in record.get("cogs", []):
		if not (item is Dictionary) or int((item as Dictionary).get("do_id", 0)) != cog_id:
			continue
		var cog: Dictionary = item
		if point.size() >= 3:
			cog["position"] = Vector3(float(point[0]), float(point[1]), float(point[2]))
		cog["ground"] = _vec_at(cog, "position", Vector3.ZERO)
		cog["phase"] = 4
		cog["fly"] = 0.0
		cog["pathed"] = false
		record.erase("sig")
		_publish_street(key)
		return


func dismiss_cog(district: int, slug: String, cog_id: int) -> void:
	if slug == "sellbot_factory" or slug.begins_with("sellbot_factory:"):
		var board := get_node_or_null("FactoryBoard")
		if board != null and board.has_method("dismiss"):
			board.call("dismiss", district, slug, cog_id)
		return
	if _TRIPS.is_slug(slug):
		get_node("FacilityTrips").call("dismiss", slug, cog_id)
		return
	var scene := get_tree().current_scene
	if scene != null:
		var suits := scene.get_node_or_null("StreetSuits")
		if suits != null and int(suits.get("district_id")) == district and str(suits.get("street_slug")) == slug and bool(suits.get("visuals")):
			for child in suits.get_children():
				if int(child.get_meta("do_id", 0)) != cog_id:
					continue
				if bool(child.get_meta("playback", false)):
					return
				if child.has_method("defeat"):
					child.call("defeat")
				return
	var key := _key(district, slug)
	if not _streets.has(key):
		return
	var record: Dictionary = _streets[key]
	var kept: Array = []
	for item in record.get("cogs", []):
		if item is Dictionary and int((item as Dictionary).get("do_id", 0)) == cog_id:
			continue
		kept.append(item)
	record["cogs"] = kept
	record.erase("sig")
	_streets[key] = record
	_publish_street(key)


func has_actor(code: String) -> bool:
	var waiting: Array = _actors.get(code, [])
	return not waiting.is_empty()


func has_street(district: int, slug: String) -> bool:
	remember_state()
	return _streets.has(_key(district, slug))


## The suits already walking, plus every parked street. The Reload button
## reads this before scripts are refreshed and writes it back after.
func snapshot_spawns() -> Dictionary:
	remember_state()
	var streets := {}
	for key in _streets.keys():
		var the_name := String(key)
		var raw: Dictionary = _streets[key]
		var record := raw.duplicate(true)
		record["invasion"] = _HOLIDAYS.invasion_sig(int(record.get("district", _district_of(the_name))), _zone_of(the_name.get_slice(":", 1)))
		streets[the_name] = record
	var suits := _live_suits()
	if suits != null and suits.has_method("capture_record"):
		var live: Variant = suits.call("capture_record")
		if live is Dictionary and not (live as Dictionary).is_empty():
			var record: Dictionary = (live as Dictionary).duplicate(true)
			var district := int(record.get("district", suits.get("district_id")))
			var slug := String(record.get("slug", suits.get("street_slug")))
			if not slug.is_empty():
				record["invasion"] = _HOLIDAYS.invasion_sig(district, _zone_of(slug))
				streets[_key(district, slug)] = record
	return {
		"streets": streets,
		"blocks": _blocks.duplicate(true),
		"plans": _plans.duplicate(true),
	}


func restore_spawns(saved: Dictionary) -> void:
	var streets: Variant = saved.get("streets", {})
	if streets is Dictionary:
		_streets = (streets as Dictionary).duplicate(true)
	var blocks: Variant = saved.get("blocks", {})
	if blocks is Dictionary:
		_blocks = (blocks as Dictionary).duplicate(true)
	var plans: Variant = saved.get("plans", {})
	if plans is Dictionary:
		_plans = (plans as Dictionary).duplicate(true)
	_live.clear()
	_remembered = true
	_keep_spawns = true
	_publish_buildings()


func release_spawns() -> void:
	_keep_spawns = false


## The scene did not reload. Drop the copied live street so it is not simulated twice.
func abort_spawns() -> void:
	_keep_spawns = false
	var suits := _live_suits()
	if suits == null:
		return
	var district := int(suits.get("district_id"))
	var slug := String(suits.get("street_slug"))
	if slug.is_empty():
		return
	var key := _key(district, slug)
	_streets.erase(key)
	_live[key] = true


func remember_state() -> void:
	if _remembered:
		return
	_remembered = true
	if not ToonNet.is_authority():
		return
	_load_state()


func _touch() -> void:
	_dirty = true
	_save_wait = 0.0


func _live_suits() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var suits := scene.get_node_or_null("StreetSuits")
	if suits == null or not bool(suits.get("visuals")):
		return null
	return suits


func _load_state() -> void:
	if not _SAFE.has(_STATE_PATH):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_STATE_PATH))
	if not (parsed is Dictionary):
		return
	var root: Dictionary = parsed
	var streets: Variant = root.get("streets", {})
	if streets is Dictionary:
		for key in (streets as Dictionary).keys():
			var raw: Variant = (streets as Dictionary)[key]
			if raw is Dictionary and _real(_district_of(String(key))):
				var record := _unpack_street(raw)
				# A save from before the shares changed still has the old ones.
				var slug := String(record.get("slug", String(key).get_slice(":", 1)))
				if StreetSuits.SHARES.has(slug):
					var tuned := CogRules.spawn_for(int(StreetSuits.ZONE_SLUG.find_key(slug)))
					record["tracks"] = tuned.get("tracks", StreetSuits.shares_of(slug, []))
					record["levels"] = tuned.get("levels", _street_file(slug).get("levels", record.get("levels", [])))
				var now := StreetSuits.loops_of(slug)
				if not now.is_empty() and (now["points"] != Array(record["points"]) or now["routes"] != record["routes"]):
					# Its Cogs were walking the old paths. New ones fly in.
					record.merge(now, true)
					record["cogs"] = []
				_streets[String(key)] = record
		_number_cogs()
	var buildings: Variant = root.get("buildings", {})
	if buildings is Dictionary:
		for key in (buildings as Dictionary).keys():
			var the_name := String(key)
			if the_name.begins_with("0:") or not _real(_district_of(the_name)):
				continue
			var rows: Variant = (buildings as Dictionary)[key]
			if rows is Array:
				# Nobody is left to finish winning a building back, so its shop simply returns.
				_blocks[the_name] = (rows as Array).filter(func(row: Variant) -> bool:
					return row is Dictionary and String((row as Dictionary).get("state", "")) != "liberating")
	_publish_buildings()


## The count starts over with the game, but the saved Cogs keep their numbers.
## A new Cog could get one that was taken, and touching it started a battle
## with the other. Any two already saved with the same number are split up.
func _number_cogs() -> void:
	var rows: Array[Dictionary] = []
	var highest := 0
	for key in _streets.keys():
		for item in (_streets[key] as Dictionary).get("cogs", []):
			if item is Dictionary:
				rows.append(item)
				highest = maxi(highest, int((item as Dictionary).get("do_id", 0)))
	ToonNet.skip_ids(highest)
	var taken := {}
	for row in rows:
		var number := int(row.get("do_id", 0))
		if number == 0 or taken.has(number):
			number = ToonNet.next_id()
			row["do_id"] = number
			if row.get("cog") is Dictionary:
				(row["cog"] as Dictionary)["do_id"] = number
		taken[number] = true


func _write_state() -> void:
	if not _remembered or not ToonNet.is_authority():
		return
	var streets := {}
	for key in _streets.keys():
		streets[String(key)] = _save_text[key] if _save_text.has(key) else JSON.stringify(_pack(_streets[key]))
	if _live_text.is_empty():
		_save_live()
	# Leaving the street already parked this record. Don't replace it
	# with the empty roster left behind after the suits were moved out.
	for live_key in _live_text:
		if not streets.has(live_key):
			streets[live_key] = _live_text[live_key]
	_live_text.clear()
	_save_text.clear()
	var buildings := _save_blocks if _save_blocks != "" else _blocks_text()
	_save_blocks = ""
	if streets.is_empty() and buildings == "{}":
		return
	var parts: PackedStringArray = []
	for key in streets:
		parts.append(JSON.stringify(key) + ":" + String(streets[key]))
	_SAFE.write_soon(_STATE_PATH, "{\"streets\":{" + ",".join(parts) + "},\"buildings\":" + buildings + "}")


## The street this game is standing on, ready to be written.
func _save_live() -> void:
	_live_text.clear()
	var suits := _live_suits()
	if suits == null or not suits.has_method("capture_record"):
		return
	var live: Variant = suits.call("capture_record")
	if not (live is Dictionary) or (live as Dictionary).is_empty():
		return
	var record: Dictionary = live
	var slug := String(record.get("slug", suits.get("street_slug")))
	if not slug.is_empty():
		_live_text[_key(int(record.get("district", suits.get("district_id"))), slug)] = JSON.stringify(_pack(record))


func _blocks_text() -> String:
	var buildings := {}
	for key in _blocks.keys():
		var the_name := String(key)
		if the_name.begins_with("0:"):
			continue
		buildings[the_name] = _pack(_blocks[key])
	return JSON.stringify(buildings)


func _unpack_street(raw: Dictionary) -> Dictionary:
	var record := raw.duplicate(true)
	var points: Array = []
	var raw_points: Variant = record.get("points", [])
	if raw_points is Array:
		for item in raw_points as Array:
			points.append(_as_vec(item))
	record["points"] = points
	var route := PackedInt32Array()
	var raw_route: Variant = record.get("route", [])
	if raw_route is Array:
		for item in raw_route as Array:
			route.append(int(item))
	record["route"] = route
	var routes: Array[PackedInt32Array] = []
	for item: Variant in record.get("routes", []):
		if item is Array:
			var loop := PackedInt32Array()
			for number: Variant in item as Array:
				loop.append(int(number))
			routes.append(loop)
	record["routes"] = routes
	var cogs: Variant = record.get("cogs", [])
	if cogs is Array:
		for item in cogs as Array:
			if item is Dictionary:
				_unpack_cog(item)
	# The save can be older than the game. Cogs added since then must be callable.
	var known: Variant = CogCatalog.data().get("cogs", [])
	if known is Array and not (known as Array).is_empty():
		record["catalog"] = known
	return record


func _unpack_cog(cog: Dictionary) -> void:
	for key in ["position", "goal", "ground", "door_goal"]:
		if cog.has(key):
			cog[key] = _as_vec(cog[key])


func _as_vec(value: Variant) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and (value as Array).size() >= 3:
		var nums: Array = value
		return Vector3(float(nums[0]), float(nums[1]), float(nums[2]))
	return Vector3.ZERO


func _pack(value: Variant) -> Variant:
	if value is Vector3:
		var point := value as Vector3
		return [point.x, point.y, point.z]
	if value is PackedInt32Array:
		var nums: Array = []
		for number in value as PackedInt32Array:
			nums.append(int(number))
		return nums
	if value is Dictionary:
		var out := {}
		for key in (value as Dictionary).keys():
			var item: Variant = (value as Dictionary)[key]
			out[str(key)] = item if typeof(item) <= TYPE_STRING else _pack(item)
		return out
	if value is Array:
		var rows: Array = []
		for item in value as Array:
			rows.append(item if typeof(item) <= TYPE_STRING else _pack(item))
		return rows
	return value


func _sig(rows: Array) -> String:
	var parts: PackedStringArray = []
	for item in rows:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		parts.append("%s:%s:%s:%s:%s" % [row.get("do_id", 0), row.get("phase", -1), row.get("pathed", false), row.get("slot", 0), row.get("edges", 0)])
	return "|".join(parts)
