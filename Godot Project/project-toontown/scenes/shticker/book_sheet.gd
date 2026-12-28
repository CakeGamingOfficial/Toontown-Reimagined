extends Control

## What the book's activity pages share: a row of tabs, the colored card under them, and
## the tiles, lists, trophies and lines of text on that card. A page calls `build`, puts
## its parts in `sheets`, and overrides `seat` to place them and `fill` to show what is new.

const ART := preload("res://scenes/shticker/card_art.gd")
const FORM := preload("res://scenes/shticker/toon_form.gd")
const BRONZE := Color(0.85, 0.54, 0.28)
const SILVER := Color(0.78, 0.82, 0.9)
const GOLD := Color(1.0, 0.8, 0.18)

var tab := 0
var px := 14
## The space inside the card.
var room := Rect2()
var title := Label.new()
var sheets: Array[Control] = []
## Which tab stands in each spot, from the left. Empty keeps the order they were made in.
var tab_order: PackedInt32Array = []
var _names: PackedStringArray = []
var _tints: Array[Color] = []
var _tabs: Array[FORM.Tab] = []
var _board := Control.new()
var _paper := Vector2.ZERO


## Each row is the tab's words, its picture, its color, and the title it puts on the page.
func build(id: String, rows: Array) -> void:
	name = id
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(title)
	for at: int in rows.size():
		var row: Array = rows[at]
		_tints.append(row[2] as Color)
		_names.append(String(row[3]))
		if rows.size() > 1:
			var press := FORM.Tab.new(String(row[0]), row[2] as Color)
			press.picture = row[1] as Texture2D
			press.pressed.connect(open_tab.bind(at))
			add_child(press)
			_tabs.append(press)
	_board.mouse_filter = MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	add_child(_board)
	for at: int in rows.size():
		var sheet := Control.new()
		sheet.mouse_filter = MOUSE_FILTER_IGNORE
		sheet.set_anchors_preset(PRESET_FULL_RECT)
		sheet.visible = at == 0
		add_child(sheet)
		sheets.append(sheet)
	title.text = _names[0]


## The parts of every sheet go in their places. `room` is ready.
func seat() -> void:
	pass


## The open sheet shows what the toon has now.
func fill() -> void:
	pass


func tint() -> Color:
	return _tints[tab]


func layout(page_size: Vector2) -> void:
	_paper = page_size
	px = maxi(int(page_size.y * 0.029), 11)
	_place()


func refresh() -> void:
	fill()


func open_tab(at: int) -> void:
	if tab == at:
		return
	tab = at
	for index: int in sheets.size():
		sheets[index].visible = index == at
	title.text = _names[at]
	_place()
	fill()


func _place() -> void:
	if _paper.y < 2.0:
		return
	theme = FORM.dress(tint(), px)
	var edge := _paper.x * 0.018
	var wide := _paper.x - edge * 2.0
	var top := _paper.y * 0.118
	if not _tabs.is_empty():
		var tab_y := _paper.y * 0.105
		var tab_h := _paper.y * 0.118
		var gap := wide * 0.01
		var tab_w := minf((wide - gap * float(_tabs.size() + 1)) / float(_tabs.size()), wide * 0.21)
		var left := edge + (wide - float(_tabs.size()) * (tab_w + gap) + gap) * 0.5
		for at: int in _tabs.size():
			var spot := at if tab_order.is_empty() else tab_order.find(at)
			_tabs[at].put(Rect2(left + float(spot) * (tab_w + gap), tab_y, tab_w, tab_h), px)
			_tabs[at].choose(at == tab)
		top = tab_y + tab_h - 3.0
	_board.position = Vector2(edge, top)
	_board.size = Vector2(wide, _paper.y * 0.985 - top)
	_board.queue_redraw()
	room = Rect2(_board.position + Vector2.ONE * 12.0, _board.size - Vector2.ONE * 24.0)
	seat()


func _draw_board() -> void:
	var area := Rect2(Vector2.ZERO, _board.size)
	ART.shape(_board, area.grow(-1.5), 14.0, tint().lightened(0.3), tint().darkened(0.05), FORM.INK, 2.4)
	ART.shape(_board, area.grow(-6.0), 10.0, Color.WHITE, ART.PAPER.lerp(tint(), 0.1))


## A part that only shows something. `look` draws it.
class Sketch extends Control:
	var look: Callable

	func _init(how: Callable) -> void:
		look = how
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func put(area: Rect2) -> void:
		position = area.position
		size = area.size
		queue_redraw()

	func _draw() -> void:
		if size.x > 8.0 and size.y > 8.0:
			look.call(self)


