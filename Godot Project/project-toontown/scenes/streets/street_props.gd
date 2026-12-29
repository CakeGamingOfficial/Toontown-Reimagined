extends Node

## InteractiveAnimatedProp for the hydrants, mailboxes, and trash cans on a
## street. Walking onto a block starts their idle reels. The prop tied to that
## block's battle cell buffs one gag track the way the original does: a hydrant
## is squirt, a mailbox is throw, and a trash can is toon-up.

const _PACKED := preload("res://scenes/boot/packed_file.gd")
const _POSE_MESH := preload("res://scenes/chars/pose_mesh.gd")
const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _CATALOG := "res://assets/streets/props/catalog.json"
## Every prop's corners in the order the reels store them. Godot shuffles the
## corners when it imports a street, and may shuffle them differently next time,
## so each mesh is matched against this when it loads.
const _REST := "res://assets/streets/props/rest.iprop"
const _BONUSES := "res://assets/streets/props/bonuses.json"

static var _catalog: Dictionary = {}
static var _catalog_loaded := false
static var _rest: Dictionary = {}
static var _rest_loaded := false
static var _orders: Dictionary = {}
static var _bonuses: Dictionary = {}
static var _bonuses_loaded := false
static var _clips: Dictionary = {}

var _props: Array[Prop] = []
var _sad_clock := 0.0
var _sad_at := 0
## If the prop being moved right now is on the screen.
var _seen := true
## How far a prop can reach from its middle.
const _ROOM := 10.0


class Prop extends RefCounted:
	var root: Node3D
	var key := ""
	var zone := ""
	var zone_node: Node
	var track := -1
	var meshes: Array[MeshInstance3D] = []
	var mode := ""
	var phase := ""
	var clip: Dictionary = {}
	var frame := 0.0
	var loops_left := 0
	var pause := 0.0
	var idle_index := -1
	var fight_index := 0
	var cheer_time := 0.0
	var shown := false
	var sad_on := false
	var label: Label3D
	var sound: AudioStreamPlayer3D
	## The mesh each part came with, as arrays for each surface.
	var base: Array[Array] = []
	## The pose the parts hold now: a clip, a frame in it, and its points and the next ones.
	var posed_clip: Dictionary = {}
	var posed_frame := -1
	var points: Array[PackedVector3Array] = []
	var next_points: Array[PackedVector3Array] = []
	## For each surface, the clip corner that each Godot vertex draws.
	var order: Array[PackedInt32Array] = []


static func attach(host: Node3D) -> void:
	if Engine.is_editor_hint() or host.get_node_or_null("StreetProps") != null:
		return
	var node := (load("res://scenes/streets/street_props.gd") as GDScript).new() as Node
	node.name = "StreetProps"
	host.add_child(node)


static func bonus_for(slug: String, zone: String) -> int:
	if not _bonuses_loaded:
		_bonuses_loaded = true
		if FileAccess.file_exists(_BONUSES):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_BONUSES))
			if parsed is Dictionary:
				_bonuses = parsed
	var street: Variant = _bonuses.get(slug, {})
	if not (street is Dictionary) or not (street as Dictionary).has(zone):
		return -1
	return int((street as Dictionary)[zone])


func _ready() -> void:
	_load_catalog()
	_load_rest()
	_collect(get_parent())


func _process(delta: float) -> void:
	if _props.is_empty():
		return
	# Each prop looks for a Cog building once a second, one after another. All of
	# them on the same frame was a hitch.
	_sad_clock += delta * _props.size()
	var looks := int(_sad_clock)
	_sad_clock -= looks
	var view: Array[Plane] = []
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		view = camera.get_frustum()
	for index in _props.size():
		var prop := _props[index]
		var refresh := prop.mode == "" or posmod(index - _sad_at, _props.size()) < looks
		if prop.root == null or not is_instance_valid(prop.root):
			continue
		var visible := prop.root.is_visible_in_tree()
		if not visible:
			prop.shown = false
			if prop.sound != null and prop.sound.playing:
				prop.sound.stop()
			continue
		if not prop.shown:
			prop.shown = true
			prop.mode = ""
		_choose_mode(prop, refresh)
		_seen = _in_view(view, prop.root.global_position)
		_advance(prop, delta)
	_sad_at = posmod(_sad_at + looks, _props.size())


