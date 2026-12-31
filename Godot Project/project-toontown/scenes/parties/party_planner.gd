extends "res://scenes/parties/party_window.gd"

## The party planner. Five steps: a theme and something to start from, the grounds, the
## guests, the time, and one last look before it is paid for. The grounds are party_map.gd.

## Straight to the party that was just planned.
signal go(key: String)

const _MAP := preload("res://scenes/parties/party_map.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _STEPS: PackedStringArray = ["Pick a Theme", "Design Your Party", "Choose Your Guests", "Pick a Time", "One Last Look"]
const THEME := 0
const GROUNDS := 1
const FRIENDS := 2
const WHEN := 3
const LAST := 4
const DONE := 5
const _SOON: Array[Array] = [["Right Now", 0], ["In 15 Minutes", 15], ["In 30 Minutes", 30], ["In 1 Hour", 60]]
## Where the list of pieces, the map and the guests go.
const _LIST := Rect2(0.0, 33.0, 206.0, 192.0)
const _ABOUT := Rect2(0.0, 229.0, 206.0, 62.0)
const _MAP_AT := Vector2(222.0, 4.0)
const _CELL := 19.0
const _PIECE := Vector2(64.0, 63.0)
const _GUEST_AT := Rect2(8.0, 68.0, 322.0, 184.0)
const _GUEST := 35.0
const _PATIENCE := 8.0

var step := THEME
var _theme := "Star"
var _start_from := 0
var _starts: Array[Dictionary] = []
var _map := _MAP.new()
var _shelf := ScrollContainer.new()
var _shelf_rows := GridContainer.new()
## The piece the words under the grid are about.
var _about: Dictionary = {}
var _decor := false
var _guest_scroll := ScrollContainer.new()
var _guest_rows := VBoxContainer.new()
var _faces := _FACES.new()
## Everyone who could come, with "av", "name" and whether they are "guild" or friend.
var _people: Array[Dictionary] = []
var _asked: Dictionary[int, bool] = {}
var _public := true
## Minutes from now, or -1 for the day and time below it.
var _soon := 0
var _day := 0
var _minutes := 0
## A warning goes over the map, so it needs something above it.
var _top := Control.new()
var _note := ""
var _note_left := 0.0
var _sent := 0.0
var _begins := 0.0
## Buttons that belong to one step, and where they sit.
var _keys: Array[Dictionary] = []
var _back: Button
var _next: Button
var _themes: Array[Button] = []
var _cards: Array[Button] = []
var _tabs: Array[Button] = []
var _soons: Array[Button] = []
var _doors: Array[Button] = []


func build() -> void:
	add_child(_faces)
	var style := ToonRoster.selected_style()
	_theme = "Flower" if style != null and style.gender == "f" else "Star"
	for season: Array in [["Winter", [4, 121]], ["ValenToons", [59]], ["Victory", [95]]]:
		if (season[1] as Array).any(func(id: int) -> bool: return _HOLIDAYS.running(id)):
			_theme = season[0]
	_starts.assign(SHOP.READY)
	if not SHOP.unpack(BOOK.last()).is_empty():
		_starts.append({"name": "My Last Party", "words": "Everything where you had it.", "layout": BOOK.last()})
	for index: int in SHOP.THEMES.size():
		_themes.append(_tile(THEME, Rect2(8.0 + index * 83.5, 22.0, 80.0, 82.0), _pick_theme.bind(index), _draw_theme.bind(index)))
	var wide := 580.0 / _starts.size()
	for index: int in _starts.size():
		_cards.append(_tile(THEME, Rect2(8.0 + index * wide, 128.0, wide - 5.0, 158.0), _pick_start.bind(index), _draw_start.bind(index)))
	_build_grounds()
	_build_guests()
	for index: int in _SOON.size():
		_soons.append(_key(WHEN, Rect2(12.0 + index * 145.0, 36.0, 138.0, 40.0), "", _SOON[index][0], LOOK.BLUE, _pick_soon.bind(index)))
	# What each pair of arrows turns, by how much, and where the two of them are.
	for row: Array in [[_turn_day, 1, 118.0, 442.0, 150.0], [_turn_time, 60, 118.0, 242.0, 206.0], [_turn_time, 15, 318.0, 442.0, 206.0]]:
		_key(WHEN, Rect2(row[2], row[4], 34.0, 34.0), "", "<", LOOK.ORANGE, (row[0] as Callable).bind(-int(row[1])))
		_key(WHEN, Rect2(row[3], row[4], 34.0, 34.0), "", ">", LOOK.ORANGE, (row[0] as Callable).bind(int(row[1])))
	_back = BUTTON.make(room, "", "Back", LOOK.ORANGE, _go_back)
	_next = BUTTON.make(room, "", "Next", LOOK.GREEN, _go_on)
	var now := BOOK.local(ToonNet.now())
	_minutes = int(ceilf((int(now["hour"]) * 60 + int(now["minute"]) + 30) / 15.0)) * 15
	if _minutes >= 1440:
		_minutes -= 1440
		_day = 1
	_use_start()
	var social := ToonSocial.live()
	if social != null:
		social.party_told.connect(_told)
	_show(THEME)


func _build_grounds() -> void:
	_tabs.append(_key(GROUNDS, Rect2(0.0, 0.0, 101.0, 29.0), "", "Activities", LOOK.BLUE, _fill_shelf.bind(false)))
	_tabs.append(_key(GROUNDS, Rect2(105.0, 0.0, 101.0, 29.0), "", "Decorations", LOOK.PINK, _fill_shelf.bind(true)))
	_shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shelf_rows.columns = 3
	_shelf_rows.add_theme_constant_override("h_separation", 0)
	_shelf_rows.add_theme_constant_override("v_separation", 0)
	_shelf.add_child(_shelf_rows)
	room.add_child(_shelf)
	_shelf.set_meta("step", GROUNDS)
	room.add_child(_map)
	_map.set_meta("step", GROUNDS)
	_map.changed.connect(_moved)
	_map.refused.connect(tell)
	_key(GROUNDS, Rect2(_MAP_AT.x - 4.0, 258.0, 66.0, 27.0), "", "Clear", LOOK.RED, _wipe)


func _build_guests() -> void:
	var seen: Dictionary[int, bool] = {ToonRoster.avatar_id(): true}
	for friend: Dictionary in FriendsBook.page(2):
		var av := FriendsBook.avatar_of(friend)
		if av > 0 and not seen.has(av):
			seen[av] = true
			_people.append({"av": av, "name": FriendsBook.shown_name(friend), "guild": _GUILD.has(av), "friend": true})
	for key: String in _GUILD.members():
		if not seen.has(key.to_int()):
			seen[key.to_int()] = true
			_people.append({"av": key.to_int(), "name": String(_GUILD.members()[key]["name"]), "guild": true, "friend": false})
	_guest_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_guest_rows.add_theme_constant_override("separation", 0)
	_guest_scroll.add_child(_guest_rows)
	room.add_child(_guest_scroll)
	_guest_scroll.set_meta("step", FRIENDS)
	for index: int in _people.size():
		var row := _row(_guest_rows, _draw_guest.bind(index))
		row.pressed.connect(func() -> void:
			var av := int(_people[index]["av"])
			_asked[av] = not _asked.get(av, false)
			_repaint(_guest_rows)
			redraw())
	_key(FRIENDS, Rect2(8.0, 32.0, 104.0, 30.0), "friend", "Friends", LOOK.BLUE, _ask_all.bind("friend"))
	_key(FRIENDS, Rect2(116.0, 32.0, 110.0, 30.0), "guild", "My Guild", LOOK.PURPLE, _ask_all.bind("guild"))
	_key(FRIENDS, Rect2(230.0, 32.0, 100.0, 30.0), "no", "Nobody", LOOK.RED, _ask_all.bind(""))
	for index: int in 2:
		_doors.append(_tile(FRIENDS, Rect2(346.0, 32.0 + index * 108.0, 242.0, 102.0), func() -> void:
			_public = index == 0
			_repaint(), _draw_door.bind(index)))


# ---- Buttons -----------------------------------------------------------------------------


func _key(on: int, at: Rect2, icon: String, words: String, tint: Color, action: Callable) -> Button:
	var made := BUTTON.make(room, icon, words, tint, action)
	made.set_meta("step", on)
	_keys.append({"key": made, "at": at})
	return made


## A button that draws itself.
func _tile(on: int, at: Rect2, action: Callable, drawn: Callable) -> Button:
	var made := _row(room, drawn)
	made.pressed.connect(action)
	made.set_meta("step", on)
	_keys.append({"key": made, "at": at})
	return made


func _row(parent: Node, drawn: Callable) -> Button:
	var made := Button.new()
	made.focus_mode = Control.FOCUS_NONE
	made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		made.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	made.draw.connect(func() -> void: drawn.call(made))
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	ToonGui.button_sounds(made)
	parent.add_child(made)
	return made


func seat() -> void:
	for item: Dictionary in _keys:
		var key := item["key"] as Control
		var at: Rect2 = item["at"]
		if key.has_method("seat"):
			key.set("letters", 15.0)
			key.call("seat", at.position.x, at.position.y, at.size.x, at.size.y, k)
		else:
			key.position = at.position * k
			key.size = at.size * k
			key.queue_redraw()
	_shelf.position = _LIST.position * k
	_shelf.size = _LIST.size * k
	dress_bar(_shelf.get_v_scroll_bar(), LOOK.PINK if _decor else LOOK.BLUE)
	for child: Node in _shelf_rows.get_children():
		(child as Control).custom_minimum_size = _PIECE * k
	_map.position = _MAP_AT * k
	_map.size = Vector2(SHOP.COLS, SHOP.ROWS) * _CELL * k
	_map.queue_redraw()
	_guest_scroll.position = _GUEST_AT.position * k
	_guest_scroll.size = _GUEST_AT.size * k
	dress_bar(_guest_scroll.get_v_scroll_bar(), LOOK.BLUE)
	for child: Node in _guest_rows.get_children():
		(child as Control).custom_minimum_size = Vector2(_GUEST_AT.size.x - 13.0, _GUEST) * k
	_back.call("seat", 152.0, 296.0, 96.0, 34.0, k)
	_next.call("seat", 332.0, 296.0, 132.0 if step >= LAST else 96.0, 34.0, k)
	if step == THEME:
		_next.call("seat", 250.0, 296.0, 96.0, 34.0, k)
	elif step == DONE:
		_next.call("seat", 232.0, 272.0, 132.0, 38.0, k)


func _repaint(where: Node = null) -> void:
	for child: Node in (room if where == null else where).get_children():
		if child is CanvasItem:
			(child as CanvasItem).queue_redraw()
	redraw()


func _show(page: int) -> void:
	step = page
	_note = ""
	rename("Congratulations!" if step == DONE else _STEPS[step])
	for child: Node in room.get_children():
		if child.has_meta("step"):
			(child as Control).visible = int(child.get_meta("step")) == step
	_back.visible = step > THEME and step < DONE
	_next.call("change", "", ["Next", "Next", "Next", "Next", "Plan Party", "Go to Party" if _begun() else "Close"][step], LOOK.GREEN, false)
	if step == GROUNDS:
		_fill_shelf(_decor)
		tell("Drag things onto the grass, or off it to remove them.")
	elif step == WHEN:
		_pick_soon(_soon)
	seat()
	_repaint()


func _go_back() -> void:
	if _sent <= 0.0:
		_show(step - 1)


func _go_on() -> void:
	if _sent > 0.0:
		return
	match step:
		THEME:
			_use_start()
			_show(GROUNDS)
		WHEN:
			if _begin_at() < ToonNet.now() - 60.0:
				tell("That time has already gone by. Pick a later one!")
			else:
				_show(LAST)
		LAST:
			_send()
		DONE:
			if _begun() and BOOK.on(BOOK.mine()):
				go.emit(SHOP.key_of(BOOK.mine()))
			else:
				shut()
		_:
			_show(step + 1)


func _begun() -> bool:
	return _begins <= ToonNet.now() + 2.0


func tell(words: String) -> void:
	_note = words
	_note_left = 5.0
	redraw()


func _process(delta: float) -> void:
	super._process(delta)
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_note = ""
			redraw()
	if step == FRIENDS and Engine.get_process_frames() % 20 == 0:
		_repaint(_guest_rows)
	if _sent > 0.0:
		_sent -= delta
		if _sent <= 0.0:
			_next.call("change", "", "Plan Party", LOOK.GREEN, false)
			tell("The party planners did not answer. Please try again in a moment.")


# ---- A theme and a start -----------------------------------------------------------------


func _pick_theme(index: int) -> void:
	_theme = SHOP.THEMES[index]
	_repaint()


func _pick_start(index: int) -> void:
	_start_from = index
	_repaint()


## Puts down the chosen start, unless it is already there and has been changed by hand.
func _use_start() -> void:
	var wanted := "%s|%s" % [_theme, _start_from]
	if String(_map.get_meta("start", "")) == wanted:
		return
	_map.set_meta("start", wanted)
	_map.pieces = SHOP.themed(String(_starts[_start_from]["layout"]), _theme)
	_map.purse = BEANS.spendable()


func _draw_theme(on: Button, index: int) -> void:
	var picked := _theme == SHOP.THEMES[index]
	var tint := SHOP.TINTS[index]
	ART.shape(on, Rect2(Vector2.ONE * 2.0 * k, on.size - Vector2.ONE * 4.0 * k), 13.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.45 if picked else 0.8), tint if picked or on.is_hovered() else tint.lerp(Color.WHITE, 0.4), (4.0 if picked else 2.2) * k)
	emblem(on, SHOP.THEMES[index], Vector2(40.0, 33.0), 24.0)
	say(on, SHOP.THEMES[index], 40.0, 69.0, 13.0, 70.0)


