extends RefCounted

## The picture of an achievement. Cogs and bosses are photographed once by cog_faces.gd, so
## theirs can take a moment to show up.

const _MAP := preload("res://scenes/shticker/map_places.gd")
const _LAND := preload("res://assets/gui/worldmap/land.webp")
const _FACES := preload("res://scenes/cogs/cog_faces.gd")

## A picture that nothing holds on to is thrown away right after it is drawn.
static var _held := {}


static func picture(art: String) -> Texture2D:
	if art.begins_with("res://"):
		if not _held.has(art):
			_held[art] = load(art) as Texture2D
		return _held[art]
	if _FACES.kept(art) == null:
		_FACES.ask(art)
	return _FACES.kept(art)


static func waiting(art: String) -> bool:
	return _is_cog(art) and _FACES.kept(art) == null and not _FACES.missing(art)


static func _is_cog(art: String) -> bool:
	return not art.begins_with("map_") and not art.begins_with("res://")


## A round piece of the painted map, with the place in the middle.
static func _draw_place(on: CanvasItem, zone: int, hub: Vector2, side: float, ink: Color) -> void:
	var box := _MAP.area(zone)["box"] as Rect2
	var wide := maxf(box.size.x, box.size.y)
	var spot := Rect2(box.get_center() - Vector2.ONE * wide * 0.5, Vector2.ONE * wide)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for step: int in 32:
		var way := Vector2.from_angle(step * TAU / 32.0) * 0.5
		points.append(hub + way * side)
		uvs.append((spot.get_center() + way * wide) / _MAP.SHEET)
	on.draw_colored_polygon(points, ink, uvs, _LAND)


## Keeps its shape inside a circle.
static func draw(on: CanvasItem, art: String, hub: Vector2, side: float, ink := Color.WHITE) -> void:
	if art.begins_with("map_"):
		_draw_place(on, art.trim_prefix("map_").to_int(), hub, side * 1.13, ink)
		return
	var shown := picture(art)
	if shown == null:
		return
	var shape := shown.get_size()
	var fit := shape * (side / maxf(maxf(shape.x, shape.y), 1.0))
	on.draw_texture_rect(shown, Rect2(hub - fit * 0.5, fit), false, ink)
