extends Control

## The card along the bottom of the screen while a toon sits in a golf cart or a kart:
## where it is going, who is aboard, the clock, and the Hop Off button.

signal hopped_off

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _G := preload("res://scenes/gui/game_art.gd")
const _CLOCK := preload("res://scenes/gui/game_clock.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _ART := _G.ART

var _title := ""
var _under := ""
var _names: PackedStringArray = []
var _tints: Array[Color] = []
var _seats := 4
var _tint := Color(0.27, 0.68, 0.25)
var _clock: Control
var _hop: _FORM.Push
var _left := -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_clock = _CLOCK.new()
	add_child(_clock)
	_hop = _FORM.Push.new("Hop Off", Color(0.92, 0.26, 0.24))
	_hop.mouse_filter = Control.MOUSE_FILTER_STOP
	_hop.pressed.connect(func() -> void: hopped_off.emit())
	add_child(_hop)


func about(title: String, under: String, tint: Color, seats: int) -> void:
	_title = title
	_under = under
	_tint = tint
	_seats = seats


func riders(names: PackedStringArray, tints: Array[Color]) -> void:
	_names = names
	_tints = tints


func show_time(left: float, total: float) -> void:
	_left = left
	_clock.call("show_time", maxf(left, 0.0), total)


func _box(k: float) -> Rect2:
	var home := Rect2(size.x * 0.5 - 300.0 * k, size.y - 128.0 * k, 600.0 * k, 112.0 * k)
	return Rect2(_UI.moved("ride_card", home.position, home.size, size), home.size)


func _process(_delta: float) -> void:
	if not visible:
		return
	var k := _G.step(self)
	var box := _box(k)
	_clock.visible = _left >= 0.0
	_clock.call("put", box.position + Vector2(58.0, 58.0) * k, 38.0 * k)
	_hop.put(Rect2(box.end - Vector2(154.0, 78.0) * k, Vector2(136.0, 44.0) * k), maxi(int(21.0 * k), 8))
	queue_redraw()


func _draw() -> void:
	var k := _G.step(self)
	var box := _box(k)
	_ART.card(self, box, 22.0 * k, _tint, 5.0 * k)
	var x := box.position.x + 114.0 * k
	_ART.fit(self, _title, Vector2(x, box.position.y + 27.0 * k), int(25.0 * k), 314.0 * k, _tint.darkened(0.4), 0.0)
	_ART.fit(self, _under, Vector2(x, box.position.y + 52.0 * k), int(16.0 * k), 314.0 * k, _ART.INK, 0.0)
	var wide := 314.0 * k / maxf(_seats, 1.0)
	for seat: int in _seats:
		var slot := Rect2(x + wide * seat, box.position.y + 68.0 * k, wide - 5.0 * k, 28.0 * k)
		if seat < _names.size():
			var tint := _tints[seat % _tints.size()] if not _tints.is_empty() else _tint
			_ART.shape(self, slot, 10.0 * k, tint.lightened(0.7), tint.lightened(0.5), tint.darkened(0.2), 2.0 * k)
			_ART.fit(self, _names[seat].get_slice(" ", 0) if _seats > 2 else _names[seat], slot.get_center(), int(14.0 * k), slot.size.x - 8.0 * k, _ART.INK, 0.5)
		else:
			_ART.shape(self, slot, 10.0 * k, Color(0.86, 0.88, 0.94), Color(0.8, 0.83, 0.91), Color(0.68, 0.72, 0.83), 2.0 * k)
