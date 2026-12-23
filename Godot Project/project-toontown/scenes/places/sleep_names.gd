extends RefCounted

## Sleep Street is a copy of Lullaby Lane, and its shops still had that
## street's names painted on their signs. This paints Sleep Street's own names
## over them. tools/sleep_street_names.py draws the picture they come from.

const _ROWS := "res://assets/neighborhoods/donalds_dreamland/streets/sleep_street_names.json"
const _PAINT := "res://assets/neighborhoods/donalds_dreamland/streets/sleep_street_names.png"


static func place(geom: Node3D) -> void:
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ROWS))
	var paint := load(_PAINT) as Texture2D
	if not rows is Dictionary or paint == null:
		return
	var ink: StandardMaterial3D = null
	for found in geom.find_children("tb*_toon_landmark_*", "Node3D", true, false):
		var block := String(found.name).get_slice("_", 0).trim_prefix("tb")
		if not (rows as Dictionary).has(block):
			continue
		var letters := _letters(found, found)
		if letters == null or letters.mesh == null or letters.mesh.get_surface_count() == 0:
			continue
		if ink == null:
			ink = _ink(letters.mesh.surface_get_material(0), paint)
		letters.mesh = _board((rows as Dictionary)[block] as Dictionary, letters.mesh.get_aabb().position.y, ink)


## The shop's own letters. A billboard on the roof has letters too, and those stay.
static func _letters(node: Node, shop: Node) -> MeshInstance3D:
	var low := String(node.name).to_lower()
	if node != shop and (low.contains("billboard") or low.contains("landmark")):
		return null
	if low.begins_with("baseline") and node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _letters(child, shop)
		if found != null:
			return found
	return null


static func _ink(old: Material, paint: Texture2D) -> StandardMaterial3D:
	var ink := StandardMaterial3D.new()
	if old is StandardMaterial3D:
		ink = old.duplicate() as StandardMaterial3D
	ink.resource_name = "sleep_street_names"
	ink.albedo_color = Color.WHITE
	ink.albedo_texture = paint
	ink.vertex_color_use_as_albedo = false
	return ink


## One card over the old letters. Right is local +X, up is +Z, and it faces -Y.
static func _board(row: Dictionary, depth: float, ink: Material) -> ArrayMesh:
	var rect: Array = row["rect"]
	var uv: Array = row["uv"]
	var left := float(rect[0])
	var low := float(rect[1])
	var right := left + float(rect[2])
	var high := low + float(rect[3])
	var u0 := float(uv[0])
	var v0 := float(uv[1])
	var u1 := u0 + float(uv[2])
	var v1 := v0 + float(uv[3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(left, depth, high), Vector3(right, depth, high), Vector3(right, depth, low), Vector3(left, depth, low),
	])
	var toward := Vector3(0.0, -1.0, 0.0)
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([toward, toward, toward, toward])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, ink)
	return mesh
