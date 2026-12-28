extends "res://scenes/shticker/book_sheet.gd"

## GardenPage. The basket lists the picked flowers and what they are worth, with the
## shovel and the watering can beside it. The album has a card for each kind of flower and
## the jellybean recipe of every one that was grown. Specials are used from their own tab.

const _GARDEN := preload("res://scenes/estate/garden.gd")
const _BASKET := preload("res://assets/gui/shticker/flower_basket.png")
const _LEAF := Color(0.5, 0.72, 0.2)
const _ROSE := Color(0.94, 0.45, 0.62)
const _AMBER := Color(0.95, 0.66, 0.2)
const _TEAL := Color(0.25, 0.7, 0.62)
const _METALS: Array[Color] = [BRONZE, SILVER, GOLD, Color(0.55, 0.88, 0.95)]
const _LETTERS := "RGOVBPYCS"
const _BEAN: Array[Color] = [
	Color(1.0, 0.18, 0.18), Color(0.25, 0.85, 0.25), Color(1.0, 0.6, 0.1), Color(0.62, 0.25, 0.9),
	Color(0.2, 0.35, 1.0), Color(1.0, 0.65, 0.8), Color(1.0, 0.92, 0.2), Color(0.3, 0.92, 0.95), Color(0.8, 0.8, 0.84),
]
const _PETALS := {
	"red": Color(0.9, 0.22, 0.22), "orange": Color(0.98, 0.52, 0.08), "violet": Color(0.58, 0.32, 0.95),
	"blue": Color(0.36, 0.45, 1.0), "pink": Color(0.98, 0.56, 0.78), "yellow": Color(1.0, 0.85, 0.3),
	"white": Color(1.0, 1.0, 1.0), "green": Color(0.45, 0.82, 0.45),
}

var _basket := Shelf.new()
var _count: Sketch
var _empty: Sketch
var _flower: Sketch
var _tools: Sketch
var _kinds: Array[Tile] = []
var _recipes: Sketch
var _album_line: Sketch
var _prizes: Array[Tile] = []
var _prize_line: Sketch
var _bags := Shelf.new()
var _bag: Sketch
var _use := FORM.Push.new("Use It", FORM.GREEN)
var _picked := 0
var _kind := 0
var _special := 0
var _answer := ""
var _catalog: Array = []


func _init() -> void:
	build("Gardening", [
		["Basket", FORM.icon("basket"), _LEAF, "Flower Basket"],
		["Album", FORM.icon("album"), _ROSE, "Flower Album"],
		["Trophies", FORM.icon("trophy"), _AMBER, "Gardening Trophies"],
		["Specials", FORM.icon("sack"), _TEAL, "Gardening Specials"],
	])
	_catalog = _GARDEN.species_catalog()
	_count = _add(0, _draw_count)
	sheets[0].add_child(_basket)
	for at: int in _GARDEN.basket_max():
		var tile := Tile.new(_LEAF, _draw_row, at)
		tile.pressed.connect(_pick.bind(at))
		_basket.add(tile)
	_empty = _add(0, _draw_empty)
	_flower = _add(0, _draw_flower_card)
	_tools = _add(0, _draw_tools)
	for at: int in _catalog.size():
		var tile := Tile.new(_ROSE, _draw_kind, at)
		tile.pressed.connect(_choose.bind(at))
		sheets[1].add_child(tile)
		_kinds.append(tile)
	_recipes = _add(1, _draw_recipes)
	_album_line = _add(1, _draw_album_line)
	for at: int in _GARDEN.TROPHY_NAME.size():
		var tile := Tile.new(_AMBER, _draw_trophy, at)
		tile.mouse_default_cursor_shape = Control.CURSOR_ARROW
		sheets[2].add_child(tile)
		_prizes.append(tile)
	_prize_line = _add(2, _draw_prize_line)
	sheets[3].add_child(_bags)
	for id: int in _GARDEN.SPECIALS:
		var tile := Tile.new(_TEAL, _draw_bag_row, id)
		tile.pressed.connect(_choose_special.bind(id))
		_bags.add(tile)
	_bag = _add(3, _draw_bag)
	_use.pressed.connect(_use_special)
	sheets[3].add_child(_use)


