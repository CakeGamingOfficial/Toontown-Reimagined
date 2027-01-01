extends Control

## A Cog's battle card: a riveted steel plate over its department's pinstripes, its head
## in a gear, a stamped level plate, a health light in the gear and a health gauge. A
## little lit-up ticker slides out underneath when something is going on.

const _EFFECTS := preload("res://scenes/battle/cog_effects.gd")
const _COLORS := preload("res://scenes/gui/color_help.gd")
const _ICONS: Dictionary = {
	"c": preload("res://assets/gui/cogs/CorpIcon.png"),
	"l": preload("res://assets/gui/cogs/LegalIcon.png"),
	"m": preload("res://assets/gui/cogs/MoneyIcon.png"),
	"s": preload("res://assets/gui/cogs/SalesIcon.png"),
	"p": preload("res://assets/gui/cogs/ProtoIcon.png"),
}
const _CLOTH: Dictionary = {
	"c": Color(0.36, 0.2, 0.15),
	"l": Color(0.16, 0.22, 0.38),
	"m": Color(0.13, 0.33, 0.25),
	"s": Color(0.4, 0.14, 0.25),
	"p": Color(0.2, 0.25, 0.32),
}
const _PLATE := Vector2(172.0, 88.0)
const _TICKER := 21.0
## The strip with the Cog's name sticks out this far above the plate.
const NAME_STRIP := 21.0
const _INK := Color(0.09, 0.09, 0.12)
const _STEEL := Color(0.6, 0.63, 0.68)
const _GOLD := Color(1.0, 0.8, 0.16)
const _HUB := Vector2(41.0, 44.0)
const _GEAR := 32.0
const _BULB := Vector2(64.0, 68.0)
## Everything written sits in this column, right of the gear.
const _LEFT := 78.0
const _ROOM := 84.0
const _TICK_SECONDS := 1.3
## The plate is painted into a picture, this much bigger than it is shown so it stays sharp.
const _SHARP := 2.0
## What sticks out around the plate: the name above, the gold edge, and the ticker below.
const _ROUND := Rect2(-6.0, -NAME_STRIP - 5.0, _PLATE.x + 12.0, _PLATE.y + NAME_STRIP + _TICKER + 12.0)

var _dept := "c"
var _title := ""
var _name := ""
var _health := ""
var _ratio := 1.0
var _light := Color.GREEN
var _numbers := true
var _aimed := false
var _words: Array[Array] = []
## What the card showed when it was last drawn.
var _drawn: Array = []
var _paper: SubViewport
var _pen: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = _PLATE
	pivot_offset = size * 0.5
	# A plate is over a hundred little shapes. Painted once, it is one picture on every frame.
	_paper = SubViewport.new()
	_paper.name = "Paper"
	_paper.transparent_bg = true
	_paper.disable_3d = true
	_paper.gui_disable_input = true
	_paper.size = Vector2i(_ROUND.size * _SHARP)
	_paper.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_paper)
	_pen = Control.new()
	_pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen.scale = Vector2.ONE * _SHARP
	_pen.position = -_ROUND.position * _SHARP
	_pen.draw.connect(_draw_plate)
	_paper.add_child(_pen)
	var plate := TextureRect.new()
	plate.name = "Plate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.position = _ROUND.position
	plate.size = _ROUND.size
	plate.texture = _paper.get_texture()
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# What is painted on nothing already has its see-through edges worked in.
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	plate.material = blend
	add_child(plate)
	var face := TextureRect.new()
	face.name = "Face"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size = Vector2.ONE * 42.0
	face.position = _HUB - face.size * 0.5
	add_child(face)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The bulb sits over the head, so it is drawn by a child of its own.
	var bulb := Control.new()
	bulb.name = "Bulb"
	bulb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bulb.draw.connect(_draw_bulb.bind(bulb))
	add_child(bulb)
	add_child(_EFFECTS.new())


## Words is a list of [text, color] for the ticker. It shows them in turn.
func show_cog(dept: String, title: String, hp: int, maximum: int, light: Color, numbers: bool, aimed: bool, words: Array[Array], cog_name := "", unseen := false) -> void:
	_dept = dept if _ICONS.has(dept) else "c"
	_title = title
	_name = cog_name
	_health = "???" if unseen else "%d/%d" % [hp, maximum]
	_ratio = 0.0 if unseen else clampf(float(hp) / float(maxi(maximum, 1)), 0.0, 1.0)
	_light = light
	_numbers = numbers
	_aimed = aimed
	_words = words
	size = _PLATE + Vector2(0.0, 0.0 if words.is_empty() else _TICKER)
	pivot_offset = size * 0.5
	scale = Vector2.ONE * (1.1 if aimed else 1.0)
	z_index = 1 if aimed else 0
	# Drawing it is slow, and this is asked on every frame. The ticker turns to its next word by itself.
	var turn := int(Time.get_ticks_msec() / (_TICK_SECONDS * 1000.0)) % words.size() if words.size() > 1 else 0
	var now: Array = [_dept, _title, _name, _health, _ratio, _light, _numbers, _aimed, _words, turn]
	if now == _drawn:
		return
	_drawn = now
	_pen.queue_redraw()
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	(get_node("Bulb") as Control).queue_redraw()


