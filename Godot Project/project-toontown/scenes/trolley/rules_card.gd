extends Control

## The card that explains a trolley game before it starts: the name, how to play, the clock,
## who is ready, and the Play and Skip buttons.

signal play
signal skip

const _G := preload("res://scenes/gui/game_art.gd")
const _CLOCK := preload("res://scenes/gui/game_clock.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _BRIGHT := preload("res://scenes/gui/bright_card.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _ART := _G.ART
const _WIDE := 900.0
const _TALL := 246.0
const _TIME := 16.0

var title := ""
var words := ""
var left := _TIME
## One row per toon aboard: peer, name, style, accessories, ready and skip.
var riders: Array[Dictionary] = []

var _clock: Control
var _faces: Node
var _go: _FORM.Push
var _no: _FORM.Push
var _age := 0.0
var _asked := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_faces = _FACES.new()
	add_child(_faces)
	_clock = _CLOCK.new()
	add_child(_clock)
	_go = _FORM.Push.new("Play!", _G.LOOK.GREEN)
	_go.pressed.connect(func() -> void: play.emit())
	_no = _FORM.Push.new("Skip", _G.LOOK.RED)
	_no.pressed.connect(func() -> void: skip.emit())
	for button: _FORM.Push in [_go, _no]:
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(button)


## This toon is ready, and the others are still reading.
func wait_for_others() -> void:
	_asked = true
	_go.disabled = true
	_go.say("Ready!")


func skip_asked() -> void:
	_no.disabled = true


func skip_words(says: String) -> void:
	_no.say(says)


func _box(k: float) -> Rect2:
	var up := 1.0 - pow(1.0 - clampf(_age / 0.35, 0.0, 1.0), 3.0)
	return Rect2((size.x - _WIDE * k) * 0.5, lerpf(size.y, size.y - (_TALL + 14.0) * k, up), _WIDE * k, _TALL * k)


func _fit_step() -> float:
	return minf(_G.step(self), size.x * 0.98 / _WIDE)


func _process(delta: float) -> void:
	_age += delta
	var k := _fit_step()
	var box := _box(k)
	_clock.call("put", Vector2(box.end.x - 88.0 * k, box.position.y + 80.0 * k), 48.0 * k)
	_clock.call("show_time", left, _TIME)
	_go.put(Rect2(box.end.x - 156.0 * k, box.end.y - 106.0 * k, 136.0 * k, 48.0 * k), int(25.0 * k))
	_no.put(Rect2(box.end.x - 138.0 * k, box.end.y - 50.0 * k, 100.0 * k, 32.0 * k), int(17.0 * k))
	queue_redraw()


func _draw() -> void:
	var k := _fit_step()
	var box := _box(k)
	if size.y < 2.0:
		return
	_BRIGHT.frame(self, box, title, _G.LOOK.BLUE, k)
	var page := Rect2(box.position + Vector2(24.0, 66.0) * k, Vector2(690.0, 160.0) * k)
	if riders.size() > 1:
		page.size.y -= 40.0 * k
		_draw_riders(Vector2(page.position.x, page.end.y + 6.0 * k), page.size.x, k)
	_BRIGHT.wrap(self, words, page, int(26.0 * k), _ART.INK)
	if _asked and riders.size() > 1:
		_G.news(self, "Waiting for the other Toons...", Vector2(size.x * 0.5, box.position.y - 32.0 * k), _G.LOOK.BLUE, k)


## A little head for each toon, with a green check once they press Play.
func _draw_riders(at: Vector2, wide: float, k: float) -> void:
	var each := wide / float(riders.size())
	for index: int in riders.size():
		var rider := riders[index]
		var ready_now := bool(rider["ready"])
		var skips := bool(rider["skip"])
		var tint := _G.LOOK.GREEN if ready_now else (_G.LOOK.RED if skips else _G.LOOK.GREY)
		var slot := Rect2(at + Vector2(each * index, 0.0), Vector2(each - 8.0 * k, 34.0 * k))
		_ART.shape(self, slot, 17.0 * k, tint.lightened(0.8), tint.lightened(0.62), tint, 2.0 * k)
		var hub := slot.position + Vector2(17.0, 17.0) * k
		var face := _faces.call("face", int(rider["peer"]), rider["style"], rider["accessories"]) as Texture2D
		if face != null:
			draw_texture_rect(face, Rect2(hub - Vector2.ONE * 17.0 * k, Vector2.ONE * 34.0 * k), false)
		_ART.fit(self, String(rider["name"]), slot.position + Vector2(38.0, 17.0) * k, int(16.0 * k), slot.size.x - 64.0 * k, _ART.INK, 0.0)
		if ready_now or skips:
			_G.LOOK.icon(self, "yes" if ready_now else "no", slot.end - Vector2(17.0, 17.0) * k, 9.0 * k, tint.darkened(0.1))
