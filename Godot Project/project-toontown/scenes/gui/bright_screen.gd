extends CanvasLayer

## A bright card over everything else on the screen, such as the bank or the mailbox. Each
## screen says how big its card is, seats its own pieces, and draws the rest. Sizes are for
## a window 720 pixels tall.

const SHEET := preload("res://scenes/gui/bright_card.gd")
const LOOK := preload("res://scenes/friends/friend_art.gd")
const BUTTON := preload("res://scenes/friends/friend_button.gd")

var wide := 640.0
var tall := 480.0
var dim := 0.35
var k := 1.0
var card: Control


func _init() -> void:
	layer = 101  # Over the chat box and the frame rate panel.


func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	card = Control.new()
	card.name = "Card"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.draw.connect(_paint)
	add_child(card)
	_build()
	get_viewport().size_changed.connect(fit)
	fit()


func fit() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	k = minf(LOOK.step(view, tall + 12.0), view.x * 0.98 / wide)
	card.size = Vector2(wide, tall) * k
	card.position = _home(view)
	_seat()
	card.queue_redraw()


## In the middle of the window.
func _home(view: Vector2) -> Vector2:
	return (view - card.size) * 0.5


func _build() -> void:
	pass


func _seat() -> void:
	pass


func _paint() -> void:
	pass


## What the Escape key does.
func _escape() -> void:
	pass


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode != KEY_ESCAPE and key.physical_keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	_escape()


## Cards are drawn in steps. This turns steps into pixels.
func box(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(Vector2(x, y) * k, Vector2(w, h) * k)


func put(words: String, x: float, y: float, px: float, room: float, ink := SHEET.RIM, side := 0.5) -> void:
	LOOK.ART.write(card, words, Vector2(x, y) * k, int(px * k), room * k, ink, Color(1, 1, 1, 0), 0, side)
