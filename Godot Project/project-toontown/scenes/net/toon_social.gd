extends Node
class_name ToonSocial

## FriendManager plus DistributedToon chat, on the district that is already
## hosting the session. SpeedChat phrases are understood by everyone nearby.
## Typed lines stay clear only for True Friends. Everyone else hears "blah",
## which is ChatGarblerDefault. Offline play keeps using the local friends file.

## A friend is in a battle and wants this Toon to come.
signal called_for_help(av: int, called: String)
signal heard(from_name: String, text: String, whisper: bool)
## A Toon near this one did an emotion without a word. It goes in the chat log.
signal emoted(from_name: String, emote: int)
signal invited(from_av: int, from_name: String, context: int)
signal invite_note(text: String)
signal secret_code(code: String)
signal secret_note(text: String)
signal dropped_friend(av: int)
signal card_ready(card: Dictionary)
## A guild message that asks or says something. "do" is invited or note.
signal guild_asked(msg: Dictionary)
signal guild_heard(from_name: String, text: String)
## News about a gift, after gift_book.gd has taken it in.
signal gift_told(msg: Dictionary)
## News about a party, after party_book.gd has taken it in.
signal party_told(msg: Dictionary)

const _GUILDS := preload("res://scenes/guilds/guild_hall.gd")
const _PARTIES := preload("res://scenes/parties/party_hall.gd")
const _GROUPS := preload("res://scenes/groups/group_hall.gd")
const _GROUP_BOOK := preload("res://scenes/groups/group_book.gd")
const _PARTY_BOOK := preload("res://scenes/parties/party_book.gd")
const _GUILD_BOOK := preload("res://scenes/guilds/guild_book.gd")
const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _POST := preload("res://scenes/gifts/gift_post.gd")
## Loaded when they are needed, because they lead back to this script.
const _CODES := "res://scenes/codes/code_vault.gd"
const _CODE_BOOK := "res://scenes/codes/code_book.gd"
const _GIFT_BOOK := "res://scenes/gifts/gift_book.gd"
const _POT := "res://scenes/slots/slot_pot.gd"
const _SIGN := "res://scenes/slots/slot_sign.gd"
const _BUG_BOX := "res://scenes/bugs/bug_box.gd"
const _BUG_MAIL := "res://scenes/bugs/bug_mail.gd"

## Whether a game and a server can play together. Raise _VERSION when what they
## say to each other changes in a way an older game would get wrong, and raise
## _OLDEST to the same number to turn the older games away. Leave both alone for
## fixes that don't touch that. A game from before this check counts as 1.
## Adding, removing or renaming an @rpc in toon_net.gd needs no change here,
## because the two lists of names are compared as well.
const _VERSION := 3
const _OLDEST := 3
const _HELLO_WAIT := 10.0
const _LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ"
const _CODES_PER_DAY := 5
const _CODE_LIFE := 2 * 24 * 60 * 60
const _UNKNOWN := "That's not anyone's True Friend Code.  Are you sure you spelled it correctly?\n\nIf you did type it correctly, it may have expired.  Ask your friend to get a new True Friend Code for you (or get a new one yourself and give it to your friend)."
const _OWN_CODE := "You just typed in your own True Friend Code!  Now no one else can use that True Friend Code."
const _TOO_MANY_CODES := "Sorry, you can't have any more True Friend Codes today.  You've already had more than your fair share!\n\nTry again tomorrow."
const _LIST_FULL := "You can't be friends because one of you has too many friends on your friends list."
## ResistanceChat.EFFECT_RADIUS. Same district and scene, then this far.
const _UNITE_RADIUS := 30.0

const WHISPER_SOUND := "res://assets/audio/sfx/GUI_whisper_3.ogg"
const SYSTEM_SOUND := "res://assets/audio/sfx/clock03.ogg"

static var visit_on := false
static var visit_scene := ""
static var visit_point := Vector3.ZERO
static var visit_heading := 0.0
## The point is where a friend stands, not where to land.
static var visit_beside := false
## Whose side it is. They can walk on while the hole is opening.
static var visit_av := 0

