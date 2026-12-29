extends Node

## Stompers, gears, barrels, crates, belts, sinking platforms, and goons from
## the mint room specs.

## Seconds a Goon stands at each point of its route.
const _GOON_REST := 3.0
const _FLOORS := preload("res://scenes/cog_hq/mint_floor.gd")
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
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _MAKER := preload("res://scenes/cog_hq/mint_maker.gd")
const _HELP := preload("res://scenes/cog_hq/help_buttons.gd")
const _VERSIONS := preload("res://scenes/cog_hq/mint_versions.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _SLUMP := preload("res://assets/cog_hq/audio/CHQ_GOON_hunker_down.ogg")

## What the group reads when a room's helper button is pressed.
const _HELPED: Dictionary[String, String] = {
	"1": "%s shut off the stomper and the gear!",
	"3": "%s shut off the stompers!",
	"5": "%s shut off the Goons!",
	"7": "%s shut off the stomper!",
	"8": "%s stopped the gears!",
	"10": "%s cooled the lava!",
	"11": "%s shut off the stompers!",
	"13": "%s hardened the paint!",
	"14": "%s shut off the Goons!",
	"16": "%s shut off the stompers and Goons!",
}
## Crates would hide the button in these rooms, so it goes on top of them, past the
## last stomper or gear.
const _HELP_SPOTS: Dictionary[String, Vector3] = {
	"7": Vector3(0.0, 9.85, -11.6),
	"8": Vector3(0.0, 9.85, -5.6),
	"11": Vector3(1.5, 4.43, -6.0),
}
## The hot or wet floor of a room, by the name of its sheet, and what it turns into.
const _FLOOR_INKS: Dictionary[String, Color] = {
	"moltenlava": Color(0.2, 0.17, 0.17),
	"paint": Color(0.5, 0.55, 0.52),
}
## The paint rises this fast. It can be walked on level with the doorway, and is drawn a little lower.
const _FILL := 2.5
const _LIP := 0.04
## The Paint Mixer's wall runs on under its doors, higher than a Toon can step.
const _SILL_ROOM := "Mintroom13"
const _SILL_HIGH := 0.5
const _SILL_TOP := 0.75
const _SILL_LONG := 2.2
const _SILL_HALF := 6.8

## How far past a stomper's edge it still catches a Toon, and how high it reaches.
const _STOMP_EDGE := 0.5
const _STOMP_TALL := 6.0
## A sideways stomper keeps this much room between itself and a Toon.
const _SHOVE := 0.8
## The stompers beside the belt hang from it. The map left them on the ground under it.
const _BELT_ROOM := "16"
const _BELT_SIDE := Vector3(-1.63, 13.0, -13.98)
## One plate of the belt.
const _TREAD := 10.0
## Feet this close to the top of a platform are standing on it.
const _STAND := 0.4
## A Toon has until the platform is this far down to hop off it.
const _DIP := 1.5
## The crate starts under the stomper. It can be pushed up to the ledge, and never into
## a corner that nobody could push it out of.
const _CRATE_START := Vector3(-3.73, 0.0, -3.0)
const _CRATE_LOW := Vector3(-6.0, 0.0, -9.0)
const _CRATE_HIGH := Vector3(7.8, 0.0, 9.0)
const _CRATE_SPEED := 3.0
## The mark that tells the group where the crate is, before its room.
const _CRATE_MARK := "crate:"

var _time := 0.0
var _leaving := false
var _hurt_until: Dictionary = {}
var _taken: Dictionary = {}
var _stompers: Array[Dictionary] = []
var _gears: Array[Dictionary] = []
var _barrels: Array[Dictionary] = []
var _locks: Node
var _crates: Array[Dictionary] = []
var _belts: Array[Dictionary] = []
var _platforms: Array[Dictionary] = []
var _mixers: Array[Dictionary] = []
var _goons: Array[Dictionary] = []
var _look := _LOOK.new()
## The rooms a helper button has made safe.
var _safe: Dictionary[String, bool] = {}
var _filling: Array[Dictionary] = []
var _motion: Dictionary = {}
## What a second version changes, by room and then by hazard.
var _changed: Dictionary[String, Dictionary] = {}


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	if host.scene_file_path.get_file() != "cashbot_mint.tscn":
		return
	if host.get_node_or_null("MintProps") != null:
		return
	var script := load("res://scenes/cog_hq/mint_props.gd") as GDScript
	var node := script.new() as Node
	node.name = "MintProps"
	host.add_child(node)


func _ready() -> void:
	# Everyone on the floor sees the stompers fall together.
	_time = fposmod(ToonNet.now(), 3600.0)
	var host := get_parent()
	if host == null:
		return
	_read(host)
	_motion = _load_motion()
	_mixers_from(host)
	_goons_from(host)
	_lay_sills(host)
	_help_buttons(host)


func _physics_process(delta: float) -> void:
	if _leaving:
		return
	# A slow moment while loading puts this clock behind. It catches up with the
	# server's, and never runs backward.
	var behind := wrapf(fposmod(ToonNet.now(), 3600.0) - fposmod(_time, 3600.0), -1800.0, 1800.0)
	_time += maxf(delta + behind * (1.0 if behind > 0.5 else 0.1), 0.0)
	var body := _body()
	var busy := _busy()
	_lava(body)
	_move_stompers(body, delta, busy)
	_spin_gears(delta, body, busy)
	_move_platforms(body, delta, busy)
	_move_mixers(body, delta, busy)
	_fill(body, delta)
	_roll_belts(delta)
	_follow_crates(delta)
	if body != null and not busy:
		_ride_belts(body, delta)
		_push_crates(body, delta)
		_grab_barrels(body)
		_move_goons(body, delta)
	else:
		_move_goons(null, delta)


## Ramps nobody sees, over the wall under the two doors. The one on the pit's side has
## to wait for the paint to set.
func _lay_sills(host: Node) -> void:
	var the_floor := host.get_node_or_null("MintFloor")
	var room := the_floor.get_node_or_null(_SILL_ROOM) as Node3D if the_floor != null else null
	if room == null:
		return
	if room.has_node("DoorFrame"):
		_sill(room, _HELP.way_out(room, room), true)
	var hall := _hall_after(the_floor, room)
	if hall != null:
		_sill(hall, _HELP.way_out(room, hall), false)


func _hall_after(the_floor: Node, room: Node3D) -> Node3D:
	var pieces: Array[Node3D] = the_floor.get("_pieces")
	var next := int(room.get_meta("piece")) + 1
	return pieces[next] if next < pieces.size() and pieces[next].has_node("DoorFrame") else null


func _sill(onto: Node3D, door: Transform3D, inside: bool) -> void:
	var points := PackedVector3Array()
	for x: float in [-_SILL_HALF, _SILL_HALF]:
		points.append(Vector3(x, 0.0, _SILL_LONG))
		points.append(Vector3(x, _SILL_HIGH, _SILL_TOP))
		points.append(Vector3(x, _SILL_HIGH, -_SILL_TOP if inside else 0.0))
		points.append(Vector3(x, 0.0, -_SILL_LONG if inside else 0.0))
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = points
	var shape := CollisionShape3D.new()
	shape.shape = wedge
	var body := StaticBody3D.new()
	body.name = "DoorRamp"
	body.collision_mask = 0
	body.add_child(shape)
	onto.add_child(body)
	body.global_transform = door


## Only a made floor has helper buttons.
func _help_buttons(host: Node) -> void:
	var the_floor := host.get_node_or_null("MintFloor")
	if the_floor == null or int(_FLOORS.ride_floor()) < _MAKER.FIRST_MADE:
		return
	var help := _HELP.new()
	help.name = "HelpButtons"
	help.hazards = self
	add_child(help)
	var pieces: Array[Node3D] = the_floor.get("_pieces")
	for index: int in pieces.size() - 1:
		var room := pieces[index]
		var id := String(room.name).trim_prefix("Mintroom")
		if _HELPED.has(id) and pieces[index + 1].has_node("DoorFrame"):
			help.add(id, _HELPED[id], room, pieces[index + 1], _HELP_SPOTS.get(id, _HELP.SPOT))
		elif _NEW.is_new(id.to_int()) and bool(_NEW.facts(id.to_int()).get("HAZARD", false)):
			help.add(id, _NEW.facts(id.to_int())["HELP"], room, pieces[index + 1])


## A helper button: nothing in that room can hurt a Toon again on this trip. Quiet is
## for a Toon who comes in after it was pressed.
func shut_room(id: String, quiet: bool) -> void:
	if _safe.has(id):
		return
	_safe[id] = true
	if _NEW.is_new(id.to_int()):
		get_parent().get_node("MintFloor/Mintroom" + id).call("shut", quiet)
		return
	for list: Array[Dictionary] in [_stompers, _gears, _belts, _platforms, _goons]:
		for item: Dictionary in list:
			if String(item.get("room", "")) != id:
				continue
			item["off"] = true
			item["quiet"] = quiet
			if list == _goons:
				_slump(item)
	_settle_floor(id, quiet)


func _slump(item: Dictionary) -> void:
	var quiet := bool(item["quiet"])
	item["fallen"] = 60.0 if quiet else 0.0
	var root: Variant = item["root"]
	if quiet or not is_instance_valid(root):
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _SLUMP
	voice.max_distance = 60.0
	voice.unit_size = 8.0
	(root as Node3D).add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


## Lava cools where it is. Paint fills the pit up to the doors and sets, and that
## brings up anyone who fell in.
func _settle_floor(id: String, quiet: bool) -> void:
	var the_floor := get_parent().get_node_or_null("MintFloor")
	var room := the_floor.get_node_or_null("Mintroom%s" % id) as Node3D if the_floor != null else null
	if room == null:
		return
	for label: String in _FLOOR_INKS:
		var sheet := _named(room, label) as MeshInstance3D
		if sheet == null:
			continue
		for surface: int in sheet.mesh.get_surface_count():
			var from := sheet.get_active_material(surface) as BaseMaterial3D
			if from == null:
				continue
			var paint := from.duplicate() as BaseMaterial3D
			sheet.set_surface_override_material(surface, paint)
			if quiet:
				paint.albedo_color = _FLOOR_INKS[label]
			else:
				create_tween().tween_property(paint, "albedo_color", _FLOOR_INKS[label], 1.6)
		var solid: StaticBody3D
		for body: Node in the_floor.get_children():
			if body is StaticBody3D and bool(body.get_meta("ouch", false)) and int(body.get_meta("piece", -1)) == int(room.get_meta("piece")):
				solid = body as StaticBody3D
		if solid == null:
			continue
		solid.set_meta("ouch", false)
		if label != "paint":
			continue
		var hall := _hall_after(the_floor, room)
		if hall == null:
			continue
		var door := hall.get_node("DoorFrame") as Node3D
		_sill(hall, _HELP.way_out(room, hall), true)
		var bounds := sheet.global_transform * sheet.get_aabb()
		var left := door.global_position.y - bounds.end.y
		sheet.global_position.y -= _LIP
		_filling.append({"sheet": sheet, "solid": solid, "bounds": bounds, "left": left, "quick": quiet})
		# The platforms come to rest level with it.
		for item: Dictionary in _mixers:
			if String(item["room"]) == id:
				var model: Node3D = item["model"]
				item["quiet"] = quiet
				item["park"] = door.global_position.y + 0.02 - (_bounds(model).end.y - model.global_position.y)


func _fill(body: Node3D, delta: float) -> void:
	for item: Dictionary in _filling:
		var left := float(item["left"])
		if left <= 0.0:
			continue
		var step := left if bool(item["quick"]) else minf(left, _FILL * delta)
		var bounds: AABB = item["bounds"]
		if body != null:
			var feet := body.global_position
			var over := feet.x > bounds.position.x and feet.x < bounds.end.x and feet.z > bounds.position.z and feet.z < bounds.end.z
			if over and feet.y < bounds.end.y + step + 0.1 and feet.y > bounds.position.y - 3.0:
				body.global_position.y = bounds.end.y + step + 0.02
		(item["sheet"] as Node3D).global_position.y += step
		(item["solid"] as Node3D).global_position.y += step
		bounds.position.y += step
		item["bounds"] = bounds
		item["left"] = left - step


func _index(node: Node, found: Dictionary) -> void:
	var node_name := String(node.name)
	if node_name.begins_with("stomp-") or node_name.begins_with("gear-") or node_name.begins_with("barrel-") or node_name.begins_with("crate-") or node_name.begins_with("belt-") or node_name.begins_with("platform-"):
		found[node_name] = node
	for child in node.get_children():
		_index(child, found)


func _read(host: Node) -> void:
	var book := _FLOORS.data()
	var rooms: Dictionary = book.get("rooms", {})
	var the_floor := _FLOORS.layout()
	var seen: Dictionary = {}
	for item in the_floor.get("pieces", []):
		if not (item is Dictionary):
			continue
		var piece: Dictionary = item
		if String(piece.get("kind", "")) != "room":
			continue
		var room_id := _FLOORS.piece_key(piece.get("id", ""))
		if seen.has(room_id):
			continue
		seen[room_id] = true
		var info: Variant = rooms.get(room_id, {})
		if not (info is Dictionary):
			continue
		# The same names come up in more than one room.
		var room := host.get_node_or_null("MintFloor/Mintroom%s" % room_id)
		if room == null:
			continue
		var found: Dictionary = {}
		_index(room, found)
		var hazards: Dictionary = (info as Dictionary).get("hazards", {})
		_changed[room_id] = _VERSIONS.changes(piece)
		_VERSIONS.swap_barrels(piece, found)
		if room_id == _BELT_ROOM:
			_raise_stompers(room as Node3D, found, hazards.get("stompers", []))
		var lists: Array = [_stompers, _gears, _barrels, _crates, _belts, _platforms]
		var before := lists.map(func(list: Array) -> int: return list.size())
		_take_stompers(found, _fitted(hazards.get("stompers", []), room_id))
		_take_gears(found, _fitted(hazards.get("gears", []), room_id))
		_take_named(found, hazards.get("barrels", []), _barrels)
		_take_crates(found, hazards.get("crates", []), room as Node3D)
		_take_belts(found, _fitted(hazards.get("belts", []), room_id))
		_take_platforms(found, _fitted(hazards.get("platforms", []), room_id))
		for which: int in lists.size():
			for row: Dictionary in (lists[which] as Array).slice(before[which]):
				row["room"] = room_id
	_take_cages()


func _raise_stompers(room: Node3D, found: Dictionary, rows: Array) -> void:
	for spec: Dictionary in rows:
		var head := found.get(String(spec["name"])) as Node3D
		var pivot := head.get_parent_node_3d().get_parent_node_3d() if head != null else null
		if pivot == null:
			continue
		var the_place := room.global_transform.affine_inverse() * pivot.global_transform
		if the_place.origin.y < 1.0:
			pivot.global_transform = room.global_transform * Transform3D(Basis(Vector3.UP, PI), _BELT_SIDE) * the_place


## A room's hazards, the way this version of the room has them.
func _fitted(rows: Variant, room_id: String) -> Array[Dictionary]:
	var fitted: Array[Dictionary] = []
	if rows is Array:
		for item: Variant in rows:
			if item is Dictionary:
				fitted.append((item as Dictionary).merged(_changed[room_id].get(String(item.get("name", "")), {}), true))
	return fitted


## The barrels that a row of Cogs is guarding.
func _take_cages() -> void:
	_locks = get_parent().get_node_or_null("MintFloor/MintLocks")
	if _locks == null:
		return
	for row: Dictionary in _locks.get("barrels"):
		var track := _LABEL.track_for(int(row["id"]), row["track"])
		row["track"] = track
		_LABEL.dress(row["root"], String(row["kind"]), track, int(row["level"]))
		_barrels.append(row)


func _take_stompers(found: Dictionary, rows: Variant) -> void:
	if not (rows is Array):
		return
	for item in rows:
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var head := found.get(String(spec.get("name", ""))) as Node3D
		if head == null:
			continue
		var span := float(spec.get("range", 0.0))
		var foot := _bounds(head)
		foot.position -= head.global_position
		_stompers.append({
			"foot": foot,
			# The ones that come out of a wall shove. The others fall.
			"flat": absf(head.global_basis.y.normalized().y) < 0.5,
			"id": String(spec.get("name", "")),
			"head": head,
			"x": head.position.x,
			"z": head.position.z,
			"motion": int(spec.get("motion", 3)),
			"period": maxf(float(spec.get("period", 2.0)), 0.1),
			"phase": float(spec.get("phase", 0.0)),
			"range": span,
			"damage": int(spec.get("damage", 3)),
			"last": 0.0,
			"voice": _stomp_voice(head, span),
		})


func _take_gears(found: Dictionary, rows: Variant) -> void:
	if not (rows is Array):
		return
	for item in rows:
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var pivot := found.get(String(spec.get("name", ""))) as Node3D
		if pivot == null:
			continue
		var mesh := pivot
		for child in pivot.get_children():
			if child is Node3D:
				mesh = child
				break
		var speed := float(spec.get("speed", 0.0))
		mesh.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(360.0 * float(spec.get("phase", 0.0))))
		var upright := absf(mesh.global_transform.basis.z.y) > 0.5
		_gears.append({
			"id": String(spec.get("name", "")),
			"mesh": mesh,
			"speed": speed,
			"wheel": not upright,
			"space": _bounds(mesh),
		})


