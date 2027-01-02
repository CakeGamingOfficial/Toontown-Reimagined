extends Node3D

## The Pressure Point's works: the gauge on his front, the color of his iron face, and the smoke
## that comes out of his chimney hat. The more pressure he has, the redder and smokier he gets.
## The numbers come from under_pressure.gd.

const NODE := "BoilerGauge"
const MOST := 10.0
const _GAUGE := "res://assets/cog_nation/steam_gauge.glb"
const _COLD := Color(1.0, 1.0, 1.0)
const _WARM := Color(1.0, 0.86, 0.74)
const _HOT := Color(1.0, 0.46, 0.36)
## How far the needle turns to each side, in degrees.
const _SWING := 120.0
## Where the gauge sits on his front, from the joint of his badge: aside, up and forward.
const _AT := Vector3(0.0, -1.05, -0.08)
const _SIZE := 0.62

var pressure := 2.0
## He has gone flat, so nothing comes out of him.
var cold := false

var _shown := 2.0
var _clock := 0.0
var _puff_in := 0.4
var _needle: Node3D
var _face: Array[ShaderMaterial] = []
var _hat: Node3D
var _dial: Node3D


## Puts all of it on a Cog who is standing in his first pose.
static func fit(actor: Node3D, head: Node3D) -> void:
	var chest := actor.find_child("joint_attachMeter", true, false) as Node3D
	var packed := load(_GAUGE) as PackedScene
	if head == null or chest == null or packed == null or head.has_node(NODE):
		return
	var works := (load("res://scenes/cogs/boiler_gauge.gd") as GDScript).new() as Node3D
	works.name = NODE
	head.add_child(works)
	var dial := packed.instantiate() as Node3D
	dial.name = "BoilerDial"
	chest.add_child(dial)
	# His head looks the way his front does.
	var skull := _from(head, actor)
	var faces := skull.basis.orthonormalized()
	var joint := _from(chest, actor)
	var unit := skull.basis.x.length() / 1.3
	dial.transform = joint.affine_inverse() * Transform3D(faces.scaled(Vector3.ONE * _SIZE * unit), joint.origin + faces * _AT * unit)
	works.call("_take", head, dial)


static func _from(node: Node3D, space: Node3D) -> Transform3D:
	var found := Transform3D.IDENTITY
	var step: Node = node
	while step != null and step != space:
		if step is Node3D:
			found = (step as Node3D).transform * found
		step = step.get_parent()
	return found


## The works of this Cog, or null when he is somebody else.
static func of(cog: Node) -> Node3D:
	return cog.find_child(NODE, true, false) as Node3D if cog != null else null


static func show_on(cog: Node, value: float) -> void:
	for works: Node in cog.find_children(NODE, "", true, false) if cog != null else []:
		works.set("pressure", value)


static func heat(value: float) -> Color:
	var part := clampf(value / MOST, 0.0, 1.0)
	return _COLD.lerp(_WARM, minf(part * 2.0, 1.0)) if part < 0.5 else _WARM.lerp(_HOT, (part - 0.5) * 2.0)


static func turn(value: float) -> float:
	return deg_to_rad(_SWING - clampf(value, 0.0, MOST + 0.6) * _SWING * 2.0 / MOST)


func _take(head: Node3D, dial: Node3D) -> void:
	_dial = dial
	_needle = dial.find_child("Needle", true, false) as Node3D
	_hat = head.find_child("Hat", true, false) as Node3D
	for item: Node in head.find_children("*", "MeshInstance3D", true, false):
		var piece := item as MeshInstance3D
		if not String(piece.name) in ["Face", "Iron"]:
			continue
		for index: int in piece.mesh.get_surface_count():
			var paint := piece.get_surface_override_material(index) as ShaderMaterial
			if paint != null:
				_face.append(paint)


func hat() -> Node3D:
	return _hat


func dial() -> Node3D:
	return _dial


func _process(delta: float) -> void:
	_clock += delta
	_shown = move_toward(_shown, pressure, delta * (14.0 if pressure < _shown else 5.0))
	var part := clampf(_shown / MOST, 0.0, 1.0)
	var shakes := sin(_clock * 43.0) * 0.1 * maxf(part - 0.55, 0.0) * 2.2
	if is_instance_valid(_needle):
		_needle.rotation.z = turn(_shown) + shakes + sin(_clock * 3.1) * 0.03
	var glow := heat(_shown)
	if part >= 0.78:
		glow = glow.lerp(Color(1.0, 0.72, 0.56), 0.5 + 0.5 * sin(_clock * 9.0))
	for paint: ShaderMaterial in _face:
		paint.set_shader_parameter("albedo_color", glow)
	_puff_in -= delta
	if _puff_in <= 0.0 and not cold and is_visible_in_tree() and is_instance_valid(_hat) and _hat.visible:
		_puff_in = lerpf(1.3, 0.22, part)
		puff(get_parent() as Node3D, _hat.global_transform * Vector3(0.0, 1.25, 0.0), lerpf(0.35, 0.8, part) * _hat.global_basis.x.length())