var _codes: Array = []
var _made: Dictionary = {}
var _invites: Dictionary = {}
var _later: Dictionary = {}
var _context := 1
## Peers that have said which version they are.
var _greeted: Dictionary = {}
var _guilds := _GUILDS.new(self)
var _parties := _PARTIES.new(self)
var _groups := _GROUPS.new(self)
var _post := _POST.new(self)
## The Mega Jackpot.
var _pot: Object = (load(_POT) as GDScript).new(self)
var _vault_of_codes: Object
var _box_of_bugs: Object
## Everybody's Details, for while they are away.
var _details: Object = (load("res://scenes/friends/details_keeper.gd") as GDScript).new()
var _bell: AudioStreamPlayer
## The small boxes at the side of the screen.
var _side: CanvasLayer
var _friend_watch := preload("res://scenes/friends/friend_watch.gd").new()


static func live() -> ToonSocial:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("ToonSocialBus") as ToonSocial


## The leader of the group a Toon is in, by avatar number. Only the server knows.
static func leader_of(av: int) -> int:
	var social := live()
	return social._groups.leader_of(av) if social != null else 0


static func mode_of(av: int) -> int:
	var social := live()
	return social._groups.mode_of(av) if social != null else -1


static func online(av: int) -> bool:
	return not lookup(av).is_empty()


static func lookup(av: int) -> Dictionary:
	if av <= 0:
		return {}
	for channel in ToonNet.channels("toon:"):
		var state := ToonNet.latest(channel)
		if int(state.get("av", 0)) == av:
			return state
	return {}


## A silent one only shows the emotion.
func say(text: String, speedchat: bool, emote: int = -1, silent := false) -> void:
	var spoken := text.strip_edges()
	if spoken == "":
		return
	_send({
		"kind": "say",
		"text": spoken,
		"speedchat": speedchat,
		"emote": emote,
		"silent": silent,
		"from_av": ToonRoster.avatar_id(),
		"from_name": _my_name(),
		"place": _place(),
		"district": ToonNet.district_id(),
	})


## DistributedToon.getAvatarDetails. The owner answers with laff and gag tracks.
func request_card(av: int) -> void:
	if av <= 0:
		return
	_send({
		"kind": "card_ask",
		"to_av": av,
		"from_av": ToonRoster.avatar_id(),
	})


## Our own Details, for the server to show while we are away.
func share_card(card: Dictionary) -> void:
	card["kind"] = "card_keep"
	card["from_av"] = ToonRoster.avatar_id()
	_send(card)


func whisper(av: int, text: String, speedchat: bool) -> void:
	var spoken := text.strip_edges()
	if spoken == "" or av <= 0:
		return
	_send({
		"kind": "whisper",
		"text": spoken,
		"speedchat": speedchat,
		"to_av": av,
		"from_av": ToonRoster.avatar_id(),
		"from_name": _my_name(),
		"district": ToonNet.district_id(),
	})


## WhisperComingToVisit. The one being visited hears about it as this Toon sets off.
func visiting(av: int) -> void:
	if av <= 0 or av == ToonRoster.avatar_id():
		return
	_send({
		"kind": "whisper",
		"text": "%s is coming to visit you." % _my_name(),
		"visit": true,
		"speedchat": true,
		"to_av": av,
		"from_av": ToonRoster.avatar_id(),
		"from_name": _my_name(),
		"district": ToonNet.district_id(),
	})


## Where Mickey and the others are, for everyone here. It rides on the reply to a Toon's
## details, which goes to one Toon and which an older game quietly drops.
func tell_walker(note: Dictionary) -> void:
	for av in neighbors():
		_send({"kind": "card_fail", "to_av": av, "from_av": ToonRoster.avatar_id(), "walker": note})


## Every other Toon in this same place and district.
func neighbors() -> Array[int]:
	var found: Array[int] = []
	if not ToonNet.networked():
		return found
	var here := _place()
	for channel in ToonNet.channels("toon:"):
		var state := ToonNet.latest(channel)
		var av := int(state.get("av", 0))
		if av > 0 and av != ToonRoster.avatar_id() and String(state.get("place", "")) == here and int(state.get("district", -99)) == ToonNet.district_id():
			found.append(av)
	return found


func call_for_help(av: int) -> void:
	if av > 0:
		_send({"kind": "help", "to_av": av, "from_av": ToonRoster.avatar_id(), "from_name": _my_name()})


func invite(av: int) -> void:
	if av <= 0:
		return
	_send({
		"kind": "invite",
		"to_av": av,
		"from_av": ToonRoster.avatar_id(),
		"from_name": _my_name(),
	})


func answer(context: int, yes: bool, reason: String) -> void:
	_send({
		"kind": "answer",
		"context": context,
		"yes": yes,
		"reason": reason,
		"from_av": ToonRoster.avatar_id(),
	})


