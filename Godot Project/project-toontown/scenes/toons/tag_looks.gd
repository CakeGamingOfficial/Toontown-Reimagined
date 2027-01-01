extends RefCounted

## The name tag designs and name fonts from Clarabelle's Cattlelog. Each is an accessory in
## the "nametag" or the "font" slot, so the account shares them and other players see them.
## tag_card.gd draws a name with one of these, and the shops draw their pictures with it.

const _BOOK := "res://assets/toons/accessories/catalog.json"
const _INK := Color(0.1, 0.08, 0.16)
## rims   the edge. More than one color makes stripes, slanted by `lean`
## paper  the top and the bottom of the card
## shape  round, ribbon, ticket, burst, cloud, pie or plank
## motif  the little thing on both ends, in `tint`
## inside a faint pattern behind the name
## ink    the letters, when the card is too dark for the usual ones
const LOOKS: Dictionary = {
	"bubblegum": {"rims": [Color(1.0, 0.45, 0.72)], "paper": [Color.WHITE, Color(1.0, 0.84, 0.93)], "shape": "cloud", "motif": "bubble", "tint": Color(1.0, 0.62, 0.84)},
	"rainbow": {"rims": [Color(0.95, 0.25, 0.28), Color(1.0, 0.58, 0.16), Color(1.0, 0.86, 0.2), Color(0.3, 0.78, 0.35), Color(0.25, 0.55, 0.98), Color(0.62, 0.36, 0.9)], "paper": [Color.WHITE, Color(0.93, 0.95, 1.0)], "motif": "star", "tint": Color(1.0, 0.85, 0.2), "once": true},
	"starry": {"rims": [Color(0.48, 0.42, 0.9)], "paper": [Color(0.1, 0.1, 0.34), Color(0.26, 0.16, 0.5)], "motif": "star", "tint": Color(1.0, 0.9, 0.4), "inside": "stars", "ink": Color(1.0, 0.96, 0.78)},
	"wooden": {"rims": [Color(0.5, 0.29, 0.13)], "paper": [Color(0.96, 0.8, 0.56), Color(0.85, 0.63, 0.37)], "shape": "plank", "motif": "nail", "tint": Color(0.72, 0.74, 0.8), "inside": "grain"},
	"cloud": {"rims": [Color(0.5, 0.74, 0.98)], "paper": [Color.WHITE, Color(0.86, 0.94, 1.0)], "shape": "cloud"},
	"candy": {"rims": [Color(0.92, 0.16, 0.2), Color(1.0, 0.98, 0.96)], "lean": 0.7, "paper": [Color.WHITE, Color(1.0, 0.93, 0.92)], "motif": "mint", "tint": Color(0.92, 0.16, 0.2)},
	"ribbon": {"rims": [Color(0.85, 0.16, 0.26)], "paper": [Color(1.0, 0.96, 0.9), Color(1.0, 0.86, 0.82)], "shape": "ribbon"},
	"ticket": {"rims": [Color(0.95, 0.62, 0.12)], "paper": [Color(1.0, 0.95, 0.74), Color(1.0, 0.86, 0.5)], "shape": "ticket", "inside": "tear"},
	"frosty": {"rims": [Color(0.4, 0.78, 0.96)], "paper": [Color.WHITE, Color(0.82, 0.95, 1.0)], "motif": "flake", "tint": Color(0.3, 0.68, 0.95)},
	"flame": {"rims": [Color(0.95, 0.3, 0.1)], "paper": [Color(1.0, 0.97, 0.78), Color(1.0, 0.8, 0.4)], "motif": "flame", "tint": Color(1.0, 0.42, 0.1)},
	"leafy": {"rims": [Color(0.28, 0.6, 0.24)], "paper": [Color(0.98, 1.0, 0.92), Color(0.84, 0.96, 0.74)], "motif": "leaf", "tint": Color(0.36, 0.74, 0.28)},
	"honey": {"rims": [Color(0.9, 0.58, 0.08)], "paper": [Color(1.0, 0.93, 0.6), Color(1.0, 0.79, 0.28)], "motif": "bee", "tint": Color(1.0, 0.8, 0.15), "inside": "comb"},
	"seaside": {"rims": [Color(0.1, 0.52, 0.76)], "paper": [Color(0.95, 1.0, 1.0), Color(0.72, 0.93, 0.97)], "motif": "fish", "tint": Color(1.0, 0.55, 0.25), "inside": "waves"},
	"kapow": {"rims": [Color(0.93, 0.2, 0.2)], "paper": [Color(1.0, 0.98, 0.6), Color(1.0, 0.86, 0.22)], "shape": "burst"},
	"racer": {"rims": [Color(0.1, 0.1, 0.12), Color(0.97, 0.97, 0.97)], "paper": [Color.WHITE, Color(0.88, 0.9, 0.94)], "motif": "flag", "tint": Color(0.9, 0.2, 0.2)},
	"royal": {"rims": [Color(0.96, 0.74, 0.16)], "paper": [Color(0.5, 0.16, 0.6), Color(0.3, 0.08, 0.44)], "motif": "crown", "tint": Color(1.0, 0.82, 0.25), "ink": Color(1.0, 0.94, 0.72)},
	"pie": {"rims": [Color(0.82, 0.55, 0.26)], "paper": [Color(1.0, 0.99, 0.94), Color(1.0, 0.93, 0.8)], "shape": "pie", "motif": "cherry", "tint": Color(0.88, 0.12, 0.2)},
	"gears": {"rims": [Color(0.52, 0.56, 0.64)], "paper": [Color(0.95, 0.96, 0.98), Color(0.76, 0.8, 0.86)], "motif": "gear", "tint": Color(0.68, 0.72, 0.8)},
	"hearts": {"rims": [Color(0.93, 0.25, 0.45)], "paper": [Color.WHITE, Color(1.0, 0.87, 0.9)], "motif": "heart", "tint": Color(0.97, 0.25, 0.42)},
	"tuneful": {"rims": [Color(0.56, 0.3, 0.85)], "paper": [Color.WHITE, Color(0.93, 0.87, 1.0)], "motif": "note", "tint": Color(0.46, 0.2, 0.78), "inside": "staff"},
	"highroller": {"rims": [Color(0.98, 0.76, 0.2)], "paper": [Color(0.62, 0.07, 0.16), Color(0.3, 0.03, 0.12)], "motif": "chip", "tint": Color(0.9, 0.2, 0.25), "inside": "suits", "ink": Color(1.0, 0.92, 0.66)},
}

