extends RefCounted

## Every small picture on a street, as the layers of one texture.
##
## A block has about twenty textures, and each used to be a draw call. With one
## layered texture the whole block is a single surface, and the vertices say
## which layer they use. Bigger pictures are stacked too, just as they are stored: one
## more texture for every size and format they come in.

const SIDE := 256
## A little of the opposite edge is kept while a picture is enlarged, so brick
## and siding still meet where they repeat.
const _LAP := 4
const _CLAMP := 1.0
const _SOLID := 2.0
const _DECODE := 4.0

const _CODE := "
shader_type spatial;
render_mode %s;
uniform sampler2DArray pictures : source_color, filter_linear_mipmap, repeat_enable;
varying flat vec2 pick;

void vertex() {
	pick = UV2;
	// Godot's own material skips this when it draws straight in sRGB.
	if (!OUTPUT_IS_SRGB && pick.y > 3.5) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92), lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	float kind = mod(floor(pick.y + 0.5), 4.0);
	vec2 at = mod(kind, 2.0) > 0.5 ? clamp(UV, vec2(0.002), vec2(0.998)) : UV;
	vec4 picture = texture(pictures, vec3(at, floor(pick.x + 0.5)));
	ALBEDO = picture.rgb * COLOR.rgb;
	%s
}
"
const _CUT := "if (kind < 1.5 && picture.a * COLOR.a < 0.5) { discard; }"
const _BLEND := "ALPHA = picture.a * COLOR.a;"

var _layers: Dictionary[Texture2D, int] = {}
var _waiting: Array[Texture2D] = []
var _images: Array[Image] = []
var _pictures: Texture2DArray
## The stack a bigger picture is in, by size and format. The small ones are in "".
var _stacks: Dictionary[Texture2D, String] = {}
var _stack_images: Dictionary[String, Array] = {}
var _stack_pictures: Dictionary[String, Texture2DArray] = {}
var _materials: Dictionary[String, ShaderMaterial] = {}


func ask(material: Material) -> void:
	var paint := material as StandardMaterial3D
	if paint == null or paint.albedo_texture == null or not _simple(paint) or _layers.has(paint.albedo_texture):
		return
	_layers[paint.albedo_texture] = 0
	_waiting.append(paint.albedo_texture)


## One picture per call. True while there are more.
func load_next() -> bool:
	if _images.is_empty():
		var blank := Image.create(SIDE, SIDE, true, Image.FORMAT_RGBA8)
		blank.fill(Color.WHITE)
		_images.append(blank)
	if not _waiting.is_empty():
		_take(_waiting.pop_front())
		return true
	for stack: String in _stack_images:
		var tall := Texture2DArray.new()
		tall.create_from_images(_stack_images[stack])
		_stack_pictures[stack] = tall
		_stack_images.erase(stack)
		return true
	if _pictures == null:
		_pictures = Texture2DArray.new()
		_pictures.create_from_images(_images)
		_images = []
	return false


func _take(picture: Texture2D) -> void:
	if _small(picture):
		_layers[picture] = _images.size()
		_images.append(_square(picture))
		return
	var image := picture.get_image()
	if image == null or not image.is_compressed():
		# It keeps its own material.
		_layers.erase(picture)
		return
	var stack := "%dx%d %d %d" % [image.get_width(), image.get_height(), image.get_format(), 1 if image.has_mipmaps() else 0]
	if not _stack_images.has(stack):
		_stack_images[stack] = []
	_layers[picture] = _stack_images[stack].size()
	_stacks[picture] = stack
	_stack_images[stack].append(image)


func has(material: Material) -> bool:
	var paint := material as StandardMaterial3D
	if paint == null or _pictures == null or not _simple(paint):
		return false
	return paint.albedo_texture == null or _layers.has(paint.albedo_texture)


## Which layer a vertex uses, and how.
func pick(paint: StandardMaterial3D) -> Vector2:
	var kind := 0.0 if paint.texture_repeat else _CLAMP
	if paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
		kind += _SOLID
	if paint.vertex_color_is_srgb:
		kind += _DECODE
	return Vector2(float(_layers.get(paint.albedo_texture, 0)), kind)


func sheet(paint: StandardMaterial3D) -> String:
	return "%s|%d|%d|%d|%d" % [_stacks.get(paint.albedo_texture, ""), paint.shading_mode, paint.cull_mode, paint.render_priority, 1 if paint.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA else 0]


func material_for(paint: StandardMaterial3D) -> ShaderMaterial:
	var key := sheet(paint)
	if _materials.has(key):
		return _materials[key]
	var modes := PackedStringArray(["blend_mix", "depth_draw_opaque"])
	modes.append("cull_disabled" if paint.cull_mode == BaseMaterial3D.CULL_DISABLED else "cull_back")
	if paint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		modes.append("unshaded")
	var shader := Shader.new()
	var see_through := paint.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	shader.code = _CODE % [", ".join(modes), _BLEND if see_through else _CUT]
	var made := ShaderMaterial.new()
	made.shader = shader
	made.render_priority = paint.render_priority
	made.set_shader_parameter("pictures", _stack_pictures.get(_stacks.get(paint.albedo_texture, ""), _pictures))
	# The windows light up at night, and night_lights.gd has to know which layers they are on.
	var rows := {}
	var stack: String = _stacks.get(paint.albedo_texture, "")
	for picture: Texture2D in _layers:
		if _stacks.get(picture, "") == stack:
			rows[_layers[picture]] = picture.resource_path.get_file()
	made.set_meta("night_rows", rows)
	_materials[key] = made
	return made


static func _simple(paint: StandardMaterial3D) -> bool:
	if paint.next_pass != null or paint.emission_enabled or paint.uv1_scale != Vector3.ONE or paint.uv1_offset != Vector3.ZERO:
		return false
	if paint.shading_mode == BaseMaterial3D.SHADING_MODE_PER_VERTEX or paint.cull_mode == BaseMaterial3D.CULL_FRONT:
		return false
	if paint.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or paint.metallic > 0.0 or paint.roughness < 0.99:
		return false
	if not paint.transparency in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR]:
		return false
	return true


static func _small(picture: Texture2D) -> bool:
	return picture.get_width() <= SIDE and picture.get_height() <= SIDE


static func _square(picture: Texture2D) -> Image:
	var image := picture.get_image()
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	var wide := image.get_width()
	var tall := image.get_height()
	if wide != SIDE or tall != SIDE:
		var lapped := Image.create(wide + _LAP * 2, tall + _LAP * 2, false, Image.FORMAT_RGBA8)
		for x: int in range(-1, 2):
			for y: int in range(-1, 2):
				lapped.blit_rect(image, Rect2i(0, 0, wide, tall), Vector2i(_LAP + x * wide, _LAP + y * tall))
		var grow_x := SIDE / float(wide)
		var grow_y := SIDE / float(tall)
		lapped.resize(roundi(lapped.get_width() * grow_x), roundi(lapped.get_height() * grow_y), Image.INTERPOLATE_BILINEAR)
		image = lapped.get_region(Rect2i(roundi(_LAP * grow_x), roundi(_LAP * grow_y), SIDE, SIDE))
	image.generate_mipmaps()
	return image
