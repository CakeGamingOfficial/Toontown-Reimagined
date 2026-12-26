extends "res://scenes/cog_hq/protobot_place.gd"

## The Chief Research Director's testing floor, zone 14500. The boss stands on a
## trapdoor in the middle. Three machines build Cogs against the west, north and
## east walls, and a paint tap stands in every corner but the last, which has a
## drain. dept_boss.gd runs the fight, and crd_show.gd the opening scene.

const _PLAN := "res://assets/cog_hq/protobot/proto_crd.json"
const _BOSS := preload("res://scenes/cog_hq/protobot_crd_boss.gd")
const _VAT := preload("res://scenes/cog_hq/protobot_vat.gd")
const _PALE := Color(0.8, 0.92, 1.0)
const _MACHINES: PackedStringArray = ["DRAFT-O-MATIC", "COG COPIER", "RE-ANIMATOR"]
const _COMING: PackedStringArray = ["ts", "tk", "cl"]
const _TAPS: PackedStringArray = ["RED", "YELLOW", "BLUE", "OOPS"]

var _age := 0.0
var boss: Node3D
var _vat: Node3D
var _machines: Array = []
var _heads: Array[Node3D] = []
var _signs: Array[Label3D] = []
var _taps: Array = []
var _tap_signs: Array[Label3D] = []
## The tap the boss has rubbed out, or -1.
var _gone := -1
var _orders: Array[Label3D] = []
var _smoke: Array[CPUParticles3D] = []
## Which light each machine shows in the Sabotage round. Empty means the usual blinking.
var _lamps: Array[int] = []
var _broken: Array[bool] = [false, false, false]


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_use_painted_light()
	_block(_PLAN)
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	_block_turned(plan.get("turned", []))
	_machines = plan.get("machines", [])
	_taps = plan.get("taps", [])
	_letters(_taps)
	_fill_tubes()
	for index: int in 12:
		var pad := _part("Pad%d" % (index + 1))
		if pad != null:
			pad.visible = false
	_place_boss()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_age += delta
	_run_machines()
	for index: int in 3:
		var drip := _part("Drip%d" % (index + 1))
		if drip != null:
			drip.visible = index != _gone and fposmod(_age * 0.7 + float(index) * 0.37, 1.0) < 0.16
		var paint := _part("Paint%d" % (index + 1))
		if paint != null:
			paint.visible = index != _gone
			paint.scale.z = 1.0 + sin(_age * 0.9 + float(index) * 2.0) * 0.02


