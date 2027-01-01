extends "res://scenes/cog_nation/district_place.gd"

## Beta Block, the Protobot corner of the Cog Nation city. Its model and its plan come from
## tools/pipeline_pass/beta_block.py. The houses, the prototype and the claw go by the clock of the
## server, so everybody sees the same mistakes at the same moment. A Toon who is in the claw, in a
## booth or thrown by the button is moved from here, the way corner_office.gd does it.

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _FOLD_SFX := "res://assets/audio/sfx/teleport_fold.ogg"
const _BUILD_SFX := "res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg"
const _GRAB_SFX := "res://assets/cog_hq/audio/CBHQ_CFO_magnet_on.ogg"
const _SCAN_SFX := "res://assets/cog_hq/audio/LB_camera_shutter_2.ogg"
const _BIN_SFX := "res://assets/audio/sfx/teleport_gulp.ogg"
const _LAND_SFX := "res://assets/audio/sfx/teleport_spit.ogg"
const _BOOTH_SFX := "res://assets/audio/sfx/AV_teleport.ogg"
const _PRESS_SFX := "res://assets/audio/sfx/teleport_boing.ogg"
const _CRASH_SFX := "res://assets/audio/sfx/teleport_clang.ogg"
const _NO_CARD := "CARD 1 OF 3 MISSING.\nCARDS 2 AND 3 WERE NEVER DESIGNED."

## A house: how long one try lasts, and when in it the house folds up, lies flat and goes up again.
const _TRY := 14.0
const _FOLDS := 8.4
const _FLAT := 10.2
const _RISES := 10.9
const _ERRORS: Array[String] = ["ERRORS: 3", "ERRORS: YES", "ERROR: DOOR?", "ERRORS: 404", "ALMOST RIGHT", "GOOD ENOUGH", "ERRORS: TWELVE", "WORSE AGAIN"]
const _HALF_WIDE := 20.0
const _HALF_DEEP := 17.0
const _RIDGE := 38.0
const _SLOPE := 0.611
const _GOODS: Array[String] = ["HDoor", "HWindow", "HChimney", "HDish", "HTub"]
## These hang on a wall. The others stand on something, and on a wall they stick out.
const _FLAT_GOODS: Array[String] = ["HDoor", "HWindow"]
## The prototype: how long its parts stay where they are, and how long they fly.
const _SWAP := 9.0
const _FLY := 1.9
const _LIMBS: Array[String] = ["PHead", "PClaw", "PHammer", "PPlunger"]
## The claw goes round in this time. Each step says when the next part of its way begins.
const _ROUND := 21.0
const _COMES_DOWN := 5.0
const _GRABS := 6.0
const _IS_UP := 7.6
const _AT_SCAN := 10.0
const _SCANNED := 11.6
const _AT_BIN := 13.8
const _LETS_GO := 14.4
const _LEAVES := 15.4
const _BACK := 19.4
const _CLAW_LOW := 19.7
const _CLAW_WAITS := 34.0
const _CLAW_HIGH := 58.0
## Where the feet of a Toon are under the claw, and where a crate is.
const _FEET := 19.4
const _CRATE_LOW := 19.2
const _CRATE_HELD := 16.0
const _ON_PAD := 8.0
const _BIN_TIME := 3.6
const _THROW_TIME := 2.0
const _THROW_HIGH := 28.0
const _AT_BOOTH := 4.6
const _BOOTH_TIME := 1.5
const _ON_BUTTON := 6.4
const _CRASH_ROUND := 9.0
const _CRASH_AT := 3.0
const _HEARD := 230.0
const _ARM_LONG := 25.0
const _VERDICTS: Array[String] = [
	"SCANNING... NOT A COG. REJECT!",
	"SCANNING... FOUND: ONE SENSE OF HUMOR. REJECT!",
	"SCANNING... TOO SQUISHY. REJECT!",
	"SCANNING... IT IS SMILING. REJECT! REJECT!",
	"SCANNING... WARRANTY VOID. REJECT!",
]
const _WRONG_WAY: Array[String] = [
	"You have arrived! Not there, but somewhere.",
	"Thank you for testing. All of your parts are here. I think.",
	"Error: you were right where you wanted to be.",
	"It worked on my machine.",
]
const _PRESSED: Array[String] = [
	"It said DO NOT PRESS!",
	"Button test passed. Toon test failed.",
	"Now we know what it does. Thank you.",
]
enum { NONE, CLAW, BINNED, BOOTH, THROWN }

