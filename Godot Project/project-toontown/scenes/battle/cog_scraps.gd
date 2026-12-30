extends Node3D

## The metal that flies out of a Cog as it is defeated: riveted gears, springs, nuts and
## bolts. Most of the gears are the Cog's own department's: bar charts for Sellbots, dollar
## signs for Cashbots, gavels for Lawbots, ties for Bossbots and blueprints for Protobots. They
## tumble, fall, bounce on the floor and come to rest, and shrink away when their time is up.
## The battle says when, on the original's timing, and this does the rest.

const _PARTS := preload("res://assets/battle/props/cog_scraps.glb")
## One gear for each department, called gear_s, gear_m, gear_l, gear_c and gear_p.
const _DEPT_GEARS := preload("res://assets/battle/props/dept_gears.glb")
## Gears are most of it. A badge is the gear of the Cog's department.
const _GEARS: Array[String] = ["badge", "badge", "badge", "badge", "badge", "wheel", "cogwheel", "ring"]
const _BITS: Array[String] = ["spring", "bolt", "nut"]
const _SIZE := {"badge": 0.56, "wheel": 0.52, "cogwheel": 0.42, "ring": 0.46, "spring": 0.34, "bolt": 0.3, "nut": 0.3}
## Half of what a part is thick, so it lies on the floor and not in it.
const _THICK := {"badge": 0.17, "wheel": 0.2, "cogwheel": 0.15, "ring": 0.1, "spring": 0.5, "bolt": 0.45, "nut": 0.2}
const _STEEL := Color(0.62, 0.65, 0.72)
const _IRON := Color(0.36, 0.35, 0.45)
const _CHROME := Color(0.86, 0.89, 0.95)
const _BRASS := Color(0.88, 0.66, 0.26)
const _COPPER := Color(0.8, 0.45, 0.28)
## The dials of the gears are painted in the colour of the Cog's department.
const _PAINT := {
	"c": Color(0.62, 0.38, 0.24),
	"l": Color(0.3, 0.44, 0.78),
	"m": Color(0.24, 0.66, 0.44),
	"s": Color(0.74, 0.26, 0.46),
	"p": Color(0.3, 0.68, 0.8),
}
## The streets light everything the same from all sides, which leaves metal flat. This one
## carries its own light: bright from above, dark from below, and a glint that slides over
## the parts as they tumble.
const _SHINE := "
shader_type spatial;
render_mode unshaded;
uniform vec3 tint : source_color;

void fragment() {
	vec3 way = normalize(NORMAL);
	float up = way.y * 0.5 + 0.5;
	float glint = pow(max(dot(way, normalize(vec3(-0.45, 0.6, 0.66))), 0.0), 14.0);
	float band = smoothstep(0.52, 0.6, up) * 0.16;
	ALBEDO = tint * (mix(0.32, 0.95, up) + band) + vec3(glint * 0.55);
}
"
## The same light, over a gear with its own painted picture.
const _SHINE_PAINTED := "
shader_type spatial;
render_mode unshaded;
uniform sampler2D skin : source_color, filter_linear_mipmap;

void fragment() {
	vec3 way = normalize(NORMAL);
	float up = way.y * 0.5 + 0.5;
	float glint = pow(max(dot(way, normalize(vec3(-0.45, 0.6, 0.66))), 0.0), 14.0);
	ALBEDO = texture(skin, UV).rgb * mix(0.62, 1.22, up) + vec3(glint * 0.3);
}
"
const _PULL := 30.0
const _BOUNCE := 0.42
const _SHRINK := 0.35

static var _meshes: Dictionary = {}
static var _paints: Dictionary = {}
static var _shine: Shader
static var _shine_painted: Shader

var _flying: Array[Dictionary] = []


## A spray out of the Cog's chest. push is how hard it goes out and lift how hard it goes up.
func throw(count: int, from: Vector3, ground: float, dept: String, push: float, lift: float, size: float, life: float) -> void:
	_load_parts()
	for _index in count:
		var part: String = _GEARS.pick_random() if randf() < 0.72 else _BITS.pick_random()
		if not _meshes.has(part):
			continue
		var node := MeshInstance3D.new()
		node.mesh = _mesh_of(part, dept)
		_dress(node, part, dept)
		var thick: float = node.mesh.get_aabb().size.y * 0.5 if part == "badge" else float(_THICK[part])
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var big: float = float(_SIZE[part]) * size * randf_range(0.75, 1.25)
		node.global_position = from + way * randf_range(0.1, 0.8) + Vector3.UP * randf_range(-1.0, 0.3)
		node.basis = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3.ONE * 0.01)
		_flying.append({
			"node": node,
			"speed": way * push * randf_range(0.45, 1.15) + Vector3.UP * lift * randf_range(0.7, 1.15),
			"axis": Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized(),
			"spin": randf_range(6.0, 15.0),
			"turn": node.basis.get_rotation_quaternion(),
			"size": big,
			"floor": ground + thick * big,
			"flat": part != "spring" and part != "bolt",
			"age": 0.0,
			"life": life * randf_range(0.9, 1.0),
			"down": false,
		})


