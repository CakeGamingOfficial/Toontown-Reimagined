extends Control

## The Details of another Toon: where they are, and tabs for their gags, ToonTasks, Cog
## suits, boss rewards, and their Doodle when they own one.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _PAGES := preload("res://scenes/friends/friend_pages.gd")
const _LOOK_BAR := preload("res://scenes/shticker/toon_form.gd")
const _WIDE := 506.0
const _FACTS := 78.0
## The tabs, and the sheet under them that scrolls.
const _TABS := 34.0
const _SHEET := 326.0

signal closed

var _called := ""
var _note := ""
var _district := ""
var _place := ""
var _laff := Vector2i.ZERO
var _card: Dictionary = {}
var _close: Button
var _laid := Vector4.ZERO
var _tab := 0
var _tabs: Array[Button] = []
var _scroll := ScrollContainer.new()
var _pages := _PAGES.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_close = _BUTTON.make(self, "no", "", _LOOK.RED, func() -> void: closed.emit(), "Close")
	var looks: Array[Array] = [["Gags", _LOOK.ORANGE], ["Tasks", _LOOK.GREEN], ["Cog Suits", _LOOK.BLUE], ["Rewards", _LOOK.PINK], ["Doodle", _LOOK.PURPLE]]
	for at: int in looks.size():
		_tabs.append(_BUTTON.make(self, "", looks[at][0], looks[at][1], _open_tab.bind(at)))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_pages)
	add_child(_scroll)


func _open_tab(at: int) -> void:
	_tab = at
	_scroll.scroll_vertical = 0
	_pages.show_card(_card, _tab)
	_layout()


func _process(_delta: float) -> void:
	if visible and _measure() != _laid:
		_layout()


## `note` stands in for the gags while they are being looked up, or when they can't be.
func show_page(called: String, district: String, place: String, laff: Vector2i, note: String, card: Dictionary) -> void:
	_called = called
	_district = district
	_place = place
	_note = note
	_card = card
	if _tab == _PAGES.DOODLE and not _card.has("doodle"):
		_tab = 0
	_laff = laff if laff.y > 0 else Vector2i(int(card.get("hp", 0)), int(card.get("max", 0)))
	visible = true
	_pages.show_card(_card, _tab)
	_layout()


func _measure() -> Vector4:
	var view := get_viewport().get_visible_rect().size
	return Vector4(view.x, view.y, _LOOK.step(view, _tall() + 30.0), 1.0 if _card.is_empty() else 2.0)


func _tall() -> float:
	return _FACTS + (54.0 if _card.is_empty() else _TABS + _SHEET + 22.0)


## It sits to the left of the Toon card.
func _layout() -> void:
	_laid = _measure()
	var k := minf(_laid.z, (_laid.x - 20.0) / (_WIDE + 300.0))
	_laid.z = k
	size = Vector2(_WIDE, _tall()) * k
	position = Vector2(_laid.x - (_WIDE + 296.0) * k, 26.0 * k)
	_close.call("seat", _WIDE - 27.0, -16.0, 34.0, 34.0, k)
	var known := not _card.is_empty()
	# The Doodle tab is only there for a Toon who has one.
	var count := _tabs.size() if _card.has("doodle") else _tabs.size() - 1
	var step := 476.0 / count
	for at: int in _tabs.size():
		_tabs[at].visible = known and at < count
		_tabs[at].set("faded", at != _tab)
		_tabs[at].call("seat", 14.0 + at * step, _FACTS, step - 4.0, _TABS - 2.0, k)
	_scroll.visible = known
	_scroll.theme = _LOOK_BAR.dress(_LOOK.ORANGE, maxi(int(13.0 * k), 9))
	_scroll.position = Vector2(14.0, _FACTS + _TABS + 6.0) * k
	_scroll.size = Vector2(_WIDE - 22.0, _SHEET) * k
	_pages.k = k
	_pages.custom_minimum_size = Vector2(_PAGES.WIDE - 6.0, _pages.tall()) * k
	_pages.queue_redraw()
	_laid = _measure()
	queue_redraw()


func _draw() -> void:
	var k := size.x / _WIDE
	_LOOK.ART.card(self, Rect2(Vector2.ZERO, size), 22.0 * k, _LOOK.ORANGE, 5.0 * k)
	_LOOK.banner(self, _called, Rect2(80.0 * k, -16.0 * k, size.x - 160.0 * k, 38.0 * k), _LOOK.BLUE, k)
	var facts: Array[PackedStringArray] = [["District", _district], ["Place", _place], ["Laff", "%d/%d" % [_laff.x, _laff.y] if _laff.y > 0 else "?"]]
	var wide: Array[float] = [122.0, 234.0, 100.0]
	var x := 15.0
	for index: int in facts.size():
		var area := Rect2(x * k, 30.0 * k, wide[index] * k, 40.0 * k)
		_LOOK.ART.shape(self, area, 10.0 * k, Color.WHITE, Color(1.0, 0.97, 0.82), Color(_LOOK.ORANGE, 0.6), 1.5 * k)
		_LOOK.ART.write(self, facts[index][0], area.get_center() - Vector2(0.0, 10.0 * k), int(12.0 * k), area.size.x - 10.0 * k, Color(_LOOK.INK, 0.65))
		_LOOK.ART.write(self, facts[index][1], area.get_center() + Vector2(0.0, 7.0 * k), int(16.0 * k), area.size.x - 12.0 * k, _LOOK.INK)
		x += wide[index] + 10.0
	if _card.is_empty():
		_LOOK.ART.write(self, _note, Vector2(size.x * 0.5, (_FACTS + 22.0) * k), int(17.0 * k), size.x - 40.0 * k, _LOOK.INK)
