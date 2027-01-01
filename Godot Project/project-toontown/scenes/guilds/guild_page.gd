extends Control

## The Guild tab of the friends list: the guild's name, its bank, who is in it, and the four
## ToonTasks it shares. Officers and the leader also choose new ToonTasks here. Sizes are in the steps of
## the friends list, which this page is drawn on.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _ROW := preload("res://scenes/friends/friend_row.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _BOOK := preload("res://scenes/guilds/guild_book.gd")
const _HALL := preload("res://scenes/guilds/guild_hall.gd")
const _TASKS := preload("res://scenes/guilds/guild_tasks.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _BOOST_ICON := preload("res://scenes/guilds/guild_boost_icon.gd")
## How wide a running booster is, at the right of the guild's name.
const _BOOST := 27.0
const _WIDE := 268.0
const _LEFT := 12.0
const _CARD := preload("res://scenes/guilds/guild_card.gd")
const _LEVEL_PAGE := preload("res://scenes/guilds/guild_level_page.gd")
const _TOP := 170.0
const _FOOT := 390.0
## A prize to collect takes this much off the top of the list.
const _PRIZE := 42.0
const _CARD_TALL := 80.0
const MEMBERS := 0
const TASKS := 1
const OFFERS := 2
const LEVEL := 3

## what is invite, chat, donate, leave, whisper, goto or show. The last three come with a member.
## A task to give up on comes with its "run".
signal acted(what: String, member: Dictionary)

var faces: _FACES
var _k := 1.0
var _view := MEMBERS
var _listed := ""
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()
var _invite: Button
var _chat: Button
var _leave: Button
var _donate: Button
var _back: Button
var _reroll: Button
var _prize: Button
var _tabs: Array[Button] = []
var _boosts: Array[_BOOST_ICON] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rows.add_theme_constant_override("separation", 0)
	_scroll.add_child(_rows)
	add_child(_scroll)
	_invite = _BUTTON.make(self, "friend", "Invite", _LOOK.GREEN, _say.bind("invite"))
	_chat = _BUTTON.make(self, "whisper", "Chat", _LOOK.BLUE, _say.bind("chat"))
	_leave = _BUTTON.make(self, "remove", "Leave", _LOOK.RED, _say.bind("leave"))
	_donate = _BUTTON.make(self, "", "Donate", _LOOK.TEAL, _say.bind("donate"))
	_back = _BUTTON.make(self, "", "Back", _LOOK.ORANGE, _turn.bind(TASKS))
	_reroll = _BUTTON.make(self, "", "", _LOOK.PURPLE, _BOOK.send.bind("reroll"), "Pick new ToonTasks with jellybeans from the guild bank")
	_prize = _BUTTON.make(self, "yes", "", _LOOK.GREEN, _BOOK.send.bind("collect"))
	_tabs.append(_BUTTON.make(self, "", "Members", _LOOK.BLUE, _turn.bind(MEMBERS)))
	_tabs.append(_BUTTON.make(self, "", "ToonTasks", _LOOK.PURPLE, _turn.bind(TASKS)))
	_tabs.append(_BUTTON.make(self, "", "Level", _LOOK.GREEN, _turn.bind(LEVEL)))
	for kind: Dictionary in _BOOSTS.KINDS:
		var icon := _BOOST_ICON.new(String(kind["id"]))
		_boosts.append(icon)
		add_child(icon)


func bar() -> VScrollBar:
	return _scroll.get_v_scroll_bar()


func _say(what: String) -> void:
	acted.emit(what, {})


func _turn(view: int) -> void:
	_view = view
	_scroll.scroll_vertical = 0
	refresh()


## What the friends list needs to know about a member, in the shape of a friend.
static func member(key: String) -> Dictionary:
	var row: Dictionary = _BOOK.members().get(key, {})
	return {
		"id": "av:" + key, "name": String(row.get("name", "Toon")), "guild": true,
		"rank": int(row.get("rank", 0)), "me": key.to_int() == ToonRoster.avatar_id(),
		"style": row.get("style", {}), "worn": row.get("worn", {}),
		"true_friend": FriendsBook.true_friend_of(key.to_int()),
	}


func _online(key: String) -> bool:
	return key.to_int() == ToonRoster.avatar_id() or ToonSocial.online(key.to_int())


## Whoever is here comes first, then the higher rank, then the name.
func _sorted() -> Array:
	var keys: Array = _BOOK.members().keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		if _online(a) != _online(b):
			return _online(a)
		var one: Dictionary = _BOOK.members()[a]
		var two: Dictionary = _BOOK.members()[b]
		if int(one["rank"]) != int(two["rank"]):
			return int(one["rank"]) > int(two["rank"])
		return String(one["name"]).naturalnocasecmp_to(String(two["name"])) < 0)
	return keys


