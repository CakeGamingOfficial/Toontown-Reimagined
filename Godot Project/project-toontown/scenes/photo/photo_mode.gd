extends CanvasLayer

## Photo Mode. The Toon stands still while the camera flies around them, and everything on the
## screen is put away. The bar along the bottom is left out of the picture. Pictures go in the
## same folder as the F9 ones.

const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _SHADER := preload("res://scenes/photo/photo_look.gdshader")
const _LOOKS: PackedStringArray = ["Plain", "Bright", "Warm", "Cool", "Old Photo", "Black & White", "Comic"]
const _FRAMES: PackedStringArray = ["None", "Instant Photo", "Gold", "Movie", "Round"]
## How far from the Toon the camera may go, and how close to a wall.
const _LEASH := 48.0
const _BUMP := 0.4
const _SPEED := 14.0
const _WIDE := 860.0
const _TALL := 116.0

## playground_toon.gd, and the Toon it moves.
var toon: Node
var player: ToonActor
var camera: Camera3D

var _shade := ColorRect.new()
var _paint := ShaderMaterial.new()
var _edge := Control.new()
var _bar := Control.new()
var _grab := Control.new()
var _look := 0
var _frame := 0
var _pose := 0
var _names := false
var _still := false
var _roll := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _spot := Vector3.ZERO
var _center := Vector3.ZERO
var _fov := 52.0
var _fov_before := 52.0
var _top_before := false
var _cull_before := 0
var _layers: Array[CanvasLayer] = []
var _poses: Array[Dictionary] = [{"text": "Stand", "emote": -1}]
var _buttons: Dictionary[String, Button] = {}
var _laid := Vector2.ZERO
var _k := 1.0
var _dragging := false
var _shooting := false
var _hidden := false


func _ready() -> void:
	name = "PhotoMode"
	layer = 95
	# Before the names are put over the heads this camera sees.
	process_priority = -10
	_poses.append({"text": "Wave", "emote": 0})
	for row: Dictionary in _CLOSET.emote_rows():
		if int(row["emote"]) != 0:
			_poses.append(row)
	_fov_before = camera.fov
	_top_before = camera.top_level
	_cull_before = camera.cull_mask
	_fov = _fov_before
	_center = player.global_position + Vector3.UP * player.clamped_height() * 0.6
	_spot = camera.global_position
	var way := _center - _spot
	if way.length() < 3.0:
		# The Toon's own eyes were the view, so step out in front of them.
		_spot = _center + player.global_basis.y.normalized() * 9.0 + Vector3.UP
		way = _center - _spot
	_yaw = atan2(-way.x, -way.z)
	_pitch = asin(clampf(way.normalized().y, -1.0, 1.0))
	_paint.shader = _SHADER
	_shade.material = _paint
	_shade.visible = false
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge.draw.connect(_draw_edge)
	add_child(_edge)
	_grab.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grab.gui_input.connect(_on_grab)
	add_child(_grab)
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	for row: Array in [
		["pose<", "", "<", _LOOK.ORANGE, _step.bind("pose", -1)], ["pose>", "", ">", _LOOK.ORANGE, _step.bind("pose", 1)],
		["look<", "", "<", _LOOK.PINK, _step.bind("look", -1)], ["look>", "", ">", _LOOK.PINK, _step.bind("look", 1)],
		["frame<", "", "<", _LOOK.TEAL, _step.bind("frame", -1)], ["frame>", "", ">", _LOOK.TEAL, _step.bind("frame", 1)],
		["tilt<", "", "<", _LOOK.PURPLE, _tilt.bind(5.0)], ["tilt>", "", ">", _LOOK.PURPLE, _tilt.bind(-5.0)],
		["still", "", "Freeze", _LOOK.BLUE, _freeze], ["names", "", "Names", _LOOK.BLUE, _show_names],
		["take", "", "Take Picture", _LOOK.GREEN, take], ["close", "no", "", _LOOK.RED, close],
	]:
		_buttons[row[0]] = _BUTTON.make(_bar, row[1], row[2], row[3], row[4])
	_put_away()
	_refresh()


