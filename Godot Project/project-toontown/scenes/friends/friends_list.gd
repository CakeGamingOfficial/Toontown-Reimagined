class_name FriendsList
extends Control

## The friends list, the card of a friend, and every question about making friends. F7 is
## OTPGlobals.FriendsListHotkey. The round button sits in the corner until it is clicked.

const _UI_SETTINGS := preload("res://scenes/shticker/ui_settings.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _ROW := preload("res://scenes/friends/friend_row.gd")
const _CARD := preload("res://scenes/friends/friend_card.gd")
const _ASK := preload("res://scenes/friends/friend_ask.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _GUILD_PAGE := preload("res://scenes/guilds/guild_page.gd")
const _HALL := preload("res://scenes/guilds/guild_hall.gd")
const _GUILD_TAB := 3
const _MEMORY := preload("res://scenes/friends/friend_memory.gd")

## The pages of FriendsBook behind each tab, and what an empty one says.
const _PAGES: Array[int] = [1, 2, 5]
const _TABS: PackedStringArray = ["Online", "All", "Ignored", "Guild"]
const _EMPTY: PackedStringArray = [
	"None of your friends\nare online right now.",
	"You have no friends yet.\nPress Add Friend, then\nclick on a Toon!",
	"You are not ignoring\nanyone.",
]
const _WIDE := 292.0
const _TALL := 446.0
const _LIST := Rect2(12.0, 70.0, 268.0, 296.0)
const _CORNER := 78.0
const _CODE_NOTE := "Give this code to one friend only. When they type it in, you will be True Friends!\n\nIt works once, and only for the next two days."

var _tab := 0
var _obscured := false
var _picking := false
var _cog_token := 0
var _refresh := 0.0
var _online_count := 0
var _picked: Dictionary = {}
var _listed := ""
var _laid := Vector3.ZERO
var _button: Button
var _panel: Control
var _close: Button
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _names: VBoxContainer
var _add: Button
var _codes: Button
var _card: _CARD
var _ask: _ASK
var _faces: _FACES
var _guild: _GUILD_PAGE
## The Toon clicked next is asked to join the guild, not to be a friend.
var _for_guild := false
## Another Toon's question is on the screen, waiting for an answer.
var _asking_me := false
## Where this was among the other panels, or -1 when it has not moved.
var _seat := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_faces = _FACES.new()
	add_child(_faces)
	_build_button()
	_build_list()
	_card = _CARD.new()
	_card.z_index = _LOOK.ABOVE
	add_child(_card)
	_card.acted.connect(_on_card)
	_ask = _ASK.new()
	_ask.clear_of = clear_spot
	add_child(_ask)
	get_viewport().size_changed.connect(_layout)
	_layout()
	var social := ToonSocial.live()
	if social == null:
		return
	social.invite_note.connect(_on_invite_note)
	social.invited.connect(_on_invited)
	social.secret_code.connect(_show_code)
	social.secret_note.connect(_tell)
	social.dropped_friend.connect(_on_dropped)
	social.called_for_help.connect(_on_help)
	social.guild_asked.connect(_on_guild)
	if not social.card_ready.is_connected(_MEMORY.keep):
		social.card_ready.connect(_MEMORY.keep)


func _process(delta: float) -> void:
	var host := _host()
	var filming := host != null and host.has_method("in_cutscene") and bool(host.call("in_cutscene"))
	_ask.wait(filming)
	var reading := _LOOK.reading(self)
	filming = filming or reading
	_step_forward(reading and _ask.open() and _ask.news)
	_ask.beside_book = _beside_book() if reading else Rect2()
	if filming:
		_put_away()
	_button.visible = not filming and not _obscured and not _panel.visible and not _card.visible
	Nametags.picking_friends = _picking
	if _picking:
		_bind_friend_clicks()
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = 0.5
		_GUILD.look()
		_look_around()
	if _laid != _measure():
		_layout()


## The open book takes every click, also under something drawn on top of it. The last one
## in the row gets a click first, so this moves there while a question is over the book.
func _step_forward(on: bool) -> void:
	if on == (_seat >= 0):
		return
	if on:
		_seat = get_index()
		get_parent().move_child(self, -1)
	else:
		get_parent().move_child(self, _seat)
		_seat = -1


## SuitAvatarPanel and ToonAvatarPanel hide bFriendsList while a card is open.
func obscure_button(the_hidden: bool) -> void:
	_obscured = the_hidden
	if the_hidden:
		_put_away()


func _put_away() -> void:
	_hide_list()
	_hide_card()
	if _ask.open() and not _ask.news:
		_hide_dialog()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _KEYS.typing():
		return
	if (key.keycode == KEY_F7 or key.physical_keycode == KEY_F7) and _KEYS.spare(KEY_F7):
		if _ask.open():
			return
		if _panel.visible:
			_hide_list()
		elif not _card.visible:
			_open_list()
		get_viewport().set_input_as_handled()
	elif (key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE) and _ask.open():
		if _ask.news:
			_ask.back_out()
		else:
			_hide_dialog()
		get_viewport().set_input_as_handled()


func _build_button() -> void:
	_button = Button.new()
	_button.focus_mode = Control.FOCUS_NONE
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_button.pressed.connect(_open_list)
	_button.draw.connect(_draw_button)
	ToonGui.button_sounds(_button)
	add_child(_button)


## A gold medal with two friends on it, and how many are online.
func _draw_button() -> void:
	var r := _button.size.x * 0.46
	var hub := _button.size * 0.5
	var hot := _button.is_hovered()
	_LOOK.ART.medal(_button, hub, r, _LOOK.GREEN)
	_button.draw_circle(hub, r * 0.73, _LOOK.GREEN.lightened(0.3 if hot else 0.1), true, -1.0, true)
	_LOOK.icon(_button, "pair", hub + Vector2(0.0, r * 0.04), r * 0.62)
	if _online_count > 0:
		var spot := hub + Vector2(0.68, -0.66) * r
		_button.draw_circle(spot, r * 0.36, _LOOK.ART.INK, true, -1.0, true)
		_button.draw_circle(spot, r * 0.3, _LOOK.RED, true, -1.0, true)
		_LOOK.ART.write(_button, str(_online_count), spot, int(r * 0.42), r * 0.5, Color.WHITE)
	if hot:
		_LOOK.ART.write(_button, "Friends", Vector2(hub.x, _button.size.y - r * 0.08), int(r * 0.5), _button.size.x * 1.2, Color.WHITE, _LOOK.ART.INK, int(r * 0.17))


func _build_list() -> void:
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	_panel.z_index = _LOOK.ABOVE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_close = _BUTTON.make(_panel, "no", "", _LOOK.RED, _hide_list, "Close")
	var tints: Array[Color] = [_LOOK.GREEN, _LOOK.BLUE, _LOOK.RED, _LOOK.PURPLE]
	for index: int in _TABS.size():
		_tabs.append(_BUTTON.make(_panel, "", _TABS[index], tints[index], _turn_to.bind(index)))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	_names = VBoxContainer.new()
	_names.add_theme_constant_override("separation", 0)
	_scroll.add_child(_names)
	_add = _BUTTON.make(_panel, "friend", "Add Friend", _LOOK.GREEN, _ask_new_friend)
	_codes = _BUTTON.make(_panel, "heart", "True Friends", _LOOK.PINK, _open_secrets)
	_guild = _GUILD_PAGE.new()
	_guild.faces = _faces
	_panel.add_child(_guild)
	_guild.acted.connect(_on_guild_page)


func show_for_quest() -> void:
	_open_list()


func hide_for_quest() -> void:
	_hide_card()
	_hide_list()


func _open_list() -> void:
	_hide_card()
	if _ask.open():
		_hide_dialog()
	_panel.visible = true
	_look_around()
	if _tab == 0 and _online_count == 0 and FriendsBook.count() > 0:
		_tab = 1
	_fill_names()
	_layout()


func _hide_list() -> void:
	_panel.visible = false


func _turn_to(tab: int) -> void:
	_tab = tab
	_scroll.scroll_vertical = 0
	_fill_names()
	_layout()


## Friends come and go, so the numbers and the names are looked at twice a second.
func _look_around() -> void:
	_MEMORY.look()
	var here := FriendsBook.page(1).size()
	if here != _online_count:
		_online_count = here
		_button.queue_redraw()
	if _panel.visible:
		_fill_names()
	if _card.visible:
		_fill_card()


func _fill_names() -> void:
	var guild := _tab == _GUILD_TAB
	_guild.visible = guild
	for part: Control in [_scroll, _add, _codes]:
		part.visible = not guild
	if guild:
		_guild.refresh()
		_fill_tabs()
		return
	var rows: Array = FriendsBook.page(_PAGES[_tab])
	if _tab == 1:
		rows = rows.filter(FriendsBook.is_online) + rows.filter(func(friend: Dictionary) -> bool: return not FriendsBook.is_online(friend))
	var listed := str(_tab)
	for friend: Dictionary in rows:
		listed += "|%s:%s:%s" % [friend.get("id", ""), FriendsBook.shown_name(friend), FriendsBook.is_true_friend(friend)]
	if listed != _listed:
		_listed = listed
		for child: Node in _names.get_children():
			_names.remove_child(child)
			child.queue_free()
		for friend: Dictionary in rows:
			var row := _ROW.new()
			_names.add_child(row)
			row.setup(friend, _quick.bind(friend, "whisper"), _quick.bind(friend, "goto"))
			row.pressed.connect(_show_card.bind(friend))
			row.fit(_LIST.size.x - 14.0, _laid.z)
	for child: Node in _names.get_children():
		var row := child as _ROW
		var here := FriendsBook.is_online(row.record)
		var av := _friend_avatar(row.record)
		var where := ToonSocial.lookup(FriendsBook.avatar_of(row.record)) if here else {}
		if here:
			FriendsBook.note_look(av, where)
		var spot := _LOOK.place_of(where) if here else ("Ignored" if bool(row.record.get("ignored", false)) else "Offline")
		if String(row.record.get("id", "")).begins_with("cog:"):
			spot = "Cog"
		var dozing := here and bool(where.get("away", false))
		if dozing:
			spot = "Away - %s" % spot
		row.update(here, spot, _faces.face(av, _look_of(row.record), _worn_by(row.record)), dozing)
	_fill_tabs()


func _fill_tabs() -> void:
	for index: int in _TABS.size():
		var tab := _tabs[index]
		var many := 0 if index == _GUILD_TAB else FriendsBook.page(_PAGES[index]).size()
		tab.set("faded", index != _tab)
		tab.set("words", "%s %d" % [_TABS[index], many] if many > 0 else _TABS[index])
		if index == _GUILD_TAB and _GUILD.beans_waiting() > 0:
			tab.set("words", "Guild !")
		tab.queue_redraw()
	_panel.queue_redraw()


func _quick(friend: Dictionary, what: String) -> void:
	_picked = friend
	_on_card(what)


func _show_card(friend: Dictionary) -> void:
	var panel := _toon_panel()
	if panel != null:
		panel.call("close")
	_picked = friend
	_hide_list()
	var look := _look_of(friend)
	_card.show_toon(FriendsBook.shown_name(friend), ToonStyle.from_dict(look) if not look.is_empty() else null, _worn_by(friend), FriendsBook.is_true_friend(friend))
	_fill_card()


func _fill_card() -> void:
	var here := FriendsBook.is_online(_picked)
	var av := FriendsBook.avatar_of(_picked)
	var where := ToonSocial.lookup(av)
	var laff := Vector2i(int(where.get("hp", 0)), int(where.get("max_hp", 0))) if here else _MEMORY.laff(av)
	_card.set_facts(here, _LOOK.place_of(where) if here else _MEMORY.seen(av), laff, String(where.get("guild", _GUILD.called() if _GUILD.has(av) else "")), here and bool(where.get("away", false)))
	if bool(_picked.get("guild", false)):
		_card.set_choices(_guild_choices(av, here))
		return
	if bool(_picked.get("ignored", false)):
		_card.set_choices([{"id": "stop", "kind": "ignore", "words": "Stop Ignoring", "tint": _LOOK.RED, "wide": true}])
		return
	var choices: Array[Dictionary] = []
	if av > 0:
		choices.append({"id": "goto", "kind": "goto", "words": "Go To", "tint": _LOOK.ORANGE, "off": not here})
	if av > 0 or FriendsBook.local_id(_picked) > 0:
		choices.append({"id": "whisper", "kind": "whisper", "words": "Whisper", "tint": _LOOK.GREEN, "off": av > 0 and not here})
	if av > 0:
		choices.append({"id": "details", "kind": "details", "words": "Details", "tint": _LOOK.BLUE, "off": not here and not _MEMORY.has(av)})
		if not FriendsBook.is_true_friend(_picked):
			choices.append({"id": "true", "kind": "heart", "words": "True Friends", "tint": _LOOK.PINK})
	if av > 0 and _GUILD.my_rank() >= _HALL.OFFICER and here and String(where.get("guild", "")) == "":
		choices.append({"id": "guild", "kind": "guild", "words": "Invite to Guild", "tint": _LOOK.PURPLE, "wide": true})
	choices.append({"id": "remove", "kind": "remove", "words": "Remove Friend", "tint": _LOOK.RED, "wide": choices.size() % 2 == 0})
	_card.set_choices(choices)


func _on_card(what: String) -> void:
	match what:
		"close":
			_hide_card()
		"goto":
			_ask_goto()
		"whisper":
			_ask_whisper()
		"details":
			var panel := _toon_panel()
			if panel != null:
				panel.call("open_details", FriendsBook.avatar_of(_picked), FriendsBook.shown_name(_picked))
		"true":
			_open_secrets()
		"remove":
			ask_remove(_picked)
		"guild":
			_GUILD.send("invite", {"av": FriendsBook.avatar_of(_picked)})
		"befriend":
			ToonSocial.live().invite(FriendsBook.avatar_of(_picked))
		"lead", "up", "down", "kick":
			_ask_rank(what)
		"stop":
			FriendsBook.ignore_for_session(FriendsBook.avatar_of(_picked), false)
			_tell("You are no longer ignoring %s." % FriendsBook.shown_name(_picked))
			_hide_card()


func _hide_card() -> void:
	if not _card.visible:
		return
	_card.put_away()
	_picked = {}
	var panel := _toon_panel()
	if panel != null:
		panel.call("close_details")


func _toon_panel() -> Node:
	return get_parent().get_node_or_null("ToonAvatarPanel") if get_parent() != null else null


## How a friend looks now, or how they looked when they were last seen.
func _look_of(friend: Dictionary) -> Dictionary:
	var avatar := _friend_avatar(friend)
	var now: Variant = ToonSocial.lookup(avatar).get("style", {})
	if now is Dictionary and not (now as Dictionary).is_empty():
		return now
	for index: int in ToonRoster.SLOT_COUNT:
		var style := ToonRoster.get_slot(index)
		if style != null and avatar > 0 and style.av_id == avatar:
			return style.to_dict()
	var kept: Variant = friend.get("style", {})
	return kept if kept is Dictionary else {}


func _worn_by(friend: Dictionary) -> Dictionary:
	var where := ToonSocial.lookup(_friend_avatar(friend))
	var worn: Variant = friend.get("worn", {}) if where.is_empty() else where.get("accessories", {})
	return worn if worn is Dictionary else {}


func _friend_avatar(friend: Dictionary) -> int:
	var avatar := FriendsBook.avatar_of(friend)
	if avatar > 0:
		return avatar
	return FriendsBook.local_id(friend)


func _host() -> Node:
	var layer := get_parent()
	if layer == null:
		return null
	return layer.get_parent()


func showing() -> bool:
	return _panel.visible or _card.visible


func screen_rect() -> Rect2:
	return _button.get_global_rect() if _button.is_visible_in_tree() else Rect2()


func _measure() -> Vector3:
	var view := get_viewport().get_visible_rect().size
	return Vector3(view.x, view.y, _LOOK.step(view, _TALL + 40.0))


func _layout() -> void:
	_laid = _measure()
	var view := Vector2(_laid.x, _laid.y)
	if view.y < 2.0:
		return
	var k := _laid.z
	_button.size = Vector2.ONE * _CORNER * k
	_button.position = _UI_SETTINGS.moved("friends", Vector2(view.x - (_CORNER + 10.0) * k, 8.0 * k), _button.size, view)
	_button.queue_redraw()
	_panel.size = Vector2(_WIDE, _TALL) * k
	_panel.position = Vector2(view.x - _panel.size.x - 14.0 * k, 26.0 * k)
	_close.call("seat", _WIDE - 27.0, -16.0, 34.0, 34.0, k)
	for index: int in _tabs.size():
		_tabs[index].call("seat", 12.0 + index * 67.5, 31.0, 65.5, 34.0, k)
		_tabs[index].set("letters", 15.0)
	_scroll.position = _LIST.position * k
	_scroll.size = _LIST.size * k
	_dress_bar(_scroll.get_v_scroll_bar(), k)
	for child: Node in _names.get_children():
		(child as _ROW).fit(_LIST.size.x - 14.0, k)
	_add.call("seat", 12.0, 396.0, 131.0, 39.0, k)
	_codes.call("seat", 149.0, 396.0, 131.0, 39.0, k)
	_guild.size = _panel.size
	_guild.seat(k)
	_dress_bar(_guild.bar(), k)
	_panel.queue_redraw()


func _dress_bar(bar: VScrollBar, k: float) -> void:
	bar.custom_minimum_size = Vector2(10.0 * k, 0.0)
	for part: String in ["scroll", "grabber", "grabber_highlight", "grabber_pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(_LOOK.BLUE, 0.18) if part == "scroll" else (_LOOK.BLUE if part == "grabber" else _LOOK.BLUE.lightened(0.25))
		box.set_corner_radius_all(int(5.0 * k))
		box.content_margin_left = 5.0 * k
		box.content_margin_right = 5.0 * k
		bar.add_theme_stylebox_override(part, box)


func _draw_panel() -> void:
	var k := _laid.z
	_LOOK.ART.card(_panel, Rect2(Vector2.ZERO, _panel.size), 22.0 * k, _LOOK.BLUE, 5.0 * k)
	_LOOK.banner(_panel, "Friends", Rect2(10.0 * k, -16.0 * k, _panel.size.x - 42.0 * k, 38.0 * k), _LOOK.RED, k)
	if _tab == _GUILD_TAB:
		return
	if _names.get_child_count() == 0:
		var middle := _LIST.get_center() * k
		_LOOK.icon(_panel, "ignore" if _tab == 2 else "pair", middle - Vector2(0.0, 58.0 * k), 34.0 * k, Color(_LOOK.BLUE, 0.35) if _tab == 2 else _LOOK.BLUE.lerp(Color.WHITE, 0.55))
		var lines := _EMPTY[_tab].split("\n")
		for index: int in lines.size():
			_LOOK.ART.write(_panel, lines[index], middle + Vector2(0.0, (index * 21.0 + 2.0) * k), int(16.0 * k), _LIST.size.x * k, Color(_LOOK.INK, 0.8))
	_LOOK.ART.write(_panel, "%d of %d friends" % [FriendsBook.count(), FriendsBook.MAX_FRIENDS], Vector2(_panel.size.x * 0.5, 381.0 * k), int(14.0 * k), _panel.size.x, Color(_LOOK.INK, 0.75))


func picking() -> bool:
	return _picking


## FriendInviter. A cog is asked the same way as a toon, then almost always says no.
func offer_cog(cog_name: String) -> void:
	var friend_name := cog_name.strip_edges()
	if friend_name == "":
		return
	_picking = false
	_cog_token += 1
	var token := _cog_token
	var friend_id := FriendsBook.cog_id(friend_name)
	if FriendsBook.has_id(friend_id):
		_show_notice(
			"%s is already your toon friend." % friend_name,
			["Stop being friends", "Cancel"],
			[func() -> void:
				FriendsBook.remove_friend(friend_id)
				_hide_dialog(),
			_hide_dialog]
		)
		return
	if FriendsBook.count() >= FriendsBook.MAX_FRIENDS:
		_show_notice(
			"You have too many toon friends on your list to add another one now. You will have to remove some toon friends if you want to make friends with %s." % friend_name,
			["Cancel"],
			[_hide_dialog]
		)
		return
	_show_notice(
		"Asking %s to be your friend." % friend_name,
		["Cancel"],
		[_hide_dialog]
	)
	await get_tree().create_timer(2.0).timeout
	if token != _cog_token or not is_inside_tree():
		return
	# The original cog always refuses. One try in a hundred is the exception.
	if randi_range(1, 100) == 1 and FriendsBook.add_cog(friend_name):
		_show_notice(
			"You are now friends with %s!" % friend_name,
			["OK"],
			[_hide_dialog]
		)
	else:
		_show_notice(
			"%s said no, thank you." % friend_name,
			["OK"],
			[_hide_dialog]
		)


func _ask_new_friend() -> void:
	_for_guild = false
	_picking = true
	_hide_list()
	_hide_card()
	_show_notice("Click on the Toon you would like to make friends with.", ["Cancel"], [_hide_dialog], {"small": true, "aside": true, "title": "Add Friend"})


func ask_remove(friend: Dictionary) -> void:
	_show_notice(
		"Are you sure you want to stop being friends with %s?" % FriendsBook.shown_name(friend),
		["Yes", "No"],
		[func() -> void:
			var av := FriendsBook.avatar_of(friend)
			var social := ToonSocial.live()
			if av > 0 and social != null:
				social.unfriend(av)
			FriendsBook.remove_friend(String(friend.get("id", "")))
			_hide_dialog()
			_hide_card()
			_open_list(),
		_hide_dialog]
	)


func _ask_goto() -> void:
	var av := FriendsBook.avatar_of(_picked)
	var friend_name := FriendsBook.shown_name(_picked)
	if av <= 0 or not FriendsBook.is_online(_picked):
		_tell("This only works if %s is online" % friend_name)
		return
	var why: String = preload("res://scenes/friends/go_to.gd").friend(av, friend_name, _host())
	if why != "":
		_tell(why)
		return
	_hide_list()
	_hide_card()


func _ask_whisper() -> void:
	var chat := _speed_chat()
	if chat == null or not chat.ready_to_type():
		_tell("SpeedChat+ is where you whisper to other Toons.\nYou can try that later.")
		return
	var friend_name := FriendsBook.shown_name(_picked)
	var local := FriendsBook.local_id(_picked)
	var av := FriendsBook.avatar_of(_picked)
	if (av <= 0 and local <= 0) or (av > 0 and not FriendsBook.is_online(_picked)):
		_tell("This only works if %s is online" % friend_name)
		return
	_hide_list()
	_hide_card()
	chat.whisper_to(friend_name, local, av)


func _speed_chat() -> SpeedChat:
	var hud := get_parent()
	if hud == null:
		return null
	return hud.get_node_or_null("SpeedChat") as SpeedChat


func _open_secrets() -> void:
	_show_notice(
		"True Friends can type anything to each other. Only use this with someone you know in the real world!\n\nGet a code and tell it to your friend, or type in the code they gave you.",
		["Get a Code", "Enter Code", "Cancel"],
		[_give_secret, func() -> void: _submit_secret(_ask.typed.text), _hide_dialog],
		{"type": "True Friend Code", "title": "True Friends"}
	)


func _give_secret() -> void:
	var social := ToonSocial.live() if ToonNet.networked() else null
	if social != null:
		_show_notice("Getting True Friend Code. . .", [], [], {"title": "True Friends"})
		social.request_secret()
		return
	var code := FriendsBook.make_secret()
	if code == "":
		_tell("Sorry, you can't have any more True Friend Codes today.  You've already had more than your fair share!\n\nTry again tomorrow.")
		return
	_show_code(code)


func _show_code(code: String) -> void:
	_show_notice(_CODE_NOTE, ["Copy Code", "OK"], [func() -> void: DisplayServer.clipboard_set(code), _hide_dialog], {"code": code, "title": "True Friends"})


func _submit_secret(typed: String) -> void:
	var social := ToonSocial.live() if ToonNet.networked() else null
	if social != null:
		_show_notice("Trying True Friend Code. . .", [], [], {"title": "True Friends"})
		social.submit_secret(typed)
		return
	_tell(FriendsBook.redeem(typed))


func _bind_friend_clicks() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("nametag_boards"):
		var board := node as Nametags
		if board != null and not board.friend_clicked.is_connected(_offer_toon):
			board.friend_clicked.connect(_offer_toon)


func invite_toon(actor: Node3D) -> void:
	_for_guild = false
	_picking = true
	_offer_toon(actor)


func open_true_friends() -> void:
	_open_secrets()


## From a box at the side of the screen.
func open_friend(av: int) -> void:
	for friend: Dictionary in FriendsBook.page(2):
		if FriendsBook.avatar_of(friend) == av:
			_show_card(friend)
			return


func close_card() -> void:
	_hide_card()


func _offer_toon(actor: Node3D) -> void:
	if not _picking or actor == null:
		return
	_picking = false
	Nametags.picking_friends = false
	var friend_name := ToonActor.name_of(actor)
	var av := int(actor.get_meta("av", 0))
	if _for_guild:
		_for_guild = false
		if av > 0 and av != ToonRoster.avatar_id():
			_GUILD.send("invite", {"av": av})
			_guild_notice("Seeing if %s is available." % friend_name, ["Cancel"], [_hide_dialog], {"title": "Guild"})
		else:
			_hide_dialog()
		return
	if av <= 0:
		_show_notice("%s is busy right now; try again later." % friend_name, ["OK"], [_hide_dialog])
		return
	if av == ToonRoster.avatar_id():
		_show_notice("You are already 'friends' with yourself!", ["OK"], [_hide_dialog])
		return
	var friend_id := "av:%d" % av
	if FriendsBook.has_id(friend_id):
		_show_notice("%s is already your friend." % friend_name, ["OK"], [_hide_dialog])
		return
	if FriendsBook.count() >= FriendsBook.MAX_FRIENDS:
		_show_notice(
			"You have too many toon friends on your list to add another one now. You will have to remove some toon friends if you want to make friends with %s." % friend_name,
			["Cancel"],
			[_hide_dialog]
		)
		return
	var social := ToonSocial.live()
	if social == null or not ToonNet.networked():
		_show_notice("Cannot make friends now.", ["OK"], [_hide_dialog])
		return
	social.invite(av)
	_show_notice("Seeing if %s is available." % friend_name, ["Cancel"], [_hide_dialog], {"small": true})


func _on_invite_note(text: String) -> void:
	if text == "":
		return
	var caption := "Cancel" if text.begins_with("Asking") else "OK"
	_note(text, caption, "Friends")


## A note must not take the place of a question someone is waiting on.
func _note(text: String, caption: String, title: String) -> void:
	if _asking_me:
		preload("res://scenes/chat/game_notice.gd").tell(get_parent() as CanvasLayer, text)
	else:
		_news(text, [caption], [_hide_dialog], {"title": title})


func _on_invited(from_av: int, from_name: String, context: int) -> void:
	# One question at a time. The first Toon still needs an answer.
	if _asking_me:
		var live := ToonSocial.live()
		if live != null:
			live.answer(context, false, "busy")
		return
	if FriendsBook.count() >= FriendsBook.MAX_FRIENDS:
		var social := ToonSocial.live()
		if social != null:
			social.answer(context, false, "full")
		_news(
			"%s would like to be your friend, but you already have too many friends on your list!" % from_name,
			["OK"],
			[_hide_dialog]
		)
		return
	_news(
		"Would you like to make friends with %s?" % from_name,
		["Yes", "No"],
		[func() -> void:
			var social := ToonSocial.live()
			if social != null:
				social.answer(context, true, "")
			_hide_dialog(),
		func() -> void:
			var social := ToonSocial.live()
			if social != null:
				social.answer(context, false, "no")
			_hide_dialog()],
		{"face": _asker_face.bind(from_av)}
	)
	_asking_me = true


## A friend in a battle pressed SOS. Someone who is busy only gets the line in the chat.
func _on_help(av: int, called: String) -> void:
	var toon := _host()
	if _ask.open() or toon == null or bool(toon.get("_battle_hold")):
		return
	_show_notice("%s needs help in battle!" % called, ["Go Help!", "Not Now"], [func() -> void:
		_hide_dialog()
		var why: String = preload("res://scenes/friends/go_to.gd").friend(av, called, _host())
		if why != "":
			_tell(why),
	_hide_dialog], {"title": "SOS!", "aside": true})


func _on_dropped(av: int) -> void:
	var friend_id := "av:%d" % av
	var the_showing := String(_picked.get("id", "")) == friend_id
	FriendsBook.remove_friend(friend_id)
	if the_showing:
		_hide_card()
	_look_around()


func _tell(text: String) -> void:
	_show_notice(text, ["OK"], [_hide_dialog])


## While choosing someone, the prompt sits at the top and nametags can still be clicked.
func _show_notice(text: String, captions: Array, actions: Array, more: Dictionary = {}) -> void:
	_asking_me = false
	_ask.ask(text, captions, actions, more)


## What another Toon sent. The original put it near the top, right of the middle, and it
## showed over the Shticker Book too.
func _news(text: String, captions: Array, actions: Array, more: Dictionary = {}) -> void:
	more["small"] = true
	more["news"] = true
	_show_notice(text, captions, actions, more)


## Everything about guilds is asked where the original asked about friends: a small card
## near the top, and the game behind it stays bright.
func _guild_notice(text: String, captions: Array, actions: Array, more: Dictionary = {}) -> void:
	more["small"] = true
	_show_notice(text, captions, actions, more)


## Where the list or a Toon's card starts, or the edge of the screen when neither is open.
func open_edge() -> float:
	var edge := get_viewport().get_visible_rect().size.x
	if _panel.is_visible_in_tree():
		edge = minf(edge, _panel.global_position.x)
	if _card.is_visible_in_tree():
		edge = minf(edge, _card.global_position.x)
	return edge


## Right of the open book. Its tabs stick out a little.
func _beside_book() -> Rect2:
	var cover: Rect2 = get_parent().get_node("ShtickerBook").call("cover_rect")
	var view := get_viewport().get_visible_rect().size
	var gap := 10.0 * _LOOK.step(view, 560.0)
	var left := cover.end.x + cover.size.x * 0.005 + gap
	return Rect2(left, 0.0, maxf(view.x - left - gap, 0.0), view.y)


## Moves a small card off the open list and the open chat box: beside the chat box when there
## is room, or else under it.
func clear_spot(area: Rect2, gap: float) -> Vector2:
	var most := open_edge() - area.size.x - gap
	var spot := Vector2(maxf(minf(area.position.x, most), gap), area.position.y)
	var chat := get_parent().get_node_or_null("SpeedChat")
	var box: Rect2 = chat.call("screen_rect") if chat != null else Rect2()
	if box.has_area() and box.grow(gap).intersects(Rect2(spot, area.size)):
		if box.end.x + gap <= most:
			spot.x = box.end.x + gap
		else:
			spot.y = box.end.y + gap * 2.0
	return spot


func asking_small() -> bool:
	return _ask.small_area().has_area()


func asking() -> bool:
	return _ask.open()


func _hide_dialog() -> void:
	_cog_token += 1
	_picking = false
	_for_guild = false
	_asking_me = false
	_ask.dismiss()


func _on_guild_page(what: String, member: Dictionary) -> void:
	match what:
		"invite":
			_hide_list()
			_guild_notice("Click on the Toon you would like to invite to %s." % _GUILD.called(), ["Cancel"], [_hide_dialog], {"aside": true, "title": "Guild"})
			_picking = true
			_for_guild = true
		"chat":
			var chat := _speed_chat()
			if chat == null or not chat.ready_to_type():
				_guild_says("SpeedChat++ is where you talk to your guild.\nYou can try that later.")
				return
			_hide_list()
			chat.guild_chat()
		"donate":
			_ask_donate()
		"leave":
			_ask_leave()
		"drop_task":
			_guild_notice("Give up on this guild ToonTask? Everything your guild has done for it will be lost.", ["Yes", "No"], [_guild_send.bind("drop_task", member), _hide_dialog], {"title": "Guild"})
		"show":
			_show_card(member)
		_:
			_quick(member, what)


func _guild_says(text: String) -> void:
	_guild_notice(text, ["OK"], [_hide_dialog], {"title": "Guild"})


func _guild_send(what: String, more: Dictionary) -> void:
	_hide_dialog()
	_hide_card()
	_GUILD.send(what, more)


func _ask_donate() -> void:
	_guild_notice(
		"How many jellybeans would you like to give to %s? You have %d.\n\nThey go in the guild bank, and you can't take them back out." % [_GUILD.called(), _GUILD.my_beans()],
		["Donate", "Cancel"],
		[_try_donate, _hide_dialog],
		{"type": "How many?", "title": "Guild Bank", "longest": 4}
	)


func _try_donate() -> void:
	var typed := _ask.typed.text.strip_edges()
	var beans := typed.to_int() if typed.is_valid_int() else 0
	if beans <= 0:
		_guild_says("Type a number to donate that many jellybeans.")
	elif beans > _HALL.MOST_GIVEN:
		_guild_says("You can give up to %d jellybeans at a time." % _HALL.MOST_GIVEN)
	elif beans > _GUILD.my_beans():
		_guild_says("You don't have that many jellybeans.")
	else:
		_hide_dialog()
		_GUILD.give(beans)


func _ask_leave() -> void:
	var alone := _GUILD.members().size() <= 1
	var close := func() -> void:
		_guild_notice("Close %s for good? Everyone will be out of the guild, and its jellybeans will be gone." % _GUILD.called(), ["Yes", "No"], [_guild_send.bind("disband", {}), _hide_dialog], {"title": "Guild"})
	if _GUILD.my_rank() == _HALL.LEADER and alone:
		close.call()
	elif _GUILD.my_rank() == _HALL.LEADER:
		_guild_notice("You are the leader of %s. If you leave, an officer or your longest member will lead it." % _GUILD.called(), ["Leave", "Close Guild", "Cancel"], [_guild_send.bind("leave", {}), close, _hide_dialog], {"title": "Guild"})
	else:
		_guild_notice("Are you sure you want to leave %s?" % _GUILD.called(), ["Yes", "No"], [_guild_send.bind("leave", {}), _hide_dialog], {"title": "Guild"})


func _guild_choices(av: int, here: bool) -> Array[Dictionary]:
	var choices: Array[Dictionary] = [
		{"id": "goto", "kind": "goto", "words": "Go To", "tint": _LOOK.ORANGE, "off": not here},
		{"id": "whisper", "kind": "whisper", "words": "Whisper", "tint": _LOOK.GREEN, "off": not here},
		{"id": "details", "kind": "details", "words": "Details", "tint": _LOOK.BLUE, "off": not here and not _MEMORY.has(av)},
	]
	if not FriendsBook.knows(av):
		choices.append({"id": "befriend", "kind": "friend", "words": "Add Friend", "tint": _LOOK.TEAL, "off": not here})
	var rank := _GUILD.rank_of(av)
	if _GUILD.my_rank() == _HALL.LEADER:
		if rank == _HALL.OFFICER:
			choices.append({"id": "down", "kind": "", "words": "Make a Member", "tint": _LOOK.PURPLE})
		else:
			choices.append({"id": "up", "kind": "", "words": "Make an Officer", "tint": _LOOK.PURPLE})
		choices.append({"id": "lead", "kind": "", "words": "Make the Leader", "tint": _LOOK.PURPLE})
	if _GUILD.my_rank() >= _HALL.OFFICER and _GUILD.my_rank() > rank:
		choices.append({"id": "kick", "kind": "remove", "words": "Remove from Guild", "tint": _LOOK.RED, "wide": true})
	return choices


func _ask_rank(what: String) -> void:
	var av := FriendsBook.avatar_of(_picked)
	var called := FriendsBook.shown_name(_picked)
	match what:
		"up":
			_guild_send("rank", {"av": av, "rank": _HALL.OFFICER})
		"down":
			_guild_send("rank", {"av": av, "rank": _HALL.MEMBER})
		"lead":
			_guild_notice("Make %s the leader of %s? You will be an officer." % [called, _GUILD.called()], ["Yes", "No"], [_guild_send.bind("rank", {"av": av, "rank": _HALL.LEADER}), _hide_dialog], {"title": "Guild"})
		"kick":
			_guild_notice("Take %s out of the guild?" % called, ["Yes", "No"], [_guild_send.bind("kick", {"av": av}), _hide_dialog], {"title": "Guild"})


## Quill Signwell at the Guild Desk opens this.
func start_guild() -> void:
	_guild_notice(
		"What will your guild be called? You can use up to %d letters.\n\nStarting it costs %d jellybeans, and you have %d." % [_HALL.LONGEST, _GUILD.PRICE, _GUILD.my_beans()],
		["Start Guild", "Cancel"],
		[_try_start, _hide_dialog],
		{"type": "Guild Name", "title": "Start a Guild", "longest": _HALL.LONGEST}
	)


func _try_start() -> void:
	var called := _HALL.tidy(_ask.typed.text)
	if called.length() < _HALL.SHORTEST:
		_guild_says("A guild name needs at least %d letters." % _HALL.SHORTEST)
	elif _GUILD.my_beans() < _GUILD.PRICE:
		_guild_says("You need %d jellybeans to start a guild." % _GUILD.PRICE)
	else:
		_guild_notice("Writing it in the book. . .", ["Cancel"], [_hide_dialog], {"title": "Guild"})
		_GUILD.send("make", {"name": called})


## Patty Perks opens this. Other upgrades can go in the same list later.
func show_guild_shop() -> void:
	var captions: Array = []
	var actions: Array = []
	for kind: Dictionary in _BOOSTS.KINDS:
		captions.append(kind["title"])
		actions.append(_show_lengths.bind(String(kind["id"])))
	captions.append("Cancel")
	actions.append(_hide_dialog)
	var running := _BOOSTS.words()
	_guild_notice(
		"Which booster would you like? It works for everyone in %s, and only counts down while they play.\n\nYour guild has %d guild coins.%s" % [_GUILD.called(), _coins(), "\nOn now: %s" % running if running != "" else ""],
		captions, actions, {"title": "Guild Boosters", "stack": true})


func _coins() -> int:
	return int(_GUILD.mine().get("coins", 0))


func _show_lengths(booster: String) -> void:
	var captions: Array = []
	var actions: Array = []
	for index: int in _BOOSTS.LENGTHS.size():
		var pick: Dictionary = _BOOSTS.LENGTHS[index]
		captions.append("%s: %d coins" % [pick["words"], _GUILD.booster_cost(index)])
		actions.append(_ask_boost.bind(booster, index))
	captions.append("Back")
	actions.append(show_guild_shop)
	_guild_notice("How long would you like %s?\n\nYour guild has %d guild coins." % [_BOOSTS.title(booster), _coins()], captions, actions, {"title": "Guild Boosters", "stack": true})


func _ask_boost(booster: String, length: int) -> void:
	var pick: Dictionary = _BOOSTS.LENGTHS[length]
	var cost := _GUILD.booster_cost(length)
	if _GUILD.my_rank() < _HALL.OFFICER:
		_guild_says("Only the leader and officers can buy boosters.")
	elif _coins() < cost:
		_guild_says("Your guild needs %d guild coins for that. Finish guild ToonTasks to earn more!" % cost)
	else:
		_guild_notice("Spend %d guild coins on %s for %s?" % [cost, _BOOSTS.title(booster), pick["words"]], ["Yes", "No"], [_guild_send.bind("boost", {"booster": booster, "length": length}), _hide_dialog], {"title": "Guild Boosters"})


func _on_guild(msg: Dictionary) -> void:
	if String(msg.get("do", "")) == "note":
		_note(String(msg.get("text", "")), "OK", "Guild")
		return
	var context := int(msg.get("context", 0))
	if FriendsBook.ignored_av(int(msg.get("from_av", 0))):
		_GUILD.send("answer", {"context": context, "said": "no"})
		return
	var toon := _host()
	if _ask.open() or (toon != null and bool(toon.get("_battle_hold"))):
		_GUILD.send("answer", {"context": context, "said": "busy"})
		return
	_news("%s would like you to join the guild %s!" % [msg.get("from_name", "Toon"), msg.get("name", "")], ["Yes", "No"], [
		_guild_send.bind("answer", {"context": context, "said": "yes"}),
		_guild_send.bind("answer", {"context": context, "said": "no"})], {"title": "Guild", "face": _asker_face.bind(int(msg.get("from_av", 0)))})
	_asking_me = true


## The Toon who is asking, once the picture is ready.
func _asker_face(av: int) -> Texture2D:
	var where := ToonSocial.lookup(av)
	if where.is_empty():
		return null
	return _faces.face(av, where.get("style", {}), where.get("accessories", {}))
