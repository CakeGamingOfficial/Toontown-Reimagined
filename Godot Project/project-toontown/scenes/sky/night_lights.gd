extends Node3D

## What comes on in the evening: window glass and lamp bulbs, a ball of light around each
## streetlamp, and fireflies where there is grass. The light the lamps throw on the town around
## them is part of town_night.gdshader. day_cycle.gd says how bright it all is.
##
## The town is looked over a little every frame, because streets are still being put together
## when a Toon arrives, and buildings and decorations change later.

const _GLOW := preload("res://scenes/sky/night_glow.gdshader")
const _GLOW_SHEET := preload("res://scenes/sky/night_glow_sheet.gdshader")
const _HALO := preload("res://scenes/sky/lamp_halo.gdshader")
const _FLIES := preload("res://scenes/sky/fireflies.gdshader")
## Lanterns that are part of a bigger mesh, from tools/sky/find_lanterns.gd.
const _LANTERNS := "res://assets/sky/lanterns.json"
const _LIT := "res://assets/sky/lit/%s"
## The pictures lamps are painted on, and how far up the picture the light is.
const _LAMPS := {
	"toontown_central_83.png": 0.9, "the_burrrgh_69.png": 0.88, "donalds_dreamland_7.png": 0.82,
	"prop_post_one_light_0.png": 0.8, "prop_DL_post_one_light_0.png": 0.8,
	"minnies_melodyland_69.png": 0.86, "prop_MM_flute_lamp_0.png": 0.84,
	"daisy_gardens_21.png": 0.72, "prop_DG_flower_lamp1_0.png": 0.66,
	"donalds_dock_66.png": 0.42, "goofy_speedway_33.png": 0.84,
}
const _NAMES: Array[String] = ["lamp", "light", "lantern"]
## As many lamps as town_night.gdshader has room for.
const _MOST := 24
const _FAR := 150.0
const _LOOK := 260
const _OVER := 91
const _FLY_PLACES: Array[String] = ["ff", "aa"]

## The pictures that have a lit one, by file name. A Dictionary, so asking costs nothing.
static var _pictures: Dictionary = {}
static var _lanterns: Dictionary = {}

var _glows: Array[ShaderMaterial] = []
var _paints: Dictionary = {}
var _sheets: Dictionary = {}
var _queue: Array[Node] = []
var _known: Dictionary = {}
var _posts: Array[Node3D] = []
var _heads: Dictionary = {}
var _spots := PackedVector3Array()
var _spots_known := false
var _halos: MultiMeshInstance3D
var _halo_paint: ShaderMaterial
var _flies: MultiMeshInstance3D
var _fly_paint: ShaderMaterial
var _bright := 0.0
var _wait := 0.0
var _rest := 0.0


func follow(host: Node3D, camera: Camera3D, bright: float, town: ShaderMaterial, kind: String) -> void:
	visible = bright > 0.002
	if not visible:
		if _bright > 0.0:
			_shine(0.0, town)
		return
	if not _spots_known:
		_spots_known = true
		_read_lanterns(host.scene_file_path.get_file().get_basename())
	_look_around(host)
	if not is_equal_approx(_bright, bright):
		_shine(bright, town)
	_wait -= get_process_delta_time()
	if _wait <= 0.0 and camera != null:
		_wait = 0.15
		_light_near(camera.global_position, town)
	_fly(host, camera, kind)


func _read_lanterns(place: String) -> void:
	if _lanterns.is_empty():
		var book: Variant = JSON.parse_string(FileAccess.get_file_as_string(_LANTERNS))
		if book is Dictionary:
			_lanterns = book
	for spot: Array in _lanterns.get(place, []):
		_spots.append(Vector3(spot[0], spot[1], spot[2]))


func put_out() -> void:
	visible = false
	_shine(0.0, null)


func _shine(bright: float, town: ShaderMaterial) -> void:
	_bright = bright
	for glow in _glows:
		glow.set_shader_parameter("glow", bright)
	if _halo_paint != null:
		_halo_paint.set_shader_parameter("glow", bright)
	if _fly_paint != null:
		_fly_paint.set_shader_parameter("glow", bright)
	if bright <= 0.0 and town != null:
		town.set_shader_parameter("lamp_count", 0)


