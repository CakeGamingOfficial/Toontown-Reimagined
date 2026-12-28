extends RefCounted

## Stands the rooms of a made Factory where factory_maker.gd wants them. It runs
## before anything in the scene is made solid. Each room is a zone of the original
## map, so its Cogs, Goons, barrels, buttons and lifts all move with it.

const _MAKER := preload("res://scenes/cog_hq/factory_maker.gd")
const _PIECES := preload("res://scenes/cog_hq/factory_pieces.gd")
const _ELEVATOR := preload("res://scenes/cog_hq/factory_elevator.gd")
const _VERSIONS := preload("res://scenes/cog_hq/factory_versions.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _HELPERS := preload("res://scenes/cog_hq/factory_helpers.gd")

const META := "made_factory"
## A copied zone keeps its number in the last three digits.
const COPY := 1000
const FIRST_DOOR := 91000
const _DOOR_ZONE := 500
const _SPARE_ZONE := 900
## The buttons in the Lobby, the Duct Room and the Oil Room. The Cogs hold those doors now.
const _OLD_BUTTONS: Array[int] = [30076, 60118, 10039]
const _THINGS: PackedStringArray = ["goon-", "stomper-", "button-", "crate-", "gagBarrel-", "healBarrel-", "beanBarrel-", "battleBlocker-", "goonClipPlane-", "trigger-", "nodepath-", "path-", "grid-", "lift-", "door-", "gear-", "paintMixer-", "conveyorBelt-"]
## The silo a run ends in, the bridge doorway the other silo has, and the Foreman's lock.
const _SILOS := {
	"west_silo": {"own": 128, "other": 130, "button": 60104, "door": 10002},
	"east_silo": {"own": 130, "other": 128, "button": 60105, "door": 60095},
}
const FOREMAN_DOOR := 60094


static func place(map: Node3D) -> void:
	var host := map.get_parent()
	if Engine.is_editor_hint() or host == null or host.scene_file_path.get_file() != "sellbot_factory.tscn":
		return
	if int(_ELEVATOR.layout) < 0:
		_ELEVATOR.layout = _MAKER.pick(int(_ELEVATOR.entrance))
	var made := _MAKER.make(int(_ELEVATOR.layout))
	if made.is_empty():
		return
	_build(map, made)
	_tint(map, _MAKER.TINTS[_MAKER.kind_of(int(made["number"]))])
	host.set_meta(META, made)


## Each Factory has its own color of light. The new rooms bring their own.
static func _tint(node: Node, tint: Color, done: Dictionary = {}) -> void:
	if tint == Color.WHITE:
		return
	for child: Node in node.get_children():
		if String(child.name).begins_with("NewRoom") or String(child.name).begins_with("HelperSign"):
			continue
		if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
			var mesh := child as MeshInstance3D
			for index: int in mesh.mesh.get_surface_count():
				var paint := mesh.get_active_material(index) as BaseMaterial3D
				if paint == null:
					continue
				if not done.has(paint):
					var fresh := paint.duplicate() as BaseMaterial3D
					fresh.albedo_color = Color(paint.albedo_color.r * tint.r, paint.albedo_color.g * tint.g, paint.albedo_color.b * tint.b, paint.albedo_color.a)
					done[paint] = fresh
				if mesh.material_override != null:
					mesh.material_override = done[paint]
				else:
					mesh.set_surface_override_material(index, done[paint])
		_tint(child, tint, done)


static func made_in(host: Node) -> Dictionary:
	if host == null:
		return {}
	return host.get_meta(META, {})


static func _build(map: Node3D, made: Dictionary) -> void:
	var zones := _PIECES.zones_of(map)
	var holder := zones[3].get_parent() as Node3D
	# The zones hang from a node that has Z up.
	var tilt := _PIECES.in_map(holder)
	var back := tilt.affine_inverse()
	var pieces: Array = made["pieces"]
	var last := pieces.size() - 1
	var helper := _HELPERS.template(map)
	_add_new_rooms(zones, holder, pieces)
	# Copies come off the map before any room is cut or moved.
	var used: Dictionary[int, bool] = {}
	for index in pieces.size():
		var piece: Dictionary = pieces[index]
		var room: Dictionary = _PIECES.ROOMS[piece["id"]]
		var own: Array[int] = []
		var views: Array[int] = []
		for number: int in room["zones"]:
			own.append(COPY * (index + 1) + number if used.has(number) else number)
			if used.has(number):
				_copy(zones, holder, number, own[-1])
			used[number] = true
		if index != last:
			var scenery: Array = (room.get("scenery", []) as Array).duplicate()
			if bool(room.get("yard", false)):
				scenery.append_array(_PIECES.YARD)
			for number: int in scenery:
				views.append(COPY * (index + 1) + number)
				_copy(zones, holder, number, views[-1])
		piece["zones"] = own
		piece["views"] = views
	var silo: Dictionary = _SILOS[made["silo"]]
	var stay: Array[int] = [12, 38, 60, 61, 128, 129, 130]
	stay.append_array(_PIECES.YARD)
	(pieces[last]["views"] as Array[int]).assign(stay.filter(func(number: int) -> bool: return not (pieces[last]["zones"] as Array).has(number)))
	for index in pieces.size():
		var piece: Dictionary = pieces[index]
		var room: Dictionary = _PIECES.ROOMS[piece["id"]]
		var stand: Dictionary[int, Node3D] = {}
		for place_in in (room["zones"] as Array).size():
			stand[int(room["zones"][place_in])] = zones[int(piece["zones"][place_in])]
		_PIECES.prepare(stand, String(piece["id"]))
		_VERSIONS.swap_barrels(piece, stand, _PIECES)
		if room.has("out"):
			_HELPERS.stand(zones[int(piece["zones"][0])], String(piece["id"]), _PIECES.doorway(room["out"]), helper, _PIECES)
		if bool(room.get("yard", false)):
			piece["views"].append(_shut_yard(zones, holder, index, room))
		if index == last:
			continue
		var at: Transform3D = piece["at"]
		for number: int in piece["zones"] + piece["views"]:
			zones[number].set_meta("map_place", _PIECES.in_map(zones[number]))
			zones[number].transform = back * at * tilt * zones[number].transform
			used[number] = true
	for number: int in stay:
		used[number] = true
	if helper != null:
		helper.free()
	_swap_other_silo(zones, silo)
	for row: int in _MAKER.NEW_ROWS:
		var spec: Dictionary = _MAKER.NEW_ROWS[row]
		if zones.has(int(spec["zone"])):
			_stand_row(zones[int(spec["zone"])], int(spec["node"]), spec["at"], String(spec["way"]))
	for piece: Dictionary in pieces:
		_move_rows(zones, piece)
	_drop_buttons(map)
	for number in zones:
		if number < COPY and not used.has(number):
			zones[number].free()
	var doors: Array = made["doors"]
	for index in doors.size():
		doors[index]["zone"] = _DOOR_ZONE + index
		doors[index]["id"] = FIRST_DOOR + index
		_stand_door(holder, doors[index])


## A room that was never in the map gets a zone of its own to stand in.
static func _add_new_rooms(zones: Dictionary[int, Node3D], holder: Node3D, pieces: Array) -> void:
	for piece: Dictionary in pieces:
		var room: Dictionary = _PIECES.ROOMS[piece["id"]]
		if not room.has("new"):
			continue
		var zone := Node3D.new()
		zone.name = "ZONE%d" % int(room["zones"][0])
		zone.transform = _PIECES.in_map(holder).affine_inverse()
		holder.add_child(zone)
		zones[int(room["zones"][0])] = zone
		var made := _NEW.make(int(room["new"]), int(piece.get("version", 0)))
		made.name = "NewRoom%d" % int(room["new"])
		zone.add_child(made)


static func _copy(zones: Dictionary[int, Node3D], holder: Node3D, number: int, named: int) -> void:
	var twin := zones[number].duplicate() as Node3D
	twin.name = "ZONE%d" % named
	holder.add_child(twin)
	var drop: Array[Node] = []
	_find_things(twin, drop)
	for thing in drop:
		thing.free()
	zones[named] = twin


## A copy is only a room to look at or walk through. What moves stays in the first one.
static func _find_things(node: Node, found: Array[Node]) -> void:
	for child in node.get_children():
		var called := String(child.name)
		var thing := false
		for start in _THINGS:
			if called.begins_with(start):
				thing = true
				break
		if thing:
			found.append(child)
		else:
			_find_things(child, found)


## The buildings round the yard have a gap for every doorway. The ones this room
## does not use are shut.
static func _shut_yard(zones: Dictionary[int, Node3D], holder: Node3D, index: int, room: Dictionary) -> int:
	var number := COPY * (index + 1) + _SPARE_ZONE
	var zone := Node3D.new()
	zone.name = "ZONE%d" % number
	holder.add_child(zone)
	zones[number] = zone
	var taken: Array[int] = []
	for key: String in ["in", "out"]:
		if room.get(key) is String:
			taken.append((room[key] as String).left(-1).to_int())
	for spec: Variant in room.get("shut", []):
		if spec is String:
			taken.append((spec as String).left(-1).to_int())
	for spec: String in _PIECES.YARD_DOORS:
		if not taken.has(spec.left(-1).to_int()):
			_PIECES.put(zone, _PIECES.shuttered(_PIECES.doorway(spec)))
	return number


## Only one silo is climbed. The bridge to the other one is shuttered.
static func _swap_other_silo(zones: Dictionary[int, Node3D], silo: Dictionary) -> void:
	var zone: Node3D = zones[int(silo["other"])]
	for child in zone.find_children("door-*", "", true, false):
		var where := (child as Node3D).transform
		var above := child.get_parent() as Node3D
		while above != zone:
			where = above.transform * where
			above = above.get_parent() as Node3D
		child.free()
		where.basis = where.basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5)
		zone.add_child(_PIECES.shuttered(where))


