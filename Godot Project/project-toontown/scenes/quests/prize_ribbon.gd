extends RefCounted

## The gold ribbon along the bottom of a ToonTask that says what it pays, with a picture of
## the prize popping out of its left end. The words are ToonTasks._poster_reward's, so a new
## sort of reward there needs a row in _PICTURES too. Call draw from a _draw.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const BEAN := preload("res://assets/gui/quests/icons/bean.png")
## The first row whose words are in the reward wins, so the longer ones come first.
const _PICTURES: Array[Array] = [
	["Laff boost", preload("res://assets/gui/quests/icons/laff.png")],
	["Teleport access", preload("res://assets/gui/quests/icons/hole.png")],
	["ToonTasks", preload("res://assets/gui/quests/icons/scroll.png")],
	["animation frame", preload("res://assets/gui/quests/icons/film.png")],
	["training", preload("res://assets/gui/quests/icons/pie.png")],
	["Clothing", preload("res://assets/gui/quests/icons/shirt.png")],
	["jellybean", BEAN],
	["bot ", preload("res://assets/gui/quests/icons/part.png")],
	["Pouch", preload("res://assets/gui/quests/icons/bag.png")],
	["Bag", preload("res://assets/gui/quests/icons/bag.png")],
	["Backpack", preload("res://assets/gui/quests/icons/bag.png")],
]
const _TOP := Color(1.0, 0.84, 0.28)
const _LOW := Color(1.0, 0.55, 0.08)
const _TAIL := Color(0.86, 0.38, 0.04)


static func picture(prize: String) -> Texture2D:
	if prize.contains("Carry"):
		return _JAR.art()
	for row: Array in _PICTURES:
		if prize.contains(String(row[0])):
			return row[1]
	return null


## Fewer words, for the small cards.
static func brief(prize: String) -> String:
	if prize.ends_with(" point Laff boost"):
		return "+%d Laff" % prize.to_int()
	return prize.replace("Teleport access to", "Teleport to").replace(" track animation frame", " frame").replace(" track training", " training").replace("\"", "")


## area is the ribbon's flat front. Its two tails stick out past the ends.
static func draw(on: CanvasItem, area: Rect2, prize: String, words: String) -> void:
	var tall := area.size.y
	if tall < 4.0:
		return
	var rim := maxf(tall * 0.075, 1.5)
	for side: float in [-1.0, 1.0]:
		var near := area.position.x + tall * 0.5 if side < 0.0 else area.end.x - tall * 0.5
		var far := near + side * tall * 0.95
		var top := area.position.y + tall * 0.2
		var tail := PackedVector2Array([Vector2(near, top), Vector2(far, top), Vector2(far - side * tall * 0.26, top + tall * 0.45), Vector2(far, top + tall * 0.9), Vector2(near, top + tall * 0.9)])
		on.draw_colored_polygon(tail, _TAIL)
		tail.append(tail[0])
		on.draw_polyline(tail, _ART.INK, rim, true)
	_ART.shape(on, area, tall * 0.24, _TOP, _LOW, _ART.INK, rim)
	var shine := Rect2(area.position + Vector2(tall * 0.2, tall * 0.13), Vector2(area.size.x - tall * 0.4, tall * 0.2))
	_ART.blob(on, shine, shine.size.y * 0.5, Color(1.0, 1.0, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.1))
	var left := area.position.x + tall * 0.25
	var icon := picture(prize)
	if icon != null:
		var side := tall * 1.55
		on.draw_texture_rect(icon, Rect2(Vector2(area.position.x + tall * 0.35 - side * 0.5, area.get_center().y - side * 0.54), Vector2.ONE * side), false)
		left = area.position.x + tall * 1.12
	var room := area.end.x - tall * 0.25 - left
	_ART.write(on, words, Vector2(left + room * 0.5, area.get_center().y), int(tall * 0.68), room, Color.WHITE, _ART.INK, maxi(int(tall * 0.24), 3))
