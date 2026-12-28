extends "res://scenes/cog_hq/protobot_place.gd"

## What the four Protobot buildings share. A run is a row of rooms with a door between
## each two, and protobot_maker.gd says which. The node in the scene is the first room
## and leads the run. It brings every other room in as another copy of the building
## that room is from, moved along, with all the other rooms taken out. So each room
## only ever works with the places of its own building.

const MAKER := preload("res://scenes/cog_hq/protobot_maker.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _HELP := preload("res://scenes/cog_hq/help_buttons.gd")
const _LABEL := preload("res://scenes/cog_hq/barrel_label.gd")
const _TANK := preload("res://assets/cogs/bosses/gag_tank.glb")
const _PALE := Color(0.8, 0.92, 1.0)
const _HIGH := 11.7
const _FRONT: Array[Dictionary] = [{"at": Vector3(0, 0, 0), "out": Vector3(0, 1, 0), "wide": 14.0}]
const _WAYS: Array[String] = ["hall", "works", "chamber", "concept"]

## Which building this is a copy of, and which of its rooms.
var building := 0
var part := 0
## The room is set up in one of two ways.
var version := 0
var harm := 0
## Everyone in the group rolls the same dice.
var dice_seed := 0
var before := ""
## True once the helper button of this room is pressed.
var safe := false
## The first room, which leads the run.
var lead: Node3D

var _stock: Array[Dictionary] = []
var _barrels: Array[Node3D] = []
# What only the first room keeps: the run, its rooms, and the solid in each doorway.
var _run: Array = []
var _rooms: Array[Node3D] = []
var _bodies: Array[StaticBody3D] = []
var _stop: StaticBody3D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if lead == null:
		lead = self
		harm = MAKER.HARM[building]
	_keep_part()
	_use_painted_light()
	_block_part()
	_name_door()
	_set_up()
	_place_barrels()
	if lead != self:
		return
	_rooms.append(self)
	_bodies.append(_wall(Vector3(14, 12, 2), Vector3(0, 6, 2)))
	# Until the server has said which rooms come next, nobody walks off the end.
	_stop = _wall(Vector3(14, 12, 2), Vector3(0, 6, -MAKER.span(building, part).y))
	if trip == _WAYS[building] + " in":
		_lift("Gate0", _HIGH, false)
	_bring_rooms()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	var scene := lead.get_parent()
	var body := scene.get_node_or_null("Player") as CharacterBody3D if scene != null else null
	var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if body == null or toon == null:
		return
	if lead == self:
		_bring_rooms()
		_run_gates(-body.global_position.z)
	var here := to_local(body.global_position)
	var free := not bool(lead.get("_leaving")) and not bool(toon.call("battle_busy"))
	_run_room(delta, toon, body, here, free and _inside(here))
	if not free:
		return
	_check_barrels(toon, body.global_position)
	if lead == self and _door_at(_FRONT) == 0:
		_go_through("Gate0", _HIGH, _WAYS[building] + " out")


## Sets up this one room. Its models are there by now.
func _set_up() -> void:
	pass


## Moves what moves. The Toon may only be hurt or pushed when `free` is true. `here` is
## where they stand, in the places of this building.
func _run_room(_delta: float, _toon: Node, _body: CharacterBody3D, _here: Vector3, _free: bool) -> void:
	pass


## True once the puzzle in this room is solved.
func room_done() -> bool:
	return false


## The helper button was pressed. Quiet is for a Toon who comes in afterward.
func shut(_quiet: bool) -> void:
	safe = true


# The run


## The number of a trip comes from the server, so a Toon who gets here without a ride
## has to wait for it.
func _bring_rooms() -> void:
	if not _run.is_empty():
		return
	var number := _TRIPS.run_number(_file())
	if number <= 0:
		return
	_run = MAKER.plan(building, number)
	_stop.queue_free()
	var help := _HELP.new()
	help.name = "HelpButtons"
	help.hazards = self
	add_child(help)
	for index: int in range(1, _run.size()):
		var spot: Dictionary = _run[index]
		var model := MAKER.scene(int(spot["building"])).instantiate() as Node3D
		model.set_script(MAKER.script(int(spot["building"])))
		model.name = "Room%d" % index
		model.position.z = -float(spot["shift"])
		model.set("part", int(spot["room"]))
		model.set("version", posmod(hash(number * 7 + index), 2))
		model.set("harm", MAKER.HARM[building])
		model.set("dice_seed", number * 31 + index)
		model.set("before", String(MAKER.ROOMS[int(_run[index - 1]["building"])][int(_run[index - 1]["room"])]["back"]))
		model.set("lead", self)
		add_child(model)
		_rooms.append(model)
		_bodies.append(_wall(Vector3(14, 12, 2), Vector3(0, 6, -float(spot["door"]))))
		_add_help(help, index)


## An arch and a button by the way out of a room with traps in it.
func _add_help(help: Node3D, index: int) -> void:
	var spot: Dictionary = _run[index]
	var spec: Dictionary = MAKER.ROOMS[int(spot["building"])][int(spot["room"])]
	if not spec.has("help"):
		return
	var way_out := Node3D.new()
	way_out.name = "WayOut"
	var frame := Node3D.new()
	frame.name = "DoorFrame"
	frame.rotation.y = PI
	way_out.add_child(frame)
	_rooms[index].add_child(way_out)
	way_out.position.z = -MAKER.span(int(spot["building"]), int(spot["room"])).y
	help.call("add", "proto%d" % index, String(spec["done"]), _rooms[index], way_out, Vector3(0.0, 0.05, float(spec["help"])))


## help_buttons.gd calls this once a room is made safe.
func shut_room(key: String, quiet: bool) -> void:
	var index := key.trim_prefix("proto").to_int()
	if index > 0 and index < _rooms.size():
		_rooms[index].call("shut", quiet)


func _file() -> String:
	return _TRIPS.PROTO_HALLS[building]


## True once a toon can see through this door, or stands past it.
func gate_open(index: int) -> bool:
	return index < _bodies.size() and (_bodies[index] == null or -_lead_z() > float(_run[index]["door"]))


## The last Cog is beaten and the cards are closed.
func win_leave() -> void:
	if _leaving:
		return
	_leaving = true
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null:
		await toon.call("leave_by_hole")
		if not is_inside_tree():
			return
	trip = _WAYS[building] + " out"
	ToonLoading.change_to(_YARD)


## The maze walls of the run, so the camera can look over them.
func camera_skips() -> CollisionObject3D:
	for room: Node3D in _rooms:
		if room.get("maze_body") != null:
			return room.get("maze_body") as CollisionObject3D
	return null


## How far the camera has risen over a maze for a toon this far north, 0 to 1.
func maze_view(north: float) -> float:
	var room := _maze()
	return float(room.call("rise", north + room.position.z)) if room != null else 0.0


## Where the walls over the maze's two doorways are, for the camera.
func maze_ends() -> Vector2:
	var room := _maze()
	return Vector2(-260.5, -173.5) + Vector2.ONE * (room.position.z if room != null else 0.0)


func _maze() -> Node3D:
	for room: Node3D in _rooms:
		if room.get("maze_body") != null:
			return room
	return null


# One room


## Takes every other room of the building out of this copy.
func _keep_part() -> void:
	var reach := MAKER.span(building, part) - Vector2(2.0, 2.0)
	var top := get_node_or_null("floor")
	if top == null:
		return
	for piece: Node in top.get_children():
		if not (piece is Node3D):
			continue
		var wanted := String(piece.name)
		var stays := false
		if wanted.begins_with("elevator"):
			stays = lead == self
		elif wanted.length() > 1 and wanted[0] == "R" and wanted.substr(1).is_valid_int():
			stays = wanted.substr(1).to_int() == part + 1
		elif _roams(wanted) >= 0:
			stays = _roams(wanted) == part
		else:
			var north := _middle_of(piece as Node3D)
			stays = north >= reach.x and north < reach.y
		if not stays:
			top.remove_child(piece)
			piece.free()


## The room of a piece that is not modeled where it belongs, or -1.
func _roams(_wanted: String) -> int:
	return -1


static func _middle_of(piece: Node3D) -> float:
	var mesh := piece as MeshInstance3D
	return piece.position.y + (mesh.get_aabb().get_center().y if mesh != null and mesh.mesh != null else 0.0)


## The solids of this room only.
func _block_part() -> void:
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAKER.plan_file(building)))
	if not (plan is Dictionary):
		return
	var reach := MAKER.span(building, part) - Vector2(2.0, 2.0)
	if part == MAKER.ROOMS[building].size() - 1:
		reach.y += 20.0
	var body := StaticBody3D.new()
	body.name = "ProtoSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	for row: Array in (plan as Dictionary).get("solid", []):
		if -float(row[5]) < reach.x or -float(row[5]) >= reach.y:
			continue
		var box := BoxShape3D.new()
		box.size = Vector3(row[0], row[1], row[2])
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(row[3], row[4], row[5])
		body.add_child(shape)
	add_child(body)


