extends "res://scenes/gui/bright_screen.gd"

## The Group Finder. One page lists the groups that want more Toons, from everywhere in the
## game. The other starts a group, or shows the one this Toon is in.

signal shut
## Close this, then go to that Toon.
signal go(av: int, called: String)

const _LIST := preload("res://scenes/groups/group_list.gd")
const _BOOK := preload("res://scenes/groups/group_book.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _TINTS: Array[Color] = [LOOK.RED, LOOK.PURPLE, LOOK.ORANGE, LOOK.TEAL]
const _ROW := 74.0
const _PICK := Vector2(134.0, 92.0)
const _MEMBER := 44.0
const _LAFFS: Array[int] = [0, 20, 40, 60, 80, 100, 120, 137]
const _BODY := Rect2(20.0, 150.0, 720.0, 366.0)

static var _kind := -1

var _mine_page := false
var _tabs: Array[Button] = []
var _kinds: Array[Button] = []
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _picks: GridContainer
var _close: Button
var _make: Button
var _note_left: Button
var _note_right: Button
var _laff_left: Button
var _laff_right: Button
var _goto: Button
var _ready_up: Button
var _board: Button
var _leave: Button
var _mode: Button
var _faces := _FACES.new()
var _what := ""
var _note := 0
var _laff := 0
var _hard := ToonTasks.for_selected().hard_on()
var _listed := ""
var _tick := 0.0
var _waiting := 0.0
var _sure := false


func _init() -> void:
	super()
	wide = 760.0
	tall = 580.0


func _build() -> void:
	name = "GroupFinder"
	add_child(_faces)
	_mine_page = not _BOOK.mine().is_empty()
	_tabs.append(BUTTON.make(card, "pair", "Find a Group", LOOK.BLUE, _turn.bind(false)))
	_tabs.append(BUTTON.make(card, "friend", "Start a Group", LOOK.GREEN, _turn.bind(true)))
	for index: int in _LIST.KINDS.size() + 1:
		var tint := LOOK.GREY.darkened(0.15) if index == 0 else _TINTS[index - 1]
		_kinds.append(BUTTON.make(card, "", "All" if index == 0 else _LIST.KINDS[index - 1], tint, _sort_by.bind(index - 1)))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	var pile := VBoxContainer.new()
	_scroll.add_child(pile)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 0)
	pile.add_child(_rows)
	_picks = GridContainer.new()
	_picks.columns = 5
	pile.add_child(_picks)
	_close = BUTTON.make(card, "no", "", LOOK.RED, _escape, "Close")
	_make = BUTTON.make(card, "yes", "Start Group", LOOK.GREEN, _on_make)
	_note_left = BUTTON.make(card, "", "<", LOOK.ORANGE, _step_note.bind(-1))
	_note_right = BUTTON.make(card, "", ">", LOOK.ORANGE, _step_note.bind(1))
	_laff_left = BUTTON.make(card, "", "<", LOOK.PINK, _step_laff.bind(-1))
	_laff_right = BUTTON.make(card, "", ">", LOOK.PINK, _step_laff.bind(1))
	_goto = BUTTON.make(card, "goto", "Go to Leader", LOOK.ORANGE, _on_go)
	_ready_up = BUTTON.make(card, "yes", "I'm Ready", LOOK.GREEN, _on_ready_up)
	_board = BUTTON.make(card, "pair", "Boarding Group", LOOK.BLUE, _on_board)
	_leave = BUTTON.make(card, "no", "Leave Group", LOOK.RED, _on_leave)
	_mode = BUTTON.make(card, "", "Standard Mode", LOOK.BLUE, _on_mode, "Mini-bosses in Hard Mode are tougher and give better rewards")
	_BOOK.look(true)
	refresh()


func _escape() -> void:
	shut.emit()
	queue_free()


func _turn(to_mine: bool) -> void:
	_mine_page = to_mine
	_sure = false
	_scroll.scroll_vertical = 0
	refresh()


func _sort_by(kind: int) -> void:
	_kind = kind
	_scroll.scroll_vertical = 0
	refresh()


func _process(delta: float) -> void:
	_BOOK.look()
	_waiting = maxf(_waiting - delta, 0.0)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.3
		refresh()


## The groups on the open list: the ones with room first, then the newest.
func _shown() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for group: Dictionary in _BOOK.groups():
		var row := _LIST.find(String(group["what"]))
		if not row.is_empty() and (_kind < 0 or int(row["kind"]) == _kind):
			found.append(group)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if _full(a) != _full(b):
			return _full(b)
		return float(a["at"]) > float(b["at"]))
	return found