func refresh() -> void:
	var guild := _BOOK.mine()
	var officer := not guild.is_empty() and _BOOK.my_rank() >= _HALL.OFFICER
	if _view == OFFERS and (not officer or _BOOK.tasks().size() >= _HALL.SLOTS):
		_view = TASKS
	var waiting := _BOOK.beans_waiting()
	var choosing := _view == OFFERS
	_invite.visible = officer and not choosing
	_chat.visible = not guild.is_empty() and not choosing
	_leave.visible = _chat.visible
	_donate.visible = not guild.is_empty()
	_back.visible = choosing and officer
	_reroll.visible = _back.visible
	_reroll.call("change", "", "Reroll: %d Beans" % _BOOK.reroll_cost(), _LOOK.PURPLE, _BOOK.bank() < _BOOK.reroll_cost())
	_prize.visible = waiting > 0
	_prize.call("change", "yes", "Collect %d Jellybeans" % waiting, _LOOK.GREEN, false)
	for index: int in _tabs.size():
		_tabs[index].visible = not guild.is_empty()
		_tabs[index].set("faded", index != [MEMBERS, TASKS, TASKS, 2][_view])
		_tabs[index].queue_redraw()
	_tabs[TASKS].set("words", "Tasks %d/%d" % [_BOOK.tasks().size(), _HALL.SLOTS])
	_tabs[2].set("words", "Level %d" % _BOOK.level())
	_tabs[MEMBERS].set("words", "Members %d" % _BOOK.members().size())
	_scroll.visible = not guild.is_empty()
	_seat_boosts()
	var listed := "%d %s %s " % [_view, waiting > 0, officer]
	var keys: Array = []
	if choosing:
		listed += "%s %s %d" % [guild.get("level", 1), guild.get("offers", []), _BOOK.members().size()]
	elif _view == TASKS:
		for task: Dictionary in _BOOK.tasks():
			listed += "%d," % int(task["run"])
	elif _view == LEVEL:
		pass
	elif not guild.is_empty():
		keys = _sorted()
		for key: String in keys:
			var row: Dictionary = _BOOK.members()[key]
			listed += "|%s:%s:%d:%s" % [key, row["name"], int(row["rank"]), FriendsBook.true_friend_of(key.to_int())]
	if listed != _listed:
		_listed = listed
		for child: Node in _rows.get_children():
			_rows.remove_child(child)
			child.queue_free()
		if choosing:
			for id: Variant in guild.get("offers", []):
				_add_offer(String(id))
		elif _view == TASKS:
			for slot: int in _HALL.SLOTS:
				_add_slot(slot, officer)
		elif _view == LEVEL:
			_rows.add_child(_LEVEL_PAGE.new())
		else:
			for key: String in keys:
				_add_member(member(key))
		seat(_k)
	for index: int in _rows.get_child_count():
		var row := _rows.get_child(index)
		if row is _ROW:
			_update(row as _ROW)
		elif row is _LEVEL_PAGE:
			(row as _LEVEL_PAGE).refresh()
		elif _view == TASKS and index < _BOOK.tasks().size():
			(row as _CARD).show_task(_BOOK.tasks()[index])
	queue_redraw()


