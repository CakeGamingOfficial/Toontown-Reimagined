extends "res://scenes/gui/bright_screen.gd"

## What a Bounty Board opens: a slate in a wooden frame. One tab has the three Bounties, to pick
## and to turn in, on the same chalk posters as the board. The other is the Badge Shop.

signal closed

const _POSTER := preload("res://scenes/quests/wanted_poster.gd")
const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
const _ITEMS := preload("res://scenes/catalog/board_items.gd")
const _PICTURE := preload("res://scenes/catalog/item_picture.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _BOUND := preload("res://scenes/catalog/bound_badge.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _QUESTION := preload("res://scenes/racing/race_prompt.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _BANK := preload("res://scenes/interiors/bank_gui.gd")
const _FONT := preload("res://assets/toons/fonts/LilitaOne-Regular.ttf")
const _WOOD := "res://assets/gui/bounty/board_wood.png"
const _SLATE := "res://assets/gui/bounty/board_slate.png"
const _SFX := "res://assets/audio/sfx/"
const _NAVY := Color(0.11, 0.13, 0.28)
const _BARK := Color(0.33, 0.18, 0.09)
const _PER_ROW := 6
const _CELLS := 12
## The shelves of the Badge Shop: what each is called in the item list and on its button.
const _SHELVES: Array[Array] = [["mini", "Mini-Bosses", LOOK.ORANGE], ["mega", "Mega-Bosses", LOOK.PINK], ["clothes", "Clothes", LOOK.TEAL]]
const _MAIN := "main"
const _PICK := "pick"
const _SHOP := "shop"

var _page := _MAIN
## The slot the page with the choices is for.
var _slot := ""
## The choices on that page as they were drawn last.
var _shown: Array[Dictionary] = []
var _shelf := 0
var _art: Array[Texture2D] = [null, null]
var _tab_main: Pill
var _tab_shop: Pill
var _back: Pill
var _exit: Pill
var _posters: Array[_POSTER] = []
var _pills: Array[Pill] = []
var _shelves: Array[Pill] = []
var _cells: Array[Control] = []
## What the shelf shows now, so it is only filled again when that changes.
var _filled: Array = []
## Faces and models that are read in the background, and the ones that are here. They are kept
## while the panel is open.
var _reading: Array[String] = []
var _next := 0
var _kept: Dictionary[String, Resource] = {}
## The page with the choices opens once their faces are here.
var _faces: Array[String] = []
var _picking := false
## Two lines under each poster: what the Toon is up against.
var _notes: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray(), PackedStringArray()]
var _ask: _QUESTION


## A round button with a dark blue rim.
class Pill extends "res://scenes/friends/friend_button.gd":
	func _init(said: String, color: Color, action: Callable) -> void:
		super()
		words = said
		tint = color
		letters = 20.0
		pressed.connect(action)

	func _draw() -> void:
		if size.y < 12.0 or size.x < 12.0:
			return
		var down := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED
		var fill := tint.lightened(0.15) if is_hovered() and not disabled else tint
		var bend := minf(size.y * 0.5, 22.0 * k)
		_LOOK.ART.blob(self, Rect2(Vector2.ZERO, size), bend, _NAVY, _NAVY)
		var face := Rect2(Vector2(2.0, 3.0 if down else 1.5) * k, size - Vector2(4.0, 6.0) * k)
		_LOOK.ART.blob(self, face, bend - 2.0 * k, fill.lightened(0.3), fill.darkened(0.08))
		var shine := Color(1.0, 1.0, 1.0, 0.32)
		_LOOK.ART.blob(self, Rect2(face.position + Vector2(5.0, 2.0) * k, Vector2(face.size.x - 10.0 * k, face.size.y * 0.36)), face.size.y * 0.18, shine, Color(shine, 0.12))
		_LOOK.ART.write(self, words, face.get_center(), int(letters * k), face.size.x - 14.0 * k, Color.WHITE, _NAVY, maxi(int(5.0 * k), 2))


## Gets the list for the Badge Shop ready while somebody walks up to the board.
static func read_ahead() -> void:
	_MODEL.read_ahead()


## The files this needs to open, for whoever wants to read them ahead of time. looks is what the
## three posters show.
static func files(looks: Array[Dictionary]) -> Array[String]:
	return _POSTER.files(looks, true) + ([_WOOD, _SLATE] as Array[String])