var _houses: Array[Dictionary] = []
var _proto: Array[Node3D] = []
var _proto_at := Transform3D.IDENTITY
var _proto_try := -1
var _proto_was: Array[int] = []
var _proto_next: Array[int] = []
var _arms: Array[Node3D] = []
var _claw: Node3D
var _fingers: Array[Node3D] = []
var _cable: Node3D
var _trolley: Node3D
var _crate: Node3D
var _counts: Array[Label3D] = []
var _count_said := ""
var _pad := Vector3.INF
var _scan := Vector3.ZERO
var _scan_mouth := Vector3.ZERO
var _bin := Vector3.ZERO
var _rail := 64.0
var _chute := PackedVector3Array()
## The bin and its chute. They let go of the camera while the local Toon is in there.
var _soft: StaticBody3D
var _last_claw := 0.0
var _crate_rides := false
var _verdicts := 0
var _booths: Array[Dictionary] = []
var _booth_ready := true
var _sent := 0
var _button: Node3D
var _press := Vector3.INF
var _pressed := 100.0
var _presses := 0
var _car: Node3D
var _dummy: Node3D
var _lost_wheel: Node3D
var _crash_far := 100.0
var _last_crash := 0.0
var _panels: Array[Node3D] = []
var _pencil: Node3D
var _drawing := PackedVector3Array()
var _spins: Array[Node3D] = []
var _jibs: Array[Node3D] = []
var _lifts: Array[Node3D] = []
## Where the local Toon is taken: how, along what, and how much of it is done.
var _trip := NONE
var _way := PackedVector3Array()
var _done := 0.0
var _turned := 0.0
var _hangs := Vector3.ZERO
var _to_booth := 0


func _init() -> void:
	slug = "beta_block"
	no_card = _NO_CARD


func _furnish(plan: Dictionary) -> void:
	var versions: Array = plan.get("version", [])
	for row: Array in plan.get("house", []):
		_make_house(row, versions[_houses.size()])
	for row: Array in plan.get("proto", []):
		var middle := _set_down(row)
		_proto_at = middle.transform
		middle.free()
		for title: String in _LIMBS:
			_proto.append(_piece(title, self, Vector3.ZERO))
	for row: Array in plan.get("arm", []):
		var arm := _set_down(row)
		_piece("ArmLow", arm, Vector3.UP * _ARM_LONG).name = "Low"
		_arms.append(arm)
	for row: Array in plan.get("claw", []):
		_make_claw(row)
	for row: Array in plan.get("crate", []):
		_crate = _set_down(row)
	for row: Array in plan.get("count", []):
		_counts.append(_plate_of("NEXT PICK-UP: 00", ["", row[0], row[1], row[2], row[3], row[4], row[5]], "amber"))
	if plan.has("pad"):
		_pad = _spot_of(plan["pad"], 0)
		_scan = _spot_of(plan["scan"], 0)
		_scan_mouth = _spot_of(plan["scan"], 3)
		_bin = _spot_of(plan["bin"], 0)
		_rail = float(plan["rail"])
	for spot: Array in plan.get("chute", []):
		_chute.append(_spot_of(spot, 0))
	_soft = StaticBody3D.new()
	_soft.name = "Chute"
	_soft.collision_mask = 0
	add_child(_soft)
	for row: Array in plan.get("soft", []):
		var box := BoxShape3D.new()
		box.size = Vector3(row[3], row[4], row[5])
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[6]))), _spot_of(row, 0))
		_soft.add_child(shape)
	for row: Array in plan.get("booth", []):
		_booths.append({"in": _spot_of(row, 0), "out": _spot_of(row, 3)})
	for row: Array in plan.get("button", []):
		_button = _set_down(row)
		_press = _spot_of(plan["press"], 0)
	for row: Array in plan.get("car", []):
		_car = _set_down(row)
		_dummy = _piece("Dummy", _car, Vector3(0.0, 11.0, 0.0))
		_crash_far = float(plan.get("crash", _crash_far))
	for row: Array in plan.get("wheel", []):
		_lost_wheel = _set_down(row)
	for row: Array in plan.get("panel", []):
		_panels.append(_set_down(row))
	for row: Array in plan.get("pencil", []):
		_pencil = _set_down(row)
	for spot: Array in plan.get("drawing", []):
		_drawing.append(_spot_of(spot, 0))
	for row: Array in plan.get("spin", []):
		_spins.append(_set_down(row))
	for row: Array in plan.get("jib", []):
		_jibs.append(_set_down(row))
	for row: Array in plan.get("lift", []):
		_lifts.append(_set_down(row))


func _spot_of(row: Array, from: int) -> Vector3:
	return Vector3(row[from], row[from + 1], row[from + 2])