## Only the ones that are running, side by side at the right of the guild's name.
func _seat_boosts() -> void:
	var x := _LEFT + _WIDE
	for index: int in range(_boosts.size() - 1, -1, -1):
		var icon := _boosts[index]
		icon.visible = not _BOOK.mine().is_empty() and _BOOSTS.seconds(icon.booster) > 0
		if icon.visible:
			x -= _BOOST
			icon.position = Vector2(x, 71.0) * _k
			icon.size = Vector2(_BOOST, _BOOST) * _k
			icon.queue_redraw()


func _add_member(who: Dictionary) -> void:
	var row := _ROW.new()
	_rows.add_child(row)
	row.setup(who, func() -> void: acted.emit("whisper", who), func() -> void: acted.emit("goto", who))
	if not bool(who["me"]):
		row.pressed.connect(func() -> void: acted.emit("show", who))


func _update(row: _ROW) -> void:
	var av := FriendsBook.avatar_of(row.record)
	var where := ToonSocial.lookup(av)
	var here := _online(str(av))
	var rank := int(row.record["rank"])
	var spot := ("You" if bool(row.record["me"]) else _LOOK.place_of(where)) if here else "Offline"
	if rank > _HALL.MEMBER:
		spot = "%s, %s" % [_BOOK.RANKS[rank], spot]
	var style: Variant = where.get("style", row.record["style"])
	var worn: Variant = where.get("accessories", row.record["worn"])
	row.update(here, spot, faces.face(av, style if style is Dictionary else {}, worn if worn is Dictionary else {}))


func _add_card() -> _CARD:
	var card := _CARD.new()
	_rows.add_child(card)
	return card


func _add_button(card: _CARD, picture: String, said: String, color: Color, action: Callable, tip := "") -> void:
	var button := _BUTTON.make(card, picture, said, color, action, tip)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.name = "Go"


func _add_slot(slot: int, officer: bool) -> void:
	var card := _add_card()
	if slot < _BOOK.tasks().size():
		var task: Dictionary = _BOOK.tasks()[slot]
		card.show_task(task)
		if officer:
			_add_button(card, "no", "", _LOOK.RED, func() -> void: acted.emit("drop_task", {"run": int(task["run"])}), "Give up on this ToonTask")
		return
	card.show_task({}, false, "" if officer else "The leader or an officer picks")
	if officer:
		_add_button(card, "", "Choose a ToonTask", _LOOK.ORANGE, _turn.bind(OFFERS))


func _add_offer(id: String) -> void:
	var card := _add_card()
	var level := int(_BOOK.mine().get("level", 1))
	card.show_task({"id": id, "level": level, "goal": _TASKS.goal(id, level, _BOOK.members().size())}, true)
	_add_button(card, "", "Start", _LOOK.GREEN, func() -> void:
		_BOOK.send("task", {"task": id})
		_turn(TASKS))


func _seat_card(card: _CARD, k: float) -> void:
	var wide := _WIDE - 14.0
	card.custom_minimum_size = Vector2(wide, _CARD_TALL) * k
	var button := card.get_node_or_null("Go")
	if button == null:
		return
	if card.offer:
		button.call("seat", wide - 70.0, 42.0, 62.0, 29.0, k)
	elif card.task.is_empty():
		button.call("seat", wide * 0.5 - 85.0, 40.0, 170.0, 31.0, k)
	else:
		button.call("seat", wide - 23.0, 4.0, 18.0, 18.0, k)


