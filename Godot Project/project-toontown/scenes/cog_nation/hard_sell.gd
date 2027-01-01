extends "res://scenes/cog_nation/district_place.gd"

## Hard Sell Heights, the Sellbot corner of the Cog Nation city. Its model and its plan come from
## tools/pipeline_pass/hard_sell.py.

const _RING_SFX := "res://assets/audio/sfx/telephone_ring.ogg"
const _PICK_SFX := "res://assets/audio/sfx/telephone_pickup1.ogg"
const _HANG_SFX := "res://assets/audio/sfx/telephone_hang_up.ogg"
const _BELL_SFX := "res://assets/audio/sfx/SZ_trolley_bell.ogg"

## The giant telephone: how often it rings, for how long and how far off that is heard.
const _CALL := 14.0
const _RINGS := 3.2
const _CALL_HEARD := 330.0
const _BOOTH_HEARD := 90.0
## How close a Toon stands to the middle of a booth and of the bell.
const _IN_BOOTH := 3.8
const _UNDER_BELL := 6.0
const _SWING := 5.0
const _NO_CARD := "KEY CARD, PLEASE.\nNO CARD? THEN PLEASE HOLD. FOREVER."
## What the six phones have to say, each in its turn.
const _CALLS: Array[String] = [
	"Congratulations! You have won a chance to pay us.",
	"We are calling about your pie's extended warranty.",
	"Your call is important to us. You are not.",
	"Press 1 to buy. Press 2 to buy two.",
	"Is this a good time? We do not care.",
	"This is a recording. So is the next one.",
	"Would you like to sell a friend?",
	"Hello, Toon. We were just scowling about you.",
	"Hold the line. Now hold this bill.",
	"Our prices are falling! Look out below!",
	"You have reached the Complaint Desk. Good-bye.",
	"Do not hang up. We know where you stand.",
]
## The ten numbers the giant telephone dials, over and over.
const _NUMBER: Array[int] = [3, 7, 1, 9, 5, 2, 8, 4, 10, 6]
const _DIAL_TIME := 3.4

var _cones: Array[Node3D] = []
var _horns: Array[Node3D] = []
var _phones: Array[Node3D] = []
var _dancers: Array[Dictionary] = []
var _dial: Node3D
var _handset: Node3D
var _bell: Node3D
var _bell_rung := -100.0
var _was_under := false
var _booth_in := -1
var _said := 0
var _rang := -1
var _booth_rang := -1


func _init() -> void:
	slug = "hard_sell"
	no_card = _NO_CARD


func _furnish(plan: Dictionary) -> void:
	for row: Array in plan.get("pulse", []):
		_cones.append(_set_down(row))
	for row: Array in plan.get("roam", []):
		_horns.append(_set_down(row))
	for row: Array in plan.get("booth", []):
		_phones.append(_set_down(row))
	for row: Array in plan.get("tube", []):
		_blow_up(row)
	for row: Array in plan.get("dial", []):
		_dial = _set_down(row)
	for row: Array in plan.get("ring", []):
		_handset = _set_down(row)
	for row: Array in plan.get("bell", []):
		_bell = _set_down(row)
	for small: Node3D in _cones + _phones:
		_hide_small(small)


## A tall paper Cog who dances on a fan: a row of pipes, each standing on the one below.
func _blow_up(row: Array) -> void:
	var stand := Node3D.new()
	stand.name = "TubeMan"
	stand.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[4]))).scaled(Vector3.ONE * float(row[5])), Vector3(row[1], row[2], row[3]))
	add_child(stand)
	_piece("TubeFan", stand, Vector3.ZERO)
	var joints: Array[Node3D] = []
	var arms: Array[Node3D] = []
	var below: Node3D = stand
	for index: int in 5:
		below = _piece("TubeSeg", below, Vector3(0.0, 3.2 if index == 0 else 4.3, 0.0))
		joints.append(below)
		if index == 4:
			for side: float in [-1.0, 1.0]:
				var arm: Node3D = below
				for part: int in 3:
					arm = _piece("TubeArm", arm, Vector3(side * 2.3, 2.6, 0.0) if part == 0 else Vector3(0.0, 3.9, 0.0))
					arm.set_meta("side", side)
					arms.append(arm)
	joints.append(_piece("TubeTop", below, Vector3(0.0, 4.3, 0.0)))
	_hide_small(stand)
	_dancers.append({"joints": joints, "arms": arms, "beat": float(row[6])})


