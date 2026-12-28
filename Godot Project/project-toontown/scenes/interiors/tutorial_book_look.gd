extends Control

## What the Toontorial draws over the Shticker Book: HQ Harry's words on a card under the
## pages, a bouncing arrow at whatever comes next, a glowing ring around what he is talking
## about, and the sunburst behind the book when he hands it over.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _ORANGE := Color(1.0, 0.55, 0.15)
const _RED := Color(0.92, 0.22, 0.28)
const _YELLOW := Color(1.0, 0.86, 0.2)
const _STARS: Array[Color] = [Color(1.0, 0.86, 0.2), Color(1.0, 0.56, 0.8), Color(0.4, 0.8, 1.0), Color(0.55, 0.9, 0.4)]

var portrait: Texture2D
var words := ""
## Whether the words wait for a click. When they do not, the arrow shows what to press.
var waiting := false
var book := Rect2()
## The button the arrow points at, and where the arrow comes from.
var target := Rect2()
var from := Vector2.UP
var ring := Rect2()
var gift := Vector2.INF
var gift_size := 0.0
var gift_shown := 0.0
var _time := 0.0
var _said_at := 0.0
var _drawn := false


func _init() -> void:
	name = "BookLook"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func say(line: String, confirm: bool) -> void:
	words = line
	waiting = confirm
	_said_at = _time


func _process(delta: float) -> void:
	_time += delta
	# One more after the last thing goes, to wipe it.
	var busy := words != "" or target.has_area() or ring.has_area() or gift_shown > 0.0
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func clear() -> void:
	words = ""
	target = Rect2()
	ring = Rect2()
	queue_redraw()


func _draw() -> void:
	if gift_shown > 0.0:
		_draw_gift()
	if ring.has_area():
		_draw_ring(ring, size.y * 0.02)
	if words != "" and book.has_area():
		_draw_words()
	if target.has_area():
		_draw_arrow()