## The name over the door on the way in, and what its back says.
func _name_door() -> void:
	var south := Vector3(0, -1, 0)
	var north := Vector3(0, 1, 0)
	var spec: Dictionary = MAKER.ROOMS[building][part]
	if String(spec["kind"]) == "start":
		_letter(String(spec["name"]), Vector3(0, 1.1, 15.6), north, Vector2(20, 1.9))
		return
	var door := float(spec["door"])
	_letter(String(spec["name"]), Vector3(0, door - 3.1, 15.6), south, Vector2(23, 1.9))
	if before != "":
		_letter(before, Vector3(0, door + 3.1, 15.6), north, Vector2(23, 1.9), _PALE)
	if spec.has("hint"):
		_letter(String(spec["hint"]), Vector3(0, door - 2.2, 19.8), south, Vector2(30, 1.3), _PALE)


func _inside(here: Vector3) -> bool:
	var reach := MAKER.span(building, part)
	return -here.z > reach.x and -here.z < reach.y


# Doors


func _run_gates(north: float) -> void:
	var cogs := get_parent().get_node_or_null("StreetSuits")
	for index: int in range(1, _rooms.size()):
		# Nobody sees past a shut door. The door belongs to the room behind it.
		_rooms[index].visible = index == 1 or gate_open(index - 1)
		if _bodies[index] == null:
			continue
		var last: Dictionary = _run[index - 1]
		if int(last["cell"]) >= 0:
			if cogs == null or not bool(cogs.call("group_clear", int(last["cell"]))):
				continue
		elif String(last["kind"]) == "puzzle":
			if not bool(_rooms[index - 1].call("room_done")):
				continue
		elif absf(north - float(_run[index]["door"])) > 16.0:
			continue
		_bodies[index].queue_free()
		_bodies[index] = null
		_rooms[index].call("_lift", "Gate%d" % int(_run[index]["room"]), _HIGH, true)


