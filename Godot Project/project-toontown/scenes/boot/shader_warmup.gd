extends Node

## Compatibility has no pipeline precompilation. The first time a shader is
## drawn, the driver compiles it and the frame hitch lands in the new area.
## Drawing each heavy shader once at startup, in a tiny viewport, pays that
## cost on the loading frames instead.

const _SPATIAL: PackedStringArray = [
	"res://scenes/toons/toon_body.gdshader",
	"res://scenes/toons/toon_face.gdshader",
	"res://scenes/toons/toon_body_ghost.gdshader",
	"res://scenes/toons/toon_face_ghost.gdshader",
	"res://scenes/toons/toon_body_virtual.gdshader",
	"res://scenes/toons/toon_face_virtual.gdshader",
	"res://scenes/toons/mat_spotlight.gdshader",
	"res://scenes/cogs/cog_shade.gdshader",
	"res://scenes/cogs/cog_laser.gdshader",
	"res://scenes/cogs/cog_blueprint.gdshader",
	"res://scenes/cogs/cog_blueprint_glow.gdshader",
	"res://scenes/cog_hq/crd_shield.gdshader",
	"res://scenes/cog_hq/crd_symbol.gdshader",
	"res://scenes/sky/cog_backdrop.gdshader",
	"res://scenes/playgrounds/hedge_card.gdshader",
	"res://scenes/playgrounds/hall_shadow.gdshader",
	"res://scenes/playgrounds/hall_decal.gdshader",
	"res://scenes/battle/prop_pose.gdshader",
	"res://scenes/cog_hq/train_clip.gdshader",
	"res://scenes/sky/town_night.gdshader",
	"res://scenes/sky/night_glow.gdshader",
	"res://scenes/sky/lamp_halo.gdshader",
	"res://scenes/sky/fireflies.gdshader",
	"res://assets/neighborhoods/toontown_central/sky_gradient.gdshader",
	"res://assets/neighborhoods/toontown_central/cloud_card.gdshader",
]

## The letters on the Bounty Boards. A font this fine takes about 10 ms for each letter the first
## time, so all of them are worked out on another thread while the game starts. The font is kept,
## since it forgets them once it is let go.
const _CHALK_FONT := "res://assets/toons/fonts/LilitaOne-Regular.ttf"
const _CHALK_LETTERS := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 !?.,:'-"

const _SKY: PackedStringArray = [
	"res://assets/neighborhoods/toontown_central/toontown_sky.gdshader",
	"res://scenes/sky/hood_sky.gdshader",
]

static var _font: Font
static var _writer: Thread

var _viewport: SubViewport
var _sky: WorldEnvironment
var _sky_index := 0
var _frames := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_learn_letters()
	_viewport = SubViewport.new()
	_viewport.name = "WarmupView"
	_viewport.size = Vector2i(16, 16)
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.own_world_3d = true
	add_child(_viewport)
	var camera := Camera3D.new()
	camera.current = true
	camera.position = Vector3(0.0, 0.0, 2.0)
	_viewport.add_child(camera)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var slot := 0
	for path in _SPATIAL:
		var shader := _shader(path)
		if shader == null:
			continue
		var material := ShaderMaterial.new()
		material.shader = shader
		var mesh := MeshInstance3D.new()
		mesh.mesh = quad
		mesh.material_override = material
		mesh.position = Vector3(float(slot % 4) * 0.02, float(slot) / 4.0 * 0.02, 0.0)
		_viewport.add_child(mesh)
		slot += 1
	for material: ShaderMaterial in preload("res://scenes/liquids/liquids.gd").samples():
		var liquid := MeshInstance3D.new()
		liquid.mesh = quad
		liquid.material_override = material
		liquid.position = Vector3(float(slot % 4) * 0.02, float(slot) / 4.0 * 0.02, 0.0)
		_viewport.add_child(liquid)
		slot += 1
	_warm_canvas(quad)
	_sky = WorldEnvironment.new()
	_sky.environment = Environment.new()
	_sky.environment.background_mode = Environment.BG_SKY
	_viewport.add_child(_sky)
	_show_sky()
	set_process(true)


func _exit_tree() -> void:
	if _writer != null:
		_writer.wait_to_finish()
		_writer = null


func _learn_letters() -> void:
	_font = load(_CHALK_FONT) as Font
	if _font == null or _font.get_rids().is_empty():
		return
	_writer = Thread.new()
	_writer.start(_write_letters.bind(_font.get_rids()[0]))


static func _write_letters(font: RID) -> void:
	var server := TextServerManager.get_primary_interface()
	for at: int in _CHALK_LETTERS.length():
		var letter := _CHALK_LETTERS.unicode_at(at)
		# The size does not matter for this font. One drawing of a letter does for all of them.
		server.font_render_range(font, Vector2i(32, 0), letter, letter)


## Whether anything can be written in chalk now without a stop.
static func letters_ready() -> bool:
	if _writer != null and not _writer.is_alive():
		_writer.wait_to_finish()
		_writer = null
	return _writer == null


func _shader(path: String) -> Shader:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Shader


func _warm_canvas(quad: QuadMesh) -> void:
	var tex := GradientTexture2D.new()
	tex.width = 4
	tex.height = 4
	var plain := StandardMaterial3D.new()
	plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plain.albedo_texture = tex
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.texture_repeat = true
	var cut := plain.duplicate() as StandardMaterial3D
	cut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	cut.alpha_scissor_threshold = 0.5
	var fade := plain.duplicate() as StandardMaterial3D
	fade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# The chalk on the Bounty Boards. It has to be set up just like the one in bounty_board.gd,
	# or it counts as another shader.
	var chalk := StandardMaterial3D.new()
	chalk.albedo_texture = tex
	chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chalk.blend_mode = BaseMaterial3D.BLEND_MODE_PREMULT_ALPHA
	chalk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var writing := ColorRect.new()
	writing.size = Vector2(2.0, 2.0)
	var dust := ShaderMaterial.new()
	dust.shader = _shader("res://scenes/quests/chalk.gdshader")
	dust.set_shader_parameter("grain", tex)
	writing.material = dust
	_viewport.add_child(writing)
	var lit := StandardMaterial3D.new()
	lit.albedo_texture = tex
	# The cloud of dust when a Toon gets a cheesy effect, set up as in cheesy_look.gd.
	var cloud := lit.duplicate() as StandardMaterial3D
	cloud.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cloud.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mats: Array[StandardMaterial3D] = [plain, cut, fade, chalk, lit, cloud]
	for material in mats:
		var mesh := MeshInstance3D.new()
		mesh.mesh = quad
		mesh.material_override = material
		_viewport.add_child(mesh)


func _show_sky() -> void:
	if _sky == null or _sky_index >= _SKY.size():
		return
	var shader := _shader(_SKY[_sky_index])
	if shader == null:
		return
	var material := ShaderMaterial.new()
	material.shader = shader
	var sky := Sky.new()
	sky.sky_material = material
	_sky.environment.sky = sky


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 2:
		_sky_index = 1
		_show_sky()
		return
	if _frames < 3:
		return
	if _viewport != null:
		_viewport.queue_free()
		_viewport = null
	_sky = null
	set_process(false)
