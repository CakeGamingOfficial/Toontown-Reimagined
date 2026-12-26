extends Node3D

## A baked classic character. The glb is the standing pose, and each clip
## file is a TWALK3 bank of posed vertices plus the joints that follow them.

var model_path := ""
var clip_prefix := ""
var idle_name := "wait"
var walk_name := "walk"
## Extra yaw on the imported model when its face is not the actor's -Z.
## look_at already aims -Z along the way he is walking.
var model_yaw := 0.0

var _banks: Dictionary = {}
var _gltf: AnimationPlayer
var _gltf_clip := ""
## A closed-lid card sits over the open eyes. Only one of them shows at a time.
var _lids: Array[MeshInstance3D] = []
var _open_eyes: Array[MeshInstance3D] = []
var _shut := false
var _blink_at := 0

const _LID_PARTS: Array[String] = ["eyesclose", "blink"]
const _OPEN_PARTS: Array[String] = ["eyes", "eyesopen", "eyespupil", "pupil_left", "pupil_right"]


func _ready() -> void:
	if model_path == "":
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		return
	model.rotation.y = model_yaw
	add_child(model)
	_gltf = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _gltf == null:
		for clip_name in [idle_name, walk_name]:
			_banks[clip_name] = _read_bank(clip_prefix + "." + clip_name)
	_rename_ears(self)
	_show_both_sides()
	_seat_pupils()
	_find_lids()


func _find_lids() -> void:
	for child in find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if _LID_PARTS.has(String(part.name)):
			_lids.append(part)
		elif _OPEN_PARTS.has(String(part.name)):
			_open_eyes.append(part)
	_blink_at = Time.get_ticks_msec() + randi_range(500, 4000)
	_shut = true
	_set_shut(false)


func _tick_blink() -> void:
	if _lids.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now < _blink_at:
		return
	_set_shut(not _shut)
	_blink_at = now + (120 if _shut else randi_range(1500, 6000))


func _set_shut(shut: bool) -> void:
	if _lids.is_empty() or shut == _shut:
		return
	_shut = shut
	for part in _lids:
		part.visible = shut
	for part in _open_eyes:
		part.visible = not shut


func pose(clip_name: String, elapsed: float, rate: float, loop: bool) -> void:
	_tick_blink()
	if _gltf != null:
		_play_gltf(clip_name, rate, loop)
		return
	var bank: Dictionary = _banks.get(clip_name, {})
	var frames := int(bank.get("frames", 0))
	var clips: Array = bank.get("clips", [])
	if frames <= 1 or clips.is_empty():
		return
	var cursor := elapsed * 24.0 * absf(rate)
	if rate < 0.0:
		cursor = float(frames - 1) - cursor
	if loop and rate > 0.0:
		cursor = fposmod(cursor, float(frames))
	else:
		cursor = clampf(cursor, 0.0, float(frames - 1))
	var frame := mini(int(cursor), frames - 1)
	var following := frame
	var blend := 0.0
	if loop and rate > 0.0:
		following = (frame + 1) % frames
		blend = cursor - float(frame)
	elif frame < frames - 1:
		following = frame + 1
		blend = cursor - float(frame)
	_apply_pose(clips, bank.get("joints", []), frame, following, blend)


func clip_length(clip_name: String) -> float:
	if _gltf == null or not _gltf.has_animation(clip_name):
		return 0.0
	var anim := _gltf.get_animation(clip_name)
	if anim == null:
		return 0.0
	return anim.length


func _play_gltf(clip_name: String, rate: float, loop: bool) -> void:
	if not _gltf.has_animation(clip_name):
		return
	if _gltf_clip != clip_name:
		_gltf_clip = clip_name
		var anim := _gltf.get_animation(clip_name)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
		_gltf.play(clip_name)
	_gltf.speed_scale = absf(rate)


func _rename_ears(node: Node) -> void:
	if String(node.name).begins_with("sphere3"):
		node.name = "sphere3"
	for child in node.get_children():
		_rename_ears(child)