## All the pieces a house is ever made of. A try shows one of the three paints of each wall.
func _make_house(row: Array, plate: Array) -> void:
	var frame := Node3D.new()
	frame.name = "FoldingHouse"
	frame.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[4]))).scaled(Vector3.ONE * float(row[5])), Vector3(row[1], row[2], row[3]))
	add_child(frame)
	var walls: Array[Node3D] = []
	for side: int in 4:
		var hinge := Node3D.new()
		frame.add_child(hinge)
		for paint: int in 3:
			_piece(("HWallF%d" if side < 2 else "HWallS%d") % paint, hinge, Vector3.ZERO)
		walls.append(hinge)
	var roofs: Array[Node3D] = []
	for half: int in 2:
		var hinge := Node3D.new()
		frame.add_child(hinge)
		for paint: int in 3:
			_piece("HRoof%d" % paint, hinge, Vector3.ZERO)
		roofs.append(hinge)
	var goods: Array[Node3D] = []
	for title: String in _GOODS:
		goods.append(_piece(title, frame, Vector3.ZERO))
	var label := _plate_of("VERSION 0.0000", ["", plate[0], plate[1], plate[2], plate[3], plate[4], plate[5]], "amber")
	_houses.append({"frame": frame, "walls": walls, "roofs": roofs, "goods": goods, "label": label, "beat": float(row[6]), "try": -1, "plan": {}, "stage": 0})


func _make_claw(row: Array) -> void:
	_claw = _set_down(row)
	for index: int in 3:
		var root := Node3D.new()
		root.rotation.y = TAU * index / 3.0
		root.position = root.basis * Vector3(0.0, -2.4, 3.6)
		_claw.add_child(root)
		_fingers.append(_piece("Finger", root, Vector3.ZERO))
	_cable = _piece("Cable", self, Vector3.ZERO)
	_trolley = _piece("Trolley", self, Vector3.ZERO)
	_trolley.basis = (_claw.get_meta("rest") as Transform3D).basis


func _host() -> Node:
	return get_parent().get_parent().get_node_or_null("PlaygroundToon")


func _process(delta: float) -> void:
	super(delta)
	if _trip != NONE:
		_travel(delta)


func _work_moving() -> void:
	for index: int in _houses.size():
		_work_house(index)
	_work_prototype()
	_work_claw()
	_work_crash()
	_work_board()
	for arm: Node3D in _arms:
		var beat := float(arm.get_meta("beat"))
		var clock := _age * 0.7 + beat * 3.0
		arm.transform = (arm.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, sin(clock * 0.6) * 0.5) * Basis(Vector3.RIGHT, 0.35 + sin(clock) * 0.3), Vector3.ZERO)
		(arm.get_node("Low") as Node3D).rotation.x = 0.9 + sin(clock * 1.4 + 1.0) * 0.5
	for ring: Node3D in _spins:
		# It waits, like anybody who is loading something: one step at a time.
		ring.transform = (ring.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -floorf(_age * 7.0) * TAU / 8.0), Vector3.ZERO)
	for jib: Node3D in _jibs:
		jib.transform = (jib.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, sin(_age * 0.16) * 2.4), Vector3.ZERO)
	for lift: Node3D in _lifts:
		var rise := smoothstep(-0.55, 0.55, sin(_age * 0.5 + float(lift.get_meta("beat"))))
		lift.transform = (lift.get_meta("rest") as Transform3D).translated_local(Vector3.UP * (49.0 + rise * 36.0))
	if _button != null:
		_pressed += get_process_delta_time()
		_button.transform = (_button.get_meta("rest") as Transform3D).translated_local(Vector3.DOWN * 1.9 * (1.0 - smoothstep(0.5, 1.4, _pressed)))


## ---- the houses

## What a house gets wrong in this try. Everybody works it out from the same number.
func _mistakes(seed_from: int) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_from
	var spots: Array[int] = [0, 1, 2, 3, 4]
	for index: int in range(4, 0, -1):
		var other := dice.randi_range(0, index)
		var kept := spots[index]
		spots[index] = spots[other]
		spots[other] = kept
	if spots == [0, 1, 2, 3, 4]:
		spots = [2, 0, 1, 4, 3]
	var paints: Array[int] = []
	var rolls: Array[float] = []
	for index: int in 6:
		paints.append(dice.randi_range(0, 2))
		rolls.append([0.0, 0.0, PI, 0.24, -0.3, PI * 0.5][dice.randi_range(0, 5)])
	return {"spots": spots, "paints": paints, "rolls": rolls, "roof": dice.randi_range(0, 3), "lean": dice.randf_range(-0.07, 0.07), "twist": dice.randf_range(-0.12, 0.12), "words": dice.randi_range(0, _ERRORS.size() - 1)}