func request_secret() -> void:
	_send({
		"kind": "secret_ask",
		"from_av": ToonRoster.avatar_id(),
		"from_name": _my_name(),
	})


func submit_secret(typed: String) -> void:
	_send({
		"kind": "secret_try",
		"code": typed,
		"from_av": ToonRoster.avatar_id(),
		"from_name": _my_name(),
	})


func unfriend(av: int) -> void:
	if av <= 0:
		return
	_send({
		"kind": "unfriend",
		"to_av": av,
		"from_av": ToonRoster.avatar_id(),
		"from_name": _my_name(),
	})


## The first thing a game says to a server it has just joined.
func hello() -> void:
	if ToonNet.networked() and not ToonNet.is_authority():
		_social_up.rpc_id(1, {"kind": "hello", "version": _VERSION, "calls": _calls()})


## A game from before this check never says hello.
func expect_hello(peer: int) -> void:
	_greeted.erase(peer)
	if _OLDEST <= 1:
		return
	await get_tree().create_timer(_HELLO_WAIT).timeout
	if not _greeted.has(peer) and multiplayer.get_peers().has(peer):
		_turn_away(peer, ToonNet.BOOT_OUTDATED)


func _check_hello(msg: Dictionary, peer: int) -> void:
	_greeted[peer] = true
	if int(msg.get("version", 1)) < _OLDEST:
		_turn_away(peer, ToonNet.BOOT_OUTDATED)
	elif String(msg.get("calls", "")) != _calls():
		_turn_away(peer, ToonNet.BOOT_MISMATCH)


## Godot numbers the @rpc functions by name. If the two sides have different
## ones, every message after the odd one lands in the wrong function.
func _calls() -> String:
	var net := ToonNet.live()
	if net == null:
		return ""
	var names: PackedStringArray = []
	for key: Variant in (net.get_script() as Script).get_rpc_config():
		names.append(String(key))
	names.sort()
	return ",".join(names).md5_text()


## This goes over the social link because the one in toon_net.gd may be the part
## that doesn't match.
func _turn_away(peer: int, code: int) -> void:
	_social_down.rpc_id(peer, {"kind": "turned_away", "code": code})
	var net := ToonNet.live()
	if net != null:
		net.turn_away(peer)


const _GIFTS := preload("res://scenes/gifts/daily_gift.gd")


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		add_child((load("res://scenes/toons/away_watch.gd") as GDScript).new() as Node)
		add_child((load("res://scenes/gui/news_over.gd") as GDScript).new() as Node)


func _process(delta: float) -> void:
	_BOOSTS.tick()
	for news in _friend_watch.look(delta):
		_side_note(String(news["text"]), int(news["av"]))
	if ToonNet.is_authority():
		_guilds.tick(delta)
		_parties.tick(delta)
		_groups.tick(delta)
		_post.tick(delta)
		_pot.call("tick", delta)
		_bugs().call("wake")
	_PARTY_BOOK.look()
	if DisplayServer.get_name() != "headless":
		_GIFTS.run(delta)
		(load("res://scenes/friends/friend_memory.gd") as GDScript).call("share", delta)
		(load(_GIFT_BOOK) as GDScript).call("look", delta)
		var mail := String((load("res://scenes/catalog/mail_news.gd") as GDScript).call("look", delta))
		if mail != "":
			_side_note(mail, 0)
		(load(_BUG_MAIL) as GDScript).call("tick", delta)
	if not ToonNet.is_authority() or _later.is_empty():
		return
	var pending: Array = _later.keys()
	for av in pending:
		var peer := _peer_of(int(av))
		if peer <= 0:
			continue
		var pile: Array = _later[av]
		_later.erase(av)
		for item in pile:
			if item is Dictionary:
				_tell(peer, item)


func _send(msg: Dictionary) -> void:
	if not ToonNet.networked():
		return
	if ToonNet.is_authority():
		_handle(msg, ToonNet.peer_id())
		return
	_social_up.rpc_id(1, msg)


@rpc("any_peer", "reliable")
func _social_up(msg: Dictionary) -> void:
	if not ToonNet.is_authority():
		return
	# Only the district itself can speak as the district.
	msg.erase("notice")
	var peer := multiplayer.get_remote_sender_id()
	if String(msg.get("kind", "")) == "hello":
		_check_hello(msg, peer)
		return
	var state := ToonNet.latest("toon:%d" % peer)
	var known := int(state.get("av", 0))
	if known > 0:
		msg["from_av"] = known
		var called := String(state.get("name", "")).strip_edges()
		if called != "":
			msg["from_name"] = called
	_handle(msg, peer)


