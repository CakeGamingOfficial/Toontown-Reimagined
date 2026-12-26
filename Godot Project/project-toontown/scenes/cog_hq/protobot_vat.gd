extends Node3D

## The vat under the C.R.D.'s trapdoor: green, glowing, and probably acid. It
## only shows while the trapdoor is open.

## How far below the floor the acid sits. The boss sinks from here.
const LEVEL := -6.0
const _WIDE := Vector2(26.0, 18.0)
const _BUBBLES := 22
const _DOT := preload("res://assets/battle/particles/soft-dot.png")
const _NOISE := "
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float cloud(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 1.7) * 0.15; }
"
## The liquid. ring is how long ago something hit it, froth how much is sinking.
const _LIQUID := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float ring = 99.0;
uniform float froth = 0.0;
varying vec2 spot;
" + _NOISE + "
float height(vec2 p) {
	vec2 bend = vec2(cloud(p * 0.22 + TIME * 0.11), cloud(p * 0.22 + 9.0 - TIME * 0.09)) * 5.0;
	float swell = cloud(p * 0.28 + bend * 0.45 + vec2(TIME * 0.05, 0.0));
	float away = length(p * vec2(0.8, 1.1));
	float wave = sin(away * 1.7 - ring * 9.0) * exp(-abs(away - ring * 7.0) * 0.28) * exp(-ring * 0.9);
	return swell * 1.5 + wave * 1.1;
}
void vertex() {
	spot = VERTEX.xz;
	VERTEX.y += height(spot) * 0.6 - 0.45;
}
void fragment() {
	float h = height(spot);
	vec2 slope = vec2(height(spot + vec2(0.12, 0.0)) - h, height(spot + vec2(0.0, 0.12)) - h) / 0.12;
	vec3 up = normalize(vec3(-slope.x * 1.6, 1.0, -slope.y * 1.6));
	vec3 look = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float thick = smoothstep(0.35, 1.25, h);
	vec3 color = mix(vec3(0.13, 0.5, 0.05), vec3(0.4, 0.88, 0.1), thick);
	color = mix(color, vec3(0.74, 1.0, 0.24), smoothstep(0.95, 1.45, h) * 0.85);
	color += vec3(0.25, 0.4, 0.02) * pow(1.0 - clamp(dot(up, look), 0.0, 1.0), 2.0);
	float shine = pow(max(dot(reflect(-look, up), normalize(vec3(-0.35, 0.8, -0.5))), 0.0), 38.0);
	color = mix(color, vec3(0.97, 1.0, 0.86), clamp(shine * 1.3, 0.0, 1.0));
	float edge = min(13.0 - abs(spot.x), 9.0 - abs(spot.y));
	float fine = noise(spot * 3.1 + TIME * 0.35) * 0.6 + noise(spot * 6.7 - TIME * 0.5) * 0.4;
	float round_it = length(spot * vec2(0.75, 1.15)) - 4.2;
	float foam = smoothstep(0.95, 0.15, edge + fine * 0.9 - 0.35);
	foam = max(foam, froth * smoothstep(2.6, 0.4, abs(round_it) + fine * 2.2));
	color = mix(color, mix(vec3(0.66, 0.95, 0.35), vec3(0.93, 1.0, 0.75), fine), smoothstep(0.42, 0.62, foam * (0.55 + fine * 0.8)));
	ALBEDO = pow(clamp(color, 0.0, 1.0), vec3(2.2));
}"
## Goo that has left the vat: dark underneath, lit on top, one wet highlight.
const _GOO := "shader_type spatial;
render_mode unshaded;
void fragment() {
	float top = NORMAL.y * 0.5 + 0.5;
	vec3 color = mix(vec3(0.3, 0.75, 0.08), vec3(0.68, 1.0, 0.25), smoothstep(0.1, 0.8, top));
	color = mix(color, vec3(0.8, 1.0, 0.4), pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), 3.0) * 0.7);
	color = mix(color, vec3(1.0), smoothstep(0.93, 0.97, dot(NORMAL, normalize(vec3(-0.45, 0.6, 0.66)))));
	ALBEDO = pow(color, vec3(2.2));
}"
## A bubble: nearly clear in the middle, bright round the rim.
const _FILM := "shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float glint = smoothstep(0.92, 0.96, dot(NORMAL, normalize(vec3(-0.45, 0.6, 0.66))));
	ALBEDO = pow(mix(vec3(0.45, 0.95, 0.15), vec3(0.93, 1.0, 0.7), max(rim, glint)), vec3(2.2));
	ALPHA = clamp(0.28 + rim * 0.7 + glint, 0.0, 1.0);
}"
## The sheet of goo thrown up round whatever just went in. life runs 0 to 1.
const _CROWN := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float life = 1.0;
uniform float tall = 8.0;
varying float up;
varying float round_it;
" + _NOISE + "
void vertex() {
	up = 1.0 - UV.y * 2.0; // The side of a cylinder only uses half the picture.
	round_it = UV.x;
	float a = UV.x * 6.28318;
	float spike = 0.62 + 0.2 * sin(a * 7.0 + sin(a * 3.0) * 1.3) + 0.12 * sin(a * 17.0 + 1.0) + 0.1 * sin(a * 2.0);
	float rise = sin(clamp(life, 0.0, 1.0) * 3.14159);
	float wide = mix(0.75, 1.35, life) + up * up * 0.35;
	VERTEX = vec3(sin(a) * 6.2 * wide, up * tall * spike * rise - 0.4, cos(a) * 4.6 * wide);
}
void fragment() {
	float a = round_it * 6.28318;
	vec2 ring = vec2(sin(a), cos(a));
	float strand = cloud(ring * 9.0 + vec2(0.0, up * 1.6 - life * 1.5));
	float gap = strand - (up * up * 0.55 + life * life * 0.75 - 0.12);
	if (life >= 1.0 || gap < 0.0) { discard; }
	vec3 color = mix(vec3(0.28, 0.76, 0.08), vec3(0.62, 0.98, 0.2), smoothstep(0.25, 0.7, strand + up * 0.25));
	color = mix(color, vec3(0.9, 1.0, 0.65), smoothstep(0.07, 0.02, gap));
	ALBEDO = pow(color, vec3(2.2));
}"
const _GLOW := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
void fragment() {
	float low = pow(UV.y, 2.2);
	ALBEDO = vec3(0.12, 0.5, 0.03) * low * (0.85 + 0.15 * sin(TIME * 2.3 + UV.x * 5.0 + sin(TIME * 1.1 + UV.x * 11.0)));
}"