func _add(sheet: int, how: Callable) -> Sketch:
	var made := Sketch.new(how)
	sheets[sheet].add_child(made)
	return made


func seat() -> void:
	var left := room.size.x * 0.56
	var side := Rect2(room.position.x + left + 8.0, room.position.y, room.size.x - left - 8.0, room.size.y)
	var top := px * 2.9
	_count.put(Rect2(room.position, Vector2(left, top)))
	var list := Rect2(room.position + Vector2(0.0, top + 2.0), Vector2(left, room.size.y - top - 2.0))
	_basket.put(list, 2, px * 3.5, px)
	_empty.put(list)
	var tools_h := px * 9.4
	_flower.put(Rect2(side.position, Vector2(side.size.x, side.size.y - tools_h - 4.0)))
	_tools.put(Rect2(side.position.x, side.end.y - tools_h, side.size.x, tools_h))
	var foot := px * 3.0
	var kinds_w := room.size.x * 0.5
	var cell := Vector2(kinds_w / 4.0, (room.size.y - foot) / 2.0)
	for tile: Tile in _kinds:
		var spot := Vector2(float(tile.at % 4), floorf(float(tile.at) / 4.0))
		tile.put(Rect2(room.position + spot * cell, cell - Vector2(5.0, 5.0)), px)
	_album_line.put(Rect2(room.position.x, room.end.y - foot, kinds_w, foot))
	_recipes.put(Rect2(room.position.x + kinds_w + 4.0, room.position.y, room.size.x - kinds_w - 4.0, room.size.y))
	var each := room.size.x / float(_prizes.size())
	for tile: Tile in _prizes:
		tile.put(Rect2(room.position.x + each * float(tile.at) + 3.0, room.position.y + room.size.y * 0.1, each - 8.0, room.size.y * 0.66), int(px * 1.1))
	_prize_line.put(Rect2(room.position.x, room.end.y - foot * 1.4, room.size.x, foot))
	_bags.put(Rect2(room.position, Vector2(room.size.x * 0.42, room.size.y)), 1, px * 4.6, px)
	_bag.put(Rect2(room.position.x + room.size.x * 0.43, room.position.y, room.size.x * 0.57, room.size.y))
	if not _bags.visible:
		_bag.put(room)
	_use.put(Rect2(_bag.position.x + _bag.size.x * 0.3, _bag.position.y + _bag.size.y - px * 3.6, _bag.size.x * 0.4, px * 2.3), int(px * 1.1))


func fill() -> void:
	var items := _GARDEN.basket_items()
	_picked = clampi(_picked, 0, maxi(items.size() - 1, 0))
	for tile: Tile in _basket.tiles:
		tile.visible = tile.at < items.size()
		tile.show_as(false, tile.at == _picked)
	_empty.visible = items.is_empty()
	for tile: Tile in _kinds:
		tile.show_as(_grown(tile.at) == 0, tile.at == _kind)
	for tile: Tile in _prizes:
		tile.show_as(tile.at >= _GARDEN.trophies(), false)
	var owned: Array[int] = []
	for tile: Tile in _bags.tiles:
		tile.visible = _GARDEN.special_count(tile.at) > 0
		if tile.visible:
			owned.append(tile.at)
	if not owned.has(_special):
		_special = 0 if owned.is_empty() else owned[0]
	for tile: Tile in _bags.tiles:
		tile.show_as(false, tile.at == _special)
	_bags.visible = not owned.is_empty()
	_use.visible = not owned.is_empty()
	if room.size.y > 2.0:
		seat()


func open_tab(at: int) -> void:
	_answer = ""
	super(at)


func _pick(at: int) -> void:
	_picked = at
	fill()


func _choose(at: int) -> void:
	_kind = at
	fill()


func _choose_special(id: int) -> void:
	_special = id
	_answer = ""
	fill()


func _use_special() -> void:
	_answer = _GARDEN.use_special(_special)
	fill()


func _species(kind: int) -> int:
	return int(_catalog[kind]["id"])


func _varieties(kind: int) -> Array:
	return _catalog[kind]["varieties"]


func _has(species: int, variety: int) -> bool:
	return _GARDEN.collected_keys().has("%d:%d" % [species, variety])


