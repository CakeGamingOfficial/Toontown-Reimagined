class_name TutorialHarry
extends Node

## quest_assign_110. Harry's reward for the Flunky, matching the tutorial
## recording: the book button flies to the corner, then he walks the pages
## for the map, the gags, and the new trolley ToonTask.

## How far above his head bone the top of his head is.
const _HEAD_TOP := 1.0
const _BLACK := Color(0.08, 0.08, 0.1)
const _TEAL := Color(0.0, 0.58, 0.64)
const _LOOK := preload("res://scenes/interiors/tutorial_book_look.gd")
const _STAGE := preload("res://scenes/interiors/tutorial_stage.gd")

var _host: Node
var _harry: ToonActor
var _running := false
var _waiting := false
var _advance := false
var _ducked := false
var _music_db := 0.0
var _arrow_mode := ""
var _world: PanelContainer
var _world_label: Label
var _world_arrow: TextureRect
var _look: _LOOK


func play(host: Node, harry: ToonActor) -> void:
	_STAGE.hush(harry, true)
	_host = host
	_harry = harry
	_running = true
	_host.call("set_cutscene", true)
	_host.call("hold_camera", true)
	_build_world_bubble()
	_frame()
	_face_player()
	var tasks := _tasks()
	if tasks != null and tasks.book_ready():
		_finish()
		return
	if tasks == null or not tasks.is_complete(101):
		await _world_line("Looks like you still have more work to do on that task!", _BLACK)
		_finish()
		return
	_duck_music()
	await _world_line("Good work defeating that Flunky. Let me give you a Shticker Book...", _BLACK)
	await _offer_hand()
	var book := _book()
	if book != null:
		await _build_look()
		await book.present_button(_hand_spot(), _look)
	await _world_line("The book is full of good stuff.", _TEAL)
	_aim_button()
	_show_world("Open it, and I'll show you.", _BLACK, false)
	if book != null:
		book.arm_open()
		if not book.is_open():
			await book.book_opened
	_arrows_off()
	_hide_world()
	await _lower_hand()
	await get_tree().create_timer(0.5).timeout
	await _book_line("The map shows where you've been.", _BLACK)
	_aim_page()
	_show_book("Turn the page to see your gags...", _BLACK, false)
	if book != null:
		book.arm_next()
		await _wait_page(book, ShtickerBook.PAGE_GAGS)
	_arrows_off()
	await _book_line("Uh oh! You have no gags! I will assign you a task.", _TEAL)
	if tasks != null:
		tasks.turn_in(101)
	_aim_page()
	_show_book("Turn the page to see your tasks.", _TEAL, false)
	if book != null:
		book.arm_next()
		await _wait_page(book, ShtickerBook.PAGE_TASKS)
	_arrows_off()
	if book != null and _look != null:
		_look.ring = book.first_task_rect()
	await _book_line("Take a ride on the trolley, and earn jelly beans to buy gags!", _TEAL)
	if _look != null:
		_look.ring = Rect2()
	await _book_line("To get to the trolley, go out the door behind me and head for the playground.", _TEAL)
	_aim_button()
	_show_book("Now, close the book and find the trolley!", _BLACK, false)
	if book != null:
		book.arm_close()
		await book.book_closed
	_arrows_off()
	_hide_book()
	_frame_door()
	_harry.play_gesture("rpoint", 1.0, true)
	# He is out of the picture, so his face comes along on the card.
	await _book_line("Flippy is waiting outside to meet you. He'll show you how to talk to other Toons!", _TEAL)
	_hide_book()
	_harry.clear_gesture()
	_frame()
	_harry.play_gesture("wave", 1.0, true)
	await _world_line("Return to Toon HQ when you are done. Bye!", _BLACK)
	_finish()


func _process(delta: float) -> void:
	if not _running:
		return
	if _harry != null:
		_harry.set_dialogue(delta)
	_place_world_bubble()
	_place_look()
	if _arrow_mode == "button":
		_aim_button()
	elif _arrow_mode == "page":
		_aim_page()


