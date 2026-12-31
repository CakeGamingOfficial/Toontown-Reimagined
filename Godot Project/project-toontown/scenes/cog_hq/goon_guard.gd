extends Node3D

## What makes a Goon worth avoiding: the light from its eye, being caught in it, its
## solid body and being knocked out by a jump. The Factory, the Mint and the Office
## each walk their own Goons and ask this every frame whether to take the next step.
## The rules and the times are DistributedGoon's.

const _LOOK := preload("res://scenes/cog_hq/goon_look.gd")
const _ALARM := preload("res://assets/cog_hq/audio/CHQ_GOON_tractor_beam_alarmed.ogg")
const _FALL := preload("res://assets/cog_hq/audio/CHQ_GOON_hunker_down.ogg")
const _GET_UP := preload("res://assets/cog_hq/audio/CHQ_GOON_rattle_shake.ogg")

## requestBattle and STUN_TIME. The recovery clip is two seconds long.
const _CAUGHT := 5.0
const _DOWN := 4.0
const _RISE := 2.0
## On a Goon of scale 1: its eye, the top of its hat, how wide it is, the height a jump
## has to reach, and how tall it is lying down.
const _EYE := 3.25
const _TALL := 4.4
const _WIDE := 0.8
const _HEAD := 1.8
const _FLAT := 1.6
const _TOON_WIDE := 0.9
const _LIGHT := Color(1.0, 0.93, 0.45)
const _EDGES := 14
const _SHADER := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 plane_a = vec4(0.0);
uniform vec4 plane_b = vec4(0.0);
uniform vec3 tint : source_color = vec3(1.0);
uniform float power = 1.0;
void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (dot(plane_a.xyz, world) < plane_a.w || dot(plane_b.xyz, world) < plane_b.w) {
		discard;
	}
	ALBEDO = tint;
	ALPHA = COLOR.a * power;
}
"

static var _shader: Shader

var _root: Node3D
var _mesh: Node3D
var _look: RefCounted
var _z_up := false
var _tall := 1.0
var _reach := 15.0
var _half := 0.6
var _harm := 1
var _planes: Array = []
## "walk", "caught", "down", "rise" or "shut", and how long it has been that.
var state := "walk"
var age := 0.0
var _light: MeshInstance3D
var _paint: ShaderMaterial
var _eye: StandardMaterial3D


## Planes are where its light is cut off: the way each one faces, and how far along.
static func arm(root: Node3D, mesh: Node3D, look: RefCounted, z_up: bool, tall: float, reach: float, fov: float, harm: int, planes: Array = []) -> Node3D:
	var guard: Node3D = load("res://scenes/cog_hq/goon_guard.gd").new()
	guard.name = "Guard"
	guard._root = root
	guard._mesh = mesh
	guard._look = look
	guard._z_up = z_up
	guard._tall = maxf(tall, 0.3)
	guard._reach = maxf(reach, 1.0)
	guard._half = deg_to_rad(clampf(fov, 5.0, 170.0) * 0.5)
	guard._harm = harm
	guard._planes = planes
	root.add_child(guard)
	return guard


func _ready() -> void:
	# The holders are scaled and some have Z up. The light has a plain place of its own.
	top_level = true
	_shine()
	_open_eye(_mesh)
	_follow()


## True when the Goon should take its next step. `body` is null while the Toon is busy.
func tick(delta: float, body: Node3D, toon: Node) -> bool:
	_follow()
	if state == "shut":
		return false
	age += delta
	match state:
		"caught":
			# makeAttackTrack: the eye goes red and blue, a fifth of a second each.
			var red := int(age / 0.2) % 2 == 0
			_color(Color(1.0, 0.12, 0.1) if red else Color(0.2, 0.35, 1.0), 1.5)
			if age >= _CAUGHT:
				_become("walk")
		"down":
			_look.pose(_mesh, "collapse", age, false)
			if age >= _DOWN:
				_become("rise")
				_play(_GET_UP)
		"rise":
			_look.pose(_mesh, "recovery", age, false)
			if age >= _RISE:
				_become("walk")
	if body != null and _root.is_visible_in_tree():
		var from := body.global_position - _root.global_position
		if (state == "walk" or state == "caught") and _jumped_on(from, body):
			knock_out()
		elif state == "walk" and in_light(body.global_position) and toon != null and bool(toon.call("ouch", _harm)):
			_become("caught")
			_play(_ALARM)
		_push(from, body)
	return state == "walk"


func knock_out() -> void:
	_become("down")
	_play(_FALL)


## Another player's game moves this Goon and says what it is doing.
func show_as(what: String, how_long: float) -> void:
	if state == "shut" or what not in ["walk", "caught", "down", "rise"]:
		return
	if what != state:
		_become(what)
		if what == "down":
			_play(_FALL)
		elif what == "caught":
			_play(_ALARM)
	if absf(age - how_long) > 0.6:
		age = how_long


## A helper button. It stays down for good.
func shut() -> void:
	_become("shut")


