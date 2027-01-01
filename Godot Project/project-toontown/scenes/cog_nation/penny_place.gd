extends "res://scenes/cog_nation/district_place.gd"

## Penny Pincher Place, the Cashbot corner of the Cog Nation city. Its model and its plan come from
## tools/pipeline_pass/penny_place.py. The river of coins runs on a belt that carries a Toon along.

const _CLINK_SFX := "res://assets/audio/sfx/ring_get.ogg"
const _STAMP_DOWN_SFX := "res://assets/cog_hq/audio/CHQ_FACT_stomper_large.ogg"
const _STAMP_SOUND_FAR := 260.0
const _BEEP_SFX := "res://assets/audio/sfx/tick_counter.ogg"

## How fast the river runs, and how long each piece of it is.
const _FLOW := 11.0
const _FLOW_LONG := 5.0
## The press: how long one coin takes and how high the stamp goes.
const _PRESS := 3.2
const _PRESS_UP := 27.0
## How close a Toon comes before the pig minds, and how long it shakes.
const _PIG_NEAR := 24.0
const _PIG_SHAKE := 1.5
const _AT_MACHINE := 5.0
## How high coins fall out of a mouth, and how fast.
const _FALL_GRAVITY := 46.0
const _NO_CARD := "NO KEY CARD? THERE IS A FEE FOR ASKING.\nTHERE IS ALSO A FEE FOR THE FEE."
const _MACHINES: Array[String] = [
	"Insert your card. Thank you. It is our card now.",
	"You have been charged $5 for walking up to me.",
	"Your balance is: funny.",
	"Would you like a receipt? That is another $3.",
	"Jellybeans are not money. We will take them anyway.",
	"Please look away while I count your money.",
	"Out of order. Out of cash. Out of patience.",
	"Checking your account... We checked. We kept it.",
	"Press YES to pay. Press NO to pay later.",
	"For your safety, I have locked up your savings. From you.",
	"Time is money. You owe me eight seconds.",
	"Withdraw? I can only deposit. Into me.",
]
const _PIG_SAYS: Array[String] = [
	"OINK. THAT WILL BE $5.",
	"A PENNY SAVED IS A PENNY I ATE.",
	"I AM NOT FULL. I AM INVESTED.",
	"DO YOU HAVE CHANGE? GIVE IT.",
]

var _wheels_: Array[Node3D] = []
var _pennies: Array[Node3D] = []
var _claws: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _beads: Array[Dictionary] = []
var _stamper: Node3D
var _stamped := -1
var _pig: Node3D
var _pig_coin: Node3D
var _pig_minds := -100.0
var _pig_was_near := false
var _pig_said := 0
## As [where a Toon stands, where the words are].
var _tellers: Array[PackedVector3Array] = []
var _teller := -1
var _said := 0
## The river: its points, how long it is and its three kinds of pieces.
var _way: PackedVector3Array = []
var _way_far: PackedFloat32Array = []
var _way_long := 1.0
var _flows: Array[MultiMesh] = []


func _init() -> void:
	slug = "penny_place"
	no_card = _NO_CARD


func _furnish(plan: Dictionary) -> void:
	for row: Array in plan.get("knob", []):
		var wheel := _set_down(row)
		_wheels_.append(wheel)
		if float(row[5]) < 0.6:
			_hide_small(wheel)
	for row: Array in plan.get("spin_", []):
		_pennies.append(_set_down(row))
	for row: Array in plan.get("claw", []):
		_claws.append(_set_down(row))
	for row: Array in plan.get("clock", []):
		_hands.append(_set_down(row))
	for row: Array in plan.get("bead", []):
		var bead := _set_down(row)
		_hide_small(bead)
		_beads.append({"bead": bead, "line": float(row[6]), "index": float(row[7]), "count": float(row[8])})
	for row: Array in plan.get("stamp", []):
		_stamper = _set_down(row)
	for row: Array in plan.get("pig", []):
		_pig = _set_down(row)
		_pig_coin = _piece("BigCoin", _pig, Vector3.ZERO)
	for row: Array in plan.get("teller", []):
		_tellers.append(PackedVector3Array([Vector3(row[0], row[1], row[2]), Vector3(row[3], row[4], row[5])]))
	for row: Array in plan.get("belt", []):
		_belt(row)
	for row: Array in plan.get("fall", []):
		_pour_coins(row)
	_fill_river(plan.get("river", []) as Array)


