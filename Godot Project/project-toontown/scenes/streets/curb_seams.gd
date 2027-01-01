extends RefCounted

## Closes the thin gaps between two pieces of pavement.
## A street is laid from ready-made pieces, and some of the original's pieces
## stop a hair short of the next one, or meet it at a slight angle. The sky
## shows through there, most of all in the upright face of the curb.
## Every edge that belongs to one triangle only is an open edge. Two open edges
## that face each other this near are a gap, and it is filled with the first
## piece's own paint. The filling is one small mesh per block, and it is folded
## into the block with the rest of the pavement.

const _BATCH := preload("res://scenes/playgrounds/street_batch.gd")
const _WIDEST := 1.2
## Nearer than this, the two pieces touch.
const _TOUCHING := 0.00003
## The most one piece stands above the other. A curb is half a foot tall.
const _TALLEST := 0.6
## The same inside one model, where a wall takes over from 0.7 up.
const _TALLEST_INSIDE := 0.8
## A step or a corner is only a seam when the pieces are this near.
const _NEAR := 0.1
## The same where a wall stops short of a post, inside one model.
const _NEAR_POST := 0.45
## Thinner than this it is a hairline.
const _HAIR := 0.02
## How far a floor that ends by itself goes on, and how far down it leans there.
const _LIP := 1.0
## Where to look for a neighbour first.
const _PEEK := 0.15
const _LEAN := 0.03
const _DEEP := 20.0
const _LIP_STEP := 2.5
const _CELL := 6.0
const NONE: PackedInt32Array = []
const NOWHERE: PackedVector3Array = []


class Piece extends RefCounted:
	var holder: Node3D
	var root: Node
	var mesh := 0
	var is_curb := false
	var material: Material
	var box := AABB()
	var tris := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()


class Edge extends RefCounted:
	var piece: Piece
	var index := 0
	var key := Vector2i.ZERO
	## Another face goes on from here at a corner, such as a curb's from its top.
	var folded := false
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var along := Vector3.ZERO
	var long := 0.0
	var out := Vector3.ZERO
	var face := Vector3.ZERO


## Returns how many strips it took.
static func place(root: Node3D) -> int:
	var pieces: Array[Piece] = []
	var spots: Dictionary[Vector3i, int] = {}
	var seen: Dictionary[Vector2i, Array] = {}
	var serial := 0
	var zones := _BATCH.zones_of(root)
	for zone: Node3D in zones:
		for found: Node in zone.find_children("tunnel_floor*", "MeshInstance3D", true, false):
			serial += 1
			_read(found as MeshInstance3D, found, serial, pieces, spots, seen)
	for zone: Node3D in zones:
		for part: Node in _parts(zone):
			for found: Node in part.find_children("*", "MeshInstance3D", true, false):
				var mesh := found as MeshInstance3D
				if not "water" in String(mesh.name).to_lower():
					serial += 1
					_read(mesh, part, serial, pieces, spots, seen)
	return _pair(_open(seen), pieces)


## The same for ground that is one model cut into squares. The filling goes
## beside them, as one mesh. Here a square can have a gap inside it as well,
## and besides a step nothing wider than a hair is closed.
static func close(squares: Array[MeshInstance3D]) -> int:
	var pieces: Array[Piece] = []
	var spots: Dictionary[Vector3i, int] = {}
	var seen: Dictionary[Vector2i, Array] = {}
	for square: MeshInstance3D in squares:
		_read(square, square, -1, pieces, spots, seen)
	return _pair(_open(seen), pieces)


static func _open(seen: Dictionary[Vector2i, Array]) -> Array[Edge]:
	var open: Array[Edge] = []
	for key: Vector2i in seen:
		var known: Array = seen[key]
		for at: int in range(0, known.size(), 4):
			open.append(_edge(known[at], known[at + 1], known[at + 2], key, known.size() == 8))
	return open