func seat(k: float) -> void:
	_k = k
	var top := _TOP + (_PRIZE if _prize.visible else 0.0)
	_scroll.position = Vector2(_LEFT, top) * k
	_scroll.size = Vector2(_WIDE, _FOOT - top) * k
	for child: Node in _rows.get_children():
		if child is _ROW:
			(child as _ROW).fit(_WIDE - 14.0, k)
		elif child is _LEVEL_PAGE:
			(child as _LEVEL_PAGE).seat(_WIDE - 14.0, k)
		else:
			_seat_card(child as _CARD, k)
	# New rows as tall as the old ones would leave the list thinking that it has nothing to scroll.
	_scroll.queue_sort.call_deferred()
	for index: int in _tabs.size():
		_tabs[index].call("seat", _LEFT + index * 90.0, 137.0, 88.0, 29.0, k)
		_tabs[index].set("letters", 14.0)
	# A plain member has two buttons, so they are wider.
	var three := _BOOK.my_rank() >= _HALL.OFFICER
	var each := 85.0 if three else 131.0
	_invite.call("seat", _LEFT, 396.0, each, 39.0, k)
	_chat.call("seat", _LEFT + (91.5 if three else 0.0), 396.0, each, 39.0, k)
	_leave.call("seat", _LEFT + (183.0 if three else 137.0), 396.0, each, 39.0, k)
	_donate.call("seat", _LEFT + _WIDE - 78.0, 109.0, 78.0, 25.0, k)
	_donate.set("letters", 14.0)
	_reroll.call("seat", _LEFT + 91.5, 396.0, 176.5, 39.0, k)
	_back.call("seat", _LEFT, 396.0, 85.0, 39.0, k)
	_seat_boosts()
	_prize.call("seat", _LEFT + 14.0, 330.0 if _BOOK.mine().is_empty() else _TOP + 1.0, _WIDE - 28.0, 37.0, k)
	queue_redraw()


func _draw() -> void:
	var k := _k
	var guild := _BOOK.mine()
	if guild.is_empty():
		_draw_none()
		return
	var room := _WIDE - _BOOST * _boosts.filter(func(icon: Control) -> bool: return icon.visible).size()
	var middle := (_LEFT + room * 0.5) * k
	_LOOK.ART.write(self, String(guild["name"]), Vector2(middle, 82.0 * k), int(21.0 * k), room * k, _LOOK.PURPLE.darkened(0.2))
	var here := _BOOK.members().keys().filter(_online).size()
	var count := "%d of %d members, %d online" % [_BOOK.members().size(), _HALL.MOST, here]
	_LOOK.ART.write(self, "Picked for how strong your Toons are" if _view == OFFERS else count, Vector2(middle, 100.0 * k), int(13.0 * k), room * k, Color(_LOOK.INK, 0.75))
	_LOOK.ART.write(self, "Bank: %d beans, %d coins" % [_BOOK.bank(), int(guild.get("coins", 0))], Vector2(_LEFT + 2.0, 121.0) * k, int(14.0 * k), (_WIDE - 86.0) * k, _LOOK.TEAL.darkened(0.45), Color.TRANSPARENT, 0, 0.0)


## Everything a Toon without a guild sees.
func _draw_none() -> void:
	var k := _k
	var words := "You are not in a guild yet.\n\nTo start one, visit the Guild Desk\nin Toon Hall. Or ask a\nfriend's guild to invite you!"
	if not ToonNet.networked():
		words = "Guilds are for playing online\nwith other Toons."
	elif not _BOOK.known():
		words = "This server doesn't have\nguilds yet." if _BOOK.silent() else "Looking for your guild. . ."
	var middle := (_LEFT + _WIDE * 0.5) * k
	_LOOK.icon(self, "guild", Vector2(middle, 130.0 * k), 34.0 * k, _LOOK.PURPLE.lerp(Color.WHITE, 0.35))
	var lines := words.split("\n")
	for index: int in lines.size():
		_LOOK.ART.write(self, lines[index], Vector2(middle, (190.0 + index * 21.0) * k), int(16.0 * k), _WIDE * k, Color(_LOOK.INK, 0.85))
