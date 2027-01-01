extends Node3D

## Tells everybody that a hit went right through a phase of a v2.0 or v3.0, or through everything
## it had left. A star bursts open over the Cog with the words on it. street_fights.gd decides
## which hit gets one, and writes it on the beat as "tell".

const SKIP := "skip"
const KNOCKOUT := "knockout"
const _LASTS := 1.9
const _LOOKS := {
	SKIP: {"words": "PHASE\nSKIPPED!", "ink": Color(1.0, 1.0, 1.0), "star": Color(0.1, 0.62, 1.0), "size": 2.1, "share": 0.19},
	KNOCKOUT: {"words": "TOTAL\nKNOCKOUT!", "ink": Color(1.0, 0.9, 0.2), "star": Color(0.95, 0.2, 0.1), "size": 2.7, "share": 0.24},
}
const _STAR := "
shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled;
uniform vec3 paint : source_color = vec3(1.0);
uniform float turn = 0.0;
uniform float fade = 1.0;
void vertex() {
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float big = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * face * mat4(vec4(big, 0.0, 0.0, 0.0), vec4(0.0, big, 0.0, 0.0), vec4(0.0, 0.0, big, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 at = (UV - 0.5) * vec2(2.0, 2.1);
	float round = atan(at.y, at.x) + turn;
	float edge = 0.72 + 0.24 * abs(fract(round * 12.0 / 6.28319) * 2.0 - 1.0);
	float far = length(at);
	if (far > edge) { discard; }
	vec3 inside = mix(min(paint * 1.25 + 0.12, vec3(1.0)), paint, smoothstep(0.0, 0.75, far));
	ALBEDO = far > edge - 0.07 ? vec3(0.1, 0.03, 0.12) : inside;
	ALPHA = fade;
}
"
## Over everything, and behind what is in front of it.
static var _shaders: Array[Shader] = []
var _age := 0.0
var _wait := 0.0
## The Cog it belongs to, how far over its feet it is, and where that was last.
var _host: Node3D
var _over := 0.0
var _home := Vector3.ZERO
## For somebody who watches from the street it is a thing that hangs over the Cog, as big as it is
## and behind what is in front of it. In the battle it takes _share of the screen's height.
var _watching := false
var _share := 0.0
var _size := 1.0
var _star: MeshInstance3D
var _words: Label3D


static func over(host: Node3D, height: float, tell: String, wait: float, watching: bool) -> void:
	if not _LOOKS.has(tell) or not host.is_inside_tree():
		return
	var shown := new()
	# Not on the Cog itself, which is gone or a new one before this is over.
	host.get_parent().add_child(shown)
	shown._host = host
	shown._over = height + 1.2
	shown._watching = watching
	shown._home = host.global_position + Vector3.UP * shown._over
	shown.global_position = shown._home
	shown._begin(_LOOKS[tell], wait)


func _begin(look: Dictionary, wait: float) -> void:
	_wait = wait
	_share = float(look["share"])
	_size = float(look["size"])
	visible = false
	if _shaders.is_empty():
		for code: String in [_STAR, _STAR.replace("depth_test_disabled, ", "")]:
			var made := Shader.new()
			made.code = code
			_shaders.append(made)
	_star = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(1.65, 1.0) * float(look["size"])
	var paint := ShaderMaterial.new()
	paint.shader = _shaders[1 if _watching else 0]
	paint.set_shader_parameter("paint", look["star"])
	paint.render_priority = 20
	_star.mesh = card
	_star.material_override = paint
	_star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_star.custom_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
	add_child(_star)
	_words = Label3D.new()
	_words.text = String(look["words"])
	_words.font = ToonGui.sign_font()
	_words.font_size = 72
	_words.outline_size = 22
	_words.outline_modulate = Color(0.1, 0.03, 0.12)
	_words.modulate = look["ink"]
	_words.pixel_size = 0.0031 * _size * (0.8 if _size > 2.4 else 0.85)
	_words.line_spacing = -14.0
	_words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_words.no_depth_test = not _watching
	_words.render_priority = 22
	_words.outline_render_priority = 21
	add_child(_words)


## The camera can be so close that there is no room over the Cog's head, and as it cuts from one
## shot to the next this stays whole on the screen and just as big. Gives the size to draw it at.
func _hold_in_view() -> float:
	# The Cog is pushed back or walks, and the star goes along until the Cog is gone.
	if is_instance_valid(_host) and _host.is_inside_tree():
		_home = _host.global_position + Vector3.UP * _over
		# The Cog's name would be drawn over the words, so it waits until this is gone.
		_host.set_meta("starred", Engine.get_process_frames())
	global_position = _home
	if _watching:
		return 1.0
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(_home):
		return 1.0
	var screen := get_viewport().get_visible_rect().size
	var half := screen.y * _share * 0.5
	var at := camera.unproject_position(_home)
	# A star is much wider than it is high, and the clock and the chat button sit in the corners.
	at.x = clampf(at.x, minf(half * 1.65 + screen.x * 0.08, screen.x * 0.5), maxf(screen.x * 0.92 - half * 1.65, screen.x * 0.5))
	at.y = clampf(at.y, half + screen.y * 0.03, screen.y * 0.6)
	var deep := maxf(-(camera.global_transform.affine_inverse() * _home).z, 1.0)
	global_position = camera.project_position(at, deep)
	var high := camera.project_position(Vector2(at.x, at.y - half), deep).distance_to(camera.project_position(Vector2(at.x, at.y + half), deep))
	return high / _size


func _process(delta: float) -> void:
	_age += delta
	var into := _age - _wait
	if into < 0.0:
		return
	if into >= _LASTS:
		queue_free()
		return
	visible = true
	# It pops out, wobbles a little and holds still to be read.
	var grown := maxf(1.0 - exp(-into * 8.0) * cos(into * 14.0), 0.02)
	scale = Vector3.ONE * grown * _hold_in_view()
	var fade := 1.0 - smoothstep(_LASTS - 0.25, _LASTS, into)
	var paint := _star.material_override as ShaderMaterial
	paint.set_shader_parameter("turn", into * 0.5)
	paint.set_shader_parameter("fade", fade)
	_words.modulate.a = fade
	_words.outline_modulate.a = fade
