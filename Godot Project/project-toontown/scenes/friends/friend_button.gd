extends Button

## A fat glossy button with a small drawn picture, for the friends list and its cards.

const _LOOK := preload("res://scenes/friends/friend_art.gd")

var kind := ""
var words := ""
var tint := _LOOK.BLUE
var letters := 16.0
var k := 1.0
## A chosen tab keeps its color. The others fade until the mouse is over them.
var faded := false


static func make(parent: Node, picture: String, said: String, color: Color, action: Callable, tip := "") -> Button:
	var made := (load("res://scenes/friends/friend_button.gd") as GDScript).new() as Button
	made.set("kind", picture)
	made.set("words", said)
	made.set("tint", color)
	made.tooltip_text = tip
	made.pressed.connect(action)
	parent.add_child(made)
	return made


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ToonGui.button_sounds(self)


func seat(x: float, y: float, wide: float, high: float, by: float) -> void:
	k = by
	position = Vector2(x, y) * by
	size = Vector2(wide, high) * by
	queue_redraw()


func change(picture: String, said: String, color: Color, off: bool) -> void:
	if kind == picture and words == said and tint == color and disabled == off:
		return
	kind = picture
	words = said
	tint = color
	disabled = off
	queue_redraw()


func _draw() -> void:
	# Nothing has a size until the card it is on is laid out.
	if size.y < 12.0 or size.x < 12.0:
		return
	var fill := tint
	if disabled:
		fill = tint.lerp(Color(0.74, 0.73, 0.7), 0.82)
	elif is_hovered():
		fill = tint.lightened(0.2)
	elif faded:
		fill = tint.lerp(Color(0.86, 0.84, 0.78), 0.62)
	var down := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
	var lip := (1.0 if down else 3.5) * k
	var area := Rect2(Vector2(0.0, 2.5 * k if down else 0.0), Vector2(size.x, size.y - (2.5 * k if down else 0.0)))
	var bend := minf(area.size.y * 0.5, 15.0 * k)
	var rim := fill.darkened(0.42)
	_LOOK.ART.blob(self, area, bend, rim, rim)
	var face := Rect2(area.position + Vector2.ONE * 2.0 * k, area.size - Vector2(4.0 * k, 2.0 * k + lip))
	_LOOK.ART.blob(self, face, bend - 2.0 * k, fill.lightened(0.28), fill)
	var shine := Color(1.0, 1.0, 1.0, 0.0 if disabled else 0.4)
	_LOOK.ART.blob(self, Rect2(face.position + Vector2(bend * 0.45, 1.5 * k), Vector2(face.size.x - bend * 0.9, face.size.y * 0.28)), face.size.y * 0.14, shine, Color(shine, shine.a * 0.3))
	var ink := Color(1.0, 1.0, 1.0, 0.6 if disabled else 1.0)
	var middle := face.get_center()
	if words == "":
		_LOOK.icon(self, kind, middle, minf(face.size.x, face.size.y) * 0.32, ink)
		return
	var left := 0.0
	if kind != "":
		var r := minf(face.size.y * 0.32, 11.0 * k)
		_LOOK.icon(self, kind, Vector2(face.position.x + r + 8.0 * k, middle.y), r, ink)
		left = r * 2.0 + 10.0 * k
	_LOOK.ART.write(self, words, middle + Vector2(left * 0.5, 0.0), int(letters * k), face.size.x - left - 12.0 * k, ink, Color(rim.darkened(0.45), ink.a), int(4.0 * k))