## The pavement pieces of a block. Some blocks keep them in a group, others don't.
static func _parts(under: Node) -> Array[Node]:
	var parts: Array[Node] = []
	for child: Node in under.get_children():
		var low := String(child.name).to_lower()
		if _BATCH._street_group(low):
			parts.append_array(_parts(child))
		elif low.begins_with("street_") and child is Node3D:
			parts.append(child)
	return parts


static func _read(mesh: MeshInstance3D, part: Node, serial: int, pieces: Array[Piece], spots: Dictionary[Vector3i, int], seen: Dictionary[Vector2i, Array]) -> void:
	var source := mesh.mesh as ArrayMesh
	if source == null or not mesh.visible:
		return
	var place_at := mesh.global_transform
	var turn := place_at.basis.inverse().transposed()
	var flipped := place_at.basis.determinant() < 0.0
	for surface: int in source.get_surface_count():
		if source.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var material := mesh.get_active_material(surface)
		if material is BaseMaterial3D and (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var arrays := source.surface_get_arrays(surface)
		var verts: PackedVector3Array = place_at * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var norms: Variant = arrays[Mesh.ARRAY_NORMAL]
		var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
		var colors: Variant = arrays[Mesh.ARRAY_COLOR]
		var ids: Variant = arrays[Mesh.ARRAY_INDEX]
		if not (ids is PackedInt32Array) or (ids as PackedInt32Array).is_empty():
			ids = PackedInt32Array(range(verts.size()))
		var marks := PackedInt32Array()
		for spot: Vector3 in verts:
			var cell := Vector3i((spot * 10000.0).round())
			if not spots.has(cell):
				spots[cell] = spots.size()
			marks.append(spots[cell])
		var piece := Piece.new()
		piece.holder = part.get_parent() as Node3D
		piece.root = part
		piece.mesh = serial
		piece.is_curb = "curb" in String(mesh.name).to_lower()
		piece.material = material
		piece.box = AABB(verts[0], Vector3.ZERO)
		pieces.append(piece)
		for at: int in range(0, (ids as PackedInt32Array).size() - 2, 3):
			var corner := Vector3i(ids[at], ids[at + 1], ids[at + 2])
			var first := piece.tris.size()
			for turn_at: int in 3:
				var id := corner[turn_at]
				piece.tris.append(verts[id])
				piece.box = piece.box.expand(verts[id])
				piece.norms.append((turn * norms[id]).normalized() if norms is PackedVector3Array else Vector3.UP)
				if uvs is PackedVector2Array:
					piece.uvs.append(uvs[id])
				if colors is PackedColorArray:
					piece.colors.append(colors[id])
			for turn_at: int in 3:
				var from := marks[corner[turn_at]]
				var to := marks[corner[(turn_at + 1) % 3]]
				if from == to:
					continue
				var key := Vector2i(mini(from, to), maxi(from, to))
				# Which way round the edge runs says which side the piece is on.
				var way := (from < to) != flipped
				if not seen.has(key):
					seen[key] = [piece, first, turn_at, way]
					continue
				var known: Array = seen[key]
				# The same piece laid twice still ends here.
				if known.size() != 4 or known[3] == way:
					continue
				var bend := piece.norms[first].dot((known[0] as Piece).norms[known[1]])
				if bend > 0.5:
					known.clear()
				elif bend > -0.5:
					known.append_array([piece, first, turn_at, way])


static func _edge(piece: Piece, first: int, turn_at: int, key: Vector2i, folded: bool) -> Edge:
	var edge := Edge.new()
	edge.key = key
	edge.piece = piece
	edge.index = first
	edge.folded = folded
	edge.a = piece.tris[first + turn_at]
	edge.b = piece.tris[first + (turn_at + 1) % 3]
	edge.along = (edge.b - edge.a).normalized()
	edge.long = edge.a.distance_to(edge.b)
	var inner := piece.tris[first + (turn_at + 2) % 3] - edge.a
	edge.out = -(inner - edge.along * inner.dot(edge.along)).normalized()
	edge.face = edge.along.cross(edge.out)
	if edge.face.dot(piece.norms[first]) < 0.0:
		edge.face = -edge.face
	return edge


static func _pair(open: Array[Edge], pieces: Array[Piece]) -> int:
	var grid: Dictionary[Vector2i, PackedInt32Array] = {}
	var heads := PackedVector3Array()
	var tails := PackedVector3Array()
	var ways := PackedVector3Array()
	for index: int in open.size():
		var edge := open[index]
		heads.append(edge.a)
		tails.append(edge.b)
		ways.append(edge.along)
		for cell: Vector2i in _cells(edge, 0.0):
			if not grid.has(cell):
				grid[cell] = PackedInt32Array()
			grid[cell].append(index)
	var floors: Dictionary[Vector2i, Array] = {}
	for piece: Piece in pieces:
		var low := piece.box.position / _CELL
		var high := piece.box.end / _CELL
		for x: int in range(floori(low.x), floori(high.x) + 1):
			for y: int in range(floori(low.z), floori(high.z) + 1):
				var cell := Vector2i(x, y)
				if not floors.has(cell):
					floors[cell] = []
				floors[cell].append(piece)
	var tops := _tops(pieces)
	var tried := PackedInt32Array()
	tried.resize(open.size())
	tried.fill(-1)
	var strips := 0
	var bags: Dictionary[Node3D, Dictionary] = {}
	var lips: Dictionary[Node3D, Dictionary] = {}
	var done: Dictionary[Vector2i, bool] = {}
	for index: int in open.size():
		var edge := open[index]
		var near: Array[Array] = []
		var laid: Array[Vector2] = []
		var a := edge.a
		var along := edge.along
		var long := edge.long
		for cell: Vector2i in _cells(edge, _NEAR if edge.folded else _WIDEST):
			for other: int in grid.get(cell, NONE):
				if tried[other] == index:
					continue
				tried[other] = index
				# Most edges near this one go another way, or are farther along.
				if absf(along.dot(ways[other])) < 0.96:
					continue
				var from := along.dot(heads[other] - a)
				var to := along.dot(tails[other] - a)
				if maxf(from, to) < 0.0 or minf(from, to) > long:
					continue
				if minf((heads[other] - a - along * from).length_squared(), (tails[other] - a - along * to).length_squared()) > 4.0:
					continue
				var there := open[other]
				if there.key == edge.key:
					continue
				var gap := _gap(edge, there)
				if gap.is_empty():
					continue
				if gap[0] < 0.0:
					laid.append(Vector2(gap[1], gap[2]))
				else:
					gap.append(other)
					near.append(gap)
		var filled: Array[Vector2] = []
		near.sort_custom(func(one: Array, two: Array) -> bool: return one[0] < two[0])
		for gap: Array in near:
			var span := Vector2(gap[1], gap[2])
			var hidden := false
			for part: Vector2 in filled:
				if minf(part.y, span.y) - maxf(part.x, span.x) > (span.y - span.x) * 0.5:
					hidden = true
			if hidden:
				continue
			filled.append(span)
			var other: int = gap[5]
			var key := Vector2i(mini(index, other), maxi(index, other))
			if gap[0] <= _TOUCHING:
				continue
			# Both have to be each other's nearest. Some pavement has a second
			# layer buried under it, and that one is nobody's neighbour.
			if not done.has(key):
				done[key] = true
				continue
			var p0 := edge.a + edge.along * span.x
			var p1 := edge.a + edge.along * span.y
			var middle: Vector3 = (p0 + p1 + gap[3] + gap[4]) * 0.25
			if _covered(middle, edge, open[other], gap[0] < _HAIR, floors.get(Vector2i(floori(middle.x / _CELL), floori(middle.z / _CELL)), [])):
				continue
			strips += 1
			var apart: Vector3 = (gap[3] + gap[4] - p0 - p1) * 0.5
			var rise := apart.dot(edge.face)
			if absf(rise) > absf(apart.dot(edge.out)) and edge.face.dot(open[other].face) > 0.3:
				_step(bags, edge, open[other], [p0, p1, gap[3], gap[4]], rise, pieces)
			else:
				_strip(bags, edge, open[other], p0, p1, gap[3], gap[4])
		if edge.piece.mesh >= 0 and edge.face.y > 0.9:
			filled.append_array(laid)
			strips += _lips(lips, edge, filled, tops)
	for holder: Node3D in bags:
		_build(holder, bags[holder])
	# Nobody walks under a shop's wall, so that part is only a picture.
	for holder: Node3D in lips:
		var drawn := _build(holder, lips[holder])
		if drawn != null:
			drawn.set_meta("drawn_only", true)
	return strips


## A floor with no neighbour stops a little before the wall of a shop here and
## there. It goes on under the wall instead, leaning down so that it stays
## below whatever else lies there. A curb with a road at its foot is left alone.
static func _lips(bags: Dictionary[Node3D, Dictionary], edge: Edge, filled: Array[Vector2], tops: Dictionary[Vector2i, PackedVector3Array]) -> int:
	var made := 0
	var steps := maxi(1, ceili(edge.long / _LIP_STEP))
	var from := -1.0
	var lean := _LEAN
	for step: int in steps + 1:
		var at := edge.long * step / steps
		var bare := step < steps
		if bare:
			var middle := edge.long * (step + 0.5) / steps
			for span: Vector2 in filled:
				if middle > span.x and middle < span.y:
					bare = false
			if bare:
				var spot := edge.a + edge.along * middle
				var drop := _drop(spot + edge.out * _PEEK, tops)
				# A floor of the same height may come at a slant and leave a sliver,
				# and one a little lower leaves a slot to look in under this one.
				bare = drop == INF or drop > 0.05 and drop < 0.3 or drop < 0.05 and _drop(spot + edge.out * 0.01, tops) == INF
				if bare and drop < 0.3:
					lean = maxf(lean, drop + _LEAN)
		if bare and from < 0.0:
			from = at
		elif not bare and from >= 0.0:
			var p0 := edge.a + edge.along * from
			var p1 := edge.a + edge.along * at
			var past := edge.out * _LIP - edge.face * lean
			# Round an outer corner it meets the next one, unless a road lies there.
			var side := edge.along * _LIP
			var q0 := p0 + past
			var q1 := p1 + past
			if _drop(q0 - side + edge.face * lean, tops) == INF and _drop(p0 - side.normalized() * _PEEK, tops) == INF:
				q0 -= side
			if _drop(q1 + side + edge.face * lean, tops) == INF and _drop(p1 + side.normalized() * _PEEK, tops) == INF:
				q1 += side
			_strip(bags, edge, edge, p0, p1, q0, q1)
			made += 1
			from = -1.0
			lean = _LEAN
	return made


## How far below this spot the next floor is. A street has one a storey down
## where it climbs, and nothing may stick out over that.
static func _drop(at: Vector3, tops: Dictionary[Vector2i, PackedVector3Array]) -> float:
	var nearest := INF
	var here := Vector2(at.x, at.z)
	var tris: PackedVector3Array = tops.get(Vector2i(floori(at.x / _CELL), floori(at.z / _CELL)), NOWHERE)
	for first: int in range(0, tris.size(), 3):
		var a := tris[first]
		var b := tris[first + 1]
		var c := tris[first + 2]
		var drop := at.y - (a.y + b.y + c.y) / 3.0
		if drop > -0.055 and drop < _DEEP and maxf(drop, 0.0) < nearest and Geometry2D.point_is_inside_triangle(here, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)):
			nearest = maxf(drop, 0.0)
	return nearest