func _take_named(found: Dictionary, rows: Variant, into: Array[Dictionary]) -> void:
	if not (rows is Array):
		return
	for item in rows:
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var root := found.get(String(spec.get("name", ""))) as Node3D
		if root == null:
			continue
		var row := spec.duplicate()
		row["root"] = root
		if String(spec.get("name", "")).begins_with("barrel-"):
			var track := _LABEL.track_for(int(spec.get("id", 0)), spec.get("track", "random"))
			row["track"] = track
			_LABEL.dress(root, String(spec.get("kind", "")), track, int(spec.get("level", 0)))
		into.append(row)


func _take_crates(found: Dictionary, rows: Variant, room: Node3D) -> void:
	_take_named(found, rows, _crates)
	for item: Dictionary in _crates:
		if item.has("within"):
			continue
		var root: Node3D = item["root"]
		item["within"] = room
		root.global_position = room.global_transform * _CRATE_START
		# Its shadow is wider than it is.
		var space := AABB()
		for child: Node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var paint := mesh.get_active_material(0) as BaseMaterial3D
			if paint == null or paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				var box := (root.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()).abs()
				space = box if space.size == Vector3.ZERO else space.merge(box)
		item["solid"] = _box(root, space)
		item["half"] = (root.global_transform * space).abs().size * 0.5
		item["pushed"] = -10.0
		item["sent"] = root.position
		item["mine"] = false


