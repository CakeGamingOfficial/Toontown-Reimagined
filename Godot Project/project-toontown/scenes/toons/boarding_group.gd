extends CanvasLayer

## GroupPanel, GroupInvitee, and the Go countdown from DistributedBoardingParty.
## The panel is drawn here, with each Toon's own laff meter beside the name.

const _RANK := preload("res://scenes/cog_hq/facility_rank.gd")
const _UI_SETTINGS := preload("res://scenes/shticker/ui_settings.gd")
const _BADGE := preload("res://scenes/toons/boarding_badge.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _NO_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _NO_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _NO_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
const _TICK := "res://assets/audio/sfx/tick_counter.ogg"

const _PAPER := Color(1.0, 0.965, 0.82)
const _BLUE := Color(0.16, 0.53, 0.9)
const _RED := Color(0.95, 0.33, 0.2)
const _GREEN := Color(0.27, 0.78, 0.25)
const _ORANGE := Color(1.0, 0.6, 0.12)
const _YELLOW := Color(1.0, 0.87, 0.2)
const _INK := Color(0.12, 0.16, 0.38)

## Sizes are for a window 720 pixels tall.
const _WIDE := 246.0
const _TOP := 266.0
const _FLOOR := 600.0
const _HEAD := 26.0
const _FOOT := 112.0

var _panel: Control
var _back: Panel
var _banner: Panel
var _title: Label
var _names: Control
var _rows: Array[Dictionary] = []
var _spots: Array[Panel] = []
var _sign: Panel
var _going: Label
var _dest: Label
## How hard that place is next to the others here. See facility_rank.gd.
var _gears: TextureRect
var _hard: Label
var _level := 0
var _go: Button
var _leave: Button
var _hide: Button
## Standard or Hard, for a mini-boss. Only the leader can press it.
var _mode: Button
var _moded := false
## Starts a group at a mini-boss's door, or joins the one somebody started there.
var _start: Button
var _start_in := 0.0
var _pulled := 0
var _show: Button
var _prev: Button
var _next: Button
var _hidden := false
var _dialog: Control
var _dialog_text: Label
var _dialog_buttons: Array[TextureButton] = []
var _dialog_words: Array[Label] = []
var _clock: Label
var _confirm := -1.0
var _ticked := -1
var _seen_note := 0
var _invite_leader := -1
var _asking := -1
var _quit_open := false
var _laid := Vector2.ZERO
var _laid_size := 1.0
var _laid_spots := -1
var _listed := ""
var _stilled: Node = null


func _ready() -> void:
	layer = 36
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	add_child(_panel)
	_back = _plate(_panel)
	_banner = _plate(_panel)
	_title = _label(_panel)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.text = "Boarding Group"
	_names = Control.new()
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_names)
	_going = _label(_panel)
	_going.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_going.text = "Going To:"
	_sign = _plate(_panel)
	_dest = _label(_panel)
	_gears = TextureRect.new()
	_gears.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gears.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gears.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_gears)
	_hard = _label(_panel)
	_hard.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prev = _toon_button("", _step_dest.bind(-1), "left")
	_next = _toon_button("", _step_dest.bind(1), "right")
	_go = _toon_button("GO!", _press_go)
	_leave = _toon_button("Leave", _ask_leave)
	_hide = _toon_button("", _fold, "left")
	_hide.tooltip_text = "Hide"
	_mode = _toon_button("", _press_mode)
	_mode.tooltip_text = "Hard Mode is tougher and gives better rewards"
	for button: Button in [_prev, _next, _go, _leave, _hide, _mode]:
		_panel.add_child(button)
	_show = _toon_button("Boarding Group", _unfold)
	_show.tooltip_text = "Show Boarding Group"
	add_child(_show)
	_show.visible = false
	_start = _toon_button("", _press_start)
	_start.clip_text = true
	_start.visible = false
	add_child(_start)
	_dialog = Control.new()
	_dialog.visible = false
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dialog)
	var card := TextureRect.new()
	card.texture = _DIALOG
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.modulate = Color(1.0, 0.89, 0.77, 1.0)
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog.add_child(card)
	_dialog_text = _label(_dialog)
	_dialog_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clock = _label(self)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.visible = false


