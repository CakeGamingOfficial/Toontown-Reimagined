extends Control

## A booster the guild has running, on the Guild page. Hovering over it tells how long is left.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _PICTURES: Dictionary[String, Texture2D] = {
	_BOOSTS.BEANS: preload("res://assets/gui/quests/icons/jar.png"),
	_BOOSTS.PROMOTION: preload("res://assets/gui/quests/icons/cog.png"),
	_BOOSTS.GAGS: preload("res://assets/gui/quests/icons/pie.png"),
}

var booster := ""


func _init(kind: String) -> void:
	booster = kind
	# The hint only opens for something that has words. _get_tooltip gives the real ones.
	tooltip_text = _BOOSTS.title(kind)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _get_tooltip(_at: Vector2) -> String:
	return "%s\n%s of play time left" % [_BOOSTS.title(booster), _BOOSTS.time_left(booster)]


func _draw() -> void:
	var hub := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	_ART.medal(self, hub, r * 0.88, Color(1.0, 0.82, 0.3), null, 0.0)
	var picture := _PICTURES[booster]
	var shape := picture.get_size()
	var fit := shape * (r * 1.4 / maxf(maxf(shape.x, shape.y), 1.0))
	draw_texture_rect(picture, Rect2(hub - fit * 0.5, fit), false)
	_ART.write(self, "2x", hub + Vector2(r * 0.42, r * 0.62), int(r * 0.85), size.x, Color.WHITE, _ART.INK, maxi(int(r * 0.3), 3))