func _take_belts(found: Dictionary, rows: Variant) -> void:
	_take_named(found, rows, _belts)
	for item: Dictionary in _belts:
		if not item.has("treads"):
			item["treads"] = _lay_belt(item["root"], float(item.get("length", 10.0)))
			item["moved"] = 0.0


## The map has one plate. The belt is as many as it takes, one after the other.
func _lay_belt(root: Node3D, length: float) -> Array[Node3D]:
	var treads: Array[Node3D] = []
	for child: Node in root.get_children():
		if child is Node3D:
			treads.append(child as Node3D)
			break
	if treads.is_empty() or length <= 0.0:
		return []
	var top := (root.global_transform.affine_inverse() * _bounds(treads[0])).abs().end.z
	var count := maxi(roundi(length / _TREAD), 1)
	for index: int in count - 1:
		var copy := treads[0].duplicate() as Node3D
		root.add_child(copy)
		treads.append(copy)
	for index: int in count:
		treads[index].position.y = length * index / count
	_box(root, AABB(Vector3(_TREAD * -0.5, _TREAD * -0.5, top - 1.0), Vector3(_TREAD, length + _TREAD, 1.0)))
	return treads


func _box(root: Node3D, space: AABB) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = space.size
	var shape := CollisionShape3D.new()
	shape.shape = box
	var solid := StaticBody3D.new()
	solid.name = "Solid"
	solid.collision_mask = 0
	solid.position = space.get_center()
	solid.add_child(shape)
	root.add_child(solid)
	return solid