func _draw_start(on: Button, index: int) -> void:
	var picked := _start_from == index
	var start := _starts[index]
	var pieces := SHOP.themed(String(start["layout"]), _theme)
	var wide := on.size.x / k
	var tint := SHOP.tint(_theme)
	var cost := SHOP.cost(pieces)
	var dear := cost > BEANS.spendable()
	ART.shape(on, Rect2(Vector2.ONE * 2.0 * k, on.size - Vector2.ONE * 4.0 * k), 13.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.6 if picked else 0.88), tint if picked or on.is_hovered() else LOOK.GREY, (4.0 if picked else 2.2) * k)
	say(on, String(start["name"]), wide * 0.5, 17.0, 15.0, wide - 12.0)
	# The grounds with everything on them, very small.
	var c := minf((wide - 14.0) / SHOP.COLS, 78.0 / SHOP.ROWS)
	var from := Vector2((wide - c * SHOP.COLS) * 0.5, 30.0)
	for y: int in SHOP.ROWS:
		for x: int in SHOP.COLS:
			if SHOP.open(Vector2i(x, y)):
				on.draw_rect(Rect2((from + Vector2(x, y) * c) * k, Vector2.ONE * (c * k + 0.7)), Color(0.5, 0.8, 0.4))
	for piece: Dictionary in pieces:
		var side := maxf(c * int(piece["w"]), c * 1.7)
		picture(on, SHOP.picture(piece["kind"], piece["id"]), from + (Vector2(SHOP.covers(piece["x"], piece["y"], piece["w"], piece["h"])[0]) + Vector2(piece["w"], piece["h"]) * 0.5) * c, side)
	prose(on, String(start["words"]), 5.0, 108.0, 11.0, wide - 10.0, 2)
	say(on, "%d beans" % cost, wide * 0.5, 145.0, 13.0, wide - 12.0, 0.5, LOOK.RED.darkened(0.2) if dear else LOOK.GREEN.darkened(0.45))


