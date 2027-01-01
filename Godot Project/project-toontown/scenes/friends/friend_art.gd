extends RefCounted

## The colors and small drawn pictures of the friends list, the Toon card and their
## questions. No picture files are used. Call these from a _draw.

const ART := preload("res://scenes/shticker/card_art.gd")
const BLUE := Color(0.16, 0.53, 0.9)
const RED := Color(0.95, 0.33, 0.2)
const GREEN := Color(0.27, 0.74, 0.25)
const ORANGE := Color(1.0, 0.6, 0.12)
const YELLOW := Color(1.0, 0.87, 0.2)
const PINK := Color(0.97, 0.36, 0.6)
const PURPLE := Color(0.58, 0.4, 0.9)
const TEAL := Color(0.1, 0.68, 0.7)
const GREY := Color(0.62, 0.62, 0.68)
const INK := Color(0.12, 0.16, 0.38)

const _ZONES := preload("res://scenes/places/zone_title.gd")

## The list and the cards are drawn over the other cards on the screen.
const ABOVE := 38

static var _named: Dictionary = {}


## How many pixels one step is, for sizes meant for a window 720 pixels tall. Handheld
## Mode makes it bigger, as long as `tall` steps still fit in the window.
static func step(view: Vector2, tall: float) -> float:
	var settings := preload("res://scenes/shticker/ui_settings.gd")
	return minf(view.y / 720.0 * settings.size_up(), view.y * 0.97 / tall)


## The Shticker Book fills the screen, so the list and the cards make way for it.
static func reading(piece: Node) -> bool:
	var book := piece.get_parent().get_node_or_null("ShtickerBook") if piece.get_parent() != null else null
	return book != null and book.has_method("is_open") and bool(book.call("is_open"))


static func banner(on: CanvasItem, words: String, area: Rect2, tint: Color, k: float) -> void:
	var dark := tint.darkened(0.35)
	ART.blob(on, Rect2(area.position + Vector2(0.0, 2.0 * k), area.size), area.size.y * 0.5, Color(0.0, 0.0, 0.0, 0.3), Color(0.0, 0.0, 0.0, 0.3))
	ART.blob(on, area, area.size.y * 0.5, dark, dark)
	ART.blob(on, area.grow(-3.0 * k), area.size.y * 0.5 - 3.0 * k, tint.lightened(0.15), tint)
	ART.write(on, words, area.get_center(), int(21.0 * k), area.size.x - 30.0 * k, YELLOW, tint.darkened(0.7), int(6.0 * k))


