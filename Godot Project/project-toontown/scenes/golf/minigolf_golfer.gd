extends Node3D

## The toon at the ball. They stand two steps to its left, side-on to the shot, with the
## putter in their left hand reaching down to the ball. The swing is the original's: the
## club meets the ball on frame ten, then the toon watches it go and cheers or sulks.

const _PUTTER := "res://assets/minigolf/putter.glb"
## The putter model is this long from the grip to the head.
const _SHAFT := 2.058
const _ASIDE := 2.0
const _SWING_TIME := 1.0
## The hand lets go of the shaft a little to the side of the joint.
const _GRIP := Vector3(-0.25, 0.0, 0.0)
const _CLIPS: PackedStringArray = [
	"loop-putt", "rotateL-putt", "rotateR-putt", "swing-putt", "look-putt",
	"lookloop-putt", "good-putt", "bad-putt", "badloop-putt",
]

var _toon: ToonActor
var _putter: Node3D
var _clip := ""
var _clock := 0.0
## Where the club sits in the hand, kept from the moment the swing starts.
var _held := Transform3D.IDENTITY
var _hand := "def_joint_left_hold"
var _gripped := false


func dress(style: ToonStyle, effect := 0) -> void:
	_toon = ToonActor.new()
	_toon.name = "Golfer"
	add_child(_toon)
	_toon.show_style(style)
	_toon.set_effect(effect)
	_toon.set_look_enabled(false)
	# Reading a clip takes a moment, and a swing must not stutter.
	for clip: String in _CLIPS:
		_toon.ensure_clip(clip)
	var packed := load(_PUTTER) as PackedScene
	if packed != null:
		_putter = Node3D.new()
		_putter.name = "Putter"
		add_child(_putter)
		_putter.add_child(packed.instantiate())


## Standing over the ball. `turning` is -1 to 1 while the toon shuffles round it.
func address(ball: Vector3, ground: float, aim: float, turning: float, delta: float) -> void:
	if _toon == null:
		return
	_gripped = false
	_hand = "def_joint_left_hold"
	_stand(ball, ground, aim)
	if absf(turning) > 0.05:
		_loop("rotateL-putt" if turning < 0.0 else "rotateR-putt", delta)
	else:
		_loop("loop-putt", delta)
	_reach_for(ball, aim)


## `age` counts from the start of the swing. `good_at` is when the ball drops, or below 0.
func swing(ball: Vector3, ground: float, aim: float, age: float, good_at: float) -> void:
	if _toon == null:
		return
	if not _gripped:
		_stand(ball, ground, aim)
		_show("loop-putt", 0.0)
		_reach_for(ball, aim)
		_grip()
	if age < _SWING_TIME:
		_show("swing-putt", age)
	elif good_at >= 0.0 and age > maxf(good_at, _SWING_TIME):
		_show("good-putt", fposmod(age - maxf(good_at, _SWING_TIME), maxf(_toon.action_length("good-putt"), 0.1)))
	else:
		_watch(age - _SWING_TIME)
	_carry(age)


## Out of swings, or out of time.
func sulk(age: float) -> void:
	if _toon == null:
		return
	var fall := 32.0 / 24.0
	if age < fall:
		_show("bad-putt", age)
	else:
		_show("badloop-putt", fposmod(age - fall, maxf(_toon.action_length("badloop-putt"), 0.1)))
	_carry(_SWING_TIME)


func _watch(age: float) -> void:
	var turn := _toon.action_length("look-putt")
	if age < turn:
		_show("look-putt", age)
	else:
		_show("lookloop-putt", fposmod(age - turn, maxf(_toon.action_length("lookloop-putt"), 0.1)))


func _loop(clip: String, delta: float) -> void:
	_clock = 0.0 if clip != _clip else _clock + delta
	_show(clip, fposmod(_clock, maxf(_toon.action_length(clip), 0.1)))


func _show(clip: String, at: float) -> void:
	if clip != _clip:
		if _clip != "":
			_toon.end_action(_clip)
		_clip = clip
	_toon.pose_action(clip, at)


func _stand(ball: Vector3, ground: float, aim: float) -> void:
	var facing := Vector3(-sin(aim), 0.0, cos(aim))
	var spot := ball - facing * _ASIDE
	spot.y = ground
	_toon.global_position = spot
	# A toon's body is modelled lying Z-up. This stands it on its feet.
	var size := _toon.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	_toon.transform.basis = upright.rotated(Vector3.UP, atan2(-facing.x, -facing.z)).scaled(Vector3.ONE * size)


func _joint() -> Node3D:
	return _toon.find_child(_hand, true, false) as Node3D


## Points the club from the hand to just behind the ball, stretched to touch it.
func _reach_for(ball: Vector3, aim: float) -> void:
	var hand := _joint()
	if _putter == null or hand == null:
		return
	var forward := Vector3(cos(aim), 0.0, sin(aim))
	var grip := hand.global_position + hand.global_basis.orthonormalized() * _GRIP
	var head := ball - forward * (MiniGolfRules.BALL_RADIUS + 0.1)
	var shaft := head - grip
	var length := shaft.length()
	if length < 0.1:
		return
	var up := -shaft / length
	var blade := (forward - up * forward.dot(up)).normalized()
	var stretch := Vector3(1.0, 1.0, length / _SHAFT)
	_putter.global_transform = Transform3D(Basis(blade.cross(up), blade, up) * Basis.from_scale(stretch), grip)


func _grip() -> void:
	_gripped = true
	var hand := _joint()
	if _putter != null and hand != null:
		_held = _palm(hand).affine_inverse() * _putter.global_transform


## The hand without its size, so a flat toon's club is not bent out of shape.
func _palm(hand: Node3D) -> Transform3D:
	return Transform3D(hand.global_basis.orthonormalized(), hand.global_position)


## Halfway through, the toon lets go with the left hand and holds the club in the right.
func _carry(age: float) -> void:
	if _putter == null or not _gripped:
		return
	if age >= _SWING_TIME and _hand != "def_joint_right_hold":
		_hand = "def_joint_right_hold"
		var hand := _joint()
		if hand != null:
			_held = _palm(hand).affine_inverse() * _putter.global_transform
	var holding := _joint()
	if holding != null:
		_putter.global_transform = _palm(holding) * _held