func _grown(kind: int) -> int:
	var sum := 0
	for variety: int in _varieties(kind).size():
		if _has(_species(kind), variety):
			sum += 1
	return sum


## One flower on its stem. Each kind has a head of its own.
func _draw_flower(on: CanvasItem, area: Rect2, species: int, color: Color) -> void:
	var by := minf(area.size.x, area.size.y)
	var hub := Vector2(area.get_center().x, area.get_center().y - by * 0.14)
	var green := Color(0.3, 0.68, 0.25)
	var foot := hub + Vector2(0.0, by * 0.6)
	var ink := FORM.INK
	on.draw_line(hub, foot, ink, by * 0.085, true)
	on.draw_line(hub, foot, green, by * 0.045, true)
	for side: float in [-1.0, 1.0]:
		var leaf := PackedVector2Array()
		for step: int in 13:
			var turn := PI * float(step) / 12.0
			leaf.append(foot + Vector2(side * (0.27 - 0.27 * cos(turn)) * 0.9, -0.08 - (0.27 - 0.27 * cos(turn)) * 0.45 - sin(turn) * 0.1) * by)
		on.draw_colored_polygon(leaf, green)
		on.draw_polyline(leaf + PackedVector2Array([leaf[0]]), ink, by * 0.02, true)
	var petals := 8
	var long := 0.25
	var fat := 0.13
	var core := Color(1.0, 0.82, 0.2)
	match species:
		50:
			_draw_bell(on, hub, by, color, 3)
			return
		51:
			petals = 14
			long = 0.24
			fat = 0.09
			core = color.darkened(0.15)
		52:
			petals = 6
			long = 0.32
			fat = 0.09
		53:
			petals = 6
			long = 0.27
			fat = 0.12
			core = Color(1.0, 0.6, 0.12)
		54:
			petals = 5
			long = 0.2
			fat = 0.19
			core = Color(0.35, 0.18, 0.42)
		55:
			petals = 5
			long = 0.23
			fat = 0.2
			core = Color(1.0, 1.0, 0.8)
		56:
			_draw_rose(on, hub, by, color)
			return
	for pass_at: int in 2:
		for petal: int in petals:
			var way := Vector2.UP.rotated(TAU * float(petal) / float(petals))
			var shape := PackedVector2Array()
			var grow := by * 0.02 if pass_at == 0 else 0.0
			for step: int in 14:
				var turn := TAU * float(step) / 14.0
				shape.append(hub + way * (long * 0.62 * by + cos(turn) * (long * 0.62 * by + grow)) + way.orthogonal() * sin(turn) * (fat * by + grow))
			on.draw_colored_polygon(shape, ink if pass_at == 0 else color.darkened(0.08 if petal % 2 == 0 else 0.0))
	on.draw_circle(hub, by * 0.125, ink, true, -1.0, true)
	on.draw_circle(hub, by * 0.105, core, true, -1.0, true)
	on.draw_circle(hub - Vector2(by, by) * 0.03, by * 0.04, core.lightened(0.5), true, -1.0, true)


func _draw_bell(on: CanvasItem, hub: Vector2, by: float, color: Color, points: int) -> void:
	var cup_shape := PackedVector2Array()
	for step: int in 13:
		var turn := PI * float(step) / 12.0
		cup_shape.append(hub + Vector2(cos(turn) * 0.24, 0.02 + sin(turn) * 0.24) * by)
	for step: int in points * 2 + 1:
		var part := float(step) / float(points * 2)
		cup_shape.append(hub + Vector2(-0.24 + 0.48 * part, -0.28 if step % 2 == 0 else -0.08) * by)
	on.draw_colored_polygon(cup_shape, color)
	on.draw_polyline(cup_shape + PackedVector2Array([cup_shape[0]]), FORM.INK, by * 0.028, true)
	on.draw_line(hub + Vector2(-0.1, -0.02) * by, hub + Vector2(-0.12, 0.12) * by, color.lightened(0.55), by * 0.045, true)


