extends "res://scenes/cog_hq/protobot_rooms.gd"

## The Concept Lab, zone 14600: five rooms where the Protobots are thought up, and
## most of the thoughts are terrible. Real storm clouds drift around the meeting
## room, five bulbs have to be lit at once, and the Head of Ideas waits at the end.

const _PLAN := "res://assets/cog_hq/protobot/proto_concept.json"
const _DOT := preload("res://assets/battle/particles/soft-dot.png")
const _ZAP_SFX := "res://assets/audio/battle/SA_brainstorm.ogg"
const _CLICK_SFX := "res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg"
const _GOOD_SFX := "res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg"
const _NAMES: PackedStringArray = ["WAY OUT", "THE BRAINSTORM", "BRIGHT IDEAS", "REJECT PILE", "THE BIG IDEA"]
const _BACKS: PackedStringArray = ["BRING AN UMBRELLA", "LIGHTS OUT", "DO NOT TOUCH", "THINK AGAIN"]
const _REJECTS: Array = [["GLASS HAMMER", -17.0, 244.0], ["SQUARE WHEELS", 17.0, 244.0], ["CHOCOLATE TEAPOT", -17.0, 266.0], ["BLOW-UP ANCHOR", 17.0, 266.0]]

const _ZAP_HURT := 4
## The clouds hang in rows, two to a row. Each keeps to its own half of the room.
const _ROWS: Array[float] = [82.0, 96.0, 111.0, 127.0, 143.0]
## Seconds from one bolt to the next, and when the shadow starts and the bolt lands.
const _STORM_TURN := 5.0
const _SHADOW_AT := 2.2
const _BOLT_AT := 3.9
const _BOLT_STAY := 0.35
const _CLOUD_HIGH := 15.5
const _BOLT_WIDE := 4.6
## The tables with an umbrella. Nothing gets through one.
const _TABLES: Array[Vector2] = [Vector2(-13, 90), Vector2(12, 104), Vector2(-11, 120), Vector2(13, 136)]
const _DRY := 6.4

const _BULBS := 5
const _BULB_GATE := 3
const _PLATE_NORTH := 186.0

var _clouds: Array[Node3D] = []
var _bolts: Array[Node3D] = []
var _shadows: Array[MeshInstance3D] = []
var _struck := PackedInt32Array()
var _presses: Array[bool] = [false, false, false, false, false]
var _start: Array[bool] = [false, false, false, false, false]
var _bright := false
var _known := false
var _on_plate := -1
var _order: Label3D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_gates = [Vector2i(-2, NOBODY), Vector2i(66, 0), Vector2i(162, NOBODY), Vector2i(230, PUZZLE), Vector2i(278, NOBODY)]
	_stock = [
		{"kind": "healBarrel", "at": Vector3(-24.5, 236.5, 0), "grab": 20, "track": 0, "level": 0},
		{"kind": "gagBarrel", "at": Vector3(24.5, 236.5, 0), "grab": 5, "track": 4, "level": 3},
		{"kind": "gagBarrel", "at": Vector3(24.5, 256.0, 0), "grab": 5, "track": 5, "level": 3},
	]
	_way_out = "concept out"
	_use_painted_light()
	_block(_PLAN)
	_name_gates(_NAMES, _BACKS)
	_shut_gates()
	_letter("SUGGESTIONS", Vector3(12.8, 21, 6.4), Vector3(-1, 0, 0), Vector2(8.6, 1.6), Color(0.2, 0.13, 0.08))
	for row: Array in _REJECTS:
		_letter(String(row[0]), Vector3(float(row[1]), float(row[2]) - 3.75, 1.0), Vector3(0, -1, 0), Vector2(6.4, 0.9))
	_set_up_storm()
	_set_up_bulbs()
	_place_barrels()
	if trip == "concept in":
		_lift("Gate0", _HIGH, false)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or get_parent() == null:
		return
	_follow_bulbs()
	var body := get_parent().get_node_or_null("Player") as CharacterBody3D
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if body == null or toon == null:
		return
	var here := body.global_position
	_run_gates(-here.z)
	var free := not _leaving and not bool(toon.call("battle_busy"))
	_run_storm(ToonNet.now(), toon, here, free)
	if not free:
		return
	_check_plates(here)
	_check_barrels(toon, here)
	if _door_at(_FRONT) == 0:
		_go_through("Gate0", _HIGH, _way_out)