# ---- The grounds -------------------------------------------------------------------------


func _fill_shelf(decor: bool) -> void:
	_decor = decor
	_tabs[0].set("faded", decor)
	_tabs[1].set("faded", not decor)
	var seasons: Array = [_theme]
	for season: Array in [["Winter", 4], ["Winter", 121], ["ValenToons", 59], ["Victory", 95]]:
		if _HOLIDAYS.running(season[1]):
			seasons.append(season[0])
	for child: Node in _shelf_rows.get_children():
		_shelf_rows.remove_child(child)
		child.queue_free()
	var first := true
	for row: Dictionary in SHOP.rows():
		if (String(row["kind"]) == "d") == decor and (decor or int(row["id"]) != SHOP.CLOCK) and SHOP.offered(row, seasons):
			var card := _row(_shelf_rows, _draw_piece.bind(row))
			if first:
				first = false
				_about = row
			card.mouse_entered.connect(func() -> void:
				_about = row
				redraw())
			card.gui_input.connect(_on_piece.bind(card, row))
	_shelf.scroll_vertical = 0
	seat()
	_repaint()


## A click puts the piece down by itself. Pulling it toward the map carries it.
func _on_piece(event: InputEvent, on: Button, row: Dictionary) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT and on.has_meta("down") and not _map.holding():
		if (event as InputEventMouseMotion).position.distance_to(on.get_meta("down")) > 8.0 * k:
			on.remove_meta("down")
			_map.purse = BEANS.spendable()
			_map.carry(row)
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		on.set_meta("down", click.position)
	elif on.has_meta("down"):
		on.remove_meta("down")
		_map.purse = BEANS.spendable()
		_map.add(row)


