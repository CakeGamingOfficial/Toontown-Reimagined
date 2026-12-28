extends RefCounted

## How swimming moves a toon. Holding jump swims up, holding dive swims down, and
## letting go drifts gently to the bottom. A toon who reaches the top stays afloat
## there without holding anything, and a fresh press of jump leaps out of the water,
## high enough for a dock.

const RISE := 13.0
const DIVE := -15.0
const DRIFT := -2.4
## The water carries a toon along for a moment after the keys are let go.
const PUSH := 62.0
const GLIDE := 26.0
const LEAP := 33.0
## How close to the top counts as being there.
const _TOP := 0.9
## How much higher the camera rides over a toon at the top. Level with the toon it
## would sit half in and half out of the water.
const _LIFT := 3.4

var afloat := false
var _rate := 0.0
var _ground := Vector2.ZERO
var _was_in := false
var _jump_was_held := true
var _lift := 0.0


## The speed along the ground for this step, as x and z.
func glide(wanted: Vector2, now: Vector2, delta: float) -> Vector2:
	if not _was_in:
		_ground = now
	var rate := GLIDE if wanted.length() < _ground.length() - 0.01 else PUSH
	_ground = _ground.move_toward(wanted, rate * delta * maxf(maxf(wanted.length(), _ground.length()) / 20.0, 1.0))
	return _ground


## The speed up or down for this step. top is where the toon's feet are when the
## toon floats at the surface.
func rise(feet: float, top: float, falling: float, up: bool, down: bool, on_floor: bool, delta: float) -> float:
	if not _was_in:
		_was_in = true
		_rate = falling
		_jump_was_held = up
	var tapped := up and not _jump_was_held
	_jump_was_held = up
	if tapped and top - feet < _TOP + 0.4:
		afloat = false
		_rate = LEAP
		return _rate
	if down:
		afloat = false
	elif top - feet < _TOP and _rate > -4.0 and not on_floor:
		afloat = true
	var goal := DRIFT
	if down:
		goal = DIVE
	elif up or afloat:
		# Slows down on the way to the top instead of bumping into it.
		goal = clampf((top - feet) * 5.0, -RISE, RISE)
	if on_floor and not up:
		afloat = false
		_rate = -2.0
		return _rate
	# A toon who dropped in from a dock plunges, and the water takes the speed away.
	_rate = lerpf(_rate, goal, 1.0 - exp(-(3.4 if _rate < DIVE else 6.0) * delta))
	return _rate


func out() -> void:
	_was_in = false
	afloat = false


## How much to raise the camera, eased so it never jumps.
func camera_lift(step: float) -> float:
	_lift = lerpf(_lift, _LIFT if afloat else 0.0, 1.0 - exp(-3.5 * step))
	return _lift