func _puzzle_done(_gate: int = 0) -> bool:
	return _bright


# The brainstorm


func _set_up_storm() -> void:
	var cloud := _part("Cloud")
	var bolt := _part("Bolt")
	if cloud == null or bolt == null:
		return
	for index: int in _ROWS.size() * 2:
		var puff := cloud if index == 0 else cloud.duplicate() as Node3D
		var flash := bolt if index == 0 else bolt.duplicate() as Node3D
		if index > 0:
			cloud.get_parent().add_child(puff)
			bolt.get_parent().add_child(flash)
		flash.visible = false
		_clouds.append(puff)
		_bolts.append(flash)
		_shadows.append(_shadow())
		_struck.append(-1)


func _shadow() -> MeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = _DOT
	paint.albedo_color = Color(0.03, 0.03, 0.1, 0.0)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	flat.material = paint
	var shade := MeshInstance3D.new()
	shade.mesh = flat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	return shade


## Where a cloud strikes on this turn. Everyone works out the same spot, and it is
## never on an umbrella.
func _strike_at(index: int, turn: int) -> Vector2:
	var side := -1.0 if index % 2 == 0 else 1.0
	for attempt: int in 8:
		var dice := absi(hash(Vector3i(index, turn, attempt)))
		var across := side * (2.0 + float(dice % 1000) / 1000.0 * 21.0)
		var north := _ROWS[index / 2] + (float((dice / 1000) % 1000) / 1000.0 - 0.5) * 10.0
		var spot := Vector2(across, north)
		var clear := true
		for table: Vector2 in _TABLES:
			if table.distance_to(spot) < _DRY + 2.0:
				clear = false
		if clear:
			return spot
	return Vector2(side * 24.0, _ROWS[index / 2])


func _run_storm(now: float, toon: Node, here: Vector3, free: bool) -> void:
	var inside := -here.z > 60.0 and -here.z < 168.0
	for index: int in _clouds.size():
		# They take turns, so there is always a dry way through somewhere.
		var time := now + float((index * 3) % 10) * _STORM_TURN / 10.0
		var turn := floori(time / _STORM_TURN)
		var clock := fposmod(time, _STORM_TURN)
		var from := _strike_at(index, turn - 1)
		var to := _strike_at(index, turn)
		var spot := from.lerp(to, smoothstep(0.2, _SHADOW_AT, clock))
		var charge := clampf((clock - _SHADOW_AT) / (_BOLT_AT - _SHADOW_AT), 0.0, 1.0) if clock < _BOLT_AT + _BOLT_STAY else 0.0
		var shake := sin(now * 46.0) * 0.16 * charge
		_clouds[index].position = Vector3(spot.x + shake, spot.y, _CLOUD_HIGH + sin(now * 1.3 + float(index)) * 0.35)
		_clouds[index].scale = Vector3.ONE * (1.0 + charge * 0.18)
		var shade := _shadows[index]
		shade.position = Vector3(to.x, 0.12, -to.y)
		shade.scale = Vector3.ONE * lerpf(3.0, _BOLT_WIDE * 2.6, charge)
		shade.visible = charge > 0.0
		((shade.mesh as PlaneMesh).material as StandardMaterial3D).albedo_color.a = charge * 0.85
		var striking := clock >= _BOLT_AT and clock < _BOLT_AT + _BOLT_STAY
		_bolts[index].visible = striking and fposmod(clock * 18.0, 1.0) < 0.75
		_bolts[index].position = Vector3(to.x, to.y, 0.1)
		if not striking or _struck[index] == turn:
			continue
		_struck[index] = turn
		if not inside:
			continue
		if Vector2(here.x, -here.z).distance_to(to) < 34.0:
			_sound(_ZAP_SFX)
		if free and Vector2(here.x, -here.z).distance_to(to) < _BOLT_WIDE and not _is_dry(here):
			_hurt(toon, _ZAP_HURT)


