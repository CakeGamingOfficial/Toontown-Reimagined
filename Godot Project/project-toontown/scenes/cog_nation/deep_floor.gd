extends "res://scenes/buildings/proto_floor.gd"

## The moving parts of a Cog Stronghold's floors: the presses, the molten metal, and the cases
## the Cogs keep their heads in. Also what stops a Toon in there, and the department's color on
## the banners. On Red Tape Row these are stamps, shredders
## and drawers. The rooms are made by strongholds.py and row_rooms.py in tools/pipeline_pass.

const _CREEP := 0.02
const _FALL := -0.55
const _BELT := 0.12
const _SLAM := 3.4
## How fast the shredders turn, and how far and how long a drawer comes out.
const _GRIND := 1.6
const _PULL := 5.6
const _OPENS := 9.0
## A drawer this close to the camera stays shut, so that it never hides a battle.
const _CLEAR := 11.0
const _UP := 4.2
const _DOWN := -1.7
## A Toon this close to a press hears it.
const _EARSHOT := 32.0
const _THUD := "res://assets/audio/battle/AA_drop_safe_miss.ogg"
const _COATS: Dictionary[String, Color] = {
	"s": Color(0.72, 0.30, 0.34), "m": Color(0.27, 0.62, 0.42), "l": Color(0.32, 0.47, 0.76), "c": Color(0.66, 0.45, 0.27), "p": Color(0.93, 0.55, 0.22),
}
const _STAFF: Dictionary[String, Array] = {
	"s": ["nd", "tf", "m", "mh"], "m": ["bc", "nc", "ls", "rb"], "l": ["dt", "ac", "bs", "bw"], "c": ["mm", "ds", "hh", "tbc"], "p": ["rd", "td", "bt", "cl"],
}
## As [size, middle], in Godot's axes. The lifts bring their own walls.
const _STOPS := {
	"lobby": [
		[Vector3(44, 2, 36), Vector3(0, -1, 0)], [Vector3(2, 24, 36), Vector3(-20.6, 12, 0)], [Vector3(2, 24, 36), Vector3(20.6, 12, 0)],
		[Vector3(44, 24, 2), Vector3(0, 12, 16.9)], [Vector3(14, 24, 2.6), Vector3(-15, 12, -15.6)], [Vector3(14, 24, 2.6), Vector3(15, 12, -15.6)],
		[Vector3(2.8, 6, 9), Vector3(-17.6, 3, 7)], [Vector3(2.8, 6, 9), Vector3(17.6, 3, 7)],
	],
	"press": [[Vector3(10, 24, 80), Vector3(-24.0, 12, 0)], [Vector3(10, 24, 80), Vector3(24.0, 12, 0)]],
	"forge": [[Vector3(12, 24, 80), Vector3(-23.2, 12, 0)], [Vector3(12, 24, 80), Vector3(23.2, 12, 0)]],
	"store": [[Vector3(10, 24, 80), Vector3(-24.2, 12, 0)], [Vector3(10, 24, 80), Vector3(24.2, 12, 0)]],
	"office": [
		[Vector3(74, 2, 77), Vector3(0, -1, 0)], [Vector3(13, 24, 77), Vector3(-30.4, 12, 0)], [Vector3(13, 24, 77), Vector3(30.4, 12, 0)],
		[Vector3(28, 24, 3), Vector3(-22, 12, 37.2)], [Vector3(28, 24, 3), Vector3(22, 12, 37.2)], [Vector3(28, 24, 3), Vector3(-22, 12, -37.2)], [Vector3(28, 24, 3), Vector3(22, 12, -37.2)],
	],
}
const _ENDS := [
	[Vector3(58, 2, 82), Vector3(0, -1, 0)],
	[Vector3(20, 24, 3), Vector3(-18, 12, 39.7)], [Vector3(20, 24, 3), Vector3(18, 12, 39.7)], [Vector3(20, 24, 3), Vector3(-18, 12, -39.7)], [Vector3(20, 24, 3), Vector3(18, 12, -39.7)],
]

var _presses: Array[Node3D] = []
var _melts: Array[StandardMaterial3D] = []
var _slammed: Array[bool] = []
var _rolls: Array[Node3D] = []
var _drawers: Array[Node3D] = []


## room is the floor's model, and track says whose Stronghold it is.
func furnish(room: Node3D, kind: String, track: String) -> void:
	_kind = kind
	_model = room
	name = "DeepFloor"
	room.add_child(self)
	_use_painted_light(room)
	_stops()
	for item: Node in room.find_children("*", "Node3D", true, false):
		var part := item as Node3D
		var label := String(part.name)
		if label.begins_with("Press"):
			_presses.append(part)
			_slammed.append(false)
		elif label.begins_with("Molten"):
			_flow(part as MeshInstance3D, _FALL if label == "MoltenFall" else (_BELT if label == "MoltenBelt" else _CREEP))
		elif label.begins_with("Roll"):
			_rolls.append(part)
		elif label.begins_with("Drawer"):
			part.set_meta("home", part.position.x)
			_drawers.append(part)
		elif label == "Tint":
			_color(part as MeshInstance3D, _COATS.get(track, Color.WHITE))
	if kind == "store":
		_fill_heads(_STAFF.get(track, _STAFF["c"]))
	_process(0.0)


