extends "res://scenes/cog_hq/protobot_place.gd"

## The first places of Cog Nation: the room dug out under the cabin in Chip 'n Dale's
## Park (zone 20300), Pipeline Pass (zone 20100) and Red Tape Row (zone 20200). This sits on the model of each. The
## models and their plans come from tools/pipeline_pass, which also says where the names,
## the walls and the machines go. cog_shaft.gd runs the elevator between the two.

const _FOLDER := "res://assets/cog_nation/"
const _FEATS := preload("res://scenes/achievements/achievements.gd")
const _RED_INK := Color(0.72, 0.15, 0.12)
const _CREAM_INK := Color(1.0, 0.95, 0.82)
const _LOG_MOUTH := Vector3(0.0, 0.0, 52.0)
const _HIDE_WIDE := 6.2
const _HIDE_NEAR := 11.0
## The machines that are running, and how far each one shakes.
const _SHAKES: Dictionary[String, float] = {"borer": 0.05, "pump": 0.06}

## The big gates between two streets: how wide and high the leaves were made, how much bigger
## they stand, how close a Toon comes before they open, and how far in the next street begins.
const _GATE_HALF := 12.0
const _GATE_TALL := 20.0
const _GATE_BIG := 1.35
const _GATE_NEAR := 30.0
const _GATE_IN := -5.0
## The giant stamp of Red Tape Row: how long one stamping takes and how high it is lifted.
const _STAMPING := 6.0
const _STAMP_UP := 30.0
const _STAMP_SFX := "res://assets/audio/battle/AA_drop_bigweight.ogg"
const _STAMP_HEARD := 150.0
## Whose turn it is. It is never the Toon's.
const _SERVING: Array[String] = ["3", "4", "4", "3 1/2", "NOBODY", "BACK SOON", "12", "2", "LUNCH", "3"]

## How fast the molten metal in the pits creeps, and how fast it falls.
const _POUR: Array[float] = [0.02, -0.55]

var _age := 0.0
var _shaken: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _molten: Array[StandardMaterial3D] = []
var _hide: Array[Node3D] = []
var _hide_wall: CollisionShape3D
var _hide_open := 0.0
var _hide_at := Vector3.INF
## The Broom Closet of Pipeline Pass stays shut until this Toon has all three keys.
var _hide_locked := false
## How far open the rescue wants the door, or less than nothing when the door works by itself.
var hide_hold := -1.0
## A Toon can still teleport to a friend in there, and the door lets them out again.
var _hide_leaving := false
## As {way, stand, leaves, wall, open}.
var _gates: Array[Dictionary] = []
var _stamp: Node3D
var _stamp_low := 0.0
var _stamp_done := -1
var _denied: Label3D
var _serving: Label3D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var file := get_parent().scene_file_path.get_file().get_basename()
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + file + ".json"))
	if not (found is Dictionary):
		return
	var plan: Dictionary = found
	_use_painted_light()
	_walls(plan)
	for row: Array in plan["label"]:
		_name_plate(row)
	for row: Array in plan["prop"]:
		_machine(row)
	if file == "dig_room":
		preload("res://scenes/places/acorn_playground.gd").gate(self, "linktunnel_oz_6000_DNARoot", _LOG_MOUTH, Vector3(0.0, 0.0, -1.0), "CHIP 'N DALE'S PARK", false)
		find_child("linktunnel_oz_6000_DNARoot", true, false).set_meta("link_from_zone", 20300)
	for row: Array in plan.get("spin", []):
		_wheel(row)
	_use_painted_light()
	_melt()
	if plan.has("hide"):
		_hide_door(plan["hide"])
		var tasks := ToonTasks.for_selected()
		if file == "pipeline_pass" and tasks != null and tasks.closet_shut():
			_hide_locked = true
			preload("res://scenes/cog_nation/closet_locks.gd").hang(self, _hide_at, tasks)
			_use_painted_light()
	# The doors of the key bosses are with them. See deep_doors.gd.
	if plan.has("deep"):
		var doors: Node3D = (load("res://scenes/cog_nation/deep_doors.gd") as GDScript).new()
		doors.set("doors", plan["deep"])
		doors.set("slug", file)
		add_child(doors)
	for row: Array in plan.get("gate", []):
		_gate(row)
	if plan.has("stamp"):
		_big_stamp(plan)
	# Where a Toon stands who did not come by the tunnel or the elevator.
	set_meta("street_drop", Vector4(0.0, 0.35, 34.0, 0.0))


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_age += delta
	for index: int in _shaken.size():
		var engine := _shaken[index]
		engine.position.y = absf(sin(_age * 21.0 + float(index) * 1.9)) * float(engine.get_meta("shake"))
	for wheel: Node3D in _wheels:
		wheel.rotate_object_local(Vector3.BACK, float(wheel.get_meta("turn")) * delta)
	for index: int in _molten.size():
		_molten[index].uv1_offset.y = fposmod(_age * _POUR[index], 1.0)
	_work_hide(delta)
	for gate: Dictionary in _gates:
		_work_gate(gate, delta)
	_work_stamp()


