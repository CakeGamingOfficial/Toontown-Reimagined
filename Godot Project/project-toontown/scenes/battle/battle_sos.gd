extends "res://scenes/shticker/sos_page.gd"

## The SOS page in battle. It is the page of cards from the Shticker Book, and here
## a card can be called. Prototypes, and a doodle and its tricks, have rows of
## their own.

signal called(npc_id: int)
signal trick_picked(trick: int)
signal prototype_picked(which: int)

const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _TRICKS: PackedStringArray = ["Jump", "Beg", "Play Dead", "Rollover", "Backflip", "Dance", "Speak"]
const _PAPER := Color(0.99, 0.96, 0.82)
const _EDGE := Color(0.13, 0.4, 0.66)
const _BLUE := Color(0.33, 0.66, 0.93)
const _SHADE := Color(1.0, 1.0, 0.72)

var _panel: Panel
var _back: Button
var _title: Label
var _hint: Label
var _pet: Label
var _hits: Array[Button] = []
var _tricks: Array[Button] = []
## The cards on this page, and on all the pages.
var _held := 0
var _total := 0
var _before: Button
var _after: Button
var _gadgets: Array[Button] = []
var _lab_line: Label
## The Cogs in this battle, to tell which Prototypes would do anything.
var cogs: Array = []


func _ready() -> void:
	super()
	name = "BattleSOS"
	_title = get_node("Title") as Label
	ToonGui.style_title(_title, _EDGE.darkened(0.35), 32)
	_panel = Panel.new()
	_panel.mouse_filter = MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _box(_PAPER, _EDGE, 6, 22))
	add_child(_panel)
	move_child(_panel, 0)
	_hint = _label("Pick a Toon to call for help.")
	add_child(_hint)
	_pet = _label("")
	add_child(_pet)
	_lab_line = _label("")
	add_child(_lab_line)
	# One line each. A wrapped label with no width yet grows far down the screen.
	for line: Label in [_hint, _pet, _lab_line]:
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
	for index: int in _slots.size():
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = FOCUS_NONE
		hit.set_anchors_preset(PRESET_FULL_RECT)
		for look: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			hit.add_theme_stylebox_override(look, StyleBoxEmpty.new())
		hit.pressed.connect(_call_slot.bind(index))
		hit.mouse_entered.connect(_light.bind(index, true))
		hit.mouse_exited.connect(_light.bind(index, false))
		_slots[index].add_child(hit)
		_hits.append(hit)
	for trick: int in _TRICKS.size():
		var pill := _pill(_TRICKS[trick])
		pill.pressed.connect(func() -> void: trick_picked.emit(trick))
		_tricks.append(pill)
	for which: int in _LAB.COUNT:
		var pill := _pill("")
		pill.icon = _LAB.icon(which)
		pill.expand_icon = true
		pill.add_theme_stylebox_override("disabled", _box(Color(0.62, 0.66, 0.7), _EDGE, 2, 14))
		pill.add_theme_color_override("font_disabled_color", Color(0.92, 0.92, 0.92))
		pill.pressed.connect(func() -> void: prototype_picked.emit(which))
		pill.mouse_entered.connect(_tell_gadget.bind(which))
		pill.mouse_exited.connect(_tell_gadget.bind(-1))
		_gadgets.append(pill)
	_before = _pill("Previous")
	_before.pressed.connect(_turn.bind(-1))
	_after = _pill("Next")
	_after.pressed.connect(_turn.bind(1))
	_back = _pill("Back")
	_back.pressed.connect(func() -> void: visible = false)


func open(view: Vector2) -> void:
	_total = _REWARDS.sos_cards().size()
	_show_page()
	var has_pet: bool = _KENNEL.has_pet()
	_pet.visible = has_pet
	for pill: Button in _tricks:
		pill.visible = has_pet
	if has_pet:
		var pet_name := String(_KENNEL.current().get("name", ""))
		_pet.text = "%s can do a trick:" % (pet_name if pet_name != "" else "Your Doodle")
	var stock: PackedInt32Array = _REWARDS.prototypes()
	_lab_line.visible = _REWARDS.prototype_count() > 0
	for which: int in _LAB.COUNT:
		_gadgets[which].visible = _lab_line.visible
		_gadgets[which].text = "%s x%d" % [_LAB.NAMES[which], stock[which]]
		_gadgets[which].disabled = stock[which] <= 0 or not _LAB.can_use(which, cogs)
	_tell_gadget(-1)
	visible = true
	layout(view)
	# The first time, the lines still have the height they had before one-line mode.
	layout.call_deferred(view)


func _pages() -> int:
	return maxi(ceili(float(_total) / float(_slots.size())), 1)


func _turn(by: int) -> void:
	leaf = posmod(leaf + by, _pages())
	_show_page()
	layout(_page)


func _show_page() -> void:
	leaf = clampi(leaf, 0, _pages() - 1)
	refresh()
	_held = clampi(_total - leaf * _slots.size(), 0, _slots.size())
	_before.visible = _pages() > 1
	_after.visible = _pages() > 1
	_hint.text = "Pick a Toon to call for help." if _held > 0 else "You have no SOS cards right now."
	if _pages() > 1:
		_hint.text += "  Page %d of %d" % [leaf + 1, _pages()]
	for index: int in _slots.size():
		_slots[index].modulate = Color.WHITE