func _process(delta: float) -> void:
	_read_notes()
	var group := BoardingParty.my_group()
	var me := ToonNet.peer_id()
	_look_for_boss(delta, group)
	var member := BoardingParty.in_group()
	var shown := member and not _busy_elsewhere(group)
	_panel.visible = shown and not _hidden
	_show.visible = shown and _hidden
	if member:
		_fill(group, me)
	elif _confirm >= 0.0:
		_confirm = -1.0
	_invites(group, me)
	_tick_go(delta, group)
	_stand_still(member and (_confirm >= 0.0 or _counting(group)))
	var view := get_viewport().get_visible_rect().size
	var big := _UI_SETTINGS.size_up()
	if view != _laid or big != _laid_size or _laid_spots != _UI_SETTINGS.spots_changed:
		_laid = view
		_laid_spots = _UI_SETTINGS.spots_changed
		_laid_size = big
		_layout(view)
	var readout := get_node_or_null("/root/DevConsole")
	if readout != null and readout.has_method("step_aside"):
		readout.call("step_aside", _panel.position.x + _panel.size.x + _hide.size.x if _panel.visible and not _UI_SETTINGS.was_moved("group") else 0.0)


## The list steps aside for a Cog battle and the shticker book.
func _busy_elsewhere(group: Dictionary) -> bool:
	var toon := _toon()
	if toon == null:
		return true
	var book: Variant = toon.get("_book")
	if book is Object and is_instance_valid(book) and (book as Object).has_method("is_open") and bool((book as Object).call("is_open")):
		return true
	return _held() and _pull(group).is_empty()


## The door or the elevator of a mini-boss beside this Toon, and the group that forms there.
func _look_for_boss(delta: float, group: Dictionary) -> void:
	_start_in = maxf(_start_in - delta, 0.0)
	var near := ""
	var scene := get_tree().current_scene
	var info := BoardingParty.zone_info() if scene != null else {}
	if BoardingParty.by_door(info):
		var rider := scene.find_child("CogBuilding", true, false)
		# A street of Cog Nation has more than one keeper of doors.
		var door: Node = null
		for keeper: Node in get_tree().get_nodes_in_group("boss_door"):
			if door == null or String(door.call("near_boss")) == "":
				door = keeper
		if rider != null and bool(rider.call("inside")):
			near = String(rider.call("waiting_for"))
		elif door != null:
			near = String(door.call("near_boss"))
		var due := BoardingParty.take_pull(_pulled)
		if not due.is_empty():
			_pulled = int(due["token"])
			if rider != null and bool(rider.call("inside")):
				rider.call("ride_with_group", _members(group))
			elif door != null:
				door.call("visit_with_group", String(info["boss"]))
	BoardingParty.near_boss = near
	_start.visible = near != "" and group.is_empty() and ToonNet.networked() and not _busy_elsewhere(group)
	if _start.visible:
		var open := BoardingParty.open_group()
		_start.text = "Start Boarding Group" if open.is_empty() else "Join %s's Group" % _toon_name(int(open["leader"]))
		_start.disabled = _start_in > 0.0


func _press_start() -> void:
	_start_in = 60.0
	var open := BoardingParty.open_group()
	var sure := await BoardingParty.ready_to_group(not open.is_empty())
	_start_in = 1.5
	if not sure:
		return
	if open.is_empty():
		BoardingParty.request("start", {})
	else:
		BoardingParty.request("join", {"leader": int(open["leader"])})


func _press_mode() -> void:
	BoardingParty.request("mode", {"on": not bool(BoardingParty.my_group().get("hard", false))})


func _held() -> bool:
	var toon := _toon()
	return toon != null and toon.has_method("held_for_battle") and bool(toon.call("held_for_battle"))


func _toon() -> Node:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return null
	return tree.current_scene.get_node_or_null("PlaygroundToon")


## Everyone waits in place from the first GO until the ride picks them up.
func _stand_still(on: bool) -> void:
	var toon := _toon() if on else null
	if toon == _stilled:
		return
	if is_instance_valid(_stilled) and _stilled.has_method("hold_for_group"):
		_stilled.call("hold_for_group", false)
	_stilled = toon
	if toon != null and toon.has_method("hold_for_group"):
		toon.call("hold_for_group", true)


