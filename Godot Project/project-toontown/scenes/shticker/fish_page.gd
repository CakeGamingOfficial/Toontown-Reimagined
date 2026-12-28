extends "res://scenes/shticker/book_sheet.gd"

## FishPage. The bucket lists every fish the toon carries and what it is worth, with the
## rod beside it. The album has a card for each of the 18 kinds, and tells which fish of
## that kind are caught, the heaviest of each, and where the others live. The trophies
## show how many more fish the next one takes.

const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _ROLL := preload("res://scenes/fishing/fish_roll.gd")
const _FISH := preload("res://scenes/fishing/fish_species.gd")
const _PHOTO := preload("res://scenes/fishing/fish_photo.gd")
const _PLACES := preload("res://scenes/places/zone_title.gd")
const _BUCKET := preload("res://assets/gui/shticker/fishing/bucket.png")
const _BLUE := Color(0.2, 0.55, 0.95)
const _AQUA := Color(0.2, 0.74, 0.72)
const _AMBER := Color(0.95, 0.66, 0.2)
const _METALS: Array[Color] = [BRONZE, BRONZE, SILVER, SILVER, GOLD, GOLD, Color(0.55, 0.88, 0.95)]
const _ANYWHERE := 1

var _bucket := Shelf.new()
var _count: Sketch
var _catch: Sketch
var _rod: Sketch
var _empty: Sketch
var _kinds: Array[Tile] = []
var _facts: Sketch
var _album_line: Sketch
var _prizes: Array[Tile] = []
var _prize_line: Sketch
var _photo := _PHOTO.new()
var _stills := _PHOTO.new()
var _showing := -1
var _pictures: Dictionary = {}
var _drawing := false
var _picked := 0
var _genus := 0


func _init() -> void:
	build("Fishing", [
		["Bucket", FORM.icon("bucket"), _BLUE, "Fish Bucket"],
		["Album", FORM.icon("album"), _AQUA, "Fish Album"],
		["Trophies", FORM.icon("trophy"), _AMBER, "Fishing Trophies"],
	])
	_count = _add(0, _draw_count)
	sheets[0].add_child(_bucket)
	for at: int in _TANK.max_count():
		var tile := Tile.new(_BLUE, _draw_catch_row, at)
		tile.pressed.connect(_pick.bind(at))
		_bucket.add(tile)
	_empty = _add(0, _draw_empty)
	_catch = _add(0, _draw_catch)
	_rod = _add(0, _draw_rod)
	for at: int in 18:
		var tile := Tile.new(_AQUA, _draw_kind, at)
		tile.pressed.connect(_choose.bind(at))
		sheets[1].add_child(tile)
		_kinds.append(tile)
	_facts = _add(1, _draw_facts)
	_album_line = _add(1, _draw_album_line)
	for at: int in _TANK.TROPHY_NAME.size():
		var tile := Tile.new(_AMBER, _draw_trophy, at)
		tile.mouse_default_cursor_shape = Control.CURSOR_ARROW
		sheets[2].add_child(tile)
		_prizes.append(tile)
	_prize_line = _add(2, _draw_prize_line)
	add_child(_stills)
	add_child(_photo)


func _add(sheet: int, how: Callable) -> Sketch:
	var made := Sketch.new(how)
	sheets[sheet].add_child(made)
	return made


func seat() -> void:
	var left := room.size.x * 0.6
	var side := Rect2(room.position.x + left + 8.0, room.position.y, room.size.x - left - 8.0, room.size.y)
	var top := px * 2.9
	_count.put(Rect2(room.position, Vector2(left, top)))
	var list := Rect2(room.position + Vector2(0.0, top + 2.0), Vector2(left, room.size.y - top - 2.0))
	_bucket.put(list, 2, px * 3.5, px)
	_empty.put(list)
	var rod_h := px * 7.4
	_catch.put(Rect2(side.position, Vector2(side.size.x, side.size.y - rod_h - 4.0)))
	_rod.put(Rect2(side.position.x, side.end.y - rod_h, side.size.x, rod_h))
	var foot := px * 3.0
	var cell := Vector2(left / 6.0, (room.size.y - foot) / 3.0)
	for tile: Tile in _kinds:
		var spot := Vector2(float(tile.at % 6), floorf(float(tile.at) / 6.0))
		tile.put(Rect2(room.position + spot * cell, cell - Vector2(4.0, 4.0)), px)
	_album_line.put(Rect2(room.position.x, room.end.y - foot, left, foot))
	_facts.put(side)
	var tall := (room.size.y - foot) * 0.5
	for tile: Tile in _prizes:
		var first := tile.at < 4
		var across := room.size.x / 4.0
		var x := float(tile.at) * across if first else across * 0.5 + float(tile.at - 4) * across
		tile.put(Rect2(room.position.x + x + 3.0, room.position.y + (0.0 if first else tall), across - 8.0, tall - 6.0), px)
	_prize_line.put(Rect2(room.position.x, room.end.y - foot, room.size.x, foot))
	_place_photo()


