extends SceneTree

## Works out which blocks of a street can really be seen from each other.
##
##   godot --path . --windowed --resolution 200x120 -s res://tools/build_street_sight.gd -- loopy_lane
##
## Every block is painted its own flat color. A camera then trails an imaginary
## toon through each block, looking eight ways, and the colors in its pictures
## say which blocks it saw. The answer is written next to the street's
## _zones.json as _sight.json: for each block, the largest part of a picture
## every other block filled. street_view.gd reads it. It needs a window,
## because a headless run draws nothing.

const _TALL := 72
const _WIDE := 128
const _CAMERAS := 24
const _TURNS := 8
const _EYE := 5.0
const _TRAIL := 9.0
## Smaller than this is a few pixels between two houses.
const _LEAST := 0.001
const _CODE := "
shader_type spatial;
render_mode unshaded, fog_disabled, %s;
uniform vec3 id;
uniform sampler2D picture : source_color, hint_default_white;
uniform bool cut;
void fragment() {
	if (cut && texture(picture, UV).a < 0.5) { discard; }
	ALBEDO = id;
}
"


class Shot:
	var block := ""
	var feet := Vector3.ZERO
	var turn := 0.0


var _shaders: Dictionary[String, Shader] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for street: String in OS.get_cmdline_user_args():
		var path := _find(street)
		if path.is_empty():
			printerr("No _zones.json for ", street)
			continue
		await _survey(street, path)
	quit(0)


static func _find(street: String) -> String:
	for hood: String in DirAccess.get_directories_at("res://assets/neighborhoods"):
		var path := "res://assets/neighborhoods/%s/streets/%s_zones.json" % [hood, street]
		if FileAccess.file_exists(path):
			return path
	return ""