func tick(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for one: Dictionary in _flying:
		var node := one["node"] as MeshInstance3D
		if not is_instance_valid(node):
			continue
		one["age"] = float(one["age"]) + delta
		var left := float(one["life"]) - float(one["age"])
		if left <= 0.0:
			node.queue_free()
			continue
		if not bool(one["down"]):
			_fall(one, node, delta)
		else:
			_lie(one, delta)
		var grown := minf(smoothstep(0.0, 0.1, float(one["age"])), smoothstep(0.0, _SHRINK, left))
		node.basis = Basis(one["turn"] as Quaternion).scaled(Vector3.ONE * maxf(float(one["size"]) * grown, 0.001))
		kept.append(one)
	_flying = kept


func clear() -> void:
	for one: Dictionary in _flying:
		var node := one["node"] as MeshInstance3D
		if is_instance_valid(node):
			node.queue_free()
	_flying.clear()


func _fall(one: Dictionary, node: MeshInstance3D, delta: float) -> void:
	var speed: Vector3 = one["speed"]
	speed.y -= _PULL * delta
	node.global_position += speed * delta
	one["turn"] = (Quaternion(one["axis"] as Vector3, float(one["spin"]) * delta) * (one["turn"] as Quaternion)).normalized()
	if node.global_position.y < float(one["floor"]) and speed.y < 0.0:
		node.global_position.y = float(one["floor"])
		speed = Vector3(speed.x * 0.6, -speed.y * _BOUNCE, speed.z * 0.6)
		one["spin"] = float(one["spin"]) * 0.6
		if speed.y < 2.2:
			one["down"] = true
			one["rest"] = _rest_turn(one)
	one["speed"] = speed


## A gear on the floor tips over flat instead of stopping on its edge.
func _lie(one: Dictionary, delta: float) -> void:
	one["turn"] = (one["turn"] as Quaternion).slerp(one["rest"] as Quaternion, minf(delta * 14.0, 1.0)).normalized()


func _rest_turn(one: Dictionary) -> Quaternion:
	var turn: Quaternion = one["turn"]
	# Every part is modelled round its Y axis. Springs and bolts come to rest on their side.
	var up := turn * Vector3.UP
	var want := (Vector3.UP if up.y >= 0.0 else Vector3.DOWN) if bool(one["flat"]) else Vector3(up.x, 0.0, up.z)
	if want.length() < 0.05:
		want = Vector3.RIGHT
	return (Quaternion(up, want.normalized()) * turn).normalized()


## One gear on its own, for the end of the show.
static func gear(part: String, dept: String) -> MeshInstance3D:
	_load_parts()
	var node := MeshInstance3D.new()
	node.mesh = _mesh_of(part, dept)
	_dress(node, part, dept)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


static func _load_parts() -> void:
	if not _meshes.is_empty():
		return
	for scene: PackedScene in [_PARTS, _DEPT_GEARS]:
		var root := scene.instantiate()
		for found: Node in root.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(found.name)] = (found as MeshInstance3D).mesh
		root.free()


static func _mesh_of(part: String, dept: String) -> Mesh:
	if part != "badge":
		return _meshes[part]
	return _meshes.get("gear_" + dept, _meshes["gear_c"])


## A gear is bare metal with bright rivets and a painted dial.
static func _dress(node: MeshInstance3D, part: String, dept: String) -> void:
	if part == "badge":
		node.set_surface_override_material(0, _painted(node.mesh))
		return
	var metal := _STEEL
	var roll := randf()
	if part == "wheel" or part == "cogwheel":
		metal = _BRASS if roll < 0.25 else (_IRON if roll < 0.55 else _STEEL)
	elif part == "ring":
		metal = _COPPER if roll < 0.5 else _BRASS
	for surface: int in node.mesh.get_surface_count():
		var named := node.mesh.surface_get_material(surface)
		match named.resource_name if named != null else "metal":
			"dial":
				node.set_surface_override_material(surface, _paint(_PAINT.get(dept, _BRASS)))
			"trim":
				node.set_surface_override_material(surface, _paint(_CHROME))
			_:
				node.set_surface_override_material(surface, _paint(metal))


static func _paint(tint: Color) -> ShaderMaterial:
	var key := tint.to_html(false)
	if not _paints.has(key):
		if _shine == null:
			_shine = Shader.new()
			_shine.code = _SHINE
		var material := ShaderMaterial.new()
		material.shader = _shine
		material.set_shader_parameter("tint", tint)
		_paints[key] = material
	return _paints[key]


static func _painted(mesh: Mesh) -> ShaderMaterial:
	var key := mesh.get_rid()
	if not _paints.has(key):
		if _shine_painted == null:
			_shine_painted = Shader.new()
			_shine_painted.code = _SHINE_PAINTED
		var material := ShaderMaterial.new()
		material.shader = _shine_painted
		var own := mesh.surface_get_material(0) as BaseMaterial3D
		if own != null:
			material.set_shader_parameter("skin", own.albedo_texture)
		_paints[key] = material
	return _paints[key]
