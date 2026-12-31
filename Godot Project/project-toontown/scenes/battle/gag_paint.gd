extends RefCounted

## The repainted gags in assets/battle/gags. tools/gags makes them. Each keeps the
## joints of the model it replaces, so the clips in assets/battle/props still move it.

const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _GAGS := "res://assets/battle/gags/"
const _PAINT := preload("res://scenes/battle/gag_paint.gdshader")
const _GLOW := preload("res://scenes/battle/gag_glow.gdshader")
const _SOFT := preload("res://scenes/battle/gag_soft.gdshader")
const _GLASS := preload("res://scenes/battle/gag_glass.gdshader")
const _WATER := preload("res://scenes/battle/gag_water.gdshader")
## The skin that bends, and the part of the model it hangs from.
const _BENDS := {
	"banana": "banana-peel",
	"feather": "feather", "fishing-pole": "fishing-pole", "firehose": "firehose",
	"1dollar": "1dollar", "5dollar": "1dollar", "10dollar": "1dollar",
}

static var _paints: Dictionary[String, ShaderMaterial] = {}
static var _skins: Dictionary[String, Dictionary] = {}


## The two big pictures the gags and Cog props are painted from.
static func picture_files() -> PackedStringArray:
	var found := PackedStringArray()
	for kind: String in ["picture", "print"]:
		if not _paints.has(kind):
			found.append(_GAGS + ("pictures.png" if kind == "picture" else "cog_pictures.png"))
	return found


## Reads a gag in the background. False when it has no new model.
static func ask(gag_name: String) -> bool:
	var path := _GAGS + gag_name + ".glb"
	if not ResourceLoader.exists(path):
		return false
	_AHEAD.ask(path)
	return true


## A gag ready to use, or null when it has no new model.
static func make(gag_name: String) -> Node3D:
	var path := _GAGS + gag_name + ".glb"
	if not ResourceLoader.exists(path):
		return null
	var packed := _AHEAD.take(path) as PackedScene
	if packed == null:
		return null
	var model := packed.instantiate() as Node3D
	if model == null:
		return null
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for surface: int in part.mesh.get_surface_count():
			var bare := part.mesh.surface_get_material(surface)
			part.set_surface_override_material(surface, paint(bare.resource_name if bare != null else "paint"))
	if _BENDS.has(gag_name):
		_hang_skin(model, gag_name)
	return model


static func paint(kind: String) -> ShaderMaterial:
	if _paints.has(kind):
		return _paints[kind]
	var made := ShaderMaterial.new()
	match kind:
		"glow":
			made.shader = _GLOW
		"soft":
			made.shader = _SOFT
			made.render_priority = -1
		"glass":
			made.shader = _GLASS
			made.render_priority = 1
		"water":
			made.shader = _WATER
		"picture":
			made.shader = _PAINT
			made.set_shader_parameter("use_picture", 1.0)
			made.set_shader_parameter("picture", _AHEAD.take(_GAGS + "pictures.png"))
		"print":
			made.shader = _PAINT
			made.set_shader_parameter("use_picture", 1.0)
			made.set_shader_parameter("picture", _AHEAD.take(_GAGS + "cog_pictures.png"))
		_:
			made.shader = _PAINT
	_paints[kind] = made
	return made


## Colors the plain painted parts, such as a splat. Printed parts keep their own colors.
static func tint(model: Node, color: Color) -> void:
	var made: ShaderMaterial = null
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for surface: int in part.mesh.get_surface_count():
			if part.get_surface_override_material(surface) != paint("paint"):
				continue
			if made == null:
				made = paint("paint").duplicate() as ShaderMaterial
				made.set_shader_parameter("tint", Color(color, 1.0))
			part.set_surface_override_material(surface, made)


## Bends the gag to this far into its clip, in frames.
static func pose(prop: Node, frame: float) -> void:
	var skin := prop.find_child("BendingSkin", true, false) as MeshInstance3D
	if skin != null:
		(skin.material_override as ShaderMaterial).set_shader_parameter("bend_frame", frame)


static func _hang_skin(model: Node3D, gag_name: String) -> void:
	var data := _skin(gag_name)
	var host := model.find_child(_BENDS[gag_name], true, false) as Node3D
	if data.is_empty() or host == null:
		return
	var skin := MeshInstance3D.new()
	skin.name = "BendingSkin"
	skin.mesh = data["mesh"]
	var look := (data["paint"] as ShaderMaterial).duplicate() as ShaderMaterial
	skin.material_override = look
	host.add_child(skin)


static func _skin(gag_name: String) -> Dictionary:
	if _skins.has(gag_name):
		return _skins[gag_name]
	_skins[gag_name] = {}
	var bytes := FileAccess.get_file_as_bytes(_GAGS + gag_name + ".dat")
	if bytes.size() < 24 or bytes.slice(0, 4).get_string_from_ascii() != "GBND":
		return {}
	var frames := bytes.decode_u32(4)
	var count := bytes.decode_u32(8)
	var corners := bytes.decode_u32(12)
	var printed := bytes.decode_u32(16) != 0
	var raw := bytes.slice(24).decompress(bytes.decode_u32(20), FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != int(bytes.decode_u32(20)):
		return {}
	var at := corners * 4
	var indices := raw.slice(0, at).to_int32_array()
	# The model is written the glTF way round. Godot winds its triangles the other way.
	for index: int in range(0, corners, 3):
		var second := indices[index + 1]
		indices[index + 1] = indices[index + 2]
		indices[index + 2] = second
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var spots := PackedVector2Array()
	var points := PackedVector3Array()
	colors.resize(count)
	uvs.resize(count)
	spots.resize(count)
	points.resize(count)
	var uv_at := at + count * 4
	var box_at := uv_at + count * 8
	var point_at := box_at + 24
	var normal_at := point_at + frames * count * 12
	for index: int in count:
		var paint_at := at + index * 4
		colors[index] = Color8(raw[paint_at], raw[paint_at + 1], raw[paint_at + 2], raw[paint_at + 3])
		uvs[index] = Vector2(raw.decode_float(uv_at + index * 8), raw.decode_float(uv_at + index * 8 + 4))
		spots[index] = Vector2(index, 0.0)
		var from := point_at + index * 12
		points[index] = Vector3(raw.decode_float(from), raw.decode_float(from + 4), raw.decode_float(from + 8))
	var normals := PackedVector3Array()
	normals.resize(count)
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = spots
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var low := Vector3(raw.decode_float(box_at), raw.decode_float(box_at + 4), raw.decode_float(box_at + 8))
	var high := Vector3(raw.decode_float(box_at + 12), raw.decode_float(box_at + 16), raw.decode_float(box_at + 20))
	mesh.custom_aabb = AABB(low, high - low)
	var look := paint("picture" if printed else "paint").duplicate() as ShaderMaterial
	look.set_shader_parameter("bends", 1.0)
	look.set_shader_parameter("bend_points", ImageTexture.create_from_image(Image.create_from_data(count, frames, false, Image.FORMAT_RGBF, raw.slice(point_at, normal_at))))
	look.set_shader_parameter("bend_normals", ImageTexture.create_from_image(Image.create_from_data(count, frames, false, Image.FORMAT_RGB8, raw.slice(normal_at, normal_at + frames * count * 3))))
	_skins[gag_name] = {"mesh": mesh, "paint": look}
	return _skins[gag_name]
