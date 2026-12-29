extends "res://scenes/gui/sharp_view.gd"

## FishPhoto. The caught fish plays its intro, then loops swim, inside the
## cream card FishPanel puts over the dialog. The glb is already framed the
## way makeFishFrame places it, two units in front of the camera.

const _PACKED := preload("res://scenes/boot/packed_file.gd")
const _CREAM := Color(1.0, 1.0, 0.749, 1.0)

var _root: Node3D
var _meshes: Array[MeshInstance3D] = []
var _materials: Array = []
var _uvs: Array = []
var _colors: Array = []
var _counts: Array = []
var _frames: Array = []
var _intro := 0
var _swim := 0
var _fps := 24.0
var _time := 0.0
var _playing := false
var _world: World3D
## The King Crab's clip walks its body out from under its own crown and past the camera.
## The body is held in its first place here, and the whole crab moved back into view.
const _CRAB := 18
const _CRAB_AT := Vector3(-0.42, -0.42, -1.7)
var _still_on_spot := false
## Stills already taken, by genus. They are kept until the game closes.
static var _stills := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_view = SubViewport.new()
	_view.name = "Swim"
	_view.own_world_3d = true
	_view.transparent_bg = false
	_view.handle_input_locally = false
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.size = Vector2i(512, 512)
	var world := World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _CREAM
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.0
	world.environment = env
	_world = world
	_view.world_3d = world
	add_child(_view)
	var camera := Camera3D.new()
	camera.fov = 40.0
	camera.near = 0.1
	camera.far = 100.0
	camera.current = true
	_view.add_child(camera)
	_root = Node3D.new()
	_root.name = "FishRoot"
	_view.add_child(_root)


## Another color behind the fish than the original cream.
func tint_water(water: Color) -> void:
	_world.environment.background_color = water


func show_genus(genus: int) -> void:
	clear()
	var glb := load("res://assets/props/fish/genus_%d.glb" % genus) as PackedScene
	var clip := "res://assets/props/fish/genus_%d.bin" % genus
	if glb == null or not FileAccess.file_exists(clip):
		return
	var fish := glb.instantiate() as Node3D
	if fish == null:
		return
	_root.add_child(fish)
	_collect(fish)
	if not _read_clip(clip):
		clear()
		return
	_unshade()
	_still_on_spot = genus == _CRAB
	_root.position = _CRAB_AT if _still_on_spot else Vector3.ZERO
	_time = 0.0
	_playing = true
	visible = true
	_apply(0)
	set_process(true)


## A picture of one fish with nothing behind it, for a page that shows many. The first
## picture of each kind takes a frame. Keep one of these nodes just for stills.
func still(genus: int) -> Texture2D:
	if _stills.has(genus):
		return _stills[genus]
	_view.size = Vector2i(420, 420)
	_view.transparent_bg = true
	_world.environment.background_color = Color(0, 0, 0, 0)
	show_genus(genus)
	set_process(false)
	visible = false
	if _frames.is_empty():
		return null
	_apply(_whole_frame())
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := _view.get_texture().get_image()
	clear()
	if image == null or image.is_empty():
		return null
	# Every kind swims at its own distance. The picture is cut to the fish, and square.
	var used := image.get_used_rect()
	if used.size.x < 2 or used.size.y < 2:
		return null
	var side := maxi(used.size.x, used.size.y)
	var square := Image.create_empty(side, side, false, image.get_format())
	square.blit_rect(image, used, (Vector2i(side, side) - used.size) / 2)
	square.resize(160, 160, Image.INTERPOLATE_LANCZOS)
	image = square
	image.generate_mipmaps()
	_stills[genus] = ImageTexture.create_from_image(image)
	return _stills[genus]


## Some fish swim right past the camera. This is the swimming frame that is most inside
## the picture.
func _whole_frame() -> int:
	var best := 0
	var least := INF
	# The camera looks along -Z with a 40 degree view.
	var slope := tan(deg_to_rad(20.0))
	for index: int in range(mini(_intro, _frames.size() - 1), _frames.size(), 3):
		var out := 0.0
		var frame: Array = _frames[index]
		for geom: int in frame.size():
			var at := _meshes[geom].global_transform
			for spots: PackedVector3Array in frame[geom]:
				for spot: int in range(0, spots.size(), 24):
					var here := at * spots[spot]
					if here.z > -0.2:
						out = maxf(out, 100.0)
					else:
						out = maxf(out, maxf(absf(here.x), absf(here.y)) / (-here.z * slope))
		if out < least - 0.02:
			least = out
			best = index
		if least < 0.85:
			break
	return best


func clear() -> void:
	_playing = false
	set_process(false)
	visible = false
	_frames.clear()
	_meshes.clear()
	_materials.clear()
	_uvs.clear()
	_colors.clear()
	_counts.clear()
	_intro = 0
	_swim = 0
	if _root == null:
		return
	for child in _root.get_children():
		child.free()


