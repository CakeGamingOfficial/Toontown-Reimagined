class_name QuestChoice
extends Control

## A tall card on the left holds one, two, or three quest
## posters. Each poster has Choose. Cancel, or the 20 second timer, picks none.

signal chosen(quest_id: int)

const _ART := preload("res://scenes/shticker/card_art.gd")
## ToontownTimer.getImage is phase_3.5 clock_gui alarm_clock. QuestChoiceGui scales it to 0.3.
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _CLOCK_SCALE := 0.26
const _CLOCK_W := 0.7417 * _CLOCK_SCALE
const _CLOCK_H := 0.7292 * _CLOCK_SCALE
const _TIMEOUT := 20.0
const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")

var _tasks: Array[Dictionary] = []
var _dialog: Control
var _posters: Array[QuestPoster] = []
var _chooses: Array[TextureButton] = []
var _captions: Array[Label] = []
var _cancel: TextureButton
var _cancel_caption: Label
var _clock: TextureRect
var _timer: Label
var _timer_z := -0.35
var _left := _TIMEOUT
var _shown := -1
var _sent := false
var _title := "Choose a ToonTask!"
## Opened over the Shticker Book, where there is no hurry: it is in the middle of a dark
## screen and has no clock.
var _in_book := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 30
	_dialog = Control.new()
	_dialog.mouse_filter = MOUSE_FILTER_IGNORE
	_dialog.draw.connect(_draw_dialog)
	add_child(_dialog)
	_cancel = _pill()
	_cancel.pressed.connect(_pick.bind(0))
	_cancel_caption = _ink("Cancel")
	_clock = TextureRect.new()
	_clock.texture = _CLOCK
	_clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock.stretch_mode = TextureRect.STRETCH_SCALE
	_clock.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clock)
	_timer = Label.new()
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_timer)


## The posters of special tasks that can be picked. offers are the rows of ToonTasks.fun_offers,
## or {"id"} for a task without an extra.
static func special_cards(tasks: ToonTasks, offers: Array) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	for offer: Dictionary in offers:
		var card := _SPECIAL.info(int(offer["id"])).duplicate()
		if card.is_empty():
			continue
		card.merge({"id": int(offer["id"]), "progress": 0, "ready": false, "bonus_beans": ToonTasks.doubled(int(card["prize"]))}, true)
		card["reward_line"] = tasks.extra_words(offer.get("extra", {}))
		cards.append(card)
	return cards


func over_book() -> void:
	_in_book = true
	_clock.visible = false
	_timer.visible = false
	set_process(false)


func show_quests(tasks: Array[Dictionary], title := "Choose a ToonTask!") -> void:
	_tasks = tasks
	_title = title
	for poster in _posters:
		poster.queue_free()
	for button in _chooses:
		button.queue_free()
	for caption in _captions:
		caption.queue_free()
	_posters.clear()
	_chooses.clear()
	_captions.clear()
	for task in tasks:
		var poster := QuestPoster.new()
		poster.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(poster)
		poster.show_task(task, true)
		_posters.append(poster)
		var quest_id := int(task.get("id", 0))
		var button := _pill()
		button.pressed.connect(_pick.bind(quest_id))
		_chooses.append(button)
		_captions.append(_ink("Choose"))
	_layout()


func _ready() -> void:
	var view := get_viewport()
	if view != null and not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_layout()


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	# OTPTimer shows int(duration - elapsed), and turns red at 5 seconds.
	var whole := int(_left)
	if whole != _shown:
		_shown = whole
		_paint_timer(whole)
	if _left <= 0.0:
		_pick(0)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode != KEY_ESCAPE and key.physical_keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	_pick(0)


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	position = Vector2.ZERO
	size = view
	var count := _posters.size()
	# From the top down: the title, the posters, then the clock and Cancel.
	var poster_scale := 0.86 if count >= 3 else 1.0
	var card_w := 0.8 * poster_scale
	var card_h := 0.58 * poster_scale
	var tall := 0.2 + count * (card_h + 0.025) + 0.2
	var top := tall * 0.5
	var across := 0.0 if _in_book else -0.85
	ToonGui.place(_dialog, view, across, 0.0, 0.9, tall)
	queue_redraw()
	_dialog.queue_redraw()
	for index in count:
		var z := top - 0.18 - card_h * 0.5 - index * (card_h + 0.025)
		ToonGui.place(_posters[index], view, across, z, card_w, card_h)
		_posters[index].layout(_posters[index].size)
		# Choose sits at the right end of the poster's band.
		var spot := Vector2(across + 0.27 * poster_scale, z + 0.221 * poster_scale)
		ToonGui.place(_chooses[index], view, spot.x, spot.y, 0.21 * poster_scale, 0.078 * poster_scale)
		ToonGui.pill_fit(_chooses[index])
		_place_ink(_captions[index], view, spot.x, spot.y, 0.048 * poster_scale)
	var foot := -top + 0.125
	var out := across if _in_book else -0.7
	ToonGui.place(_cancel, view, out, foot, 0.32, 0.105)
	ToonGui.pill_fit(_cancel)
	_place_ink(_cancel_caption, view, out, foot, 0.06)
	var timer_z := foot
	# The clock is parented to the choice frame, so its screen spot is (-0.85, 0) plus the timer pos.
	_timer_z = timer_z
	ToonGui.place(_clock, view, -1.05, timer_z, _CLOCK_W, _CLOCK_H)
	_shown = -1
	_paint_timer(int(_left))


func _pill() -> TextureButton:
	var button := TextureButton.new()
	ToonGui.pill_art(button)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(button)
	return button


func _ink(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _place_ink(label: Label, view: Vector2, x: float, z: float, text_scale: float) -> void:
	var px := maxi(int(round(text_scale * view.y * 0.5)), 10)
	ToonGui.style_label(label, Color(0, 0, 0), px, Color(0, 0, 0, 0), 0)
	ToonGui.place(label, view, x, z, text_scale * 8.0, text_scale * 1.6)


func _draw() -> void:
	if _in_book:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.5))


func _draw_dialog() -> void:
	var unit := _dialog.size.x
	var area := Rect2(Vector2.ZERO, _dialog.size)
	_ART.card(_dialog, area, unit * 0.08, Color(0.2, 0.55, 0.95), unit * 0.022)
	var band := Rect2(unit * 0.09, unit * 0.045, unit * 0.82, unit * 0.115)
	_ART.blob(_dialog, band.grow(unit * 0.006), unit * 0.05, _ART.INK, _ART.INK)
	_ART.blob(_dialog, band, unit * 0.045, _ART.GOLD.lightened(0.3), Color(1.0, 0.6, 0.12))
	_ART.write(_dialog, _title, band.get_center(), int(unit * 0.072), band.size.x * 0.92, Color.WHITE, _ART.INK, int(unit * 0.022), 0.5, ToonGui.sign_font())


func _paint_timer(whole: int) -> void:
	var late := whole <= 5
	var digits := str(whole).length()
	var text_scale := 0.27
	if digits <= 1:
		text_scale = 0.34
	elif digits >= 3:
		text_scale = 0.2
	var view := get_viewport().get_visible_rect().size
	var px := maxi(int(round(text_scale * _CLOCK_SCALE * view.y * 0.5)), 10)
	ToonGui.style_label(_timer, Color(1, 0, 0) if late else Color(0, 0, 0), px, Color(0, 0, 0, 0), 0)
	_timer.text = str(whole)
	ToonGui.clock_number(_timer, _clock.get_rect())


func _pick(quest_id: int) -> void:
	if _sent:
		return
	_sent = true
	set_process(false)
	chosen.emit(quest_id)
