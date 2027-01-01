extends Control

## Six slots on the original Pick a Toon background. An empty slot starts
## Make a Toon. Play starts the Toontorial until that toon has reached a
## playground. After that, Play teleports them to their last hood.

const _SharpView := preload("res://scenes/gui/sharp_view.gd")
const MAKE_SCENE := "res://scenes/toons/make_a_toon.tscn"
const PLAY_SCENE := "res://scenes/interiors/toontorial.tscn"
const _REVIEW := preload("res://scenes/toons/name_review.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _MAKER := preload("res://scenes/toons/make_a_toon.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _ARRIVAL := preload("res://scenes/playgrounds/playground_toon.gd")
## Where the six cards sit, tilted the way they always were.
const _ART := preload("res://scenes/shticker/card_art.gd")
const _TINTS: Array[Color] = [Color(0.98, 0.32, 0.32), Color(0.6, 0.85, 0.28), Color(0.58, 0.35, 0.92), Color(0.27, 0.65, 1.0), Color(0.93, 0.38, 0.72), Color(1.0, 0.8, 0.2)]
const _AREAS: Array[Rect2] = [
	Rect2(0.050, 0.154, 0.260, 0.330),
	Rect2(0.373, 0.189, 0.260, 0.320),
	Rect2(0.689, 0.175, 0.266, 0.311),
	Rect2(0.045, 0.554, 0.271, 0.324),
	Rect2(0.375, 0.608, 0.258, 0.303),
	Rect2(0.701, 0.556, 0.256, 0.324),
]
const _TILT: Array[float] = [3.0, -4.0, 1.5, -2.5, 2.0, -3.0]
## The cards spread out on a wide screen, but only this far.
const _CARD_ASPECT := 1.62
# QuitBtn in pick_a_toon_gui: a 0.425 by 0.1083 card, scaled 1.05.
const _QUIT_SIZE := Vector2(0.425 * 1.05, 0.108333 * 1.05)
const _YELLOW := Color(1.0, 0.9, 0.1, 1.0)
# ToontownStart and enterChooseAvatar loop tt_theme at 0.9 on this screen.
const THEME_PATH := "res://assets/toons/audio/tt_theme.mp3"
const THEME_VOLUME := 0.9

var _confirm: Control
var _confirm_slot := -1
var _leaving := false
var _shield: Control
## A click that dismisses a dialog can be offered to the slot underneath it.
## The shield stays above the slots until that mouse button has been up.
var _guard_left := 0
static var arrive_from_black := false
## The next Options popup, built ahead of the click.
var _next_options: OptionsPanel


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ToonNet.is_dedicated():
		_show_dedicated()
		return
	_build()
	resized.connect(_layout)
	_layout()
	_play_theme()
	_refresh_shield()
	if not multiplayer.server_disconnected.is_connected(_server_closed):
		multiplayer.server_disconnected.connect(_server_closed)
	if not multiplayer.connection_failed.is_connected(_launch_failed):
		multiplayer.connection_failed.connect(_launch_failed)
	if not multiplayer.connected_to_server.is_connected(_launch_arrived):
		multiplayer.connected_to_server.connect(_launch_arrived)
	_offer_server()
	if arrive_from_black:
		arrive_from_black = false
		_fade_in()
	_prepare_options()
	_ask_fallen()


## The first permadeath Toon that went sad and still waits for an answer, or -1.
func _fallen_slot() -> int:
	for index: int in ToonRoster.SLOT_COUNT:
		if ToonRoster.get_slot(index) != null and ToonLoadout.for_slot(index).fallen:
			return index
	return -1


## A permadeath Toon that went sad is not played again until the player picks one of these.
func _ask_fallen() -> void:
	var index := _fallen_slot()
	if index < 0:
		return
	var toon := ToonRoster.get_slot(index)
	var done := ToonTasks.for_slot(index).finished_ids().size()
	var words := "%s went sad, and that was their only life. They reached %d Laff and finished %d ToonTask%s.\n\nYou can keep them as a normal Toon without permadeath, or say goodbye for good." % [toon.display_name(), ToonLoadout.for_slot(index).max_hp, done, "" if done == 1 else "s"]
	_fallen_card("Out of Lives!", words, "Keep Toon", _FORM.GREEN, _keep_fallen.bind(index), "Say Goodbye", _FORM.RED, _sure_goodbye.bind(index))


func _sure_goodbye(index: int) -> void:
	_drop_card()
	_fallen_card("Are You Sure?", "%s will be deleted forever, along with their gags, jellybeans and everything else." % ToonRoster.get_slot(index).display_name(), "Go Back", _FORM.YELLOW, _back_to_fallen, "Delete Toon", _FORM.RED, _bury.bind(index))


func _back_to_fallen() -> void:
	_drop_card()
	_ask_fallen()


func _keep_fallen(index: int) -> void:
	ToonLoadout.for_slot(index).spare()
	_after_fallen()


func _bury(index: int) -> void:
	ToonRoster.clear_slot(index)
	_after_fallen()


## The slots are drawn again, and then the next Toon that waits is asked about.
func _after_fallen() -> void:
	_drop_card()
	_rebuild.call_deferred()
	_ask_fallen.call_deferred()


func _drop_card() -> void:
	_swallow_click()
	_dismiss_confirm()


func _fallen_card(heading: String, words: String, left: String, left_tint: Color, on_left: Callable, right: String, right_tint: Color, on_right: Callable) -> void:
	var dim := ColorRect.new()
	dim.name = "Goodbye"
	dim.color = Color(0.03, 0.05, 0.2, 0.6)
	dim.z_index = 70
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_confirm = dim
	_refresh_shield()
	var first := _FORM.Push.new(left, left_tint)
	first.name = "Left"
	first.pressed.connect(on_left)
	var second := _FORM.Push.new(right, right_tint)
	second.name = "Right"
	second.pressed.connect(on_right)
	var place := func() -> void:
		var k := size.y / 720.0
		first.put(Rect2(size.x * 0.5 - 220.0 * k, size.y * 0.5 + 82.0 * k, 200.0 * k, 46.0 * k), int(22.0 * k))
		second.put(Rect2(size.x * 0.5 + 20.0 * k, size.y * 0.5 + 82.0 * k, 200.0 * k, 46.0 * k), int(22.0 * k))
		dim.queue_redraw()
	dim.draw.connect(func() -> void:
		var k := size.y / 720.0
		var box := Rect2(size * 0.5 - Vector2(290.0, 150.0) * k, Vector2(580.0, 300.0) * k)
		_ART.card(dim, box, 26.0 * k, _FORM.BLUE, 6.0 * k)
		_ART.write(dim, heading, Vector2(box.get_center().x, box.position.y + 40.0 * k), int(34.0 * k), box.size.x - 40.0 * k, Color(1.0, 0.85, 0.2), _ART.INK, int(9.0 * k))
		preload("res://scenes/gui/bright_card.gd").wrap(dim, words, Rect2(box.position + Vector2(36.0, 72.0) * k, Vector2(508.0, 150.0) * k), int(20.0 * k), _ART.INK)
	)
	dim.resized.connect(place)
	dim.add_child(first)
	dim.add_child(second)
	place.call()


func _exit_tree() -> void:
	if _next_options != null:
		_next_options.free()
		_next_options = null


func _prepare_options_soon() -> void:
	if is_inside_tree():
		get_tree().create_timer(0.3).timeout.connect(_prepare_options)


func _prepare_options() -> void:
	if _next_options == null and is_inside_tree() and not _leaving:
		_next_options = OptionsPanel.prepare_popup(get_viewport_rect().size)


func _show_dedicated() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.45, 0.72, 0.95)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 48
	label.offset_top = 48
	label.offset_right = -48
	label.offset_bottom = -48
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = ToonNet.status_text()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	ToonGui.style_label(label, Color(0.05, 0.12, 0.28), 28, Color(1, 1, 1, 0.85), 2)


