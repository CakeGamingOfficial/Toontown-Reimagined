extends Node3D

## The things that only happen to a Toon with the right ToonTask: guards beside hidden items,
## a Cog with a name, Cogs who jump out at a shop door or try to take it over, a Cog to follow
## or listen in on, and a lost Toon to walk home.
##
## The Cogs here stand in this Toon's own game until they are touched. Then the server opens
## the battle, and everybody on the street sees it and can help.

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _WORDS := preload("res://scenes/quests/taskline/task_words.gd")
const _ODDS := preload("res://scenes/quests/taskline/street_odds.gd")
const _TEAM := preload("res://scenes/interiors/silly_scientists.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
## What a scientist says when somebody finds them.
const _WET_LINES: Array[String] = ["You found me! I was following a drip, and then I was the drip.", "Is it raining? It has been raining on only me for an hour.", "I know who did it! Walk me home, and I will tell everybody!"]
const _JOKES := preload("res://scenes/quests/taskline/task_jokes.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _NOTICE := preload("res://scenes/chat/game_notice.gd")
const _TOUCH := preload("res://scenes/cogs/cog_touch.gd")
const _BLDG := preload("res://scenes/interiors/shop_door.gd")
const _TRIP := preload("res://scenes/quests/task_trip.gd")
const _COG := preload("res://scenes/cogs/street_cog.gd")
const _PACKAGE := preload("res://scenes/quests/task_icons.gd").PACKAGE
const _BOSSES := preload("res://scenes/buildings/boss_places.gd")
const _FRONT := preload("res://scenes/buildings/boss_front.gd")
const _SHOPS := preload("res://scenes/streets/street_buildings.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _HQ := preload("res://scenes/interiors/toon_hq_door.gd")
const _TRAIL := preload("res://scenes/cog_nation/ranger_trail.gd")
const _STANDING: Array[String] = ["wanted", "guard", "hold", "follow", "listen"]
## How near counts as following or listening, and how long one secret takes.
const RING := 13.0
const SECRET := 12.0
const _FOLLOW_GAP := 4.5
## A lost Toon who is stopped by Cogs meets the first after this many steps, and the rest after as many more.
const _STOP_EVERY := 70.0
const _LOST_ZONE_GAP := 7.0
## How far a Cog who came for this Toon can walk in a second, the same as any Cog on the street.
const _STROLL := 4.8

## The lost Toon walking with this one. It lasts through a tunnel, and nothing else.
static var walking := {}
static var through := false
## What was spoiled, until its Toon has been offered a ride back. A shop door does not lose it.
static var _offer := {}

var _toon: Node
var _tasks: ToonTasks
var _place := 0
var _suits: StreetSuits
var _fight: Node
var _tags: Nametags
var _look := 0.0
## Cogs waiting to be touched, by "key:spot".
var _stands: Dictionary = {}
## Cogs of a task battle, by their number.
var _actors: Dictionary = {}
var _asked := 0.0
var _was := Vector3.ZERO
var _my_fight := 0
var _won: Dictionary = {}
var _second: Dictionary = {}
var _rest: Dictionary = {}
var _go_in := 0
var _go_in_from := 0
var _ring: MeshInstance3D
var _near_cog: Node3D
var _heard := 0.0
var _secret: Array = []
var _said := -1
var _spent: Dictionary = {}
var _second_count := 0.0
var _next_ask := 3.0
## The task part the Cogs were asked to take a shop for, until they do.
var _asked_part: Dictionary = {}
var _ask_again := 0.0
var _pointed := false
var _lost: ToonActor
var _lost_id := 0
var _trail: Array[Vector3] = []
var _steps := 0.0


static func attach(host: Node, toon: Node, tasks: ToonTasks) -> void:
	if host == null or tasks == null or host.get_node_or_null("TaskEvents") != null:
		return
	var node := (load("res://scenes/quests/taskline/task_events.gd") as GDScript).new() as Node3D
	node.name = "TaskEvents"
	node.set("_toon", toon)
	node.set("_tasks", tasks)
	host.add_child(node)
	(load("res://scenes/quests/taskline/facility_finds.gd") as GDScript).call("attach", node, toon, tasks, _TITLES.zone_of(host.scene_file_path))
	_TRAIL.attach(node, toon, tasks, _TITLES.zone_of(host.scene_file_path))


## The trip through a tunnel or a shop door is about to start.
static func keep_walking() -> void:
	through = not walking.is_empty()


func _ready() -> void:
	add_to_group("boss_door")
	_place = _TITLES.zone_of(get_parent().scene_file_path)
	if not through:
		walking = {}
	through = false


## The street's own Cogs are put in after this, so it keeps looking for them.
func _find_street() -> void:
	if _fight == null:
		_fight = get_parent().get_node_or_null("StreetFight")
	if _suits != null:
		return
	var suits := get_parent().get_node_or_null("StreetSuits") as StreetSuits
	if suits == null or not suits.street_slug in StreetSuits.STREETS:
		return
	_suits = suits
	_tags = Nametags.new()
	_tags.name = "Nametags"
	add_child(_tags)
	var layer := CanvasLayer.new()
	layer.name = "TaskNames"
	layer.layer = Nametags.WORLD_LAYER
	add_child(layer)
	_tags.layer = layer
	_tags.occlude = Callable(_suits, "_nametag_blocked")
	_dress_bosses()


# Mini-bosses

## How close to the door a Toon can start a Boarding Group.
const _BY_DOOR := 30.0

## Whether this boss has moved in yet, as far as this Toon can see.
func _moved_in(id: String) -> bool:
	# The Branch Manager's treehouse was never a shop, so there is nothing else behind that door.
	return id != "" and (bool(_BOSSES.of(id).get("home", false)) or _tasks.knows_line(int(_BOSSES.of(id)["hood_tier"])))


func _dress_bosses() -> void:
	for id: String in _BOSSES.PLACES:
		if String(_BOSSES.of(id)["slug"]) == _suits.street_slug and int(_BOSSES.of(id)["shop"]) >= 0 and _moved_in(id):
			_FRONT.put_on(_BLDG.find_for_zone(int(_BOSSES.of(id)["shop"])), id)


## The door opens for a Toon with the boss's ToonTask, and for one who has beaten the boss
## and came back to help.
func _may_visit(id: String) -> bool:
	return _tasks.lane_done(String(_BOSSES.of(id)["lane"])) or _tasks.has_boss(id) or _tasks.has_bounty(_BOSSES.gallery_id(id))


## The boss on this street, when this Toon may go in and is by his door.
func near_boss() -> String:
	if _suits == null or not is_instance_valid(_toon):
		return ""
	for id: String in _BOSSES.PLACES:
		if String(_BOSSES.of(id)["slug"]) == _suits.street_slug and _moved_in(id) and _may_visit(id):
			var door := _boss_door(id)
			return id if door != null and door.global_position.distance_to(_toon.call("battle_point")) < _BY_DOOR else ""
	return ""


func _boss_door(id: String) -> Node3D:
	var home := _BLDG.find_for_zone(int(_BOSSES.of(id)["shop"]))
	return _BLDG.find_exterior_door(home) as Node3D if home != null else null


## The leader of the Boarding Group pressed GO.
func visit_with_group(id: String) -> void:
	var door := _boss_door(id)
	if door != null and _may_visit(id):
		BoardingParty.approach(_toon, door.global_position)
	_asked = 0.0
	_visit_boss(id, true)


func _visit_boss(id: String, sure := false) -> void:
	if _asked > 0.0:
		return
	_asked = 3.0
	if not _may_visit(id):
		_tell(String(_BOSSES.of(id)["locked"]))
		return
	var rider := get_parent().get_node_or_null("CogBuilding")
	if rider == null or not sure and not bool(await _toon.call("confirm_danger", String(_BOSSES.of(id)["title"]))) or not is_inside_tree():
		return
	var home := _BLDG.find_for_zone(int(_BOSSES.of(id)["shop"]))
	if home == null:
		return
	_toon.call("enter_place", {"building": home, "door": _BLDG.find_exterior_door(home)}, func(back: Vector3, heading: float) -> bool:
		rider.call("visit_place", int(_BOSSES.of(id)["block"]), back, heading)
		for _try in 40:
			await get_tree().create_timer(0.1).timeout
			if bool(rider.call("inside")):
				return true
		return false)


func _process(delta: float) -> void:
	if not is_instance_valid(_toon) or not bool(_toon.get("_active")):
		return
	_find_street()
	_asked = maxf(_asked - delta, 0.0)
	var here: Vector3 = _toon.call("battle_point")
	var rows: Array = _fight.call("_rows") if _fight != null else []
	_watch_battles(rows)
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_refresh()
		_carried(false)
		_want_building()
	if _my_fight == 0:
		_stroll(delta)
		_touch_stands(here)
		_listen(here, delta)
		_offer_trip()
		_walk_in()
		_tell_news()
	else:
		_show_ring(null)
	_escort(here, delta)
	if _tags != null:
		_tags.camera = get_viewport().get_camera_3d()
		_tags.place()
	_was = here


func _tell(message: String) -> void:
	_NOTICE.tell(_toon.call("_hud") as CanvasLayer, message)


## Something this Toon found out by finishing a part of a task, once there is time to read it.
func _tell_news() -> void:
	if _tasks.news.is_empty() or bool(_toon.get("_locked")) or bool(_toon.call("battle_busy")):
		return
	_toon.call("show_popup", _tasks.news[0])
	_tasks.news.remove_at(0)


func _report(event: Dictionary) -> void:
	event["place"] = _place
	_tasks.note_events([event] as Array[Dictionary])


func _here(part: Dictionary) -> bool:
	return _PARTS.counts_in(part, _place)


# Cogs who wait

## Puts out the Cogs this Toon's tasks want on this street, and takes away the ones that are done.
func _refresh() -> void:
	if _suits == null or _suits._points.size() < 8:
		return
	var wanted: Dictionary = {}
	for job in _tasks.open_parts(_STANDING):
		var part: Dictionary = job["part"]
		# The yard of a Cog HQ is one place, and a playground is not.
		if not _here(part) or (int(part["zone"]) % 1000 == 0 and (int(part["zone"]) < 10000 or int(part["zone"]) == 19000)):
			continue
		var kind := String(part["kind"])
		if kind in ["follow", "listen"] and not bool(part.get("comes", false)):
			continue
		var seen: Array = (job["more"].get("seen", {}) as Dictionary).get(str(job["index"]), [])
		for spot in int(part["goal"]) if kind == "guard" else 1:
			var name_of := "%s:%d" % [part["key"], spot]
			# Whoever left the first ones is standing by the last.
			if kind == "guard" and (seen.has(str(spot)) or (spot >= int(part.get("bare", 0)) and seen.size() < int(part.get("bare", 0)))):
				continue
			wanted[name_of] = true
			if not _stands.has(name_of) and Time.get_ticks_msec() > int(_rest.get(name_of, 0)):
				_put_out(name_of, job, spot)
	for name_of: String in _stands.keys():
		if not wanted.has(name_of):
			_take_away(name_of)


func _put_out(name_of: String, job: Dictionary, spot: int) -> void:
	var part: Dictionary = job["part"]
	var point := _shop_front(part) if String(part["kind"]) == "hold" else _spot(int(job["id"]), spot, int(part["goal"]))
	var talk: Array = _TRAIL.TALKERS.get(String(part.get("trail", "")), [])
	if not talk.is_empty():
		point = _world(talk[0])
	if not point.is_finite():
		return
	var actor: Node3D = null
	if String(part["kind"]) != "guard" or spot >= int(part.get("bare", 0)):
		actor = _build(_crew(part, int(job["id"]), spot, 1)[0], point)
		if actor == null:
			return
	var box: Node3D = null
	if String(part["kind"]) == "guard":
		box = _hidden_thing(String(part.get("look", "")))
		add_child(box)
		box.global_position = point + (Vector3(1.6, 1.2, 1.6) if actor != null else Vector3(0.0, 1.2, 0.0))
		if String(part.get("look", "")) == "frozen":
			# It stands on the street, next to whoever guards it.
			box.global_position = _ground(point + Vector3(4.2, 0.0, 0.0))
		elif String(part.get("look", "")) in ["sold", "stump", "hay", "box", "crate"]:
			box.global_position = _ground(point + Vector3(3.2, 0.0, 0.0))
	var pal: Node3D = null
	if not talk.is_empty():
		pal = _build(_crew(part, int(job["id"]), spot + 1, 1)[0], _world(talk[1]))
	_stands[name_of] = {"actor": actor, "pal": pal, "box": box, "job": job, "spot": spot, "point": point, "spoke": false}


## The street or the sidewalk right here, whichever it is.
func _ground(near: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(near + Vector3.UP * 4.0, near + Vector3.DOWN * 4.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return near if hit.is_empty() else hit["position"] as Vector3


## What a guarded thing looks like. Most of them are in a package.
func _hidden_thing(look: String) -> Node3D:
	if look == "":
		var picture := Sprite3D.new()
		picture.texture = _PACKAGE
		picture.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		picture.pixel_size = 1.6 / maxf(_PACKAGE.get_height(), 1.0)
		return picture
	var whole := Node3D.new()
	var oil := StandardMaterial3D.new()
	oil.albedo_color = Color(0.05, 0.04, 0.07)
	oil.roughness = 0.15
	oil.metallic = 0.3
	if look == "prints":
		# A pair of shoes that walked through something black. They lie flat, so they do not bob.
		whole.set_meta("flat", true)
		for step in 4:
			var side := 0.45 if step % 2 == 0 else -0.45
			_bit(whole, _round(0.32, 0.32), oil, Vector3(side, 0.0, step * 1.1), Vector3(1.0, 0.12, 1.7))
			_bit(whole, _round(0.26, 0.26), oil, Vector3(side, 0.0, step * 1.1 + 0.85), Vector3(1.0, 0.12, 1.0))
		return whole
	if look == "bug":
		# A listening bug, with a microphone on its back.
		var bug := (load("res://assets/buildings/boss/auditor_bug.glb") as PackedScene).instantiate() as Node3D
		whole.add_child(bug)
		return whole
	if look == "frozen":
		# A Toon stopped in the middle of a joke, inside a block of ice.
		whole.set_meta("flat", true)
		var ice := StandardMaterial3D.new()
		ice.albedo_color = Color(0.62, 0.86, 1.0, 0.45)
		ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ice.roughness = 0.08
		ice.emission_enabled = true
		ice.emission = Color(0.12, 0.25, 0.35)
		var block := BoxMesh.new()
		block.size = Vector3(3.2, 5.4, 2.8)
		_bit(whole, block, ice, Vector3(0.0, 2.6, 0.0), Vector3.ONE, Vector3(0.0, 12.0, 0.0))
		var toon := ToonActor.new()
		whole.add_child(toon)
		toon.show_style(ToonStyle.random_named("m" if randi() % 2 == 0 else "f"))
		_turn(toon, 0.0)
		return whole
	if look in ["acorn", "jug", "wire", "sold", "stump"]:
		_woods_thing(whole, look)
		return whole
	if look in ["wet prints", "crate"]:
		_wet_thing(whole, look)
		return whole
	if look in ["pumpkin", "hay", "box"]:
		_farm_thing(whole, look)
		return whole
	if look == "mic":
		# A microphone on a stand, with its little red light on.
		var chrome := StandardMaterial3D.new()
		chrome.albedo_color = Color(0.72, 0.74, 0.8)
		chrome.metallic = 0.6
		chrome.roughness = 0.25
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.15, 0.1)
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bit(whole, _round(0.5, 0.6, 0.16), oil, Vector3(0.0, -0.75, 0.0))
		_bit(whole, _round(0.07, 0.07, 1.1), chrome, Vector3(0.0, -0.2, 0.0))
		_bit(whole, _round(0.24, 0.15, 0.7), oil, Vector3(0.0, 0.62, 0.0))
		_bit(whole, _round(0.38, 0.38), chrome, Vector3(0.0, 1.1, 0.0))
		_bit(whole, _round(0.4, 0.4, 0.1), oil, Vector3(0.0, 1.1, 0.0))
		_bit(whole, _round(0.07, 0.07), glow, Vector3(0.0, 0.7, 0.2))
		return whole
	var tin := StandardMaterial3D.new()
	tin.albedo_color = Color(0.78, 0.2, 0.16)
	tin.roughness = 0.35
	_bit(whole, _round(0.6, 0.6, 1.0), tin, Vector3.ZERO)
	_bit(whole, _round(0.12, 0.58, 0.55), tin, Vector3(0.0, 0.77, 0.0))
	_bit(whole, _round(0.05, 0.11, 0.9), tin, Vector3(0.18, 1.4, 0.0), Vector3.ONE, Vector3(0.0, 0.0, -25.0))
	_bit(whole, _round(0.61, 0.61, 0.3), oil, Vector3(0.0, -0.1, 0.0))
	return whole


## The things a Cog guards in Acorn Acres.
func _woods_thing(whole: Node3D, look: String) -> void:
	var red := _paint(Color(0.85, 0.12, 0.1))
	match look:
		"acorn":
			# One that ticks has a small red light where the stem should be.
			_bit(whole, _round(0.62, 0.62), _paint(Color(0.78, 0.5, 0.2), 0.35), Vector3(0.0, -0.1, 0.0), Vector3(1.0, 1.25, 1.0))
			_bit(whole, _round(0.1, 0.02, 0.25), _paint(Color(0.55, 0.33, 0.12)), Vector3(0.0, -0.95, 0.0), Vector3(1.0, -1.0, 1.0))
			_bit(whole, _round(0.72, 0.72), _paint(Color(0.36, 0.22, 0.1), 0.9), Vector3(0.0, 0.42, 0.0), Vector3(1.0, 0.55, 1.0))
			_bit(whole, _round(0.07, 0.1, 0.35), _paint(Color(0.3, 0.18, 0.08)), Vector3(0.0, 0.92, 0.0))
			red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_bit(whole, _round(0.12, 0.12), red, Vector3(0.0, 1.13, 0.0))
		"jug":
			var syrup := _paint(Color(0.62, 0.27, 0.05), 0.12)
			_bit(whole, _round(0.55, 0.65, 1.1), syrup, Vector3(0.0, -0.15, 0.0))
			_bit(whole, _round(0.22, 0.55, 0.4), syrup, Vector3(0.0, 0.6, 0.0))
			_bit(whole, _round(0.26, 0.26, 0.25), red, Vector3(0.0, 0.9, 0.0))
			_bit(whole, _round(0.63, 0.66, 0.5), _paint(Color(0.98, 0.94, 0.8)), Vector3(0.0, -0.2, 0.0))
			_bit(whole, _hoop(0.17, 0.27), syrup, Vector3(0.5, 0.5, 0.0), Vector3.ONE, Vector3(90.0, 0.0, 0.0))
		"wire":
			# A coil that somebody dropped, with one copper end sticking out.
			var rubber := _paint(Color(0.12, 0.12, 0.15), 0.4)
			for turn in 4:
				_bit(whole, _hoop(0.5, 0.66), rubber, Vector3(0.05 * (turn % 2), -0.3 + turn * 0.16, 0.0), Vector3.ONE, Vector3(6.0 - turn * 4.0, 0.0, 4.0))
			_bit(whole, _round(0.08, 0.08, 0.8), rubber, Vector3(0.62, 0.5, 0.0), Vector3.ONE, Vector3(0.0, 0.0, -20.0))
			_bit(whole, _round(0.04, 0.04, 0.3), _paint(Color(0.95, 0.55, 0.25), 0.25), Vector3(0.8, 1.0, 0.0), Vector3.ONE, Vector3(0.0, 0.0, -20.0))
		"sold":
			whole.set_meta("flat", true)
			var board := BoxMesh.new()
			board.size = Vector3(2.4, 1.3, 0.12)
			_bit(whole, _round(0.09, 0.09, 2.0), _paint(Color(0.45, 0.29, 0.14), 0.9), Vector3(0.0, 1.0, 0.0))
			_bit(whole, board, _paint(Color(0.98, 0.97, 0.92)), Vector3(0.0, 2.6, 0.0))
			for side: float in [0.0, 180.0]:
				_letters(whole, "SOLD", Vector3(0.0, 2.6, 0.08 if side == 0.0 else -0.08), side)
		"stump":
			# The Branch Manager tries his stamp out on these.
			whole.set_meta("flat", true)
			_bit(whole, _round(1.0, 1.25, 1.3), _paint(Color(0.4, 0.26, 0.13), 0.95), Vector3(0.0, 0.65, 0.0))
			_bit(whole, _round(0.93, 0.93, 0.06), _paint(Color(0.88, 0.7, 0.44), 0.8), Vector3(0.0, 1.31, 0.0))
			_bit(whole, _hoop(0.62, 0.74), red, Vector3(0.0, 1.34, 0.0), Vector3(1.0, 0.3, 1.0))
			_bit(whole, _round(0.0, 0.34, 0.5), red, Vector3(0.0, 1.36, -0.12), Vector3(1.0, 1.0, 0.1), Vector3(-90.0, 0.0, 0.0))
			_bit(whole, _round(0.07, 0.07, 0.3), red, Vector3(0.0, 1.36, 0.26), Vector3(1.0, 1.0, 0.1), Vector3(-90.0, 0.0, 0.0))


## The things a Cog guards in Funny Farm.
func _wet_thing(whole: Node3D, look: String) -> void:
	whole.set_meta("flat", true)
	if look == "wet prints":
		# The same shoes as the oily ones, but these are only wet, with a puddle where they stood.
		var water := _water()
		for step in 4:
			var side := 0.45 if step % 2 == 0 else -0.45
			_bit(whole, _round(0.32, 0.32), water, Vector3(side, 0.0, step * 1.1), Vector3(1.0, 0.1, 1.7))
			_bit(whole, _round(0.26, 0.26), water, Vector3(side, 0.0, step * 1.1 + 0.85), Vector3(1.0, 0.1, 1.0))
		_bit(whole, _round(0.9, 0.9), water, Vector3(0.1, -0.03, -1.0), Vector3(1.2, 0.05, 0.9))
		return
	# A crate of confetti, with some of it already out.
	var pine := _paint(Color(0.78, 0.55, 0.3), 0.9)
	var dark := _paint(Color(0.5, 0.32, 0.16), 0.9)
	var side_of := BoxMesh.new()
	side_of.size = Vector3(1.9, 1.5, 1.5)
	_bit(whole, side_of, pine, Vector3(0.0, 0.8, 0.0))
	for high: float in [0.12, 1.5]:
		var rail := BoxMesh.new()
		rail.size = Vector3(2.02, 0.2, 1.62)
		_bit(whole, rail, dark, Vector3(0.0, high, 0.0))
	for x: float in [-0.92, 0.92]:
		for z: float in [-0.72, 0.72]:
			var post := BoxMesh.new()
			post.size = Vector3(0.2, 1.5, 0.2)
			_bit(whole, post, dark, Vector3(x, 0.8, z))
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var paper := BoxMesh.new()
	paper.size = Vector3(0.2, 0.02, 0.13)
	for index in 46:
		var on_top := index < 30
		var at := Vector3(dice.randf_range(-0.8, 0.8), 1.62 + dice.randf_range(0.0, 0.16), dice.randf_range(-0.6, 0.6)) if on_top else Vector3(dice.randf_range(-1.8, 1.8), 0.03, dice.randf_range(0.9, 1.7))
		_bit(whole, paper, _paint(Color.from_hsv(dice.randf(), 0.75, 1.0)), at, Vector3.ONE, Vector3(dice.randf_range(-25.0, 25.0), dice.randf_range(0.0, 360.0), 0.0))


func _water() -> StandardMaterial3D:
	var water := _paint(Color(0.3, 0.56, 0.85, 0.66), 0.05)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return water


func _farm_thing(whole: Node3D, look: String) -> void:
	var red := _paint(Color(1.0, 0.16, 0.1))
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	match look:
		"pumpkin":
			# Eight fat ribs in a ring, and a light on the stem that goes with the beep.
			var skin := _paint(Color(0.95, 0.46, 0.08), 0.5)
			for rib in 8:
				var around := rib * TAU / 8.0
				_bit(whole, _round(0.42, 0.42), skin, Vector3(cos(around) * 0.4, 0.0, sin(around) * 0.4), Vector3(1.0, 1.35, 1.0))
			_bit(whole, _round(0.09, 0.15, 0.4), _paint(Color(0.3, 0.45, 0.14), 0.8), Vector3(0.0, 0.7, 0.0), Vector3.ONE, Vector3(0.0, 0.0, -14.0))
			_bit(whole, _round(0.13, 0.13), red, Vector3(0.06, 0.96, 0.0))
		"hay":
			whole.set_meta("flat", true)
			var bale := BoxMesh.new()
			bale.size = Vector3(2.8, 1.6, 1.6)
			_bit(whole, bale, _paint(Color(0.9, 0.74, 0.3), 1.0), Vector3(0.0, 0.8, 0.0))
			var twine := _paint(Color(0.55, 0.33, 0.14), 0.9)
			for side: float in [-0.7, 0.7]:
				var tie := BoxMesh.new()
				tie.size = Vector3(0.12, 1.66, 1.66)
				_bit(whole, tie, twine, Vector3(side, 0.8, 0.0))
			# Loose straws, always in the same places.
			var dice := RandomNumberGenerator.new()
			dice.seed = 7
			var straw := _paint(Color(0.98, 0.86, 0.45), 1.0)
			for index in 44:
				var front := index % 2 == 0
				var spot := Vector3(dice.randf_range(-1.35, 1.35), 1.6 if front else dice.randf_range(0.15, 1.5), dice.randf_range(-0.75, 0.75) if front else (0.8 if index % 4 == 1 else -0.8))
				_bit(whole, _round(0.025, 0.025, 0.6), straw, spot, Vector3.ONE, Vector3(dice.randf_range(50.0, 130.0), dice.randf_range(0.0, 360.0), 0.0) if front else Vector3(0.0, 0.0, dice.randf_range(20.0, 160.0)))
		"box":
			# A gray cabinet on a post, with a switch, a warning sign and a wire into the ground.
			whole.set_meta("flat", true)
			var steel := _paint(Color(0.5, 0.54, 0.6), 0.4)
			var dark := _paint(Color(0.14, 0.15, 0.18), 0.5)
			_bit(whole, _round(0.12, 0.12, 1.4), dark, Vector3(0.0, 0.7, 0.0))
			var cabinet := BoxMesh.new()
			cabinet.size = Vector3(1.7, 2.1, 0.8)
			_bit(whole, cabinet, steel, Vector3(0.0, 2.3, 0.0))
			var lid := BoxMesh.new()
			lid.size = Vector3(1.9, 0.14, 1.0)
			_bit(whole, lid, dark, Vector3(0.0, 3.4, 0.0))
			_bit(whole, _round(0.09, 0.09, 2.0), dark, Vector3(1.0, 1.0, 0.0))
			for side: float in [1.0, -1.0]:
				var plate := BoxMesh.new()
				plate.size = Vector3(0.95, 0.95, 0.05)
				_bit(whole, plate, _paint(Color(1.0, 0.82, 0.12)), Vector3(0.0, 2.05, 0.42 * side))
				# The lightning on it.
				for leg: Array in [[Vector3(0.03 * side, 2.24, 0.46 * side), -28.0 * side], [Vector3(-0.03 * side, 1.86, 0.46 * side), -28.0 * side]]:
					var bolt := BoxMesh.new()
					bolt.size = Vector3(0.12, 0.46, 0.03)
					_bit(whole, bolt, dark, leg[0], Vector3.ONE, Vector3(0.0, 0.0, leg[1]))
				var joint := BoxMesh.new()
				joint.size = Vector3(0.3, 0.12, 0.03)
				_bit(whole, joint, dark, Vector3(0.0, 2.05, 0.46 * side))
				_bit(whole, _round(0.12, 0.12), red, Vector3(-0.5, 3.0, 0.42 * side))
				_bit(whole, _round(0.12, 0.12), _paint(Color(0.2, 0.75, 0.3)), Vector3(-0.15, 3.0, 0.42 * side))


func _paint(color: Color, rough: float = 0.6) -> StandardMaterial3D:
	var coat := StandardMaterial3D.new()
	coat.albedo_color = color
	coat.roughness = rough
	return coat


func _hoop(inside: float, outside: float) -> PrimitiveMesh:
	var hoop := TorusMesh.new()
	hoop.inner_radius = inside
	hoop.outer_radius = outside
	return hoop


func _letters(whole: Node3D, words: String, at: Vector3, heading: float) -> void:
	var sign_words := Label3D.new()
	sign_words.text = words
	sign_words.font = preload("res://assets/toons/fonts/ImpressBT.ttf")
	sign_words.font_size = 128
	sign_words.outline_size = 0
	sign_words.pixel_size = 0.0075
	sign_words.modulate = Color(0.85, 0.12, 0.1)
	sign_words.double_sided = false
	sign_words.position = at
	sign_words.rotation_degrees.y = heading
	whole.add_child(sign_words)


## A ball, or a cylinder when it has a height.
func _round(top: float, bottom: float, tall: float = 0.0) -> PrimitiveMesh:
	if tall <= 0.0:
		var ball := SphereMesh.new()
		ball.radius = top
		ball.height = top * 2.0
		return ball
	var tube := CylinderMesh.new()
	tube.top_radius = top
	tube.bottom_radius = bottom
	tube.height = tall
	return tube


func _bit(whole: Node3D, shape: PrimitiveMesh, look: Material, at: Vector3, size := Vector3.ONE, turn := Vector3.ZERO) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = look
	piece.position = at
	piece.scale = size
	piece.rotation_degrees = turn
	whole.add_child(piece)


## A Cog to follow keeps walking the way every other Cog on this street does.
func _stroll(delta: float) -> void:
	for name_of: String in _stands:
		var stand: Dictionary = _stands[name_of]
		if String(stand["job"]["part"]["kind"]) != "follow" or not is_instance_valid(stand["actor"]):
			continue
		var actor := stand["actor"] as Node3D
		var route := _suits._route
		if not stand.has("at"):
			stand["at"] = 0
			for index in route.size():
				if _world(_suits._points[route[index]]).distance_to(actor.global_position) < _world(_suits._points[route[int(stand["at"])]]).distance_to(actor.global_position):
					stand["at"] = index
			actor.call("set_walking", true)
		var left := _STROLL * delta
		for _the_turn in 8:
			var next := _world(_suits._points[route[(int(stand["at"]) + 1) % route.size()]])
			var gap := next - actor.global_position
			if gap.length() > left:
				actor.global_position += gap.normalized() * left
				if Vector2(gap.x, gap.z).length() > 0.01:
					actor.call("_face", Vector2(gap.x, gap.z).normalized())
				break
			left -= gap.length()
			actor.global_position = next
			stand["at"] = (int(stand["at"]) + 1) % route.size()
		stand["point"] = actor.global_position
		if bool(stand["job"]["part"].get("drips", false)):
			_leave_puddle(stand, actor)


## A small puddle every few steps, and the empty bucket it came from.
func _leave_puddle(stand: Dictionary, actor: Node3D) -> void:
	if not stand.has("bucket"):
		stand["bucket"] = true
		_carry_bucket(actor)
	var last: Vector3 = stand.get("dripped", Vector3.INF)
	if last.is_finite() and last.distance_to(actor.global_position) < 5.0:
		return
	stand["dripped"] = actor.global_position
	var puddle := Node3D.new()
	add_child(puddle)
	puddle.global_position = _ground(actor.global_position) + Vector3.UP * 0.05
	_bit(puddle, _round(0.7, 0.7), _water(), Vector3.ZERO, Vector3(1.0, 0.04, 0.8))
	_bit(puddle, _round(0.35, 0.35), _water(), Vector3(0.6, 0.0, 0.4), Vector3(1.0, 0.05, 1.0))
	_clear_later(puddle, 25.0)


func _carry_bucket(actor: Node3D) -> void:
	var hand := actor.find_child("joint_Lhold", true, false) as Node3D
	if hand == null:
		return
	var held := Node3D.new()
	hand.add_child(held)
	held.global_basis = Basis.IDENTITY
	held.global_position = hand.global_position + Vector3.DOWN * 0.75
	var tin := _paint(Color(0.62, 0.66, 0.72), 0.35)
	_bit(held, _round(0.5, 0.36, 0.8), tin, Vector3.ZERO)
	_bit(held, _round(0.44, 0.44, 0.02), _paint(Color(0.12, 0.13, 0.16)), Vector3(0.0, 0.41, 0.0))
	_bit(held, _hoop(0.45, 0.5), tin, Vector3(0.0, 0.4, 0.0), Vector3.ONE, Vector3(90.0, 0.0, 0.0))


func _take_away(name_of: String) -> void:
	var stand: Dictionary = _stands[name_of]
	_stands.erase(name_of)
	for key: String in ["actor", "pal", "box"]:
		if is_instance_valid(stand[key]):
			(stand[key] as Node).queue_free()


func _touch_stands(here: Vector3) -> void:
	for name_of: String in _stands:
		var stand: Dictionary = _stands[name_of]
		var box: Variant = stand["box"]
		if is_instance_valid(box):
			var flat := (box as Node3D).has_meta("flat")
			(box as Node3D).position.y = (stand["point"] as Vector3).y + (0.06 if flat else 1.3 + sin(Time.get_ticks_msec() * 0.003) * 0.25)
		if not is_instance_valid(stand["actor"]):
			# Nobody is watching this one. Walking up to it is enough.
			if is_instance_valid(box) and _near_box(box as Node3D, here) < 3.0 and not bool(_toon.call("battle_busy")):
				_report({"kind": "task_win", "key": String(stand["job"]["part"]["key"]), "spot": str(int(stand["spot"]))})
				_tell("You found %s!" % _WORDS._count(1, String(stand["job"]["part"].get("item", "a clue"))).to_lower())
				_look = 0.0
				return
			continue
		var actor := stand["actor"] as Node3D
		var gap := Vector2(actor.global_position.x - here.x, actor.global_position.z - here.z)
		if is_instance_valid(stand["pal"]):
			# These two only have eyes for each other.
			var pal := stand["pal"] as Node3D
			var across := Vector2(pal.global_position.x - actor.global_position.x, pal.global_position.z - actor.global_position.z).normalized()
			actor.call("_face", across)
			pal.call("_face", -across)
		if gap.length() > 22.0:
			stand["spoke"] = false
			continue
		var kind := String(stand["job"]["part"]["kind"])
		if kind != "follow" and not is_instance_valid(stand["pal"]):
			actor.call("_face", -gap.normalized())
		if not bool(stand["spoke"]) and not kind in ["follow", "listen"]:
			stand["spoke"] = true
			_say(actor, _JOKES.any(_JOKES.NAMED_LINES if kind == "wanted" else _JOKES.HOLD_LINES if kind == "hold" else _JOKES.GUARD_LINES), 3.5)
		if _asked > 0.0 or bool(_toon.call("battle_busy")) or (_toon.call("battle_hp") as Vector2i).x <= 0:
			continue
		if _TOUCH.touches(actor, _was, here, float(_toon.call("battle_tall"))) or (is_instance_valid(box) and _near_box(box as Node3D, here) < 1.6):
			_begin(stand["job"], int(stand["spot"]), actor.global_position)
			return


func _near_box(box: Node3D, here: Vector3) -> float:
	return Vector2(box.global_position.x - here.x, box.global_position.z - here.z).length()


## A Cog's words, over its head.
func _say(actor: Node3D, words: String, seconds: float) -> void:
	actor.set_meta("chat_line", words)
	actor.set_meta("chat_until", Time.get_ticks_msec() + int(seconds * 1000.0))


# Cog buildings

## The Cog buildings or Field Offices on this street that would do for a part of a task.
func _towers(part: Dictionary) -> Array[Dictionary]:
	var street := get_parent().get_node_or_null("StreetBuildings")
	return _fitting(street.call("_rows") if street != null and street.has_method("_rows") else [], part, _place)


func _fitting(rows: Array, part: Dictionary, zone: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for item: Variant in rows:
		var row: Dictionary = item
		if String(row.get("state", "suit")) in ["suit", "becoming", "clearing"] and _would_do(row, part, zone):
			found.append(row)
	return found


func _would_do(row: Dictionary, part: Dictionary, zone: int) -> bool:
	var office := bool(row.get("cogdo", false))
	if office != (String(part["kind"]) == "field"):
		return false
	if office:
		return not _SHOPS.office_shut(row) and _PARTS.field_ok(part, {"dept": row.get("track", ""), "stars": _SHOPS.office_stars(row, zone)})
	var depts := String(row.get("mix", ""))
	if depts == "":
		depts = String(row.get("track", ""))
	return _PARTS.building_ok(part, depts) and int(row.get("floors", 1)) >= int(part.get("floors", 1))


## The nearest of them, for the arrow.
func _nearest_tower(part: Dictionary, here: Vector3) -> Vector3:
	var best := Vector3.INF
	if not _here(part):
		return best
	var street := get_parent().get_node_or_null("StreetBuildings")
	for row in _towers(part):
		var shop: Variant = (street.get("_landmarks") as Dictionary).get(int(row.get("block", 0)))
		if is_instance_valid(shop) and (not best.is_finite() or (shop as Node3D).global_position.distance_to(here) < best.distance_to(here)):
			best = (shop as Node3D).global_position
	return best


## Says where to find one on another street of this playground, once a visit.
func _point_elsewhere(part: Dictionary) -> bool:
	for zone: int in StreetSuits.ZONE_SLUG:
		if zone == _place or zone - posmod(zone, 1000) != _place - posmod(_place, 1000) or not _PARTS.place_ok(int(part.get("zone", 0)), zone):
			continue
		var snap: Variant = ToonNet.latest("buildings:%d:%s" % [ToonNet.district_id(), StreetSuits.ZONE_SLUG[zone]])
		var there := _fitting((snap as Dictionary).get("rows", []) if snap is Dictionary else [], part, zone)
		if not there.is_empty():
			if not _pointed:
				_pointed = true
				var what := "Cog building"
				if String(part["kind"]) == "field":
					what = _RULES.star_words(_SHOPS.office_stars(there[0], zone)) + " Field Office"
				if _PARTS.least_depts(part) > 1:
					what += " with " + _RULES.depts_words(_RULES.departments(String(there[0].get("mix", ""))))
				# Not every building has a name of its own.
				var shop_name := String(there[0].get("title", ""))
				_tell("There is a %s%s on %s!" % [what, " at " + shop_name if shop_name != "" else "", _WORDS.street_name(zone)])
			return true
	return false


## A task about a Cog building can't wait for the Cogs to build one. The server looks at the
## whole playground first. The simpler tasks only ask for buildings with several departments,
## since there are always plenty of the others. Nobody can ask for a Field Office.
func _want_building() -> void:
	_next_ask -= 0.4
	_ask_again -= 0.4
	if _next_ask > 0.0:
		return
	_next_ask = 2.0
	var missing: Array[Dictionary] = []
	for part in _wanted_places():
		if not _here(part):
			continue
		var there := _towers(part)
		if not there.is_empty():
			if part == _asked_part:
				_asked_part = {}
				_tell("The Cogs are taking over %s!" % String(there[0].get("title", "a shop")))
			continue
		if not _point_elsewhere(part) and String(part["kind"]) != "field":
			missing.append(part)
	if missing.is_empty() or _suits == null or _ask_again > 0.0:
		return
	# When several tasks are waiting, they take turns.
	_asked_part = missing[(missing.find(_asked_part) + 1) % missing.size()]
	_ask_again = 20.0
	var fewest := _PARTS.least_depts(_asked_part)
	ToonNet.facility_act("task_building", {"slug": _suits.street_slug, "depts": String(_asked_part.get("dept", "")) if fewest < 2 else "", "floors": int(_asked_part.get("floors", 1)), "departments": maxi(fewest, 1), "here": posmod(int(_asked_part.get("zone", 0)), 1000) != 0})


func _wanted_places() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for job in _tasks.open_parts(["building", "field"]):
		found.append(job["part"])
	for job in _tasks.simple_places():
		var part: Dictionary = job["part"]
		if String(part["kind"]) == "field" or _PARTS.least_depts(part) > 1:
			found.append(part)
	return found


# Which Cogs, and where

## The same task gives the same Cogs in the same places, so friends find each other's.
func _dice(quest_id: int, spot: int) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%d:%d:%d" % [quest_id, spot, _place])
	return dice


## Somewhere on the sidewalk loop. The hidden things of one task are spread along it.
func _spot(quest_id: int, spot: int, many: int) -> Vector3:
	var route := _suits._route
	if route.size() < 8:
		return Vector3.INF
	var start := _dice(quest_id, 0).randi_range(0, route.size() - 1)
	for step in route.size():
		var at := posmod(start + floori(float(spot) * route.size() / maxi(many, 1)) + step, route.size())
		var point := _suits._points[route[at]]
		# The way through the Sellbot lobby is up above the yard.
		if point.y > 8.0 and _place == 11000:
			continue
		# In front of a door is no place to hide, and neither is the mouth of a tunnel.
		if _BLDG.closest(_world(point)).is_empty() and _clear_of_tunnels(_world(point)):
			return _world(point)
	return Vector3.INF


func _world(point: Vector3) -> Vector3:
	return (get_parent() as Node3D).to_global(point) if get_parent() is Node3D else point


func _clear_of_tunnels(point: Vector3) -> bool:
	for entry: Dictionary in _toon.get("_tunnels"):
		var mouth: Variant = entry.get("origin")
		if is_instance_valid(mouth) and (mouth as Node3D).global_position.distance_to(point) < 45.0:
			return false
	return true


## The sidewalk in front of the shop this part is about.
func _shop_front(part: Dictionary) -> Vector3:
	if part.has("hq"):
		var office := _HQ.find_building(get_parent())
		return Vector3.INF if office == null else _on_road(_HQ.outside_drop(office, 0)["point"] as Vector3)
	var building := _BLDG.find_for_zone(_shop_zone(part))
	if building == null:
		return Vector3.INF
	var door := _BLDG.find_exterior_door(building)
	if door == null:
		return Vector3.INF
	return _on_road((_BLDG.outside_drop(building, door)["point"]) as Vector3)


func _shop_zone(part: Dictionary) -> int:
	return int(_tasks._npc_row(int(part.get("npc", 0))).get("zone", 0))


## The nearest place where Cogs walk.
func _on_road(near: Vector3) -> Vector3:
	var best := Vector3.INF
	var gap := INF
	for index in _suits._route:
		var point := _world(_suits._points[index])
		var away := Vector2(point.x - near.x, point.z - near.z).length_squared()
		if away < gap:
			gap = away
			best = point
	return best


## Alone, a Toon meets one Cog at a time. Friends standing close by bring more.
func _helpers(here: Vector3) -> int:
	var close := 0
	var others: Variant = _toon.get("_remotes")
	if others is Node:
		for other: Node3D in (others as Node).call("shown_toons"):
			if is_instance_valid(other) and other.global_position.distance_to(here) < 30.0:
				close += 1
	return mini(close, 2)


## The Cogs for one battle, wave after wave.
func _crew(part: Dictionary, quest_id: int, spot: int, each: int) -> Array[Dictionary]:
	var dice := _dice(quest_id, spot)
	var made: Array[Dictionary] = []
	var least := int(part.get("level", 1))
	var most := maxi(int(part.get("top", maxi(least, 2))), least)
	var depts := String(part.get("dept", ""))
	if depts == "":
		depts = _common(int(part["zone"]))
	for wave in maxi(int(part.get("waves", 1)), 1):
		for _one in (1 if part.has("friends") else each):
			var level := dice.randi_range(least, most)
			var codes := _ODDS.codes_of(part)
			var code := String(codes[dice.randi_range(0, codes.size() - 1)]) if not codes.is_empty() else ""
			if code == "":
				code = String(_ODDS.cog_at(depts[dice.randi_range(0, depts.length() - 1)], _ODDS.type_for(level, dice))["code"])
			made.append({"code": code, "level": level, "wave": wave, "called": String(part.get("called", ""))})
	# Friends of a Cog with a name come one after another, and never as many as four at once.
	for index in int(part.get("friends", 0)):
		var level := maxi(least - 1, 1)
		made.append({"code": String(_ODDS.cog_at(depts[dice.randi_range(0, depts.length() - 1)], _ODDS.type_for(level, dice))["code"]), "level": level, "wave": 1 + floori(index / float(each)), "called": ""})
	return made


## The departments that are easy to find on this street.
func _common(zone: int) -> String:
	var found := ""
	for dept: String in ["c", "l", "m", "s"]:
		if _ODDS.share(zone, dept) >= 20.0:
			found += dept
	return found if found != "" else "clms"


func _row_of(code: String) -> Dictionary:
	for item: Variant in _suits._catalog:
		if String((item as Dictionary)["code"]) == code:
			return (item as Dictionary).duplicate()
	return {}


func _build(crew: Dictionary, point: Vector3) -> Node3D:
	var row := _row_of(String(crew["code"]))
	if row.is_empty():
		return null
	row["level"] = int(crew["level"])
	if String(crew.get("called", "")) != "":
		row["name"] = crew["called"]
	var actor := _COG.new() as Node3D
	add_child(actor)
	actor.global_position = point
	actor.call("present", row, _suits._timing)
	actor.set_meta("task_cog", true)
	return actor


# Battles

func _begin(job: Dictionary, spot: int, at: Vector3) -> void:
	var part: Dictionary = job["part"]
	var fallback := {"at": at}
	var cell := _suits.battle_spot(at)
	var origin: Vector3 = (cell if not cell.is_empty() else fallback)["at"]
	origin.y = at.y
	var flat := Vector2(at.x - origin.x, at.z - origin.z)
	var yaw := 180.0
	if flat.length() > 0.75:
		yaw = rad_to_deg(atan2(-flat.x, -flat.y))
	var kind := String(part["kind"])
	var each := 1 if kind in ["wanted", "guard", "follow", "listen"] and not part.has("friends") else 1 + _helpers(_toon.call("battle_point"))
	var cogs := _crew(part, int(job["id"]), spot, each)
	for index in cogs.size():
		var side := Vector3(1.8 * index, 0.0, 0.0) if index < each else Vector3.ZERO
		var from := (at if index < each else origin) + side
		cogs[index]["at"] = [from.x, from.y, from.z]
	var hp: Vector2i = _toon.call("battle_hp")
	_asked = 2.0
	ToonNet.facility_act("task_fight", {
		"slug": _suits.street_slug, "key": String(part["key"]), "spot": spot, "cogs": cogs, "yaw": yaw,
		"ambush": kind in ["visit", "escort"],
		"origin": [origin.x, origin.y, origin.z], "name": String(_toon.call("battle_name")), "hp": hp.x, "max": hp.y,
	})


## The Cog of a battle, for street_fight.gd.
func cog_of(cog_id: int) -> Node:
	var actor: Variant = _actors.get(cog_id)
	return actor if is_instance_valid(actor) else null


func _watch_battles(rows: Array) -> void:
	var me := ToonNet.peer_id()
	var alive: Dictionary = {}
	var going: Dictionary = {}
	var mine: Dictionary = {}
	for item: Variant in rows:
		if not (item is Dictionary):
			continue
		var fight: Dictionary = item
		for member: Variant in fight.get("toons", []):
			if int((member as Dictionary).get("id", -1)) == me:
				mine = fight
		for each: Variant in fight.get("cogs", []):
			var cog: Dictionary = each
			if not bool(cog.get("made", false)):
				continue
			var cog_id := int(cog["id"])
			alive[cog_id] = true
			going[int(fight["id"])] = true
			if not is_instance_valid(_actors.get(cog_id)):
				_join_actor(fight, cog)
			(_actors[cog_id] as Node).set_meta("task_fight", int(fight["id"]))
		going[int(fight["id"])] = true
	for cog_id: int in _actors.keys():
		if not alive.has(cog_id):
			_leave_actor(cog_id, going)
	_follow_mine(mine)


func _join_actor(fight: Dictionary, cog: Dictionary) -> void:
	var cog_id := int(cog["id"])
	var task: Dictionary = fight.get("task", {})
	var name_of := "%s:%d" % [task.get("key", ""), int(task.get("spot", 0))]
	if _stands.has(name_of):
		var actor := _stands[name_of]["actor"] as Node3D
		if String(actor.get("cog_code")) == String(cog["code"]) and not _actors.values().has(actor):
			# The one who was standing here is the one in the battle.
			_stands[name_of]["actor"] = null
			_take_away(name_of)
			_rest[name_of] = Time.get_ticks_msec() + 9000
			_actors[cog_id] = actor
			actor.set_meta("do_id", cog_id)
			return
	var from: Array = cog.get("from", [0.0, 0.0, 0.0])
	var made := _build({"code": cog["code"], "level": cog["level"], "called": cog["name"]}, Vector3(from[0], from[1], from[2])) if _suits != null else null
	if made == null:
		made = Node3D.new()
		add_child(made)
	made.set_meta("do_id", cog_id)
	_actors[cog_id] = made


## Beaten Cogs come apart. When the battle ended without a winner, they fly off.
func _leave_actor(cog_id: int, going: Dictionary) -> void:
	var actor: Variant = _actors[cog_id]
	_actors.erase(cog_id)
	if not is_instance_valid(actor):
		return
	var cog := actor as Node3D
	if not cog.has_method("hold_fight"):
		cog.queue_free()
		return
	if going.has(int(cog.get_meta("task_fight", 0))):
		cog.call("defeat")
		cog.set_meta("in_fight", false)
	else:
		cog.call("hold_fight", false, cog.global_position, cog.rotation.y)
		cog.call("fly_away")
	_clear_later(cog, 9.0)


## Removes something once it has left the picture, if nothing else has by then.
func _clear_later(node: Node, seconds: float) -> void:
	var wait := node.create_tween()
	wait.tween_interval(seconds)
	wait.tween_callback(node.queue_free)


func _follow_mine(fight: Dictionary) -> void:
	if fight.is_empty():
		_my_fight = 0
		return
	var id := int(fight["id"])
	if _my_fight != id:
		_my_fight = id
		_near_cog = null
		for each: Variant in fight.get("cogs", []):
			_spent[int((each as Dictionary).get("id", 0))] = true
		_carried(true)
	var state := String(fight.get("state", ""))
	if state == "input" and not _second.has(id) and int(fight.get("building", 0)) == 0 and not fight.has("task") and _suits != null:
		var kinds: Dictionary = {}
		for each: Variant in fight.get("cogs", []):
			kinds[String((each as Dictionary).get("dept", ""))] = true
		for job in _tasks.open_parts(["win"]):
			var want := String(job["part"].get("with", ""))
			var mixed := (int(job["part"].get("depts", 1)) > 1 and kinds.size() == 1) or (want != "" and not kinds.has(want))
			if (mixed or (int(job["part"].get("cogs", 1)) > 1 and (fight.get("cogs", []) as Array).size() == 1)) and _here(job["part"]):
				_second[id] = true
				ToonNet.facility_act("task_second", {"fight": id, "mixed": mixed, "want": want})
				break
	var task: Dictionary = fight.get("task", {})
	if state != "reward" or _won.has(id) or task.is_empty():
		return
	_won[id] = true
	for job in _tasks.open_parts(["visit"]):
		var part: Dictionary = job["part"]
		if bool(part.get("ambush", false)) and String(part["key"]) == String(task["key"]):
			# The way in is clear. Everybody with this delivery goes inside.
			_go_in = _shop_zone(part)
			_go_in_from = id
	_report({"kind": "task_win", "key": String(task["key"]), "spot": str(int(task["spot"]))})


# Deliveries

## A Toon is about to walk into this shop. True when Cogs jump out first.
func stops_at_door(zone_id: int) -> bool:
	if _suits == null or zone_id == 0:
		return false
	var boss := _BOSSES.for_shop(zone_id)
	if _moved_in(boss):
		_visit_boss(boss)
		return true
	for name_of: String in _stands:
		var stand: Dictionary = _stands[name_of]
		if String(stand["job"]["part"]["kind"]) == "hold" and _shop_zone(stand["job"]["part"]) == zone_id:
			if _asked <= 0.0:
				_begin(stand["job"], 0, (stand["actor"] as Node3D).global_position)
			return true
	for job in _tasks.open_parts(["visit"]):
		var part: Dictionary = job["part"]
		if not bool(part.get("ambush", false)) or _shop_zone(part) != zone_id or _PARTS.beaten(job["more"], int(job["index"])):
			continue
		if _asked <= 0.0:
			var fight_part := part.duplicate()
			fight_part["zone"] = _place
			var front := _shop_front(part)
			if not front.is_finite():
				return false
			_tell(_JOKES.any(_JOKES.AMBUSH_LINES) + " Cogs jumped you at the door!")
			_begin({"id": job["id"], "part": fight_part}, 0, front)
		return true
	return false


func _walk_in() -> void:
	if _go_in == 0 or bool(_toon.call("battle_busy")):
		return
	var zone_id := _go_in
	_go_in = 0
	var building := _BLDG.find_for_zone(zone_id)
	if building != null and (building.has_meta("cog_building") or building.has_meta("suit_approaching")):
		# Winning the ambush still counts, so nobody stops this Toon at the door next time.
		_tell("Cogs took over this shop! Win it back, then finish your delivery.")
		return
	_toon.call("enter_shop", zone_id)


## Hot things cool down or melt, and fragile things break in a battle.
func _carried(battle: bool) -> void:
	for gone in _tasks.watch_carried(battle):
		var part: Dictionary = gone["part"]
		_offer = {"id": int(gone["id"]), "words": _WORDS.spoiled(part)}
		_tell(String(_offer["words"]))


## Once the battle is over, a Toon who has to go back is offered a free ride.
func _offer_trip() -> void:
	if _offer.is_empty() or _go_in != 0 or bool(_toon.call("battle_busy")) or (_toon.call("battle_hp") as Vector2i).x <= 0:
		return
	var card := _tasks._card(_tasks._entry(int(_offer["id"]))) if not _tasks._entry(int(_offer["id"])).is_empty() else {}
	var words := String(_offer["words"])
	_offer = {}
	if not bool(card.get("free_trip", false)):
		return
	var trip := _TRIP.plan(card, get_parent().scene_file_path, _tasks)
	if not trip.is_empty():
		_toon.call("offer_free_trip", words, trip)


# Following and listening in

func _listen(here: Vector3, delta: float) -> void:
	if _suits == null:
		return
	var jobs: Array[Dictionary] = []
	for job in _tasks.open_parts(["follow", "listen"]):
		if _here(job["part"]):
			jobs.append(job)
	if not is_instance_valid(_near_cog):
		_near_cog = null
	if jobs.is_empty():
		_show_ring(null)
		return
	if not _good_cog(_near_cog, jobs) or _gap(_near_cog, here) > RING * 2.5:
		var next: Node3D = null
		for stand: Dictionary in _stands.values():
			var mine: Variant = stand["actor"]
			if is_instance_valid(mine) and _good_cog(mine, jobs) and _gap(mine as Node3D, here) < RING * 2.5:
				next = mine as Node3D
		for child in _suits.get_children():
			if child is Node3D and _good_cog(child, jobs) and _gap(child, here) < RING * 2.5 and (next == null or _gap(child, here) < _gap(next, here)):
				next = child
		if next != _near_cog:
			_near_cog = next
			var talk := _talk_of(next)
			_secret = talk.get("lines", _JOKES.secret(_place))
			_said = -1
	_show_ring(_near_cog)
	if _near_cog == null or _gap(_near_cog, here) > RING or bool(_toon.call("battle_busy")):
		return
	var cog := {"kind": "", "code": String(_near_cog.get("cog_code")), "dept": String(_near_cog.get("dept")), "level": int(_near_cog.get("cog_level"))}
	var own := _key_of(_near_cog)
	if own != "":
		cog["key"] = own
	for job in jobs:
		if not _PARTS.cog_ok(job["part"], cog) or (bool(job["part"].get("comes", false)) and String(job["part"]["key"]) != own):
			continue
		if String(job["part"]["kind"]) == "follow":
			_second_count += delta
			if _second_count >= 1.0:
				_second_count -= 1.0
				cog["kind"] = "follow"
				_report(cog)
		else:
			_heard += delta
			var line := mini(floori(_heard / (SECRET / 3.0)), _secret.size() - 1)
			if line != _said:
				_said = line
				# Two Cogs who talk to each other take turns.
				var pal: Variant = _talk_of(_near_cog).get("pal")
				_say(pal as Node3D if line % 2 == 1 and is_instance_valid(pal) else _near_cog, String(_secret[line]), SECRET / 3.0 - 0.3)
			if _heard >= SECRET / 3.0 * _secret.size():
				_heard = 0.0
				_said = -1
				if own == "":
					_spent[int(_near_cog.get_meta("do_id", 0))] = true
				_near_cog = null
				cog["kind"] = "listen"
				_report(cog)
				_tell("You heard the whole secret!")
				return


## The other one of two Cogs who talk, and what they say. Empty for a Cog who talks to himself.
func _talk_of(cog: Node3D) -> Dictionary:
	for stand: Dictionary in _stands.values():
		if cog != null and is_same(stand["actor"], cog) and is_instance_valid(stand["pal"]):
			return {"pal": stand["pal"], "lines": _TRAIL.TALKERS[String(stand["job"]["part"]["trail"])][2]}
	return {}


func _gap(cog: Node3D, here: Vector3) -> float:
	return Vector2(cog.global_position.x - here.x, cog.global_position.z - here.z).length()


## The ToonTask part a Cog came for, or nothing for a Cog who was on the street anyway.
func _key_of(cog: Node3D) -> String:
	for stand: Dictionary in _stands.values():
		if is_same(stand["actor"], cog):
			return String(stand["job"]["part"]["key"])
	return ""


func _good_cog(cog: Variant, jobs: Array[Dictionary]) -> bool:
	if is_instance_valid(cog) and (cog as Node).has_meta("task_cog"):
		var own := _key_of(cog as Node3D)
		return own != "" and jobs.any(func(job: Dictionary) -> bool: return String(job["part"]["key"]) == own)
	if not is_instance_valid(cog) or not (cog as Node).has_method("on_lane") or not bool((cog as Node).call("on_lane")) or not (cog as Node3D).visible:
		return false
	var node := cog as Node3D
	if _spent.has(int(node.get_meta("do_id", 0))):
		return false
	for job in jobs:
		if not bool(job["part"].get("comes", false)) and _PARTS.cog_ok(job["part"], {"code": String(node.get("cog_code")), "dept": String(node.get("dept")), "level": int(node.get("cog_level"))}):
			return true
	return false


func _show_ring(cog: Node3D) -> void:
	if cog == null:
		if _ring != null:
			_ring.visible = false
		return
	if _ring == null:
		_ring = MeshInstance3D.new()
		var hoop := TorusMesh.new()
		hoop.inner_radius = RING - 0.35
		hoop.outer_radius = RING
		hoop.rings = 64
		hoop.ring_segments = 6
		_ring.mesh = hoop
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.albedo_color = Color(1.0, 0.85, 0.2, 0.75)
		_ring.material_override = look
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
	_ring.visible = true
	_ring.global_position = cog.global_position + Vector3(0.0, 0.25, 0.0)


# A lost Toon

func _escort(here: Vector3, delta: float) -> void:
	if _lost == null:
		_find_lost(here)
		return
	if not is_instance_valid(_lost):
		_lost = null
		return
	var gap := Vector2(_lost.global_position.x - here.x, _lost.global_position.z - here.z)
	if walking.is_empty():
		_lost.set_locomotion(0.0, false, false, delta)
		if _lost_id != 0 and _still_lost().is_empty():
			_lost.queue_free()
			_lost = null
		elif _lost_id != 0 and gap.length() < _LOST_ZONE_GAP and not bool(_toon.call("battle_busy")):
			walking = {"id": _lost_id, "style": (_lost.get_meta("style") as Dictionary), "who": String(_lost.get_meta("who"))}
			_trail = [here]
			_steps = 0.0
			_speak(_JOKES.any(_WET_LINES if (_still_lost()["part"] as Dictionary).has("who") else _JOKES.LOST_LINES))
			_tell("Lead the way! Walk through the tunnel to the playground.")
		return
	# In a battle the lost Toon hides a little way off, and a Toon who goes sad has to come back.
	if _my_fight != 0:
		_lost.set_locomotion(0.0, false, false, delta)
		if (_toon.call("battle_hp") as Vector2i).x <= 0:
			walking = {}
		return
	if _trail.is_empty() or _trail.back().distance_to(here) > 0.6:
		if not _trail.is_empty():
			_steps += _trail.back().distance_to(here)
		_trail.append(here)
	var moving := false
	while _trail.size() > 1 and gap.length() > _FOLLOW_GAP and _trail[0].distance_to(_lost.global_position) < 0.7:
		_trail.pop_front()
	if gap.length() > _FOLLOW_GAP and not _trail.is_empty():
		var step := _trail[0] - _lost.global_position
		var pace := 17.0 if gap.length() < 16.0 else 26.0
		_lost.global_position = _lost.global_position.move_toward(_trail[0], pace * delta)
		if Vector2(step.x, step.z).length() > 0.05:
			_turn(_lost, rad_to_deg(atan2(-step.x, -step.z)))
		moving = true
		_lost.set_locomotion(pace, false, false, delta)
	if not moving:
		_lost.set_locomotion(0.0, false, false, delta)
	_stop_escort(here)


## Cogs step in front of the two of them, one battle after another.
func _stop_escort(here: Vector3) -> void:
	var job := _still_lost()
	if job.is_empty() or _suits == null or _asked > 0.0 or bool(_toon.call("battle_busy")):
		return
	var part: Dictionary = job["part"]
	for stop in int(part.get("stops", 0)):
		if _PARTS.beaten(job["more"], int(job["index"]), stop):
			continue
		if _steps >= _STOP_EVERY * (stop + 1):
			var fight_part := part.duplicate()
			fight_part["zone"] = _place
			_tell("The Cogs are after %s!" % _lost_name())
			_begin({"id": job["id"], "part": fight_part}, stop, _on_road(here))
		return


func _still_lost() -> Dictionary:
	for job in _tasks.open_parts(["escort"]):
		if int(job["id"]) == _lost_id:
			return job
	return {}


func _find_lost(here: Vector3) -> void:
	if (_suits != null and _suits._points.size() < 8) or _PLACES.is_building_interior(get_parent().scene_file_path):
		return
	for job in _tasks.open_parts(["escort"]):
		var id := int(job["id"])
		var zone := int(job["part"]["zone"])
		if int(walking.get("id", 0)) == id:
			_lost_id = id
			_show_lost(ToonStyle.from_dict(walking["style"]), here + Vector3(2.5, 0.0, 2.5), String(walking["who"]))
			_trail = [here]
			if _place == zone - zone % 1000:
				_arrive()
			return
		if _suits == null or _place != zone:
			continue
		var spot := _far_spot(id)
		if not spot.is_finite():
			continue
		_lost_id = id
		seed(hash("lost%d" % id))
		var style := ToonStyle.random_named("m" if id % 2 == 0 else "f")
		randomize()
		var who := ""
		if job["part"].has("who"):
			who = str(int(job["part"]["who"]))
			style = _TEAM.style(int(who))
		_show_lost(style, spot, who)
		return


func _arrive() -> void:
	walking = {}
	_lost_id = 0
	_report({"kind": "escort", "way": "home"})
	_speak(_JOKES.any(_JOKES.HOME_LINES))
	_tell("You walked %s home!" % _lost_name())
	_clear_later(_lost, 8.0)


## One of the scientists has a name to go by. Anybody else is only lost.
func _lost_name() -> String:
	var called := String((_lost.get_meta("style") as Dictionary).get("first_name", "")) if is_instance_valid(_lost) else ""
	for npc_id in _TEAM.IDS:
		if called == ToonTasks.npc_name(npc_id):
			return called
	return "the lost Toon"


## A good walk away from the tunnel to the playground.
func _far_spot(quest_id: int) -> Vector3:
	var best := Vector3.INF
	var most := -1.0
	for step in 6:
		var point := _spot(quest_id, step, 6)
		if not point.is_finite():
			continue
		var gap := INF
		for entry: Dictionary in _toon.get("_tunnels"):
			if int(entry.get("dest_zone", 0)) % 1000 == 0 and is_instance_valid(entry.get("origin")):
				gap = minf(gap, (entry["origin"] as Node3D).global_position.distance_to(point))
		if gap != INF and gap > most:
			most = gap
			best = point
	return best


## who is their key on the list of what everybody wears, or empty for a Toon nobody knows.
func _show_lost(style: ToonStyle, at: Vector3, who: String) -> void:
	_lost = ToonActor.new()
	_lost.name = "LostToon"
	add_child(_lost)
	_LOOKS.show(_lost, style, who)
	_lost.set_meta("who", who)
	_lost.set_meta("style", style.to_dict())
	_lost.global_position = at
	_turn(_lost, 0.0)
	var board := _toon.get("_nametags") as Nametags
	if board != null:
		board.add(_lost, style.display_name(), "npc")


func _turn(actor: ToonActor, heading: float) -> void:
	var wide := actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)).rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * wide)


func _speak(words: String) -> void:
	if is_instance_valid(_lost):
		_say(_lost, words, 5.0)


# The way there

## Where the compass points for this task, or nowhere when nothing of it is here.
func point_for(quest_id: int) -> Vector3:
	var visit := get_parent().get_node_or_null("CogBuilding")
	if visit != null and bool(visit.call("inside")):
		return Vector3.INF
	var trail := get_node_or_null("RangerTrail")
	if trail != null:
		var clue: Vector3 = trail.call("point_for", quest_id)
		if clue.is_finite():
			return clue
	var here: Vector3 = _toon.call("battle_point")
	var best := Vector3.INF
	for name_of: String in _stands:
		var stand: Dictionary = _stands[name_of]
		var point: Vector3 = stand["point"]
		if int(stand["job"]["id"]) == quest_id and (not best.is_finite() or point.distance_to(here) < best.distance_to(here)):
			best = point
	if best.is_finite():
		return best
	if _lost_id == quest_id and is_instance_valid(_lost) and walking.is_empty():
		return _lost.global_position
	for job in _tasks.open_parts(["escort", "joke", "treat", "boat", "mazeflower", "geyser", "building", "field", "boss"]):
		if int(job["id"]) != quest_id:
			continue
		match String(job["part"]["kind"]):
			"boat":
				var boat := get_parent().find_child("donalds_boat", true, false) as Node3D
				if boat != null:
					return boat.global_position
			"mazeflower", "geyser":
				var ride := get_parent().get_node_or_null("DaisyFlower" if job["part"]["kind"] == "mazeflower" else "AcornGeyser")
				if ride != null:
					return ride.call("place_of") as Vector3
			"boss":
				# The key bosses of Cog Nation are behind doors of their own. See deep_doors.gd.
				for keeper: Node in get_tree().get_nodes_in_group("boss_door"):
					if keeper.has_method("place_for"):
						var door: Vector3 = keeper.call("place_for", String(job["part"]["boss"]))
						if door.is_finite():
							return door
				# The boss of a facility has no shop on a street.
				var home := _BLDG.find_for_zone(int(_BOSSES.of(String(job["part"]["boss"])).get("shop", -1)))
				if home != null and home.is_inside_tree():
					return _BLDG.outside_drop(home, _BLDG.find_exterior_door(home))["point"]
			"building", "field":
				var tower := _nearest_tower(job["part"], here)
				if tower.is_finite():
					return tower
			"escort":
				if not walking.is_empty():
					for entry: Dictionary in _toon.get("_tunnels"):
						if int(entry.get("dest_zone", 0)) % 1000 == 0 and is_instance_valid(entry.get("origin")):
							return (entry["origin"] as Node3D).global_position
			"joke":
				var doors := get_parent().find_child("JokeDoors", true, false)
				var had: Array = (job["more"].get("seen", {}) as Dictionary).get(str(job["index"]), [])
				for door: Dictionary in (doors.get("_doors") if doors != null else []):
					var spot: Vector3 = door.get("point", Vector3.INF)
					if not had.has("%d:%d" % [door["zone"], door["block"]]) and spot.is_finite() and (not best.is_finite() or spot.distance_to(here) < best.distance_to(here)):
						best = spot
				return best
	for job in _tasks.simple_places():
		if int(job["id"]) == quest_id:
			return _nearest_tower(job["part"], here)
	return best
