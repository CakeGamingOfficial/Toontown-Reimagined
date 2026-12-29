extends Control

## The round alarm clock the trolley games, golf, and racing count down on. The colored
## slice shrinks from green to red, and the clock rattles for the last five seconds.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _TICK := "res://assets/audio/sfx/tick_counter.ogg"
const _LATE := 5

## Off for a game that already makes its own ticking.
var ticks := true
var _left := 0.0
var _total := 1.0
var _whole := -1
var _age := 0.0
var _pop := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Puts the middle of the clock on a point. The face is `radius` across half of it.
func put(hub: Vector2, radius: float) -> void:
	size = Vector2.ONE * radius * 2.6
	position = hub - size * 0.5
	queue_redraw()


func show_time(left: float, total: float) -> void:
	_left = maxf(left, 0.0)
	_total = maxf(total, 0.01)
	var whole := ceili(_left)
	if whole == _whole:
		return
	var running := _whole > whole
	_whole = whole
	if whole <= _LATE and whole > 0 and running:
		_pop = 1.0
		if ticks and is_visible_in_tree():
			ToonGui.play_sfx(self, _TICK)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_age += delta
	_pop = maxf(_pop - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var r := size.x / 2.6
	if r < 4.0:
		return
	var late := _whole <= _LATE
	var hub := size * 0.5
	if late and _whole > 0:
		hub.x += sin(_age * 42.0) * r * 0.03 * (0.4 + _pop)
	r *= 1.0 + 0.09 * _pop
	var body := Color(0.93, 0.2, 0.2) if late else Color(0.16, 0.53, 0.9)
	var dark := body.darkened(0.45)
	draw_circle(hub + Vector2(0.0, r * 0.12), r * 1.05, Color(0.0, 0.0, 0.0, 0.28), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		var foot := hub + Vector2(side * 0.62, 0.78) * r
		draw_line(foot, foot + Vector2(side * 0.2, 0.26) * r, dark, r * 0.17, true)
		var bell := hub + Vector2(side * 0.6, -0.82) * r
		draw_circle(bell, r * 0.36, dark, true, -1.0, true)
		draw_circle(bell - Vector2(0.0, r * 0.03), r * 0.29, _ART.GOLD, true, -1.0, true)
		draw_circle(bell - Vector2(r * 0.07, r * 0.12), r * 0.09, Color(1.0, 1.0, 1.0, 0.75), true, -1.0, true)
	draw_circle(hub, r, dark, true, -1.0, true)
	draw_circle(hub, r * 0.94, body, true, -1.0, true)
	draw_circle(hub, r * 0.76, Color(0.8, 0.84, 0.93), true, -1.0, true)
	var part := clampf(_left / _total, 0.0, 1.0)
	var tint := Color(0.95, 0.25, 0.2).lerp(Color(1.0, 0.8, 0.2), clampf(part * 2.5, 0.0, 1.0)).lerp(Color(0.35, 0.85, 0.35), clampf(part * 2.0 - 0.7, 0.0, 1.0))
	if part >= 0.999:
		draw_circle(hub, r * 0.76, tint, true, -1.0, true)
	elif part > 0.004:
		var slice := PackedVector2Array([hub])
		var parts := maxi(int(48.0 * part), 2)
		for index: int in parts + 1:
			slice.append(hub + Vector2.UP.rotated(-TAU * part * float(index) / float(parts)) * r * 0.76)
		draw_colored_polygon(slice, tint)
	draw_circle(hub, r * 0.57, Color.WHITE, true, -1.0, true)
	for mark: int in 12:
		var way := Vector2.UP.rotated(TAU * mark / 12.0)
		draw_line(hub + way * r * 0.67, hub + way * r * 0.74, Color(1.0, 1.0, 1.0, 0.9), r * 0.045, true)
	var words := str(maxi(_whole, 0))
	_ART.write(self, words, hub, int(r * (0.62 if words.length() < 3 else 0.48) * (1.0 + 0.2 * _pop)), r, Color(0.85, 0.1, 0.1) if late else _ART.INK)
