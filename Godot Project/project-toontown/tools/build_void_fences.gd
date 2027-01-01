extends SceneTree

## Finds the edges where a toon can step off the ground into nothing.
##
##   godot --path . --headless -s res://tools/build_void_fences.gd -- --solo playgrounds/minnies_melodyland
##
## It loads the place, walks a toon's body to everywhere a toon can get, and then
## looks at every edge of the ground near there. An edge with nothing below it
## and nothing solid in the way gets an invisible wall, written to
## assets/void_fences. scenes/playgrounds/void_fences.gd puts them up. Run it again
## for a place whose ground or walls have changed. It leaves the old walls
## out while it looks.

const _FENCES := preload("res://scenes/playgrounds/void_fences.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _SPEED := 20.0
const _STEP := 1.0 / 60.0
const _JUMP := 24.0
const _FALL := 64.348
## How far apart the spots are that it walks from. --tunnels takes short steps, which find the ways
## up a steep hill that a longer stride misses. That is slow, so it only looks around the tunnels,
## and adds what it finds to the walls already there.
var _grid := 2.0
var _tunnels: Array[Vector2] = []
var _add := false
const _AROUND := 28.0
const _ROUNDS := 6
## An edge counts when a toon could stand this near to it.
const _NEAR := 3.0
## Longest piece of an edge that is judged at once.
const _PIECE := 0.5
## A toon can jump over 6 high, and from the top of something else again.
const _TALL := 14.0
const _DEEP := 1.5
## How far a wall runs on past its own edge.
const _LAP := 0.3
## Nothing this far down is nothing at all.
const _BOTTOM := 300.0

var _toon: Node
var _real: CharacterBody3D
var _body: CharacterBody3D
var _space: PhysicsDirectSpaceState3D
var _cells: Dictionary[Vector3i, Vector3] = {}
var _queue: Array[Vector3] = []
## Where a Cog building's elevator would be, and the shop that stands there now.
var _doorways: Array[Transform3D] = []
var _shops: Array[String] = []
var _tight: Dictionary[Vector3, bool] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await process_frame
	ToonRoster._ensure()
	for i in 6:
		if ToonRoster.get_slot(i) != null:
			ToonRoster.select_slot(i)
			break
	for place: String in OS.get_cmdline_user_args():
		if place == "--tunnels":
			_add = true
			_grid = 1.0
		if place.begins_with("--"):
			continue
		await _build("res://scenes/%s.tscn" % place)
	quit(0)


func _build(path: String) -> void:
	if not await _open(path):
		print("O No toon in ", path)
		return
	var began := Time.get_ticks_msec()
	var pieces: Array[PackedVector3Array] = []
	var lines: Array[PackedFloat32Array] = []
	var old: Array = []
	if _add and FileAccess.file_exists(_FENCES.path_for(path)):
		old = JSON.parse_string(FileAccess.get_file_as_string(_FENCES.path_for(path)))
		_FENCES.put_up(current_scene, old)
		await physics_frame
		await physics_frame
	var rounds := 0
	var known := -1
	# With a wall to lean on, a toon may climb where it used to fall. So the walls
	# go up and it walks again, until it gets nowhere new.
	while rounds < _ROUNDS:
		rounds += 1
		_tight.clear()
		await _flood(0.0, 0.0)
		# A climb up a tunnel's house only works from the right spot at the right
		# angle, so it is tried again beside each spot where something was in the way.
		for again in range(1, 4):
			_queue.assign(_tight.keys())
			await _flood(PI / 16.0 * again, 0.7)
		if _cells.size() == known:
			break
		known = _cells.size()
		var more := _void_edges()
		print("O round %d: %d spots, %d open pieces" % [rounds, _cells.size(), more.size()])
		if more.is_empty():
			break
		pieces.append_array(more)
		lines = _join(pieces)
		_take_down()
		_FENCES.put_up(current_scene, old + _rows(lines))
		_queue = _beside(more)
		await physics_frame
		await physics_frame
	if lines.is_empty() and _add:
		print("O %s has no new open edge" % path.get_file())
		return
	if lines.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_FENCES.path_for(path)))
		print("O %s has no open edge" % path.get_file())
		return
	var file := FileAccess.open(_FENCES.path_for(path), FileAccess.WRITE)
	var rows := PackedStringArray()
	for row: Array in old + _rows(lines):
		rows.append(JSON.stringify(row))
	file.store_string("[\n" + ",\n".join(rows) + "\n]\n")
	file.close()
	print("O %s: %d spots walked, %d rounds, %d pieces of edge, %d walls, %d s" % [path.get_file(), _cells.size(), rounds, pieces.size(), lines.size(), (Time.get_ticks_msec() - began) / 1000])