## The open page swallows clicks before they get to _unhandled_input, so while the book is
## up any click moves his words along. One press only ever moves them along once.
func _input(event: InputEvent) -> void:
	if not _waiting or _advance or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var book := _book()
	if event.is_action_pressed("ui_accept") or (_is_click(event) and book != null and book.is_open()):
		_advance = true
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _waiting and _is_click(event):
		_advance = true


func _is_click(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	return click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT


func _finish() -> void:
	_running = false
	_waiting = false
	_arrow_mode = ""
	_hide_world()
	_hide_book()
	_arrows_off()
	if _world != null:
		_world.queue_free()
		_world = null
	if _look != null:
		_look.queue_free()
		_look = null
	if _harry != null:
		_STAGE.hush(_harry, false)
		_harry.clear_gesture()
		_harry.set_locomotion(0.0, false, false, 0.05)
	_restore_music()
	if _host != null:
		_STAGE.halt(_camera())
		_host.call("hold_camera", false)
		_host.call("set_cutscene", false)


func _world_line(text: String, color: Color) -> void:
	_show_world(text, color, true)
	await _confirm()
	_hide_world()


func _book_line(text: String, color: Color) -> void:
	_show_book(text, color, true)
	await _confirm()


func _confirm() -> void:
	_waiting = true
	_advance = false
	var book := _book()
	if book != null and book.is_open():
		book.let_clicks_through(true)
	while not _advance:
		await get_tree().process_frame
	_advance = false
	_waiting = false
	if book != null:
		book.let_clicks_through(false)


func _wait_page(book: ShtickerBook, index: int) -> void:
	while book.page() != index:
		await book.page_ready


func _offer_hand() -> void:
	if _harry == null:
		return
	_harry.play_gesture("rstart", 1.8, false)
	while is_instance_valid(_harry) and not _harry.gesture_finished():
		await get_tree().process_frame
	if is_instance_valid(_harry):
		_harry.play_gesture("rhand", 1.0, true)


func _lower_hand() -> void:
	if _harry == null:
		return
	_harry.play_gesture("rstart", -1.5, false)
	while is_instance_valid(_harry) and not _harry.gesture_finished():
		await get_tree().process_frame
	if is_instance_valid(_harry):
		_harry.clear_gesture()
		_harry.set_locomotion(0.0, false, false, 0.05)


func _frame() -> void:
	var camera := _camera()
	if camera == null or _harry == null:
		return
	# DistributedNPCToon.setupCamera, the quest-movie side, but high enough to see over the counter.
	var forward := _forward(180.0)
	var right := _right(180.0)
	var height := 4.2
	var head := _find(_harry, "def_head")
	if head:
		height = maxf(head.global_position.y - _harry.global_position.y, 3.0)
	# He stands to the right, which leaves room for his words and for the book.
	var eyes := _harry.global_position + right * 1.6 + Vector3(0.0, height - 0.3, 0.0)
	var near := _harry.global_position + right * -4.0 + forward * 9.0 + Vector3(0.0, height + 0.9, 0.0)
	_STAGE.cut(camera, eyes + (near - eyes) * 1.25 + Vector3.UP * 0.6, eyes)
	_STAGE.glide(self, camera, near, eyes, 3.0)


## The door to the playground, up the steps behind him.
func _frame_door() -> void:
	var camera := _camera()
	var hq := _host.get_node_or_null("TutorialHQ")
	if camera == null or hq == null or _harry == null:
		return
	var door: Vector3 = hq.call("exit_spot")
	if not door.is_finite():
		return
	var here := _harry.global_position
	var away := Vector3(here.x - door.x, 0.0, here.z - door.z).normalized()
	var side := away.cross(Vector3.UP)
	var look := Vector3(door.x, door.y + 3.4, door.z)
	_STAGE.cut(camera, here + away * 3.0 + side * 6.5 + Vector3.UP * 7.4, look)
	_STAGE.glide(self, camera, here + away * 0.5 + side * 5.5 + Vector3.UP * 7.6, look, 4.0)


func _face_player() -> void:
	var body := _host.get_node_or_null("Player") as Node3D
	if body == null or _harry == null:
		return
	var actor: ToonActor = null
	for child in body.get_children():
		if child is ToonActor:
			actor = child as ToonActor
			break
	if actor == null:
		return
	var to := _harry.global_position - actor.global_position
	var heading := rad_to_deg(atan2(-to.x, -to.z))
	if _host.has_method("face_actor"):
		_host.call("face_actor", actor, heading)


func _tasks() -> ToonTasks:
	if _host == null or not _host.has_method("tasks"):
		return null
	return _host.call("tasks") as ToonTasks


func _book() -> ShtickerBook:
	if _host == null or not _host.has_method("shticker"):
		return null
	return _host.call("shticker") as ShtickerBook


func _camera() -> Camera3D:
	if _host == null:
		return null
	return _host.get_node_or_null("Camera") as Camera3D


func _duck_music() -> void:
	var music := _host.get_node_or_null("ToontorialMusic") as AudioStreamPlayer
	if music == null:
		return
	_music_db = music.volume_db
	_ducked = true
	music.volume_db = linear_to_db(0.4)


func _restore_music() -> void:
	if not _ducked or _host == null:
		return
	var music := _host.get_node_or_null("ToontorialMusic") as AudioStreamPlayer
	if music != null:
		music.volume_db = _music_db
	_ducked = false


func _build_world_bubble() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	panel.z_index = 30
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.98)
	box.border_color = Color(0, 0, 0)
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	box.content_margin_left = 16
	box.content_margin_right = 28
	box.content_margin_top = 10
	box.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	_world_label = Label.new()
	_world_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(_world_label, _BLACK, 22, Color(0, 0, 0, 0), 0)
	column.add_child(_world_label)
	_hud().add_child(panel)
	_world = panel
	_world_arrow = ToonGui.attach_next_arrow(panel)
	_world_arrow.visible = false


