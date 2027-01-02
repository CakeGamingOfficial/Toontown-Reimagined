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
## Low, so that it takes little of the room that the Cogs under it need.
const PLATE := Vector2(222.0, 40.0)
## Everything written is right of this.
const _LEFT := 42.0
## The middle of the gear.
const _SEAT := Vector2(22.0, 20.0)
const _INK := Color(0.09, 0.09, 0.12)
const _STEEL := Color(0.6, 0.63, 0.68)
const _GOLD := Color(1.0, 0.8, 0.16)
const _HUB := Vector2(41.0, 44.0)
const _GEAR := 32.0
const _BULB := Vector2(64.0, 68.0)
const _TICK_SECONDS := 1.3
## The gauge of every Cog is green. That of a v2.0 is green and red, and that of a v3.0 green, red
## and blue, a part for every phase. The last one is on the left. The health light next to it still
## says how the phase it is in is doing.
const _PHASES: Array[Color] = [Color(0.15, 0.9, 0.22), Color(0.95, 0.17, 0.13), Color(0.16, 0.5, 1.0)]
## The last phase of a v3.0 has half the health, so its part is half as long.
const _LENGTHS := {2: [1.0, 1.0], 3: [2.0, 2.0, 1.0]}
## The plate is painted into a picture, this much bigger than it is shown so it stays sharp.
const _SHARP := 2.0
## The gold edge sticks out around the plate.
const _ROUND := Rect2(-6.0, -6.0, PLATE.x + 12.0, PLATE.y + 12.0)

var _dept := "c"
var _title := ""
var _name := ""
var _health := ""
var _ratio := 1.0
## How many phases it has, and which one it is in.
var _phases := 1
var _phase := 0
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
	size = PLATE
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
	face.size = Vector2.ONE * 26.0
	face.position = _SEAT - face.size * 0.5
	add_child(face)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The bulb sits over the head, so it is drawn by a child of its own.
	var bulb := Control.new()
	bulb.name = "Bulb"
	bulb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bulb.draw.connect(_draw_bulb.bind(bulb))
	add_child(bulb)
	add_child(_EFFECTS.new())


## Whole is the health of all the phases of a v2.0 or v3.0 together, for the number. The light and
## the gauge go by the phase it is in.
## Words is a list of [text, color] for the ticker. It shows them in turn.
func show_cog(dept: String, title: String, hp: int, maximum: int, light: Color, numbers: bool, aimed: bool, words: Array[Array], cog_name := "", unseen := false, phases := 1, phase := 0, whole := Vector2i.ZERO) -> void:
	_dept = dept if _ICONS.has(dept) else "c"
	_title = title
	_name = cog_name
	_health = "???" if unseen else "%d/%d" % ([whole.x, whole.y] if whole.y > 0 else [hp, maximum])
	_ratio = 0.0 if unseen else clampf(float(hp) / float(maxi(maximum, 1)), 0.0, 1.0)
	_light = light
	_phases = phases if _LENGTHS.has(phases) and not unseen else 1
	_phase = phase
	_numbers = numbers
	_aimed = aimed
	_words = words
	z_index = 1 if aimed else 0
	# Drawing it is slow, and this is asked on every frame. The ticker turns to its next word by itself.
	var turn := _turn()
	var now: Array = [_dept, _title, _name, _health, _ratio, _light, _numbers, _aimed, _words, turn, _phases, _phase]
	if now == _drawn:
		return
	_drawn = now
	_pen.queue_redraw()
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	(get_node("Bulb") as Control).queue_redraw()


## Which word it is showing. The Cog's name comes in between, as both use one line.
func _turn() -> int:
	var many := _words.size() + 1
	return int(Time.get_ticks_msec() / (_TICK_SECONDS * 1000.0)) % many if many > 1 else 0


func _draw_plate() -> void:
	var whole := Rect2(Vector2.ZERO, PLATE)
	_pen.draw_colored_polygon(_cut(whole.grow(3.5 if _aimed else 2.0), 10.0), _GOLD if _aimed else _INK)
	if _aimed:
		_pen.draw_colored_polygon(_cut(whole.grow(0.5), 9.0), _INK)
	_pen.draw_polygon(_cut(whole, 8.0), _shine(_cut(whole, 8.0), _STEEL.lightened(0.35), _STEEL.darkened(0.3)))
	var inside := whole.grow(-4.0)
	var cloth: Color = _CLOTH[_dept]
	_pen.draw_colored_polygon(_cut(inside.grow(1.0), 6.0), _INK)
	_pen.draw_polygon(_cut(inside, 5.0), _shine(_cut(inside, 5.0), cloth.lightened(0.08), cloth.darkened(0.35)))
	_pen.draw_set_transform(_SEAT - _HUB * 0.62, 0.0, Vector2.ONE * 0.62)
	_draw_gear()
	_pen.draw_set_transform(Vector2.ZERO)
	# The name and the health on one line, and the level and the gauge on the other.
	var room := PLATE.x - _LEFT - 8.0
	var turn := _turn()
	var words := _name
	var ink := Color.WHITE
	if turn > 0:
		words = String(_words[turn - 1][0])
		ink = (_words[turn - 1][1] as Color).lightened(0.3)
	var wide := 0.0
	if _numbers:
		var px := _fit(_health, 17, room * 0.45)
		wide = _wide(_health, px)
		_centered(_health, Vector2(_LEFT + room - wide * 0.5, 13.5), px, Color.WHITE, 4)
		wide += 7.0
	var px_name := _fit(words, 16, room - wide)
	_centered(words, Vector2(_LEFT + _wide(words, px_name) * 0.5, 13.5), px_name, ink, 4)
	var short := _title.replace("Level ", "Lv")
	var level := _level_room()
	_centered(short, Vector2(_LEFT + level * 0.5, 28.5), _fit(short, 13, 60.0), Color(1.0, 0.93, 0.7), 4)
	_draw_gauge(Rect2(_LEFT + level + 20.0, 25.0, room - level - 20.0, 7.0))