static var _items: Dictionary = {}
## Kept for good. Letters turn to blocks once their font is let go.
static var _faces: Dictionary[int, Font] = {}


static func record(item_id: int) -> Dictionary:
	if _items.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_BOOK))
		if parsed is Dictionary:
			_items = (parsed as Dictionary).get("items", {})
	var found: Variant = _items.get(str(item_id), {})
	return found if found is Dictionary else {}


## The design in what a Toon has on, or "" for the plain card.
static func design_in(worn: Dictionary) -> String:
	var row := record(int(worn.get("nametag", -1)))
	return String(row.get("look", "")) if String(row.get("slot", "")) == "nametag" else ""


## The font in what a Toon has on, or null for the usual one.
static func font_in(worn: Dictionary) -> Font:
	return face(int(worn.get("font", -1)))


static func face(item_id: int) -> Font:
	if _faces.has(item_id):
		return _faces[item_id]
	var row := record(item_id)
	if String(row.get("slot", "")) != "font" or not ResourceLoader.exists(String(row.get("font", ""))):
		return null
	var made := FontVariation.new()
	made.base_font = load(String(row["font"])) as Font
	# A letter this font does not have comes from the usual one.
	made.fallbacks = [ToonGui.font()]
	made.variation_embolden = float(row.get("bold", 0.0))
	made.variation_transform = Transform2D(Vector2(float(row.get("wide", 1.0)), 0.0), Vector2(float(row.get("slant", 0.0)), float(row.get("high", 1.0))), Vector2.ZERO)
	made.baseline_offset = float(row.get("down", 0.0))
	made.spacing_glyph = int(row.get("space", 0))
	_faces[item_id] = made
	return made


## The number of the font accessory that has the letters of an old catalog name tag.
static func font_id(path: String) -> int:
	record(-1)
	for number: String in _items:
		var row: Dictionary = _items[number]
		if String(row.get("slot", "")) == "font" and String(row.get("font", "")) == path and not row.has("own"):
			return int(number)
	return -1


## Only pictures of these two slots are drawn. The rest have a model.
static func drawn(slot: String) -> bool:
	return slot == "nametag" or slot == "font"