func _init() -> void:
	super()
	wide = 948.0
	tall = 700.0
	dim = 0.45


func _build() -> void:
	# Something else may have changed what this Toon can pick.
	ToonTasks.live().look_again()
	card.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for index: int in 2:
		var path: String = [_WOOD, _SLATE][index]
		if ResourceLoader.exists(path):
			_art[index] = load(path) as Texture2D
	_tab_main = _pill("Bounties", LOOK.ORANGE, _show.bind(_MAIN))
	_tab_shop = _pill("Badge Shop", LOOK.BLUE, _show.bind(_SHOP))
	_back = _pill("Back", LOOK.BLUE, _show.bind(_MAIN))
	_exit = _pill("X", LOOK.RED, _leave)
	for index: int in 3:
		var poster := _POSTER.new()
		poster.big = true
		card.add_child(poster)
		_posters.append(poster)
		_pills.append(_pill("", LOOK.GREEN, _press.bind(index)))
	for index: int in _SHELVES.size():
		_shelves.append(_pill(String(_SHELVES[index][1]), _SHELVES[index][2] as Color, _open_shelf.bind(index)))
	_ask = _QUESTION.new()
	add_child(_ask)
	var tick := Timer.new()
	tick.wait_time = 5.0
	tick.autostart = true
	tick.timeout.connect(_refresh)
	add_child(tick)
	set_process(false)
	_show(_MAIN)
	for slot: String in _BOUNTIES.SLOTS:
		if String(ToonTasks.live().bounty_card(slot)["state"]) == "empty":
			_bring(_faces_of(ToonTasks.live()._offer_of(slot).get("rows", [])))
	ToonGui.play_sfx(self, _SFX + "GUI_stickerbook_turn.ogg")


static func _faces_of(rows: Array) -> Array[String]:
	var found: Array[String] = []
	for row: Dictionary in rows:
		found.append(_POSTER.face_of(String(row["boss"])))
	return found.filter(ResourceLoader.exists)


## Reads these in the background.
func _bring(paths: Array[String]) -> void:
	for path in paths:
		if not _kept.has(path) and not _reading.has(path):
			_reading.append(path)
	set_process(true)


## Only runs while something is being read. Two files are asked for in each frame, since a whole
## shelf at once would hold up the game.
func _process(_delta: float) -> void:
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
	for cell in _cells:
		_show_model(cell)
	if _picking and _here(_faces):
		_show(_PICK)
	if _reading.is_empty():
		set_process(false)


func _here(paths: Array[String]) -> bool:
	return paths.all(func(path: String) -> bool: return _kept.has(path))


## The files that are still on their way when the panel closes.
func unread() -> Array[String]:
	return _reading


func _pill(said: String, color: Color, action: Callable) -> Pill:
	var made := Pill.new(said, color, action)
	card.add_child(made)
	return made


## The shop's shelf is only built when somebody looks at it.
func _build_shop() -> void:
	var booth := _BOOTH.new()
	add_child(booth)
	for index: int in _CELLS:
		var cell := Control.new()
		cell.draw.connect(_draw_cell.bind(cell))
		card.add_child(cell)
		var picture := _PICTURE.new()
		picture.name = "Picture"
		picture.booth = booth
		cell.add_child(picture)
		cell.mouse_entered.connect(_turn.bind(cell, true))
		cell.mouse_exited.connect(_turn.bind(cell, false))
		var buy := Pill.new("Buy", LOOK.GREEN, _want.bind(cell))
		buy.name = "Buy"
		buy.letters = 17.0
		buy.mouse_filter = Control.MOUSE_FILTER_PASS
		cell.add_child(buy)
		_cells.append(cell)


func _seat() -> void:
	_tab_main.seat(25.0, 18.0, 125.0, 41.0, k)
	_tab_shop.seat(156.0, 18.0, 125.0, 41.0, k)
	_back.seat(25.0, 18.0, 98.0, 41.0, k)
	_exit.seat(925.0, -12.0, 41.0, 43.0, k)
	for index: int in 3:
		var middle := 178.0 + 296.0 * index
		_posters[index].position = Vector2(middle - 141.5, 71.0) * k
		_posters[index].size = Vector2(283.0, 506.0) * k
		_pills[index].seat(middle - 86.0, 644.0, 172.0, 45.0, k)
		_shelves[index].seat(middle - 86.0, 644.0, 172.0, 45.0, k)
	_seat_cells()


