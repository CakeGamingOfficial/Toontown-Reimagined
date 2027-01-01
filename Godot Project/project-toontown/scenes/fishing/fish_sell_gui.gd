extends Control

## FishSellGUI. Every fish in the bucket has its own box, the chosen one swims beside
## them, and the big button sells the lot. The fisherman's AI closes it after 30 seconds
## without a click.

signal finished(reason: String)

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _PHOTO := preload("res://scenes/fishing/fish_photo.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _BRIGHT := preload("res://scenes/gui/bright_card.gd")
const _CLOCK := preload("res://scenes/gui/game_clock.gd")
const _CARD := Vector2(860.0, 590.0)
const _ACROSS := 5
const _SECONDS := 30.0
const _WATER := Color(0.42, 0.78, 0.98)
const _GOLD := Color(1.0, 0.72, 0.12)
## A fish this rare gets a gold box.
const _RARE := 7
const _SOFT := Color(0.35, 0.33, 0.55)

var toon_name := "Toon"
var _rows: Array = []
## For each fish, "New!" the first time that kind of fish is sold, "Record!" for the
## heaviest one yet, or nothing.
var _news: Array[String] = []
var _fresh := 0
var _worth := 0
var _times := 1
var _picked := 0
var _left := _SECONDS
var _age := 0.0
var _closed := false
var _k := 1.0
var _tiles: Array[Tile] = []
var _photo: _PHOTO
var _stills: _PHOTO
var _clock: Control
var _sell: _FORM.Push
var _keep: _FORM.Push


## One fish from the bucket, with what it is worth in the corner.
class Tile extends _FORM.Press:
	var picture: Texture2D
	var beans := 0
	var news := ""
	var gold := false
	var chosen := false
	var filled := false

	func _enter_tree() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var step := size.y / 80.0
		var area := Rect2(Vector2.ONE * 2.0 * step, size - Vector2(4.0, 7.0) * step)
		if not filled:
			_ART.shape(self, area, 13.0 * step, Color(0.2, 0.5, 0.8, 0.1), Color(0.2, 0.5, 0.8, 0.16), Color(0.2, 0.5, 0.8, 0.3), 2.0 * step)
			return
		var rim := _FORM.GREEN if chosen else (_GOLD if gold else _FORM.BLUE)
		if not sunk():
			_ART.shape(self, Rect2(area.position + Vector2(0.0, 4.0 * step), area.size), 13.0 * step, rim.darkened(0.4), rim.darkened(0.4))
		var top := Color.WHITE if lit() or chosen else Color(0.93, 0.98, 1.0)
		var foot := Color(1.0, 0.92, 0.6) if gold else Color(0.68, 0.89, 1.0)
		_ART.shape(self, area, 13.0 * step, top, foot.lightened(0.4) if lit() else foot, rim, (4.0 if chosen else 2.5) * step)
		if picture != null:
			var side := minf(area.size.y * 0.8, area.size.x * 0.76)
			draw_texture_rect(picture, Rect2(area.get_center() - Vector2(side * 0.5, side * 0.56), Vector2.ONE * side), false)
		var tag := Rect2(area.end - Vector2(48.0, 24.0) * step, Vector2(45.0, 21.0) * step)
		_ART.shape(self, tag, 10.0 * step, Color(0.2, 0.27, 0.62), Color(0.3, 0.39, 0.8))
		_BRIGHT.bean(self, tag.position + Vector2(11.0, 10.5) * step, 17.0 * step)
		_ART.write(self, str(beans), tag.position + Vector2(31.0, 10.5) * step, int(15.0 * step), 24.0 * step, Color.WHITE)
		if news != "":
			var flag := Rect2(area.position, Vector2(56.0 if news == "Record!" else 40.0, 19.0) * step)
			var dye := _FORM.RED if news == "New!" else Color(0.62, 0.36, 0.88)
			_ART.shape(self, flag, 8.0 * step, dye.lightened(0.25), dye, Color.WHITE, 1.5 * step)
			_ART.write(self, news, flag.get_center(), int(13.0 * step), flag.size.x - 6.0 * step, Color.WHITE)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rows = _TANK.fish()
	_times = maxi(_HOLIDAYS.bean_scale("fish"), 1)
	_worth = _TANK.worth()
	_read_news()
	for at: int in _TANK.max_count():
		var tile := Tile.new("", _FORM.BLUE)
		tile.mouse_filter = MOUSE_FILTER_STOP
		tile.filled = at < _rows.size()
		tile.disabled = not tile.filled
		if tile.filled:
			var row: Dictionary = _rows[at]
			tile.beans = _BEANS.boosted(int(row["value"]) * _times)
			tile.news = _news[at]
			tile.gold = _TANK.rarity(int(row["genus"]), int(row["species"])) >= _RARE
			tile.pressed.connect(_pick.bind(at))
		else:
			tile.mouse_default_cursor_shape = Control.CURSOR_ARROW
		add_child(tile)
		_tiles.append(tile)
	_stills = _PHOTO.new()
	add_child(_stills)
	_photo = _PHOTO.new()
	_photo.name = "FishPhoto"
	add_child(_photo)
	_photo.tint_water(_WATER)
	_clock = _CLOCK.new()
	add_child(_clock)
	_keep = _button("Keep Fish", _FORM.RED, "cancel")
	_sell = _button("Sell All", _FORM.GREEN, "sold")
	get_viewport().size_changed.connect(_layout)
	_layout()
	_pick(0)
	_draw_stills()


func _button(words: String, tint: Color, reason: String) -> _FORM.Push:
	var button := _FORM.Push.new(words, tint)
	button.name = words
	button.mouse_filter = MOUSE_FILTER_STOP
	button.pressed.connect(_finish.bind(reason))
	add_child(button)
	return button


func _key(row: Dictionary) -> String:
	return "%d:%d" % [int(row["genus"]), int(row["species"])]


## Only the first of two new fish of one kind is new, and only the heaviest is a record.
func _read_news() -> void:
	var first := {}
	var heaviest := {}
	for at: int in _rows.size():
		var row: Dictionary = _rows[at]
		var key := _key(row)
		if not first.has(key):
			first[key] = at
			heaviest[key] = at
		elif int(row["weight"]) > int((_rows[int(heaviest[key])] as Dictionary)["weight"]):
			heaviest[key] = at
	for at: int in _rows.size():
		var row: Dictionary = _rows[at]
		var key := _key(row)
		var best := _TANK.best_weight(int(row["genus"]), int(row["species"]))
		var word := ""
		if best < 0 and int(first[key]) == at:
			word = "New!"
			_fresh += 1
		elif best >= 0 and int(row["weight"]) > best and int(heaviest[key]) == at:
			word = "Record!"
		_news.append(word)


func _process(delta: float) -> void:
	if _closed:
		return
	_age += delta
	_left -= delta
	_clock.call("show_time", _left, _SECONDS)
	# It pops in, with a small bounce.
	if _age - delta < 0.28:
		var grow := minf(_age / 0.28, 1.0)
		pivot_offset = size * 0.5
		scale = Vector2.ONE * (1.0 + sin(grow * PI) * 0.05 - (1.0 - grow) * 0.3)
	if _left <= 0.0:
		_finish("timeout")


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _closed or key == null or not key.pressed or key.echo:
		return
	if key.keycode != KEY_ESCAPE and key.physical_keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	_finish("cancel")


func _box() -> Rect2:
	return Rect2((get_viewport_rect().size - _CARD * _k) * 0.5, _CARD * _k)


func _layout() -> void:
	var view := get_viewport_rect().size
	if view.y < 2.0:
		return
	_k = minf(view.y / 720.0 * maxf(_UI.size_up(), 1.0), minf(view.x * 0.96 / _CARD.x, view.y * 0.96 / _CARD.y))
	var at := _box().position
	var cell := Vector2(101.0, 84.0)
	for index: int in _tiles.size():
		var spot := Vector2(float(index % _ACROSS), floorf(float(index) / _ACROSS))
		_tiles[index].put(Rect2(at + (Vector2(27.0, 114.0) + spot * cell) * _k, Vector2(96.0, 80.0) * _k), 0)
	_photo.position = at + Vector2(560.0, 128.0) * _k
	_photo.size = Vector2(262.0, 170.0) * _k
	_clock.call("put", at + Vector2(816.0, 28.0) * _k, 42.0 * _k)
	_keep.put(Rect2(at + Vector2(436.0, 518.0) * _k, Vector2(168.0, 52.0) * _k), int(24.0 * _k))
	_sell.put(Rect2(at + Vector2(618.0, 518.0) * _k, Vector2(216.0, 52.0) * _k), int(29.0 * _k))
	queue_redraw()


func _draw() -> void:
	var k := _k
	var box := _box()
	var at := box.position
	_BRIGHT.frame(self, box, "Sell Your Fish", _FORM.BLUE, k)
	_ART.fit(self, "Hi, %s! Would you like to sell your fish?" % toon_name, Vector2(box.get_center().x, at.y + 86.0 * k), int(24.0 * k), 780.0 * k, _ART.INK)
	var side := Rect2(at + Vector2(546.0, 114.0) * k, Vector2(290.0, 334.0) * k)
	_ART.shape(self, side, 18.0 * k, Color(0.85, 0.95, 1.0), Color(0.7, 0.88, 1.0), _FORM.BLUE, 3.0 * k)
	if _picked < _rows.size():
		_draw_chosen(side, _rows[_picked], k)
	_draw_bucket(at, k)
	_draw_pay(Rect2(at + Vector2(27.0, 518.0) * k, Vector2(394.0, 52.0) * k), k)


func _draw_chosen(side: Rect2, row: Dictionary, k: float) -> void:
	_ART.shape(self, _photo.get_rect().grow(4.0 * k), 9.0 * k, _FORM.BLUE.lightened(0.2), _FORM.BLUE.darkened(0.15), _ART.INK, 2.0 * k)
	var middle := side.get_center().x
	_ART.fit(self, String(row["name"]), Vector2(middle, side.position.y + 212.0 * k), int(27.0 * k), 268.0 * k, _ART.INK)
	var note := ""
	if _news[_picked] == "New!":
		note = "You never sold one before!"
	elif _news[_picked] == "Record!":
		note = "Your heaviest one yet!"
	else:
		var rare := _TANK.rarity(int(row["genus"]), int(row["species"]))
		note = "Very rare" if rare > 8 else ("Rare" if rare >= _RARE else ("Uncommon" if rare > 3 else "Common"))
	_ART.write(self, note, Vector2(middle, side.position.y + 238.0 * k), int(17.0 * k), 262.0 * k, _SOFT)
	for half: int in 2:
		var pill := Rect2(side.position + Vector2(12.0 + half * 137.0, 256.0) * k, Vector2(129.0, 66.0) * k)
		var dye := _FORM.BLUE if half == 0 else _FORM.YELLOW
		_ART.shape(self, pill, 14.0 * k, Color.WHITE, dye.lightened(0.7), dye, 2.5 * k)
		_ART.write(self, "Weight" if half == 0 else "Worth", pill.position + Vector2(64.5, 16.0) * k, int(15.0 * k), 110.0 * k, _SOFT)
		if half == 0:
			_ART.write(self, _TANK.weight_line(int(row["weight"])).trim_prefix("Weight: "), pill.position + Vector2(64.5, 43.0) * k, int(19.0 * k), 116.0 * k, _ART.INK)
		else:
			_BRIGHT.bean(self, pill.position + Vector2(36.0, 43.0) * k, 31.0 * k)
			_ART.write(self, str(_BEANS.boosted(int(row["value"]) * _times)), pill.position + Vector2(78.0, 43.0) * k, int(27.0 * k), 56.0 * k, _ART.INK)


## How full the bucket is, and what selling it does for the album.
func _draw_bucket(at: Vector2, k: float) -> void:
	draw_texture_rect(_FORM.icon("bucket"), Rect2(at + Vector2(28.0, 460.0) * k, Vector2.ONE * 42.0 * k), false)
	_ART.bar(self, Rect2(at + Vector2(82.0, 471.0) * k, Vector2(150.0, 20.0) * k), float(_rows.size()) / _TANK.max_count(), 0.0, _FORM.BLUE)
	_ART.write(self, "%d of %d fish" % [_rows.size(), _TANK.max_count()], at + Vector2(246.0, 481.0) * k, int(19.0 * k), 130.0 * k, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	var sold := _TANK.collected()
	var album := "%d of %d kinds of fish sold" % [sold, _TANK.TOTAL]
	if _fresh > 0:
		album += ", and %d new!" % _fresh
	if floori(float(sold + _fresh) / _TANK.PER_TROPHY) > floori(float(sold) / _TANK.PER_TROPHY):
		album = "%d new kind%s, enough for a trophy!" % [_fresh, "" if _fresh == 1 else "s"]
	draw_texture_rect(_FORM.icon("trophy"), Rect2(at + Vector2(400.0, 462.0) * k, Vector2.ONE * 38.0 * k), false)
	_ART.write(self, album, at + Vector2(448.0, 481.0) * k, int(19.0 * k), 384.0 * k, _ART.INK, Color.TRANSPARENT, 0, 0.0)


## What the whole bucket pays, with any holiday counted in.
func _draw_pay(purse: Rect2, k: float) -> void:
	_ART.shape(self, purse, 18.0 * k, Color(0.2, 0.27, 0.62), Color(0.3, 0.39, 0.8), _ART.INK, 2.5 * k)
	_BRIGHT.bean(self, purse.position + Vector2(32.0, 26.0) * k, 42.0 * k)
	var words := "%d jellybean%s in all" % [_worth, "" if _worth == 1 else "s"]
	_ART.write(self, words, purse.position + Vector2(60.0, 26.0) * k, int(25.0 * k), (224.0 if _times > 1 else 320.0) * k, Color(1.0, 0.93, 0.3), _ART.INK, int(6.0 * k), 0.0)
	if _times > 1:
		var sticker := Rect2(purse.end - Vector2(100.0, 42.0) * k, Vector2(90.0, 32.0) * k)
		_ART.shape(self, sticker, 14.0 * k, Color(1.0, 0.6, 0.78), Color(0.95, 0.36, 0.6), Color.WHITE, 2.0 * k)
		_ART.write(self, "x%d today!" % _times, sticker.get_center(), int(17.0 * k), 80.0 * k, Color.WHITE)


func _pick(at: int) -> void:
	if at < 0 or at >= _rows.size():
		return
	# Looking through the fish is not standing about.
	_left = _SECONDS
	_picked = at
	for index: int in _tiles.size():
		if _tiles[index].chosen != (index == at):
			_tiles[index].chosen = index == at
			_tiles[index].queue_redraw()
	_photo.show_genus(int((_rows[at] as Dictionary)["genus"]))
	queue_redraw()


## The small pictures arrive one a frame, so opening the menu does not stop the game.
func _draw_stills() -> void:
	for at: int in _rows.size():
		var picture: Texture2D = await _stills.still(int((_rows[at] as Dictionary)["genus"]))
		if not is_inside_tree() or _closed:
			return
		_tiles[at].picture = picture
		_tiles[at].queue_redraw()


func _finish(reason: String) -> void:
	if _closed:
		return
	_closed = true
	finished.emit(reason)
	queue_free()
