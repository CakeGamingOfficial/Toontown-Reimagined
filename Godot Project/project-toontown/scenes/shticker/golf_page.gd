extends "res://scenes/shticker/book_sheet.gd"

## GolfPage. The best score on each course and hole, with the hole's par, and the thirty
## trophies in their ten kinds. Ten trophies of any kind earn a cup, which is a Laff point.

const _RECORDS := preload("res://scenes/golf/golf_records.gd")
const _RULES := preload("res://scenes/golf/minigolf_rules.gd")
const _GREEN := Color(0.25, 0.7, 0.45)
const _AMBER := Color(0.95, 0.66, 0.2)
const _METALS: Array[Color] = [BRONZE, SILVER, GOLD]
const _CUPS: PackedStringArray = ["Bronze Cup", "Silver Cup", "Gold Cup"]
const _KINDS: PackedStringArray = [
	"Courses completed", "Courses under par", "Holes in one", "Eagles or better", "Birdies or better",
	"Pars or better", "Multiplayer courses", "Walk In The Par wins", "Hole Some Fun wins", "Kit And Caboodle wins",
]

var _courses: Array[Tile] = []
var _holes: Array[Sketch] = []
var _legend: Sketch
var _kinds: Array[Tile] = []
var _cups: Array[Tile] = []
var _line: Sketch
var _pars: PackedInt32Array = []


func _init() -> void:
	build("Golf", [
		["Records", FORM.icon("flag"), _GREEN, "Golfing Records"],
		["Trophies", FORM.icon("trophy"), _AMBER, "Golfing Trophies"],
	])
	for at: int in _RULES.COURSE_TITLES.size():
		_courses.append(_still(0, _GREEN, _draw_course, at))
	for at: int in _RULES.HOLE_TITLES.size():
		_pars.append(int(_RULES.hole(at)["par"]))
	# Three columns of twelve, so every hole is on the page at once.
	for column: int in 3:
		var list := Sketch.new(_draw_holes.bind(column))
		sheets[0].add_child(list)
		_holes.append(list)
	_legend = Sketch.new(_draw_legend)
	sheets[0].add_child(_legend)
	for at: int in _KINDS.size():
		_kinds.append(_still(1, _AMBER, _draw_kind, at))
	for at: int in _CUPS.size():
		_cups.append(_still(1, _AMBER, _draw_cup, at))
	_line = Sketch.new(_draw_line)
	sheets[1].add_child(_line)


## A card that only shows something.
func _still(sheet: int, color: Color, how: Callable, at: int) -> Tile:
	var tile := Tile.new(color, how, at)
	tile.mouse_filter = MOUSE_FILTER_IGNORE
	sheets[sheet].add_child(tile)
	return tile


func seat() -> void:
	var top := room.size.y * 0.2
	var each := room.size.x / 3.0
	for tile: Tile in _courses:
		tile.put(Rect2(room.position.x + each * float(tile.at) + 2.0, room.position.y, each - 6.0, top - 4.0), px)
	var foot := px * 1.7
	for column: int in _holes.size():
		_holes[column].put(Rect2(room.position.x + each * float(column) + 2.0, room.position.y + top + 2.0, each - 6.0, room.size.y - top - foot - 4.0))
	_legend.put(Rect2(room.position.x, room.end.y - foot, room.size.x, foot))
	var left := room.size.x * 0.76
	var cell := Vector2(left / 2.0, room.size.y / 5.0)
	for tile: Tile in _kinds:
		var spot := Vector2(floorf(float(tile.at) / 5.0), float(tile.at % 5))
		tile.put(Rect2(room.position + spot * cell, cell - Vector2(5.0, 5.0)), px)
	var line_h := px * 3.4
	var tall := (room.size.y - line_h) / 3.0
	for tile: Tile in _cups:
		tile.put(Rect2(room.position.x + left + 2.0, room.position.y + tall * float(tile.at), room.size.x - left - 4.0, tall - 5.0), px)
	_line.put(Rect2(room.position.x + left, room.end.y - line_h, room.size.x - left, line_h))


func fill() -> void:
	var courses := _RECORDS.course_best()
	for tile: Tile in _courses:
		tile.show_as(courses[tile.at] == 0, false)
	for list: Sketch in _holes:
		list.queue_redraw()
	var won := _RECORDS.trophies()
	for tile: Tile in _kinds:
		tile.show_as(won[tile.at * 3] == 0, false)
	var cups := _RECORDS.cups()
	for tile: Tile in _cups:
		tile.show_as(cups[tile.at] == 0, false)
	_line.queue_redraw()


func _draw_course(tile: Tile) -> void:
	var box := tile.inside()
	var best := _RECORDS.course_best()[tile.at]
	var side := box.size.y * 0.72
	tile.draw_texture_rect(FORM.icon("flag"), Rect2(Vector2(9.0, box.get_center().y - side * 0.5), Vector2(side, side)), false, Color.WHITE if best > 0 else Color(1.0, 1.0, 1.0, 0.45))
	var x := side + 16.0
	var wide := box.end.x - x - 8.0
	ART.fit(tile, _RULES.COURSE_TITLES[tile.at], Vector2(x, box.size.y * 0.24), px, wide, FORM.INK, 0.0)
	ART.fit(tile, "%d holes" % _RULES.holes_for(tile.at), Vector2(x, box.size.y * 0.5), int(px * 0.88), wide, Color(FORM.INK, 0.75), 0.0)
	ART.fit(tile, "Best score %d" % best if best > 0 else "Not played yet", Vector2(x, box.size.y * 0.77), px, wide, _GREEN.darkened(0.5) if best > 0 else Color(FORM.INK, 0.6), 0.0)