func _counting(group: Dictionary) -> bool:
	var pull := _pull(group)
	return not pull.is_empty() and ToonNet.now() < float(pull.get("at", 0.0))


func _fill(group: Dictionary, me: int) -> void:
	var leader := int(group.get("leader", -1))
	var mine := leader == me
	var room := maxi(int(BoardingParty.zone_info(String(group.get("zone", ""))).get("max", 4)), _members(group).size())
	var listed := "%d/%d|" % [leader, room]
	for id in _members(group):
		listed += "%d:%s|" % [int(id), _toon_name(int(id))]
	if listed != _listed:
		_listed = listed
		_build_rows(group, room)
	var pull := _pull(group)
	for row in _rows:
		var peer := int(row["peer"])
		var card := ToonNet.latest("toon:%d" % peer)
		var laff := Vector2i(int(card.get("hp", 15)), int(card.get("max_hp", 15)))
		if laff != row["laff"]:
			row["laff"] = laff
			(row["meter"] as LaffMeter).set_hp(laff.x, laff.y, true)
		var kind := "star" if peer == leader else ""
		if bool(card.get("held", false)):
			kind = "battle" if pull.is_empty() else "ready"
		(row["badge"] as Control).call("show_kind", kind)
	_leave.text = "Disband" if mine else "Leave"
	_leave.disabled = _confirm >= 0.0 or _held() or (not pull.is_empty() and not bool(pull.get("done", false)))
	_prev.visible = mine and _confirm < 0.0 and pull.is_empty() and (BoardingParty.zone_info(String(group.get("zone", ""))).get("names", []) as Array).size() > 1
	_next.visible = _prev.visible
	_go.visible = mine
	_go.disabled = not pull.is_empty()
	var words := "Cancel" if _confirm >= 0.0 else "GO!"
	if _go.text != words:
		_go.text = words
		_paint(_go, _RED if _confirm >= 0.0 else _GREEN, _laid.y / 720.0)
	_dest.text = BoardingParty.dest_name(group)
	var moded := String(BoardingParty.zone_info(String(group.get("zone", ""))).get("kind", "")) == BoardingParty.MINI_BOSS
	if moded != _moded:
		_moded = moded
		_laid = Vector2.ZERO
	_mode.visible = _moded
	# Everyone else can read it, but only the leader can press it.
	_mode.mouse_filter = Control.MOUSE_FILTER_STOP if mine and _confirm < 0.0 and pull.is_empty() else Control.MOUSE_FILTER_IGNORE
	var called := "Mode: Hard" if bool(group.get("hard", false)) else "Mode: Standard"
	if _mode.text != called:
		_mode.text = called
		_laid = Vector2.ZERO
	_level = _RANK.rank(String(group.get("zone", "")), int(group.get("dest", 0)))
	_gears.visible = _level > 0
	_hard.visible = _level > 0
	_hard.text = _RANK.word(_level)
	if _level > 0:
		_gears.texture = _RANK.gears(_level)


func _build_rows(group: Dictionary, room: int) -> void:
	for child in _names.get_children():
		_names.remove_child(child)
		child.queue_free()
	_rows.clear()
	_spots.clear()
	for id in _members(group):
		var peer := int(id)
		var card := ToonNet.latest("toon:%d" % peer)
		var worn: Variant = card.get("style", {})
		var style: ToonStyle = ToonStyle.from_dict(worn) if worn is Dictionary and not (worn as Dictionary).is_empty() else null
		var button := _toon_button("", _open_card.bind(peer))
		_names.add_child(button)
		var called := _label(button)
		called.text = _toon_name(peer)
		called.clip_text = true
		called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var meter := LaffMeter.new()
		button.add_child(meter)
		meter.setup(style)
		var badge := _BADGE.new() as Control
		button.add_child(badge)
		var fur := style.painted_color("head") if style != null else _YELLOW
		_rows.append({"peer": peer, "button": button, "name": called, "meter": meter, "badge": badge, "fur": fur, "laff": Vector2i(-1, -1)})
	for index in maxi(room - _rows.size(), 0):
		_spots.append(_plate(_names))
	_laid = Vector2.ZERO


