extends RefCounted

## How a MiniGolf ball rolls. The original game ran the ball through a physics
## engine called ODE, ninety steps a second, against the triangles in each hole
## model. This does the same sums, so a shot goes as far, bounces as high, and
## drops into the cup the way it did there.
##
## Every number here comes from GolfHoleBase, PhysicsWorldBase, GolfGlobals, and
## the table of surfaces inside the original engine. One course is made for each
## hole and never changes, so a shot can be worked out on another thread.

const STEP := 1.0 / 90.0
const RADIUS := 0.25
## The club meets the ball this long after the swing starts.
const CONTACT := 10.0 / 24.0
## The ball is in when it comes to rest this near the bottom of the cup.
const IN_CUP := 0.75

const _GRAVITY := 25.0
## The ball weighs half a unit, so these are one over its weight and its spin weight.
const _LIGHT := 2.0
const _SPIN := 80.0
const _PUSH_OUT := 0.8 * 90.0
const _SOFT := 0.00001 * 90.0
const _ROUNDS := 8
const _OVER := 1.3
const _FORCE := 1500.0
const _MOST_FRAMES := 2100
## No longer than a full trip of a sliding block.
const _LONGEST_NAP := 1000
const _CELL := 1.5
const _MARGIN := 0.4
const _KEEP_POINTS := 120

enum { GRASS, SLICK, CUP, HARD, BLOCK, MILL, SAIL }

## Grip, bounce, the slowest hit that bounces, and how fast it slows the ball.
const _GRIP: PackedFloat32Array = [80.0, 150.0, 150.0, 80.0, 80.0, 80.0, 80.0]
const _BOUNCE: PackedFloat32Array = [0.15, 0.0, 0.0, 0.15, 0.15, 0.15, 0.15]
const _BOUNCE_FROM: PackedFloat32Array = [0.1, 99.1, 99.1, 0.1, 0.1, 0.1, 0.1]
const _DRAG: PackedFloat32Array = [0.35 / 1.2, 0.001 / 1.2, 1.0 / 1.2, 0.35 / 1.2, 0.35 / 1.2, 0.35 / 1.2, 0.35 / 1.2]
const _KINDS: PackedStringArray = ["grass", "slick", "cup", "hard"]

## The five boxes in a windmill's sails.
const _SAILS := 5
const _SAIL_HALF := Vector3(0.8, 0.3, 1.0)
const _SAIL_AT := Vector3(1.2, 0.0, -3.7)
const _SAIL_TILT := 20.0
const _HUB := Vector3(0.0, 5.0, -1.0)
const _SAIL_REACH := 6.0


## One place where the ball is touching something.
class Touch:
	var kind := 0
	var at := Vector3.ZERO
	var normal := Vector3.UP
	var depth := 0.0
	var moving := Vector3.ZERO


## One rule the ball's speed has to obey for this step.
class Row:
	var push := Vector3.ZERO
	var twist := Vector3.ZERO
	var goal := 0.0
	var held := 0.0
	var share := 0.0
	var leans_on := -1
	var grip := 0.0


var cup := Vector3.ZERO

var _kind := PackedByteArray()
var _a := PackedVector3Array()
var _b := PackedVector3Array()
var _c := PackedVector3Array()
var _normal := PackedVector3Array()
var _plane := PackedFloat32Array()
var _cells: Dictionary = {}
var _movers: Array = []


## green is one hole out of greens.json, and mill is windmill.json.
func build(green: Dictionary, movers: Array, mill: Dictionary, bottom: Vector3) -> void:
	cup = bottom
	_movers = movers
	for kind: int in _KINDS.size():
		_add(green.get("points", []), green.get(_KINDS[kind], []), kind, Vector3.ZERO)
	for mover: Dictionary in movers:
		if String(mover["kind"]) == "mill":
			_add(mill.get("points", []), mill.get("tris", []), MILL, mover["origin"])


