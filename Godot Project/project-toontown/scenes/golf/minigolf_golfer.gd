extends Node3D

## The toon at the ball. They stand beside it, side-on to the shot, with both
## hands on the putter. The putter draws back while the power bar fills, swings
## through when the ball is hit, and the toon cheers or sulks after the hole.

const _PUTTER := "res://assets/minigolf/putter.glb"
## The putter model is this long from the grip to the head.
const _SHAFT := 2.06
const _REACH := 1.75
const _GRIP := "sprinkle-dust"
const _GRIP_AT := 0.8
const _CHEER := "happy"
const _SULK := "bad-putt"
const _DRAW := 1.0
const _THROUGH := 0.75

var _toon: ToonActor
var _putter: Node3D
var _pull := 0.0
var _mood := ""


func dress(style: ToonStyle) -> void:
	_toon = ToonActor.new()
	_toon.name = "Golfer"
	add_child(_toon)
	_toon.show_style(style)
	_toon.set_look_enabled(false)
	var packed := load(_PUTTER) as PackedScene
	if packed != null:
		_putter = Node3D.new()
		_putter.name = "Putter"
		add_child(_putter)
		_putter.add_child(packed.instantiate())


## ball is where the shot starts. ground is the floor under the toon's feet.
func address(ball: Vector3, ground: float, aim: float, pull: float) -> void:
	_calm()
	_pull = pull
	_hold(ball, ground, aim, -pull * _DRAW)


## The swing passes the ball in a tenth of a second, then the club settles.
func follow_through(ball: Vector3, ground: float, aim: float, age: float) -> void:
	_calm()
	var back := -maxf(_pull, 0.35) * _DRAW
	var turn := 0.0
	if age < 0.16:
		turn = lerpf(back, _THROUGH, age / 0.16)
	elif age < 0.8:
		turn = _THROUGH
	else:
		turn = lerpf(_THROUGH, 0.0, clampf((age - 0.8) / 0.5, 0.0, 1.0))
	_hold(ball, ground, aim, turn)


func react(cheer: bool, age: float) -> void:
	if _toon == null:
		return
	var clip := _CHEER if cheer else _SULK
	if _mood != clip:
		_calm()
		_toon.end_action(_GRIP)
		_mood = clip
	if _putter != null:
		_putter.visible = false
	_toon.pose_action(clip, minf(age, _toon.action_length(clip)))


func _calm() -> void:
	if _mood == "" or _toon == null:
		return
	_toon.end_action(_mood)
	_mood = ""


func _hold(ball: Vector3, ground: float, aim: float, turn: float) -> void:
	if _toon == null:
		return
	var forward := Vector3(cos(aim), 0.0, sin(aim))
	var facing := Vector3(-sin(aim), 0.0, cos(aim))
	var spot := ball - facing * _REACH
	spot.y = ground
	_toon.global_position = spot
	_stand(rad_to_deg(atan2(-facing.x, -facing.z)) + turn * 14.0)
	_toon.pose_action(_GRIP, _GRIP_AT)
	if _putter == null:
		return
	_putter.visible = true
	var grip := _hands(spot, facing)
	var head := ball - forward * (MiniGolfRules.BALL_RADIUS + 0.1)
	head.y = ball.y - MiniGolfRules.BALL_RADIUS + 0.12
	var shaft := head - grip
	var length := shaft.length()
	if length < 0.1:
		return
	shaft = shaft.rotated(facing, turn) / length
	var up := -shaft
	var blade := (forward - up * forward.dot(up))
	if blade.length_squared() < 0.0001:
		return
	blade = blade.normalized()
	var size := length / _SHAFT
	_putter.global_transform = Transform3D(Basis(blade.cross(up), blade, up).scaled(Vector3.ONE * size), grip)


## A toon's body is modelled lying Z-up. This stands it on its feet.
func _stand(heading: float) -> void:
	var size := _toon.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	_toon.transform.basis = upright.rotated(Vector3.UP, deg_to_rad(heading)).scaled(Vector3.ONE * size)


func _hands(spot: Vector3, facing: Vector3) -> Vector3:
	var right := _toon._find(_toon, "joint_Rhold")
	var left := _toon._find(_toon, "joint_Lhold")
	if right != null and left != null:
		return (right.global_position + left.global_position) * 0.5
	return spot + facing * 0.75 + Vector3.UP * 1.3