## A few hundred things a frame, then a rest, then all over again.
func _look_around(host: Node3D) -> void:
	if _queue.is_empty():
		_rest -= get_process_delta_time()
		if _rest > 0.0:
			return
		_rest = 4.0
		# A race keeps its sky apart from its road.
		_queue.append(host.get_meta("night_town", host))
	for turn in _LOOK:
		if _queue.is_empty():
			return
		var node: Variant = _queue.pop_back()
		if not is_instance_valid(node):
			continue
		var seen := node as Node
		if seen is Control or seen is ToonActor or seen == self:
			continue
		if seen is MeshInstance3D:
			_dress(seen as MeshInstance3D)
		elif seen.is_in_group("night_lamp") and not _heads.has(seen):
			_posts.append(seen as Node3D)
			_heads[seen] = Vector3.ZERO
		_queue.append_array(seen.get_children())


func _dress(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null:
		return
	var count := mesh.mesh.get_surface_count()
	# A street sweeps the meshes it has joined together, so the shape can change later.
	var key := mesh.mesh.get_rid().get_id() + count
	if int(_known.get(mesh.get_instance_id(), 0)) == key:
		return
	_known[mesh.get_instance_id()] = key
	for surface in count:
		var paint := mesh.get_active_material(surface)
		var glow: ShaderMaterial = null
		if paint is BaseMaterial3D:
			var picture := (paint as BaseMaterial3D).albedo_texture
			var file := picture.resource_path.get_file() if picture != null else ""
			if file == "":
				continue
			if _LAMPS.has(file):
				_note_lamp(mesh, float(_LAMPS[file]))
			glow = _glow_for(file, (paint as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED)
		elif paint is ShaderMaterial and paint.has_meta("night_rows"):
			_dress_sheet(paint as ShaderMaterial)
			continue
		if glow == null:
			continue
		if count == 1:
			if mesh.material_overlay == null:
				mesh.material_overlay = glow
		else:
			_add_skin(mesh, surface, glow)


## A mesh with several pictures gets the glow over just the one part of it.
func _add_skin(mesh: MeshInstance3D, surface: int, glow: ShaderMaterial) -> void:
	var part := ArrayMesh.new()
	part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.mesh.surface_get_arrays(surface))
	var skin := MeshInstance3D.new()
	skin.name = "NightGlow"
	skin.mesh = part
	skin.material_override = glow
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	skin.set_meta("night_glow", true)
	mesh.add_child(skin)


## A street's joined pictures, from street_paint.gd: the glow is one more pass over them.
func _dress_sheet(paint: ShaderMaterial) -> void:
	if paint.next_pass != null:
		return
	var names: Dictionary = paint.get_meta("night_rows")
	var rows := PackedInt32Array()
	rows.resize(64)
	rows.fill(-1)
	var images: Array[Image] = []
	for layer: int in names:
		var file := str(names[layer])
		if layer < 64 and _has(file):
			var image := (load(_LIT % file) as Texture2D).get_image()
			if image.is_compressed():
				image.decompress()
			image.convert(Image.FORMAT_RGBA8)
			image.resize(512, 512, Image.INTERPOLATE_BILINEAR)
			image.generate_mipmaps()
			rows[layer] = images.size()
			images.append(image)
	if images.is_empty():
		return
	var both := paint.shader.code.contains("cull_disabled")
	var key := "%s %s %s" % [rows, names, both]
	if not _sheets.has(key):
		var stack := Texture2DArray.new()
		stack.create_from_images(images)
		var glow := _new_glow(_GLOW_SHEET)
		glow.set_shader_parameter("pictures", stack)
		glow.set_shader_parameter("rows", rows)
		glow.set_shader_parameter("both_sides", both)
		_sheets[key] = glow
	paint.next_pass = _sheets[key]


static func _has(file: String) -> bool:
	if not _pictures.has(file):
		_pictures[file] = ResourceLoader.exists(_LIT % file)
	return _pictures[file]


## The glow has to be seen from the same sides as the wall. The back of a wall is not drawn, so
## its windows would hang in the air.
func _glow_for(file: String, both: bool) -> ShaderMaterial:
	if not _has(file):
		return null
	var key := file + (" both" if both else "")
	if not _paints.has(key):
		var glow := _new_glow(_GLOW)
		glow.set_shader_parameter("picture", load(_LIT % file))
		glow.set_shader_parameter("both_sides", both)
		_paints[key] = glow
	return _paints[key]


func _new_glow(shader: Shader) -> ShaderMaterial:
	var glow := ShaderMaterial.new()
	glow.shader = shader
	glow.render_priority = _OVER
	glow.set_shader_parameter("glow", _bright)
	_glows.append(glow)
	return glow


## The same sheets have trees and barrels on them, so a lamp has to be called one too.
func _note_lamp(mesh: MeshInstance3D, part: float) -> void:
	if _heads.has(mesh):
		return
	var above: Node = mesh
	var called := false
	for step in 5:
		if above == null:
			break
		var words := str(above.name).to_lower()
		called = called or _NAMES.any(func(word: String) -> bool: return words.contains(word))
		above = above.get_parent()
	if not called:
		return
	var box := mesh.get_aabb()
	if box.size.z < 0.2:
		return
	# These were drawn with Z up.
	_heads[mesh] = Vector3(box.get_center().x, box.get_center().y, box.position.z + box.size.z * part)
	_posts.append(mesh)


## The nearest lamps light the town. All of this is a few numbers, so it can follow the camera.
func _light_near(eye: Vector3, town: ShaderMaterial) -> void:
	var near: Array[Vector4] = []
	for spot in _spots:
		var gap := spot.distance_to(eye)
		if gap < _FAR:
			near.append(Vector4(spot.x, spot.y, spot.z, gap))
	for index in range(_posts.size() - 1, -1, -1):
		var post: Variant = _posts[index]
		if not is_instance_valid(post):
			_posts.remove_at(index)
			continue
		var stand := post as Node3D
		if not stand.is_visible_in_tree() and not stand.is_in_group("night_lamp"):
			continue
		var head := stand.global_transform * (_heads[stand] as Vector3)
		var away := head.distance_to(eye)
		if away > _FAR:
			continue
		var twin := false
		for other in near:
			if Vector3(other.x, other.y, other.z).distance_squared_to(head) < 1.0:
				twin = true
				break
		if not twin:
			near.append(Vector4(head.x, head.y, head.z, away))
	near.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.w < b.w)
	if near.size() > _MOST:
		near.resize(_MOST)
	if _halos == null:
		_make_halos()
	var shown := _halos.multimesh
	var last := near[near.size() - 1].w if near.size() == _MOST else _FAR
	for index in near.size():
		var lamp := near[index]
		# The farthest ones come and go quietly.
		var strong := 1.0 - smoothstep(last * 0.72, last, lamp.w)
		shown.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 3.4), Vector3(lamp.x, lamp.y, lamp.z)))
		shown.set_instance_custom_data(index, Color(strong, 0.0, 0.0))
		near[index] = Vector4(lamp.x, lamp.y, lamp.z, strong * _bright)
	shown.visible_instance_count = near.size()
	town.set_shader_parameter("lamp_count", near.size())
	if not near.is_empty():
		var full := PackedVector4Array(near)
		full.resize(_MOST)
		town.set_shader_parameter("lamps", full)