## A lumpy cartoon cloud, light on top with a soft belly, like the ones of a Cog who blows up.
const _CLOUD := "
shader_type spatial;
render_mode unshaded;
uniform vec3 tint = vec3(1.0);
uniform float lumps = 0.0;
void vertex() {
	VERTEX *= 1.0 + sin(NORMAL.x * 4.0 + lumps) * sin(NORMAL.y * 4.0 + 1.0) * sin(NORMAL.z * 4.0 + lumps * 2.0) * 0.05;
}
void fragment() {
	float up = NORMAL.y * 0.75 + NORMAL.z * 0.35 - NORMAL.x * 0.25;
	vec3 paint = mix(tint * vec3(0.66, 0.72, 0.84), tint * vec3(0.84, 0.89, 0.96), smoothstep(-0.5, 0.25, up));
	ALBEDO = mix(paint, tint, smoothstep(0.35, 0.95, up));
}
"
const _EDGE := "
shader_type spatial;
render_mode unshaded, cull_front;
uniform float lumps = 0.0;
uniform vec3 ink = vec3(0.42, 0.47, 0.6);
void vertex() {
	float size = max(length(MODEL_MATRIX[0].xyz), 0.001);
	VERTEX = VERTEX * (1.0 + sin(NORMAL.x * 4.0 + lumps) * sin(NORMAL.y * 4.0 + 1.0) * sin(NORMAL.z * 4.0 + lumps * 2.0) * 0.05) + NORMAL * min(0.035 / size, 0.035);
}
void fragment() {
	ALBEDO = ink;
}
"
## The lumps of one cloud: where each is and how big. Together they are about as big as one ball.
const _LUMPS: Array[Vector4] = [
	Vector4(0.0, 0.06, 0.0, 0.66), Vector4(0.34, -0.06, 0.06, 0.46), Vector4(-0.34, -0.04, -0.05, 0.5),
	Vector4(0.14, 0.26, -0.12, 0.44), Vector4(-0.16, 0.2, 0.2, 0.4), Vector4(0.06, -0.12, 0.32, 0.42), Vector4(-0.05, -0.1, -0.32, 0.44)]
static var _ball: ArrayMesh
static var _paints: Dictionary[Color, Array] = {}
const STEAM := Color(0.96, 0.97, 1.0)


## A few clouds to pick from, so a lot of them cost nothing to make.
static func _cloud_paint(tint: Color) -> ShaderMaterial:
	if _ball == null:
		var lump := SphereMesh.new()
		lump.radial_segments = 16
		lump.rings = 8
		var heap := SurfaceTool.new()
		for at: Vector4 in _LUMPS:
			heap.append_from(lump, 0, Transform3D(Basis.from_scale(Vector3.ONE * at.w), Vector3(at.x, at.y, at.z)))
		_ball = heap.commit()
	if not _paints.has(tint):
		var made: Array[ShaderMaterial] = []
		var cloud := Shader.new()
		cloud.code = _CLOUD
		var edge := Shader.new()
		edge.code = _EDGE
		for index: int in 5:
			var paint := ShaderMaterial.new()
			paint.shader = cloud
			paint.set_shader_parameter("lumps", index * 1.3)
			paint.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
			paint.next_pass = ShaderMaterial.new()
			(paint.next_pass as ShaderMaterial).shader = edge
			(paint.next_pass as ShaderMaterial).set_shader_parameter("lumps", index * 1.3)
			(paint.next_pass as ShaderMaterial).set_shader_parameter("ink", Vector3(tint.r * 0.44, tint.g * 0.48, tint.b * 0.6))
			made.append(paint)
		_paints[tint] = made
	return _paints[tint].pick_random()


## One ball of cartoon smoke, up and away. It swells, keeps its size for `stays` of its time, and
## then melts away to nothing.
static func puff(near: Node3D, at: Vector3, size: float, way := Vector3.UP, seconds := 1.3, stays := 0.0, tint := STEAM) -> void:
	if near == null or not near.is_inside_tree():
		return
	var host := near.get_tree().current_scene
	if host == null:
		return
	var cloud := MeshInstance3D.new()
	cloud.material_override = _cloud_paint(tint)
	cloud.mesh = _ball
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(cloud)
	cloud.global_position = at
	cloud.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4))
	cloud.scale = Vector3.ONE * size * 0.5
	var drift := way * size * randf_range(3.2, 4.6) + Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7)) * size
	var flow := cloud.create_tween().set_parallel(true)
	flow.tween_property(cloud, "global_position", at + drift, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	var swell := cloud.create_tween()
	swell.tween_property(cloud, "scale", Vector3.ONE * size * 1.7, seconds * (0.5 - stays * 0.5)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	swell.tween_property(cloud, "scale", Vector3.ONE * 0.01, seconds * (0.5 - stays * 0.5)).set_delay(seconds * stays).set_ease(Tween.EASE_IN)
	flow.chain().tween_callback(cloud.queue_free)