func _take_platforms(found: Dictionary, rows: Variant) -> void:
	if not (rows is Array):
		return
	for item in rows:
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var root := found.get(String(spec.get("name", ""))) as Node3D
		if root == null:
			continue
		var space := (root.global_transform.affine_inverse() * _bounds(root)).abs()
		_box(root, AABB(space.position + Vector3(0.0, 0.0, space.size.z - 1.0), Vector3(space.size.x, space.size.y, 1.0)))
		_platforms.append({
			"root": root,
			"space": space,
			"z": root.position.z,
			"drop": float(spec.get("drop", 1.0)),
			"sink": maxf(float(spec.get("sink", 1.0)), 0.1),
			"pause": maxf(float(spec.get("pause", 1.0)), 0.0),
			"rise": maxf(float(spec.get("rise", 1.0)), 0.1),
			"along": 0.0,
			"mode": "up",
			"age": 0.0,
		})


func _goons_from(host: Node) -> void:
	var packed := load(_GOON) as PackedScene
	if packed == null:
		return
	var the_floor := _FLOORS.layout()
	for item in the_floor.get("goons", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var root := Node3D.new()
		root.name = "Goon%d" % int(spec.get("id", 0))
		host.add_child(root)
		var spot: Array = spec.get("pos", [0.0, 0.0, 0.0])
		root.global_position = Vector3(float(spot[0]), float(spot[1]), float(spot[2]))
		var yaw := deg_to_rad(float(spec.get("yaw", 0.0)))
		root.rotation.y = yaw
		var mesh := packed.instantiate() as Node3D
		if mesh != null:
			mesh.name = "Goon"
			root.add_child(mesh)
			_LOOK.stand(mesh, false, float(spec.get("scale", 1.0)))
		var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var goon_id := int(spec.get("id", 0))
		var points := _route(root.global_position, yaw, goon_id)
		if spec.has("route"):
			points = PackedVector3Array(spec["route"] as Array)
		if not points.is_empty():
			root.global_position = points[0]
		_goons.append({
			"id": goon_id,
			"root": root,
			"mesh": mesh,
			"basis": root.global_transform.basis,
			"room": str(int(spec["in"])) if spec.has("in") else str(_room_at(root.global_position)),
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
			"late": 0.0,
			"stun": 0.0,
		})


func _move_stompers(body: Node3D, delta: float, busy: bool) -> void:
	for item in _stompers:
		var head: Node3D = item["head"]
		if head == null:
			continue
		if bool(item.get("off", false)):
			var high := -float(item["range"])
			head.position.y = high if bool(item["quiet"]) else move_toward(head.position.y, high, 20.0 * delta)
			continue
		var period := float(item["period"])
		var t := fposmod(_time / period + float(item["phase"]), 1.0)
		var span := float(item["range"])
		var y := _stomp_y(int(item["motion"]), t, span)
		head.position = Vector3(float(item["x"]), y, float(item["z"]))
		var last := float(item["last"])
		item["last"] = t
		if bool(item["flat"]):
			if body != null and not busy:
				_shove(item, head, body)
		if not _slammed(int(item["motion"]), last, t):
			continue
		var voice: AudioStreamPlayer3D = item["voice"]
		if voice != null:
			voice.play()
		if bool(item["flat"]):
			continue
		var foot: AABB = item["foot"]
		var low := head.global_position + foot.position
		_crush_goons(low + Vector3(foot.size.x, 0.0, foot.size.z) * 0.5)
		if busy or body == null:
			continue
		var from := body.global_position - low
		if from.x > -_STOMP_EDGE and from.x < foot.size.x + _STOMP_EDGE and from.z > -_STOMP_EDGE and from.z < foot.size.z + _STOMP_EDGE and from.y > -1.2 and from.y < _STOMP_TALL:
			_hurt(int(item["damage"]), String(item["id"]))


## A stomper that comes out of the wall pushes a Toon along in front of it.
func _shove(item: Dictionary, head: Node3D, body: Node3D) -> void:
	var foot: AABB = item["foot"]
	var space := AABB(head.global_position + foot.position, foot.size)
	var way := head.global_basis.y.normalized().round()
	if body.global_position.y < space.position.y - 1.0 or body.global_position.y > space.end.y:
		return
	var side := Vector3(way.z, 0.0, -way.x).abs()
	var across := (body.global_position - space.get_center()).dot(side)
	if absf(across) > space.size.dot(side) * 0.5 + _STOMP_EDGE:
		return
	var front := space.get_center().dot(way) + absf(space.size.dot(way)) * 0.5
	var gap := body.global_position.dot(way) - front
	# Behind its face there is nothing to push.
	if gap < _SHOVE and gap > -2.0:
		body.global_position += way * (_SHOVE - gap)


func _stomp_y(motion: int, t: float, span: float) -> float:
	if motion == 5:
		return -span
	if motion == 0:
		if t < 0.5:
			return -span * (t / 0.5)
		if t < 0.75:
			return -span
		return -span * (1.0 - (t - 0.75) / 0.25)
	if motion == 1:
		var theta := PI + t * TAU
		return (0.5 + cos(theta) * 0.5) * -span
	if motion == 3:
		if t < 0.2:
			return 0.0
		if t < 0.95:
			return (t - 0.2) * -span / 0.75
		return -span + (t - 0.95) * span / 0.05
	if motion == 4:
		if t < 0.2:
			return 0.0
		if t <= 0.35:
			return (t - 0.2) * -span / 0.15
		if t <= 0.85:
			return -span
		return -span + (t - 0.85) * span / 0.15
	return sin(t * PI) * -span


## Every one of them is all the way down when its round starts over. That is when
## DistributedStomper sends sendStompToon.
func _slammed(motion: int, last: float, t: float) -> bool:
	return motion != 5 and t < last


func _spin_gears(delta: float, body: CharacterBody3D, busy: bool) -> void:
	for item in _gears:
		var mesh: Node3D = item["mesh"]
		if mesh == null or bool(item.get("off", false)):
			continue
		mesh.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(float(item["speed"])) * delta)
		if busy or body == null:
			continue
		if not bool(item["wheel"]):
			_turn_with(item, mesh, body, delta)
			continue
		if body.global_position.distance_to(mesh.global_position) <= 1.8:
			_hurt(3, String(item["id"]))


