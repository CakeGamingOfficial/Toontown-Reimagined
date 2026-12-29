extends Control

## Small bright cards that each count one thing: Points and Flips in the Toon Memory
## Game, and Treasures Retrieved in Treasure Dive.

const _ART := preload("res://scenes/shticker/card_art.gd")

## One entry per card: area (Rect2 whose position is its middle, in aspect2d units), title
## (String), tint, ink (Colors) and count (int). A card with room stacks the count under the title.
var cards: Array[Dictionary] = []

var _pop: Array[float] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func add(area: Rect2, title: String, tint: Color, ink: Color) -> void:
	cards.append({"area": area, "title": title, "tint": tint, "ink": ink, "count": 0})
	_pop.append(0.0)


func set_count(index: int, count: int) -> void:
	if int(cards[index]["count"]) != count:
		cards[index]["count"] = count
		_pop[index] = 1.0
		queue_redraw()


func set_ink(index: int, ink: Color) -> void:
	cards[index]["ink"] = ink
	queue_redraw()


func _process(delta: float) -> void:
	for index: int in _pop.size():
		if _pop[index] > 0.0:
			_pop[index] = maxf(_pop[index] - delta / 0.2, 0.0)
			queue_redraw()


func _draw() -> void:
	var unit := size.y * 0.5
	if unit < 1.0:
		return
	for index: int in cards.size():
		var card := cards[index]
		var area: Rect2 = card["area"]
		var room := area.size * unit
		var box := Rect2(size * 0.5 + Vector2(area.position.x, -area.position.y) * unit - room * 0.5, room)
		_ART.card(self, box, unit * 0.04, card["tint"], unit * 0.014)
		var hub := box.get_center()
		var swell := 1.0 + 0.3 * _pop[index]
		var count := str(int(card["count"]))
		if area.size.y < 0.2:
			_ART.write(self, String(card["title"]), Vector2(box.position.x + unit * 0.04, hub.y), int(unit * 0.078), room.x * 0.58, _ART.INK, Color.TRANSPARENT, 0, 0.0)
			_ART.write(self, count, Vector2(box.end.x - unit * 0.045, hub.y), int(unit * 0.088 * swell), room.x * 0.32, card["ink"], Color.TRANSPARENT, 0, 1.0)
			continue
		var lines := String(card["title"]).split("\n")
		for line: int in lines.size():
			_ART.write(self, lines[line], Vector2(hub.x, box.position.y + unit * (0.062 + 0.055 * line)), int(unit * 0.056), room.x * 0.86, _ART.INK)
		_ART.write(self, count, Vector2(hub.x, box.end.y - unit * 0.07), int(unit * 0.105 * swell), room.x * 0.8, card["ink"])
