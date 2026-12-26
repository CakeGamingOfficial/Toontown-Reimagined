extends RefCounted

## Twelve farm shops stand on measured lots, one model each. Their fronts
## meet the sidewalk, and a wall card fills the gap between neighbors.
## The other lot markers stay empty. The Toon HQ stays on its pad.
## Shops are parented to the street cells so a block you are not
## standing in is stashed. Each shop gets a box, not a triangle mesh.

const _DIR := "res://assets/neighborhoods/funny_farm/street_buildings/"
# One shop per lot. The other 23 markers stay empty, including the tight
# lots beside the east tunnel and the break between the south blocks.
const _ASSIGNED := {
	"PlaceholderBarn28": "apple-orchard.glb",
	"PlaceholderBarn29": "beehive-honey-stand.glb",
	"PlaceholderBarn30": "greenhouse.glb",
	"PlaceholderBarn31": "carrot-root-cellar.glb",
	"PlaceholderBarn32": "milk-can.glb",
	"PlaceholderBarn33": "wool-shop.glb",
	"PlaceholderBarn34": "produce-market.glb",
	"PlaceholderBarn23": "chicken-roof.glb",
	"PlaceholderBarn13": "windmill.glb",
	"PlaceholderBarn14": "tractor-garage.glb",
	"PlaceholderBarn25": "red-barn.glb",
	"PlaceholderBarn26": "farm-tool-shed.glb",
}
const _CELL_NAMES: PackedStringArray = ["7101", "7102", "7103", "7104", "7105", "7106"]
const _CELL_MIN := -150.0
const _CELL_SPAN := 50.0
const _WALLS := _DIR + "farm_walls.glb"
const _WALL_STYLES: PackedStringArray = [
	"wall_sm_wood_ur",
	"wall_lg_rock_ur",
	"wall_sm_brick_ur",
	"wall_md_board_ur",
	"wall_md_bricks_ur",
	"wall_md_dental_ur",
	"wall_md_pillars_ur",
	"wall_sm_cement_ur",
]
const _GROUND: PackedStringArray = [
	"ClayStreet",
	"Sidewalks",
	"PaverJoints",
	"PlainsPark",
	"ParkPaths",
	"FutureToonHQGround",
	"PondBanks",
	"OpenBuildingLots",
	"Dock01",
	"Dock02",
	"Dock03",
	"Dock04",
]
const _HEIGHT := 10.0
const _WALL_HEIGHT := 20.0
const _WALL_SETBACK := 0.75
const _ROW_Z := 8.0
const _ROW_GAP := 24.0
const _NEAR_LOT := 18.0
const _WALL_THICK := 1.0
const _HQ := "res://assets/neighborhoods/funny_farm/FF_ToonHQ.glb"
const _HQ_WIDTH := 1.21
const _HQ_DEPTH := 0.977

static var _wall_root: Node3D
static var _scenes: Dictionary = {}
static var _shop_size: Dictionary = {}


static func place(model: Node3D) -> void:
	_solid_ground(model)
	_toon_hq(model)
	var lots := _lots(model)
	if lots.is_empty():
		return
	for lot in lots:
		var shell := lot["node"] as Node3D
		if shell != null:
			shell.visible = false
	var rows := _rows(lots)
	var clay := _clay(model)
	var host := _street_host(model)
	for row in rows:
		_fill_shops(model, host, row, clay)
	_sync_cells(host)


static func _toon_hq(model: Node3D) -> void:
	var anchor := model.find_child("ToonHQAnchor", true, false) as Node3D
	if anchor == null:
		return
	var packed := _scene(_HQ)
	if packed == null:
		return
	var hq := packed.instantiate() as Node3D
	if hq == null:
		return
	var scale := _hq_scale(model)
	hq.name = "FarmToonHQ"
	# The barn's door is local +Z. The street marker's forward is its -Z.
	var forward := -anchor.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3(0.0, 0.0, -1.0)
	hq.basis = _facing(model, forward)
	# Scaling the node would scale the triangle collision and drop the toon
	# through the street. The size is baked into the mesh instead.
	_bake_fit(hq, scale)
	var pos := model.to_local(anchor.global_position)
	# The imported barn already lifts its mesh so the floor is at the origin.
	# Measure the baked bottom and sit that on the pad.
	pos.y -= _local_bounds(hq).position.y
	hq.position = pos
	_box(hq)
	model.add_child(hq)


