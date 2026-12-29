extends Control

## The words over Ice Slide: which match and round it is, the wait for the others, and the
## reminder to press Ctrl. The places come from DistributedIceGame.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _BLUE := Color(0.24, 0.55, 0.9)
const _WARN_TIME := 10.0

var round_words := ""
var waiting := false

var _warned := _WARN_TIME


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_warned += delta
	queue_redraw()


## Fades out over ten seconds.
func warn() -> void:
	_warned = 0.0


func _draw() -> void:
	var unit := size.y * 0.5
	if unit < 1.0:
		return
	if round_words != "":
		var room := Vector2(0.94, 0.13) * unit
		_ART.card(self, Rect2(_at(0.0, 0.665) - room * 0.5, room), 0.05 * unit, _BLUE, 0.016 * unit)
		_ART.write(self, round_words, _at(0.0, 0.665), int(0.075 * unit), 0.86 * unit, _ART.INK)
	if waiting:
		_ART.write(self, "Waiting for other players...", _at(-0.6, -0.75), int(0.08 * unit), 1.3 * unit, Color.WHITE, _ART.INK, int(0.024 * unit))
	if _warned < _WARN_TIME:
		var red := Color(1.0, 0.15, 0.12, 1.0 - _warned / _WARN_TIME)
		var edge := Color(1.0, 1.0, 1.0, red.a)
		_ART.write(self, "Remember to press the Ctrl key!", _at(0.0, 0.0), int(0.15 * unit), size.x * 0.94, red, edge, int(0.04 * unit))


func _at(x: float, z: float) -> Vector2:
	return size * 0.5 + Vector2(x, -z) * size.y * 0.5
