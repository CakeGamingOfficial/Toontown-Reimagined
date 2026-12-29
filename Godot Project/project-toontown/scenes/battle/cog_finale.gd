extends Node3D

## Everything around a Cog as it is defeated, on top of the original's dance: sparks and steam
## while it winds up, whirl lines as it spins, a cartoon burst with smoke and flying memos,
## its shoes left smoking, and one last gear that spins down like a coin. The movie hands over
## its own clock, so this always keeps time with the Cog and the sounds.

const _SCRAPS := preload("res://scenes/battle/cog_scraps.gd")
## The original's kapow.
const BOOM := 5.4
const _SPIN_FROM := 2.1
const _SPIN_TO := 5.2
const _STAR_FOR := 0.42
const _COIN_DOWN := 6.45
const _COIN_FLAT := 7.75
const _END := 8.2
const _MOST := 90
const _STEAM := Color(0.93, 0.94, 0.97)
const _SMOKE := Color(0.62, 0.6, 0.64)
const _FIRE := Color(1.0, 0.56, 0.12)
const _FLASH := Color(1.0, 0.93, 0.5)
## Smoke is drawn like the clouds in the cartoons: a light top and a flat shaded belly.
const _PUFF := "
shader_type spatial;
render_mode unshaded;
void fragment() {
	float up = NORMAL.y * 0.75 + NORMAL.z * 0.35 - NORMAL.x * 0.25;
	ALBEDO = COLOR.rgb * mix(0.66, 1.0, smoothstep(-0.05, 0.12, up));
}
"
const _PLAIN := "
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	ALBEDO = COLOR.rgb;
}
"
const _MEMO := "
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	float row = step(0.45, fract(UV.y * 7.0)) * step(0.14, UV.y) * step(UV.y, 0.86) * step(0.14, UV.x) * step(UV.x, 0.86);
	ALBEDO = COLOR.rgb * mix(1.0, 0.62, row) * (FRONT_FACING ? 1.0 : 0.88);
}
"
const _STAR := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float spent = 0.0;
void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * wide, INV_VIEW_MATRIX[1] * wide, INV_VIEW_MATRIX[2] * wide, MODEL_MATRIX[3]);
	// In front of the Cog, who only comes out of it in pieces.
	MODELVIEW_MATRIX[3].z += 2.4;
}
float edge(float turn, float points, float deep) {
	float saw = abs(fract(turn * points) * 2.0 - 1.0);
	float uneven = 0.86 + 0.14 * sin(floor(turn * points + 0.5) * 2.4);
	return mix(deep, 1.0, saw) * uneven;
}
void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU + 0.5;
	float rim = edge(turn, 13.0, 0.6);
	if (far > rim || far < spent * rim) {
		discard;
	}
	vec3 paint = vec3(0.16, 0.06, 0.12);
	if (far < rim - 0.05) { paint = vec3(0.93, 0.2, 0.1); }
	if (far < rim * 0.8 - 0.02) { paint = vec3(1.0, 0.58, 0.08); }
	if (far < rim * 0.6) { paint = vec3(1.0, 0.89, 0.2); }
	if (far < rim * 0.36) { paint = vec3(1.0, 1.0, 0.9); }
	ALBEDO = pow(paint, vec3(2.2));
}
"
const _WHIRL := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float turn = 0.0;
uniform float shown = 0.0;
void fragment() {
	float along = fract(UV.x + turn);
	float thin = 1.0 - abs(UV.y * 4.0 - 1.0);
	ALBEDO = vec3(1.0);
	ALPHA = shown * smoothstep(0.35, 0.95, along) * step(along, 0.97) * step(1.0 - along, thin + 0.25) * 0.8;
}
"
const _SCORCH := "
shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float shown = 0.0;
uniform float ring = 1.0;
void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float turn = atan(at.y, at.x);
	float far = length(at);
	float burnt = 1.0 - smoothstep(0.2, 0.62 + 0.1 * sin(turn * 9.0) + 0.05 * sin(turn * 23.0), far * 1.25);
	float wave = smoothstep(ring - 0.16, ring, far) * step(far, ring) * (1.0 - ring);
	ALBEDO = mix(vec3(0.05, 0.04, 0.05), vec3(1.0, 0.95, 0.75), step(0.01, wave) * step(burnt * shown, wave));
	ALPHA = max(burnt * 0.6 * shown, wave);
}
"

static var _shaders: Dictionary = {}