func _seat_cells() -> void:
	# A shelf with one row on it has that row in the middle. Two rows are as long as each other.
	var many := _cells.filter(func(cell: Control) -> bool: return cell.visible).size()
	var across := _PER_ROW if many == 0 else (many if many <= _PER_ROW else ceili(many / 2.0))
	var corner := Vector2(74.75 * (_PER_ROW - across), 136.0 if many > 0 and many < _PER_ROW else 0.0)
	for index: int in _cells.size():
		var cell := _cells[index]
		cell.position = (corner + Vector2(28.0 + 149.5 * (index % across), 78.0 + 273.0 * (index / across))) * k
		cell.size = Vector2(144.5, 266.0) * k
		var picture := cell.get_node("Picture") as Control
		picture.position = Vector2(12.0, 8.0) * k
		picture.size = Vector2(120.0, 120.0) * k
		(cell.get_node("Buy") as Pill).seat(12.0, 217.0, 120.0, 39.0, k)
		cell.queue_redraw()


# ---- Drawing ----

func _paint() -> void:
	var all := Rect2(Vector2.ZERO, card.size)
	var shade := Color(0.0, 0.0, 0.0, 0.35)
	LOOK.ART.blob(card, Rect2(Vector2(0.0, 8.0) * k, all.size), 28.0 * k, shade, shade)
	LOOK.ART.blob(card, all, 28.0 * k, _BARK, _BARK.darkened(0.35))
	_board(all.grow(-4.0 * k), 25.0, 0, Color(0.96, 0.7, 0.4), Color(1.0, 1.0, 1.0), Color(0.8, 0.76, 0.74))
	var slate := box(19.0, 67.0, 910.0, 560.0 if _page == _SHOP else 516.0)
	LOOK.ART.blob(card, slate, 12.0 * k, _BARK, _BARK.lightened(0.12))
	_board(slate.grow(-4.0 * k), 9.0, 1, Color(0.133, 0.243, 0.2), Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0))
	var title := "Bounty Board"
	if _page == _SHOP:
		title = "Badge Shop"
	elif _page == _PICK:
		title = "Pick a " + String(_BOUNTIES.NAMES[_slot])
	LOOK.ART.write(card, title, Vector2(474.0, 37.0) * k, int(37.0 * k), 400.0 * k, Color(1.0, 0.96, 0.84), _BARK.darkened(0.2), int(10.0 * k), 0.5, _FONT)
	card.draw_texture_rect(_FORM.icon("badge"), box(772.0, 17.0, 42.0, 42.0), false)
	var many := _POSTER.badge_words(ToonTasks.live().badges)
	LOOK.ART.write(card, many, Vector2(818.0, 38.0) * k, int(21.0 * k), 104.0 * k, Color.WHITE, _BARK.darkened(0.2), int(6.0 * k), 0.0)
	if _page == _SHOP:
		return
	for index: int in 3:
		var note := _notes[index]
		if note.is_empty():
			continue
		# A paper card behind the words, since the knots in the wood are as dark as they are.
		var high := 56.0 if note.size() > 1 and note[1] != "" else 27.0
		LOOK.ART.blob(card, box(178.0 + 296.0 * index - 144.0, 585.0, 288.0, high), 9.0 * k, _BARK, _BARK)
		LOOK.ART.blob(card, box(178.0 + 296.0 * index - 142.0, 587.0, 284.0, high - 4.0), 7.0 * k, Color(1.0, 0.97, 0.88), Color(0.98, 0.91, 0.75))
		for row: int in note.size():
			if note[row] == "":
				continue
			var area := box(178.0 + 296.0 * index - 140.0, 587.0, 280.0, 20.0) if row == 0 else box(178.0 + 296.0 * index - 140.0, 607.0, 280.0, 34.0)
			SHEET.wrap(card, note[row], area, int((20.0 if row == 0 else 16.0) * k), Color(0.2, 0.09, 0.03))