func _moved() -> void:
	_repaint(_shelf_rows)


func _wipe() -> void:
	_map.pieces = SHOP.unpack(String(SHOP.READY[0]["layout"]))
	_map.queue_redraw()
	tell("Only the Party Clock is left.")
	_moved()


func _draw_piece(on: Button, row: Dictionary) -> void:
	var have := SHOP.count(_map.pieces, row)
	var gone := have >= int(row["limit"])
	var dear := SHOP.cost(_map.pieces) + int(row["cost"]) > BEANS.spendable()
	var tint := LOOK.PINK if _decor else LOOK.BLUE
	var wide := on.size.x / k
	var off := gone or dear
	ART.shape(on, Rect2(Vector2(1.5, 1.5) * k, on.size - Vector2(3.0, 4.0) * k), 10.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.55 if on.is_hovered() and not off else 0.85), LOOK.GREY if off else tint, 2.0 * k)
	picture(on, SHOP.picture(row["kind"], row["id"]), Vector2(wide * 0.5, 24.0), 41.0, Color(1.0, 1.0, 1.0, 0.45 if off else 1.0))
	say(on, "Added" if gone else "%d beans" % int(row["cost"]), wide * 0.5, 51.0, 11.5, wide - 8.0, 0.5, LOOK.GREEN.darkened(0.35) if gone else (LOOK.RED.darkened(0.2) if dear else INK))
	if have > 0:
		on.draw_circle(Vector2(wide - 11.0, 11.0) * k, 8.5 * k, LOOK.GREEN.darkened(0.3), true, -1.0, true)
		on.draw_circle(Vector2(wide - 11.0, 11.0) * k, 7.0 * k, LOOK.GREEN, true, -1.0, true)
		say(on, str(have), wide - 11.0, 11.0, 11.0, 14.0, 0.5, Color.WHITE)


