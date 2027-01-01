extends RefCounted
## Where a Toon can be put down on a street: clear of every wall, step and prop, with room to
## walk off, and up on the sidewalk, where the Cogs on the road can't start a battle.

const _MASK := 1
## StreetFight's own rule. Feet this much higher than the road are on the sidewalk.
const CURB := 0.35
## These streets have no curb: the grass and sand are level with the road. Its edge is 5 from
## the Cogs' path, so past this a Toon is off the road.
const FLAT: PackedStringArray = ["driftwood_drive", "hickory_hollow", "pancake_pass", "smore_street"]
const _VERGE := 5.5
## Too far from the path for any Cog or battle to reach, whatever the ground is like.
const _REMOTE := 24.0
const _WIDE := 0.7
const _TALL := 3.0
## Curbs, stoops and slopes below this are stepped over.
const _STEP := 0.55
const _APART := 2.2
## How far out from the doorway to look, and how far to each side.
## A narrow sidewalk ends before the usual spot, so closer ones are tried before farther ones.
const _AHEAD: Array[float] = [5.2, 6.2, 7.2, 4.2, 3.2, 2.2, 1.5, 8.2, 9.2, 10.2, 11.2, 12.2, 13.2, 14.2, 16.0, 18.0]
const _ASIDE: Array[int] = [0, 1, -1, 2, -2, 3, -3, 5, -5, 7, -7, 9, -9]
const _COLUMN := 1.55
## A Cog HQ has no sidewalks, so there a Toon only has to be this far from the Cogs' path.
const _YARD := 8.0
## The most ground can_leave looks over, in squares 1 across. Behind some rows of shops the
## ground goes on for a long way without ever meeting the road, so more than this is a trap.
const _FILL := 3000
## A gap has to be this much wider than a line to walk through, to each side.
const _SQUEEZE := 0.8
enum { BAD, ROAD, TIGHT, GOOD }


## Spots for up to four Toons who come out of a doorway. at is the doorway, out points away
## from the building, and sides says how far to the side each Toon would like to stand.
static func out_of(host: Node3D, at: Vector3, out: Vector3, sides: Array[float], skip: Array[RID] = []) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var way := Vector3(out.x, 0.0, out.z).normalized()
	var side := way.cross(Vector3.UP)
	var space := host.get_world_3d().direct_space_state
	var lane := _near_lane(lane_of(host), at)
	var flat := is_flat(host.scene_file_path)
	# The Toons look over the same ground, so each place on it is only checked once.
	var known: Dictionary[Vector2i, Array] = {}
	for wanted in sides:
		found.append(_pick(space, lane, flat, at, way, side, roundi(wanted / _COLUMN), found, skip, known))
	return found


## The sidewalk first. If a shop has none in reach, the clear spot farthest from the Cogs.
static func _pick(space: PhysicsDirectSpaceState3D, lane: Array[Vector3], flat: bool, at: Vector3, way: Vector3, side: Vector3, wanted: int, taken: Array[Vector3], skip: Array[RID], known: Dictionary[Vector2i, Array]) -> Vector3:
	var best := at + way * _AHEAD[0] + side * (wanted * _COLUMN)
	var most := -INF
	var tight := Vector3.INF
	for shift in _ASIDE:
		for index in _AHEAD.size():
			var key := Vector2i(wanted + shift, index)
			if not known.has(key):
				known[key] = _look(space, lane, flat, at, way, at + way * _AHEAD[index] + side * (key.x * _COLUMN), skip)
			var kind: int = known[key][0]
			if kind == BAD:
				continue
			var ground: Vector3 = known[key][1]
			if _crowded(ground, taken):
				continue
			if kind == GOOD:
				return ground
			if kind == TIGHT:
				if tight == Vector3.INF:
					tight = ground
				continue
			var away := _lane_gap(ground, lane) - absf(shift) * 0.3
			if away > most:
				most = away
				best = ground
	return best if tight == Vector3.INF else tight


## What a spot is like, and the ground there. TIGHT has something farther ahead of it.
static func _look(space: PhysicsDirectSpaceState3D, lane: Array[Vector3], flat: bool, at: Vector3, way: Vector3, spot: Vector3, skip: Array[RID]) -> Array:
	var ground := floor_at(space, spot, skip)
	if ground == Vector3.INF or absf(ground.y - at.y) > 5.0 or not is_clear(space, ground, way, skip) or not is_level(space, ground, way, skip):
		return [BAD]
	if not on_sidewalk(ground, lane, flat):
		return [ROAD, ground]
	return [GOOD if is_clear(space, ground, way, skip, 10.0) else TIGHT, ground]