## A gear lying flat takes a Toon standing on it round with it.
func _turn_with(item: Dictionary, mesh: Node3D, body: CharacterBody3D, delta: float) -> void:
	var space: AABB = item["space"]
	var from := body.global_position - mesh.global_position
	if not body.is_on_floor() or absf(body.global_position.y - space.end.y) > _STAND or Vector2(from.x, from.z).length() > space.size.x * 0.5:
		return
	var turn := deg_to_rad(float(item["speed"])) * delta * signf(mesh.global_basis.z.y)
	body.global_position = mesh.global_position + from.rotated(Vector3.UP, turn)


func _move_platforms(body: Node3D, delta: float, busy: bool) -> void:
	for item in _platforms:
		var root: Node3D = item["root"]
		if root == null:
			continue
		var stood := false
		if body != null and not busy:
			stood = _stands_on(item, body.global_position)
		if bool(item.get("off", false)):
			item["mode"] = "up"
			var was := root.global_position
			item["along"] = 0.0 if bool(item["quiet"]) else move_toward(float(item["along"]), 0.0, delta / float(item["rise"]))
			root.position.z = float(item["z"]) - float(item["drop"]) * float(item["along"])
			if stood:
				_carry(body, root.global_position - was)
			continue
		var mode := String(item["mode"])
		var age := float(item["age"]) + delta
		item["age"] = age
		var along := float(item["along"])
		if mode == "up" and stood:
			item["mode"] = "sink"
			item["age"] = 0.0
		elif mode == "sink":
			along = clampf(age / float(item["sink"]), 0.0, 1.0)
			if along >= 1.0:
				item["mode"] = "pause"
				item["age"] = 0.0
		elif mode == "pause":
			along = 1.0
			if age >= float(item["pause"]):
				item["mode"] = "rise"
				item["age"] = 0.0
		elif mode == "rise":
			along = 1.0 - clampf(age / float(item["rise"]), 0.0, 1.0)
			if along <= 0.0:
				item["mode"] = "up"
				item["age"] = 0.0
		var before := root.global_position
		item["along"] = along
		root.position.z = float(item["z"]) - float(item["drop"]) * along
		if stood:
			_carry(body, root.global_position - before)


