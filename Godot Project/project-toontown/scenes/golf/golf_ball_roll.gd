extends RefCounted

## The golf ball. The original rolled a real ball with spin at 90 steps a
## second, and this does the same with plain math, so a shot can be worked out
## on another thread. Grass slows a rolling ball by about 29% a second, and a
## full swing leaves the tee at 33 feet a second before the ball starts to roll.
##
## The original meant its walls to be bouncy but never switched that on, so a
## ball died against them. Here the walls give a proper bank shot, and a swing
## near full power goes further, so every hole can be sunk in one.

const RADIUS := 0.25
const STEP := 1.0 / 90.0
const MAX_FRAMES := 2100
const LAUNCH := 1500.0 / 90.0 / 0.5
const GRASS := 0
const HARD := 1
const CUP := 2
const SLICK := 3

const _GRAVITY := 25.0
const _DAMP := 0.35 / 1.2
const _CUP_DAMP := 1.0 / 1.2
const _FLOOR_BOUNCE := 0.15
const _WALL_BOUNCE := 0.8
## How much further a full swing goes. A gentle putt is left as it was.
const _EXTRA := 0.35
## The rim leans in a little, so a slow ball that clips the edge drops.
const _RIM := 0.8
const _RIM_PULL := 14.0
const _RIM_SPEED := 10.0
const _DROP := 0.38
const _DROP_PULL := 70.0
const _WALL_GRIP := 0.2
const _SOFT_HIT := 0.6
const _CELL := 1.0
const _LOST_FRAMES := 45
const _IN_CUP := 0.75
## The last few feet of a slow roll are played back quicker, never cut short.
const _HURRY_FROM := 2.0
const _HURRY_TO := 0.4
const _HURRY := 3.0


## Turns a list of {"faces": PackedVector3Array, "kind": int} into something
## the ball can look up quickly.
static func build(parts: Array) -> Dictionary:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var kinds := PackedByteArray()
	var cells: Dictionary = {}
	for part: Dictionary in parts:
		var faces: PackedVector3Array = part["faces"]
		var kind := int(part["kind"])
		for first in range(0, faces.size() - 2, 3):
			var a := faces[first]
			var b := faces[first + 1]
			var c := faces[first + 2]
			var across := (b - a).cross(c - a)
			if across.length_squared() < 0.0000001:
				continue
			var id := kinds.size()
			points.append(a)
			points.append(b)
			points.append(c)
			normals.append(across.normalized())
			kinds.append(kind)
			var margin := RADIUS + 0.1
			var low_x := floori((minf(a.x, minf(b.x, c.x)) - margin) / _CELL)
			var high_x := floori((maxf(a.x, maxf(b.x, c.x)) + margin) / _CELL)
			var low_z := floori((minf(a.z, minf(b.z, c.z)) - margin) / _CELL)
			var high_z := floori((maxf(a.z, maxf(b.z, c.z)) + margin) / _CELL)
			for column in range(low_x, high_x + 1):
				for row in range(low_z, high_z + 1):
					var key := Vector2i(column, row)
					if not cells.has(key):
						cells[key] = PackedInt32Array()
					var list: PackedInt32Array = cells[key]
					list.append(id)
					cells[key] = list
	return {"points": points, "normals": normals, "kinds": kinds, "cells": cells}


## The highest surface at or below a point. NAN when there is nothing there.
static func floor_under(course: Dictionary, spot: Vector3) -> float:
	var cells: Dictionary = course["cells"]
	var key := Vector2i(floori(spot.x / _CELL), floori(spot.z / _CELL))
	if not cells.has(key):
		return NAN
	var points: PackedVector3Array = course["points"]
	var best := NAN
	var flat := Vector2(spot.x, spot.z)
	for id: int in (cells[key] as PackedInt32Array):
		var a := points[id * 3]
		var b := points[id * 3 + 1]
		var c := points[id * 3 + 2]
		var p := Vector2(a.x, a.z)
		var e := Vector2(b.x, b.z) - p
		var f := Vector2(c.x, c.z) - p
		var area := e.cross(f)
		if absf(area) < 0.00001:
			continue
		var g := flat - p
		var u := g.cross(f) / area
		var v := e.cross(g) / area
		if u < -0.001 or v < -0.001 or u + v > 1.002:
			continue
		var y := a.y + u * (b.y - a.y) + v * (c.y - a.y)
		if y <= spot.y + 0.001 and (is_nan(best) or y > best):
			best = y
	return best