func _draw_plate() -> void:
	if not _words.is_empty():
		_draw_ticker()
	if _name != "":
		_draw_name()
	var whole := Rect2(Vector2.ZERO, _PLATE)
	# The aimed Cog's plate has a gold edge.
	_pen.draw_colored_polygon(_cut(whole.grow(4.0 if _aimed else 2.0), 13.0), _GOLD if _aimed else _INK)
	if _aimed:
		_pen.draw_colored_polygon(_cut(whole.grow(1.0), 12.0), _INK)
	_pen.draw_polygon(_cut(whole, 11.0), _shine(_cut(whole, 11.0), _STEEL.lightened(0.35), _STEEL.darkened(0.3)))
	var inside := whole.grow(-7.0)
	_pen.draw_colored_polygon(_cut(inside.grow(1.5), 7.0), _INK)
	var cloth: Color = _CLOTH[_dept]
	_pen.draw_polygon(_cut(inside, 6.0), _shine(_cut(inside, 6.0), cloth.lightened(0.08), cloth.darkened(0.35)))
	var stripe := inside.position.x + 7.0
	while stripe < inside.end.x - 3.0:
		_pen.draw_line(Vector2(stripe, inside.position.y + 5.0), Vector2(stripe, inside.end.y - 5.0), Color(1.0, 1.0, 1.0, 0.09), 1.0)
		stripe += 7.0
	for corner: Vector2 in [Vector2(9, 9), Vector2(_PLATE.x - 9, 9), Vector2(9, _PLATE.y - 9), _PLATE - Vector2(9, 9)]:
		_rivet(corner)
	_draw_gear()
	_draw_words()


func _draw_words() -> void:
	var plate := Rect2(_LEFT - 2.0, 12.0 if _numbers else 18.0, _ROOM + 4.0, 21.0)
	_pen.draw_rect(plate.grow(1.5), _INK)
	_pen.draw_polygon(_box(plate), _shine(_box(plate), Color(0.95, 0.95, 0.97), Color(0.68, 0.7, 0.75)))
	# The level that is stamped into the plate has a light lower edge.
	var px := _fit(_title, 16, _ROOM)
	_centered(_title, plate.get_center() + Vector2(0.0, 1.0), px, Color(1.0, 1.0, 1.0, 0.7))
	_centered(_title, plate.get_center(), px, _INK)
	if not _numbers:
		var emblem: Texture2D = _ICONS[_dept]
		_pen.draw_texture_rect(emblem, Rect2(plate.get_center().x - 14.0, 46.0, 28.0, 28.0), false)
		return
	var spot := Vector2(plate.get_center().x, 48.0)
	var size_hp := _fit(_health, 25, _ROOM)
	_centered(_health, spot, size_hp, Color.WHITE, 6)
	var gauge := Rect2(_LEFT, 63.0, _ROOM, 11.0)
	_pen.draw_rect(gauge.grow(2.5), _STEEL.lightened(0.2))
	_pen.draw_rect(gauge.grow(1.0), _INK)
	var full := Rect2(gauge.position, Vector2(gauge.size.x * _ratio, gauge.size.y))
	if full.size.x > 0.5:
		_pen.draw_polygon(_box(full), _shine(_box(full), _light.lightened(0.35), _light.darkened(0.25)))
	for notch: int in range(1, 6):
		var x := gauge.position.x + gauge.size.x * notch / 6.0
		_pen.draw_line(Vector2(x, gauge.position.y), Vector2(x, gauge.end.y), Color(_INK, 0.55), 1.5)


func _draw_gear() -> void:
	for ring: Array in [[2.0, _INK], [0.0, _STEEL.lightened(0.12)]]:
		var grow: float = ring[0]
		var color: Color = ring[1]
		_pen.draw_circle(_HUB, _GEAR - 5.0 + grow, color, true, -1.0, true)
		for tooth: int in 10:
			var way := Vector2.UP.rotated((tooth + 0.5) * TAU / 10.0)
			var side := way.orthogonal()
			var root := _HUB + way * (_GEAR - 8.0)
			var tip := _HUB + way * (_GEAR + grow)
			_pen.draw_colored_polygon(PackedVector2Array([root - side * (6.0 + grow), tip - side * (4.0 + grow), tip + side * (4.0 + grow), root + side * (6.0 + grow)]), color)
	_pen.draw_circle(_HUB, _GEAR - 6.5, _INK, true, -1.0, true)
	_pen.draw_circle(_HUB, _GEAR - 8.0, Color(0.86, 0.88, 0.92), true, -1.0, true)