static func _hq_scale(model: Node3D) -> float:
	var pad := model.find_child("FutureToonHQGround", true, false) as MeshInstance3D
	if pad == null or pad.mesh == null:
		return 16.0
	var bounds := _world_bounds(pad)
	var fit := minf(bounds.size.x / _HQ_WIDTH, bounds.size.z / _HQ_DEPTH)
	if fit < 1.0:
		return 16.0
	return fit


static func _world_bounds(mesh_node: MeshInstance3D) -> AABB:
	var box := mesh_node.mesh.get_aabb()
	var xf := mesh_node.global_transform
	var origin := box.position
	var end := box.position + box.size
	var merged := AABB()
	var first := true
	for corner in 8:
		var x := origin.x if (corner & 1) == 0 else end.x
		var y := origin.y if (corner & 2) == 0 else end.y
		var z := origin.z if (corner & 4) == 0 else end.z
		var point := xf * Vector3(x, y, z)
		if first:
			merged = AABB(point, Vector3.ZERO)
			first = false
		else:
			merged = merged.expand(point)
	return merged


static func _street_host(model: Node3D) -> Node:
	var street := model.get_parent()
	if street == null:
		return null
	return street.get_parent()


static func _fill_shops(model: Node3D, host: Node, row: Array, clay: PackedVector3Array) -> void:
	var any := false
	for lot in row:
		if not _assigned_path(String(lot["name"])).is_empty():
			any = true
			break
	if not any:
		return
	var forward := _row_forward(clay, row)
	var front_line := _sidewalk_edge(model, row, forward)
	var previous: Dictionary = {}
	var gap_index := 0
	for lot in row:
		var path := _assigned_path(String(lot["name"]))
		if path.is_empty():
			previous = {}
			continue
		var at: Vector3 = lot["at"]
		var size := _shop_size_of(path)
		var sidewalk := Vector3(at.x, at.y, front_line)
		_shop(model, host, path, sidewalk, forward, float(size["front"]))
		if not previous.is_empty():
			var left := float(previous["x"]) + float(previous["width"]) * 0.5
			var right := at.x - float(size["width"]) * 0.5
			var gap := right - left
			if gap > 0.05:
				var kind := _WALL_STYLES[(gap_index * 3) % _WALL_STYLES.size()]
				var height := minf(float(previous["height"]), float(size["height"]))
				var mid := Vector3((left + right) * 0.5, at.y, front_line) - forward * _WALL_SETBACK
				_wall(model, host, kind, mid, forward, gap, height)
				gap_index += 1
		previous = {
			"x": at.x,
			"width": float(size["width"]),
			"height": float(size["height"]),
		}


static func _shop(model: Node3D, host: Node, path: String, sidewalk: Vector3, forward: Vector3, front_z: float) -> void:
	var packed := _scene(path)
	if packed == null:
		return
	var shop := packed.instantiate() as Node3D
	if shop == null:
		return
	shop.name = path.get_file().get_basename()
	_skip_trimesh(shop)
	_box(shop)
	var cell := _cell_for(host, sidewalk.x)
	var parent: Node3D = cell if cell != null else model
	parent.add_child(shop)
	shop.basis = _facing(parent, forward)
	shop.global_position = sidewalk - shop.global_transform.basis.z * front_z


static func _assigned_path(lot_name: String) -> String:
	if not _ASSIGNED.has(lot_name):
		return ""
	return _DIR + String(_ASSIGNED[lot_name])


static func _shop_size_of(path: String) -> Dictionary:
	# A reload keeps this static cache. Older entries were vectors.
	var cached: Variant = _shop_size.get(path, null)
	if cached is Dictionary and (cached as Dictionary).has("width"):
		return cached
	var size := {"width": 10.0, "front": 0.0, "back": -6.0, "height": _HEIGHT}
	var packed := _scene(path)
	if packed != null:
		var node := packed.instantiate() as Node3D
		if node != null:
			var bounds := _local_bounds(node)
			size = {
				"width": maxf(bounds.size.x, 1.0),
				"front": bounds.position.z + bounds.size.z,
				"back": bounds.position.z,
				"height": maxf(bounds.size.y, 1.0),
			}
			node.free()
	_shop_size[path] = size
	return size


static func _cell_for(host: Node, x: float) -> Node3D:
	if host == null:
		return null
	var index := clampi(int(floor((x - _CELL_MIN) / _CELL_SPAN)), 0, _CELL_NAMES.size() - 1)
	return host.get_node_or_null(_CELL_NAMES[index]) as Node3D


