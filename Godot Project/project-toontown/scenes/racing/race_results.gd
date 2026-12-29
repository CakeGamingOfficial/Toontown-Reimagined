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
const _POINTS_X := 0.75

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
var _circuit := false
var _legs_left := 0
var _over := false
var _done := false
## Counted from when everyone is in. The points add up, then the lines trade places.
var _sum_age := 0.0
var _total_word: Label


func setup(track: int, kind: int, racers: int, result: Dictionary) -> void:
	_track = track
	_kind = kind
	_result = result
	_circuit = kind == _RULES.CIRCUIT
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
		_total_word = _word(_money, _MONEY[index], -0.6, height, _BIG, 0.6, HORIZONTAL_ALIGNMENT_LEFT)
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
	if _circuit:
		_word(self, "Circuit Points", _POINTS_X, _TOP + 0.34, _SMALL, 0.4, HORIZONTAL_ALIGNMENT_CENTER)
	_start_count()
	_show_page(0)


func _start_count() -> void:
	_age = 0.0
	_count_time = 0.0
	for amount in _steps():
		if amount > 0:
			_count_time += 1.0


## Everyone is in, and there are more races to come.
func leg_over(legs_left: int) -> void:
	if _over:
		return
	_over = true
	_legs_left = legs_left
	if legs_left > 0:
		_exit_text.text = "Next Race"


## setCircuitPlace. The lower card counts the tickets for the whole Grand Prix.
func circuit_over(rows: Array, mine: Dictionary) -> void:
	_over = true
	_done = true
	_result = mine
	_total_word.text = "Circuit Total:"
	for item in rows:
		var last: Dictionary = item
		for row in _placed:
			if int(row["peer"]) == int(last.get("peer", 0)):
				row["tickets"] = int(last.get("fee", 0)) + int(last.get("winnings", 0)) + int(last.get("bonus", 0))
				row["paid"] = 0.0
				row["final"] = int(last.get("place", 1))
	_start_count()
	_shown = -1
	_show_page(0)


## One more kart is in. Everyone who has finished keeps their line, even when
## they have already left the track.
func place_racer(peer: int, place: int, racer_name: String, style: ToonStyle, seconds: float, tickets: int, points: Array, total: float, mine: bool) -> void:
	if place < 1 or place > _rows.size():
		return
	var row := _rows[place - 1]
	if row.has("time"):
		return
	row["peer"] = peer
	row["points"] = points
	row["total"] = total
	row["place"] = place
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
	if _over:
		_sum_age += delta
	for row in _placed:
		_paint_row(row, delta)
	if _circuit:
		_paint_points()
	_paint_money()
	var the_ready := _age >= maxf(_count_time, _TURN)
	if _circuit and not _done:
		the_ready = _over and _legs_left > 0 and _sum_age > 3.0
	_exit.visible = the_ready
	_exit_text.visible = the_ready
	var pages := _pages()
	var turned := _age - maxf(_count_time, _TURN)
	if turned >= 0.0:
		_show_page(int(turned / _TURN) % pages.size())
	if _age >= _PATIENCE and (not _circuit or _done):
		_close()
	_layout()


func _close() -> void:
	if _circuit and not _done:
		# The others may still be reading. Everyone goes on together.
		_exit.disabled = true
		_exit_text.text = "Waiting for other players..."
		closed.emit()
		return
	set_process(false)
	closed.emit()


## circuitFinished. The new points run into the total, then the lines slide to
## where the totals put them.
func _paint_points() -> void:
	var added := clampf(_sum_age - 1.0, 0.0, 1.0)
	var slid := smoothstep(2.0, 3.0, _sum_age)
	for row in _placed:
		var points: Array = row["points"]
		if points.is_empty():
			continue
		var fresh := int(points[points.size() - 1])
		var before := _sum(points) - fresh
		(row["sum"] as Label).text = str(before + int(added * float(fresh)))
		(row["new"] as Label).text = "" if added >= 1.0 else "+%d" % (fresh - int(added * float(fresh)))
		var from := int(row["place"]) - 1
		var to := _circuit_spot(row)
		if slid > 0.0:
			(row["number"] as Label).text = "%d -" % int(row.get("final", to + 1))
		var drop := lerpf(float(from), float(to), slid) - float(from)
		for part: Control in row["parts"]:
			_shift(part, drop * -0.18)


func _circuit_spot(row: Dictionary) -> int:
	var spot := 0
	for other in _placed:
		if int(other["peer"]) == int(row["peer"]):
			continue
		var mine := _sum(row["points"])
		var theirs := _sum(other["points"])
		var ahead := float(other["total"]) - float(row["total"])
		if theirs > mine or (theirs == mine and (ahead < 0.0 or (ahead == 0.0 and int(other["place"]) < int(row["place"])))):
			spot += 1
	return spot


func _sum(points: Array) -> int:
	var total := 0
	for amount in points:
		total += int(amount)
	return total


func _shift(part: Control, amount: float) -> void:
	if part.has_meta("box"):
		var box: Vector4 = part.get_meta("home", part.get_meta("box"))
		part.set_meta("home", box)
		part.set_meta("box", Vector4(box.x, box.y + amount, box.z, box.w))
	elif part.has_meta("spot"):
		var spot: Vector3 = part.get_meta("home", part.get_meta("spot"))
		part.set_meta("home", spot)
		part.set_meta("spot", Vector3(spot.x, spot.y + amount, spot.z))


func _steps() -> Array[int]:
	return [int(_result.get("fee", 0)), int(_result.get("winnings", 0)), int(_result.get("bonus", 0))]


## Page 0 is the tickets, -1 the new record, and the rest are trophies.
func _pages() -> Array[int]:
	var pages: Array[int] = [-2]
	if int(_result.get("bonus", 0)) > 0 and not _done:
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
	if row.has("paid"):
		row["paid"] = float(row["paid"]) + delta
		(row["won"] as Label).text = "%d Tickets" % int(clampf(float(row["paid"]) / 2.0, 0.0, 1.0) * float(row["tickets"]))
	elif bool(row["qualified"]):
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
	row["won"] = _word(self, "", 0.42, height, _SMALL if _circuit else 0.05, 0.5, HORIZONTAL_ALIGNMENT_LEFT)
	row["sum"] = _word(self, "", 0.77, height, 0.05, 0.12, HORIZONTAL_ALIGNMENT_RIGHT)
	row["new"] = _word(self, "", 0.79, height, 0.05, 0.14, HORIZONTAL_ALIGNMENT_LEFT)
	(row["new"] as Label).set_meta("ink", Color(1, 0, 0, 1))
	row["parts"] = [row["number"], head, row["name"], row["clock"], row["won"], row["sum"], row["new"]]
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