func _work_house(index: int) -> void:
	var house := _houses[index]
	var now := ToonNet.now() + float(house["beat"])
	var clock := fposmod(now, _TRY)
	# The walls of the next try are on it from the moment when it lies flat.
	var trying := floori(now / _TRY) + (1 if clock >= _FLAT else 0)
	if trying != int(house["try"]):
		house["try"] = trying
		house["plan"] = _mistakes(trying * 31 + index * 7919)
		_paint_house(house, trying)
	var stage := 0 if clock < _FOLDS else (1 if clock < _RISES else 2)
	if stage != int(house["stage"]):
		house["stage"] = stage
		if stage > 0:
			_heard(_FOLD_SFX if stage == 1 else _BUILD_SFX, (house["frame"] as Node3D).position, -9.0)
	var mistakes: Dictionary = house["plan"]
	var frame := house["frame"] as Node3D
	# How much everything stands: the walls first, then the roof, then what belongs on them.
	var walls := 1.0
	var roof := 1.0
	var goods := 1.0
	if clock >= _RISES:
		var up := clock - _RISES
		walls = _spring(clampf(up / 1.1, 0.0, 1.0))
		roof = smoothstep(0.9, 1.7, up)
		goods = up
	elif clock >= _FOLDS:
		var down := clock - _FOLDS
		goods = 0.0
		roof = 1.0 - smoothstep(0.35, 1.0, down)
		walls = 1.0 - smoothstep(0.8, _FLAT - _FOLDS, down)
	else:
		goods = 99.0
	var tremble := 0.0
	if clock > _FOLDS - 0.9 and clock < _FOLDS:
		tremble = sin(clock * 46.0) * 0.012
	elif clock > _FLAT and clock < _RISES:
		tremble = sin(clock * 60.0) * 0.02
	var lean := float(mistakes["lean"]) * walls + tremble
	var panels: Array[Node3D] = house["walls"]
	for side: int in 4:
		_stand_wall(panels[side], side, walls, lean)
	_lay_roof(house["roofs"], int(mistakes["roof"]), roof, walls, float(mistakes["twist"]), lean)
	var things: Array[Node3D] = house["goods"]
	var spots: Array[int] = mistakes["spots"]
	var rolls: Array[float] = mistakes["rolls"]
	for thing: int in things.size():
		var size := 1.0
		if clock >= _RISES:
			size = _spring(clampf((goods - 1.6 - thing * 0.2) / 0.5, 0.0, 1.0))
		elif clock >= _FOLDS:
			size = 1.0 - smoothstep(thing * 0.06, 0.25 + thing * 0.06, clock - _FOLDS)
		things[thing].visible = size > 0.02
		if things[thing].visible:
			things[thing].transform = Transform3D(Basis(Vector3.BACK, lean), Vector3.ZERO) * _good_spot(_GOODS[thing], spots[thing], rolls[thing]).scaled_local(Vector3.ONE * size)
	frame.visible = true


## Up, a little too far, and back.
func _spring(part: float) -> float:
	return 1.0 - cos(part * PI * 2.5) * (1.0 - part) * (1.0 - part)


func _stand_wall(hinge: Node3D, side: int, up: float, lean: float) -> void:
	# They fall inwards on top of each other, so each hinge is a little higher than the last.
	var turn: float = [0.0, PI, PI * 0.5, -PI * 0.5][side]
	var out := _HALF_DEEP if side < 2 else _HALF_WIDE
	var facing := Basis(Vector3.UP, turn)
	var low: float = 0.9 + [2.0, 3.4, 0.0, 1.0][side] * (1.0 - up)
	hinge.transform = Transform3D(Basis(Vector3.BACK, lean), Vector3.ZERO) * Transform3D(facing * Basis(Vector3.RIGHT, -PI * 0.5 * (1.0 - up)), facing * Vector3(0.0, 0.0, out) + Vector3.UP * low)


## The ridge comes down on the walls. In some tries it is upside down, on one side or the wrong way round.
func _lay_roof(halves: Array[Node3D], wrong: int, closed: float, walls: float, twist: float, lean: float) -> void:
	var slope := -_SLOPE if wrong != 1 else _SLOPE * 0.8
	var turn := twist if wrong != 2 else PI * 0.5
	var aside := 7.0 if wrong == 3 else 0.0
	var high := lerpf(6.0, _RIDGE + 2.0, clampf(walls, 0.0, 1.0)) + (1.0 - closed) * 5.0 * clampf(walls * 2.0, 0.0, 1.0)
	for half: int in 2:
		var facing := Basis(Vector3.UP, turn * closed + PI * half)
		halves[half].transform = Transform3D(Basis(Vector3.BACK, lean), Vector3.ZERO) * Transform3D(facing * Basis(Vector3.BACK, slope * closed), Vector3(aside * closed, high, 0.0))


func _good_spot(title: String, spot: int, roll: float) -> Transform3D:
	var hangs := _FLAT_GOODS.has(title)
	var out := Basis.IDENTITY
	var place := Vector3.ZERO
	match spot:
		0:
			place = Vector3(-9.0, 9.5, _HALF_DEEP + 0.9)
		1:
			place = Vector3(10.0, 12.9, _HALF_DEEP + 0.9)
		2:
			# On the ridge everything stands.
			return Transform3D(Basis(Vector3.UP, roll), Vector3(-6.0, _RIDGE + (9.0 if hangs else 2.4), 0.0))
		3:
			out = Basis(Vector3.UP, PI * 0.5)
			place = Vector3(_HALF_WIDE + 1.6, 12.9, 0.0)
		_:
			out = Basis(Vector3.UP, -PI * 0.5)
			place = Vector3(-_HALF_WIDE - 1.6, 12.9, 0.0)
	if hangs:
		return Transform3D(out * Basis(Vector3.BACK, roll), place)
	return Transform3D(out * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, roll), place)


