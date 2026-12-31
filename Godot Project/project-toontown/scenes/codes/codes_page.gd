extends "res://scenes/shticker/book_sheet.gd"

## The Codes page of the Shticker Book. A player types a code, and the prize pops up under
## it. The codes this Toon has used are listed beside it.

signal prize_came

const _BOOK := preload("res://scenes/codes/code_book.gd")
const _PRIZES := preload("res://scenes/codes/code_prizes.gd")
const _PICTURE := preload("res://scenes/catalog/item_picture.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _WIN := preload("res://assets/audio/sfx/MG_win.ogg")
const _TINT := Color(0.98, 0.42, 0.62)
const _POP := 0.45
const _RAYS := 14
const _LAFF := preload("res://assets/gui/quests/icons/laff.png")
const _ART_OF := {"beans": "beans", "gags": "gags", "sos": "cards", "unite": "shout", "title": "names"}

var _ask := Sketch.new(_draw_ask)
var _show := Sketch.new(_draw_show)
var _list := Sketch.new(_draw_list)
var _shelf := Shelf.new()
var _entry := LineEdit.new()
var _send := FORM.Push.new("Use Code", FORM.GREEN)
var _booth := _BOOTH.new()
var _voice := AudioStreamPlayer.new()
var _pictures: Array[Control] = []
var _seen := -1
var _age := 10.0


static func tab_icon() -> Texture2D:
	return load("res://assets/gui/shticker/pages/codes.png")


func _init() -> void:
	build("Codes", [["Codes", tab_icon(), _TINT, "Codes"]])
	for part: Control in [_ask, _show, _list, _shelf, _entry, _send]:
		sheets[0].add_child(part)
	_entry.placeholder_text = "Type a code here"
	_entry.max_length = 40
	_entry.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entry.context_menu_enabled = false
	_entry.text_submitted.connect(func(_words: String) -> void: _use())
	_entry.text_changed.connect(_capitals)
	_send.pressed.connect(_use)
	_voice.stream = _WIN
	_voice.volume_db = -6.0
	add_child(_voice)
	add_child(_booth)


func seat() -> void:
	var gap := px * 0.7
	var left := room.size.x * 0.62
	var high := px * 6.6
	_ask.put(Rect2(room.position, Vector2(left, high)))
	var line := px * 2.3
	var button := px * 7.4
	_entry.add_theme_font_size_override("font_size", int(px * 1.25))
	_entry.position = room.position + Vector2(px, px * 2.9)
	_entry.size = Vector2(left - button - px * 2.6, line)
	_send.put(Rect2(room.position + Vector2(left - button - px, px * 2.8), Vector2(button, line + px * 0.35)), int(px * 1.1))
	_show.put(Rect2(room.position + Vector2(0.0, high + gap), Vector2(left, room.size.y - high - gap)))
	var beside := Rect2(room.position + Vector2(left + gap, 0.0), Vector2(room.size.x - left - gap, room.size.y))
	_list.put(beside)
	var top := px * 2.6
	_shelf.put(Rect2(beside.position + Vector2(8.0, top), beside.size - Vector2(18.0, top + 12.0)), 1, px * 4.6, px)
	_seat_pictures()


func fill() -> void:
	_BOOK.look()
	_BOOK.clear()
	_entry.clear()
	_fresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_BOOK.tick()
	if _seen != _BOOK.news:
		_fresh()
	if _age < _POP or not _BOOK.prize.is_empty():
		_age += delta
		_show.queue_redraw()
		var big := _bounce()
		for picture: Control in _pictures:
			picture.scale = Vector2.ONE * big


## The prize springs up a little too big and settles.
func _bounce() -> float:
	var at := clampf(_age / _POP, 0.0, 1.0)
	return 1.0 + 2.7 * pow(at - 1.0, 3.0) + 1.7 * pow(at - 1.0, 2.0)


func _fresh() -> void:
	_seen = _BOOK.news
	for picture: Control in _pictures:
		picture.queue_free()
	_pictures.clear()
	for prize: Dictionary in _prizes():
		var picture: Control = _PICTURE.new() if String(prize["kind"]) == "item" else TextureRect.new()
		_show.add_child(picture)
		_pictures.append(picture)
		if picture is TextureRect:
			(picture as TextureRect).texture = _LAFF if String(prize["kind"]) == "laff" else FORM.icon(String(_ART_OF.get(String(prize["kind"]), "party")))
			(picture as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			(picture as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.mouse_filter = MOUSE_FILTER_IGNORE
		else:
			picture.set("booth", _booth)
			picture.call("show_item", _PRIZES.fitting(prize, ToonRoster.selected_style()))
	if not _pictures.is_empty():
		_age = 0.0
		_entry.clear()
		_voice.play()
		prize_came.emit()
	var rows := _BOOK.used()
	if _shelf.tiles.size() != rows.size():
		for tile: Tile in _shelf.tiles:
			tile.queue_free()
		_shelf.tiles.clear()
		for at: int in rows.size():
			var tile := Tile.new(_TINT, _draw_used, at)
			tile.focus_mode = FOCUS_NONE
			tile.mouse_default_cursor_shape = Control.CURSOR_ARROW
			tile.mouse_filter = MOUSE_FILTER_PASS
			_shelf.add(tile)
	if room.size.x > 0.0:
		seat()


func _prizes() -> Array:
	return _BOOK.prize.get("prizes", [])


func _capitals(words: String) -> void:
	var at := _entry.caret_column
	_entry.text = words.to_upper()
	_entry.caret_column = at


func _use() -> void:
	_BOOK.try_code(_entry.text)


## Every prize gets a spot in one row, or two rows when there are more than three.
func _spot(at: int) -> Rect2:
	var many := _pictures.size()
	var across := many if many <= 3 else ceili(many / 2.0)
	var down := 1 if many <= 3 else 2
	var row := floori(float(at) / float(across))
	var in_row := mini(many - row * across, across)
	var area := Rect2(px, px * 2.4, _show.size.x - px * 2.0, _show.size.y - px * 6.4)
	var cell := Vector2(area.size.x / float(across), area.size.y / float(down))
	var from := area.position.x + (area.size.x - cell.x * float(in_row)) * 0.5
	return Rect2(from + cell.x * float(at % across), area.position.y + cell.y * float(row), cell.x, cell.y)


## How big the picture in a spot is. Its name goes right under it.
func _picture_size(spot: Rect2) -> float:
	return minf(spot.size.x * 0.8, spot.size.y - px * 2.0)


func _seat_pictures() -> void:
	for at: int in _pictures.size():
		var spot := _spot(at)
		var by := _picture_size(spot)
		_pictures[at].size = Vector2(by, by)
		_pictures[at].pivot_offset = Vector2(by, by) * 0.5
		_pictures[at].position = spot.position + Vector2(spot.size.x - by, spot.size.y - by - px * 2.0) * 0.5


func _draw_ask(on: Control) -> void:
	panel(on, FORM.YELLOW)
	ART.fit(on, "Have a code? Type it in to get a prize!", Vector2(on.size.x * 0.5, px * 1.6), int(px * 1.15), on.size.x - px * 2.0, FORM.INK)


func _draw_show(on: Control) -> void:
	var won := not _pictures.is_empty()
	panel(on, _TINT if won or _BOOK.said == "" or _BOOK.happy else FORM.BLUE)
	var hub := on.size * 0.5
	if not won:
		if _BOOK.said != "":
			prose(on, _BOOK.said, Rect2(px * 2.0, px, on.size.x - px * 4.0, on.size.y - px * 2.0), int(px * 1.5), FORM.INK)
			return
		var by := minf(on.size.x * 0.5, on.size.y * 0.55)
		on.draw_texture_rect(tab_icon(), Rect2(hub + Vector2(-by * 0.5, -by * 0.62), Vector2(by, by)), false, Color(1.0, 1.0, 1.0, 0.75))
		ART.fit(on, "Your prize shows up here!", Vector2(hub.x, hub.y + by * 0.55), px, on.size.x - px * 2.0, Color(FORM.INK, 0.75))
		return
	var far := minf(on.size.x, on.size.y) * 0.46 * minf(_age / _POP, 1.0)
	for ray: int in _RAYS:
		var turn := TAU * float(ray) / float(_RAYS) + _age * 0.25
		var wide := TAU / float(_RAYS) * 0.25
		on.draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.RIGHT.rotated(turn - wide) * far, hub + Vector2.RIGHT.rotated(turn + wide) * far]), Color(FORM.YELLOW, 0.3))
	ART.fit(on, "You got a prize!" if _pictures.size() == 1 else "You got %d prizes!" % _pictures.size(), Vector2(hub.x, px * 1.5), int(px * 1.35), on.size.x - px * 2.0, FORM.INK)
	var prizes := _prizes()
	for at: int in _pictures.size():
		var spot := _spot(at)
		ART.fit(on, _PRIZES.words(prizes[at]), Vector2(spot.get_center().x, spot.get_center().y + _picture_size(spot) * 0.5 + px * 0.1), int(px * 1.05), spot.size.x - 6.0, FORM.INK)
	prose(on, _BOOK.said, Rect2(px, on.size.y - px * 4.0, on.size.x - px * 2.0, px * 3.2), int(px * 0.9), Color(FORM.INK, 0.85))


