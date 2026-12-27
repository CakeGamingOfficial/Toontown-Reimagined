extends RefCounted

## How walking feels. The toon's top speed, turn rate, gravity and jump height
## belong to whoever walks it. This only smooths the way in and out of them, and
## forgives a jump that was tapped a moment too early or too late.
## The playground walk and the Toontorial walk both use it.

## Units per second gained or lost each second. A run takes a tenth of a second
## to reach full speed and stops in under one step.
const SPEED_UP := 200.0
const SLOW_DOWN := 320.0
## In the air the toon steers a little more softly.
const AIR_CONTROL := 0.6
## The speed those rates were chosen for. Anything faster scales them up.
const PLAIN_SPEED := 20.0
## Degrees per second, per second. A tap nudges the toon instead of jerking it.
const TURN_UP := 900.0
const TURN_DOWN := 1600.0
## How quickly the body swings around to a new facing.
const FACE_RATE := 18.0
## A jump still counts this long after running off an edge.
const LEDGE_GRACE := 0.1
## A tap this long before landing is remembered.
const JUMP_MEMORY := 0.15
const ZOOM_RATE := 14.0
const RECENTER_RATE := 10.0
## A longer step than this is a teleport. The toon is not drawn sliding there.
const LONGEST_STEP := 3.0
## Halfway between straight ahead and straight across.
const SLANT := 45.0

## Added to the camera's own yaw and pitch while it glides back behind the toon.
var glide_yaw := 0.0
var glide_pitch := 0.0

var _ground := Vector2.ZERO
var _turn := 0.0
var _face_offset := 0.0
var _air_time := INF
var _tap_left := 0.0
var _jump_was_held := true
var _tick := -10
var _zoom := NAN
var _camera_usec := 0
var _step_moved := Vector3.ZERO
var _step_turned := 0.0
var _step_faced := 0.0


func _init() -> void:
	# The toon is drawn between physics steps. This guess at the step timing
	# would make those in-between moments uneven.
	Engine.physics_jitter_fix = 0.0


## Call first on every walked physics step. A gap means a door, a battle or a
## movie held the toon, and none of the old motion should carry past it.
func begin() -> void:
	var tick := Engine.get_physics_frames()
	if tick - _tick > 1:
		stop()
	_tick = tick


func stop() -> void:
	_ground = Vector2.ZERO
	_turn = 0.0
	_face_offset = 0.0
	_air_time = INF
	_tap_left = 0.0
	_jump_was_held = true


## Degrees to walk away from the heading when a side key joins forward or back.
## side is 1 for left and -1 for right. Backing up faces the other way across,
## so the toon still walks backward along its own line.
func slant(side: float, ahead: bool) -> float:
	return side * (SLANT if ahead else -SLANT)


## Degrees to turn on this step. rate is the wanted degrees per second.
func turn(rate: float, delta: float) -> float:
	var speeding_up := rate != 0.0 and rate * _turn >= 0.0 and absf(rate) > absf(_turn)
	_turn = move_toward(_turn, rate, (TURN_UP if speeding_up else TURN_DOWN) * delta)
	_step_turned = _turn * delta
	return _step_turned


## The ground velocity for this step, as x and z.
func move(wanted: Vector2, on_floor: bool, delta: float) -> Vector2:
	var fastest := maxf(wanted.length(), _ground.length())
	var rate := SLOW_DOWN if wanted.length() < _ground.length() - 0.01 else SPEED_UP
	rate *= maxf(fastest / PLAIN_SPEED, 1.0)
	if not on_floor:
		rate *= AIR_CONTROL
	_ground = _ground.move_toward(wanted, rate * delta)
	return _ground


## Walking happens 60 times a second and a screen can draw far more often than
## that. Call after each walked step with how far it went and how far the body
## swung, so the toon can be drawn on its way there.
func stepped(moved: Vector3, faced: float) -> void:
	_step_moved = moved if moved.length() < LONGEST_STEP else Vector3.ZERO
	_step_faced = wrapf(faced, -180.0, 180.0)


## True from one walked step to the next. False once something else has the toon.
func walking() -> bool:
	return Engine.get_physics_frames() - _tick <= 1


## Draw the toon exactly where it stands.
func settle() -> void:
	_step_moved = Vector3.ZERO
	_step_turned = 0.0
	_step_faced = 0.0


## How far behind the last step to draw the toon, its heading, and its body.
func moved_behind() -> Vector3:
	return -_step_moved * _left_of_step()


func turned_behind() -> float:
	return -_step_turned * _left_of_step()


func faced_behind() -> float:
	return -_step_faced * _left_of_step()


func _left_of_step() -> float:
	return 1.0 - clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)


## True when the toon should leave the ground on this step. Holding the key
## still hops again on every landing, once the landing lock has run out.
func wants_jump(held: bool, allowed: bool, on_floor: bool, locked: bool, jumping: bool, delta: float) -> bool:
	var tapped := held and not _jump_was_held
	_jump_was_held = held
	if on_floor:
		_air_time = 0.0
	else:
		_air_time += delta
		_tap_left = maxf(_tap_left - delta, 0.0)
	if not allowed:
		_tap_left = 0.0
		return false
	if tapped:
		_tap_left = JUMP_MEMORY
	var go := false
	if on_floor:
		# The landing lock holds a remembered tap. It does not use it up.
		go = not locked and (held or _tap_left > 0.0)
	else:
		go = tapped and not jumping and _air_time <= LEDGE_GRACE
	if go:
		_tap_left = 0.0
		_air_time = INF
	return go


## Degrees to add to the heading when drawing the toon. It eases toward offset,
## which is zero except on a side step.
func face(offset: float, delta: float) -> float:
	var gap := wrapf(offset - _face_offset, -180.0, 180.0)
	_face_offset = wrapf(_face_offset + gap * (1.0 - exp(-FACE_RATE * delta)), -180.0, 180.0)
	if absf(wrapf(offset - _face_offset, -180.0, 180.0)) < 0.1:
		_face_offset = wrapf(offset, -180.0, 180.0)
	return _face_offset


## The heading just jumped by this much to match the camera. The body swings there.
func heading_jumped(amount: float) -> void:
	_face_offset = wrapf(_face_offset - amount, -180.0, 180.0)


## The camera was sent back behind the toon from this far around.
func recenter(yaw: float, pitch: float) -> void:
	glide_yaw = wrapf(glide_yaw + yaw, -180.0, 180.0)
	glide_pitch += pitch


## A new view starts where it belongs, with no glide.
func snap_camera() -> void:
	glide_yaw = 0.0
	glide_pitch = 0.0
	_zoom = NAN


## The eased zoom. Call whenever the follow camera is placed. It keeps its own
## clock, so a second call in the same frame changes nothing.
func zoom(wanted: float) -> float:
	var now := Time.get_ticks_usec()
	var gap := float(now - _camera_usec) / 1000000.0
	_camera_usec = now
	if gap > 0.25:
		# Something else held the camera.
		snap_camera()
	if is_nan(_zoom):
		_zoom = wanted
	_zoom = lerpf(_zoom, wanted, 1.0 - exp(-ZOOM_RATE * gap))
	var fade := exp(-RECENTER_RATE * gap)
	glide_yaw *= fade
	glide_pitch *= fade
	return _zoom
