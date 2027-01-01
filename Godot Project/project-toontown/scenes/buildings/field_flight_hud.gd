extends CanvasLayer
## What the Lawbot Field Office's game shows on the screen. Nothing here is worked out again
## until its number or the window changes.

const _GAUGE := "res://assets/buildings/field_office/lawbot/fuel_gauge.png"
const _METER := "res://assets/buildings/field_office/lawbot/progress_meter.png"
const _MEMO_ART := "res://assets/buildings/field_office/field_memo_card_0.png"
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _HEADS: Dictionary = {
	"d": preload("res://assets/gui/tutorial/laff/doghead.png"),
	"c": preload("res://assets/gui/tutorial/laff/cathead.png"),
	"h": preload("res://assets/gui/tutorial/laff/horsehead.png"),
	"m": preload("res://assets/gui/tutorial/laff/mousehead.png"),
	"r": preload("res://assets/gui/tutorial/laff/bunnyhead.png"),
	"f": preload("res://assets/gui/tutorial/laff/duckhead.png"),
	"p": preload("res://assets/gui/tutorial/laff/monkeyhead.png"),
	"b": preload("res://assets/gui/tutorial/laff/bearhead.png"),
	"s": preload("res://assets/gui/tutorial/laff/pighead.png"),
	"w": preload("res://assets/gui/tutorial/laff/sheephead.png"),
	"g": preload("res://assets/gui/tutorial/laff/froghead.png"),
}
const _YELLOW := Color(1.0, 1.0, 0.0)
const _RED := Color(1.0, 0.25, 0.2)
const _BLADE_INK: Array[Color] = [Color(0.85, 0.1, 0.1), Color(0.85, 0.1, 0.1), Color(0.85, 0.6, 0.0), Color(0.1, 0.55, 0.15)]
const _CLEAR := Color(0.0, 0.0, 0.0, 0.0)
## The meter's own top and bottom, down its picture.
const _METER_TOP := 0.09
const _METER_END := 0.95
const _METER_TALL := 1.2

var _view := Vector2.ZERO
var _gauge: TextureRect
var _needle: ColorRect
var _blades: Label
var _meter: TextureRect
var _marks: Array[TextureRect] = []
var _clock_face: TextureRect
var _clock_num: Label
var _joke_card: TextureRect
var _joke_num: Label
var _message: Label
var _tape_back: ColorRect
var _tape_bar: ColorRect
var _seconds := -1
var _jokes := -1
var _blade_count := -1
var _text := ""
## How wide a message can be before it runs into the course meter.
var _room := 2.4
var _alarm := false
var _tape := 0.0


static func files() -> PackedStringArray:
	return PackedStringArray([_GAUGE, _METER, _MEMO_ART])


func _init() -> void:
	layer = 22
	visible = false


func build(party: int) -> void:
	_meter = _picture(load(_METER) as Texture2D)
	# The others go behind your own head.
	for _index in party:
		var mark := _picture(null)
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.visible = false
		_marks.push_front(mark)
	_gauge = _picture(load(_GAUGE) as Texture2D)
	_needle = _block(Color(0.08, 0.12, 0.28))
	_blades = _words()
	_clock_face = _picture(_CLOCK)
	_clock_num = _words()
	var sheet := load(_MEMO_ART) as Texture2D
	var card := AtlasTexture.new()
	if sheet != null:
		card.atlas = sheet
		card.region = Rect2(Vector2(0.508, 0.016) * sheet.get_size(), Vector2(0.359, 0.718) * sheet.get_size())
	_joke_card = _picture(card)
	_joke_num = _words()
	_joke_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_message = _words()
	_tape_back = _block(Color(0.1, 0.0, 0.0, 0.55))
	_tape_bar = _block(Color(0.9, 0.1, 0.12))
	_tape_back.visible = false
	_tape_bar.visible = false
	set_jokes(0)


func _picture(texture: Texture2D) -> TextureRect:
	var made := TextureRect.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_SCALE
	made.texture = texture
	add_child(made)
	return made


func _block(ink: Color) -> ColorRect:
	var made := ColorRect.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.color = ink
	add_child(made)
	return made


func _words() -> Label:
	var made := Label.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(made)
	return made


func _px(tall: float) -> int:
	return maxi(roundi(tall * _view.y * 0.5), 8)