func _server_closed() -> void:
	_offer_server()


func _offer_server() -> void:
	# The launcher already chose solo, host, or join. This screen does not ask.
	if ToonNet.launch_waiting():
		_show_launch_wait()
		return
	var problem := ToonNet.launch_error()
	if problem != "":
		ToonNet.clear_launch_error()
		_show_launch_problem(problem)


func _show_launch_wait() -> void:
	if get_node_or_null("LaunchWait") != null:
		return
	var wait := ColorRect.new()
	wait.name = "LaunchWait"
	wait.color = Color(0.05, 0.08, 0.16, 0.45)
	wait.set_anchors_preset(Control.PRESET_FULL_RECT)
	wait.mouse_filter = Control.MOUSE_FILTER_STOP
	wait.z_index = 80
	add_child(wait)
	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text = "Joining %s..." % ToonNet.launch_target()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wait.add_child(label)
	ToonGui.style_label(label, Color(1.0, 0.95, 0.7), 42, Color(0.05, 0.1, 0.2), 8)
	_refresh_shield()


func _launch_arrived() -> void:
	_drop_launch_wait()
	_refresh_shield()


func _launch_failed() -> void:
	_drop_launch_wait()
	_offer_server()


## queue_free still leaves the cover in the tree for this frame. The shield
## would stay up, and a failed join would never show its message.
func _drop_launch_wait() -> void:
	var wait := get_node_or_null("LaunchWait")
	if wait != null:
		wait.free()


func _show_launch_problem(problem: String) -> void:
	if get_node_or_null("LaunchWait") != null:
		return
	var wait := ColorRect.new()
	wait.name = "LaunchWait"
	wait.color = Color(0.05, 0.08, 0.16, 0.72)
	wait.set_anchors_preset(Control.PRESET_FULL_RECT)
	wait.mouse_filter = Control.MOUSE_FILTER_STOP
	wait.z_index = 80
	add_child(wait)
	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_bottom = -80
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = problem
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wait.add_child(label)
	ToonGui.style_label(label, Color(1.0, 0.95, 0.7), 36, Color(0.05, 0.1, 0.2), 6)
	var quit := Button.new()
	quit.text = "Quit"
	quit.set_anchors_preset(Control.PRESET_CENTER)
	quit.offset_left = -80
	quit.offset_top = 40
	quit.offset_right = 80
	quit.offset_bottom = 88
	quit.pressed.connect(func() -> void: get_tree().quit())
	wait.add_child(quit)
	_refresh_shield()