func _add(points: Array, tris: Array, kind: int, shift: Vector3) -> void:
	for first: int in range(0, tris.size() - 2, 3):
		var corners := PackedVector3Array()
		for step: int in 3:
			var at := int(tris[first + step]) * 3
			corners.append(Vector3(float(points[at]), float(points[at + 1]), float(points[at + 2])) / 10000.0 + shift)
		var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0])
		var size := normal.length()
		if size < 0.00001:
			continue
		normal /= size
		var index := _kind.size()
		_kind.append(kind)
		_a.append(corners[0])
		_b.append(corners[1])
		_c.append(corners[2])
		_normal.append(normal)
		_plane.append(normal.dot(corners[0]))
		var low := corners[0].min(corners[1]).min(corners[2])
		var high := corners[0].max(corners[1]).max(corners[2])
		for x: int in range(floori((low.x - _MARGIN) / _CELL), floori((high.x + _MARGIN) / _CELL) + 1):
			for z: int in range(floori((low.z - _MARGIN) / _CELL), floori((high.z + _MARGIN) / _CELL) + 1):
				var cell := Vector2i(x, z)
				if not _cells.has(cell):
					_cells[cell] = []
				(_cells[cell] as Array).append(index)


func _near(at: Vector3) -> Array:
	var found: Variant = _cells.get(Vector2i(floori(at.x / _CELL), floori(at.z / _CELL)))
	return found if found is Array else []


## Where a sliding block is along its track, and how fast it is going.
static func slide(when: float, travel: float) -> Vector2:
	var time := fposmod(when, 10.0)
	var speed := travel / 4.0
	if time < 1.0:
		return Vector2.ZERO
	if time < 5.0:
		return Vector2((time - 1.0) * speed, speed)
	if time < 6.0:
		return Vector2(travel, 0.0)
	return Vector2(travel - (time - 6.0) * speed, -speed)


## The middle of a windmill's sails, and how they have turned by now.
static func hub(origin: Vector3) -> Vector3:
	return origin + _HUB


static func turned(when: float) -> Basis:
	return Basis(Vector3.RIGHT, -when) * Basis(Quaternion(0.5, -0.5, 0.5, 0.5))


## The floor under a spot, or the spot's own height if nothing is there.
func ground(at: Vector3) -> float:
	var best := -INF
	for index: int in _near(at):
		var up := _normal[index].y
		if up < 0.000001 or not _inside(at, index):
			continue
		var height := (_plane[index] - _normal[index].x * at.x - _normal[index].z * at.z) / up
		if height <= at.y and height > best:
			best = height
	return best if best > -INF else at.y


func _inside(at: Vector3, index: int) -> bool:
	return _left_of(at, _a[index], _b[index]) and _left_of(at, _b[index], _c[index]) and _left_of(at, _c[index], _a[index])


## Seen from above, with the corners going round the way an upward face does.
func _left_of(at: Vector3, from: Vector3, to: Vector3) -> bool:
	return (to.z - from.z) * (at.x - from.x) - (to.x - from.x) * (at.z - from.z) >= 0.0


## The first floor below the ball: its height, then its kind. Empty if none.
func _floor(at: Vector3) -> Vector2:
	var best := Vector2(-INF, -1.0)
	for index: int in _near(at):
		var normal := _normal[index]
		if normal.y < 0.000001:
			continue
		var height := (_plane[index] - normal.x * at.x - normal.z * at.z) / normal.y
		if height > at.y or height < at.y - 50.0 or height <= best.x or not _inside(at, index):
			continue
		best = Vector2(height, float(_kind[index]))
	return best


## The highest grass anywhere over or under the ball.
func _grass(at: Vector3) -> float:
	var best := -INF
	for index: int in _near(at):
		var normal := _normal[index]
		if _kind[index] != GRASS or normal.y < 0.000001:
			continue
		var height := (_plane[index] - normal.x * at.x - normal.z * at.z) / normal.y
		if height > best and _inside(at, index):
			best = height
	return best


func _closest(at: Vector3, index: int) -> Vector3:
	var a := _a[index]
	var b := _b[index]
	var c := _c[index]
	var ab := b - a
	var ac := c - a
	var ap := at - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bp := at - b
	var d3 := ab.dot(bp)
	var d4 := ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var cp := at - c
	var d5 := ab.dot(cp)
	var d6 := ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and d4 - d3 >= 0.0 and d5 - d6 >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var share := 1.0 / (va + vb + vc)
	return a + ab * (vb * share) + ac * (vc * share)


func _touching(at: Vector3, when: float) -> Array[Touch]:
	var out: Array[Touch] = []
	var groups: Dictionary = {}
	for index: int in _near(at):
		var side := _normal[index].dot(at) - _plane[index]
		if side < 0.0 or side >= RADIUS:
			continue
		var spot := _closest(at, index)
		var gap := at.distance_to(spot)
		if gap >= RADIUS:
			continue
		var touch := Touch.new()
		touch.kind = _kind[index]
		touch.at = spot
		touch.normal = _normal[index]
		touch.depth = (RADIUS - gap) * (side / gap if gap > 0.000001 else 1.0)
		if not groups.has(touch.kind):
			groups[touch.kind] = []
		(groups[touch.kind] as Array).append(touch)
	for group: Array in groups.values():
		_join(group, out)
	_touch_movers(at, when, out)
	return out