@rpc("authority", "reliable")
func _social_down(msg: Dictionary) -> void:
	if String(msg.get("kind", "")) == "turned_away":
		var net := ToonNet.live()
		if net != null:
			net.was_turned_away(int(msg.get("code", 0)))
		return
	_show(msg)


func _handle(msg: Dictionary, from_peer: int) -> void:
	var kind := String(msg.get("kind", ""))
	if kind == "card_ask" or kind == "card_give" or kind == "card_fail":
		_route_card(msg, from_peer)
		return
	if kind == "card_keep":
		_details.call("keep", msg, int(ToonNet.latest("toon:%d" % from_peer).get("av", 0)), from_peer)
	elif kind == "say" or kind == "whisper":
		_relay_chat(msg, from_peer)
	elif kind == "unite":
		_relay_unite(msg, from_peer)
	elif kind == "help":
		var friend := _peer_of(int(msg.get("to_av", 0)))
		if friend > 0:
			_tell(friend, msg)
	elif kind == "invite":
		_relay_invite(msg, from_peer)
	elif kind == "answer":
		_relay_answer(msg, from_peer)
	elif kind == "secret_ask":
		_mint_secret(msg, from_peer)
	elif kind == "secret_try":
		_try_secret(msg, from_peer)
	elif kind == "unfriend":
		_relay_unfriend(msg)
	elif kind == "guild":
		_guilds.handle(msg, from_peer)
	elif kind == "party":
		_parties.handle(msg, from_peer)
	elif kind == "group":
		_groups.handle(msg, from_peer)
	elif kind == "present":
		_post.handle(msg, from_peer)
	elif kind == "slots":
		_pot.call("handle", msg, from_peer)
	elif kind == "code":
		_vault().call("handle", msg, from_peer)
	elif kind == "bug":
		_bugs().call("handle", msg, from_peer)


func _route_card(msg: Dictionary, from_peer: int) -> void:
	var kind := String(msg.get("kind", ""))
	if kind == "card_ask":
		var target := int(msg.get("to_av", 0))
		var asker := int(msg.get("from_av", 0))
		var dest := _peer_of(target)
		if dest <= 0 and asker > 0:
			var last: Dictionary = _details.call("answer", target)
			if not last.is_empty():
				last["to_av"] = asker
				_tell(from_peer, last)
				return
		if dest <= 0 or asker <= 0:
			_tell(from_peer, {"kind": "card_fail", "to_av": asker, "from_av": target})
			return
		_tell(dest, {"kind": "card_pull", "to_av": asker, "from_av": target})
		return
	_tell(_peer_of(int(msg.get("to_av", 0))), msg)


## A line from the district to every toon, such as a restart coming up. It goes
## out as clear chat from nobody, so a game from before "notice" still logs it.
func announce(text: String) -> void:
	for peer in _each_peer():
		_tell(peer, {
			"kind": "say",
			"notice": true,
			"text": text,
			"speedchat": true,
			"from_av": -1,
			"from_name": "District",
		})


## Messages from the server wait here until speed_chat.gd shows them, or news_over.gd where there is
## no chat. Later than this it is old news.
const _NOTICE_KEEPS := 120000
static var _notices: Array[Array] = []


func _show_notice(text: String) -> void:
	if not ToonNet.is_dedicated():
		hold_notice(text)


static func hold_notice(text: String) -> void:
	_notices.append([Time.get_ticks_msec(), text])


static func take_notices() -> PackedStringArray:
	var found: PackedStringArray = []
	for row: Array in _notices:
		if Time.get_ticks_msec() - int(row[0]) < _NOTICE_KEEPS:
			found.append(String(row[1]))
	_notices.clear()
	return found


func _answer_card(asker: int) -> void:
	if asker <= 0:
		return
	# Loaded when it is asked for. The things it reads lead back to this script.
	var card: Dictionary = load("res://scenes/friends/friend_facts.gd").mine()
	card["kind"] = "card_give"
	card["to_av"] = asker
	card["from_av"] = ToonRoster.avatar_id()
	_send(card)


