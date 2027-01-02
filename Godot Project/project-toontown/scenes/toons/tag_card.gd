extends StyleBox

## The card behind a name. A Cog's is a steel-edged plate in its department's cloth with
## the department's badge, matching its battle card. A Toon's is a bright glossy bubble
## with an edge in the Toon's own color. It stands in for the panel of the original.

const _LOOKS := preload("res://scenes/toons/tag_looks.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")

enum Look { READY, OVER, DOWN }

const _BADGES: Dictionary = {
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
	"": Color(0.24, 0.25, 0.29),
}
const _DEPARTMENTS: Dictionary = {"Bossbot": "c", "Lawbot": "l", "Cashbot": "m", "Sellbot": "s", "Protobot": "p"}
const _INK := Color(0.07, 0.07, 0.1)
const _STEEL := Color(0.6, 0.63, 0.68)
const _GOLD := Color(1.0, 0.8, 0.16)
## The line that says who a Henchman works for.
const HENCH_WORDS := Color(1.0, 0.824, 0.29)
const _HENCH_EDGE := Color(0.86, 0.64, 0.2)
const _HENCH_CLOTH := Color(0.1, 0.1, 0.12)
const COG_WORDS := Color(1.0, 1.0, 1.0)
const COG_WORDS_OVER := Color(1.0, 0.9, 0.45)

var cog := false
var dept := ""
## One of tag_looks.gd, or "" for the plain card of a Toon.
var design := ""
var trim := Color(0.25, 0.45, 0.95)
var look := Look.READY
var px := 16
## How many lines are written on it. The last of a Cog's three is its level.
var lines := 1
## One of the Chairman's Henchmen, whose card is black and gold.
var henchman := false


## The department is written on the card of a Cog and of a Toon in disguise.
static func dept_in(words: String) -> String:
	for department: String in _DEPARTMENTS:
		if words.contains(department):
			return _DEPARTMENTS[department]
	return ""


## The gold line under a Henchman's name. It is a second label over the first, which keeps an
## empty line for it, because one label has one color.
static func add_title(panel: Control, label: Label) -> void:
	var old := panel.get_node_or_null("Title")
	if old != null:
		panel.remove_child(old)
		old.queue_free()
	var lines_in := label.text.split("\n")
	var at := lines_in.find(_HENCHMEN.TITLE)
	if at < 0:
		return
	var title := label.duplicate() as Label
	title.name = "Title"
	title.text = " \n".repeat(at) + _HENCHMEN.TITLE + "\n ".repeat(lines_in.size() - at - 1)
	title.add_theme_color_override("font_color", HENCH_WORDS)
	lines_in[at] = " "
	label.text = "\n".join(lines_in)
	panel.add_child(title)


func fit(size: int) -> void:
	px = size
	var side := maxf(px * 0.5, 4.0)
	content_margin_left = side + (px * 2.3 if cog and _BADGES.has(dept) and lines > 1 else 0.0)
	content_margin_right = side
	content_margin_top = maxf(px * (0.22 if cog else 0.12), 2.0)
	content_margin_bottom = maxf(px * (0.24 if cog else 0.2), 2.0)
	if design != "" and not cog:
		content_margin_left += px * 0.32
		content_margin_right += px * 0.32
		content_margin_top += px * 0.06
		content_margin_bottom += px * 0.06
	emit_changed()


func set_look(next: Look) -> void:
	look = next
	emit_changed()


func _draw(canvas: RID, rect: Rect2) -> void:
	if cog:
		_draw_plate(canvas, rect)
	elif _LOOKS.LOOKS.has(design):
		_LOOKS.draw(canvas, rect, px, design, look == Look.OVER)
	else:
		_draw_bubble(canvas, rect)


