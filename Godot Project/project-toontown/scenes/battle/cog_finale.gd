extends Node3D

## Everything around a Cog as it is defeated, on top of the original's dance: sparks and steam
## while it winds up, whirl lines as it spins, a painted KAPOW! with puffy clouds, stars and memos,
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
const _FLASH := Color(1.0, 0.93, 0.5)
## The original's burst was painted in cream, orange, pink and lavender. So are these clouds.
const _CREAM := Color(1.0, 0.95, 0.8)
const _PEACH := Color(1.0, 0.72, 0.42)
const _PINK := Color(1.0, 0.68, 0.8)
const _LILAC := Color(0.78, 0.68, 0.98)
const _LETTERS := "res://assets/battle/props/kapow_letters.png"
## The letters in the order they are on the picture, and how wide each one is.
const _ALPHABET := "KAPOWBMLEY!Z"
const _WIDTHS: Array[float] = [0.58, 0.62, 0.53, 0.65, 0.89, 0.56, 0.85, 0.41, 0.46, 0.57, 0.27, 0.53]
const _WORDS: Array[String] = ["KAPOW!", "KABOOM!", "KABLAM!", "KABLOOEY!", "POW!", "KAZAAM!"]
const _WORD_FOR := 1.5
## Lumpy little clouds, light on top with a soft shaded belly, and an ink line around them.
const _PUFF := "
shader_type spatial;
render_mode unshaded;
varying vec3 lump;
void vertex() {
	float bumps = sin(NORMAL.x * 5.0 + float(INSTANCE_ID)) * sin(NORMAL.y * 5.0 + 1.0) * sin(NORMAL.z * 5.0 + float(INSTANCE_ID) * 2.0);
	VERTEX *= 1.0 + bumps * 0.13;
	lump = VERTEX;
}
void fragment() {
	float up = NORMAL.y * 0.75 + NORMAL.z * 0.35 - NORMAL.x * 0.25;
	up += sin(lump.x * 9.0 + lump.y * 5.0) * 0.05;
	vec3 belly = COLOR.rgb * vec3(0.7, 0.52, 0.72);
	vec3 paint = mix(belly, COLOR.rgb, smoothstep(-0.25, 0.2, up));
	ALBEDO = mix(paint, vec3(1.0, 0.98, 0.93), smoothstep(0.55, 0.85, up) * 0.75);
}
"
const _INK := "
shader_type spatial;
render_mode unshaded, cull_front;
void vertex() {
	float bumps = sin(NORMAL.x * 5.0 + float(INSTANCE_ID)) * sin(NORMAL.y * 5.0 + 1.0) * sin(NORMAL.z * 5.0 + float(INSTANCE_ID) * 2.0);
	float size = max(length(MODEL_MATRIX[0].xyz), 0.001);
	VERTEX = VERTEX * (1.0 + bumps * 0.13) + NORMAL * min(0.055 / size, 0.13);
}
void fragment() {
	ALBEDO = vec3(0.1, 0.03, 0.12);
}
"
const _TWINKLE := "
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	float turn = atan(MODEL_MATRIX[0].y, MODEL_MATRIX[0].x);
	vec4 across = INV_VIEW_MATRIX[0] * cos(turn) + INV_VIEW_MATRIX[1] * sin(turn);
	vec4 upward = INV_VIEW_MATRIX[1] * cos(turn) - INV_VIEW_MATRIX[0] * sin(turn);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(across * wide, upward * wide, INV_VIEW_MATRIX[2] * wide, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float saw = abs(fract(atan(at.x, -at.y) / TAU * 5.0) * 2.0 - 1.0);
	float rim = mix(0.46, 0.96, pow(saw, 1.25));
	float far = length(at);
	if (far > rim) {
		discard;
	}
	vec3 paint = mix(COLOR.rgb, vec3(1.0, 1.0, 0.85), smoothstep(0.5, 0.0, far));
	ALBEDO = far > rim - 0.17 ? vec3(0.13, 0.03, 0.03) : paint;
}
"
const _LETTER := "
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D letters : source_color, filter_linear_mipmap;
uniform vec2 cell = vec2(0.0);
void vertex() {
	// In front of the clouds.
	MODELVIEW_MATRIX[3].z += 4.0;
}
void fragment() {
	vec4 ink = texture(letters, (UV + cell) / vec2(6.0, 2.0));
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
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
	// Fat points with round valleys, every one a little different, as if drawn by hand.
	float saw = abs(fract(turn * points) * 2.0 - 1.0);
	float id = floor(turn * points + 0.5);
	return mix(deep, 0.8 + 0.2 * sin(id * 2.4), pow(saw, 1.7));
}
void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float turn = atan(at.y, at.x) / TAU + 0.5;
	float rim = edge(turn, 11.0, 0.56) + sin(turn * TAU * 7.0) * 0.012;
	if (far > rim || far < spent * rim) {
		discard;
	}
	float deep = far / rim;
	float brush = sin(turn * 150.0 + sin(far * 11.0) * 2.0) * 0.035;
	vec3 paint = mix(vec3(1.0, 1.0, 0.92), vec3(1.0, 0.93, 0.36), smoothstep(0.22, 0.5, deep + brush));
	paint = mix(paint, vec3(1.0, 0.64, 0.16), smoothstep(0.52, 0.72, deep + brush));
	paint = mix(paint, vec3(0.98, 0.42, 0.36), smoothstep(0.76, 0.95, deep + brush));
	if (far > rim - 0.045) { paint = vec3(0.3, 0.07, 0.14); }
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
var _rows: Dictionary = {"puff": [], "spark": [], "memo": [], "star": []}
var _swarms: Dictionary = {}
var _whirls: Array[MeshInstance3D] = []
var _star: MeshInstance3D
## The word that comes with the bang, one node for each letter.
var _word: Array[MeshInstance3D] = []
var _word_at: Array[float] = []
var _scorch: MeshInstance3D
var _coin: MeshInstance3D
var _coin_to := Vector3.ZERO
var _next_puff := 0.0
var _next_spark := 0.0