static func _full(group: Dictionary) -> bool:
	return (group["members"] as Array).size() >= int(_LIST.find(String(group["what"])).get("most", 4))


func refresh() -> void:
	var mine := _BOOK.mine()
	var starting := _mine_page and mine.is_empty()
	_tabs[0].set("faded", _mine_page)
	_tabs[0].queue_redraw()
	_tabs[1].set("faded", not _mine_page)
	_tabs[1].set("words", "My Group" if not mine.is_empty() else "Start a Group")
	_tabs[1].queue_redraw()
	for index: int in _kinds.size():
		# There is nothing to start under All, so it opens on everything there as well.
		_kinds[index].visible = not _mine_page or starting
		_kinds[index].set("faded", index != _kind + 1)
		_kinds[index].queue_redraw()
	var listed := "%s|%s|%d" % [_mine_page, starting, _kind]
	if starting:
		pass
	elif _mine_page:
		listed += JSON.stringify(mine)
	else:
		listed += JSON.stringify(_shown())
	if listed != _listed:
		_listed = listed
		_fill(starting, mine)
	_make.visible = starting
	_make.call("change", "yes", "Pick Something" if _what == "" else "Start Group", LOOK.GREEN, _what == "" or _waiting > 0.0)
	for button: Button in [_note_left, _note_right, _laff_left, _laff_right]:
		button.visible = starting
	var inside := _mine_page and not starting
	var lead := inside and _BOOK.leader(mine) == ToonRoster.avatar_id()
	for button: Button in [_ready_up, _leave]:
		button.visible = inside
	_goto.visible = inside and not lead
	_board.visible = lead and String(_LIST.find(String(mine["what"])).get("zone", "")) != ""
	if inside:
		var ready := _me_in(mine).get("ready", false) as bool
		_ready_up.call("change", "no" if ready else "yes", "Not Ready" if ready else "I'm Ready", LOOK.GREY.darkened(0.1) if ready else LOOK.GREEN, false)
		var word := "Close Group" if lead else "Leave Group"
		_leave.call("change", "no", "Really?" if _sure else word, LOOK.RED, false)
	_mode.visible = (lead and _LIST.has_mode(String(mine["what"]))) or (starting and _LIST.has_mode(_what))
	if _mode.visible:
		var hard := _hard if starting else bool(mine.get("hard", false))
		_mode.call("change", "", "Mode: Hard" if hard else "Mode: Standard", LOOK.RED if hard else LOOK.BLUE, false)
	if _board.visible:
		_board.call("change", "pair", "Boarding Group", LOOK.BLUE, _to_board(mine).is_empty())
	for child: Node in _rows.get_children() + _picks.get_children():
		(child as CanvasItem).queue_redraw()
	_seat()
	card.queue_redraw()


static func _me_in(group: Dictionary) -> Dictionary:
	for member: Dictionary in group.get("members", []):
		if int(member["av"]) == ToonRoster.avatar_id():
			return member
	return {}


func _fill(starting: bool, mine: Dictionary) -> void:
	for where: Node in [_rows, _picks]:
		for child: Node in where.get_children():
			where.remove_child(child)
			child.queue_free()
	if starting:
		for row: Dictionary in _LIST.rows():
			if _kind < 0 or int(row["kind"]) == _kind:
				_line(_picks, _draw_pick.bind(row), func() -> void:
					_what = String(row["id"])
					_laff = maxi(_laff, 0)
					refresh())
	elif _mine_page:
		for member: Dictionary in mine["members"]:
			var line := _line(_rows, _draw_member.bind(member), Callable())
			if _BOOK.leader(mine) == ToonRoster.avatar_id() and int(member["av"]) != ToonRoster.avatar_id():
				var out := BUTTON.make(line, "no", "", LOOK.RED, _BOOK.send.bind("kick", {"av": int(member["av"])}), "Take out of the group")
				out.name = "Out"
			if int(member["av"]) != ToonRoster.avatar_id() and float(member["gone"]) <= 0.0:
				var visit := BUTTON.make(line, "goto", "", LOOK.ORANGE, _on_visit.bind(member), "Teleport to %s" % member["name"])
				visit.name = "Visit"
	else:
		for group: Dictionary in _shown():
			var line := _line(_rows, _draw_group.bind(group), Callable())
			var join := BUTTON.make(line, "", "Join", LOOK.GREEN, _on_join.bind(int(group["id"])))
			join.name = "Join"


func _line(parent: Node, drawn: Callable, action: Callable) -> Button:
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
	return made


