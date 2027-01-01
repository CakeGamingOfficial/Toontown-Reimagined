extends "res://scenes/cog_nation/district_place.gd"

## Corner Office Commons, the Bossbot corner of the Cog Nation city. Its model and its plan come
## from tools/pipeline_pass/corner_office.py. The golfer swings by the clock of the server, so he
## hits at the same moment for everybody. A Toon who is hit, kicked or on the slide is moved from
## here, the way city_train.gd does it, and the others see it through the usual messages.

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _HIT_SFX := "res://assets/minigolf/audio/Golf_Hit_Ball.ogg"
const _CHEER_SFX := "res://assets/minigolf/audio/Golf_Crowd_Applause.ogg"
const _MISS_SFX := "res://assets/minigolf/audio/Golf_Sad_Noise_Kicked_Off_Hole.ogg"
const _KICK_SFX := "res://assets/audio/sfx/teleport_boing.ogg"
const _SLIDE_SFX := "res://assets/cog_hq/audio/CHQ_VP_ramp_slide.ogg"
const _GUARD_SFX := "res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg"

## The golfer: how often he swings, when in that time he hits, and how far the club goes back and through.
const _SWING := 7.0
const _HIT := 4.5
const _DOWN := 0.22
const _BACK := 115.0
const _THROUGH := -125.0
const _ON_TEE := 7.5
const _SWING_HEARD := 260.0
## The three ways a Toon travels here: how high it goes above a straight line and how long it takes.
const _SHOT_HIGH := 62.0
const _SHOT_TIME := 2.7
const _KICK_HIGH := 26.0
const _KICK_TIME := 1.5
const _SLIDE_TIME := 7.5
const _AT_SLIDE := 5.5
## The boss: how close a Toon has to stand, when he kicks and how far the boot comes out.
const _ON_CARPET := 7.0
const _KICKS := 4.0
const _BOOT_OUT := 65.0
const _TURN_TIME := 0.7
const _CART_SPEED := 20.0
const _CART_STOPS := 17.0
const _CART_WIDE := 12.0
const _CART_BOX := Vector3(10.0, 15.0, 18.0)
const _GUARD_AT := 30.0
const _GUARD_TILT := 0.62
const _LADDER := 96.0
const _CLIMB := 11.0
const _NO_CARD := "NO KEY CARD, NO CLUB.\nI CHECKED THE LIST. THERE IS NO LIST."
const _FIRED: Array[String] = [
	"You're FIRED! You never worked here? Then you're EARLY!",
	"I am letting you go. Very, very far.",
	"We are giving you the BOOT!",
	"You have been moved to a new position: over there!",
	"Your job has been cut. Here comes the kick!",
	"I like you. You're FIRED!",
	"We are going in a new direction. YOU are going first!",
]
const _FORE: Array[String] = [
	"FORE!",
	"Nice and round. You will fly well.",
	"Straight to the top! It is the only way up here.",
	"I call this a career move!",
]
const _BEEPS: Array[String] = [
	"Beep! I am late for lunch!",
	"Move it! This is the fast lane!",
	"Do you have an appointment with this road?",
]
enum { NONE, SHOT, KICKED, SLIDING }

var _golf_head: Node3D
var _swinger: Node3D
var _ball: Node3D
var _tee := Vector3.INF
var _roof := Vector3.ZERO
var _tilt := 20.0
var _last_clock := 0.0
var _ball_flies := false
var _fores := 0
var _slide := PackedVector3Array()
## Where the local Toon is taken: which way, along what, and how much of it is done.
var _trip := NONE
var _way := PackedVector3Array()
var _done := 0.0
var _turned := 0.0
var _guards: Array[Node3D] = []
var _guarding := 0.0
var _was_guarded := false
var _chair: Node3D
var _boot: Node3D
var _carpet := Vector3.INF
var _lands := Vector3.ZERO
var _boss_mouth := Vector3.ZERO
var _faces := 0.0
var _on_carpet := 0.0
var _kicked := 100.0
var _said := 0
var _climbers: Array[Node3D] = []
var _chutes: Array[Node3D] = []
var _fins: Array[Node3D] = []
var _nod: Node3D
var _carts: Array[StaticBody3D] = []
var _round: Array = []
var _stopped: Array[bool] = []
var _beeps := 0


func _init() -> void:
	slug = "corner_office"
	no_card = _NO_CARD