func _relay_chat(msg: Dictionary, from_peer: int) -> void:
	var the_whisper := String(msg.get("kind", "")) == "whisper"
	for peer in _each_peer():
		if peer == from_peer:
			continue
		var state := ToonNet.latest("toon:%d" % peer)
		if state.is_empty():
			continue
		var their_av := int(state.get("av", 0))
		if the_whisper:
			if their_av != int(msg.get("to_av", 0)):
				continue
		else:
			if int(state.get("district", -99)) != int(msg.get("district", -1)):
				continue
			if String(state.get("place", "")) != String(msg.get("place", "")):
				continue
		_tell(peer, msg.duplicate())


func share_unite(menu: int, item: int, origin: Vector3) -> void:
	_send({
		"kind": "unite",
		"menu": menu,
		"item": item,
		"x": origin.x,
		"y": origin.y,
		"z": origin.z,
		"from_av": ToonRoster.avatar_id(),
		"place": _place(),
		"district": ToonNet.district_id(),
	})


func _relay_unite(msg: Dictionary, from_peer: int) -> void:
	for peer in _each_peer():
		if peer == from_peer:
			continue
		var state := ToonNet.latest("toon:%d" % peer)
		if state.is_empty():
			continue
		if int(state.get("district", -99)) != int(msg.get("district", -1)):
			continue
		if String(state.get("place", "")) != String(msg.get("place", "")):
			continue
		_tell(peer, msg.duplicate())


func _receive_unite(msg: Dictionary) -> void:
	if int(msg.get("from_av", 0)) == ToonRoster.avatar_id():
		return
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var body := _find_actor(tree.root, ToonRoster.avatar_id())
	var origin := Vector3(float(msg.get("x", 0.0)), float(msg.get("y", 0.0)), float(msg.get("z", 0.0)))
	var close := body != null and body.global_position.distance_to(origin) < _UNITE_RADIUS
	var speaker := _find_actor(tree.root, int(msg.get("from_av", 0)))
	var rewards = load("res://scenes/cog_hq/boss_rewards.gd")
	if rewards == null:
		return
	rewards.receive_unite(int(msg.get("menu", 0)), int(msg.get("item", 0)), speaker, close)


func _relay_invite(msg: Dictionary, from_peer: int) -> void:
	var to_av := int(msg.get("to_av", 0))
	var dest := _peer_of(to_av)
	var called := _name_of(to_av)
	if dest <= 0:
		_tell(from_peer, {"kind": "note", "text": "%s went away." % called})
		return
	var context := _take_context()
	_invites[context] = {
		"from_peer": from_peer,
		"from_av": int(msg.get("from_av", 0)),
		"from_name": String(msg.get("from_name", "Toon")),
		"to_av": to_av,
		"to_peer": dest,
		"to_name": called,
	}
	_tell(from_peer, {"kind": "note", "text": "Asking %s to be your friend." % called})
	_tell(dest, {
		"kind": "invited",
		"from_av": int(msg.get("from_av", 0)),
		"from_name": String(msg.get("from_name", "Toon")),
		"context": context,
	})


func _relay_answer(msg: Dictionary, from_peer: int) -> void:
	var context := int(msg.get("context", 0))
	var pending: Variant = _invites.get(context, {})
	if not (pending is Dictionary) or (pending as Dictionary).is_empty():
		return
	var the_invite: Dictionary = pending
	_invites.erase(context)
	if int(the_invite.get("to_peer", 0)) != from_peer and int(the_invite.get("to_av", 0)) != int(msg.get("from_av", 0)):
		return
	var from_av := int(the_invite.get("from_av", 0))
	var to_av := int(the_invite.get("to_av", 0))
	var from_name := String(the_invite.get("from_name", "Toon"))
	var to_name := String(the_invite.get("to_name", "Toon"))
	if not bool(msg.get("yes", false)):
		var reason := String(msg.get("reason", "no"))
		var line := "%s said no, thank you." % to_name
		if reason == "full":
			line = "%s has too many friends already!" % to_name
		elif reason == "busy":
			line = "%s is busy right now; try again later." % to_name
		_tell(int(the_invite.get("from_peer", 0)), {"kind": "note", "text": line})
		return
	_give_friend(int(the_invite.get("from_peer", 0)), from_av, to_av, to_name, false, "You are now friends with %s!" % to_name)
	_give_friend(from_peer, to_av, from_av, from_name, false, "You are now friends with %s!" % from_name)