## What goes in the file: the numbers of a wall, and the shop it belongs to.
func _rows(lines: Array[PackedFloat32Array]) -> Array[Array]:
	var rows: Array[Array] = []
	for line: PackedFloat32Array in lines:
		var row := []
		for index in 6:
			row.append(snappedf(line[index], 0.01))
		if line[6] >= 0.0:
			row.append(_shops[int(line[6])])
		rows.append(row)
	return rows


func _take_down() -> void:
	for held: Node in current_scene.find_children("VoidFence", "CollisionShape3D", true, false):
		held.free()
	var old := current_scene.get_node_or_null("VoidFences")
	if old != null:
		old.free()


## The spots near new walls. Only from there can a toon get somewhere new.
func _beside(pieces: Array[PackedVector3Array]) -> Array[Vector3]:
	var cells := {}
	for piece: PackedVector3Array in pieces:
		var home := Vector2i((Vector2(piece[0].x, piece[0].z) / 6.0).floor())
		for x in range(-1, 2):
			for z in range(-1, 2):
				cells[home + Vector2i(x, z)] = true
	var spots: Array[Vector3] = []
	for spot: Vector3 in _cells.values():
		if cells.has(Vector2i((Vector2(spot.x, spot.z) / 6.0).floor())):
			spots.append(spot)
	return spots


func _open(path: String) -> bool:
	_cells.clear()
	_queue.clear()
	load("res://scenes/playgrounds/playground_toon.gd").teleport_in = true
	change_scene_to_file(path)
	var end := Time.get_ticks_msec() + 60000
	_toon = null
	while Time.get_ticks_msec() < end:
		await process_frame
		if current_scene == null or current_scene.scene_file_path != path:
			continue
		_toon = current_scene.get_node_or_null("PlaygroundToon")
		if _toon == null or _toon.get("_body") == null:
			continue
		if bool(current_scene.get_meta("street_ready", true)) and not bool(_toon.get("_locked")):
			break
	if _toon == null or _toon.get("_body") == null:
		return false
	var view: Variant = current_scene.get("_view")
	if view != null and not view.is_empty():
		# A street keeps only the blocks near the toon solid.
		current_scene.set_process(false)
		view.show_all()
	_toon.set_process(false)
	_toon.set_physics_process(false)
	_take_down()
	_real = _toon.get("_body")
	_space = _real.get_world_3d().direct_space_state
	_body = _real.duplicate(0) as CharacterBody3D
	for child: Node in _body.get_children():
		if not child is CollisionShape3D:
			child.free()
	_body.collision_layer = 0
	_body.floor_max_angle = _real.floor_max_angle
	_body.floor_constant_speed = true
	_body.floor_block_on_wall = false
	_body.safe_margin = _real.safe_margin
	current_scene.add_child(_body)
	_real.collision_layer = 0
	for other: Node in current_scene.find_children("*", "CharacterBody3D", true, false):
		(other as CharacterBody3D).collision_layer = 0
	for i in 4:
		await physics_frame
	_find_doorways()
	# The last of those buildings is only gone from the physics a moment later.
	for i in 6:
		await physics_frame
	_tunnels.clear()
	_seed(_real.global_position)
	for found: Node in current_scene.find_children("linktunnel_*", "", true, false):
		var origin := _LINKS.origin_under(found)
		if origin != null:
			if _add:
				_tunnels.append(Vector2(origin.global_position.x, origin.global_position.z))
			for out: float in [5.0, 9.0, 12.0]:
				_seed(_LINKS.world_on(origin, Vector3(0.0, out, 0.5)))
	return true


