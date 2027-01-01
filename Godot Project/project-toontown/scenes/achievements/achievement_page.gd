extends "res://scenes/shticker/book_sheet.gd"

## The Achievements page of the Shticker Book. Each tab is one sort of achievement. A card is
## in color once it is earned, and shows how close the Toon is until then.

const _LIST := preload("res://scenes/achievements/achievements.gd")
const _PICTURE := preload("res://scenes/achievements/achievement_art.gd")
const _COLUMNS := 3
const _TALL := 0.155

var tasks: ToonTasks
var loadout: ToonLoadout
var _shelves: Array[Shelf] = []
var _heads: Array[Sketch] = []
var _known := {}
var _tick := 0.0


static func tab_icon() -> Texture2D:
	return load("res://assets/gui/shticker/pages/achievements.png")


func _init() -> void:
	build("Achievements", [
		["Places", load("res://assets/gui/worldmap/pin.png"), Color(0.35, 0.75, 0.3), "Achievements"],
		["Gags", FORM.icon("gags"), Color(0.98, 0.5, 0.2), "Achievements"],
		["Cogs", FORM.icon("cogs"), Color(0.62, 0.45, 0.36), "Achievements"],
		["Cog Suits", FORM.icon("outfits"), Color(0.48, 0.5, 0.72), "Achievements"],
		["Toon Life", FORM.icon("toons"), Color(0.95, 0.45, 0.7), "Achievements"],
		["Wacky", load("res://assets/gui/achievements/silly.svg"), Color(0.6, 0.42, 0.85), "Achievements"],
		["Casino", load("res://assets/gui/achievements/chip.svg"), Color(0.86, 0.24, 0.3), "Achievements"],
		["Cog Nation", load("res://assets/gui/achievements/nation_city.svg"), Color(0.36, 0.42, 0.6), "Achievements"],
	])
	for group: int in _LIST.GROUPS.size():
		var head := Sketch.new(_draw_head.bind(group))
		sheets[group].add_child(head)
		_heads.append(head)
		var shelf := Shelf.new()
		sheets[group].add_child(shelf)
		_shelves.append(shelf)
	var rows := _LIST.rows()
	for index: int in rows.size():
		var tile := Tile.new(rows[index]["tint"] as Color, _draw_tile, index)
		tile.focus_mode = FOCUS_NONE
		tile.mouse_default_cursor_shape = Control.CURSOR_ARROW
		# The wheel still scrolls the list when the mouse is over a card.
		tile.mouse_filter = MOUSE_FILTER_PASS
		_shelves[int(rows[index]["group"])].add(tile)


func seat() -> void:
	var high := px * 2.1
	_heads[tab].put(Rect2(room.position, Vector2(room.size.x, high)))
	var top := room.position.y + high + 4.0
	_shelves[tab].put(Rect2(room.position.x, top, room.size.x, room.end.y - top), _COLUMNS, _paper.y * _TALL, px)


func fill() -> void:
	if tasks == null or loadout == null:
		return
	_LIST.look(tasks, loadout)
	_known = _LIST.facts(tasks, loadout)
	for tile: Tile in _shelves[tab].tiles:
		tile.show_as(_LIST.earned(String(_LIST.rows()[tile.at]["id"])) == 0, false)
	_heads[tab].queue_redraw()


## The Cog pictures arrive one at a time.
func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or not is_visible_in_tree():
		return
	_tick = 0.15
	for tile: Tile in _shelves[tab].tiles:
		var art := String(_LIST.rows()[tile.at]["art"])
		if art.begins_with("res://") or art.begins_with("map_") or bool(tile.get_meta("drawn", false)):
			continue
		if _PICTURE.waiting(art):
			_PICTURE.picture(art)
			return
		tile.set_meta("drawn", true)
		tile.queue_redraw()


func _draw_head(on: Control, group: int) -> void:
	var y := on.size.y * 0.5
	var done := _LIST.earned_count(group)
	var many := _LIST.total(group)
	var words := on.size.x * 0.3
	ART.fit(on, "%s: %d of %d" % [_LIST.GROUPS[group], done, many], Vector2(4.0, y), int(px * 1.1), words, FORM.INK, 0.0)
	ART.bar(on, Rect2(words + 8.0, y - px * 0.4, on.size.x - words * 2.0 - 16.0, px * 0.8), float(done) / float(maxi(many, 1)), 0.0, tint())
	ART.fit(on, "Earned in all: %d of %d" % [_LIST.earned_count(), _LIST.total()], Vector2(on.size.x - 4.0, y), int(px * 1.1), words, FORM.INK, 1.0)


func _draw_tile(tile: Tile) -> void:
	var row: Dictionary = _LIST.rows()[tile.at]
	var when := _LIST.earned(String(row["id"]))
	var box := tile.inside()
	var r := box.size.y * 0.34
	var hub := Vector2(box.position.x + r * 1.3, box.get_center().y)
	ART.medal(tile, hub, r, (row["tint"] as Color).lightened(0.35) if when > 0 else FORM.GREY, null, 0.0)
	_PICTURE.draw(tile, String(row["art"]), hub, r * 1.35, Color.WHITE if when > 0 else Color(1.0, 1.0, 1.0, 0.45))
	if bool(row["rare"]):
		_draw_star(tile, hub + Vector2(r * 0.78, -r * 0.72), r * 0.42)
	var left := hub.x + r * 1.3
	var wide := box.end.x - left - 7.0
	var y := box.position.y
	ART.fit(tile, String(row["title"]), Vector2(left, y + box.size.y * 0.21), tile.px, wide, FORM.INK, 0.0)
	var riddle := String(row["riddle"])
	prose(tile, riddle if riddle != "" and when == 0 else String(row["words"]), Rect2(left, y + box.size.y * 0.33, wide, box.size.y * 0.38), int(tile.px * 0.82), Color(FORM.INK, 0.8), 0.0)
	var foot := y + box.size.y * 0.84
	if when > 0:
		var by := tile.px * 0.5
		check(tile, Vector2(left + by, foot), by)
		var day := Time.get_date_dict_from_unix_time(when + int(Time.get_time_zone_from_system()["bias"]) * 60)
		ART.fit(tile, "Earned %d/%d/%d" % [day["month"], day["day"], day["year"]], Vector2(left + by * 2.6, foot), int(tile.px * 0.8), wide - by * 2.6, FORM.GREEN.darkened(0.45), 0.0)
	elif int(row["goal"]) > 1:
		var got := _LIST.have(row, _known)
		var count := wide * 0.52
		ART.bar(tile, Rect2(left + 2.0, foot - tile.px * 0.25, wide - count - 6.0, tile.px * 0.5), float(got) / float(row["goal"]), 0.0, row["tint"] as Color)
		ART.fit(tile, "%d of %d" % [got, row["goal"]], Vector2(box.end.x - 7.0, foot), int(tile.px * 0.78), count - 4.0, Color(FORM.INK, 0.8), 1.0)
	else:
		ART.fit(tile, "Rare" if bool(row["rare"]) else "Not yet", Vector2(left, foot), int(tile.px * 0.8), wide, Color(FORM.INK, 0.55), 0.0)


## Marks the rare ones.
func _draw_star(on: Control, hub: Vector2, r: float) -> void:
	var points := PackedVector2Array()
	for step: int in 10:
		points.append(hub + Vector2.from_angle(step * TAU / 10.0 - PI * 0.5) * (r if step % 2 == 0 else r * 0.5))
	on.draw_colored_polygon(points, ART.GOLD.lightened(0.15))
	points.append(points[0])
	on.draw_polyline(points, FORM.INK, maxf(r * 0.16, 1.5), true)
