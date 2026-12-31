extends RefCounted

## The round level badge for racing, golf or fishing: its picture, with the level under it.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _LEVELS := preload("res://scenes/activities/activity_levels.gd")
const PICTURES := {
	_LEVELS.RACING: preload("res://assets/gui/quests/icons/kart.png"),
	_LEVELS.GOLF: preload("res://assets/gui/quests/icons/golf.png"),
	_LEVELS.FISHING: preload("res://assets/gui/quests/icons/fish.png"),
}
const TINTS := {
	_LEVELS.RACING: Color(0.95, 0.36, 0.32),
	_LEVELS.GOLF: Color(0.3, 0.75, 0.42),
	_LEVELS.FISHING: Color(0.22, 0.6, 0.96),
}


static func badge(on: CanvasItem, which: String, level: int, hub: Vector2, by: float) -> void:
	var tint: Color = TINTS[which]
	_ART.medal(on, hub, by, tint.lightened(0.35), null, 0.0)
	var picture: Texture2D = PICTURES[which]
	var art := picture.get_size()
	art *= by * 1.35 / maxf(art.x, art.y)
	on.draw_texture_rect(picture, Rect2(hub - art * 0.5 - Vector2(0.0, by * 0.1), art), false)
	var plate := Rect2(hub + Vector2(-by * 0.5, by * 0.5), Vector2(by, by * 0.62))
	_ART.shape(on, plate, by * 0.28, tint.lightened(0.15), tint.darkened(0.2), _ART.INK, maxf(by * 0.06, 1.5))
	_ART.write(on, str(level), plate.get_center(), int(by * 0.52), by, Color.WHITE, _ART.INK, int(by * 0.13))


## A bar of experience, from the start of this level to the next one.
static func bar(on: CanvasItem, which: String, points: int, tube: Rect2) -> void:
	var part := _LEVELS.progress(points)
	_ART.bar(on, tube, float(part.x) / float(part.y), 0.0, TINTS[which])


static func bar_words(points: int) -> String:
	var now := _LEVELS.level_at(points)
	if now >= _LEVELS.TOP:
		return "Top level reached!"
	var part := _LEVELS.progress(points)
	return "%d of %d to level %d" % [part.x, part.y, now + 1]