func _is_over(platform: Dictionary, feet: Vector3) -> bool:
	var space: AABB = platform["space"]
	var local := (platform["root"] as Node3D).to_local(feet)
	return local.x > space.position.x and local.x < space.end.x and local.y > space.position.y and local.y < space.end.y


func _stands_on(platform: Dictionary, feet: Vector3) -> bool:
	var local := (platform["root"] as Node3D).to_local(feet)
	return _is_over(platform, feet) and absf(local.z - (platform["space"] as AABB).end.z) < _STAND


## A sinking platform leaves a Toon on the lava. It does not pull them under.
func _carry(body: Node3D, step: Vector3) -> void:
	if step.y < 0.0:
		var hit := body.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP, body.global_position + step, 1, _platform_solids()))
		if not hit.is_empty():
			return
	body.global_position += step


func _platform_solids() -> Array[RID]:
	var solids: Array[RID] = []
	for item: Dictionary in _platforms:
		solids.append(((item["root"] as Node3D).get_node("Solid") as StaticBody3D).get_rid())
	return solids


func _roll_belts(delta: float) -> void:
	for item: Dictionary in _belts:
		var treads: Array[Node3D] = item["treads"]
		if treads.is_empty() or bool(item.get("off", false)):
			continue
		var length := float(item["length"])
		item["moved"] = fposmod(float(item["moved"]) + float(item["speed"]) * delta, length)
		for index: int in treads.size():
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
		body.global_position += dir.normalized() * float(item.get("speed", 1.0)) * delta


func _push_crates(body: CharacterBody3D, delta: float) -> void:
	for item in _crates:
		var root: Node3D = item["root"]
		if root == null:
			continue
		# Walking into one side pushes it straight away from the Toon.
		var away := body.global_position - root.global_position
		var half: Vector3 = item["half"]
		if not body.is_on_wall() or away.y > half.y * 1.5 or away.y < -1.0:
			continue
		var side := Vector3.ZERO
		if absf(away.x) < half.x + 1.5 and absf(away.z) < half.z:
			side = Vector3(signf(away.x), 0.0, 0.0)
		elif absf(away.z) < half.z + 1.5 and absf(away.x) < half.x:
			side = Vector3(0.0, 0.0, signf(away.z))
		if side == Vector3.ZERO or body.get_wall_normal().dot(side) < 0.7:
			continue
		var room: Node3D = item["within"]
		var next := room.to_local(root.global_position - side * _CRATE_SPEED * delta).clamp(_CRATE_LOW, _CRATE_HIGH)
		root.global_position = room.to_global(next)
		item["pushed"] = _time
		item["mine"] = true


## Everyone in the group sees the crate where it was last pushed to.
func _follow_crates(delta: float) -> void:
	for item: Dictionary in _crates:
		var root: Node3D = item["root"]
		var room: Node3D = item["within"]
		var key := _CRATE_MARK + String(item["room"])
		var spot := room.to_local(root.global_position)
		var since := _time - float(item["pushed"])
		if bool(item["mine"]):
			if _time - float(item.get("told", -10.0)) >= 0.2:
				item["told"] = _time
				_TRIPS.mark(key, [spot.x, spot.z])
				item["mine"] = since < 0.2
			continue
		if since < 1.0:
			continue
		var told: Variant = _TRIPS.marks().get(key)
		if told is Array and (told as Array).size() == 2:
			var goal := Vector3(float(told[0]), 0.0, float(told[1])).clamp(_CRATE_LOW, _CRATE_HIGH)
			root.global_position = room.to_global(spot.move_toward(goal, _CRATE_SPEED * 2.0 * delta))


func _grab_barrels(body: CharacterBody3D) -> void:
	for item in _barrels:
		var root: Node3D = item["root"]
		if root == null or not root.visible:
			continue
		var key := "%s:%d" % [item.get("room", ""), int(item.get("id", 0))]
		if bool(_taken.get(key, false)):
			continue
		if item.has("cell") and not bool(_locks.call("is_clear", int(item["cell"]))):
			continue
		if body.global_position.distance_to(root.global_position) > 2.2:
			continue
		var kind := String(item.get("kind", ""))
		var grab := int(item.get("grab", 0))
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
			var pockets := ToonLoadout.in_play()
			if pockets == null:
				continue
			var track := _gag_track(pockets, item.get("track", "random"))
			var level := _gag_level(pockets, track, int(item.get("level", 0)))
			if track < 0 or level < 0:
				continue
			var got := 0
			for _n in grab:
				if pockets.purchase(track, level) <= 0:
					break
				got += 1
			if got <= 0:
				continue
		else:
			continue
		_taken[key] = true
		root.visible = false


func _gag_track(loadout: ToonLoadout, raw: Variant) -> int:
	if raw is String and (String(raw) == "random" or String(raw) == ""):
		var choices: Array[int] = []
		for track in ToonLoadout.TRACK_COUNT:
			if loadout.unlocked(track, 0):
				choices.append(track)
		if choices.is_empty():
			return -1
		return choices[randi() % choices.size()]
	var track := int(raw)
	if track < 0 or track >= ToonLoadout.TRACK_COUNT:
		return -1
	return track