func _walls(plan: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "NationSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var wide := float(plan.get("floor", 1400.0))
	_solid(body, Vector3(wide, 4.0, wide), Vector3(0.0, -2.0, 0.0), 0.0, "Floor")
	for row: Array in plan["wall"]:
		var from := Vector2(row[0], row[1])
		var to := Vector2(row[2], row[3])
		var along := to - from
		var middle := (from + to) * 0.5
		_solid(body, Vector3(along.length() + 1.0, float(row[4]), 1.6), Vector3(middle.x, float(row[4]) * 0.5, middle.y), -along.angle())
	for row: Array in plan["box"]:
		_solid(body, Vector3(row[3], row[4], row[5]), Vector3(row[0], row[1], row[2]), deg_to_rad(float(row[6])))


func _solid(body: StaticBody3D, size: Vector3, at: Vector3, turn: float, title: String = "") -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	if title != "":
		shape.name = title
	shape.shape = box
	shape.position = at
	shape.rotation.y = turn
	body.add_child(shape)
	return shape


## A name from the plan: the words, where they are, how they turn, their room and their color.
func _name_plate(row: Array) -> void:
	var words := String(row[0])
	var ink := _INK
	if String(row[7]) == "red":
		ink = _RED_INK
	elif String(row[7]) == "cream":
		ink = _CREAM_INK
	var label := _letter(words, Vector3.ZERO, Vector3(0.0, -1.0, 0.0), Vector2(row[5], float(row[6]) / float(words.count("\n") + 1)), ink)
	var wide := label.font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, -1, 96).x
	label.pixel_size = minf(label.pixel_size, float(row[5]) / maxf(wide, 1.0))
	label.line_spacing = -18.0
	label.position = Vector3(row[1], row[2], row[3])
	label.rotation.y = deg_to_rad(float(row[4]))


func _machine(row: Array) -> void:
	var title := String(row[0])
	var path := _FOLDER + "props/%s.glb" % title
	if not ResourceLoader.exists(path):
		return
	var hold := Node3D.new()
	hold.name = "Machine_%s" % title
	hold.position = Vector3(row[1], row[2], row[3])
	hold.rotation.y = deg_to_rad(float(row[4]))
	add_child(hold)
	var model := (load(path) as PackedScene).instantiate() as Node3D
	if row.size() > 5:
		model.scale = Vector3.ONE * float(row[5])
	hold.add_child(model)
	for item: Node in model.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _SHAKES.has(title):
		model.set_meta("shake", _SHAKES[title])
		_shaken.append(model)


## The pits and the falls each get a paint of their own, so that they can move.
func _melt() -> void:
	for title: String in ["molten_pool", "molten_fall"]:
		var part := find_child(title, true, false) as MeshInstance3D
		if part == null or part.mesh == null:
			continue
		var paint := part.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		part.set_surface_override_material(0, paint)
		_molten.append(paint)


## A gear on the wall: where it is, the way it looks, how big it is and how fast it turns.
func _wheel(row: Array) -> void:
	var packed := load(_FOLDER + "wheel.glb") as PackedScene
	if packed == null:
		return
	var wheel := packed.instantiate() as Node3D
	wheel.position = Vector3(row[0], row[1], row[2])
	wheel.rotation.y = deg_to_rad(float(row[3]))
	wheel.scale = Vector3.ONE * float(row[4])
	wheel.set_meta("turn", deg_to_rad(float(row[5])))
	add_child(wheel)
	_wheels.append(wheel)


## Two leaves that swing open onto the dark for a Toon who comes close. The row says which way
## it leads (see _ARRIVE), where the middle of its foot is and how it turns.
func _gate(row: Array) -> void:
	var packed := load(_FOLDER + "gate_door.glb") as PackedScene
	if packed == null:
		return
	var stand := Node3D.new()
	stand.name = "Gate_%s" % String(row[0]).replace(" ", "_")
	stand.position = Vector3(row[1], row[2], row[3])
	stand.rotation.y = deg_to_rad(float(row[4]))
	add_child(stand)
	var door := packed.instantiate() as Node3D
	door.scale = Vector3.ONE * _GATE_BIG
	stand.add_child(door)
	_use_painted_light()
	var body := StaticBody3D.new()
	body.name = "GateSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	stand.add_child(body)
	var wall := _solid(body, Vector3(_GATE_HALF * 2.0 * _GATE_BIG, _GATE_TALL * _GATE_BIG, 1.2), Vector3(0.0, _GATE_TALL * _GATE_BIG * 0.5, 0.0), 0.0)
	_solid(body, Vector3(_GATE_HALF * 2.0 * _GATE_BIG, _GATE_TALL * _GATE_BIG, 1.2), Vector3(0.0, _GATE_TALL * _GATE_BIG * 0.5, -18.0), 0.0)
	_gates.append({
		"way": String(row[0]), "stand": stand, "wall": wall, "open": 0.0,
		"leaves": [door.find_child("LeafL", true, false) as Node3D, door.find_child("LeafR", true, false) as Node3D],
	})


