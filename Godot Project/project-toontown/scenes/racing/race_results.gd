extends Control

## RaceEndPanels. The finishing order is the top card. The lower one counts the
## tickets, then turns to a new record and to each trophy that was won. The exit
## button comes up once the tickets are counted.

signal closed

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _TROPHY := preload("res://scenes/racing/race_trophy.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _TICKETS := preload("res://assets/gui/shticker/karts/tickets.png")
const _EXIT_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _EXIT_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _EXIT_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
# GlobalDialogColor at 0.8, and dialog_box_gui at geom_scale (1.75, 1, 0.75).
const _CREAM := Color(1.0, 1.0, 0.75, 0.8)
const _CARD := Vector2(1.946, 0.89)
const _TOP := 0.525
const _LOW := -0.525
const _BIG := 0.08
const _SMALL := 0.04
const _INK := Color(0, 0, 0, 1)
const _FAINT := Color(0.5, 0.5, 0.5, 1)
const _RED := Color(0.95, 0, 0, 1)
const _TURN := 5.0
const _MONEY: PackedStringArray = ["Deposit:", "Winnings:", "Bonus:", "Race Total:"]
# Nobody is kept on a finished track for good.
const _PATIENCE := 90.0

var _track := 0
var _kind := 0
var _result: Dictionary = {}
var _rows: Array[Dictionary] = []
var _placed: Array[Dictionary] = []
var _amounts: Array[Label] = []
var _money: Control
var _prize: Control
var _prize_title: Label
var _prize_text: Label
var _prize_art: Control
var _ticket_art: TextureRect
var _exit: TextureButton
var _exit_text: Label
var _shown := -1
var _age := 0.0
var _count_time := 0.0


func setup(track: int, kind: int, racers: int, result: Dictionary) -> void:
	_track = track
	_kind = kind
	_result = result
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_card(_TOP)
	_card(_LOW)
	for index in maxi(racers, 1):
		_add_row(index)
	_money = _layer()
	_word(_money, "Tickets", 0.0, _LOW + 0.25, 0.1, 1.0, HORIZONTAL_ALIGNMENT_CENTER)
	for index in _MONEY.size():
		var height := _LOW + 0.1 - float(index) * 0.1
		_word(_money, _MONEY[index], -0.6, height, _BIG, 0.6, HORIZONTAL_ALIGNMENT_LEFT)
		_amounts.append(_word(_money, "0", 0.05, height, _BIG, 0.4, HORIZONTAL_ALIGNMENT_RIGHT))
	_prize = _layer()
	_prize_title = _word(_prize, "", 0.0, _LOW + 0.25, 0.1, 1.0, HORIZONTAL_ALIGNMENT_CENTER)
	_prize_text = _word(_prize, "", -0.35, _LOW - 0.05, _BIG, 0.95, HORIZONTAL_ALIGNMENT_CENTER)
	_prize_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prize_text.set_meta("tall", 0.46)
	_prize_art = Control.new()
	_prize_art.mouse_filter = MOUSE_FILTER_IGNORE
	_prize_art.draw.connect(_draw_prize)
	_place_later(_prize_art, 0.5, _LOW - 0.03, 0.42, 0.42)
	_prize.add_child(_prize_art)
	_ticket_art = TextureRect.new()
	_ticket_art.texture = _TICKETS
	_ticket_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ticket_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ticket_art.mouse_filter = MOUSE_FILTER_IGNORE
	_place_later(_ticket_art, 0.5, _LOW - 0.02, 0.4, 0.4)
	add_child(_ticket_art)
	_exit = TextureButton.new()
	_exit.texture_normal = _EXIT_UP
	_exit.texture_pressed = _EXIT_DOWN
	_exit.texture_hover = _EXIT_HOVER
	_exit.ignore_texture_size = true
	_exit.stretch_mode = TextureButton.STRETCH_SCALE
	_exit.focus_mode = FOCUS_NONE
	_exit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_exit.visible = false
	_GUI.button_sounds(_exit)
	_exit.pressed.connect(_close)
	_place_later(_exit, 1.12, -0.5, 0.16, 0.16)
	add_child(_exit)
	_exit_text = _word(self, "Exit Race", 1.12, -0.63, 0.05, 0.5, HORIZONTAL_ALIGNMENT_CENTER)
	_exit_text.set_meta("ink", Color.WHITE)
	_exit_text.visible = false
	for amount in _steps():
		if amount > 0:
			_count_time += 1.0
	_show_page(0)


## One more kart is in. Everyone who has finished keeps their line, even when
## they have already left the track.
func place_racer(place: int, racer_name: String, style: ToonStyle, seconds: float, tickets: int, mine: bool) -> void:
	if place < 1 or place > _rows.size():
		return
	var row := _rows[place - 1]
	if row.has("time"):
		# A record bonus is counted a moment after the finish.
		row["tickets"] = tickets
		return
	row["time"] = _time_text(seconds)
	row["age"] = 0.0
	row["tickets"] = tickets
	row["qualified"] = seconds <= _RULES.qualifying(_track)
	row["record"] = mine and int(_result.get("bonus", 0)) > 0
	(row["number"] as Label).set_meta("ink", _INK)
	var name_label := row["name"] as Label
	name_label.text = racer_name
	if racer_name.length() > 24:
		name_label.set_meta("size", 0.036)
	if style != null:
		_add_head(row["head"] as TextureRect, style)
	_placed.append(row)


func _process(delta: float) -> void:
	_age += delta
	for row in _placed:
		_paint_row(row, delta)
	_paint_money()
	var ready := _age >= maxf(_count_time, _TURN)
	_exit.visible = ready
	_exit_text.visible = ready
	var pages := _pages()
	if ready:
		_show_page(int((_age - maxf(_count_time, _TURN)) / _TURN) % pages.size())
	if _age >= _PATIENCE:
		_close()
	_layout()


func _close() -> void:
	set_process(false)
	closed.emit()


func _steps() -> Array[int]:
	return [int(_result.get("fee", 0)), int(_result.get("winnings", 0)), int(_result.get("bonus", 0))]


## Page 0 is the tickets, -1 the new record, and the rest are trophies.
func _pages() -> Array[int]:
	var pages: Array[int] = [-2]
	if int(_result.get("bonus", 0)) > 0:
		pages.append(-1)
	for index: int in _result.get("trophies", PackedInt32Array()):
		pages.append(index)
	return pages


func _show_page(which: int) -> void:
	if which == _shown:
		return
	_shown = which
	var page := _pages()[which]
	_money.visible = page == -2
	_prize.visible = page != -2
	_ticket_art.visible = page < 0
	_prize_art.visible = page >= 0
	if page == -1:
		var bonus := int(_result.get("bonus", 0))
		var period := maxi(_RULES.PERIOD_BONUS.find(bonus), 0)
		_prize_title.text = "Bonus"
		_prize_text.text = "You have set a new %s record for %s! Your bonus is %d tickets." % [_RULES.PERIOD_NAMES[period], _RULES.track_name(_track), bonus]
	elif page >= 0:
		_prize_title.text = "Trophies"
		_prize_text.text = _RULES.trophy_text(page)
		_prize_art.queue_redraw()


func _draw_prize() -> void:
	var page := _pages()[maxi(_shown, 0)]
	if page >= 0:
		_TROPHY.paint(_prize_art, Rect2(Vector2.ZERO, _prize_art.size), page)


## Each amount runs up for a second in red, and the total follows it.
func _paint_money() -> void:
	var left := _age
	var total := 0
	var counting := false
	var steps := _steps()
	for index in steps.size():
		var shown := 0
		if steps[index] > 0:
			shown = int(clampf(left, 0.0, 1.0) * float(steps[index]))
			var busy := left > 0.0 and left < 1.0
			counting = counting or busy
			_amounts[index].set_meta("ink", _RED if busy else _INK)
			left -= 1.0
		_amounts[index].text = str(shown)
		total += shown
	_amounts[3].text = str(total)
	_amounts[3].set_meta("ink", _INK if counting else _RED)


## The time and the good news take turns for six seconds.
func _paint_row(row: Dictionary, delta: float) -> void:
	var age := float(row["age"]) + delta
	row["age"] = age
	var time := row["clock"] as Label
	var news := ""
	if age < 6.0 and int(age / 0.5) % 2 == 0:
		if bool(row["qualified"]):
			news = "Qualified!"
		if bool(row["record"]) and (news.is_empty() or int(age / 1.0) % 2 == 1):
			news = "Record!"
	time.text = String(row["time"]) if news.is_empty() else news
	time.set_meta("ink", _RED if bool(row["qualified"]) or bool(row["record"]) else _INK)
	time.set_meta("size", 0.06)
	if bool(row["qualified"]):
		(row["won"] as Label).text = "%d Tickets" % int(clampf(age / 2.0, 0.0, 1.0) * float(row["tickets"]))
	else:
		(row["won"] as Label).text = "Did Not Qualify"


func _add_row(index: int) -> void:
	var height := _TOP + 0.25 - float(index) * 0.18
	var row: Dictionary = {}
	row["number"] = _word(self, "%d -" % (index + 1), -0.72, height, _BIG, 0.2, HORIZONTAL_ALIGNMENT_RIGHT)
	(row["number"] as Label).set_meta("ink", _FAINT)
	var head := TextureRect.new()
	head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.mouse_filter = MOUSE_FILTER_IGNORE
	_place_later(head, -0.6, height + 0.02, 0.18, 0.18)
	add_child(head)
	row["head"] = head
	row["name"] = _word(self, "", -0.23, height, 0.05, 0.52, HORIZONTAL_ALIGNMENT_CENTER)
	row["clock"] = _word(self, "--'--''--", 0.2, height, _SMALL, 0.42, HORIZONTAL_ALIGNMENT_CENTER)
	(row["clock"] as Label).set_meta("ink", _FAINT)
	row["won"] = _word(self, "", 0.45, height, 0.05, 0.5, HORIZONTAL_ALIGNMENT_LEFT)
	_rows.append(row)


## The head alone, as the ToonTask cards show it.
func _add_head(picture: TextureRect, style: ToonStyle) -> void:
	var port := SubViewport.new()
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(180, 180)
	port.gui_disable_input = true
	add_child(port)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.15, 1.15, 1.15)
	env.ambient_light_energy = 1.15
	world.environment = env
	port.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	port.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.9
	camera.near = 0.05
	camera.current = true
	port.add_child(camera)
	var actor := ToonActor.new()
	actor.load_extra_clips = false
	actor.footsteps = false
	port.add_child(actor)
	actor.show_style(style)
	var neck := actor.find_child("def_head", true, false) as Node3D
	for mesh in actor.find_children("*", "MeshInstance3D", true, false):
		if neck == null or not neck.is_ancestor_of(mesh):
			(mesh as MeshInstance3D).visible = false
	actor.set_locomotion(0.0, false, false, 0.0)
	picture.texture = port.get_texture()
	await get_tree().process_frame
	if not is_instance_valid(actor) or not is_instance_valid(camera):
		return
	var focus := actor.global_position + Vector3(0.0, 3.2, 0.0)
	if neck != null:
		focus = neck.global_position + Vector3(0.0, 0.3, 0.0)
	camera.global_position = focus + Vector3(0.0, 0.0, 4.0)