func _show_world(text: String, color: Color, confirm: bool) -> void:
	_hide_book()
	ToonGui.show_speech(_world_label, text, 22)
	_world_label.add_theme_color_override("font_color", color)
	_world_arrow.visible = confirm
	_world.visible = true
	ToonSpeech.npc(_harry, text)


func _hide_world() -> void:
	if _world != null:
		_world.visible = false


func _place_world_bubble() -> void:
	if _world == null or not _world.visible or _harry == null:
		return
	var camera := _camera()
	if camera == null:
		_world.visible = false
		return
	_world.reset_size()
	var view := camera.get_viewport().get_visible_rect().size
	var head := _find(_harry, "def_head")
	var point := (head.global_position if head != null else _harry.global_position + Vector3.UP * 3.5) + Vector3.UP * _HEAD_TOP
	var spot := view * 0.5
	if not camera.is_position_behind(point):
		spot = camera.unproject_position(point)
	# The tail hangs a third of the way along the box, so that part goes over his head.
	var tail := _world.size.y + view.y * 0.028
	_world.position = (spot - Vector2(_world.size.x * 0.36, tail)).clamp(Vector2(16.0, 16.0), (view - _world.size - Vector2(16.0, 34.0)).max(Vector2(16.0, 16.0)))


func _build_look() -> void:
	var book := _book()
	if book == null or _look != null:
		return
	var face := await _portrait()
	_look = _LOOK.new()
	_look.portrait = face
	_look.z_index = 40
	book.add_child(_look)


## The hand he holds the book out in, on the screen.
func _hand_spot() -> Vector2:
	var camera := _camera()
	var hand := _find(_harry, "def_joint_right_hold")
	if camera == null or hand == null or camera.is_position_behind(hand.global_position):
		return Vector2.INF
	return camera.unproject_position(hand.global_position)


