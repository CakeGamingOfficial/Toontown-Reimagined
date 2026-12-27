extends RefCounted

## What a facility's boss wears on top of its Cog. The cloth is painted on like the
## waiter's. The band of a hat is cut to the head it sits on, so one hat fits every
## head in a department, and only its height and tilt are set by hand.

const SUPERVISOR := "supervisor"
const _SHADE := preload("res://scenes/cogs/cog_shade.gdshader")
const _CLOTH: Dictionary = {
	SUPERVISOR: {
		"torso": "res://assets/cogs/cloth/supervisor_blazer.png",
		"arms": "res://assets/cogs/cloth/supervisor_sleeve.png",
	},
}
const COIN := "res://assets/cogs/props/mint_coin.png"
const GOLD := Color(0.93, 0.68, 0.16)

## Where the visor sits: how far forward and how high on the head joint, how many
## degrees it leans back, how long the brim is and how much it dips. The last number
## is where the head stops for the band, which the Loan Shark's snout runs past.
const _VISOR: Dictionary = {
	"sc": [0.0, 1.2, 6.0, 0.5, 0.62, 9.0],
	"pp": [0.0, 2.55, 6.0, 0.42, 0.62, 9.0],
	"tw": [0.0, 0.7, 14.0, 0.46, 0.6, 9.0],
	"bc": [0.0, 1.5, 4.0, 0.34, 0.62, 9.0],
	"nc": [0.0, 1.72, 14.0, 0.62, 0.5, 9.0],
	"mb": [0.0, 1.16, 4.0, 0.6, 0.62, 9.0],
	"ls": [-0.3, 0.98, 24.0, 0.62, -0.12, 0.12],
	"rb": [0.0, 1.47, 8.0, 0.56, 0.6, 9.0],
}
const _COINS := 15


static func cloth(outfit: String, part: String) -> Texture2D:
	var path := String((_CLOTH.get(outfit, {}) as Dictionary).get(part, ""))
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


## The pieces that are not painted on. The suit has to be standing in its first
## pose, before any animation has moved it.
static func add_pieces(actor: Node3D, outfit: String, code: String) -> void:
	if outfit != SUPERVISOR:
		return
	var head := actor.find_child("joint_head", true, false) as Node3D
	# The body that blows up is given the standing head, with the visor already on it.
	if head != null and _VISOR.has(code) and not head.has_node("OutfitVisor"):
		var at: Array = _VISOR[code]
		var visor := _visor(_triangles(head, head), Vector3(0.0, float(at[0]), float(at[1])), float(at[2]), float(at[3]), float(at[4]), float(at[5]))
		if visor != null:
			head.add_child(visor)
	var badge := actor.find_child("joint_attachMeter", true, false) as Node3D
	var torso := actor.find_child("torso", true, false) as Node3D
	if badge != null and torso != null:
		badge.add_child(_chain(actor, badge, torso))


## A gold coin that faces along its own +Z.
static func coin(size: float) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = "Coin"
	var disc := CylinderMesh.new()
	disc.top_radius = size
	disc.bottom_radius = size
	disc.height = size * 0.24
	disc.radial_segments = 18
	disc.rings = 0
	disc.material = _paint(GOLD)
	made.mesh = disc
	made.rotation.x = PI * 0.5
	for side: float in [1.0, -1.0]:
		var face := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2.ONE * size * 2.0
		card.material = _paint(Color.WHITE, load(COIN) as Texture2D)
		face.mesh = card
		face.position.y = size * 0.13 * side
		face.rotation = Vector3(-PI * 0.5 * side, 0.0, 0.0)
		made.add_child(face)
	var turned := MeshInstance3D.new()
	turned.name = "Coin"
	turned.add_child(made)
	return turned


static func _paint(color: Color, picture: Texture2D = null) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = _SHADE
	paint.set_shader_parameter("albedo_color", color)
	paint.set_shader_parameter("use_albedo_texture", 1.0 if picture != null else 0.0)
	if picture != null:
		paint.set_shader_parameter("albedo_texture", picture)
		paint.set_shader_parameter("cutout", 0.5)
	return paint


static func _triangles(node: Node3D, space: Node3D) -> PackedVector3Array:
	var found := PackedVector3Array()
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for item: Node in meshes:
		var piece := item as MeshInstance3D
		if piece.mesh == null:
			continue
		var into := _within(piece, space)
		for corner: Vector3 in piece.mesh.get_faces():
			found.append(into * corner)
	return found


## Where a node is, seen from another. Neither has to be in the scene yet.
static func _within(node: Node3D, space: Node3D) -> Transform3D:
	return _stack(space).affine_inverse() * _stack(node)


static func _stack(node: Node3D) -> Transform3D:
	var total := Transform3D.IDENTITY
	var step: Node = node
	while step is Node3D:
		total = (step as Node3D).transform * total
		step = step.get_parent()
	return total