func fill() -> void:
	var held := _TANK.fish()
	_picked = clampi(_picked, 0, maxi(held.size() - 1, 0))
	for tile: Tile in _bucket.tiles:
		tile.visible = tile.at < held.size()
		tile.show_as(false, tile.at == _picked)
	_empty.visible = held.is_empty()
	for tile: Tile in _kinds:
		tile.show_as(not _TANK.has_genus(tile.at), tile.at == _genus)
	for tile: Tile in _prizes:
		tile.show_as(tile.at >= _TANK.trophies(), false)
	if room.size.y > 2.0:
		seat()
	_show_photo()
	_draw_stills()


func _pick(at: int) -> void:
	_picked = at
	fill()


func _choose(at: int) -> void:
	_genus = at
	fill()


func _place_photo() -> void:
	var on := _catch if tab == 0 else _facts
	var side := _photo_side(on)
	_photo.position = on.position + Vector2((on.size.x - side) * 0.5 - 1.5, 15.0)
	_photo.size = Vector2(side, side)


func _photo_side(on: Sketch) -> float:
	return minf(on.size.x * 0.62, on.size.y * (0.48 if on == _catch else 0.38))


## The fish swims in the panel of the open tab. One that was never caught stays a secret.
func _show_photo() -> void:
	var genus := -1
	var held := _TANK.fish()
	if tab == 0 and not held.is_empty():
		genus = int(held[_picked]["genus"])
	elif tab == 1 and _TANK.has_genus(_genus):
		genus = _genus * 2
	if not is_visible_in_tree():
		genus = -1
	if genus == _showing:
		return
	_showing = genus
	if genus < 0:
		_photo.clear()
	else:
		_photo.show_genus(genus)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		_show_photo()
		if is_visible_in_tree():
			_draw_stills()


## The small pictures arrive one a frame, so opening the page does not stop the game.
func _draw_stills() -> void:
	if _drawing or not is_visible_in_tree():
		return
	_drawing = true
	var wanted: Array[int] = []
	for fish: Dictionary in _TANK.fish():
		wanted.append(int(fish["genus"]))
	for at: int in _kinds.size():
		if _TANK.has_genus(at):
			wanted.append(at * 2)
	for genus: int in wanted:
		if _pictures.has(genus):
			continue
		_pictures[genus] = await _stills.still(genus)
		if not is_inside_tree():
			return
		for tile: Tile in _bucket.tiles:
			tile.queue_redraw()
		_kinds[int(genus / 2.0)].queue_redraw()
	_drawing = false


func _draw_picture(on: CanvasItem, genus: int, area: Rect2) -> void:
	var picture := _pictures.get(genus) as Texture2D
	if picture != null:
		on.draw_texture_rect(picture, area, false)


func _draw_count(on: Sketch) -> void:
	var held := _TANK.count()
	ART.fit(on, "%d of %d fish" % [held, _TANK.max_count()], Vector2(6.0, px * 0.8), int(px * 1.15), on.size.x * 0.45, FORM.INK, 0.0)
	ART.fit(on, "Worth %s" % beans(_TANK.value()), Vector2(on.size.x - 8.0, px * 0.8), int(px * 1.15), on.size.x * 0.5, FORM.GREEN.darkened(0.45), 1.0)
	var full := float(held) / float(_TANK.max_count())
	ART.bar(on, Rect2(8.0, px * 1.8, on.size.x - 18.0, px * 0.55), full, 0.0, FORM.RED if full >= 1.0 else _BLUE)


func _draw_catch_row(tile: Tile) -> void:
	var held := _TANK.fish()
	if tile.at >= held.size():
		return
	var fish: Dictionary = held[tile.at]
	var box := tile.inside()
	var side := box.size.y * 0.94
	_draw_picture(tile, int(fish["genus"]), Rect2(box.position + Vector2(3.0, (box.size.y - side) * 0.5), Vector2(side, side)))
	var x := box.position.x + side + 8.0
	var wide := box.end.x - x - 6.0
	ART.fit(tile, String(fish["name"]), Vector2(x, box.size.y * 0.34), px, wide, FORM.INK, 0.0)
	ART.fit(tile, "%s, %s" % [_weight(int(fish["weight"])), beans(int(fish["value"]))], Vector2(x, box.size.y * 0.72), int(px * 0.86), wide, Color(FORM.INK, 0.75), 0.0)


