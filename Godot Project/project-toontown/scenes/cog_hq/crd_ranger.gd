extends CanvasLayer

## The last scene of the C.R.D. fight. A Toon Resistance Ranger from the outpost
## outside runs up to the Toon, hands over the Prototype the boss left behind and
## tells the Toon about its promotion.

const _RESISTANCE := preload("res://scenes/resistance/resistance.gd")
const _RANGER := preload("res://scenes/resistance/resistance_toon.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _TOON_BOX := preload("res://scenes/chat/toon_box.gd")
const _UI_SIZE := preload("res://scenes/shticker/ui_settings.gd")
const _WHO := "Mal Function"
const _RUN_FROM := 19.0
const _STOP_AT := 6.5
const _RUN_SPEED := 14.0
## A Toon that walks away from its computer still gets home.
const _LONGEST := 25.0

signal _next

var _actor: ToonActor
var _camera: Camera3D
var _bubble: PanelContainer
var _words: Label
var _picture: TextureRect
var _go_on: Button
var _speed := 0.0
var _age := 0.0
var _left := 0.0


## Plays the whole scene. Each page is what the Ranger says, and which Prototype
## to show above it, or -1 for none.
func play(boss: Node, pages: Array[Dictionary]) -> void:
	layer = 28
	var room := boss.get_parent()
	var toon := room.get_node_or_null("PlaygroundToon")
	var body := room.get_node_or_null("Player") as CharacterBody3D
	if toon == null or body == null:
		return
	_make_bubble()
	_actor = _RANGER.make_actor(_row())
	room.add_child(_actor)
	var feet := body.global_position
	var way := _clear_way(body)
	_actor.global_position = feet + way * _RUN_FROM
	_RANGER.turn_actor(_actor, rad_to_deg(atan2(way.x, way.z)))
	toon.call("visit_friend", feet, rad_to_deg(atan2(-way.x, -way.z)))
	_camera = Camera3D.new()
	_camera.name = "RangerCam"
	room.add_child(_camera)
	_camera.fov = 52.0
	_camera.global_transform = _shot(body, feet, way)
	_camera.current = true
	_speed = _RUN_SPEED
	var run := create_tween()
	run.tween_property(_actor, "global_position", feet + way * _STOP_AT, (_RUN_FROM - _STOP_AT) / _RUN_SPEED)
	await run.finished
	_speed = 0.0
	for index in pages.size():
		if not is_inside_tree():
			return
		var page: Dictionary = pages[index]
		if index == pages.size() - 1:
			_actor.play_gesture("wave", 1.0, false)
		await _say(String(page["words"]), int(page.get("prize", -1)))
	_bubble.visible = false
	_picture.visible = false


func _exit_tree() -> void:
	if is_instance_valid(_actor):
		_actor.queue_free()
	if is_instance_valid(_camera):
		_camera.queue_free()


func _process(delta: float) -> void:
	_age += delta
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_next.emit()
	if not is_instance_valid(_actor) or not is_instance_valid(_camera):
		return
	_actor.set_locomotion(_speed, false, false, delta)
	if _bubble.visible:
		ToonGui.seat_over(_bubble, _actor, _camera)
	var view := get_viewport().get_visible_rect().size
	var wide := view.y * 0.24
	_picture.size = Vector2.ONE * wide
	_picture.pivot_offset = _picture.size * 0.5
	# It floats over the space between the two of them.
	_picture.position = Vector2(view.x * 0.5 - wide * 0.5, view.y * 0.5 - wide * 0.5)
	_picture.scale = Vector2.ONE * (ease(clampf(_age / 0.35, 0.0, 1.0), 0.3) + 0.03 * sin(_age * 3.0))
	_picture.rotation = 0.06 * sin(_age * 2.0)
	_seat_button(view)


## Under the two of them, and clear of the task bar and the Shticker Book.
func _seat_button(view: Vector2) -> void:
	var big := view.y / 720.0 * _UI_SIZE.size_up()
	if not is_equal_approx(float(_go_on.get_meta("big", 0.0)), big):
		_go_on.set_meta("big", big)
		_go_on.add_theme_font_size_override("font_size", maxi(int(19.0 * big), 9))
		_go_on.add_theme_constant_override("outline_size", maxi(int(5.0 * big), 2))
		var green := Color(0.12, 0.55, 0.24)
		for look: String in ["normal", "hover", "pressed"]:
			var ink := green.lightened(0.12) if look == "hover" else (green.darkened(0.2) if look == "pressed" else green)
			_go_on.add_theme_stylebox_override(look, _TOON_BOX.make(ink.lightened(0.22), ink, Color(1.0, 0.78, 0.2), 3.0 * big, 6.0 * big, Vector2(18.0, 8.0) * big))
	_go_on.reset_size()
	_go_on.position = Vector2((view.x - _go_on.size.x) * 0.5, view.y * 0.84 - _go_on.size.y * 0.5)


func _say(words: String, prize: int) -> void:
	var picture: Texture2D = _LAB.icon(prize) if prize >= 0 else null
	if picture != _picture.texture:
		_age = 0.0
	_picture.texture = picture
	_picture.visible = picture != null
	ToonGui.show_speech(_words, words, 22)
	_bubble.visible = true
	ToonSpeech.npc(_actor, words)
	_left = _LONGEST
	_go_on.visible = true
	await _next
	_left = 0.0
	_go_on.visible = false


func _make_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.98)
	box.border_color = Color(0.05, 0.05, 0.05)
	box.set_border_width_all(3)
	box.set_corner_radius_all(16)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	_bubble.add_theme_stylebox_override("panel", box)
	_words = Label.new()
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ToonGui.style_label(_words, Color(0.05, 0.05, 0.08), 22, Color(0, 0, 0, 0), 0)
	_bubble.add_child(_words)
	add_child(_bubble)
	_picture = TextureRect.new()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.visible = false
	add_child(_picture)
	_go_on = Button.new()
	_go_on.name = "Continue"
	_go_on.text = "Continue"
	_go_on.focus_mode = Control.FOCUS_NONE
	_go_on.visible = false
	_go_on.add_theme_font_override("font", _words.get_theme_font("font"))
	_go_on.add_theme_color_override("font_outline_color", Color(0.05, 0.22, 0.1))
	_go_on.pressed.connect(_next.emit)
	ToonGui.button_sounds(_go_on)
	add_child(_go_on)