## Everything on the screen but the loading screen and this.
func _put_away() -> void:
	for node: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var other := node as CanvasLayer
		if other != self and other.visible and not (String(other.name) in ["ToonLoadingScreen", "DisconnectNotice", "ScreenshotKey", "WorldTags"]):
			_layers.append(other)
			other.visible = false


func _exit_tree() -> void:
	for other: CanvasLayer in _layers:
		if is_instance_valid(other):
			other.visible = true
	if is_instance_valid(camera):
		camera.fov = _fov_before
		camera.top_level = _top_before
		camera.cull_mask = _cull_before
	if is_instance_valid(player):
		player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	queue_free()


func _tags() -> CanvasLayer:
	var hud := toon.get_node_or_null("Hud")
	return hud.get_node_or_null("WorldTags") as CanvasLayer if hud != null else null


func _process(delta: float) -> void:
	# A battle needs the screen back.
	if not is_instance_valid(camera) or not is_instance_valid(player) or bool(toon.call("held_for_battle")):
		close()
		return
	var tags := _tags()
	if tags != null and tags.visible != _names:
		tags.visible = _names
	_fly(delta)
	camera.top_level = true
	camera.fov = _fov
	camera.global_transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, _roll)), _spot)
	if get_viewport().get_visible_rect().size != _laid:
		_seat()