func _cards(count: int, shader: Shader) -> MultiMeshInstance3D:
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = count
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.render_priority = _OVER + 1
	paint.set_shader_parameter("glow", _bright)
	var made := MultiMeshInstance3D.new()
	made.multimesh = many
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	add_child(made)
	return made


func _make_halos() -> void:
	_halos = _cards(_MOST, _HALO)
	_halos.name = "Halos"
	_halo_paint = _halos.material_override as ShaderMaterial


func _fly(host: Node3D, camera: Camera3D, kind: String) -> void:
	if _flies == null:
		var file := host.scene_file_path.get_file()
		if not (kind in _FLY_PLACES or file.begins_with("daisy_gardens") or file.begins_with("toon_estate") or file.begins_with("acorn") or file in ["elm_street.tscn", "maple_street.tscn", "oak_street.tscn", "driftwood_drive.tscn"]):
			return
		_flies = _cards(46, _FLIES)
		_flies.name = "Fireflies"
		_fly_paint = _flies.material_override as ShaderMaterial
		var dice := RandomNumberGenerator.new()
		dice.seed = 4711
		for index in 46:
			_flies.multimesh.set_instance_transform(index, Transform3D.IDENTITY)
			_flies.multimesh.set_instance_custom_data(index, Color(dice.randf(), dice.randf(), dice.randf()))
	if camera == null:
		return
	# Around the Toon, and a little ahead of the camera.
	var toon := host.get_node_or_null("PlaygroundToon/Player") as Node3D
	if toon == null:
		toon = host.get_node_or_null("Player") as Node3D
	var middle := camera.global_position - camera.global_basis.z * 14.0
	middle.y = toon.global_position.y if toon != null else camera.global_position.y - 5.0
	_fly_paint.set_shader_parameter("middle", middle)
