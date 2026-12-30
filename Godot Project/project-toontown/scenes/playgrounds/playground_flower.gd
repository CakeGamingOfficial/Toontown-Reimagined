extends Node3D

## DistributedDGFlower, the big flower in the middle of the Daisy Gardens maze.
## The original only bobbed half a foot inside a ball no toon could enter. This
## one can be stepped onto and ridden up, and stood under while it is up.
##
## The ride is kept gentle. The flower slows down before anyone gets on, eases
## in and out of every move, and carries the toon without turning the camera.

const _MODEL := "res://assets/neighborhoods/daisy_gardens/props/DG_flower.glb"
const _SPOT := Vector3(1.39, 0.0, -92.91)
const _SCALE := 2.5
## The original rested at 2 and rose to 10.
const _LOW := 1.6
const _HIGH := 10.0
## Degrees per second. The original turned 1.25 degrees sixty times a second.
const _SPIN := 75.0
const _RIDE_SPIN := 8.0
const _SPIN_EASE := 90.0
const _CLIMB := 2.5
const _CLIMB_EASE := 1.5
## How far the petals reach, and how near a toon is when the spin slows.
const _PETALS := 11.5
## The top of the flower from its middle out, as distance and height. It fills
## the gaps between the petals, so nobody drops through one.
const _TOP: Array[Vector2] = [Vector2(0.0, 1.5), Vector2(2.0, 1.25), Vector2(3.5, 0.72), Vector2(6.0, 0.7), Vector2(8.0, 0.44), Vector2(9.5, 0.17), Vector2(10.8, 0.0)]
const _UNDERSIDE := -0.3
## A soft slope around the rim, so a toon can walk up while the flower is down.
const _RIM: Array[Vector2] = [Vector2(10.7, 0.0), Vector2(12.5, -1.62)]
const _NEAR := 24.0
## A moment to find a place to stand before it rises, and how long it stays up
## once nobody is on it or under it.
const _BOARDING := 0.8
const _LINGER := 6.0

var _flower: Node3D
var _solid: StaticBody3D
var _rim: CollisionShape3D
var _height := _LOW
var _climb := 0.0
var _angle := 0.0
var _spin := _SPIN
var _up := false
var _boarded := 0.0
var _empty := 0.0
## This player got on while it was down, and has not reached the top yet.
var _on_ride := false
var _before := Transform3D.IDENTITY
var _now := Transform3D.IDENTITY


static func place(host: Node) -> void:
	if host.get_node_or_null("DaisyFlower") != null:
		return
	var stem: Node = load("res://scenes/playgrounds/playground_flower.gd").new()
	stem.name = "DaisyFlower"
	host.add_child(stem)


func _ready() -> void:
	var packed := load(_MODEL) as PackedScene
	if packed == null:
		set_process(false)
		set_physics_process(false)
		return
	# It has to move before the toon does, so the toon can move with it.
	process_physics_priority = -10
	_flower = packed.instantiate() as Node3D
	_flower.name = "BigFlower"
	add_child(_flower)
	_solid = StaticBody3D.new()
	_solid.name = "BigFlowerCollide"
	add_child(_solid)
	_add_solid(_TOP)
	_add_solid([Vector2(0.0, _UNDERSIDE), Vector2(10.8, _UNDERSIDE), Vector2(10.8, 0.0)])
	_rim = _add_solid(_RIM)
	var stem := CylinderShape3D.new()
	stem.radius = 0.5
	stem.height = 12.0
	var stalk := CollisionShape3D.new()
	stalk.shape = stem
	stalk.position.y = _UNDERSIDE - 6.0
	_solid.add_child(stalk)
	_now = _seat()
	_before = _now
	_solid.transform = _now
	_flower.transform = _now.scaled_local(Vector3.ONE * _SCALE)