func _level_room() -> float:
	var short := _title.replace("Level ", "Lv")
	return _wide(short, _fit(short, 13, 60.0))


func _wide(words: String, px: int) -> float:
	return ToonGui.suit_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _draw_gauge(gauge: Rect2) -> void:
	_pen.draw_rect(gauge.grow(2.5), _STEEL.lightened(0.2))
	_pen.draw_rect(gauge.grow(1.0), _INK)
	if _phases > 1:
		_draw_phases(gauge)
		return
	var full := Rect2(gauge.position, Vector2(gauge.size.x * _ratio, gauge.size.y))
	if full.size.x > 0.5:
		_pen.draw_polygon(_box(full), _shine(_box(full), _PHASES[0].lightened(0.35), _PHASES[0].darkened(0.25)))
	for notch: int in range(1, 6):
		var x := gauge.position.x + gauge.size.x * notch / 6.0
		_pen.draw_line(Vector2(x, gauge.position.y), Vector2(x, gauge.end.y), Color(_INK, 0.55), 1.5)


## For anyone who can't tell the colors apart: green is plain, red has stripes and blue has dots.
func _draw_pattern(part: Rect2, kind: int, ink: Color) -> void:
	if kind == 1:
		var at := part.position.x - part.size.y
		while at < part.end.x:
			# A stripe is cut off where the part ends.
			var from := maxf(at, part.position.x)
			var to := minf(at + part.size.y, part.end.x)
			if to - from > 0.5:
				_pen.draw_line(Vector2(from, part.end.y - (from - at)), Vector2(to, part.end.y - (to - at)), ink, 1.8, true)
			at += 6.5
	elif kind == 2:
		var x := part.position.x + 4.0
		var high := true
		while x < part.end.x - 1.4:
			_pen.draw_circle(Vector2(x, part.get_center().y + (-0.24 if high else 0.24) * part.size.y), 1.5, ink, true, -1.0, true)
			high = not high
			x += 4.2


## It empties from the right like the plain one, so the first phase is the part on the right.
func _draw_phases(gauge: Rect2) -> void:
	var lengths: Array = _LENGTHS[_phases]
	var all := 0.0
	for length: float in lengths:
		all += length
	var right := gauge.end.x
	for phase: int in _phases:
		var wide: float = gauge.size.x * lengths[phase] / all
		var part := Rect2(right - wide, gauge.position.y, wide, gauge.size.y)
		var color: Color = _PHASES[_phases - 1 - phase]
		_pen.draw_polygon(_box(part), _shine(_box(part), color.darkened(0.78), color.darkened(0.7)))
		_draw_pattern(part, _phases - 1 - phase, Color(1.0, 1.0, 1.0, 0.16))
		part.size.x *= _ratio if phase == _phase else 1.0 if phase > _phase else 0.0
		if part.size.x > 0.5:
			_pen.draw_polygon(_box(part), _shine(_box(part), color.lightened(0.35), color.darkened(0.2)))
			_draw_pattern(part, _phases - 1 - phase, Color(1.0, 1.0, 1.0, 0.9))
		if phase > 0:
			_pen.draw_line(Vector2(right, gauge.position.y - 2.5), Vector2(right, gauge.end.y + 2.5), _INK, 3.0)
		right -= wide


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
	bulb.draw_set_transform(Vector2(_LEFT + _level_room() + 10.0, 28.5) - _BULB * 0.55, 0.0, Vector2.ONE * 0.55)
	bulb.draw_circle(_BULB, 11.5, _INK, true, -1.0, true)
	bulb.draw_circle(_BULB, 10.0, _STEEL.lightened(0.3), true, -1.0, true)
	bulb.draw_circle(_BULB, 7.8, _light.darkened(0.45), true, -1.0, true)
	bulb.draw_circle(_BULB, 6.8, _light, true, -1.0, true)
	bulb.draw_circle(_BULB - Vector2(2.0, 2.4), 2.4, Color(1.0, 1.0, 1.0, 0.75), true, -1.0, true)
	# The dark one says nothing, and neither does its symbol.
	if _light.s > 0.5:
		_COLORS.draw_mark(bulb, _COLORS.health_mark(0 if _ratio > 0.5 else 1 if _ratio > 0.25 else 3), _BULB, 17)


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
