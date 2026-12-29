class_name FactoryProps
extends Node

## The moving Sellbot Factory. Stompers, gears, barrels, lifts, the conveyor,
## crates, and goons come from SellbotLegFactorySpec. The crusher-cell floor,
## the signature and lookout camera triggers, and the spinning gear discs come
## from that same spec. Defeated cog levels are remembered here until the
## foreman falls, which is when the suit part and merits are paid out.

const _PROPS := "res://assets/cog_hq/sellbot_factory_props.json"
const _MOTION := "res://assets/cog_hq/facility_motion.json"
const _GOON := "res://assets/cog_hq/goon.glb"
const _SMALL := "res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg"
const _MED := "res://assets/cog_hq/audio/CHQ_FACT_stomper_med.ogg"
const _LARGE := "res://assets/cog_hq/audio/CHQ_FACT_stomper_large.ogg"
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _LABEL := preload("res://scenes/cog_hq/barrel_label.gd")
const _LOOK := preload("res://scenes/cog_hq/goon_look.gd")
const _ARRIVAL := preload("res://scenes/playgrounds/playground_toon.gd")
const _ELEVATOR := preload("res://scenes/cog_hq/factory_elevator.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _VERSIONS := preload("res://scenes/cog_hq/factory_versions.gd")
const _HELPERS := preload("res://scenes/cog_hq/factory_helpers.gd")
const _SLUMP := preload("res://assets/cog_hq/audio/CHQ_GOON_hunker_down.ogg")
const _WEAR := "res://assets/cog_hq/floor_wear.png"
const _STICK := 0.2
const _TURN := 0.95
## The sheets a Toon can fall in, by zone, and the room each is in.
const _PITS := {10: ["paint", "paint"], 19: ["moltenlava", "lava"]}
## Feet this far over the paint are still down in it. A jump reaches 4.5, and the
## ledges and platforms start at 5.
const _WADE := 4.9
## How long one piece of the conveyor belt is.
const _TREAD := 10.0
const _WEAR_SPAN := 6.25
const _WEAR_TEX := 6.0
const _CELL := 3.0
const _TEETH := 8.0

static var _levels: Array[Dictionary] = []

var _time := 0.0
var _leaving := false
var _hurt_until: Dictionary = {}
var _taken: Dictionary = {}
var _stompers: Array[Dictionary] = []
var _gears: Array[Dictionary] = []
var _barrels: Array[Dictionary] = []
var _lifts: Array[Dictionary] = []
var _belts: Array[Dictionary] = []
var _pits: Array[Dictionary] = []
var _crates: Array[Dictionary] = []
var _goons: Array[Dictionary] = []
var _mixers: Array[Dictionary] = []
var _views: Array[Dictionary] = []
var _grid: Node3D
var _goon_scene: PackedScene
var _look := _LOOK.new()
var _motion: Dictionary = {}
var _remote: Dictionary = {}
var _pushing: Dictionary = {}
var _crate_sent: Dictionary = {}
var _planes: Dictionary = {}
var _goon_wait := 0.0
var _beam: Shader
## The rooms a helper button has made safe.
var _safe: Dictionary[String, bool] = {}


static func remember(level: int, v2: bool = false) -> void:
	_levels.append({"level": level, "v2": v2})


## The Cogs beaten so far. The factory pays for them when the foreman falls.
static func remembered() -> Array:
	return _levels.duplicate()


static func collect() -> Array:
	var copy: Array = []
	for level in _levels:
		copy.append(level)
	_levels.clear()
	return copy


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	if host.scene_file_path.get_file() != "sellbot_factory.tscn":
		return
	if host.get_node_or_null("FactoryProps") != null:
		return
	var script := load("res://scenes/cog_hq/factory_props.gd") as GDScript
	var node := script.new() as Node
	node.name = "FactoryProps"
	host.add_child(node)


func _ready() -> void:
	process_priority = 20
	_levels.clear()
	# Everyone in the group sees the lifts and stompers in the same place.
	_time = fposmod(ToonNet.now(), 3600.0)
	var host := get_parent()
	if host == null:
		return
	var found: Dictionary = {}
	_index(host, found)
	_read(found)


func _exit_tree() -> void:
	_levels.clear()


func _physics_process(delta: float) -> void:
	if _leaving:
		return
	_time += delta
	_shared()
	var body := _body()
	var busy := _busy()
	_move_stompers(body, delta, busy)
	_move_mixers(body, delta, busy)
	_spin_gears(delta, body, busy)
	_roll_belts(delta)
	_move_lifts(body)
	if body != null and not busy:
		_ride_belts(body, delta)
		_push_crates(body, delta)
		_burn(body)
		_grab_barrels(body)
		_move_goons(body, delta)
	else:
		_move_goons(null, delta)


func _process(_delta: float) -> void:
	if _leaving or _busy():
		return
	_aim_view()


func _index(node: Node, found: Dictionary) -> void:
	var node_name := String(node.name)
	if node_name.begins_with("stomper-") or node_name.begins_with("gear-") or node_name.begins_with("healBarrel-") or node_name.begins_with("gagBarrel-") or node_name.begins_with("beanBarrel-") or node_name.begins_with("lift-") or node_name.begins_with("conveyorBelt-") or node_name.begins_with("crate-") or node_name.begins_with("goon-") or node_name.begins_with("paintMixer-") or node_name.begins_with("grid-") or node_name.begins_with("trigger-"):
		found[node_name] = node
	for child in node.get_children():
		_index(child, found)


func _read(found: Dictionary) -> void:
	if not FileAccess.file_exists(_PROPS):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PROPS))
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	_motion = _load_motion()
	var changes := _VERSIONS.changes(get_parent().get_meta("made_factory", {}))
	var switches: Dictionary = (_motion.get("factory", {}) as Dictionary).get("switches", {})
	for item in data.get("stompers", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = (item as Dictionary).merged(changes.get(int(item.get("id", 0)), {}), true)
		var root := _node(found, "stomper-%d" % int(spec.get("id", 0)))
		var head := _model(root)
		if head == null:
			continue
		var stomper_id := int(spec.get("id", 0))
		var wired: Dictionary = switches.get(str(stomper_id), {})
		var motion := int(spec.get("motion", wired.get("motion", 3)))
		_stompers.append({
			"id": stomper_id,
			"head": head,
			"rest": head.position,
			"range": float(spec.get("range", 0.0)),
			"period": maxf(float(spec.get("period", 1.0)), 0.1),
			"phase": float(spec.get("phase", 0.0)),
			"damage": int(spec.get("damage", 0)),
			"motion": motion,
			"switch": int(wired.get("switch", 0)),
			"cell": int(wired.get("cell", 0)),
			"pose": "up",
			"from": head.position.y,
			"age": 0.0,
			"last": 0.0,
			"foot": _foot(head),
			"solid": _make_solid(root),
			"voice": _stomp_voice(head, float(spec.get("range", 0.0))),
		})
	for item in data.get("gears", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = (item as Dictionary).merged(changes.get(int(item.get("id", 0)), {}), true)
		var root := _node(found, "gear-%d" % int(spec.get("id", 0)))
		var mesh := _gear_disc(root)
		if mesh == null:
			continue
		_gears.append({
			"id": int(spec.get("id", 0)),
			"mesh": mesh,
			"deg": float(spec.get("deg", 0.0)),
			"vertical": String(spec.get("orientation", "")) == "vertical",
		})
	for item in data.get("barrels", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var kind := String(spec.get("kind", ""))
		var root := _node(found, "%s-%d" % [kind, int(spec.get("id", 0))])
		if root == null:
			continue
		var track := _LABEL.track_for(int(spec.get("id", 0)), spec.get("track", 0))
		var level := int(spec.get("level", 0))
		_LABEL.dress(root, kind, track, level)
		_make_solid(root)
		_barrels.append({
			"id": int(spec.get("id", 0)),
			"root": root,
			"kind": kind,
			"grab": int(spec.get("grab", 0)),
			"track": track,
			"level": level,
		})
	for item in data.get("lifts", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var root := _node(found, "lift-%d" % int(spec.get("id", 0)))
		var mesh := _model(root)
		if mesh == null:
			continue
		var finish: Array = spec.get("end", [0.0, 0.0, 0.0])
		_make_solid(root)
		_lifts.append({
			"foot": _foot(mesh),
			"mesh": mesh,
			"rest": mesh.position,
			"rise": float(finish[2]) if finish.size() > 2 else 0.0,
			"duration": maxf(float(spec.get("duration", 1.0)), 0.1),
			"wait": maxf(float(spec.get("wait", 0.0)), 0.0),
		})
	for item in data.get("belts", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = (item as Dictionary).merged(changes.get(int(item.get("id", 0)), {}), true)
		var root := _node(found, "conveyorBelt-%d" % int(spec.get("id", 0)))
		if root == null:
			continue
		_belts.append({
			"root": root,
			"speed": float(spec.get("speed", 0.0)),
			"length": float(spec.get("length", 0.0)),
			"treads": _lay_belt(root, float(spec.get("length", 0.0))),
			"moved": 0.0,
		})
	for item in data.get("crates", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var root := _node(found, "crate-%d" % int(spec.get("id", 0)))
		if root == null:
			continue
		var solid := _make_solid(root)
		_crates.append({
			"half": _foot(root).size * 0.5,
			"solid": solid,
			"id": int(spec.get("id", 0)),
			"root": root,
			"home": root.global_position,
		})
	_goon_scene = load(_GOON) as PackedScene
	var routes: Dictionary = (_motion.get("factory", {}) as Dictionary).get("goons", {})
	for item in data.get("goons", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var root := _node(found, "goon-%d" % int(spec.get("id", 0)))
		if root == null or _goon_scene == null:
			continue
		var mesh := _goon_scene.instantiate() as Node3D
		if mesh == null:
			continue
		mesh.name = "Goon"
		root.add_child(mesh)
		# The map already gives the holder the Goon's scale.
		_LOOK.stand(mesh, true, 1.0)
		var forward := root.global_transform.basis.y
		forward.y = 0.0
		if forward.length_squared() < 0.0001:
			forward = -root.global_transform.basis.z
			forward.y = 0.0
		if forward.length_squared() < 0.0001:
			forward = Vector3.FORWARD
		forward = forward.normalized()
		var goon_id := int(spec.get("id", 0))
		var route: Dictionary = (routes.get(str(goon_id), {}) as Dictionary).merged(changes.get(goon_id, {}), true)
		var points := _points(route)
		if points.size() >= 2:
			root.position = points[0]
		_goons.append({
			"id": goon_id,
			"root": root,
			"mesh": mesh,
			"basis": root.global_transform.basis,
			"forward": forward,
			"home": forward,
			"speed": float(spec.get("speed", 4.0)),
			"reach": float(spec.get("reach", 15.0)),
			"strength": int(spec.get("strength", 1)),
			"scale": float(spec.get("scale", 1.0)),
			"fov": float(spec.get("fov", 70.0)),
			"walked": 0.0,
			"alert": false,
			"points": points,
			"index": 0,
			"wait": 0.0,
			"stun": 0.0,
			"cell": int(route.get("cell", 0)),
		})
	_take_mixers(found, changes)
	_find_pits()
	_lay_floors(found)
	_take_views(found)
	_arm_clips()


## A thing that moves gets a solid of its own, which moves along with it.
func _make_solid(root: Node) -> Array[CollisionShape3D]:
	var shapes: Array[CollisionShape3D] = []
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
			continue
		var paint := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		if paint != null and paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var shape := mesh.mesh.create_trimesh_shape()
		if shape == null:
			continue
		shape.backface_collision = true
		var collision := CollisionShape3D.new()
		collision.shape = shape
		var body := StaticBody3D.new()
		body.name = "Solid"
		body.add_child(collision)
		mesh.add_child(body)
		shapes.append(collision)
	return shapes


## The space a thing fills, measured from the thing itself but along the world's axes.
func _foot(thing: Node3D) -> AABB:
	var space := AABB()
	var first := true
	for child in [thing] + thing.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var box := (mesh.global_transform * mesh.get_aabb()).abs()
		box.position -= thing.global_position
		space = box if first else space.merge(box)
		first = false
	return space


## True when a toon stands on it.
func _stood_on(thing: Node3D, foot: AABB, body: Node3D) -> bool:
	var from := body.global_position - thing.global_position - foot.position
	return from.x > 0.0 and from.x < foot.size.x and from.z > 0.0 and from.z < foot.size.z and from.y > foot.size.y - 1.0 and from.y < foot.size.y + 3.0


## True when a stomper is over the toon, up to a toon's width past its edge.
func _is_under(head: Node3D, foot: AABB, body: Node3D, edge: float) -> bool:
	var from := body.global_position - head.global_position - foot.position
	return from.x > -edge and from.x < foot.size.x + edge and from.z > -edge and from.z < foot.size.z + edge and from.y > -6.0 and from.y < foot.size.y


func _take_away(root: Node3D) -> void:
	root.visible = false
	for child in root.find_children("Solid*", "StaticBody3D", true, false):
		child.set_meta("gone", true)
		for shape in child.get_children():
			(shape as CollisionShape3D).set_deferred("disabled", true)


## A helper button: nothing in that room can hurt a Toon again on this trip. Quiet is
## for a Toon who comes in after it was pressed.
func shut_room(ent_id: int, quiet: bool) -> void:
	var room := _HELPERS.room_of(ent_id)
	var host := get_parent()
	if room == "" or _safe.has(room) or host == null:
		return
	var made: Dictionary = host.get_meta("made_factory", {})
	var piece: Dictionary = {}
	for each: Dictionary in made.get("pieces", []):
		if String(each["id"]) == room:
			piece = each
	if piece.is_empty():
		return
	_safe[room] = true
	var own: Array = piece["zones"]
	for item in _stompers:
		_stop_item(item, item["head"], own, quiet)
	for item in _gears:
		_stop_item(item, item["mesh"], own, quiet)
	for item in _belts:
		_stop_item(item, item["root"], own, quiet)
	for item in _goons:
		if _stop_item(item, item["root"], own, quiet):
			_slump(item)
	var map := host.get_node_or_null("Geometry") as Node3D
	var the_place := map.global_transform * (piece["at"] as Transform3D)
	var still: Array[Dictionary] = []
	for item in _mixers:
		if _stop_item(item, item["model"], own, quiet):
			still.append(item)
	_line_up(still, room, the_place)
	var first: Node3D
	for zone in map.find_children("ZONE*", "Node3D", true, false):
		var number := _zone_of(zone)
		if own.has(number) and zone.name.begins_with("ZONE"):
			_HELPERS.mark_safe(zone)
			for own_room in zone.get_children():
				if own_room.has_method("shut"):
					own_room.call("shut", quiet)
			if _HELPERS.BRIDGES.has(room) and number == int(_HELPERS.BRIDGES[room]["zone"]):
				first = zone as Node3D
	if first != null:
		_HELPERS.raise_bridge(first, room, the_place, quiet)


func _stop_item(item: Dictionary, node: Variant, own: Array, quiet: bool) -> bool:
	if not is_instance_valid(node) or not own.has(_zone_of(node as Node)):
		return false
	item["off"] = true
	item["quiet"] = quiet
	return true


## The platforms go into a row under the walkway, in the order they stand now.
func _line_up(still: Array[Dictionary], room: String, the_place: Transform3D) -> void:
	if still.is_empty():
		return
	var spots := _HELPERS.pillars(room, still.size())
	var from := the_place.affine_inverse()
	still.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (from * (a["model"] as Node3D).global_position).x < (from * (b["model"] as Node3D).global_position).x)
	for index in still.size():
		still[index]["park"] = the_place * spots[index]


func _slump(item: Dictionary) -> void:
	item["fallen"] = 60.0 if bool(item["quiet"]) else 0.0
	var radar: Variant = item.get("radar")
	if is_instance_valid(radar):
		radar.visible = false
	var root: Node3D = item["root"]
	if bool(item["quiet"]):
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _SLUMP
	voice.max_distance = 60.0
	voice.unit_size = 8.0
	root.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


## A Goon that has been shut off falls over and stays down.
func _lie_down(item: Dictionary, delta: float) -> void:
	item["fallen"] = float(item["fallen"]) + delta
	_look.pose(item.get("mesh"), "collapse", float(item["fallen"]), false)


## DistributedStomperAI.reactToSwitch. MotionSwitched stays raised until its button.
func note_switch(ent_id: int, on: bool) -> void:
	for item in _stompers:
		if int(item.get("switch", 0)) != ent_id or bool(item.get("off", false)):
			continue
		var head: Node3D = item["head"]
		if head == null:
			continue
		var pose := str(item.get("pose", "up"))
		if on and (pose == "up" or pose == "rise"):
			item["from"] = head.position.y
			item["age"] = 0.0
			item["pose"] = "slam"
			var voice: AudioStreamPlayer3D = item["voice"]
			if voice != null:
				voice.play()
		elif not on and (pose == "down" or pose == "slam"):
			item["from"] = head.position.y
			item["age"] = 0.0
			item["pose"] = "rise"


func _move_stompers(body: Node3D, delta: float, busy: bool) -> void:
	for item in _stompers:
		var head: Node3D = item["head"]
		if head == null:
			continue
		if bool(item.get("off", false)):
			# The models hang upside down. Each one rests at the top of its move.
			var high := (item["rest"] as Vector3).y
			head.position.y = high if bool(item["quiet"]) else move_toward(head.position.y, high, 20.0 * delta)
			_let_out(item, head, body)
			continue
		if int(item.get("motion", 3)) == 5:
			_move_switch(item, head, body, busy)
			continue
		var period := float(item["period"])
		var t := fposmod(_time / period + float(item["phase"]), 1.0)
		var span := float(item["range"])
		var along := 0.0
		if t < _STICK:
			along = 0.0
		elif t < _TURN:
			along = (t - _STICK) / (_TURN - _STICK)
		else:
			along = 1.0 - (t - _TURN) / (1.0 - _TURN)
		var rest: Vector3 = item["rest"]
		head.position = Vector3(rest.x, rest.y + span * (1.0 - along), rest.z)
		_let_out(item, head, body)
		var last := float(item["last"])
		item["last"] = t
		var slammed := last < _TURN and t >= _TURN
		if not slammed:
			continue
		var voice: AudioStreamPlayer3D = item["voice"]
		if voice != null:
			voice.play()
		_crush_goons(head.global_position)
		if busy or body == null:
			continue
		if _is_under(head, item["foot"], body, 0.5):
			_hurt(int(item["damage"]), "stomp-%s" % item["id"])


## MotionSwitched: waiting pose is the unshifted head, and the slam runs to -range.
func _move_switch(item: Dictionary, head: Node3D, body: Node3D, busy: bool) -> void:
	var rest: Vector3 = item["rest"]
	var up := rest.y
	var down := rest.y - float(item["range"])
	var pose := str(item.get("pose", "up"))
	var age := float(item.get("age", 0.0)) + get_physics_process_delta_time()
	item["age"] = age
	var y := up
	var arrived := false
	if pose == "slam":
		var along := clampf(age / 0.35, 0.0, 1.0)
		y = lerpf(float(item["from"]), down, along)
		arrived = along >= 1.0
		if arrived:
			item["pose"] = "down"
	elif pose == "rise":
		var along := clampf(age / 0.5, 0.0, 1.0)
		y = lerpf(float(item["from"]), up, along)
		if along >= 1.0:
			item["pose"] = "up"
	elif pose == "down":
		y = down
	head.position = Vector3(rest.x, y, rest.z)
	_let_out(item, head, body)
	if not arrived:
		return
	_crush_cell(item, head)
	if not busy and body != null and _is_under(head, item["foot"], body, 0.5):
		_hurt(int(item["damage"]), "stomp-%s" % item["id"])


## A stomper that comes down on a toon lets it walk out instead of trapping it.
func _let_out(item: Dictionary, head: Node3D, body: Node3D) -> void:
	if body == null:
		return
	var free := _is_under(head, item["foot"], body, 0.9)
	if free == bool(item.get("free", false)):
		return
	item["free"] = free
	for shape: CollisionShape3D in item["solid"]:
		shape.disabled = free


func _crush_under(head: Node3D) -> void:
	var flat := Vector2(head.global_position.x, head.global_position.z)
	var kept: Array[Dictionary] = []
	for item in _goons:
		var root: Node3D = item["root"]
		if root != null and is_instance_valid(root):
			var at := root.global_position
			if Vector2(at.x, at.z).distance_to(flat) <= 3.6:
				root.queue_free()
				continue
		kept.append(item)
	_goons = kept


## CrusherCellAI.doCrush. A switched stomper crushes the goon registered to its
## cell, and only while that goon is standing on the cell.
func _crush_cell(item: Dictionary, head: Node3D) -> void:
	var cell := int(item.get("cell", 0))
	var row := _cell_row(cell)
	var col := _cell_col(cell)
	if cell == 0 or row < 0 or _grid == null:
		_crush_under(head)
		return
	var kept: Array[Dictionary] = []
	for goon in _goons:
		var root: Node3D = goon["root"]
		if root == null or not is_instance_valid(root):
			continue
		if int(goon.get("cell", 0)) == cell and _stands_on(root, row, col):
			_flatten(root)
			continue
		kept.append(goon)
	_goons = kept


func _stands_on(root: Node3D, row: int, col: int) -> bool:
	var local := _grid.to_local(root.global_position)
	var at_row := int(floor(local.y / _CELL))
	var at_col := int(floor(local.x / _CELL))
	return row >= at_row and row <= at_row + 1 and col >= at_col and col <= at_col + 1


func _flatten(root: Node3D) -> void:
	root.scale = Vector3(root.scale.x * 1.2, root.scale.y * 1.2, root.scale.z * 0.2)
	var tree := get_tree()
	if tree == null:
		root.queue_free()
		return
	tree.create_timer(5.0).timeout.connect(_drop_goon.bind(root))


func _drop_goon(root: Node3D) -> void:
	if is_instance_valid(root):
		root.queue_free()


func _cell_row(cell: int) -> int:
	if cell == 20024 or cell == 20026 or cell == 20027 or cell == 20028:
		return 14
	return -1


func _cell_col(cell: int) -> int:
	if cell == 20024:
		return 1
	if cell == 20026:
		return 10
	if cell == 20027:
		return 21
	if cell == 20028:
		return 28
	return -1


## DistributedGrid.loadModel. FloorWear is one stretched card, tinted and lifted
## just off the floor. The long side follows the longer grid axis.
func _lay_floors(found: Dictionary) -> void:
	_grid = _node(found, "grid-20025")
	_lay_floor(found, "grid-20025", 30, 16)
	_lay_floor(found, "grid-20080", 2, 5)
	_lay_floor(found, "grid-20090", 2, 9)


func _lay_floor(found: Dictionary, node_name: String, cols: int, rows: int) -> void:
	var grid := _node(found, node_name)
	if grid == null or grid.get_node_or_null("FloorWear") != null:
		return
	var long := cols
	var short := rows
	var heading := 0.0
	if cols < rows:
		long = rows
		short = cols
		heading = 90.0
	var factor := _CELL / _WEAR_TEX
	var wear := MeshInstance3D.new()
	wear.name = "FloorWear"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Z
	quad.size = Vector2(_WEAR_SPAN * factor * float(long), _WEAR_SPAN * factor * float(short))
	wear.mesh = quad
	wear.position = Vector3(_CELL * float(cols) * 0.5, _CELL * float(rows) * 0.5, 0.025)
	wear.rotation.z = deg_to_rad(heading)
	var mat := StandardMaterial3D.new()
	var texture := load(_WEAR) as Texture2D
	if texture != null:
		mat.albedo_texture = texture
	mat.albedo_color = Color(0.588, 0.588, 0.459, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wear.material_override = mat
	grid.add_child(wear)


## FactoryCameraViews. Entering the volume switches to that camera. Leaving it
## lets the usual follow camera, which already ran this frame, stand.
func _take_views(found: Dictionary) -> void:
	_keep_view(found, "trigger-20050", Vector3(0.0, -14.8419799805, 13.212685585), Vector3(0.0, -13.9563484192, 12.749215126))
	_keep_view(found, "trigger-20057", Vector3(0.0, -17.7, 28.8), Vector3(0.0, 10.0, 0.0))


func _keep_view(found: Dictionary, node_name: String, cam: Vector3, look: Vector3) -> void:
	var trigger := _node(found, node_name)
	if trigger == null:
		return
	_views.append({"trigger": trigger, "cam": cam, "look": look})


func _aim_view() -> void:
	var body := _body()
	if body == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var actor := _actor(body)
	for item in _views:
		var trigger: Node3D = item["trigger"]
		if trigger == null or not is_instance_valid(trigger):
			continue
		var radius := trigger.global_transform.basis.x.length()
		if body.global_position.distance_to(trigger.global_position) > radius:
			continue
		var basis := actor.global_transform.basis
		var right := basis.x
		var forward := basis.y
		var up := basis.z
		if right.length_squared() < 0.0001 or forward.length_squared() < 0.0001:
			return
		right = right.normalized()
		forward = forward.normalized()
		up = up.normalized() if up.length_squared() > 0.0001 else Vector3.UP
		var cam: Vector3 = item["cam"]
		var look: Vector3 = item["look"]
		var at := actor.global_position
		camera.global_position = at + right * cam.x + forward * cam.y + up * cam.z
		var focus := at + right * look.x + forward * look.y + up * look.z
		if camera.global_position.distance_squared_to(focus) > 0.04:
			camera.look_at(focus, Vector3.UP)
		return


func _actor(body: Node3D) -> Node3D:
	for child in body.get_children():
		if child is CollisionShape3D:
			continue
		if child is Node3D:
			return child
	return body


func _spin_gears(delta: float, body: Node3D, busy: bool) -> void:
	for item in _gears:
		var mesh: Node3D = item["mesh"]
		if mesh == null:
			continue
		if bool(item.get("off", false)):
			_park_gear(item, mesh, delta)
			continue
		# GearEntity spins the disc's heading. On these nodes that axis is local Z.
		mesh.rotate_object_local(Vector3(0.0, 0.0, 1.0), deg_to_rad(float(item["deg"])) * delta)
		if busy or body == null or not bool(item["vertical"]):
			continue
		if body.global_position.distance_to(mesh.global_position) <= 1.8:
			_hurt(3, "gear-%s" % item["id"])


## A gear that is shut off turns on until a gap between two teeth is at the bottom.
func _park_gear(item: Dictionary, mesh: Node3D, delta: float) -> void:
	var down := mesh.global_transform.basis.inverse() * Vector3.DOWN
	var tooth := TAU / _TEETH
	var left := wrapf(atan2(down.y, down.x) - tooth * 0.5, -tooth * 0.5, tooth * 0.5)
	var most := absf(left) if bool(item["quiet"]) else deg_to_rad(30.0) * delta
	mesh.rotate_object_local(Vector3(0.0, 0.0, 1.0), clampf(left, -most, most))


func _move_lifts(body: Node3D) -> void:
	for item in _lifts:
		var mesh: Node3D = item["mesh"]
		if mesh == null:
			continue
		var duration := float(item["duration"])
		var wait := float(item["wait"])
		var span := duration + wait
		var t := fposmod(_time, span * 2.0)
		var along := 0.0
		if t < wait:
			along = 0.0
		elif t < span:
			along = (t - wait) / duration
		elif t < span + wait:
			along = 1.0
		else:
			along = 1.0 - (t - span - wait) / duration
		var rest: Vector3 = item["rest"]
		var before := mesh.global_position
		var stood := body != null and _stood_on(mesh, item["foot"], body)
		mesh.position = rest + Vector3(0.0, 0.0, float(item["rise"]) * along)
		if stood:
			body.global_position += mesh.global_position - before


## The paint is see-through, so the map gave it no floor. A Toon who missed a jump fell
## out of the Factory. Now the stairs at the way in lead back out, as in a Mint.
func _find_pits() -> void:
	var map := get_parent().get_node_or_null("Geometry")
	if map == null:
		return
	for child in map.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var zone := _zone_of(mesh)
		if not _PITS.has(zone) or String(mesh.name) != String(_PITS[zone][0]) or mesh.mesh == null:
			continue
		var space := (mesh.global_transform * mesh.get_aabb()).abs()
		_pits.append({"room": String(_PITS[zone][1]), "space": space})
		if String(mesh.name) != "paint":
			continue
		var shape := BoxShape3D.new()
		shape.size = Vector3(space.size.x, 2.0, space.size.z)
		var solid := CollisionShape3D.new()
		solid.shape = shape
		var floor_body := StaticBody3D.new()
		floor_body.name = "PaintFloor"
		floor_body.add_child(solid)
		add_child(floor_body)
		floor_body.global_position = Vector3(space.get_center().x, space.end.y - 1.0, space.get_center().z)


## Lava and paint cost the same as in a Mint, and as often. Once the room's button is
## down they cost nothing.
func _burn(body: CharacterBody3D) -> void:
	var feet := body.global_position
	for pit in _pits:
		var space: AABB = pit["space"]
		if _safe.has(pit["room"]) or feet.y < space.end.y - 0.4 or feet.y > space.end.y + 1.25:
			continue
		if feet.x < space.position.x or feet.x > space.end.x or feet.z < space.position.z or feet.z > space.end.z:
			continue
		_hurt(8, "ouch", 4.0, true)


func _shout() -> void:
	for child in _body().get_children():
		if child is ToonActor:
			ToonSpeech.speak(child, "!")
			return


## The map holds one tread, at the start of the belt. The rest of the belt is copies
## of it in a row, over one long floor.
func _lay_belt(root: Node3D, length: float) -> Array[Node3D]:
	var treads: Array[Node3D] = []
	var tread := _model(root)
	if tread == null or length <= 0.0:
		return treads
	treads.append(tread)
	var count := maxi(roundi(length / _TREAD), 1)
	for index in count - 1:
		var copy := tread.duplicate() as Node3D
		root.add_child(copy)
		treads.append(copy)
	for index in count:
		treads[index].position.y = length * index / count
	var top := 0.0
	for child in tread.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		top = maxf(top, (root.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()).abs().end.z)
	var shape := BoxShape3D.new()
	shape.size = Vector3(_TREAD, length + _TREAD, 1.0)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	var body := StaticBody3D.new()
	body.name = "BeltSolid"
	body.position = Vector3(0.0, length * 0.5, top - 0.5)
	body.add_child(solid)
	root.add_child(body)
	return treads


## Each tread goes back to the start under the crates at the ends.
func _roll_belts(delta: float) -> void:
	for item in _belts:
		var treads: Array[Node3D] = item["treads"]
		if treads.is_empty() or bool(item.get("off", false)):
			continue
		var length := float(item["length"])
		item["moved"] = fposmod(float(item["moved"]) + float(item["speed"]) * delta, length)
		for index in treads.size():
			if is_instance_valid(treads[index]):
				treads[index].position.y = fposmod(float(item["moved"]) + length * index / treads.size(), length)


func _ride_belts(body: CharacterBody3D, delta: float) -> void:
	for item in _belts:
		var root: Node3D = item["root"]
		if root == null or bool(item.get("off", false)):
			continue
		var local := root.to_local(body.global_position)
		if not body.is_on_floor() or absf(local.x) > _TREAD * 0.5 or local.y < 0.0 or local.y > float(item["length"]) or absf(local.z) > 1.5:
			continue
		var dir := root.global_transform.basis.y
		dir.y = 0.0
		if dir.length_squared() < 0.0001:
			continue
		body.global_position += dir.normalized() * float(item["speed"]) * delta


func _push_crates(body: CharacterBody3D, delta: float) -> void:
	for item in _crates:
		var root: Node3D = item["root"]
		if root == null:
			continue
		var ent := int(item.get("id", 0))
		var home: Vector3 = item["home"]
		# Walking into one side pushes it straight away from the toon.
		var away := body.global_position - root.global_position
		var half: Vector3 = item["half"]
		if not body.is_on_wall() or away.y > half.y * 1.5 or away.y < -2.0:
			continue
		var side := Vector3.ZERO
		if absf(away.x) < half.x + 1.5 and absf(away.z) < half.z:
			side = Vector3(signf(away.x), 0.0, 0.0)
		elif absf(away.z) < half.z + 1.5 and absf(away.x) < half.x:
			side = Vector3(0.0, 0.0, signf(away.z))
		if side == Vector3.ZERO or body.get_wall_normal().dot(side) < 0.7 or _blocked(item, -side):
			continue
		var step := -side * 2.5 * delta
		var next := root.global_position + step
		next.y = root.global_position.y
		var moved := next - home
		moved.y = 0.0
		if moved.length() > 8.0:
			continue
		root.global_position = next
		_pushing[ent] = _time
		if _time - float(_crate_sent.get(ent, -10.0)) < 0.15:
			continue
		_crate_sent[ent] = _time
		ToonNet.factory_act("crate", {
			"id": ent,
			"x": next.x,
			"y": next.y,
			"z": next.z,
			"district": ToonNet.district_id(),
		})


func _blocked(item: Dictionary, way: Vector3) -> bool:
	var root: Node3D = item["root"]
	var half: Vector3 = item["half"]
	var from := root.global_position + Vector3.UP * half.y
	var query := PhysicsRayQueryParameters3D.create(from, from + way * (absf(way.dot(half)) + 0.3), 1)
	for shape: CollisionShape3D in item["solid"]:
		query.exclude += [(shape.get_parent() as CollisionObject3D).get_rid()]
	return not _body().get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _grab_barrels(body: CharacterBody3D) -> void:
	for item in _barrels:
		var root: Node3D = item["root"]
		if root == null or not root.visible:
			continue
		var key := int(item["id"])
		if bool(_taken.get(key, false)):
			continue
		var near := body.global_position - root.global_position
		if Vector2(near.x, near.z).length() > 4.0 or absf(near.y) > 4.0:
			continue
		var kind := String(item["kind"])
		var grab := int(item["grab"])
		if kind == "healBarrel":
			var toon := _toon()
			if toon == null or not toon.has_method("battle_loadout"):
				continue
			var loadout := toon.call("battle_loadout") as ToonLoadout
			if loadout == null:
				continue
			loadout.set_hp(mini(loadout.hp + grab, loadout.max_hp), loadout.max_hp)
			loadout.save()
		elif kind == "beanBarrel":
			_BEANS.add_beans(grab * int(_HOLIDAYS.bean_scale("barrel")))
		elif kind == "gagBarrel":
			# The copy the Toon is using. Gags put in another one would be lost.
			var loadout := ToonLoadout.in_play()
			if loadout == null:
				continue
			var got := 0
			for _n in grab:
				if loadout.purchase(int(item["track"]), int(item["level"])) <= 0:
					break
				got += 1
			if got <= 0:
				continue
		else:
			continue
		_taken[key] = true
		_take_away(root)
		ToonNet.factory_act("barrel", {"id": key, "district": ToonNet.district_id()})


func _move_goons(body: Node3D, delta: float) -> void:
	if not _driving():
		_show_remote_goons(body, delta)
		return
	for item in _goons:
		var root: Node3D = item["root"]
		if root == null or not is_instance_valid(root):
			continue
		if bool(item.get("off", false)):
			_lie_down(item, delta)
			continue
		var route: PackedVector3Array = item.get("points", PackedVector3Array())
		if route.size() >= 2:
			_walk_path(item, root, body, delta, route)
			continue
		if _stunned(item, root, body, delta):
			continue
		var home: Vector3 = item["home"]
		var face := home
		var speed := float(item["speed"])
		if body != null:
			var toward := body.global_position - root.global_position
			toward.y = 0.0
			var dist := toward.length()
			var reach := float(item["reach"])
			if dist > 0.05:
				var look := toward.normalized()
				var cone := cos(deg_to_rad(float(item["fov"]) * 0.5))
				var seen := dist <= reach and home.dot(look) >= cone
				if bool(item["alert"]):
					seen = dist <= reach * 1.35
				item["alert"] = seen
				if seen and _clipped(item, body.global_position):
					seen = false
					item["alert"] = false
				if seen:
					face = look
					if dist <= 3.0:
						_hurt(int(item["strength"]), "goon-%s" % item["id"])
						speed = 0.0
		if speed > 0.0:
			if not bool(item["alert"]):
				var walked := float(item["walked"]) + speed * delta
				if walked > 8.0:
					walked = 0.0
					home = -home
					item["home"] = home
					face = home
				item["walked"] = walked
			var step := face * speed * delta
			root.global_position += step
		var origin: Basis = item["basis"]
		var base: Vector3 = item["forward"]
		var angle := base.signed_angle_to(face, Vector3.UP)
		root.global_transform = Transform3D(Basis(Vector3.UP, angle) * origin, root.global_position)
		if speed > 0.0:
			_step(item, delta)
	_report_goons(delta)


func _crush_goons(where: Vector3) -> void:
	if not _driving():
		return
	var kept: Array[Dictionary] = []
	for item in _goons:
		var root: Node3D = item["root"]
		if root != null and is_instance_valid(root) and root.global_position.distance_to(where) <= 3.5:
			ToonNet.factory_act("goon", {"id": int(item.get("id", 0)), "district": ToonNet.district_id()})
			root.queue_free()
			continue
		kept.append(item)
	_goons = kept


func _shared() -> void:
	var trip := int(_ELEVATOR.trip_id)
	if trip <= 0:
		return
	var snap := ToonNet.latest("factory:%d" % trip)
	for id in snap.get("barrels", []):
		_taken[int(id)] = true
	for item in _barrels:
		if not bool(_taken.get(int(item.get("id", 0)), false)):
			continue
		var barrel: Node3D = item.get("root")
		if barrel != null and barrel.visible:
			_take_away(barrel)
	_apply_crates(snap)
	var dead := {}
	for id in snap.get("dead", []):
		dead[int(id)] = true
	var kept: Array[Dictionary] = []
	for item in _goons:
		if bool(dead.get(int(item.get("id", 0)), false)):
			var gone: Node3D = item.get("root")
			if gone != null and is_instance_valid(gone):
				gone.queue_free()
			continue
		kept.append(item)
	_goons = kept
	_remote.clear()
	for row in snap.get("goons", []):
		if row is Dictionary:
			_remote[int((row as Dictionary).get("id", 0))] = row


func _apply_crates(snap: Dictionary) -> void:
	var crates: Dictionary = snap.get("crates", {})
	for item in _crates:
		var ent := int(item.get("id", 0))
		if _time - float(_pushing.get(ent, -10.0)) < 0.35:
			continue
		var row: Variant = crates.get(str(ent), [])
		if not (row is Array) or (row as Array).size() < 3:
			continue
		var spot: Array = row
		var root: Node3D = item.get("root")
		if root == null:
			continue
		root.global_position = Vector3(float(spot[0]), float(spot[1]), float(spot[2]))


func _show_remote_goons(body: Node3D, delta: float) -> void:
	for item in _goons:
		var root: Node3D = item.get("root")
		if root == null or not is_instance_valid(root):
			continue
		if bool(item.get("off", false)):
			_lie_down(item, delta)
			continue
		var row: Dictionary = _remote.get(int(item.get("id", 0)), {})
		if not row.is_empty():
			root.global_position = Vector3(float(row.get("x", 0.0)), float(row.get("y", 0.0)), float(row.get("z", 0.0)))
			root.rotation = Vector3(float(row.get("rx", 0.0)), float(row.get("ry", 0.0)), float(row.get("rz", 0.0)))
			_step(item, delta)
		_zap(item, root, body)


func _report_goons(delta: float) -> void:
	_goon_wait -= delta
	if _goon_wait > 0.0 or int(_ELEVATOR.trip_id) <= 0:
		return
	_goon_wait = 0.25
	var rows: Array = []
	for item in _goons:
		var root: Node3D = item.get("root")
		if root == null or not is_instance_valid(root):
			continue
		var at := root.global_position
		var rot := root.rotation
		rows.append({
			"id": int(item.get("id", 0)),
			"x": at.x,
			"y": at.y,
			"z": at.z,
			"rx": rot.x,
			"ry": rot.y,
			"rz": rot.z,
		})
	ToonNet.factory_act("goons", {"rows": rows, "district": ToonNet.district_id()})


func _driving() -> bool:
	var trip := int(_ELEVATOR.trip_id)
	if trip <= 0:
		return true
	var peers: Array = ToonNet.latest("factory:%d" % trip).get("peers", [])
	if peers.is_empty():
		return true
	var low := ToonNet.peer_id()
	for id in peers:
		var who := int(id)
		if who > 0 and who < low:
			low = who
	return ToonNet.peer_id() == low


func _arm_clips() -> void:
	var host := get_parent()
	if host == null:
		return
	_gather_planes(host)
	for item in _goons:
		var root: Node3D = item.get("root")
		if root == null:
			continue
		var found: Array = _planes.get(_zone_of(root), [])
		item["planes"] = found
		_arm_radar(item, found)


func _gather_planes(node: Node) -> void:
	var node_name := str(node.name)
	if node_name.begins_with("goonClipPlane-") and node is Node3D:
		var body := node as Node3D
		var normal := body.global_transform.basis.x
		if normal.length_squared() > 0.0001:
			normal = normal.normalized()
		var origin := body.global_position
		var plane := Vector4(normal.x, normal.y, normal.z, normal.dot(origin))
		var zone := _zone_of(body)
		if not _planes.has(zone):
			_planes[zone] = []
		(_planes[zone] as Array).append(plane)
	for child in node.get_children():
		_gather_planes(child)


func _zone_of(node: Node) -> int:
	var here := node
	while here != null:
		var node_name := str(here.name)
		var prefix := ""
		if node_name.begins_with("ZONE"):
			prefix = "ZONE"
		elif node_name.begins_with("zone"):
			prefix = "zone"
		if prefix != "":
			var digits := ""
			var index := prefix.length()
			while index < node_name.length():
				var letter := node_name.substr(index, 1)
				if letter < "0" or letter > "9":
					break
				digits += letter
				index += 1
			if not digits.is_empty():
				return digits.to_int()
		here = here.get_parent()
	return -1


func _arm_radar(item: Dictionary, planes: Array) -> void:
	var root: Node3D = item.get("root")
	if root == null:
		return
	var reach := maxf(float(item.get("reach", 15.0)), 1.0)
	var mesh := CylinderMesh.new()
	mesh.top_radius = tan(deg_to_rad(float(item.get("fov", 70.0)) * 0.5)) * reach
	mesh.bottom_radius = 0.2
	mesh.height = reach
	var shown := MeshInstance3D.new()
	shown.name = "Radar"
	shown.mesh = mesh
	# The holder is scaled, and the beam is as long as the Goon can see.
	var grown := maxf(root.scale.x, 0.01)
	shown.scale = Vector3.ONE / grown
	shown.position = Vector3(0.0, reach * 0.5 / grown, 0.6)
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _beam_shader()
	mat.set_shader_parameter("planes", mini(planes.size(), 2))
	if not planes.is_empty():
		mat.set_shader_parameter("plane_a", planes[0])
	if planes.size() > 1:
		mat.set_shader_parameter("plane_b", planes[1])
	shown.material_override = mat
	root.add_child(shown)
	item["radar"] = shown


func _beam_shader() -> Shader:
	if _beam != null:
		return _beam
	_beam = Shader.new()
	_beam.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, cull_disabled;\nuniform vec4 plane_a = vec4(0.0);\nuniform vec4 plane_b = vec4(0.0);\nuniform int planes = 0;\nvoid fragment() {\n\tvec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\tif (planes > 0 && dot(plane_a.xyz, world) > plane_a.w) {\n\t\tdiscard;\n\t}\n\tif (planes > 1 && dot(plane_b.xyz, world) > plane_b.w) {\n\t\tdiscard;\n\t}\n\tALBEDO = vec3(1.0);\n\tALPHA = 0.2;\n}\n"
	return _beam


func _clipped(item: Dictionary, point: Vector3) -> bool:
	for plane in item.get("planes", []):
		if not (plane is Vector4):
			continue
		var cut: Vector4 = plane
		if Vector3(cut.x, cut.y, cut.z).dot(point) > cut.w + 0.15:
			return true
	return false


func _hurt(amount: int, key: String, wait: float = 1.0, shout: bool = false) -> void:
	if amount <= 0 or _leaving:
		return
	# The harder Factories hurt more.
	amount = maxi(amount, _ELEVATOR.MAKER.HARM[_ELEVATOR.kind()])
	if _hurt_until.has(key) and float(_hurt_until[key]) > _time:
		return
	_hurt_until[key] = _time + wait
	var toon := _toon()
	if toon == null or not toon.has_method("battle_loadout"):
		return
	var loadout := toon.call("battle_loadout") as ToonLoadout
	if loadout == null or loadout.hp <= 0:
		return
	var left := maxi(loadout.hp - amount, 0)
	loadout.set_hp(left, loadout.max_hp)
	loadout.save()
	if shout:
		_shout()
	if left > 0:
		return
	_leaving = true
	var tasks := ToonTasks.for_selected()
	var the_place := get_tree().current_scene
	var hood := 0 if the_place == null else _PLACES.sad_home(the_place.scene_file_path, 0)
	if hood == 0 and tasks != null:
		hood = tasks.playground_hood()
	if hood == 0:
		hood = _PLACES.TTC
	_ARRIVAL.went_sad = true
	_ARRIVAL.teleport_in = true
	_ARRIVAL.portal_in = true
	ToonLoading.change_to(_PLACES.scene_for(hood))


func _stomp_voice(head: Node3D, span: float) -> AudioStreamPlayer3D:
	var path := _SMALL
	if span >= 20.0:
		path = _LARGE
	elif span >= 12.0:
		path = _MED
	var stream := load(path) as AudioStream
	if stream == null:
		return null
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.max_distance = 45.0
	voice.unit_size = 8.0
	head.add_child(voice)
	return voice


func _walk_path(item: Dictionary, root: Node3D, body: Node3D, delta: float, points: PackedVector3Array) -> void:
	if _stunned(item, root, body, delta):
		return
	var index := int(item.get("index", 0))
	var wait := float(item.get("wait", 0.0))
	if wait > 0.0:
		item["wait"] = wait - delta
	else:
		var nxt := (index + 1) % points.size()
		var goal := points[nxt]
		var step := goal - root.position
		var dist := step.length()
		var speed := float(item["speed"])
		if dist <= speed * delta + 0.05:
			root.position = goal
			item["index"] = nxt
			item["wait"] = 3.0
			var after := points[(nxt + 1) % points.size()]
			_face_local(root, after - goal)
		elif dist > 0.001:
			root.position += step * (speed * delta / dist)
			_face_local(root, step)
	# enterWalk keeps loop('walk') while the path pauses at a point.
	_step(item, delta)
	_zap(item, root, body)


func _step(item: Dictionary, delta: float) -> void:
	_look.walk(item.get("mesh"), float(item["speed"]), float(item["scale"]), delta)


func _stunned(item: Dictionary, root: Node3D, body: Node3D, delta: float) -> bool:
	item["stun"] = maxf(float(item.get("stun", 0.0)) - delta, 0.0)
	if body != null and _head_hit(root, body, float(item.get("scale", 1.0))):
		item["stun"] = 4.0
	var radar: Variant = item.get("radar")
	if is_instance_valid(radar):
		radar.visible = float(item["stun"]) <= 0.0
	return float(item["stun"]) > 0.0


func _head_hit(root: Node3D, body: Node3D, scale: float) -> bool:
	var crown := root.global_position + Vector3.UP * (1.8 * maxf(scale, 0.5))
	return body.global_position.distance_to(crown) < 1.3


func _face_local(root: Node3D, step: Vector3) -> void:
	if Vector2(step.x, step.y).length_squared() < 0.001:
		return
	root.rotation = Vector3(0.0, 0.0, atan2(-step.x, step.y))


func _zap(item: Dictionary, root: Node3D, body: Node3D) -> void:
	if body == null:
		return
	var toward := body.global_position - root.global_position
	toward.y = 0.0
	var dist := toward.length()
	if dist > 3.0 or dist < 0.05 or dist > float(item["reach"]):
		return
	var forward := root.global_transform.basis.y
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		return
	if forward.normalized().dot(toward.normalized()) < cos(deg_to_rad(float(item["fov"]) * 0.5)):
		return
	if _clipped(item, body.global_position):
		return
	_hurt(int(item["strength"]), "goon-%s" % item["id"])


func _take_mixers(found: Dictionary, changes: Dictionary[int, Dictionary]) -> void:
	var rows: Variant = (_motion.get("factory", {}) as Dictionary).get("mixers", [])
	if not (rows is Array):
		return
	for item in rows:
		if not (item is Dictionary):
			continue
		var spec: Dictionary = (item as Dictionary).merged(changes.get(int(item.get("id", 0)), {}), true)
		var holder := _node(found, "paintMixer-%d" % int(spec.get("id", 0)))
		if holder == null:
			continue
		var model := _model(holder)
		if model == null:
			model = holder
		var offset: Array = spec.get("offset", [])
		var shift := Vector3.ZERO
		if offset.size() >= 3:
			shift = Vector3(float(offset[0]), float(offset[1]), float(offset[2]))
		_mixers.append({
			"model": model,
			"foot": _foot(model),
			"solid": _make_solid(holder),
			"rest": model.position,
			"offset": shift,
			"period": maxf(float(spec.get("period", 8.0)), 0.1),
			"phase": float(spec.get("phase", 0.0)),
			"wait": clampf(float(spec.get("wait", 0.1)), 0.0, 0.9),
		})


func _move_mixers(body: Node3D, delta: float, busy: bool) -> void:
	for item in _mixers:
		var model: Node3D = item["model"]
		if model == null:
			continue
		var before := model.global_position
		var stood := false
		if body != null and not busy:
			var local := model.to_local(body.global_position)
			stood = absf(local.x) < 8.0 and absf(local.y) < 8.0 and local.z > -1.0 and local.z < 8.0
		var along := _platform_along(float(item["period"]), float(item["phase"]), float(item["wait"]))
		var rest: Vector3 = item["rest"]
		var offset: Vector3 = item["offset"]
		if bool(item.get("off", false)):
			var park: Vector3 = item["park"]
			model.global_position = park if bool(item["quiet"]) else before.move_toward(park, 9.0 * delta)
		else:
			model.position = rest + offset * along
		if stood:
			body.global_position += model.global_position - before
		_wade_out(item, model, body)


## A platform goes past a Toon who is down in the paint. A solid one would shut them in.
func _wade_out(item: Dictionary, model: Node3D, body: Node3D) -> void:
	if body == null:
		return
	var free := _is_under(model, item["foot"], body, 0.9) and _pits.any(func(pit: Dictionary) -> bool:
		return pit["room"] == "paint" and body.global_position.y < (pit["space"] as AABB).end.y + _WADE)
	if free == bool(item.get("free", false)):
		return
	item["free"] = free
	for shape: CollisionShape3D in item["solid"]:
		shape.disabled = free


func _platform_along(period: float, phase: float, wait: float) -> float:
	var t := fposmod(_time / period + phase, 1.0)
	var move := maxf((1.0 - wait) * 0.5, 0.01)
	if t < wait * 0.5:
		return 0.0
	if t < wait * 0.5 + move:
		return _ease((t - wait * 0.5) / move)
	if t < wait + move:
		return 1.0
	return 1.0 - _ease((t - wait - move) / move)


func _ease(along: float) -> float:
	var x := clampf(along, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


func _points(route: Dictionary) -> PackedVector3Array:
	var points := PackedVector3Array()
	var scale := float(route.get("scale", 1.0))
	var raw: Variant = route.get("points", [])
	if raw is Array:
		for item in raw:
			if item is Array and (item as Array).size() >= 3:
				var row: Array = item
				points.append(Vector3(float(row[0]), float(row[1]), float(row[2])) * scale)
	return points


func _load_motion() -> Dictionary:
	if not FileAccess.file_exists(_MOTION):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_MOTION))
	if parsed is Dictionary:
		return parsed
	return {}


func _gear_disc(root: Node) -> Node3D:
	if root == null:
		return null
	# The map numbers every one after the first.
	var parents := root.find_children("gearParent*", "Node3D", true, false)
	if parents.is_empty():
		return null
	for child in parents[0].get_children():
		if child is Node3D:
			return child
	return null


func _model(root: Node) -> Node3D:
	if root == null:
		return null
	var pivot := _pivot(root)
	var host: Node = pivot if pivot != null else root
	for child in host.get_children():
		if child is Node3D:
			return child
	return null


func _pivot(node: Node) -> Node:
	if String(node.name).findn("pivot") >= 0:
		return node
	for child in node.get_children():
		var found := _pivot(child)
		if found != null:
			return found
	return null


func _node(found: Dictionary, node_name: String) -> Node3D:
	var node: Variant = found.get(node_name)
	return node as Node3D


func _body() -> CharacterBody3D:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as CharacterBody3D


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


func _busy() -> bool:
	var toon := _toon()
	if toon == null or not toon.has_method("battle_busy"):
		return false
	return bool(toon.call("battle_busy"))