func _play_theme() -> void:
	var stream := load(THEME_PATH) as AudioStreamMP3
	if stream == null:
		return
	stream = stream.duplicate() as AudioStreamMP3
	stream.loop = true
	var player := ToonAudio.music_player()
	player.name = "ThemeMusic"
	player.stream = stream
	player.volume_db = linear_to_db(THEME_VOLUME)
	add_child(player)
	player.play()


func _build() -> void:
	var background := Control.new()
	background.name = "Background"
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.draw.connect(_draw_background.bind(background))
	add_child(background)

	var title := Label.new()
	title.name = "Title"
	title.text = "PICK  A  TOON  TO  PLAY"
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	for index in ToonRoster.SLOT_COUNT:
		add_child(_slot(index))

	var quit := TextureButton.new()
	quit.name = "Quit"
	quit.ignore_texture_size = true
	ToonGui.pill_art(quit)
	quit.pressed.connect(func() -> void:
		get_tree().quit()
	)
	quit.z_index = 35
	quit.button_down.connect(_swallow_click)
	ToonGui.button_sounds(quit)
	add_child(quit)
	var quit_label := Label.new()
	quit_label.name = "QuitLabel"
	quit_label.text = "QUIT"
	quit_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	quit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quit_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quit.add_child(quit_label)
	var options := TextureButton.new()
	options.name = "Options"
	options.ignore_texture_size = true
	ToonGui.pill_art(options)
	options.pressed.connect(_toggle_options)
	options.z_index = 35
	options.button_down.connect(_swallow_click)
	ToonGui.button_sounds(options)
	add_child(options)
	var shield := ColorRect.new()
	shield.name = "ClickShield"
	shield.color = Color(0, 0, 0, 0)
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.z_index = 30
	shield.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shield)
	_shield = shield
	var options_label := Label.new()
	options_label.name = "OptionsLabel"
	options_label.text = "OPTIONS"
	options_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	options_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	options_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	options.add_child(options_label)


func _toggle_options() -> void:
	_swallow_click()
	var open := get_node_or_null("OptionsPanel") as OptionsPanel
	if open != null:
		open.call("_request_close")
		return
	var panel := OptionsPanel.open_popup(self, _next_options)
	_next_options = null
	panel.name = "OptionsPanel"
	# Settings may change while it is open, so the next one is built after it closes.
	panel.tree_exited.connect(_prepare_options_soon, CONNECT_DEFERRED)


func _card_rect() -> Rect2:
	if size.x / size.y >= _CARD_ASPECT:
		var width := size.y * _CARD_ASPECT
		return Rect2((size.x - width) * 0.5, 0.0, width, size.y)
	var height := size.x / _CARD_ASPECT
	return Rect2(0.0, (size.y - height) * 0.5, size.x, height)


func _layout() -> void:
	if size.y < 2.0:
		return
	var card := _card_rect()
	get_node("Background").queue_redraw()
	var title := get_node_or_null("Title") as Label
	if title:
		title.offset_top = card.position.y + card.size.y * 0.02
		title.offset_bottom = card.position.y + card.size.y * 0.14
		ToonGui.style_title(title, _YELLOW, int(card.size.y * 0.07))
	var quit := get_node_or_null("Quit") as TextureButton
	if quit:
		# The visible screen is the 4:3 card. The button sits in that corner,
		# and the caption is sized to the button so it stays inside it.
		var unit := card.size.y * 0.5
		var quit_size := _QUIT_SIZE * unit
		var margin := Vector2(0.04, 0.04) * unit
		quit.position = card.position + Vector2(card.size.x - quit_size.x - margin.x, card.size.y - quit_size.y - margin.y)
		quit.size = quit_size
		var quit_label := quit.get_node_or_null("QuitLabel") as Label
		if quit_label:
			# The sign font's letters sit high in the line. Dropping the label
			# recenters them, and the size stops short of the pill's rim.
			quit_label.set_anchors_preset(Control.PRESET_FULL_RECT)
			var drop := quit_size.y * 0.05
			quit_label.offset_left = 0.0
			quit_label.offset_top = drop
			quit_label.offset_right = 0.0
			quit_label.offset_bottom = drop
			quit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			quit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			ToonGui.style_sign(quit_label, _ART.INK, int(quit_size.y * 0.62), Color(0, 0, 0, 0), 0)
		var options := get_node_or_null("Options") as TextureButton
		if options:
			var options_size := quit_size
			var gap := margin.x
			options.position = quit.position - Vector2(options_size.x + gap, 0.0)
			options.size = options_size
			var options_label := options.get_node_or_null("OptionsLabel") as Label
			if options_label:
				options_label.set_anchors_preset(Control.PRESET_FULL_RECT)
				var drop := options_size.y * 0.05
				options_label.offset_left = 0.0
				options_label.offset_top = drop
				options_label.offset_right = 0.0
				options_label.offset_bottom = drop
				options_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				options_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				ToonGui.style_sign(options_label, _ART.INK, int(options_size.y * 0.42), Color(0, 0, 0, 0), 0)
	for index in ToonRoster.SLOT_COUNT:
		var panel := get_node_or_null("Slot%d" % index) as Control
		if panel == null:
			continue
		var area := _AREAS[index]
		panel.position = card.position + Vector2(area.position.x * card.size.x, area.position.y * card.size.y)
		panel.size = Vector2(area.size.x * card.size.x, area.size.y * card.size.y)
		panel.pivot_offset = panel.size * 0.5
		panel.rotation_degrees = _TILT[index]
		_layout_slot(panel, index)