func _wall(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child(body)
	return body


func _hurt(toon: Node, amount: int) -> void:
	var laff: Vector2i = toon.call("battle_hp")
	if laff.x > 1:
		toon.call("squish", mini(amount, laff.x - 1))


func _lead_z() -> float:
	var body := lead.get_parent().get_node_or_null("Player") as Node3D
	return body.global_position.z if body != null else 100.0


## How far north the toon is, in the places of this building.
func _toon_north() -> float:
	return position.z * float(lead != self) - _lead_z()


func _place_barrels() -> void:
	var floor_node := _part("floor")
	if floor_node == null:
		return
	var reach := MAKER.span(building, part)
	for spec: Dictionary in _stock:
		if (spec["at"] as Vector3).y < reach.x or (spec["at"] as Vector3).y > reach.y:
			continue
		var tank := _TANK.instantiate() as Node3D
		tank.name = "HallBarrel"
		floor_node.add_child(tank)
		tank.position = spec["at"]
		tank.rotation.z = -PI * 0.5
		tank.scale = Vector3.ONE * 0.5
		tank.set_meta("spec", spec)
		_LABEL.dress(tank, String(spec["kind"]), int(spec["track"]), int(spec["level"]))
		_barrels.append(tank)


## Every toon in the group can empty each barrel once, like in the other places.
func _check_barrels(toon: Node, here: Vector3) -> void:
	for tank: Node3D in _barrels:
		if not tank.visible or tank.global_position.distance_to(here) > 3.0:
			continue
		tank.visible = false
		var spec: Dictionary = tank.get_meta("spec")
		if String(spec["kind"]) == "healBarrel":
			toon.call("heal", int(spec["grab"]))
			continue
		var loadout: ToonLoadout = toon.call("battle_loadout")
		for _grab: int in int(spec["grab"]):
			if loadout == null or int(loadout.purchase(int(spec["track"]), int(spec["level"]))) <= 0:
				break


func _own_paint(piece: MeshInstance3D) -> StandardMaterial3D:
	if piece == null or piece.mesh == null:
		return null
	var paint := piece.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	piece.set_surface_override_material(0, paint)
	return paint


func _tint(wanted: String, color: Color) -> void:
	var paint := _own_paint(_part(wanted) as MeshInstance3D)
	if paint != null:
		paint.albedo_color = color


func _block_body(size: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	return body
