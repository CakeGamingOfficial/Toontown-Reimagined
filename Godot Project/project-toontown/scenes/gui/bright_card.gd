extends RefCounted

## The cream card with an orange rim that the house and garden screens are drawn on.
## Call these from a _draw.

const LOOK := preload("res://scenes/friends/friend_art.gd")
const PAPER := Color(1.0, 0.98, 0.91)
const RIM := Color(0.55, 0.32, 0.12)
const _BEAN := preload("res://assets/gui/quests/jellybean.png")


static func frame(on: CanvasItem, area: Rect2, title: String, tint: Color, k: float) -> void:
	var shade := Color(0.0, 0.0, 0.0, 0.3)
	LOOK.ART.blob(on, Rect2(area.position + Vector2(0.0, 4.0 * k), area.size), 20.0 * k, shade, shade)
	LOOK.ART.blob(on, area, 20.0 * k, RIM, RIM)
	LOOK.ART.blob(on, area.grow(-3.0 * k), 17.0 * k, Color(1.0, 0.8, 0.36), Color(0.96, 0.6, 0.2))
	sheet(on, Rect2(area.position + Vector2(9.0, 56.0) * k, area.size - Vector2(18.0, 65.0) * k), k)
	var wide := minf(area.size.x - 116.0 * k, 420.0 * k)
	LOOK.banner(on, title, Rect2(area.position + Vector2((area.size.x - wide) * 0.5, 10.0 * k), Vector2(wide, 38.0 * k)), tint, k)


static func sheet(on: CanvasItem, area: Rect2, k: float) -> void:
	LOOK.ART.blob(on, area, 13.0 * k, PAPER, Color(0.98, 0.93, 0.8))


## A small white box for one thing on the card.
static func slot(on: CanvasItem, area: Rect2, rim: Color, k: float) -> void:
	LOOK.ART.blob(on, area, 12.0 * k, rim, rim)
	LOOK.ART.blob(on, area.grow(-3.0 * k), 10.0 * k, Color.WHITE, Color(0.97, 0.91, 0.77))


static func bean(on: CanvasItem, hub: Vector2, side: float) -> void:
	on.draw_texture_rect(_BEAN, Rect2(hub - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


## Words on as many lines as they need, made smaller until they fit the box.
static func wrap(on: CanvasItem, words: String, area: Rect2, px: int, ink: Color) -> void:
	if px < 1 or area.size.x < 4.0:
		return
	var font := ToonGui.font()
	var size := px
	var tall := Vector2.ZERO
	while true:
		tall = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, size)
		var widest := 0.0
		for word in words.split(" "):
			widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if size <= 7 or (tall.y <= area.size.y and widest <= area.size.x):
			break
		size -= 1
	var top := area.position.y + (area.size.y - tall.y) * 0.5 + font.get_ascent(size)
	on.draw_multiline_string(font, Vector2(area.position.x, top), words, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, size, -1, ink)
