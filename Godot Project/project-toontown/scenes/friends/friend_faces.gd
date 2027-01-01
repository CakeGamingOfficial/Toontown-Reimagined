extends Node

## Takes one small picture of each friend's head for the list, a head at a time, and
## keeps it until that Toon changes how they look.

const _GLOVE_KEYS: PackedStringArray = ["glove", "glove_color", "glove_hex", "glove_trim", "glove_trim_hex"]

static var _kept: Dictionary = {}

var _wanted: Array[Dictionary] = []
var _view: SubViewport
var _camera: Camera3D
var _busy := false


## The picture, or nothing while it is still being taken.
func face(av: int, style: Dictionary, worn: Dictionary) -> Texture2D:
	if av <= 0 or style.is_empty():
		return null
	# Only the head shows, so other gloves are not a reason to take it again.
	var seen := style.duplicate()
	for part: String in _GLOVE_KEYS:
		seen.erase(part)
	var look := hash(JSON.stringify([seen, worn]))
	var had: Dictionary = _kept.get(av, {})
	if int(had.get("look", 0)) != look and not _wanted.any(func(ask: Dictionary) -> bool: return int(ask["av"]) == av):
		_wanted.append({"av": av, "look": look, "style": style, "worn": worn})
	return had.get("face", null) as Texture2D


func _process(_delta: float) -> void:
	if not _busy and not _wanted.is_empty():
		_take(_wanted[0])


func _take(ask: Dictionary) -> void:
	_busy = true
	if _view == null:
		var made := stage(Vector2i(128, 128))
		_view = made["view"]
		_camera = made["camera"]
		add_child(_view)
	var portrait := pose(_view, ToonStyle.from_dict(ask["style"]), ask["worn"])
	await get_tree().process_frame
	aim(portrait, _camera)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for frame: int in 2:
		await RenderingServer.frame_post_draw
	var picture := _view.get_texture().get_image()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	portrait.queue_free()
	if picture != null and not picture.is_empty():
		picture.generate_mipmaps()
		_kept[int(ask["av"])] = {"look": ask["look"], "face": ImageTexture.create_from_image(picture)}
	_wanted.pop_front()
	_busy = false


## An empty little room with a light and a camera, for one head.
static func stage(pixels: Vector2i) -> Dictionary:
	var view := SubViewport.new()
	view.transparent_bg = true
	view.own_world_3d = true
	view.size = pixels
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.0, 0.0, 0.0, 0.0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color.WHITE
	air.ambient_light_energy = 1.15
	world.environment = air
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	sun.light_energy = 1.05
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.7
	camera.near = 0.05
	camera.current = true
	view.add_child(camera)
	return {"view": view, "camera": camera}


## Stands a Toon in that room with everything but the head hidden.
static func pose(view: SubViewport, style: ToonStyle, worn: Dictionary) -> ToonActor:
	var portrait := ToonActor.new()
	portrait.name = "Portrait"
	portrait.load_extra_clips = false
	portrait.footsteps = false
	view.add_child(portrait)
	portrait.show_style(style)
	if not worn.is_empty():
		portrait.wear_accessories(worn)
	var neck := portrait.find_child("def_head", true, false)
	for part: Node in portrait.find_children("*", "MeshInstance3D", true, false):
		if neck == null or not neck.is_ancestor_of(part):
			(part as MeshInstance3D).visible = false
	portrait.set_locomotion(0.0, false, false, 0.0)
	return portrait


## The neck is only in its place a frame after the Toon is made.
static func aim(portrait: ToonActor, camera: Camera3D) -> void:
	var focus := portrait.global_position + Vector3(0.0, 3.2, 0.0)
	var neck := portrait.find_child("def_head", true, false) as Node3D
	if neck != null:
		focus = neck.global_position + Vector3(0.0, 0.24, 0.0)
	camera.global_position = focus + Vector3(0.0, 0.0, 4.0)
	camera.look_at(focus, Vector3.UP)
