extends StyleBox

## A bright cartoon box for panels, buttons and typing lines: a thick colored rim, a face
## that is lighter at the top, a shine and a soft shadow.

var top := Color.WHITE
var bottom := Color(1.0, 0.97, 0.86)
var rim := Color(1.0, 0.6, 0.15)
var rim_px := 4.0
var bend := 14.0
var shade := true
var shine := false


static func make(face_top: Color, face_bottom: Color, edge: Color, edge_px: float, the_round: float, sides: Vector2, shadow := true, gloss := false) -> StyleBox:
	var box := (load("res://scenes/chat/toon_box.gd") as GDScript).new() as StyleBox
	box.set("top", face_top)
	box.set("bottom", face_bottom)
	box.set("rim", edge)
	box.set("rim_px", edge_px)
	box.set("bend", the_round)
	box.set("shade", shadow)
	box.set("shine", gloss)
	box.content_margin_left = sides.x
	box.content_margin_right = sides.x
	box.content_margin_top = sides.y
	box.content_margin_bottom = sides.y
	return box


## A glossy button in one color.
static func button(color: Color, sides := Vector2(8.0, 2.0), the_round := 12.0) -> StyleBox:
	return make(color.lightened(0.38), color, color.darkened(0.35), 2.0, the_round, sides, false, true)


## Puts a button's three looks and its lettering on it.
static func dress(on: Button, color: Color, ink: Color, px: int, sides := Vector2(8.0, 2.0), the_round := 12.0) -> void:
	on.add_theme_stylebox_override("normal", button(color, sides, the_round))
	on.add_theme_stylebox_override("hover", button(color.lightened(0.22), sides, the_round))
	on.add_theme_stylebox_override("pressed", button(color.darkened(0.12), sides, the_round))
	on.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	on.add_theme_font_override("font", ToonGui.font())
	on.add_theme_font_size_override("font_size", px)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		on.add_theme_color_override(state, ink)


func _draw(canvas: RID, area: Rect2) -> void:
	if shade:
		var dark := Color(0.0, 0.0, 0.0, 0.26)
		_fill(canvas, Rect2(area.position + Vector2(2.0, 4.0), area.size), bend, dark, dark)
	if rim_px > 0.0:
		_fill(canvas, area, bend, rim.lightened(0.3), rim.darkened(0.08))
	var face := area.grow(-rim_px)
	_fill(canvas, face, bend - rim_px, top, bottom)
	if shine and face.size.y > 8.0 and face.size.x > 12.0:
		var light := Color(1.0, 1.0, 1.0, 0.5)
		var bright := Rect2(face.position + Vector2(5.0, 1.5), Vector2(face.size.x - 10.0, face.size.y * 0.3))
		_fill(canvas, bright, bright.size.y * 0.5, light, Color(1.0, 1.0, 1.0, 0.1))


func _fill(canvas: RID, area: Rect2, the_round: float, high: Color, low: Color) -> void:
	if area.size.x < 2.0 or area.size.y < 2.0:
		return
	var by := clampf(the_round, 0.5, minf(area.size.x, area.size.y) * 0.49)
	var hubs: Array[Vector2] = [area.position + Vector2(by, by), Vector2(area.end.x - by, area.position.y + by), area.end - Vector2(by, by), Vector2(area.position.x + by, area.end.y - by)]
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for corner: int in 4:
		for step: int in 7:
			var point := hubs[corner] + Vector2.LEFT.rotated((corner + step / 6.0) * PI * 0.5) * by
			points.append(point)
			colors.append(high.lerp(low, (point.y - area.position.y) / area.size.y))
	RenderingServer.canvas_item_add_polygon(canvas, points, colors)