func _slot(index: int) -> Control:
	var panel := Control.new()
	panel.name = "Slot%d" % index
	var button := Button.new()
	button.flat = true
	button.set_anchors_preset(Control.PRESET_FULL_RECT)
	ToonGui.button_sounds(button)
	panel.add_child(button)
	var plate := Control.new()
	plate.name = "Plate"
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.draw.connect(_draw_plate.bind(plate, button, index))
	button.add_child(plate)
	button.mouse_entered.connect(_hover_slot.bind(panel, plate, true))
	button.mouse_exited.connect(_hover_slot.bind(panel, plate, false))

	var toon := ToonRoster.get_slot(index)
	if toon == null:
		var make := Label.new()
		make.name = "Prompt"
		make.text = "MAKE A\nTOON"
		make.set_anchors_preset(Control.PRESET_FULL_RECT)
		make.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		make.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		make.mouse_filter = Control.MOUSE_FILTER_IGNORE
		make.pivot_offset = Vector2.ZERO
		button.add_child(make)
		button.mouse_entered.connect(func() -> void:
			make.modulate = Color(1, 1, 1, 1)
			# text2_scale 0.12 against the resting text0_scale 0.1.
			make.scale = Vector2(1.08, 1.08)
		)
		button.mouse_exited.connect(func() -> void:
			make.modulate = Color(1, 1, 1, 0.85)
			make.scale = Vector2.ONE
		)
		make.modulate = Color(1, 1, 1, 0.85)
		button.pressed.connect(_make_toon.bind(index))
		return panel

	_add_head(button, toon)
	var the_name := Label.new()
	the_name.name = "ToonName"
	# An approved name shows here first, the way AvatarChoice does it.
	the_name.text = toon.wish_name if toon.wish_state == _REVIEW.APPROVED else toon.display_name()
	the_name.set_anchors_preset(Control.PRESET_TOP_WIDE)
	the_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	the_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	the_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	the_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(the_name)

	var status := Label.new()
	status.name = "Status"
	status.text = "" if toon.name_seen else "Name Approved!"
	match toon.wish_state:
		_REVIEW.PENDING:
			status.text = "Under Review"
		_REVIEW.APPROVED:
			status.text = "Name Approved!"
		_REVIEW.REJECTED:
			status.text = "Name Rejected"
		_REVIEW.OPEN:
			status.text = ""
	status.set_anchors_preset(Control.PRESET_FULL_RECT)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(status)

	var play := Label.new()
	play.name = "Play"
	play.text = "PLAY THIS TOON"
	play.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	play.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.modulate = Color(1, 1, 1, 0)
	button.add_child(play)
	button.mouse_entered.connect(func() -> void:
		play.modulate = Color(1, 1, 1, 1)
		status.modulate = Color(1, 1, 1, 0)
	)
	button.mouse_exited.connect(func() -> void:
		play.modulate = Color(1, 1, 1, 0)
		status.modulate = Color(1, 1, 1, 1)
	)
	button.pressed.connect(_play.bind(index))

	if toon.wish_state == _REVIEW.OPEN:
		var rename := _FORM.Push.new("Name Your Toon!", _FORM.YELLOW)
		rename.name = "Rename"
		rename.pressed.connect(_name_toon.bind(index))
		panel.add_child(rename)

	if ToonTasks.for_slot(index).hard_on():
		var flame := TextureRect.new()
		flame.name = "Hard"
		flame.texture = preload("res://assets/gui/quests/icons/hard.png")
		flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		flame.tooltip_text = "Hard Mode"
		flame.mouse_filter = Control.MOUSE_FILTER_PASS
		panel.add_child(flame)
	if ToonLoadout.for_slot(index).has_one_life():
		var heart := Label.new()
		heart.name = "OneLife"
		heart.text = "1 Life"
		heart.tooltip_text = "Permadeath: this Toon is deleted if they go sad"
		heart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heart.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heart.mouse_filter = Control.MOUSE_FILTER_PASS
		panel.add_child(heart)

	var trash := TextureButton.new()
	trash.name = "Trash"
	trash.texture_normal = preload("res://assets/toons/gui/TrashCan_CLSD.png")
	trash.texture_hover = preload("res://assets/toons/gui/TrashCan_RLVR.png")
	trash.texture_pressed = preload("res://assets/toons/gui/TrashCan_OPEN.png")
	trash.ignore_texture_size = true
	trash.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	trash.pressed.connect(_ask_delete.bind(index))
	ToonGui.button_sounds(trash)
	panel.add_child(trash)
	return panel


