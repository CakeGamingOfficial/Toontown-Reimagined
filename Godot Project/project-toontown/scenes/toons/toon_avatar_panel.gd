class_name ToonAvatarPanel
extends Control

## ToonAvatarPanel plus ToonAvatarDetailPanel. Clicking another toon's nametag opens
## their card. Details asks that toon for their gags, tasks, suits and rewards, and keeps
## asking while the page is open. The server answers for a toon who is away.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _CARD := preload("res://scenes/friends/friend_card.gd")
const _ASK := preload("res://scenes/friends/friend_ask.gd")
const _GAGS := preload("res://scenes/friends/friend_gags.gd")
const _FACTS := preload("res://scenes/friends/friend_facts.gd")
const _MEMORY := preload("res://scenes/friends/friend_memory.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")

var _av := 0
var _called := ""
var _actor: Node3D
var _detail_state := "off"
var _detail_token := 0
## Seconds until an open page is looked up again, and what it says now.
const _FRESHEN := 3.0
var _fresh_in := _FRESHEN
var _shown := ""
var _social_bound := false
var _card: _CARD
var _page: _GAGS
var _ask: _ASK


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = _LOOK.ABOVE
	_page = _GAGS.new()
	add_child(_page)
	_page.closed.connect(close_details)
	_card = _CARD.new()
	add_child(_card)
	_card.acted.connect(_on_card_button)
	_ask = _ASK.new()
	add_child(_ask)
	_bind_social()


func _process(delta: float) -> void:
	_watch_tags()
	_freshen(delta)
	_bind_social()
	if _filming() or _LOOK.reading(self):
		if _card.visible or _page.visible or _ask.open():
			close()
		return
	if _card.visible and (_actor == null or not is_instance_valid(_actor) or not _actor.visible):
		close()
		return
	if _card.visible:
		_fill_card()


func showing() -> bool:
	return _card.visible or _page.visible


func close() -> void:
	_hide_side()
	close_details()
	_hide_notice()


## The friends list's Details button. The friend's card stays; this is the gag page.
func open_details(av: int, called: String) -> void:
	if av <= 0:
		return
	if _card.visible and _av != av:
		_hide_side()
	_av = av
	_called = called
	_open_detail()


func _on_toon(actor: Node3D) -> void:
	if actor == null or not is_instance_valid(actor) or Nametags.picking_friends:
		return
	var av := int(actor.get_meta("av", 0))
	if av <= 0 or av == ToonRoster.avatar_id():
		return
	if _card.visible and av == _av:
		return
	_show_side(actor, av)


func _show_side(actor: Node3D, av: int) -> void:
	close_details()
	_hide_notice()
	_av = av
	_actor = actor
	_called = ToonActor.name_of(actor)
	var raw: Variant = actor.get_meta("style", {})
	var worn: Variant = actor.get_meta("accessories", {})
	_card.show_toon(_called, ToonStyle.from_dict(raw) if raw is Dictionary else null, worn if worn is Dictionary else {}, FriendsBook.true_friend_of(av))
	_fill_card()
	var friends := _friends()
	if friends != null and friends.has_method("close_card"):
		friends.call("close_card")


func _hide_side() -> void:
	if _card.visible:
		_card.put_away()
	_actor = null


func _fill_card() -> void:
	var laff := int(_actor.get_meta("hp", 15))
	_card.set_facts(true, _LOOK.place_of(ToonSocial.lookup(_av)), Vector2i(laff, int(_actor.get_meta("max_hp", laff))), String(ToonSocial.lookup(_av).get("guild", "")))
	var blocked := FriendsBook.ignored_av(_av)
	var known := FriendsBook.knows(_av)
	var choices: Array[Dictionary] = [
		{"id": "goto", "kind": "goto", "words": "Go To", "tint": _LOOK.ORANGE, "off": blocked or not _can_travel()},
		{"id": "whisper", "kind": "whisper", "words": "Whisper", "tint": _LOOK.GREEN, "off": blocked},
		{"id": "details", "kind": "details", "words": "Details", "tint": _LOOK.BLUE, "off": blocked},
	]
	if not FriendsBook.true_friend_of(_av):
		choices.append({"id": "true", "kind": "heart", "words": "True Friends", "tint": _LOOK.PINK, "off": blocked})
	if known:
		choices.append({"id": "remove", "kind": "remove", "words": "Remove Friend", "tint": _LOOK.RED, "wide": choices.size() % 2 == 0})
	else:
		choices.append({"id": "friend", "kind": "friend", "words": "Add Friend", "tint": _LOOK.TEAL, "off": blocked})
		choices.append({"id": "ignore", "kind": "ignore", "words": "Stop Ignoring" if blocked else "Ignore", "tint": _LOOK.RED})
	if _GUILD.my_rank() >= 1 and String(ToonSocial.lookup(_av).get("guild", "")) == "":
		choices.append({"id": "guild", "kind": "guild", "words": "Invite to Guild", "tint": _LOOK.PURPLE, "off": blocked, "wide": true})
	var peer := int(_actor.get_meta("peer", -1))
	if peer >= 0 and not BoardingParty.zone_here().is_empty():
		var group := _in_my_group(peer)
		choices.append({"id": "group", "kind": "pair", "words": "Remove from Group" if group else "Invite to Boarding Group", "tint": _LOOK.PURPLE, "wide": true})
	_card.set_choices(choices)