func _seat() -> void:
	if _leave == null:
		return
	_close.call("seat", wide - 50.0, 12.0, 36.0, 36.0, k)
	_tabs[0].call("seat", 20.0, 66.0, 200.0, 36.0, k)
	_tabs[1].call("seat", 228.0, 66.0, 200.0, 36.0, k)
	for index: int in _kinds.size():
		_kinds[index].set("letters", 14.0)
		_kinds[index].call("seat", 20.0 + index * 106.0, 110.0, 100.0, 30.0, k)
	var starting := _make.visible
	var inside := _mine_page and not starting
	var body := _BODY
	if starting:
		body.size.y = 268.0
	elif inside:
		body = Rect2(20.0, 198.0, 720.0, 310.0)
	_scroll.position = body.position * k
	_scroll.size = body.size * k
	_picks.add_theme_constant_override("h_separation", int(6.0 * k))
	_picks.add_theme_constant_override("v_separation", int(6.0 * k))
	for pick: Node in _picks.get_children():
		(pick as Control).custom_minimum_size = _PICK * k
	for line: Node in _rows.get_children():
		(line as Control).custom_minimum_size = Vector2(_BODY.size.x - 14.0, _MEMBER if inside else _ROW) * k
		var join := line.get_node_or_null("Join")
		if join != null:
			join.call("seat", _BODY.size.x - 124.0, 17.0, 100.0, 38.0, k)
		var out := line.get_node_or_null("Out")
		if out != null:
			out.call("seat", _BODY.size.x - 52.0, 7.0, 28.0, 28.0, k)
		var visit := line.get_node_or_null("Visit")
		if visit != null:
			visit.call("seat", _BODY.size.x - 86.0, 7.0, 28.0, 28.0, k)
	_note_left.call("seat", 20.0, 446.0, 34.0, 34.0, k)
	_note_right.call("seat", 436.0, 446.0, 34.0, 34.0, k)
	_laff_left.call("seat", 490.0, 446.0, 34.0, 34.0, k)
	_laff_right.call("seat", 706.0, 446.0, 34.0, 34.0, k)
	_make.call("seat", 270.0, 510.0, 220.0, 46.0, k)
	_mode.call("seat", 20.0, 511.0, 198.0, 44.0, k)
	var row: Array[Button] = []
	for button: Button in [_goto, _board, _mode, _ready_up, _leave]:
		if button.visible and not starting:
			row.append(button)
	for index: int in row.size():
		row[index].call("seat", 380.0 - row.size() * 103.0 + index * 206.0, 514.0, 198.0, 44.0, k)


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Group Finder", LOOK.BLUE, k)
	var mine := _BOOK.mine()
	var hint := ""
	if not ToonNet.networked():
		hint = "You are playing offline, so there is nobody else to find right now."
	elif _BOOK.silent():
		hint = "This server doesn't have the Group Finder yet."
	elif not _BOOK.known():
		hint = "Looking for groups..."
	elif not _mine_page and _shown().is_empty():
		hint = "No groups are looking for Toons right now.\nStart one of your own!"
	if hint != "" and not _mine_page and _shown().is_empty():
		SHEET.wrap(card, hint, box(120.0, 240.0, 520.0, 120.0), int(22.0 * k), LOOK.INK)
	if _make.visible:
		_draw_choice(58.0, 374.0, "What to tell Toons", _LIST.NOTES[_note], LOOK.ORANGE)
		_draw_choice(528.0, 174.0, "Laff needed", "Any laff" if _laff == 0 else "%d or more" % _laff, LOOK.PINK)
	elif _mine_page and not mine.is_empty():
		var row := _LIST.find(String(mine["what"]))
		var tint := _TINTS[int(row["kind"])]
		LOOK.ART.shape(card, box(20.0, 112.0, 720.0, 78.0), 14.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.72), tint, 2.6 * k)
		LOOK.ART.medal(card, Vector2(64.0, 151.0) * k, 31.0 * k, tint, null, 0.0)
		_picture(card, _LIST.picture(row), Vector2(64.0, 151.0), 42.0)
		put(_LIST.called(mine), 108.0, 138.0, 25.0, 380.0, LOOK.INK, 0.0)
		put(_LIST.NOTES[int(mine["note"])], 108.0, 168.0, 16.0, 400.0, LOOK.INK.lightened(0.2), 0.0)
		put("%d of %d Toons" % [(mine["members"] as Array).size(), int(row["most"])], 724.0, 138.0, 21.0, 200.0, tint.darkened(0.35), 1.0)
		put("Any laff" if int(mine["laff"]) == 0 else "%d laff or more" % int(mine["laff"]), 724.0, 168.0, 16.0, 200.0, LOOK.INK.lightened(0.2), 1.0)


