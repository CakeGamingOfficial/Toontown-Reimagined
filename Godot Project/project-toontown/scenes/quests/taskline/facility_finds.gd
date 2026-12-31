extends Node3D

## Inside a Cog facility: the things that a Cog HQ's ToonTask wants found there, and how many
## Toons are on this trip. The things are only in this Toon's own game. They lie next to where
## the Cogs were standing, because a Toon can always get there, and never by the boss.

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _WORDS := preload("res://scenes/quests/taskline/task_words.gd")
const _LINE := preload("res://scenes/quests/taskline/line_tasks.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _MONEY := preload("res://assets/gui/tutorial/gags/inventory_1dollarbill.png")
const _TREASURE := "res://assets/minigames/treasure.glb"
const _GAVEL := "res://assets/battle/props/gavel.glb"
const _FROM_COG := 5.0
const _REACH := 3.6
## The Cogs arrive a moment after the room does.
const _SETTLE := 1.5
## These stand on the floor. Everything else floats.
const _STANDS: Array[String] = ["box", "crate", "ice", "buried", "robot"]

## Where the Cogs of each floor stood, and which of those spots were used, for a Toon who comes back.
static var _known: Dictionary = {}
static var _used: Dictionary = {}
static var _trip := ""

var _toon: Node
var _tasks: ToonTasks
var _events: Node3D
var _place := 0
var _spots: Array = []
var _things: Dictionary = {}
var _look := 0.0
var _waited := 0.0


static func attach(events: Node3D, toon: Node, tasks: ToonTasks, place: int) -> void:
	_PARTS.group = 0
	if not _WORDS.FACILITIES.has(place):
		_LINE.forget()
		return
	var node := (load("res://scenes/quests/taskline/facility_finds.gd") as GDScript).new() as Node3D
	node.name = "FacilityFinds"
	node.set("_toon", toon)
	node.set("_tasks", tasks)
	node.set("_events", events)
	node.set("_place", place)
	events.add_child(node)


func _exit_tree() -> void:
	_PARTS.group = 0
	_LINE.forget()


func _process(delta: float) -> void:
	if not is_instance_valid(_toon) or not bool(_toon.get("_active")):
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_count_toons()
		_learn_spots()
		_refresh()
	_waited += delta if not _spots.is_empty() else 0.0
	_touch()


## A new trip starts with nobody sad. The level of a tough Cog follows the size of the group.
func _count_toons() -> void:
	var mine := ToonNet.latest("factory-self:%d" % ToonNet.peer_id()) if _place >= 11000 and _place < 12000 else _TRIPS.mine()
	var trip := "%d:%d" % [_place, int(mine.get("trip", 0))]
	if trip != _trip:
		_trip = trip
		_PARTS.fell = false
	var toons := int(mine.get("toons", (mine.get("riders", []) as Array).size()))
	if toons == _PARTS.group:
		return
	_PARTS.group = toons
	_LINE.forget()
	var book := get_tree().current_scene.find_child("ShtickerBook", true, false) if get_tree().current_scene != null else null
	if book != null and book.has_method("refresh_tasks"):
		book.call("refresh_tasks")


func _floor_name() -> String:
	var keeper := get_tree().current_scene.get_node_or_null("StreetSuits")
	return "%s:%d" % [str(keeper.get("street_slug")) if keeper != null else "", int(_TRIPS.here().get("floor", 0))]


func _learn_spots() -> void:
	var scene := get_tree().current_scene
	var keeper := scene.get_node_or_null("StreetSuits") if scene != null else null
	if keeper == null or not keeper.get("_spawned") is Dictionary:
		return
	var here := _floor_name()
	if not _known.has(here):
		_known[here] = {}
	var known: Dictionary = _known[here]
	var bosses: Dictionary = {}
	for row: Variant in ToonNet.latest("suits:%d:%s" % [int(keeper.get("district_id")), str(keeper.get("street_slug"))]).get("rows", []):
		if row is Dictionary and int((row.get("cog", {}) as Dictionary).get("boss", 0)) != 0:
			bosses[int(row.get("do_id", 0))] = true
	for cog_id: int in keeper.get("_spawned"):
		if known.has(cog_id) or bosses.has(cog_id):
			continue
		var entry: Variant = keeper.get("_spawned")[cog_id]
		if not is_instance_valid(entry):
			continue
		# A Factory keeps each Cog together with the path it walks.
		var actor: Variant = entry if entry is Node3D else (entry as Object).get("actor")
		if not is_instance_valid(actor) or not (actor as Node3D).is_inside_tree():
			continue
		var stand: Variant = (entry as Object).get("stand") if not (entry is Node3D) else (actor as Node3D).get_meta("stand", (actor as Node3D).global_position)
		known[cog_id] = {"at": stand if stand is Vector3 else (actor as Node3D).global_position, "room": "%s:%s" % [(actor as Node3D).get_meta("piece", 0), (actor as Node3D).get_meta("cell", 0)]}
	_spots = known.values()


func _refresh() -> void:
	if _waited < _SETTLE or bool(_toon.call("battle_busy")):
		return
	var wanted: Dictionary = {}
	for job in _tasks.open_parts(["find"]):
		var part: Dictionary = job["part"]
		if not _PARTS.place_ok(int(part["zone"]), _place):
			continue
		var out := 0
		for name_of: String in _things:
			if name_of.begins_with(String(part["key"]) + "/"):
				wanted[name_of] = true
				out += 1
		while out < int(job["left"]):
			var name_of := _put_out(part)
			if name_of == "":
				break
			wanted[name_of] = true
			out += 1
	for name_of: String in _things.keys():
		if not wanted.has(name_of):
			(_things[name_of]["node"] as Node3D).queue_free()
			_things.erase(name_of)


## A room that has nothing in it yet comes first, so they are not all in one place.
func _put_out(part: Dictionary) -> String:
	var here := _floor_name()
	if not _used.has(here):
		_used[here] = []
	var used: Array = _used[here]
	var rooms: Array = used.map(func(index: int) -> String: return String(_spots[index]["room"]) if index < _spots.size() else "")
	var open: Array[int] = []
	var fresh: Array[int] = []
	for index in _spots.size():
		if used.has(index):
			continue
		open.append(index)
		if not rooms.has(String(_spots[index]["room"])):
			fresh.append(index)
	if open.is_empty():
		# Every spot has had something. One of them gets another, away from the ones still out.
		for index in _spots.size():
			if not _things.values().any(func(out: Dictionary) -> bool: return int(out["spot"]) == index):
				open.append(index)
		if open.is_empty():
			return ""
	var from := fresh if not fresh.is_empty() else open
	var spot := from[randi() % from.size()]
	used.append(spot)
	var look := String(part.get("look", ""))
	var node := thing(look, _things.size())
	add_child(node)
	node.global_position = _beside(_spots[spot]["at"], spot)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.93, 0.6)
	glow.light_energy = 1.6
	glow.omni_range = 7.0
	glow.position.y = 2.2
	node.add_child(glow)
	var name_of := "%s/%d" % [part["key"], spot]
	_things[name_of] = {"node": node, "spot": spot, "part": part, "y": node.global_position.y, "stands": look in _STANDS}
	return name_of


