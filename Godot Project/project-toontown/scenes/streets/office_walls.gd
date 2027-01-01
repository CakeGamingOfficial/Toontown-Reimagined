extends RefCounted
## The gray Cog walls on both sides of a Field Office. An office is only as wide as its elevator,
## so on a city street the lot's own walls are made longer until they reach it, and a side with
## no wall gets one. Everything here is in the office's own axes: X across the front with the
## middle of the elevator doors at 0, Y going in from the doors, and Z up.

## Half the office's width.
const HALF := 9.1
## A wall in line with the doors ends this far from the middle, inside the office.
const INSIDE := 7.6
## A wall farther out than the doors would cover the elevator, so it ends just beside the office.
const BESIDE := 9.15
## A wall may stand this far out before it counts as in front of the doors.
const _OUT := 0.3
## A lot is 30 of its own slot's units wide.
const _LOT := 30.0
## How high a wall is when the lot has none to match.
const _TALL := 20.0
const _PLAIN := "wall_suit_build2_ur"


## Changes the copied walls of a lot so nothing is open beside the office, and adds the missing
## ones. Gives back the strips of ground to lay beside it, as [size, middle].
static func close(office: Transform3D, lot: Transform3D, walls: Array[Dictionary]) -> Array[Array]:
	var into := office.affine_inverse()
	var nearest := {}
	var gaps := {}
	for slot in walls:
		var wall: Transform3D = slot["xform"]
		var start := into * wall.origin
		var end := into * (wall * Vector3.RIGHT)
		if absf(end.y - start.y) > absf(end.x - start.x):
			continue
		for side: float in [-1.0, 1.0]:
			var inner := start if start.x * side < end.x * side else end
			var outer := end if start.x * side < end.x * side else start
			if absf(inner.y) > 4.0 or outer.x * side < HALF or inner.x * side > 16.0:
				continue
			if not nearest.has(side) or inner.x * side < float(gaps[side]):
				nearest[side] = slot
				gaps[side] = inner.x * side
	var ground: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		if nearest.has(side):
			ground.append_array(_reach(office, into, nearest[side], side, walls))
		else:
			_add_side(office, into, lot, nearest.get(-side, {}), side, walls)
	for slot in walls:
		if not slot.has("side"):
			slot["xform"] = _outside(into, slot["xform"])
	return ground


## Makes the lot's nearest wall end at the office, and turns the corner if it stands out in front.
static func _reach(office: Transform3D, into: Transform3D, slot: Dictionary, side: float, walls: Array[Dictionary]) -> Array[Array]:
	slot["side"] = true
	var wall: Transform3D = slot["xform"]
	var start := into * wall.origin
	var end := into * (wall * Vector3.RIGHT)
	var lean := (end.y - start.y) / (end.x - start.x)
	var reach := INSIDE
	if start.y + (INSIDE * side - start.x) * lean < -_OUT:
		reach = BESIDE
	var there := start.y + (reach * side - start.x) * lean
	var at := (reach * side - start.x) / (end.x - start.x)
	if start.x * side < end.x * side:
		slot["xform"] = Transform3D(Basis(wall.basis.x * (1.0 - at), wall.basis.y, wall.basis.z), wall * Vector3(at, 0.0, 0.0))
	else:
		slot["xform"] = Transform3D(Basis(wall.basis.x * at, wall.basis.y, wall.basis.z), wall.origin)
	if there >= -_OUT:
		return []
	# The wall runs back along the office's side, so nobody can see or walk in between them.
	var kind := String(slot["wall"])
	var tall := (into.basis * wall.basis.z).z
	var foot := minf(start.z, end.z)
	var turned := Basis(Vector3(0.0, 0.9 - there + 0.02, 0.0), Vector3.LEFT, Vector3(0.0, 0.0, tall))
	walls.append({"side": true, "wall": kind, "xform": office * Transform3D(turned, Vector3(BESIDE * side, there - 0.02, foot))})
	# The elevator's frame is a little narrower than the office. This is behind that slit.
	walls.append(_flat(office, kind, INSIDE * side, (BESIDE + 0.1) * side, 0.1, foot, tall))
	var size := Vector3(BESIDE - INSIDE, 0.4 - there, 1.0)
	return [[size, Vector3((INSIDE + size.x * 0.5) * side, 0.4 - size.y * 0.5, -0.53)]]


static func _add_side(office: Transform3D, into: Transform3D, lot: Transform3D, like: Dictionary, side: float, walls: Array[Dictionary]) -> void:
	var edge := absf((into * (lot * Vector3(0.0 if side < 0.0 else _LOT, 0.0, 0.0))).x) + 0.6
	if edge <= HALF:
		return
	var kind := _PLAIN
	var tall := _TALL
	var foot := 0.0
	if not like.is_empty():
		var wall: Transform3D = like["xform"]
		kind = String(like["wall"])
		tall = wall.basis.z.length()
		foot = (into * wall.origin).z
	walls.append(_flat(office, kind, INSIDE * side, edge * side, 0.3, foot, tall))


static func _flat(office: Transform3D, kind: String, from: float, to: float, deep: float, foot: float, tall: float) -> Dictionary:
	var size := Basis(Vector3(absf(to - from), 0.0, 0.0), Vector3.UP, Vector3(0.0, 0.0, tall))
	return {"side": true, "wall": kind, "xform": office * Transform3D(size, Vector3(minf(from, to), deep, foot))}


## Any other wall that comes through the office keeps its longer part outside.
static func _outside(into: Transform3D, wall: Transform3D) -> Transform3D:
	var start := into * wall.origin
	var end := into * (wall * Vector3.RIGHT)
	var from := Vector2(start.x, start.y)
	var span := Vector2(end.x - start.x, end.y - start.y)
	var office := Rect2(0.1 - HALF, -4.0, HALF * 2.0 - 0.2, 13.0)
	var enters := 0.0
	var leaves := 1.0
	for axis: int in 2:
		if absf(span[axis]) < 0.01:
			if from[axis] <= office.position[axis] or from[axis] >= office.end[axis]:
				return wall
			continue
		var one := (office.position[axis] - from[axis]) / span[axis]
		var other := (office.end[axis] - from[axis]) / span[axis]
		enters = maxf(enters, minf(one, other))
		leaves = minf(leaves, maxf(one, other))
	if enters >= leaves:
		return wall
	var trimmed := wall
	if enters >= 1.0 - leaves:
		trimmed.basis.x = wall.basis.x * maxf(enters, 0.02)
	else:
		trimmed.origin = wall.origin + wall.basis.x * leaves
		trimmed.basis.x = wall.basis.x * maxf(1.0 - leaves, 0.02)
	return trimmed