func in_light(feet: Vector3) -> bool:
	var from := feet - _root.global_position
	var flat := Vector3(from.x, 0.0, from.z)
	var far := flat.length()
	if far > _reach or far < 0.05 or from.y < -1.5:
		return false
	# The light slopes from the eye down to the floor. Over it is safe.
	if from.y > _EYE * _tall * (1.0 - far / _reach) + 0.5:
		return false
	if _forward().dot(flat / far) < cos(_half):
		return false
	for plane: Vector4 in _planes:
		if Vector3(plane.x, plane.y, plane.z).dot(feet) < plane.w - 0.15:
			return false
	return true


func _become(what: String) -> void:
	state = what
	age = 0.0
	_light.visible = what == "walk" or what == "caught"
	_color(_LIGHT, 1.0)


## The stun sphere sits on the head, so it takes a jump. A Toon on the ground only bumps
## into the Goon.
func _jumped_on(from: Vector3, body: Node3D) -> bool:
	var walker := body as CharacterBody3D
	if walker != null and walker.is_on_floor():
		return false
	return Vector2(from.x, from.z).length() <= _WIDE * _tall + _TOON_WIDE + 0.3 and from.y >= _HEAD * _tall and from.y <= _TALL * _tall + 1.0


## Nobody walks through a Goon. It moves, so the Toon is put beside it, and never into a wall.
func _push(from: Vector3, body: Node3D) -> void:
	var walker := body as CharacterBody3D
	var high := (_FLAT if state == "down" else _TALL) * _tall
	if walker == null or from.y < -1.5 or from.y > high:
		return
	var flat := Vector3(from.x, 0.0, from.z)
	var gap := _WIDE * _tall + _TOON_WIDE - flat.length()
	if gap <= 0.0:
		return
	var way := flat.normalized() if flat.length_squared() > 0.0004 else -_forward()
	var bump := walker.move_and_collide(way * gap)
	if bump != null:
		walker.move_and_collide(bump.get_remainder().slide(bump.get_normal()))


func _forward() -> Vector3:
	var way := _root.global_basis.y if _z_up else -_root.global_basis.z
	way.y = 0.0
	return way.normalized() if way.length_squared() > 0.0001 else Vector3.FORWARD


func _follow() -> void:
	global_transform = Transform3D(Basis.looking_at(_forward(), Vector3.UP), _root.global_position)


func _color(tint: Color, power: float) -> void:
	_paint.set_shader_parameter("tint", tint)
	_paint.set_shader_parameter("power", power)
	if _eye != null:
		_eye.albedo_color = tint if power > 1.0 else Color(1.0, 1.0, 0.0)


func _play(stream: AudioStream) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.max_distance = 60.0
	voice.unit_size = 8.0
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


## The light is drawn exactly where it catches a Toon: a bright patch on the floor, and
## a thin beam from the eye down to it.
func _shine() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var eye := Vector3(0.0, _EYE * _tall, -0.5 * _tall)
	var foot := Vector3(0.0, 0.12, -0.3)
	for edge: int in _EDGES:
		var one := _rim(edge)
		var two := _rim(edge + 1)
		_corner(tool, foot, 0.5)
		_corner(tool, one, 0.3)
		_corner(tool, two, 0.3)
		_corner(tool, eye, 0.3)
		_corner(tool, one, 0.06)
		_corner(tool, two, 0.06)
	for side: Vector3 in [_rim(0), _rim(_EDGES)]:
		_corner(tool, eye, 0.3)
		_corner(tool, foot, 0.1)
		_corner(tool, side, 0.06)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = _SHADER
	_paint = ShaderMaterial.new()
	_paint.shader = _shader
	if _planes.size() > 0:
		_paint.set_shader_parameter("plane_a", _planes[0])
	if _planes.size() > 1:
		_paint.set_shader_parameter("plane_b", _planes[1])
	_light = MeshInstance3D.new()
	_light.name = "Light"
	_light.mesh = tool.commit()
	_light.material_override = _paint
	_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_light)
	_color(_LIGHT, 1.0)


func _rim(edge: int) -> Vector3:
	var turn := lerpf(-_half, _half, float(edge) / _EDGES)
	return Vector3(sin(turn) * _reach, 0.12, -cos(turn) * _reach)


func _corner(tool: SurfaceTool, at: Vector3, bright: float) -> void:
	tool.set_color(Color(1.0, 1.0, 1.0, bright))
	tool.add_vertex(at)


## createHead paints the eye yellow.
func _open_eye(node: Node) -> void:
	if node == null:
		return
	if String(node.name) == "eye":
		for part: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
			if part is MeshInstance3D:
				if _eye == null:
					_eye = StandardMaterial3D.new()
					_eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					_eye.cull_mode = BaseMaterial3D.CULL_DISABLED
					_eye.albedo_color = Color(1.0, 1.0, 0.0)
				(part as MeshInstance3D).material_override = _eye
		return
	for child: Node in node.get_children():
		_open_eye(child)