## The closest good place to where a door or an elevator lets a Toon out. The same place
## when that is already a good one, or when there is nothing better around.
static func beside(host: Node3D, feet: Vector3, heading: float, skip: Array[RID] = []) -> Vector3:
	var space := host.get_world_3d().direct_space_state
	var lane := _near_lane(lane_of(host), feet)
	var way := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(heading))
	var yard := host.scene_file_path.begins_with("res://scenes/cog_hq/")
	var flat := is_flat(host.scene_file_path)
	var chest := Vector3.UP * 1.5
	# With no good place near, the one that keeps the Toon out of the Cogs' way best.
	var best := feet
	var most := minf(_lane_gap(feet, lane), _YARD) + 1.0 if is_clear(space, feet, way, skip) else -INF
	for reach in range(0, 15):
		for turn in (1 if reach == 0 else 12):
			var from := feet + way.rotated(Vector3.UP, PI + TAU * float(turn) / 12.0) * float(reach)
			var ground := floor_at(space, from, skip)
			if ground == Vector3.INF or absf(ground.y - feet.y) > 2.0:
				continue
			var gap := _lane_gap(ground, lane)
			var good := lane.is_empty() or gap >= _YARD if yard else on_sidewalk(ground, lane, flat)
			var worth := minf(gap, _YARD) - reach * 0.1
			if not good and worth <= most:
				continue
			if not is_clear(space, ground, way, skip) or not is_level(space, ground, way, skip):
				continue
			if reach > 0:
				var wall := PhysicsRayQueryParameters3D.create(feet + chest, ground + chest, _MASK, skip)
				if not _past_toons(space, wall).is_empty():
					continue
			if good:
				return ground
			most = worth
			best = ground
	return best


## Whether a Toon standing here would be inside something.
static func touches(space: PhysicsDirectSpaceState3D, feet: Vector3, skip: Array[RID] = [], wide := 0.5) -> bool:
	var body := CapsuleShape3D.new()
	body.radius = wide
	body.height = 2.9
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	ask.collision_mask = _MASK
	ask.exclude = skip
	ask.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 1.85)
	for hit: Dictionary in space.intersect_shape(ask, 12):
		if not (hit["collider"] is CharacterBody3D):
			return true
	return false


static func _crowded(spot: Vector3, taken: Array[Vector3]) -> bool:
	for other in taken:
		if Vector2(spot.x - other.x, spot.z - other.z).length() < _APART:
			return true
	return false


## The ground under a spot. INF when there is none.
static func floor_at(space: PhysicsDirectSpaceState3D, spot: Vector3, skip: Array[RID] = []) -> Vector3:
	var ray := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 2.5, spot + Vector3.DOWN * 8.0, _MASK, skip)
	var hit := _past_toons(space, ray)
	return Vector3.INF if hit.is_empty() else hit["position"] as Vector3


## What a ray hits, looking through any Toons and Cogs. One of them can stand in front of a wall.
static func _past_toons(space: PhysicsDirectSpaceState3D, ray: PhysicsRayQueryParameters3D) -> Dictionary:
	var hit := space.intersect_ray(ray)
	while not hit.is_empty() and hit["collider"] is CharacterBody3D:
		ray.exclude = ray.exclude + [hit["rid"]]
		hit = space.intersect_ray(ray)
	return hit


## Nothing solid around the Toon, and a clear way off in the direction it would leave.
static func is_clear(space: PhysicsDirectSpaceState3D, feet: Vector3, way: Vector3, skip: Array[RID] = [], ahead := 5.0) -> bool:
	var body := CapsuleShape3D.new()
	body.radius = _WIDE
	body.height = _TALL
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	ask.collision_mask = _MASK
	ask.exclude = skip
	ask.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (_STEP + _TALL * 0.5))
	for hit: Dictionary in space.intersect_shape(ask, 12):
		if not (hit["collider"] is CharacterBody3D):
			return false
	# A shop is hollow, so a spot inside one touches nothing. Its front is in the way instead.
	for high: float in [1.2, 2.4]:
		var ray := PhysicsRayQueryParameters3D.create(feet + way * ahead + Vector3.UP * high, feet + Vector3.UP * high, _MASK, skip)
		ray.hit_back_faces = true
		if not _past_toons(space, ray).is_empty():
			return false
	return true


## On the ground, not up on a planter or a doorstep, and not at the edge of a drop.
static func is_level(space: PhysicsDirectSpaceState3D, feet: Vector3, way: Vector3, skip: Array[RID] = []) -> bool:
	var side := way.cross(Vector3.UP)
	for step: Vector3 in [way, -way, side, -side]:
		var near := floor_at(space, feet + step * 1.6, skip)
		if near == Vector3.INF or absf(near.y - feet.y) > 0.8:
			return false
	return true


