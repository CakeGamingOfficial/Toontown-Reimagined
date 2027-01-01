extends Control

## What is in the dog house: every hat, collar and bow there is. Click one to try it on. The
## button under the doodle puts it on or takes it off. New ones come from the catalog.

signal finished(where: int)

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _PORTRAIT := preload("res://scenes/pets/doodle_portrait.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _WEAR := preload("res://scenes/pets/doodle_wear.gd")
const _WIDE := 680.0
const _TALL := 448.0
const _COLUMNS := 4
const _TILE := Vector2(106.0, 106.0)
const _GRID := Vector2(236.0, 88.0)
const _TINTS: Array[Color] = [_LOOK.ORANGE, _LOOK.BLUE, _LOOK.PINK]

## The doodle in the yard.
var pet: Node3D
var _card := Control.new()
var _portrait: _PORTRAIT
var _close: Button
var _act: Button
var _tabs: Array[Button] = []
var _tiles: Array[Button] = []
var _slot := 0
var _pick := -1
var _said := ""
var _turn := 0.0
var _k := 1.0
var _laid := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = _LOOK.ABOVE
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint)
	add_child(_card)
	_portrait = _PORTRAIT.new()
	_card.add_child(_portrait)
	_close = _BUTTON.make(_card, "no", "", _LOOK.RED, _leave.bind(-1), "Close")
	_close.name = "Close"
	for slot: int in _WEAR.SLOTS.size():
		var tab := _BUTTON.make(_card, "", _WEAR.SLOTS[slot], _TINTS[slot], _open.bind(slot))
		tab.name = "Tab%d" % slot
		_tabs.append(tab)
	_act = _BUTTON.make(_card, "", "", _LOOK.GREEN, _use)
	_act.name = "Use"
	_act.set("letters", 19.0)
	_open(0)


func _open(slot: int) -> void:
	_slot = slot
	_said = ""
	for at: int in _tabs.size():
		_tabs[at].set("faded", at != slot)
		_tabs[at].queue_redraw()
	for tile: Button in _tiles:
		tile.queue_free()
	_tiles.clear()
	for pick: int in _WEAR.ITEMS[slot].size():
		var tile := Button.new()
		tile.name = "Item%d" % pick
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			tile.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		ToonGui.button_sounds(tile)
		tile.pressed.connect(_try.bind(pick))
		tile.draw.connect(_paint_tile.bind(tile, pick))
		_card.add_child(tile)
		_tiles.append(tile)
	_pick = int(_KENNEL.worn()[slot])
	_dress()
	_layout()


func _try(pick: int) -> void:
	_pick = pick
	_said = ""
	_dress()


## The picture wears what was clicked, over everything it has on already.
func _dress() -> void:
	var dna: Array = (_KENNEL.current().get("dna", []) as Array).slice(0, 9)
	var worn := _KENNEL.worn()
	worn[_slot] = _pick
	_portrait.show_pet(dna + worn)
	_refresh()


func _refresh() -> void:
	var on := _pick >= 0 and int(_KENNEL.worn()[_slot]) == _pick
	_act.visible = _pick >= 0
	if on:
		_act.call("change", "", "Take It Off", _LOOK.BLUE, false)
	elif _KENNEL.owns(_slot, _pick):
		_act.call("change", "", "Wear It!", _LOOK.GREEN, false)
	else:
		_act.call("change", "", "In the Catalog" if _WEAR.cost(_slot, _pick) > 0 else "Slot Machine Prize", _LOOK.ORANGE, true)
	for tile: Button in _tiles:
		tile.queue_redraw()
	_card.queue_redraw()


func _use() -> void:
	if _pick < 0:
		return
	if int(_KENNEL.worn()[_slot]) == _pick:
		_KENNEL.wear(_slot, -1)
		_pick = -1
		_said = "All tucked away."
	else:
		if not _KENNEL.owns(_slot, _pick):
			return
		_KENNEL.wear(_slot, _pick)
		_said = "%s loves it!" % String(_KENNEL.current().get("name", "Your doodle"))
		ToonGui.play_sfx(self, "res://assets/pets/sfx/jump.ogg")
	if is_instance_valid(pet):
		pet.call("change_clothes", _KENNEL.worn())
	_dress()