# ---- The guests --------------------------------------------------------------------------


func _ask_all(kind: String) -> void:
	if kind == "":
		_asked.clear()
	else:
		var many := 0
		for who: Dictionary in _people:
			if bool(who[kind]):
				_asked[int(who["av"])] = true
				many += 1
		if many == 0:
			tell("You are not in a guild yet." if kind == "guild" else "You don't have any friends on your list yet.")
	_repaint(_guest_rows)
	redraw()


func _guests() -> Array[Dictionary]:
	return _people.filter(func(who: Dictionary) -> bool: return _asked.get(int(who["av"]), false))


func _draw_guest(on: Button, index: int) -> void:
	var who := _people[index]
	var av := int(who["av"])
	var coming: bool = _asked.get(av, false)
	var here := ToonSocial.online(av)
	var wide := on.size.x / k
	var tint := LOOK.GREEN if coming else LOOK.BLUE
	ART.shape(on, Rect2(Vector2(1.5, 1.5) * k, on.size - Vector2(3.0, 3.5) * k), 11.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.6 if coming or on.is_hovered() else 0.86), tint.lerp(Color.WHITE, 0.0 if coming else 0.35), 2.0 * k)
	on.draw_circle(Vector2(20.0, 17.0) * k, 11.0 * k, tint.darkened(0.25), true, -1.0, true)
	on.draw_circle(Vector2(20.0, 17.0) * k, 9.0 * k, tint if coming else Color.WHITE, true, -1.0, true)
	if coming:
		LOOK.icon(on, "yes", Vector2(20.0, 17.0) * k, 7.0 * k)
	var where := ToonSocial.lookup(av)
	var face := _faces.face(av, where.get("style", {}), where.get("accessories", {})) if here else null
	if face != null:
		picture(on, face, Vector2(48.0, 16.0), 31.0)
	else:
		LOOK.icon(on, "pair", Vector2(48.0, 17.0) * k, 11.0 * k, LOOK.GREY)
	say(on, String(who["name"]), 68.0, 17.0, 14.5, wide - 150.0, 0.0)
	say(on, "Online" if here else ("Guild" if not bool(who["friend"]) else "Offline"), wide - 12.0, 17.0, 12.0, 60.0, 1.0, LOOK.GREEN.darkened(0.35) if here else Color(INK, 0.55))