func _show_both_sides() -> void:
	var seen: Array[Material] = []
	for child in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var part := String(mesh_node.name)
		for index in mesh_node.mesh.get_surface_count():
			var material := mesh_node.mesh.surface_get_material(index)
			if material == null or material in seen:
				continue
			seen.append(material)
			if material is BaseMaterial3D:
				var standard := material as BaseMaterial3D
				standard.cull_mode = BaseMaterial3D.CULL_DISABLED
				if part == "eyes" or part.begins_with("pupil"):
					standard.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
					standard.render_priority = 2 if part.begins_with("pupil") else 1


func _seat_pupils() -> void:
	for part in ["pupilL", "pupilR"]:
		var card := _find(self, part) as MeshInstance3D
		if card == null:
			continue
		card.position.y += 0.02
		card.sorting_offset = 0.02


## A whole body is too much to rebuild on every drawn frame, so each half step
## of the 24 fps clip is built once and kept. The joints use the same half step.
func _apply_pose(clips: Array, joints: Array, frame: int, following: int, fraction: float) -> void:
	var half := 1 if fraction >= 0.5 else 0
	var blend := 0.5 * float(half)
	for clip in clips:
		var record: Dictionary = clip
		var instance := record["instance"] as MeshInstance3D
		if not is_instance_valid(instance):
			continue
		var built: Dictionary = record["built"]
		var still: bool = record["still"]
		var key := 0 if still else frame * 2 + half
		if not built.has(key):
			built[key] = _build_pose(record, 0 if still else frame, following, 0.0 if still else blend)
		var posed: ArrayMesh = built[key]
		if posed != null and instance.mesh != posed:
			instance.mesh = posed
	for joint in joints:
		var record: Dictionary = joint
		var node := record["node"] as Node3D
		if not is_instance_valid(node):
			continue
		var frames: Array = record["frames"]
		var posed_frame: Transform3D = frames[frame % frames.size()]
		if blend > 0.001:
			var nxt: Transform3D = frames[following % frames.size()]
			posed_frame.origin = posed_frame.origin.lerp(nxt.origin, blend)
			posed_frame.basis = Basis(
				posed_frame.basis.x.lerp(nxt.basis.x, blend),
				posed_frame.basis.y.lerp(nxt.basis.y, blend),
				posed_frame.basis.z.lerp(nxt.basis.z, blend)
			)
		node.transform = posed_frame


func _build_pose(record: Dictionary, frame: int, following: int, blend: float) -> ArrayMesh:
	var original := record["original"] as Mesh
	var surfaces: Array = record["surfaces"]
	var posed := ArrayMesh.new()
	for surface_index in surfaces.size():
		var surface: Dictionary = surfaces[surface_index]
		var frames: Array = surface["frames"]
		if frames.is_empty():
			continue
		var positions: PackedVector3Array = frames[frame % frames.size()]
		if blend > 0.001:
			var nxt: PackedVector3Array = frames[following % frames.size()]
			var mixed := PackedVector3Array()
			mixed.resize(positions.size())
			for index in positions.size():
				mixed[index] = positions[index].lerp(nxt[index], blend)
			positions = mixed
		var uvs: PackedVector2Array = surface["uv"]
		if positions.is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		if uvs.size() == positions.size():
			arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_NORMAL] = _face_normals(positions)
		posed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		if surface_index < original.get_surface_count():
			posed.surface_set_material(posed.get_surface_count() - 1, original.surface_get_material(surface_index))
	return posed if posed.get_surface_count() > 0 else null