## Any shop on a street can turn into a Cog building, and a toon walks into its
## elevator. Each kind of building is put up on each lot once to see where that is.
func _find_doorways() -> void:
	_doorways.clear()
	_shops.clear()
	var shops := current_scene.find_child("StreetBuildings", true, false)
	if shops == null:
		return
	shops.set_process(false)
	var lots: Dictionary = shops.get("_landmarks")
	for block: int in lots:
		for kind: Dictionary in [{"track": "c", "cogdo": false}, {"track": "s", "cogdo": true, "office_stars": 3}]:
			var row := {"block": block, "floors": 2, "difficulty": 3, "title": "", "state": "suit", "mix": ""}
			row.merge(kind)
			if shops.call("_ensure_actor", lots[block], row) == null:
				continue
			var lift: Node3D = shops.call("elevator_node", block)
			if lift != null:
				_doorways.append(shops.call("elevator_frame", block, lift))
				_shops.append(str(current_scene.get_path_to(lots[block])) + "/LandmarkSolid")
			shops.call("_drop_actor", block)
			shops.call("_show_shop", lots[block])


## The doorway a wall would stand in, or -1.
func _doorway_at(at: Vector3) -> int:
	for index in _doorways.size():
		var spot := _doorways[index].affine_inverse() * at
		if absf(spot.x) < 6.5 and spot.y > -4.0 and spot.y < 9.0 and absf(spot.z) < 9.0:
			return index
	return -1


func _seed(spot: Vector3) -> void:
	var hit := _down(spot + Vector3.UP * 3.0, 43.0)
	if not hit.is_empty():
		_note(hit["position"])


func _down(from: Vector3, deep: float) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * deep, 1, [_body.get_rid(), _real.get_rid()]))


func _note(at: Vector3) -> void:
	if _add and not _tunnels.any(func(spot: Vector2) -> bool: return spot.distance_to(Vector2(at.x, at.z)) < _AROUND):
		return
	var key := Vector3i(roundi(at.x / _grid), floori(at.y / 3.0 + 0.5), roundi(at.z / _grid))
	if not _cells.has(key):
		_cells[key] = at
		_queue.append(at)


func _flood(turn: float, aside: float) -> void:
	var ticks := ceili(_grid / (_SPEED * _STEP)) + 1
	var head := 0
	while head < _queue.size():
		await physics_frame
		# The step up a curb is the toon's own, so it moves this body for now.
		_toon.set("_body", _body)
		var until := Time.get_ticks_msec() + 250
		while head < _queue.size() and Time.get_ticks_msec() < until:
			var from := _queue[head]
			head += 1
			for way in 8:
				var start := from
				var dir := Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * way / 8.0)
				if aside > 0.0:
					_body.global_position = from + Vector3.UP * 0.1
					_body.move_and_collide(dir.rotated(Vector3.UP, PI * 0.5) * aside)
					start = _body.global_position
				if _push(start, dir, ticks, false):
					_tight[from] = true
					_push(start, dir.rotated(Vector3.UP, 0.35), 45, false)
					_push(start, dir, 40, true)
					_push(start, dir.rotated(Vector3.UP, -0.35), 45, false)
		_toon.set("_body", _real)


## True when something held the toon back.
func _push(from: Vector3, dir: Vector3, ticks: int, jump: bool) -> bool:
	_body.global_position = from + Vector3.UP * 0.05
	_body.velocity = Vector3(0.0, -2.0, 0.0)
	_body.floor_snap_length = 0.6
	_body.move_and_slide()
	var start := _body.global_position
	for tick in ticks + 120:
		var on := _body.is_on_floor()
		_body.velocity.x = dir.x * _SPEED
		_body.velocity.z = dir.z * _SPEED
		var hop := jump and tick == 0 and on
		if hop:
			_body.velocity.y = _JUMP
		elif on:
			_body.velocity.y = -2.0
		else:
			_body.velocity.y -= _FALL * _STEP
		if not hop and (on or (_body.is_on_wall() and _body.velocity.y <= 1.0)):
			_toon.call("_raise_onto_step")
		_body.floor_snap_length = 0.0 if _body.velocity.y > 0.0 else 0.6
		_body.move_and_slide()
		if _body.is_on_floor():
			if tick >= ticks:
				break
			if jump and tick > 5:
				_note(_body.global_position)
		elif _body.global_position.y < from.y - 80.0:
			return false
	var at := _body.global_position
	if _body.is_on_floor():
		_note(at)
	return Vector2(at.x - start.x, at.z - start.z).length() < _SPEED * _STEP * ticks * 0.6