func _draw_list(on: Control) -> void:
	panel(on, FORM.BLUE)
	line(on, "Codes You Used", px * 1.4, int(px * 1.1))
	if _BOOK.used().is_empty():
		prose(on, "None yet!", Rect2(12.0, px * 3.0, on.size.x - 24.0, on.size.y - px * 5.0), px, Color(FORM.INK, 0.6))


func _draw_used(tile: Tile) -> void:
	var rows := _BOOK.used()
	if tile.at >= rows.size():
		return
	var row: Dictionary = rows[tile.at]
	var box := tile.inside()
	var by := tile.px * 0.55
	check(tile, Vector2(box.position.x + by * 2.0, box.position.y + box.size.y * 0.27), by)
	var left := box.position.x + by * 3.8
	var day := Time.get_date_dict_from_unix_time(int(row["at"]) + int(Time.get_time_zone_from_system()["bias"]) * 60)
	var date := "%d/%d" % [day["month"], day["day"]]
	ART.fit(tile, date, Vector2(box.end.x - 7.0, box.position.y + box.size.y * 0.27), int(tile.px * 0.8), tile.px * 3.2, Color(FORM.INK, 0.7), 1.0)
	ART.fit(tile, String(row["said"]), Vector2(left, box.position.y + box.size.y * 0.27), tile.px, box.end.x - left - tile.px * 3.6, FORM.INK, 0.0)
	prose(tile, String(row["words"]), Rect2(box.position.x + 8.0, box.position.y + box.size.y * 0.46, box.size.x - 16.0, box.size.y * 0.48), int(tile.px * 0.82), Color(FORM.INK, 0.85), 0.0)