static func _sync_cells(host: Node) -> void:
	if host == null:
		return
	var batch := preload("res://scenes/playgrounds/street_batch.gd")
	for cell_name in _CELL_NAMES:
		var cell := host.get_node_or_null(cell_name) as Node3D
		if cell != null:
			batch.set_solid(cell, cell.visible)


static func _skip_trimesh(node: Node) -> void:
	if node is MeshInstance3D:
		node.set_meta("street_batched", true)
	for child in node.get_children():
		_skip_trimesh(child)


static func _fill(model: Node3D, row: Array, assigned: Dictionary, clay: PackedVector3Array) -> void:
	var widths: Array[float] = []
	var left := INF
	var right := -INF
	for lot in row:
		var node := lot["node"] as MeshInstance3D
		var width := 8.0
		if node != null and node.mesh != null:
			width = maxf(node.mesh.get_aabb().size.x, 1.0)
		widths.append(width)
		var at: Vector3 = lot["at"]
		left = minf(left, at.x - width * 0.5)
		right = maxf(right, at.x + width * 0.5)
	var span := right - left
	var slot := 10.0
	if row.size() >= 2 and span >= 1.0:
		slot = span / float(row.size())
	for index in row.size():
		var lot: Dictionary = row[index]
		var at: Vector3 = lot["at"]
		if row.size() >= 2:
			at.x = left + slot * (float(index) + 0.5)
		var kind := String(assigned.get(String(lot["name"]), _WALL_STYLES[0]))
		_wall(model, null, kind, at, _toward_road(clay, at), slot)


static func _bake_fit(node: Node, fit: float) -> void:
	if is_equal_approx(fit, 1.0):
		return
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var src := mesh_node.mesh as ArrayMesh
		if src != null:
			var built := ArrayMesh.new()
			for surface in src.get_surface_count():
				var arrays := src.surface_get_arrays(surface)
				var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
				if verts.is_empty():
					continue
				var copy := verts.duplicate()
				for i in copy.size():
					copy[i] = copy[i] * fit
				arrays[Mesh.ARRAY_VERTEX] = copy
				built.add_surface_from_arrays(src.surface_get_primitive_type(surface), arrays)
				var material := src.surface_get_material(surface)
				if material != null:
					built.surface_set_material(built.get_surface_count() - 1, material)
			mesh_node.mesh = built
	for child in node.get_children():
		_bake_fit(child, fit)


static func _solid_ground(model: Node3D) -> void:
	for ground_name in _GROUND:
		var mesh := model.find_child(ground_name, true, false) as MeshInstance3D
		if mesh != null:
			_solid_mesh(mesh)


static func _solid_mesh(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null or not mesh.visible:
		return
	var before := mesh.get_child_count()
	mesh.create_trimesh_collision()
	var index := before
	while index < mesh.get_child_count():
		var body := mesh.get_child(index) as StaticBody3D
		if body != null:
			body.collision_layer = 1
			body.collision_mask = 0
			var shape_index := 0
			while shape_index < body.get_child_count():
				var shape_node := body.get_child(shape_index) as CollisionShape3D
				if shape_node != null:
					var poly := shape_node.shape as ConcavePolygonShape3D
					if poly != null:
						poly.backface_collision = true
				shape_index += 1
		index += 1


static func _lot_half(node: Node3D) -> float:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh.get_aabb().size.z * 0.5
	if node != null and node.has_meta("extras"):
		var extras: Variant = node.get_meta("extras")
		if extras is Dictionary and (extras as Dictionary).has("depth"):
			return float((extras as Dictionary)["depth"]) * 0.5
	return 4.0


static func _lots(model: Node3D) -> Array:
	var lots: Array = []
	var barns := model.find_children("PlaceholderBarn*", "Node3D", true, false)
	for barn in barns:
		var node := barn as Node3D
		if node == null:
			continue
		lots.append({
			"name": String(node.name),
			"at": node.global_position,
			"node": node,
		})
	return lots


static func _rows(lots: Array) -> Array:
	lots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["at"] as Vector3).z < (b["at"] as Vector3).z
	)
	var rows: Array = []
	for lot in lots:
		var at: Vector3 = lot["at"]
		if rows.is_empty():
			rows.append([lot])
			continue
		var row: Array = rows[rows.size() - 1]
		var anchor: Vector3 = row[0]["at"]
		if absf(at.z - anchor.z) > _ROW_Z:
			rows.append([lot])
		else:
			row.append(lot)
	for row in rows:
		row.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a["at"] as Vector3).x < (b["at"] as Vector3).x
		)
	var split: Array = []
	for row in rows:
		var current: Array = []
		for lot in row:
			if not current.is_empty():
				var prev: Vector3 = current[current.size() - 1]["at"]
				var at: Vector3 = lot["at"]
				if absf(at.x - prev.x) > _ROW_GAP:
					split.append(current)
					current = []
			current.append(lot)
		if not current.is_empty():
			split.append(current)
	return split


