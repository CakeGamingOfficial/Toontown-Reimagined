extends Control

## The card for the doodle that was clicked. It shows how the doodle feels and what it
## needs, with everything there is to do with it. A visitor only gets the first three.

signal asked(what: String)

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _PORTRAIT := preload("res://scenes/pets/doodle_portrait.gd")
const _MOODS := preload("res://scenes/pets/doodle_moods.gd")
const _LIFE := preload("res://scenes/pets/doodle_traits.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _WIDE := 268.0
const _HEAD := 148.0
const _ROW := 40.0
## What it needs, the mood that empties each bar, and its color.
const _NEEDS: Array[Array] = [
	["Tummy", "hunger", _LOOK.ORANGE], ["Fun", "boredom", _LOOK.PINK],
	["Rest", "fatigue", _LOOK.BLUE], ["Company", "loneliness", _LOOK.GREEN],
]

var pet: Node3D
var _guest := false
var _portrait: _PORTRAIT
var _close: Button
var _buttons: Dictionary[String, Button] = {}
var _mood := "neutral"
var _face: Texture2D
var _shown: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _traits: PackedStringArray = []
var _laid := Vector2.ZERO
var _spots := -1
var _k := 1.0
var _wait := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_guest = bool(pet.get("remote"))
	_portrait = _PORTRAIT.new()
	add_child(_portrait)
	_portrait.show_pet(pet.call("looks"))
	_close = _BUTTON.make(self, "no", "", _LOOK.RED, asked.emit.bind("close"), "Close")
	_add("feed", "Feed", _LOOK.ORANGE, "Costs 1 jellybean.")
	_add("scratch", "Scratch", _LOOK.PINK, "Doodles love this!")
	_add("call", "Call", _LOOK.BLUE, "Tells it to come over.")
	if not _guest:
		_add("tricks", "Tricks", _LOOK.GREEN, "Train a trick, or ask for one.")
		if bool(pet.get("roaming")):
			_add("home", "Send Home", _LOOK.PURPLE, "It goes back to your estate. Say \"%s\" to call it back." % pet.call("come_word"))
		_traits = _LIFE.lines_of(pet.call("trait_rows")).slice(0, 3)
		for need: int in _NEEDS.size():
			_shown[need] = _need(need)
	_look()
	_layout()


func _add(what: String, said: String, tint: Color, tip: String) -> void:
	_buttons[what] = _BUTTON.make(self, "", said, tint, asked.emit.bind(what), tip)
	_buttons[what].name = said


func _need(at: int) -> float:
	var moods: Dictionary = pet.call("mood_row")
	return 1.0 - clampf(float(moods.get(_NEEDS[at][1], 0.0)), 0.0, 1.0)


func _look() -> void:
	var now := String(pet.call("feeling"))
	if now != _mood or _face == null:
		_mood = now
		_face = _MOODS.picture(now)
	var broke := _BEANS.pouch() + _BEANS.bank() + _BEANS.vault() <= 0
	var busy := bool(pet.call("busy"))
	_buttons["feed"].call("change", "", "No Beans" if broke else "Feed", _LOOK.ORANGE, broke or busy)
	_buttons["scratch"].disabled = busy
	_buttons["call"].disabled = busy
	for what: String in _buttons:
		_buttons[what].queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(pet):
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_look()
	if not _guest:
		for need: int in _NEEDS.size():
			_shown[need] = lerpf(_shown[need], _need(need), 1.0 - exp(-4.0 * delta))
	if get_viewport().get_visible_rect().size != _laid or _spots != _UI.spots_changed:
		_layout()
	queue_redraw()


func _bars_end() -> float:
	return _HEAD if _guest else _HEAD + 54.0 + (22.0 if not _traits.is_empty() else 0.0)


func _tall() -> float:
	return _bars_end() + _ROW * (1.0 if _guest else 2.0) + 12.0


func _layout() -> void:
	_laid = get_viewport().get_visible_rect().size
	_spots = _UI.spots_changed
	_k = _LOOK.step(_laid, _tall() + 30.0)
	size = Vector2(_WIDE, _tall()) * _k
	position = _UI.moved("toon_card", Vector2(_laid.x - size.x - 14.0 * _k, 26.0 * _k), size, _laid)
	_close.call("seat", _WIDE - 27.0, -16.0, 34.0, 34.0, _k)
	_portrait.position = Vector2(10.0, 28.0) * _k
	_portrait.size = Vector2.ONE * 112.0 * _k
	var y := _bars_end()
	var third := (_WIDE - 36.0) / 3.0
	var at := 0
	for what: String in ["feed", "scratch", "call"]:
		_buttons[what].set("letters", 15.0)
		_buttons[what].call("seat", 12.0 + at * (third + 6.0), y, third, _ROW - 5.0, _k)
		at += 1
	if not _guest:
		var pair := ["tricks", "home"] if _buttons.has("home") else ["tricks"]
		var half := (_WIDE - 24.0 - 6.0 * (pair.size() - 1)) / pair.size()
		for place: int in pair.size():
			_buttons[pair[place]].call("seat", 12.0 + place * (half + 6.0), y + _ROW, half, _ROW - 5.0, _k)


func _draw() -> void:
	if _laid == Vector2.ZERO:
		return
	_LOOK.ART.card(self, Rect2(Vector2.ZERO, size), 22.0 * _k, _LOOK.GREEN, 5.0 * _k)
	_LOOK.ART.medal(self, Vector2(66.0, 84.0) * _k, 54.0 * _k, _LOOK.GREEN.lightened(0.6), null, 0.0)
	_LOOK.banner(self, String(pet.call("pet_title")), Rect2(Vector2(10.0, -16.0) * _k, Vector2(_WIDE - 42.0, 38.0) * _k), _LOOK.GREEN, _k)
	var middle := 190.0
	# A thought bubble with how it feels in it.
	for puff: Vector3 in [Vector3(-52.0, 88.0, 4.5), Vector3(-43.0, 78.0, 7.0), Vector3(0.0, 66.0, 36.0)]:
		draw_circle(Vector2(middle + puff.x, puff.y) * _k, (puff.z + 2.0) * _k, Color(_LOOK.INK, 0.35), true, -1.0, true)
		draw_circle(Vector2(middle + puff.x, puff.y) * _k, puff.z * _k, Color.WHITE, true, -1.0, true)
	draw_texture_rect(_face, Rect2(Vector2(middle - 25.0, 41.0) * _k, Vector2.ONE * 50.0 * _k), false)
	_LOOK.ART.write(self, "I feel", Vector2(middle, 114.0) * _k, int(13.0 * _k), 130.0 * _k, Color(_LOOK.INK, 0.75))
	_LOOK.ART.write(self, _MOODS.words(_mood) + "!", Vector2(middle, 131.0) * _k, int(19.0 * _k), 134.0 * _k, _LOOK.INK)
	if _guest:
		return
	for need: int in _NEEDS.size():
		var left := 14.0 + (need % 2) * 124.0
		var y := _HEAD + 8.0 + floorf(need / 2.0) * 23.0
		_LOOK.ART.write(self, String(_NEEDS[need][0]), Vector2(left, y) * _k, int(12.0 * _k), 54.0 * _k, _LOOK.INK, Color.TRANSPARENT, 0, 0.0)
		_LOOK.ART.bar(self, Rect2(Vector2(left + 54.0, y - 4.5) * _k, Vector2(60.0, 9.0) * _k), _shown[need], 0.0, _NEEDS[need][2])
	if not _traits.is_empty():
		_LOOK.ART.fit(self, ", ".join(_traits), Vector2(_WIDE * 0.5, _HEAD + 58.0) * _k, int(12.0 * _k), (_WIDE - 26.0) * _k, Color(_LOOK.INK, 0.8))