## ground is where the Cog stands, and toward is the side the Toons are on. loud is for the
## one Cog that gets a word, when several go at once.
func setup(ground: Vector3, tall: float, dept: String, toward: Vector3, loud := true, whole := false) -> void:
	_ground = ground
	_tall = tall
	_dept = dept
	global_position = ground
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 14
	_swarms["puff"] = _swarm(ball, _PUFF)
	((_swarms["puff"] as MultiMeshInstance3D).material_override as ShaderMaterial).next_pass = _paint(_INK)
	var point := QuadMesh.new()
	point.size = Vector2(2.0, 2.0)
	_swarms["star"] = _swarm(point, _TWINKLE)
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
	if loud:
		# Every phase of a v2.0 or v3.0 in one turn has a word of its own.
		_spell("KABLAMMO!" if whole else _WORDS.pick_random())
	var side := toward.cross(Vector3.UP)
	_coin_to = toward * 2.6 + side * randf_range(-1.4, 1.4)


func play(elapsed: float, delta: float) -> void:
	_wind_up(elapsed, delta)
	_whirl(elapsed)
	if elapsed >= BOOM and not _said.has("boom"):
		_said["boom"] = true
		_burst()
	_flash(elapsed - BOOM)
	_shout(elapsed - BOOM)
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
	# One big puffy cloud that stays together, with a few small ones that get away.
	for index: int in 30:
		var way := _any()
		way.y = absf(way.y) * 0.9 - 0.15
		var size := randf_range(0.95, 1.5) if index < 18 else randf_range(0.35, 0.65)
		var push := randf_range(4.0, 7.5) if index < 18 else randf_range(10.0, 15.0)
		_puff(middle + way * 0.4, way * push, size * 0.4, size, randf_range(1.0, 1.55), _CREAM if index % 3 == 0 else _PEACH, [_PINK, _LILAC, _PEACH, _CREAM][index % 4])
	for index: int in 16:
		var way := _any()
		way.y = absf(way.y) + 0.25
		_rows["star"].append({"at": middle, "speed": way * randf_range(7.0, 13.0), "age": 0.0, "life": randf_range(0.9, 1.4), "spin": randf_range(-7.0, 7.0), "size": randf_range(0.28, 0.55), "color": [Color(1.0, 0.86, 0.12), Color(1.0, 0.6, 0.75), Color(0.55, 0.85, 1.0)][index % 3]})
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
		"star":
			speed = speed * exp(-1.5 * delta) + Vector3.DOWN * 9.0 * delta
			at += speed * delta
			row["at"] = at
			row["speed"] = speed
			var big := float(row["size"]) * minf(spent * 8.0, 1.0) * (1.0 - smoothstep(0.7, 1.0, spent))
			return Transform3D(Basis(Vector3.BACK, float(row["age"]) * float(row["spin"])).scaled(Vector3.ONE * maxf(big, 0.001)), at)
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


