extends RefCounted

## How a kart drives. The original's engine, top speed, hills, and ice are kept.
## Its steering had the kart keep going the old way long after the nose had
## turned, and a wall stopped it dead. Here the wheel answers right away, the
## kart goes where it points, and a wall is something to slide along.

const MAX_SPEED := 600.0
const _ENGINE := 50.0
## Extra pull at a crawl, so a kart that was stopped is soon racing again.
const _LAUNCH := 1.0
const _LAUNCH_SPEED := 110.0
const _TURBO := 1.5
const _BRAKE := 95.0
const _REVERSE := 45.0
const _REVERSE_MOST := -45.0
const _COAST := 12.0
## Rolling up or down a hill.
const _GRAVITY := 32.0
## The original lifter's gravity, 32.174 * 3, for a kart that has left the road.
const FALL := 96.5
## surfaceModifiers' wind resistance. Tall grass holds a kart back and ice hardly does.
## The original's ice had almost none, and karts left it far too fast to steer.
const _DRAG: Dictionary[String, float] = {"asphalt": 0.2, "gravel": 0.2, "dirt": 0.3, "grass": 0.4, "ice": 0.06}
## iceAccelFactor. The wheels slip on ice, and the kart slides on instead of turning.
const _ICE_ENGINE := 0.4
const _ICE_GRIP := 0.42
## Degrees a second with the wheel hard over, at a crawl and at full speed.
const _TURN_SLOW := 125.0
const _TURN_FAST := 82.0
const _TURN_FAST_AT := 230.0
## A kart that is barely rolling cannot turn on the spot.
const _TURN_FROM := 22.0
## How fast the wheel goes over, and how much faster it comes back.
const _WHEEL_IN := 7.0
const _WHEEL_BACK := 13.0
const _AIR_STEER := 0.75
## How firmly the kart follows its nose. A long corner loosens it into a drift,
## and braking in a corner swings the back right out.
const _GRIP := 11.0
const _GRIP_DRIFT := 5.0
const _GRIP_BRAKE := 2.6
const _DRIFT_IN := 1.1
## A tight corner taken flat out scrubs off this much speed each second.
const _SCRUB := 0.04
## The kart holds the road over bumps. Climbing faster than this, it takes off.
const _TAKE_OFF := 14.0
const _HOLD_ROAD := 4.5
const _WALL_STEEP := 0.45
## Along a wall the nose is turned until it runs beside it, this fast.
const _WALL_TURN := 260.0
const _WALL_PUSH := 7.0
## The kart eases itself off a wall it is about to brush, unless it is being
## steered there. It looks this many seconds ahead.
const _FEEL_AHEAD := 0.42
const _FEEL_SIDE := 0.42
const _FEEL_TURN := 48.0

var speed := 0.0
## Sideways speed. It is above zero when the kart is sliding to its right.
var slide := 0.0
## Where the wheel is, from -1 to 1. Left is above zero.
var steer := 0.0
## Which way the kart points, in degrees.
var yaw := 0.0
## How far into a drift the kart is, from 0 to 1.
var drift := 0.0
## How hard the last step met a wall, and which side it was on.
var bumped := 0.0
var bump_side := 0.0

## How fast the road itself has been rising under the kart.
var _climb := 0.0
var _kart: CharacterBody3D


func take(kart: CharacterBody3D) -> void:
	_kart = kart


func stop() -> void:
	speed = 0.0
	slide = 0.0
	drift = 0.0
	_climb = 0.0
	_kart.velocity = Vector3.ZERO


func face(heading: float) -> void:
	yaw = heading
	steer = 0.0
	_kart.rotation.y = deg_to_rad(yaw)


func nose() -> Vector3:
	var way := -_kart.global_basis.z
	way.y = 0.0
	return way.normalized() if way.length_squared() > 0.0001 else Vector3.FORWARD


