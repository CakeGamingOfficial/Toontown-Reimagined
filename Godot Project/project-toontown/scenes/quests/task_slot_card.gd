extends Control

## One slot on the ToonTasks page: a Daily, Weekly or Just for Fun task on the right side,
## or one of the ToonTask slots on the left. Pointing at a ToonTask brings up its
## whole poster, with the place, the reward and the Teleport button.

signal track_pressed(quest_id: int)
## The round button on a Daily or Weekly Task, and the X on a Just for Fun one.
signal reset_pressed(slot: String)
signal drop_pressed
## A new day began while the page was open. Every day and week turns over at the same time.
signal day_changed

const _ART := preload("res://scenes/shticker/card_art.gd")
const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _REEL := preload("res://scenes/quests/task_reel.gd")
const _WATCH := preload("res://scenes/quests/shop_watch.gd")
const _RIBBON := preload("res://scenes/quests/prize_ribbon.gd")
const _TINTS: Dictionary = {
	"daily": Color(1.0, 0.55, 0.1),
	"weekly": Color(0.2, 0.5, 0.97),
	"fun": Color(0.93, 0.3, 0.66),
}
const _GREEN := Color(0.25, 0.72, 0.32)
const _GREY := Color(0.55, 0.6, 0.72)

var _slot := ""
var _task: Dictionary = {}
var _number := 0
var _open := true
var _tracked := false
var _round: _Round
var _poster: QuestPoster
var _look: Dictionary = {}
var _tick := 0.0
## The time that is left as it was drawn last.
var _said := ""
var _day := 0
var _reel := _REEL.new()
## What to say when the Cogs have the building this task leads to.
var _taken := ""
var _look_wait := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(_show_poster)
	add_child(_reel)
	_reel.filled.connect(queue_redraw)


## task is empty for a Toon who has none in this slot. resets is how many are saved for it, or
## -1 to leave the round button out, as on the page that is held up by its hotkey.
func show_special(slot: String, task: Dictionary, tracked: bool, resets: int, open := true) -> void:
	_slot = slot
	_task = task
	_tracked = tracked
	_open = open
	_day = _SPECIAL.stamp(_SPECIAL.DAILY)
	var got := bool(task.get("collected", false))
	_reel.show_task({} if got else task)
	# In a small window the prize is too small to read on the ribbon.
	tooltip_text = "" if got else String(task.get("reward_line", ""))
	if task.is_empty() or got or bool(task.get("ready", false)) or resets < 0:
		return
	_round = _Round.new()
	if slot == _SPECIAL.FUN:
		_round.pressed.connect(func() -> void: drop_pressed.emit())
		_round.tooltip_text = "Give up this task"
	else:
		_round.count = resets
		_round.pressed.connect(func() -> void: reset_pressed.emit(_slot))
		_round.tooltip_text = "Swap this task (%d reset%s left)" % [resets, "" if resets == 1 else "s"]
	add_child(_round)


func show_slot(number: int, open: bool) -> void:
	_number = number
	_open = open


## poster is this same task's poster. It waits, hidden, beside this card on the page.
func show_task(number: int, task: Dictionary, tracked: bool, poster: QuestPoster) -> void:
	_number = number
	_task = task
	_tracked = tracked
	_poster = poster
	_look = poster.small_look()
	_see_shop()
	_reel.show_task(task)
	poster.trip_pressed.connect(poster.hide)


## The poster opens over its own card, kept inside the page.
func place_poster(page_size: Vector2, card: Vector2) -> void:
	if _poster == null:
		return
	var at := position + (size - card) * 0.5
	# The red note under the poster has to stay on the page too.
	var whole := card + Vector2(0.0, card.y * QuestPoster.NOTE_TALL)
	_poster.position = at.clamp(Vector2.ZERO, (page_size - whole).max(Vector2.ZERO))
	_poster.layout(card)


func _see_shop() -> void:
	_look_wait = 1.0
	var held: Dictionary = _WATCH.look(_task)
	var now := "" if held.is_empty() else _WATCH.brief(held)
	_poster.show_taken(held)
	if now != _taken:
		_taken = now
		queue_redraw()


func _show_poster() -> void:
	if _poster != null:
		_poster.show()
		_poster.move_to_front()


func layout(card: Vector2) -> void:
	size = card
	if _round != null:
		_round.size = Vector2.ONE * _unit() * 0.215
		_round.position = Vector2(card.x - card.y * 0.05 - _round.size.x, card.y * 0.164 - _round.size.y * 0.5)
		_round.queue_redraw()
	# The same spots and sizes as the still pictures in _draw_task and _draw_special.
	if _poster != null:
		_reel.place(Vector2(card.x * 0.185, card.y * 0.455), minf(card.y * 0.92, card.x * 0.68) * 0.39 * float(_look["fit"]))
	else:
		_reel.place(Vector2(card.x * 0.21, card.y * 0.5), _unit() * 0.33)
	queue_redraw()