## A clear place on the same floor, a few steps from the Cog and not inside the next one.
func _beside(stand: Vector3, turn: int) -> Vector3:
	var space := get_world_3d().direct_space_state
	for tries: Vector2 in [Vector2(_FROM_COG, 2.6), Vector2(_FROM_COG * 0.7, 2.6), Vector2(_FROM_COG, 0.0), Vector2(_FROM_COG * 0.6, 0.0)]:
		var far := tries.x
		for step in 8:
			var way := Vector3.FORWARD.rotated(Vector3.UP, (step + turn) * TAU / 8.0)
			var from := stand + Vector3.UP * 2.0
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * (far + 1.5), 1)).is_empty():
				continue
			var to := from + way * far
			if _spots.any(func(other: Dictionary) -> bool: return Vector2(to.x - other["at"].x, to.z - other["at"].z).length() < tries.y and absf(to.y - 2.0 - other["at"].y) < 4.0):
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(to, to + Vector3.DOWN * 3.5, 1))
			if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.8:
				return hit["position"]
	return stand


func _touch() -> void:
	if _things.is_empty() or bool(_toon.call("battle_busy")):
		return
	var here: Vector3 = _toon.call("battle_point")
	for name_of: String in _things:
		var found: Dictionary = _things[name_of]
		var node := found["node"] as Node3D
		if not bool(found["stands"]):
			node.global_position.y = float(found["y"]) + 1.7 + sin(Time.get_ticks_msec() * 0.003) * 0.25
			node.rotation.y = Time.get_ticks_msec() * 0.001
		if absf(float(found["y"]) - here.y) > 4.0 or Vector2(node.global_position.x - here.x, node.global_position.z - here.z).length() > _REACH:
			continue
		_things.erase(name_of)
		node.queue_free()
		var part: Dictionary = found["part"]
		_tasks.note_events([{"kind": "find", "key": String(part["key"]), "place": _place}] as Array[Dictionary])
		var words := _WORDS._count(1, String(part.get("item", "a clue"))).to_lower().replace("protobot", "Protobot").replace("toon ", "Toon ")
		_events.call("_tell", ("You switched off %s!" if String(part.get("look", "")) == "box" else "You found %s!") % words)
		return