func _draw_empty(on: Sketch) -> void:
	var side := minf(on.size.y * 0.66, on.size.x * 0.6)
	on.draw_texture_rect(_BUCKET, Rect2((on.size.x - side) * 0.5, on.size.y * 0.03, side, side), false)
	ART.fit(on, "Empty", Vector2(on.size.x * 0.5, on.size.y * 0.03 + side * 0.88), int(side * 0.085), side * 0.5, FORM.INK)
	prose(on, "Your bucket is empty.\nStep onto a fishing dock at any pond to catch some fish!", Rect2(20.0, on.size.y * 0.71, on.size.x - 40.0, on.size.y * 0.25), int(px * 1.1))


func _draw_frame(on: Sketch, known: bool) -> float:
	var side := _photo_side(on)
	var box := Rect2((on.size.x - side) * 0.5 - 1.5, 15.0, side, side)
	ART.shape(on, box.grow(4.0), 6.0, Color(1.0, 1.0, 0.75), Color(1.0, 1.0, 0.75), FORM.INK, 2.4)
	if not known:
		mystery(on, box.get_center(), side * 0.62, _AQUA)
	return box.end.y + px * 1.35


func _draw_catch(on: Sketch) -> void:
	panel(on, _BLUE)
	var held := _TANK.fish()
	var y := _draw_frame(on, not held.is_empty())
	if held.is_empty():
		line(on, "Nothing to look at yet", y, px)
		return
	var fish: Dictionary = held[_picked]
	var genus := int(fish["genus"])
	var species := int(fish["species"])
	y = line(on, String(fish["name"]), y, int(px * 1.25))
	y = line(on, _weight(int(fish["weight"])), y, px)
	y = line(on, beans(int(fish["value"])), y, px, FORM.GREEN.darkened(0.45))
	var best := _TANK.best_weight(genus, species)
	if best < 0:
		line(on, "New! Sell it to add it to your album.", y, px, FORM.RED.darkened(0.2))
	elif int(fish["weight"]) > best:
		line(on, "A new record! The old one is %s." % _weight(best), y, px, FORM.RED.darkened(0.2))
	else:
		line(on, "Your record is %s." % _weight(best), y, px, Color(FORM.INK, 0.75))


func _draw_rod(on: Sketch) -> void:
	panel(on, _BLUE)
	var rod := _TANK.rod()
	var y := px * 1.4
	y = line(on, "%s Rod" % _ROLL.rod_name(rod), y, int(px * 1.15))
	y = line(on, "Holds fish up to %d pounds" % _ROLL.max_pounds(rod), y, px)
	y = line(on, "Each cast costs %s" % beans(_ROLL.cast_cost(rod)), y, px)
	if rod >= _ROLL.NAMES.size() - 1:
		line(on, "The best rod there is!", y, px, FORM.GREEN.darkened(0.45))
	else:
		line(on, "Next: %s Rod, %d pounds" % [_ROLL.rod_name(rod + 1), _ROLL.max_pounds(rod + 1)], y, px, _BLUE.darkened(0.35))


func _caught(genus: int) -> int:
	var sum := 0
	for species: int in _size_of(genus):
		if _TANK.has_species(genus, species):
			sum += 1
	return sum


func _size_of(genus: int) -> int:
	return (_TANK._SPECIES[genus] as Array).size()


func _draw_kind(tile: Tile) -> void:
	var box := tile.inside()
	var middle := box.get_center().x
	var known := _TANK.has_genus(tile.at)
	var side := minf(box.size.x * 0.92, box.size.y * 0.62)
	var spot := Rect2(middle - side * 0.5, box.position.y + box.size.y * 0.17, side, side)
	if known:
		_draw_picture(tile, tile.at * 2, spot)
	else:
		mystery(tile, spot.get_center(), side * 0.7, _AQUA.lerp(FORM.GREY, 0.6))
	ART.fit(tile, _TANK.genus_name(tile.at) if known else "???", Vector2(middle, box.size.y * 0.12), int(px * 0.82), box.size.x - 6.0, FORM.INK)
	var have := _caught(tile.at)
	var all := _size_of(tile.at)
	if have == all:
		check(tile, Vector2(middle, box.size.y * 0.88), px * 0.55)
	else:
		ART.fit(tile, "%d of %d" % [have, all], Vector2(middle, box.size.y * 0.88), int(px * 0.88), box.size.x - 6.0, Color(FORM.INK, 0.85))