func _draw_plate(canvas: RID, rect: Rect2) -> void:
	var edge := maxf(px * 0.12, 1.5)
	var cut := px * 0.42
	var steel := _GOLD if look == Look.OVER else _HENCH_EDGE if henchman else _STEEL
	_flat(canvas, _corners(rect.grow(edge * 0.6), cut + edge * 0.6), Color(_INK, 0.85))
	_shaded(canvas, _corners(rect, cut), steel.lightened(0.35), steel.darkened(0.3))
	var inside := rect.grow(-edge)
	var cloth: Color = _HENCH_CLOTH if henchman else _CLOTH.get(dept, _CLOTH[""])
	if look == Look.DOWN:
		cloth = cloth.darkened(0.45)
	_shaded(canvas, _corners(inside, cut * 0.8), cloth.lightened(0.06), cloth.darkened(0.45))
	var stripe := inside.position.x + px * 0.45
	while stripe < inside.end.x - px * 0.3:
		RenderingServer.canvas_item_add_line(canvas, Vector2(stripe, inside.position.y + edge), Vector2(stripe, inside.end.y - edge), Color(1.0, 0.8, 0.3, 0.1) if henchman else Color(1.0, 1.0, 1.0, 0.07), 1.0)
		stripe += px * 0.45
	if not _BADGES.has(dept) or lines < 2:
		return
	var hub := Vector2(rect.position.x + px * 1.5, rect.get_center().y)
	RenderingServer.canvas_item_add_circle(canvas, hub, px * 1.16, _INK, true)
	RenderingServer.canvas_item_add_circle(canvas, hub, px * 1.05, steel.lightened(0.15), true)
	RenderingServer.canvas_item_add_circle(canvas, hub, px * 0.9, _CLOTH[dept] if henchman else cloth.darkened(0.35), true)
	var badge: Texture2D = _BADGES[dept]
	RenderingServer.canvas_item_add_texture_rect(canvas, Rect2(hub - Vector2.ONE * px * 0.9, Vector2.ONE * px * 1.8), badge.get_rid())


func _draw_bubble(canvas: RID, rect: Rect2) -> void:
	var edge := maxf(px * 0.13, 1.5)
	var bend := minf(rect.size.y * 0.5, px * 0.62)
	var rim := trim.lightened(0.25) if look == Look.OVER else trim
	_flat(canvas, _round(Rect2(rect.position + Vector2(0.0, edge * 1.1), rect.size), bend), Color(0.0, 0.0, 0.0, 0.28))
	_shaded(canvas, _round(rect, bend), rim.lightened(0.2), rim.darkened(0.22))
	var inside := rect.grow(-edge)
	var paper := Color(1.0, 1.0, 1.0)
	_shaded(canvas, _round(inside, bend - edge * 0.6), paper, paper.lerp(rim.lightened(0.45), 0.35))
	var gloss := Rect2(inside.position + Vector2(bend * 0.5, edge * 0.5), Vector2(inside.size.x - bend, inside.size.y * 0.24))
	_flat(canvas, _round(gloss, gloss.size.y * 0.5), Color(1.0, 1.0, 1.0, 0.75))


func _flat(canvas: RID, shape: PackedVector2Array, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(canvas, shape, PackedColorArray([color]))


## Lighter at the top, as if lit from above.
func _shaded(canvas: RID, shape: PackedVector2Array, top: Color, bottom: Color) -> void:
	var high := INF
	var low := -INF
	for point: Vector2 in shape:
		high = minf(high, point.y)
		low = maxf(low, point.y)
	var colors := PackedColorArray()
	for point: Vector2 in shape:
		colors.append(top.lerp(bottom, (point.y - high) / maxf(low - high, 0.01)))
	RenderingServer.canvas_item_add_polygon(canvas, shape, colors)


func _corners(area: Rect2, by: float) -> PackedVector2Array:
	var a := area.position
	var b := area.end
	return PackedVector2Array([Vector2(a.x + by, a.y), Vector2(b.x - by, a.y), Vector2(b.x, a.y + by), Vector2(b.x, b.y - by), Vector2(b.x - by, b.y), Vector2(a.x + by, b.y), Vector2(a.x, b.y - by), Vector2(a.x, a.y + by)])


func _round(area: Rect2, by: float) -> PackedVector2Array:
	var bend := clampf(by, 0.5, minf(area.size.x, area.size.y) * 0.49)
	var hubs := [area.position + Vector2(bend, bend), Vector2(area.end.x - bend, area.position.y + bend), area.end - Vector2(bend, bend), Vector2(area.position.x + bend, area.end.y - bend)]
	var shape := PackedVector2Array()
	for corner: int in 4:
		for step: int in 6:
			shape.append((hubs[corner] as Vector2) + Vector2.LEFT.rotated((corner + step / 5.0) * PI * 0.5) * bend)
	return shape
