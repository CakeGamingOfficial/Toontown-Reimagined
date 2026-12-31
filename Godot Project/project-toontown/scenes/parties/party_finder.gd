extends "res://scenes/parties/party_window.gd"

## What the Party Gate opens: every party this Toon can go to, and their own. The host sees
## who is coming here, and can start early, close the door to strangers, or cancel.

signal go(key: String)
signal plan()

const _HALL := preload("res://scenes/parties/party_hall.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const FIND := 0
const MINE := 1
const _ROWS := Rect2(0.0, 40.0, 286.0, 250.0)
const _ROW := 50.0
const _GUESTS := Rect2(306.0, 66.0, 282.0, 178.0)
const _GUEST := 29.0

var tab := FIND
var _tabs: Array[Button] = []
var _list := ScrollContainer.new()
var _rows := VBoxContainer.new()
var _parties: Array[Dictionary] = []
var _picked := ""
var _names := ScrollContainer.new()
var _name_rows := VBoxContainer.new()
var _go: Button
var _yes: Button
var _no: Button
var _begin: Button
var _door: Button
var _cancel: Button
var _faces := _FACES.new()
var _tick := 0.0
var _listed := ""
var _sure := false


func build() -> void:
	add_child(_faces)
	rename("Toontown Parties")
	_tabs.append(BUTTON.make(room, "", "Find a Party", LOOK.BLUE, _turn.bind(FIND)))
	_tabs.append(BUTTON.make(room, "", "My Party", LOOK.PURPLE, _turn.bind(MINE)))
	for part: Array in [[_list, _rows], [_names, _name_rows]]:
		(part[0] as ScrollContainer).horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		(part[1] as VBoxContainer).add_theme_constant_override("separation", 0)
		(part[0] as Node).add_child(part[1])
		room.add_child(part[0])
	_go = BUTTON.make(room, "goto", "Go to Party", LOOK.GREEN, _on_go)
	_yes = BUTTON.make(room, "yes", "I'm Coming", LOOK.GREEN, _reply.bind(true))
	_no = BUTTON.make(room, "no", "Can't Come", LOOK.RED, _reply.bind(false))
	_begin = BUTTON.make(room, "", "Start It Now", LOOK.ORANGE, BOOK.send.bind("begin"))
	_door = BUTTON.make(room, "", "", LOOK.TEAL, func() -> void: BOOK.send("public", {"on": not bool(BOOK.mine().get("public", true))}))
	_cancel = BUTTON.make(room, "no", "Cancel Party", LOOK.RED, _on_cancel)
	if not BOOK.mine().is_empty():
		tab = MINE
	refresh()


func _turn(to: int) -> void:
	tab = to
	_sure = false
	refresh()


func _process(delta: float) -> void:
	super._process(delta)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.4
		refresh()


func _chosen() -> Dictionary:
	for party: Dictionary in _parties:
		if SHOP.key_of(party) == _picked:
			return party
	return _parties[0] if not _parties.is_empty() else {}


func refresh() -> void:
	_parties = BOOK.others()
	var mine := BOOK.mine()
	var party := _chosen() if tab == FIND else mine
	_picked = SHOP.key_of(_chosen())
	for index: int in 2:
		_tabs[index].set("faded", index != tab)
		_tabs[index].queue_redraw()
	var listed := str(tab)
	for row: Dictionary in _parties:
		listed += "|" + SHOP.key_of(row)
	listed += "|".join((mine.get("guests", {}) as Dictionary).keys())
	if listed != _listed:
		_listed = listed
		_fill()
	var live := BOOK.on(party)
	_list.visible = tab == FIND
	_names.visible = tab == MINE and not mine.is_empty()
	_go.visible = (tab == FIND and not party.is_empty()) or (tab == MINE and (live or mine.is_empty()))
	var full := tab == FIND and int(party.get("inside", 0)) >= SHOP.MOST
	if tab == MINE and mine.is_empty():
		_go.call("change", "", "Plan a Party", LOOK.ORANGE, false)
	else:
		_go.call("change", "goto", "It's Full" if full else ("Go to Party" if live or party.is_empty() else "Not Yet"), LOOK.GREEN, full or not live)
	var asked := tab == FIND and bool(party.get("asked", false))
	_yes.visible = asked and int(party.get("said", 0)) != _HALL.YES
	_no.visible = asked and int(party.get("said", 0)) != _HALL.NO
	_begin.visible = tab == MINE and not mine.is_empty() and not live
	_cancel.visible = _begin.visible
	_cancel.call("change", "no", "Yes, Cancel It" if _sure else "Cancel Party", LOOK.RED, false)
	_door.visible = tab == MINE and not mine.is_empty()
	_door.call("change", "", "Make It Private" if bool(mine.get("public", true)) else "Make It Public", LOOK.TEAL, false)
	for where: Node in [_rows, _name_rows]:
		for child: Node in where.get_children():
			(child as CanvasItem).queue_redraw()
	seat()
	redraw()


func _fill() -> void:
	for where: Node in [_rows, _name_rows]:
		for child: Node in where.get_children():
			where.remove_child(child)
			child.queue_free()
	for party: Dictionary in _parties:
		var key := SHOP.key_of(party)
		_line(_rows, _draw_row.bind(key), func() -> void:
			_picked = key
			refresh())
	for guest: String in (BOOK.mine().get("guests", {}) as Dictionary):
		_line(_name_rows, _draw_guest.bind(guest), Callable())


func _line(parent: Node, drawn: Callable, action: Callable) -> void:
	var made := Button.new()
	made.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		made.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.draw.connect(func() -> void: drawn.call(made))
	if action.is_valid():
		made.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		made.pressed.connect(action)
		ToonGui.button_sounds(made)
	parent.add_child(made)


func seat() -> void:
	_tabs[0].call("seat", 0.0, 0.0, 140.0, 33.0, k)
	_tabs[1].call("seat", 146.0, 0.0, 140.0, 33.0, k)
	for part: Array in [[_list, _rows, _ROWS, _ROW, LOOK.BLUE], [_names, _name_rows, _GUESTS, _GUEST, LOOK.PURPLE]]:
		var scroll := part[0] as ScrollContainer
		var at: Rect2 = part[2]
		scroll.position = at.position * k
		scroll.size = at.size * k
		dress_bar(scroll.get_v_scroll_bar(), part[4])
		for child: Node in (part[1] as Node).get_children():
			(child as Control).custom_minimum_size = Vector2(at.size.x - 13.0, float(part[3])) * k
	if tab == FIND:
		_go.call("seat", 374.0, 251.0, 146.0, 38.0, k)
		var both := _yes.visible and _no.visible
		_yes.call("seat", 312.0 if both else 382.0, 212.0, 132.0, 32.0, k)
		_no.call("seat", 450.0 if both else 382.0, 212.0, 132.0, 32.0, k)
	else:
		_go.call("seat", 225.0 if BOOK.mine().is_empty() else 18.0, 236.0, 146.0 if BOOK.mine().is_empty() else 250.0, 40.0, k)
		_begin.call("seat", 18.0, 236.0, 121.0, 40.0, k)
		_cancel.call("seat", 147.0, 236.0, 121.0, 40.0, k)
		_door.call("seat", 372.0, 252.0, 150.0, 34.0, k)
	for key: Button in [_begin, _cancel, _door, _yes, _no]:
		key.set("letters", 14.0)


func _reply(yes: bool) -> void:
	var party := _chosen()
	party["said"] = _HALL.YES if yes else _HALL.NO
	BOOK.send("reply", {"host": int(party["av"]), "yes": yes})
	refresh()


func _on_cancel() -> void:
	if _sure:
		BOOK.send("cancel")
	_sure = not _sure
	refresh()


func _on_go() -> void:
	if tab == MINE and BOOK.mine().is_empty():
		plan.emit()
		return
	go.emit(SHOP.key_of(BOOK.mine() if tab == MINE else _chosen()))


func _draw_row(on: Button, key: String) -> void:
	var party := BOOK.find(key)
	if party.is_empty():
		return
	var live := BOOK.on(party)
	var tint := SHOP.tint(String(party["theme"]))
	var picked := key == _picked
	var wide := on.size.x / k
	ART.shape(on, Rect2(Vector2(1.5, 1.5) * k, on.size - Vector2(3.0, 4.0) * k), 13.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.5 if picked else (0.7 if on.is_hovered() else 0.85)), tint if picked else tint.lerp(Color.WHITE, 0.35), (3.2 if picked else 2.0) * k)
	emblem(on, String(party["theme"]), Vector2(26.0, 24.0), 18.0)
	say(on, "%s Party" % whose(String(party["name"])), 50.0, 15.0, 14.5, wide - 60.0, 0.0)
	say(on, BOOK.when(party), 50.0, 33.0, 12.0, 110.0, 0.0, LOOK.GREEN.darkened(0.4) if live else Color(INK, 0.65))
	var tail := "%d of %d Toons" % [int(party["inside"]), SHOP.MOST] if live else ""
	if bool(party["asked"]):
		tail = ["You're invited!", "You're coming", "You said no"][int(party["said"])]
	say(on, tail, wide - 12.0, 33.0, 12.0, 100.0, 1.0, LOOK.RED.darkened(0.15) if bool(party["asked"]) and int(party["said"]) == 0 else Color(INK, 0.7))


