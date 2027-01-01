extends "res://scenes/gui/bright_screen.gd"

## A Sprocket Shop: the trunk, cart or counter of the Ranger who sells things for Sprockets at a
## Cog HQ. It has eight things on two shelves, and the one that is picked lies on the counter with
## one button to buy it. Whoever opens it sets dept first, and waits for closed.

signal closed

const _ITEMS := preload("res://scenes/catalog/sprocket_items.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _PICTURE := preload("res://scenes/catalog/item_picture.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _BOUND := preload("res://scenes/catalog/bound_badge.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _CHEESY := preload("res://scenes/toons/cheesy.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _QUESTION := preload("res://scenes/racing/race_prompt.gd")
const _SHARP := preload("res://scenes/gui/sharp_view.gd")
const _SPEECH := preload("res://scenes/chat/speech_box.gd")
const _BANK := preload("res://scenes/interiors/bank_gui.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _LORE := preload("res://scenes/resistance/resistance_lore.gd")
const _RANGER := preload("res://scenes/resistance/resistance_toon.gd")
const _FONT := preload("res://assets/toons/fonts/LilitaOne-Regular.ttf")
const _OUTPOSTS := "res://scenes/resistance/resistance.gd"
const _CHEESE := "res://assets/gui/quests/icons/cheese.png"
const _SFX := "res://assets/audio/sfx/"
const _CREAM := Color(1.0, 0.95, 0.8)
const _DARK := Color(0.24, 0.12, 0.08)
const _PER_ROW := 4
const _STRIPES := 20
## How long the Ranger waits before they say something else.
const _QUIET := 12.0
## body: the stall. cloth and stripe: the awning. trim: rims and the frame of the sign. air: what
## is behind the Ranger.
const _THEMES: Dictionary[String, Dictionary] = {
	"sellbot": {"body": Color(0.47, 0.09, 0.17), "cloth": Color(0.66, 0.12, 0.2), "stripe": _CREAM, "trim": Color(1.0, 0.76, 0.2), "air": Color(0.98, 0.78, 0.8)},
	"cashbot": {"body": Color(0.07, 0.36, 0.23), "cloth": Color(0.1, 0.52, 0.32), "stripe": Color(1.0, 0.86, 0.4), "trim": Color(1.0, 0.76, 0.2), "air": Color(0.76, 0.93, 0.78)},
	"lawbot": {"body": Color(0.36, 0.2, 0.13), "cloth": Color(0.2, 0.4, 0.68), "stripe": _CREAM, "trim": Color(0.93, 0.72, 0.32), "air": Color(0.76, 0.87, 0.99)},
	"bossbot": {"body": Color(0.45, 0.24, 0.12), "cloth": Color(0.85, 0.14, 0.14), "stripe": Color(1.0, 1.0, 1.0), "trim": Color(1.0, 0.8, 0.22), "air": Color(1.0, 0.88, 0.62)},
	"protobot": {"body": Color(0.1, 0.25, 0.56), "cloth": Color(0.16, 0.4, 0.82), "stripe": Color(0.86, 0.94, 1.0), "trim": Color(1.0, 0.58, 0.16), "air": Color(0.8, 0.86, 1.0)},
}
## How high the top of each Ranger is, hat and all, and how much of them shows. In feet.
const _FRAMES: Dictionary[String, Vector2] = {
	"sellbot": Vector2(4.3, 2.9), "cashbot": Vector2(4.75, 3.2), "lawbot": Vector2(4.3, 2.75),
	"bossbot": Vector2(3.85, 2.75), "protobot": Vector2(4.95, 3.05),
}

## Whose shop it is: "sellbot", "cashbot", "lawbot", "bossbot" or "protobot".
var dept := "sellbot"
## What the Ranger says first. They pick a line when this is empty.
var greeting := ""

## What the Ranger says now.
var _said := ""
var _theme: Dictionary
var _items: Array[Dictionary] = []
## Which of them the Toon has, and how many Sprockets there are to spend.
var _got: Array[bool] = []
var _held := 0
var _picked := 0
var _over := -1
## Kept here, since a drawing goes blank once its picture is let go.
var _gear: Texture2D
var _cheese: Texture2D
var _cells: Array[Control] = []
var _window: Control
var _tag: Control
var _actor: ToonActor
## Frames until the Ranger is there.
var _wait := 3
var _buy: Button
var _bye: Button
var _shut: Button
var _ask: _QUESTION
var _quiet: Timer
var _gone := false
## Files that are read in the background, and the ones that are here. They are kept while the shop
## is open.
var _reading: Array[String] = []
var _next := 0
var _kept: Dictionary[String, Resource] = {}


## The files one shop shows, for whoever wants to read them ahead of time.
static func files(which: String) -> Array[String]:
	var found: Array[String] = [_CHEESE]
	for item in _ITEMS.shop(which, _in_skirt()):
		for path in _MODEL.files(item):
			if not found.has(path):
				found.append(path)
	return found


## The files that are still on their way when the shop closes.
func unread() -> Array[String]:
	return _reading


static func _in_skirt() -> bool:
	var style := ToonRoster.selected_style()
	return style != null and style.wears_skirt()


func _init() -> void:
	super()
	wide = 960.0
	tall = 684.0
	dim = 0.45


func _build() -> void:
	settle()
	_theme = _THEMES.get(dept, _THEMES["sellbot"])
	_items = _ITEMS.shop(dept, _in_skirt())
	_gear = _FORM.icon("sprocket")
	_cheese = load(_CHEESE) as Texture2D
	var booth := _BOOTH.new()
	add_child(booth)
	_build_window()
	for index: int in _items.size():
		_add_cell(index, booth)
	_buy = BUTTON.make(card, "", "Buy", LOOK.GREEN, _want)
	_buy.set("letters", 25.0)
	_bye = BUTTON.make(card, "", "Goodbye!", LOOK.RED, _leave)
	_bye.set("letters", 24.0)
	_shut = BUTTON.make(card, "no", "", LOOK.RED, _leave)
	_ask = _QUESTION.new()
	add_child(_ask)
	_quiet = Timer.new()
	_quiet.one_shot = true
	_quiet.wait_time = _QUIET
	_quiet.timeout.connect(_say.bind("browsing"))
	add_child(_quiet)
	_refresh()
	_picked = _first_pick()
	_refresh()
	_said = greeting
	if greeting == "":
		_say("greeting")
	else:
		_quiet.start()
	ToonGui.play_sfx(self, _SFX + "GUI_stickerbook_turn.ogg")


## The first thing the Toon can buy now, or else the first thing there is.
func _first_pick() -> int:
	for index: int in _items.size():
		if not _got[index] and int(_items[index]["sprockets"]) <= _held:
			return index
	return 0


## The window the Ranger is in, and their name under it.
func _build_window() -> void:
	_window = _SHARP.new()
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_window)
	_tag = Control.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.draw.connect(_draw_tag)
	card.add_child(_tag)


## Dressing a Toon takes a few frames' worth of work, so the Ranger comes when the shop is up.
func _add_ranger() -> void:
	var row := _look_of(_ITEMS.ranger(dept))
	if row.is_empty():
		return
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_window.add_child(view)
	_BOOTH.light(view)
	var frame: Vector2 = _FRAMES.get(dept, _FRAMES["sellbot"])
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = frame.y
	eye.position = Vector3(0.0, frame.x - frame.y * 0.5, 20.0)
	view.add_child(eye)
	_actor = _RANGER.make_actor(row)
	_actor.follows_ground = false
	view.add_child(_actor)
	_actor.rotation.y = PI + 0.3


## The same row the outpost dresses the Ranger with.
static func _look_of(called: String) -> Array:
	var sites: Dictionary = (load(_OUTPOSTS) as GDScript).get_script_constant_map()["_SITES"]
	for site: Dictionary in sites.values():
		var row: Array = site.get("ranger", [])
		if row.size() > 2 and String(row[2]) == called:
			return row.slice(2)
	return []


func _add_cell(index: int, booth: SubViewport) -> void:
	var item := _items[index]
	var cell := Control.new()
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.draw.connect(_draw_cell.bind(cell, index))
	cell.gui_input.connect(_click.bind(index))
	cell.mouse_entered.connect(_point.bind(index, true))
	cell.mouse_exited.connect(_point.bind(index, false))
	card.add_child(cell)
	_cells.append(cell)
	if String(item["kind"]) == "effect":
		return
	var picture := _PICTURE.new()
	picture.name = "Picture"
	picture.booth = booth
	cell.add_child(picture)
	var badge := Control.new()
	badge.name = "Badge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(func() -> void: _BOUND.stamp(badge, true, badge.size * 0.5, badge.size.x))
	cell.add_child(badge)
	cell.set_meta("files", _MODEL.files(item))
	for path: String in cell.get_meta("files"):
		if not _kept.has(path) and not _reading.has(path):
			_reading.append(path)
	_show_model(index)


## Two files are asked for in each frame, since a whole shop at once would hold up the game.
func _process(delta: float) -> void:
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_add_ranger()
	if _actor != null:
		_actor.set_locomotion(0.0, false, false, delta)
	if _reading.is_empty():
		return
	for path: String in _reading.slice(_next, _next + 2):
		_AHEAD.ask(path)
	_next = mini(_next + 2, _reading.size())
	var still: Array[String] = []
	for index: int in _reading.size():
		var path := _reading[index]
		if index >= _next or ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			still.append(path)
		else:
			_kept[path] = _AHEAD.take(path)
	_next -= _reading.size() - still.size()
	_reading = still
	for index: int in _cells.size():
		_show_model(index)


## The picture of a thing is taken once the files of its model are here. One that was taken before
## is shown right away.
func _show_model(index: int) -> void:
	var picture := _cells[index].get_node_or_null("Picture") as _PICTURE
	if picture == null or not picture.item.is_empty():
		return
	if _BOOTH._kept.has(_MODEL.key(_items[index])) or _here(index):
		picture.show_item(_items[index])


func _here(index: int) -> bool:
	return (_cells[index].get_meta("files") as Array).all(func(path: String) -> bool: return _kept.has(path))


func _seat() -> void:
	_window.position = Vector2(31.0, 226.0) * k
	_window.size = Vector2(248.0, 278.0) * k
	_tag.size = card.size
	_tag.queue_redraw()
	for index: int in _cells.size():
		var cell := _cells[index]
		cell.position = Vector2(296.0 + 161.0 * (index % _PER_ROW), 82.0 + 219.0 * floorf(float(index) / _PER_ROW)) * k
		cell.size = Vector2(153.0, 211.0) * k
		cell.queue_redraw()
		var picture := cell.get_node_or_null("Picture") as Control
		if picture == null:
			continue
		picture.position = Vector2(15.5, 9.0) * k
		picture.size = Vector2(122.0, 122.0) * k
		picture.queue_redraw()
		var badge := cell.get_node("Badge") as Control
		badge.position = Vector2(121.0, 6.0) * k
		badge.size = Vector2(26.0, 26.0) * k
		badge.queue_redraw()
	_buy.call("seat", 752.0, 598.0, 164.0, 52.0, k)
	_bye.call("seat", 28.0, 612.0, 254.0, 48.0, k)
	_shut.call("seat", 912.0, 2.0, 44.0, 44.0, k)


## Looks again at what the Toon has, and draws what that changes.
func _refresh() -> void:
	_held = _REWARDS.sprockets()
	_got.assign(_items.map(func(item: Dictionary) -> bool: return String(item["kind"]) != "effect" and CatalogCloset.owns(item)))
	for index: int in _cells.size():
		var picture := _cells[index].get_node_or_null("Picture") as Control
		if picture != null:
			picture.modulate.a = 0.6 if _short(index) else 1.0
		_cells[index].queue_redraw()
	if _got[_picked]:
		_buy.call("change", "", "Got It!", LOOK.GREY, true)
	elif _short(_picked):
		_buy.call("change", "", "Not Yet!", LOOK.GREY, false)
	else:
		_buy.call("change", "", "Buy", LOOK.GREEN, false)
	card.queue_redraw()


## Whether it costs more than the Toon has.
func _short(index: int) -> bool:
	return not _got[index] and int(_items[index]["sprockets"]) > _held


# ---- Drawing ----

func _panel(area: Rect2, bend: float, rim: Color, top: Color, low: Color, edge := 3.0) -> void:
	LOOK.ART.blob(card, area, bend * k, rim, rim.darkened(0.12))
	LOOK.ART.blob(card, area.grow(-edge * k), (bend - edge) * k, top, low)


func _paint() -> void:
	var body: Color = _theme["body"]
	var trim: Color = _theme["trim"]
	var air: Color = _theme["air"]
	var shade := Color(0.0, 0.0, 0.0, 0.35)
	LOOK.ART.blob(card, box(12.0, 34.0, 936.0, 654.0), 22.0 * k, shade, shade)
	_panel(box(12.0, 28.0, 936.0, 656.0), 22.0, trim, body.lightened(0.1), body.darkened(0.12), 4.0)
	if dept == "protobot":
		_draw_blueprint()
	_draw_awning()
	_panel(box(28.0, 223.0, 254.0, 284.0), 16.0, trim, air.lightened(0.45), air)
	var talk := box(28.0, 82.0, 254.0, 128.0)
	var bubble := _SPEECH.make(_SPEECH.NPC_RIM, 20.0 * k, Vector2.ZERO) as _SPEECH
	bubble.tip = Vector2(118.0, 236.0) * k
	bubble.tail_at = 0.28
	card.draw_style_box(bubble, talk)
	SHEET.wrap(card, _said, talk.grow_individual(-12.0 * k, -8.0 * k, -12.0 * k, -8.0 * k), int(20.0 * k), LOOK.INK)
	_draw_purse(trim)
	_draw_counter(trim)


## Thin white lines, as on a blueprint.
func _draw_blueprint() -> void:
	var ink := Color(1.0, 1.0, 1.0, 0.09)
	for x: int in range(40, 940, 24):
		card.draw_line(Vector2(x, 34.0) * k, Vector2(x, 678.0) * k, ink, k)
	for y: int in range(48, 678, 24):
		card.draw_line(Vector2(17.0, y) * k, Vector2(943.0, y) * k, ink, k)


## Striped cloth with a round flap at the end of each stripe, and the sign of the shop on it.
func _draw_awning() -> void:
	var trim: Color = _theme["trim"]
	for stripe: int in _STRIPES:
		_draw_flap(stripe, 5.0, Color(0.0, 0.0, 0.0, 0.3))
	for stripe: int in _STRIPES:
		_draw_flap(stripe, 0.0, _theme["cloth"] if stripe % 2 == 0 else _theme["stripe"])
	card.draw_rect(box(0.0, 6.0, wide, 7.0), Color(1.0, 1.0, 1.0, 0.25))
	var plate := box(280.0, 0.0, 400.0, 62.0)
	var shade := Color(0.0, 0.0, 0.0, 0.35)
	LOOK.ART.blob(card, Rect2(plate.position + Vector2(0.0, 4.0) * k, plate.size), 12.0 * k, shade, shade)
	LOOK.ART.blob(card, plate, 12.0 * k, trim.darkened(0.45), trim.darkened(0.45))
	LOOK.ART.blob(card, plate.grow(-2.0 * k), 10.0 * k, trim.lightened(0.2), trim)
	LOOK.ART.blob(card, plate.grow(-8.0 * k), 6.0 * k, _CREAM.lightened(0.4), _CREAM)
	LOOK.ART.write(card, "Sprocket Shop", plate.get_center(), int(37.0 * k), 370.0 * k, _theme["cloth"], _DARK, 0, 0.5, _FONT)


func _draw_flap(stripe: int, drop: float, color: Color) -> void:
	var across := wide / _STRIPES
	var at := Vector2(stripe * across, 6.0 + drop)
	var points := PackedVector2Array([at * k, (at + Vector2(across, 0.0)) * k])
	for step: int in 13:
		points.append((at + Vector2(across * 0.5, 44.0) + Vector2.RIGHT.rotated(PI * step / 12.0) * Vector2(across * 0.5, 18.0)) * k)
	card.draw_colored_polygon(points, color)
	points.append(points[0])
	card.draw_polyline(points, color if drop > 0.0 else color.darkened(0.25), 1.2 * k, true)


## What the Toon has to spend.
func _draw_purse(trim: Color) -> void:
	_panel(box(28.0, 548.0, 254.0, 56.0), 14.0, trim, Color.WHITE, _CREAM)
	card.draw_texture_rect(_gear, box(38.0, 553.0, 46.0, 46.0), false)
	var many := _BANK.commas(_held)
	put(many, 92.0, 576.0, 30.0, 84.0, LOOK.INK, 0.0)
	var room := minf(ToonGui.font().get_string_size(many, HORIZONTAL_ALIGNMENT_LEFT, -1, int(30.0 * k)).x, 84.0 * k)
	LOOK.ART.write(card, "Sprocket" if _held == 1 else "Sprockets", Vector2(101.0 * k + room, 578.0 * k), int(20.0 * k), 88.0 * k, SHEET.RIM, Color.TRANSPARENT, 0, 0.0)


func _draw_counter(trim: Color) -> void:
	_panel(box(296.0, 520.0, 636.0, 140.0), 16.0, trim, Color.WHITE, _CREAM)
	put(String(_items[_picked]["name"]), 316.0, 548.0, 27.0, 400.0, LOOK.INK, 0.0)
	card.draw_line(Vector2(316.0, 568.0) * k, Vector2(716.0, 568.0) * k, Color(trim, 0.7), 2.0 * k)
	_draw_left(_about(_picked), box(316.0, 574.0, 412.0, 76.0), 20.0)
	if _got[_picked]:
		return
	card.draw_texture_rect(_gear, box(782.0, 540.0, 46.0, 46.0), false)
	put(str(int(_items[_picked]["sprockets"])), 836.0, 564.0, 36.0, 80.0, LOOK.RED.darkened(0.15) if _short(_picked) else LOOK.INK, 0.0)


## Words that start at the left, and get smaller until they fit.
func _draw_left(words: String, area: Rect2, size: float) -> void:
	var font := ToonGui.font()
	var px := int(size * k)
	while px > 8 and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, px).y > area.size.y:
		px -= 1
	card.draw_multiline_string(font, area.position + Vector2(0.0, font.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_LEFT, area.size.x, px, -1, _DARK)


func _draw_tag() -> void:
	LOOK.banner(_tag, _ITEMS.ranger(dept), box(38.0, 497.0, 234.0, 40.0), (_theme["cloth"] as Color).darkened(0.1), k)


func _draw_cell(cell: Control, index: int) -> void:
	var item := _items[index]
	var short := _short(index)
	var trim: Color = _theme["trim"]
	var whole := Rect2(Vector2.ZERO, cell.size)
	var top := Color.WHITE
	var low := Color(0.97, 0.91, 0.77)
	if index == _picked:
		LOOK.ART.blob(cell, whole.grow(4.0 * k), 16.0 * k, _DARK, _DARK)
		LOOK.ART.blob(cell, whole.grow(2.5 * k), 14.5 * k, LOOK.YELLOW, LOOK.ORANGE)
		top = Color(1.0, 1.0, 0.92)
		low = Color(1.0, 0.92, 0.6)
	else:
		var rim := trim.lightened(0.55) if index == _over else trim
		LOOK.ART.blob(cell, whole, 12.0 * k, rim, rim.darkened(0.2))
		if short:
			top = Color(0.86, 0.85, 0.84)
			low = Color(0.74, 0.72, 0.7)
	LOOK.ART.blob(cell, whole.grow(-3.0 * k), 10.0 * k, top, low)
	if String(item["kind"]) == "effect":
		cell.draw_texture_rect(_cheese, Rect2(Vector2(32.5, 26.0) * k, Vector2(88.0, 88.0) * k), false, Color(1.0, 1.0, 1.0, 0.6 if short else 1.0))
		LOOK.ART.write(cell, _CHEESY.time_words(int(item["minutes"])), Vector2(76.5, 19.0) * k, int(17.0 * k), 120.0 * k, SHEET.RIM)
	SHEET.wrap(cell, String(item["name"]), Rect2(Vector2(9.0, 130.0) * k, Vector2(135.0, 42.0) * k), int(18.0 * k), LOOK.INK)
	if _got[index]:
		LOOK.ART.blob(cell, Rect2(Vector2(20.0, 176.0) * k, Vector2(113.0, 27.0) * k), 13.0 * k, LOOK.GREEN.darkened(0.25), LOOK.GREEN.darkened(0.35))
		LOOK.icon(cell, "yes", Vector2(38.0, 189.5) * k, 8.0 * k)
		LOOK.ART.write(cell, "Got It!", Vector2(84.0, 189.5) * k, int(18.0 * k), 80.0 * k, Color.WHITE)
		return
	cell.draw_texture_rect(_gear, Rect2(Vector2(43.0, 174.0) * k, Vector2(31.0, 31.0) * k), false)
	LOOK.ART.write(cell, str(int(item["sprockets"])), Vector2(80.0, 190.0) * k, int(25.0 * k), 60.0 * k, LOOK.RED.darkened(0.3) if short else LOOK.INK, Color.TRANSPARENT, 0, 0.0)


# ---- Words ----

## Bottoms and gloves come in twos.
static func _is_pair(item: Dictionary) -> bool:
	return String(item["kind"]) == _GLOVE_BOOK.KIND or String(item.get("piece", "")) == "bottom"


static func _count(many: int) -> String:
	return "%d Sprocket%s" % [many, "" if many == 1 else "s"]


func _about(index: int) -> String:
	var item := _items[index]
	var kind := String(item["kind"])
	var pair := _is_pair(item)
	if _got[index]:
		if kind == "furniture":
			return "You have this one!\nIt's in your attic, or already in your house."
		return "You have these!\nThey're in your wardrobe." if pair else "You have this one!\nIt's in your wardrobe."
	if _short(index):
		var more := int(item["sprockets"]) - _held
		return "You need %d more Sprocket%s for %s.\nField Offices pay them!" % [more, "" if more == 1 else "s", "these" if pair else "this"]
	match kind:
		"effect":
			return _CHEESY.given_words(int(item["id"]), int(item["minutes"]))
		"furniture":
			return ("A painting for your house." if item.has("portrait") else "Furniture for your house.") + "\nIt goes in this Toon's attic."
		_GLOVE_BOOK.KIND:
			return "A pair of gloves for your wardrobe.\nOnly this Toon can wear them."
	return "They go in your wardrobe.\nOnly this Toon can wear them." if pair else "It goes in your wardrobe.\nOnly this Toon can wear it."


## The Ranger says a line of this kind, and another one if nothing happens for a while.
func _say(kind: String) -> void:
	var line := String(_LORE.shop_line(_ITEMS.ranger(dept), kind))
	if line != "":
		_said = line
		card.queue_redraw()
	if kind != "browsing":
		_quiet.start()


# ---- Picking and buying ----

func _click(event: InputEvent, index: int) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT or index == _picked:
		return
	_picked = index
	ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
	_refresh()


## The one under the mouse turns around.
func _point(index: int, on: bool) -> void:
	var cell := _cells[index]
	if not on and Rect2(Vector2.ZERO, cell.size).has_point(cell.get_local_mouse_position()) and not _ask.visible:
		return
	_over = index if on else (-1 if _over == index else _over)
	cell.queue_redraw()
	var picture := cell.get_node_or_null("Picture") as _PICTURE
	if picture == null or picture.spin == on or not _here(index):
		return
	picture.spin = on
	picture.show_item(_items[index])


## The button on the counter. Nothing is paid before the Toon says yes.
func _want() -> void:
	if _ask.visible or _gone or _got[_picked]:
		return
	var item := _items[_picked]
	if _short(_picked):
		ToonGui.play_sfx(self, _SFX + "MG_neg_buzzer.ogg")
		_say("short")
		return
	if not can_have(item):
		ToonGui.play_sfx(self, _SFX + "MG_neg_buzzer.ogg")
		_ask.tell("Hold Your Horses!", "That one can't last any longer. Try again later!", LOOK.ORANGE, Callable())
		return
	_quiet.stop()
	_ask.ask(String(item["name"]), _question(item), _theme["cloth"], _pay.bind(item), _quiet.start)


static func _question(item: Dictionary) -> String:
	var words := "Buy %s for %s? " % ["these" if _is_pair(item) else "this", _count(int(item["sprockets"]))]
	match String(item["kind"]):
		"furniture":
			return words + "It goes in this Toon's attic."
		"effect":
			words += _CHEESY.given_words(int(item["id"]), int(item["minutes"]))
			var on := ToonTasks.live().effect_now()
			if on != _CHEESY.NORMAL and on != int(item["id"]):
				words += " It takes the place of %s." % _CHEESY.NAMES[on]
			return words
	return words + ("Only this Toon can wear them." if _is_pair(item) else "Only this Toon can wear it.")


func _pay(item: Dictionary) -> void:
	if not purchase(item):
		_refresh()
		_quiet.start()
		ToonGui.play_sfx(self, _SFX + "MG_neg_buzzer.ogg")
		_ask.tell("Oops!", "That didn't work, so you didn't pay anything.", LOOK.ORANGE, Callable())
		return
	ToonGui.play_sfx(self, _SFX + "threeSparkles.ogg")
	_refresh()
	_say("bought")
	match String(item["kind"]):
		"furniture":
			_ask.tell("It's Yours!", "It's waiting in your attic. Decorate your house to put it out!", LOOK.GREEN, Callable())
		"effect":
			_ask.tell("Say Cheese!", _CHEESY.given_words(int(item["id"]), int(item["minutes"])), LOOK.GREEN, Callable())
		_:
			if _is_pair(item):
				_ask.ask("They're Yours!", "They're in your wardrobe now. Do you want to put them on?", LOOK.GREEN, _wear.bind(item), Callable())
			else:
				_ask.ask("It's Yours!", "It's in your wardrobe now. Do you want to put it on?", LOOK.GREEN, _wear.bind(item), Callable())


func _wear(item: Dictionary) -> void:
	CatalogCloset.put_on(item)
	var scene := get_tree().current_scene
	var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if toon != null and toon.has_method("refresh_clothes"):
		toon.call("refresh_clothes")


## Takes the Sprockets and gives the Toon the item. False when either could not be done, and then
## the Toon still has the Sprockets. Nothing else may sell what is in these shops.
static func purchase(item: Dictionary) -> bool:
	settle()
	var price := int(item.get("sprockets", 0))
	if price <= 0 or not can_have(item):
		return false
	var worn := ToonTasks.live().effect
	var slip := {
		"kind": String(item["kind"]), "id": int(item["id"]), "cost": price,
		"was": int(worn.get("id", 0)), "until": int(worn.get("until", 0)),
	}
	if not _REWARDS.take_sprockets(price, slip):
		return false
	var given := _give(item)
	_REWARDS.clear_sprocket_slip(0 if given else price)
	return given


## If the game stopped after the Sprockets were taken and before the Toon had the item, this gives
## them back.
static func settle() -> void:
	var slip := _REWARDS.sprocket_slip()
	if slip.is_empty():
		return
	var has := false
	if String(slip.get("kind", "")) == "effect":
		var worn := ToonTasks.live().effect
		has = int(worn.get("id", 0)) != int(slip.get("was", 0)) or int(worn.get("until", 0)) != int(slip.get("until", 0))
	else:
		has = CatalogCloset.owns(slip)
	_REWARDS.clear_sprocket_slip(0 if has else int(slip.get("cost", 0)))


## Whether the Toon has a use for it: something they don't have yet, or an effect that can still
## get longer.
static func can_have(item: Dictionary) -> bool:
	if ToonRoster.avatar_id() <= 0:
		return false
	var id := int(item.get("id", -1))
	if String(item.get("kind", "")) != "effect":
		return not CatalogCloset.owns(item)
	if _CHEESY.known(id) == _CHEESY.NORMAL:
		return false
	var tasks := ToonTasks.live()
	return tasks.effect_now() != id or tasks.effect_left() + int(item["minutes"]) * 60 <= ToonTasks._EFFECT_MOST


static func _give(item: Dictionary) -> bool:
	match String(item["kind"]):
		"effect":
			var tasks := ToonTasks.live()
			tasks.give_effect(int(item["id"]), int(item["minutes"]))
			return tasks.effect_now() == int(item["id"])
		"furniture":
			return CatalogCloset.earn_furniture(item)
	return CatalogCloset.earn(item)


# ---- Leaving ----

func _escape() -> void:
	if _ask.visible:
		_ask.visible = false
		_quiet.start()
	else:
		_leave()


func _leave() -> void:
	if _gone:
		return
	_gone = true
	closed.emit()
	queue_free()