func _fly(delta: float) -> void:
	var stick := _KEYS.look_eased()
	_yaw -= stick.x * delta * 1.9
	_pitch = clampf(_pitch - stick.y * delta * 1.4, -1.45, 1.45)
	var ask := Vector3(_KEYS.amount("right") - _KEYS.amount("left"), 0.0, _KEYS.amount("back") - _KEYS.amount("forward"))
	var move := Basis.from_euler(Vector3(_pitch, _yaw, 0.0)) * ask
	move.y += _KEYS.amount("jump") - _KEYS.amount("dive")
	if move.length_squared() < 0.0001:
		return
	var step := move.limit_length(1.0) * _SPEED * delta * (2.2 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var query := PhysicsRayQueryParameters3D.create(_spot, _spot + step + step.normalized() * _BUMP)
	var body := player.get_parent() as CollisionObject3D
	if body != null:
		query.exclude = [body.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		# Slides along the wall.
		step = step.slide(hit["normal"])
		query.from = _spot
		query.to = _spot + step + step.normalized() * _BUMP
		if step.length_squared() < 0.000001 or not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			return
	_spot = _center + (_spot + step - _center).limit_length(_LEASH)


func _on_grab(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_dragging = button.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _dragging else Input.MOUSE_MODE_VISIBLE
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(-3.0 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 3.0)
		return
	var moved := event as InputEventMouseMotion
	if moved != null and _dragging:
		var by := _KEYS.drag(moved.screen_relative) * 0.004 * (_fov / 52.0)
		_yaw -= by.x
		_pitch = clampf(_pitch - by.y, -1.45, 1.45)


func _zoom(by: float) -> void:
	_fov = clampf(_fov + by, 12.0, 85.0)


func _unhandled_input(event: InputEvent) -> void:
	var used := true
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if _KEYS.event_is_cancel(event) or _KEYS.event_is(event, "photo") or _KEYS.event_is(event, "book"):
		close()
	elif key != null and key.pressed and not key.echo and key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		take()
	elif key != null and key.pressed and not key.echo and key.physical_keycode == KEY_H:
		_hidden = not _hidden
		_bar.visible = not _hidden
	elif pad != null and pad.pressed:
		# Up and down are on Jump and Dive, so the picture is on Use.
		match pad.button_index:
			JOY_BUTTON_Y: take()
			JOY_BUTTON_X: _freeze()
			JOY_BUTTON_LEFT_SHOULDER: _step("pose", -1)
			JOY_BUTTON_RIGHT_SHOULDER: _step("pose", 1)
			JOY_BUTTON_LEFT_STICK: _step("look", 1)
			JOY_BUTTON_RIGHT_STICK: _step("frame", 1)
			_: used = false
	else:
		used = false
	# Nothing here should reach the book, the map or the chat box behind it.
	if used or key != null or pad != null:
		get_viewport().set_input_as_handled()


func _step(what: String, by: int) -> void:
	match what:
		"pose":
			_pose = posmod(_pose + by, _poses.size())
			_strike()
		"look":
			_look = posmod(_look + by, _LOOKS.size())
		"frame":
			_frame = posmod(_frame + by, _FRAMES.size())
	_refresh()


func _tilt(by: float) -> void:
	_roll = clampf(_roll + deg_to_rad(by), -PI * 0.5, PI * 0.5)


## Everyone nearby sees the emotion too.
func _strike() -> void:
	if _still:
		_freeze()
	var row := _poses[_pose]
	if int(row["emote"]) < 0:
		player._clear_emote()
		return
	player.play_emote(int(row["emote"]))
	var social := ToonSocial.live()
	if social != null:
		social.say(String(row.get("say", "%s waves.")).replace("%s", player.name_of(player)), true, int(row["emote"]), true)


## Stops the Toon in the middle of whatever they are doing.
func _freeze() -> void:
	_still = not _still
	player.process_mode = Node.PROCESS_MODE_DISABLED if _still else Node.PROCESS_MODE_INHERIT
	_refresh()


func _show_names() -> void:
	_names = not _names
	_refresh()


func _refresh() -> void:
	_shade.visible = _look > 0
	_paint.set_shader_parameter("look", _look)
	_buttons["still"].call("change", "", "Unfreeze" if _still else "Freeze", _LOOK.BLUE, false)
	_buttons["names"].call("change", "", "Hide Names" if _names else "Show Names", _LOOK.BLUE, false)
	_edge.queue_redraw()
	_bar.queue_redraw()


## The same picture F9 takes, without the bar.
func take() -> void:
	if _shooting:
		return
	_shooting = true
	_bar.visible = false
	var shutter := get_node_or_null("/root/ScreenshotKey")
	if shutter != null:
		# One frame with the bar gone, and then the picture.
		await get_tree().process_frame
		await shutter.call("take")
	_bar.visible = not _hidden
	_shooting = false


# ---- The bar and the frames --------------------------------------------------------------


func _seat() -> void:
	_laid = get_viewport().get_visible_rect().size
	_k = minf(_LOOK.step(_laid, 420.0), _laid.x * 0.98 / _WIDE)
	_bar.size = Vector2(_WIDE, _TALL) * _k
	_bar.position = Vector2((_laid.x - _bar.size.x) * 0.5, _laid.y - _bar.size.y - 10.0 * _k)
	for index: int in 3:
		var id := ["pose", "look", "frame"][index] as String
		_buttons[id + "<"].call("seat", 14.0 + index * 200.0, 28.0, 30.0, 32.0, _k)
		_buttons[id + ">"].call("seat", 174.0 + index * 200.0, 28.0, 30.0, 32.0, _k)
	_buttons["tilt<"].call("seat", 618.0, 28.0, 38.0, 32.0, _k)
	_buttons["tilt>"].call("seat", 662.0, 28.0, 38.0, 32.0, _k)
	_buttons["still"].call("seat", 14.0, 70.0, 130.0, 36.0, _k)
	_buttons["names"].call("seat", 150.0, 70.0, 130.0, 36.0, _k)
	_buttons["take"].call("seat", 710.0, 24.0, 136.0, 82.0, _k)
	_buttons["close"].call("seat", _WIDE - 26.0, -12.0, 32.0, 32.0, _k)
	_refresh()


func _draw_bar() -> void:
	var area := Rect2(Vector2.ZERO, _bar.size)
	_LOOK.ART.blob(_bar, area, 18.0 * _k, _LOOK.PURPLE.darkened(0.3), _LOOK.PURPLE.darkened(0.3))
	_LOOK.ART.blob(_bar, area.grow(-3.0 * _k), 15.0 * _k, Color(1.0, 0.98, 0.91), Color(0.98, 0.93, 0.8))
	for index: int in 3:
		var x := 14.0 + index * 200.0
		var words := [String(_poses[_pose]["text"]), _LOOKS[_look], _FRAMES[_frame]][index] as String
		_LOOK.ART.fit(_bar, ["Pose", "Color", "Frame"][index], Vector2(x + 95.0, 16.0) * _k, int(14.0 * _k), 120.0 * _k, _LOOK.INK)
		_LOOK.ART.shape(_bar, Rect2(Vector2(x + 34.0, 28.0) * _k, Vector2(122.0, 32.0) * _k), 9.0 * _k, Color.WHITE, Color.WHITE, [_LOOK.ORANGE, _LOOK.PINK, _LOOK.TEAL][index], 2.0 * _k)
		_LOOK.ART.fit(_bar, words, Vector2(x + 95.0, 44.0) * _k, int(16.0 * _k), 112.0 * _k, _LOOK.INK)
	_LOOK.ART.fit(_bar, "Tilt", Vector2(659.0, 16.0) * _k, int(14.0 * _k), 80.0 * _k, _LOOK.INK)
	var keys := "Y takes the picture.  X freezes.\nLB and RB change the pose." if _KEYS.on_pad else "%s, %s, %s, %s move.  %s and %s go up and down.\nDrag to look around.  Wheel zooms.  H hides this." % [_KEYS.label("forward"), _KEYS.label("left"), _KEYS.label("back"), _KEYS.label("right"), _KEYS.label("jump"), _KEYS.label("dive")]
	for line: int in 2:
		_LOOK.ART.fit(_bar, keys.get_slice("\n", line), Vector2(494.0, 80.0 + line * 17.0) * _k, int(14.0 * _k), 414.0 * _k, _LOOK.INK.lightened(0.2))


func _draw_edge() -> void:
	var view := _edge.size
	var unit := view.y / 100.0
	match _frame:
		1:
			var paper := Color(0.99, 0.98, 0.95)
			_ring(Rect2(unit * 4.0, unit * 4.0, view.x - unit * 8.0, view.y - unit * 18.0), paper)
			var called := player.name_of(player)
			_LOOK.ART.write(_edge, called, Vector2(view.x * 0.5, view.y - unit * 7.0), int(unit * 6.0), view.x * 0.8, _LOOK.INK)
		2:
			for row: Array in [[0.0, 3.4, Color(0.55, 0.32, 0.06)], [0.7, 2.0, Color(1.0, 0.82, 0.3)], [2.9, 0.5, Color(0.72, 0.46, 0.1)]]:
				_edge.draw_rect(Rect2(Vector2.ZERO, view).grow(-unit * (float(row[0]) + float(row[1]) * 0.5)), row[2], false, unit * float(row[1]))
		3:
			_edge.draw_rect(Rect2(0.0, 0.0, view.x, unit * 11.0), Color.BLACK)
			_edge.draw_rect(Rect2(0.0, view.y - unit * 11.0, view.x, unit * 11.0), Color.BLACK)
		4:
			# Everything outside a circle, as in the end of a cartoon.
			var r := view.y * 0.47
			var hub := view * 0.5
			var far := view.length()
			for part: int in 72:
				var a := Vector2.from_angle(TAU * part / 72.0)
				var b := Vector2.from_angle(TAU * (part + 1.02) / 72.0)
				_edge.draw_colored_polygon(PackedVector2Array([hub + a * r, hub + a * far, hub + b * far, hub + b * r]), Color.BLACK)
			_edge.draw_arc(hub, r, 0.0, TAU, 128, Color(1.0, 0.82, 0.3), unit * 1.2, true)


## Fills all of the window outside this box.
func _ring(hole: Rect2, tint: Color) -> void:
	var view := _edge.size
	_edge.draw_rect(Rect2(0.0, 0.0, view.x, hole.position.y), tint)
	_edge.draw_rect(Rect2(0.0, hole.end.y, view.x, view.y - hole.end.y), tint)
	_edge.draw_rect(Rect2(0.0, hole.position.y, hole.position.x, hole.size.y), tint)
	_edge.draw_rect(Rect2(hole.end.x, hole.position.y, view.x - hole.end.x, hole.size.y), tint)
