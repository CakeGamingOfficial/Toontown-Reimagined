extends RefCounted

## The gold ribbon along the bottom of a ToonTask that says what it pays, with a picture of
## the prize popping out of its left end. The words are ToonTasks._poster_reward's, so a new
## sort of reward there needs a row in _PICTURES too. Call draw from a _draw.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const BEAN := preload("res://assets/gui/quests/icons/bean.png")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _CHEESY := preload("res://scenes/toons/cheesy.gd")
## What a boost for each sort of Cog suit is about, and the letter of its department.
const _SUITS: Dictionary = {"Sellbot": "s", "Cashbot": "m", "Lawbot": "l", "Bossbot": "c", "Protobot": "p"}
const _ICON := "res://assets/gui/quests/icons/%s.png"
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
	["The title", preload("res://assets/gui/quests/icons/scroll.png")],
	["Outfit", preload("res://assets/gui/quests/icons/shirt.png")],
	["Lab Coats", preload("res://assets/gui/quests/icons/shirt.png")],
	["EXP for every", preload("res://assets/gui/quests/icons/pie.png")],
	["Doodle trick", preload("res://assets/gui/quests/icons/doodle.png")],
]
## The prize on the blue ribbon, for a task that gives a Know-How point.
const KNOW := "Know-How"
const _TOP := Color(1.0, 0.84, 0.28)
const _LOW := Color(1.0, 0.55, 0.08)
const _TAIL := Color(0.86, 0.38, 0.04)


static func picture(prize: String) -> Texture2D:
	if prize == KNOW:
		return _ICONS.picture("res://assets/gui/know_how/know.png")
	if prize.contains("Carry"):
		return _JAR.art()
	if prize.contains("Badge"):
		return _ICONS.badge()
	if prize.contains("Racing Ticket"):
		return _ICONS.picture(_ICON % "ticket")
	if prize.begins_with("+"):
		return _boost(prize)
	if _is_effect(prize):
		return _ICONS.picture(_ICON % "cheese")
	for row: Array in _PICTURES:
		if prize.contains(String(row[0])):
			return row[1]
	return null


## "Big Head for 1 hour"
static func _is_effect(prize: String) -> bool:
	return prize.contains(" for ") and _CHEESY.NAMES.values().has(prize.get_slice(" for ", 0))


## The picture of a boost, from words such as "+25% Throw experience for 1 hour".
static func _boost(prize: String) -> Texture2D:
	var about := prize.get_slice(" ", 1)
	if about == "jellybeans":
		return BEAN
	if _SUITS.has(about):
		return _ICONS.dept(String(_SUITS[about]))
	if not prize.contains("experience"):
		return _ICONS.COG
	var track := ToonLoadout.TRACK_NAMES.find(about)
	return _ICONS.GAGS[track] if track >= 0 else _ICONS.of({"kind": "exp"})


## Fewer words, for the small cards.
static func brief(prize: String) -> String:
	if prize.begins_with("+"):
		return prize.replace("gag experience", "all gags").replace(" experience", "").replace("Cog suit promotion", "all suits").replace(" for ", ", ")
	if prize.ends_with("Racing Tickets"):
		return prize.replace("Racing ", "")
	if _is_effect(prize):
		return prize.replace(" for ", ", ").replace("minutes", "min")
	if prize.ends_with(" point Laff boost"):
		return "+%d Laff" % prize.to_int()
	return prize.replace("Teleport access to", "Teleport to").replace(" track animation frame", " frame").replace(" track training", " training").replace("A head start at the ", "").replace(" EXP for every gag track", " EXP, all gags").replace("\"", "")


## area is the ribbon's flat front. Its two tails stick out past the ends.
static func draw(on: CanvasItem, area: Rect2, prize: String, words: String) -> void:
	var tall := area.size.y
	if tall < 4.0:
		return
	var rim := maxf(tall * 0.075, 1.5)
	var blue := prize == KNOW
	for side: float in [-1.0, 1.0]:
		var near := area.position.x + tall * 0.5 if side < 0.0 else area.end.x - tall * 0.5
		var far := near + side * tall * 0.95
		var top := area.position.y + tall * 0.2
		var tail := PackedVector2Array([Vector2(near, top), Vector2(far, top), Vector2(far - side * tall * 0.26, top + tall * 0.45), Vector2(far, top + tall * 0.9), Vector2(near, top + tall * 0.9)])
		on.draw_colored_polygon(tail, Color(0.1, 0.34, 0.75) if blue else _TAIL)
		tail.append(tail[0])
		on.draw_polyline(tail, _ART.INK, rim, true)
	_ART.shape(on, area, tall * 0.24, Color(0.5, 0.83, 1.0) if blue else _TOP, Color(0.14, 0.5, 0.95) if blue else _LOW, _ART.INK, rim)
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


## The gold ribbon, and the blue one beside it when the task also gives a Know-How point.
static func draw_both(on: CanvasItem, area: Rect2, prize: String, words: String, know: bool) -> void:
	if not know:
		draw(on, area, prize, words)
		return
	var tall := area.size.y
	# Room for the tails and the picture between the two.
	var side := maxf(area.size.x * 0.2, tall * 2.3)
	draw(on, Rect2(area.position, Vector2(area.size.x - side - tall * 1.6, tall)), prize, words)
	draw(on, Rect2(area.end.x - side, area.position.y, side, tall), KNOW, "+1")