func _draw_door(on: Button, index: int) -> void:
	var picked := _public == (index == 0)
	var tint := LOOK.GREEN if index == 0 else LOOK.PURPLE
	var wide := on.size.x / k
	ART.shape(on, Rect2(Vector2.ONE * 2.0 * k, on.size - Vector2.ONE * 4.0 * k), 14.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.55 if picked else 0.88), tint if picked or on.is_hovered() else LOOK.GREY, (4.0 if picked else 2.2) * k)
	ART.medal(on, Vector2(40.0, 50.0) * k, 25.0 * k, tint, null, 0.0)
	LOOK.icon(on, "pair" if index == 0 else "heart", Vector2(40.0, 48.0) * k, 14.0 * k)
	say(on, "Public Party" if index == 0 else "Private Party", 76.0, 28.0, 18.0, wide - 84.0, 0.0)
	prose(on, "Anyone in Toontown can come. It is on the list at every Party Gate." if index == 0 else "Only the Toons you invite can come. Nobody else can see it.", 76.0, 42.0, 12.0, wide - 86.0, 3, HORIZONTAL_ALIGNMENT_LEFT)


# ---- The time ----------------------------------------------------------------------------


func _pick_soon(index: int) -> void:
	_soon = index
	for at: int in _soons.size():
		_soons[at].set("faded", at != _soon)
		_soons[at].queue_redraw()
	redraw()


func _turn_day(by: int) -> void:
	_day = clampi(_day + by, 0, 28)
	_pick_soon(-1)


func _turn_time(by: int) -> void:
	_minutes = posmod(_minutes + by, 1440)
	_pick_soon(-1)


func _begin_at() -> float:
	var now := ToonNet.now()
	if _soon >= 0:
		return now + float(_SOON[_soon][1]) * 60.0
	return _picked_time()


func _picked_time() -> float:
	var date := BOOK.local(ToonNet.now())
	var since := int(date["hour"]) * 3600 + int(date["minute"]) * 60 + int(date["second"])
	return floorf(ToonNet.now()) - since + _day * 86400 + _minutes * 60