## The id of a task with its clock running, or 0.
func timed() -> int:
	return int(_task.get("id", 0)) if _task.has("clock") else 0


func tick(task: Dictionary) -> void:
	_task["clock"] = task["clock"]
	_task["brief"] = task["brief"]
	if _poster != null:
		_poster.tick(String(task["clock"]))
	queue_redraw()


## What the words and pictures of a special task go by. The card is wider than it is tall.
func _unit() -> float:
	return minf(size.y * 1.12, size.x * 0.72)


## The countdown to the next task moves while the page is open.
func _process(delta: float) -> void:
	if _poster != null and _poster.visible and not _poster.get_global_rect().has_point(get_global_mouse_position()) and not get_global_rect().has_point(get_global_mouse_position()):
		_poster.hide()
	if _poster != null and is_visible_in_tree():
		_look_wait -= delta
		if _look_wait <= 0.0:
			_see_shop()
	if _slot == "" or not is_visible_in_tree():
		return
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		var left := _wait_words()
		if left != _said:
			_said = left
			queue_redraw()
		var today: int = _SPECIAL.stamp(_SPECIAL.DAILY)
		if _slot == _SPECIAL.DAILY and today != _day:
			_day = today
			day_changed.emit()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _task.is_empty() or bool(_task.get("collected", false)):
		return
	track_pressed.emit(int(_task["id"]))
	accept_event()


func _draw() -> void:
	if size.y < 20.0:
		return
	if _poster != null:
		_draw_task()
	elif _slot == "":
		_draw_slot()
	else:
		_draw_special()


func _draw_slot() -> void:
	var tall := size.y
	var edge := tall * 0.024
	var area := Rect2(Vector2.ONE * edge, size - Vector2.ONE * edge * 2.0)
	var hub := Vector2(size.x * 0.5, tall * 0.36)
	var faint := Color(_GREY, 0.45) if _open else Color(0.45, 0.47, 0.55, 0.6)
	_ART.shape(self, area, tall * 0.085, Color(1.0, 1.0, 1.0, 0.45), Color(faint, 0.3), faint, edge)
	if _open:
		_ART.medal(self, hub, tall * 0.17, Color(0.36, 0.62, 0.95))
		_ART.write(self, "+", hub, int(tall * 0.3), size.x, Color.WHITE, _ART.INK, maxi(int(tall * 0.04), 3))
		_ART.write(self, "Open slot", Vector2(hub.x, tall * 0.67), int(tall * 0.14), size.x * 0.86, _ART.INK)
		_ART.write(self, "Visit a Toon HQ", Vector2(hub.x, tall * 0.83), int(tall * 0.105), size.x * 0.86, _ART.INK)
		return
	_draw_lock(hub, tall * 0.17)
	_ART.write(self, "Slot %d" % _number, Vector2(hub.x, tall * 0.72), int(tall * 0.14), size.x * 0.86, _ART.INK)