## The rows of a second version have other places.
static func _move_rows(zones: Dictionary[int, Node3D], piece: Dictionary) -> void:
	var posts := _VERSIONS.posts(piece)
	for node: int in posts:
		for number: int in piece["zones"]:
			var old := zones[number].find_child("nodepath-%d" % node, true, false)
			if old == null:
				continue
			old.name = "moved-%d" % node
			_stand_row(zones[number], node, posts[node][0], String(posts[node][1]))
			break


static func _stand_row(zone: Node3D, node: int, at: Vector3, way: String) -> void:
	var marker := Node3D.new()
	marker.name = "nodepath-%d" % node
	var where := _PIECES.doorway([at.x, at.y, at.z, way])
	# The map's markers have Z up, and look along Y.
	where.basis = where.basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5)
	marker.transform = _original(zone).affine_inverse() * where
	zone.add_child(marker)


## A zone's place on the map. Its copy in the model file never moves.
static func _original(zone: Node3D) -> Transform3D:
	return zone.get_meta("map_place", _PIECES.in_map(zone))


static func _drop_buttons(map: Node3D) -> void:
	for id in _OLD_BUTTONS:
		var button := map.find_child("button-%d" % id, true, false) as Node3D
		if button == null:
			continue
		for child in button.get_children():
			if String(child.name).begins_with("battleBlocker-"):
				child.reparent(button.get_parent())
		button.free()


static func _stand_door(holder: Node3D, door: Dictionary) -> void:
	var zone := Node3D.new()
	zone.name = "ZONE%d" % int(door["zone"])
	zone.transform = _PIECES.in_map(holder).affine_inverse() * (door["at"] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	var root := Node3D.new()
	root.name = "door-%d" % int(door["id"])
	zone.add_child(root)
	holder.add_child(zone)


## The locks a door starts with, by door number: which arms, and the Cog row or the
## button that opens each one.
static func locks(made: Dictionary) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	for door: Dictionary in made.get("doors", []):
		var own := {}
		if bool(door["start"]):
			own[1] = {"buttons": [30040, 60102]}
		var rows: Array = door["rows"]
		for index in rows.size():
			own[1 if rows.size() == 1 else index * 2] = {"row": int(rows[index])}
		if not own.is_empty():
			found[int(door["id"])] = own
	var silo: Dictionary = _SILOS[made["silo"]]
	var silo_rows: Array = (made["pieces"] as Array)[-1]["rows"]
	found[int(silo["door"])] = {1: {"row": int(silo_rows[0])}}
	found[FOREMAN_DOOR] = {1: {"buttons": [int(silo["button"])]}}
	found[30018] = {1: {"buttons": [60103]}}
	return found