func _on_card_button(what: String) -> void:
	match what:
		"close":
			close()
		"goto":
			_go()
		"whisper":
			_whisper()
		"details":
			_open_detail()
		"true":
			_secrets()
		"friend":
			_befriend()
		"remove":
			var friends := _friends()
			if friends != null:
				friends.call("ask_remove", {"id": "av:%d" % _av, "name": _called})
		"ignore":
			_ask_ignore()
		"guild":
			_GUILD.send("invite", {"av": _av})
		"group":
			_group_act()


func _open_detail() -> void:
	_detail_token += 1
	_detail_state = "query"
	if ToonSocial.lookup(_av).is_empty() and not (is_instance_valid(_actor) and _actor.visible):
		_detail_state = "data"
		_fresh_in = 0.0
		_show_page("%s is offline." % _called, _MEMORY.card(_av))
		return
	var social := ToonSocial.live()
	if social == null or not ToonNet.networked():
		_show_failed()
		return
	_show_page("Looking up details for %s." % _called)
	social.request_card(_av)
	_wait_card(_detail_token)


func _freshen(delta: float) -> void:
	if not _page.visible or _detail_state != "data":
		return
	_fresh_in -= delta
	var social := ToonSocial.live()
	if _fresh_in > 0.0 or social == null or not ToonNet.networked():
		return
	_fresh_in = _FRESHEN
	social.request_card(_av)


func _show_page(note: String, card: Dictionary = {}) -> void:
	var where := ToonSocial.lookup(_av)
	var district := String(where.get("district_name", ""))
	var place := _LOOK.place_of(where)
	if where.is_empty() and _MEMORY.has(_av):
		place = _MEMORY.seen(_av)
	# The same again would only draw the page twice.
	var now := str([_av, place, district, where.get("hp", 0), where.get("max_hp", 0), note, card])
	if _page.visible and now == _shown:
		return
	_shown = now
	_page.show_page(_called, district if district != "" else "offline", place if place != "" else "offline", Vector2i(int(where.get("hp", 0)), int(where.get("max_hp", 0))), note, card)


func _wait_card(token: int) -> void:
	await get_tree().create_timer(6.0).timeout
	if not is_inside_tree() or token != _detail_token or _detail_state != "query":
		return
	_show_failed()


func _on_card(card: Dictionary) -> void:
	if not _detail_state in ["query", "data"] or int(card.get("from_av", -1)) != _av:
		return
	_detail_token += 1
	if String(card.get("kind", "")) != "card_give":
		# An open page keeps what it has.
		if _detail_state == "data":
			return
		_show_failed()
		return
	_detail_state = "data"
	_fresh_in = _FRESHEN
	_show_page("%s is offline." % _called if card.has("ago") else "", _FACTS.clean(card))


func _show_failed() -> void:
	_detail_state = "invalid"
	_show_page("Unable to get details for %s." % _called)


func close_details() -> void:
	_detail_token += 1
	_detail_state = "off"
	_page.visible = false


func _in_my_group(peer: int) -> bool:
	var members: Variant = BoardingParty.my_group().get("members", [])
	var leader := int(BoardingParty.my_group().get("leader", -1)) == ToonNet.peer_id()
	return leader and members is Array and (members as Array).has(peer)