## A ToonTask in brief: its picture, what to do, how far along it is and what it pays.
func _draw_task() -> void:
	var tall := size.y
	# The words and the picture go by the width, since these cards are nearly square.
	var unit := minf(tall * 0.92, size.x * 0.68)
	var the_ready := bool(_task.get("ready", false))
	var tint: Color = _look["tint"]
	var edge := tall * 0.032
	var area := Rect2(Vector2.ONE * edge, size - Vector2.ONE * edge * 2.0)
	if _tracked:
		_ART.blob(self, area.grow(edge * 0.95), tall * 0.13, _ART.GOLD.lightened(0.3), Color(1.0, 0.65, 0.1))
	_ART.card(self, area, tall * 0.11, tint, edge)
	var band := Rect2(area.position + Vector2.ONE * edge, Vector2(area.size.x - edge * 2.0, unit * 0.2))
	_ART.blob(self, band, tall * 0.08, tint.lightened(0.3), tint.darkened(0.12))
	_ART.write(self, "COMPLETE" if the_ready else String(_task.get("headline", "")), band.get_center(), int(unit * 0.145), band.size.x * 0.66, Color.WHITE, _ART.INK, maxi(int(unit * 0.045), 3), 0.5, ToonGui.sign_font())
	var dot := Vector2(band.position.x + band.size.y * 0.55, band.get_center().y)
	draw_circle(dot, band.size.y * 0.5, _ART.INK, true, -1.0, true)
	draw_circle(dot, band.size.y * 0.41, Color(0.9, 0.62, 0.05) if _tracked else Color(0.92, 0.25, 0.22), true, -1.0, true)
	_ART.write(self, str(_number), dot, int(unit * 0.115), band.size.y * 0.7, Color.WHITE)
	_ICONS.draw_line_mark(self, _ICONS.line(_task), Vector2(band.end.x - band.size.y * 0.58, band.get_center().y), band.size.y * 0.92)
	var hub := Vector2(size.x * 0.185, tall * 0.455)
	_ART.medal(self, hub, unit * 0.19, (_look["ring"] as Color).lightened(0.4), null, 0.0)
	var picture := _look["picture"] as Texture2D
	if picture != null and not _reel.visible:
		var shape := picture.get_size()
		var fit := shape * (unit * 0.39 * float(_look["fit"]) / maxf(maxf(shape.x, shape.y), 1.0))
		draw_texture_rect(picture, Rect2(hub - fit * 0.5, fit), false, _look["ink"])
	var goal := int(_task.get("goal", 1))
	var place := String(_task.get("brief", _task.get("where", ""))).get_slice("\n", 0)
	if the_ready:
		place = "See " + String(_task.get("return_name", "an HQ Officer"))
	if _taken != "":
		place = "Taken by Cogs!"
	var top := band.end.y + edge * 0.5
	var low := tall * (0.63 if goal > 1 and not the_ready else 0.755)
	var left := hub.x + unit * 0.21
	_words(String(_task.get("caption", "")), place, Rect2(left, top, area.end.x - edge * 1.5 - left, low - top), int(unit * 0.125), _WATCH.RED if _taken != "" else _GREEN.darkened(0.45) if the_ready else _ART.INK)
	if goal > 1 and not the_ready:
		var done := int(_task.get("progress", 0))
		var tube := Rect2(size.x * 0.08, tall * 0.655, size.x * 0.84, unit * 0.12)
		_ART.bar(self, tube, float(done) / goal, 0.0, _GREEN)
		_ART.write(self, "%d of %d" % [done, goal], tube.get_center(), int(unit * 0.11), tube.size.x * 0.9, Color.WHITE, _ART.INK, maxi(int(unit * 0.035), 3))
	var prize := String(_task.get("reward_line", "")).trim_prefix("Reward: ")
	if prize.is_empty():
		prize = "%d jellybeans" % int(_task.get("bonus_beans", 0))
	_RIBBON.draw_both(self, Rect2(size.x * 0.13, tall * 0.785, size.x * 0.76, tall * 0.135), prize, _RIBBON.brief(prize), bool(_task.get("know", false)))


func _draw_lock(hub: Vector2, reach: float) -> void:
	var iron := Color(0.5, 0.53, 0.62)
	draw_arc(hub - Vector2(0.0, reach * 0.25), reach * 0.52, PI, TAU, 20, _ART.INK, reach * 0.42, true)
	draw_arc(hub - Vector2(0.0, reach * 0.25), reach * 0.52, PI, TAU, 20, iron, reach * 0.24, true)
	var body := Rect2(hub + Vector2(-0.85, -0.25) * reach, Vector2(1.7, 1.3) * reach)
	_ART.blob(self, body.grow(reach * 0.1), reach * 0.3, _ART.INK, _ART.INK)
	_ART.blob(self, body, reach * 0.24, _ART.GOLD.lightened(0.35), _ART.GOLD.darkened(0.1))
	draw_circle(body.get_center() - Vector2(0.0, reach * 0.1), reach * 0.2, _ART.INK, true, -1.0, true)
	draw_line(body.get_center(), body.get_center() + Vector2(0.0, reach * 0.35), _ART.INK, reach * 0.17, true)