## A card to click. `look` draws what is on it.
class Tile extends FORM.Press:
	var look: Callable
	var at := 0
	var chosen := false
	## A dull card stands for something the toon does not have yet.
	var dull := false

	func _init(color: Color, how: Callable, index := 0) -> void:
		super("", color)
		look = how
		at = index

	func show_as(is_dull: bool, is_chosen: bool) -> void:
		dull = is_dull
		chosen = is_chosen
		queue_redraw()

	func inside() -> Rect2:
		return Rect2(1.5, 1.5, size.x - 3.0, size.y - 4.5)

	func _draw() -> void:
		if size.y < 8.0 or size.x < 8.0:
			return
		var edge := tint.lerp(FORM.GREY, 0.6) if dull else tint
		var area := inside()
		var bend := minf(minf(size.y, size.x) * 0.16, 12.0)
		ART.blob(self, Rect2(area.position + Vector2(0.0, 2.5), area.size), bend, edge.darkened(0.5), edge.darkened(0.5))
		var low := edge.lightened(0.62 if dull else 0.35)
		ART.shape(self, area, bend, low.lightened(0.6), FORM.YELLOW.lightened(0.5) if lit() else low, edge.darkened(0.4), 1.8)
		if chosen:
			ART.shape(self, area.grow(-2.0), bend, Color.TRANSPARENT, Color.TRANSPARENT, FORM.YELLOW, 3.0)
		look.call(self)


## Tiles in columns that scroll when there are more than fit.
class Shelf extends ScrollContainer:
	var tiles: Array[Tile] = []
	var _bed := Control.new()

	func _init() -> void:
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_bed.mouse_filter = Control.MOUSE_FILTER_PASS
		_bed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(_bed)

	func add(tile: Tile) -> void:
		tiles.append(tile)
		_bed.add_child(tile)

	func put(area: Rect2, columns: int, tall: float, letters: int) -> void:
		position = area.position
		size = area.size
		var shown := 0
		for tile: Tile in tiles:
			if tile.visible:
				shown += 1
		var lines := ceili(float(shown) / float(columns))
		var wide := area.size.x - (16.0 if float(lines) * tall > area.size.y else 0.0)
		var cell := Vector2(wide / float(columns), tall)
		var at := 0
		for tile: Tile in tiles:
			if not tile.visible:
				continue
			tile.put(Rect2(Vector2(float(at % columns), floorf(float(at) / float(columns))) * cell, cell - Vector2(5.0, 5.0)), letters)
			at += 1
		_bed.custom_minimum_size = Vector2(0.0, float(lines) * tall)


static func beans(amount: int) -> String:
	return "1 jellybean" if amount == 1 else "%d jellybeans" % amount


## The panel at the side of a sheet that tells more about one thing.
static func panel(on: Control, color: Color) -> void:
	ART.card(on, Rect2(Vector2.ZERO, on.size - Vector2(3.0, 5.0)), 14.0, color, 4.0)


## One line in the middle of a panel. Gives back where the next one goes.
static func line(on: Control, words: String, y: float, letters: int, ink := FORM.INK) -> float:
	ART.fit(on, words, Vector2(on.size.x * 0.5, y), letters, on.size.x - 24.0, ink)
	return y + float(letters) * 1.35


## A name on the left and its value on the right.
static func pair(on: Control, words: String, value: String, y: float, letters: int, ink := FORM.INK) -> float:
	ART.fit(on, words, Vector2(13.0, y), letters, on.size.x * 0.58 - 14.0, ink, 0.0)
	ART.fit(on, value, Vector2(on.size.x - 16.0, y), letters, on.size.x * 0.42 - 18.0, ink, 1.0)
	return y + float(letters) * 1.4


static func rule(on: Control, y: float, color: Color) -> void:
	on.draw_line(Vector2(12.0, y), Vector2(on.size.x - 15.0, y), Color(color, 0.6), 2.0, true)


## Words that go on to more lines, and get smaller until they fit the box.
static func prose(on: CanvasItem, words: String, area: Rect2, letters: int, ink := FORM.INK, side := 0.5) -> void:
	var font := ToonGui.font()
	var small := letters
	var rows := PackedStringArray()
	while true:
		rows = PackedStringArray()
		for part: String in words.split("\n"):
			var now := ""
			for word: String in part.split(" "):
				var longer := word if now == "" else now + " " + word
				if now != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x > area.size.x:
					rows.append(now)
					now = word
				else:
					now = longer
			rows.append(now)
		if small <= 9 or float(rows.size()) * float(small) * 1.3 <= area.size.y:
			break
		small -= 1
	var step := float(small) * 1.3
	var y := area.position.y + (area.size.y - step * float(rows.size())) * 0.5 + step * 0.5
	for row: String in rows:
		ART.write(on, row, Vector2(area.position.x + area.size.x * side, y), small, area.size.x, ink, Color.TRANSPARENT, 0, side)
		y += step


static func star(on: CanvasItem, hub: Vector2, by: float, color := GOLD) -> void:
	var points := PackedVector2Array()
	for step: int in 10:
		points.append(hub + Vector2.UP.rotated(float(step) * PI / 5.0) * (by if step % 2 == 0 else by * 0.48))
	on.draw_colored_polygon(points, color)
	points.append(points[0])
	on.draw_polyline(points, FORM.INK, maxf(by * 0.16, 1.0), true)


## A round sign with how many there are.
static func count_badge(on: CanvasItem, hub: Vector2, letters: int, count: int, color := FORM.YELLOW) -> void:
	var by := letters * 1.05
	on.draw_circle(hub, by, FORM.INK, true, -1.0, true)
	on.draw_circle(hub, by - 2.0, color, true, -1.0, true)
	ART.fit(on, str(count), hub, letters, by * 1.6, FORM.INK)


