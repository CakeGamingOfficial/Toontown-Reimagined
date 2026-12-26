extends "res://scenes/cog_hq/protobot_place.gd"

## What the three Protobot buildings share: a row of rooms with a door
## between each two, barrels to empty, and traps that cost some laff.

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _LABEL := preload("res://scenes/cog_hq/barrel_label.gd")
const _TANK := preload("res://assets/cogs/bosses/gag_tank.glb")
const _PALE := Color(0.8, 0.92, 1.0)
const _HIGH := 11.7
const _FRONT: Array[Dictionary] = [{"at": Vector3(0, 0, 0), "out": Vector3(0, 1, 0), "wide": 14.0}]
const NOBODY := -1
const PUZZLE := -2

## Where each door stands, and what keeps it shut: a group of Cogs, a puzzle, or
## nobody. The first one is the way out.
var _gates: Array[Vector2i] = []
var _stock: Array[Dictionary] = []
var _way_out := ""
var _bodies: Array[StaticBody3D] = []
var _barrels: Array[Node3D] = []


func _name_gates(names: PackedStringArray, backs: PackedStringArray) -> void:
	var south := Vector3(0, -1, 0)
	var north := Vector3(0, 1, 0)
	_letter(names[0], Vector3(0, 1.1, 15.6), north, Vector2(20, 1.9))
	for index: int in range(1, _gates.size()):
		var y := float(_gates[index].x)
		_letter(names[index], Vector3(0, y - 3.1, 15.6), south, Vector2(23, 1.9))
		_letter(backs[index - 1], Vector3(0, y + 3.1, 15.6), north, Vector2(23, 1.9), _PALE)


func _shut_gates() -> void:
	for index: int in _gates.size():
		_bodies.append(_wall(Vector3(14, 12, 2), Vector3(0, 6, -float(_gates[index].x))))


func _puzzle_done(_gate: int = 0) -> bool:
	return false


## True once a toon can see through this door, or stands past it.
func gate_open(index: int) -> bool:
	return index < _bodies.size() and (_bodies[index] == null or _toon_north() > float(_gates[index].x))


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
	trip = _way_out
	ToonLoading.change_to(_YARD)


# Doors


func _run_gates(north: float) -> void:
	var cogs := get_parent().get_node_or_null("StreetSuits")
	for index: int in range(1, _gates.size()):
		if _bodies[index] == null:
			continue
		var gate := _gates[index]
		if gate.y == PUZZLE:
			if not _puzzle_done(index):
				continue
		elif gate.y == NOBODY:
			if absf(north - float(gate.x)) > 16.0:
				continue
		elif cogs == null or not bool(cogs.call("group_clear", gate.y)):
			continue
		_bodies[index].queue_free()
		_bodies[index] = null
		_lift("Gate%d" % index, _HIGH, true)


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


func _toon_north() -> float:
	var body := get_parent().get_node_or_null("Player") as Node3D
	return -body.global_position.z if body != null else -100.0


func _place_barrels() -> void:
	var floor_node := _part("floor")
	if floor_node == null:
		return
	for spec: Dictionary in _stock:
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