## False when a prop is well off the screen. Its clip still runs, so it is in
## the right place when it comes back.
static func _in_view(view: Array[Plane], at: Vector3) -> bool:
	for side in view:
		if side.distance_to(at) > _ROOM:
			return false
	return true


func _load_catalog() -> void:
	if _catalog_loaded:
		return
	_catalog_loaded = true
	if not FileAccess.file_exists(_CATALOG):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_CATALOG))
	if parsed is Dictionary:
		_catalog = parsed


func _load_rest() -> void:
	if _rest_loaded:
		return
	_rest_loaded = true
	var file := FileAccess.open(_REST, FileAccess.READ)
	if file == null:
		return
	if file.get_buffer(8).slice(0, 6).get_string_from_ascii() != "IREST1":
		return
	for _key in file.get_32():
		var key := file.get_buffer(file.get_32()).get_string_from_utf8()
		var surfaces: Array = []
		for _surface in file.get_32():
			var count := file.get_32()
			var floats := file.get_buffer(count * 20).to_float32_array()
			var points := PackedVector3Array()
			var uvs := PackedVector2Array()
			points.resize(count)
			uvs.resize(count)
			for index in count:
				points[index] = Vector3(floats[index * 3], floats[index * 3 + 1], floats[index * 3 + 2])
				uvs[index] = Vector2(floats[count * 3 + index * 2], floats[count * 3 + index * 2 + 1])
			surfaces.append({"points": points, "uvs": uvs})
		_rest[key] = surfaces


