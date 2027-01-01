extends CanvasLayer

## The small boxes WhisperPopup puts at the edge of the screen: a friend coming online or
## logging out, and a Toon on the way to visit. They sit in the same cells as the names at the
## edge, clear of the buttons there. Clicking one opens that friend's card.

const _SPEECH := preload("res://scenes/chat/speech_box.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _MOVER := preload("res://scenes/shticker/screen_mover.gd")
## The purple of a line from the game.
const _RIM := Color(0.8, 0.3, 0.6)
const _PAPER := Color(1.0, 0.93, 0.98, 0.96)
const _INK := Color(0.2, 0.06, 0.16)
## Panda's 3 x 6 grid, sides only: the right side first, then the left.
const _CELLS: Array[Vector2] = [
	Vector2(5.0, 3.0), Vector2(5.0, 2.0), Vector2(0.0, 3.0), Vector2(0.0, 4.0),
	Vector2(5.0, 4.0), Vector2(0.0, 2.0), Vector2(5.0, 1.0), Vector2(0.0, 1.0),
]
const _WRAP := 8.5
const _TEXT_PX := 17.0
const _REF_HEIGHT := 974.0
const _MOST := 4
const _FADE := 0.35

## Where the boxes are now. margin_tags.gd keeps names out of them.
static var areas: Array[Rect2] = []

var _notes: Array[Dictionary] = []
var _look := 0.0


func _ready() -> void:
	# Over the battle screen and under anything that covers the whole window.
	layer = 40


func _exit_tree() -> void:
	areas.clear()


func tell(text: String, av: int = 0) -> void:
	for note in _notes:
		if String(note["text"]) == text:
			note["age"] = minf(float(note["age"]), _FADE)
			return
	while _notes.size() >= _MOST:
		_drop(0)
	var box := PanelContainer.new()
	var paint := _SPEECH.make(_RIM, _TEXT_PX, Vector2(10.0, 6.0))
	paint.set("tail", false)
	box.add_theme_stylebox_override("panel", paint)
	var words := Label.new()
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(words)
	box.modulate.a = 0.0
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.gui_input.connect(_on_box.bind(box))
	add_child(box)
	_notes.append({
		"text": text, "av": av, "box": box, "words": words, "paint": paint, "age": 0.0, "cell": -1, "px": 0,
		# WhisperPopup keeps a line up for ten to twenty seconds.
		"stay": clampf(text.length() * 0.5, 10.0, 20.0),
	})
	_look = 0.0
	_seat()


func _process(delta: float) -> void:
	if _notes.is_empty():
		return
	for index in range(_notes.size() - 1, -1, -1):
		var note := _notes[index]
		note["age"] = float(note["age"]) + delta
		var left := float(note["stay"]) - float(note["age"])
		if left <= 0.0:
			_drop(index)
			continue
		(note["box"] as Control).modulate.a = clampf(minf(float(note["age"]), left) / _FADE, 0.0, 1.0)
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		_seat()


func _drop(index: int) -> void:
	(_notes[index]["box"] as Control).queue_free()
	_notes.remove_at(index)
	_seat()


func _seat() -> void:
	areas.clear()
	if _notes.is_empty():
		return
	var view := get_viewport().get_visible_rect().size
	var scale_by := clampf(view.y / _REF_HEIGHT, 0.4, 4.0)
	var px := maxi(int(round(_TEXT_PX * scale_by)), 9)
	var taken := _busy()
	var own_place := _UI.was_moved("friend_notes")
	var stack := Rect2()
	for note in _notes:
		var box := note["box"] as PanelContainer
		if int(note["px"]) != px:
			note["px"] = px
			var words := note["words"] as Label
			ToonGui.style_label(words, _INK, px, Color(0, 0, 0, 0), 0)
			words.text = ToonGui.wrap_words(ToonGui.font(), String(note["text"]), px, px * _WRAP)
			var paint := note["paint"] as StyleBox
			paint.call("tune", _PAPER, _RIM, float(px))
			paint.call("pad", Vector2(11.0, 7.0) * scale_by)
		box.reset_size()
		var size := box.get_combined_minimum_size()
		if own_place:
			# The player picked a place, so they pile up there instead, toward the middle.
			var seat := Rect2(_UI.moved("friend_notes", _spot(0, view, size).position, size, view), size)
			if stack.has_area():
				seat.position.y = stack.end.y + 6.0 * scale_by if stack.position.y < view.y * 0.5 else stack.position.y - size.y - 6.0 * scale_by
			stack = seat
			box.position = seat.position
			areas.append(seat)
			continue
		var cell := int(note["cell"])
		if cell < 0 or _hits(_spot(cell, view, size), taken):
			cell = _free_cell(view, size, taken, maxi(cell, 0))
			note["cell"] = cell
		var spot := _spot(cell, view, size)
		box.position = spot.position
		taken.append(spot)
		areas.append(spot)


func _free_cell(view: Vector2, size: Vector2, taken: Array[Rect2], otherwise: int) -> int:
	for index in _CELLS.size():
		if not _hits(_spot(index, view, size), taken):
			return index
	return otherwise


## In the middle of its cell, but never over the edge of the screen.
func _spot(index: int, view: Vector2, size: Vector2) -> Rect2:
	var gap := view.y * 0.012
	var cell := _CELLS[index]
	var middle := Vector2(view.x * (cell.x + 0.5) / 6.0, view.y * (1.0 - (cell.y + 0.5) / 6.0))
	var corner := middle - size * 0.5
	corner.x = view.x - size.x - gap if cell.x > 2.5 else gap
	return Rect2(corner, size)


func _hits(spot: Rect2, taken: Array[Rect2]) -> bool:
	for area in taken:
		if spot.grow(4.0).intersects(area):
			return true
	return false


## The buttons and boxes the player has on the screen.
func _busy() -> Array[Rect2]:
	var found: Array[Rect2] = []
	var place := get_tree().current_scene
	var toon := place.get_node_or_null("PlaygroundToon") if place != null else null
	if toon == null:
		return found
	var chat := toon.find_child("SpeedChat", true, false)
	if chat == null:
		return found
	var screen := chat.get_parent()
	for area: Rect2 in _MOVER.rects(screen, toon).values():
		found.append(area)
	var map := screen.get_node_or_null("QuestMap")
	if map != null:
		found.append(map.call("screen_rect"))
	return found


func _on_box(event: InputEvent, box: Control) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	box.accept_event()
	for index in _notes.size():
		if _notes[index]["box"] != box:
			continue
		var av := int(_notes[index]["av"])
		_drop(index)
		var list := get_tree().root.find_child("FriendsList", true, false)
		if av > 0 and list != null and list.has_method("open_friend"):
			list.call("open_friend", av)
		return
