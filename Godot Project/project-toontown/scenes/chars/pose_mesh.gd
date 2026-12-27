extends RefCounted

## A mesh that holds one baked frame and the next one. The screen draws more
## often than the 24 frames a second the clips were made for, and a mesh rebuilt
## for each of those draws is a hitch. This slides between the two on the
## graphics card, and works with whatever material the part already has.

const _SHAPE := &"next"


## Call before the first surface goes in.
static func prepare(mesh: ArrayMesh) -> void:
	if mesh.get_blend_shape_count() > 0:
		return
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape(_SHAPE)


## arrays is the surface at this frame. It needs vertices and normals.
static func add(mesh: ArrayMesh, arrays: Array, next: PackedVector3Array, next_normals: PackedVector3Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var shape: Array = []
	shape.resize(Mesh.ARRAY_TANGENT + 1)
	var same := next.size() == points.size()
	shape[Mesh.ARRAY_VERTEX] = next if same else points
	shape[Mesh.ARRAY_NORMAL] = next_normals if same else arrays[Mesh.ARRAY_NORMAL]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [shape])


## 0 is this frame and 1 is the next.
static func slide(instance: MeshInstance3D, amount: float) -> void:
	if instance.get_blend_shape_count() > 0:
		instance.set_blend_shape_value(0, clampf(amount, 0.0, 1.0))