# ---- The end -----------------------------------------------------------------------------


func _send() -> void:
	if not BOOK.mine().is_empty():
		tell("You can only host one party at a time, sorry.")
		return
	if SHOP.cost(_map.pieces) > BEANS.spendable():
		tell("You need %d jellybeans for this party." % SHOP.cost(_map.pieces))
		return
	var guests: Array = []
	for who: Dictionary in _guests():
		guests.append([int(who["av"]), String(who["name"])])
	_sent = _PATIENCE
	_next.call("change", "", "Sending...", LOOK.GREEN, true)
	BOOK.plan(_map.pieces, guests, _public, _begin_at(), _theme)


func _told(msg: Dictionary) -> void:
	if _sent <= 0.0:
		return
	match String(msg.get("do", "")):
		"planned":
			_sent = 0.0
			_begins = float(msg.get("start", 0.0))
			_show(DONE)
			ToonGui.play_sfx(room, "res://assets/audio/sfx/ring_perfect.ogg")
		"refused":
			_sent = 0.0
			_next.call("change", "", "Plan Party", LOOK.GREEN, false)
			tell(String(msg.get("text", "")))


func paint() -> void:
	match step:
		THEME:
			say(room, "What kind of party is it?", WIDE * 0.5, 9.0, 16.0, 400.0, 0.5, Color.WHITE)
			say(room, "Pick something to start with. You can change all of it next.", WIDE * 0.5, 115.0, 16.0, 560.0, 0.5, Color.WHITE)
		GROUNDS:
			var cost := SHOP.cost(_map.pieces)
			card(room, _ABOUT.position.x, _ABOUT.position.y, _ABOUT.size.x, _ABOUT.size.y, LOOK.PINK if _decor else LOOK.BLUE, 11.0)
			if not _about.is_empty():
				say(room, String(_about["name"]), 103.0, 241.0, 14.0, 192.0)
				prose(room, String(_about["words"]), 8.0, 250.0, 11.0, 190.0, 3)
			# The bean count sits in the empty corner beside the grounds.
			say(room, "%d beans" % cost, 532.0, 15.0, 17.0, 110.0, 0.5, Color.WHITE)
			say(room, "%d left" % (BEANS.spendable() - cost), 532.0, 34.0, 13.0, 110.0, 0.5, Color(1.0, 1.0, 0.8))
		FRIENDS:
			card(room, 0.0, 26.0, 338.0, 232.0, LOOK.BLUE)
			say(room, "Who would you like to invite?", 169.0, 11.0, 16.0, 330.0, 0.5, Color.WHITE)
			say(room, "Who can come?", 467.0, 11.0, 16.0, 240.0, 0.5, Color.WHITE)
			if _people.is_empty():
				prose(room, "You don't have any friends to invite yet. A public party is a great way to meet some!", 40.0, 130.0, 15.0, 258.0, 4)
			var many := _guests().size()
			say(room, "Nobody is invited yet." if many == 0 else "%d %s invited" % [many, "Toon is" if many == 1 else "Toons are"], 169.0, 274.0, 15.0, 330.0, 0.5, Color.WHITE)
			if not _public and many == 0:
				say(room, "Nobody could come to this party!", 467.0, 262.0, 14.0, 240.0, 0.5, LOOK.YELLOW)
		WHEN:
			say(room, "When does it start?", WIDE * 0.5, 14.0, 17.0, 400.0, 0.5, Color.WHITE)
			card(room, 96.0, 100.0, 404.0, 158.0, LOOK.BLUE if _soon < 0 else LOOK.GREY)
			say(room, "Or pick a day and a time", WIDE * 0.5, 124.0, 16.0, 380.0)
			var tone := INK if _soon < 0 else Color(INK, 0.55)
			say(room, "Today" if _day == 0 else ("Tomorrow" if _day == 1 else day_words(_picked_time())), WIDE * 0.5, 167.0, 18.0, 270.0, 0.5, tone)
			var clock := time_words(_picked_time())
			say(room, clock.get_slice(":", 0), 197.0, 223.0, 21.0, 60.0, 0.5, tone)
			say(room, clock.get_slice(":", 1), 397.0, 223.0, 21.0, 80.0, 0.5, tone)
			say(room, "Your party starts %s and lasts 30 minutes." % ("right away" if _soon == 0 else "%s at %s" % [day_words(_begin_at()), time_words(_begin_at())]), WIDE * 0.5, 276.0, 15.0, 580.0, 0.5, Color.WHITE)
		LAST:
			_draw_invite()
		DONE:
			var begun := _begun()
			emblem(room, _theme, Vector2(WIDE * 0.5, 74.0), 50.0)
			say(room, "Your party has started!" if begun else "Your party is planned!", WIDE * 0.5, 152.0, 27.0, 560.0, 0.5, Color.WHITE)
			var many := _guests().size()
			prose(room, "%s%s" % ["" if many == 0 else ("Your invitation is on its way. " if many == 1 else "Your %d invitations are on their way. " % many),
				"It lasts 30 minutes. You can also get there from any Party Gate." if begun else "You can see who is coming, change it or cancel it at any Party Gate, or on the Events page of your Shticker Book."], 60.0, 182.0, 16.0, WIDE - 120.0, 4, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE)


