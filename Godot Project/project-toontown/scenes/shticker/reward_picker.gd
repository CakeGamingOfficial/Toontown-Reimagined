extends Control

## The window where a Unite or a Cog Summons is picked and used. It opens over the book
## from the Cog Disguises page. Every one the toon holds is a card, and the card that is
## picked says what it does before anything is spent.

const _SHEET := preload("res://scenes/shticker/book_sheet.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const ART := _SHEET.ART
const FORM := _SHEET.FORM
## Read when they are needed. Both lead back to the page that opens this window.
const _DEV_PARTS := "res://scenes/shticker/dev_parts.gd"
const _POCKETS := "res://scenes/battle/toon_loadout.gd"
const _KINDS: PackedStringArray = ["single", "building", "invasion"]
const _KIND_ICONS: PackedStringArray = ["cogs", "building", "invasion"]
const _KIND_NAMES: PackedStringArray = ["One Cog", "Cog Building", "Cog Invasion"]
const _UNITE_NAMES: PackedStringArray = ["Toon-up", "Jellybeans", "Gags"]
const _UNITE_TINTS: Array[Color] = [Color(0.76, 0.5, 0.95), Color(0.3, 0.75, 0.35), Color(0.35, 0.62, 1.0)]

## Something was used, so the page has new counts to show.
signal spent

var _summons := false
var _cogs: PackedStringArray = []
var _codes: PackedStringArray = []
var _tints: Array[Color] = []
var _rows: Array[Dictionary] = []
var _pick := 0
## 0 shows every kind. The others show one.
var _filter := 0
## What happened after one was used. Empty while picking.
var _answer := ""
var _worked := false
var _px := 14
var _filters: Array[FORM.Push] = []
var _shelf := _SHEET.Shelf.new()
var _facts: _SHEET.Sketch
var _use := FORM.Push.new("", FORM.GREEN)
var _close := FORM.Push.new("Close", FORM.BLUE)
var _shot: Node


## `cogs` and `codes` are the names and head codes of the page, eight to a department.
func _init(summons: bool, cogs: PackedStringArray, codes: PackedStringArray, dept := -1) -> void:
	name = "RewardPicker"
	_summons = summons
	_cogs = cogs
	_codes = codes
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 80
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var parts: GDScript = load(_DEV_PARTS)
	for letter: String in ["c", "l", "m", "s"]:
		_tints.append(parts.DEPT_TINTS[letter])
	_shot = parts.HeadShot.new()
	add_child(_shot)
	_rows.assign(_REWARDS.summon_rows() if summons else _REWARDS.unite_groups())
	var names: PackedStringArray = ["All"]
	names.append_array(_KIND_NAMES if summons else _UNITE_NAMES)
	for at: int in names.size():
		var press := FORM.Push.new(names[at], _color())
		press.pressed.connect(func() -> void:
			_filter = at
			_answer = ""
			_fill()
		)
		add_child(press)
		_filters.append(press)
	add_child(_shelf)
	for at: int in _rows.size():
		var tile := _SHEET.Tile.new(_tint_of(_rows[at]), _draw_tile, at)
		tile.pressed.connect(func() -> void:
			_pick = at
			_answer = ""
			_fill()
		)
		_shelf.add(tile)
	# The first card is one for the department that is open on the page.
	for at: int in _rows.size():
		if summons and int(_rows[at]["dept"]) == dept:
			_pick = at
			break
	_facts = _SHEET.Sketch.new(_draw_facts)
	add_child(_facts)
	_use.pressed.connect(_press_use)
	add_child(_use)
	_close.pressed.connect(queue_free)
	add_child(_close)
	resized.connect(_layout)


func _ready() -> void:
	_layout()
	_fill()


func _notification(what: int) -> void:
	# The window does not wait behind a book that was closed.
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree() and not is_visible_in_tree():
		queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()


func _color() -> Color:
	return Color(0.98, 0.6, 0.16) if _summons else FORM.GREEN


func _kind(row: Dictionary) -> int:
	return _KINDS.find(String(row["kind"])) if _summons else int(row["menu"])


func _tint_of(row: Dictionary) -> Color:
	return _tints[int(row["dept"])] if _summons else _UNITE_TINTS[int(row["menu"])]


func _cog(row: Dictionary) -> int:
	return int(row["dept"]) * 8 + int(row["type"])


func _picture(row: Dictionary) -> Texture2D:
	if _summons:
		return FORM.icon(_KIND_ICONS[_kind(row)])
	if int(row["menu"]) == 1:
		return FORM.icon("beans")
	return _REWARDS.unite_picture(int(row["menu"]), int(row["item"]))


func _shows(at: int) -> bool:
	return int(_rows[at]["charges"]) > 0 and (_filter == 0 or _kind(_rows[at]) == _filter - 1)


func _fill() -> void:
	# The cards keep their places. Only how many are left changes.
	for row: Dictionary in _rows:
		row["charges"] = 0
	for fresh: Dictionary in (_REWARDS.summon_rows() if _summons else _REWARDS.unite_groups()):
		for row: Dictionary in _rows:
			if _kind(row) == _kind(fresh) and (_cog(row) == _cog(fresh) if _summons else int(row["item"]) == int(fresh["item"])):
				row["charges"] = fresh["charges"]
	if _answer == "" and (_pick < 0 or not _shows(_pick)):
		_pick = -1
		for at: int in _rows.size():
			if _shows(at):
				_pick = at
				break
	for tile: _SHEET.Tile in _shelf.tiles:
		tile.visible = _shows(tile.at)
		tile.show_as(false, tile.at == _pick)
	for at: int in _filters.size():
		_filters[at].mark(at == _filter)
	_use.say("Pick Another" if _answer != "" else ("Summon!" if _summons else "Say It!"))
	_use.tint = FORM.YELLOW if _answer != "" else _color()
	_use.visible = _pick >= 0 and (_answer == "" or _any_left())
	_use.disabled = _answer == "" and _problem() != ""
	_layout()


func _any_left() -> bool:
	return _rows.any(func(row: Dictionary) -> bool: return int(row["charges"]) > 0)


## Why the picked one can not be used here. Nothing is spent then.
func _problem() -> String:
	if not _summons or _pick < 0:
		return ""
	if _kind(_rows[_pick]) == 2:
		return "Wait until the Cog invasion is over." if _HOLIDAYS.invading() else ""
	var street := get_tree().root.find_child("StreetSuits", true, false)
	if street == null or not street.has_method("summon_named"):
		return "Go to a street to use this summons."
	return ""


func _press_use() -> void:
	if _answer != "":
		_answer = ""
		_fill()
		return
	if _pick < 0 or _problem() != "":
		_fill()
		return
	var row := _rows[_pick]
	if _summons:
		var kind := _kind(row)
		var code := _REWARDS.spend_summon(int(row["dept"]), int(row["type"]), _KINDS[kind])
		_worked = code == "success"
		if _worked:
			_answer = [
				"The %s is on its way to this street!",
				"%s Cogs are taking over a shop on this street!",
				"It's a %s invasion!",
			][kind] % _cogs[_cog(row)]
		elif code == "badlocation" and kind == 1:
			_answer = "There is no shop here for the Cogs to take over. You still have your summons."
		else:
			_answer = "That Cog can't come here right now. You still have your summons."
	else:
		var said := _REWARDS.speak_unite(int(row["menu"]), int(row["item"]))
		_worked = said != ""
		var chat := get_tree().root.find_child("SpeedChat", true, false)
		if _worked and chat != null:
			chat.call("say_aloud", said)
		_answer = said if _worked else "That Unite is already used."
	_fill()
	spent.emit()


func _box() -> Rect2:
	var tall := size.y * 0.76
	var box := Vector2(minf(tall * 1.5, size.x * 0.94), tall)
	return Rect2((size - box) * 0.5, box)


func _layout() -> void:
	if size.y < 8.0:
		return
	var box := _box()
	_px = maxi(int(box.size.y * 0.036), 11)
	theme = FORM.dress(_color(), _px)
	var inside := box.grow(-_px * 1.3)
	var top := inside.position.y + _px * 1.5
	var button := _px * 2.4
	var left := inside.size.x * 0.56
	var wide := left / float(_filters.size())
	for at: int in _filters.size():
		_filters[at].put(Rect2(inside.position.x + wide * float(at), top, wide - 5.0, button), _px)
	var shelf_top := top + button + _px * 0.6
	_shelf.put(Rect2(inside.position.x, shelf_top, left, inside.end.y - shelf_top), 2, _px * 4.2, _px)
	var x := inside.position.x + left + _px * 0.7
	var room := inside.end.x - x
	var foot := _px * 2.9
	_facts.put(Rect2(x, top, room, inside.end.y - top - foot * 2.0 - 4.0))
	_use.put(Rect2(x, inside.end.y - foot * 2.0 + 2.0, room, foot - 4.0), int(_px * 1.2))
	_close.put(Rect2(x, inside.end.y - foot + 4.0, room, foot - 4.0), int(_px * 1.1))
	queue_redraw()


func _draw() -> void:
	var box := _box()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.5))
	ART.card(self, box, 22.0, _color(), 6.0)
	FORM.ribbon(self, "Cog Summons" if _summons else "Toons Unite!", Vector2(box.get_center().x, box.position.y + 4.0), int(_px * 1.9), _color())