static func check(on: CanvasItem, hub: Vector2, by: float) -> void:
	on.draw_circle(hub, by, FORM.INK, true, -1.0, true)
	on.draw_circle(hub, by * 0.82, FORM.GREEN, true, -1.0, true)
	on.draw_polyline(PackedVector2Array([hub + Vector2(-0.42, 0.02) * by, hub + Vector2(-0.1, 0.36) * by, hub + Vector2(0.45, -0.32) * by]), Color.WHITE, by * 0.26, true)


## A big question mark for what has not been found.
static func mystery(on: CanvasItem, hub: Vector2, tall: float, color: Color) -> void:
	ART.write(on, "?", hub, int(tall), tall * 2.0, color.lightened(0.1), color.darkened(0.35), int(tall * 0.15))


## A cup with two handles on a wooden foot. Gives back the middle of the bowl and how big
## a picture there can be. One that is not won is only a shadow of it.
static func cup(on: CanvasItem, area: Rect2, metal: Color, won: bool) -> Vector3:
	var by := minf(area.size.x, area.size.y)
	var corner := area.position + (area.size - Vector2(by, by)) * 0.5
	var face := metal if won else Color(0.74, 0.73, 0.8)
	var low := face.darkened(0.28)
	var ink := FORM.INK if won else Color(0.52, 0.5, 0.62)
	var rim := maxf(by * 0.025, 1.2)
	for side: float in [-1.0, 1.0]:
		var hub := corner + Vector2(0.5 + side * 0.29, 0.29) * by
		on.draw_arc(hub, by * 0.125, 0.0, TAU, 28, ink, by * 0.09, true)
		on.draw_arc(hub, by * 0.125, 0.0, TAU, 28, low, by * 0.045, true)
	var bowl := PackedVector2Array([corner + Vector2(0.2, 0.08) * by, corner + Vector2(0.8, 0.08) * by])
	for step: int in 13:
		var turn := PI * float(step) / 12.0
		bowl.append(corner + Vector2(0.5 + 0.29 * cos(turn), 0.34 + 0.29 * sin(turn)) * by)
	var stem := PackedVector2Array([corner + Vector2(0.44, 0.58) * by, corner + Vector2(0.56, 0.58) * by, corner + Vector2(0.62, 0.8) * by, corner + Vector2(0.38, 0.8) * by])
	for piece: Array in [[stem, low], [bowl, face]]:
		var points: PackedVector2Array = piece[0]
		on.draw_colored_polygon(points, piece[1] as Color)
		points = points.duplicate()
		points.append(points[0])
		on.draw_polyline(points, ink, rim, true)
	ART.shape(on, Rect2(corner + Vector2(0.24, 0.79) * by, Vector2(0.52, 0.16) * by), by * 0.04, Color(0.72, 0.45, 0.25) if won else face, Color(0.5, 0.29, 0.15) if won else low, ink, rim)
	ART.shape(on, Rect2(corner + Vector2(0.16, 0.04) * by, Vector2(0.68, 0.09) * by), by * 0.04, face.lightened(0.5), face, ink, rim)
	if won:
		ART.blob(on, Rect2(corner + Vector2(0.27, 0.17) * by, Vector2(0.06, 0.24) * by), by * 0.03, Color(1.0, 1.0, 1.0, 0.75), Color(1.0, 1.0, 1.0, 0.2))
	return Vector3(corner.x + 0.5 * by, corner.y + 0.33 * by, by * 0.17)


## A row of trophies for collecting: each one with its number, and a line of progress.
static func draw_prize(tile: Tile, words: String, need: int, have: int, metal: Color, emblem: Callable) -> void:
	var won := have >= need
	var box := tile.inside()
	# The words keep their room on a short card, and the cup gives way.
	var side := minf(box.size.x * 0.82, box.size.y - float(tile.px) * 3.6)
	var bowl := cup(tile, Rect2(box.get_center().x - side * 0.5, box.position.y + box.size.y * 0.06, side, side), metal, won)
	if won:
		emblem.call(tile, Vector2(bowl.x, bowl.y), bowl.z)
	else:
		mystery(tile, Vector2(bowl.x, bowl.y), bowl.z * 1.7, FORM.GREY)
	var middle := box.get_center().x
	var letters := tile.px
	var foot := box.end.y
	ART.fit(tile, words, Vector2(middle, foot - letters * 2.7), letters, box.size.x - 10.0, FORM.INK)
	if won:
		check(tile, Vector2(middle, foot - letters * 1.1), letters * 0.62)
	else:
		ART.fit(tile, "%d of %d" % [have, need], Vector2(middle, foot - letters * 1.55), int(letters * 0.9), box.size.x - 10.0, Color(FORM.INK, 0.8))
		ART.bar(tile, Rect2(box.position.x + 9.0, foot - letters * 0.85, box.size.x - 18.0, letters * 0.45), float(have) / float(maxi(need, 1)), 0.0, tile.tint)