func _draw_special() -> void:
	var tall := size.y
	var unit := _unit()
	var the_ready := bool(_task.get("ready", false))
	var got := bool(_task.get("collected", false))
	var tint: Color = _TINTS[_slot]
	var edge := tall * 0.032
	var area := Rect2(Vector2.ONE * edge, size - Vector2.ONE * edge * 2.0)
	if _tracked and not got:
		_ART.blob(self, area.grow(edge * 0.85), tall * 0.13, _ART.GOLD.lightened(0.3), Color(1.0, 0.65, 0.1))
	_ART.card(self, area, tall * 0.11, tint, edge)
	var band := Rect2(area.position + Vector2.ONE * edge, Vector2(area.size.x - edge * 2.0, tall * 0.2))
	_ART.blob(self, band, tall * 0.08, tint.lightened(0.3), tint.darkened(0.1))
	# The round button takes the right end of the band.
	var name_room := band.size.x * 0.92 if _round == null else band.size.x - _round.size.x * 1.3
	_ART.write(self, String(_SPECIAL.NAMES[_slot]), Vector2(band.position.x + band.size.x * 0.04 + name_room * 0.5, band.get_center().y), int(tall * 0.16), name_room, Color.WHITE, _ART.INK, maxi(int(tall * 0.045), 3), 0.5, ToonGui.sign_font())
	var middle := size.x * 0.68
	var room := size.x * 0.52
	var hub := Vector2(size.x * 0.21, tall * 0.5)
	if _task.is_empty() and _open:
		_ART.medal(self, hub, unit * 0.19, tint)
		_ART.write(self, "+", hub, int(unit * 0.34), size.x, Color.WHITE, _ART.INK, maxi(int(unit * 0.045), 3))
		_ART.write(self, "See an HQ Officer", Vector2(middle, tall * 0.46), int(unit * 0.125), room, _ART.INK)
		_ART.write(self, "to pick one of three", Vector2(middle, tall * 0.62), int(unit * 0.1), room, _ART.INK)
		return
	if _task.is_empty():
		_ART.medal(self, hub, unit * 0.19, _GREY)
		_draw_lock(hub, unit * 0.085)
		_lines("Finish the Toontorial first!", Vector2(middle, tall * 0.53), int(unit * 0.11), room)
		return
	if got:
		_ART.medal(self, hub, unit * 0.19, _GREEN)
		_draw_check(hub, unit * 0.1)
		_ART.write(self, "All done!", Vector2(middle, tall * 0.43), int(unit * 0.14), room, _GREEN.darkened(0.3))
		_ART.write(self, "New task in", Vector2(middle, tall * 0.61), int(unit * 0.1), room, _ART.INK)
		_ART.write(self, _wait_words(), Vector2(middle, tall * 0.76), int(unit * 0.12), room, _ART.INK)
		return
	var picture: Texture2D = _ICONS.of(_task)
	_ART.medal(self, hub, unit * 0.19, (_GREEN if the_ready else tint).lightened(0.5), null, 0.0)
	# Each picture is drawn in its own shape, so none is squashed into the medal.
	if not _reel.visible:
		var shape := picture.get_size()
		var fit := shape * (unit * 0.33 / maxf(maxf(shape.x, shape.y), 1.0))
		draw_texture_rect(picture, Rect2(hub - fit * 0.5, fit), false)
	var goal := int(_task.get("goal", 1))
	var done := int(_task.get("progress", 0))
	_lines(String(_task.get("caption", "")), Vector2(middle, tall * (0.41 if goal > 1 or the_ready else 0.48)), int(unit * 0.115), room)
	if the_ready:
		_ART.write(self, "See an HQ Officer", Vector2(middle, tall * 0.66), int(unit * 0.105), room, _GREEN.darkened(0.45))
	elif goal > 1:
		var tube := Rect2(size.x * 0.43, tall * 0.6, size.x * 0.5, unit * 0.13)
		_ART.bar(self, tube, float(done) / goal, 0.0, _GREEN)
		_ART.write(self, "%d of %d" % [done, goal], tube.get_center(), int(unit * 0.105), tube.size.x * 0.9, Color.WHITE, _ART.INK, maxi(int(unit * 0.035), 3))
	# The prize on the left, and what comes on top or how long the task stays on the right.
	var foot := tall * 0.855
	var strip := unit * 0.125
	var beans := str(int(_task.get("prize", 0)))
	var extra := String(_task.get("reward_line", "")).trim_prefix("Reward: ")
	if extra != "":
		_RIBBON.draw(self, Rect2(size.x * 0.08, foot - strip * 0.5, size.x * 0.18, strip), "jellybeans", beans)
		_RIBBON.draw(self, Rect2(size.x * 0.355, foot - strip * 0.6, size.x * 0.57, strip * 1.2), extra, _RIBBON.brief(extra))
		return
	_RIBBON.draw(self, Rect2(size.x * 0.11, foot - strip * 0.5, size.x * 0.34, strip), "jellybeans", beans)
	var side := ""
	if the_ready:
		side = "Finished!"
	elif _slot == _SPECIAL.FUN:
		side = "No time limit"
	else:
		side = _wait_words() + " left"
	_ART.write(self, side, Vector2(size.x * 0.93, foot), int(unit * 0.095), size.x * 0.39, _ART.INK, Color.TRANSPARENT, 0, 1.0)