var _ground := Vector3.ZERO
var _tall := 5.0
var _dept := "c"
var _said: Dictionary = {}
var _rows: Dictionary = {"puff": [], "spark": [], "memo": []}
var _swarms: Dictionary = {}
var _whirls: Array[MeshInstance3D] = []
var _star: MeshInstance3D
var _scorch: MeshInstance3D
var _coin: MeshInstance3D
var _coin_to := Vector3.ZERO
var _next_puff := 0.0
var _next_spark := 0.0


## ground is where the Cog stands, and toward is the side the Toons are on.
func setup(ground: Vector3, tall: float, dept: String, toward: Vector3) -> void:
	_ground = ground
	_tall = tall
	_dept = dept
	global_position = ground
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	_swarms["puff"] = _swarm(ball, _PUFF)
	var streak := BoxMesh.new()
	streak.size = Vector3(0.07, 0.07, 1.0)
	_swarms["spark"] = _swarm(streak, _PLAIN)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.62, 0.8)
	_swarms["memo"] = _swarm(sheet, _MEMO)
	for index: int in 3:
		var band := CylinderMesh.new()
		band.cap_top = false
		band.cap_bottom = false
		band.top_radius = 1.5 + index * 0.35
		band.bottom_radius = band.top_radius
		band.height = 0.5
		band.rings = 1
		_whirls.append(_piece(band, _WHIRL, Vector3(0.0, tall * (0.22 + index * 0.27), 0.0)))
	var card := QuadMesh.new()
	card.size = Vector2(2.0, 2.0)
	_star = _piece(card, _STAR, Vector3(0.0, tall * 0.75, 0.0))
	_star.custom_aabb = AABB(Vector3(-5.0, -5.0, -5.0), Vector3(10.0, 10.0, 10.0))
	var spot := PlaneMesh.new()
	spot.size = Vector2(9.0, 9.0)
	_scorch = _piece(spot, _SCORCH, Vector3(0.0, 0.06, 0.0))
	_coin = _SCRAPS.gear("badge", dept)
	_coin.visible = false
	add_child(_coin)
	var side := toward.cross(Vector3.UP)
	_coin_to = toward * 2.6 + side * randf_range(-1.4, 1.4)


func play(elapsed: float, delta: float) -> void:
	_wind_up(elapsed, delta)
	_whirl(elapsed)
	if elapsed >= BOOM and not _said.has("boom"):
		_said["boom"] = true
		_burst()
	_flash(elapsed - BOOM)
	_spin_coin(elapsed)
	for kind: String in _rows:
		_move(kind, delta)


## Something inside is going wrong: sparks at the seams, then steam, then both at once.
func _wind_up(elapsed: float, delta: float) -> void:
	_next_spark -= delta
	_next_puff -= delta
	if elapsed > 0.35 and elapsed < BOOM - 0.35 and _next_spark <= 0.0:
		_next_spark = lerpf(0.42, 0.1, clampf(elapsed / BOOM, 0.0, 1.0)) * randf_range(0.7, 1.3)
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var from := way * 0.7 + Vector3.UP * _tall * randf_range(0.3, 0.85)
		for _index: int in randi_range(3, 5):
			_spark(from, (way + _any() * 0.9 + Vector3.UP * 0.4) * randf_range(3.0, 7.0), 0.3)
	if _next_puff > 0.0:
		return
	if elapsed > 0.7 and elapsed < _SPIN_FROM:
		_next_puff = 0.3
		_puff(Vector3(0.0, _tall * 0.86, 0.0), Vector3(randf_range(-0.7, 0.7), 1.8, randf_range(-0.7, 0.7)), 0.2, 0.45, 0.8, _STEAM, _STEAM)
	elif elapsed >= _SPIN_FROM and elapsed < _SPIN_TO:
		_next_puff = 0.09
		# Dust wound up by the shoes, and steam whistling out of the collar.
		var way := Vector3.FORWARD.rotated(Vector3.UP, elapsed * 11.0)
		_puff(way * 1.1 + Vector3.UP * 0.2, way.cross(Vector3.UP) * -3.0 + way * 1.4 + Vector3.UP * 0.5, 0.16, 0.4, 0.55, _STEAM, _STEAM)
		if elapsed > 3.6:
			_puff(way * 0.5 + Vector3.UP * _tall * 0.88, way * 4.2 + Vector3.UP * 1.2, 0.14, 0.42, 0.5, Color.WHITE, _STEAM)
	elif elapsed > BOOM + 0.7 and elapsed < _END - 1.0:
		# All that is left of him is a warm pair of shoes.
		_next_puff = 0.16
		_puff(Vector3(randf_range(-0.45, 0.45), 0.35, randf_range(-0.2, 0.2)), Vector3(sin(elapsed * 3.0) * 0.35, 1.5, 0.0), 0.12, 0.3, 1.0, _STEAM, _SMOKE)


