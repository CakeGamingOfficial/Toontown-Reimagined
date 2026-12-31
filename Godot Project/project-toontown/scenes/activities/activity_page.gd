extends "res://scenes/shticker/book_sheet.gd"

## The Activity Levels page of the Shticker Book. Racing, golf and fishing each have a card
## with the level, how far the next one is, the Laff points on the way, and what gives experience.

const _LEVELS := preload("res://scenes/activities/activity_levels.gd")
const _LOOK := preload("res://scenes/activities/level_art.gd")
const _GOLF := preload("res://scenes/golf/golf_records.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _HEART := preload("res://assets/gui/quests/icons/laff.png")
const _HOW := {
	_LEVELS.RACING: "The faster your time and the better your place, the more experience you earn. Records give extra.",
	_LEVELS.GOLF: "Every hole you play earns experience, and a better score earns more. Long rounds add up!",
	_LEVELS.FISHING: "The rarer the fish, the more experience you earn. The first of each kind counts double.",
}

var _cards: Array[Sketch] = []


static func tab_icon() -> Texture2D:
	return load("res://assets/gui/shticker/pages/levels.png")


func _init() -> void:
	build("ActivityLevels", [["Levels", tab_icon(), Color(0.98, 0.6, 0.2), "Activity Levels"]])
	for which: String in _LEVELS.ALL:
		var card := Sketch.new(_draw_card.bind(which))
		sheets[0].add_child(card)
		_cards.append(card)


func seat() -> void:
	var wide := room.size.x / float(_cards.size())
	for at: int in _cards.size():
		_cards[at].put(Rect2(room.position + Vector2(wide * float(at) + 2.0, 0.0), Vector2(wide - 5.0, room.size.y)))


func fill() -> void:
	_LEVELS.settle()
	for card: Sketch in _cards:
		card.queue_redraw()


func _draw_card(on: Sketch, which: String) -> void:
	var tint: Color = _LOOK.TINTS[which]
	panel(on, tint)
	var wide := on.size.x
	var tall := on.size.y
	var middle := wide * 0.5
	var points := _LEVELS.points(which)
	var level := _LEVELS.level_at(points)
	ART.fit(on, String(_LEVELS.NAMES[which]), Vector2(middle, tall * 0.055), int(px * 1.5), wide - 24.0, tint.darkened(0.45))
	_LOOK.badge(on, which, level, Vector2(middle, tall * 0.205), minf(tall * 0.1, wide * 0.2))
	ART.fit(on, "Level %d" % level, Vector2(middle, tall * 0.37), int(px * 1.35), wide - 24.0, FORM.INK)
	_LOOK.bar(on, which, points, Rect2(20.0, tall * 0.405, wide - 43.0, px * 0.9))
	ART.fit(on, _LOOK.bar_words(points), Vector2(middle, tall * 0.475), int(px * 0.95), wide - 24.0, Color(FORM.INK, 0.8))
	rule(on, tall * 0.51, tint)
	var y := tall * 0.55
	for mark: int in _LEVELS.LAFF_LEVELS:
		var won := level >= mark
		var side := px * 1.5
		on.draw_texture_rect(_HEART, Rect2(14.0, y - side * 0.5, side, side), false, Color.WHITE if won else Color(1.0, 1.0, 1.0, 0.4))
		var ink := FORM.INK if won else Color(FORM.INK, 0.65)
		ART.fit(on, "Level %d: +1 Laff" % mark, Vector2(20.0 + side, y), px, wide - side - px * 2.0 - 40.0, ink, 0.0)
		if won:
			check(on, Vector2(wide - 14.0 - px * 0.8, y), px * 0.62)
		y += px * 1.75
	y -= px * 0.7
	rule(on, y, tint)
	y += px * 0.95
	for row: Array in _stats(which):
		y = pair(on, String(row[0]), str(row[1]), y, int(px * 0.95), Color(FORM.INK, 0.85))
	y -= px * 0.4
	rule(on, y, tint)
	prose(on, String(_HOW[which]), Rect2(12.0, y + 3.0, wide - 27.0, tall - y - 13.0), int(px * 0.92), Color(FORM.INK, 0.8))


func _stats(which: String) -> Array:
	match which:
		_LEVELS.RACING:
			var races := KartGarage.history()
			return [["Races qualified", int(races[0]) + int(races[1]) + int(races[2])], ["Races won", int(races[3]) + int(races[4]) + int(races[5])]]
		_LEVELS.GOLF:
			var rounds := _GOLF.history()
			return [["Rounds finished", rounds[0]], ["Holes in one", rounds[2]]]
	return [["Kinds of fish", "%d of %d" % [_TANK.collected(), _TANK.TOTAL]], ["Fish trophies", "%d of %d" % [_TANK.trophies(), _TANK.TROPHY_NAME.size()]]]
