extends Control

## The big red word at the end of a flawless Catching Game or Toon Memory Game. It grows
## in, waits two seconds, then bursts toward the player and fades.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _INK := Color(1.0, 0.1, 0.1)
const _GROW := 0.5
const _WAIT := 2.0
## The sign and the half second of quiet after it. The game ends then.
const LENGTH := 3.5

var words := "PERFECT!"
var _age := 0.0


## On a layer of its own, so nobody's name tag covers it.
static func raise(game: Node, says: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	game.add_child(layer)
	var sign := new()
	sign.words = says
	layer.add_child(sign)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	var tall := 0.3
	var shown := 1.0
	if _age < _GROW:
		shown = _age / _GROW
		tall *= shown
	elif _age > _GROW + _WAIT:
		var burst := clampf((_age - _GROW - _WAIT) / _GROW, 0.0, 1.0)
		tall = lerpf(0.3, 1.0, burst)
		shown = 1.0 - burst * burst
	var px := int(tall * size.y * 0.5)
	if px < 2 or shown <= 0.01:
		return
	var ink := Color(_INK, shown)
	var edge := Color(1.0, 1.0, 1.0, shown)
	_ART.write(self, words, size * 0.5, px, size.x * 3.0, ink, edge, int(px * 0.16), 0.5, ToonGui.sign_font())