## One to four cards to a row, or eight when there are more than two rows. The cards are as large as the screen has room for.
func layout(view: Vector2) -> void:
	_page = view
	if _panel == null:
		return
	# Every page is as large as a full one, so the buttons do not move.
	var most := mini(_total, _slots.size())
	var columns := 4 if most <= 8 else 8
	var across := clampi(most, 1, columns)
	var down := maxi(ceili(float(most) / float(columns)), 1)
	var pad := view.y * 0.025
	var line := view.y * 0.055
	var foot := line * 2.6 if _pet.visible else 0.0
	var lab := line * 2.9 if _lab_line.visible else 0.0
	var fixed := pad * 4.0 + line * 2.9 + foot + lab
	var card_h := minf(view.y * 0.24, (view.y * 0.94 - fixed) / float(down) - pad * 0.5) if _held > 0 else 0.0
	card_h = minf(card_h, (view.x * 0.8 - pad * (float(columns) * 0.5 + 3.0)) / float(columns) / (4.55 / 3.32))
	var card_w := card_h * (4.55 / 3.32)
	var grid := Vector2(float(across) * (card_w + pad * 0.5) - pad * 0.5, float(down) * (card_h + pad * 0.5)) if _held > 0 else Vector2.ZERO
	var wide := maxf(grid.x + pad * 3.0, view.y * (0.92 if _pet.visible or _lab_line.visible else 0.62))
	var box := Vector2(wide, fixed + grid.y)
	var at := (view - box) * 0.5
	_panel.position = at
	_panel.size = box
	_seat(_title, Rect2(at.x, at.y + pad * 0.6, box.x, line * 1.1), int(line * 0.86))
	_seat(_hint, Rect2(at.x, at.y + pad * 0.6 + line * 1.05, box.x, line * 0.7), int(line * 0.46))
	var top := at.y + pad * 1.4 + line * 1.75
	for index: int in _slots.size():
		_slots[index].visible = index < _held
		var row := int(index / float(columns))
		var in_row := mini(_held - row * columns, columns)
		var left := at.x + (box.x - float(in_row) * (card_w + pad * 0.5) + pad * 0.5) * 0.5
		_slots[index].position = Vector2(left + float(index % columns) * (card_w + pad * 0.5), top + float(row) * (card_h + pad * 0.5))
		_fit_card(index, card_w, card_h)
	top += grid.y + pad * 0.5
	if _lab_line.visible:
		_seat(_lab_line, Rect2(at.x, top, box.x, line * 0.8), int(line * 0.5))
		var share := (box.x - pad * 2.0) / float(_gadgets.size())
		for which: int in _gadgets.size():
			_seat(_gadgets[which], Rect2(at.x + pad + share * float(which) + 4.0, top + line * 0.9, share - 8.0, line * 1.5), int(line * 0.42))
			_gadgets[which].add_theme_constant_override("icon_max_width", int(line * 1.3))
		top += lab
	if _pet.visible:
		_seat(_pet, Rect2(at.x, top, box.x, line * 0.8), int(line * 0.5))
		var each := (box.x - pad * 2.0) / float(_tricks.size())
		for trick: int in _tricks.size():
			_seat(_tricks[trick], Rect2(at.x + pad + each * float(trick) + 3.0, top + line * 0.9, each - 6.0, line), int(line * 0.4))
	_seat(_before, Rect2(at.x + pad, at.y + box.y - pad - line, line * 3.4, line), int(line * 0.5))
	_seat(_after, Rect2(at.x + box.x - pad - line * 3.4, at.y + box.y - pad - line, line * 3.4, line), int(line * 0.5))
	_seat(_back, Rect2(at.x + box.x * 0.5 - line * 1.7, at.y + box.y - pad - line, line * 3.4, line), int(line * 0.5))


func _call_slot(index: int) -> void:
	var npc := int(_slots[index].get_meta("npc", -1))
	if npc > 0:
		called.emit(npc)


func _tell_gadget(which: int) -> void:
	_lab_line.text = "Prototypes work once each:"
	if which < 0:
		return
	_lab_line.text = _LAB.WHAT[which]
	if _gadgets[which].disabled and _REWARDS.prototypes()[which] > 0:
		_lab_line.text = "None of these Cogs can be %s." % ("shrunk" if which == _LAB.SHRINK else "frozen")


func _light(index: int, on: bool) -> void:
	_slots[index].modulate = _SHADE if on else Color.WHITE


func _seat(control: Control, rect: Rect2, px: int) -> void:
	control.position = rect.position
	control.size = rect.size
	control.add_theme_font_size_override("font_size", maxi(px, 9))


func _pill(text: String) -> Button:
	var pill := Button.new()
	pill.text = text
	pill.focus_mode = FOCUS_NONE
	pill.clip_text = true
	pill.add_theme_font_override("font", ToonGui.font())
	for look: Array in [["normal", _BLUE], ["hover", _BLUE.lightened(0.25)], ["pressed", _BLUE.darkened(0.2)]]:
		pill.add_theme_stylebox_override(String(look[0]), _box(look[1], _EDGE, 2, 14))
	for ink: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		pill.add_theme_color_override(ink, Color.WHITE)
	pill.add_theme_color_override("font_outline_color", _EDGE.darkened(0.3))
	pill.add_theme_constant_override("outline_size", 4)
	ToonGui.button_sounds(pill)
	add_child(pill)
	return pill


func _box(fill: Color, edge: Color, line: int, corner: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(line)
	box.set_corner_radius_all(corner)
	return box