# What they look like. The small shapes come from task_events.gd.

func thing(look: String, index: int = 0) -> Node3D:
	if look == "box":
		return _events.call("_hidden_thing", "box")
	var whole := Node3D.new()
	match look:
		"tools":
			var red := _coat(Color(0.86, 0.16, 0.13), 0.35)
			var steel := _coat(Color(0.75, 0.78, 0.84), 0.3)
			_block(whole, Vector3(1.7, 0.8, 0.9), red, Vector3.ZERO)
			_block(whole, Vector3(1.76, 0.12, 0.96), steel, Vector3(0.0, 0.42, 0.0))
			_block(whole, Vector3(0.1, 0.4, 0.1), steel, Vector3(-0.45, 0.65, 0.0))
			_block(whole, Vector3(0.1, 0.4, 0.1), steel, Vector3(0.45, 0.65, 0.0))
			_block(whole, Vector3(1.0, 0.12, 0.14), _coat(Color(1.0, 0.8, 0.15)), Vector3(0.0, 0.88, 0.0))
			_block(whole, Vector3(0.3, 0.3, 0.06), steel, Vector3(0.0, 0.2, 0.47))
		"crate":
			var wood := _coat(Color(0.74, 0.52, 0.29), 0.9)
			var dark := _coat(Color(0.48, 0.31, 0.15), 0.9)
			_block(whole, Vector3(2.2, 2.0, 2.0), wood, Vector3(0.0, 1.0, 0.0))
			for side: float in [-1.0, 1.0]:
				for up: float in [0.12, 1.88]:
					_block(whole, Vector3(2.32, 0.24, 0.12), dark, Vector3(0.0, up, side))
					_block(whole, Vector3(0.12, 0.24, 2.12), dark, Vector3(side * 1.1, up, 0.0))
				_words_on(whole, "THIS\nWAY UP", Vector3(0.0, 1.0, side * 1.03), 0.0 if side > 0.0 else 180.0, Color(0.6, 0.3, 0.75), Vector3(0.0, 0.0, 180.0))
		"pig":
			var pink := _coat(Color(1.0, 0.6, 0.72), 0.25)
			var deep := _coat(Color(0.93, 0.42, 0.58), 0.3)
			_ball(whole, 0.75, pink, Vector3.ZERO, Vector3(1.0, 0.9, 1.2))
			_tube(whole, 0.28, 0.32, 0.3, deep, Vector3(0.0, 0.0, 0.95), Vector3(90.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				_ball(whole, 0.09, _coat(Color(0.05, 0.04, 0.06), 0.2), Vector3(side * 0.3, 0.25, 0.75))
				_tube(whole, 0.0, 0.2, 0.35, deep, Vector3(side * 0.38, 0.7, 0.4))
				for end: float in [-0.45, 0.45]:
					_tube(whole, 0.16, 0.16, 0.35, deep, Vector3(side * 0.38, -0.68, end))
			_block(whole, Vector3(0.12, 0.06, 0.5), _coat(Color(0.3, 0.1, 0.18)), Vector3(0.0, 0.67, 0.0))
			_tube(whole, 0.26, 0.26, 0.06, _gold(), Vector3(0.0, 0.92, 0.0), Vector3(90.0, 90.0, 0.0))
		"bill":
			# Printed upside down, and in the wrong color.
			var bill := Sprite3D.new()
			bill.texture = _MONEY
			bill.pixel_size = 2.4 / maxf(_MONEY.get_width(), 1.0)
			bill.flip_v = true
			bill.modulate = Color(1.0, 0.62, 0.85)
			whole.add_child(bill)
		"gold":
			_tube(whole, 0.52, 0.78, 0.6, _gold(), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.7), 4, 45.0)
			_words_on(whole, "HA", Vector3(0.0, 0.31, 0.0), 0.0, Color(0.6, 0.38, 0.02), Vector3(-90.0, 0.0, 0.0))
		"gem":
			var tint: Color = [Color(0.95, 0.2, 0.35), Color(0.2, 0.75, 0.4), Color(0.25, 0.5, 1.0)][index % 3]
			var stone := _coat(tint, 0.05)
			stone.metallic = 0.25
			stone.emission_enabled = true
			stone.emission = tint * 0.35
			_tube(whole, 0.45, 0.8, 0.35, stone, Vector3(0.0, 0.35, 0.0), Vector3.ZERO, Vector3.ONE, 8)
			_tube(whole, 0.8, 0.0, 1.0, stone, Vector3(0.0, -0.325, 0.0), Vector3.ZERO, Vector3.ONE, 8)
		"joke":
			_block(whole, Vector3(1.3, 1.7, 0.42), _coat([Color(0.95, 0.5, 0.12), Color(0.55, 0.3, 0.85), Color(0.16, 0.62, 0.4)][index % 3], 0.5), Vector3.ZERO)
			_block(whole, Vector3(1.26, 1.6, 0.3), _coat(Color(0.99, 0.97, 0.88)), Vector3(0.05, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				_words_on(whole, "HA\nHA", Vector3(0.0, 0.0, side * 0.23), 0.0 if side > 0.0 else 180.0, Color(1.0, 0.93, 0.4))
		"evidence":
			# Whatever they took, in a bag with a number on it.
			var gags: Array = ["inventory_bikehorn", "inventory_bannana_peel", "inventory_tart"]
			var picture := load("res://assets/gui/tutorial/gags/%s.png" % gags[index % 3]) as Texture2D
			var glass := _coat(Color(0.85, 0.93, 1.0, 0.28), 0.1)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_block(whole, Vector3(1.6, 1.8, 0.4), glass, Vector3.ZERO)
			_block(whole, Vector3(1.64, 0.2, 0.44), _coat(Color(0.86, 0.2, 0.16)), Vector3(0.0, 0.92, 0.0))
			for side: float in [-1.0, 1.0]:
				var inside := Sprite3D.new()
				inside.texture = picture
				inside.pixel_size = 1.25 / maxf(picture.get_height(), 1.0)
				inside.position.z = side * 0.05
				inside.double_sided = false
				inside.rotation.y = 0.0 if side > 0.0 else PI
				whole.add_child(inside)
				_words_on(whole, "EXHIBIT %d" % (41 + index), Vector3(0.0, -0.72, side * 0.22), 0.0 if side > 0.0 else 180.0, Color(0.75, 0.12, 0.1), Vector3.ZERO, 0.0036)
		"gavel":
			_fit(whole, _GAVEL, 2.0)
		"ice":
			var ice := _coat(Color(0.62, 0.86, 1.0, 0.45), 0.08)
			ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ice.emission_enabled = true
			ice.emission = Color(0.12, 0.25, 0.35)
			_block(whole, Vector3(2.8, 2.0, 1.4), ice, Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 4.0))
			_words_on(whole, "HA HA!", Vector3(0.0, 1.0, 0.05), 0.0, Color(1.0, 0.75, 0.1), Vector3.ZERO, 0.009)
			_words_on(whole, "HA HA!", Vector3(0.0, 1.0, -0.05), 180.0, Color(1.0, 0.75, 0.1), Vector3.ZERO, 0.009)
		"blade":
			var plank := _coat(Color(0.98, 0.96, 0.9), 0.7)
			var frame := _coat(Color(0.85, 0.2, 0.17), 0.5)
			_block(whole, Vector3(0.16, 2.8, 0.16), frame, Vector3(-0.4, 0.0, 0.0), Vector3(0.0, 0.0, -14.0))
			for slat in 5:
				_block(whole, Vector3(0.95, 0.12, 0.08), frame, Vector3(0.15 + (slat - 2) * 0.12, (slat - 2) * 0.48, 0.0), Vector3(0.0, 0.0, -14.0))
			_block(whole, Vector3(0.85, 2.3, 0.05), plank, Vector3(0.15, 0.05, 0.0), Vector3(0.0, 0.0, -14.0))
		"treasure":
			_fit(whole, _TREASURE, 1.9)
		"buried":
			var post := _coat(Color(0.45, 0.29, 0.14), 0.95)
			_ball(whole, 1.3, _coat(Color(0.47, 0.32, 0.18), 1.0), Vector3(0.0, -0.1, 0.0), Vector3(1.0, 0.35, 0.8))
			_block(whole, Vector3(0.22, 1.6, 0.16), post, Vector3(0.0, 0.6, 0.0), Vector3(0.0, 0.0, 16.0))
			_block(whole, Vector3(2.3, 1.1, 0.14), _coat(Color(0.8, 0.62, 0.38), 0.9), Vector3(-0.2, 1.3, 0.1), Vector3(0.0, 0.0, 16.0))
			_words_on(whole, "PROPERTY OF\n/////////", Vector3(-0.2, 1.3, 0.19), 0.0, Color(0.25, 0.14, 0.07), Vector3(0.0, 0.0, 16.0), 0.0036)
		"cup":
			var gold := _gold()
			_block(whole, Vector3(0.9, 0.35, 0.9), _coat(Color(0.3, 0.17, 0.1), 0.5), Vector3(0.0, -0.9, 0.0))
			_tube(whole, 0.12, 0.3, 0.45, gold, Vector3(0.0, -0.5, 0.0))
			_tube(whole, 0.68, 0.2, 1.0, gold, Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3.ONE, 24)
			_tube(whole, 0.6, 0.6, 0.02, _coat(Color(0.5, 0.34, 0.05)), Vector3(0.0, 0.7, 0.0), Vector3.ZERO, Vector3.ONE, 24)
			for side: float in [-1.0, 1.0]:
				_ring(whole, 0.2, 0.3, gold, Vector3(side * 0.68, 0.3, 0.0), Vector3(90.0, 0.0, 0.0))
		"eraser":
			_block(whole, Vector3(1.9, 0.75, 0.9), _coat(Color(1.0, 0.55, 0.66), 0.8), Vector3.ZERO, Vector3(0.0, 0.0, 12.0))
			_block(whole, Vector3(0.95, 0.8, 0.95), _coat(Color(0.22, 0.45, 0.9), 0.5), Vector3.ZERO, Vector3(0.0, 0.0, 12.0))
		"corner":
			_block(whole, Vector3(1.5, 1.5, 0.05), _coat(Color(0.13, 0.33, 0.75), 0.7), Vector3.ZERO)
			var chalk := _coat(Color(0.86, 0.94, 1.0))
			for line_no in 4:
				_block(whole, Vector3(1.4, 0.025, 0.07), chalk, Vector3(0.0, -0.55 + line_no * 0.36, 0.0))
				_block(whole, Vector3(0.025, 1.4, 0.07), chalk, Vector3(-0.55 + line_no * 0.36, 0.0, 0.0))
			_ring(whole, 0.3, 0.36, chalk, Vector3(0.1, 0.05, 0.0), Vector3(90.0, 0.0, 0.0))
			# The torn edge.
			for tooth in 5:
				_block(whole, Vector3(0.28, 0.28, 0.05), _coat(Color(0.13, 0.33, 0.75), 0.7), Vector3(-0.6 + tooth * 0.3, 0.75, 0.0), Vector3(0.0, 0.0, 45.0))
		"robot":
			# Only the top half is finished. One eye works.
			var steel := _coat(Color(0.62, 0.63, 0.72), 0.3)
			steel.metallic = 0.5
			var violet := _coat(Color(0.5, 0.28, 0.75), 0.4)
			_block(whole, Vector3(1.5, 0.3, 1.2), _coat(Color(0.25, 0.24, 0.3)), Vector3(0.0, 0.15, 0.0))
			_tube(whole, 0.65, 0.45, 1.3, violet, Vector3(0.0, 0.95, 0.0), Vector3.ZERO, Vector3.ONE, 24)
			_tube(whole, 0.1, 0.1, 0.3, steel, Vector3(0.0, 1.7, 0.0))
			_block(whole, Vector3(1.0, 0.85, 0.85), steel, Vector3(0.0, 2.25, 0.0), Vector3(0.0, 0.0, 8.0))
			var lit := _coat(Color(0.75, 1.0, 0.35))
			lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_ball(whole, 0.14, lit, Vector3(-0.24, 2.3, 0.42))
			_ball(whole, 0.14, _coat(Color(0.1, 0.1, 0.12)), Vector3(0.24, 2.36, 0.42))
			_block(whole, Vector3(0.5, 0.07, 0.05), _coat(Color(0.1, 0.1, 0.12)), Vector3(0.0, 2.0, 0.44), Vector3(0.0, 0.0, 8.0))
			_tube(whole, 0.13, 0.13, 1.0, steel, Vector3(-0.8, 1.05, 0.0), Vector3(0.0, 0.0, -12.0))
			_ball(whole, 0.1, _coat(Color(0.95, 0.55, 0.2)), Vector3(0.7, 1.4, 0.0))
		"jar":
			var clear := _coat(Color(0.85, 0.96, 1.0, 0.3), 0.05)
			clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_tube(whole, 0.65, 0.65, 1.5, clear, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, 24)
			_tube(whole, 0.6, 0.6, 0.22, _coat(Color(0.86, 0.2, 0.18), 0.4), Vector3(0.0, 0.86, 0.0), Vector3.ZERO, Vector3.ONE, 24)
			var laugh := _coat(Color(1.0, 0.87, 0.25))
			laugh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_ball(whole, 0.38, laugh, Vector3(0.0, -0.1, 0.0))
			for side: float in [0.0, 180.0]:
				_words_on(whole, "HA!", Vector3(0.0, -0.1, 0.42 if side == 0.0 else -0.42), side, Color(0.75, 0.3, 0.05), Vector3.ZERO, 0.004)
		_:
			whole.queue_free()
			return _events.call("_hidden_thing", look)
	return whole


func _coat(color: Color, rough: float = 0.6) -> StandardMaterial3D:
	return _events.call("_paint", color, rough)


func _gold() -> StandardMaterial3D:
	var gold := _coat(Color(1.0, 0.76, 0.2), 0.25)
	gold.metallic = 0.45
	return gold


func _bit(whole: Node3D, mesh: PrimitiveMesh, coat: Material, at: Vector3, size := Vector3.ONE, turn := Vector3.ZERO) -> void:
	_events.call("_bit", whole, mesh, coat, at, size, turn)


func _block(whole: Node3D, size: Vector3, coat: Material, at: Vector3, turn := Vector3.ZERO) -> void:
	var box := BoxMesh.new()
	box.size = size
	_bit(whole, box, coat, at, Vector3.ONE, turn)


func _ball(whole: Node3D, wide: float, coat: Material, at: Vector3, size := Vector3.ONE) -> void:
	_bit(whole, _events.call("_round", wide, wide), coat, at, size)


func _tube(whole: Node3D, top: float, bottom: float, tall: float, coat: Material, at: Vector3, turn := Vector3.ZERO, size := Vector3.ONE, sides := 16, spin := 0.0) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = top
	tube.bottom_radius = bottom
	tube.height = tall
	tube.radial_segments = sides
	_bit(whole, tube, coat, at, size, turn + Vector3(0.0, spin, 0.0))


func _ring(whole: Node3D, inside: float, outside: float, coat: Material, at: Vector3, turn: Vector3) -> void:
	_bit(whole, _events.call("_hoop", inside, outside), coat, at, Vector3.ONE, turn)


func _words_on(whole: Node3D, words: String, at: Vector3, heading: float, ink: Color, turn := Vector3.ZERO, size := 0.005) -> void:
	_events.call("_letters", whole, words, at, heading)
	var made := whole.get_child(whole.get_child_count() - 1) as Label3D
	made.modulate = ink
	made.pixel_size = size
	made.rotation_degrees += turn


## A model that is already in the game, made this many steps tall or wide.
func _fit(whole: Node3D, path: String, size: float) -> void:
	var model := (load(path) as PackedScene).instantiate() as Node3D
	whole.add_child(model)
	var box := AABB()
	for item in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		var place := mesh.transform
		var up := mesh.get_parent()
		while up != model and up is Node3D:
			place = (up as Node3D).transform * place
			up = up.get_parent()
		var part := place * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	var scale_by := size / maxf(box.get_longest_axis_size(), 0.001)
	model.scale = Vector3.ONE * scale_by
	model.position = -box.get_center() * scale_by
