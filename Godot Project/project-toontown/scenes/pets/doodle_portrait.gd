extends TextureRect

## A live picture of one doodle, for the training screen and a Toon's Details. It sits
## there happily, or goes through a trick over and over.

const _DOODLE := preload("res://scenes/pets/doodle.gd")

var _view: SubViewport
var _pet: Node3D
var _camera: Camera3D
var _trick := -1
var _clock := 0.0


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(480, 480)
	_view.msaa_3d = Viewport.MSAA_4X
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_view)
	_camera = Camera3D.new()
	_camera.fov = 40.0
	_camera.current = true
	_view.add_child(_camera)
	_look(1.05, 3.9)
	_pet = _DOODLE.new()
	_pet.set("gui", true)
	_pet.rotation_degrees.y = 130.0
	_view.add_child(_pet)
	texture = _view.get_texture()


## The front three-quarter view from the Pet Shop. A trick needs more room around it.
func _look(high: float, far: float) -> void:
	var middle := Vector3(0.0, high, 0.0)
	_camera.look_at_from_position(middle + Vector3(-0.766, 0.12, 0.643) * far, middle, Vector3.UP)


func show_pet(dna: Array) -> void:
	_pet.call("show_pet", dna, "")


## Turned this many degrees from the usual view.
func spin(by: float) -> void:
	_pet.rotation_degrees.y = 130.0 + by


## A trick to go through again and again. Less than zero is only sitting there.
func play(trick: int) -> void:
	if trick == _trick:
		return
	_trick = trick
	_clock = 0.0
	if trick < 0:
		_look(1.05, 3.9)
		_pet.call("release_trick")
		_pet.position.y = 0.0
	else:
		_look(1.3, 6.2)


func _process(delta: float) -> void:
	if _trick < 0 or not is_visible_in_tree():
		return
	var steps: Array = _DOODLE.trick_steps(_trick)
	var whole := 0.6
	for step: Dictionary in steps:
		whole += float(step["seconds"])
	_clock = fposmod(_clock + delta, whole)
	var at := _clock
	for step: Dictionary in steps:
		var long := float(step["seconds"])
		if at < long:
			_pet.call("hold_trick", String(step["clip"]), at, bool(step.get("reverse", false)), int(step.get("start", 0)))
			_pet.position.y = _DOODLE.hop_height(at) * 0.45 if bool(step.get("hop", false)) else 0.0
			return
		at -= long
	_pet.position.y = 0.0
	_pet.call("hold_trick", "neutral", at)