func _draw_choice(x: float, room: float, head: String, words: String, tint: Color) -> void:
	put(head, x + room * 0.5, 432.0, 14.0, room, LOOK.INK)
	LOOK.ART.shape(card, box(x, 446.0, room, 34.0), 10.0 * k, Color.WHITE, Color.WHITE, tint, 2.0 * k)
	LOOK.ART.fit(card, words, Vector2(x + room * 0.5, 463.0) * k, int(17.0 * k), (room - 12.0) * k, LOOK.INK)


func _picture(on: CanvasItem, drawn: Texture2D, hub: Vector2, side: float, tone := Color.WHITE) -> void:
	if drawn != null:
		var shape := drawn.get_size()
		var fits := shape * (side / maxf(maxf(shape.x, shape.y), 1.0))
		on.draw_texture_rect(drawn, Rect2((hub - fits * 0.5) * k, fits * k), false, tone)


func _draw_pick(on: Button, row: Dictionary) -> void:
	var picked := _what == String(row["id"])
	var tint := _TINTS[int(row["kind"])]
	LOOK.ART.shape(on, Rect2(Vector2.ONE * 2.0 * k, on.size - Vector2.ONE * 4.0 * k), 12.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.4 if picked else (0.7 if on.is_hovered() else 0.86)), tint if picked or on.is_hovered() else tint.lerp(Color.WHITE, 0.4), (4.0 if picked else 2.0) * k)
	_picture(on, _LIST.picture(row), Vector2(_PICK.x * 0.5, 34.0), 48.0)
	LOOK.ART.fit(on, String(row["name"]), Vector2(_PICK.x * 0.5, 72.0) * k, int(15.0 * k), (_PICK.x - 14.0) * k, LOOK.INK)
	if picked:
		LOOK.ART.medal(on, Vector2(_PICK.x - 18.0, 18.0) * k, 12.0 * k, LOOK.GREEN, null, 0.0)
		LOOK.icon(on, "yes", Vector2(_PICK.x - 18.0, 18.0) * k, 8.0 * k)


func _draw_group(on: Button, group: Dictionary) -> void:
	var row := _LIST.find(String(group["what"]))
	var tint := _TINTS[int(row["kind"])]
	var members: Array = group["members"]
	var most := int(row["most"])
	var room := _BODY.size.x - 16.0
	LOOK.ART.shape(on, Rect2(2.0 * k, 2.0 * k, room * k, (_ROW - 6.0) * k), 13.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.8), tint, 2.2 * k)
	LOOK.ART.medal(on, Vector2(40.0, 36.0) * k, 26.0 * k, tint, null, 0.0)
	_picture(on, _LIST.picture(row), Vector2(40.0, 36.0), 35.0)
	LOOK.ART.fit(on, _LIST.called(group), Vector2(76.0, 21.0) * k, int(20.0 * k), 200.0 * k, LOOK.INK, 0.0)
	LOOK.ART.fit(on, "%s's group" % String((members[0] as Dictionary)["name"]), Vector2(76.0, 40.0) * k, int(14.0 * k), 200.0 * k, tint.darkened(0.45), 0.0)
	LOOK.ART.fit(on, _LIST.NOTES[int(group["note"])] + ("" if int(group["laff"]) == 0 else "  %d+ laff" % int(group["laff"])), Vector2(76.0, 56.0) * k, int(13.0 * k), 210.0 * k, LOOK.INK.lightened(0.25), 0.0)
	var step := minf(33.0, 264.0 / most)
	for index: int in most:
		var hub := Vector2(306.0 + step * index, 30.0)
		var there := index < members.size()
		on.draw_circle(hub * k, 15.0 * k, tint.lerp(Color.WHITE, 0.55) if there else Color(1.0, 1.0, 1.0, 0.7), true, -1.0, true)
		on.draw_arc(hub * k, 15.0 * k, 0.0, TAU, 32, tint if there else LOOK.GREY.lightened(0.3), 1.6 * k, true)
		if there:
			_face(on, int((members[index] as Dictionary)["av"]), hub, 27.0)
	LOOK.ART.fit(on, "%d of %d Toons" % [members.size(), most], Vector2(294.0, 57.0) * k, int(13.0 * k), 200.0 * k, LOOK.INK, 0.0)
	var join := on.get_node_or_null("Join")
	if join != null:
		var in_it := _BOOK.has(group, ToonRoster.avatar_id())
		var word := "Joined" if in_it else ("Full" if _full(group) else "Join")
		join.call("change", "", word, LOOK.GREEN, word != "Join" or not _BOOK.mine().is_empty() or _waiting > 0.0)