## Boxes that may stand at an angle: the plain six numbers, then the turn.
func _block_turned(rows: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "ProtoTurned"
	body.collision_layer = 1
	body.collision_mask = 0
	for row: Array in rows:
		var box := BoxShape3D.new()
		box.size = Vector3(row[0], row[1], row[2])
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(row[3], row[4], row[5])
		shape.rotation.y = float(row[6])
		body.add_child(shape)
	add_child(body)


func _letters(taps: Array) -> void:
	var north := Vector3(0, 1, 0)
	_letter("VOLUNTEERS ENTER HERE", Vector3(0, -70.5, 25.4), north, Vector2(33, 2.8))
	_letter("VOLUNTEERS EXIT: TO BE DETERMINED", Vector3(0, -70.5, 22.6), north, Vector2(32, 1.7), _PALE)
	for index: int in _machines.size():
		var row: Dictionary = _machines[index]
		var out := Vector3(row["out"][0], row["out"][1], 0)
		var middle := -out * 72.0
		_signs.append(_letter(_MACHINES[index], middle + out * 7.5 + Vector3(0, 0, 28.9), out, Vector2(16.5, 1.9)))
	for index: int in taps.size():
		var at := Vector3(taps[index][0], taps[index][1], 0)
		var out := -at.normalized()
		var high := 24.35 if index < 3 else 3.0
		var back := 2.1 if index < 3 else 5.5
		_tap_signs.append(_letter(_TAPS[index], at - out * back + Vector3(0, 0, high), out, Vector2(8.0, 1.2), Color.WHITE if index < 3 else _INK))


## The next Cogs, waiting under the presses.
func _fill_tubes() -> void:
	for index: int in _machines.size():
		var tube := _part("Tube%d" % (index + 1))
		var head := _model_head(_COMING[index], 2.6)
		if tube == null or head == null:
			continue
		var out: Array = _machines[index]["out"]
		var stand := Node3D.new()
		stand.basis = _STAND
		tube.add_child(stand)
		stand.add_child(head)
		head.set_meta("face", atan2(float(out[0]), -float(out[1])))
		_heads.append(head)


func _run_machines() -> void:
	for index: int in _machines.size():
		_show_lamps(index)
		if _broken[index]:
			continue
		var out: Array = _machines[index]["out"]
		var axis := Vector3(absf(out[0]), absf(out[1]), 0.0).normalized()
		var big := _part("Cog%dA" % (index + 1))
		var small := _part("Cog%dB" % (index + 1))
		if big != null and small != null:
			big.basis = Basis(axis, _age * 0.9)
			small.basis = Basis(axis, -_age * 1.2 + 0.2)
		var press := _part("Press%d" % (index + 1))
		if press != null:
			if not press.has_meta("up"):
				press.set_meta("up", press.position)
			var beat := fposmod(_age * 0.45 + float(index) / 3.0, 1.0)
			var down := smoothstep(0.0, 0.12, beat) * (1.0 - smoothstep(0.2, 0.7, beat))
			press.position = (press.get_meta("up") as Vector3) - Vector3(0, 0, 2.6 * down)
	for index: int in _heads.size():
		if _broken[index]:
			continue
		_heads[index].position.y = 4.4 + sin(_age * 0.8 + float(index) * 1.7) * 0.4
		_heads[index].rotation.y = float(_heads[index].get_meta("face")) + sin(_age * 0.5 + float(index)) * 0.5


func _show_lamps(index: int) -> void:
	for lamp: int in 3:
		var light := _part("Light%d%d" % [index + 1, lamp + 1])
		if light != null:
			light.visible = _lamps[index] == lamp if not _lamps.is_empty() else int(_age * 1.6 + float(index)) % 3 == lamp


# The Sabotage round. crd_sabotage.gd says when.


func start_sabotage() -> void:
	_lamps = [-1, -1, -1]
	if not _orders.is_empty():
		return
	for index: int in _machines.size():
		var out := Vector3(_machines[index]["out"][0], _machines[index]["out"][1], 0)
		_orders.append(_letter("SAFETY LOCKS", -out * 61.4 + Vector3(0, 0, 18.2), out, Vector2(12.0, 1.3), Color(1.0, 0.9, 0.35)))
		var puffs := boss.call("_puffs", Color(0.5, 0.52, 0.58, 0.85), 80, 3.2, Vector3(0, 1, 0), 7.0) as CPUParticles3D
		puffs.one_shot = false
		puffs.explosiveness = 0.0
		puffs.spread = 24.0
		puffs.scale_amount_min = 2.4
		puffs.scale_amount_max = 5.0
		puffs.position = Vector3(-out.x * 60.5, 17.0, out.y * 60.5)
		puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		puffs.emission_sphere_radius = 5.0
		add_child(puffs)
		_smoke.append(puffs)


func light_lamp(index: int, lamp: int) -> void:
	_lamps[index] = lamp


func stop_lamps() -> void:
	_lamps = [-1, -1, -1]


## Where every lever stands, in Godot's axes, by machine.
func lever_spots() -> Array:
	return _machines.map(func(row: Dictionary) -> Array: return (row["levers"] as Array).map(func(at: Array) -> Vector3: return Vector3(at[0], 0, -float(at[1]))))


## Tips toward whoever stands at it and springs back. A wrong one only shudders.
func pull_lever(index: int, lever: int, good: bool) -> void:
	var stick := _part("Lever%d%d" % [index + 1, lever + 1])
	if stick == null:
		return
	var right: Array = _machines[index]["right"]
	var axis := Vector3(right[0], right[1], 0).normalized()
	var turn := func(angle: float) -> void: stick.basis = Basis(axis, angle)
	var tween := create_tween()
	if good:
		tween.tween_method(turn, 0.0, 0.85, 0.12)
		tween.tween_method(turn, 0.85, 0.0, 0.4).set_delay(0.12)
	else:
		for swing: float in [0.3, -0.3, 0.2, -0.2]:
			tween.tween_method(turn, -swing, swing, 0.09)
		tween.tween_method(turn, -0.2, 0.0, 0.05)


func show_progress(index: int, done: int, of: int) -> void:
	_orders[index].text = "SAFETY LOCKS: %d" % (of - done) if done < of else "WARRANTY VOID"


func break_machine(index: int) -> void:
	if _broken[index]:
		return
	_broken[index] = true
	_smoke[index].emitting = true
	_signs[index].text = "OUT OF ORDER"
	_signs[index].modulate = Color(1.0, 0.36, 0.24)
	var out := Vector3(_machines[index]["out"][0], 0, -float(_machines[index]["out"][1]))
	var burst := boss.call("_puffs", Color(1.0, 0.8, 0.3, 1.0), 130, 0.9, out + Vector3(0, 0.6, 0), 24.0) as CPUParticles3D
	burst.position = out * -60.0 + Vector3(0, 15, 0)
	burst.explosiveness = 0.9
	burst.gravity = Vector3(0, -20, 0)
	add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)
	# The half-made Cog drops, and the works hang loose.
	var head := _heads[index]
	var tween := create_tween().set_parallel()
	tween.tween_property(head, "position:y", 1.7, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(head, "rotation:z", 0.9, 0.5)
	var press := _part("Press%d" % (index + 1))
	if press != null and press.has_meta("up"):
		tween.tween_property(press, "position", (press.get_meta("up") as Vector3) - Vector3(0, 0, 3.4), 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var small := _part("Cog%dB" % (index + 1))
	if small != null:
		tween.tween_property(small, "position", small.position - Vector3(0, 0, 3.0), 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# The last round. crd_review.gd says when.


## Red, yellow and blue, then the drain, in Godot's axes.
func tap_spots() -> Array:
	return _taps.map(func(at: Array) -> Vector3: return Vector3(at[0], 0, -float(at[1])))


func erase_tap(index: int) -> void:
	_gone = index
	for each: int in 3:
		_tap_signs[each].text = "ERASED" if each == index else _TAPS[each]


func show_pad(index: int, lit: bool) -> void:
	var pad := _part("Pad%d" % (index + 1))
	if pad != null:
		pad.visible = lit


func _place_boss() -> void:
	boss = _BOSS.new() as Node3D
	boss.name = "ChiefResearchDirector"
	boss.position = Vector3(0, 0.12, 0)
	boss.connect("beat", _on_beat)
	add_child(boss)
	_vat = _VAT.new() as Node3D
	_vat.name = "AcidVat"
	add_child(_vat)
	var notice := _letter("ACID (PROBABLY)", Vector3(0, 8.9, -3.4), Vector3(0, -1, 0), Vector2(20, 2.2), Color(0.75, 1.0, 0.35))
	notice.reparent(_vat)


func _on_beat(move: String, what: String) -> void:
	if move != "fall":
		return
	match what:
		"open", "shut":
			open_trap(what == "open")
		"plop":
			_vat.call("splash", false)
		"splash":
			_vat.call("splash", true)
			_vat.call("fizz", true)
		"sunk":
			_vat.call("fizz", false)


## Drops the two halves of the trapdoor, or swings them shut over the vat.
func open_trap(open: bool) -> void:
	if open:
		_vat.visible = true
	else:
		get_tree().create_timer(0.8).timeout.connect(_vat.hide)
	for side: String in ["L", "R"]:
		var leaf := _part("Trap" + side)
		if leaf == null:
			continue
		var down := deg_to_rad(88.0) * (1.0 if side == "L" else -1.0)
		var tween := create_tween()
		tween.tween_property(leaf, "rotation", Vector3(0, down if open else 0.0, 0), 0.4 if open else 0.7).set_trans(Tween.TRANS_BOUNCE if not open else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if not open else Tween.EASE_IN)