func _layout_slot(panel: Control, _index: int) -> void:
	var prompt := panel.find_child("Prompt", true, false) as Label
	if prompt:
		prompt.offset_top = panel.size.y * 0.36
		ToonGui.style_sign(prompt, Color.WHITE, int(panel.size.y * 0.115), _ART.INK, int(panel.size.y * 0.05))
		prompt.pivot_offset = prompt.size * 0.5
	var the_name := panel.find_child("ToonName", true, false) as Label
	if the_name:
		the_name.offset_left = panel.size.x * 0.08
		the_name.offset_right = -panel.size.x * 0.08
		the_name.offset_top = panel.size.y * 0.05
		the_name.offset_bottom = panel.size.y * 0.2
		the_name.pivot_offset = the_name.size * 0.5
		the_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		# A long name gets smaller letters, so it stays on its ribbon.
		var name_px := int(panel.size.y * 0.105)
		while name_px > 9 and ToonGui.font().get_string_size(the_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x > panel.size.x * 0.8:
			name_px -= 1
		ToonGui.style_label(the_name, _ART.INK, name_px, Color.TRANSPARENT, 0)
	var status := panel.find_child("Status", true, false) as Label
	if status:
		# AvatarChoice.statusText sits level, under the chin at the foot of the square.
		status.offset_top = panel.size.y * 0.72
		status.offset_bottom = -panel.size.y * 0.06
		status.offset_right = -panel.size.x * 0.08
		ToonGui.style_label(status, Color.WHITE, int(panel.size.y * 0.08), _ART.INK, int(panel.size.y * 0.035))
	var play := panel.find_child("Play", true, false) as Label
	if play:
		play.offset_top = -panel.size.y * 0.22
		play.offset_bottom = -panel.size.y * 0.06
		ToonGui.style_sign(play, _YELLOW, int(panel.size.y * 0.085), _ART.INK, int(panel.size.y * 0.04))
	var rename := panel.get_node_or_null("Rename") as _FORM.Push
	if rename:
		rename.put(Rect2(panel.size.x * 0.04, panel.size.y * 0.2, panel.size.x * 0.44, panel.size.y * 0.13), int(panel.size.y * 0.075))
	var trash := panel.find_child("Trash", true, false) as TextureButton
	if trash:
		var trash_size := panel.size.y * 0.24
		trash.position = Vector2(panel.size.x * 0.77, panel.size.y * 0.71)
		trash.size = Vector2(trash_size, trash_size)

	var flame := panel.get_node_or_null("Hard") as TextureRect
	if flame != null:
		flame.position = Vector2(panel.size.x * 0.05, panel.size.y * 0.69)
		flame.size = Vector2.ONE * panel.size.y * 0.23
	var heart := panel.get_node_or_null("OneLife") as Label
	if heart != null:
		heart.position = Vector2(panel.size.x * 0.03, panel.size.y * (0.57 if flame != null else 0.76))
		heart.size = Vector2(panel.size.x * 0.24, panel.size.y * 0.12)
		ToonGui.style_label(heart, Color(1.0, 0.42, 0.45), int(panel.size.y * 0.085), _ART.INK, int(panel.size.y * 0.04))


func _hover_slot(panel: Control, plate: Control, over: bool) -> void:
	plate.queue_redraw()
	var tween := panel.create_tween()
	tween.tween_property(panel, "scale", Vector2.ONE * (1.05 if over else 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Sunbeams, splashes of paint, and the banner behind the title.
func _draw_background(on: Control) -> void:
	var all := Rect2(Vector2.ZERO, size)
	_ART.blob(on, all, 1.0, Color(0.3, 0.72, 1.0), Color(0.08, 0.3, 0.78))
	var hub := size * Vector2(0.5, 0.52)
	for ray: int in 16:
		var at := ray * TAU / 16.0 + 0.1
		on.draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.from_angle(at) * size.length(), hub + Vector2.from_angle(at + PI / 16.0) * size.length()]), Color(1.0, 1.0, 1.0, 0.09))
	var luck := RandomNumberGenerator.new()
	luck.seed = 1964
	for spot: Vector3 in [Vector3(0.05, 0.14, 0), Vector3(0.95, 0.12, 4), Vector3(0.36, 0.52, 1), Vector3(0.67, 0.5, 5), Vector3(0.03, 0.92, 2), Vector3(0.62, 0.97, 3)]:
		_splash(on, Vector2(spot.x, spot.y) * size, size.y * luck.randf_range(0.1, 0.14), _TINTS[int(spot.z)], luck)
	var card := _card_rect()
	var band := Rect2(card.get_center().x - card.size.y * 0.52, card.position.y + card.size.y * 0.022, card.size.y * 1.04, card.size.y * 0.105)
	_ART.card(on, band, band.size.y * 0.45, Color(0.98, 0.45, 0.2), band.size.y * 0.09)