## A piece of the bed of the river, which carries whoever stands on it.
func _belt(row: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Belt"
	body.collision_layer = 1
	body.collision_mask = 0
	body.constant_linear_velocity = Vector3(float(row[7]), 0.0, float(row[8])) * _FLOW
	add_child(body)
	_solid(body, Vector3(row[3], row[4], row[5]), Vector3(row[0], row[1], row[2]), deg_to_rad(float(row[6])))


func _fill_river(points: Array) -> void:
	if points.size() < 3:
		return
	for row: Array in points:
		_way.append(Vector3(row[0], row[1], row[2]))
	_way.append(_way[0])
	var far := 0.0
	_way_far.append(far)
	for index: int in range(1, _way.size()):
		far += _way[index].distance_to(_way[index - 1])
		_way_far.append(far)
	_way_long = far
	var each := int(far / _FLOW_LONG / 3.0)
	for kind: int in 3:
		var part := _bits.find_child("Flow" + ["A", "B", "C"][kind], true, false) as MeshInstance3D
		if part == null:
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part.mesh
		many.instance_count = each
		var bed := MultiMeshInstance3D.new()
		bed.name = "River%d" % kind
		bed.multimesh = many
		bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bed)
		_flows.append(many)
	_run_river()


func _run_river() -> void:
	var total := 0
	for many: MultiMesh in _flows:
		total += many.instance_count
	if total == 0:
		return
	var gap := _way_long / float(total)
	# The pieces come in order along the way, so each look for its place starts at the last one.
	var spot := 0
	var slid := fposmod(_age * _FLOW, gap * 3.0)
	for index: int in total:
		var far := float(index) * gap + slid
		if far >= _way_long:
			far -= _way_long
			spot = 0
		while spot < _way_far.size() - 2 and _way_far[spot + 1] < far:
			spot += 1
		var along := _way[spot + 1] - _way[spot]
		var part := (far - _way_far[spot]) / maxf(_way_far[spot + 1] - _way_far[spot], 0.001)
		var turn := Basis(Vector3.UP, atan2(along.x, along.z))
		_flows[index % 3].set_instance_transform(index / 3, Transform3D(turn, _way[spot] + along * part))


## Coins that drop out of a mouth. The row's last number is how far they fall.
func _pour_coins(row: Array) -> void:
	var part := _bits.find_child("CoinBit", true, false) as MeshInstance3D
	if part == null:
		return
	var deep := float(row[6])
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(3.4, 0.4, 2.6)
	way.direction = Vector3.DOWN
	way.spread = 8.0
	way.initial_velocity_min = 3.0
	way.initial_velocity_max = 7.0
	way.gravity = Vector3(0.0, -_FALL_GRAVITY, 0.0)
	way.particle_flag_rotate_y = true
	way.angle_min = -180.0
	way.angle_max = 180.0
	way.angular_velocity_min = -220.0
	way.angular_velocity_max = 220.0
	var life := sqrt(2.0 * deep / _FALL_GRAVITY)
	var coins := GPUParticles3D.new()
	coins.name = "CoinFall"
	coins.amount = maxi(int(90.0 * life), 12)
	coins.lifetime = life
	coins.preprocess = life
	coins.process_material = way
	coins.draw_pass_1 = part.mesh
	coins.position = Vector3(row[1], row[2], row[3])
	coins.visibility_aabb = AABB(Vector3(-12.0, -deep - 6.0, -12.0), Vector3(24.0, deep + 12.0, 24.0))
	coins.visibility_range_end = _SMALL_SIGHT
	add_child(coins)


