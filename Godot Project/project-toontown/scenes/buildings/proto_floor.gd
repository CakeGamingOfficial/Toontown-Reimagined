extends Node3D

## The moving parts of a Protobot building's three floors: the test lab, the
## assembly line and the launch room. The rooms carry their own light in their
## vertex colors. Room axes in here are Panda's, X across, Y towards the exit
## elevator and Z up, unless a line says otherwise.

const _LIGHT := preload("res://scenes/chars/painted_light.gd")
const _HEADS := "res://assets/cogs/heads/%s.glb"
const _BELT_SPEED := 3.2
## One belt picture covers this much belt.
const _BELT_PICTURE := 6.0
const _BELT_END := 38.0
const _CRASH_FROM := -16.0
const _CRASH_AT := 12.0
## Panda's axes in Godot, for something that stands on a node of the room.
const _STAND := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

## What stops a toon, as [size, middle] in Godot's axes. The elevators bring
## their own walls, so the doorways are left open.
const _SOLID := {
	"lobby": [
		[Vector3(80, 2, 60), Vector3(0, -1, 0)],
		[Vector3(30, 24, 2), Vector3(-23, 12, 31)], [Vector3(30, 24, 2), Vector3(23, 12, 31)],
		[Vector3(30, 24, 2), Vector3(-23, 12, -31)], [Vector3(30, 24, 2), Vector3(23, 12, -31)],
		[Vector3(2, 24, 60), Vector3(-39, 12, 0)], [Vector3(2, 24, 60), Vector3(39, 12, 0)],
		[Vector3(16.4, 14, 51.6), Vector3(-29.8, 7, 0.5)], [Vector3(16.4, 14, 51.6), Vector3(29.8, 7, 0.5)],
	],
	"hall": [
		[Vector3(34, 2, 80), Vector3(0, -1, 0)],
		[Vector3(10, 24, 2), Vector3(-13, 12, 41)], [Vector3(10, 24, 2), Vector3(13, 12, 41)],
		[Vector3(10, 24, 2), Vector3(-13, 12, -41)], [Vector3(10, 24, 2), Vector3(13, 12, -41)],
		[Vector3(2, 24, 80), Vector3(-15.7, 12, 0)], [Vector3(2, 24, 80), Vector3(15.7, 12, 0)],
	],
	"office": [
		[Vector3(72, 2, 75), Vector3(0, -1, 0)],
		[Vector3(28, 24, 2), Vector3(-22, 12, 38.5)], [Vector3(28, 24, 2), Vector3(22, 12, 38.5)],
		[Vector3(28, 24, 2), Vector3(-22, 12, -38.5)], [Vector3(28, 24, 2), Vector3(22, 12, -38.5)],
		[Vector3(2, 24, 75), Vector3(-36, 12, 0)], [Vector3(2, 24, 75), Vector3(36, 12, 0)],
		[Vector3(10.6, 14, 62.8), Vector3(-30, 7, -1)], [Vector3(10.6, 14, 62.8), Vector3(30, 7, -1)],
	],
}

var _kind := ""
var _age := 0.0
var _model: Node3D
var _belt: BaseMaterial3D
## Each thing on a belt: its node and how far along it started.
var _riders: Array[Dictionary] = []
var _floaters: Array[Node3D] = []
var _bubbles: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _gears: Array[Node3D] = []
var _beams: Array[Node3D] = []
var _buggy: Node3D
var _giant: Node3D


## room is the floor's model. Everything added goes under it.
func dress(room: Node3D, kind: String) -> void:
	_kind = kind
	_model = room
	name = "ProtoFloor"
	room.add_child(self)
	_use_painted_light(room)
	_block()
	for item: Node in room.find_children("*", "Node3D", true, false):
		var part := item as Node3D
		var label := String(part.name)
		if label.begins_with("Arm"):
			_arms.append(part)
		elif label.begins_with("Gear"):
			_gears.append(part)
		elif label.begins_with("Bubble"):
			_bubbles.append(part)
		elif label.begins_with("Beam"):
			_beams.append(part)
	match kind:
		"lobby":
			_fill_lab()
		"hall":
			_load_belts()
		"office":
			_fill_cases()
	for part: Node3D in _arms + _gears + _beams:
		part.set_meta("rest", part.basis)
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	match _kind:
		"lobby":
			_run_lab()
		"hall":
			_run_line()
		"office":
			_run_launch()


func _use_painted_light(room: Node3D) -> void:
	for item: Node in room.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if part.mesh == null:
			continue
		for index: int in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(index) as BaseMaterial3D
			if paint == null:
				continue
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if paint.resource_name == "belt":
				_belt = paint


func _block() -> void:
	var body := StaticBody3D.new()
	body.name = "ProtoSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	for row: Array in _SOLID.get(_kind, []):
		var box := BoxShape3D.new()
		box.size = row[0]
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = row[1]
		body.add_child(shape)
	_model.add_child(body)


func _part(wanted: String) -> Node3D:
	return _model.find_child(wanted, true, false) as Node3D


## A real Protobot head, standing on its own neck. It looks towards Godot's +Z.
func _head(code: String, size: float) -> Node3D:
	var packed := load(_HEADS % code) as PackedScene
	if packed == null:
		return null
	var holder := Node3D.new()
	var head := packed.instantiate() as Node3D
	head.scale = Vector3.ONE * size
	_LIGHT.use(head)
	holder.add_child(head)
	for item: Node in head.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return holder