## A thrown blob of wet paint: an uneven puddle with fat fingers, drops that flew off,
## a few runs down the wall, and a shine. Painted three times: thick edge, paint, lighter top.
func _splash(on: Control, at: Vector2, wide: float, color: Color, luck: RandomNumberGenerator) -> void:
	# Each finger is an angle, a length past the puddle, and a width in radians.
	var fingers: Array[Vector3] = []
	var turn := luck.randf_range(0.0, TAU)
	while turn < TAU * 2.0 and fingers.size() < 12:
		fingers.append(Vector3(turn, luck.randf_range(0.12, 0.45) if luck.randf() < 0.6 else luck.randf_range(0.55, 0.95), luck.randf_range(0.1, 0.17)))
		turn += luck.randf_range(0.38, 0.8)
		if turn - fingers[0].x > TAU - 0.3:
			break
	var rim := PackedVector2Array()
	for step: int in 220:
		var angle := step * TAU / 220.0
		var reach := 0.74 + 0.07 * sin(angle * 2.0 + turn) + 0.05 * sin(angle * 5.0 - turn)
		for finger: Vector3 in fingers:
			var off := absf(angle_difference(angle, finger.x)) / finger.z
			reach += finger.y * exp(-off * off)
		rim.append(Vector2.from_angle(angle) * reach * wide)
	# Round drops at the finger tips, then loose ones farther out.
	var drops: Array[Vector3] = []
	for finger: Vector3 in fingers:
		var way := Vector2.from_angle(finger.x)
		var tip := way * (0.72 + finger.y) * wide
		drops.append(Vector3(tip.x, tip.y, wide * finger.z * (0.6 + finger.y * 0.5)))
		if finger.y > 0.5:
			var loose := way.rotated(luck.randf_range(-0.1, 0.1)) * wide * (1.05 + finger.y * luck.randf_range(0.75, 1.0))
			drops.append(Vector3(loose.x, loose.y, wide * luck.randf_range(0.045, 0.1)))
	var runs: Array[Vector3] = []
	for lane: float in [-0.42, 0.08, 0.45]:
		runs.append(Vector3((lane + luck.randf_range(-0.08, 0.08)) * wide, luck.randf_range(1.0, 1.6) * wide, luck.randf_range(0.055, 0.1) * wide))
	var lip := color.darkened(0.32)
	_pour(on, at + Vector2(wide * 0.02, wide * 0.07), rim, drops, runs, lip)
	_pour(on, at, rim, drops, runs, color)
	on.draw_set_transform(at - Vector2(wide * 0.03, wide * 0.06), 0.0, Vector2.ONE * 0.8)
	on.draw_colored_polygon(rim, color.lightened(0.16))
	on.draw_set_transform(Vector2.ZERO)
	var shine := Color(1.0, 1.0, 1.0, 0.75)
	on.draw_arc(at, wide * 0.55, PI * 1.08, PI * 1.42, 18, shine, wide * 0.085, true)
	for end: float in [PI * 1.08, PI * 1.42]:
		on.draw_circle(at + Vector2.from_angle(end) * wide * 0.55, wide * 0.0425, shine, true, -1.0, true)
	on.draw_circle(at + Vector2.from_angle(PI * 1.53) * wide * 0.55, wide * 0.05, shine, true, -1.0, true)
	for drop: Vector3 in drops:
		if drop.z > wide * 0.07:
			on.draw_circle(at + Vector2(drop.x - drop.z * 0.3, drop.y - drop.z * 0.35), drop.z * 0.26, shine, true, -1.0, true)


func _pour(on: Control, at: Vector2, rim: PackedVector2Array, drops: Array[Vector3], runs: Array[Vector3], color: Color) -> void:
	on.draw_set_transform(at)
	on.draw_colored_polygon(rim, color)
	var edge := rim.duplicate()
	edge.append(rim[0])
	on.draw_polyline(edge, color, 1.5, true)
	for drop: Vector3 in drops:
		on.draw_circle(Vector2(drop.x, drop.y), drop.z, color, true, -1.0, true)
	for run: Vector3 in runs:
		on.draw_line(Vector2(run.x, 0.0), Vector2(run.x, run.y), color, run.z * 1.5, true)
		on.draw_circle(Vector2(run.x, run.y), run.z, color, true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)


func _draw_plate(plate: Control, button: Button, index: int) -> void:
	var area := Rect2(Vector2.ZERO, plate.size)
	var unit := area.size.y
	var tint := _TINTS[index]
	var over := button.is_hovered()
	var taken := ToonRoster.get_slot(index) != null
	var shade := Color(0.0, 0.0, 0.1, 0.3)
	_ART.blob(plate, Rect2(area.position + Vector2(unit * 0.015, unit * 0.04), area.size), unit * 0.14, shade, shade)
	_ART.blob(plate, area.grow(unit * 0.012), unit * 0.15, _ART.INK, _ART.INK)
	var rim := _ART.GOLD if over else Color.WHITE
	_ART.blob(plate, area, unit * 0.14, rim, rim.darkened(0.1))
	var face := area.grow(-unit * 0.035)
	_ART.blob(plate, face, unit * 0.11, tint.lightened(0.35), tint.darkened(0.1))
	var hub := face.get_center() + Vector2(0.0, unit * 0.02 if taken else -unit * 0.12)
	if not taken:
		# A plus sign in a circle, over the words.
		plate.draw_circle(hub, unit * 0.15, _ART.INK, true, -1.0, true)
		plate.draw_circle(hub, unit * 0.135, Color.WHITE, true, -1.0, true)
		var arm := unit * 0.07
		for way: Vector2 in [Vector2(arm, 0.0), Vector2(0.0, arm)]:
			plate.draw_line(hub - way, hub + way, tint.darkened(0.15), unit * 0.045, true)
		return
	plate.draw_circle(hub, unit * 0.33, Color(1.0, 1.0, 1.0, 0.3), true, -1.0, true)
	plate.draw_circle(hub, unit * 0.28, Color(1.0, 1.0, 1.0, 0.3), true, -1.0, true)
	var band := Rect2(area.size.x * 0.06, unit * 0.055, area.size.x * 0.88, unit * 0.145)
	_ART.blob(plate, band.grow(unit * 0.01), unit * 0.07, _ART.INK, _ART.INK)
	_ART.blob(plate, band, unit * 0.065, Color.WHITE, _ART.PAPER)