func _group_act() -> void:
	if _actor == null or not is_instance_valid(_actor):
		return
	var peer := int(_actor.get_meta("peer", -1))
	if peer < 0:
		return
	if _in_my_group(peer):
		_notice("Are you sure you want to remove %s?" % _called, ["Yes", "No"], [_kick_group, _hide_notice])
		return
	var invites: Variant = BoardingParty.my_group().get("invites", [])
	if invites is Array and (invites as Array).has(ToonNet.peer_id()):
		_notice("You need to deal with the pending invitation first.", ["OK"], [_hide_notice])
		return
	close()
	if not BoardingParty.my_group().is_empty() or await BoardingParty.ready_to_group(false):
		BoardingParty.request("invite", {"who": peer})


func _kick_group() -> void:
	if _actor == null or not is_instance_valid(_actor):
		_hide_notice()
		return
	var peer := int(_actor.get_meta("peer", -1))
	_hide_notice()
	BoardingParty.request("kick", {"who": peer})
	close()


func _befriend() -> void:
	if _actor == null or not is_instance_valid(_actor):
		_notice("%s is busy right now; try again later." % _called, ["OK"], [_hide_notice])
		return
	var friends := _friends()
	if friends != null and friends.has_method("invite_toon"):
		friends.call("invite_toon", _actor)
		return
	_notice("Cannot make friends now.", ["OK"], [_hide_notice])


func _go() -> void:
	var where := ToonSocial.lookup(_av)
	if where.is_empty():
		_notice("%s went away." % _called, ["OK"], [_hide_notice])
		return
	if not _can_travel():
		_notice("You can't go to %s from here." % _called, ["OK"], [_hide_notice])
		return
	var why: String = preload("res://scenes/friends/go_to.gd").friend(_av, _called, _scene())
	if why != "":
		_notice(why, ["OK"], [_hide_notice])
		return
	close()


func _whisper() -> void:
	var chat := _speed()
	if chat == null or not chat.ready_to_type():
		_notice(
			"SpeedChat+ is where you whisper to other Toons.\nYou can try that later.",
			["OK"],
			[_hide_notice]
		)
		return
	if ToonSocial.lookup(_av).is_empty():
		_notice("This only works if %s is online" % _called, ["OK"], [_hide_notice])
		return
	var called := _called
	var av := _av
	close()
	chat.whisper_to(called, -1, av)


func _secrets() -> void:
	var friends := _friends()
	if friends != null and friends.has_method("open_true_friends"):
		close()
		friends.call("open_true_friends")
		return
	_notice("You can't get a True Friend Code right now.", ["OK"], [_hide_notice])


func _ask_ignore() -> void:
	var stop := FriendsBook.ignored_av(_av)
	var text := "Would you like to stop ignoring %s?" if stop else "Would you like to ignore %s for the rest of this session?"
	_notice(text % _called, ["Yes", "No"], [_set_ignored.bind(not stop), _hide_notice], "Ignore")


func _set_ignored(on: bool) -> void:
	FriendsBook.ignore_for_session(_av, on, _called)
	_notice(("You are now ignoring %s." if on else "You are no longer ignoring %s.") % _called, ["OK"], [_hide_notice], "Ignore")


func _notice(text: String, captions: Array, actions: Array, title := "Friends") -> void:
	_ask.ask(text, captions, actions, {"title": title})


func _hide_notice() -> void:
	if _ask.open():
		_ask.dismiss()


func _can_travel() -> bool:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return false
	return not tree.current_scene.scene_file_path.contains("/trolley/")


func _watch_tags() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("nametag_boards"):
		var tags := node as Nametags
		if tags != null and not tags.toon_clicked.is_connected(_on_toon):
			tags.toon_clicked.connect(_on_toon)


func _bind_social() -> void:
	if _social_bound:
		return
	var social := ToonSocial.live()
	if social == null:
		return
	if not social.card_ready.is_connected(_on_card):
		social.card_ready.connect(_on_card)
	_social_bound = true


func _friends() -> Node:
	var hud := get_parent()
	if hud != null:
		var found := hud.get_node_or_null("FriendsList")
		if found != null:
			return found
	return null


func _speed() -> SpeedChat:
	var hud := get_parent()
	if hud == null:
		return null
	return hud.get_node_or_null("SpeedChat") as SpeedChat


func _scene() -> Node:
	var layer := get_parent()
	if layer == null:
		return null
	return layer.get_parent()


func _filming() -> bool:
	var host := _scene()
	return host != null and host.has_method("in_cutscene") and bool(host.call("in_cutscene"))