func _burst() -> void:
	var middle := Vector3.UP * _tall * 0.6
	for index: int in 34:
		var way := _any()
		way.y = absf(way.y) * 0.8 - 0.1
		var size := randf_range(0.6, 1.25)
		_puff(middle + way * 0.5, way * randf_range(6.0, 14.0), size * 0.45, size, randf_range(0.7, 1.35), _FLASH if index % 3 == 0 else _FIRE, _SMOKE if index % 2 == 0 else _STEAM)
	# A low ring of dust that rolls out over the street.
	for index: int in 14:
		var way := Vector3.FORWARD.rotated(Vector3.UP, index * TAU / 14.0)
		_puff(way * 0.8 + Vector3.UP * 0.3, way * 8.0, 0.25, 0.62, 0.7, _STEAM, _STEAM)
	for _index: int in 22:
		_spark(middle, (_any() + Vector3.UP * 0.35) * randf_range(9.0, 16.0), randf_range(0.35, 0.6))
	for _index: int in 12:
		var way := _any()
		_rows["memo"].append({
			"at": middle, "speed": Vector3(way.x * 4.0, randf_range(6.0, 11.0), way.z * 4.0), "age": 0.0, "life": _END - BOOM,
			"spin": randf_range(3.0, 7.0), "sway": randf() * TAU, "axis": way, "color": Color(1.0, 0.98, 0.9), "size": randf_range(0.75, 1.15),
		})


func _puff(at: Vector3, speed: Vector3, from: float, to: float, life: float, first: Color, last: Color) -> void:
	_rows["puff"].append({"at": at, "speed": speed, "from": from, "to": to, "age": 0.0, "life": life, "first": first, "last": last})


func _spark(at: Vector3, speed: Vector3, life: float) -> void:
	_rows["spark"].append({"at": at, "speed": speed, "age": 0.0, "life": life, "color": [_FLASH, Color.WHITE, Color(1.0, 0.72, 0.2)].pick_random()})


func _move(kind: String, delta: float) -> void:
	var kept: Array = []
	var swarm := (_swarms[kind] as MultiMeshInstance3D).multimesh
	for row: Dictionary in _rows[kind]:
		row["age"] = float(row["age"]) + delta
		var spent := float(row["age"]) / float(row["life"])
		if spent >= 1.0 or kept.size() >= _MOST:
			continue
		var place := _step(kind, row, spent, delta)
		swarm.set_instance_transform(kept.size(), place)
		swarm.set_instance_color(kept.size(), row["color"])
		kept.append(row)
	_rows[kind] = kept
	swarm.visible_instance_count = kept.size()


func _step(kind: String, row: Dictionary, spent: float, delta: float) -> Transform3D:
	var speed: Vector3 = row["speed"]
	var at: Vector3 = row["at"]
	match kind:
		"puff":
			speed = speed * exp(-3.2 * delta) + Vector3.UP * 1.6 * delta
			row["color"] = (row["first"] as Color).lerp(row["last"], smoothstep(0.08, 0.4, spent))
			at += speed * delta
			# It swells up fast and then melts away.
			var size := lerpf(float(row["from"]), float(row["to"]), 1.0 - pow(1.0 - spent, 3.0)) * (1.0 - smoothstep(0.55, 1.0, spent))
			row["at"] = at
			row["speed"] = speed
			return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(size, 0.001)), at)
		"spark":
			speed.y -= 16.0 * delta
			at += speed * delta
			row["at"] = at
			row["speed"] = speed
			var along := speed.normalized()
			var up := Vector3.RIGHT if absf(along.y) > 0.95 else Vector3.UP
			var thin := 1.0 - spent
			return Transform3D(Basis.looking_at(along, up) * Basis.from_scale(Vector3(thin, thin, maxf(speed.length() * 0.05, 0.01))), at)
	# A memo is thrown up, then rocks its way down and stays where it lands.
	var age := float(row["age"])
	var turn := Basis(row["axis"] as Vector3, age * float(row["spin"]))
	if at.y > 0.09 or speed.y > 0.0:
		speed = Vector3(speed.x * exp(-1.4 * delta), maxf(speed.y - 17.0 * delta, -3.4), speed.z * exp(-1.4 * delta))
		if speed.y < 0.0:
			var sway := age * 5.0 + float(row["sway"])
			at += Vector3(cos(sway), 0.0, sin(sway)) * 1.6 * delta
			turn = Basis(Vector3.UP, float(row["sway"])) * Basis(Vector3.RIGHT, -PI * 0.5 + sin(sway) * 0.7)
		at += speed * delta
		at.y = maxf(at.y, 0.09)
	else:
		turn = Basis(Vector3.UP, float(row["sway"])) * Basis(Vector3.RIGHT, -PI * 0.5)
	row["at"] = at
	row["speed"] = speed
	return Transform3D(turn.scaled(Vector3.ONE * float(row["size"]) * (1.0 - smoothstep(0.9, 1.0, spent)) + Vector3.ONE * 0.001), at)