## A round surface, solid from above and from below.
func _add_solid(line: Array[Vector2]) -> CollisionShape3D:
	const SIDES := 32
	var faces := PackedVector3Array()
	for step: int in line.size() - 1:
		for side: int in SIDES:
			var a := _around(line[step], side, SIDES)
			var b := _around(line[step + 1], side, SIDES)
			var c := _around(line[step + 1], side + 1, SIDES)
			var d := _around(line[step], side + 1, SIDES)
			faces.append_array(PackedVector3Array([a, c, b]))
			if line[step].x > 0.0:
				faces.append_array(PackedVector3Array([a, d, c]))
	var solid := ConcavePolygonShape3D.new()
	solid.backface_collision = true
	solid.set_faces(faces)
	var shape := CollisionShape3D.new()
	shape.shape = solid
	_solid.add_child(shape)
	return shape


func _around(point: Vector2, side: int, sides: int) -> Vector3:
	var turn := TAU * float(side % sides) / float(sides)
	return Vector3(cos(turn) * point.x, point.y, sin(turn) * point.x)


func _seat() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _angle), _SPOT + Vector3.UP * _height)


## Drawn between physics steps, the same way the toon is.
func _process(_delta: float) -> void:
	var part := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	_flower.transform = _before.interpolate_with(_now, part).scaled_local(Vector3.ONE * _SCALE)


func _physics_process(delta: float) -> void:
	_watch(delta)
	_angle = wrapf(_angle + deg_to_rad(_spin) * delta, -PI, PI)
	var gap := (_HIGH if _up else _LOW) - _height
	# Never faster than it can gently stop from.
	var wanted := signf(gap) * minf(sqrt(2.0 * _CLIMB_EASE * 0.7 * absf(gap)), _CLIMB)
	_climb = move_toward(_climb, wanted, _CLIMB_EASE * delta)
	_height = clampf(_height + _climb * delta, _LOW, _HIGH)
	_before = _now
	_now = _seat()
	_solid.transform = _now
	_note_ride()
	var down := _height < _LOW + 0.3
	if _rim.disabled == down:
		_rim.disabled = not down


## Where a toon standing at this spot has just been taken. The toon asks this.
func carried(from: Vector3) -> Vector3:
	return _now * (_before.affine_inverse() * from) - from


## Where a ToonTask points.
func place_of() -> Vector3:
	return _SPOT


func is_petals(body: Object) -> bool:
	return body != null and body == _solid


func _watch(delta: float) -> void:
	var riding := false
	var under := false
	var near := false
	for feet: Vector3 in _everyone():
		var away := Vector2(feet.x - _SPOT.x, feet.z - _SPOT.z).length()
		near = near or away < _NEAR
		if away > _PETALS:
			continue
		if feet.y > _height - 0.6:
			riding = riding or feet.y < _height + 6.0
		else:
			under = true
	_spin = move_toward(_spin, _RIDE_SPIN if near else _SPIN, _SPIN_EASE * delta)
	_boarded = _boarded + delta if riding else 0.0
	_empty = 0.0 if riding or under else _empty + delta
	if _boarded > _BOARDING:
		_up = true
	elif _up and _empty > _LINGER:
		_up = false
	elif under and _height > _LOW + 0.4:
		# Somebody walked in below. It goes back up instead of coming down on them.
		_up = true


## A ride counts for ToonTasks once it has carried this player all the way up.
func _note_ride() -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or not toon.has_method("battle_point"):
		_on_ride = false
		return
	var feet := toon.call("battle_point") as Vector3
	if Vector2(feet.x - _SPOT.x, feet.z - _SPOT.z).length() > _PETALS or feet.y < _height - 0.6 or feet.y > _height + 6.0:
		_on_ride = false
	elif _height < _LOW + 1.0:
		_on_ride = true
	elif _on_ride and _height > _HIGH - 0.4:
		_on_ride = false
		var tasks := ToonTasks.live()
		if tasks != null:
			tasks.note_play("mazeflower")


func _everyone() -> Array[Vector3]:
	var feet: Array[Vector3] = []
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null:
		return feet
	if toon.has_method("battle_point"):
		feet.append(toon.call("battle_point") as Vector3)
	var others := toon.get_node_or_null("RemoteToons") as RemoteToons
	if others != null:
		for actor: ToonActor in others.people():
			feet.append(actor.global_position)
	return feet