## Every edge of walkable ground that only one triangle has, in short pieces,
## where a toon was near, nothing is below, and nothing stands in the way.
func _void_edges() -> Array[PackedVector3Array]:
	var near: Dictionary[Vector2i, PackedVector3Array] = {}
	for spot: Vector3 in _cells.values():
		var cell := Vector2i((Vector2(spot.x, spot.z) / _NEAR).floor())
		var held: PackedVector3Array = near.get(cell, PackedVector3Array())
		held.append(spot)
		near[cell] = held
	var found: Array[PackedVector3Array] = []
	for node: Node in current_scene.find_children("*", "CollisionShape3D", true, false):
		var holder := node as CollisionShape3D
		var solid := holder.get_parent() as StaticBody3D
		if solid == null or holder.disabled or holder.shape == null or not (solid.collision_layer & 1):
			continue
		for edge: PackedVector3Array in _rims(holder):
			var long := edge[0].distance_to(edge[1])
			var count := maxi(ceili(long / _PIECE), 1)
			var open := PackedByteArray()
			for index in count:
				var middle := edge[0].lerp(edge[1], (index + 0.5) / count)
				var wide := _reached(near, middle - edge[2] * 0.1) and _open_drop(middle, edge[2])
				open.append(1 if wide else 0)
			for index in count:
				var a := edge[0].lerp(edge[1], float(index) / count)
				var b := edge[0].lerp(edge[1], float(index + 1) / count)
				var middle := (a + b) * 0.5
				if open[index] or (_beside_open(open, index) and _nothing(middle, edge[2], [0.05, 0.12])):
					found.append(PackedVector3Array([a, b, Vector3(_doorway_at(middle), _room_above(middle, edge[2]), 0.0)]))
	return found


## A gap often narrows to a point, like the wedge between a tunnel's round shaft
## and the pavement. The wall goes on to the end of it, or a toon slips around.
func _beside_open(open: PackedByteArray, index: int) -> bool:
	for step in range(-4, 5):
		if index + step >= 0 and index + step < open.size() and open[index + step]:
			return true
	return false