func _draw_words() -> void:
	var foot := size.y * 0.975
	var tall := clampf(foot - book.end.y - size.y * 0.02, size.y * 0.13, size.y * 0.17)
	var area := Rect2(book.position.x + tall * 0.35, foot - tall, book.size.x * 0.86 - tall * 0.35, tall)
	# It bounces a little each time he says something new.
	var fresh := clampf((_time - _said_at) / 0.28, 0.0, 1.0)
	area.position.y += (1.0 - ease(fresh, 0.35)) * tall * 0.14
	_ART.blob(self, area.grow(size.y * 0.0035), tall * 0.28, _ART.INK, _ART.INK)
	_ART.card(self, area, tall * 0.26, _ORANGE, tall * 0.05)
	var hub := Vector2(area.position.x + tall * 0.2, area.get_center().y - tall * 0.03)
	var radius := tall * 0.6
	_ART.medal(self, hub, radius, Color(0.35, 0.72, 1.0), null, 0.0)
	if portrait != null:
		var shape := portrait.get_size()
		var face := Vector2(shape.x / shape.y, 1.0) * radius * 1.62
		draw_texture_rect(portrait, Rect2(hub - face * 0.5 + Vector2(0.0, radius * 0.04), face), false)
	var tag := int(tall * 0.2)
	var left := hub.x + radius + tall * 0.12
	var name_wide := ToonGui.font().get_string_size("HQ Harry", HORIZONTAL_ALIGNMENT_LEFT, -1, tag).x
	_FORM.ribbon(self, "HQ Harry", Vector2(left + name_wide * 0.5 + tag * 1.2, area.position.y + tag * 0.1), tag, _RED)
	var room := area.end.x - left - tall * (0.42 if waiting else 0.2)
	var px := int(tall * 0.215)
	var lines := _wrap(words, px, room)
	while lines.size() > 2 and px > 12:
		px -= 1
		lines = _wrap(words, px, room)
	# Two lines of about the same length, not one long one and a leftover word.
	var narrow := room
	while lines.size() == 2 and narrow > room * 0.55:
		narrow -= px * 0.5
		var tighter := _wrap(words, px, narrow)
		if tighter.size() > 2:
			break
		lines = tighter
	var middle := area.get_center().y + tall * 0.06
	for index: int in lines.size():
		_ART.write(self, lines[index], Vector2(left, middle + (index - (lines.size() - 1) * 0.5) * px * 1.25), px, room, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	if waiting:
		_draw_next(Vector2(area.end.x - tall * 0.33, area.end.y - tall * 0.27), tall * 0.12)


func _draw_next(at: Vector2, reach: float) -> void:
	var spot := at + Vector2(absf(sin(_time * 4.0)) * reach * 0.45, 0.0)
	var points := PackedVector2Array([spot + Vector2(-0.7, -0.9) * reach, spot + Vector2(0.9, 0.0) * reach, spot + Vector2(-0.7, 0.9) * reach])
	_solid(points, _YELLOW, _ORANGE, reach * 0.36)


func _wrap(text: String, px: int, room: float) -> PackedStringArray:
	var font := ToonGui.font()
	var lines := PackedStringArray()
	var line := ""
	for word: String in text.split(" ", false):
		var longer := word if line == "" else line + " " + word
		if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			lines.append(line)
			line = word
		else:
			line = longer
	if line != "":
		lines.append(line)
	return lines


## A fat yellow arrow that hops at the button, inside a ring that pulses around it.
func _draw_arrow() -> void:
	var hub := target.get_center()
	var half := minf(target.size.x, target.size.y) * 0.5
	var beat := fposmod(_time, 1.1) / 1.1
	draw_arc(hub, half * (1.05 + beat * 0.7), 0.0, TAU, 40, Color(_YELLOW, 1.0 - beat), maxf(half * 0.13, 3.0), true)
	var long := clampf(half * 2.0, size.y * 0.085, size.y * 0.115)
	var tip := hub + from * (half * 1.1 + absf(sin(_time * 4.5)) * long * 0.28)
	var back := from
	var side := back.orthogonal()
	var points := PackedVector2Array([
		tip, tip + back * long * 0.52 + side * long * 0.46, tip + back * long * 0.52 + side * long * 0.19,
		tip + back * long + side * long * 0.23, tip + back * long - side * long * 0.23,
		tip + back * long * 0.52 - side * long * 0.19, tip + back * long * 0.52 - side * long * 0.46])
	_solid(points, _YELLOW, _ORANGE, long * 0.09)


func _draw_ring(area: Rect2, bend: float) -> void:
	var glow := 0.5 + 0.5 * sin(_time * 4.5)
	var around := area.grow(size.y * (0.004 + 0.006 * glow))
	_ART.shape(self, around, bend, Color.TRANSPARENT, Color.TRANSPARENT, _ART.INK, size.y * 0.013)
	_ART.shape(self, around, bend, Color.TRANSPARENT, Color.TRANSPARENT, _YELLOW.lerp(Color.WHITE, glow * 0.5), size.y * 0.008)


func _draw_gift() -> void:
	var reach := gift_size * gift_shown
	if reach < 4.0:
		return
	var fade := clampf(gift_shown, 0.0, 1.0)
	for index: int in 14:
		var turn := index * TAU / 14.0 + _time * 0.45
		var near := Vector2.from_angle(turn - 0.12)
		var far := Vector2.from_angle(turn + 0.12)
		draw_polygon(PackedVector2Array([gift, gift + near * reach * 1.25, gift + far * reach * 1.25]), PackedColorArray([Color(1.0, 0.95, 0.6, 0.95 * fade), Color(1.0, 0.8, 0.2, 0.0), Color(1.0, 0.8, 0.2, 0.0)]))
	for index: int in 10:
		var turn := index * TAU / 10.0 - _time * 0.3
		var far := reach * (0.82 + 0.1 * sin(_time * 3.0 + index * 2.0))
		_draw_star(gift + Vector2.from_angle(turn) * far, gift_size * (0.075 + 0.02 * (index % 3)) * fade, turn * 2.0 + _time, _STARS[index % _STARS.size()])
	if gift_shown > 0.75:
		var px := int(size.y * 0.048)
		_FORM.ribbon(self, "You got a Shticker Book!", gift + Vector2(0.0, gift_size * 0.98), px, _RED)


func _draw_star(at: Vector2, reach: float, turn: float, tint: Color) -> void:
	if reach < 1.0:
		return
	var points := PackedVector2Array()
	for index: int in 10:
		points.append(at + Vector2.from_angle(turn + index * TAU / 10.0) * reach * (1.0 if index % 2 == 0 else 0.5))
	_solid(points, tint.lightened(0.35), tint, reach * 0.25)


func _solid(points: PackedVector2Array, top: Color, bottom: Color, line: float) -> void:
	var high := INF
	var low := -INF
	for point: Vector2 in points:
		high = minf(high, point.y)
		low = maxf(low, point.y)
	var colors := PackedColorArray()
	for point: Vector2 in points:
		colors.append(top.lerp(bottom, (point.y - high) / maxf(low - high, 0.01)))
	var edge := points.duplicate()
	edge.append(points[0])
	edge.append(points[1])
	draw_polyline(edge, _ART.INK, line * 2.0, true)
	for point: Vector2 in points:
		draw_circle(point, line, _ART.INK, true, -1.0, true)
	draw_polygon(points, colors)