func _furnish(plan: Dictionary) -> void:
	for row: Array in plan.get("head", []):
		_golf_head = _set_down(row)
	for row: Array in plan.get("swing", []):
		_swinger = _set_down(row)
	for row: Array in plan.get("ball", []):
		_ball = _set_down(row)
	for row: Array in plan.get("guard", []):
		_guards.append(_set_down(row))
	for row: Array in plan.get("chair", []):
		_chair = _set_down(row)
	for row: Array in plan.get("boot", []):
		_boot = _set_down(row)
		_boot.visible = false
	for row: Array in plan.get("climber", []):
		_climbers.append(_set_down(row))
		_hide_small(_climbers[-1])
	for row: Array in plan.get("chute", []):
		_chutes.append(_set_down(row))
	for row: Array in plan.get("fin", []):
		_fins.append(_set_down(row))
		_hide_small(_fins[-1])
	for row: Array in plan.get("nod", []):
		_nod = _set_down(row)
		_hide_small(_nod)
	_tilt = float(plan.get("swing_tilt", _tilt))
	if plan.has("tee"):
		_tee = _spot_of(plan["tee"], 0)
	if plan.has("roof"):
		_roof = _spot_of(plan["roof"], 0)
	for spot: Array in plan.get("slide", []):
		_slide.append(_spot_of(spot, 0))
	if plan.has("fired"):
		_carpet = _spot_of(plan["fired"], 0)
		_lands = _spot_of(plan["fired"], 3)
		_boss_mouth = _spot_of(plan["fired"], 6)
	var rounds: Array = plan.get("carts", [])
	if not rounds.is_empty():
		_round = rounds[0]
	for row: Array in plan.get("cart", []):
		_carts.append(_make_cart(row))
		_stopped.append(false)


func _spot_of(row: Array, from: int) -> Vector3:
	return Vector3(row[from], row[from + 1], row[from + 2])


## A cart is solid, and it stops before it touches anybody.
func _make_cart(row: Array) -> StaticBody3D:
	var look := _set_down(row)
	var body := StaticBody3D.new()
	body.name = "GolfCart"
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("angle", float(look.get_meta("beat")))
	add_child(body)
	look.reparent(body, false)
	look.transform = Transform3D.IDENTITY
	_hide_small(look)
	var box := BoxShape3D.new()
	box.size = _CART_BOX
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = Vector3.UP * _CART_BOX.y * 0.5
	body.add_child(shape)
	_drive(body, 0.0)
	return body


## Along the path around the green. The row says where its middle is, how it is turned and how wide and deep it is.
func _drive(cart: StaticBody3D, far: float) -> void:
	if _round.size() < 6:
		return
	var angle := float(cart.get_meta("angle"))
	var wide := float(_round[4])
	var deep := float(_round[5])
	angle += far / maxf(Vector2(cos(angle) * wide, sin(angle) * deep).length(), 1.0)
	cart.set_meta("angle", angle)
	var turned := Basis(Vector3.UP, deg_to_rad(float(_round[3])))
	var ahead := turned * Vector3(cos(angle) * wide, 0.0, -sin(angle) * deep)
	cart.position = _spot_of(_round, 0) + turned * Vector3(sin(angle) * wide, 0.0, cos(angle) * deep)
	cart.rotation = Vector3(0.0, atan2(ahead.x, ahead.z), 0.0)


func _host() -> Node:
	return get_parent().get_parent().get_node_or_null("PlaygroundToon")


func _process(delta: float) -> void:
	super(delta)
	if _trip != NONE:
		_travel(delta)


func _work_moving() -> void:
	var delta := get_process_delta_time()
	_work_golfer()
	for index: int in _climbers.size():
		_climb(_climbers[index])
	for chute: Node3D in _chutes:
		var rest := chute.get_meta("rest") as Transform3D
		chute.transform = rest * Transform3D(Basis(Vector3.BACK, sin(_age * 0.9) * 0.10) * Basis(Vector3.RIGHT, sin(_age * 0.7) * 0.06), Vector3(sin(_age * 0.5) * 2.0, sin(_age * 1.1) * 2.6, 0.0))
	for fin: Node3D in _fins:
		var beat := float(fin.get_meta("beat"))
		var angle := _age * 0.55 + beat
		var wide := 20.0 + sin(_age * 0.3 + beat) * 4.0
		# It looks along the circle, and it dives now and then.
		fin.transform = (fin.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle) * wide, minf(sin(_age * 0.8 + beat) * 5.0 + 3.0, 0.0), cos(angle) * wide * 0.82))
	if _nod != null:
		_nod.transform = (_nod.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, 0.08 + sin(_age * 5.0) * 0.2), Vector3.ZERO)
	_guarding = move_toward(_guarding, 1.0 if _was_guarded else 0.0, delta * (6.0 if _was_guarded else 1.4))
	for guard: Node3D in _guards:
		guard.transform = (guard.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, float(guard.get_meta("beat")) * _GUARD_TILT * _guarding), Vector3.ZERO)
	_work_boss(delta)