func _is_dry(here: Vector3) -> bool:
	for table: Vector2 in _TABLES:
		if table.distance_to(Vector2(here.x, -here.z)) < _DRY:
			return true
	return false


# Bright ideas


## The group starts with the same bulbs lit. They are all lit first and then some
## switches are pressed, so pressing those again always solves it.
func _set_up_bulbs() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _TRIPS.floor_seed("protobot_concept.tscn") + 7
	# Pressing 0, 1, 3 and 4 together changes nothing, so those are left out.
	var hard: Array = [[0, 2], [1, 3], [2, 4], [0, 3], [1, 4], [0, 1, 2], [2, 3, 4], [0, 2, 4]]
	for index: int in _BULBS:
		_start[index] = true
	for pressed: int in hard[dice.randi_range(0, hard.size() - 1)]:
		for near: int in [pressed - 1, pressed, pressed + 1]:
			if near >= 0 and near < _BULBS:
				_start[near] = not _start[near]
	var south := Vector3(0, -1, 0)
	_letter("LIGHT ALL FIVE", Vector3(-19.9, 227.1, 7.65), south, Vector2(11.4, 1.3))
	_order = _letter("0 OF 5", Vector3(-19.9, 227.1, 5.75), south, Vector2(11.4, 1.2), _PALE)
	_letter("EACH SWITCH ALSO", Vector3(19.9, 227.1, 7.65), south, Vector2(11.4, 1.2))
	_letter("FLIPS ITS NEIGHBORS", Vector3(19.9, 227.1, 5.75), south, Vector2(11.4, 1.2))


func _is_lit(index: int) -> bool:
	var lit := _start[index]
	for near: int in [index - 1, index, index + 1]:
		if near >= 0 and near < _BULBS and _presses[near]:
			lit = not lit
	return lit or _bright


## The server keeps which switches have been pressed, and that it was solved.
func _follow_bulbs() -> void:
	var marks := _TRIPS.marks()
	var changed := not _known
	for index: int in _BULBS:
		var pressed := bool(marks.get("switch%d" % index, false))
		if pressed != _presses[index]:
			_presses[index] = pressed
			changed = true
			if _known:
				_sound(_CLICK_SFX)
	if not _bright and bool(marks.get("bright", false)):
		_bright = true
		changed = true
	if not changed:
		return
	var lit := 0
	for index: int in _BULBS:
		lit += int(_is_lit(index))
	if lit == _BULBS:
		if not _bright:
			_bright = true
			_TRIPS.mark("bright", true)
		if _known:
			_sound(_GOOD_SFX)
	_known = true
	for index: int in _BULBS:
		for row: Array in [["Lit%d", _is_lit(index)], ["Off%d", not _is_lit(index)]]:
			var piece := _part(String(row[0]) % index)
			if piece != null:
				piece.visible = row[1]
	_order.text = "BRILLIANT!" if _bright else "%d OF %d" % [lit, _BULBS]


func _check_plates(here: Vector3) -> void:
	var under := -1
	for index: int in _BULBS:
		var room := 3.3 if _on_plate == index else 2.5
		if absf(here.x - _bulb_across(index)) < room and absf(-here.z - _PLATE_NORTH) < room and here.y < 2.5:
			under = index
	if under != _on_plate:
		for index: int in [_on_plate, under]:
			var plate := _part("Plate%d" % index) if index >= 0 else null
			if plate != null:
				plate.position.z = 0.05 if index == under else 0.3
		if under >= 0 and not _bright:
			_TRIPS.mark("switch%d" % under, not _presses[under])
	_on_plate = under


func _bulb_across(index: int) -> float:
	return -20.0 + float(index) * 10.0