func _draw_rose(on: CanvasItem, hub: Vector2, by: float, color: Color) -> void:
	on.draw_circle(hub, by * 0.29, FORM.INK, true, -1.0, true)
	on.draw_circle(hub, by * 0.265, color, true, -1.0, true)
	for ring: int in 3:
		var far := by * (0.2 - 0.065 * float(ring))
		on.draw_arc(hub, far, float(ring) * 1.7, float(ring) * 1.7 + TAU * 0.72, 24, color.darkened(0.35), by * 0.03, true)
	on.draw_circle(hub, by * 0.035, color.darkened(0.35), true, -1.0, true)


func _petals(species: int, variety: int) -> Color:
	return _PETALS.get(_GARDEN.flower_color(species, variety), Color.WHITE)


func _draw_count(on: Sketch) -> void:
	var items := _GARDEN.basket_items().size()
	ART.fit(on, "%d of %d flowers" % [items, _GARDEN.basket_max()], Vector2(6.0, px * 0.8), int(px * 1.15), on.size.x * 0.45, FORM.INK, 0.0)
	ART.fit(on, "Worth %s" % beans(_GARDEN.basket_value()), Vector2(on.size.x - 8.0, px * 0.8), int(px * 1.15), on.size.x * 0.52, FORM.GREEN.darkened(0.45), 1.0)
	var full := float(items) / float(_GARDEN.basket_max())
	ART.bar(on, Rect2(8.0, px * 1.8, on.size.x - 18.0, px * 0.55), full, 0.0, FORM.RED if full >= 1.0 else _LEAF)


func _draw_row(tile: Tile) -> void:
	var items := _GARDEN.basket_items()
	if tile.at >= items.size():
		return
	var flower: Dictionary = items[tile.at]
	var species := int(flower.get("species", 49))
	var variety := int(flower.get("variety", 0))
	var box := tile.inside()
	var side := box.size.y * 0.92
	_draw_flower(tile, Rect2(box.position + Vector2(4.0, box.size.y * 0.04), Vector2(side, side)), species, _petals(species, variety))
	var x := box.position.x + side + 8.0
	var wide := box.end.x - x - 6.0
	ART.fit(tile, _GARDEN.flower_name(species, variety), Vector2(x, box.size.y * 0.34), px, wide, FORM.INK, 0.0)
	ART.fit(tile, beans(int(flower.get("value", 0))), Vector2(x, box.size.y * 0.72), int(px * 0.86), wide, Color(FORM.INK, 0.75), 0.0)


func _draw_empty(on: Sketch) -> void:
	var side := minf(on.size.y * 0.6, on.size.x * 0.6)
	on.draw_texture_rect(_BASKET, Rect2((on.size.x - side) * 0.5, on.size.y * 0.05, side, side), false)
	prose(on, "Your flower basket is empty.\nGrow some flowers at your estate and pick them!", Rect2(20.0, on.size.y * 0.71, on.size.x - 40.0, on.size.y * 0.25), int(px * 1.1))


func _draw_flower_card(on: Sketch) -> void:
	panel(on, _LEAF)
	var items := _GARDEN.basket_items()
	var side := on.size.y * 0.58
	var box := Rect2((on.size.x - side) * 0.5 - 1.5, 14.0, side, side)
	ART.shape(on, box, 8.0, Color(0.78, 0.93, 1.0), Color(0.86, 0.97, 0.8), FORM.INK, 2.2)
	var y := box.end.y + px * 1.3
	if items.is_empty():
		mystery(on, box.get_center(), side * 0.6, _LEAF)
		line(on, "Nothing to look at yet", y, px)
		return
	var flower: Dictionary = items[_picked]
	var species := int(flower.get("species", 49))
	var variety := int(flower.get("variety", 0))
	_draw_flower(on, box.grow(-side * 0.08), species, _petals(species, variety))
	y = line(on, _GARDEN.flower_name(species, variety), y, int(px * 1.25))
	y = line(on, beans(int(flower.get("value", 0))), y, px, FORM.GREEN.darkened(0.45))
	if not _has(species, variety):
		line(on, "New! Sell it to add it to your album.", y, px, FORM.RED.darkened(0.2))