## A name opens that Toon's panel, the same as clicking the Toon.
func _open_card(peer: int) -> void:
	var toon := _toon()
	if toon == null or peer == ToonNet.peer_id():
		return
	var remotes: Variant = toon.get("_remotes")
	if not (remotes is Object) or not is_instance_valid(remotes):
		return
	var puppets: Variant = (remotes as Object).get("_puppets")
	if not (puppets is Dictionary):
		return
	var puppet: Dictionary = (puppets as Dictionary).get(peer, {})
	var actor: Variant = puppet.get("actor")
	var panel := get_tree().current_scene.find_child("ToonAvatarPanel", true, false)
	if panel != null and is_instance_valid(actor) and actor is Node3D:
		panel.call("_on_toon", actor)


func _invites(group: Dictionary, me: int) -> void:
	if group.is_empty():
		_quit_open = false
		_invite_leader = -1
		_asking = -1
		if _dialog.visible:
			_close_dialog()
		return
	var invites: Array = group.get("invites", [])
	var asked: Dictionary = group.get("asked", {})
	if invites.has(me) and not _quit_open:
		var leader := int(group.get("leader", -1))
		if _invite_leader != leader:
			_invite_leader = leader
			_asking = -1
			_ask("%s would like you to join their Boarding Group." % _toon_name(int(asked.get(str(me), leader))), ["OK", "No"], [_accept_invite, _reject_invite])
		return
	var mine := -1
	for key in asked.keys():
		if int(asked[key]) == me:
			mine = int(key)
			break
	if mine >= 0 and not _quit_open:
		if _asking != mine:
			_asking = mine
			_invite_leader = -1
			_ask("Inviting %s to your Boarding Group." % _toon_name(mine), ["Cancel"], [_cancel_invite])
		return
	if not _quit_open and (_invite_leader >= 0 or _asking >= 0):
		_invite_leader = -1
		_asking = -1
		_close_dialog()


func _tick_go(delta: float, group: Dictionary) -> void:
	if _confirm >= 0.0:
		_confirm = maxf(_confirm - delta, 0.0)
		_count("Confirming...\n%d" % ceili(_confirm), ceili(_confirm))
		if _confirm <= 0.0:
			_confirm = -1.0
			_send_go(group)
		return
	if not _counting(group) or not _members(group).has(ToonNet.peer_id()):
		_clock.visible = false
		_ticked = -1
		return
	var left := ceili(float(_pull(group).get("at", 0.0)) - ToonNet.now())
	_count("Going to\n%s in %d" % [BoardingParty.dest_name(group), left], left)


## The leader is asked first when the place is made for more laff than somebody has.
func _send_go(group: Dictionary) -> void:
	var toon := get_tree().current_scene.get_node_or_null("PlaygroundToon") if get_tree().current_scene != null else null
	if toon != null and not bool(await toon.call("confirm_place", "the %s" % BoardingParty.dest_name(group).trim_prefix("the ").trim_prefix("The "), int(group.get("dest", 0)))):
		return
	BoardingParty.request("go", {})


func _count(text: String, second: int) -> void:
	_clock.visible = true
	_clock.text = text
	if second != _ticked and second > 0:
		_ticked = second
		ToonGui.play_sfx(self, _TICK)


func _read_notes() -> void:
	for item in BoardingParty.snapshot().get("notes", []):
		if not (item is Dictionary):
			continue
		var note: Dictionary = item
		var id := int(note.get("id", 0))
		if id <= _seen_note or int(note.get("to", -1)) != ToonNet.peer_id():
			continue
		_seen_note = maxi(_seen_note, id)
		var text := String(note.get("text", ""))
		if text == "":
			continue
		var toon := _toon()
		if toon != null and toon.has_method("show_notice"):
			toon.call("show_notice", text)


func _press_go() -> void:
	if _confirm >= 0.0:
		_confirm = -1.0
		_clock.visible = false
		return
	if _held() or not _pull(BoardingParty.my_group()).is_empty():
		return
	_confirm = 3.0