## The engine gave one touch for each mesh, however many triangles were under it.
func _join(group: Array, out: Array[Touch]) -> void:
	if group.size() == 1:
		out.append(group[0])
		return
	var spot := Vector3.ZERO
	var normal := Vector3.ZERO
	for touch: Touch in group:
		spot += touch.at
		normal += touch.normal * touch.depth
	var size := normal.length()
	var apart := size < 0.000001
	var depth := 0.0
	if not apart:
		normal /= size
		for touch: Touch in group:
			var lean := normal.dot(touch.normal)
			if lean < 0.0000001:
				apart = true
			depth = maxf(depth, touch.depth / maxf(lean, 0.5))
	if apart:
		for touch: Touch in group:
			out.append(touch)
		return
	var joined := Touch.new()
	joined.kind = (group[0] as Touch).kind
	joined.at = spot / float(group.size())
	joined.normal = normal
	joined.depth = depth
	out.append(joined)


func _touch_movers(at: Vector3, when: float, out: Array[Touch]) -> void:
	for mover: Dictionary in _movers:
		if String(mover["kind"]) == "slide":
			var track := slide(when, float(mover["travel"]))
			var axes: Basis = mover["axes"]
			var size: Vector2 = mover["size"]
			var middle: Vector3 = (mover["origin"] as Vector3) + axes.y * track.x
			_touch_box(at, middle, axes, Vector3(size.x, size.y, 1.0) * 0.5, BLOCK, axes.y * track.y, Vector3.ZERO, out)
			continue
		var centre := hub(mover["origin"])
		if at.distance_to(centre) > _SAIL_REACH:
			continue
		var turn := turned(when)
		for sail: int in _SAILS:
			var spun := turn * Basis(Vector3.UP, deg_to_rad(72.0 * float(sail) + _SAIL_TILT))
			var middle := centre + spun * _SAIL_AT
			_touch_box(at, middle, spun, _SAIL_HALF, SAIL, Vector3.ZERO, centre, out)


func _touch_box(at: Vector3, middle: Vector3, axes: Basis, half: Vector3, kind: int, moving: Vector3, centre: Vector3, out: Array[Touch]) -> void:
	var away := at - middle
	var local := Vector3(axes.x.dot(away), axes.y.dot(away), axes.z.dot(away))
	var held := local.clamp(-half, half)
	var touch := Touch.new()
	touch.kind = kind
	if held == local:
		var gaps := half - local.abs()
		var axis := gaps.min_axis_index()
		touch.at = at
		touch.normal = axes[axis] * (1.0 if local[axis] > 0.0 else -1.0)
		touch.depth = gaps[axis] + RADIUS
	else:
		touch.at = middle + axes * held
		var gap := at.distance_to(touch.at)
		if gap >= RADIUS or gap < 0.000001:
			return
		touch.normal = (at - touch.at) / gap
		touch.depth = RADIUS - gap
	touch.moving = moving
	if kind == SAIL:
		touch.moving = Vector3.LEFT.cross(touch.at - centre)
	out.append(touch)


## The ball's place, speed, and spin while a shot is worked out.
class Ball:
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var spin := Vector3.ZERO


func _row(push: Vector3, arm: Vector3, goal: float, leans_on: int, grip: float) -> Row:
	var row := Row.new()
	row.push = push
	row.twist = arm.cross(push)
	row.goal = goal
	row.leans_on = leans_on
	row.grip = grip
	row.share = _OVER / (_LIGHT + _SPIN * row.twist.length_squared() + _SOFT)
	return row