func _process(delta: float) -> void:
	if get_viewport().get_visible_rect().size != _laid:
		_layout()
	# A tail bow is on its back, so it turns to show it.
	_turn = lerpf(_turn, 128.0 if _slot == 2 else 0.0, 1.0 - exp(-6.0 * delta))
	_portrait.call("spin", _turn)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_leave(-1)
		get_viewport().set_input_as_handled()


func _leave(where: int) -> void:
	if is_queued_for_deletion():
		return
	finished.emit(where)
	queue_free()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	_laid = view
	if view.y < 1.0:
		return
	_k = minf(_LOOK.step(view, _TALL + 40.0), view.x * 0.97 / _WIDE)
	_card.size = Vector2(_WIDE, _TALL) * _k
	_card.position = (view - _card.size) * 0.5 + Vector2(0.0, 8.0 * _k)
	_close.call("seat", _WIDE - 28.0, -14.0, 34.0, 34.0, _k)
	for at: int in _tabs.size():
		_tabs[at].call("seat", 236.0 + at * 146.0, 38.0, 138.0, 38.0, _k)
	_portrait.position = Vector2(12.0, 66.0) * _k
	_portrait.size = Vector2.ONE * 212.0 * _k
	_act.call("seat", 28.0, 340.0, 180.0, 42.0, _k)
	for pick: int in _tiles.size():
		_tiles[pick].position = (_GRID + Vector2(pick % _COLUMNS, floorf(pick / float(_COLUMNS))) * (_TILE + Vector2(3.0, 9.0))) * _k
		_tiles[pick].size = _TILE * _k
		_tiles[pick].queue_redraw()
	_card.queue_redraw()


func _paint() -> void:
	_LOOK.ART.card(_card, Rect2(Vector2.ZERO, _card.size), 22.0 * _k, _LOOK.PURPLE, 5.0 * _k)
	var called := String(_KENNEL.current().get("name", "Your Doodle"))
	_LOOK.banner(_card, "%s's Outfits" % called, Rect2(Vector2(160.0, -18.0) * _k, Vector2(360.0, 40.0) * _k), _LOOK.PURPLE, _k)
	_LOOK.ART.medal(_card, Vector2(118.0, 172.0) * _k, 104.0 * _k, _TINTS[_slot].lightened(0.6), null, 0.0)
	var words := _WEAR.title(_slot, _pick) if _pick >= 0 else "Click something to try it on."
	_LOOK.ART.write(_card, words, Vector2(118.0, 300.0) * _k, int(19.0 * _k), 204.0 * _k, _LOOK.INK)
	if _pick >= 0 and not _KENNEL.owns(_slot, _pick):
		_LOOK.ART.write(_card, "Call Clarabelle to order it.", Vector2(118.0, 402.0) * _k, int(14.0 * _k), 204.0 * _k, _LOOK.INK)
	if _said != "":
		_LOOK.ART.write(_card, _said, Vector2(118.0, 322.0) * _k, int(14.0 * _k), 204.0 * _k, _LOOK.GREEN.darkened(0.4))


func _paint_tile(tile: Button, pick: int) -> void:
	var tint := _TINTS[_slot]
	var chosen := pick == _pick
	var on := int(_KENNEL.worn()[_slot]) == pick
	var had := _KENNEL.owns(_slot, pick)
	var area := Rect2(Vector2.ZERO, tile.size).grow(-2.0 * _k)
	var top := tint.lightened(0.55 if tile.is_hovered() or chosen else 0.82)
	_LOOK.ART.shape(tile, area, 13.0 * _k, top, tint.lightened(0.4 if chosen else 0.6), _LOOK.INK if chosen else tint.darkened(0.2), (3.0 if chosen else 1.5) * _k)
	var art := _WEAR.picture(_slot, pick)
	if art != null:
		tile.draw_texture_rect(art, Rect2(Vector2(18.0, 4.0) * _k, Vector2.ONE * 70.0 * _k), false, Color(1.0, 1.0, 1.0, 1.0 if had else 0.5))
	_LOOK.ART.write(tile, _WEAR.title(_slot, pick), Vector2(53.0, 80.0) * _k, int(12.0 * _k), 98.0 * _k, _LOOK.INK)
	var note := "Wearing" if on else ("Yours" if had else "Catalog")
	_LOOK.ART.write(tile, note, Vector2(53.0, 94.0) * _k, int(12.0 * _k), 98.0 * _k, _LOOK.GREEN.darkened(0.4) if had else _LOOK.ORANGE.darkened(0.45))