## A rounded board with a picture on it that repeats.
func _board(area: Rect2, bend: float, picture: int, plain: Color, top: Color, bottom: Color) -> void:
	var texture := _art[picture]
	if texture == null:
		LOOK.ART.blob(card, area, bend * k, plain * top, plain * bottom)
		return
	var shape: Array = LOOK.ART._shape(area.size, bend * k, top, bottom)
	var points: PackedVector2Array = shape[0]
	var places := PackedVector2Array()
	for point in points:
		places.append(point / (texture.get_size() * k * 0.75))
	card.draw_polygon(Transform2D(0.0, area.position) * points, shape[1], places, texture)


func _draw_cell(cell: Control) -> void:
	var item := cell.get_meta("item", {}) as Dictionary
	if item.is_empty():
		return
	SHEET.slot(cell, Rect2(Vector2.ZERO, cell.size), _SHELVES[_shelf][2] as Color, k)
	_BOUND.draw(cell, item, Vector2(127.0, 18.0) * k, 25.0 * k)
	SHEET.wrap(cell, _MODEL.title(item), Rect2(Vector2(8.0, 131.0) * k, Vector2(128.5, 42.0) * k), int(18.0 * k), LOOK.INK)
	var price := int(item["badges"])
	cell.draw_texture_rect(_FORM.icon("badge"), Rect2(Vector2(38.0, 179.0) * k, Vector2.ONE * 32.0 * k), false)
	var short := price > ToonTasks.live().badges and not CatalogCloset.may_wear(item)
	LOOK.ART.write(cell, str(price), Vector2(75.0, 195.0) * k, int(25.0 * k), 60.0 * k, LOOK.RED.darkened(0.15) if short else LOOK.INK, Color.TRANSPARENT, 0, 0.0)


# ---- Pages ----

func _show(page: String) -> void:
	if page != _page:
		ToonGui.play_sfx(self, _SFX + "GUI_stickerbook_turn.ogg")
	_page = page
	_picking = false
	_tab_main.visible = page != _PICK
	_tab_shop.visible = page != _PICK
	_tab_main.tint = LOOK.ORANGE if page == _MAIN else LOOK.BLUE
	_tab_shop.tint = LOOK.ORANGE if page == _SHOP else LOOK.BLUE
	_tab_main.queue_redraw()
	_tab_shop.queue_redraw()
	_back.visible = page == _PICK
	if page == _SHOP and _cells.is_empty():
		_build_shop()
	_refresh()
	card.queue_redraw()


## Shows the page that is open again, since a day can end while it is.
func _refresh() -> void:
	var tasks := ToonTasks.live()
	for index: int in 3:
		_shelves[index].visible = _page == _SHOP
		if _page == _SHOP:
			_posters[index].visible = false
			_pills[index].visible = false
	if _page == _SHOP:
		_fill_shelf()
		return
	_filled = []
	for cell in _cells:
		cell.visible = false
	var notes: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray(), PackedStringArray()]
	if _page == _PICK:
		var rows := tasks.bounty_choices(_slot)
		if rows.is_empty():
			_show(_MAIN)
			return
		_shown = rows
		for index: int in 3:
			_posters[index].visible = index < rows.size()
			_pills[index].visible = index < rows.size()
			if index >= rows.size():
				continue
			var row := rows[index]
			var look := _POSTER.of_choice(_slot, row)
			look["shape"] = index
			_posters[index].show_look(look)
			_pills[index].change("", "Take It!", LOOK.GREEN, false)
			notes[index] = PackedStringArray([_against(String(row["boss"]), int(row["step"])), _BOUNTIES.rule_sentence(String(row["rule"]), int(row["track"]), String(row["boss"]))])
	else:
		for index: int in 3:
			var card_now := tasks.bounty_card(_BOUNTIES.SLOTS[index])
			_posters[index].visible = true
			_posters[index].show_look(_POSTER.of_card(card_now))
			notes[index] = _label(_pills[index], card_now)
	if notes != _notes:
		_notes = notes
		card.queue_redraw()