static func _sidewalk_edge(model: Node3D, row: Array, forward: Vector3) -> float:
	var row_z := 0.0
	var x_min := INF
	var x_max := -INF
	for lot in row:
		var at: Vector3 = lot["at"]
		row_z += at.z
		x_min = minf(x_min, at.x)
		x_max = maxf(x_max, at.x)
	row_z /= float(maxi(row.size(), 1))
	var fallback := row_z + forward.z * 6.0
	var mesh := model.find_child("Sidewalks", true, false) as MeshInstance3D
	if mesh == null or mesh.mesh == null:
		return fallback
	var samples: Array[float] = []
	var xf := mesh.global_transform
	for surface in mesh.mesh.get_surface_count():
		var verts: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for vert in verts:
			var point := xf * vert
			if point.x < x_min - 2.0 or point.x > x_max + 2.0:
				continue
			var along := (point.z - row_z) * forward.z
			if along < 2.0 or along > 30.0:
				continue
			samples.append(point.z)
	if samples.size() < 3:
		return fallback
	# 0.4 ft bins. The bin nearest the lots, with a real edge of vertices, is the curb.
	var bins := {}
	for sample in samples:
		var key := int(round(sample * 2.5))
		bins[key] = int(bins.get(key, 0)) + 1
	var best := fallback
	var best_dist := INF
	for key in bins.keys():
		if int(bins[key]) < 3:
			continue
		var edge := float(key) / 2.5
		var dist := absf(edge - row_z)
		if dist < best_dist:
			best_dist = dist
			best = edge
	return best


static func _width(row: Array, index: int) -> float:
	var here: float = (row[index]["at"] as Vector3).x
	var best := 10.0
	var found := false
	if index > 0:
		var gap := absf(here - (row[index - 1]["at"] as Vector3).x)
		if gap < _NEAR_LOT:
			best = gap
			found = true
	if index + 1 < row.size():
		var gap := absf((row[index + 1]["at"] as Vector3).x - here)
		if gap < _NEAR_LOT:
			best = gap if not found else minf(best, gap)
			found = true
	return best if found else 10.0