func _draw_tile(tile: _SHEET.Tile) -> void:
	var row := _rows[tile.at]
	var box := tile.inside()
	var side := box.size.y * 0.72
	var picture := _picture(row)
	if picture != null:
		tile.draw_texture_rect(picture, _fitted(picture, Rect2(box.position + Vector2(6.0, box.size.y * 0.14), Vector2(side, side))), false)
	var x := side + 13.0
	# The name has the whole width. The count sits beside the smaller words under it.
	var wide := box.size.x - x - 6.0
	ART.fit(tile, _title(row), Vector2(x, box.size.y * 0.29), _px, wide, FORM.INK, 0.0)
	ART.fit(tile, _KIND_NAMES[_kind(row)] if _summons else _UNITE_NAMES[_kind(row)], Vector2(x, box.size.y * 0.7), int(_px * 0.88), wide - _px * 2.0, Color(FORM.INK, 0.75), 0.0)
	_SHEET.count_badge(tile, Vector2(box.end.x - _px * 1.2, box.position.y + box.size.y * 0.7), int(_px * 0.86), int(row["charges"]))


func _title(row: Dictionary) -> String:
	return _cogs[_cog(row)] if _summons else _REWARDS.unite_name(int(row["menu"]), int(row["item"]))


## The picture as big as it can be in `area`, with its own shape.
func _fitted(picture: Texture2D, area: Rect2) -> Rect2:
	var shape := picture.get_size()
	shape *= minf(area.size.x / shape.x, area.size.y / shape.y)
	return Rect2(area.get_center() - shape * 0.5, shape)


