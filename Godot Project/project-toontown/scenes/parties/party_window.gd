extends CanvasLayer

## The balloon frame around the party planner and the party finder. The frame's picture is the
## original's. Everything inside it is drawn, so it stays sharp at any size. Places inside are
## in steps, and `k` is how many pixels a step is.

signal closed()

const LOOK := preload("res://scenes/friends/friend_art.gd")
const ART := LOOK.ART
const BUTTON := preload("res://scenes/friends/friend_button.gd")
const SHOP := preload("res://scenes/parties/party_shop.gd")
const BOOK := preload("res://scenes/parties/party_book.gd")
const BEANS := preload("res://scenes/toons/jellybeans.gd")
const _FRAME := preload("res://assets/parties/planner/node__partyCreatorGUI_grp__background__background.png")
## The room inside the frame.
const WIDE := 596.0
const TALL := 330.0
const INK := LOOK.INK
const PAPER := Color(1.0, 0.99, 0.94)
## The whole picture, how much wider it is made, and where the room in it starts.
const _PICTURE := 685.7
const _WIDER := 190.0
const _ROOM := Vector2(136.0, 233.0)
const _MIDDLE := 438.0
## What has to fit in the window.
const _NEEDS := Vector2(850.0, 545.0)
const _EMBLEMS: Array[String] = ["d3", "", "", "", "d13", "d17", "d25"]

var k := 1.0
var room := Control.new()
var title := ""
var _dim := ColorRect.new()
var _frame := Control.new()
var _close: Button
var _seen := Vector2.ZERO


func _ready() -> void:
	layer = 30
	_dim.color = Color(0.0, 0.0, 0.0, 0.35)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	add_child(_frame)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.draw.connect(paint)
	_frame.add_child(room)
	_close = BUTTON.make(_frame, "no", "", LOOK.RED, shut, "Close")
	build()
	_fit()


## Overridden: makes the buttons, puts them in their places, and draws the rest.
func build() -> void:
	pass


func seat() -> void:
	pass


func paint() -> void:
	pass


func shut() -> void:
	closed.emit()
	queue_free()


func _process(_delta: float) -> void:
	if get_viewport().get_visible_rect().size != _seen:
		_fit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		shut()


func _fit() -> void:
	_seen = get_viewport().get_visible_rect().size
	k = maxf(minf(_seen.x / _NEEDS.x, _seen.y / _NEEDS.y), 0.3)
	_frame.size = Vector2(_PICTURE + _WIDER, _PICTURE) * k
	# The picture has more empty room above it than below.
	_frame.position = (_seen - _frame.size) * 0.5 + Vector2(0.0, -8.0) * k
	room.position = _ROOM * k
	room.size = Vector2(WIDE, TALL) * k
	_close.call("seat", _PICTURE + _WIDER - 88.0, 140.0, 34.0, 34.0, k)
	seat()
	redraw()


func redraw() -> void:
	_frame.queue_redraw()
	room.queue_redraw()


func rename(words: String) -> void:
	title = words
	_frame.queue_redraw()


## The balloons at the two ends keep their shape. Only the ribbon between them is wider.
func _draw_frame() -> void:
	var shape := _FRAME.get_size()
	var cut := 0.44
	var gap := 0.02
	var high := _PICTURE * k
	_frame.draw_texture_rect_region(_FRAME, Rect2(0.0, 0.0, _PICTURE * cut * k, high), Rect2(0.0, 0.0, shape.x * cut, shape.y))
	_frame.draw_texture_rect_region(_FRAME, Rect2(_PICTURE * cut * k, 0.0, (_PICTURE * gap + _WIDER) * k, high), Rect2(shape.x * cut, 0.0, shape.x * gap, shape.y))
	_frame.draw_texture_rect_region(_FRAME, Rect2((_PICTURE * (cut + gap) + _WIDER) * k, 0.0, _PICTURE * (1.0 - cut - gap) * k, high), Rect2(shape.x * (cut + gap), 0.0, shape.x * (1.0 - cut - gap), shape.y))
	ART.write(_frame, title, Vector2(_MIDDLE, 194.0) * k, int(27.0 * k), 400.0 * k, Color(0.5, 0.16, 0.06), Color(1.0, 0.97, 0.8), int(5.0 * k))