func _draw_tools(on: Sketch) -> void:
	panel(on, _LEAF)
	var y := px * 1.5
	for row: Array in [
		[_GARDEN.shovel_name(), _GARDEN.shovel_skill(), _GARDEN.shovel_goal(), Color(0.75, 0.55, 0.35)],
		[_GARDEN.can_name(), _GARDEN.can_skill(), _GARDEN.can_goal(), FORM.BLUE],
	]:
		ART.fit(on, String(row[0]), Vector2(14.0, y), px, on.size.x * 0.62, FORM.INK, 0.0)
		ART.fit(on, "%d of %d" % [row[1], row[2]], Vector2(on.size.x - 18.0, y), px, on.size.x * 0.34, Color(FORM.INK, 0.8), 1.0)
		y += px * 1.15
		ART.bar(on, Rect2(16.0, y, on.size.x - 36.0, px * 0.55), float(row[1]) / float(maxi(int(row[2]), 1)), 0.0, row[3] as Color)
		y += px * 1.75
	line(on, "Use them more to earn better ones.", y, px, _LEAF.darkened(0.45))


func _draw_kind(tile: Tile) -> void:
	var box := tile.inside()
	var middle := box.get_center().x
	var have := _grown(tile.at)
	var all := _varieties(tile.at).size()
	var side := minf(box.size.x * 0.94, box.size.y * 0.6)
	var spot := Rect2(middle - side * 0.5, box.position.y + box.size.y * 0.17, side, side)
	var color := Color(0.8, 0.8, 0.86)
	for variety: int in all:
		if _has(_species(tile.at), variety):
			color = _petals(_species(tile.at), variety)
			break
	if have > 0:
		_draw_flower(tile, spot, _species(tile.at), color)
	else:
		mystery(tile, spot.get_center(), side * 0.7, _ROSE.lerp(FORM.GREY, 0.6))
	ART.fit(tile, String(_catalog[tile.at]["name"]) if have > 0 else "???", Vector2(middle, box.size.y * 0.1), px, box.size.x - 6.0, FORM.INK)
	if have == all:
		check(tile, Vector2(middle, box.size.y * 0.9), px * 0.62)
	else:
		ART.fit(tile, "%d of %d" % [have, all], Vector2(middle, box.size.y * 0.9), px, box.size.x - 6.0, Color(FORM.INK, 0.85))


## Every flower of the chosen kind. One that was grown shows the beans it takes.
func _draw_recipes(on: Sketch) -> void:
	panel(on, _ROSE)
	var known := _grown(_kind) > 0
	var y := px * 1.7
	y = line(on, "%s Recipes" % String(_catalog[_kind]["name"]) if known else "Mystery flower", y, int(px * 1.3)) - px * 0.3
	rule(on, y, _ROSE)
	y += 6.0
	var all := _varieties(_kind)
	var step := minf((on.size.y - y - 12.0) / float(all.size()), px * 4.0)
	for variety: int in all.size():
		var has := _has(_species(_kind), variety)
		var middle := y + step * (float(variety) + 0.5)
		var side := minf(step * 0.98, px * 3.4)
		if has:
			_draw_flower(on, Rect2(13.0, middle - side * 0.5, side, side), _species(_kind), _petals(_species(_kind), variety))
		else:
			mystery(on, Vector2(13.0 + side * 0.5, middle), side * 0.6, FORM.GREY)
		var x := 13.0 + side + 7.0
		var wide := on.size.x - x - 16.0
		ART.fit(on, _GARDEN.flower_name(_species(_kind), variety) if has else "????", Vector2(x, middle - step * 0.22), mini(px, int(step * 0.42)), wide, FORM.INK, 0.0)
		var by := minf(step * 0.17, wide / 18.5)
		if has:
			var recipe := String((all[variety] as Dictionary).get("beans", ""))
			for bean: int in recipe.length():
				var which := _LETTERS.find(recipe[bean])
				_draw_bean(on, Vector2(x + by * (1.0 + 2.3 * float(bean)), middle + step * 0.22), by, _BEAN[which] if which >= 0 else FORM.GREY)
		else:
			ART.fit(on, "Try a new mix of beans", Vector2(x, middle + step * 0.22), mini(int(px * 0.85), int(step * 0.36)), wide, Color(FORM.INK, 0.6), 0.0)