## The picture of a design or a font, for the shop and the wardrobe.
static func picture(on: CanvasItem, item_id: int, hub: Vector2, r: float) -> void:
	var row := record(item_id)
	var art := preload("res://scenes/shticker/card_art.gd")
	var is_font := String(row.get("slot", "")) == "font"
	var card := (load("res://scenes/toons/tag_card.gd") as GDScript).new() as StyleBox
	card.set("trim", Color(0.52, 0.36, 0.85))
	card.set("px", int(r * 0.52))
	card.set("design", "" if is_font else String(row.get("look", "")))
	var area := Rect2(hub - Vector2(0.94, 0.4) * r, Vector2(1.88, 0.8) * r)
	if not is_font:
		area = Rect2(hub - Vector2(0.84, 0.36) * r, Vector2(1.68, 0.72) * r)
	card.draw(on.get_canvas_item(), area)
	var look: Dictionary = LOOKS.get(String(row.get("look", "")), {}) if not is_font else {}
	art.write(on, "Toon", hub, int(r * (0.66 if is_font else 0.44)), area.size.x * (0.84 if is_font else 0.62), look.get("ink", Color(0.25, 0.28, 0.75)), Color.TRANSPARENT, 0, 0.5, face(item_id) if is_font else null)


# ---- Drawing ----

static func draw(canvas: RID, rect: Rect2, px: float, called: String, over: bool) -> void:
	var look: Dictionary = LOOKS[called]
	var edge := maxf(px * 0.17, 2.0)
	var shape := String(look.get("shape", "round"))
	var rims: Array = look["rims"]
	var rim: Color = (rims[0] as Color).lightened(0.2 if over else 0.0)
	var outer := _outline(shape, rect, px)
	_fill(canvas, _moved(outer, Vector2(0.0, edge * 0.8)), Color(0.0, 0.0, 0.0, 0.28), Color(0.0, 0.0, 0.0, 0.28))
	if shape == "ribbon":
		_tails(canvas, rect, px, rim)
	_fill(canvas, _outline(shape, rect.grow(maxf(px * 0.05, 0.8)), px), _INK, _INK)
	_fill(canvas, outer, rim.lightened(0.25), rim.darkened(0.2))
	if rims.size() > 1:
		var wide := rect.size.x / float(rims.size()) + 0.01 if look.has("once") else px * 0.42
		_bands(canvas, outer, rect, rims, wide, float(look.get("lean", 0.0)))
	var paper: Array = look["paper"]
	var inner := _outline(shape, rect.grow(-edge), px)
	_fill(canvas, inner, paper[0], paper[1])
	_pattern(canvas, rect.grow(-edge), inner, px, String(look.get("inside", "")), rim)
	if not look.has("ink"):
		var gloss := Rect2(rect.position + Vector2(edge + px * 0.4, edge * 1.4), Vector2(rect.size.x - edge * 2.0 - px * 0.8, rect.size.y * 0.18))
		_fill(canvas, _outline("round", gloss, px), Color(1.0, 1.0, 1.0, 0.6), Color(1.0, 1.0, 1.0, 0.25))
	if look.has("motif"):
		for side: float in [-1.0, 1.0]:
			var hub := Vector2(rect.position.x if side < 0.0 else rect.end.x, rect.get_center().y)
			_motif(canvas, String(look["motif"]), hub, px * 0.58, side, look["tint"])