func _work_gate(gate: Dictionary, delta: float) -> void:
	var stand := gate["stand"] as Node3D
	var player := get_parent().get_node_or_null("Player") as Node3D
	var wanted := _by_gate(stand, player)
	if not wanted:
		for other: ToonActor in preload("res://scenes/cog_hq/facility_trips.gd").others(get_parent()):
			wanted = wanted or _by_gate(stand, other)
	var was := float(gate["open"])
	var goal := 1.0 if wanted else 0.0
	if not is_equal_approx(goal, was):
		if (wanted and was <= 0.0) or (not wanted and was >= 1.0):
			_sound(_LIFT_SFX if wanted else _THUD_SFX)
		gate["open"] = move_toward(was, goal, delta * 0.9)
		var turn := smoothstep(0.0, 1.0, float(gate["open"])) * deg_to_rad(104.0)
		var leaves: Array = gate["leaves"]
		for index: int in leaves.size():
			var leaf := leaves[index] as Node3D
			var side := -1.0 if index == 0 else 1.0
			var hinge := Vector3(_GATE_HALF * side, 0.0, 0.0)
			var swing := Basis(Vector3.UP, -turn * side)
			if leaf != null:
				leaf.transform = Transform3D(swing, hinge - swing * hinge)
		(gate["wall"] as CollisionShape3D).disabled = float(gate["open"]) > 0.45
	if player == null or float(gate["open"]) < 0.45:
		return
	var spot := stand.to_local(player.global_position)
	if spot.z < _GATE_IN and spot.z > -18.0 and absf(spot.x) < _GATE_HALF * _GATE_BIG:
		_walk_out(String(gate["way"]))


func _by_gate(stand: Node3D, who: Node3D) -> bool:
	if who == null:
		return false
	var spot := stand.to_local(who.global_position)
	return spot.z < _GATE_NEAR and spot.z > -18.0 and absf(spot.x) < _GATE_HALF * _GATE_BIG + 4.0


func _walk_out(way: String) -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if _leaving or toon == null or bool(toon.get("_locked")) or bool(toon.call("battle_busy")):
		return
	var scene := String((_ARRIVE[way] as Array)[0])
	if not BoardingParty.allow_scene(scene):
		if not _warned:
			BoardingParty.warn_leave()
		_warned = true
		return
	_leaving = true
	toon.set("_locked", true)
	trip = way
	ToonLoading.change_to(scene)


## The stamp comes down on the form below it again and again. The answer is always the same.
func _big_stamp(plan: Dictionary) -> void:
	var packed := load(_FOLDER + "stamp.glb") as PackedScene
	if packed == null:
		return
	var row: Array = plan["stamp"]
	_stamp = packed.instantiate() as Node3D
	_stamp.position = Vector3(row[0], row[1], row[2])
	_stamp.rotation.y = deg_to_rad(float(row[3]))
	_stamp_low = float(row[1])
	add_child(_stamp)
	_use_painted_light()
	var ink: Array = plan["ink"]
	_denied = _flat_words("DENIED", Vector3(ink[0], ink[1], ink[2]), Vector2(18.0, 5.0), _RED_INK)
	_denied.basis = Basis(Vector3.UP, deg_to_rad(float(ink[3]))) * Basis(Vector3.RIGHT, -PI * 0.5)
	var board: Array = plan["serving"]
	_serving = _flat_words(_SERVING[0], Vector3(board[0], board[1], board[2]), Vector2(36.0, 5.4), _INK)
	_serving.rotation.y = deg_to_rad(float(board[3]))


func _flat_words(words: String, at: Vector3, room: Vector2, ink: Color) -> Label3D:
	var label := _letter(words, Vector3.ZERO, Vector3(0.0, -1.0, 0.0), room, ink)
	label.position = at
	return label