func _face(on: CanvasItem, av: int, hub: Vector2, side: float) -> void:
	var state := ToonSocial.lookup(av)
	var worn: Variant = state.get("accessories", {})
	var style: Variant = state.get("style", {})
	var drawn := _faces.face(av, style if style is Dictionary else {}, worn if worn is Dictionary else {})
	if drawn != null:
		_picture(on, drawn, hub, side)


func _draw_member(on: Button, member: Dictionary) -> void:
	var av := int(member["av"])
	var state := ToonSocial.lookup(av)
	var lead := av == _BOOK.leader(_BOOK.mine())
	var gone := float(member["gone"]) > 0.0
	var tint := LOOK.GREY if gone else (LOOK.GREEN if bool(member["ready"]) else LOOK.BLUE)
	LOOK.ART.shape(on, Rect2(2.0 * k, 1.0 * k, (_BODY.size.x - 16.0) * k, (_MEMBER - 4.0) * k), 12.0 * k, Color.WHITE, tint.lerp(Color.WHITE, 0.75), tint, 2.0 * k)
	_face(on, av, Vector2(28.0, 21.0), 32.0)
	LOOK.ART.fit(on, String(member["name"]), Vector2(52.0, 21.0) * k, int(18.0 * k), 210.0 * k, LOOK.INK, 0.0)
	if lead:
		_picture(on, _FORM.icon("trophy"), Vector2(280.0, 21.0), 24.0)
	var laff := "%d / %d laff" % [int(state.get("hp", 0)), int(state.get("max_hp", 0))] if state.has("max_hp") else ""
	LOOK.ART.fit(on, laff, Vector2(304.0, 21.0) * k, int(15.0 * k), 100.0 * k, LOOK.INK, 0.0)
	LOOK.ART.fit(on, "Logged out" if gone else LOOK.place_of(state), Vector2(412.0, 21.0) * k, int(15.0 * k), 138.0 * k, LOOK.INK.lightened(0.2), 0.0)
	LOOK.ART.fit(on, "Ready!" if bool(member["ready"]) and not gone else "", Vector2(556.0, 21.0) * k, int(15.0 * k), 58.0 * k, LOOK.GREEN.darkened(0.45), 0.0)


# ---- What the buttons do ------------------------------------------------------------------


func _step_note(by: int) -> void:
	_note = posmod(_note + by, _LIST.NOTES.size())
	refresh()


func _step_laff(by: int) -> void:
	_laff = _LAFFS[posmod(_LAFFS.find(_laff) + by, _LAFFS.size())]
	refresh()


func _on_make() -> void:
	_waiting = 2.0
	_BOOK.send("make", {"what": _what, "note": _note, "laff": _laff, "hard": _hard})
	refresh()


func _on_join(id: int) -> void:
	_waiting = 2.0
	_mine_page = true
	_BOOK.send("join", {"id": id})
	refresh()


func _on_mode() -> void:
	if _make.visible:
		_hard = not _hard
	else:
		_BOOK.send("mode", {"on": not bool(_BOOK.mine().get("hard", false))})
	refresh()


func _on_ready_up() -> void:
	_BOOK.send("ready", {"on": not bool(_me_in(_BOOK.mine()).get("ready", false))})


func _on_leave() -> void:
	if not _sure:
		_sure = true
		refresh()
		return
	_sure = false
	_BOOK.send("close" if _BOOK.leader(_BOOK.mine()) == ToonRoster.avatar_id() else "leave")


func _on_go() -> void:
	if not _BOOK.mine().is_empty():
		_on_visit((_BOOK.mine()["members"] as Array)[0])


func _on_visit(member: Dictionary) -> void:
	go.emit(int(member["av"]), String(member["name"]))
	_escape()


## The members here who are not in the leader's Boarding Group yet.
func _to_board(mine: Dictionary) -> Array[int]:
	var found: Array[int] = []
	if String(_LIST.find(String(mine["what"])).get("zone", "")) != BoardingParty.scene_file():
		return found
	var group := BoardingParty.my_group()
	for peer: int in _BOOK.beside():
		if not (group.get("members", []) as Array).has(peer) and not (group.get("invites", []) as Array).has(peer):
			found.append(peer)
	return found


## Everyone here is asked to board at once.
func _on_board() -> void:
	var mine := _BOOK.mine()
	var dest := int(_LIST.find(String(mine["what"])).get("dest", 0))
	var asking := _to_board(mine)
	visible = false
	if BoardingParty.my_group().is_empty() and not await BoardingParty.ready_to_group(false):
		_escape()
		return
	for peer: int in asking:
		BoardingParty.request("invite", {"who": peer})
	BoardingParty.request("dest", {"index": dest})
	_escape()
