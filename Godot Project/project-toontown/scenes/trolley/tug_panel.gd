extends Control

## Everything on the screen during Tug-of-War: the power meter with its two arrow keys, and
## the words along the bottom. The places come from MinigamePowerMeter and DistributedTugOfWarGame.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _TINT := Color(0.24, 0.55, 0.9)
const _KEY := Color(0.93, 0.2, 0.18)
const _KEY_HOT := Color(1.0, 0.72, 0.1)
const _MOST := 17.0

var meter := true
var power := 0.0
var target := 6.0
## In the last round nothing is too fast, so the meter stops saying so.
var all_out := false
var bar_color := Color(0.0, 1.0, 0.0)
var keys_on := false
## 0 is the right arrow and 1 is the left. -1 is neither.
var hot := -1
var words := ""
var words_scale := 0.2


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _unit() -> float:
	return size.y * 0.5


func _at(x: float, z: float) -> Vector2:
	return Vector2(size.x * 0.5 + x * _unit(), size.y * 0.5 - z * _unit())


func _px(scale_by: float) -> int:
	return int(scale_by * _unit())


func _draw() -> void:
	if size.y < 2.0:
		return
	if meter:
		_draw_meter()
	if words != "":
		_ART.write(self, words, _at(0.014, -0.84), _px(words_scale), size.x * 0.94, Color(0.2, 1.0, 0.2), _ART.INK, _px(0.045), 0.5, ToonGui.sign_font())


func _draw_meter() -> void:
	var room := Vector2(0.58, 0.8) * _unit()
	_ART.card(self, Rect2(_at(0.0, 0.4) - room * 0.5, room), 0.07 * _unit(), _TINT, 0.018 * _unit())
	_ART.write(self, "Power Meter", _at(0.0, 0.71), _px(0.08), 0.5 * _unit(), _ART.INK)
	var tube := Rect2(_at(-0.065, 0.64), Vector2(0.13, 0.4) * _unit())
	var rim := 0.012 * _unit()
	_ART.shape(self, tube.grow(rim), rim * 2.0, _ART.INK, _ART.INK)
	draw_rect(tube, Color.WHITE)
	var full := tube.size.y * clampf(power / _MOST, 0.0, 1.0)
	draw_rect(Rect2(tube.position.x, tube.end.y - full, tube.size.x, full), Color(bar_color, 1.0).lightened(0.15))
	draw_rect(Rect2(tube.position.x, tube.end.y - full, tube.size.x * 0.3, full), Color(1.0, 1.0, 1.0, 0.3))
	# The line to match is one tap a second thick.
	var step := tube.size.y / _MOST
	var line := Rect2(tube.position.x - rim * 2.0, tube.end.y - step * (target + 1.0), tube.size.x + rim * 4.0, step)
	draw_rect(line.grow(rim * 0.4), _ART.INK)
	draw_rect(line, Color(1.0, 0.12, 0.1))
	var blue := Color(0.1, 0.3, 0.6)
	if not all_out and power < target - 2.0:
		_draw_hint("slow", -0.175, blue)
	elif not all_out and power > target + 2.0:
		_draw_hint("fast", 0.175, blue)
	_draw_key(0, Vector2.RIGHT)
	_draw_key(1, Vector2.LEFT)


func _draw_hint(word: String, x: float, ink: Color) -> void:
	_ART.write(self, "Too", _at(x, 0.48), _px(0.075), 0.15 * _unit(), ink)
	_ART.write(self, word, _at(x, 0.41), _px(0.075), 0.15 * _unit(), ink)


func _draw_key(index: int, way: Vector2) -> void:
	var hub := _at(0.12 - 0.24 * index, 0.125)
	var half := 0.075 * _unit()
	var tint := _KEY_HOT if hot == index else _KEY
	var fade := 1.0 if keys_on else 0.3
	if hot == index:
		hub.y += 0.006 * _unit()
	var side := way.orthogonal()
	var line := PackedVector2Array()
	for point: Vector2 in [Vector2(1.15, 0.0), Vector2(0.0, 1.0), Vector2(0.0, 0.5), Vector2(-1.0, 0.5), Vector2(-1.0, -0.5), Vector2(0.0, -0.5), Vector2(0.0, -1.0)]:
		line.append(hub + (way * point.x + side * point.y) * half)
	draw_colored_polygon(line, Color(tint, fade))
	line.append(line[0])
	line.append(line[1])
	draw_polyline(line, Color(_ART.INK, fade), half * 0.13, true)