func _work_stamp() -> void:
	if _stamp == null:
		return
	var turn := floori(_age / _STAMPING)
	var clock := fposmod(_age, _STAMPING)
	var high := 1.0
	if clock < 0.3:
		high = 1.0 - pow(clock / 0.3, 3.0)
	elif clock < 1.1:
		high = 0.0
	elif clock < 3.6:
		high = smoothstep(1.1, 3.6, clock)
	_stamp.position.y = _stamp_low + high * _STAMP_UP
	# A new form is under it every time, and this is what it says afterwards.
	_denied.visible = clock >= 0.3 and clock < 5.2
	if clock < 0.3 or turn == _stamp_done:
		return
	_stamp_done = turn
	_serving.text = _SERVING[turn % _SERVING.size()]
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(_stamp.global_position) > _STAMP_HEARD:
		return
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null and bool(toon.call("battle_busy")):
		return
	var thud := ToonAudio.effect_player()
	thud.stream = load(_STAMP_SFX) as AudioStream
	thud.volume_db = -14.0
	add_child(thud)
	thud.finished.connect(thud.queue_free)
	thud.play()


## The door marked as a closet is the Resistance's. It opens for a Toon who comes close.
func _hide_door(row: Array) -> void:
	_hide_at = Vector3(row[0], row[1], row[2])
	var packed := load(_FOLDER + "hide_door.glb") as PackedScene
	if packed == null:
		return
	var door := packed.instantiate() as Node3D
	door.position = _hide_at
	add_child(door)
	_use_painted_light()
	for side: String in ["LeafL", "LeafR"]:
		_hide.append(door.find_child(side, true, false) as Node3D)
	var body := StaticBody3D.new()
	body.name = "HideDoor"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_hide_wall = _solid(body, Vector3(12.0, 13.0, 1.0), _hide_at + Vector3(0.0, 6.5, 0.0), 0.0)
	if get_parent().scene_file_path.get_file() == "pipeline_pass.tscn":
		_furnish(body)


## Who lives in there has made themselves at home: bunk beds, a table and a map. See tools/lockout/closet.py.
func _furnish(body: StaticBody3D) -> void:
	var packed := load(_FOLDER + "closet_home.glb") as PackedScene
	if packed == null:
		return
	var home := packed.instantiate() as Node3D
	home.position = _hide_at
	add_child(home)
	_solid(body, Vector3(4.6, 10.0, 9.8), _hide_at + Vector3(16.9, 5.0, -22.0), 0.0)
	_solid(body, Vector3(9.8, 10.0, 4.6), _hide_at + Vector3(-9.0, 5.0, -29.4), 0.0)
	_solid(body, Vector3(5.6, 4.0, 5.6), _hide_at + Vector3(8.6, 2.0, -11.4), 0.0)


## The Rangers are out, and the door opens for this Toon from now on.
func free_closet() -> void:
	_hide_locked = false
	var locks := get_node_or_null("ClosetLocks")
	if locks != null:
		locks.queue_free()


func _work_hide(delta: float) -> void:
	if _hide.size() < 2 or _hide[0] == null or _hide[1] == null:
		return
	if hide_hold >= 0.0:
		_hide_open = hide_hold
		var held := hide_hold * _HIDE_WIDE
		_hide[0].position.x = -held
		_hide[1].position.x = held
		return
	var player := get_parent().get_node_or_null("Player") as Node3D
	var wanted := _close_to_hide(player)
	if _hide_locked:
		wanted = wanted and _on_way_out(player)
		var locks := get_node_or_null("ClosetLocks") as Node3D
		if locks != null:
			locks.visible = not wanted
	if wanted and get_parent().scene_file_path.get_file() != "pipeline_pass.tscn":
		_FEATS.note_once("closet")
	if not wanted:
		for other: ToonActor in preload("res://scenes/cog_hq/facility_trips.gd").others(get_parent()):
			wanted = wanted or (not _hide_locked and _close_to_hide(other))
	var goal := 1.0 if wanted else 0.0
	if is_equal_approx(goal, _hide_open):
		return
	if (wanted and _hide_open <= 0.0) or (not wanted and _hide_open >= 1.0):
		_sound(_LIFT_SFX if wanted else _THUD_SFX)
	_hide_open = move_toward(_hide_open, goal, delta * 1.5)
	var slide := smoothstep(0.0, 1.0, _hide_open) * _HIDE_WIDE
	_hide[0].position.x = -slide
	_hide[1].position.x = slide
	_hide_wall.disabled = _hide_open > 0.35


## From inside the closet until a few steps into the street.
func _on_way_out(who: Node3D) -> bool:
	var past := who.global_position.z - _hide_at.z
	_hide_leaving = past < (2.6 if _hide_leaving else -0.8)
	return _hide_leaving


func _close_to_hide(who: Node3D) -> bool:
	return who != null and who.global_position.distance_to(_hide_at) < _HIDE_NEAR