func _add_head(parent: Control, style: ToonStyle) -> void:
	var box := _SharpView.new()
	box.anchor_left = 0.14
	box.anchor_top = 0.20
	box.anchor_right = 0.86
	box.anchor_bottom = 0.80
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.handle_input_locally = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(320, 280)
	box.add_child(viewport)
	var actor := ToonActor.new()
	actor.load_extra_clips = false
	actor.show_style(style)
	_hide_body(actor)
	viewport.add_child(actor)
	var camera := Camera3D.new()
	# The original square draws the head with the flat GUI camera. A close
	# perspective lens sits just in front of the muzzle and balloons the skull.
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.55
	viewport.add_child(camera)
	var neck := _find(actor, "def_head")
	var focus := _point_under(actor, neck) if neck else actor.position + Vector3(0, 1.5, 0)
	focus.y += 0.08
	camera.position = focus + Vector3(0, 0.0, 4.0)
	camera.look_at_from_position(camera.position, focus, Vector3.UP)


func _fade_in() -> void:
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	fade.z_index = 20
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.5)
	tween.finished.connect(fade.queue_free)


func _swallow_click() -> void:
	_guard_left = 8
	_refresh_shield()
	set_process(true)
	# Changing a slot's filter inside this click makes Godot offer the click
	# to that slot. The shield is already up. The slots change next frame.
	call_deferred("_apply_guard")


func _apply_guard() -> void:
	if _guard_left > 0:
		_set_slots_asleep(true)


func _process(_delta: float) -> void:
	if _guard_left <= 0:
		_refresh_shield()
		set_process(false)
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_guard_left = 8
		_refresh_shield()
		return
	_guard_left -= 1
	if _guard_left > 0:
		_refresh_shield()
		return
	_set_slots_asleep(false)
	_refresh_shield()
	set_process(false)


func _refresh_shield() -> void:
	if _shield == null or not is_instance_valid(_shield):
		return
	var covered := _guard_left > 0 or _confirm != null or get_node_or_null("OptionsPanel") != null or get_node_or_null("LaunchWait") != null
	_shield.mouse_filter = Control.MOUSE_FILTER_STOP if covered else Control.MOUSE_FILTER_IGNORE


func _click_swallowed() -> bool:
	return _guard_left > 0


func _set_slots_asleep(asleep: bool) -> void:
	var filter: Control.MouseFilter = Control.MOUSE_FILTER_IGNORE if asleep else Control.MOUSE_FILTER_STOP
	for index in ToonRoster.SLOT_COUNT:
		var panel := get_node_or_null("Slot%d" % index) as Control
		if panel == null:
			continue
		var button := panel.get_child(0) as BaseButton
		if button != null:
			button.mouse_filter = filter
			button.disabled = asleep
		var trash := panel.find_child("Trash", true, false) as BaseButton
		if trash != null:
			trash.mouse_filter = filter
			trash.disabled = asleep


func _make_toon(index: int) -> void:
	if _leaving or _click_swallowed():
		return
	_leaving = true
	ToonRoster.pending_slot = index
	# The original chooser fades out, then Make a Toon fades in.
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.5)
	tween.finished.connect(func() -> void:
		ToonLoading.change_to(MAKE_SCENE)
	)


## Back to the name shop for a toon whose name was turned down.
func _name_toon(index: int) -> void:
	_MAKER.renaming = true
	_make_toon(index)


func _play(index: int) -> void:
	if _leaving or _click_swallowed():
		return
	var chosen := ToonRoster.get_slot(index)
	if chosen != null and chosen.wish_state in [_REVIEW.APPROVED, _REVIEW.REJECTED]:
		var news := _REVIEW.ACCEPTED if chosen.wish_state == _REVIEW.APPROVED else _REVIEW.TURNED_DOWN
		_REVIEW.acknowledge(index)
		_tell(news)
		return
	_leaving = true
	SpeedChat.begin_session()
	ToonRoster.select_slot(index)
	var toon := ToonRoster.get_slot(index)
	if toon != null and not toon.name_seen:
		toon.name_seen = true
		ToonRoster.update_slot(index, toon)
	var tasks := ToonTasks.for_selected()
	if not tasks.in_playground:
		ToonLoading.change_to(PLAY_SCENE)
		return
	# PlayGame.enter uses how = teleportIn at defaultZone, which is lastHood.
	_ARRIVAL.teleport_in = true
	ToonLoading.change_to(_PLACES.scene_for(tasks.last_hood))