func _process(delta: float) -> void:
	super(delta)
	if not _playing or _frames.is_empty():
		return
	_time += delta
	var frame := int(_time * _fps)
	if _swim > 0 and _intro > 0 and _frames.size() == _intro + _swim:
		if frame < _intro:
			_apply(frame)
		else:
			_apply(_intro + (frame - _intro) % _swim)
	else:
		var count := maxi(_frames.size(), 1)
		_apply(frame % count)


func _collect(fish: Node3D) -> void:
	var found: Array[MeshInstance3D] = []
	for node in fish.find_children("fish_*", "MeshInstance3D", true, false):
		found.append(node as MeshInstance3D)
	found.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		return String(a.name) < String(b.name)
	)
	for mesh_node in found:
		_meshes.append(mesh_node)
		var materials: Array = []
		var mesh := mesh_node.mesh
		var count := 0 if mesh == null else mesh.get_surface_count()
		for surface in count:
			var the_material := mesh_node.get_active_material(surface)
			if the_material == null and mesh != null:
				the_material = mesh.surface_get_material(surface)
			materials.append(the_material)
		_materials.append(materials)


func _read_clip(path: String) -> bool:
	var file: _PACKED = _PACKED.open(path)
	if file == null:
		return false
	var magic := file.get_buffer(8)
	if magic.slice(0, 7).get_string_from_ascii() != "FISH200":
		return false
	_intro = file.get_32()
	_swim = file.get_32()
	_fps = file.get_float()
	if _fps <= 0.0:
		_fps = 24.0
	var geom_count := file.get_32()
	_uvs.clear()
	_colors.clear()
	_counts.clear()
	for _geom in geom_count:
		var surface_count := file.get_32()
		var geom_uvs: Array = []
		var geom_colors: Array = []
		var geom_counts: Array = []
		for _surface in surface_count:
			var verts := file.get_32()
			var flags := file.get_8()
			var uv := PackedVector2Array()
			if flags & 1:
				uv = file.get_buffer(verts * 8).to_vector2_array()
			var color := PackedColorArray()
			if flags & 2:
				color = file.get_buffer(verts * 16).to_color_array()
			geom_uvs.append(uv)
			geom_colors.append(color)
			geom_counts.append(verts)
		_uvs.append(geom_uvs)
		_colors.append(geom_colors)
		_counts.append(geom_counts)
	var frame_count := file.get_32()
	for _frame in frame_count:
		var frame: Array = []
		for geom in geom_count:
			var surfaces: Array = []
			var geom_counts: Array = _counts[geom]
			for surface in geom_counts.size():
				var verts := int(geom_counts[surface])
				surfaces.append(file.get_buffer(verts * 12).to_vector3_array())
			frame.append(surfaces)
		_frames.append(frame)
	return not _frames.is_empty() and _meshes.size() == geom_count


func _unshade() -> void:
	for geom in _materials.size():
		var materials: Array = _materials[geom]
		for surface in materials.size():
			var source = materials[surface]
			if not (source is StandardMaterial3D):
				continue
			var copy := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
			copy.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			copy.cull_mode = BaseMaterial3D.CULL_DISABLED
			materials[surface] = copy


func _apply(frame_index: int) -> void:
	if frame_index < 0 or frame_index >= _frames.size():
		return
	var frame: Array = _frames[frame_index]
	for geom in mini(_meshes.size(), frame.size()):
		var mesh_node := _meshes[geom]
		var built := ArrayMesh.new()
		var surfaces: Array = frame[geom]
		var geom_uvs: Array = _uvs[geom]
		var geom_colors: Array = _colors[geom]
		var materials: Array = _materials[geom]
		for surface in surfaces.size():
			var positions: PackedVector3Array = surfaces[surface]
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = positions
			var uv: PackedVector2Array = geom_uvs[surface]
			if uv.size() == positions.size():
				arrays[Mesh.ARRAY_TEX_UV] = uv
			var color: PackedColorArray = geom_colors[surface]
			if color.size() == positions.size():
				arrays[Mesh.ARRAY_COLOR] = color
			built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			if surface < materials.size() and materials[surface] is Material:
				built.surface_set_material(surface, materials[surface])
		mesh_node.mesh = built
		if _still_on_spot and geom == 0:
			var first: Array = (_frames[0] as Array)[0]
			mesh_node.position = mesh_node.transform.basis * (_middle(first) - _middle(surfaces))


func _middle(surfaces: Array) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for spots: PackedVector3Array in surfaces:
		for spot: int in range(0, spots.size(), 6):
			sum += spots[spot]
			count += 1
	return sum / float(maxi(count, 1))