func _time_text(seconds: float) -> String:
	var hundredths := maxi(int(seconds * 100.0), 0)
	return "%d'%02d''%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]


func _layer() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _card(height: float) -> void:
	var card := TextureRect.new()
	card.texture = _DIALOG
	card.self_modulate = _CREAM
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.mouse_filter = MOUSE_FILTER_IGNORE
	_place_later(card, 0.0, height, _CARD.x, _CARD.y)
	add_child(card)


## x is the end the words are pinned to. z is where the original put the
## baseline, so the middle of the letters is a little above it.
func _word(host: Control, text: String, x: float, z: float, text_size: float, width: float, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	var middle := x
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		middle += width * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		middle -= width * 0.5
	label.set_meta("size", text_size)
	label.set_meta("ink", _INK)
	label.set_meta("spot", Vector3(middle, z + 0.02, width))
	host.add_child(label)
	return label


func _place_later(control: Control, x: float, z: float, width: float, height: float) -> void:
	control.set_meta("box", Vector4(x, z, width, height))


func _layout() -> void:
	var view := get_viewport_rect().size
	if view.y < 2.0:
		return
	_arrange(self, view)


func _arrange(host: Control, view: Vector2) -> void:
	for child in host.get_children():
		var control := child as Control
		if control == null:
			continue
		if control.has_meta("box"):
			var box: Vector4 = control.get_meta("box")
			_GUI.place(control, view, box.x, box.y, box.z, box.w)
		elif control.has_meta("spot"):
			var spot: Vector3 = control.get_meta("spot")
			var text_size := float(control.get_meta("size"))
			_GUI.style_label(control as Label, control.get_meta("ink"), maxi(int(round(text_size * view.y * 0.5)), 1), Color(0, 0, 0, 0), 0)
			_GUI.place(control, view, spot.x, spot.y, spot.z, float(control.get_meta("tall", text_size * 1.4)))
		else:
			_arrange(control, view)