## Whether these walls have closed around a Toon: touching one, or shut in behind the front.
static func is_stuck(space: PhysicsDirectSpaceState3D, feet: Vector3, way: Vector3, walls: Array[CollisionObject3D]) -> bool:
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 2.6
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	ask.collision_mask = _MASK
	ask.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (_STEP + 1.3))
	for hit: Dictionary in space.intersect_shape(ask, 12):
		if walls.has(hit["collider"]):
			return true
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	var ray := PhysicsRayQueryParameters3D.create(feet + flat * 14.0 + Vector3.UP * 1.6, feet + Vector3.UP * 1.6, _MASK)
	ray.hit_back_faces = true
	var front := _past_toons(space, ray)
	return not front.is_empty() and walls.has(front["collider"])


## Whether a Toon can still walk from here to the road. A shop that comes back can close the
## only way out from behind it. The search heads for the road, so it is short when there is a
## way, and it rests between frames when there isn't.
static func can_leave(host: Node3D, feet: Vector3) -> bool:
	var lane := _near_lane(lane_of(host), feet)
	if lane.is_empty():
		return true
	var space := host.get_world_3d().direct_space_state
	# Places still to look from, sorted by how far they are from the road.
	var open: Array[Array] = []
	open.resize(64)
	var seen: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	open[mini(int(_lane_gap(feet, lane)), 63)].append([Vector2i.ZERO, feet])
	var looked := 0
	while looked < _FILL:
		var next: Array = []
		for ring in open:
			if not ring.is_empty():
				next = ring.pop_back()
				break
		if next.is_empty():
			return false
		var from: Vector3 = next[1]
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var cell: Vector2i = next[0] + step
			if seen.has(cell):
				continue
			seen[cell] = true
			looked += 1
			if looked % 200 == 0:
				await host.get_tree().physics_frame
				if not is_instance_valid(host) or not host.is_inside_tree():
					return true
			var ground := floor_at(space, Vector3(feet.x + cell.x, from.y, feet.z + cell.y))
			if ground == Vector3.INF or absf(ground.y - from.y) > 0.9 or touches(space, ground, [], _SQUEEZE):
				continue
			var gap := _lane_gap(ground, lane)
			if gap < _VERGE:
				return true
			open[mini(int(gap), 63)].append([cell, ground])
	return false


## The street's Cog path as pairs of points. Empty where no Cogs walk.
static func lane_of(host: Node) -> Array[Vector3]:
	var suits := host.get_node_or_null("StreetSuits")
	if suits == null or not suits.has_method("lane"):
		return []
	return suits.call("lane")


## Only the part of it that matters here.
static func _near_lane(lane: Array[Vector3], at: Vector3) -> Array[Vector3]:
	var near: Array[Vector3] = []
	for index in range(0, lane.size() - 1, 2):
		var spot := Geometry3D.get_closest_point_to_segment(at, lane[index], lane[index + 1])
		if Vector2(spot.x - at.x, spot.z - at.z).length() < 60.0:
			near.append(lane[index])
			near.append(lane[index + 1])
	return near


static func on_sidewalk(feet: Vector3, lane: Array[Vector3], flat: bool) -> bool:
	if lane.is_empty() or feet.y > _lane_point(feet, lane).y + CURB:
		return true
	return _lane_gap(feet, lane) >= (_VERGE if flat else _REMOTE)


static func is_flat(street: String) -> bool:
	return FLAT.has(street.get_file().get_basename())


## Off the road on a street without a curb.
static func on_verge(feet: Vector3, lane: Array[Vector3]) -> bool:
	return not lane.is_empty() and _lane_gap(feet, lane) >= _VERGE


static func _lane_gap(feet: Vector3, lane: Array[Vector3]) -> float:
	if lane.is_empty():
		return 0.0
	var near := _lane_point(feet, lane)
	return Vector2(near.x - feet.x, near.z - feet.z).length()


## The closest place on the Cogs' path.
static func _lane_point(feet: Vector3, lane: Array[Vector3]) -> Vector3:
	var best := lane[0]
	var least := INF
	for index in range(0, lane.size() - 1, 2):
		var near := Geometry3D.get_closest_point_to_segment(feet, lane[index], lane[index + 1])
		var gap := Vector2(near.x - feet.x, near.z - feet.z).length_squared()
		if gap < least:
			least = gap
			best = near
	return best
