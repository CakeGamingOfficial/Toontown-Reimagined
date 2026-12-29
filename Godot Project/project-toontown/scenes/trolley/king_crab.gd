extends MeshInstance3D

## The King Crab of Treasure Dive, playing its swim loop. tools/export_king_crab.py
## bakes the moving mesh. The pictures are the ones the fishing crab already wears.

const _CLIP := "res://assets/minigames/kingcrab.dat"
const _PICTURE := "res://assets/props/fish/genus_18_%d.png"
const _FPS := 12.0

## Every crab in the lake shares one set of frames.
static var _frames: Array[ArrayMesh] = []

var _time := 0.0


func _ready() -> void:
	if _frames.is_empty():
		_read()
	if not _frames.is_empty():
		mesh = _frames[0]


func _process(delta: float) -> void:
	if _frames.is_empty():
		return
	_time += delta
	mesh = _frames[int(_time * _FPS) % _frames.size()]


func _read() -> void:
	var file := FileAccess.open(_CLIP, FileAccess.READ)
	if file == null:
		push_warning("The King Crab's clip is missing: %s" % _CLIP)
		return
	var surfaces := file.get_32()
	var count := file.get_32()
	var skins: Array[StandardMaterial3D] = []
	var uvs: Array[PackedVector2Array] = []
	for _surface in surfaces:
		var skin := StandardMaterial3D.new()
		skin.albedo_texture = load(_PICTURE % file.get_32()) as Texture2D
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		skins.append(skin)
		uvs.append(file.get_buffer(file.get_32() * 8).to_vector2_array())
	for _frame in count:
		var built := ArrayMesh.new()
		for surface in surfaces:
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(uvs[surface].size() * 12).to_vector3_array()
			arrays[Mesh.ARRAY_TEX_UV] = uvs[surface]
			built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			built.surface_set_material(surface, skins[surface])
		_frames.append(built)