func _paint_house(house: Dictionary, trying: int) -> void:
	var mistakes: Dictionary = house["plan"]
	var paints: Array[int] = mistakes["paints"]
	var hinges: Array[Node3D] = []
	hinges.append_array(house["walls"])
	hinges.append_array(house["roofs"])
	for index: int in hinges.size():
		for paint: int in hinges[index].get_child_count():
			(hinges[index].get_child(paint) as Node3D).visible = paint == paints[index]
	(house["label"] as Label3D).text = "VERSION 0.%d\n%s" % [posmod(trying, 9000) + 1000, _ERRORS[int(mistakes["words"])]]
	_fit(house["label"] as Label3D, 20.0, 4.6)


func _fit(label: Label3D, wide: float, tall: float) -> void:
	var size := label.font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size)
	label.pixel_size = minf(wide / maxf(size.x, 1.0), tall / maxf(size.y, 1.0))


## ---- the prototype

func _socket(index: int) -> Transform3D:
	match index:
		0:
			return Transform3D(Basis.IDENTITY, Vector3(0.0, 59.5, 0.0))
		1:
			return Transform3D(Basis(Vector3.BACK, 1.95) * Basis(Vector3.UP, 0.4), Vector3(-18.5, 51.0, 0.0))
		2:
			return Transform3D(Basis(Vector3.BACK, -1.95) * Basis(Vector3.UP, -0.4), Vector3(18.5, 51.0, 0.0))
		_:
			return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 35.5, 12.0))


func _order(trying: int) -> Array[int]:
	var dice := RandomNumberGenerator.new()
	dice.seed = trying * 131 + 5
	var order: Array[int] = [0, 1, 2, 3]
	for index: int in range(3, 0, -1):
		var other := dice.randi_range(0, index)
		var kept := order[index]
		order[index] = order[other]
		order[other] = kept
	return order


func _work_prototype() -> void:
	if _proto.is_empty():
		return
	var now := ToonNet.now()
	var trying := floori(now / _SWAP)
	var clock := fposmod(now, _SWAP)
	if trying != _proto_try:
		_proto_try = trying
		_proto_was = _order(trying)
		_proto_next = _order(trying + 1)
	var gone := clampf((clock - (_SWAP - _FLY)) / _FLY, 0.0, 1.0)
	for index: int in _proto.size():
		var from := _socket(_proto_was[index])
		var to := _socket(_proto_next[index])
		var sway := Basis(Vector3.BACK, sin(_age * 1.6 + index * 2.0) * 0.14) * Basis(Vector3.RIGHT, sin(_age * 2.1 + index) * 0.12)
		if _proto_was[index] == _proto_next[index] or gone <= 0.0:
			_proto[index].transform = _proto_at * from * Transform3D(sway, Vector3.ZERO)
			continue
		var part := smoothstep(0.12, 0.88, gone)
		# It pops out of its hole, flies around the others and goes into the next one.
		var out := sin(gone * PI)
		var at := from.origin.lerp(to.origin, part) + (from.basis.y * (1.0 - part) + to.basis.y * part) * out * 16.0
		at += Vector3(0.0, 8.0, [18.0, -16.0, 10.0, 26.0][index]) * out
		var turn := Quaternion(from.basis.orthonormalized()).slerp(Quaternion(to.basis.orthonormalized()), part)
		_proto[index].transform = _proto_at * Transform3D(Basis(turn) * Basis(Vector3.UP, part * TAU), at)


## ---- the claw

func _claw_clock() -> float:
	return fposmod(ToonNet.now(), _ROUND)


## Where the claw hangs at this moment, in the measures of the district.
func _claw_at(clock: float) -> Vector3:
	var high := _CLAW_WAITS
	var flat := _pad
	if clock < _COMES_DOWN:
		high = _CLAW_WAITS + sin(clock * 2.0) * 0.5
	elif clock < _GRABS:
		high = lerpf(_CLAW_WAITS, _CLAW_LOW, smoothstep(_COMES_DOWN, _GRABS - 0.15, clock))
	elif clock < _LEAVES:
		high = lerpf(_CLAW_LOW, _CLAW_HIGH, smoothstep(_GRABS + 0.25, _IS_UP, clock))
		flat = _pad.lerp(_scan, smoothstep(_IS_UP - 0.3, _AT_SCAN, clock))
		if clock > _SCANNED:
			flat = _scan.lerp(_bin, smoothstep(_SCANNED, _AT_BIN, clock))
	else:
		flat = _bin.lerp(_pad, smoothstep(_LEAVES, _BACK, clock))
		high = lerpf(_CLAW_HIGH, _CLAW_WAITS, smoothstep(_BACK - 0.6, _ROUND - 0.3, clock))
	return Vector3(flat.x, high, flat.z)