func _draw_check(hub: Vector2, arm: float) -> void:
	for pass_px: float in [arm * 0.85, arm * 0.5]:
		draw_polyline(PackedVector2Array([hub + Vector2(-0.8, 0.0) * arm, hub + Vector2(-0.2, 0.65) * arm, hub + Vector2(0.9, -0.65) * arm]), _ART.INK if pass_px > arm * 0.6 else Color.WHITE, pass_px, true)


## What to do, and under it where or what is next, in the largest letters that fit the space.
func _words(caption: String, place: String, space: Rect2, px: int, ink: Color) -> void:
	var rows: Array[PackedStringArray] = []
	var small := px
	var gap := 0.0
	while px >= 7:
		small = maxi(int(px * 0.86), 7)
		gap = px * 0.3
		rows = [_wrapped(caption, px, space.size.x), _wrapped(place, small, space.size.x)]
		if rows[0].size() * px * 1.1 + gap + rows[1].size() * small * 1.1 <= space.size.y:
			break
		px -= 1
	px = maxi(px, 7)
	var tall := rows[0].size() * px * 1.1 + gap + rows[1].size() * small * 1.1 if not rows.is_empty() else 0.0
	var at := Vector2(space.get_center().x, space.position.y + maxf(space.size.y - tall, 0.0) * 0.5)
	for part: int in rows.size():
		var high := (px if part == 0 else small) * 1.1
		for row: String in rows[part]:
			_ART.write(self, row, at + Vector2(0.0, high * 0.5), px if part == 0 else small, space.size.x, _ART.INK if part == 0 else ink)
			at.y += high
		at.y += gap


func _wrapped(words: String, px: int, room: float) -> PackedStringArray:
	var rows: PackedStringArray = []
	var row := ""
	for word: String in words.split(" ", false):
		var longer := (row + " " + word).strip_edges()
		if row != "" and ToonGui.font().get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			rows.append(row)
			row = word
		else:
			row = longer
	if row != "":
		rows.append(row)
	return rows


## One line, or two when it is long.
func _lines(words: String, at: Vector2, px: int, room: float) -> void:
	var rows: PackedStringArray = [words]
	if ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		var best := -1
		for index: int in words.length():
			if words[index] == " " and (best < 0 or absi(index * 2 - words.length()) < absi(best * 2 - words.length())):
				best = index
		if best > 0:
			rows = [words.left(best), words.substr(best + 1)]
	for index: int in rows.size():
		_ART.write(self, rows[index], at + Vector2(0.0, (index - (rows.size() - 1) * 0.5) * px * 1.12), px, room, _ART.INK)


func _time_left() -> int:
	return _SPECIAL.time_left(_slot)


func _wait_words() -> String:
	var left := _time_left()
	var days := floori(left / 86400.0)
	var hours := floori(left / 3600.0) % 24
	var minutes := floori(left / 60.0) % 60
	if days > 0:
		return "%dd %dh" % [days, hours]
	return "%dh %dm" % [hours, minutes] if hours > 0 else "%dm" % maxi(minutes, 1)


## The small round button at the top right: an arrow going around the number of resets that are
## left, or an X.
class _Round extends Button:
	## -1 is the X.
	var count := -1


	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		ToonGui.button_sounds(self)


	func _draw() -> void:
		var r := size.x * 0.5
		if r < 4.0:
			return
		var hub := size * 0.5
		var fill := Color(0.93, 0.27, 0.25)
		if count == 0:
			fill = Color(0.6, 0.62, 0.7)
		elif count > 0:
			fill = Color(0.2, 0.72, 0.3)
		if is_hovered():
			fill = fill.lightened(0.25)
		draw_circle(hub, r, _ART.INK, true, -1.0, true)
		draw_circle(hub, r * 0.86, fill, true, -1.0, true)
		if count < 0:
			var arm := r * 0.36
			for side: float in [-1.0, 1.0]:
				draw_line(hub + Vector2(-arm, -arm * side), hub + Vector2(arm, arm * side), Color.WHITE, r * 0.26, true)
			return
		var white := Color(1.0, 1.0, 1.0, 1.0 if count > 0 else 0.7)
		draw_arc(hub, r * 0.62, deg_to_rad(-30.0), deg_to_rad(250.0), 24, white, r * 0.17, true)
		var tip := hub + Vector2.from_angle(deg_to_rad(250.0)) * r * 0.62
		var way := Vector2.from_angle(deg_to_rad(345.0))
		draw_colored_polygon(PackedVector2Array([tip + way * r * 0.42, tip + way.orthogonal() * r * 0.32, tip - way.orthogonal() * r * 0.32]), white)
		_ART.write(self, str(count), hub, int(r * 0.95), r, Color.WHITE, _ART.INK, maxi(int(r * 0.2), 2))