## movers is a list of boxes. "slide" boxes travel along their own up side and
## "fan" boxes turn round a hub. See MiniGolfRules.boxes.
## The path comes back as keys of time, x, y, z. The sounds are time, kind.
static func roll(course: Dictionary, movers: Array, cup: Vector3, start: Vector3, aim: float, power: float, when: float) -> Dictionary:
	var points: PackedVector3Array = course["points"]
	var normals: PackedVector3Array = course["normals"]
	var kinds: PackedByteArray = course["kinds"]
	var cells: Dictionary = course["cells"]
	var none := PackedInt32Array()
	var pos := start
	var push_off := LAUNCH * power / 100.0 * (1.0 + _EXTRA * pow(power / 100.0, 2.0))
	var vel := Vector3(cos(aim), 0.0, sin(aim)) * push_off
	var spin := Vector3.ZERO
	var track := PackedVector3Array([start])
	var clock := PackedFloat32Array([0.0])
	var bumps: Array = []
	var last_bump := start
	var played := 0.0
	var touched_cup := -1.0
	var dropped := -1.0
	var safe := start
	var airborne := 0
	var lost := false
	var sunk := false
	var settled := 0
	var frame := 0
	while frame < MAX_FRAMES:
		frame += 1
		var parts := 1
		var pace := vel.length()
		if pace > 9.0:
			parts = clampi(ceili(pace * STEP / 0.1), 2, 5)
		var tick := STEP / float(parts)
		var ground := -1
		var bumped := ""
		for part in parts:
			vel.y -= _GRAVITY * tick
			var rim := Vector3(cup.x - pos.x, 0.0, cup.z - pos.z)
			if absf(pos.y - cup.y - 1.0) < 1.0 and rim.length_squared() < _RIM * _RIM and vel.length_squared() < _RIM_SPEED * _RIM_SPEED:
				vel += rim.limit_length(1.0) * (1.0 - rim.length() / _RIM) * _RIM_PULL * tick
				if rim.length_squared() < _DROP * _DROP:
					vel.y -= _DROP_PULL * tick
			pos += vel * tick
			var hurry := when + (float(frame - 1) + float(part + 1) / float(parts)) * STEP
			for attempt in 5:
				var key := Vector2i(floori(pos.x / _CELL), floori(pos.z / _CELL))
				var near: PackedInt32Array = cells.get(key, none)
				var deep := RADIUS
				var normal := Vector3.ZERO
				var kind := -1
				var drift := Vector3.ZERO
				for id in near:
					var a := points[id * 3]
					var n := normals[id]
					var height := (pos - a).dot(n)
					if absf(height) >= deep:
						continue
					var b := points[id * 3 + 1]
					var c := points[id * 3 + 2]
					var q := pos - n * height
					var ab := (b - a).cross(q - a).dot(n)
					var bc := (c - b).cross(q - b).dot(n)
					var ca := (a - c).cross(q - c).dot(n)
					if ab >= 0.0 and bc >= 0.0 and ca >= 0.0:
						deep = absf(height)
						normal = n if height >= 0.0 else -n
						kind = kinds[id]
						continue
					var close := _on_edge(a, b, pos)
					var gap := pos.distance_squared_to(close)
					var other := _on_edge(b, c, pos)
					var far := pos.distance_squared_to(other)
					if far < gap:
						gap = far
						close = other
					other = _on_edge(c, a, pos)
					far = pos.distance_squared_to(other)
					if far < gap:
						gap = far
						close = other
					if gap < deep * deep and gap > 0.0000001:
						deep = sqrt(gap)
						normal = (pos - close) / deep
						kind = kinds[id]
				var moving := false
				for mover: Dictionary in movers:
					var hit := _box_hit(mover, pos, hurry)
					if hit.is_empty() or float(hit["gap"]) >= deep:
						continue
					deep = float(hit["gap"])
					normal = hit["normal"]
					drift = hit["drift"]
					kind = HARD
					moving = true
				if kind < 0:
					break
				pos += normal * (RADIUS - deep + 0.0005)
				var level := normal.y > 0.5
				if level:
					ground = kind
				if kind == CUP and touched_cup < 0.0:
					touched_cup = played
				var into := (vel - drift).dot(normal)
				if into >= 0.0:
					continue
				var bounce := 0.0
				if into < -_SOFT_HIT and kind != CUP:
					bounce = _FLOOR_BOUNCE if level else _WALL_BOUNCE
				var push := -into * (1.0 + bounce)
				vel += normal * push
				# The part of the ball that is touching gets gripped, which is
				# what turns a slide into a roll.
				var arm := -normal * RADIUS
				var slip := vel - drift + spin.cross(arm)
				slip -= normal * slip.dot(normal)
				var grab := slip.length() * 2.0 / 7.0
				if not level and kind != CUP:
					grab = minf(grab, push * _WALL_GRIP)
				if grab > 0.00001:
					var tug := -slip.normalized() * grab
					vel += tug
					spin += arm.cross(tug) * 2.5 / (RADIUS * RADIUS)
				if kind != CUP and not level and into < -1.0:
					bumped = "mover" if moving else "wall"
		if ground == GRASS or ground == HARD:
			vel *= 1.0 - _DAMP * STEP
			spin *= 1.0 - _DAMP * STEP
		elif ground == CUP:
			vel *= 1.0 - _CUP_DAMP * STEP
			spin *= 1.0 - _CUP_DAMP * STEP
		var speed := vel.length()
		var fast := 1.0
		if movers.is_empty() and ground >= 0:
			fast = lerpf(_HURRY, 1.0, clampf((speed - _HURRY_TO) / (_HURRY_FROM - _HURRY_TO), 0.0, 1.0))
		played += STEP / fast
		track.append(pos)
		clock.append(played)
		if bumped != "" and pos.distance_to(last_bump) > 0.8:
			last_bump = pos
			bumps.append(played)
			bumps.append(bumped)
		if ground == GRASS:
			safe = pos
		if ground >= 0:
			airborne = 0
		else:
			airborne += 1
		if pos.distance_to(cup) < _IN_CUP and pos.y < cup.y + 0.6:
			if dropped < 0.0:
				dropped = played
			# The cup takes the bounce out of a ball that has dropped.
			vel *= 0.94
			spin *= 0.9
			settled += 1
			if settled > 40 and vel.length() < 0.6:
				sunk = true
				break
		else:
			settled = 0
			dropped = -1.0
		# A ball flying over a gap is fine as long as there is something to land on.
		var adrift := airborne > _LOST_FRAMES and airborne % 9 == 0 and is_nan(floor_under(course, pos))
		if adrift or pos.y < cup.y - 12.0:
			lost = true
			break
		if frame > 50 and frame % 13 == 0 and ground >= 0 and ground != SLICK:
			var back := track.size() - 1
			if pos.distance_squared_to(track[back - 11]) < 0.002 and pos.distance_squared_to(track[back - 34]) < 0.002:
				break
	if not sunk and pos.distance_to(cup) < _IN_CUP:
		sunk = true
	var finish := pos
	if lost:
		finish = safe
	return {
		"path": _keys(track, clock),
		"bumps": bumps,
		"x": finish.x,
		"y": finish.y,
		"z": finish.z,
		"in": sunk,
		"oob": lost,
		"time": maxf(played, 0.35),
		"cup_at": touched_cup,
		"drop_at": dropped if sunk else -1.0,
		"frames": frame,
	}