func _survey(street: String, path: String) -> void:
	var zones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var blocks: Array[String] = []
	for key: Variant in zones:
		blocks.append(String(key))
	var model := (load(path.replace("_zones.json", ".glb")) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	_paint(model, blocks)
	await physics_frame
	await physics_frame
	var views: Array[SubViewport] = []
	var cameras: Array[Camera3D] = []
	_make_cameras(views, cameras)
	await process_frame
	var shots := _shots(zones)
	var seen := {}
	for block: String in blocks:
		seen[block] = {}
	var next := 0
	while next < shots.size():
		var count := mini(_CAMERAS, shots.size() - next)
		for index: int in count:
			_aim(cameras[index], shots[next + index])
		await process_frame
		await RenderingServer.frame_post_draw
		for index: int in count:
			_count(views[index].get_texture().get_image(), blocks, seen[shots[next + index].block])
		next += count
	_write(path.replace("_zones.json", "_sight.json"), seen)
	_report(street, zones, seen, shots.size())
	model.queue_free()
	for view: SubViewport in views:
		view.queue_free()
	await process_frame


func _paint(model: Node3D, blocks: Array[String]) -> void:
	for found: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		var block := -1
		var node: Node = mesh
		while node != null and block < 0:
			block = blocks.find(String(node.name))
			node = node.get_parent()
		if block < 0 or mesh.mesh == null:
			mesh.visible = false
			continue
		for surface: int in mesh.mesh.get_surface_count():
			_paint_surface(mesh, surface, block + 1)
		if mesh.visible:
			mesh.create_trimesh_collision()


func _paint_surface(mesh: MeshInstance3D, surface: int, id: int) -> void:
	var own := mesh.get_active_material(surface) as BaseMaterial3D
	var cull := "cull_back"
	if own != null and own.cull_mode == BaseMaterial3D.CULL_DISABLED:
		cull = "cull_disabled"
	if not _shaders.has(cull):
		var shader := Shader.new()
		shader.code = _CODE % cull
		_shaders[cull] = shader
	var flat := ShaderMaterial.new()
	flat.shader = _shaders[cull]
	flat.set_shader_parameter("id", Vector3(id % 8, id / 8 % 8, id / 64) / 8.0 + Vector3.ONE * 0.06)
	if own != null and own.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		flat.set_shader_parameter("cut", true)
		flat.set_shader_parameter("picture", own.albedo_texture)
		if own.albedo_color.a < 0.05:
			mesh.visible = false
	mesh.set_surface_override_material(surface, flat)


func _make_cameras(views: Array[SubViewport], cameras: Array[Camera3D]) -> void:
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	for index: int in _CAMERAS:
		var view := SubViewport.new()
		view.size = Vector2i(_WIDE, _TALL)
		view.world_3d = root.world_3d
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var camera := Camera3D.new()
		camera.fov = 52.0
		camera.far = 900.0
		camera.environment = plain
		view.add_child(camera)
		camera.current = true
		views.append(view)
		cameras.append(camera)
	root.disable_3d = true


static func _shots(zones: Dictionary) -> Array[Shot]:
	var shots: Array[Shot] = []
	var used := {}
	for key: Variant in zones:
		for ring: Array in (zones[key] as Dictionary).get("polygons", []):
			if ring.size() < 3:
				continue
			var middle := Vector2.ZERO
			for point: Array in ring:
				middle += Vector2(float(point[0]), float(point[1])) / ring.size()
			var spots: Array[Vector2] = [middle]
			for step: int in mini(ring.size(), 6):
				var point: Array = ring[step * ring.size() / mini(ring.size(), 6)]
				spots.append(middle.lerp(Vector2(float(point[0]), float(point[1])), 0.75))
			for spot: Vector2 in spots:
				var tag := "%s %s" % [key, (spot / 8.0).round()]
				if used.has(tag):
					continue
				used[tag] = true
				for turn: int in _TURNS:
					var shot := Shot.new()
					shot.block = String(key)
					shot.feet = Vector3(spot.x, _EYE, spot.y)
					shot.turn = TAU * turn / _TURNS
					shots.append(shot)
	return shots


## The camera trails the toon, and stops at a wall the way the real one does.
func _aim(camera: Camera3D, shot: Shot) -> void:
	var ahead := Vector3(sin(shot.turn), 0.0, cos(shot.turn))
	var back := (Vector3(0.0, 0.06, 0.0) - ahead) * _TRAIL
	var ray := PhysicsRayQueryParameters3D.create(shot.feet, shot.feet + back)
	ray.hit_back_faces = true
	var hit := root.world_3d.direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		back = back.normalized() * maxf(shot.feet.distance_to(hit["position"]) - 0.6, 0.0)
	camera.global_position = shot.feet + back
	camera.look_at(shot.feet + ahead * 20.0)


static func _count(picture: Image, blocks: Array[String], best: Dictionary) -> void:
	picture.convert(Image.FORMAT_RGBA8)
	var pixels := {}
	for color: int in picture.get_data().to_int32_array():
		pixels[color] = int(pixels.get(color, 0)) + 1
	var filled := {}
	for color: int in pixels:
		var id := ((color & 255) >> 5) + ((color >> 8 & 255) >> 5) * 8 + ((color >> 16 & 255) >> 5) * 64
		if id >= 1 and id <= blocks.size():
			filled[id] = int(filled.get(id, 0)) + int(pixels[color])
	for id: int in filled:
		var part := snappedf(float(filled[id]) / (_WIDE * _TALL), 0.0001)
		if part >= _LEAST and part > float(best.get(blocks[id - 1], 0.0)):
			best[blocks[id - 1]] = part


static func _write(path: String, seen: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("Could not write ", path)
		return
	file.store_string(JSON.stringify(seen, "", true) + "\n")
	file.close()


static func _report(street: String, zones: Dictionary, seen: Dictionary, shots: int) -> void:
	var listed := 0
	var missing := 0
	for key: Variant in zones:
		var list: Array = (zones[key] as Dictionary).get("vis", [])
		listed += list.size()
		for other: Variant in seen[key]:
			if other != key and not list.has(other) and float(seen[key][other]) >= 0.004:
				missing += 1
	print("SIGHT %s: %d pictures, %d blocks listed, %d more can be seen" % [street, shots, listed, missing])