func _step(ball: Ball, push: Vector3, when: float) -> Array[Touch]:
	var touches := _touching(ball.at, when)
	var speed := ball.speed + push + Vector3.DOWN * _GRAVITY * STEP
	var spin := ball.spin
	var drag := 0.0
	var rows: Array[Row] = []
	for touch: Touch in touches:
		drag = maxf(drag, _DRAG[touch.kind])
		var arm := touch.at - ball.at
		var goal := _PUSH_OUT * touch.depth
		var hit := -(touch.normal.dot(ball.speed - touch.moving) + arm.cross(touch.normal).dot(ball.spin))
		if hit > _BOUNCE_FROM[touch.kind]:
			goal = maxf(goal, _BOUNCE[touch.kind] * hit)
		rows.append(_row(touch.normal, arm, goal + touch.normal.dot(touch.moving), -1, 0.0))
	for index: int in touches.size():
		var touch := touches[index]
		var arm := touch.at - ball.at
		var normal := touch.normal
		var across := Vector3(normal.z, 0.0, -normal.x)
		if absf(normal.y) > 0.70710678:
			across = Vector3(0.0, -normal.z, normal.y)
		across = across.normalized()
		for way: Vector3 in [across, normal.cross(across)]:
			rows.append(_row(way, arm, way.dot(touch.moving), index, _GRIP[touch.kind]))
	for round_index: int in _ROUNDS:
		for row: Row in rows:
			var change := (row.goal - row.push.dot(speed) - row.twist.dot(spin) - _SOFT * row.held) * row.share
			var held := row.held + change
			if row.leans_on < 0:
				held = maxf(held, 0.0)
			else:
				var limit := row.grip * rows[row.leans_on].held
				held = clampf(held, -limit, limit)
			change = held - row.held
			row.held = held
			speed += row.push * (change * _LIGHT)
			spin += row.twist * (change * _SPIN)
	ball.at += speed * STEP
	var kept := 1.0 - drag * STEP
	ball.speed = speed * kept
	ball.spin = spin * kept
	return touches


func _near_block(at: Vector3) -> bool:
	for mover: Dictionary in _movers:
		if String(mover["kind"]) == "slide":
			var size: Vector2 = mover["size"]
			if at.distance_to(mover["origin"]) <= float(mover["travel"]) + size.y * 0.5:
				return true
	return false