static func _outline(shape: String, area: Rect2, px: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	match shape:
		"plank":
			# Sawn ends, a little uneven.
			var a := area.position
			var b := area.end
			var cut := px * 0.13
			return PackedVector2Array([a + Vector2(cut, 0.0), Vector2(b.x - cut * 0.5, a.y), Vector2(b.x, a.y + area.size.y * 0.3), Vector2(b.x - cut, a.y + area.size.y * 0.55), b - Vector2(0.0, cut), b - Vector2(cut, 0.0), Vector2(a.x + cut * 0.4, b.y), Vector2(a.x, b.y - area.size.y * 0.35), Vector2(a.x + cut, b.y - area.size.y * 0.6), Vector2(a.x, a.y + cut)])
		"ticket":
			var bite := minf(px * 0.3, area.size.y * 0.25)
			for corner: int in 4:
				var at := area.position + area.size * ([Vector2.ZERO, Vector2(1.0, 0.0), Vector2.ONE, Vector2(0.0, 1.0)] as Array[Vector2])[corner]
				for step: int in 6:
					points.append(at + Vector2.DOWN.rotated(corner * PI * 0.5 - step * PI * 0.1) * bite)
			return points
		"burst", "cloud", "pie":
			# Spikes or bumps all the way around the card.
			var base := _outline("round", area, px)
			var length := 0.0
			for at: int in base.size():
				length += base[at].distance_to(base[(at + 1) % base.size()])
			var gap: float = px * {"burst": 0.75, "cloud": 1.15, "pie": 0.55}[shape]
			var high: float = px * {"burst": 0.34, "cloud": 0.2, "pie": 0.11}[shape]
			var many := maxi(roundi(length / gap), 8)
			var steps := 2 if shape == "burst" else 8
			for at: int in many * steps:
				var spot := _along(base, length * float(at) / float(many * steps))
				var part := float(at % steps) / float(steps)
				var out := (1.0 if at % steps == 1 else 0.0) if shape == "burst" else absf(sin(part * PI))
				points.append(Vector2(spot.x, spot.y) + Vector2.from_angle(spot.z) * high * out)
			return points
	var bend := clampf(px * 0.62, 0.5, minf(area.size.x, area.size.y) * 0.49)
	if shape == "ribbon":
		bend = minf(px * 0.12, bend)
	var hubs: Array[Vector2] = [area.position + Vector2(bend, bend), Vector2(area.end.x - bend, area.position.y + bend), area.end - Vector2(bend, bend), Vector2(area.position.x + bend, area.end.y - bend)]
	for corner: int in 4:
		for step: int in 7:
			points.append(hubs[corner] + Vector2.LEFT.rotated((corner + step / 6.0) * PI * 0.5) * bend)
	return points


## A spot on the way around, with the direction that faces out of the card.
static func _along(base: PackedVector2Array, far: float) -> Vector3:
	var left := far
	for at: int in base.size():
		var from := base[at]
		var to := base[(at + 1) % base.size()]
		var step := from.distance_to(to)
		if left <= step and step > 0.001:
			var spot := from.lerp(to, left / step)
			return Vector3(spot.x, spot.y, (to - from).angle() - PI * 0.5)
		left -= step
	return Vector3(base[0].x, base[0].y, PI)


static func _moved(shape: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * shape


static func _fill(canvas: RID, shape: PackedVector2Array, top: Color, bottom: Color) -> void:
	var high := INF
	var low := -INF
	for point: Vector2 in shape:
		high = minf(high, point.y)
		low = maxf(low, point.y)
	if shape.size() < 3 or low - high < 0.5:
		return
	var colors := PackedColorArray()
	for point: Vector2 in shape:
		colors.append(top.lerp(bottom, (point.y - high) / (low - high)))
	RenderingServer.canvas_item_add_polygon(canvas, shape, colors)


static func _bands(canvas: RID, shape: PackedVector2Array, rect: Rect2, colors: Array, wide: float, lean: float) -> void:
	var area := rect.grow(wide * 0.5)
	var tilt := area.size.y * lean
	var x := area.position.x - tilt if lean > 0.0 else rect.position.x
	var at := 0
	while x < area.end.x:
		var band := PackedVector2Array([Vector2(x + tilt, area.position.y), Vector2(x + tilt + wide, area.position.y), Vector2(x + wide, area.end.y), Vector2(x, area.end.y)])
		var color: Color = colors[at % colors.size()]
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(shape, band):
			_fill(canvas, piece, color.lightened(0.12), color.darkened(0.12))
		x += wide
		at += 1


## The ends of the ribbon that hang behind it.
static func _tails(canvas: RID, rect: Rect2, px: float, rim: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var x := rect.position.x if side < 0.0 else rect.end.x
		var drop := rect.size.y * 0.24
		var top := rect.position.y + drop
		var bottom := rect.end.y + drop * 0.7
		var tail := PackedVector2Array([Vector2(x - side * px * 0.5, top), Vector2(x + side * px * 0.75, top), Vector2(x + side * px * 0.4, (top + bottom) * 0.5), Vector2(x + side * px * 0.75, bottom), Vector2(x - side * px * 0.5, bottom)])
		_edged(canvas, tail, rim.darkened(0.25), px * 0.06)


static func _edged(canvas: RID, shape: PackedVector2Array, color: Color, line: float) -> void:
	_fill(canvas, shape, color.lightened(0.22), color.darkened(0.12))
	var loop := shape.duplicate()
	loop.append(shape[0])
	RenderingServer.canvas_item_add_polyline(canvas, loop, PackedColorArray([_INK]), maxf(line, 1.0), true)


static func _pattern(canvas: RID, area: Rect2, inner: PackedVector2Array, px: float, kind: String, rim: Color) -> void:
	var faint := Color(rim, 0.22)
	match kind:
		"stars":
			# The same few spots each time, so a name does not twinkle when it grows.
			for at: int in maxi(int(area.size.x / px * 1.2), 3):
				var spot := area.position + area.size * Vector2(fposmod(at * 0.377 + 0.06, 0.94) + 0.03, fposmod(at * 0.618 + 0.17, 0.8) + 0.1)
				RenderingServer.canvas_item_add_circle(canvas, spot, px * (0.045 + 0.03 * (at % 3)), Color(1.0, 1.0, 0.9, 0.55), true)
		"grain", "staff":
			var lines := 3 if kind == "grain" else 5
			for at: int in lines:
				var y := area.position.y + area.size.y * (at + 1.0) / (lines + 1.0)
				RenderingServer.canvas_item_add_line(canvas, Vector2(area.position.x + px * 0.4, y), Vector2(area.end.x - px * 0.4, y), faint, maxf(px * 0.05, 1.0))
		"tear":
			for side: float in [0.0, 1.0]:
				var x := area.position.x + px * 0.3 if side == 0.0 else area.end.x - px * 0.3
				var y := area.position.y + px * 0.25
				while y < area.end.y - px * 0.2:
					RenderingServer.canvas_item_add_circle(canvas, Vector2(x, y), px * 0.055, Color(rim.darkened(0.2), 0.7), true)
					y += px * 0.24
		"comb":
			var r := px * 0.34
			for row: int in ceili(area.size.y / (r * 1.5)) + 1:
				for column: int in ceili(area.size.x / (r * 1.74)) + 1:
					var hub := area.position + Vector2((column + 0.5 * (row % 2)) * r * 1.74, row * r * 1.5)
					var cell := PackedVector2Array()
					for side: int in 6:
						cell.append(hub + Vector2.UP.rotated(side * PI / 3.0) * r * 0.86)
					for piece: PackedVector2Array in Geometry2D.intersect_polygons(inner, cell):
						_fill(canvas, piece, faint, faint)
		"suits":
			# Little diamonds in two rows.
			for at: int in maxi(int(area.size.x / px * 1.1), 4):
				var spot := area.position + Vector2(area.size.x * (at + 0.5) / maxi(int(area.size.x / px * 1.1), 4), area.size.y * (0.3 if at % 2 == 0 else 0.7))
				var gem := PackedVector2Array([spot + Vector2(0.0, -0.16) * px, spot + Vector2(0.11, 0.0) * px, spot + Vector2(0.0, 0.16) * px, spot + Vector2(-0.11, 0.0) * px])
				_fill(canvas, gem, faint, faint)
		"waves":
			for row: int in 2:
				var line := PackedVector2Array()
				for step: int in 41:
					line.append(Vector2(area.position.x + px * 0.3 + (area.size.x - px * 0.6) * step / 40.0, area.end.y - px * (0.2 + 0.24 * row) + sin(step * 0.9 + row * 1.7) * px * 0.07))
				RenderingServer.canvas_item_add_polyline(canvas, line, PackedColorArray([Color(rim, 0.38)]), maxf(px * 0.06, 1.0), true)


static func _motif(canvas: RID, kind: String, hub: Vector2, r: float, side: float, tint: Color) -> void:
	var line := r * 0.13
	var shape := PackedVector2Array()
	match kind:
		"star", "flake", "gear":
			var points: int = {"star": 5, "flake": 6, "gear": 8}[kind]
			if kind == "gear":
				for tooth: int in points:
					for bit: Vector2 in [Vector2(-0.3, 0.72), Vector2(-0.2, 1.0), Vector2(0.2, 1.0), Vector2(0.3, 0.72)] as Array[Vector2]:
						shape.append(hub + Vector2.UP.rotated((tooth + bit.x) * TAU / points) * r * bit.y)
				_edged(canvas, shape, tint, line)
				_disc(canvas, hub, r * 0.3, Color(0.35, 0.38, 0.45), line)
				return
			if kind == "flake":
				_disc(canvas, hub, r * 0.95, Color.WHITE, line)
				for arm: int in points:
					var way := Vector2.UP.rotated(arm * TAU / points)
					RenderingServer.canvas_item_add_line(canvas, hub, hub + way * r * 0.72, tint, maxf(r * 0.14, 1.0), true)
					for twig: float in [-0.7, 0.7]:
						RenderingServer.canvas_item_add_line(canvas, hub + way * r * 0.4, hub + way * r * 0.4 + way.rotated(twig) * r * 0.27, tint, maxf(r * 0.1, 1.0), true)
				return
			for tip: int in points * 2:
				shape.append(hub + Vector2.UP.rotated(tip * PI / points) * r * (1.15 if tip % 2 == 0 else 0.55))
			_edged(canvas, shape, tint, line)
		"heart":
			for step: int in 24:
				var turn := step * TAU / 24.0
				shape.append(hub + Vector2(16.0 * pow(sin(turn), 3.0), -(13.0 * cos(turn) - 5.0 * cos(2.0 * turn) - 2.0 * cos(3.0 * turn) - cos(4.0 * turn))) * r / 15.0)
			_edged(canvas, shape, tint, line)
		"leaf":
			for step: int in 10:
				shape.append(hub + Vector2(-1.1 + 2.2 * step / 10.0, -0.55 * sin(PI * step / 10.0)).rotated(-0.7 * side) * r)
			for step: int in 10:
				shape.append(hub + Vector2(1.1 - 2.2 * step / 10.0, 0.55 * sin(PI * step / 10.0)).rotated(-0.7 * side) * r)
			_edged(canvas, shape, tint, line)
			RenderingServer.canvas_item_add_line(canvas, hub + Vector2(-0.9, 0.0).rotated(-0.7 * side) * r, hub + Vector2(0.7, 0.0).rotated(-0.7 * side) * r, tint.darkened(0.4), maxf(line * 0.8, 1.0), true)
		"flame":
			for part: Array in [[1.25, tint], [0.72, Color(1.0, 0.85, 0.25)]]:
				var big := float(part[0]) * r
				var foot := hub + Vector2(0.0, r * 0.75)
				var fire := PackedVector2Array()
				for spot: Vector2 in [Vector2(0.0, 0.0), Vector2(-0.5, -0.12), Vector2(-0.64, -0.5), Vector2(-0.46, -0.95), Vector2(-0.24, -0.78), Vector2(0.06, -1.6), Vector2(0.34, -0.95), Vector2(0.5, -1.1), Vector2(0.64, -0.5), Vector2(0.48, -0.12)] as Array[Vector2]:
					fire.append(foot + Vector2(spot.x * side, spot.y) * big)
				_edged(canvas, fire, part[1], line)
		"crown":
			for spot: Vector2 in [Vector2(-0.85, 0.6), Vector2(-1.0, -0.55), Vector2(-0.45, -0.02), Vector2(0.0, -0.95), Vector2(0.45, -0.02), Vector2(1.0, -0.55), Vector2(0.85, 0.6)] as Array[Vector2]:
				shape.append(hub + spot * r)
			_edged(canvas, shape, tint, line)
			for gem: float in [-0.45, 0.0, 0.45]:
				RenderingServer.canvas_item_add_circle(canvas, hub + Vector2(gem, 0.33) * r, r * 0.13, Color(0.9, 0.15, 0.3), true)
		"bubble":
			for spot: Vector3 in [Vector3(0.0, 0.3, 0.75), Vector3(0.5, -0.55, 0.45), Vector3(-0.35, -0.75, 0.28)] as Array[Vector3]:
				var at := hub + Vector2(spot.x * side, spot.y) * r
				_disc(canvas, at, spot.z * r, tint, line)
				RenderingServer.canvas_item_add_circle(canvas, at + Vector2(-0.3, -0.35) * spot.z * r, spot.z * r * 0.24, Color.WHITE, true)
		"mint":
			_disc(canvas, hub, r * 0.95, Color.WHITE, line)
			for slice: int in 5:
				var wedge := PackedVector2Array([hub])
				for step: int in 5:
					wedge.append(hub + Vector2.UP.rotated((slice + step * 0.125) * TAU / 5.0) * r * 0.86)
				_fill(canvas, wedge, tint, tint)
		"chip":
			_disc(canvas, hub, r * 1.02, tint, line)
			for slice: int in 6:
				var edge := PackedVector2Array()
				for spot: Vector2 in [Vector2(-0.14, 0.66), Vector2(-0.14, 0.98), Vector2(0.14, 0.98), Vector2(0.14, 0.66)] as Array[Vector2]:
					edge.append(hub + Vector2.UP.rotated((slice + spot.x * 1.3) * TAU / 6.0) * r * spot.y)
				_fill(canvas, edge, Color.WHITE, Color.WHITE)
			_disc(canvas, hub, r * 0.56, Color(1.0, 0.96, 0.86), line * 0.7)
			_fill(canvas, PackedVector2Array([hub + Vector2(0.0, -0.4) * r, hub + Vector2(0.29, 0.0) * r, hub + Vector2(0.0, 0.4) * r, hub + Vector2(-0.29, 0.0) * r]), tint, tint)
		"nail":
			_disc(canvas, hub - Vector2(side * r * 0.62, 0.0), r * 0.3, tint, line)
		"bee":
			for wing: float in [-0.35, 0.3]:
				_disc(canvas, hub + Vector2(wing, -0.6) * r, r * 0.38, Color(0.92, 0.97, 1.0), line)
			for step: int in 20:
				shape.append(hub + Vector2(cos(step * TAU / 20.0) * 1.05, sin(step * TAU / 20.0) * 0.66) * r)
			_edged(canvas, shape, tint, line)
			for band: float in [-0.35, 0.15]:
				RenderingServer.canvas_item_add_line(canvas, hub + Vector2(band * side, -0.56) * r, hub + Vector2(band * side, 0.56) * r, _INK, r * 0.24, true)
			RenderingServer.canvas_item_add_circle(canvas, hub + Vector2(0.66 * side, -0.12) * r, r * 0.12, _INK, true)
		"fish":
			_edged(canvas, PackedVector2Array([hub + Vector2(-0.5 * side, 0.0) * r, hub + Vector2(-1.25 * side, -0.55) * r, hub + Vector2(-1.25 * side, 0.55) * r]), tint.darkened(0.15), line)
			for step: int in 20:
				shape.append(hub + Vector2(cos(step * TAU / 20.0) * 0.9 + 0.1 * side, sin(step * TAU / 20.0) * 0.62) * r)
			_edged(canvas, shape, tint, line)
			_disc(canvas, hub + Vector2(0.55 * side, -0.15) * r, r * 0.17, Color.WHITE, line * 0.7)
		"flag":
			_disc(canvas, hub, r * 0.95, Color.WHITE, line)
			for square: int in 4:
				var spot := Vector2(square % 2, floori(square / 2.0))
				RenderingServer.canvas_item_add_rect(canvas, Rect2(hub + (spot - Vector2.ONE) * r * 0.58, Vector2.ONE * r * 0.58), tint if int(spot.x + spot.y) % 2 == 0 else _INK)
		"cherry":
			RenderingServer.canvas_item_add_line(canvas, hub, hub + Vector2(0.4 * side, -1.15) * r, Color(0.3, 0.5, 0.15), maxf(r * 0.16, 1.0), true)
			_disc(canvas, hub, r * 0.72, tint, line)
			RenderingServer.canvas_item_add_circle(canvas, hub + Vector2(-0.24, -0.28) * r, r * 0.16, Color(1.0, 0.8, 0.8), true)
		"note":
			RenderingServer.canvas_item_add_line(canvas, hub + Vector2(0.3, 0.55) * r, hub + Vector2(0.3, -1.05) * r, tint, maxf(r * 0.2, 1.0), true)
			_fill(canvas, PackedVector2Array([hub + Vector2(0.22, -1.1) * r, hub + Vector2(1.0, -0.45) * r, hub + Vector2(0.22, -0.5) * r]), tint, tint)
			_disc(canvas, hub + Vector2(-0.08, 0.55) * r, r * 0.46, tint, line)


static func _disc(canvas: RID, hub: Vector2, r: float, color: Color, line: float) -> void:
	RenderingServer.canvas_item_add_circle(canvas, hub, r + line * 0.6, _INK, true)
	RenderingServer.canvas_item_add_circle(canvas, hub, r - line * 0.3, color, true)
