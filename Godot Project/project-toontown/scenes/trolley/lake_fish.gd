extends MeshInstance3D

## One of Treasure Dive's six fish, playing its own swim clip. tools/export_lake_fish.py
## bakes the moving mesh. The pictures are the ones its model already wears.

const _CLIP := "res://assets/minigames/%s.dat"
const _PICTURE := "res://assets/minigames/%s_%d.png"
## The fish that wear a picture they share with others.
const _SHARED: Dictionary[String, String] = {
	"balloonfish_1": "balloonfish_1",
	"bearacuda_1": "balloonfish_1",
	"nurseshark_2": "balloonfish_1",
	"pbjfish_2": "balloonfish_1",
	"pianotuna_0": "balloonfish_1",
	"clownfish_2": "clownfish_2",
}
const _FPS := 24.0

## Every fish of one kind shares one set of frames.
static var _shoals: Dictionary[String, Array] = {}

var kind := ""
var _frames: Array[ArrayMesh] = []
var _time := 0.0
var _rate := 1.0
var _from := 0
var _to := 0
var _loops := true


func _ready() -> void:
	ready_kind(kind)
	_frames.assign(_shoals.get(kind, []))
	loop_all()


## Plays the whole clip round and round.
func loop_all() -> void:
	loop(0, _frames.size() - 1)


func loop(from: int, to: int) -> void:
	_play(from, to, 1.0, true)


## Plays once and holds the last frame.
func play(from: int, to: int, rate: float) -> void:
	_play(from, to, rate, false)


func _play(from: int, to: int, rate: float, again: bool) -> void:
	_from = clampi(from, 0, maxi(_frames.size() - 1, 0))
	_to = clampi(to, _from, maxi(_frames.size() - 1, 0))
	_rate = rate
	_loops = again
	_time = 0.0
	_process(0.0)


func _process(delta: float) -> void:
	if _frames.is_empty():
		return
	_time += delta * _rate
	var step := int(_time * _FPS)
	var count := _to - _from + 1
	mesh = _frames[_from + (step % count if _loops else mini(step, count - 1))]


static func _picture(name: String, number: int) -> String:
	var key := "%s_%d" % [name, number]
	if _SHARED.has(key):
		return "res://assets/minigames/hd/%s.png" % _SHARED[key]
	return _PICTURE % [name, number]


## Reads a kind before it is needed, so nothing stutters when the first one swims in.
static func ready_kind(name: String) -> void:
	if _shoals.has(name):
		return
	var made: Array[ArrayMesh] = []
	_shoals[name] = made
	var packed := FileAccess.get_file_as_bytes(_CLIP % name)
	if packed.size() < 5:
		push_warning("A lake fish's clip is missing: %s" % name)
		return
	var data := packed.slice(4).decompress(packed.decode_u32(0), FileAccess.COMPRESSION_GZIP)
	var surfaces := data.decode_u32(0)
	var count := data.decode_u32(4)
	var at := 8
	var skins: Array[StandardMaterial3D] = []
	var uvs: Array[PackedVector2Array] = []
	var tints: Array[PackedColorArray] = []
	for _surface in surfaces:
		var corners := data.decode_u32(at + 24)
		var picture := data.decode_s32(at)
		var skin := StandardMaterial3D.new()
		if picture >= 0:
			skin.albedo_texture = load(_picture(name, picture)) as Texture2D
		skin.albedo_color = Color(data.decode_float(at + 8), data.decode_float(at + 12), data.decode_float(at + 16), data.decode_float(at + 20))
		skin.transparency = [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA][data.decode_s32(at + 4)]
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		skin.vertex_color_use_as_albedo = true
		skin.vertex_color_is_srgb = true
		skins.append(skin)
		at += 28
		uvs.append(data.slice(at, at + corners * 8).to_vector2_array())
		at += corners * 8
		tints.append(data.slice(at, at + corners * 16).to_color_array())
		at += corners * 16
	for _frame in count:
		var built := ArrayMesh.new()
		for surface in surfaces:
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			var bytes := uvs[surface].size() * 12
			arrays[Mesh.ARRAY_VERTEX] = data.slice(at, at + bytes).to_vector3_array()
			at += bytes
			arrays[Mesh.ARRAY_TEX_UV] = uvs[surface]
			arrays[Mesh.ARRAY_COLOR] = tints[surface]
			built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			built.surface_set_material(surface, skins[surface])
		made.append(built)