## Works out a whole shot. power runs from 0 to 100, and when is the course
## clock at the moment the club meets the ball. The recording is a list of
## numbers in groups of seven: seconds, place, and spin.
func shot(start: Vector3, aim: float, power: float, when: float) -> Dictionary:
	var ball := Ball.new()
	ball.at = start
	var track := PackedVector3Array()
	var spins := PackedVector3Array()
	var bumps := PackedFloat32Array()
	var last_bump := Vector3.INF
	var clock := when
	_step(ball, Vector3.ZERO, clock)
	track.append(ball.at)
	spins.append(ball.spin)
	var push := Vector3(cos(aim), 0.0, sin(aim)) * (_FORCE * power / 100.0 * STEP * _LIGHT)
	var frame := 1
	var going := true
	var asleep := false
	var last_moved := 0
	var off_course := 0
	var on_course := 0
	var last_grass := 0
	var resets := 0
	var reset_at := 100000
	var rocket := 0
	var saved_speed := Vector3.ZERO
	var lifts := 0
	var last_sky := Vector3.INF
	var braked := false
	var in_since := 0
	var touched := 0
	var first_touched := 0
	var grass_touched := 0
	while going and frame < _MOST_FRAMES:
		clock += STEP
		if asleep:
			# A sliding block can still come along and knock a resting ball.
			var woken: Array[Touch] = []
			_touch_movers(ball.at, clock, woken)
			if not woken.is_empty():
				asleep = false
				ball.speed = Vector3.ZERO
				ball.spin = Vector3.ZERO
			track.append(ball.at)
			spins.append(Vector3.ZERO)
			frame += 1
			if frame - last_moved > _LONGEST_NAP:
				break
			continue
		var before := ball.at
		var touches := _step(ball, push, clock)
		push = Vector3.ZERO
		var under := _floor(before)
		var over_grass := _grass(before)
		var lifted := false
		var gliding := false
		if over_grass > -INF:
			last_sky = Vector3(before.x, over_grass, before.z)
		if under.y >= 0.0:
			var kind := int(under.y)
			gliding = kind == SLICK or kind == HARD
			if kind == GRASS:
				last_grass = frame
				saved_speed = ball.speed
		elif over_grass > -INF and ball.at.y < over_grass + 0.2 and lifts < 2:
			lifts += 1
			lifted = true
		for touch: Touch in touches:
			if touch.kind == CUP:
				touched = frame
				if touch.at.y < ball.at.y - 0.05 and in_since == 0:
					in_since = frame
				if first_touched < grass_touched or first_touched == 0:
					first_touched = frame
				if not braked and ball.at.distance_to(cup) <= 0.375:
					ball.speed *= 0.5
					ball.spin *= 0.5
					braked = true
			elif touch.kind == GRASS:
				in_since = 0
				grass_touched = frame
			elif touch.kind != SAIL:
				if last_bump == Vector3.INF or ball.at.distance_to(last_bump) > (2.0 if touch.kind == HARD else 0.0):
					last_bump = ball.at
					bumps.append_array(PackedFloat32Array([float(frame) * STEP, float(touch.kind)]))
		if under.y < 0.0:
			off_course += 1
			on_course = 0
			if lifted:
				ball.at = last_sky + Vector3.UP * 0.27
		else:
			off_course = 0
			on_course += 1
			var kind := int(under.y)
			if (kind == GRASS or kind == HARD) and ball.at.y < under.x + 0.2:
				ball.at = Vector3(before.x, under.x + 0.245, before.z)
		if rocket > 0 and on_course > 1:
			rocket -= 1
			ball.speed *= 2.0
		if off_course > 270:
			# The ball left the course. Put it back where it was last on the
			# grass and let it try again at half the speed.
			var back := last_grass - 2 if last_grass > 2 else last_grass
			if back > reset_at:
				back = reset_at - 10
			if back < 0 or resets > 3:
				back = 0
			resets += 1
			ball.at = track[back] + Vector3.UP * 0.27
			ball.spin = Vector3.ZERO
			if resets < 3:
				rocket += 1
				ball.speed = saved_speed * 0.5
			else:
				if last_sky != Vector3.INF:
					ball.at = last_sky + Vector3.UP * 0.27
				ball.speed = Vector3.ZERO
				going = false
			track.resize(maxi(back, 1))
			spins.resize(maxi(back, 1))
			while bumps.size() > 1 and bumps[bumps.size() - 2] > float(back) * STEP:
				bumps.resize(bumps.size() - 2)
			frame = track.size()
			last_grass = frame
			reset_at = frame
			off_course = 0
			if first_touched > frame:
				first_touched = 0
			if grass_touched > frame:
				grass_touched = 0
		track.append(ball.at)
		spins.append(ball.spin)
		if frame > 50 and frame % 13 == 0 and off_course == 0 and not gliding:
			if track[frame - 11].distance_squared_to(ball.at) < 0.002 and track[frame - 34].distance_squared_to(ball.at) < 0.002:
				asleep = _near_block(ball.at)
				going = asleep
		frame += 1
		last_moved = frame
	var last := clampi(last_moved, 2, track.size())
	track.resize(last)
	spins.resize(last)
	var rest := track[last - 1]
	var sunk := rest.distance_to(cup) <= IN_CUP
	return {
		"track": _thin(track, spins),
		"time": float(last - 1) * STEP,
		"end": rest,
		"in": sunk,
		"dropped": float(in_since) * STEP,
		"touched": float(touched) * STEP,
		"first": float(first_touched) * STEP,
		"bumps": bumps,
	}


## Leaves out every moment a straight line between its neighbours already covers.
func _thin(track: PackedVector3Array, spins: PackedVector3Array) -> PackedFloat32Array:
	var slack := 0.02
	var kept := _keep(track, slack)
	while kept.size() > _KEEP_POINTS:
		slack *= 1.5
		kept = _keep(track, slack)
	var out := PackedFloat32Array()
	for index: int in kept:
		var at := track[index]
		var spin := spins[index]
		out.append_array(PackedFloat32Array([float(index) * STEP, at.x, at.y, at.z, spin.x, spin.y, spin.z]))
	return out


func _keep(track: PackedVector3Array, slack: float) -> PackedInt32Array:
	var wanted := PackedByteArray()
	wanted.resize(track.size())
	wanted[0] = 1
	wanted[track.size() - 1] = 1
	var spans: Array[Vector2i] = [Vector2i(0, track.size() - 1)]
	while not spans.is_empty():
		var span: Vector2i = spans.pop_back()
		var worst := slack
		var at := -1
		for index: int in range(span.x + 1, span.y):
			var line := track[span.x].lerp(track[span.y], float(index - span.x) / float(span.y - span.x))
			var gap := line.distance_to(track[index])
			if gap > worst:
				worst = gap
				at = index
		if at > 0:
			wanted[at] = 1
			spans.append(Vector2i(span.x, at))
			spans.append(Vector2i(at, span.y))
	var out := PackedInt32Array()
	for index: int in wanted.size():
		if wanted[index] == 1:
			out.append(index)
	return out