## Which clip corner each vertex of this mesh draws. Empty when the mesh is not
## the prop the reels were made from. Copies of one prop share the answer.
static func _match_order(key: String, mesh: Mesh) -> Array[PackedInt32Array]:
	var none: Array[PackedInt32Array] = []
	var surfaces: Array = _rest.get(key, [])
	if surfaces.is_empty() or mesh.get_surface_count() < surfaces.size():
		return none
	var found: Array[PackedInt32Array] = []
	var stamp := key
	var drawn: Array = []
	for surface in surfaces.size():
		var arrays := mesh.surface_get_arrays(surface)
		if not (arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
			return none
		drawn.append(arrays)
		stamp += ":%d:%d" % [hash(arrays[Mesh.ARRAY_VERTEX]), hash(arrays[Mesh.ARRAY_TEX_UV])]
	if _orders.has(stamp):
		return _orders[stamp]
	for surface in surfaces.size():
		var rest: Dictionary = surfaces[surface]
		var row := _match_surface(rest["points"], rest["uvs"], drawn[surface][Mesh.ARRAY_VERTEX], drawn[surface][Mesh.ARRAY_TEX_UV])
		if row.is_empty():
			found.clear()
			break
		found.append(row)
	if found.is_empty():
		push_warning("Street prop %s does not match its reels, so it stays still." % key)
	_orders[stamp] = found
	return found


const _CELL := 0.02
const _MISS := 0.0001


## Corners that share a place and a texture spot always move together, so the
## first one stands for all of them.
static func _match_surface(points: PackedVector3Array, uvs: PackedVector2Array, verts: PackedVector3Array, vert_uvs: PackedVector2Array) -> PackedInt32Array:
	var row := PackedInt32Array()
	if points.size() != verts.size() or verts.size() != vert_uvs.size():
		return row
	var cells: Dictionary = {}
	var seen: Dictionary = {}
	for index in points.size():
		var twin := [points[index], uvs[index]]
		if seen.has(twin):
			continue
		seen[twin] = true
		var cell := Vector3i((points[index] / _CELL).floor())
		if not cells.has(cell):
			cells[cell] = []
		(cells[cell] as Array).append(index)
	row.resize(verts.size())
	for vertex in verts.size():
		var home := Vector3i((verts[vertex] / _CELL).floor())
		var best := -1
		var near := _MISS
		# The import rounds a little, so a corner can land one cell over.
		for reach: int in [0, 1]:
			for x in range(-reach, reach + 1):
				for y in range(-reach, reach + 1):
					for z in range(-reach, reach + 1):
						for index: int in cells.get(home + Vector3i(x, y, z), []):
							var gap := points[index].distance_squared_to(verts[vertex]) + uvs[index].distance_squared_to(vert_uvs[vertex])
							if gap < near:
								near = gap
								best = index
			if best >= 0 and near < 0.000001:
				break
		if best < 0:
			return PackedInt32Array()
		row[vertex] = best
	return row


func _collect(host: Node) -> void:
	if host == null:
		return
	var found: Array[Node] = []
	_find_props(host, found)
	for node in found:
		if not (node is Node3D):
			continue
		var key := _key_of(str(node.name))
		var row: Dictionary = _catalog.get(key, {})
		if row.is_empty():
			continue
		var prop := Prop.new()
		prop.root = node as Node3D
		prop.key = key
		prop.track = _track_of(key)
		prop.zone_node = _zone_node(node)
		if prop.zone_node != null:
			prop.zone = str(prop.zone_node.name)
		var verts: Array = row.get("verts", [])
		_take_meshes(node, prop.meshes, verts)
		if prop.meshes.is_empty():
			continue
		prop.order = _match_order(key, prop.meshes[0].mesh)
		if prop.order.is_empty():
			continue
		prop.label = _cheer_label(prop)
		prop.sound = ToonAudio.effect_3d()
		prop.sound.max_distance = 45.0
		prop.sound.unit_size = 45.0
		prop.root.add_child(prop.sound)
		_props.append(prop)


func _find_props(node: Node, found: Array[Node]) -> void:
	if str(node.name).to_lower().begins_with("interactive_prop_"):
		found.append(node)
		return
	for child in node.get_children():
		_find_props(child, found)


func _key_of(node_name: String) -> String:
	var low := node_name.to_lower()
	var mark := low.find("__")
	if mark < 0:
		return ""
	var tail := low.substr(mark + 2)
	# Godot numbers duplicate names, so the second mailbox is DNARoot2.
	var root := tail.find("_dnaroot")
	if root >= 0:
		tail = tail.substr(0, root)
	return tail


func _track_of(key: String) -> int:
	if key.ends_with("hydrant"):
		return 5
	if key.ends_with("mailbox"):
		return 4
	if key.ends_with("trashcan"):
		return 0
	return -1


func _zone_node(node: Node) -> Node:
	var current := node.get_parent()
	while current != null:
		var the_name := str(current.name)
		if the_name.length() == 4 and the_name.is_valid_int():
			return current
		current = current.get_parent()
	return null


func _take_meshes(node: Node, into: Array[MeshInstance3D], verts: Array) -> void:
	var the_name := str(node.name).to_lower()
	if the_name.contains("_med") or the_name.contains("_low"):
		if node is Node3D:
			(node as Node3D).visible = false
		return
	# The ground blot is a quad. It is not the prop the reel was baked from.
	var shadow := the_name.contains("dropshadow") or the_name.contains("drop_shadow")
	if not shadow and node is MeshInstance3D and _mesh_matches(node as MeshInstance3D, verts):
		into.append(node as MeshInstance3D)
	for child in node.get_children():
		_take_meshes(child, into, verts)


func _mesh_matches(mesh: MeshInstance3D, verts: Array) -> bool:
	if mesh.mesh == null or verts.is_empty() or mesh.mesh.get_surface_count() < verts.size():
		return false
	for index in verts.size():
		var arrays: Array = mesh.mesh.surface_get_arrays(index)
		var positions: Variant = arrays[Mesh.ARRAY_VERTEX]
		if not (positions is PackedVector3Array) or (positions as PackedVector3Array).size() != int(verts[index]):
			return false
	return true


func _cheer_label(prop: Prop) -> Label3D:
	var label := Label3D.new()
	label.name = "PropCheer"
	label.text = _word(prop.track)
	label.font = _GUI.sign_font()
	label.font_size = 64
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(0.0, 0.0, 1.0, 1.0)
	label.outline_size = 8
	label.outline_modulate = Color(0.0, 0.0, 0.2, 1.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The street root stands Panda up, so this node's local Z is world up.
	label.position = Vector3(0.0, 0.0, 3.0)
	label.visible = false
	prop.root.add_child(label)
	return label


func _word(track: int) -> String:
	if track == 0:
		return "Super Toon-Up!"
	if track == 4:
		return "Super Throw!"
	if track == 5:
		return "Super Squirt!"
	return ""


func _choose_mode(prop: Prop, refresh_sad: bool) -> void:
	var battle := _battle(prop.zone)
	if battle == "victory":
		if prop.mode != "victory":
			_enter(prop, "victory")
		return
	if battle == "fight":
		if prop.mode != "into" and prop.mode != "cheer":
			_enter(prop, "into")
		return
	if refresh_sad:
		prop.sad_on = _building_sad(prop.zone_node)
	if prop.sad_on:
		if prop.mode != "sad":
			_enter(prop, "sad")
		return
	if prop.mode != "idle":
		_enter(prop, "idle")


func _battle(zone: String) -> String:
	if zone == "":
		return ""
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return ""
	var district := int(suits.get("district_id"))
	var slug := str(suits.get("street_slug"))
	var state := ToonNet.latest("fights:%d:%s" % [district, slug])
	var rows: Array = state.get("rows", [])
	for item in rows:
		if not (item is Dictionary):
			continue
		var fight: Dictionary = item
		if str(fight.get("zone", "")) != zone:
			continue
		var the_name := str(fight.get("state", ""))
		if the_name == "reward":
			return "victory"
		if the_name == "faceoff" or the_name == "input" or the_name == "movie" or the_name == "reserves":
			return "fight"
	return ""


func _building_sad(zone: Node) -> bool:
	if zone == null:
		return false
	return _has_cog_building(zone)


func _has_cog_building(node: Node) -> bool:
	if node.has_meta("cog_building"):
		return true
	for child in node.get_children():
		if str(child.name).to_lower().begins_with("interactive_prop_"):
			continue
		if _has_cog_building(child):
			return true
	return false


func _enter(prop: Prop, mode: String) -> void:
	prop.mode = mode
	prop.phase = "clip"
	prop.frame = 0.0
	prop.loops_left = 0
	prop.pause = 0.0
	prop.cheer_time = 0.0
	if prop.label != null:
		prop.label.visible = false
	var row: Dictionary = _catalog.get(prop.key, {})
	if mode == "idle":
		_start_idle(prop, row)
	elif mode == "into":
		var into: Variant = row.get("into", {})
		if into is Dictionary and not (into as Dictionary).is_empty():
			_play(prop, into)
		else:
			_enter(prop, "cheer")
	elif mode == "cheer":
		prop.fight_index = 0
		_start_fight(prop, row)
	elif mode == "victory":
		var victory: Variant = row.get("victory", {})
		if victory is Dictionary and not (victory as Dictionary).is_empty():
			_play(prop, victory)
			prop.loops_left = 100000
	elif mode == "sad":
		var sad: Variant = row.get("sad", {})
		if sad is Dictionary and not (sad as Dictionary).is_empty():
			_play(prop, sad)
			prop.loops_left = 100000


func _start_idle(prop: Prop, row: Dictionary) -> void:
	var idles: Array = row.get("idles", [])
	if idles.is_empty():
		return
	var which := _pick_idle(idles.size())
	prop.idle_index = which
	var info: Dictionary = idles[which]
	var min_loop := int(info.get("min_loop", 1))
	var max_loop := int(info.get("max_loop", min_loop))
	prop.loops_left = randi_range(mini(min_loop, max_loop), maxi(min_loop, max_loop))
	prop.phase = "clip"
	_play(prop, info)


func _start_fight(prop: Prop, row: Dictionary) -> void:
	var fights: Array = row.get("fights", [])
	if fights.is_empty():
		return
	if prop.fight_index >= fights.size():
		prop.fight_index = 0
		prop.cheer_time = 0.0
	_play(prop, fights[prop.fight_index])


func _pick_idle(count: int) -> int:
	# chooseIdleAnimToRun. Earlier idles are twice as likely as the next one.
	if count <= 1:
		return 0
	var span := (1 << count) - 1
	var roll := randi_range(1, span)
	var cursor := 0
	for index in count:
		cursor += 1 << (count - 1 - index)
		if roll <= cursor:
			return index
	return count - 1


func _play(prop: Prop, info: Dictionary) -> void:
	var file_name := str(info.get("file", ""))
	var path := "res://assets/streets/props/%s/%s.iprop" % [prop.key, file_name]
	prop.clip = _read_clip(path)
	prop.frame = 0.0
	_pose(prop, 0)
	if prop.sound != null:
		prop.sound.stop()
	if bool(info.get("sound", false)):
		var heard := "res://assets/streets/props/%s/%s.ogg" % [prop.key, file_name]
		var stream := ToonAudio.stream(heard)
		if stream != null:
			prop.sound.stream = stream
			prop.sound.play()


func _advance(prop: Prop, delta: float) -> void:
	if prop.mode == "cheer" and prop.label != null:
		prop.cheer_time += delta
		prop.label.visible = prop.cheer_time < 4.0
		prop.label.position.z = lerpf(3.0, 7.0, clampf(prop.cheer_time / 4.0, 0.0, 1.0))
	if prop.phase == "pause":
		# It may have come back on the screen since its clip ended.
		_pose(prop, prop.frame)
		prop.pause -= delta
		if prop.pause <= 0.0:
			var row: Dictionary = _catalog.get(prop.key, {})
			_start_idle(prop, row)
		return
	var frames: Array = prop.clip.get("frames", [])
	if frames.is_empty():
		return
	var fps := float(prop.clip.get("fps", 24.0))
	prop.frame += delta * fps
	if prop.frame < float(frames.size()):
		_pose(prop, prop.frame)
		return
	if prop.loops_left > 1:
		prop.loops_left -= 1
		prop.frame = fmod(prop.frame, float(frames.size()))
		_pose(prop, prop.frame)
		return
	_finish_clip(prop)


func _finish_clip(prop: Prop) -> void:
	var row: Dictionary = _catalog.get(prop.key, {})
	if prop.mode == "into":
		_enter(prop, "cheer")
		return
	if prop.mode == "cheer":
		prop.fight_index += 1
		_start_fight(prop, row)
		return
	if prop.mode == "victory" or prop.mode == "sad":
		prop.frame = 0.0
		_pose(prop, 0)
		prop.loops_left = 100000
		return
	if prop.mode != "idle":
		return
	var idles: Array = row.get("idles", [])
	if prop.phase == "clip" and prop.idle_index >= 0 and prop.idle_index < idles.size():
		var info: Dictionary = idles[prop.idle_index]
		var settle := str(info.get("settle", ""))
		if settle != "":
			prop.phase = "settle"
			prop.loops_left = 1
			_play(prop, {"file": settle, "sound": true})
			return
		_begin_pause(prop, info)
		return
	if prop.phase == "settle" and prop.idle_index >= 0 and prop.idle_index < idles.size():
		_begin_pause(prop, idles[prop.idle_index])
		return
	_start_idle(prop, row)


func _begin_pause(prop: Prop, info: Dictionary) -> void:
	var low := int(info.get("min_pause", 0))
	var high := int(info.get("max_pause", low))
	prop.phase = "pause"
	prop.pause = float(randi_range(mini(low, high), maxi(low, high)))
	if prop.sound != null:
		prop.sound.stop()


## The meshes are only made again when the clip moves on a frame. The graphics
## card slides between frames.
func _pose(prop: Prop, cursor: float) -> void:
	var frames: Array = prop.clip.get("frames", [])
	if frames.is_empty() or not _seen:
		return
	var last := frames.size() - 1
	var index := clampi(int(cursor), 0, last)
	if index != prop.posed_frame or not is_same(prop.clip, prop.posed_clip):
		_make_pose(prop, frames, index, mini(index + 1, last))
	var amount := cursor - float(index)
	for mesh in prop.meshes:
		if is_instance_valid(mesh):
			_POSE_MESH.slide(mesh, amount)


func _make_pose(prop: Prop, frames: Array, index: int, after: int) -> void:
	if prop.base.is_empty():
		_keep_base(prop)
	var following := index == prop.posed_frame + 1 and is_same(prop.clip, prop.posed_clip)
	prop.points = prop.next_points if following else _corners(prop, frames[index])
	prop.next_points = _corners(prop, frames[after])
	prop.posed_clip = prop.clip
	prop.posed_frame = index
	for at in prop.meshes.size():
		var mesh := prop.meshes[at]
		if not is_instance_valid(mesh) or mesh.mesh == null:
			continue
		var base := prop.base[at]
		var posed := ArrayMesh.new()
		_POSE_MESH.prepare(posed)
		for surface in mini(prop.points.size(), base.size()):
			var arrays: Array = base[surface]
			var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
			arrays[Mesh.ARRAY_VERTEX] = prop.points[surface]
			_POSE_MESH.add(posed, arrays, prop.next_points[surface], normals if normals is PackedVector3Array else PackedVector3Array())
			var material := mesh.mesh.surface_get_material(surface)
			if material != null:
				posed.surface_set_material(surface, material)
		mesh.mesh = posed


func _keep_base(prop: Prop) -> void:
	for mesh in prop.meshes:
		var surfaces: Array = []
		if is_instance_valid(mesh) and mesh.mesh != null:
			for surface in mesh.mesh.get_surface_count():
				var arrays: Array = mesh.mesh.surface_get_arrays(surface)
				# A slide needs normals. One that has none gets plain ones.
				if not arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
					var plain := PackedVector3Array()
					plain.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
					plain.fill(Vector3.UP)
					arrays[Mesh.ARRAY_NORMAL] = plain
				surfaces.append(arrays)
		prop.base.append(surfaces)


## One frame of the clip with its corners in the order the mesh has them.
func _corners(prop: Prop, frame: Array) -> Array[PackedVector3Array]:
	var found: Array[PackedVector3Array] = []
	for surface in frame.size():
		var points: PackedVector3Array = frame[surface]
		found.append(_gather(points, prop.order[surface]) if surface < prop.order.size() else points)
	return found


## The street import keeps the shape and shuffles the corner order. order[i] is
## the clip corner that vertex i draws.
func _gather(src: PackedVector3Array, order: PackedInt32Array) -> PackedVector3Array:
	if order.size() != src.size():
		return src
	var dst := PackedVector3Array()
	dst.resize(src.size())
	for i in src.size():
		dst[i] = src[order[i]]
	return dst


static func _read_clip(path: String) -> Dictionary:
	if _clips.has(path):
		return _clips[path]
	var empty := {"fps": 24.0, "frames": []}
	if not FileAccess.file_exists(path):
		_clips[path] = empty
		return empty
	var file: _PACKED = _PACKED.open(path)
	if file == null:
		_clips[path] = empty
		return empty
	var magic := file.get_buffer(8)
	if magic.slice(0, 6).get_string_from_ascii() != "IPROP2":
		file.close()
		_clips[path] = empty
		return empty
	var frame_count := file.get_32()
	var fps := file.get_float()
	var surface_count := file.get_32()
	# Each surface is stored as its vertex count, then every frame of that surface.
	var packed: Array = []
	packed.resize(surface_count)
	for surface in surface_count:
		var count := file.get_32()
		var surface_frames: Array = []
		surface_frames.resize(frame_count)
		for frame_index in frame_count:
			var positions := file.get_buffer(count * 12).to_vector3_array()
			surface_frames[frame_index] = positions
		packed[surface] = surface_frames
	var frames: Array = []
	frames.resize(frame_count)
	for frame_index in frame_count:
		var surfaces: Array = []
		surfaces.resize(surface_count)
		for surface in surface_count:
			surfaces[surface] = packed[surface][frame_index]
		frames[frame_index] = surfaces
	file.close()
	var clip := {"fps": fps, "frames": frames}
	_clips[path] = clip
	return clip