static func _on_edge(a: Vector3, b: Vector3, p: Vector3) -> Vector3:
	var along := b - a
	return a + along * clampf((p - a).dot(along) / along.length_squared(), 0.0, 1.0)


## Where a moving box is at a moment, as {"at": Transform3D, "drift": Vector3, "turn": Vector3}.
static func box_pose(box: Dictionary, when: float) -> Transform3D:
	var rest: Transform3D = box["rest"]
	if String(box["kind"]) == "fan":
		var hub: Vector3 = box["hub"]
		var turn := Basis((box["axis"] as Vector3), when)
		return Transform3D(turn * rest.basis, hub + turn * (rest.origin - hub))
	return Transform3D(rest.basis, rest.origin + rest.basis.y * slide(float(box["travel"]), when))


static func slide(travel: float, when: float) -> float:
	var cycle := fposmod(when, 10.0)
	if cycle < 1.0:
		return 0.0
	if cycle < 5.0:
		return (cycle - 1.0) * travel / 4.0
	if cycle < 6.0:
		return travel
	return travel - (cycle - 6.0) * travel / 4.0


static func _box_hit(box: Dictionary, pos: Vector3, when: float) -> Dictionary:
	var at := box_pose(box, when)
	var half: Vector3 = box["half"]
	var local := at.basis.transposed() * (pos - at.origin)
	var near := local.clamp(-half, half)
	var gap := local.distance_to(near)
	if gap >= RADIUS:
		return {}
	var normal := Vector3.UP
	if gap > 0.0001:
		normal = (local - near) / gap
	else:
		# The ball is inside the box, so it leaves by the nearest side.
		var room := half - local.abs()
		if room.x <= room.y and room.x <= room.z:
			normal = Vector3(signf(local.x), 0.0, 0.0)
			gap = -room.x
		elif room.y <= room.z:
			normal = Vector3(0.0, signf(local.y), 0.0)
			gap = -room.y
		else:
			normal = Vector3(0.0, 0.0, signf(local.z))
			gap = -room.z
	var later := box_pose(box, when + STEP)
	var drift := (later * near - at * near) / STEP
	return {"gap": gap, "normal": at.basis * normal, "drift": drift}


## Leaves out every point a straight line already covers.
static func _keys(track: PackedVector3Array, clock: PackedFloat32Array) -> Array:
	var keep: Array[int] = [0]
	var last := track.size() - 1
	var from := 0
	while from < last:
		var to := mini(from + 1, last)
		var reach := mini(from + 60, last)
		var stride := 2
		while to + stride <= reach:
			var next := to + stride
			var ok := true
			for middle in range(from + 1, next, maxi(1, (next - from) / 6)):
				var part := (clock[middle] - clock[from]) / maxf(clock[next] - clock[from], 0.00001)
				if track[from].lerp(track[next], part).distance_squared_to(track[middle]) > 0.0009:
					ok = false
					break
			if not ok:
				break
			to = next
		if to + 1 == last:
			to = last
		keep.append(to)
		from = to
	var out: Array = []
	for index in keep:
		out.append(snappedf(clock[index], 0.001))
		out.append(snappedf(track[index].x, 0.001))
		out.append(snappedf(track[index].y, 0.001))
		out.append(snappedf(track[index].z, 0.001))
	return out