## One step. throttle is 1, 0, or -1, and wheel is -1 to 1 with left above zero.
func drive(delta: float, throttle: float, wheel: float, surface: String, turbo: bool) -> void:
	var grounded := _kart.is_on_floor()
	var icy := surface == "ice"
	var was_at := _kart.global_position
	var braking := throttle < 0.0 and speed > 8.0
	_turn(delta, wheel, grounded, braking)
	var forward := nose()
	var right := forward.cross(Vector3.UP)
	var travel := Vector3(_kart.velocity.x, 0.0, _kart.velocity.z)
	speed = travel.dot(forward)
	slide = travel.dot(right)
	_push(delta, throttle, forward, surface, turbo, grounded, braking)
	_hold_line(delta, icy, braking)
	var wish := forward * speed + right * slide
	if grounded:
		# Follow the hill without giving up any speed along the ground.
		var up := _kart.get_floor_normal()
		wish.y = -(up.x * wish.x + up.z * wish.z) / maxf(up.y, 0.3)
		_kart.velocity = wish
		_climb = lerpf(_climb, wish.y, 1.0 - exp(-delta / 0.1))
	else:
		_kart.velocity.x = wish.x
		_kart.velocity.z = wish.z
		_kart.velocity.y -= FALL * delta
		_climb = _kart.velocity.y
	# Over a bump the wheels stay down. Off the end of a ramp they do not.
	_kart.floor_snap_length = _HOLD_ROAD if _climb < _TAKE_OFF else 0.5
	_kart.move_and_slide()
	# A real ramp throws the kart as fast as it was climbing. A kerb touched for
	# one step is no ramp, and must not send it into the sky.
	_kart.velocity.y = minf(_kart.velocity.y, maxf(_climb, 0.0) + 8.0)
	_meet_walls(delta, forward, wish)
	_hold_walls(was_at)
	forward = nose()
	var carried := Vector3(_kart.velocity.x, 0.0, _kart.velocity.z).limit_length(MAX_SPEED)
	_kart.velocity.x = carried.x
	_kart.velocity.z = carried.z
	speed = carried.dot(forward)
	slide = carried.dot(forward.cross(Vector3.UP))


func _turn(delta: float, wheel: float, grounded: bool, braking: bool) -> void:
	var back := wheel == 0.0 or wheel * steer < 0.0
	steer = move_toward(steer, wheel, delta * (_WHEEL_BACK if back else _WHEEL_IN))
	var pace := clampf(absf(speed) / _TURN_FAST_AT, 0.0, 1.0)
	var rate := lerpf(_TURN_SLOW, _TURN_FAST, sqrt(pace)) * clampf(absf(speed) / _TURN_FROM, 0.0, 1.0)
	if not grounded:
		rate *= _AIR_STEER
	elif braking:
		rate *= 1.3
	if speed < -1.0:
		rate = -rate
	var turned := steer * rate
	if speed > 40.0:
		turned += _feel_walls() * _FEEL_TURN
	yaw += turned * delta
	_kart.rotation.y = deg_to_rad(yaw)