## The triangles a Toon can stand on, by the square of ground they lie over.
static func _tops(pieces: Array[Piece]) -> Dictionary[Vector2i, PackedVector3Array]:
	var tops: Dictionary[Vector2i, PackedVector3Array] = {}
	for piece: Piece in pieces:
		if piece.mesh < 0:
			continue
		var norms := piece.norms
		var tris := piece.tris
		for first: int in range(0, tris.size(), 3):
			if norms[first].y < 0.7:
				continue
			var a := tris[first]
			var b := tris[first + 1]
			var c := tris[first + 2]
			var low := a.min(b).min(c) / _CELL
			var high := a.max(b).max(c) / _CELL
			for x: int in range(floori(low.x), floori(high.x) + 1):
				for y: int in range(floori(low.z), floori(high.z) + 1):
					var cell := Vector2i(x, y)
					if not tops.has(cell):
						tops[cell] = PackedVector3Array()
					tops[cell].append(a)
					tops[cell].append(b)
					tops[cell].append(c)
	return tops


static func _cells(edge: Edge, grow: float) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var low := (Vector2(minf(edge.a.x, edge.b.x), minf(edge.a.z, edge.b.z)) - Vector2.ONE * grow) / _CELL
	var high := (Vector2(maxf(edge.a.x, edge.b.x), maxf(edge.a.z, edge.b.z)) + Vector2.ONE * grow) / _CELL
	for x: int in range(floori(low.x), floori(high.x) + 1):
		for y: int in range(floori(low.y), floori(high.y) + 1):
			cells.append(Vector2i(x, y))
	return cells