## The Ranger's looks come from the outpost's own list, so both always match.
func _row() -> Array:
	var crew: Array = _RESISTANCE.crew("protobot_yard.tscn")
	for row: Array in crew:
		if String(row[2]) == _WHO:
			return row.slice(2)
	return (crew[0] as Array).slice(2)


## A direction with open floor, that does not run through the C.R.D. in the middle.
func _clear_way(body: CharacterBody3D) -> Vector3:
	var feet := body.global_position
	var inward := Vector3(-feet.x, 0.0, -feet.z)
	inward = inward.normalized() if inward.length() > 3.0 else Vector3(0.0, 0.0, 1.0)
	var best := inward
	var best_far := -1.0
	for turn: float in [55.0, -55.0, 80.0, -80.0, 30.0, -30.0, 110.0, -110.0, 0.0, 180.0]:
		var way := inward.rotated(Vector3.UP, deg_to_rad(turn))
		var far := _open(body, feet, way, _RUN_FROM + 1.0)
		for step in range(2, int(_RUN_FROM), 2):
			var spot := feet + way * float(step)
			if Vector2(spot.x, spot.z).length() < 13.0:
				far = minf(far, float(step))
		if far > best_far + 0.5:
			best_far = far
			best = way
	return best


func _open(body: CharacterBody3D, from: Vector3, way: Vector3, far: float) -> float:
	var start := from + Vector3.UP * 2.0
	var ray := PhysicsRayQueryParameters3D.create(start, start + way * far, 1)
	ray.exclude = [body.get_rid()]
	var wall := body.get_world_3d().direct_space_state.intersect_ray(ray)
	return far if wall.is_empty() else (wall["position"] as Vector3).distance_to(start)


## From the side, with the Toon on one edge and the Ranger on the other.
func _shot(body: CharacterBody3D, feet: Vector3, way: Vector3) -> Transform3D:
	var middle := feet + way * _STOP_AT * 0.5
	var side := way.cross(Vector3.UP).normalized()
	if _open(body, middle, -side, 15.0) > _open(body, middle, side, 15.0):
		side = -side
	var far := clampf(_open(body, middle, side, 15.0) - 0.8, 4.0, 13.5)
	var at := middle + side * far + Vector3.UP * 5.0
	return Transform3D(Basis.looking_at(middle + Vector3.UP * 4.2 - at, Vector3.UP), at)