static func _clay(model: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	var mesh := model.find_child("ClayStreet", true, false) as MeshInstance3D
	if mesh == null or mesh.mesh == null:
		return points
	var xf := mesh.global_transform
	for surface in mesh.mesh.get_surface_count():
		var verts: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for vert in verts:
			points.append(xf * vert)
	return points


## Every shop in a block looks straight across at the road. The nearest clay
## vertex sits beside a shop as often as it sits in front, and that yaw turned
## the doors down the street.
static func _row_forward(clay: PackedVector3Array, row: Array) -> Vector3:
	var z := 0.0
	var x_min := INF
	var x_max := -INF
	for lot in row:
		var at: Vector3 = lot["at"]
		z += at.z
		x_min = minf(x_min, at.x)
		x_max = maxf(x_max, at.x)
	z /= float(row.size())
	var near_north := INF
	var near_south := INF
	for point in clay:
		if point.x < x_min - 12.0 or point.x > x_max + 12.0:
			continue
		var dz := point.z - z
		if absf(dz) < 4.0:
			continue
		if dz < 0.0:
			near_north = minf(near_north, -dz)
		else:
			near_south = minf(near_south, dz)
	if near_south <= near_north:
		return Vector3(0.0, 0.0, 1.0)
	return Vector3(0.0, 0.0, -1.0)


static func _toward_road(clay: PackedVector3Array, at: Vector3) -> Vector3:
	var best := INF
	var hit := at + Vector3(0.0, 0.0, 1.0)
	for point in clay:
		var dx := point.x - at.x
		var dz := point.z - at.z
		var dist := dx * dx + dz * dz
		if dist < best and dist > 1.0:
			best = dist
			hit = point
	var forward := Vector3(hit.x - at.x, 0.0, hit.z - at.z)
	if forward.length_squared() < 0.01:
		return Vector3(0.0, 0.0, 1.0)
	return forward.normalized()


static func _facing(model: Node3D, forward: Vector3) -> Basis:
	var aim := model.global_transform.basis.inverse() * forward
	aim.y = 0.0
	if aim.length_squared() < 0.0001:
		aim = Vector3(0.0, 0.0, 1.0)
	aim = aim.normalized()
	var side := Vector3.UP.cross(aim)
	return Basis(side, Vector3.UP, aim)


static func _wall(model: Node3D, host: Node, kind: String, at: Vector3, forward: Vector3, width: float, height: float = _HEIGHT) -> void:
	var root := _wall_template()
	if root == null:
		return
	var card := _wall_source(root, kind)
	if card == null or card.mesh == null:
		return
	var stand := Node3D.new()
	stand.name = kind
	var mesh := MeshInstance3D.new()
	mesh.name = kind
	# The size is in the vertices. A scaled node would scale the street's
	# triangle collision and drop the toon through the floor.
	mesh.mesh = _fitted_card(root, card, width, height)
	mesh.set_meta("street_batched", true)
	stand.add_child(mesh)
	_box(stand)
	var cell := _cell_for(host, at.x)
	var parent: Node3D = cell if cell != null else model
	parent.add_child(stand)
	stand.basis = _facing(parent, forward)
	stand.global_position = at


static func _fitted_card(root: Node3D, source: MeshInstance3D, width: float, height: float) -> ArrayMesh:
	var built := ArrayMesh.new()
	var src := source.mesh as ArrayMesh
	if src == null:
		return built
	var basis := _mesh_chain(root, source)
	for surface in src.get_surface_count():
		var arrays := src.surface_get_arrays(surface)
		var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		if verts.is_empty():
			continue
		var copy := PackedVector3Array()
		copy.resize(verts.size())
		for i in verts.size():
			var placed := basis * verts[i]
			copy[i] = Vector3(placed.x * width - width * 0.5, placed.y * height, placed.z)
		arrays[Mesh.ARRAY_VERTEX] = copy
		built.add_surface_from_arrays(src.surface_get_primitive_type(surface), arrays)
		var material := source.get_active_material(surface)
		if material is BaseMaterial3D:
			var shown := (material as BaseMaterial3D).duplicate() as BaseMaterial3D
			shown.cull_mode = BaseMaterial3D.CULL_DISABLED
			built.surface_set_material(built.get_surface_count() - 1, shown)
		elif material != null:
			built.surface_set_material(built.get_surface_count() - 1, material)
	return built


static func _box(root: Node3D) -> void:
	var bounds := _local_bounds(root)
	var size := bounds.size
	if size.length_squared() < 0.0001:
		return
	size.x = maxf(size.x, 0.4)
	size.y = maxf(size.y, 0.4)
	size.z = maxf(size.z, _WALL_THICK)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	shape_node.position = bounds.get_center()
	body.add_child(shape_node)
	root.add_child(body)


static func _local_bounds(root: Node) -> AABB:
	var points: Array[Vector3] = []
	_points(root, Transform3D.IDENTITY, true, points)
	if points.is_empty():
		return AABB()
	var merged := AABB(points[0], Vector3.ZERO)
	for index in range(1, points.size()):
		merged = merged.expand(points[index])
	return merged


static func _points(node: Node, parent_xf: Transform3D, is_root: bool, points: Array[Vector3]) -> void:
	var xf := parent_xf
	if not is_root and node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if mesh != null:
			var box := mesh.get_aabb()
			var origin := box.position
			var end := box.position + box.size
			for corner in 8:
				var x := origin.x if (corner & 1) == 0 else end.x
				var y := origin.y if (corner & 2) == 0 else end.y
				var z := origin.z if (corner & 4) == 0 else end.z
				points.append(xf * Vector3(x, y, z))
	for child in node.get_children():
		_points(child, xf, false, points)


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path] as PackedScene


static func _mesh_chain(root: Node, source: Node3D) -> Transform3D:
	var chain := source.transform
	var node := source.get_parent()
	while node is Node3D and node != root:
		chain = (node as Node3D).transform * chain
		node = node.get_parent()
	if root is Node3D:
		chain = (root as Node3D).transform * chain
	return chain


static func _wall_source(root: Node3D, kind: String) -> MeshInstance3D:
	var found := root.find_child(kind, true, false) as MeshInstance3D
	if found != null:
		return found
	var matches := root.find_children(kind + "*", "MeshInstance3D", true, false)
	if matches.is_empty():
		return null
	return matches[0] as MeshInstance3D


static func _wall_template() -> Node3D:
	if _wall_root == null:
		var packed := _scene(_WALLS)
		if packed != null:
			_wall_root = packed.instantiate() as Node3D
	return _wall_root
