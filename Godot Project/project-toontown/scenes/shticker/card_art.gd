extends RefCounted

## The shared drawing for the bright cards on the screen and in the book: rounded glossy
## boxes, gold medals, tube bars, and words that shrink to fit. Call these from a _draw.

const _LEAF := preload("res://assets/gui/battle/organic_leaf.png")
const PAPER := Color(1.0, 0.98, 0.88)
const INK := Color(0.16, 0.12, 0.3)
const GOLD := Color(1.0, 0.8, 0.15)


## Rounded shapes that were drawn before, by size and color. A menu draws hundreds of
## them, and working out every corner again each time was slow.
static var _shapes: Dictionary[Array, Array] = {}


static func blob(on: CanvasItem, area: Rect2, bend: float, top: Color, bottom: Color) -> void:
	var by := clampf(bend, 0.5, minf(area.size.x, area.size.y) * 0.49)
	var key := [area.size, by, top, bottom]
	var shape: Array = _shapes.get(key, [])
	if shape.is_empty():
		shape = _shape(area.size, by, top, bottom)
		# Shapes that grow or fade are new each time, so the list is emptied now and then.
		if _shapes.size() > 1500:
			_shapes.clear()
		_shapes[key] = shape
	var points: PackedVector2Array = shape[0]
	on.draw_polygon(Transform2D(0.0, area.position) * points, shape[1])


static func _shape(size: Vector2, by: float, top: Color, bottom: Color) -> Array:
	var hubs: Array[Vector2] = [Vector2(by, by), Vector2(size.x - by, by), size - Vector2(by, by), Vector2(by, size.y - by)]
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for corner: int in 4:
		for step: int in 9:
			var point := hubs[corner] + Vector2.LEFT.rotated((corner + step / 8.0) * PI * 0.5) * by
			points.append(point)
			colors.append(top.lerp(bottom, point.y / maxf(size.y, 0.01)))
	return [points, colors]


## A card with a drop shadow, a thick edge in its color, and a paper middle.
static func card(on: CanvasItem, area: Rect2, bend: float, tint: Color, edge: float) -> void:
	var shade := Color(0.0, 0.0, 0.0, 0.3)
	blob(on, Rect2(area.position + Vector2(edge * 0.6, edge * 1.2), area.size), bend, shade, shade)
	blob(on, area, bend, tint.lightened(0.3), tint.darkened(0.25))
	blob(on, area.grow(-edge), bend - edge, Color.WHITE, PAPER.lerp(tint, 0.18))