func redraw() -> void:
	super.redraw()
	if _top.get_parent() == null:
		_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top.z_index = 1
		_top.draw.connect(_draw_top)
		room.add_child(_top)
	_top.queue_redraw()


func _draw_top() -> void:
	if _note == "":
		return
	var on_map := step == GROUNDS
	var x := 236.0 if on_map else 60.0
	var y := 232.0 if on_map else 268.0
	var wide := 314.0 if on_map else WIDE - 120.0
	ART.shape(_top, Rect2(Vector2(x, y) * k, Vector2(wide, 24.0) * k), 10.0 * k, Color(1.0, 0.97, 0.7), Color(1.0, 0.88, 0.45), LOOK.ORANGE.darkened(0.2), 2.0 * k)
	say(_top, _note, x + wide * 0.5, y + 12.0, 14.0, wide - 14.0)


func _draw_invite() -> void:
	var tint := SHOP.tint(_theme)
	card(room, 48.0, 0.0, 500.0, 258.0, tint, 20.0)
	emblem(room, _theme, Vector2(98.0, 46.0), 32.0)
	emblem(room, _theme, Vector2(498.0, 46.0), 32.0)
	say(room, "%s Party" % whose(ToonRoster.selected_style().display_name()), WIDE * 0.5, 34.0, 23.0, 340.0, 0.5, tint.darkened(0.45))
	say(room, "Any Toon can come!" if _public else "Only invited Toons can come!", WIDE * 0.5, 60.0, 14.0, 330.0)
	var layout := SHOP.pack(_map.pieces)
	var many := maxi(SHOP.highlights(layout).size(), 1)
	var wide := minf(many * 60.0 - 6.0, 450.0)
	sights(room, layout, WIDE * 0.5 - wide * 0.5, 86.0, 54.0, wide)
	prose(room, SHOP.summary(layout), 76.0, 146.0, 13.0, 444.0, 2)
	say(room, "Starts right away" if _soon == 0 else "%s at %s" % [day_words(_begin_at()), time_words(_begin_at())], WIDE * 0.5, 192.0, 17.0, 440.0)
	say(room, "%d Toons invited" % _guests().size() if _guests().size() != 1 else "1 Toon invited", WIDE * 0.5, 212.0, 14.0, 440.0)
	var cost := SHOP.cost(_map.pieces)
	say(room, "It costs %d jellybeans. You have %d." % [cost, BEANS.spendable()], WIDE * 0.5, 236.0, 16.0, 440.0, 0.5, LOOK.RED.darkened(0.2) if cost > BEANS.spendable() else LOOK.GREEN.darkened(0.45))