func _work_moving() -> void:
	_run_river()
	for wheel: Node3D in _wheels_:
		# It is turned a while one way, listens, and is turned back.
		var beat := _age * 0.5 + float(wheel.get_meta("beat")) * 1.7
		var turn := (smoothstep(0.1, 0.5, fposmod(beat, 1.0)) + floorf(beat)) * 1.9
		wheel.transform = (wheel.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, turn if int(absf(beat) / 4.0) % 2 == 0 else -turn), Vector3.ZERO)
	for penny: Node3D in _pennies:
		penny.transform = (penny.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, _age * float(penny.get_meta("beat"))), Vector3.ZERO)
	for hand: Node3D in _hands:
		hand.transform = (hand.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -_age * float(hand.get_meta("beat"))), Vector3.ZERO)
	var nip := pow(maxf(sin(_age * 2.6), 0.0), 6.0) * 0.16
	for claw: Node3D in _claws:
		# The second one is the first one turned round.
		var side := float(claw.get_meta("beat"))
		var turned := Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
		claw.transform = (claw.get_meta("rest") as Transform3D) * Transform3D(turned * Basis(Vector3.BACK, 0.12 - nip), Vector3.ZERO)
	for row: Dictionary in _beads:
		_slide(row)
	if _stamper != null:
		var clock := fposmod(_age, _PRESS)
		var high := 1.0 - pow(clampf(clock / 0.22, 0.0, 1.0), 2.0) if clock < 0.5 else smoothstep(0.5, 2.2, clock)
		_stamper.position = (_stamper.get_meta("rest") as Transform3D).origin + Vector3.UP * high * _PRESS_UP
	if _pig != null:
		var since := _age - _pig_minds
		var shake := clampf(1.0 - since / _PIG_SHAKE, 0.0, 1.0)
		var breath := sin(_age * 1.8) * 0.012
		var tilt := Basis(Vector3.BACK, sin(since * 30.0) * 0.07 * shake).scaled(Vector3(1.0 + breath, 1.0 - breath, 1.0))
		_pig.transform = (_pig.get_meta("rest") as Transform3D) * Transform3D(tilt, Vector3.UP * absf(sin(since * 15.0)) * 1.3 * shake)
		# A coin comes down, turns on the slot for a moment and goes in.
		var drop := fposmod(_age, 5.0)
		_pig_coin.visible = drop < 3.0
		var height := 52.0 - 20.0 * smoothstep(0.0, 1.0, drop) if drop < 1.8 else 32.0 - 9.0 * smoothstep(1.8, 2.6, drop)
		_pig_coin.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 + (1.0 - smoothstep(0.0, 1.8, drop)) * 9.0), Vector3(0.0, height, -1.0))


## The beads of one rod slide over one by one, and then all of them back.
func _slide(row: Dictionary) -> void:
	var bead := row["bead"] as Node3D
	var index := float(row["index"])
	var count := float(row["count"])
	var clock := fposmod(_age * 0.5 + float(row["line"]) * 0.83, count + 2.0)
	var over := smoothstep(0.0, 0.35, clock - (count - 1.0 - index)) - smoothstep(0.0, 0.35, clock - count - 1.0)
	var left := -28.5 + index * 7.0
	var right := 28.5 - (count - 1.0 - index) * 7.0
	bead.transform = (bead.get_meta("rest") as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(lerpf(left, right, over), 0.0, 0.0))


func _work_sounds(camera: Camera3D) -> void:
	if _stamper == null:
		return
	var turn := int(_age / _PRESS)
	if turn == _stamped or fposmod(_age, _PRESS) < 0.18:
		return
	_stamped = turn
	var far := camera.global_position.distance_to(_stamper.global_position)
	if far < _STAMP_SOUND_FAR:
		_play(_STAMP_DOWN_SFX, -10.0 - 18.0 * far / _STAMP_SOUND_FAR)


## What a Toon does here: upsets the pig or asks a machine for money.
func _work_toon(at: Vector3) -> void:
	if _pig != null:
		var close := _flat_far(at, _pig.global_position) < _PIG_NEAR and at.y < to_global(Vector3.ZERO).y + 6.0
		if close and not _pig_was_near:
			_pig_minds = _age
			_play(_CLINK_SFX, -7.0)
			_talk(_PIG_SAYS[_pig_said % _PIG_SAYS.size()], _pig.global_position + Vector3(0.0, 24.0, 0.0))
			_pig_said += 1
		_pig_was_near = close
	var near := -1
	for index: int in _tellers.size():
		if _flat_far(at, to_global(_tellers[index][0])) < _AT_MACHINE and (near < 0 or _flat_far(at, to_global(_tellers[index][0])) < _flat_far(at, to_global(_tellers[near][0]))):
			near = index
	if near != _teller:
		if near >= 0:
			_play(_BEEP_SFX, -5.0)
			_talk(_MACHINES[_said % _MACHINES.size()], to_global(_tellers[near][1]))
			_said += 1
		else:
			_talks_left = minf(_talks_left, 0.4)
		_teller = near