static func medal(on: CanvasItem, hub: Vector2, radius: float, tint: Color, picture: Texture2D = null, shade := 0.3) -> void:
	on.draw_circle(hub + Vector2(radius * 0.04, radius * 0.1), radius * 1.04, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
	on.draw_circle(hub, radius, GOLD.darkened(0.15), true, -1.0, true)
	on.draw_circle(hub - Vector2(0.0, radius * 0.06), radius * 0.9, GOLD.lightened(0.35), true, -1.0, true)
	on.draw_circle(hub, radius * 0.77, tint.darkened(shade), true, -1.0, true)
	if picture != null:
		var side := radius * 1.24
		on.draw_texture_rect(picture, Rect2(hub - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


## Solid for what is done, and candy stripes for what is on the way.
static func bar(on: CanvasItem, tube: Rect2, full: float, more: float, tint: Color) -> void:
	var bend := tube.size.y * 0.5
	blob(on, tube.grow(bend * 0.3), bend * 1.3, INK, INK)
	blob(on, tube, bend, Color(0.72, 0.72, 0.78), Color(0.9, 0.9, 0.94))
	var solid := clampf(full, 0.0, 1.0)
	var end := clampf(full + more, 0.0, 1.0)
	if end > solid:
		var stripes := Rect2(tube.position, Vector2(maxf(tube.size.x * end, tube.size.y), tube.size.y))
		blob(on, stripes, bend, GOLD.lightened(0.3), GOLD)
		var x := tube.position.x + tube.size.x * solid + bend * 0.7
		while x < stripes.end.x - bend:
			on.draw_line(Vector2(x + bend * 0.45, tube.position.y + bend * 0.3), Vector2(x - bend * 0.25, tube.end.y - bend * 0.3), Color(1.0, 0.5, 0.1), bend * 0.4, true)
			x += bend * 1.05
	if solid > 0.0:
		var part := Rect2(tube.position, Vector2(maxf(tube.size.x * solid, tube.size.y), tube.size.y))
		blob(on, part, bend, tint.lightened(0.4), tint)
		var shine := Color(1.0, 1.0, 1.0, 0.6)
		blob(on, Rect2(part.position + Vector2(bend * 0.7, bend * 0.3), Vector2(maxf(part.size.x - bend * 1.4, bend * 0.6), bend * 0.45)), bend * 0.22, shine, shine)


## `side` is 0 to start the words at the point, 0.5 to center them on it.
static func write(on: CanvasItem, words: String, at: Vector2, px: int, room: float, ink: Color, edge := Color.TRANSPARENT, edge_px := 0, side := 0.5, face: Font = null) -> void:
	# Nothing has a size until its page is laid out.
	if px < 1:
		return
	var font := ToonGui.font() if face == null else face
	var size := px
	while size > 7 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var spot := Vector2(at.x - wide * side, at.y + (font.get_ascent(size) - font.get_descent(size)) * 0.5)
	if edge_px > 0:
		on.draw_string_outline(font, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge_px, edge)
	on.draw_string(font, spot, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


## The mark of an organic gag.
static func leaf(on: CanvasItem, middle: Vector2, side: float, faded := false) -> void:
	on.draw_texture_rect(_LEAF, Rect2(middle - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(1.0, 1.0, 1.0, 0.6) if faded else Color.WHITE)


## The same for a gag whose picture is a node. The leaf is made the first time it is needed.
static func pin_leaf(icon: Control, shown: bool, middle: Vector2, side: float) -> void:
	var pinned := icon.get_node_or_null("Leaf") as TextureRect
	if pinned == null:
		if not shown:
			return
		pinned = TextureRect.new()
		pinned.name = "Leaf"
		pinned.texture = _LEAF
		pinned.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pinned.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_child(pinned)
	pinned.visible = shown
	pinned.position = middle - Vector2.ONE * side * 0.5
	pinned.size = Vector2.ONE * side


## Words that end in dots when they do not fit even after shrinking a little.
static func fit(on: CanvasItem, words: String, at: Vector2, px: int, room: float, ink: Color, side := 0.5, edge := Color.TRANSPARENT, edge_px := 0) -> void:
	if px < 1 or room < 1.0:
		return
	var font := ToonGui.font()
	var least := maxi(int(px * 0.72), 9)
	var shown := words
	if font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, least).x > room:
		while shown.length() > 1 and font.get_string_size(shown + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, least).x > room:
			shown = shown.left(-1)
		shown = shown.strip_edges() + "..."
	write(on, shown, at, px, room, ink, edge, edge_px, side)


## A rounded shape with a smooth outline around it.
static func shape(on: CanvasItem, area: Rect2, bend: float, top: Color, bottom: Color, rim := Color.TRANSPARENT, rim_px := 0.0) -> void:
	if area.size.x < 2.0 or area.size.y < 2.0:
		return
	blob(on, area, bend, top, bottom)
	if rim_px <= 0.0:
		return
	var by := clampf(bend, 0.5, minf(area.size.x, area.size.y) * 0.49)
	var hubs: Array[Vector2] = [area.position + Vector2(by, by), Vector2(area.end.x - by, area.position.y + by), area.end - Vector2(by, by), Vector2(area.position.x + by, area.end.y - by)]
	var line := PackedVector2Array()
	for corner: int in 4:
		for step: int in 9:
			line.append(hubs[corner] + Vector2.LEFT.rotated((corner + step / 8.0) * PI * 0.5) * by)
	line.append(line[0])
	line.append(line[1])
	on.draw_polyline(line, rim, rim_px, true)
