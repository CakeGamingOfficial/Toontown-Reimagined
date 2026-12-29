extends Control

## A question or a bit of news from the Speedway, on a card in the middle of the screen.
## Nothing behind it can be clicked while it is up.

const _G := preload("res://scenes/gui/game_art.gd")
const _BRIGHT := preload("res://scenes/gui/bright_card.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")

var _title := ""
var _words := ""
var _tint := Color.WHITE
var _yes: _FORM.Push
var _no: _FORM.Push
var _on_yes := Callable()
var _on_no := Callable()
var _age := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_yes = _FORM.Push.new("Yes", _G.LOOK.GREEN)
	_yes.pressed.connect(func() -> void: _answer(_on_yes))
	_no = _FORM.Push.new("No", _G.LOOK.RED)
	_no.pressed.connect(func() -> void: _answer(_on_no))
	for button: _FORM.Push in [_yes, _no]:
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(button)


func ask(title: String, words: String, tint: Color, yes: Callable, no: Callable) -> void:
	_open(title, words, tint, no)
	_on_yes = yes
	_yes.visible = true
	_no.say("No")
	_no.recolor(_G.LOOK.RED)


func tell(title: String, words: String, tint: Color, done: Callable) -> void:
	_open(title, words, tint, done)
	_yes.visible = false
	_no.say("OK")
	_no.recolor(_G.LOOK.GREEN)


func _open(title: String, words: String, tint: Color, no: Callable) -> void:
	_title = title
	_words = words
	_tint = tint
	_on_no = no
	_age = 0.0
	visible = true


func _answer(what: Callable) -> void:
	visible = false
	if what.is_valid():
		what.call()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	var k := _G.step(self)
	var foot := size.y * 0.5 + 62.0 * k
	var middle := size.x * 0.5
	if _yes.visible:
		_yes.put(Rect2(middle - 148.0 * k, foot, 136.0 * k, 46.0 * k), int(24.0 * k))
		_no.put(Rect2(middle + 12.0 * k, foot, 136.0 * k, 46.0 * k), int(24.0 * k))
	else:
		_no.put(Rect2(middle - 68.0 * k, foot, 136.0 * k, 46.0 * k), int(24.0 * k))
	queue_redraw()


func _draw() -> void:
	var k := _G.step(self)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.45 * clampf(_age / 0.15, 0.0, 1.0)))
	var box := Rect2(size * 0.5 - Vector2(250.0, 130.0) * k, Vector2(500.0, 262.0) * k)
	_BRIGHT.frame(self, box, _title, _tint, k)
	_BRIGHT.wrap(self, _words, Rect2(box.position + Vector2(34.0, 68.0) * k, Vector2(432.0, 112.0) * k), int(26.0 * k), _G.ART.INK)