## Lays the letters of a word out in a row, each on a card of its own.
func _spell(word: String) -> void:
	var length := 0.0
	for letter: String in word:
		length += _WIDTHS[_ALPHABET.find(letter)]
	var along := -length * 0.5
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 1.5
	for letter: String in word:
		var place := _ALPHABET.find(letter)
		var node := _piece(card, _LETTER, Vector3.ZERO)
		node.top_level = true
		var paint := node.material_override as ShaderMaterial
		paint.set_shader_parameter("letters", load(_LETTERS))
		paint.set_shader_parameter("cell", Vector2(place % 6, int(place / 6.0)))
		paint.render_priority = 10
		_word.append(node)
		_word_at.append(along + _WIDTHS[place] * 0.5)
		along += _WIDTHS[place]


## The letters bounce out of the burst one after the other, wobble on an arc over it, and pop.
func _shout(into: float) -> void:
	var camera := get_viewport().get_camera_3d()
	# Small enough to fit on the screen, however close the camera is.
	var room := 1.0
	if camera != null and not _word.is_empty():
		var near := maxf(camera.global_position.distance_to(global_position + Vector3.UP * _tall * 0.92) - 4.0, 1.0)
		var wide := near * tan(deg_to_rad(camera.fov) * 0.5) * 2.0
		if camera.keep_aspect == Camera3D.KEEP_HEIGHT:
			wide *= get_viewport().get_visible_rect().size.aspect()
		room = minf(wide * 0.6 / (absf(_word_at[0]) * 4.2 + 1.5), 1.0) * near / (near + 4.0) if wide > 0.0 else 1.0
	var half := maxf(absf(_word_at[0]), 0.1) if not _word_at.is_empty() else 1.0
	for index: int in _word.size():
		var age := into - 0.06 - index * 0.045
		var node := _word[index]
		node.visible = age > 0.0 and into < _WORD_FOR + index * 0.03 and camera != null
		if not node.visible:
			continue
		var grown := 1.0 - exp(-age * 9.0) * cos(age * 15.0)
		grown *= 1.0 - smoothstep(_WORD_FOR - 0.14, _WORD_FOR, into - index * 0.03)
		var side := _word_at[index] / half
		var view := camera.global_basis.orthonormalized()
		var spot := Vector2(_word_at[index] * 2.1, 1.25 * (1.0 - side * side) + sin(age * 5.0 + index) * 0.08) * room
		var turn := -side * 0.24 + sin(age * 6.0 + index * 1.7) * 0.06
		var at := global_position + Vector3.UP * _tall * 0.92 + view.x * spot.x * minf(grown, 1.15) + view.y * spot.y
		node.global_transform = Transform3D((view * Basis(Vector3.BACK, turn)).scaled(Vector3.ONE * maxf(grown, 0.01) * room * (2.0 + 0.25 * absf(side))), at)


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