func _step_dest(step: int) -> void:
	var group := BoardingParty.my_group()
	var info := BoardingParty.zone_info(String(group.get("zone", "")))
	var count := (info.get("names", []) as Array).size()
	if count <= 0:
		return
	BoardingParty.request("dest", {"index": posmod(int(group.get("dest", 0)) + step, count)})


func _ask_leave() -> void:
	_quit_open = true
	_ask("Are you sure you want to quit this Boarding Group?", ["Yes", "No"], [_do_leave, _keep_group])


func _do_leave() -> void:
	_keep_group()
	BoardingParty.request("leave", {})


## An invite that was waiting under the question is asked again.
func _keep_group() -> void:
	_quit_open = false
	_invite_leader = -1
	_asking = -1
	_close_dialog()


func _accept_invite() -> void:
	var leader := _invite_leader
	_close_dialog()
	if not await BoardingParty.ready_to_group(true):
		BoardingParty.request("reject", {"leader": leader})
		return
	# The invite can be taken back while the question is up.
	if (BoardingParty.my_group().get("invites", []) as Array).has(ToonNet.peer_id()):
		BoardingParty.request("accept", {"leader": leader})


func _reject_invite() -> void:
	var leader := _invite_leader
	_close_dialog()
	BoardingParty.request("reject", {"leader": leader})


func _cancel_invite() -> void:
	var who := _asking
	_close_dialog()
	BoardingParty.request("cancel", {"who": who})


func _fold() -> void:
	_hidden = true


func _unfold() -> void:
	_hidden = false


func _ask(text: String, captions: Array, actions: Array) -> void:
	_close_dialog()
	_dialog.visible = true
	_dialog_text.text = text
	for index in captions.size():
		var caption := String(captions[index])
		var no := caption == "No" or caption == "Cancel"
		var button := TextureButton.new()
		button.texture_normal = _NO_UP if no else _OK_UP
		button.texture_pressed = _NO_DOWN if no else _OK_DOWN
		button.texture_hover = _NO_HOVER if no else _OK_HOVER
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(actions[index] as Callable)
		ToonGui.button_sounds(button)
		_dialog.add_child(button)
		_dialog_buttons.append(button)
		var word := _label(_dialog)
		word.text = caption
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_dialog_words.append(word)
	_laid = Vector2.ZERO


func _close_dialog() -> void:
	_dialog.visible = false
	for button in _dialog_buttons:
		if is_instance_valid(button):
			button.queue_free()
	for word in _dialog_words:
		if is_instance_valid(word):
			word.queue_free()
	_dialog_buttons.clear()
	_dialog_words.clear()