func _gag_level(loadout: ToonLoadout, track: int, level: int) -> int:
	if track < 0:
		return -1
	if level > 0 and loadout.unlocked(track, level):
		return level
	var top := -1
	for step in ToonLoadout.LEVEL_COUNT:
		if loadout.unlocked(track, step):
			top = step
	if top < 0:
		return -1
	return randi() % (top + 1)


func _move_goons(body: Node3D, delta: float) -> void:
	for item in _goons:
		var root: Node3D = item["root"]
		if root == null or not is_instance_valid(root):
			continue
		root.visible = _shown_goon(root.global_position)
		if bool(item.get("off", false)):
			item["fallen"] = float(item["fallen"]) + delta
			_look.pose(item.get("mesh"), "collapse", float(item["fallen"]), false)
			continue
		var route: PackedVector3Array = item.get("points", PackedVector3Array())
		if route.size() >= 2:
			_walk_route(item, root, body, delta, route)
			continue
		if _stunned(item, root, body, delta):
			_pose_goon(item, false, delta)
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
				if seen:
					face = look
					if dist <= 3.0 and root.visible:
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
			root.global_position += face * speed * delta
		var origin: Basis = item["basis"]
		var base: Vector3 = item["forward"]
		var angle := base.signed_angle_to(face, Vector3.UP)
		root.global_transform = Transform3D(Basis(Vector3.UP, angle) * origin, root.global_position)
		# DistributedGoon.enterBattle stops the walk. Closing in is that state.
		_pose_goon(item, speed > 0.0, delta)


func _walk_route(item: Dictionary, root: Node3D, body: Node3D, delta: float, points: PackedVector3Array) -> void:
	if _stunned(item, root, body, delta):
		item["late"] = float(item["late"]) + delta
		_pose_goon(item, false, delta)
		return
	# Everyone on the floor sees a Goon in the same place. One that was stunned
	# hurries until it is back in step.
	item["late"] = maxf(float(item["late"]) - delta * 0.5, 0.0)
	_place_on_route(root, points, float(item["speed"]), _time - float(item["late"]))
	# enterWalk keeps loop('walk') while the path pauses at a point.
	_pose_goon(item, true, delta)
	if body == null or not root.visible:
		return
	var toward := body.global_position - root.global_position
	toward.y = 0.0
	var gap := toward.length()
	if gap > 3.0 or gap < 0.05:
		return
	var forward := Vector3(-sin(root.rotation.y), 0.0, -cos(root.rotation.y))
	if forward.dot(toward.normalized()) < cos(deg_to_rad(float(item["fov"]) * 0.5)):
		return
	_hurt(int(item["strength"]), "goon-%s" % item["id"])


## Where a Goon is at a moment of the shared clock. It waits 3 seconds at every point,
## already facing the next one.
func _place_on_route(root: Node3D, points: PackedVector3Array, speed: float, at: float) -> void:
	var pace := maxf(speed, 0.1)
	var lap := 0.0
	for i in points.size():
		lap += points[i].distance_to(points[(i + 1) % points.size()]) / pace + _GOON_REST
	var left := fposmod(at, lap)
	for i in points.size():
		var from := points[i]
		var to := points[(i + 1) % points.size()]
		var walk := from.distance_to(to) / pace
		if left < walk + _GOON_REST:
			root.global_position = from if walk <= 0.0 else from.lerp(to, clampf((left - _GOON_REST) / walk, 0.0, 1.0))
			_face_world(root, to - from)
			return
		left -= walk + _GOON_REST


func _stunned(item: Dictionary, root: Node3D, body: Node3D, delta: float) -> bool:
	item["stun"] = maxf(float(item.get("stun", 0.0)) - delta, 0.0)
	if body != null:
		var crown := root.global_position + Vector3.UP * (1.8 * maxf(float(item.get("scale", 1.0)), 0.5))
		if body.global_position.distance_to(crown) < 1.3:
			item["stun"] = 4.0
	return float(item["stun"]) > 0.0


func _face_world(root: Node3D, step: Vector3) -> void:
	var flat := Vector3(step.x, 0.0, step.z)
	if flat.length_squared() < 0.001:
		return
	root.rotation.y = atan2(-flat.x, -flat.z)