func _work_moving() -> void:
	for cone: Node3D in _cones:
		var rest: Transform3D = cone.get_meta("rest")
		var thump := pow(maxf(sin(_age * 7.4 + float(cone.get_meta("beat")) * 0.6), 0.0), 3.0)
		cone.position = rest.origin + rest.basis.z * thump * 0.13
	for index: int in _horns.size():
		_horns[index].rotation.y = _age * (0.42 if index % 2 == 0 else -0.5)
	for dancer: Dictionary in _dancers:
		_dance(dancer)
	if _dial != null:
		var turn := int(_age / _DIAL_TIME)
		var clock := fposmod(_age, _DIAL_TIME)
		var far := deg_to_rad(36.0 * float(_NUMBER[turn % _NUMBER.size()]) * 0.82)
		var wound := smoothstep(0.0, 1.3, clock) - clampf((clock - 1.5) / 1.5, 0.0, 1.0)
		_dial.transform = (_dial.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -far * wound), Vector3.ZERO)
	if _handset != null:
		var clock := fposmod(_age, _CALL)
		var shake := 1.0 if clock < _RINGS and fposmod(clock, 1.6) < 1.1 else 0.0
		var hop := Vector3(0.0, absf(sin(_age * 17.0)) * 2.6 * shake, 0.0)
		_handset.transform = (_handset.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, sin(_age * 34.0) * 0.035 * shake), hop)
	if _bell != null:
		var since := _age - _bell_rung
		var swing := sin(since * 6.5) * 0.5 * clampf(1.0 - since / _SWING, 0.0, 1.0)
		_bell.transform = (_bell.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, swing), Vector3.ZERO)
	for index: int in _phones.size():
		var phone := _phones[index]
		var rest: Transform3D = phone.get_meta("rest")
		if index == _booth_in:
			phone.transform = rest * Transform3D(Basis(Vector3.BACK, 0.5), Vector3(1.2, 2.2, 1.0))
		elif index == _booth_rang % maxi(_phones.size(), 1) and fposmod(_age, 7.0) < 2.4:
			phone.transform = rest * Transform3D(Basis(Vector3.BACK, sin(_age * 40.0) * 0.09), Vector3(0.0, absf(sin(_age * 20.0)) * 0.3, 0.0))
		else:
			phone.transform = rest


## Every pipe leans a little more than the one below it, and now and then the air gives out.
func _dance(dancer: Dictionary) -> void:
	var beat := _age + float(dancer["beat"])
	var joints: Array[Node3D] = dancer["joints"]
	var slump := pow(maxf(sin(beat * 0.9), 0.0), 8.0) * 0.5
	for index: int in joints.size():
		var late := beat * 4.6 - float(index) * 0.75
		joints[index].rotation = Vector3(sin(late * 0.8) * 0.16 + slump, sin(late * 0.5) * 0.12, sin(late) * 0.2)
	for arm: Node3D in dancer["arms"]:
		var side := float(arm.get_meta("side"))
		var first := joints.has(arm.get_parent())
		var wave := sin(beat * 8.0 + side * 1.3) * 0.55
		arm.rotation.z = -side * (1.0 if first else 0.0) + wave * (1.0 if first else 0.7)


func _work_sounds(camera: Camera3D) -> void:
	var turn := int(_age / _CALL)
	if turn != _rang and _handset != null:
		_rang = turn
		_ring(_handset.global_position, camera, _CALL_HEARD)
	turn = int(_age / 7.0)
	if turn != _booth_rang and not _phones.is_empty():
		_booth_rang = turn
		if turn % _phones.size() != _booth_in:
			_ring(_phones[turn % _phones.size()].global_position, camera, _BOOTH_HEARD)


func _ring(from: Vector3, camera: Camera3D, heard: float) -> void:
	var far := camera.global_position.distance_to(from)
	if far < heard:
		_play(_RING_SFX, -10.0 - 16.0 * far / heard)


## What a Toon does here: rings the bell or picks up a phone.
func _work_toon(at: Vector3) -> void:
	if _bell != null:
		var under := _flat_far(at, _bell.global_position) < _UNDER_BELL
		if under and not _was_under:
			_bell_rung = _age
			_play(_BELL_SFX, -5.0)
		_was_under = under
	var inside := -1
	for index: int in _phones.size():
		var rest := global_transform * (_phones[index].get_meta("rest") as Transform3D)
		if _flat_far(at, rest * Vector3(0.0, 0.0, 2.5)) < _IN_BOOTH:
			inside = index
	if inside != _booth_in:
		if inside >= 0:
			_play(_PICK_SFX, -5.0)
			_talk(_CALLS[_said % _CALLS.size()], (global_transform * (_phones[inside].get_meta("rest") as Transform3D)).origin + Vector3(0.0, 4.0, 0.0))
			_said += 1
		else:
			_play(_HANG_SFX, -7.0)
			_talks_left = minf(_talks_left, 0.4)
		_booth_in = inside