## Lays everything out again when the window has changed.
func fit() -> void:
	var view := get_viewport().get_visible_rect().size
	if view == _view or view.y < 1.0 or _meter == null:
		return
	_view = view
	var edge := view.x / view.y
	var unit := view.y * 0.5
	ToonGui.place(_gauge, view, -edge + 0.28, -0.05, 0.36, 0.36)
	_needle.size = Vector2(0.018, 0.145) * unit
	_needle.pivot_offset = Vector2(_needle.size.x * 0.5, _needle.size.y)
	_needle.position = _gauge.position + _gauge.size * 0.5 - _needle.pivot_offset
	ToonGui.place(_meter, view, edge - 0.17, -0.32, 0.15, _METER_TALL)
	ToonGui.place(_clock_face, view, edge - 0.17, 0.5, 0.334, 0.328)
	ToonGui.place(_joke_card, view, -edge + 0.42, -0.875, 0.2, 0.2)
	ToonGui.place(_joke_num, view, -edge + 0.66, -0.875, 0.3, 0.14)
	ToonGui.style_label(_joke_num, _YELLOW, _px(0.11), Color(0.2, 0.2, 0.2), 3)
	_room = maxf(2.0 * (edge - 0.26), 0.5)
	ToonGui.place(_message, view, 0.0, -0.68, _room, 0.3)
	ToonGui.place(_tape_back, view, 0.0, -0.86, 0.72, 0.045)
	ToonGui.place(_tape_bar, view, 0.0, -0.86, 0.7, 0.03)
	for index in _marks.size():
		_marks[index].size = Vector2.ONE * (0.085 if index == 0 else 0.06) * unit
	var kept := _seconds
	_seconds = -1
	set_clock(float(kept))
	kept = _blade_count
	_blade_count = -1
	set_blades(kept)
	_ink_message()
	set_tape(_tape)


## Nobody needs the gauge on the far platform.
func show_gauge(shown: bool) -> void:
	if _gauge.visible != shown:
		_gauge.visible = shown
		_needle.visible = shown
		_blades.visible = shown


## `fuel` is 0 to 1.
func set_fuel(fuel: float) -> void:
	_needle.rotation = deg_to_rad(lerpf(-135.0, 135.0, clampf(fuel, 0.0, 1.0)))


func set_blades(count: int) -> void:
	if count == _blade_count or count < 0:
		return
	_blade_count = count
	_blades.text = str(count)
	ToonGui.style_label(_blades, _BLADE_INK[clampi(count, 0, 3)], _px(0.12), Color.WHITE, 6)
	ToonGui.place(_blades, _view, -_view.x / maxf(_view.y, 1.0) + 0.28, -0.05, 0.2, 0.2)


func set_clock(seconds: float) -> void:
	var shown := ceili(maxf(seconds, 0.0))
	if shown == _seconds:
		return
	_seconds = shown
	_clock_num.text = str(shown)
	var tall := 0.45 * (0.2 if shown > 99 else (0.27 if shown > 9 else 0.34))
	ToonGui.style_label(_clock_num, Color(1.0, 0.0, 0.0) if shown <= 5 else Color.BLACK, _px(tall), _CLEAR, 0)
	ToonGui.clock_number(_clock_num, _clock_face.get_rect())


func set_jokes(count: int) -> void:
	if count == _jokes:
		return
	_jokes = count
	_joke_num.text = str(count)
	_joke_card.visible = count > 0
	_joke_num.visible = count > 0


func say(text: String, alarm: bool) -> void:
	if text == _text and alarm == _alarm:
		return
	_text = text
	_alarm = alarm
	_message.text = text
	_message.visible = true
	_ink_message()


func _ink_message() -> void:
	var font := ToonGui.sign_font()
	var tall := _px(0.1 if _alarm else 0.09)
	# A long line gets smaller on a narrow window, so no word is cut off.
	var wide := font.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_CENTER, -1.0, tall).x
	var room := _room * _view.y * 0.5 - 4.0
	if wide > room and room > 0.0:
		tall = maxi(floori(float(tall) * room / wide), 8)
	ToonGui.style_label(_message, _RED if _alarm else _YELLOW, tall, _CLEAR, 0)
	_message.add_theme_font_override("font", font)
	_message.add_theme_color_override("font_shadow_color", Color(0.12, 0.12, 0.16))
	_message.add_theme_constant_override("shadow_offset_x", maxi(_px(0.0054) / 3, 2))
	_message.add_theme_constant_override("shadow_offset_y", maxi(_px(0.0054) / 3, 2))


## An eagle's warning blinks.
func blink(t: float) -> void:
	var shown := not _alarm or fposmod(t, 0.5) < 0.32
	if _message.visible != shown:
		_message.visible = shown


## 1 is a fresh wrapping and 0 is none.
func set_tape(part: float) -> void:
	var shown := part > 0.0
	if shown or _tape > 0.0:
		_tape_back.visible = shown
		_tape_bar.visible = shown
		_tape_bar.size.x = 0.7 * _view.y * 0.5 * part
	_tape = part


## Number 0 is you.
func dress_mark(index: int, actor: ToonActor) -> void:
	if index >= _marks.size() or actor == null:
		return
	var kind := actor.species()
	_marks[index].texture = _HEADS[kind if _HEADS.has(kind) else "d"] as Texture2D
	_marks[index].modulate = actor.head_color()


## `along` is 0 at the start and 1 at the end.
func set_mark(index: int, along: float, shown: bool) -> void:
	if index >= _marks.size():
		return
	var mark := _marks[index]
	if mark.visible != shown:
		mark.visible = shown
	if not shown:
		return
	var down := lerpf(_METER_END, _METER_TOP, clampf(along, 0.0, 1.0))
	mark.position = _meter.position + Vector2(_meter.size.x * 0.5, _meter.size.y * down) - mark.size * 0.5