func _face_normals(positions: PackedVector3Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(positions.size())
	var index := 0
	while index + 2 < positions.size():
		var edge_a := positions[index + 1] - positions[index]
		var edge_b := positions[index + 2] - positions[index]
		var normal := edge_a.cross(edge_b)
		if normal.length_squared() < 0.000001:
			normal = Vector3.UP
		else:
			normal = normal.normalized()
		normals[index] = normal
		normals[index + 1] = normal
		normals[index + 2] = normal
		index += 3
	return normals


func _read_bank(path: String) -> Dictionary:
	var clips: Array = []
	var joints: Array = []
	if not FileAccess.file_exists(path):
		return {"clips": clips, "joints": joints, "frames": 0}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"clips": clips, "joints": joints, "frames": 0}
	var taken: Array[MeshInstance3D] = []
	var magic := file.get_buffer(8)
	if magic.slice(0, 6).get_string_from_ascii() != "TWALK3":
		file.close()
		return {"clips": clips, "joints": joints, "frames": 0}
	var frame_count := file.get_32()
	var node_count := file.get_32()
	for _node_index in node_count:
		var name_len := file.get_16()
		var node_name := file.get_buffer(name_len).get_string_from_utf8()
		var surface_count := file.get_32()
		var surfaces: Array = []
		for _surface_index in surface_count:
			var vertex_count := file.get_32()
			var has_uv := file.get_8()
			var uvs := PackedVector2Array()
			if has_uv != 0:
				uvs.resize(vertex_count)
				for index in vertex_count:
					uvs[index] = Vector2(file.get_float(), file.get_float())
			var frames: Array = []
			for _frame_index in frame_count:
				var positions := PackedVector3Array()
				positions.resize(vertex_count)
				for index in vertex_count:
					positions[index] = Vector3(file.get_float(), file.get_float(), file.get_float())
				frames.append(positions)
			surfaces.append({"uv": uvs, "frames": frames})
		if surfaces.is_empty():
			continue
		var instance := _find_mesh(node_name, surfaces, taken)
		if instance == null:
			continue
		taken.append(instance)
		clips.append({
			"instance": instance,
			"original": instance.mesh,
			"surfaces": surfaces,
			"built": {},
			# A part that never changes shape only needs one mesh and its joint.
			"still": _holds_still(surfaces),
		})
	var joint_count := file.get_32()
	for _joint_index in joint_count:
		var name_len := file.get_16()
		var joint_name := file.get_buffer(name_len).get_string_from_utf8()
		var bind_cells := PackedFloat32Array()
		bind_cells.resize(16)
		for cell in 16:
			bind_cells[cell] = file.get_float()
		var frames: Array = []
		for _frame_index in frame_count:
			var cells := PackedFloat32Array()
			cells.resize(16)
			for cell in 16:
				cells[cell] = file.get_float()
			frames.append(_transform_from_panda(cells))
		var joint := _find(self, joint_name) as Node3D
		if joint != null and not frames.is_empty():
			joints.append({
				"node": joint,
				"frames": frames,
			})
	file.close()
	return {"clips": clips, "joints": joints, "frames": frame_count}


func _transform_from_panda(cells: PackedFloat32Array) -> Transform3D:
	var x := Vector3(cells[0], cells[1], cells[2])
	var y := Vector3(cells[4], cells[5], cells[6])
	var z := Vector3(cells[8], cells[9], cells[10])
	var origin := Vector3(cells[12], cells[13], cells[14])
	return Transform3D(Basis(x, y, z), origin)


## A part's mesh often shares its name with the joint that holds it. Godot adds
## a number to the second one, so "daisyduck" is imported as "daisyduck2". Match
## on the name without that number, and on the shape the clip was made from.
func _find_mesh(wanted: String, surfaces: Array, taken: Array[MeshInstance3D]) -> MeshInstance3D:
	for child in find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		var title := String(part.name)
		if part.mesh == null or taken.has(part) or not title.begins_with(wanted):
			continue
		var extra := title.substr(wanted.length())
		if extra != "" and not extra.is_valid_int():
			continue
		if part.mesh.get_surface_count() != surfaces.size():
			continue
		return part
	return null


func _holds_still(surfaces: Array) -> bool:
	for surface: Dictionary in surfaces:
		var frames: Array = surface["frames"]
		if frames.is_empty():
			continue
		var first: PackedVector3Array = frames[0]
		for step in range(1, frames.size(), maxi(frames.size() / 6, 1)):
			var later: PackedVector3Array = frames[step]
			for index in range(0, first.size(), 7):
				if first[index].distance_squared_to(later[index]) > 0.000001:
					return false
	return true


func _find(node: Node, wanted: String) -> Node:
	if node.name == wanted:
		return node
	for child in node.get_children():
		var found := _find(child, wanted)
		if found:
			return found
	return null