## One of the small pictures, centered on a point. `r` is about half its width.
static func icon(on: CanvasItem, kind: String, hub: Vector2, r: float, ink := Color.WHITE) -> void:
	match kind:
		"friend":
			_head(on, hub - Vector2(0.18, 0.0) * r, r * 0.8, ink)
			_cross(on, hub + Vector2(0.62, 0.5) * r, r * 0.4, ink, true)
		"remove":
			_head(on, hub - Vector2(0.18, 0.0) * r, r * 0.8, ink)
			_cross(on, hub + Vector2(0.62, 0.5) * r, r * 0.4, ink, false)
		"pair":
			_head(on, hub + Vector2(0.42, -0.14) * r, r * 0.62, ink.darkened(0.15))
			_head(on, hub + Vector2(-0.32, 0.12) * r, r * 0.74, ink)
		"goto":
			for part: int in 2:
				var x := (float(part) - 0.75) * 0.8 * r
				on.draw_polyline(PackedVector2Array([hub + Vector2(x, -0.55 * r), hub + Vector2(x + 0.55 * r, 0.0), hub + Vector2(x, 0.55 * r)]), ink, r * 0.32, true)
		"whisper":
			on.draw_colored_polygon(PackedVector2Array([hub + Vector2(-0.45, 0.2) * r, hub + Vector2(-0.55, 0.9) * r, hub + Vector2(0.1, 0.4) * r]), ink)
			ART.blob(on, Rect2(hub + Vector2(-0.9, -0.7) * r, Vector2(1.8, 1.2) * r), r * 0.5, ink, ink)
			for dot: int in 3:
				on.draw_circle(hub + Vector2((dot - 1) * 0.42, -0.1) * r, r * 0.13, INK, true, -1.0, true)
		"heart":
			for side: float in [-1.0, 1.0]:
				on.draw_circle(hub + Vector2(side * 0.36, -0.25) * r, r * 0.42, ink, true, -1.0, true)
			on.draw_colored_polygon(PackedVector2Array([hub + Vector2(-0.72, -0.05) * r, hub + Vector2(0.0, -0.3) * r, hub + Vector2(0.72, -0.05) * r, hub + Vector2(0.0, 0.8) * r]), ink)
		"ignore":
			on.draw_arc(hub, r * 0.66, 0.0, TAU, 32, ink, r * 0.26, true)
			on.draw_line(hub + Vector2(-0.44, -0.44) * r, hub + Vector2(0.44, 0.44) * r, ink, r * 0.26, true)
		"details":
			on.draw_circle(hub + Vector2(0.0, -0.6) * r, r * 0.2, ink, true, -1.0, true)
			ART.blob(on, Rect2(hub + Vector2(-0.17, -0.25) * r, Vector2(0.34, 1.05) * r), r * 0.15, ink, ink)
		"guild":
			# A shield with a star on it.
			var shield := PackedVector2Array()
			for point: Vector2 in [Vector2(0.0, -0.95), Vector2(0.8, -0.65), Vector2(0.78, 0.1), Vector2(0.5, 0.6), Vector2(0.0, 0.98), Vector2(-0.5, 0.6), Vector2(-0.78, 0.1), Vector2(-0.8, -0.65)]:
				shield.append(hub + point * r)
			on.draw_colored_polygon(shield, ink)
			var star := PackedVector2Array()
			for tip: int in 10:
				star.append(hub + Vector2.UP.rotated(tip * PI / 5.0) * r * (0.55 if tip % 2 == 0 else 0.24))
			on.draw_colored_polygon(star, INK)
		"look":
			# A film camera, seen from the side.
			ART.blob(on, Rect2(hub + Vector2(-0.85, -0.45) * r, Vector2(1.15, 1.05) * r), r * 0.22, ink, ink)
			on.draw_colored_polygon(PackedVector2Array([hub + Vector2(0.38, 0.0) * r, hub + Vector2(0.9, -0.4) * r, hub + Vector2(0.9, 0.55) * r]), ink)
			on.draw_circle(hub + Vector2(-0.28, 0.07) * r, r * 0.24, INK, true, -1.0, true)
		"yes":
			on.draw_polyline(PackedVector2Array([hub + Vector2(-0.6, 0.05) * r, hub + Vector2(-0.15, 0.5) * r, hub + Vector2(0.62, -0.5) * r]), ink, r * 0.34, true)
		"no":
			on.draw_line(hub + Vector2(-0.45, -0.45) * r, hub + Vector2(0.45, 0.45) * r, ink, r * 0.34, true)
			on.draw_line(hub + Vector2(0.45, -0.45) * r, hub + Vector2(-0.45, 0.45) * r, ink, r * 0.34, true)


## A round little bear face.
static func _head(on: CanvasItem, hub: Vector2, r: float, ink: Color) -> void:
	for side: float in [-1.0, 1.0]:
		on.draw_circle(hub + Vector2(side * 0.56, -0.55) * r, r * 0.3, ink, true, -1.0, true)
	on.draw_circle(hub, r * 0.8, ink, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		on.draw_circle(hub + Vector2(side * 0.27, -0.16) * r, r * 0.12, INK, true, -1.0, true)
	on.draw_arc(hub + Vector2(0.0, 0.08) * r, r * 0.36, 0.35, PI - 0.35, 12, INK, r * 0.12, true)


static func _cross(on: CanvasItem, hub: Vector2, r: float, ink: Color, plus: bool) -> void:
	on.draw_circle(hub, r * 1.2, INK, true, -1.0, true)
	on.draw_line(hub - Vector2(r * 0.7, 0.0), hub + Vector2(r * 0.7, 0.0), ink, r * 0.45, true)
	if plus:
		on.draw_line(hub - Vector2(0.0, r * 0.7), hub + Vector2(0.0, r * 0.7), ink, r * 0.45, true)


## Where a Toon is, in the words the game uses for that place. Empty when they are away.
## Green for playing, yellow for away, and grey for not here.
static func dot(online: bool, away: bool) -> Color:
	if not online:
		return GREY
	return Color(1.0, 0.72, 0.1) if away else Color(0.16, 0.75, 0.2)


static func place_of(where: Dictionary) -> String:
	if where.is_empty():
		return ""
	var place := String(where.get("place", "")).get_slice("?", 0)
	if not _named.has(place):
		_named[place] = _name_place(place)
	var found := String(_named[place])
	return found if found != "" else String(where.get("spot", "")).replace("_", " ").capitalize()


static func _name_place(place: String) -> String:
	if place == "":
		return ""
	var text := String(_ZONES.caption(place).get("text", ""))
	var hood := text.get_slice("\n", 0)
	# A playground's second line is "Playground". A street keeps its own name.
	if not place.contains("/streets/") or text.get_slice("\n", 1) == "":
		return hood
	return "%s, %s" % [text.get_slice("\n", 1), hood]