func _mint_secret(msg: Dictionary, from_peer: int) -> void:
	var av := int(msg.get("from_av", 0))
	var today := _today()
	var made: Dictionary = _made.get(av, {})
	var count := int(made.get("count", 0)) if String(made.get("day", "")) == today else 0
	if count >= _CODES_PER_DAY:
		_tell(from_peer, {"kind": "secret_note", "text": _TOO_MANY_CODES})
		return
	count += 1
	_made[av] = {"day": today, "count": count}
	var code := _fresh_code()
	_codes.append({
		"code": code,
		"av": av,
		"name": String(msg.get("from_name", "Toon")),
		"expires": int(Time.get_unix_time_from_system()) + _CODE_LIFE,
		"used": false,
	})
	_tell(from_peer, {"kind": "secret_code", "code": code})


func _try_secret(msg: Dictionary, from_peer: int) -> void:
	var wanted := _normalize(String(msg.get("code", "")))
	var redeemer := int(msg.get("from_av", 0))
	var redeemer_name := String(msg.get("from_name", "Toon"))
	if wanted == "":
		_tell(from_peer, {"kind": "secret_note", "text": _UNKNOWN})
		return
	for item in _codes:
		var secret: Dictionary = item
		if _normalize(String(secret.get("code", ""))) != wanted:
			continue
		if bool(secret.get("used", false)) or int(secret.get("expires", 0)) < int(Time.get_unix_time_from_system()):
			_tell(from_peer, {"kind": "secret_note", "text": _UNKNOWN})
			return
		var the_owner := int(secret.get("av", 0))
		var owner_name := String(secret.get("name", "Toon"))
		secret["used"] = true
		if the_owner == redeemer:
			_tell(from_peer, {"kind": "secret_note", "text": _OWN_CODE})
			return
		_give_friend(from_peer, redeemer, the_owner, owner_name, true, "You are now True Friends with %s!" % owner_name)
		_give_friend(_peer_of(the_owner), the_owner, redeemer, redeemer_name, true, "You are now True Friends with %s!" % redeemer_name)
		return
	_tell(from_peer, {"kind": "secret_note", "text": _UNKNOWN})


func _relay_unfriend(msg: Dictionary) -> void:
	var to_av := int(msg.get("to_av", 0))
	var note := {
		"kind": "drop",
		"av": int(msg.get("from_av", 0)),
		"name": String(msg.get("from_name", "Toon")),
	}
	var peer := _peer_of(to_av)
	if peer <= 0:
		_queue(to_av, note)
		return
	_tell(peer, note)


func _give_friend(peer: int, _host_av: int, other_av: int, other_name: String, true_friend: bool, text: String) -> void:
	var note := {
		"kind": "befriend",
		"av": other_av,
		"name": other_name,
		"true_friend": true_friend,
		"text": text,
	}
	if peer <= 0:
		_queue(_host_av, note)
		return
	_tell(peer, note)


func _queue(av: int, msg: Dictionary) -> void:
	if av <= 0:
		return
	var pile: Array = _later.get(av, [])
	pile.append(msg)
	_later[av] = pile


func _tell(peer: int, msg: Dictionary) -> void:
	if peer <= 0:
		return
	if peer == ToonNet.peer_id():
		_show(msg)
		return
	_social_down.rpc_id(peer, msg)


func _show(msg: Dictionary) -> void:
	var kind := String(msg.get("kind", ""))
	if bool(msg.get("notice", false)):
		_show_notice(String(msg.get("text", "")))
	elif kind == "say" or kind == "whisper":
		_show_chat(msg)
	elif kind == "unite":
		_receive_unite(msg)
	elif kind == "help":
		var asker := int(msg.get("from_av", 0))
		if FriendsBook.has_id("av:%d" % asker) and not FriendsBook.ignored_av(asker):
			heard.emit(String(msg.get("from_name", "Toon")), "I need help in battle!", true)
			called_for_help.emit(asker, String(msg.get("from_name", "Toon")))
	elif kind == "note":
		invite_note.emit(String(msg.get("text", "")))
	elif kind == "invited":
		invited.emit(int(msg.get("from_av", 0)), String(msg.get("from_name", "Toon")), int(msg.get("context", 0)))
	elif kind == "befriend":
		var added := FriendsBook.add_avatar(int(msg.get("av", 0)), String(msg.get("name", "Toon")), bool(msg.get("true_friend", false)))
		var line := String(msg.get("text", ""))
		if not added:
			line = _LIST_FULL
		invite_note.emit(line)
	elif kind == "secret_code":
		secret_code.emit(String(msg.get("code", "")))
	elif kind == "secret_note":
		secret_note.emit(String(msg.get("text", "")))
	elif kind == "drop":
		dropped_friend.emit(int(msg.get("av", 0)))
	elif kind == "card_pull":
		_answer_card(int(msg.get("to_av", 0)))
	elif msg.get("walker") is Dictionary:
		get_tree().call_group("classic_roam", "hear_walker", msg["walker"])
	elif kind == "card_give" or kind == "card_fail":
		card_ready.emit(msg)
	elif kind == "guild":
		_show_guild(msg)
	elif kind == "party":
		_show_party(msg)
	elif kind == "group":
		var news := _GROUP_BOOK.receive(msg)
		if news != "":
			_side_note(news, int(msg.get("av", 0)))
	elif kind == "code":
		(load(_CODE_BOOK) as GDScript).call("receive", msg)
	elif kind == "bug":
		var line := String((load(_BUG_MAIL) as GDScript).call("receive", msg))
		if line != "":
			_side_note(line, 0)
	elif kind == "present":
		_show_present(msg)
	elif kind == "slots":
		(load(_SIGN) as GDScript).call("receive", msg)