func _draw_bulb(bulb: Control) -> void:
	bulb.draw_circle(_BULB, 11.5, _INK, true, -1.0, true)
	bulb.draw_circle(_BULB, 10.0, _STEEL.lightened(0.3), true, -1.0, true)
	bulb.draw_circle(_BULB, 7.8, _light.darkened(0.45), true, -1.0, true)
	bulb.draw_circle(_BULB, 6.8, _light, true, -1.0, true)
	bulb.draw_circle(_BULB - Vector2(2.0, 2.4), 2.4, Color(1.0, 1.0, 1.0, 0.75), true, -1.0, true)
	# The dark one says nothing, and neither does its symbol.
	if _light.s > 0.5:
		_COLORS.draw_mark(bulb, _COLORS.health_mark(0 if _ratio > 0.5 else 1 if _ratio > 0.25 else 3), _BULB, 17)


func _draw_name() -> void:
	var strip := Rect2(10.0, -NAME_STRIP, _PLATE.x - 20.0, NAME_STRIP + 8.0)
	_pen.draw_colored_polygon(_cut(strip.grow(2.0), 7.0), _GOLD if _aimed else _INK)
	_pen.draw_polygon(_cut(strip, 6.0), _shine(_cut(strip, 6.0), Color(0.95, 0.95, 0.97), Color(0.68, 0.7, 0.75)))
	_centered(_name, Vector2(strip.get_center().x, -NAME_STRIP * 0.5 + 0.5), _fit(_name, 16, strip.size.x - 14.0), _INK)


func _draw_ticker() -> void:
	var strip := Rect2(16.0, _PLATE.y - 4.0, _PLATE.x - 32.0, _TICKER + 3.0)
	_pen.draw_colored_polygon(_cut(strip.grow(2.0), 6.0), _INK)
	_pen.draw_colored_polygon(_cut(strip, 5.0), _STEEL)
	_pen.draw_rect(Rect2(strip.position + Vector2(5.0, 5.0), strip.size - Vector2(10.0, 8.5)), Color(0.05, 0.06, 0.05))
	var word: Array = _words[int(Time.get_ticks_msec() / (_TICK_SECONDS * 1000.0)) % _words.size()]
	var color: Color = word[1]
	_centered(String(word[0]), strip.position + Vector2(strip.size.x * 0.5, 12.8), _fit(String(word[0]), 14, strip.size.x - 14.0), color.lightened(0.3))


func _rivet(at: Vector2) -> void:
	_pen.draw_circle(at, 3.6, _INK, true, -1.0, true)
	_pen.draw_circle(at, 2.7, _STEEL.lightened(0.25), true, -1.0, true)
	_pen.draw_circle(at - Vector2(0.7, 0.8), 1.1, Color.WHITE, true, -1.0, true)


func _fit(text: String, px: int, room: float) -> int:
	while px > 10 and ToonGui.suit_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	return px


func _centered(text: String, middle: Vector2, px: int, color: Color, edge := 0) -> void:
	var font := ToonGui.suit_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := middle + Vector2(-wide * 0.5, (font.get_ascent(px) - font.get_descent(px)) * 0.5)
	if edge > 0:
		_pen.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, _INK)
	_pen.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _box(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])


## A box with its corners cut off.
func _cut(area: Rect2, by: float) -> PackedVector2Array:
	var a := area.position
	var b := area.end
	return PackedVector2Array([Vector2(a.x + by, a.y), Vector2(b.x - by, a.y), Vector2(b.x, a.y + by), Vector2(b.x, b.y - by), Vector2(b.x - by, b.y), Vector2(a.x + by, b.y), Vector2(a.x, b.y - by), Vector2(a.x, a.y + by)])


## Lighter at the top, like metal under a lamp.
func _shine(shape: PackedVector2Array, top: Color, bottom: Color) -> PackedColorArray:
	var high := INF
	var low := -INF
	for point: Vector2 in shape:
		high = minf(high, point.y)
		low = maxf(low, point.y)
	var colors := PackedColorArray()
	for point: Vector2 in shape:
		colors.append(top.lerp(bottom, (point.y - high) / maxf(low - high, 0.01)))
	return colors
