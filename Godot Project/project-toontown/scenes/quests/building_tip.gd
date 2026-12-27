extends Control

## The card that pops up over a cog building on the street map. The banner is
## painted in the color of each department inside, and one elevator light is
## lit for every floor.

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _NAMES := {"c": "Bossbot", "l": "Lawbot", "m": "Cashbot", "s": "Sellbot", "p": "Protobot"}
const _TINTS := {
	"c": Color(0.80, 0.50, 0.24),
	"l": Color(0.30, 0.48, 0.80),
	"m": Color(0.24, 0.62, 0.42),
	"s": Color(0.78, 0.28, 0.42),
	"p": Color(0.20, 0.58, 0.72),
}
const _PAPER := Color(1.0, 0.96, 0.80)
const _EDGE := Color(0.36, 0.22, 0.12)
const _INK := Color(0.30, 0.18, 0.10)
const _BULB := Color(1.0, 0.86, 0.20)
const _BULB_EDGE := Color(0.80, 0.50, 0.08)

var _letters := ""
var _floors := 0
var _unit := 16.0
var _pop: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## depts is one department, or every department in a shared building.
func open(depts: String, floors: int, unit: float) -> void:
	# The emblems on these buildings read from Sellbot to Bossbot.
	var letters := depts.reverse()
	if visible and letters == _letters and floors == _floors and is_equal_approx(unit, _unit):
		return
	_letters = letters
	_floors = floors
	_unit = unit
	size = Vector2(maxf(_title_wide(), _row_wide()) + _unit * 1.6, _banner_tall() + _row_tall() + _tail())
	pivot_offset = Vector2(size.x * 0.5, size.y)
	visible = true
	queue_redraw()
	if _pop != null and _pop.is_valid():
		_pop.kill()
	scale = Vector2(0.6, 0.6)
	_pop = create_tween()
	_pop.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false


func _title() -> String:
	if _letters.length() == 4 and _letters != "smlc":
		return "Four Cog Departments"
	if _letters.length() > 2:
		return "All Cog Departments"
	var names: PackedStringArray = []
	for letter in _letters:
		names.append(String(_NAMES.get(letter, "Cog")))
	if names.size() == 1:
		return names[0] + " Building"
	return " and ".join(names)


func _floor_text() -> String:
	return "%d %s" % [_floors, "Floor" if _floors == 1 else "Floors"]


func _title_px() -> int:
	return int(_unit * 1.15)


func _title_wide() -> float:
	return _GUI.sign_font().get_string_size(_title(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, _title_px()).x


func _text_wide() -> float:
	return _GUI.font().get_string_size(_floor_text(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(_unit * 1.2)).x


func _bulb_step() -> float:
	return _unit * 0.95


func _row_wide() -> float:
	return _text_wide() + _unit * 0.6 + _bulb_step() * float(_floors)


func _banner_tall() -> float:
	return _unit * 1.9


func _row_tall() -> float:
	return _unit * 1.9 if _floors > 0 else 0.0


func _tail() -> float:
	return _unit * 0.6


func _draw() -> void:
	if _letters == "":
		return
	var body := Rect2(Vector2.ZERO, Vector2(size.x, size.y - _tail()))
	var round_px := int(_unit * 0.6)
	var edge_px := maxi(int(_unit * 0.16), 2)
	var middle := size.x * 0.5
	var half := _tail()
	# The little point goes under the card's edge, then its fill covers the seam.
	draw_colored_polygon(PackedVector2Array([
		Vector2(middle - half, body.end.y - edge_px), Vector2(middle + half, body.end.y - edge_px), Vector2(middle, size.y),
	]), _EDGE)
	var card := StyleBoxFlat.new()
	card.bg_color = _PAPER
	card.border_color = _EDGE
	card.set_border_width_all(edge_px)
	card.set_corner_radius_all(round_px)
	card.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
	card.shadow_size = maxi(int(_unit * 0.25), 2)
	card.shadow_offset = Vector2(0.0, _unit * 0.12)
	draw_style_box(card, body)
	var fill := _PAPER if _floors > 0 else _tint(_letters.length() / 2)
	draw_colored_polygon(PackedVector2Array([
		Vector2(middle - half + edge_px * 1.4, body.end.y - edge_px - 0.5), Vector2(middle + half - edge_px * 1.4, body.end.y - edge_px - 0.5), Vector2(middle, size.y - edge_px * 1.5),
	]), fill)
	_draw_banner(body, edge_px, round_px)
	_draw_title()
	if _floors > 0:
		_draw_floors()


func _tint(index: int) -> Color:
	return _TINTS.get(_letters.substr(index, 1), _TINTS["s"])


func _draw_banner(body: Rect2, edge_px: int, round_px: int) -> void:
	var inner := body.size.x - float(edge_px) * 2.0
	var tall := _banner_tall() - float(edge_px)
	var count := _letters.length()
	for index in count:
		var strip := StyleBoxFlat.new()
		strip.bg_color = _tint(index)
		strip.anti_aliasing = count == 1
		var bend := maxi(round_px - edge_px, 0)
		if index == 0:
			strip.corner_radius_top_left = bend
		if index == count - 1:
			strip.corner_radius_top_right = bend
		var from := floorf(inner * float(index) / float(count))
		var to := inner if index == count - 1 else floorf(inner * float(index + 1) / float(count))
		draw_style_box(strip, Rect2(float(edge_px) + from - (0.5 if index == 0 else 0.0), float(edge_px) - 0.5, to - from + (0.5 if index == 0 else 0.0) + (0.5 if index == count - 1 else 0.0), tall + 0.5))
	# A soft shine along the top half, like the game's buttons.
	draw_rect(Rect2(float(edge_px) + round_px * 0.5, float(edge_px) + tall * 0.08, inner - float(round_px), tall * 0.34), Color(1, 1, 1, 0.16))
	draw_rect(Rect2(float(edge_px), _banner_tall(), inner, maxf(float(edge_px) * 0.6, 1.0)), _EDGE)


func _draw_title() -> void:
	var face := _GUI.sign_font()
	var px := _title_px()
	var at := Vector2((size.x - _title_wide()) * 0.5, _baseline(face, px, _unit * 0.14, _banner_tall()))
	draw_string_outline(face, at, _title(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, maxi(int(_unit * 0.3), 3), Color(0.15, 0.09, 0.05))
	draw_string(face, at, _title(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, Color(1.0, 0.98, 0.88))


func _draw_floors() -> void:
	var top := _banner_tall()
	var middle := top + _row_tall() * 0.5
	var radius := _unit * 0.36
	var left := (size.x - _row_wide()) * 0.5
	for index in _floors:
		var spot := Vector2(left + _bulb_step() * (float(index) + 0.5), middle)
		draw_circle(spot, radius * 1.5, Color(1.0, 0.85, 0.2, 0.28), true, -1.0, true)
		draw_circle(spot, radius + maxf(_unit * 0.08, 1.0), _BULB_EDGE, true, -1.0, true)
		draw_circle(spot, radius, _BULB, true, -1.0, true)
		draw_circle(spot - Vector2(radius, radius) * 0.32, radius * 0.28, Color(1, 1, 1, 0.9), true, -1.0, true)
	var face := _GUI.font()
	var px := int(_unit * 1.2)
	var at := Vector2(left + _bulb_step() * float(_floors) + _unit * 0.6, _baseline(face, px, top, _row_tall()))
	draw_string(face, at, _floor_text(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, _INK)


func _baseline(face: Font, px: int, top: float, tall: float) -> float:
	return top + (tall + face.get_ascent(px) - face.get_descent(px)) * 0.5