func _draw_holes(on: Sketch, column: int) -> void:
	var best := _RECORDS.hole_best()
	var each := ceili(float(best.size()) / 3.0)
	var step := on.size.y / float(each)
	var letters := mini(px, int(step * 0.66))
	for row: int in each:
		var hole := column * each + row
		if hole >= best.size():
			return
		var y := step * (float(row) + 0.5)
		var shade := Color(_GREEN.lightened(0.7), 0.85 if row % 2 == 0 else 0.35)
		ART.blob(on, Rect2(0.0, y - step * 0.46, on.size.x, step * 0.92), step * 0.3, shade, shade)
		var score := best[hole]
		ART.fit(on, _RULES.HOLE_TITLES[hole], Vector2(8.0, y), letters, on.size.x * 0.6 - 8.0, FORM.INK if score > 0 else Color(FORM.INK, 0.6), 0.0)
		ART.fit(on, "Par %d" % _pars[hole], Vector2(on.size.x * 0.73, y), int(letters * 0.88), on.size.x * 0.22, Color(FORM.INK, 0.6))
		var hub := Vector2(on.size.x - step * 0.62, y)
		var by := step * 0.42
		if score == 0:
			ART.write(on, "-", hub, letters, by * 2.0, Color(FORM.INK, 0.5))
			continue
		on.draw_circle(hub, by, FORM.INK, true, -1.0, true)
		on.draw_circle(hub, by - 1.6, _score_color(score, _pars[hole]), true, -1.0, true)
		ART.write(on, str(score), hub, letters, by * 1.7, FORM.INK)


func _score_color(score: int, par: int) -> Color:
	if score == 1:
		return GOLD
	if score < par:
		return Color(0.55, 0.9, 0.5)
	return Color.WHITE if score == par else Color(1.0, 0.72, 0.66)


func _draw_legend(on: Sketch) -> void:
	var x := on.size.x * 0.1
	for row: Array in [[GOLD, "Hole in one"], [Color(0.55, 0.9, 0.5), "Under par"], [Color.WHITE, "Par"], [Color(1.0, 0.72, 0.66), "Over par"]]:
		var hub := Vector2(x, on.size.y * 0.58)
		on.draw_circle(hub, px * 0.5, FORM.INK, true, -1.0, true)
		on.draw_circle(hub, px * 0.5 - 1.5, row[0] as Color, true, -1.0, true)
		ART.fit(on, String(row[1]), hub + Vector2(px * 0.8, 0.0), int(px * 0.92), on.size.x * 0.2, Color(FORM.INK, 0.8), 0.0)
		x += on.size.x * 0.22


## Three trophies of one kind, and how far the next one is.
func _draw_kind(tile: Tile) -> void:
	var box := tile.inside()
	var need: Array = _RECORDS._NEED[tile.at]
	var have := _RECORDS.history()[tile.at]
	var side := box.size.y * 0.62
	for step: int in 3:
		var won := have >= int(need[step])
		var area := Rect2(box.end.x - (side * 0.86) * float(3 - step) - 5.0, box.size.y * 0.06, side, side)
		var bowl := cup(tile, area, _METALS[step], won)
		if won:
			_draw_ball(tile, Vector2(bowl.x, bowl.y), bowl.z * 0.85)
	var wide := box.size.x - side * 2.6 - 18.0
	ART.fit(tile, _KINDS[tile.at], Vector2(9.0, box.size.y * 0.24), px, wide, FORM.INK, 0.0)
	var goal := 0
	for step: int in 3:
		if have < int(need[step]):
			goal = int(need[step])
			break
	ART.fit(tile, "All three won!" if goal == 0 else "%d of %d" % [have, goal], Vector2(9.0, box.size.y * 0.52), px, wide, Color(FORM.INK, 0.78), 0.0)
	ART.bar(tile, Rect2(11.0, box.size.y * 0.79, box.size.x - 24.0, box.size.y * 0.09), 1.0 if goal == 0 else float(have) / float(goal), 0.0, FORM.GREEN if goal > 0 else GOLD)


func _draw_ball(on: CanvasItem, hub: Vector2, by: float) -> void:
	on.draw_circle(hub, by, FORM.INK, true, -1.0, true)
	on.draw_circle(hub, by * 0.84, Color.WHITE, true, -1.0, true)
	for spot: Vector2 in [Vector2(-0.3, -0.3), Vector2(0.2, -0.4), Vector2(0.0, 0.05), Vector2(0.42, 0.1), Vector2(-0.4, 0.25), Vector2(0.12, 0.46)]:
		on.draw_circle(hub + spot * by, by * 0.1, Color(0.68, 0.7, 0.78), true, -1.0, true)


func _won() -> int:
	return _RECORDS.trophies().count(1)


func _draw_cup(tile: Tile) -> void:
	draw_prize(tile, _CUPS[tile.at], (tile.at + 1) * 10, _won(), _METALS[tile.at], _draw_ball)


func _draw_line(on: Sketch) -> void:
	prose(on, "Every 10 trophies win a cup and 1 Laff point.", Rect2(6.0, 0.0, on.size.x - 12.0, on.size.y), px)
