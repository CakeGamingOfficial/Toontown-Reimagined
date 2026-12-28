extends "res://scenes/shticker/book_sheet.gd"

## The SOS page of the Shticker Book. The first tab has the cards the toon holds, on
## three pages, and tells what the chosen one does. The second has the Prototypes. Neither can be used
## from the book, only in battle.

signal tab_ready(icon: Texture2D)

const _DECK := preload("res://scenes/shticker/sos_page.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _PINK := Color(0.95, 0.45, 0.7)
const _LILAC := Color(0.6, 0.5, 0.95)
const _SLOTS := 16
const _MOST := _REWARDS.MAX_SOS

var _deck := _DECK.new()
var _cards: Array[Tile] = []
var _held: Array = []
var _picked := 0
## The page of cards that is open, from 0.
var _leaf := 0
var _pages: Array[FORM.Push] = []
var _facts: Sketch
var _gadgets: Array[Tile] = []
var _line: Sketch
var _art: Array[Texture2D] = []


func _init() -> void:
	build("SOSToons", [
		["SOS Cards", FORM.icon("cards"), _PINK, "SOS Toons"],
		["Prototypes", FORM.icon("ray"), _LILAC, "Prototypes"],
	])
	for at: int in _SLOTS:
		var tile := Tile.new(_PINK, _draw_slot, at)
		tile.pressed.connect(_pick.bind(at))
		sheets[0].add_child(tile)
		_cards.append(tile)
	for at: int in ceili(float(_MOST) / float(_SLOTS)):
		var press := FORM.Push.new("Page %d" % (at + 1), _PINK)
		press.pressed.connect(_open_page.bind(at))
		sheets[0].add_child(press)
		_pages.append(press)
	_facts = Sketch.new(_draw_facts)
	sheets[0].add_child(_facts)
	for at: int in _LAB.COUNT:
		_art.append(_LAB.icon(at))
		var tile := Tile.new(_LAB.INKS[at].darkened(0.1), _draw_gadget, at)
		tile.mouse_filter = MOUSE_FILTER_IGNORE
		sheets[1].add_child(tile)
		_gadgets.append(tile)
	_line = Sketch.new(_draw_line)
	sheets[1].add_child(_line)
	_deck.tab_ready.connect(func(icon: Texture2D) -> void: tab_ready.emit(icon))
	_deck.face_ready.connect(_redraw)
	add_child(_deck)


func seat() -> void:
	var left := room.size.x * 0.68
	var row := px * 2.5
	var cell := Vector2(left / 4.0, (room.size.y - row) / 4.0)
	var wide := left / float(_pages.size())
	for at: int in _pages.size():
		_pages[at].put(Rect2(room.position.x + wide * float(at) + 8.0, room.end.y - row + 3.0, wide - 21.0, row - 5.0), px)
	for tile: Tile in _cards:
		tile.put(Rect2(room.position + Vector2(float(tile.at % 4), floorf(float(tile.at) / 4.0)) * cell, cell - Vector2(5.0, 5.0)), px)
	_facts.put(Rect2(room.position.x + left + 2.0, room.position.y, room.size.x - left - 2.0, room.size.y))
	var foot := px * 3.4
	var each := room.size.x / float(_gadgets.size())
	for tile: Tile in _gadgets:
		tile.put(Rect2(room.position.x + each * float(tile.at) + 4.0, room.position.y + 6.0, each - 10.0, room.size.y - foot - 12.0), int(px * 1.1))
	_line.put(Rect2(room.position.x, room.end.y - foot, room.size.x, foot))


func fill() -> void:
	_held = _REWARDS.sos_cards()
	_picked = clampi(_picked, 0, maxi(_held.size() - 1, 0))
	for at: int in _pages.size():
		_pages[at].mark(at == _leaf)
		_pages[at].recolor(_PINK if at == _leaf else _PINK.lerp(FORM.GREY, 0.55))
	for tile: Tile in _cards:
		var has := _card_at(tile) < _held.size()
		tile.mouse_filter = MOUSE_FILTER_PASS if has else MOUSE_FILTER_IGNORE
		tile.show_as(not has, has and _card_at(tile) == _picked)
	var stock := _REWARDS.prototypes()
	for tile: Tile in _gadgets:
		tile.show_as(stock[tile.at] <= 0, false)
	_facts.queue_redraw()
	_line.queue_redraw()


func _redraw() -> void:
	for tile: Tile in _cards:
		tile.queue_redraw()
	_facts.queue_redraw()


## Which of the held cards a tile stands for on the open page.
func _card_at(tile: Tile) -> int:
	return _leaf * _SLOTS + tile.at


func _open_page(at: int) -> void:
	_leaf = at
	if at * _SLOTS < _held.size():
		_picked = at * _SLOTS
	fill()


func _pick(at: int) -> void:
	_picked = _leaf * _SLOTS + at
	fill()


func _draw_slot(tile: Tile) -> void:
	if _card_at(tile) >= _held.size():
		mystery(tile, tile.inside().get_center(), tile.size.y * 0.42, FORM.GREY)
		return
	var card: Dictionary = _held[_card_at(tile)]
	_DECK.draw_card(tile, Rect2(Vector2.ZERO, tile.size), card, _deck.face_of(int(card.get("id", 0))))
	if tile.chosen or tile.lit():
		ART.shape(tile, tile.inside(), tile.size.y * 0.09, Color.TRANSPARENT, Color.TRANSPARENT, FORM.YELLOW, 4.0)


func _draw_facts(on: Sketch) -> void:
	panel(on, _PINK)
	var count := "%d of %d cards" % [_held.size(), _MOST]
	if _held.is_empty():
		var side := on.size.x * 0.6
		on.draw_texture_rect(FORM.icon("cards"), Rect2((on.size.x - side) * 0.5, on.size.y * 0.06, side, side), false)
		prose(on, "You have no SOS cards yet.\n\nRescue a Toon from the V.P. at Sellbot HQ, and they will come when you call!", Rect2(14.0, side + on.size.y * 0.1, on.size.x - 32.0, on.size.y * 0.42), px)
		line(on, count, on.size.y - px * 1.4, px, Color(FORM.INK, 0.7))
		return
	var card: Dictionary = _held[_picked]
	var wide := on.size.x - 27.0
	var tall := wide / 1.37
	_DECK.draw_card(on, Rect2(12.0, 12.0, wide, tall), card, _deck.face_of(int(card.get("id", 0))))
	var y := tall + 12.0 + px * 1.5
	y = line(on, "What they do", y, px, _PINK.darkened(0.45))
	var help := px * 4.6
	prose(on, _DECK.card_help(card), Rect2(14.0, y - px * 0.6, on.size.x - 31.0, help), int(px * 1.05))
	y += help
	rule(on, y, _PINK)
	var calls := int(card.get("calls", 0))
	y += px * 1.2
	y = line(on, "You can call %s" % ("once more" if calls == 1 else "%d more times" % calls), y, px)
	prose(on, "Press SOS in a battle to call a Toon for help.", Rect2(14.0, y - px * 0.6, on.size.x - 31.0, px * 3.2), px, Color(FORM.INK, 0.75))
	line(on, count, on.size.y - px * 1.4, px, Color(FORM.INK, 0.7))


func _draw_gadget(tile: Tile) -> void:
	var box := tile.inside()
	var stock := _REWARDS.prototypes()[tile.at]
	var side := minf(box.size.x * 0.78, box.size.y * 0.5)
	var spot := Rect2(box.get_center().x - side * 0.5, box.size.y * 0.05, side, side)
	tile.draw_texture_rect(_art[tile.at], spot, false, Color.WHITE if stock > 0 else Color(0.25, 0.25, 0.35, 0.4))
	var middle := box.get_center().x
	ART.fit(tile, _LAB.NAMES[tile.at], Vector2(middle, box.size.y * 0.61), int(tile.px * 1.15), box.size.x - 12.0, FORM.INK)
	prose(tile, _LAB.WHAT[tile.at], Rect2(10.0, box.size.y * 0.66, box.size.x - 20.0, box.size.y * 0.2), tile.px - 1, Color(FORM.INK, 0.85))
	ART.fit(tile, "You have %d" % stock if stock > 0 else "None yet", Vector2(middle, box.size.y * 0.92), tile.px, box.size.x - 12.0, FORM.INK if stock > 0 else Color(FORM.INK, 0.6))


func _draw_line(on: Sketch) -> void:
	var middle := on.size.x * 0.5
	ART.fit(on, "Each Prototype works once, in battle. You can hold %d of each." % _REWARDS.CAP, Vector2(middle, on.size.y * 0.3), int(px * 1.05), on.size.x - 14.0, FORM.INK)
	ART.fit(on, "Beat the C.R.D. at Protobot HQ to win more.", Vector2(middle, on.size.y * 0.74), px, on.size.x - 14.0, _LILAC.darkened(0.45))