## Sets the button under a poster, and gives the words between the two.
func _label(pill: Pill, now: Dictionary) -> PackedStringArray:
	pill.visible = true
	var rule := String(now["rule_sentence"])
	match String(now["state"]):
		"locked":
			pill.visible = false
			return PackedStringArray()
		"empty":
			pill.change("", "Pick One", LOOK.ORANGE, false)
			return PackedStringArray()
		"ready":
			pill.change("", "Turn It In!", LOOK.GREEN, false)
			if bool(now["met"]):
				return PackedStringArray(["You did it!"])
			if bool(now.get("late", false)):
				return PackedStringArray(["This week is over.", "Win the challenge to get it all, or take this part now."])
			return PackedStringArray(["The challenge is not done yet.", "Take this part now, and win the rest later."])
		"done":
			pill.change("", "All Done!", LOOK.GREY, true)
			return PackedStringArray()
		"rest":
			pill.change("", "Ends in " + _POSTER.wait_words(int(now["wait"])), LOOK.GREY, true)
			return PackedStringArray(["Win the challenge for the rest!", rule])
	pill.change("", "Ends in " + _POSTER.wait_words(int(now["wait"])), LOOK.GREY, true)
	return PackedStringArray([_against(String(now["boss"]), ToonTasks.live().step()), rule])


## "Level 9 on Oak Street". The bosses of the story are as strong as the Toons who fight them.
static func _against(boss: String, step: int) -> String:
	var where := _BOUNTIES.place_of(boss)
	var place := _PLACES.place_of(boss)
	if place != "":
		return "Level %d %s %s" % [_SCALE.level_for(place, [{"step": step}]), "in" if String(_PLACES.of(place)["slug"]) == _PLACES.HALL else "on", where]
	var levels: Variant = CogGallery.boss_of("boss_" + boss).get("levels")
	if levels is Vector2i:
		return "Level %d to %d at %s" % [levels.x, levels.y, where]
	return "At " + where


func _press(index: int) -> void:
	var tasks := ToonTasks.live()
	if _page == _PICK:
		# At midnight there are new ones, and nobody should get one they did not see.
		if tasks.bounty_choices(_slot) == _shown and tasks.take_bounty(_slot, index):
			ToonGui.play_sfx(self, _SFX + "MG_pairing_card_flip_face_up.ogg")
			_page = _MAIN
			_show(_MAIN)
		else:
			_refresh()
		return
	var slot := _BOUNTIES.SLOTS[index]
	match String(tasks.bounty_card(slot)["state"]):
		"empty":
			_slot = slot
			_faces = _faces_of(tasks.bounty_choices(slot))
			_picking = true
			_bring(_faces)
		"ready":
			_turn_in(slot)
		_:
			_refresh()


func _turn_in(slot: String) -> void:
	var paid := ToonTasks.live().turn_in_bounty(slot)
	_refresh()
	card.queue_redraw()
	if int(paid["badges"]) <= 0:
		return
	ToonGui.play_sfx(self, _SFX + "ring_perfect.ogg")
	_refresh_book()
	var words := "You got %s jellybeans and %s!" % [_BANK.commas(int(paid["beans"])), _POSTER.badge_words(int(paid["badges"]))]
	if int(paid["beans"]) <= 0:
		words = "You got %s, but you have no room for more jellybeans." % _POSTER.badge_words(int(paid["badges"]))
	if bool(paid["rest"]):
		words += " Do the challenge before it ends, and you get the rest."
	_ask.tell("Bounty Paid!", words, LOOK.GREEN, Callable())


func _refresh_book() -> void:
	var book := get_tree().root.find_child("ShtickerBook", true, false)
	if book != null and book.has_method("refresh_jar"):
		book.call("refresh_jar")


# ---- The Badge Shop ----

func _open_shelf(index: int) -> void:
	_shelf = index
	ToonGui.play_sfx(self, _SFX + "GUI_stickerbook_turn.ogg")
	_refresh()


func _fill_shelf() -> void:
	var style := ToonRoster.selected_style()
	var rows := _ITEMS.shelf(String(_SHELVES[_shelf][0]), style != null and style.wears_skirt())
	var now := [rows, rows.map(CatalogCloset.may_wear), ToonTasks.live().badges]
	if now == _filled:
		return
	_filled = now
	for index: int in _shelves.size():
		_shelves[index].faded = index != _shelf
		_shelves[index].tint = (_SHELVES[index][2] as Color) if index == _shelf else LOOK.GREY
		_shelves[index].queue_redraw()
	for index: int in _cells.size():
		var cell := _cells[index]
		cell.visible = index < rows.size()
		var item: Dictionary = rows[index] if cell.visible else {}
		if cell.get_meta("item", {}) != item:
			cell.set_meta("item", item)
			(cell.get_node("Picture") as _PICTURE).spin = false
			(cell.get_node("Picture") as _PICTURE).show_item({})
			cell.set_meta("files", _MODEL.files(item))
			_bring(cell.get_meta("files"))
			_show_model(cell)
		if cell.visible:
			if bool(now[1][index]):
				(cell.get_node("Buy") as Pill).change("", "Got It!", LOOK.GREY, true)
			else:
				(cell.get_node("Buy") as Pill).change("", "Buy", LOOK.GREEN, false)
		cell.queue_redraw()
	_seat_cells()