## On a head joint +Y is forward and +Z is up.
static func _visor(head: PackedVector3Array, at: Vector3, lean: float, brim: float, dip: float, stop: float) -> Node3D:
	var up := Vector3(0.0, -sin(deg_to_rad(lean)), cos(deg_to_rad(lean)))
	var ahead := Vector3(0.0, cos(deg_to_rad(lean)), sin(deg_to_rad(lean)))
	var flat := PackedVector2Array()
	for index: int in range(0, head.size(), 3):
		for edge: int in 3:
			var from := head[index + edge]
			var to := head[index + (edge + 1) % 3]
			var above := (from - at).dot(up)
			var below := (to - at).dot(up)
			if above * below < 0.0:
				var met := from.lerp(to, above / (above - below)) - at
				flat.append(Vector2(met.x, minf(met.dot(ahead), stop)))
	if flat.size() < 3:
		return null
	var ring := _round_off(Geometry2D.convex_hull(flat))
	var middle := Vector2.ZERO
	for spot: Vector2 in ring:
		middle += spot / float(ring.size())
	var wide := 0.0
	for spot: Vector2 in ring:
		wide = maxf(wide, absf(spot.x - middle.x))
	var tall := clampf(wide * 0.2, 0.07, 0.16)
	var place := func(spot: Vector2, high: float) -> Vector3:
		return at + Vector3(spot.x, 0.0, 0.0) + ahead * spot.y + up * high
	var band := SurfaceTool.new()
	band.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge_trim := SurfaceTool.new()
	edge_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in ring.size():
		var a := ring[index]
		var b := ring[(index + 1) % ring.size()]
		var inner_a := a + (middle - a) * 0.12
		var inner_b := b + (middle - b) * 0.12
		_four(band, place.call(a, -tall * 0.5), place.call(b, -tall * 0.5), place.call(b, tall * 0.5), place.call(a, tall * 0.5))
		_four(band, place.call(a, tall * 0.5), place.call(b, tall * 0.5), place.call(inner_b, tall * 0.5), place.call(inner_a, tall * 0.5))
		var reach_a := _reach(a - middle, brim)
		var reach_b := _reach(b - middle, brim)
		if reach_a <= 0.0 and reach_b <= 0.0:
			continue
		var out_a := a + _out(a - middle) * reach_a
		var out_b := b + _out(b - middle) * reach_b
		var low_a := -tall * 0.3 - reach_a * dip
		var low_b := -tall * 0.3 - reach_b * dip
		_four(shade, place.call(a, -tall * 0.3), place.call(b, -tall * 0.3), place.call(out_b, low_b), place.call(out_a, low_a))
		_four(edge_trim, place.call(out_a, low_a - 0.02), place.call(out_b, low_b - 0.02), place.call(out_b, low_b + 0.025), place.call(out_a, low_a + 0.025))
	var hat := Node3D.new()
	hat.name = "OutfitVisor"
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(0.1, 0.78, 0.3, 0.72)
	_part(hat, band, _paint(Color(0.1, 0.1, 0.12)))
	_part(hat, shade, glass)
	_part(hat, edge_trim, _paint(Color(0.05, 0.42, 0.16)))
	return hat


## A little bigger than the head, with the corners taken off.
static func _round_off(hull: PackedVector2Array) -> PackedVector2Array:
	var middle := Vector2.ZERO
	for spot: Vector2 in hull:
		middle += spot / float(hull.size())
	var ring := PackedVector2Array()
	for step: int in 40:
		var way := Vector2.from_angle(TAU * float(step) / 40.0)
		var far := 0.0
		for index: int in hull.size() - 1:
			var met: Variant = Geometry2D.segment_intersects_segment(middle, middle + way * 20.0, hull[index], hull[index + 1])
			if met is Vector2:
				far = maxf(far, middle.distance_to(met))
		ring.append(middle + way * (far + 0.035))
	return ring


static func _out(way: Vector2) -> Vector2:
	return (way.normalized() + Vector2(0.0, 0.8)).normalized()


## The brim is longest in front and gone by the temples.
static func _reach(way: Vector2, brim: float) -> float:
	var off := absf(way.angle_to(Vector2(0.0, 1.0))) / deg_to_rad(82.0)
	return brim * sqrt(1.0 - off * off) if off < 1.0 else 0.0


static func _four(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var facing := (b - a).cross(d - a).normalized()
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.set_normal(facing)
		tool.add_vertex(corner)


static func _part(host: Node3D, tool: SurfaceTool, paint: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = tool.commit()
	piece.material_override = paint
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(piece)


## Coins from shoulder to shoulder, each laid on the front of the suit. The big one
## hangs in the middle. A standing Cog faces along -Z.
static func _chain(actor: Node3D, badge: Node3D, torso: Node3D) -> Node3D:
	var chain := Node3D.new()
	chain.name = "OutfitChain"
	var front := _triangles(torso, actor)
	var low := Vector3.INF
	var high := -Vector3.INF
	for corner: Vector3 in front:
		low = low.min(corner)
		high = high.max(corner)
	var tall := high.y - low.y
	var wide := tall * 0.3
	var size := tall * 0.052
	var into := _within(badge, actor).affine_inverse()
	for index: int in _COINS:
		var along := float(index) / float(_COINS - 1) * 2.0 - 1.0
		var big := index == _COINS / 2
		var from := Vector3((low.x + high.x) * 0.5 + along * wide, high.y - tall * (0.16 + 0.34 * (1.0 - along * along)) - (size if big else 0.0), low.z - 2.0)
		var best := INF
		var facing := Vector3.FORWARD
		for step: int in range(0, front.size(), 3):
			var met: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.BACK, front[step], front[step + 1], front[step + 2])
			if met is Vector3 and (met as Vector3).z < best:
				best = (met as Vector3).z
				facing = (front[step + 1] - front[step]).cross(front[step + 2] - front[step]).normalized()
		if best == INF:
			continue
		if facing.z > 0.0:
			facing = -facing
		facing = (facing + Vector3.FORWARD).normalized()
		var piece := coin(size * (2.0 if big else 1.0))
		piece.transform = into * Transform3D(Basis.looking_at(-facing, Vector3.UP), Vector3(from.x, from.y, best) + facing * size * 0.35)
		chain.add_child(piece)
	return chain