## A toon stood close by, and no wall is between there and the edge. The ground
## runs on under the shops, and a Cog building's elevator stands on that part.
func _reached(near: Dictionary[Vector2i, PackedVector3Array], at: Vector3) -> bool:
	var home := Vector2i((Vector2(at.x, at.z) / _NEAR).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for spot: Vector3 in near.get(home + Vector2i(x, z), PackedVector3Array()):
				if absf(spot.y - at.y) > 7.0 or Vector2(spot.x - at.x, spot.z - at.z).length() > _NEAR:
					continue
				var ground := maxf(spot.y, at.y)
				for up: float in [0.8, 2.6, 6.2]:
					var from := Vector3(spot.x, ground + up, spot.z)
					var ask := PhysicsRayQueryParameters3D.create(from, Vector3(at.x, ground + up, at.z), 1, [_body.get_rid(), _real.get_rid()])
					if _space.intersect_ray(ask).is_empty():
						return true
	return false


## [from, to, the flat way out] for each rim of the walkable faces of a solid.
func _rims(holder: CollisionShape3D) -> Array[PackedVector3Array]:
	var rims: Array[PackedVector3Array] = []
	var place := holder.global_transform
	var faces := PackedVector3Array()
	var both := false
	if holder.shape is ConcavePolygonShape3D:
		faces = (holder.shape as ConcavePolygonShape3D).get_faces()
		both = (holder.shape as ConcavePolygonShape3D).backface_collision
	elif holder.shape is BoxShape3D:
		faces = _box((holder.shape as BoxShape3D).size * 0.5)
		both = true
	var used: Dictionary[Array, int] = {}
	var kept: Array[Array] = []
	for index in range(0, faces.size() - 2, 3):
		var corners := [place * faces[index], place * faces[index + 1], place * faces[index + 2]]
		var normal: Vector3 = ((corners[2] - corners[0]) as Vector3).cross(corners[1] - corners[0]).normalized()
		if (absf(normal.y) if both else normal.y) < 0.45:
			continue
		for side in 3:
			var a: Vector3 = corners[side]
			var b: Vector3 = corners[(side + 1) % 3]
			var key := [Vector3i((a * 50.0).round()), Vector3i((b * 50.0).round())]
			if key[1] < key[0]:
				key.reverse()
			used[key] = used.get(key, 0) + 1
			kept.append([key, a, b, corners[(side + 2) % 3]])
	for one: Array in kept:
		if used[one[0]] != 1:
			continue
		var along: Vector3 = one[2] - one[1]
		var out := Vector3(along.z, 0.0, -along.x)
		if out.length() < 0.02:
			continue
		out = out.normalized()
		if out.dot(one[3] - one[1]) > 0.0:
			out = -out
		rims.append(PackedVector3Array([one[1], one[2], out]))
	return rims


func _box(half: Vector3) -> PackedVector3Array:
	var faces := PackedVector3Array()
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side * half[axis]
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = half[(axis + 2) % 3]
			faces.append_array(PackedVector3Array([n - u - v, n + u - v, n + u + v, n - u - v, n + u + v, n - u + v]))
	return faces


## Nothing below, wide enough for a toon to go through, and the way there is clear.
func _open_drop(at: Vector3, out: Vector3) -> bool:
	if not _nothing(at, out, [0.12, 0.4, 0.7]):
		return false
	for up: float in [0.3, 2.0, 4.0, 6.0]:
		var ask := PhysicsTestMotionParameters3D.new()
		ask.from = Transform3D(Basis.IDENTITY, at - out * 0.9 + Vector3.UP * up)
		ask.motion = out * 1.4
		ask.margin = 0.02
		var got := PhysicsTestMotionResult3D.new()
		if not PhysicsServer3D.body_test_motion(_body.get_rid(), ask, got) or got.get_collision_safe_fraction() <= 0.0 or got.get_travel().length() > 1.2:
			return true
	return false


## The next floor may be a step up, so it is looked for from there too. A slope
## too steep to stand on counts as nothing when it slides a toon off its end.
func _nothing(at: Vector3, out: Vector3, reaches: Array[float]) -> bool:
	for reach: float in reaches:
		for lift: float in [0.5, 2.3]:
			var from := at + out * reach + Vector3.UP * lift
			for step in 24:
				var hit := _down(from, _BOTTOM)
				if hit.is_empty():
					break
				if (hit["normal"] as Vector3).y > 0.5 or step == 23:
					return false
				from = (hit["position"] as Vector3) + out * 0.6 + Vector3.UP * 0.1
	return true


## How tall the wall can be before it would come up through a bridge, a stair or
## a ledge on the far side. Most floors are only solid from above, so this looks
## down for them.
func _room_above(at: Vector3, out: Vector3) -> float:
	var room := _TALL
	for aside: float in [0.4, 0.8, 1.2]:
		var from := at + out * aside + Vector3.UP * _TALL
		for tries in 12:
			var hit := _down(from, from.y - at.y - 0.6)
			if hit.is_empty():
				break
			from.y = (hit["position"] as Vector3).y
			room = minf(room, from.y - at.y - 0.1)
			from.y -= 0.05
	return room


## Pieces in one line become one wall, a little longer so that corners close.
func _join(pieces: Array[PackedVector3Array]) -> Array[PackedFloat32Array]:
	var lines: Array[PackedFloat32Array] = []
	var seen := {}
	for piece: PackedVector3Array in pieces:
		var key := [Vector3i((piece[0] * 10.0).round()), Vector3i((piece[1] * 10.0).round())]
		if key[1] < key[0]:
			key.reverse()
		if seen.has(key):
			continue
		seen[key] = true
		var low := minf(piece[0].y, piece[1].y) - _DEEP
		var high := maxf(piece[0].y, piece[1].y) + piece[2].y
		if not lines.is_empty():
			var last := lines[lines.size() - 1]
			var a := Vector2(last[0], last[1])
			var b := Vector2(last[2], last[3])
			var c := Vector2(piece[1].x, piece[1].z)
			var bend := (b - a).normalized().dot((c - b).normalized())
			if b.distance_to(Vector2(piece[0].x, piece[0].z)) < 0.05 and bend > 0.9998 and last[6] == piece[2].x and absf(last[4] - low) < 0.6 and absf(last[5] - high) < 0.6:
				last[2] = c.x
				last[3] = c.y
				last[4] = minf(last[4], low)
				last[5] = maxf(last[5], high)
				lines[lines.size() - 1] = last
				continue
		lines.append(PackedFloat32Array([piece[0].x, piece[0].z, piece[1].x, piece[1].z, low, high, piece[2].x]))
	for index in lines.size():
		var line := lines[index]
		var more := (Vector2(line[2], line[3]) - Vector2(line[0], line[1])).normalized() * _LAP
		line[0] -= more.x
		line[1] -= more.y
		line[2] += more.x
		line[3] += more.y
		lines[index] = line
	return lines
