extends SubViewport

## Takes the little pictures of things to decorate with, buy and wear. They are taken
## one at a time, a frame or two apart, and kept until the game closes.

const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _SURFACES := preload("res://scenes/interiors/house_surfaces.gd")
const _SIZE := 192

static var _kept: Dictionary = {}

var _asked: Array[Dictionary] = []
var _angle := Vector3.ZERO
var _camera: Camera3D
var _model: Node3D
var _name := ""
var _wait := 0


func _init() -> void:
	size = Vector2i(_SIZE, _SIZE)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = 200.0
	add_child(_camera)
	light(self)


## The light every picture is taken in.
static func light(room: Node) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, 35.0, 0.0)
	sun.light_energy = 0.7
	room.add_child(sun)
	var air := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0, 0, 0, 0)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color.WHITE
	sky.ambient_light_energy = 0.7
	air.environment = sky
	room.add_child(air)


## The picture, or null while it is still being taken.
func of(token: String) -> Texture2D:
	return shot(_called(token), _FURNITURE.sample.bind(token), _from(token))


## `make` builds the model when its turn comes. `from` is the way the camera looks at it.
## The newest one asked for goes first, so what is on the screen now is not kept waiting.
func shot(called: String, make: Callable, from: Vector3) -> Texture2D:
	if _kept.has(called):
		return _kept[called] as Texture2D
	if called != _name and not _asked.any(func(row: Dictionary) -> bool: return row["name"] == called):
		_asked.append({"name": called, "make": make, "from": from})
	return null


static func _from(token: String) -> Vector3:
	var id := _FURNITURE.item_id(token)
	if _FURNITURE.is_rug(id):
		return Vector3(0.0, 1.0, 0.45)
	if token.begins_with("window:") or _FURNITURE.is_painting(id):
		return Vector3(0.18, 0.08, 1.0)
	return Vector3(0.55, 0.5, 1.0)


## The house's own bed looks different in every house.
static func _called(token: String) -> String:
	var id := _FURNITURE.item_id(token)
	var look := _FURNITURE.look_name() if _FURNITURE.is_starter(id) else ""
	return token.get_slice(":", 0) + ":" + id + look


func _process(_delta: float) -> void:
	if _model != null:
		_wait -= 1
		if _wait > 0:
			return
		var taken := get_texture().get_image()
		if taken != null and not taken.is_empty():
			taken.generate_mipmaps()
			_kept[_name] = ImageTexture.create_from_image(taken)
		_model.free()
		_model = null
		_name = ""
		render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _asked.is_empty():
		return
	var next: Dictionary = _asked.pop_back()
	_name = String(next["name"])
	if _kept.has(_name):
		_name = ""
		return
	_model = (next["make"] as Callable).call() as Node3D
	if _model == null:
		_kept[_name] = null
		_name = ""
		return
	add_child(_model)
	_angle = next["from"]
	_frame()
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_wait = 3


func _frame() -> void:
	var box := AABB()
	var found := false
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.visible:
			continue
		var part := mesh.global_transform * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	var hub := box.get_center()
	_camera.position = hub + _angle.normalized() * 60.0
	_camera.look_at_from_position(_camera.position, hub, Vector3.UP)
	var reach := 0.2
	var seen := _camera.global_transform.affine_inverse()
	for corner in 8:
		var at := seen * box.get_endpoint(corner)
		reach = maxf(reach, maxf(absf(at.x), absf(at.y)))
	_camera.size = reach * 2.08
