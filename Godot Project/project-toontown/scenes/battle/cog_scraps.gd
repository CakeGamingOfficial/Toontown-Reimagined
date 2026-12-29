extends Node3D

## The metal that flies out of a Cog as it is defeated: gears, springs, nuts and bolts. They
## tumble, fall, bounce on the floor and come to rest, and shrink away when their time is up.
## The battle says when, on the original's timing, and this does the rest.

const _PARTS := preload("res://assets/battle/props/cog_scraps.glb")
## Gears are most of it. The other names come up less often.
const _GEARS: Array[String] = ["wheel", "wheel", "cogwheel", "cogwheel", "ring"]
const _BITS: Array[String] = ["spring", "bolt", "nut"]
const _SIZE := {"wheel": 0.52, "cogwheel": 0.42, "ring": 0.46, "spring": 0.34, "bolt": 0.3, "nut": 0.3}
## Half of what a part is thick, so it lies on the floor and not in it.
const _THICK := {"wheel": 0.17, "cogwheel": 0.15, "ring": 0.1, "spring": 0.5, "bolt": 0.45, "nut": 0.2}
const _STEEL := Color(0.62, 0.65, 0.72)
const _IRON := Color(0.36, 0.35, 0.45)
const _BRASS := Color(0.88, 0.66, 0.26)
const _COPPER := Color(0.8, 0.45, 0.28)
## Some of the gears are painted in the colour of the Cog's department.
const _PAINT := {
	"c": Color(0.62, 0.38, 0.24),
	"l": Color(0.3, 0.44, 0.78),
	"m": Color(0.24, 0.66, 0.44),
	"s": Color(0.74, 0.26, 0.46),
	"p": Color(0.3, 0.68, 0.8),
}
const _PULL := 30.0
const _BOUNCE := 0.42
const _SHRINK := 0.35

static var _meshes: Dictionary = {}
static var _paints: Dictionary = {}

var _flying: Array[Dictionary] = []


## A spray out of the Cog's chest. push is how hard it goes out and lift how hard it goes up.
func throw(count: int, from: Vector3, ground: float, dept: String, push: float, lift: float, size: float, life: float) -> void:
	_load_parts()
	for _index in count:
		var part: String = _GEARS.pick_random() if randf() < 0.72 else _BITS.pick_random()
		if not _meshes.has(part):
			continue
		var node := MeshInstance3D.new()
		node.mesh = _meshes[part]
		node.material_override = _paint(part, dept)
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
			"floor": ground + float(_THICK[part]) * big,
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


static func _load_parts() -> void:
	if not _meshes.is_empty():
		return
	var root := _PARTS.instantiate()
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(found.name)] = (found as MeshInstance3D).mesh
	root.free()


static func _paint(part: String, dept: String) -> StandardMaterial3D:
	var tint := _STEEL
	var roll := randf()
	if part == "wheel" or part == "cogwheel":
		tint = _PAINT.get(dept, _BRASS) if roll < 0.3 else (_BRASS if roll < 0.55 else (_IRON if roll < 0.8 else _STEEL))
	elif part == "ring":
		tint = _COPPER if roll < 0.5 else _BRASS
	var key := tint.to_html(false)
	if not _paints.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.metallic = 0.35
		material.metallic_specular = 0.8
		material.roughness = 0.34
		material.rim_enabled = true
		material.rim = 0.45
		material.rim_tint = 0.4
		_paints[key] = material
	return _paints[key]