func _draw_guest(on: Button, guest: String) -> void:
	var guests: Dictionary = BOOK.mine().get("guests", {})
	if not guests.has(guest):
		return
	var said := int(guests[guest]["said"])
	var tint: Color = [LOOK.GREY, LOOK.GREEN, LOOK.RED][said]
	var wide := on.size.x / k
	ART.shape(on, Rect2(Vector2(1.5, 1.0) * k, on.size - Vector2(3.0, 3.0) * k), 9.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.8), tint.lerp(Color.WHITE, 0.25), 1.8 * k)
	say(on, String(guests[guest]["name"]), 12.0, 14.0, 13.5, wide - 110.0, 0.0)
	say(on, ["No answer yet", "Coming!", "Can't come"][said], wide - 12.0, 14.0, 12.0, 96.0, 1.0, tint.darkened(0.45))


func paint() -> void:
	if tab == MINE:
		_paint_mine()
		return
	card(room, 300.0, 0.0, 296.0, 294.0, LOOK.BLUE, 18.0)
	var party := _chosen()
	if party.is_empty():
		var why := "Nobody is having a party you can go to right now."
		if ToonNet.networked() and BOOK.silent():
			why = "This server can't find any parties. It may need an update."
		card(room, 0.0, 40.0, 286.0, 254.0, LOOK.BLUE, 18.0)
		picture(room, SHOP.picture("d", 0), Vector2(143.0, 128.0), 110.0)
		prose(room, why, 24.0, 200.0, 16.0, 238.0, 3)
		picture(room, SHOP.picture("d", 3), Vector2(448.0, 104.0), 120.0)
		prose(room, "Why not have one yourself? Press My Party to plan it!", 324.0, 190.0, 17.0, 248.0, 4)
		return
	_facts(party, 300.0, 296.0)
	var asked := bool(party["asked"])
	say(room, "You are invited!" if asked else "Everyone can come!", 448.0, 87.0, 14.0, 270.0, 0.5, LOOK.RED.darkened(0.15) if asked else Color(INK, 0.75))
	sights(room, String(party["layout"]), 318.0, 102.0, 46.0, 260.0)
	prose(room, SHOP.summary(String(party["layout"])), 316.0, 154.0, 13.0, 264.0, 3)


