extends Control

## Everything on the screen during Toon Slingshot: the power bar with its countdown, the
## line of help under it, and the score card with a row for every toon. The places come
## from DistributedTargetGame.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _TINT := Color(0.95, 0.55, 0.15)
const _MINE := Color(0.0, 0.45, 0.85)
const _LOW := Color(0.98, 0.78, 0.15)
const _HIGH := Color(0.95, 0.12, 0.1)
## The bar is full here, though a quick pounder can reach 120.
const _FULL := 100.0

var help := ""
var power := 0.0
var seconds := 10
var pounding := false
var round_number := 1
var scoring := false
## One row per toon: name (String), points (int) and mine (bool).
var rows: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _unit() -> float:
	return size.y * 0.5


func _at(x: float, z: float) -> Vector2:
	return Vector2(size.x * 0.5 + x * _unit(), size.y * 0.5 - z * _unit())


func _box(x: float, z: float, wide: float, tall: float) -> Rect2:
	var room := Vector2(wide, tall) * _unit()
	return Rect2(_at(x, z) - room * 0.5, room)


func _px(scale_by: float) -> int:
	return int(scale_by * _unit())


func _draw() -> void:
	if size.y < 2.0:
		return
	if pounding:
		_draw_power()
	if help != "":
		_ART.write(self, help, _at(0.0, -0.83), _px(0.085), size.x * 0.94, Color.WHITE, _ART.INK, _px(0.024))
	if scoring:
		_draw_scores()


func _draw_power() -> void:
	var tube := _box(0.0, -0.66, 1.16, 0.13)
	_ART.shape(self, tube.grow(_px(0.012)), tube.size.y * 0.5, _ART.PAPER, Color(0.86, 0.9, 0.96), _ART.INK, _px(0.01))
	var full := clampf(power / _FULL, 0.0, 1.0)
	if full > 0.0:
		var fill := tube
		fill.size.x = maxf(tube.size.x * full, tube.size.y)
		var tint := _LOW.lerp(_HIGH, full)
		_ART.shape(self, fill, tube.size.y * 0.5, tint.lightened(0.35), tint)
	_ART.write(self, "Forced launch in %d seconds" % seconds, tube.get_center(), _px(0.07), tube.size.x * 0.92, Color.WHITE, _ART.INK, _px(0.022))


func _draw_scores() -> void:
	_ART.card(self, _box(0.0, 0.587, 1.86, 0.76), 0.08 * _unit(), _TINT, 0.02 * _unit())
	_ART.write(self, "Round %d - Keeping Best Score" % round_number, _at(0.0, 0.855), _px(0.09), 1.66 * _unit(), _ART.INK)
	for index: int in rows.size():
		var row := rows[index]
		var z := 0.727 - 0.12 * float(index)
		var ink := _MINE if bool(row["mine"]) else _ART.INK
		_ART.fit(self, String(row["name"]), _at(-0.8, z), _px(0.085), 1.2 * _unit(), ink, 0.0)
		_ART.write(self, str(int(row["points"])), _at(0.8, z), _px(0.09), 0.35 * _unit(), Color(0.0, 0.5, 0.0), Color.TRANSPARENT, 0, 1.0)