# ---- Drawing ------------------------------------------------------------------------------


func card(on: CanvasItem, x: float, y: float, wide: float, high: float, tint: Color, bend := 14.0) -> void:
	ART.shape(on, Rect2(Vector2(x, y) * k, Vector2(wide, high) * k), bend * k, Color.WHITE, PAPER.lerp(tint, 0.14), tint, 2.6 * k)


func say(on: CanvasItem, words: String, x: float, y: float, px: float, wide: float, side := 0.5, ink := INK) -> void:
	ART.fit(on, words, Vector2(x, y) * k, int(px * k), wide * k, ink, side)


## Words on as many lines as they need.
func prose(on: CanvasItem, words: String, x: float, y: float, px: float, wide: float, most: int, side := HORIZONTAL_ALIGNMENT_CENTER, ink := INK) -> void:
	on.draw_multiline_string(ToonGui.font(), Vector2(x, y + px * 0.85) * k, words, side, wide * k, int(px * k), most, ink)


func picture(on: CanvasItem, drawn: Texture2D, hub: Vector2, side: float, tone := Color.WHITE) -> void:
	if drawn == null:
		return
	var shape := drawn.get_size()
	var fit := shape * (side / maxf(maxf(shape.x, shape.y), 1.0))
	on.draw_texture_rect(drawn, Rect2((hub - fit * 0.5) * k, fit * k), false, tone)


## A round medal in the theme's color with its own picture.
func emblem(on: CanvasItem, theme: String, hub: Vector2, r: float) -> void:
	ART.medal(on, hub * k, r * k, SHOP.tint(theme), null, 0.0)
	var index := maxi(SHOP.THEMES.find(theme), 0)
	match theme:
		"Star":
			picture(on, preload("res://scenes/shticker/toon_form.gd").icon("play"), hub, r * 1.25)
		"Flower":
			picture(on, preload("res://assets/gui/quests/icons/flower.png"), hub, r * 1.35)
		"Racing":
			picture(on, preload("res://assets/gui/quests/icons/kart.png"), hub, r * 1.35)
		"Victory":
			picture(on, preload("res://scenes/shticker/toon_form.gd").icon("trophy"), hub, r * 1.2)
		_:
			picture(on, SHOP.picture("d", _EMBLEMS[index].trim_prefix("d").to_int()), hub, r * 1.4)


## The pictures of what is at a party, in a row.
func sights(on: CanvasItem, layout: String, x: float, y: float, side: float, wide: float) -> void:
	var found := SHOP.highlights(layout)
	if found.is_empty():
		found = [SHOP.row("a", SHOP.CLOCK)]
	var step := minf(side + 6.0, (wide - side) / maxf(found.size() - 1.0, 1.0))
	for index: int in found.size():
		var hub := Vector2(x + side * 0.5 + index * step, y + side * 0.5)
		on.draw_circle(hub * k, side * 0.5 * k, Color(0.68, 0.87, 0.55), true, -1.0, true)
		picture(on, SHOP.picture("a", int(found[index]["id"])), hub, side * 0.92)


static func day_words(unix: float) -> String:
	var date := BOOK.local(unix)
	return "%s, %s %d" % [["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][int(date["weekday"])],
		["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(date["month"]) - 1], int(date["day"])]


static func time_words(unix: float) -> String:
	var date := BOOK.local(unix)
	var hour := int(date["hour"])
	return "%d:%02d %s" % [12 if hour % 12 == 0 else hour % 12, int(date["minute"]), "am" if hour < 12 else "pm"]


static func whose(called: String) -> String:
	return called + ("'" if called.to_lower().ends_with("s") else "'s")


func dress_bar(bar: VScrollBar, tint: Color) -> void:
	bar.custom_minimum_size = Vector2(9.0 * k, 0.0)
	for part: String in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(tint, 0.2) if part == "scroll" else (tint if part == "grabber" else tint.lightened(0.25))
		box.set_corner_radius_all(int(4.0 * k))
		box.content_margin_left = 4.5 * k
		box.content_margin_right = 4.5 * k
		bar.add_theme_stylebox_override(part, box)
