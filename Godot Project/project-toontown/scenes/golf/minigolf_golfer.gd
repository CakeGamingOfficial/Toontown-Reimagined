extends Node3D

## The toon at the ball. DistributedGolfHole stands them two steps to the left
## of the shot, facing the ball, with the putter in the left hand. They shuffle
## round while they aim, swing, watch the ball roll, and then cheer or sulk.

const _PUTTER := "res://assets/minigolf/putter.glb"
## The putter is this long from the grip to the head. adjustClub stretches it.
const _SHAFT := 2.058
const _STAND_OFF := 2.0
const _BEHIND_BALL := 0.35
const _GRIP := 0.25
const _AIMING := "loop-putt"
const _TURN_LEFT := "rotateL-putt"
const _TURN_RIGHT := "rotateR-putt"
const _SWING := "swing-putt"
const _LOOK := "look-putt"
const _LOOKING := "lookloop-putt"
const _CHEER := "good-putt"
const _SULK := "bad-putt"
const _SULKING := "badloop-putt"
const _SWING_TIME := 23.0 / 24.0
const _SULK_TIME := 32.0 / 24.0

var _toon: ToonActor
var _putter: Node3D
var _clip := ""
var _age := 0.0
var _spot := Vector3.ZERO
var _facing := Vector3.FORWARD
var _head := Vector3.ZERO
## Where the putter sits in the right hand once the swing is over.
var _carried := Transform3D.IDENTITY
var _carrying := false


func dress(style: ToonStyle) -> void:
	_toon = ToonActor.new()
	_toon.name = "Golfer"
	add_child(_toon)
	_toon.show_style(style)
	_toon.set_look_enabled(false)
	for clip: String in [_AIMING, _TURN_LEFT, _TURN_RIGHT, _SWING, _LOOK, _LOOKING, _CHEER, _SULK, _SULKING]:
		_toon.ensure_clip(clip)
	var packed := load(_PUTTER) as PackedScene
	if packed != null:
		_putter = Node3D.new()
		_putter.name = "Putter"
		add_child(_putter)
		_putter.add_child(packed.instantiate())


## ball is the middle of the ball. turning is -1, 0, or 1 for the way they are
## shuffling, where 1 is the right arrow.
func address(ball: Vector3, course: MiniGolfRules.ROLL, aim: float, turning: int, delta: float) -> void:
	if _toon == null:
		return
	var forward := Vector3(cos(aim), 0.0, sin(aim))
	_facing = forward.cross(Vector3.UP)
	_spot = ball - _facing * _STAND_OFF
	var low := ball.y - MiniGolfRules.BALL_RADIUS
	_spot.y = maxf(course.ground(_spot + Vector3.UP * 5.0), low)
	if _spot.y > ball.y + 4.9:
		_spot.y = low
	_head = ball - forward * _BEHIND_BALL
	_carrying = false
	var clip := _AIMING
	if turning > 0:
		clip = _TURN_LEFT
	elif turning < 0:
		clip = _TURN_RIGHT
	_age = _age + delta if clip == _clip else 0.0
	_place(_facing)
	_loop(clip, _age)
	_hold_left()


## The whole shot, from the moment the swing starts. shot is empty until the
## district has worked out where the ball goes.
func swing(age: float, ball: Vector3, shot: Dictionary) -> void:
	if _toon == null:
		return
	if age < _SWING_TIME or shot.is_empty():
		_place(_facing)
		_pose(_SWING, minf(age, _SWING_TIME))
		_hold_left()
		return
	# headsUp points their left side at the ball, which is how look-putt watches.
	var way := ball - _spot
	way.y = 0.0
	if not _carrying:
		_pick_up()
	if way.length() > 0.1:
		_place(way.normalized().cross(Vector3.UP))
	_watch(age - _SWING_TIME, shot)
	_carry()


## ActorIntervals from enterPlayback, laid end to end.
func _watch(age: float, shot: Dictionary) -> void:
	var look := _toon.action_length(_LOOK)
	var sunk := bool(shot.get("in", false))
	var touched := float(shot.get("dropped" if sunk else "touched", 0.0))
	if not sunk and touched <= 0.0:
		if age < look:
			_pose(_LOOK, age)
		else:
			_loop(_LOOKING, age - look)
		return
	var news := touched + MiniGolfRules.ROLL.CONTACT - _SWING_TIME
	if news <= 0.0:
		news = 0.0
	else:
		news = maxf(news, look)
	if age < news:
		if age < look:
			_pose(_LOOK, age)
		else:
			_loop(_LOOKING, age - look)
	elif sunk:
		_loop(_CHEER, age - news)
	elif age < news + _SULK_TIME:
		_pose(_SULK, age - news)
	else:
		_loop(_SULKING, age - news - _SULK_TIME)


func _loop(clip: String, age: float) -> void:
	var length := _toon.action_length(clip)
	_pose(clip, fposmod(age, length) if length > 0.0 else 0.0)


func _pose(clip: String, age: float) -> void:
	if _clip != clip:
		if _clip != "":
			_toon.end_action(_clip)
		_clip = clip
	_toon.pose_action(clip, age)


## A toon's body is modelled lying Z-up. This stands it on its feet.
func _place(facing: Vector3) -> void:
	_toon.global_position = _spot
	var size := _toon.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	_toon.transform.basis = upright.rotated(Vector3.UP, atan2(-facing.x, -facing.z)).scaled(Vector3.ONE * size)


func _hand(right: bool) -> Node3D:
	return _toon.find_child("def_joint_right_hold" if right else "def_joint_left_hold", true, false) as Node3D


## attachClub and adjustClub. The grip is in the left hand and the shaft is
## stretched until the head sits right behind the ball.
func _hold_left() -> void:
	var hand := _hand(false)
	if hand == null or _putter == null:
		return
	var grip := hand.global_position - hand.global_basis.x.normalized() * _GRIP
	var way := _head - grip
	if way.length() < 0.1:
		return
	var turned := Basis.looking_at(way, Vector3.UP) * Basis(Vector3.FORWARD, PI * 0.25)
	_putter.global_transform = Transform3D(turned * Basis.from_scale(Vector3(1.0, 1.0, way.length() / _SHAFT)), grip)


func _pick_up() -> void:
	var hand := _hand(true)
	if hand == null or _putter == null:
		return
	_carrying = true
	_carried = hand.global_transform.affine_inverse() * _putter.global_transform


func _carry() -> void:
	var hand := _hand(true)
	if _carrying and hand != null:
		_putter.global_transform = hand.global_transform * _carried