## A party's picture, whose it is, and how long there is.
func _facts(party: Dictionary, x: float, wide: float) -> void:
	emblem(room, String(party["theme"]), Vector2(x + 40.0, 40.0), 27.0)
	say(room, "%s Party" % whose(String(party["name"])), x + 76.0, 28.0, 18.0, wide - 90.0, 0.0)
	var live := BOOK.on(party)
	say(room, BOOK.when(party) if live else "%s, %s" % [day_words(float(party["start"])), time_words(float(party["start"]))], x + 76.0, 49.0, 13.5, wide - 90.0, 0.0, LOOK.GREEN.darkened(0.4) if live else Color(INK, 0.75))
	say(room, "%d of %d Toons are there" % [int(party["inside"]), SHOP.MOST] if live else BOOK.when(party), x + 76.0, 66.0, 13.0, wide - 90.0, 0.0, Color(INK, 0.75))


func _paint_mine() -> void:
	var mine := BOOK.mine()
	if mine.is_empty():
		card(room, 0.0, 40.0, WIDE, 254.0, LOOK.PURPLE, 18.0)
		for index: int in 5:
			picture(room, SHOP.picture("d" if index % 2 == 0 else "a", [3, 4, 4, 5, 5][index]), Vector2(90.0 + index * 104.0, 104.0), 88.0)
		say(room, "Hosting your own party is a lot of fun!", WIDE * 0.5, 176.0, 21.0, 560.0)
		say(room, "A party costs at least %d jellybeans. You have %d." % [SHOP.BASE, BEANS.spendable()], WIDE * 0.5, 206.0, 15.0, 560.0, 0.5, Color(INK, 0.8))
		return
	card(room, 0.0, 40.0, 286.0, 254.0, SHOP.tint(String(mine["theme"])), 18.0)
	card(room, 300.0, 0.0, 296.0, 294.0, LOOK.PURPLE, 18.0)
	room.draw_set_transform(Vector2(0.0, 44.0 * k))
	_facts(mine, 0.0, 286.0)
	room.draw_set_transform(Vector2.ZERO)
	sights(room, String(mine["layout"]), 18.0, 130.0, 42.0, 250.0)
	prose(room, SHOP.summary(String(mine["layout"])), 16.0, 178.0, 12.5, 254.0, 3)
	if _sure:
		say(room, "You would get %d jellybeans back." % int(int(mine.get("cost", 0)) * SHOP.REFUND), 143.0, 284.0, 12.5, 262.0, 0.5, LOOK.RED.darkened(0.2))
	var guests: Dictionary = mine.get("guests", {})
	var coming := guests.values().filter(func(guest: Dictionary) -> bool: return int(guest["said"]) == _HALL.YES).size()
	say(room, "Your Guests", 448.0, 21.0, 19.0, 270.0)
	say(room, "%d invited, %d coming" % [guests.size(), coming] if not guests.is_empty() else "Nobody was invited", 448.0, 44.0, 14.0, 270.0, 0.5, Color(INK, 0.75))
	if guests.is_empty():
		prose(room, "Anyone can still walk in through a Party Gate." if bool(mine["public"]) else "Make it public so other Toons can come!", 330.0, 130.0, 16.0, 236.0, 3)