func _draw_facts(on: _SHEET.Sketch) -> void:
	if _pick < 0:
		_SHEET.panel(on, _color())
		_SHEET.prose(on, "You have none of these.", Rect2(12.0, 0.0, on.size.x - 27.0, on.size.y), _px)
		return
	var row := _rows[_pick]
	var tint := _tint_of(row)
	_SHEET.panel(on, tint)
	var side := minf(on.size.y * 0.36, on.size.x * 0.6)
	var frame := Rect2((on.size.x - side) * 0.5 - 1.5, _px * 0.8, side, side)
	ART.shape(on, frame, 10.0, tint.lightened(0.75), tint.lightened(0.3), FORM.INK, 2.2)
	var picture: Texture2D = _shot.call("of", _codes[_cog(row)]) if _summons else _picture(row)
	if picture != null:
		on.draw_texture_rect(picture, _fitted(picture, frame.grow(-side * 0.08)), false)
	if _summons:
		var small := side * 0.42
		on.draw_texture_rect(FORM.icon(_KIND_ICONS[_kind(row)]), Rect2(frame.end - Vector2(small, small) * 0.75, Vector2(small, small)), false)
	var y := frame.end.y + _px * 1.5
	y = _SHEET.line(on, _title(row), y, int(_px * 1.35))
	y = _SHEET.line(on, _KIND_NAMES[_kind(row)] if _summons else ("You have %d" if _answer == "" else "%d left") % int(row["charges"]), y, _px, tint.darkened(0.45))
	var area := Rect2(12.0, y, on.size.x - 27.0, on.size.y - y - 10.0)
	if _answer != "":
		_SHEET.prose(on, _answer, area, int(_px * 1.1), (FORM.GREEN if _worked else FORM.RED).darkened(0.45))
		return
	var warning := _problem()
	if warning == "":
		warning = _waste(row)
	var share := 0.55 if warning != "" else 1.0
	_SHEET.prose(on, _what(row), Rect2(area.position, Vector2(area.size.x, area.size.y * share)), _px)
	if warning != "":
		_SHEET.prose(on, warning, Rect2(area.position.x, area.position.y + area.size.y * share, area.size.x, area.size.y * (1.0 - share)), _px, FORM.RED.darkened(0.45))


func _what(row: Dictionary) -> String:
	if not _summons:
		var words := _REWARDS.unite_when(int(row["menu"]), int(row["item"]))
		return "You and %s." % words
	return [
		"One %s walks onto your street.",
		"%s Cogs take over a shop on your street.",
		"%s Cogs invade your whole district!",
	][_kind(row)] % _cogs[_cog(row)]


## A Toon-up does nothing for a toon with full Laff, so say so first.
func _waste(row: Dictionary) -> String:
	if _summons or int(row["menu"]) == 1:
		return ""
	var loadout: ToonLoadout = load(_POCKETS).in_play()
	if loadout == null:
		return ""
	if int(row["menu"]) == 0 and loadout.hp >= loadout.max_hp:
		return "Your Laff is already full."
	if int(row["menu"]) == 2 and loadout.gag_count() >= loadout.max_carry:
		return "Your gag pouch is already full."
	return ""