## The picture of an item is taken once the files of its model are here. One that was taken before
## is shown right away.
func _show_model(cell: Control) -> void:
	var item := cell.get_meta("item", {}) as Dictionary
	var picture := cell.get_node("Picture") as _PICTURE
	if picture.item == item:
		return
	if _BOOTH._kept.has(_MODEL.key(item)) or _here(cell.get_meta("files")):
		picture.show_item(item)


## The one under the mouse turns around.
func _turn(cell: Control, on: bool) -> void:
	if not on and Rect2(Vector2.ZERO, cell.size).has_point(cell.get_local_mouse_position()):
		return
	var picture := cell.get_node("Picture") as _PICTURE
	if picture.spin == on:
		return
	picture.spin = on
	picture.show_item(cell.get_meta("item", {}))


func _want(cell: Control) -> void:
	var item := cell.get_meta("item", {}) as Dictionary
	if item.is_empty():
		return
	var price := int(item["badges"])
	var called := _MODEL.title(item)
	var have := ToonTasks.live().badges
	if have < price:
		ToonGui.play_sfx(self, _SFX + "MG_neg_buzzer.ogg")
		_ask.tell("Not Yet!", "You need %d more Badge%s for that. Bounties pay them!" % [price - have, "" if price - have == 1 else "s"], LOOK.ORANGE, Callable())
		return
	var words := "Buy these for %s? Only this Toon can wear them." if _is_pair(item) else "Buy this for %s? Only this Toon can wear it."
	_ask.ask(called, words % _POSTER.badge_words(price), _SHELVES[_shelf][2] as Color, _buy.bind(item), Callable())


func _buy(item: Dictionary) -> void:
	if not purchase(item):
		_refresh()
		return
	ToonGui.play_sfx(self, _SFX + "threeSparkles.ogg")
	_refresh()
	card.queue_redraw()
	if _is_pair(item):
		_ask.ask("They're Yours!", "They're in your wardrobe now. Do you want to put them on?", LOOK.GREEN, _wear.bind(item), Callable())
	else:
		_ask.ask("It's Yours!", "It's in your wardrobe now. Do you want to put it on?", LOOK.GREEN, _wear.bind(item), Callable())


static func _is_pair(item: Dictionary) -> bool:
	return String(item["kind"]) == _GLOVE_BOOK.KIND


## Takes the badges and gives the Toon the piece. False when either could not be done, and then
## the Toon still has the badges.
static func purchase(item: Dictionary) -> bool:
	var tasks := ToonTasks.live()
	var price := int(item["badges"])
	if CatalogCloset.may_wear(item) or not tasks.take_badges(price):
		return false
	if not CatalogCloset.earn(item):
		tasks.add_badges(price)
		return false
	return true


func _wear(item: Dictionary) -> void:
	var style := ToonRoster.selected_style()
	if style == null:
		return
	if String(item["kind"]) == "accessory":
		CatalogCloset.set_accessory(String(item["slot"]), int(item["id"]))
	elif _is_pair(item):
		CatalogCloset.wear_gloves(ToonStyle.fresh_gloves(int(item["id"])))
	else:
		var piece := item.duplicate()
		piece.erase("badges")
		piece.erase("boss")
		var shirt := String(item["piece"]) == "shirt"
		CatalogCloset.wear_outfit(style, piece if shirt else {}, {} if shirt else piece)
	CatalogCloset.dress(style)
	var toon := get_tree().current_scene.get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("refresh_clothes"):
		toon.call("refresh_clothes")


# ---- Leaving ----

func _escape() -> void:
	if _ask.visible:
		_ask.visible = false
	elif _page == _PICK:
		_show(_MAIN)
	else:
		_leave()


func _leave() -> void:
	closed.emit()
	queue_free()