func _draw_facts(on: Sketch) -> void:
	panel(on, _AQUA)
	var known := _TANK.has_genus(_genus)
	var y := _draw_frame(on, known)
	y = line(on, _TANK.genus_name(_genus) if known else "Mystery fish", y, int(px * 1.25)) - px * 0.3
	rule(on, y, _AQUA)
	y += px * 0.9
	var all := _size_of(_genus)
	var step := minf(px * 2.5, (on.size.y - 14.0 - y) / float(all))
	var letters := mini(px, int(step * 0.52))
	for species: int in all:
		var has := _TANK.has_species(_genus, species)
		var at := y + step * float(species)
		if step > px * 1.9:
			ART.fit(on, _TANK.species_name(_genus * 2, species) if has else "???", Vector2(14.0, at), letters, on.size.x - 30.0, FORM.INK, 0.0)
			ART.fit(on, "Best %s" % _weight(_TANK.best_weight(_genus * 2, species)) if has else _hint(species), Vector2(22.0, at + letters * 1.1), int(letters * 0.86), on.size.x - 38.0, Color(FORM.INK, 0.72), 0.0)
		else:
			ART.fit(on, _TANK.species_name(_genus * 2, species) if has else _hint(species), Vector2(14.0, at), int(step * 0.66), on.size.x * 0.68 - 16.0, FORM.INK if has else Color(FORM.INK, 0.72), 0.0)
			ART.fit(on, _weight(_TANK.best_weight(_genus * 2, species)) if has else "???", Vector2(on.size.x - 17.0, at), int(step * 0.62), on.size.x * 0.32 - 8.0, Color(FORM.INK, 0.8), 1.0)


## Where to look for a fish the toon has not caught, or the rod it takes.
func _hint(species: int) -> String:
	for row: Array in _FISH.FISH:
		if int(row[0]) != _genus * 2 or int(row[1]) != species:
			continue
		if int(row[2]) > _ROLL.max_pounds(_TANK.rod()):
			return "Too heavy for your rod"
		var names := PackedStringArray()
		for zone: int in row[5]:
			if zone == _ANYWHERE:
				return "Lives in any pond" if names.is_empty() else "In %s and elsewhere" % names[0]
			names.append(_where(zone))
		return "In " + " and ".join(names)
	return "Keep looking!"


func _where(zone: int) -> String:
	if zone == 16000:
		return "estate ponds"
	if zone % 1000 == 0:
		return String(_PLACES._HOOD.get(zone, "a far pond"))
	return String(_PLACES._PLACE.get(zone, "a far pond"))


func _weight(ounces: int) -> String:
	return "%d lb %d oz" % [int(ounces / 16.0), ounces % 16]


func _draw_album_line(on: Sketch) -> void:
	var have := _TANK.collected()
	ART.fit(on, "Fish caught: %d of %d" % [have, _TANK.TOTAL], Vector2(6.0, on.size.y * 0.34), int(px * 1.05), on.size.x - 12.0, FORM.INK, 0.0)
	ART.bar(on, Rect2(8.0, on.size.y * 0.66, on.size.x - 18.0, px * 0.55), float(have) / float(_TANK.TOTAL), 0.0, _AQUA)


func _draw_trophy(tile: Tile) -> void:
	draw_prize(tile, _TANK.TROPHY_NAME[tile.at], (tile.at + 1) * _TANK.PER_TROPHY, _TANK.collected(), _METALS[tile.at], _draw_emblem)


func _draw_emblem(on: CanvasItem, hub: Vector2, by: float) -> void:
	var ink := FORM.INK
	var tail := PackedVector2Array([hub + Vector2(-0.6, 0.0) * by, hub + Vector2(-1.15, -0.5) * by, hub + Vector2(-1.15, 0.5) * by])
	on.draw_colored_polygon(tail, _BLUE.darkened(0.2))
	on.draw_polyline(tail + PackedVector2Array([tail[0]]), ink, maxf(by * 0.1, 1.0), true)
	var body := PackedVector2Array()
	for step: int in 25:
		var turn := TAU * float(step) / 24.0
		body.append(hub + Vector2(cos(turn) * 0.85, sin(turn) * 0.52) * by)
	on.draw_colored_polygon(body.slice(0, 24), _BLUE.lightened(0.25))
	on.draw_polyline(body, ink, maxf(by * 0.1, 1.0), true)
	on.draw_circle(hub + Vector2(0.42, -0.1) * by, by * 0.14, Color.WHITE, true, -1.0, true)
	on.draw_circle(hub + Vector2(0.46, -0.1) * by, by * 0.07, ink, true, -1.0, true)


func _draw_prize_line(on: Sketch) -> void:
	var have := _TANK.collected()
	var won := _TANK.trophies()
	var words := "You have every fishing trophy! Each one gave you a Laff point."
	if won < _TANK.TROPHY_NAME.size():
		words = "%d more new fish for the next trophy, and 1 more Laff point." % ((won + 1) * _TANK.PER_TROPHY - have)
	ART.fit(on, words, on.size * Vector2(0.5, 0.55), int(px * 1.1), on.size.x - 16.0, FORM.INK)
