extends RefCounted

## Stands a Goon up and plays its walk, its fall and its getting up. goon.glb is Y-up and faces +Z.
## Goon.initGoon turns the model half way round, and so does stand().

const _LIGHT := preload("res://scenes/chars/painted_light.gd")
## walk, collapse and recovery. Every joint, one pose a frame.
const _CLIP := "res://assets/cog_hq/goon_%s.json"
## GoonGlobals.ANIM_WALK_RATE. The clip plays at velocity / (rate * scale).
const _WALK_RATE := 2.8

## Clip name to {"fps", "joints"}, shared by every Goon. "joints" holds one
## Transform3D a frame for each joint name.
static var _clips: Dictionary = {}

## Goon model to its joints by name.
var _bound: Dictionary = {}
var _ages: Dictionary = {}


## z_up is for a Goon hung from the imported Factory map, which keeps Panda's
## axes: forward is +Y and up is +Z. Otherwise forward is -Z.
static func stand(mesh: Node3D, z_up: bool, scale: float, kind: String = "pg") -> void:
	var turn := Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)
	if z_up:
		turn = Basis(Vector3.LEFT, Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0))
	mesh.basis = turn.scaled(Vector3.ONE * scale)
	one_hat(mesh, kind)
	_LIGHT.use(mesh)


static func one_hat(mesh: Node3D, kind: String = "pg") -> void:
	_hide(mesh, "hard_hat" if kind == "sg" else "security_hat")


func walk(mesh: Node3D, speed: float, scale: float, delta: float) -> void:
	if mesh == null or not mesh.is_visible_in_tree():
		return
	var key := mesh.get_instance_id()
	var age := float(_ages.get(key, 0.0)) + delta * speed / (_WALK_RATE * maxf(scale, 0.01))
	_ages[key] = age
	pose(mesh, "walk", age, true)


## Puts the Goon where the clip is after this many seconds.
func pose(mesh: Node3D, clip: String, time: float, looping: bool) -> void:
	if mesh == null:
		return
	var book := _clip(clip)
	var joints: Dictionary = book["joints"]
	var key := mesh.get_instance_id()
	if not _bound.has(key):
		var fresh: Dictionary = {}
		_bind(mesh, joints, fresh)
		_bound[key] = fresh
	var frame := int(maxf(time, 0.0) * float(book["fps"]))
	var bones: Dictionary = _bound[key]
	for joint: String in bones:
		var poses: Array[Transform3D] = joints[joint]
		var node: Node3D = bones[joint]
		node.transform = poses[frame % poses.size() if looping else mini(frame, poses.size() - 1)]


static func _clip(clip: String) -> Dictionary:
	if _clips.has(clip):
		return _clips[clip]
	var joints: Dictionary = {}
	var fps := 24.0
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_CLIP % clip))
	if parsed is Dictionary:
		var book: Dictionary = parsed
		fps = float(book.get("fps", 24.0))
		var raw: Dictionary = book.get("joints", {})
		for joint: String in raw:
			var poses: Array[Transform3D] = []
			for cells: Array in raw[joint]:
				poses.append(Transform3D(Basis(_spot(cells, 0), _spot(cells, 4), _spot(cells, 8)), _spot(cells, 12)))
			joints[joint] = poses
	_clips[clip] = {"fps": fps, "joints": joints}
	return _clips[clip]


static func _spot(cells: Array, at: int) -> Vector3:
	return Vector3(float(cells[at]), float(cells[at + 1]), float(cells[at + 2]))


static func _bind(node: Node, joints: Dictionary, bones: Dictionary) -> void:
	if node is Node3D and joints.has(String(node.name)):
		bones[String(node.name)] = node
	for child in node.get_children():
		_bind(child, joints, bones)


static func _hide(node: Node, piece: String) -> void:
	if String(node.name).begins_with(piece) and node is Node3D:
		(node as Node3D).visible = false
	for child in node.get_children():
		_hide(child, piece)