func _portrait() -> Texture2D:
	var port := SubViewport.new()
	port.name = "HarryHead"
	port.own_world_3d = true
	port.transparent_bg = true
	port.size = Vector2i(200, 248)
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var world := Node3D.new()
	port.add_child(world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(1, 1, 1)
	environment.ambient_light_energy = 1.2
	env.environment = environment
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28.0, 35.0, 0.0)
	world.add_child(sun)
	var actor := ToonActor.new()
	world.add_child(actor)
	actor.show_style(_harry_style())
	_hide_body(actor)
	var cam := Camera3D.new()
	# ToonHeadFrame uses the flat GUI camera. A close perspective lens sits
	# on the muzzle and balloons the skull over the speech balloon.
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.7
	world.add_child(cam)
	await get_tree().process_frame
	var focus := actor.global_position + Vector3(0.0, 3.5, 0.0)
	var head := _find(actor, "def_head")
	if head:
		focus = head.global_position + Vector3(0.0, 0.24, 0.0)
	cam.global_position = focus + Vector3(0.0, 0.0, 4.0)
	cam.look_at(focus, Vector3.UP)
	cam.current = true
	return port.get_texture()


func _hide_body(node: Node) -> void:
	var part := String(node.name)
	# ToonHeadFrame shows the head only. The shirt under this camera reads as Harry.
	if node is MeshInstance3D and not _is_head_part(part):
		node.visible = false
	for child in node.get_children():
		_hide_body(child)


func _is_head_part(part: String) -> bool:
	return part.begins_with("head") or part.begins_with("ears") or part.begins_with("eyes") or part.begins_with("muzzle") or part.begins_with("eyelash") or part == "nose" or part == "node" or part == "node2" or part.contains("pupil")


func _harry_style() -> ToonStyle:
	var style := ToonStyle.new()
	style.first_name = "HQ"
	style.last_name = "Harry"
	style.gender = "m"
	style.head = "dls"
	style.torso = "ms"
	style.legs = "m"
	style.arm_color = 6
	style.glove_color = 0
	style.leg_color = 6
	style.head_color = 6
	style.top_tex = 0
	style.top_color = 10
	style.bot_tex = 2
	style.bot_color = 9
	return style


func _show_book(text: String, _color: Color, confirm: bool) -> void:
	_hide_world()
	if _look == null:
		return
	_look.say(text, confirm)
	ToonSpeech.npc(_harry, text)
	_place_look()


func _hide_book() -> void:
	if _look != null:
		_look.clear()


func _place_look() -> void:
	var book := _book()
	if _look == null or book == null:
		return
	var area := book.cover_rect()
	if not book.is_open():
		# The Laff meter is back in its corner, so the card starts to the right of it.
		var left := maxf(area.position.x, _look.size.y * 0.26)
		area = Rect2(left, area.position.y, area.end.x - left, area.size.y)
	_look.book = area


func _aim_button() -> void:
	var book := _book()
	if book == null:
		return
	book.arm_open()
	_arrow_mode = "button"
	_point(book.button_rect(), Vector2.UP)


func _aim_page() -> void:
	var book := _book()
	if book == null:
		return
	_arrow_mode = "page"
	_point(book.turn_rect(), Vector2.DOWN)


func _point(rect: Rect2, from: Vector2) -> void:
	if _look != null:
		_look.target = rect
		_look.from = from


func _arrows_off() -> void:
	_arrow_mode = ""
	if _look != null:
		_look.target = Rect2()


func _hud() -> Node:
	if _host != null and _host.has_method("hud"):
		var layer := _host.call("hud") as Node
		if layer != null:
			return layer
	return self


func _forward(heading: float) -> Vector3:
	return _basis(heading) * Vector3(0, 1, 0)


func _right(heading: float) -> Vector3:
	return _basis(heading) * Vector3(1, 0, 0)


func _basis(heading: float) -> Basis:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	return upright.rotated(Vector3.UP, deg_to_rad(heading))


func _find(node: Node, wanted: String) -> Node3D:
	if node.name == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, wanted)
		if found:
			return found
	return null