func _fill_lab() -> void:
	var codes: PackedStringArray = ["rd", "lr", "bt", "tk"]
	for index: int in codes.size():
		var tube := _part("Glass%d" % (index + 1))
		var head := _head(codes[index], 2.1)
		if tube == null or head == null:
			continue
		var float_at := Node3D.new()
		float_at.basis = _STAND
		tube.add_child(float_at)
		float_at.add_child(head)
		_floaters.append(head)
	_buggy = _part("Buggy")
	var driver := _head("td", 0.95)
	if _buggy != null and driver != null:
		driver.transform = Transform3D(_STAND * Basis(Vector3.UP, PI), Vector3(0.0, -1.5, 5.8))
		_buggy.add_child(driver)


func _run_lab() -> void:
	for index: int in _floaters.size():
		var head := _floaters[index]
		head.position.y = 3.2 + sin(_age * 0.8 + float(index) * 1.7) * 0.7
		head.rotation.y = -PI * 0.5 + sin(_age * 0.35 + float(index)) * 0.9
	for index: int in _bubbles.size():
		var climb := fposmod(_age * 0.22 + float(index) * 0.37, 1.0)
		_bubbles[index].position.z = 3.4 + climb * 10.0
	if _buggy == null:
		return
	# Off it goes, into the wall, a moment to think about it, and back again.
	var clock := fposmod(_age, 11.0)
	var along := _CRASH_FROM
	var squash := 0.0
	if clock > 2.0 and clock <= 3.6:
		along = lerpf(_CRASH_FROM, _CRASH_AT, pow((clock - 2.0) / 1.6, 2.0))
	elif clock > 3.6 and clock <= 6.0:
		var since := clock - 3.6
		squash = exp(-since * 4.0) * cos(since * 22.0)
		along = _CRASH_AT - absf(squash) * 0.8
	elif clock > 6.0 and clock <= 10.4:
		along = lerpf(_CRASH_AT, _CRASH_FROM, smoothstep(6.0, 10.4, clock))
	_buggy.position.y = along
	_buggy.scale = Vector3(1.0 + squash * 0.12, 1.0 - squash * 0.2, 1.0 + squash * 0.14)


func _load_belts() -> void:
	var codes: PackedStringArray = ["bt", "rd", "td", "lr", "ts", "tk"]
	var torso := _part("PropTorso")
	var crate := _part("PropCrate")
	for side: int in 2:
		var x := -27.0 if side == 0 else 27.0
		for index: int in 12:
			var rider: Node3D = null
			if index % 2 == 0:
				rider = _head(codes[(index / 2 + side * 3) % codes.size()], 1.35)
				if rider != null:
					# Turned to look at the toons on the walkway.
					rider.basis = Basis(Vector3.UP, PI * 0.5 if side == 0 else -PI * 0.5)
			elif torso != null and crate != null:
				rider = (torso if index % 4 == 1 else crate).duplicate() as Node3D
				rider.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)) * Basis(Vector3(0, 0, 1), PI * 0.5 if side == 0 else -PI * 0.5)
			_ride(rider, Vector3(x, 4.2, 0.0), float(index) * _BELT_END * 2.0 / 12.0)
		for index: int in 6:
			if crate != null:
				var box := crate.duplicate() as Node3D
				box.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
				_ride(box, Vector3(x * 1.42, -16.0, 0.0), float(index) * _BELT_END * 2.0 / 6.0)
	for prop: Node3D in [torso, crate]:
		if prop != null:
			prop.visible = false


func _ride(rider: Node3D, at: Vector3, start: float) -> void:
	if rider == null:
		return
	add_child(rider)
	rider.visible = true
	rider.position = at
	_riders.append({"node": rider, "start": start})


func _run_line() -> void:
	if _belt != null:
		_belt.uv1_offset.y = -fposmod(_age * _BELT_SPEED / _BELT_PICTURE, 1.0)
	for row: Dictionary in _riders:
		var rider: Node3D = row["node"]
		rider.position.z = _BELT_END - fposmod(float(row["start"]) + _age * _BELT_SPEED, _BELT_END * 2.0)
	for index: int in _arms.size():
		# Down to tap whatever is passing, then up out of the way.
		var tap := pow(maxf(sin(_age * 1.55 + float(index) * 1.3), 0.0), 3.0)
		var arm := _arms[index]
		var lean := (0.2 - tap * 0.26) * (1.0 if arm.position.x < 0.0 else -1.0)
		arm.basis = (arm.get_meta("rest") as Basis) * Basis(Vector3(0, 1, 0), -lean)
	for index: int in _gears.size():
		var turn := _age * 0.5 * (1.0 if index % 2 == 0 else -1.0)
		_gears[index].basis = (_gears[index].get_meta("rest") as Basis) * Basis(Vector3(1, 0, 0), turn + (0.0 if index % 2 == 0 else PI / 12.0))


func _fill_cases() -> void:
	var codes: PackedStringArray = ["rd", "td", "bt", "ts"]
	for index: int in codes.size():
		var glass := _part("Case%d" % (index + 1))
		var head := _head(codes[index], 1.45)
		if glass == null or head == null:
			continue
		var stand := Node3D.new()
		stand.basis = _STAND
		stand.position.z = 0.5
		glass.add_child(stand)
		stand.add_child(head)
		_floaters.append(head)
	_giant = _part("BigHead")


func _run_launch() -> void:
	for index: int in _floaters.size():
		_floaters[index].rotation.y = -PI * 0.5 + sin(_age * 0.4 + float(index) * 1.4) * 0.7
	if _giant != null:
		# It looks slowly around the room, with a jerk now and then.
		var jerk := 0.05 * sin(_age * 31.0) if fposmod(_age, 7.0) < 0.35 else 0.0
		_giant.rotation = Vector3(0.1, 0.0, sin(_age * 0.45) * 0.22 + jerk)
	for index: int in _beams.size():
		var beam := _beams[index]
		beam.basis = Basis(Vector3(0, 0, 1), sin(_age * 0.6 + float(index) * PI) * 0.16) * (beam.get_meta("rest") as Basis)