func _whirl(elapsed: float) -> void:
	var shown := smoothstep(_SPIN_FROM, _SPIN_FROM + 0.8, elapsed) * (1.0 - smoothstep(_SPIN_TO - 0.15, _SPIN_TO, elapsed))
	for index: int in _whirls.size():
		var band := _whirls[index]
		band.visible = shown > 0.01
		if band.visible:
			band.rotation = Vector3(sin(elapsed * 5.0 + index * 2.0) * 0.14, 0.0, cos(elapsed * 4.0 + index) * 0.14)
			var paint := band.material_override as ShaderMaterial
			paint.set_shader_parameter("shown", shown)
			paint.set_shader_parameter("turn", elapsed * (1.4 + index * 0.25) + index * 0.37)


func _flash(into: float) -> void:
	_star.visible = into >= 0.0 and into < _STAR_FOR
	if _star.visible:
		var grown := 1.0 - pow(1.0 - clampf(into / 0.14, 0.0, 1.0), 3.0)
		_star.scale = Vector3.ONE * (1.2 + 3.3 * grown + into * 1.2)
		(_star.material_override as ShaderMaterial).set_shader_parameter("spent", smoothstep(0.4, 1.0, into / _STAR_FOR))
	_scorch.visible = into >= 0.0
	if _scorch.visible:
		var paint := _scorch.material_override as ShaderMaterial
		paint.set_shader_parameter("ring", clampf(into / 0.45, 0.02, 1.0))
		paint.set_shader_parameter("shown", smoothstep(0.0, 0.1, into) * (1.0 - smoothstep(_END - BOOM - 0.6, _END - BOOM, into)))


## Up in the air, down on its edge, and round and round, quicker the lower it gets.
func _spin_coin(elapsed: float) -> void:
	_coin.visible = elapsed >= BOOM and elapsed < _END
	if not _coin.visible:
		return
	var radius := 0.72 * (1.0 - smoothstep(_END - 0.2, _END, elapsed))
	var flat := Basis.from_scale(Vector3.ONE * maxf(radius, 0.001))
	if elapsed < _COIN_DOWN:
		var into := (elapsed - BOOM) / (_COIN_DOWN - BOOM)
		_coin.position = _coin_to * into + Vector3.UP * (lerpf(_tall * 0.6, radius, into) + 4.0 * _tall * 0.55 * into * (1.0 - into))
		_coin.basis = Basis(Vector3.UP, elapsed * 7.0) * Basis(Vector3.RIGHT, PI * 0.5 - (_COIN_DOWN - elapsed) * 13.0) * flat
		return
	var spun := clampf((elapsed - _COIN_DOWN) / (_COIN_FLAT - _COIN_DOWN), 0.0, 1.0)
	var lean := PI * 0.5 * pow(1.0 - spun, 0.7)
	var hop := absf(sin(minf(spun * 6.0, 1.0) * PI)) * 0.5
	_coin.basis = Basis(Vector3.UP, _COIN_DOWN * 7.0 + spun * 9.0 + spun * spun * 22.0) * Basis(Vector3.RIGHT, lean) * flat
	_coin.position = _coin_to + Vector3.UP * (radius * sin(lean) + 0.13 * radius + 0.05 + hop)


func _swarm(mesh: Mesh, code: String) -> MultiMeshInstance3D:
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.use_colors = true
	swarm.mesh = mesh
	swarm.instance_count = _MOST
	swarm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = swarm
	node.material_override = _paint(code)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-20.0, -4.0, -20.0), Vector3(40.0, 40.0, 40.0))
	add_child(node)
	return node


func _piece(mesh: Mesh, code: String, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _paint(code)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.visible = false
	add_child(node)
	return node


static func _paint(code: String) -> ShaderMaterial:
	if not _shaders.has(code):
		var shader := Shader.new()
		shader.code = code
		_shaders[code] = shader
	var paint := ShaderMaterial.new()
	paint.shader = _shaders[code]
	return paint


static func _any() -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