func _layout(view: Vector2) -> void:
	var spots := _rows.size() + _spots.size()
	var tall := 32.0 if spots <= 4 else 26.0
	var more := 27.0 if _level > 0 else (36.0 if _moded else 0.0)
	var high := _HEAD + float(spots) * tall + _FOOT + more
	# Handheld Mode grows the list as far as the chat box and laff meter allow.
	var s := view.y / 720.0
	var k := s * clampf((_FLOOR - _TOP) / high, 0.6, _laid_size)
	_panel.size = Vector2(_WIDE, high) * k
	_panel.position = _UI_SETTINGS.moved("group", Vector2(12.0 * s, _TOP * s), _panel.size, view)
	_place_in(_back, 0.0, 0.0, _WIDE, high, k)
	_back.add_theme_stylebox_override("panel", _box(_PAPER, _BLUE, 20.0 * k, 5.0 * k, 5.0 * k))
	_place_in(_banner, 14.0, -15.0, _WIDE - 28.0, 34.0, k)
	_banner.add_theme_stylebox_override("panel", _box(_RED, _RED.darkened(0.35), 17.0 * k, 3.0 * k, 2.0 * k))
	ToonGui.style_sign(_title, _YELLOW, int(19.0 * k), Color(0.35, 0.08, 0.0), maxi(int(4.0 * k), 2))
	_place_in(_title, 14.0, -15.0, _WIDE - 28.0, 32.0, k)
	_place_in(_names, 12.0, _HEAD, _WIDE - 24.0, float(spots) * tall, k)
	for index in _rows.size():
		_lay_row(_rows[index], float(index) * tall, tall, k)
	for index in _spots.size():
		_place_in(_spots[index], 0.0, float(_rows.size() + index) * tall, _WIDE - 24.0, tall - 4.0, k)
		_spots[index].add_theme_stylebox_override("panel", _box(Color(0.9, 0.84, 0.66, 0.45), Color(0.8, 0.72, 0.5, 0.6), 14.0 * k, 1.5 * k, 0.0))
	var foot := _HEAD + float(spots) * tall
	ToonGui.style_label(_going, _INK, int(14.0 * k), Color.TRANSPARENT, 0)
	_place_in(_going, 0.0, foot + 1.0, _WIDE, 18.0, k)
	_place_in(_sign, 42.0, foot + 20.0, _WIDE - 84.0, 30.0, k)
	_sign.add_theme_stylebox_override("panel", _box(Color.WHITE, _ORANGE, 10.0 * k, 2.5 * k, 0.0))
	ToonGui.style_label(_dest, Color(0.05, 0.3, 0.68), int(16.0 * k), Color.TRANSPARENT, 0)
	_place_in(_dest, 46.0, foot + 20.0, _WIDE - 92.0, 30.0, k)
	_place_in(_prev, 10.0, foot + 20.0, 28.0, 30.0, k)
	_place_in(_next, _WIDE - 38.0, foot + 20.0, 28.0, 30.0, k)
	_place_in(_gears, _WIDE * 0.5 - 88.0, foot + 53.0, 104.0, 22.0, k)
	if _level > 0:
		ToonGui.style_label(_hard, _RANK.COLORS[_level - 1], int(15.0 * k), Color.TRANSPARENT, 0)
	_place_in(_hard, _WIDE * 0.5 + 23.0, foot + 53.0, 72.0, 22.0, k)
	_place_in(_mode, 42.0, foot + 55.0, _WIDE - 84.0, 32.0, k)
	_paint(_mode, _RED if _mode.text == "Mode: Hard" else _BLUE, k)
	_place_in(_go, _WIDE * 0.5 + 3.0, foot + 60.0 + more, _WIDE * 0.5 - 15.0, 40.0, k)
	var alone := not _go.visible
	_place_in(_leave, 50.0 if alone else 12.0, foot + 60.0 + more, _WIDE - 100.0 if alone else _WIDE * 0.5 - 15.0, 40.0, k)
	_place_in(_hide, _WIDE - 5.0, high * 0.5 - 22.0, 24.0, 44.0, k)
	for button: Button in [_prev, _next, _hide]:
		_paint(button, _YELLOW, k)
	_paint(_go, _RED if _confirm >= 0.0 else _GREEN, k)
	_paint(_leave, _ORANGE, k)
	_go.add_theme_font_override("font", ToonGui.sign_font())
	_go.add_theme_font_size_override("font_size", int((24.0 if _confirm < 0.0 else 18.0) * k))
	_show.size = Vector2(178.0, 38.0) * k
	_show.position = _UI_SETTINGS.moved("group", Vector2(12.0 * s, (_TOP - 8.0) * s), _show.size, view)
	_paint(_show, _RED, k)
	_show.add_theme_color_override("font_color", _YELLOW)
	_start.size = Vector2(226.0, 40.0) * k
	_start.position = _UI_SETTINGS.moved("group", Vector2(12.0 * s, (_TOP - 8.0) * s), _start.size, view)
	_paint(_start, _GREEN, k)
	ToonGui.place(_dialog, view, 0.15, 0.35, 1.15 * _laid_size, 0.7 * _laid_size)
	var box := _dialog.size
	ToonGui.style_label(_dialog_text, Color.BLACK, int(box.y * 0.082), Color.TRANSPARENT, 0)
	_place_in(_dialog_text, box.x * 0.1, box.y * 0.1, box.x * 0.8, box.y * 0.44, 1.0)
	var count := _dialog_buttons.size()
	for index in count:
		var x := box.x * (0.5 + (float(index) - float(count - 1) * 0.5) * 0.36)
		var round_size := box.y * 0.17
		_place_in(_dialog_buttons[index], x - round_size * 0.5, box.y * 0.58, round_size, round_size, 1.0)
		_place_in(_dialog_words[index], x - box.x * 0.15, box.y * 0.76, box.x * 0.3, box.y * 0.1, 1.0)
		ToonGui.style_label(_dialog_words[index], Color.BLACK, int(box.y * 0.075), Color.TRANSPARENT, 0)
	ToonGui.place(_clock, view, 0.0, 0.42, 1.4, 0.34)
	ToonGui.style_title(_clock, _YELLOW, int(view.y * 0.055))