var _age := 0.0
var _ring := 99.0
var _froth := 0.0
var _froth_to := 0.0
var _crown_life := 1.0
var _bubbles: Array[MeshInstance3D] = []
var _liquid: ShaderMaterial
var _crown: ShaderMaterial
var _splash: CPUParticles3D
var _spray: CPUParticles3D
var _fizz: CPUParticles3D


func _ready() -> void:
	var top := PlaneMesh.new()
	top.size = _WIDE
	top.subdivide_width = 52
	top.subdivide_depth = 36
	_liquid = _paint(_LIQUID)
	_show(top, _liquid, Vector3(0, LEVEL, 0))
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(0, LEVEL * 0.5, side * 8.95), 0.0, _WIDE.x)
		_wall(Vector3(side * 12.4, LEVEL * 0.5, 0), PI * 0.5, _WIDE.y)
	var tube := CylinderMesh.new()
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 88
	tube.rings = 8
	_crown = _paint(_CROWN)
	var sheet := _show(tube, _crown, Vector3(0, LEVEL, 0))
	sheet.custom_aabb = AABB(Vector3(-13, -2, -13), Vector3(26, 20, 26))
	var film := _paint(_FILM)
	for index: int in _BUBBLES:
		_bubbles.append(_show(_ball(1.0, 2.0, 20), film, Vector3.ZERO))
	_splash = _drops(230, 1.6, 0.9, 32.0)
	_splash.one_shot = true
	_splash.emission_box_extents = Vector3(5.0, 0.2, 3.5)
	_spray = _mist(60, 1.1)
	_spray.emitting = false
	_spray.one_shot = true
	_spray.explosiveness = 0.9
	_spray.emission_box_extents = Vector3(5.0, 0.3, 3.5)
	_spray.gravity = Vector3(0, -16, 0)
	_spray.spread = 38.0
	_spray.scale_amount_min = 1.5
	_spray.scale_amount_max = 4.0
	_fizz = _drops(34, 0.7, 0.0, 30.0)
	_fizz.initial_velocity_min = 4.0
	_fizz.initial_velocity_max = 9.0
	_fizz.scale_amount_min = 0.12
	_fizz.scale_amount_max = 0.34
	_fizz.emission_box_extents = Vector3(4.5, 0.2, 3.0)
	_make_fumes()
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.45, 1.0, 0.2)
	lamp.light_energy = 3.0
	lamp.omni_range = 17.0
	lamp.position.y = LEVEL + 2.0
	add_child(lamp)
	visible = false