func _work_claw() -> void:
	if _claw == null or not _pad.is_finite():
		return
	var clock := _claw_clock()
	var at := _claw_at(clock)
	var rest := (_claw.get_meta("rest") as Transform3D).basis
	var moves := (_claw_at(minf(clock + 0.1, _ROUND)) - _claw_at(maxf(clock - 0.1, 0.0))) * 5.0
	moves.y = 0.0
	# What hangs on a cable lags behind.
	var tips := Basis(Vector3.UP.cross(moves).normalized(), -minf(moves.length() * 0.008, 0.2)) if moves.length() > 0.5 else Basis.IDENTITY
	_claw.transform = Transform3D(tips * rest, at)
	_trolley.position = Vector3(at.x, _rail - 1.5, at.z)
	_cable.transform = Transform3D(Basis.from_scale(Vector3(1.0, maxf(_rail - at.y - 3.0, 0.1), 1.0)), at + Vector3.UP * 3.0)
	var shut := smoothstep(_GRABS - 0.1, _GRABS + 0.25, clock) * (1.0 - smoothstep(_LETS_GO - 0.1, _LETS_GO + 0.2, clock))
	for finger: Node3D in _fingers:
		finger.rotation.x = lerpf(-0.75, 0.12, shut)
	if _last_claw < _GRABS and clock >= _GRABS and clock - _last_claw < 1.0:
		_grab()
	if _last_claw < _AT_SCAN and clock >= _AT_SCAN and clock - _last_claw < 1.0:
		_heard(_SCAN_SFX, _scan, -4.0)
		if _trip == CLAW:
			_talk(_VERDICTS[_verdicts % _VERDICTS.size()], to_global(_scan_mouth))
			_verdicts += 1
	_last_claw = clock
	_show_crate(clock, at)
	var words := "NEXT PICK-UP: %d" % maxi(ceili(_GRABS - clock), 0)
	if clock >= _GRABS:
		words = "SORTING..." if clock < _AT_SCAN else ("REJECTED!" if clock < _LEAVES else "NEXT PICK-UP: %d" % ceili(_ROUND + _GRABS - clock))
	if words != _count_said:
		_count_said = words
		for label: Label3D in _counts:
			label.text = words


func _show_crate(clock: float, at: Vector3) -> void:
	if clock < _GRABS:
		_crate_rides = false
		# There is always something to sort when nobody stands there.
		var grown := _spring(clampf((clock - 1.0) / 0.5, 0.0, 1.0)) if clock > 1.0 else 0.0
		_crate.visible = grown > 0.02 and not _somebody_near(_pad, _ON_PAD + 2.0)
		_crate.transform = (_crate.get_meta("rest") as Transform3D).scaled_local(Vector3.ONE * maxf(grown, 0.02))
		return
	_crate.visible = _crate_rides and clock < _LETS_GO + 0.9
	var falls := maxf(clock - _LETS_GO, 0.0)
	_crate.transform = Transform3D((_crate.get_meta("rest") as Transform3D).basis, Vector3(at.x, at.y - lerpf(_CRATE_LOW, _CRATE_HELD, smoothstep(_GRABS, _GRABS + 0.5, clock)) - falls * falls * 40.0, at.z))


func _somebody_near(spot: Vector3, far: float) -> bool:
	var place := get_parent().get_parent()
	var who := place.get_node_or_null("Player") as Node3D
	if who != null and _near(who.global_position, spot, far):
		return true
	for other: Node3D in _TRIPS.others(place):
		if _near(other.global_position, spot, far):
			return true
	return false


func _near(at: Vector3, spot: Vector3, far: float) -> bool:
	var there := to_global(spot)
	return _flat_far(at, there) < far and absf(at.y - there.y) < 5.0


## The fingers close: whoever stands on the cross goes up, and otherwise the crate does.
func _grab() -> void:
	_heard(_GRAB_SFX, _pad, -4.0)
	_crate_rides = not _somebody_near(_pad, _ON_PAD + 2.0)
	var who := get_parent().get_parent().get_node_or_null("Player") as CharacterBody3D
	if who == null or not _near(who.global_position, _pad, _ON_PAD):
		return
	_hangs = (who.position - _pad) * Vector3(1.0, 0.0, 1.0)
	_set_off(CLAW, PackedVector3Array([who.position, who.position]))


## ---- the crash test and the drawing board