func _lay_row(row: Dictionary, y: float, tall: float, k: float) -> void:
	var button := row["button"] as Button
	var wide := _WIDE - 24.0
	var high := tall - 4.0
	_place_in(button, 0.0, y, wide, high, k)
	var fur: Color = row["fur"]
	for state: String in ["normal", "hover", "pressed"]:
		var fill := fur.lerp(Color.WHITE, 0.62 if state == "normal" else 0.4)
		button.add_theme_stylebox_override(state, _box(fill, fur.darkened(0.25), 14.0 * k, 2.0 * k, 0.0))
	(row["meter"] as LaffMeter).place(Vector2(18.0, high * 0.5) * k, (high - 1.0) * k)
	var called := row["name"] as Label
	ToonGui.style_label(called, _INK, int((16.0 if tall > 30.0 else 14.0) * k), Color.TRANSPARENT, 0)
	_place_in(called, 38.0, 0.0, wide - 70.0, high, k)
	_place_in(row["badge"] as Control, wide - 28.0, (high - 22.0) * 0.5, 22.0, 22.0, k)


func _box(fill: Color, rim: Color, radius: float, border: float, drop: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = rim
	box.set_corner_radius_all(maxi(int(radius), 1))
	box.set_border_width_all(maxi(int(border), 1))
	box.corner_detail = 10
	if drop > 0.0:
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
		box.shadow_size = maxi(int(drop), 1)
		box.shadow_offset = Vector2(0.0, drop * 0.6)
	return box


## A fat, rounded button with a darker lip along the bottom.
func _paint(button: Button, color: Color, k: float) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var fill := color
		if state == "hover":
			fill = color.lightened(0.25)
		elif state == "pressed":
			fill = color.darkened(0.15)
		elif state == "disabled":
			fill = color.lerp(Color(0.75, 0.73, 0.68), 0.75)
		var box := _box(fill, fill.darkened(0.35), minf(button.size.x, button.size.y) * 0.5, 2.0 * k, 0.0)
		box.border_width_bottom = maxi(int((2.0 if state == "pressed" else 5.0) * k), 1)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_font_override("font", ToonGui.font())
	button.add_theme_font_size_override("font_size", int(17.0 * k))
	button.add_theme_constant_override("outline_size", maxi(int(5.0 * k), 2))
	button.add_theme_color_override("font_outline_color", color.darkened(0.6))
	for word: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(word, Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(1.0, 1.0, 1.0, 0.6))


func _plate(parent: Node) -> Panel:
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(plate)
	return plate


func _label(parent: Node) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _toon_button(text: String, action: Callable, arrow: String = "") -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	ToonGui.button_sounds(button)
	if arrow != "":
		var mark := _BADGE.new() as Control
		mark.set_anchors_preset(Control.PRESET_FULL_RECT)
		button.add_child(mark)
		mark.call("show_kind", arrow)
	return button


func _place_in(control: Control, x: float, y: float, width: float, height: float, k: float) -> void:
	if control == null:
		return
	control.position = Vector2(x, y) * k
	control.size = Vector2(width, height) * k
	ToonGui.settle(control, Vector2(width, height) * k)


func _pull(group: Dictionary) -> Dictionary:
	var found: Variant = group.get("pull", {})
	if found is Dictionary:
		return found
	return {}


func _members(group: Dictionary) -> Array:
	var found: Variant = group.get("members", [])
	if found is Array:
		return found
	return []


func _toon_name(peer: int) -> String:
	var called := String(ToonNet.latest("toon:%d" % peer).get("name", "")).strip_edges()
	if called == "":
		return "A Toon"
	return called