## The lift's own paint carries its light too.
func paint_lift(lift: Node3D) -> void:
	if lift != null:
		_use_painted_light(lift)


func _process(delta: float) -> void:
	_age += delta
	for paint: StandardMaterial3D in _melts:
		paint.uv1_offset.y = fposmod(_age * float(paint.get_meta("flow")), 1.0)
	for index: int in _floaters.size():
		var head := _floaters[index]
		head.position.y = float(head.get_meta("high")) + sin(_age * 0.9 + float(index) * 1.7) * 0.25
		head.rotation.y = float(head.get_meta("turn")) + sin(_age * 0.4 + float(index) * 1.4) * 0.5
	for index: int in _presses.size():
		_slam(index)
	# The two in a shredder turn towards each other.
	for index: int in _rolls.size():
		_rolls[index].rotation.z = _age * _GRIND * (1.0 if String(_rolls[index].name).substr(5, 1) == ("0" if _rolls[index].position.x > 0.0 else "1") else -1.0)
	for index: int in _drawers.size():
		_slide(_drawers[index], index)


func _slide(drawer: Node3D, index: int) -> void:
	var clock := fposmod(_age + float(index) * _OPENS * 0.3, _OPENS) / _OPENS
	var out := smoothstep(0.1, 0.25, clock) - smoothstep(0.72, 0.8, clock)
	var home := float(drawer.get_meta("home"))
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		var front := Vector3(home - signf(home) * (_PULL + 4.0), drawer.position.y, drawer.position.z)
		if camera.global_position.distance_to(_model.to_global(front)) < _CLEAR:
			out = 0.0
	drawer.position.x = home - signf(home) * out * _PULL


## Down with a bang, and then slowly up again. They take turns.
func _slam(index: int) -> void:
	var clock := fposmod(_age + float(index) * _SLAM * 0.375, _SLAM) / _SLAM
	var high := _UP
	if clock < 0.08:
		high = lerpf(_UP, _DOWN, pow(clock / 0.08, 2.0))
	elif clock < 0.25:
		high = _DOWN
	elif clock < 0.8:
		high = lerpf(_DOWN, _UP, smoothstep(0.25, 0.8, clock))
	_presses[index].position.y = high
	var down := clock >= 0.08 and clock < 0.25
	if down and not _slammed[index] and _age > 0.5:
		_bang(_presses[index])
	_slammed[index] = down


func _bang(press: Node3D) -> void:
	var camera := get_viewport().get_camera_3d()
	# A fight has enough noises of its own, so this stays in the background.
	if camera == null or _press_heard() or camera.global_position.distance_to(_model.global_position) > _EARSHOT * 2.0:
		return
	var sound := ToonAudio.effect_player()
	sound.stream = load(_THUD) as AudioStream
	sound.volume_db = -20.0
	press.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


## Only one press is heard at a time.
func _press_heard() -> bool:
	for press: Node3D in _presses:
		for child: Node in press.get_children():
			if child is AudioStreamPlayer:
				return true
	return false


func _stops() -> void:
	var body := StaticBody3D.new()
	body.name = "DeepSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var rows: Array = _STOPS.get(_kind, [])
	if _kind in ["press", "forge", "store"]:
		rows = rows + _ENDS
	for row: Array in rows:
		var box := BoxShape3D.new()
		box.size = row[0]
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = row[1]
		body.add_child(shape)
	_model.add_child(body)


func _flow(part: MeshInstance3D, speed: float) -> void:
	if part == null or part.mesh == null:
		return
	var paint := part.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.set_meta("flow", speed)
	part.set_surface_override_material(0, paint)
	_melts.append(paint)


func _color(part: MeshInstance3D, color: Color) -> void:
	if part == null or part.mesh == null:
		return
	for index: int in part.mesh.get_surface_count():
		var paint := part.mesh.surface_get_material(index).duplicate() as StandardMaterial3D
		paint.albedo_color = color
		part.set_surface_override_material(index, paint)


func _fill_heads(codes: Array) -> void:
	for index: int in 4:
		for side: String in ["L", "R"]:
			var stand := _part("Head%d%s" % [index, side])
			var head := _head(String(codes[(index + (2 if side == "R" else 0)) % codes.size()]), 3.3)
			if stand == null or head == null:
				continue
			stand.add_child(head)
			var drawer := _part("Drawer%d%s" % [index, side])
			if drawer != null:
				# Cogs who are away are kept on file.
				stand.reparent(drawer)
				head.scale *= 0.8
			head.set_meta("high", 2.6)
			head.set_meta("turn", PI * 0.5 if side == "L" else -PI * 0.5)
			_floaters.append(head)