## [widest, from, to, partner point at from, partner point at to] or nothing.
## Two pieces that lie over each other are -1 wide.
static func _gap(edge: Edge, other: Edge) -> Array:
	var same := edge.along.dot(other.along)
	if absf(same) < 0.96:
		return []
	var c := other.a if same > 0.0 else other.b
	var d := other.b if same > 0.0 else other.a
	var from := (c - edge.a).dot(edge.along)
	var to := (d - edge.a).dot(edge.along)
	var lo := maxf(from, 0.0)
	var hi := minf(to, edge.long)
	if hi - lo < minf(0.05, edge.long * 0.5):
		return []
	var slope := (d - c) / maxf(to - from, 0.0001)
	# An end that almost lines up goes all the way to the corner.
	if absf(from) < 0.12:
		lo = 0.0
	if absf(to - edge.long) < 0.12:
		hi = edge.long
	var q0 := c if absf(from - lo) < 0.12 else c + slope * (lo - from)
	var q1 := d if absf(to - hi) < 0.12 else c + slope * (hi - from)
	var v0 := q0 - (edge.a + edge.along * lo)
	var v1 := q1 - (edge.a + edge.along * hi)
	var wide := maxf(v0.length(), v1.length())
	if wide > (_NEAR if edge.folded or other.folded else _WIDEST):
		return []
	if wide <= _TOUCHING:
		return [wide, lo, hi, q0, q1]
	if edge.piece.mesh == other.piece.mesh and edge.piece.mesh >= 0:
		return []
	var middle := (v0 + v1) * 0.5
	var rise := absf(middle.dot(edge.face))
	if edge.face.dot(other.face) < 0.3 or edge.out.dot(other.out) > -0.3 or rise > 0.05:
		# A curb's foot against the road, or a step.
		if edge.face.dot(other.face) < -0.3:
			return []
		if edge.piece.mesh < 0:
			var post := absf(edge.face.y) < 0.3 and absf(other.face.y) < 0.3 and wide < _NEAR_POST and minf(rise, absf(middle.dot(other.face))) < 0.05
			# A slope runs out here, so the step is taller at one end.
			if post:
				pass
			elif wide > _TALLEST_INSIDE or (middle - edge.face * middle.dot(edge.face)).length() > _NEAR:
				return []
		elif rise > _TALLEST or sqrt(maxf(wide * wide - rise * rise, 0.0)) > _NEAR:
			return []
	elif edge.piece.mesh < 0 and wide > _NEAR:
		return []
	# One piece may lie over the other instead. Then there is nothing to see,
	# unless they are farther apart than the bit they share can hide.
	var shared := maxf(-maxf(v0.dot(edge.out), v1.dot(edge.out)), minf(v0.dot(other.out), v1.dot(other.out)))
	if shared > 0.00005 and rise < minf(0.01, shared / 6.0 + 0.00003):
		return [-1.0, lo, hi, q0, q1]
	return [wide, lo, hi, q0, q1]