func _ask_delete(index: int) -> void:
	if _click_swallowed():
		return
	_close_confirm()
	var toon := ToonRoster.get_slot(index)
	if toon == null:
		return
	_confirm_slot = index
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.z_index = 70
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_refresh_shield()
	_confirm = dim
	var card := TextureRect.new()
	card.texture = preload("res://assets/toons/gui/g1.png")
	card.modulate = Color(1, 1, 0.75)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -250
	card.offset_top = -130
	card.offset_right = 250
	card.offset_bottom = 130
	dim.add_child(card)
	var message := Label.new()
	message.text = "This will delete %s forever." % toon.display_name()
	message.anchor_left = 0.08
	message.anchor_right = 0.92
	message.anchor_top = 0.16
	message.anchor_bottom = 0.48
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(message, Color(0.08, 0.08, 0.1), 28, Color(0, 0, 0, 0), 0)
	card.add_child(message)
	card.add_child(_dialog_choice(preload("res://assets/toons/gui/ChtBx_OKBtn_UP.png"), preload("res://assets/toons/gui/ChtBx_OKBtn_DN.png"), "OK", 0.28, _confirm_delete))
	card.add_child(_dialog_choice(preload("res://assets/toons/gui/CloseBtn_UP.png"), preload("res://assets/toons/gui/CloseBtn_DN.png"), "Cancel", 0.58, _close_confirm))


## A message with an OK button. The slots are drawn again once it is read.
func _tell(words: String) -> void:
	_close_confirm()
	var dim := ColorRect.new()
	dim.name = "Message"
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_confirm = dim
	_refresh_shield()
	var card := TextureRect.new()
	card.texture = preload("res://assets/toons/gui/g1.png")
	card.modulate = Color(1, 1, 0.75)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -190
	card.offset_top = -170
	card.offset_right = 190
	card.offset_bottom = 170
	dim.add_child(card)
	var message := Label.new()
	message.text = words
	message.anchor_left = 0.08
	message.anchor_right = 0.92
	message.anchor_top = 0.08
	message.anchor_bottom = 0.58
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(message, Color(0.08, 0.08, 0.1), 28, Color(0, 0, 0, 0), 0)
	card.add_child(message)
	card.add_child(_dialog_choice(preload("res://assets/toons/gui/ChtBx_OKBtn_UP.png"), preload("res://assets/toons/gui/ChtBx_OKBtn_DN.png"), "OK", 0.42, _heard))


func _heard() -> void:
	_close_confirm()
	call_deferred("_rebuild")


func _dialog_choice(up: Texture2D, down: Texture2D, caption: String, left: float, action: Callable) -> Control:
	var box := Control.new()
	box.anchor_left = left
	box.anchor_right = left + 0.16
	box.anchor_top = 0.52
	box.anchor_bottom = 0.92
	var button := TextureButton.new()
	button.texture_normal = up
	button.texture_pressed = down
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.anchor_left = 0.0
	button.anchor_right = 1.0
	button.anchor_top = 0.0
	button.anchor_bottom = 0.62
	button.pressed.connect(action)
	button.button_down.connect(_swallow_click)
	ToonGui.button_sounds(button)
	box.add_child(button)
	var label := Label.new()
	label.text = caption
	label.anchor_left = -0.4
	label.anchor_right = 1.4
	label.anchor_top = 0.62
	label.anchor_bottom = 1.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(label, Color(0.08, 0.08, 0.1), 18, Color(0, 0, 0, 0), 0)
	box.add_child(label)
	return box


func _confirm_delete() -> void:
	if _confirm_slot >= 0:
		ToonRoster.clear_slot(_confirm_slot)
	_confirm_slot = -1
	_swallow_click()
	_dismiss_confirm()
	call_deferred("_rebuild")


func _close_confirm() -> void:
	_confirm_slot = -1
	_swallow_click()
	_dismiss_confirm()


func _dismiss_confirm() -> void:
	var closing := _confirm
	_confirm = null
	_refresh_shield()
	ToonGui.dismiss_after_click(closing)


func _rebuild() -> void:
	_confirm = null
	for child in get_children():
		# The theme plays on through a deleted Toon.
		if child is AudioStreamPlayer:
			continue
		remove_child(child)
		child.queue_free()
	_build()
	_layout()
	_refresh_shield()
	if _guard_left > 0:
		_set_slots_asleep(true)


func _hide_body(node: Node) -> void:
	var part := String(node.name)
	# The slot only shows the head. A shirt or shorts under this camera reads as a second head.
	if node is MeshInstance3D and not _is_head_part(part):
		node.visible = false
	for child in node.get_children():
		_hide_body(child)


func _is_head_part(part: String) -> bool:
	return part.begins_with("head") or part.begins_with("ears") or part.begins_with("eyes") or part.begins_with("muzzle") or part.begins_with("eyelash") or part == "nose" or part == "node" or part == "node2" or part.contains("pupil")


func _point_under(root: Node3D, node: Node3D) -> Vector3:
	var chain: Array[Node3D] = []
	var current: Node = node
	while current and current != root:
		if current is Node3D:
			chain.append(current as Node3D)
		current = current.get_parent()
	chain.reverse()
	var xform := Transform3D.IDENTITY
	for item in chain:
		xform = xform * item.transform
	return (root.transform * xform).origin


func _find(node: Node, wanted: String) -> Node3D:
	if String(node.name) == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, wanted)
		if found:
			return found
	return null