func _work_crash() -> void:
	if _car == null:
		return
	var clock := fposmod(ToonNet.now() + 2.0, _CRASH_ROUND)
	var far := 0.0
	var flat := 1.0
	if clock < 1.4:
		far = sin(clock * 40.0) * 0.16
	elif clock < _CRASH_AT:
		far = _crash_far * pow((clock - 1.4) / (_CRASH_AT - 1.4), 2.2)
	else:
		var gone := clock - _CRASH_AT
		flat = 1.0 - 0.5 * exp(-gone * 1.1) * (0.75 + 0.25 * cos(gone * 16.0))
		far = lerpf(_crash_far - 7.0 * (1.0 - exp(-gone * 5.0)), 0.0, smoothstep(1.9, _CRASH_ROUND - _CRASH_AT - 0.2, gone))
	if _last_crash < _CRASH_AT and clock >= _CRASH_AT and clock - _last_crash < 1.0:
		_heard(_CRASH_SFX, _car.position, -5.0)
	_last_crash = clock
	var rest := _car.get_meta("rest") as Transform3D
	_car.transform = rest * Transform3D(Basis.from_scale(Vector3(2.0 - flat, 1.0 + (1.0 - flat) * 0.6, flat)), Vector3(0.0, 0.0, far + (1.0 - flat) * 10.0))
	var hit := maxf(clock - _CRASH_AT, 0.0)
	var nods := exp(-hit * 1.3) * sin(hit * 13.0) * 1.2 if hit > 0.0 else -0.25 * smoothstep(1.4, _CRASH_AT, clock)
	_dummy.transform = Transform3D(Basis(Vector3.RIGHT, nods), Vector3(0.0, 11.0 + exp(-hit * 1.2) * absf(sin(hit * 7.0)) * 7.0 * float(hit > 0.0), 0.0))
	# The same wheel comes off every time. It rolls home on its own.
	var side := Vector3(5.5, 2.0, 6.0)
	if hit <= 0.0:
		_lost_wheel.transform = rest * Transform3D(Basis(Vector3.RIGHT, far * 0.4), side + Vector3.BACK * far)
		return
	var back := smoothstep(1.9, _CRASH_ROUND - _CRASH_AT - 0.2, hit)
	var flies := minf(hit / 1.5, 1.0)
	var high := 24.0 * 4.0 * flies * (1.0 - flies)
	_lost_wheel.transform = rest * Transform3D(Basis(Vector3.RIGHT, -hit * 9.0 * (1.0 - back)), side + Vector3(-5.5 * sin(back * PI), high, lerpf(_crash_far - 30.0 * flies, 0.0, back)))


## The wall of the other half goes up piece by piece, and then it comes down all at once.
func _work_board() -> void:
	var clock := fposmod(ToonNet.now() + 5.0, 20.0)
	for panel: Node3D in _panels:
		var turn := float(panel.get_meta("beat"))
		var put_up := clock - turn * 0.85
		var rest := panel.get_meta("rest") as Transform3D
		var size := _spring(clampf(put_up / 0.5, 0.0, 1.0)) if put_up > 0.0 else 0.0
		var falls := maxf(clock - 16.6 - fposmod(turn * 0.37, 0.6), 0.0)
		panel.visible = size > 0.02 and falls < 1.3
		if not panel.visible:
			continue
		var low := rest.origin.y - 5.0
		panel.transform = rest * Transform3D(Basis(Vector3.RIGHT, minf(falls * 1.5, 1.4)).scaled(Vector3.ONE * maxf(size, 0.02)), Vector3(0.0, -minf(falls * falls * 70.0, low), falls * 6.0 + (1.0 - clampf(put_up * 2.0, 0.0, 1.0)) * 14.0))
	if _pencil == null or _drawing.size() < 2:
		return
	var place := fposmod(_age * 0.55, float(_drawing.size() - 1))
	var step := mini(int(place), _drawing.size() - 2)
	var rest_basis := (_pencil.get_meta("rest") as Transform3D).basis
	_pencil.transform = Transform3D(rest_basis * Basis(Vector3.BACK, sin(_age * 9.0) * 0.05), _drawing[step].lerp(_drawing[step + 1], smoothstep(0.0, 1.0, place - step)))