func _mixers_from(host: Node) -> void:
	var rooms: Dictionary = _motion.get("mints", {})
	var the_floor := host.get_node_or_null("MintFloor")
	if the_floor == null:
		return
	for child in the_floor.get_children():
		var node_name := str(child.name)
		if not node_name.begins_with("Mintroom"):
			continue
		var room_id := node_name.trim_prefix("Mintroom")
		var book: Dictionary = rooms.get(room_id, {})
		var rows: Variant = book.get("mixers", [])
		if not (rows is Array):
			continue
		for item in rows:
			if not (item is Dictionary):
				continue
			var called := "mixer-%d" % int((item as Dictionary).get("id", 0))
			var spec: Dictionary = (item as Dictionary).merged((_changed.get(room_id, {}) as Dictionary).get(called, {}), true)
			var model := _find_named(child, called)
			if model == null:
				continue
			var offset: Array = spec.get("offset", [])
			var shift := Vector3.ZERO
			if offset.size() >= 3:
				shift = Vector3(float(offset[0]), float(offset[1]), float(offset[2]))
			_mixers.append({
				"model": model,
				"room": room_id,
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
		if item.has("park"):
			var park := Vector3(before.x, float(item["park"]), before.z)
			model.global_position = park if bool(item["quiet"]) else before.move_toward(park, 9.0 * delta)
		else:
			var along := _platform_along(float(item["period"]), float(item["phase"]), float(item["wait"]))
			model.position = (item["rest"] as Vector3) + (item["offset"] as Vector3) * along
		if stood:
			body.global_position += model.global_position - before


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


func _route(origin: Vector3, yaw: float, goon_id: int) -> PackedVector3Array:
	var room := _room_at(origin)
	var book: Dictionary = (_motion.get("mints", {}) as Dictionary).get(str(room), {})
	var row: Dictionary = (book.get("goons", {}) as Dictionary).get(str(goon_id), {})
	var raw: Variant = row.get("points", [])
	var points := PackedVector3Array()
	if not (raw is Array):
		return points
	var scale := float(row.get("scale", 1.0))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var ahead := Vector3(-sin(yaw), 0.0, -cos(yaw))
	for item in raw:
		if item is Array and (item as Array).size() >= 3:
			var spot: Array = item
			var local := Vector3(float(spot[0]), float(spot[1]), float(spot[2])) * scale
			points.append(origin + right * local.x + ahead * local.y + Vector3.UP * local.z)
	return points


func _room_at(point: Vector3) -> int:
	var host := get_parent()
	if host == null:
		return -1
	var the_floor := host.get_node_or_null("MintFloor")
	if the_floor == null:
		return -1
	var best := -1
	var best_dist := INF
	for child in the_floor.get_children():
		var node_name := str(child.name)
		if not node_name.begins_with("Mintroom") or not (child is Node3D):
			continue
		var box := _bounds(child).grow(4.0)
		if not box.has_point(point):
			continue
		var dist := box.get_center().distance_squared_to(point)
		if dist < best_dist:
			best_dist = dist
			best = int(node_name.trim_prefix("Mintroom"))
	return best


func _bounds(node: Node) -> AABB:
	var box := AABB()
	var seeded := false
	if node is Node3D:
		box = AABB((node as Node3D).global_position, Vector3.ZERO)
		seeded = true
	return _grow_bounds(node, box, seeded)


func _grow_bounds(node: Node, box: AABB, seeded: bool) -> AABB:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mesh_box: AABB = (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb()
		box = mesh_box if not seeded else box.merge(mesh_box)
		seeded = true
	for child in node.get_children():
		box = _grow_bounds(child, box, seeded)
		seeded = true
	return box


func _find_named(node: Node, node_name: String) -> Node3D:
	if str(node.name) == node_name and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find_named(child, node_name)
		if found != null:
			return found
	return null


func _load_motion() -> Dictionary:
	if not FileAccess.file_exists(_MOTION):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_MOTION))
	if parsed is Dictionary:
		return parsed
	return {}


func _crush_goons(where: Vector3) -> void:
	var kept: Array[Dictionary] = []
	for item in _goons:
		var root: Node3D = item["root"]
		if root != null and root.global_position.distance_to(where) <= 3.5:
			root.queue_free()
			continue
		kept.append(item)
	_goons = kept


func _lava(body: CharacterBody3D) -> void:
	# Jumping over it does not burn. Landing in it does.
	if body == null or not body.is_on_floor() or not _on_ouch(body.global_position):
		return
	for item: Dictionary in _platforms:
		if _is_over(item, body.global_position) and (String(item["mode"]) == "up" or (String(item["mode"]) == "sink" and float(item["drop"]) * float(item["along"]) < _DIP)):
			return
	# startOuch repeats every 2 seconds. b_setOuch does nothing while stunToon
	# is playing, and that track runs 3.5 seconds, so the next hit lands at 4.
	_hurt(8, "ouch", 4.0, true)


func _on_ouch(feet: Vector3) -> bool:
	var host := get_parent()
	if host == null:
		return false
	var the_floor := host.get_node_or_null("MintFloor")
	if the_floor == null:
		return false
	var on_ouch := false
	var ouch_top := -INF
	var safe_top := -INF
	for child in the_floor.get_children():
		if not (child is StaticBody3D):
			continue
		var solid := child as StaticBody3D
		if solid.collision_layer == 0:
			continue
		var shape_node := solid.get_child(0) as CollisionShape3D
		if shape_node == null or not (shape_node.shape is BoxShape3D):
			continue
		var box := shape_node.shape as BoxShape3D
		var center := solid.global_position
		var half := box.size * 0.5
		if absf(feet.x - center.x) > half.x or absf(feet.z - center.z) > half.z:
			continue
		var top := center.y + half.y
		if feet.y < top - 0.4 or feet.y > top + 1.25:
			continue
		if bool(solid.get_meta("ouch", false)):
			on_ouch = true
			ouch_top = maxf(ouch_top, top)
		else:
			safe_top = maxf(safe_top, top)
	# A platform over the lava is its own floor. The ouch tag is the lava sheet.
	return on_ouch and safe_top < ouch_top + 0.35


func _shown_goon(point: Vector3) -> bool:
	var host := get_parent()
	if host == null:
		return true
	var the_floor := host.get_node_or_null("MintFloor")
	if the_floor == null or not the_floor.has_method("shows_at"):
		return true
	return bool(the_floor.call("shows_at", point))


func _pose_goon(item: Dictionary, moving: bool, delta: float) -> void:
	if moving:
		_look.walk(item.get("mesh"), float(item["speed"]), float(item["scale"]), delta)


func _shout() -> void:
	var body := _body()
	if body == null:
		return
	for child in body.get_children():
		if child is ToonActor:
			ToonSpeech.speak(child, "!")
			return


func _hurt(amount: int, key: String, wait: float = 1.0, shout: bool = false) -> void:
	if amount <= 0 or _leaving:
		return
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


func _named(node: Node, wanted: String) -> Node3D:
	if node == null:
		return null
	if String(node.name) == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _named(child, wanted)
		if found != null:
			return found
	return null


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
