extends Control

## The card that pops up when the run key is pressed. It says whether Run is on, and which
## key changes it back. The shoe runs along while it is on and stands still while it is off.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _HOLD := 1.8
const _FADE := 0.3
const _GREEN := Color(0.2, 0.72, 0.32)
const _SLATE := Color(0.42, 0.5, 0.72)
## The sneaker, in a box from -1 to 1. The toe is on the right.
const _SHOE: PackedVector2Array = [
	Vector2(-0.8, -0.62), Vector2(-0.52, -0.5), Vector2(-0.2, -0.66), Vector2(0.02, -0.34), Vector2(0.3, -0.08),
	Vector2(0.66, 0.02), Vector2(0.9, 0.2), Vector2(0.94, 0.42), Vector2(-0.84, 0.42), Vector2(-0.9, 0.0),
]

var _on := false
var _hint := ""
var _what := "Run"
var _age := 0.0
var _fade: Tween


func _init() -> void:
	name = "RunNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Where the card goes before the player moves it.
static func home(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - view.y * 0.18, view.y * 0.794, view.y * 0.36, view.y * 0.082)


func pop(on: bool, hint: String, area: Rect2, what := "Run") -> void:
	_what = what
	_on = on
	_hint = hint
	_age = 0.0
	position = area.position
	size = area.size
	pivot_offset = size * 0.5
	if _fade != null and _fade.is_valid():
		_fade.kill()
	modulate.a = 1.0
	scale = Vector2.ONE * 0.7
	visible = true
	_fade = create_tween()
	_fade.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fade.tween_interval(_HOLD)
	_fade.tween_property(self, "modulate:a", 0.0, _FADE)
	_fade.tween_callback(hide)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _on:
		queue_redraw()


func _draw() -> void:
	var tall := size.y
	if tall < 4.0:
		return
	var tint := _GREEN if _on else _SLATE
	_ART.card(self, Rect2(tall * 0.3, tall * 0.08, size.x - tall * 0.3, tall * 0.84), tall * 0.24, tint, tall * 0.055)
	var hub := Vector2(tall * 0.5, tall * 0.5)
	_ART.medal(self, hub, tall * 0.48, tint, null, 0.12)
	_draw_shoe(hub, tall * 0.27)
	var left := tall * 1.12
	var room := size.x - left - tall * 0.2
	var title_y := tall * (0.36 if _hint != "" else 0.5)
	_ART.write(self, (_what + " On!") if _on else (_what + " Off"), Vector2(left + room * 0.5, title_y), int(tall * 0.4), room, tint.darkened(0.3))
	if _hint != "":
		_ART.write(self, _hint, Vector2(left + room * 0.5, tall * 0.69), int(tall * 0.24), room, _ART.INK)


func _draw_shoe(hub: Vector2, reach: float) -> void:
	var at := hub
	var lean := 0.0
	if _on:
		# Two little hops a stride, toe down on the way up.
		at += Vector2(reach * 0.14, -absf(sin(_age * 9.0)) * reach * 0.22)
		lean = -0.16 + sin(_age * 18.0) * 0.07
		for line: int in 3:
			var slide := fposmod(_age * 2.6 + line * 0.37, 1.0)
			var y := hub.y + (line - 1) * reach * 0.44
			var x := hub.x - reach * (0.85 + slide * 0.45)
			draw_line(Vector2(x, y), Vector2(x - reach * 0.34, y), Color(1.0, 1.0, 1.0, 1.0 - slide), reach * 0.13, true)
	var place := Transform2D(lean, Vector2.ONE * reach, 0.0, at)
	var upper := place * _SHOE
	var rim := upper.duplicate()
	rim.append(upper[0])
	draw_colored_polygon(upper, Color(0.95, 0.27, 0.22) if _on else Color(0.86, 0.88, 0.94))
	draw_polyline(rim, _ART.INK, reach * 0.12, true)
	var sole := place * PackedVector2Array([Vector2(-0.92, 0.36), Vector2(0.98, 0.36), Vector2(0.9, 0.66), Vector2(-0.84, 0.66)])
	draw_colored_polygon(sole, Color.WHITE)
	sole.append(sole[0])
	draw_polyline(sole, _ART.INK, reach * 0.1, true)
	for lace: int in 3:
		var spot := Vector2(-0.16 + lace * 0.2, -0.4 + lace * 0.19)
		draw_line(place * spot, place * (spot + Vector2(-0.2, 0.18)), Color.WHITE if _on else _ART.INK, reach * 0.11, true)