## They go up step by step, slip at the top and start again.
func _climb(climber: Node3D) -> void:
	var clock := fposmod(_age / _CLIMB + float(climber.get_meta("beat")), 1.0)
	var high := clock / 0.86
	var out := 0.0
	var tip := 0.0
	var sway := sin(_age * 5.0 + float(climber.get_meta("beat")) * 9.0) * 0.12
	if clock > 0.86:
		var fall := (clock - 0.86) / 0.14
		high = 1.0 - fall * fall
		out = sin(fall * PI) * 9.0
		tip = -fall * TAU
	climber.transform = (climber.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, tip) * Basis(Vector3.BACK, sway), Vector3(0.0, high * _LADDER, out))


func _clock() -> float:
	return fposmod(ToonNet.now(), _SWING)


## How far the club is turned, in degrees: up and back slowly, then through the ball in no time.
func _club_at(clock: float) -> float:
	if clock < 1.2:
		return sin(clock * 9.0) * 5.0 * (1.0 - clock / 1.2)
	if clock < _HIT - _DOWN:
		return _BACK * smoothstep(1.2, _HIT - 0.9, clock)
	if clock < _HIT + 0.3:
		return lerpf(_BACK, _THROUGH, clampf((clock - _HIT + _DOWN) / (_DOWN + 0.3), 0.0, 1.0))
	return _THROUGH * (1.0 - smoothstep(_HIT + 0.8, _SWING - 0.2, clock))


func _work_golfer() -> void:
	if _swinger == null or not _tee.is_finite():
		return
	var clock := _clock()
	_swinger.transform = (_swinger.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(_tilt)) * Basis(Vector3.BACK, deg_to_rad(_club_at(clock))), Vector3.ZERO)
	var gone := clock - _HIT
	# He watches the ball, and then he watches it go.
	var looks := smoothstep(0.1, 0.5, gone) * (1.0 - smoothstep(1.6, 2.4, gone))
	_golf_head.transform = (_golf_head.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, -looks * 1.1) * Basis(Vector3.RIGHT, 0.34 * (1.0 - looks) - 0.2 * looks), Vector3.ZERO)
	var hit := _last_clock < _HIT and clock >= _HIT and clock - _last_clock < 1.0
	_last_clock = clock
	if hit:
		_strike()
	var rest := (_ball.get_meta("rest") as Transform3D)
	if _ball_flies and gone > 0.0:
		var part := gone / _SHOT_TIME
		_ball.visible = part < 1.0
		_ball.transform = Transform3D(rest.basis * Basis(Vector3.RIGHT, -gone * 9.0), _arc(rest.origin, _roof, _SHOT_HIGH, minf(part, 1.0)))
	else:
		_ball.visible = gone < 0.0 and not _somebody_on_tee()
		_ball.transform = rest
	if gone < 0.0:
		_ball_flies = false


func _somebody_on_tee() -> bool:
	var place := get_parent().get_parent()
	var who := place.get_node_or_null("Player") as Node3D
	if who != null and _near(who.global_position, _tee, _ON_TEE + 1.5):
		return true
	for other: Node3D in _TRIPS.others(place):
		if _near(other.global_position, _tee, _ON_TEE + 1.5):
			return true
	return false


func _near(at: Vector3, spot: Vector3, far: float) -> bool:
	var there := to_global(spot)
	return _flat_far(at, there) < far and absf(at.y - there.y) < 5.0


## The club comes through: whoever stands on the target goes up, and otherwise the ball does.
func _strike() -> void:
	var place := get_parent().get_parent()
	var camera := get_viewport().get_camera_3d()
	var far := camera.global_position.distance_to(to_global(_tee)) if camera != null else INF
	if far < _SWING_HEARD:
		_play(_HIT_SFX, -3.0 - 18.0 * far / _SWING_HEARD)
	_ball_flies = not _somebody_on_tee()
	var who := place.get_node_or_null("Player") as CharacterBody3D
	if who == null or not _near(who.global_position, _tee, _ON_TEE):
		return
	var points := PackedVector3Array()
	for step: int in 49:
		points.append(_arc(who.position, _roof, _SHOT_HIGH, step / 48.0))
	if _set_off(SHOT, points):
		_talk(_FORE[_fores % _FORE.size()], _golf_head.global_position + Vector3(0.0, 8.0, 0.0))
		_fores += 1


func _arc(from: Vector3, to: Vector3, high: float, part: float) -> Vector3:
	return from.lerp(to, part) + Vector3.UP * high * 4.0 * part * (1.0 - part)