## True when some piece already lies there.
## A hair's own two pieces are no cover: they are as near as that anyway.
static func _covered(at: Vector3, edge: Edge, other: Edge, hair: bool, pieces: Array) -> bool:
	var face := edge.face
	for piece: Piece in pieces:
		if hair and (piece == edge.piece or piece == other.piece):
			continue
		if not piece.box.grow(0.02).has_point(at):
			continue
		for first: int in range(0, piece.tris.size(), 3):
			var a := piece.tris[first]
			var b := piece.tris[first + 1]
			var c := piece.tris[first + 2]
			var up := (b - a).cross(c - a)
			if up.length_squared() < 0.0000001:
				continue
			up = up.normalized()
			if absf(up.dot(face)) < 0.7 or absf((at - a).dot(up)) > 0.01:
				continue
			var w := _weights(at, a, b, c)
			if minf(w.x, minf(w.y, w.z)) > 0.00001:
				return true
	return false


static func _weights(at: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var u := b - a
	var v := c - a
	var w := at - a
	var uu := u.dot(u)
	var uv := u.dot(v)
	var vv := v.dot(v)
	var under := uu * vv - uv * uv
	if absf(under) < 0.0000001:
		return Vector3(1.0, 0.0, 0.0)
	var y := (vv * w.dot(u) - uv * w.dot(v)) / under
	var z := (uu * w.dot(v) - uv * w.dot(u)) / under
	return Vector3(1.0 - y - z, y, z)


static func _row(bags: Dictionary[Node3D, Dictionary], piece: Piece) -> Array:
	if not bags.has(piece.holder):
		bags[piece.holder] = {}
	var bag: Dictionary = bags[piece.holder]
	if not bag.has(piece.material):
		bag[piece.material] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
	return bag[piece.material]


static func _put(row: Array, spot: Vector3, piece: Piece, at: int, w: Vector3) -> void:
	row[0].append(spot)
	row[1].append(piece.norms[at])
	if not piece.uvs.is_empty():
		row[2].append(piece.uvs[at] * w.x + piece.uvs[at + 1] * w.y + piece.uvs[at + 2] * w.z)
	if not piece.colors.is_empty():
		row[3].append(piece.colors[at] * w.x + piece.colors[at + 1] * w.y + piece.colors[at + 2] * w.z)


## Two triangles that look toward front. Each corner is a spot and its number.
static func _faces(p0: Vector3, p1: Vector3, q1: Vector3, q0: Vector3, front: Vector3) -> Array[Array]:
	var corners: Array[Array] = []
	for tri: Array in [[[p0, 0], [p1, 1], [q1, 2]], [[p0, 0], [q1, 2], [q0, 3]]]:
		var up: Vector3 = (tri[1][0] - tri[0][0]).cross(tri[2][0] - tri[0][0])
		if up.length_squared() < 0.000000000001:
			continue
		# Front faces turn clockwise.
		if up.dot(front) > 0.0:
			tri = [tri[0], tri[2], tri[1]]
		corners.append_array(tri)
		# A sliver can stand on its edge, and then it is seen from behind as well.
		if up.length_squared() < 0.02 and absf(up.normalized().dot(front.normalized())) < 0.7:
			corners.append_array([tri[0], tri[2], tri[1]])
	return corners


## A gap in one plane, or at the foot of a curb.
static func _strip(bags: Dictionary[Node3D, Dictionary], edge: Edge, other: Edge, p0: Vector3, p1: Vector3, q0: Vector3, q1: Vector3) -> void:
	var piece := edge.piece
	var row := _row(bags, piece)
	var at := edge.index
	for corner: Array in _faces(p0, p1, q1, q0, edge.face + other.face):
		# The picture goes on past the edge the way a mirror would, so it
		# stays inside the part of the texture that belongs to this piece.
		var spot: Vector3 = corner[0]
		var past := (spot - edge.a).dot(edge.out)
		var w := _weights(spot - edge.out * (past + absf(past)), piece.tris[at], piece.tris[at + 1], piece.tris[at + 2])
		_put(row, spot, piece, at, w)


## One piece stands above the other with nothing between them. It gets the
## curb of the higher piece, or that piece's own top when it has no curb.
static func _step(bags: Dictionary[Node3D, Dictionary], edge: Edge, other: Edge, spots: Array, rise: float, pieces: Array[Piece]) -> void:
	var high := other if rise > 0.0 else edge
	var paint := high.piece
	var at := high.index
	var top := Vector3(1.0, 0.0, 0.0)
	var foot := top
	if absf(rise) > 0.3:
		for piece: Piece in pieces:
			if piece.root != high.piece.root or not piece.is_curb:
				continue
			for first: int in range(0, piece.tris.size(), 3):
				var tall := Vector3(piece.tris[first].y, piece.tris[first + 1].y, piece.tris[first + 2].y)
				if absf(piece.norms[first].y) < 0.3 and tall[tall.max_axis_index()] - tall[tall.min_axis_index()] > 0.3:
					paint = piece
					at = first
					top = Vector3.ZERO
					top[tall.max_axis_index()] = 1.0
					foot = Vector3.ZERO
					foot[tall.min_axis_index()] = 1.0
					break
			if paint == piece:
				break
	var row := _row(bags, paint)
	# Not the very rim of the picture, which is lighter than the curb.
	var middle := Vector3.ONE / 3.0
	top = top.lerp(middle, 0.5)
	foot = foot.lerp(middle, 0.5)
	for corner: Array in _faces(spots[0], spots[1], spots[3], spots[2], high.out):
		var on_other: bool = corner[1] >= 2
		_put(row, corner[0], paint, at, top if on_other == (high == other) else foot)
		row[1][-1] = high.out


static func _build(holder: Node3D, bag: Dictionary) -> MeshInstance3D:
	var into := holder.global_transform.affine_inverse()
	var turn := into.basis.inverse().transposed()
	var mesh := ArrayMesh.new()
	var solid := false
	for material: Material in bag:
		var row: Array = bag[material]
		if (row[0] as PackedVector3Array).is_empty():
			continue
		var verts: PackedVector3Array = into * (row[0] as PackedVector3Array)
		var norms: PackedVector3Array = Transform3D(turn, Vector3.ZERO) * (row[1] as PackedVector3Array)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		if (row[2] as PackedVector2Array).size() == verts.size():
			arrays[Mesh.ARRAY_TEX_UV] = row[2]
		if (row[3] as PackedColorArray).size() == verts.size():
			arrays[Mesh.ARRAY_COLOR] = row[3]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		solid = solid or _has_size(verts)
	if mesh.get_surface_count() == 0:
		return null
	var seams := MeshInstance3D.new()
	seams.name = "street_seams"
	seams.mesh = mesh
	# The physics engine can't make anything solid out of hairlines alone, and says so.
	if not solid:
		seams.set_meta("drawn_only", true)
	holder.add_child(seams)
	return seams


## Whether any triangle is wide enough to be solid. Corners this close are one corner to the
## physics engine.
static func _has_size(verts: PackedVector3Array) -> bool:
	for index in range(0, verts.size() - 2, 3):
		var a := verts[index]
		var b := verts[index + 1]
		var c := verts[index + 2]
		var longest := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
		if (b - a).cross(c - a).length() > 0.0002 * longest:
			return true
	return false
