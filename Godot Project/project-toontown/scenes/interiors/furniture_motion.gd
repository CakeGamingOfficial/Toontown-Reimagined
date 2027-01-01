extends VisibleOnScreenNotifier3D

## Moves one part of a piece of furniture: the blades of a fan turn, and the ring of a coil floats
## up and down. It only runs while the piece is on the screen.

const _SPIN := 5.0
const _FLOAT := 1.6
const _RISE := 0.6

var part: Node3D
## "spin" or "bob".
var how := "spin"

var _home := 0.0
var _age := 0.0


func _ready() -> void:
	set_process(false)
	if part == null:
		return
	_home = part.position.y
	screen_entered.connect(set_process.bind(true))
	screen_exited.connect(set_process.bind(false))


func _process(delta: float) -> void:
	if how == "spin":
		part.rotation.z = wrapf(part.rotation.z - delta * _SPIN, -PI, PI)
		return
	_age = wrapf(_age + delta * _FLOAT, 0.0, TAU)
	part.position.y = _home + sin(_age) * _RISE