## A look ahead down each side. It gives how hard to ease away, left above zero.
func _feel_walls() -> float:
	var space := _kart.get_world_3d().direct_space_state
	var forward := nose()
	var from := _kart.global_position + Vector3.UP * 3.0
	var reach := maxf(speed * _FEEL_AHEAD, 14.0)
	var away := 0.0
	for side: float in [-1.0, 1.0]:
		# Nobody is helped off a wall they are steering at.
		if steer * side < -0.1:
			continue
		var way := forward.rotated(Vector3.UP, -side * _FEEL_SIDE)
		var query := PhysicsRayQueryParameters3D.create(from, from + way * reach, 1)
		query.exclude = [_kart.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty() or absf((hit["normal"] as Vector3).y) > _WALL_STEEP:
			continue
		var near := 1.0 - from.distance_to(hit["position"]) / reach
		away += side * near
	return away


func _push(delta: float, throttle: float, forward: Vector3, surface: String, turbo: bool, grounded: bool, braking: bool) -> void:
	var icy := surface == "ice"
	var engine := _ENGINE * (1.0 + _LAUNCH * clampf(1.0 - speed / _LAUNCH_SPEED, 0.0, 1.0))
	if turbo:
		engine += _ENGINE * _TURBO
	if icy:
		engine *= _ICE_ENGINE
	# The original engine pushes in the air as well. Only the brakes need the road.
	if throttle > 0.0:
		speed += engine * throttle * delta
	elif grounded:
		if braking:
			speed = move_toward(speed, 0.0, _BRAKE * -throttle * (0.5 if icy else 1.0) * delta)
		elif throttle < 0.0:
			speed = move_toward(speed, _REVERSE_MOST, _REVERSE * -throttle * delta)
		else:
			speed = move_toward(speed, 0.0, (2.0 if icy else _COAST) * delta)
	if grounded:
		var slope := Vector3(0.0, -_GRAVITY, 0.0).slide(_kart.get_floor_normal())
		speed += slope.dot(forward) * delta
	speed -= speed * float(_DRAG.get(surface, 0.2)) * delta
	speed = clampf(speed, _REVERSE_MOST, MAX_SPEED)


## __watchControls turns the whole velocity toward the nose, so a corner bends
## the speed the kart has. What leaves the slide goes into the drive.
func _hold_line(delta: float, icy: bool, braking: bool) -> void:
	var cornering := absf(steer) > 0.6 and speed > 70.0
	drift = move_toward(drift, 1.0 if cornering else 0.0, delta / (_DRIFT_IN if cornering else 0.25))
	var grip := lerpf(_GRIP, _GRIP_DRIFT, drift)
	if braking and absf(steer) > 0.35:
		grip = _GRIP_BRAKE
	if icy:
		grip *= _ICE_GRIP
	var before := Vector2(speed, slide).length()
	slide = lerpf(slide, 0.0, 1.0 - exp(-grip * delta))
	if braking or speed <= 0.0:
		return
	speed = maxf(speed, sqrt(maxf(before * before - slide * slide, 0.0)))
	speed -= speed * absf(steer) * _SCRUB * clampf(speed / _TURN_FAST_AT, 0.0, 1.0) * delta


## The body has already been turned along the wall. A brush costs hardly any
## speed, and running straight into one costs most of it.
func _meet_walls(delta: float, forward: Vector3, wish: Vector3) -> void:
	bumped = 0.0
	for index: int in _kart.get_slide_collision_count():
		var normal := _kart.get_slide_collision(index).get_normal()
		if absf(normal.y) > _WALL_STEEP:
			continue
		var flat := Vector3(normal.x, 0.0, normal.z).normalized()
		var into := -Vector3(wish.x, 0.0, wish.z).dot(flat)
		if into <= 0.0:
			continue
		if into > bumped:
			bumped = into
			bump_side = -forward.cross(Vector3.UP).dot(flat)
		var pace := Vector2(wish.x, wish.z).length()
		var along := Vector3(wish.x, 0.0, wish.z).slide(flat)
		var head_on := into / maxf(pace, 0.01)
		var kept := pace * (1.0 - 0.85 * head_on * head_on)
		if along.length() > 1.0:
			along = along.normalized() * minf(kept, pace)
		var after := along + flat * _WALL_PUSH
		_kart.velocity.x = after.x
		_kart.velocity.z = after.z
		# Backing up steers the other way round, so only a kart going forward is turned.
		if speed > 0.0 and along.length() > 1.0:
			var off := rad_to_deg(forward.signed_angle_to(along.normalized(), Vector3.UP))
			if absf(off) < 80.0:
				yaw += clampf(off, -_WALL_TURN * delta, _WALL_TURN * delta)
				_kart.rotation.y = deg_to_rad(yaw)


## A fast kart can cover more ground in a step than a barrier is thick. When
## the way it came has a wall across it, the kart stays on its own side.
func _hold_walls(was_at: Vector3) -> void:
	var space := _kart.get_world_3d().direct_space_state
	var lift := Vector3.UP * 3.0
	var path := _kart.global_position - was_at
	if Vector2(path.x, path.z).length_squared() < 0.01:
		return
	var query := PhysicsRayQueryParameters3D.create(was_at + lift, _kart.global_position + lift)
	query.exclude = [_kart.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	var normal: Vector3 = hit["normal"]
	if absf(normal.y) > _WALL_STEEP:
		return
	if normal.dot(path) > 0.0:
		normal = -normal
	var flat := Vector3(normal.x, 0.0, normal.z).normalized()
	_kart.global_position = was_at
	_kart.velocity = _kart.velocity.slide(flat) + flat * _WALL_PUSH