## The way is in the measures of the district, which stands where the city does.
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
	_done = minf(_done + delta / [1.0, _SHOT_TIME, _KICK_TIME, _SLIDE_TIME][_trip], 1.0)
	# The slide starts slowly. In the air the speed is even.
	var part := lerpf(_done, _done * _done, 0.45) if _trip == SLIDING else _done
	var place := part * float(_way.size() - 1)
	var index := mini(int(place), _way.size() - 2)
	var at := to_global(_way[index].lerp(_way[index + 1], place - index))
	var ahead := to_global(_way[mini(index + 2, _way.size() - 1)]) - to_global(_way[maxi(index - 1, 0)])
	if _trip == KICKED:
		# A Toon who is kicked out flies backwards and looks at the boss.
		ahead = -ahead
	var turn := rad_to_deg(atan2(-ahead.x, -ahead.z))
	_turned = rad_to_deg(lerp_angle(deg_to_rad(_turned), deg_to_rad(turn), 1.0 - exp(-9.0 * delta)))
	host.call("visit_friend", at, _turned)
	var toon := host.call("local_toon") as ToonActor
	if _trip == SLIDING:
		if toon != null:
			toon.pose_synced_loop("sit")
		host.call("party_pose", _turned, 0.0, false, "sit")
	else:
		if toon != null:
			toon.set_locomotion(0.0, false, true, delta)
		host.call("party_pose", _turned, 0.0, true, "")
	if _done >= 1.0:
		_arrive(host, toon)


func _arrive(host: Node, toon: ToonActor) -> void:
	var trip := _trip
	_trip = NONE
	if toon != null and trip == SLIDING:
		toon.release_pose()
		toon.clear_gesture()
	host.call("hold_for_race", false)
	if toon != null:
		toon.soft_land()
	_play(_MISS_SFX if trip == KICKED else _CHEER_SFX, -10.0)


func _exit_tree() -> void:
	var host := _host() if _trip != NONE and get_parent() != null and get_parent().get_parent() != null else null
	_trip = NONE
	if host != null:
		host.call("hold_for_race", false)


func _work_boss(delta: float) -> void:
	if _chair == null or _boot == null:
		return
	# He shows the back of his chair until somebody stands on the carpet.
	var wanted := 1.0 if _on_carpet > 0.0 or _kicked < 2.5 else 0.0
	_faces = move_toward(_faces, wanted, delta / _TURN_TIME)
	_chair.transform = (_chair.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.UP, PI * (1.0 - smoothstep(0.0, 1.0, _faces))) * Basis(Vector3.BACK, sin(_age * 1.2) * 0.03), Vector3.ZERO)
	_kicked += delta
	var out := clampf(_kicked / 0.14, 0.0, 1.0) * (1.0 - smoothstep(0.5, 1.3, _kicked))
	_boot.visible = out > 0.0
	_boot.transform = (_boot.get_meta("rest") as Transform3D).translated_local(Vector3.BACK * out * _BOOT_OUT)


func _work_toon(at: Vector3) -> void:
	var delta := get_process_delta_time()
	_work_carts(at, delta)
	if _trip != NONE:
		_on_carpet = 0.0
		return
	if not _slide.is_empty() and _near(at, _slide[0], _AT_SLIDE):
		if _set_off(SLIDING, _slide):
			_play(_SLIDE_SFX, -8.0)
		return
	var guarded := _reader.is_finite() and _flat_far(at, to_global(_reader)) < _GUARD_AT
	if guarded and not _was_guarded:
		_play(_GUARD_SFX, -8.0)
	_was_guarded = guarded
	if not _carpet.is_finite() or not _near(at, _carpet, _ON_CARPET):
		_on_carpet = 0.0
		return
	if _on_carpet <= 0.0:
		_talk(_FIRED[_said % _FIRED.size()], to_global(_boss_mouth))
		_said += 1
	_on_carpet += delta
	if _on_carpet < _KICKS:
		return
	var who := get_parent().get_parent().get_node_or_null("Player") as Node3D
	var points := PackedVector3Array()
	for step: int in 31:
		points.append(_arc(who.position, _lands, _KICK_HIGH, step / 30.0))
	if _set_off(KICKED, points):
		_kicked = 0.0
		_play(_KICK_SFX, -5.0)
	_on_carpet = 0.0


func _work_carts(at: Vector3, delta: float) -> void:
	for index: int in _carts.size():
		var cart := _carts[index]
		var to := at - cart.global_position
		var blocked := Vector2(to.x, to.z).length() < _CART_STOPS and absf(to.y) < 12.0 and to.dot(cart.global_basis.z) > -_CART_WIDE
		if blocked and not _stopped[index] and _talks_left <= 0.0 and _trip == NONE:
			_talk(_BEEPS[_beeps % _BEEPS.size()], cart.global_position + Vector3(0.0, 17.0, 0.0))
			_beeps += 1
		_stopped[index] = blocked
		if not blocked:
			_drive(cart, _CART_SPEED * delta)
