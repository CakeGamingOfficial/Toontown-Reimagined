extends RefCounted

## How a status effect looks. What a Cog does to itself or to the Toons is a steel gear, rivets
## and typewriter words, like its battle card. What the Toons do to a Cog is a splat of bright
## paint. The badges are pictures in assets/gui/effects. Call the drawing from a _draw.

const _FOLDER := "res://assets/gui/effects/%s.png"
## A badge's frame is this much of its picture. The rest is room for what sticks out.
const _FRAME := 0.82
const INK := Color(0.09, 0.09, 0.12)
const STEEL := Color(0.6, 0.63, 0.68)
const PALE := Color(0.88, 0.91, 0.95)
## Everything that is not on this list is a Cog's own doing.
const BY_TOONS: PackedStringArray = ["", "lured", "trapped", "frozen", "shrunk", "task", "undug", "off_beat", "overruled", "paid", "lights_on", "cracked", "no_help", "trial_cut", "short_out", "washed_up", "crack_up", "achoo", "lost_keys"]

static var _badges: Dictionary = {}


static func is_cog(kind: String) -> bool:
	return not kind in BY_TOONS


## The badge of an effect. Some have a picture of their own to go on it, like the gag that
## set the trap.
static func badge(on: CanvasItem, kind: String, at: Vector2, radius: float, art: Texture2D) -> void:
	var side := radius * 2.0 / _FRAME
	on.draw_texture_rect(_badge_of(kind), Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
	if art != null:
		var shape := art.get_size()
		var fit := shape * (radius * 1.45 / maxf(shape.x, shape.y))
		on.draw_texture_rect(art, Rect2(at - fit * 0.5, fit), false)


## A kind without a badge gets the empty one.
static func _badge_of(kind: String) -> Texture2D:
	if not _badges.has(kind):
		var path := _FOLDER % kind
		_badges[kind] = load(path if kind != "" and ResourceLoader.exists(path) else _FOLDER % "toon") as Texture2D
	return _badges[kind]


## A riveted steel plate with a pale middle to write on. `u` is the size of one step.
static func plate(on: CanvasItem, area: Rect2, tint: Color, u: float) -> void:
	on.draw_colored_polygon(_cut(Rect2(area.position + Vector2(2.0, 5.0) * u, area.size), 11.0 * u), Color(0.0, 0.0, 0.0, 0.35))
	on.draw_colored_polygon(_cut(area.grow(2.0 * u), 12.0 * u), INK)
	_metal(on, _cut(area, 11.0 * u), STEEL.lightened(0.35), STEEL.darkened(0.3))
	var inside := area.grow(-6.0 * u)
	on.draw_colored_polygon(_cut(inside.grow(1.5 * u), 7.0 * u), tint.darkened(0.35))
	_metal(on, _cut(inside, 6.0 * u), PALE.lightened(0.4), PALE.darkened(0.12))
	rivets(on, area, u)


static func rivets(on: CanvasItem, area: Rect2, u: float) -> void:
	var by := 8.0 * u
	for corner: Vector2 in [area.position + Vector2(by, by), Vector2(area.end.x - by, area.position.y + by), area.end - Vector2(by, by), Vector2(area.position.x + by, area.end.y - by)]:
		on.draw_circle(corner, 3.4 * u, INK, true, -1.0, true)
		on.draw_circle(corner, 2.5 * u, STEEL.lightened(0.3), true, -1.0, true)
		on.draw_circle(corner - Vector2(0.7, 0.8) * u, u, Color.WHITE, true, -1.0, true)


## The steel edge and pale middle for a panel that sizes itself.
static func panel() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PALE
	box.border_color = STEEL
	box.set_border_width_all(6)
	box.set_corner_radius_all(13)
	# One step in a corner cuts it straight, like the plates.
	box.corner_detail = 1
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0.0, 3.0)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, 19.0)
	return box


static func _metal(on: CanvasItem, shape: PackedVector2Array, top: Color, bottom: Color) -> void:
	var high := shape[0].y
	var low := shape[5].y
	var colors := PackedColorArray()
	for point: Vector2 in shape:
		colors.append(top.lerp(bottom, (point.y - high) / maxf(low - high, 0.01)))
	on.draw_polygon(shape, colors)


## A box with its corners cut off.
static func _cut(area: Rect2, by: float) -> PackedVector2Array:
	var a := area.position
	var b := area.end
	return PackedVector2Array([Vector2(a.x + by, a.y), Vector2(b.x - by, a.y), Vector2(b.x, a.y + by), Vector2(b.x, b.y - by), Vector2(b.x - by, b.y), Vector2(a.x + by, b.y), Vector2(a.x, b.y - by), Vector2(a.x, a.y + by)])