## Makes, lists and stops codes. Only the server has them.
func order_code(words: String) -> String:
	return String(_vault().call("order", words))


## "tt reports".
func order_bugs(words: String) -> String:
	return String(_bugs().call("order", words))


func _bugs() -> Object:
	if _box_of_bugs == null:
		_box_of_bugs = (load(_BUG_BOX) as GDScript).new(self)
	return _box_of_bugs


func _vault() -> Object:
	if _vault_of_codes == null:
		_vault_of_codes = (load(_CODES) as GDScript).new(self)
	return _vault_of_codes


func _show_present(msg: Dictionary) -> void:
	var line := String((load(_GIFT_BOOK) as GDScript).call("receive", msg))
	gift_told.emit(msg)
	if line != "":
		var gift := String(msg.get("do", "")) == "gift"
		_side_note(line, int(msg.get("from_av" if gift else "to_av", 0)))


func _show_guild(msg: Dictionary) -> void:
	var what := String(msg.get("do", ""))
	if what == "say":
		var from_av := int(msg.get("from_av", 0))
		if FriendsBook.ignored_av(from_av):
			return
		var clear := bool(msg.get("speedchat", false)) or FriendsBook.true_friend_of(from_av)
		guild_heard.emit(String(msg.get("from_name", "Toon")), String(msg.get("text", "")) if clear else _garble())
	elif what == "invited" or what == "note":
		guild_asked.emit(msg)
	else:
		var line := _GUILD_BOOK.receive(msg)
		if line != "":
			_show_banner(line)


func _show_party(msg: Dictionary) -> void:
	var line := _PARTY_BOOK.receive(msg)
	var party: Dictionary = msg.get("party", {})
	var host := int(party.get("av", 0))
	var what := String(msg.get("do", ""))
	if what == "started" and bool(msg.get("mine", false)):
		_show_banner("Your party has started! Walk to a Party Gate to go there.")
	elif (what == "started" or what == "invited") and not FriendsBook.ignored_av(host):
		_side_note(("%s's party has started! Go to a Party Gate to join in." if what == "started" else "%s invited you to a party! Look at the Events page of your book.") % String(party.get("name", "A Toon")), host)
	elif what == "note":
		_side_note(line, 0)
	elif line != "":
		_show_banner(line)
	party_told.emit(msg)


func _show_banner(text: String) -> void:
	var chat := get_tree().root.find_child("SpeedChat", true, false)
	var hud := chat.get_parent() as CanvasLayer if chat != null else null
	if hud != null:
		preload("res://scenes/chat/game_notice.gd").tell(hud, text)


## LocalToon.setSystemMessage. A small box at the side of the screen, and a line in the chat log.
func _side_note(text: String, av: int) -> void:
	if _side == null:
		_side = preload("res://scenes/friends/side_note.gd").new()
		_side.name = "SideNotes"
		add_child(_side)
	_side.call("tell", text, av)
	chime(SYSTEM_SOUND)
	var chat := get_tree().root.find_child("SpeedChat", true, false)
	if chat != null and chat.has_method("log_game_line"):
		chat.call("log_game_line", text)