func _draw_bean(on: CanvasItem, hub: Vector2, by: float, color: Color) -> void:
	on.draw_set_transform(hub, -0.5, Vector2(1.0, 0.74))
	on.draw_circle(Vector2.ZERO, by * 1.05, FORM.INK, true, -1.0, true)
	on.draw_circle(Vector2.ZERO, by * 0.85, color, true, -1.0, true)
	on.draw_circle(Vector2(-0.25, -0.32) * by, by * 0.27, Color(1.0, 1.0, 1.0, 0.8), true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_album_line(on: Sketch) -> void:
	var have := _GARDEN.collected()
	var all := _GARDEN.variety_total()
	ART.fit(on, "Flowers grown: %d of %d" % [have, all], Vector2(6.0, on.size.y * 0.34), int(px * 1.05), on.size.x - 12.0, FORM.INK, 0.0)
	ART.bar(on, Rect2(8.0, on.size.y * 0.66, on.size.x - 18.0, px * 0.55), float(have) / float(maxi(all, 1)), 0.0, _ROSE)


func _draw_trophy(tile: Tile) -> void:
	draw_prize(tile, _GARDEN.TROPHY_NAME[tile.at], (tile.at + 1) * _GARDEN.PER_TROPHY, _GARDEN.collected(), _METALS[tile.at], _draw_emblem)


func _draw_emblem(on: CanvasItem, hub: Vector2, by: float) -> void:
	for petal: int in 6:
		var at := hub + Vector2.UP.rotated(TAU * float(petal) / 6.0) * by * 0.5
		on.draw_circle(at, by * 0.36, FORM.INK, true, -1.0, true)
	for petal: int in 6:
		var at := hub + Vector2.UP.rotated(TAU * float(petal) / 6.0) * by * 0.5
		on.draw_circle(at, by * 0.28, Color.WHITE, true, -1.0, true)
	on.draw_circle(hub, by * 0.32, _ROSE, true, -1.0, true)


func _draw_prize_line(on: Sketch) -> void:
	var won := _GARDEN.trophies()
	var words := "You have every gardening trophy!"
	if won < _GARDEN.TROPHY_NAME.size():
		words = "%d more new flowers for the next trophy." % ((won + 1) * _GARDEN.PER_TROPHY - _GARDEN.collected())
	ART.fit(on, words, on.size * 0.5, int(px * 1.15), on.size.x - 16.0, FORM.INK)


func _draw_bag_row(tile: Tile) -> void:
	var box := tile.inside()
	var side := box.size.y * 0.86
	tile.draw_texture_rect(FORM.icon("sack"), Rect2(box.position + Vector2(5.0, box.size.y * 0.07), Vector2(side, side)), false)
	var x := box.position.x + side + 11.0
	ART.fit(tile, String(_GARDEN.SPECIALS[tile.at]["name"]), Vector2(x, box.size.y * 0.36), px, box.end.x - x - 6.0, FORM.INK, 0.0)
	ART.fit(tile, "You have %d" % _GARDEN.special_count(tile.at), Vector2(x, box.size.y * 0.7), px, box.end.x - x - 6.0, Color(FORM.INK, 0.75), 0.0)


func _draw_bag(on: Sketch) -> void:
	panel(on, _TEAL)
	var side := on.size.y * 0.42
	on.draw_texture_rect(FORM.icon("sack"), Rect2((on.size.x - side) * 0.5, on.size.y * 0.05, side, side), false, Color.WHITE if _special != 0 else Color(1.0, 1.0, 1.0, 0.4))
	var y := on.size.y * 0.53
	var words := "Clarabelle sells Insta-Grow Fertilizer in her Cattlelog."
	if _special == 0:
		y = line(on, "You have no gardening specials", y, int(px * 1.3))
	else:
		y = line(on, String(_GARDEN.SPECIALS[_special]["name"]), y, int(px * 1.3))
		words = String(_GARDEN.SPECIALS[_special]["about"])
	if _answer != "":
		words = _answer
	prose(on, words, Rect2(24.0, y - px * 0.4, on.size.x - 50.0, on.size.y - y - px * 3.6), int(px * 1.05), _TEAL.darkened(0.5) if _answer != "" else FORM.INK)
