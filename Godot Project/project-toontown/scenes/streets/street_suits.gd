extends Node
class_name StreetSuits

## The same reach as BATTLE_CELL in street_fights.gd, and how long a Cog waits there to be told.
const _BATTLE_EDGE := 12.0
const _EDGE_WAIT := 4.0
const _COG := preload("res://scenes/cogs/street_cog.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _CAMERA_WALL := preload("res://scenes/playgrounds/camera_wall.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _SPOT := preload("res://scenes/battle/spotlight.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")

## DistributedSuitPlannerAI for one street. The street wants the average of its
## min and max, then drifts inside that range. An upkeep every 10 seconds
## creates only (deficit + 3) / 4 suits, and the whole district stops at 50.
## An established cog building keeps about 1.5 suits. Those suits walk out
## a side door and later walk back into one of the same department. Clients wake a pooled actor from a
## record. They do not pick DNA themselves.

const DEPTS: PackedStringArray = ["c", "l", "m", "s"]
## Every street has a planner of its own, so this is the most one street can hold.
const TOTAL_MAX_SUITS := 50
const SUIT_BUILDING_NUM_SUITS := 1.5
## How far the nearest Cog must be before another walks out of a door.
const EXIT_ROOM := 12.0
## SuitHoodInfo min and max for each street zone.
const HOOD := {
	1100: Vector2i(1, 5),
	1200: Vector2i(1, 5),
	1300: Vector2i(1, 5),
	1400: Vector2i(1, 5),
	2100: Vector2i(5, 15),
	2200: Vector2i(3, 10),
	2300: Vector2i(3, 10),
	3100: Vector2i(1, 5),
	3200: Vector2i(1, 5),
	3300: Vector2i(1, 5),
	4100: Vector2i(1, 5),
	4200: Vector2i(1, 5),
	4300: Vector2i(1, 5),
	5100: Vector2i(1, 5),
	5200: Vector2i(1, 5),
	5300: Vector2i(1, 5),
	7100: Vector2i(5, 15),
	7200: Vector2i(5, 15),
	7300: Vector2i(5, 15),
	19100: Vector2i(5, 15),
	19200: Vector2i(5, 15),
	19300: Vector2i(5, 15),
	9100: Vector2i(1, 5),
	9200: Vector2i(1, 5),
	9300: Vector2i(1, 5),
	11000: Vector2i(3, 15),
	11200: Vector2i(10, 20),
	12000: Vector2i(10, 20),
	13000: Vector2i(10, 20),
	14000: Vector2i(10, 20),
	10000: Vector2i(10, 20),
	13200: Vector2i(10, 20),
	20100: Vector2i(10, 18),
	20200: Vector2i(10, 18),
	20400: Vector2i(42, 48),
}
## Cog HQ zones and the one department that walks there, as its row in the Cog
## list (see dept_row; Protobots are row 4). HQ suit planners only plan their own department, until an
## invasion comes: it reaches the courtyards too.
const HQ_DEPT := {
	10000: 0,
	11000: 3,
	11200: 3,
	12000: 2,
	13000: 1,
	13200: 1,
	14000: 4,
}
## A place whose Cogs walk several loops, and every one of them counts. For each loop of its file,
## in the same order: the department that owns it (-1 when nobody does) and its share of the Cogs.
## The Cog Nation city has the plaza, its fountain, the red carpet and the five districts.
const LOOPS: Dictionary[int, Array] = {
	20400: [[-1, 15], [-1, 19], [-1, 11], [3, 11], [2, 11], [1, 11], [0, 11], [4, 11]],
}
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
## Out of every hundred Cogs that fly in, how many are Bossbots, Lawbots, Cashbots, Sellbots and
## Protobots. Shops are taken over by the same shares, and the map cards and ToonTasks read them
## here too. Each row adds up to 100, and every department has at least 5 on every street. A street
## that leads to a Cog HQ has 80 of that HQ's department. These replace the tracks in the street
## files, which are still used for places not listed here, such as the Cog HQs. Cogs that walk out
## of a building are its own department.
const SHARES := {
	"silly_street": [23.75, 23.75, 23.75, 23.75, 5],
	"loopy_lane": [5, 80, 5, 5, 5],
	"punchline_place": [5, 5, 42.5, 42.5, 5],
	"barnacle_boulevard": [80, 5, 5, 5, 5],
	"seaweed_street": [5, 5, 65, 20, 5],
	"lighthouse_lane": [10, 50, 5, 30, 5],
	"driftwood_drive": [23.75, 23.75, 23.75, 23.75, 5],
	"hickory_hollow": [5, 40, 40, 10, 5],
	"smore_street": [5, 20, 20, 50, 5],
	"pancake_pass": [80, 5, 5, 5, 5],
	"oak_street": [5, 5, 5, 80, 5],
	"elm_street": [10, 10, 20, 20, 40],
	"maple_street": [20, 45, 15, 5, 15],
	"baritone_boulevard": [5, 5, 65, 10, 15],
	"alto_avenue": [5, 5, 5, 45, 40],
	"tenor_terrace": [35, 35, 5, 5, 20],
	"sleet_street": [10, 5, 35, 35, 15],
	"walrus_way": [50, 5, 5, 5, 35],
	"polar_place": [5, 80, 5, 5, 5],
	"pajama_place": [5, 5, 80, 5, 5],
	"lullaby_lane": [30, 30, 5, 5, 30],
	"sleep_street": [10, 10, 5, 40, 35],
	"barnyard_boulevard": [20, 20, 20, 20, 20],
	"haywire_highway": [15, 15, 15, 15, 40],
	"pitchfork_place": [5, 5, 5, 5, 80],
	"pipeline_pass": [20, 20, 20, 20, 20],
	"red_tape_row": [20, 20, 20, 20, 20],
	"cog_city": [20, 20, 20, 20, 20],
}
## The street each map card belongs to.
const ZONE_SLUG := {
	1100: "barnacle_boulevard",
	1200: "seaweed_street",
	1300: "lighthouse_lane",
	1400: "driftwood_drive",
	2100: "silly_street",
	2200: "loopy_lane",
	2300: "punchline_place",
	3100: "walrus_way",
	3200: "sleet_street",
	3300: "polar_place",
	4100: "alto_avenue",
	4200: "baritone_boulevard",
	4300: "tenor_terrace",
	5100: "elm_street",
	5200: "maple_street",
	5300: "oak_street",
	7100: "barnyard_boulevard",
	7200: "haywire_highway",
	7300: "pitchfork_place",
	9100: "lullaby_lane",
	9200: "pajama_place",
	9300: "sleep_street",
	19100: "hickory_hollow",
	19200: "smore_street",
	19300: "pancake_pass",
	20100: "pipeline_pass",
	20200: "red_tape_row",
	20400: "cog_city",
}
const STREETS := {
	"silly_street": "res://assets/neighborhoods/toontown_central/streets/silly_street_suits.json",
	"loopy_lane": "res://assets/neighborhoods/toontown_central/streets/loopy_lane_suits.json",
	"punchline_place": "res://assets/neighborhoods/toontown_central/streets/punchline_place_suits.json",
	"barnacle_boulevard": "res://assets/neighborhoods/donalds_dock/streets/barnacle_boulevard_suits.json",
	"seaweed_street": "res://assets/neighborhoods/donalds_dock/streets/seaweed_street_suits.json",
	"lighthouse_lane": "res://assets/neighborhoods/donalds_dock/streets/lighthouse_lane_suits.json",
	"driftwood_drive": "res://assets/neighborhoods/donalds_dock/streets/driftwood_drive_suits.json",
	"oak_street": "res://assets/neighborhoods/daisy_gardens/streets/oak_street_suits.json",
	"elm_street": "res://assets/neighborhoods/daisy_gardens/streets/elm_street_suits.json",
	"maple_street": "res://assets/neighborhoods/daisy_gardens/streets/maple_street_suits.json",
	"baritone_boulevard": "res://assets/neighborhoods/minnies_melodyland/streets/baritone_boulevard_suits.json",
	"alto_avenue": "res://assets/neighborhoods/minnies_melodyland/streets/alto_avenue_suits.json",
	"tenor_terrace": "res://assets/neighborhoods/minnies_melodyland/streets/tenor_terrace_suits.json",
	"sleet_street": "res://assets/neighborhoods/the_burrrgh/streets/sleet_street_suits.json",
	"walrus_way": "res://assets/neighborhoods/the_burrrgh/streets/walrus_way_suits.json",
	"polar_place": "res://assets/neighborhoods/the_burrrgh/streets/polar_place_suits.json",
	"barnyard_boulevard": "res://assets/neighborhoods/funny_farm/streets/barnyard_boulevard_suits.json",
	"haywire_highway": "res://assets/neighborhoods/funny_farm/streets/haywire_highway_suits.json",
	"pitchfork_place": "res://assets/neighborhoods/funny_farm/streets/pitchfork_place_suits.json",
	"hickory_hollow": "res://assets/neighborhoods/acorn_playground/streets/hickory_hollow_suits.json",
	"smore_street": "res://assets/neighborhoods/acorn_playground/streets/smore_street_suits.json",
	"pancake_pass": "res://assets/neighborhoods/acorn_playground/streets/pancake_pass_suits.json",
	"pipeline_pass": "res://assets/cog_nation/pipeline_pass_suits.json",
	"red_tape_row": "res://assets/cog_nation/red_tape_row_suits.json",
	"cog_city": "res://assets/cog_nation/cog_city_suits.json",
	"pajama_place": "res://assets/neighborhoods/donalds_dreamland/streets/pajama_place_suits.json",
	"lullaby_lane": "res://assets/neighborhoods/donalds_dreamland/streets/lullaby_lane_suits.json",
	"sleep_street": "res://assets/neighborhoods/donalds_dreamland/streets/sleep_street_suits.json",
	"sellbot_courtyard": "res://assets/cog_hq/sellbot_courtyard_suits.json",
	"sellbot_factory_exterior": "res://assets/cog_hq/sellbot_factory_exterior_suits.json",
	"cashbot_trainyard": "res://assets/cog_hq/cashbot_trainyard_suits.json",
	"lawbot_courtyard": "res://assets/cog_hq/lawbot_courtyard_suits.json",
	"protobot_yard": "res://assets/cog_hq/protobot/protobot_yard_suits.json",
	# The original keeps these two empty.
	"bossbot_country_club": "res://assets/cog_hq/bossbot_country_club_suits.json",
	"lawbot_da_lobby": "res://assets/cog_hq/lawbot_da_lobby_suits.json",
}

var json_path := ""
var street_slug := ""

var _points: Array[Vector3] = []
## Where battles are held: {zone, at}.
var _cells: Array[Dictionary] = []
var _links: Array[PackedInt32Array] = []
var _route: PackedInt32Array = PackedInt32Array()
## A Cog HQ yard is several separate loops, and Cogs walk all of them. A street is one. Extra
## loops of a street are kept only when a step climbs, so flat streets do not get them.
var _routes: Array[PackedInt32Array] = []
## The steps of a Cog HQ path, in the direction the original walks them.
var _ways: Dictionary = {}
var _starts: Array[int] = []
var _nametags: Node
var _rider: CollisionObject3D
var _count := 0
var _zone := 0
var _street_min := 1
var _street_max := 5
var _base := 1
var _desired := 1
var _adjust := 0
var _upkeep := 10.0
var _adjust_left := 300.0
var _invasion_sig := ""
var _invasion_checked := false
var _dress_left := DRESS_CHECK
var _refilling := false
var _queue: Array[Dictionary] = []
var _pool: Dictionary = {}
var _tracks: Array = []
var _levels: Array = []
var _max_type := 6
var _catalog: Array = []
var _catalog_gen := -1
var _doors: Dictionary = {}
var _timing: Dictionary = {}
var _propeller: Dictionary = {}
var _living := 0
var _path_viz: Node3D
## False when this node only fills the district AI record and draws nothing.
var visuals := true
## True while there is a battle on this street.
var _battle_near := false
var district_id := -1
var _net_sig := ""
var _net_actors: Dictionary = {}
var _shader_done := false
var _shader_hold: Node


static func attach(host: Node3D) -> void:
	if Engine.is_editor_hint() or host.get_node_or_null("StreetSuits") != null:
		return
	var base := host.scene_file_path.get_file().get_basename()
	if not STREETS.has(base):
		return
	var path := str(STREETS[base])
	if not FileAccess.file_exists(path):
		return
	var script := load("res://scenes/streets/street_suits.gd") as GDScript
	var node := script.new() as Node
	node.name = "StreetSuits"
	node.set("json_path", path)
	node.set("street_slug", base)
	host.add_child(node)


func _ready() -> void:
	if not _load_street() or not _load_catalog():
		return
	_load_doors()
	_build_route()
	if _route.size() < 2:
		return
	if district_id < 0:
		district_id = ToonNet.district_id()
	if not visuals:
		_seed()
		return
	_build_layout()
	_prepare_nametags()
	var pool := Node3D.new()
	pool.name = "CogPool"
	add_child(pool)
	tree_exiting.connect(_park)
	var saved := _claim()
	if not saved.is_empty():
		_desired = int(saved.get("desired", _desired))
		_adjust = int(saved.get("adjust", _adjust))
		_upkeep = float(saved.get("upkeep", randf_range(10.0, 12.0)))
		_adjust_left = float(saved.get("adjust_left", randf_range(300.0, 310.0)))
		var raw_rows: Variant = saved.get("cogs", [])
		if raw_rows is Array:
			for item in raw_rows as Array:
				if item is Dictionary:
					_queue.append(item)
		_invasion_sig = String(saved.get("invasion", ""))
	else:
		# initTasks waits POP_UPKEEP_DELAY plus up to two seconds. The street
		# does not dump its whole population on the first frame.
		_upkeep = randf_range(10.0, 12.0)
		_adjust_left = randf_range(300.0, 310.0)
	if not ToonNet.is_authority():
		ToonNet.request_suits(district_id, street_slug)
	_warm_now()


## Builds one of every cog on this street's list while the loading screen is
## still up. Building them one per frame after the toon arrived made the first
## second of walking choppy, because each first build also loads that cog's
## models and textures. A cog from outside the list, such as an invasion cog
## from the district, still warms one per frame in _process.
func _warm_now() -> void:
	while StreetCog.index_next():
		pass
	for item in _catalog:
		if item is Dictionary and not _code_ready(str((item as Dictionary).get("code", ""))):
			_warm_code(item)


func _process(delta: float) -> void:
	if not visuals:
		return
	if _nametags != null:
		_nametags.set("camera", get_viewport().get_camera_3d())
		_nametags.call("place")
	# Clip indexes, the suit shader, and the queued suit models are ready
	# before a cog is allowed to appear. That work used to land on the spawn frame.
	if _warm_step():
		return
	if not ToonNet.is_authority():
		if _warm_net():
			return
		_apply_net()
		_wait_by_battles(delta)
		_keep_room(delta)
		_spread_out()
		StreetCog.bake_one()
		return
	_watch_invasion()
	_watch_dress(delta)
	_meet_battles()
	_keep_room(delta)
	_spread_out()
	if not _queue.is_empty():
		var job: Dictionary = _queue.pop_front()
		_spawn_state(job)
		_publish_net()
		return
	_warm_idle()
	_upkeep -= delta
	if _upkeep <= 0.0:
		_upkeep = randf_range(10.0, 12.0)
		_authorize()
	_adjust_left -= delta
	if _adjust_left <= 0.0:
		_adjust_left = randf_range(300.0, 310.0)
		_nudge()
	# Looking over all the Cogs of the city for news takes a while.
	if not keeps_loops(_zone) or Engine.get_process_frames() % 6 == 3:
		_publish_net()


## Cogs who are too close together on the sidewalk move apart. See StreetCog.pace_behind.
func _spread_out() -> void:
	# The city has eight loops to look through, and nobody there is ever in a hurry.
	if keeps_loops(_zone) and Engine.get_process_frames() % 6 != 0:
		return
	var lanes: Dictionary = {}
	var walkers: Array[Array] = []
	for child in get_children():
		if not child.has_method("lane_state"):
			continue
		var state: Dictionary = child.call("lane_state")
		if state.is_empty():
			child.call("keep_apart", 0.0 if _waiting.has(int(child.get_meta("do_id", 0))) else 1.0)
			continue
		var route_id := int(child.get_meta("route_id", 0))
		var key := Vector2i(route_id, int(state["slot"]))
		if not lanes.has(key):
			lanes[key] = []
		(lanes[key] as Array).append(state)
		walkers.append([child, state, route_id])
	for walker: Array in walkers:
		var mine: Dictionary = walker[1]
		var pace := 1.0
		for ahead in 2:
			for other: Dictionary in lanes.get(Vector2i(int(walker[2]), (int(mine["slot"]) + ahead) % int(mine["many"])), []):
				if other == mine or ahead == 0 and not StreetCog.leads(float(other["left"]), int(other["id"]), float(mine["left"]), int(mine["id"])):
					continue
				pace = minf(pace, StreetCog.pace_behind((mine["at"] as Vector3).distance_to(other["at"]), bool(other["waits"])))
		(walker[0] as Node).call("keep_apart", 0.0 if _waiting.has(int(mine["id"])) else pace)


const _ROOM_LOOK := 0.1
## How long a Cog who waited for nothing may walk on before it looks out for others again.
const _WALK_ON := 4.0
var _room_left := 0.0
## The Cogs who wait for another one now, and for how long each has. See StreetCog.who_waits.
var _waiting: Dictionary = {}
var _waited: Dictionary = {}


func _keep_room(delta: float) -> void:
	_room_left -= delta
	if _room_left > 0.0:
		return
	var passed := _ROOM_LOOK - _room_left
	_room_left = _ROOM_LOOK
	var rows: Array = []
	var by_id := {}
	for child in get_children():
		if child is StreetCog:
			var row := (child as StreetCog).room_row()
			if not row.is_empty():
				rows.append(row)
				by_id[row[0]] = child
	_waiting = StreetCog.who_waits(rows)
	var times := {}
	for id: int in _waiting.keys():
		var time := float(_waited.get(id, 0.0)) + passed
		times[id] = time
		if time < (StreetCog.STUCK if int(_waiting[id]) == 1 else StreetCog.PATIENCE):
			continue
		# The server sends one of them off. Its word may take a moment to get here.
		if ToonNet.is_authority():
			(by_id[id] as StreetCog).fly_away()
		elif time > StreetCog.PATIENCE * 1.5:
			times[id] = -_WALK_ON
	# The server never said so, so there is nobody in the way over there. It walks on.
	for id: int in _waited:
		if by_id.has(id) and float(times.get(id, _waited[id])) < 0.0:
			times[id] = float(times.get(id, float(_waited[id]) + passed))
			_waiting.erase(id)
	_waited = times


## Someone else's street: the server decides what a Cog does at a battle, and its word takes a
## moment to get here. The Cog stands still at the edge until then, but never for long.
func _wait_by_battles(delta: float) -> void:
	var rows: Array = ToonNet.latest("fights:%d:%s" % [district_id, street_slug]).get("rows", [])
	if rows.is_empty() and not _battle_near:
		return
	_battle_near = not rows.is_empty()
	for child in get_children():
		if not child.has_method("on_lane") or bool(child.get_meta("factory", false)) or not bool(child.call("on_lane")):
			continue
		var near := false
		for item: Variant in rows:
			var fight := item as Dictionary
			if fight == null or String(fight.get("state", "")) in ["", "gone"] or int(fight.get("building", 0)) != 0:
				continue
			var middle := _as_vec(fight.get("origin", []))
			var at := (child as Node3D).global_position
			if Vector2(middle.x - at.x, middle.z - at.z).length() < _BATTLE_EDGE:
				near = true
				break
		var waited := float(child.get_meta("edge_wait", 0.0)) + delta if near else 0.0
		child.set_meta("edge_wait", waited)
		child.set_meta("edge_stop", near and waited < _EDGE_WAIT)


## DistributedSuitAI.__enterZone: a Cog that walks into a battle joins it or flies away. It never
## walks through. StreetTraffic does the same on the streets nobody here is looking at.
func _meet_battles() -> void:
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights == null:
		return
	var active := bool(fights.call("slug_active", district_id, street_slug))
	if not active and not _battle_near:
		return
	_battle_near = active
	for child in get_children():
		if not child.has_method("on_lane") or bool(child.get_meta("factory", false)):
			continue
		var cog_id := int(child.get_meta("do_id", 0))
		if active and bool(child.call("on_lane")) and not bool(child.get_meta("office_hidden", false)) and String(child.get("_take_stage")) != "door":
			if String(fights.call("walk_into_battle", district_id, street_slug, cog_id, (child as Node3D).global_position)) == "leave":
				child.call("fly_away")
		child.set_meta("stand_by", active and bool(fights.call("cog_paused", cog_id)))


func _prepare_nametags() -> void:
	var script := load("res://scenes/toons/nametags.gd") as GDScript
	var board := script.new() as Node
	board.name = "Nametags"
	add_child(board)
	var layer := CanvasLayer.new()
	layer.name = "CogNametags"
	layer.layer = 0  # Under the screen UI.
	add_child(layer)
	board.set("layer", layer)
	board.set("occlude", _nametag_blocked)
	_nametags = board


## A wall between the camera and the suit hides the card. Floors do not.
func _nametag_blocked(actor: Node3D, point: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	# Off-screen names do not need a ray. The ray walks the block's triangle
	# mesh, and doing that for every suit is what dropped the street.
	if cam.is_position_behind(point) or not cam.is_position_in_frustum(point):
		return true
	var tick := Engine.get_process_frames()
	var slot := int(actor.get_instance_id()) % 12
	var since := tick - int(actor.get_meta("occ_at", -100))
	# A name that was off the screen a moment ago is looked at again right away.
	actor.set_meta("occ_at", tick)
	if tick % 12 != slot and since <= 1:
		return bool(actor.get_meta("occ", false))
	# The name only goes when all of it is behind something. A mailbox in front
	# of the suit's legs, or a tree trunk, does not cover the card.
	var world := actor.get_world_3d()
	var eye := cam.global_position
	var side := cam.global_basis.x * 1.6
	var blocked := true
	for spot: Vector3 in [point, point + side, point - side]:
		if not _sight_blocked(world, eye, spot):
			blocked = false
			break
	actor.set_meta("occ", blocked)
	return blocked


## A block is one solid: the sidewalk and the walls share a body. Skipping
## that body after a floor hit let the name show through the wall.
func _sight_blocked(world: World3D, origin: Vector3, point: Vector3) -> bool:
	if world == null:
		return false
	var space := world.direct_space_state
	var target := point
	var from := origin
	var steps := 0
	while steps < 2:
		steps += 1
		var span := from.distance_to(target)
		if span < 0.45:
			return false
		var query := PhysicsRayQueryParameters3D.create(from, target)
		query.collide_with_areas = false
		query.hit_back_faces = true
		# An elevator's opening is not solid, but the camera's own wall covers it.
		query.collision_mask = 1 | _CAMERA_WALL.LAYER
		var rider := _rider_rid()
		if rider.is_valid():
			query.exclude = [rider]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return false
		var normal: Vector3 = hit["normal"]
		var hit_at: Vector3 = hit["position"]
		if hit_at.distance_to(target) < 0.45:
			return false
		if normal.y > 0.55:
			var dir := target - from
			if dir.length() < 0.05:
				return false
			dir = dir.normalized()
			var ahead := hit_at + dir * 0.3
			if ahead.distance_to(target) >= span - 0.05:
				return false
			from = ahead
			continue
		return true
	return false


func _rider_rid() -> RID:
	if _rider != null and is_instance_valid(_rider):
		return _rider.get_rid()
	var found := get_tree().root.find_child("Player", true, false) as CollisionObject3D
	_rider = found
	if _rider == null:
		return RID()
	return _rider.get_rid()

func _load_street() -> bool:
	if not FileAccess.file_exists(json_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	var raw_points: Array = data.get("points", [])
	for item in raw_points:
		var row: Array = item
		# DNA stand height is -0.5, a half unit into the sidewalk at y = 0.
		# Lifting that to 0 leaves the suit hovering above the street.
		_points.append(Vector3(float(row[0]), float(row[1]), float(row[2])))
	_links.resize(_points.size())
	for index in _points.size():
		_links[index] = PackedInt32Array()
	var raw_edges: Array = data.get("edges", [])
	for item in raw_edges:
		var edge: Array = item
		var a := int(edge[0])
		var b := int(edge[1])
		if a < 0 or b < 0 or a >= _points.size() or b >= _points.size() or a == b:
			continue
		_ways[Vector2i(a, b)] = true
		if not _links[a].has(b):
			_links[a].append(b)
		if not _links[b].has(a):
			_links[b].append(a)
	for index in _links.size():
		if not _links[index].is_empty():
			_starts.append(index)
	var raw_cells: Array = data.get("cells", [])
	for index in raw_cells.size():
		var cell: Dictionary = raw_cells[index]
		var pos: Array = cell.get("pos", [])
		if pos.size() >= 3:
			_cells.append({"zone": str(cell.get("zone", index)), "at": Vector3(float(pos[0]), float(pos[1]), float(pos[2]))})
	_count = int(data.get("count", 0))
	_zone = int(data.get("zone", 0))
	var span: Vector2i = HOOD.get(_zone, Vector2i(_count, _count))
	_street_min = span.x
	_street_max = maxi(span.y, span.x)
	_tracks = shares_of(street_slug, data.get("tracks", []))
	_levels = data.get("levels", [])
	CogRules.note_shared(ToonNet.latest("dev:rules"))
	var tuned := CogRules.spawn_for(_zone)
	if tuned.has("tracks"):
		_tracks = tuned["tracks"]
	if tuned.has("levels"):
		_levels = tuned["levels"]
	if tuned.has("min"):
		_street_min = int(tuned["min"])
	if tuned.has("max"):
		_street_max = maxi(int(tuned["max"]), _street_min)
	_base = int((_street_min + _street_max) / 2)
	if _base < 1:
		_base = maxi(_count, 1)
	_desired = _base
	_max_type = int(data.get("max_type", 6))
	return not _points.is_empty() and not _starts.is_empty() and _count > 0


## The path the Cogs walk, as pairs of points: where each stretch starts and ends.
func lane() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for index in _links.size():
		for other in _links[index]:
			if other > index:
				out.append(_points[index])
				out.append(_points[other])
	return out


## One directed loop. The street center stays on the cog's left, so the
## walk stays on the right sidewalk until the end, then comes back the other side.
func _build_route() -> void:
	var start := -1
	for index in _links.size():
		if _links[index].size() == 2:
			start = index
			break
	if start < 0 and not _starts.is_empty():
		start = _starts[0]
	if start < 0:
		return
	var route := _trace_loop(start)
	if route.size() < 2:
		return
	_route = route
	_routes = [route]
	_collect_stair_loops()


func _trace_loop(start: int) -> PackedInt32Array:
	var route := PackedInt32Array()
	var prev := -1
	var cur := start
	var guard := _points.size() + 2
	while guard > 0:
		guard -= 1
		route.append(cur)
		var nxt := _next_lane(prev, cur)
		if nxt < 0 or nxt == start:
			break
		prev = cur
		cur = nxt
	if route.size() < 2:
		return PackedInt32Array()
	if _walks_backward(route):
		var flipped := PackedInt32Array()
		var index := route.size() - 1
		while index >= 0:
			flipped.append(route[index])
			index -= 1
		route = flipped
	return route


## The Cog HQs and the places in LOOPS keep every loop of their file.
static func keeps_loops(zone: int) -> bool:
	return HQ_DEPT.has(zone) or LOOPS.has(zone)


## The loops of a Cog HQ go the way its file says. A street's file does not say.
func _walks_backward(route: PackedInt32Array) -> bool:
	if keeps_loops(_zone):
		var ahead := 0
		for index in route.size():
			var a := int(route[index])
			var b := int(route[(index + 1) % route.size()])
			ahead += int(_ways.has(Vector2i(a, b))) - int(_ways.has(Vector2i(b, a)))
		if ahead != 0:
			return ahead < 0
	return _right_hand_score(route) < 0.0


## A landing-to-landing step shorter than 80 is a staircase. The long drops
## off the station platform are not.
func _collect_stair_loops() -> void:
	var used := {}
	for index in _route:
		used[int(index)] = true
	for start in _links.size():
		if used.has(start) or _links[start].size() < 2:
			continue
		var route := _trace_loop(start)
		var fresh := false
		for index in route:
			if used.has(int(index)):
				fresh = false
				break
			fresh = true
		if not fresh or not (keeps_loops(_zone) or _climbs(route)):
			continue
		for index in route:
			used[int(index)] = true
		_routes.append(route)


func _climbs(route: PackedInt32Array) -> bool:
	for index in route.size():
		var a := _points[route[index]]
		var b := _points[route[(index + 1) % route.size()]]
		if absf(a.y - b.y) < 8.0:
			continue
		if Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) < 80.0:
			return true
	return false


func _pick_route() -> int:
	return pick_loop(_routes, _zone)


## The original picks any point of the street to fly in to, so a longer loop gets more Cogs.
## A place in LOOPS says how many.
static func pick_loop(loops: Array, zone := 0) -> int:
	if LOOPS.has(zone):
		return mini(pick_dept((LOOPS[zone] as Array).map(func(row: Array) -> int: return int(row[1]))), loops.size() - 1)
	var many := 0
	for loop: PackedInt32Array in loops:
		many += loop.size()
	var left := randi() % maxi(many, 1)
	for index in loops.size():
		left -= (loops[index] as PackedInt32Array).size()
		if left < 0:
			return index
	return 0


func _next_lane(prev: int, cur: int) -> int:
	var options := _links[cur]
	if options.is_empty():
		return -1
	if prev < 0:
		return int(options[0])
	var incoming := Vector2(_points[cur].x - _points[prev].x, _points[cur].z - _points[prev].z)
	var best := -1
	var best_dot := -2.0
	var best_len := 0.0
	for index in options.size():
		var nxt := int(options[index])
		if nxt == prev:
			continue
		var step := Vector2(_points[nxt].x - _points[cur].x, _points[nxt].z - _points[cur].z)
		var length := step.length()
		var denom := incoming.length() * length
		var dot := 0.0 if denom < 0.0001 else incoming.dot(step) / denom
		if best < 0 or dot > best_dot + 0.02 or (absf(dot - best_dot) <= 0.02 and length < best_len):
			best = nxt
			best_dot = dot
			best_len = length
	return best


func _right_hand_score(route: PackedInt32Array) -> float:
	var center := Vector2.ZERO
	for point in _points:
		center += Vector2(point.x, point.z)
	center /= float(_points.size())
	var score := 0.0
	for index in route.size():
		var a := _points[route[index]]
		var b := _points[route[(index + 1) % route.size()]]
		var dir := Vector2(b.x - a.x, b.z - a.z)
		var left := Vector2(dir.y, -dir.x)
		score += left.dot(center - Vector2(a.x, a.z))
	return score


func _load_catalog() -> bool:
	if _catalog_gen == CogCatalog.generation() and not _catalog.is_empty():
		return true
	var data := CogCatalog.data()
	if data.is_empty():
		return false
	_catalog = data.get("cogs", [])
	_timing = data.get("timing", {})
	_propeller = data.get("propeller", {})
	_catalog_gen = CogCatalog.generation()
	return not _catalog.is_empty()


func _build_layout() -> void:
	var paths := Node3D.new()
	paths.name = "SuitPaths"
	add_child(paths)
	for index in _points.size():
		var marker := Marker3D.new()
		marker.name = "SuitPoint_%d" % index
		marker.position = _points[index]
		paths.add_child(marker)
	var cells := Node3D.new()
	cells.name = "BattleCells"
	add_child(cells)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	var data: Dictionary = parsed
	var raw_cells: Array = data.get("cells", [])
	for index in raw_cells.size():
		var cell: Dictionary = raw_cells[index]
		var pos: Array = cell.get("pos", [])
		if pos.size() < 3:
			continue
		var zone := str(cell.get("zone", index))
		var area := Area3D.new()
		area.name = "BattleCell_%s" % zone
		area.collision_layer = 0
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = false
		area.position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(float(cell.get("width", 20.0)), 4.0, float(cell.get("height", 20.0)))
		shape.shape = box
		area.add_child(shape)
		cells.add_child(area)


## DistributedSuitPlanner.showPaths. Street points are green, side doors are
## blue, and each battle cell is a white ring. Typing the word again removes it.
func toggle_paths() -> String:
	if _path_viz != null and is_instance_valid(_path_viz):
		_path_viz.queue_free()
		_path_viz = null
		return "Cog paths are off."
	if _points.is_empty():
		return "This street has no cog path."
	var viz := Node3D.new()
	viz.name = "PathViz"
	add_child(viz)
	_path_viz = viz
	var green := _path_material(Color(0.15, 1.0, 0.2, 1.0))
	var blue := _path_material(Color(0.2, 0.45, 1.0, 1.0))
	var white := _path_material(Color(1.0, 1.0, 1.0, 1.0))
	var walked := {}
	for route in _routes:
		for index in route.size():
			var a := int(route[index])
			var b := int(route[(index + 1) % route.size()])
			var key := "%d>%d" % [a, b]
			if walked.has(key):
				continue
			walked[key] = true
			_path_span(viz, _points[a], _points[b], green)
			_path_arrow(viz, _points[a], _points[b], green)
	for a in _links.size():
		for b in _links[a]:
			if a >= int(b):
				continue
			if walked.has("%d>%d" % [a, b]) or walked.has("%d>%d" % [b, a]):
				continue
			_path_span(viz, _points[a], _points[int(b)], green)
	for index in _points.size():
		_path_mark(viz, _points[index], green)
		_path_label(viz, _points[index], "%d\n%.1f, %.1f" % [index, _points[index].x, _points[index].z], Color(0.15, 1.0, 0.2))
	for block in _doors.keys():
		var doors: Array = _doors[block]
		for item in doors:
			if not (item is Dictionary):
				continue
			var door: Dictionary = item
			var at := _as_vec(door.get("pos", []))
			var exit := _as_vec(door.get("exit", []))
			_path_span(viz, at, exit, blue)
			_path_mark(viz, at, blue)
			_path_label(viz, at, "S%d" % int(block), Color(0.3, 0.55, 1.0))
	var cells := get_node_or_null("BattleCells")
	if cells != null:
		for child in cells.get_children():
			if not (child is Node3D):
				continue
			var spot := (child as Node3D).position
			_path_ring(viz, spot, 9.0, white)
			var zone := String(child.name).trim_prefix("BattleCell_")
			_path_label(viz, spot, zone, Color(1, 1, 1))
	return "Cog paths are on. %d points, %s." % [_points.size(), json_path.get_file()]


func _path_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	return mat


func _path_span(parent: Node3D, a: Vector3, b: Vector3, mat: Material) -> void:
	var delta := b - a
	var length := delta.length()
	if length < 0.05:
		return
	var dir := delta / length
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.95:
		up = Vector3.FORWARD
	var side := up.cross(dir).normalized()
	up = dir.cross(side).normalized()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.18, 0.08, length)
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = (a + b) * 0.5 + Vector3(0, 0.85, 0)
	inst.basis = Basis(side, up, dir)
	parent.add_child(inst)


func _path_arrow(parent: Node3D, a: Vector3, b: Vector3, mat: Material) -> void:
	var delta := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length := delta.length()
	if length < 4.0:
		return
	var dir := delta / length
	var side := Vector3.UP.cross(dir).normalized()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 0.32
	mesh.height = 1.15
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = a + dir * 2.6 + Vector3(0, 0.9, 0)
	inst.basis = Basis(side, dir, side.cross(dir))
	parent.add_child(inst)


func _path_mark(parent: Node3D, at: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.45, 0.45, 0.45)
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.position = at + Vector3(0, 0.85, 0)
	parent.add_child(inst)


func _path_label(parent: Node3D, at: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = ToonGui.sign_font()
	label.font_size = 56
	label.pixel_size = 0.014
	label.modulate = color
	label.outline_size = 12
	label.outline_modulate = Color(0, 0, 0, 1)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = at + Vector3(0, 2.4, 0)
	parent.add_child(label)


func _path_ring(parent: Node3D, center: Vector3, radius: float, mat: Material) -> void:
	var steps := 24
	for step in steps:
		var a0 := TAU * float(step) / float(steps)
		var a1 := TAU * float(step + 1) / float(steps)
		var p0 := center + Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1 := center + Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		_path_span(parent, p0, p1, mat)


## The block's battle spot. DNA puts it near the middle of the road. When the
## two sidewalks are a clear pair, the spot is the point halfway between them.
func battle_spot(near: Vector3) -> Dictionary:
	var cell := _nearest_cell(near)
	if cell.is_empty():
		return {}
	var zone := String(cell["zone"])
	var at: Vector3 = cell["at"]
	if not json_path.contains("cog_hq"):
		var middle := _between_sidewalks(at)
		if middle != Vector3.INF:
			return {"at": middle, "zone": zone}
	return {"at": at, "zone": zone}


func _nearest_cell(near: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for cell in _cells:
		var at: Vector3 = cell["at"]
		var flat := Vector2(at.x - near.x, at.z - near.z).length_squared()
		if flat < best_d:
			best_d = flat
			best = cell
	return best


## A street's paths and battle spots without its scene, for a server where nobody has
## that street open. The caller keeps it and frees it.
static func map_of(slug: String) -> StreetSuits:
	if not STREETS.has(slug):
		return null
	var map := StreetSuits.new()
	map.json_path = String(STREETS[slug])
	map.street_slug = slug
	map._load_street()
	return map


## The loops a Cog HQ has now, for a save from before they changed. Empty for a street.
static func loops_of(slug: String) -> Dictionary:
	var map := map_of(slug)
	if map == null:
		return {}
	var found := {}
	if keeps_loops(map._zone):
		map._build_route()
		found = {"points": map._points, "route": map._route, "routes": map._routes}
	map.free()
	return found


func _between_sidewalks(cell: Vector3) -> Vector3:
	if _points.size() < 2:
		return Vector3.INF
	var space := get_parent() as Node3D
	var local := cell
	if space != null:
		local = space.to_local(cell)
	var point_a := Vector3.ZERO
	var street := Vector3.ZERO
	var best := INF
	var found := false
	for index in _points.size():
		for other in _links[index]:
			if other < index:
				continue
			var hit := _segment_point(local, _points[index], _points[other])
			var dist := Vector2(hit.x - local.x, hit.z - local.z).length()
			if dist < best:
				best = dist
				point_a = hit
				street = _points[other] - _points[index]
				found = true
	if not found:
		return Vector3.INF
	street.y = 0.0
	if street.length_squared() < 0.0001:
		return Vector3.INF
	street = street.normalized()
	var point_b := Vector3.ZERO
	var best_span := INF
	var have_b := false
	for index in _points.size():
		for other in _links[index]:
			if other < index:
				continue
			var hit := _segment_point(local, _points[index], _points[other])
			var across := hit - point_a
			across.y = 0.0
			var span := across.length()
			if span < 8.0 or span > 14.0:
				continue
			if absf(across.normalized().dot(street)) > 0.35:
				continue
			var along := Vector2(local.x - point_a.x, local.z - point_a.z)
			var curb := Vector2(across.x, across.z)
			var den := curb.length_squared()
			if den < 0.0001:
				continue
			var t := along.dot(curb) / den
			if t < 0.15 or t > 0.85:
				continue
			var on_line := point_a + across * t
			if Vector2(local.x - on_line.x, local.z - on_line.z).length() > 0.75:
				continue
			if span < best_span:
				best_span = span
				point_b = hit
				have_b = true
	if not have_b:
		return Vector3.INF
	var middle := (point_a + point_b) * 0.5
	if space != null:
		return space.to_global(middle)
	return middle


func _segment_point(local: Vector3, a: Vector3, b: Vector3) -> Vector3:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var den := ab.length_squared()
	var t := 0.0
	if den > 0.0001:
		var ap := Vector2(local.x - a.x, local.z - a.z)
		t = clampf(ap.dot(ab) / den, 0.0, 1.0)
	return a.lerp(b, t)


## Established suit buildings on this street. The count is the server's list.
func established_suit_buildings() -> int:
	var snap := ToonNet.latest("buildings:%d:%s" % [district_id, street_slug])
	var rows: Variant = snap.get("rows", [])
	if rows is Array:
		return (rows as Array).size()
	return 0


## The record a server would replicate. A client wakes a pooled actor from
## one of these and does not choose the suit itself.
## doSummonSingleCog. The named suit flies in at the street point closest
## to the toon. A level of -1 lets the street roll one, then clamps it to
## the range that cog type can actually be.
func summon_named(query: String, level: int, near: Vector3) -> String:
	var parsed := parse_summon(query)
	var conflict := String(parsed.get("conflict", ""))
	if conflict != "":
		return conflict
	if String(parsed["name"]).is_empty():
		return "Name a cog. Try ~suit flunky, ~suit pp 5, or ~suit cold caller skelecog."
	var cog := _find_named(String(parsed["name"]))
	if cog.is_empty():
		return "Unknown cog \"%s\"." % String(parsed["name"])
	if _route.size() < 2 or _points.is_empty():
		return "This street has no cog spawn points."
	var cog_type := int(cog.get("type", 1))
	var rolled := cog_type
	if level > 0:
		rolled = level
	elif not _levels.is_empty():
		rolled = int(_levels[randi() % _levels.size()])
	cog["level"] = _COG_LEVELS.fit(cog_type, rolled)
	dress_summon(cog, parsed, _zone)
	var shown := String(cog["name"])
	if bool(parsed.get("laser", false)):
		shown = String(cog["name"])
	elif bool(parsed.get("waiter", false)):
		shown = "Waiter %s" % shown
	if bool(parsed["revives"]):
		shown += " v3.0" if bool(parsed.get("third", false)) else " v2.0"
	# A client does not create the suit. The district AI does, then everyone plays it.
	if not ToonNet.is_authority():
		ToonNet.ask_summon(district_id, street_slug, query, int(cog["level"]), near)
		return "A Level %d %s is flying in." % [int(cog["level"]), shown]
	if not visuals:
		return _summon_parked(cog, near)
	var net_id := ToonNet.next_id()
	cog["do_id"] = net_id
	_queue.push_front({
		"cog": cog,
		"do_id": net_id,
		"slot": _roomy_slot(near),
		"phase": -1,
	})
	return "A Level %d %s is flying in." % [int(cog["level"]), shown]


## The most Cogs there can be on one street when more are sent after a Toon.
const CROWDED := 54


## A Cog who lands right at a spot, not on the lane, and then walks to the nearest loop. It is
## what the place's own shares and levels give. Empty when there is no way to walk.
static func drop_job(at: Vector3, points: Array, routes: Array, cog: Dictionary) -> Dictionary:
	var best := INF
	var job := {}
	for loop: int in routes.size():
		var route: PackedInt32Array = routes[loop]
		for slot: int in route.size():
			var point: Vector3 = points[route[slot]]
			var far := Vector2(point.x - at.x, point.z - at.z).length_squared()
			if far < best:
				best = far
				job["route_id"] = loop
				job["slot"] = slot
	if job.is_empty() or cog.is_empty():
		return {}
	var id := ToonNet.next_id()
	cog["do_id"] = id
	var ground := Vector3(at.x, (points[(routes[job["route_id"]] as PackedInt32Array)[job["slot"]]] as Vector3).y, at.z)
	job.merge({"cog": cog, "do_id": id, "phase": 0, "fly": 0.0, "joining": true, "goal": ground, "ground": ground, "position": ground + Vector3(0.0, StreetCog.SKY_HEIGHT, 0.0)})
	return job


func drop_in(at: Vector3) -> bool:
	if _living + _queue.size() >= CROWDED:
		return false
	var job := drop_job(at, _points, _routes, _pick_cog(0))
	if job.is_empty():
		return false
	_queue.push_front(job)
	return true


## ~suit flunky skelecog. createNewSuit's skelecog flag, then Suit.makeSkeleton.
## ~suit flunky v2 sets skeleRevives. A suited cog can be one or the other.
## ~suit flunky laser is that skelecog drawn with setVirtual. ~suit flunky waiter
## is Suit.makeWaiter, and only a Bossbot has that suit.
static func parse_summon(query: String) -> Dictionary:
	var skeleton := false
	var revives := false
	var third := false
	var laser := false
	var waiter := false
	var beam := 0
	var henchman := false
	var names := PackedStringArray()
	for part in query.split(" ", false):
		var key := part.to_lower()
		if key == "skelecog" or key == "skele" or key == "skeleton" or key == "sk":
			skeleton = true
		elif key == "laser" or key == "lasers" or key == "virtual":
			laser = true
			skeleton = true
		elif _SPOT.WORDS.has(key):
			beam = int(_SPOT.WORDS[key])
			laser = true
			skeleton = true
		elif key == "waiter" or key == "waiters":
			waiter = true
		elif key == "henchman" or key == "henchmen":
			henchman = true
		elif key == "v2" or key == "v2.0" or key == "version2" or key == "revive":
			revives = true
		elif key == "v3" or key == "v3.0" or key == "version3":
			revives = true
			third = true
		else:
			names.append(part)
	var conflict := ""
	if skeleton and revives:
		conflict = "A v2.0 Cog can't be a Skelecog."
	elif waiter and skeleton:
		conflict = "A waiter Cog can't be a Skelecog."
	return {
		"name": " ".join(names),
		"skeleton": skeleton,
		"revives": revives,
		"third": third,
		"laser": laser,
		"beam": beam,
		"waiter": waiter,
		"henchman": henchman,
		"conflict": conflict,
	}


## Suit.makeSkeleton. The robot mesh already includes the 1.0173 scale. The
## suit's own scale is applied when it appears. The displayed name is Skelecog.
static func dress_skeleton(cog: Dictionary) -> void:
	var suit_body := String(cog.get("body", "c"))
	cog["name"] = "Skelecog"
	cog["skeleton"] = true
	cog["model"] = "res://assets/cogs/suits/robot_%s.glb" % suit_body
	cog["walk"] = "res://assets/cogs/anims/robot_%s/walk.walk" % suit_body
	cog["neutral"] = "res://assets/cogs/anims/robot_%s/neutral.walk" % suit_body
	cog["landing"] = "res://assets/cogs/anims/robot_%s/landing.walk" % suit_body
	cog["scale"] = float(cog.get("scale", 1.0))
	cog["laser"] = false
	cog["waiter"] = false


## setVirtual on a skelecog. Same robot body. The additive pass is the laser, in the color of
## one of the six in spotlight.gd. 0 picks any of them, and -1 is for a v3.0, which is none.
static func dress_laser(cog: Dictionary, beam := 0) -> void:
	dress_skeleton(cog)
	cog["laser"] = true
	if beam < 0:
		return
	cog["beam"] = beam if beam > 0 else _SPOT.any()
	cog["name"] = _SPOT.NAMES[int(cog["beam"])]


## setSkeleRevives. The suit stays dressed. The name card gains " v2.0".
## The first time it is defeated it comes back as a Skelecog.
static func dress_v2(cog: Dictionary) -> void:
	cog["revives"] = 1
	cog["skeleton"] = false
	cog["laser"] = false


## Three lives: the suit, a Skelecog, then a blueprint made of laser light. The
## name card says v3.0 through all of them.
static func dress_v3(cog: Dictionary) -> void:
	dress_v2(cog)
	cog["revives"] = 2
	cog["version"] = 3


## Suit.makeWaiter. The white jacket, sleeves, and legs replace the business suit.
static func dress_waiter(cog: Dictionary) -> void:
	cog["waiter"] = true


## How often a street looks for Cogs dressed for an invasion that is over.
const DRESS_CHECK := 3.0


## v2.0 Cogs, Skelecogs and waiters only walk a street while an invasion of them
## is on. One called in with ~suit may stay. A v2.0 that fell once is a Skelecog.
static func overdressed(cog: Dictionary, plan: Dictionary, zone: int = 0) -> bool:
	if bool(cog.get("summoned", false)):
		return false
	if _HENCHMEN.at_home(zone):
		return not bool(cog.get("henchman", false))
	if bool(cog.get("henchman", false)) and not bool(plan.get("henchmen", false)):
		return true
	var twice := bool(plan.get("revives", false))
	if int(cog.get("version", 0)) == 3 and not bool(plan.get("third", false)):
		return true
	if int(cog.get("revives", 0)) > 0 and not twice:
		return true
	if bool(cog.get("skeleton", false)) and not (twice or bool(plan.get("skeleton", false)) or bool(plan.get("laser", false))):
		return true
	return bool(cog.get("waiter", false)) and not bool(plan.get("waiter", false))


static func dress_summon(cog: Dictionary, parsed: Dictionary, zone: int) -> void:
	cog["summoned"] = true
	if bool(parsed.get("henchman", false)) or _HENCHMEN.at_home(zone):
		cog["henchman"] = true
	if bool(parsed.get("laser", false)):
		dress_laser(cog, int(parsed.get("beam", 0)))
	elif bool(parsed.get("skeleton", false)):
		dress_skeleton(cog)
	elif bool(parsed.get("third", false)):
		dress_v3(cog)
	elif bool(parsed.get("revives", false)):
		dress_v2(cog)
	if bool(parsed.get("waiter", false)):
		dress_waiter(cog)


static func dress_plan(cog: Dictionary, plan: Dictionary) -> void:
	if bool(plan.get("henchmen", false)):
		cog["henchman"] = true
	if bool(plan.get("laser", false)):
		dress_laser(cog)
	elif bool(plan.get("skeleton", false)):
		dress_skeleton(cog)
	elif bool(plan.get("third", false)):
		dress_v3(cog)
	elif bool(plan.get("revives", false)):
		dress_v2(cog)
	if bool(plan.get("waiter", false)):
		dress_waiter(cog)


## A building's department. One shared by several gives each cog its own pick.
static func row_track(row: Dictionary) -> String:
	var mix := String(row.get("mix", ""))
	if mix != "":
		return mix.substr(randi() % mix.length(), 1)
	return String(row.get("track", "c"))


## ~spawnbuilding sellbot cashbot 3 and ~spawnbuilding all 5 make a building
## shared by several departments. Naming three puts a wing on the roof, and four or five makes the tall one.
## ~spawnbuilding sellbot 1 takes the closest toon building and makes it that
## many stories of that department. ~spawnbuilding flunky does the same as a
## real takeover by that cog. ~spawnbuilding fieldoffice makes a Sellbot Field
## Office: one maze floor and the executive battle. ~spawnbuilding fieldoffice
## lawbot 3 picks the department and the stars, and room 4 at the end picks which of the
## five rooms its minigame has. A building that is already a cog building is skipped.
func spawn_building(query: String, near: Vector3) -> String:
	var buildings := get_parent().get_node_or_null("StreetBuildings")
	if buildings == null or not buildings.has_method("nearest_block"):
		return "Cog buildings can only be spawned on a street."
	var field_office := false
	var kept: PackedStringArray = []
	for part in query.split(" ", false):
		var key := part.to_lower()
		if key == "fieldoffice" or key == "fo" or key == "cogdo" or key == "field":
			field_office = true
			continue
		if field_office and key == "office":
			continue
		kept.append(part)
	var args := kept
	var track := ""
	var floors := 0
	var cog: Dictionary = {}
	var mix := ""
	if not field_office:
		var words := " ".join(args).replace("-", " ").replace("/", " ").replace("+", " ").replace("&", " ").split(" ", false)
		var depts: PackedStringArray = []
		for word in words:
			if word.is_valid_int() or word.to_lower() == "and":
				continue
			depts.append(word)
		var named := 0
		for word in depts:
			if String(buildings.call("track_named", word)) != "":
				named += 1
		if (named == depts.size() and named > 1) or (depts.size() == 1 and depts[0].to_lower() in ["all", "four", "every", "multi"]):
			mix = String(buildings.call("mixed_key", depts))
			if mix == "":
				return "Name two or more departments, or ~spawnbuilding all 5 for the four usual ones."
			if words.is_empty() or not words[words.size() - 1].is_valid_int():
				return "Add the floor count, like ~spawnbuilding sellbot cashbot 3."
			var least := _RULES.least_floors(_RULES.departments(mix))
			if int(words[words.size() - 1]) < least:
				return "A building with %s needs at least %d floors." % [_RULES.depts_words(_RULES.departments(mix)), least]
			args = PackedStringArray([mix.trim_prefix("p").substr(0, 1), words[words.size() - 1]])
	var stars := 0
	var room := 0
	if field_office:
		track = "s"
		var words := " ".join(args).to_lower().replace("-", " ").split(" ", false)
		var picks_room := false
		for word in words:
			var number := word.trim_suffix("s").trim_suffix("star")
			if word == "room":
				picks_room = true
				continue
			if picks_room:
				picks_room = false
				room = int(word) if word.is_valid_int() else 0
				if room < 1 or room > _RULES.LAYOUTS:
					return "A Field Office's room is a number from 1 to %d." % _RULES.LAYOUTS
				continue
			if number.is_valid_int():
				stars = int(number)
				if stars < 1 or stars > _RULES.MAX_STARS:
					return "A Field Office has 1 to %d stars." % _RULES.MAX_STARS
			elif not word in ["star", "stars"]:
				track = String(buildings.call("track_named", word))
				if track == "":
					return "Name one department and the stars, like ~spawnbuilding fieldoffice lawbot 3."
		floors = 2
	elif not args.is_empty():
		track = String(buildings.call("track_named", String(args[0])))
	if not field_office and track != "":
		if args.size() < 2 or not String(args[1]).is_valid_int():
			return "Use ~spawnbuilding sellbot 1. The floor count is 1 through 5."
		floors = int(args[1])
		if floors < 1 or floors > 5:
			return "Floor count must be from 1 to 5."
	elif not field_office:
		cog = _find_named(" ".join(args))
		if cog.is_empty():
			return "Invalid Cog specified."
		track = String(cog.get("dept", "c"))
	var shop: Dictionary = buildings.call("nearest_block", near, false, field_office)
	if shop.is_empty():
		if field_office:
			return "Couldn't spawn a Field Office."
		if cog.is_empty():
			return "Couldn't spawn a building."
		return "Couldn't spawn building with Cog '%s'." % String(cog.get("name", query))
	var difficulty := 0
	if field_office:
		# A Field Office is taken by a Cog one level above the street's strongest.
		var level := int(buildings.call("office_level", _levels))
		difficulty = level - 1
		if stars == 0:
			stars = _RULES.roll_stars(level, _zone)
	elif not cog.is_empty():
		var cog_type := int(cog.get("type", 1))
		var level := cog_type
		if not _levels.is_empty():
			level = int(_levels[randi() % _levels.size()])
		level = _COG_LEVELS.fit(cog_type, level)
		floors = int(buildings.call("floors_for", level))
		difficulty = int(buildings.call("takeover_index", level))
	else:
		difficulty = int(buildings.call("difficulty_for_floors", floors))
	var plan := {
		"block": int(shop.get("block", 0)),
		"track": track,
		"difficulty": difficulty,
		"floors": floors,
		"title": String(shop.get("title", "")),
		"cogdo": field_office,
		"mix": mix,
		"office_stars": stars,
		"layout": room,
	}
	if not _apply_building("spawn", plan):
		if field_office:
			return "Couldn't spawn a Field Office."
		if cog.is_empty():
			return "Couldn't spawn a building."
		return "Couldn't spawn building with Cog '%s'." % String(cog.get("name", query))
	if field_office:
		return "Successfully spawned a %s %s Field Office." % [_RULES.star_words(stars), String(buildings.call("dept_name", track))]
	if mix != "":
		return "Successfully spawned a %d-story %s building." % [floors, String(buildings.call("mixed_name", mix))]
	if cog.is_empty():
		return "Successfully spawned a %d-story %s building." % [floors, String(buildings.call("dept_name", track))]
	return "Successfully spawned building with Cog '%s'!" % String(cog.get("name", query))


## The closest cog building is taken back, unless toons are already inside it.
func free_building(near: Vector3) -> String:
	var buildings := get_parent().get_node_or_null("StreetBuildings")
	if buildings == null or not buildings.has_method("nearest_block"):
		return "Couldn't free building."
	var shop: Dictionary = buildings.call("nearest_block", near, true)
	if shop.is_empty():
		return "Couldn't free building."
	var block := int(shop.get("block", 0))
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic == null:
		return "Couldn't free building."
	var runs := traffic.get_node_or_null("BuildingRuns")
	if runs != null and runs.has_method("occupied") and bool(runs.call("occupied", district_id, street_slug, block)):
		return "Toons are currently taking back the building!"
	if not _apply_building("free", {"block": block}):
		return "Couldn't free building."
	return "Successfully took back building!"


func _apply_building(mode: String, plan: Dictionary) -> bool:
	if not ToonNet.is_authority():
		ToonNet.ask_building(district_id, street_slug, mode, plan)
		return true
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic == null:
		return false
	if mode == "free":
		if not traffic.has_method("retake_building"):
			return false
		traffic.call("retake_building", district_id, street_slug, int(plan.get("block", 0)))
		return true
	if not traffic.has_method("start_takeover"):
		return false
	traffic.call("start_takeover", district_id, street_slug, plan)
	return true


func _summon_parked(cog: Dictionary, near: Vector3) -> String:
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic == null or not traffic.has_method("inject_suit"):
		return "This street has no cog spawn points."
	var net_id := ToonNet.next_id()
	cog["do_id"] = net_id
	traffic.call("inject_suit", district_id, street_slug, cog, _closest_slot(near))
	return "A Level %d %s is flying in." % [int(cog["level"]), String(cog["name"])]


func roster() -> Array:
	var rows: Array = []
	for child in get_children():
		if child.has_method("capture"):
			rows.append(child.call("capture"))
	for job in _queue:
		rows.append(job)
	return rows


func _spawn_state(state: Dictionary) -> Node3D:
	var cog: Variant = state.get("cog", {})
	if not (cog is Dictionary) or (cog as Dictionary).is_empty():
		return null
	# This one already went in to take over its building. It was saved while it
	# stood at the door with nobody listening for it.
	if ToonNet.is_authority() and String(state.get("take_stage", "")) == "inside":
		return null
	var suit := _take_suit(cog as Dictionary)
	var takeover: Variant = state.get("takeover", {})
	if takeover is Dictionary:
		suit.set_meta("takeover", takeover)
	var playback := not ToonNet.is_authority()
	suit.set_meta("playback", playback)
	# A kept suit may come from another street, which was the one listening for
	# it to leave. With nobody listening it stood at the door it had taken over,
	# or stayed here unseen after it was beaten.
	for link in suit.get_signal_connection_list("departed"):
		suit.disconnect("departed", link["callable"])
	if not playback:
		suit.connect("departed", _on_departed.bind(suit))
	var resume := state
	if int(state.get("phase", -1)) < 0:
		resume = {}
	var route_id := int(state.get("route_id", 0))
	var route := _route
	if route_id > 0 and route_id < _routes.size():
		route = _routes[route_id]
	suit.set_meta("route_id", route_id)
	suit.set("far_rests", keeps_loops(_zone))
	_living += 1
	suit.call("setup", cog, _points, route, int(state.get("slot", 0)), _timing, _propeller, resume)
	var net_id := int(state.get("do_id", (cog as Dictionary).get("do_id", 0)))
	suit.set_meta("do_id", net_id)
	return suit


func _claim() -> Dictionary:
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic == null or not traffic.has_method("claim"):
		return {}
	var claimed: Variant = traffic.call("claim", district_id, street_slug)
	if claimed is Dictionary:
		return claimed
	return {}


func _park() -> void:
	if street_slug.is_empty() or _route.size() < 2:
		return
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic == null or not traffic.has_method("hold"):
		return
	var cogs: Array = []
	var leaving: Array[Node] = []
	for child in get_children():
		if child.has_method("capture"):
			leaving.append(child)
	for child in leaving:
		cogs.append(child.call("capture"))
		_keep(traffic, child)
	for job in _queue:
		cogs.append(job)
	_queue.clear()
	var holder := get_node_or_null("CogPool")
	if holder != null:
		var parked: Array[Node] = []
		for child in holder.get_children():
			parked.append(child)
		for child in parked:
			_keep(traffic, child)
	traffic.call("hold", district_id, street_slug, _record(cogs))


## How many Cogs fly in when all five departments invade, next to the usual number.
const ALL_CROWD := 1.5


static func crowd_of(usual: int, district: int, zone: int) -> int:
	return ceili(usual * ALL_CROWD) if bool(_HOLIDAYS.plan_at(district, zone).get("all", false)) else usual


func _authorize() -> void:
	# upkeepSuitPopulation counts the suits from the sky and the suits from cog
	# buildings apart. A street with buildings is busier, not the same.
	var crowd := crowd_of(_desired, district_id, _zone)
	var target := mini(crowd, TOTAL_MAX_SUITS - _count_building_suits())
	var burst := int((target - _fly_in_suits() + 3) / 4)
	var county_take := 1 if _HOLIDAYS.is_county(district_id) else 0
	while burst > 0 or county_take > 0:
		# With no room to land, they come with the next group.
		if _open_slot(_route, 0) < 0:
			break
		var traffic := get_node_or_null("/root/StreetTraffic")
		var plan := {}
		if traffic != null and traffic.has_method("claim_takeover"):
			plan = traffic.call("claim_takeover", district_id, street_slug)
		if plan.is_empty():
			county_take = 0
		else:
			county_take = 0
		if plan.is_empty() and burst <= 0:
			break
		var route_id := _pick_route() if plan.is_empty() else 0
		var route := _route if route_id >= _routes.size() else _routes[route_id]
		var slot := _open_slot(route, route_id)
		if slot < 0:
			if not plan.is_empty():
				slot = 0
			else:
				burst -= 1
				continue
		var cog := _pick_cog(route_id) if plan.is_empty() else _pick_planned(plan)
		if cog.is_empty():
			break
		if not plan.is_empty():
			traffic.call("settle_claim", district_id, plan, int(cog.get("level", 0)))
		var net_id := ToonNet.next_id()
		cog["do_id"] = net_id
		var job := {
			"cog": cog,
			"do_id": net_id,
			"slot": slot,
			"route_id": route_id,
			"phase": -1,
		}
		if not plan.is_empty():
			job["takeover"] = plan
			job["take_stage"] = "lane"
		_queue.append(job)
		if burst > 0:
			burst -= 1
	if _fly_in_suits() >= crowd:
		_refilling = false
	_queue_building_suits()


func _load_doors() -> void:
	var path := json_path.replace("_suits.json", "_buildings.json")
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return
	var blocks: Array = (parsed as Dictionary).get("blocks", [])
	for item in blocks:
		if not (item is Dictionary):
			continue
		var block: Dictionary = item
		var doors: Array = block.get("doors", [])
		if not doors.is_empty():
			_doors[int(block.get("block", 0))] = doors


func _queue_building_suits() -> void:
	var rows := _established_rows()
	var target := mini(int(float(rows.size()) * SUIT_BUILDING_NUM_SUITS), TOTAL_MAX_SUITS - _fly_in_suits())
	var burst := int((target - _count_building_suits() + 3) / 4)
	while burst > 0:
		var row := _pick_established(rows)
		if row.is_empty():
			return
		var doors: Array = _doors.get(int(row.get("block", 0)), [])
		if doors.is_empty():
			return
		var door: Dictionary = doors[randi() % doors.size()]
		var track := row_track(row)
		var dest := _return_door(track, door)
		var cog := invade(_pick_track(track), district_id, _catalog, _zone)
		if cog.is_empty():
			return
		var exit := _as_vec(door.get("exit", []))
		if not _exit_clear(exit):
			burst -= 1
			continue
		var span := StreetCog.exit_span(_as_vec(door.get("pos", [])), exit)
		var net_id := ToonNet.next_id()
		cog["do_id"] = net_id
		_queue.append({
			"cog": cog,
			"do_id": net_id,
			"slot": _closest_slot(exit),
			"phase": 0,
			"fly": 0.0,
			"from_building": true,
			"building_suit": true,
			"door": door.get("pos", []),
			"exit": door.get("exit", []),
			"return_door": dest.get("pos", []),
			"return_exit": dest.get("exit", []),
			"return_block": int(dest.get("block", row.get("block", -1))),
			"position": span["start"],
			"yaw": span["yaw"],
		})
		burst -= 1


## pointCollision. Two suits do not come out of one door on top of each other.
func _exit_clear(exit: Vector3) -> bool:
	var spots: Array[Vector3] = []
	for child in get_children():
		if child is Node3D and child.has_method("capture"):
			spots.append((child as Node3D).global_position)
	for job in _queue:
		if bool(job.get("building_suit", false)):
			spots.append(_as_vec(job.get("exit", [])))
	for at in spots:
		if Vector2(at.x - exit.x, at.z - exit.z).length() < EXIT_ROOM:
			return false
	return true


func _return_door(track: String, fallback: Dictionary) -> Dictionary:
	var choices: Array = []
	for item in _established_rows():
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if String(row.get("track", "")) != track:
			continue
		var doors: Array = _doors.get(int(row.get("block", 0)), [])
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


func _established_rows() -> Array:
	var snap := ToonNet.latest("buildings:%d:%s" % [district_id, street_slug])
	var rows: Variant = snap.get("rows", [])
	var kept: Array = []
	if not (rows is Array):
		return kept
	for item in rows as Array:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var state := String(row.get("state", "suit"))
		if state == "becoming" or state == "clearing":
			continue
		kept.append(row)
	return kept


func _pick_established(rows: Array) -> Dictionary:
	var open: Array = []
	for item in rows:
		if item is Dictionary and not _doors.get(int((item as Dictionary).get("block", 0)), []).is_empty():
			open.append(item)
	if open.is_empty():
		return {}
	return open[randi() % open.size()]


## numFlyInSuits. Everything that did not walk out of a cog building.
func _fly_in_suits() -> int:
	return maxi(_living + _queue.size() - _count_building_suits(), 0)


func _count_building_suits() -> int:
	var count := 0
	for child in get_children():
		if child.has_method("capture") and bool(child.get_meta("building_suit", false)):
			count += 1
	for job in _queue:
		if bool(job.get("building_suit", false)):
			count += 1
	return count


## The shares a street picks its Cogs by, or the ones in its own file when it is not listed.
static func shares_of(slug: String, tracks: Array) -> Array:
	return (SHARES[slug] as Array).duplicate() if SHARES.has(slug) else tracks


## A department's row in the Cog list, picked by the shares.
static func pick_dept(shares: Array) -> int:
	var total := 0.0
	for share: Variant in shares:
		total += float(share)
	var roll := randf() * total
	for index in shares.size():
		roll -= float(shares[index])
		if roll < 0.0:
			return index
	return 0


## A department's row in the Cog list, eight Cogs to a row. Protobots come after
## the four in DEPTS, which stays at four because many places only want those four.
static func dept_row(track: String) -> int:
	if track == "p":
		return DEPTS.size()
	return maxi(DEPTS.find(track), 0)


func _pick_track(track: String) -> Dictionary:
	if _levels.is_empty() or _catalog.is_empty():
		return {}
	var level := int(_levels[randi() % _levels.size()])
	var cog_type := _COG_LEVELS.pick_type(level, _max_type)
	var dept := dept_row(track)
	var index := dept * 8 + cog_type - 1
	if index < 0 or index >= _catalog.size():
		return {}
	var source: Dictionary = _catalog[index]
	var cog := source.duplicate() as Dictionary
	cog["level"] = level
	return cog


func _as_vec(value: Variant) -> Vector3:
	if value is Vector3:
		return value
	if value is Array and (value as Array).size() >= 3:
		var row: Array = value
		return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return Vector3.ZERO


func finish_takeover(plan: Dictionary) -> void:
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic != null and traffic.has_method("start_takeover"):
		traffic.call("start_takeover", district_id, street_slug, plan)


func _nudge() -> void:
	if _street_max == 0:
		return
	var choices: Array[int] = [-2, -1, -1, 0, 0, 0, 1, 1, 2]
	_adjust += choices[randi() % choices.size()]
	var wanted := _base + _adjust
	if wanted < _street_min:
		_adjust = _street_min - _base
	elif wanted > _street_max:
		_adjust = _street_max - _base
	_desired = _base + _adjust


func _take_suit(cog: Dictionary) -> Node3D:
	var code := str(cog.get("code", ""))
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic != null and traffic.has_method("take_actor"):
		var reused: Variant = traffic.call("take_actor", code)
		if reused is Node3D and is_instance_valid(reused):
			_adopt(reused)
			return reused
	var waiting: Array = _pool.get(code, [])
	if not waiting.is_empty():
		var local: Variant = waiting.pop_back()
		_pool[code] = waiting
		if local is Node3D and is_instance_valid(local):
			_adopt(local)
			return local
	var suit := _COG.new() as Node3D
	add_child(suit)
	return suit


## A warmed suit still belongs to CogPool. add_child refuses a node that
## already has a parent, so the cog never reached the street and could not
## be walked into.
func _adopt(actor: Node) -> void:
	if actor.get_parent() == self:
		return
	if actor.get_parent() != null:
		actor.get_parent().remove_child(actor)
	add_child(actor)


func _keep(traffic: Node, suit: Node) -> void:
	if not is_instance_valid(suit):
		return
	if suit.has_method("retire"):
		suit.call("retire")
	suit.set_meta("pooled", true)
	if traffic.has_method("keep_actor"):
		traffic.call("keep_actor", str(suit.get("cog_code")), suit)


## Spread arrivals around the loop. Two suits should not land on the same corner.
## DistributedSuitPlannerAI.pointCollision. Where the Cogs here will be by the time a new one has
## landed. Where they are now says nothing about that, because they walk 31 feet meanwhile.
func _spots_in(seconds: float) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for child in get_children():
		if not child.has_method("lane_slot"):
			continue
		# One that is leaving or in a battle stays where it is.
		if not int(child.get("_phase")) in [0, 1] or bool(child.get_meta("in_fight", false)):
			spots.append((child as Node3D).global_position)
			continue
		var route: PackedInt32Array = child.get("_route")
		if route.size() < 2:
			continue
		var slot := int(child.get("_slot")) % route.size()
		var from := (child as Node3D).global_position
		var walked := seconds
		if int(child.get("_phase")) == 0:
			from = _points[route[slot]]
			walked = float(child.get("_fly"))
		else:
			# It may have to wait right here, for the very Cog that comes down.
			spots.append(from)
		spots.append(StreetCog.point_ahead(_points, route, slot, from, walked * StreetCog.WALK_SPEED))
	return spots


func _open_slot(route: PackedInt32Array, _route_id: int) -> int:
	var count := route.size()
	if count < 1:
		return 0
	var taken := _spots_in(StreetCog.FROM_SKY)
	for job in _queue:
		var other := int(job.get("route_id", 0))
		var loop := _routes[other] if other < _routes.size() else route
		taken.append(_points[loop[int(job.get("slot", 0)) % loop.size()]])
	if taken.is_empty():
		return randi() % count
	var best := 0
	var best_gap := -1.0
	var slot := randi() % count
	for _step in count:
		var gap := INF
		for at in taken:
			gap = minf(gap, Vector2(at.x - _points[route[slot]].x, at.z - _points[route[slot]].z).length_squared())
		if gap > best_gap:
			best_gap = gap
			best = slot
		slot = (slot + 1) % count
	return best if best_gap >= StreetCog.LAND_APART * StreetCog.LAND_APART else -1


func _watch_invasion() -> void:
	if district_id < 0:
		return
	var sig := _HOLIDAYS.invasion_sig(district_id, _zone)
	# The cogs saved with this street are already walking. Opening the game
	# is not an invasion starting, so the ordinary ones stay out too.
	if not _invasion_checked:
		_invasion_checked = true
		_invasion_sig = sig
		return
	var first := _invasion_sig == ""
	if sig == _invasion_sig and not first:
		return
	_invasion_sig = sig
	if first and not always_clears(sig) and not _stale_cogs(sig):
		return
	_clear_for_invasion()


## Sends home any Cog still dressed for an invasion that is over. The street
## can be left, or the game closed, while one is on, and a battle can outlast it.
func _watch_dress(delta: float) -> void:
	_dress_left -= delta
	if _dress_left > 0.0 or district_id < 0:
		return
	_dress_left = DRESS_CHECK
	var plan: Dictionary = _HOLIDAYS.plan_at(district_id, _zone)
	for index in range(_queue.size() - 1, -1, -1):
		var waiting: Variant = _queue[index].get("cog", {})
		if waiting is Dictionary and overdressed(waiting as Dictionary, plan, _zone):
			_queue.remove_at(index)
	for child in get_children():
		if not child.has_method("fly_away") or not child.has_method("worn"):
			continue
		if bool(child.get_meta("flying", false)) or _cog_in_battle(child):
			continue
		if overdressed(child.call("worn"), plan, _zone):
			child.call("fly_away")


## Every Cog of a level and all five departments don't only change who comes next.
static func always_clears(sig: String) -> bool:
	return sig.get_slice("|", 7).to_int() > 0 or sig.get_slice("|", 8) == "1" or sig.ends_with("|1")


func _stale_cogs(sig: String) -> bool:
	var parts := sig.split("|")
	var code := parts[0] if not parts.is_empty() else ""
	var dept := parts[2] if parts.size() > 2 else ""
	if code == "" and dept == "":
		return false
	for job in _queue:
		var cog: Variant = job.get("cog", {})
		if cog is Dictionary and _cog_differs(cog as Dictionary, code, dept):
			return true
	for child in get_children():
		if not child.has_method("fly_away"):
			continue
		var child_code := str(child.get("cog_code"))
		if code != "" and child_code != code:
			return true
		if code == "" and dept != "" and _dept_of_code(child_code) != dept:
			return true
	return false


func _cog_differs(cog: Dictionary, code: String, dept: String) -> bool:
	if code != "":
		return String(cog.get("code", "")) != code
	return dept != "" and String(cog.get("dept", "")) != dept


func _dept_of_code(code: String) -> String:
	for item in _catalog:
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return String((item as Dictionary).get("dept", ""))
	return ""


func _clear_for_invasion() -> void:
	_refilling = true
	_upkeep = 0.0
	_queue.clear()
	for child in get_children():
		if not child.has_method("fly_away"):
			continue
		if _cog_in_battle(child):
			continue
		if bool(child.get_meta("flying", false)):
			continue
		child.call("fly_away")


func _cog_in_battle(suit: Node) -> bool:
	if bool(suit.get_meta("in_fight", false)):
		return true
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights != null and fights.has_method("cog_paused"):
		return bool(fights.call("cog_paused", int(suit.get_meta("do_id", 0))))
	return false


func _on_departed(suit: Node) -> void:
	_living = maxi(_living - 1, 0)
	if _refilling and _fly_in_suits() < crowd_of(_desired, district_id, _zone):
		_upkeep = 0.0
	if not is_instance_valid(suit) or bool(suit.get_meta("discard", false)):
		return
	if suit.has_method("retire"):
		suit.call("retire")
	suit.set_meta("pooled", true)
	var code := str(suit.get("cog_code"))
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic != null and traffic.has_method("keep_actor") and _pool_size() < TOTAL_MAX_SUITS:
		traffic.call("keep_actor", code, suit)
		return
	var waiting: Array = _pool.get(code, [])
	waiting.append(suit)
	_pool[code] = waiting
	var holder := get_node_or_null("CogPool")
	if holder != null:
		suit.reparent(holder)


func _pool_size() -> int:
	var count := 0
	for code in _pool:
		var waiting: Array = _pool[code]
		count += waiting.size()
	return count


## The nearest point where a Cog can land without landing on another.
func _roomy_slot(near: Vector3) -> int:
	var spots := _spots_in(StreetCog.FROM_SKY)
	var best := -1
	var best_far := INF
	for index in _route.size():
		var here := _points[_route[index]]
		var far := Vector2(here.x - near.x, here.z - near.z).length()
		if far < best_far and spots.all(func(spot: Vector3) -> bool: return Vector2(here.x - spot.x, here.z - spot.z).length() >= StreetCog.LAND_APART):
			best_far = far
			best = index
	return best if best >= 0 else _closest_slot(near)


func _closest_slot(near: Vector3) -> int:
	var best := 0
	var best_distance := INF
	var flat := Vector2(near.x, near.z)
	for index in _route.size():
		var point := _points[_route[index]]
		var distance := flat.distance_squared_to(Vector2(point.x, point.z))
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


func _find_named(query: String) -> Dictionary:
	return match_cog(_catalog, query)


static func match_cog(catalog: Array, query: String) -> Dictionary:
	var wanted := cog_key(query)
	if wanted.is_empty():
		return {}
	var prefix: Dictionary = {}
	for item in catalog:
		if not (item is Dictionary):
			continue
		var cog := (item as Dictionary).duplicate() as Dictionary
		var code := cog_key(String(cog.get("code", "")))
		var label := cog_key(String(cog.get("name", "")))
		if wanted == code or wanted == label:
			return cog
		if code.begins_with(wanted) or label.begins_with(wanted):
			prefix[String(cog.get("name", ""))] = cog
	if prefix.size() == 1:
		var only: Variant = prefix.values()[0]
		if only is Dictionary:
			return only
	return {}


static func cog_key(raw: String) -> String:
	var folded := raw.to_lower()
	var kept := ""
	for index in folded.length():
		var letter := folded.substr(index, 1)
		var alpha := letter >= "a" and letter <= "z"
		var digit := letter >= "0" and letter <= "9"
		if alpha or digit:
			kept += letter
	return kept


func _record(cogs: Array) -> Dictionary:
	return {
		"points": _points,
		"route": _route,
		"routes": _routes,
		"count": _desired,
		"desired": _desired,
		"base": _base,
		"street_min": _street_min,
		"street_max": _street_max,
		"adjust": _adjust,
		"upkeep": _upkeep,
		"adjust_left": _adjust_left,
		"catalog": _catalog,
		"levels": _levels,
		"tracks": _tracks,
		"max_type": _max_type,
		"cogs": cogs,
		"waits": [],
		"district": district_id,
		"invasion": _HOLIDAYS.invasion_sig(district_id, _zone),
	}


func capture_record() -> Dictionary:
	var record := _record(roster())
	record["district"] = district_id
	record["slug"] = street_slug
	return record


func _seed() -> void:
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic == null or not traffic.has_method("hold"):
		return
	if traffic.has_method("remember_state"):
		traffic.call("remember_state")
	if traffic.has_method("has_street") and bool(traffic.call("has_street", district_id, street_slug)):
		return
	traffic.call("hold", district_id, street_slug, _record([]))


func _publish_net() -> void:
	var parts: PackedStringArray = []
	for child in get_children():
		if child is StreetCog:
			parts.append((child as StreetCog).step_mark())
	for item in _queue:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		parts.append("%s:%s:%s:%s:%s" % [row.get("do_id", 0), row.get("phase", -1), row.get("pathed", false), row.get("slot", 0), row.get("edges", 0)])
	var sig := "|".join(parts)
	if sig == _net_sig:
		return
	_net_sig = sig
	ToonNet.publish("suits:%d:%s" % [district_id, street_slug], {"rows": roster()})


func _warm_step() -> bool:
	if StreetCog.index_next():
		return true
	if not _shader_done:
		_warm_shader()
		_shader_done = true
		return true
	if is_instance_valid(_shader_hold):
		_shader_hold.queue_free()
		_shader_hold = null
	var queued := _pending_code(true)
	if not queued.is_empty():
		_warm_code(queued)
		return true
	return false


func _warm_idle() -> void:
	var extra := _pending_code(false)
	if not extra.is_empty():
		var path := "res://assets/cogs/suits/%s.glb" % String(extra.get("code", ""))
		_AHEAD.ask(path)
		if _AHEAD.reading(path):
			return
		# Kept until the Cog has been made from it.
		var _model := _AHEAD.take(path)
		_warm_code(extra)
		return
	StreetCog.bake_one()


func _warm_net() -> bool:
	var snap := ToonNet.latest("suits:%d:%s" % [district_id, street_slug])
	var raw: Variant = snap.get("rows", [])
	if not (raw is Array):
		return false
	for item in raw as Array:
		if not (item is Dictionary):
			continue
		var cog: Variant = (item as Dictionary).get("cog", {})
		if cog is Dictionary and not _code_ready(str((cog as Dictionary).get("code", ""))):
			_warm_code(cog)
			return true
	return false


func _pending_code(queue_only: bool) -> Dictionary:
	if queue_only:
		for job in _queue:
			var cog: Variant = job.get("cog", {})
			if cog is Dictionary and not _code_ready(str((cog as Dictionary).get("code", ""))):
				return cog
		return {}
	for item in _catalog:
		if item is Dictionary and not _code_ready(str((item as Dictionary).get("code", ""))):
			return item
	return {}


func _code_ready(code: String) -> bool:
	if code.is_empty():
		return true
	var waiting: Array = _pool.get(code, [])
	if not waiting.is_empty():
		return true
	var traffic := get_node_or_null("/root/StreetTraffic")
	if traffic != null and traffic.has_method("has_actor"):
		return bool(traffic.call("has_actor", code))
	return false


func _warm_code(cog: Dictionary) -> void:
	var code := str(cog.get("code", ""))
	if code.is_empty() or _code_ready(code):
		return
	var holder := get_node_or_null("CogPool")
	if holder == null:
		return
	var suit := _COG.new() as Node3D
	holder.add_child(suit)
	suit.call("preload_suit", cog, _timing, _propeller)
	var waiting: Array = _pool.get(code, [])
	waiting.append(suit)
	_pool[code] = waiting


## The first on-screen suit used to compile cog_shade.gdshader. Draw it once up front.
func _warm_shader() -> void:
	var view := SubViewport.new()
	view.name = "CogShaderWarm"
	view.size = Vector2i(8, 8)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var camera := Camera3D.new()
	camera.current = true
	view.add_child(camera)
	var card := MeshInstance3D.new()
	card.mesh = QuadMesh.new()
	card.position = Vector3(0.0, 0.0, -2.0)
	var material := ShaderMaterial.new()
	material.shader = load("res://scenes/cogs/cog_shade.gdshader")
	material.set_shader_parameter("use_albedo_texture", 0.0)
	material.set_shader_parameter("albedo_color", Color.WHITE)
	card.material_override = material
	view.add_child(card)
	add_child(view)
	_shader_hold = view


func _apply_net() -> void:
	var snap := ToonNet.latest("suits:%d:%s" % [district_id, street_slug])
	var raw: Variant = snap.get("rows", [])
	if not (raw is Array):
		return
	var seen: Dictionary = {}
	var spawned := false
	for item in raw as Array:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if int(row.get("phase", -1)) < 0:
			continue
		var net_id := int(row.get("do_id", 0))
		if net_id == 0:
			continue
		seen[net_id] = true
		var have: Variant = _net_actors.get(net_id)
		if is_instance_valid(have) and have is Node3D:
			if (have as Node).has_method("follow_net"):
				(have as Node).call("follow_net", row)
			continue
		if spawned:
			continue
		var suit := _spawn_state(row)
		if suit != null:
			_net_actors[net_id] = suit
			spawned = true
	var gone: Array = []
	for net_id in _net_actors.keys():
		if not seen.has(net_id):
			gone.append(net_id)
	for net_id in gone:
		var actor: Variant = _net_actors[net_id]
		_net_actors.erase(net_id)
		if is_instance_valid(actor) and actor is Node:
			if (actor as Node).has_method("fly_away") and bool((actor as Node).call("fly_away")):
				continue
			if (actor as Node).has_method("retire"):
				(actor as Node).call("retire")
			(actor as Node).queue_free()


func _pick_cog(route_id: int) -> Dictionary:
	if _levels.is_empty() or _catalog.is_empty():
		return {}
	var level := int(_levels[randi() % _levels.size()])
	var cog_type := _COG_LEVELS.pick_type(level, _max_type)
	var dept := _pick_dept(route_id)
	var index := dept * 8 + cog_type - 1
	if index < 0 or index >= _catalog.size():
		return {}
	var source: Dictionary = _catalog[index]
	var cog := source.duplicate() as Dictionary
	cog["level"] = level
	return invade(cog, district_id, _catalog, _zone)


func _pick_planned(plan: Dictionary) -> Dictionary:
	if _catalog.is_empty():
		return {}
	var level := int(plan.get("level", 1))
	var cog_type := _COG_LEVELS.pick_type(level, _max_type)
	var dept := dept_row(String(plan.get("track", "c")))
	var index := dept * 8 + cog_type - 1
	if index < 0 or index >= _catalog.size():
		return {}
	var source: Dictionary = _catalog[index]
	var cog := source.duplicate() as Dictionary
	cog["level"] = level
	return invade(cog, district_id, _catalog, _zone, true)


const ALL_DEPTS: Array[String] = ["c", "l", "m", "s", "p"]


## SuitInvasionManager. Every new Cog on a street is one of the invaders. keep is for a Cog on
## its way to a shop, who stays with the department the building is for.
static func invade(cog: Dictionary, district: int, catalog: Array, zone: int = 0, keep := false) -> Dictionary:
	if _HENCHMEN.at_home(zone) and not cog.is_empty():
		var one := _HENCHMEN.enlist(cog, catalog)
		if not keep and zone in _SPOT.HOME and randf() < _SPOT.CHANCE:
			# Cog Nation tries out its newest Cogs at home.
			dress_laser(one)
		else:
			dress_plan(one, _HENCHMEN.pick_look())
		return one
	var plan: Dictionary = _HOLIDAYS.plan_at(district, zone)
	if cog.is_empty() or plan.is_empty():
		return cog
	var code := String(plan.get("code", ""))
	var dept := String(plan.get("dept", ""))
	var level := int(plan.get("level", 0))
	var forced := cog
	if code != "":
		forced = {}
		for item in catalog:
			if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
				forced = (item as Dictionary).duplicate()
				break
		if forced.is_empty():
			return cog
		var cog_type := int(forced.get("type", 1))
		forced["level"] = _COG_LEVELS.fit(cog_type, int(cog.get("level", cog_type)))
	elif dept != "" or level > 0 or bool(plan.get("all", false)):
		if dept == "":
			dept = String(cog.get("dept", "c")) if keep else String(ALL_DEPTS.pick_random())
		var wanted := {"type": cog.get("type", 1), "level": cog.get("level", 1)}
		if level > 0:
			wanted = {"type": _COG_LEVELS.pick_type(level), "level": level}
		forced = _from_dept(catalog, wanted, dept)
		if forced.is_empty():
			return cog
	dress_plan(forced, plan)
	return forced


static func _from_dept(catalog: Array, cog: Dictionary, dept: String) -> Dictionary:
	var cog_type := clampi(int(cog.get("type", 1)), 1, 8)
	var fallback := {}
	for item in catalog:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if String(row.get("dept", "")) != dept:
			continue
		if fallback.is_empty():
			fallback = row
		if int(row.get("type", 0)) != cog_type:
			continue
		var forced := row.duplicate() as Dictionary
		forced["level"] = _COG_LEVELS.fit(cog_type, int(cog.get("level", cog_type)))
		return forced
	if fallback.is_empty():
		return {}
	var picked := (fallback as Dictionary).duplicate() as Dictionary
	var picked_type := int(picked.get("type", 1))
	picked["level"] = _COG_LEVELS.fit(picked_type, int(cog.get("level", picked_type)))
	return picked


func _cog_by_code(code: String) -> Dictionary:
	for item in _catalog:
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return (item as Dictionary).duplicate()
	return {}


func _pick_dept(route_id: int) -> int:
	if HQ_DEPT.has(_zone):
		return int(HQ_DEPT[_zone])
	return loop_dept(_zone, route_id, _tracks)


## The department of a new Cog: mostly the owner of its loop, when that has one.
static func loop_dept(zone: int, route_id: int, tracks: Array) -> int:
	var loops: Array = LOOPS.get(zone, [])
	if route_id < loops.size() and int(loops[route_id][0]) >= 0:
		return int(loops[route_id][0])
	return pick_dept(tracks)