## Throws goo up out of the pit. The bench makes a small one, the boss a big one.
func splash(big: bool) -> void:
	_splash.initial_velocity_min = 13.0 if big else 7.0
	_splash.initial_velocity_max = 31.0 if big else 17.0
	_splash.scale_amount_min = 0.12
	_splash.scale_amount_max = 0.75 if big else 0.45
	_splash.restart()
	_spray.initial_velocity_min = 6.0 if big else 3.0
	_spray.initial_velocity_max = 19.0 if big else 10.0
	_spray.restart()
	_ring = 0.0
	_crown_life = 0.0
	_crown.set_shader_parameter("tall", 11.0 if big else 6.0)


## Froths up round whatever is sinking.
func fizz(on: bool) -> void:
	_fizz.emitting = on
	_froth_to = 1.0 if on else 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_ring += delta
	_froth = move_toward(_froth, _froth_to, delta * 1.6)
	_crown_life = minf(1.0, _crown_life + delta / 0.85)
	_liquid.set_shader_parameter("ring", _ring)
	_liquid.set_shader_parameter("froth", _froth)
	_crown.set_shader_parameter("life", _crown_life)
	for index: int in _bubbles.size():
		var turn := _age * (0.32 + 0.06 * float(index % 5)) + float(index) * 0.37
		var life := fposmod(turn, 1.0)
		var seat := float(index) * 7.13 + floorf(turn) * 3.71
		var full := 0.35 + 0.9 * pow(absf(sin(seat * 2.3)), 2.0)
		# Swells up slowly, wobbles, then pops wide and is gone.
		var size := full * smoothstep(0.0, 0.8, life)
		var pop := smoothstep(0.95, 1.0, life)
		var wobble := sin(_age * 7.0 + seat) * 0.05
		_bubbles[index].visible = life < 0.985
		_bubbles[index].position = Vector3(sin(seat) * 11.0, LEVEL + size * 0.15, sin(seat * 1.7 + 1.0) * 7.3)
		_bubbles[index].scale = Vector3(1.0 + wobble + pop * 0.5, 1.0 - wobble - pop * 0.7, 1.0 + wobble + pop * 0.5) * maxf(size, 0.01)


func _make_fumes() -> void:
	var fumes := _mist(34, 3.4)
	fumes.preprocess = 3.0
	fumes.position.y = LEVEL + 0.6
	fumes.emission_box_extents = Vector3(11.0, 0.2, 7.0)
	fumes.spread = 14.0
	fumes.initial_velocity_min = 1.8
	fumes.initial_velocity_max = 3.8
	fumes.scale_amount_min = 3.0
	fumes.scale_amount_max = 6.5


## Soft green cloud, for the fumes and the spray in a splash.
func _mist(amount: int, life: float) -> CPUParticles3D:
	var mist := CPUParticles3D.new()
	mist.amount = amount
	mist.lifetime = life
	mist.position.y = LEVEL
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.direction = Vector3.UP
	mist.gravity = Vector3.ZERO
	var fade := Gradient.new()
	fade.set_color(0, Color(0.6, 1.0, 0.3, 0.0))
	fade.set_color(1, Color(0.6, 1.0, 0.4, 0.0))
	fade.add_point(0.3, Color(0.6, 1.0, 0.3, 0.2))
	mist.color_ramp = fade
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = _DOT
	var quad := QuadMesh.new()
	quad.material = paint
	mist.mesh = quad
	add_child(mist)
	return mist


func _drops(amount: int, life: float, burst: float, spread: float) -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	drops.emitting = false
	drops.amount = amount
	drops.lifetime = life
	drops.explosiveness = burst
	drops.position.y = LEVEL
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.direction = Vector3.UP
	drops.spread = spread
	drops.gravity = Vector3(0, -30, 0)
	# Each drop stretches out along the way it flies.
	drops.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	var ball := _ball(0.62, 1.7, 10)
	ball.material = _paint(_GOO)
	drops.mesh = ball
	add_child(drops)
	return drops


## Light thrown up a side of the pit, brightest at the acid.
func _wall(at: Vector3, turn: float, wide: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, -LEVEL)
	var glow := _show(quad, _paint(_GLOW), at)
	glow.rotation.y = turn


func _ball(radius: float, tall: float, sides: int) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = tall
	ball.radial_segments = sides
	ball.rings = maxi(4, sides >> 1)
	return ball


func _show(mesh: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = paint
	piece.position = at
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func _paint(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var paint := ShaderMaterial.new()
	paint.shader = shader
	return paint