## LocalToon.displayWhisper. A whisper has its own sound, and a line from the game has another.
func chime(path: String) -> void:
	if _bell == null:
		_bell = ToonAudio.effect_player()
		add_child(_bell)
	_bell.stream = load(path) as AudioStream
	_bell.play()


func _show_chat(msg: Dictionary) -> void:
	var from_av := int(msg.get("from_av", 0))
	if from_av == ToonRoster.avatar_id() or FriendsBook.ignored_av(from_av):
		return
	if bool(msg.get("visit", false)):
		_side_note("%s is coming to visit you." % String(msg.get("from_name", "Toon")), from_av)
		return
	var the_whisper := String(msg.get("kind", "")) == "whisper"
	if the_whisper and not FriendsBook.has_id("av:%d" % from_av) and not _GUILD_BOOK.has(from_av):
		return
	if not the_whisper and bool(msg.get("silent", false)):
		var mover := _find_actor(get_tree().root, from_av)
		if mover != null and mover.has_method("play_emote"):
			mover.call("play_emote", int(msg.get("emote", -1)))
			emoted.emit(String(msg.get("from_name", "Toon")), int(msg.get("emote", -1)))
		return
	var text := String(msg.get("text", ""))
	if not bool(msg.get("speedchat", false)) and not FriendsBook.true_friend_of(from_av):
		text = _garble()
	var called := String(msg.get("from_name", "Toon"))
	if the_whisper:
		chime(WHISPER_SOUND)
	else:
		get_tree().call_group("classic_roam", "toon_spoke", from_av)
		# The salute has words as well, and the log tells about both.
		if _CLOSET.EMOTE_LINES.has(int(msg.get("emote", -1))):
			emoted.emit(String(msg.get("from_name", "Toon")), int(msg["emote"]))
		_bubble(from_av, text, bool(msg.get("speedchat", false)), int(msg.get("emote", -1)))
	heard.emit(called, text, the_whisper)


func _bubble(av: int, text: String, speedchat: bool, emote: int = -1) -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var actor := _find_actor(tree.root, av)
	if actor == null:
		return
	var kind := "plus"
	if speedchat:
		kind = "speed"
	actor.set_meta("chat_line", text)
	actor.set_meta("chat_kind", kind)
	actor.set_meta("chat_until", Time.get_ticks_msec() + maxi(2800, text.length() * 45))
	ToonSpeech.speak(actor, text)
	if emote >= 0 and actor.has_method("play_emote"):
		actor.call("play_emote", emote)


func _find_actor(node: Node, av: int) -> Node3D:
	if node is Node3D and int(node.get_meta("av", 0)) == av:
		return node as Node3D
	for child in node.get_children():
		var found := _find_actor(child, av)
		if found != null:
			return found
	return null


func _each_peer() -> Array[int]:
	var ids: Array[int] = []
	if multiplayer.multiplayer_peer == null:
		return ids
	ids.append(1)
	for peer in multiplayer.get_peers():
		ids.append(int(peer))
	return ids


func _peer_of(av: int) -> int:
	if av <= 0:
		return 0
	for channel in ToonNet.channels("toon:"):
		var state := ToonNet.latest(channel)
		if int(state.get("av", 0)) == av:
			return channel.trim_prefix("toon:").to_int()
	return 0


func _name_of(av: int) -> String:
	var state := lookup(av)
	var called := String(state.get("name", "")).strip_edges()
	if called == "":
		return "Toon"
	return called


func _my_name() -> String:
	var style := ToonRoster.selected_style()
	if style == null:
		return "Toon"
	return style.display_name()


func _place() -> String:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return ""
	return preload("res://scenes/estate/estate_visit.gd").place_key(tree.current_scene.scene_file_path)


func _take_context() -> int:
	_context += 1
	return _context


func _today() -> String:
	var now: Dictionary = Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(now.get("year", 0)), int(now.get("month", 0)), int(now.get("day", 0))]


func _fresh_code() -> String:
	var first := ""
	var second := ""
	for _i in 4:
		first += _LETTERS[randi() % _LETTERS.length()]
		second += _LETTERS[randi() % _LETTERS.length()]
	return "TT " + first + " " + second


func _normalize(code: String) -> String:
	var cleaned := ""
	for piece in code.to_upper().split(" ", false):
		if cleaned != "":
			cleaned += " "
		cleaned += piece
	return cleaned


func _garble() -> String:
	var words := randi_range(1, 7)
	var text := ""
	for index in words:
		if index > 0:
			text += " "
		text += "blah"
	return text