func _heard(path: String, from: Vector3, loud: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_to(to_global(from)) if camera != null else INF
	if far < _HEARD:
		_play(path, loud - 20.0 * far / _HEARD)


## ---- where the local Toon is taken

func _work_toon(at: Vector3) -> void:
	if _trip != NONE:
		return
	var inside := -1
	for index: int in _booths.size():
		if _near(at, _booths[index]["in"], _AT_BOOTH):
			inside = index
	if inside < 0:
		_booth_ready = true
	elif _booth_ready:
		_booth_ready = false
		# It is never the booth that the sign names, and never the same one twice in a row.
		_to_booth = (inside + 1 + _sent % 2) % _booths.size()
		_sent += 1
		if _set_off(BOOTH, PackedVector3Array([_booths[inside]["in"], _booths[_to_booth]["in"]])):
			_play(_BOOTH_SFX, -7.0)
		return
	if _press.is_finite() and _booths.size() > 2 and _near(at, _press, _ON_BUTTON) and _pressed > 2.0:
		var who := get_parent().get_parent().get_node_or_null("Player") as Node3D
		# The two that are not behind the prototype.
		var land := _booths[2 * (_presses % 2)]["out"] as Vector3
		var points := PackedVector3Array()
		for step: int in 37:
			var part := step / 36.0
			points.append(who.position.lerp(land, part) + Vector3.UP * _THROW_HIGH * 4.0 * part * (1.0 - part))
		if _set_off(THROWN, points):
			_pressed = 0.0
			_play(_PRESS_SFX, -4.0)
			_talk(_PRESSED[_presses % _PRESSED.size()], to_global(_press) + Vector3.UP * 7.0)
			_presses += 1


func _set_off(trip: int, points: PackedVector3Array) -> bool:
	var host := _host()
	if _trip != NONE or host == null or points.size() < 2 or bool(host.call("battle_busy")) or bool(host.call("is_held")):
		return false
	host.call("hold_for_race", true)
	_trip = trip
	_way = points
	_done = 0.0
	_turned = float(host.get("_heading"))
	return true


func _travel(delta: float) -> void:
	var host := _host()
	if host == null:
		_trip = NONE
		return
	var toon := host.call("local_toon") as ToonActor
	match _trip:
		CLAW:
			_ride_claw(host, toon, delta)
		BOOTH:
			_change_booths(host, toon, delta)
		_:
			_fly(host, toon, delta)


func _ride_claw(host: Node, toon: ToonActor, delta: float) -> void:
	var clock := _claw_clock()
	if clock >= _LETS_GO or clock < _GRABS:
		_trip = BINNED
		_soft.collision_layer = 0
		_way = _chute.duplicate()
		_way[0] = (get_parent().get_parent().get_node("Player") as Node3D).position
		_done = 0.0
		_play(_BIN_SFX, -6.0)
		return
	var at := _claw_at(clock)
	_hangs = _hangs.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * delta))
	var feet := Vector3(at.x, maxf(at.y - _FEET, _pad.y), at.z) + _hangs
	_turned += delta * 26.0 * float(clock > _IS_UP)
	_show_trip(host, toon, feet, delta)


func _show_trip(host: Node, toon: ToonActor, feet: Vector3, delta: float) -> void:
	host.call("visit_friend", to_global(feet), _turned)
	if toon != null:
		toon.set_locomotion(0.0, false, true, delta)
	host.call("party_pose", _turned, 0.0, true, "")


func _fly(host: Node, toon: ToonActor, delta: float) -> void:
	_done = minf(_done + delta / (_BIN_TIME if _trip == BINNED else _THROW_TIME), 1.0)
	var place := _done * float(_way.size() - 1)
	var index := mini(int(place), _way.size() - 2)
	var ahead := to_global(_way[mini(index + 2, _way.size() - 1)]) - to_global(_way[maxi(index - 1, 0)])
	if Vector2(ahead.x, ahead.z).length() > 0.1:
		var turn := rad_to_deg(atan2(-ahead.x, -ahead.z))
		_turned = rad_to_deg(lerp_angle(deg_to_rad(_turned), deg_to_rad(turn), 1.0 - exp(-9.0 * delta)))
	_show_trip(host, toon, _way[index].lerp(_way[index + 1], place - index), delta)
	if _done >= 1.0:
		_play(_LAND_SFX if _trip == BINNED else _BUILD_SFX, -8.0)
		_arrive(host, toon)


## Faster and faster round and round, and then the same the other way in the wrong booth.
func _change_booths(host: Node, toon: ToonActor, delta: float) -> void:
	var was := _done
	_done = minf(_done + delta / _BOOTH_TIME, 1.0)
	if was < 0.5 and _done >= 0.5:
		_play(_BOOTH_SFX, -9.0)
	_turned += delta * 1500.0 * sin(_done * PI)
	var out := smoothstep(0.86, 1.0, _done)
	var feet := _way[0] if _done < 0.5 else _way[1].lerp(_booths[_to_booth]["out"], out)
	if _done >= 0.86:
		var ahead := to_global(_booths[_to_booth]["out"]) - to_global(_way[1])
		_turned = rad_to_deg(atan2(-ahead.x, -ahead.z))
	host.call("visit_friend", to_global(feet), _turned)
	if toon != null:
		toon.set_locomotion(0.0, false, false, delta)
	host.call("party_pose", _turned, 0.0, false, "")
	if _done >= 1.0:
		_talk(_WRONG_WAY[_sent % _WRONG_WAY.size()], to_global(_way[1]) + Vector3.UP * 19.0)
		_arrive(host, toon)


func _arrive(host: Node, toon: ToonActor) -> void:
	_soft.collision_layer = 1
	_trip = NONE
	host.call("hold_for_race", false)
	if toon != null:
		toon.soft_land()


func _exit_tree() -> void:
	var host := _host() if _trip != NONE and get_parent() != null and get_parent().get_parent() != null else null
	_trip = NONE
	if host != null:
		host.call("hold_for_race", false)
