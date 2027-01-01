extends "res://scenes/resistance/resistance_toon.gd"

## The two Toons at the Guild Desk. They walk through their lines like the other Toons who
## stand around, then open a question in the friends list's own cards.

const _BOOK := preload("res://scenes/guilds/guild_book.gd")
const FOUNDER := 0
const PERKS := 1
## name, head, torso, legs, gender, fur, glove, shirt, shirt color, bottoms, their color, worn.
const _LOOKS: Array[Array] = [
	["bss", "ms", "l", "m", 9, 0, 3, 13, 0, 9, {"hat": 110, "glasses": 201}],
	["csl", "md", "m", "f", 20, 0, 5, 5, 1, 3, {"hat": 107}],
]

var _job := FOUNDER


func work(called: String, job: int, heading: float) -> void:
	_job = job
	_home = heading
	# Quill is behind the desk, so he calls out from farther off.
	_reach = 7.0 if job == FOUNDER else 3.8
	var look: Array = _LOOKS[job]
	var style := ToonStyle.new()
	style.first_name = called
	style.head = String(look[0])
	style.torso = String(look[1])
	style.legs = String(look[2])
	style.gender = String(look[3])
	style.head_color = int(look[4])
	style.arm_color = int(look[4])
	style.leg_color = int(look[4])
	style.glove_color = int(look[5])
	style.top_tex = int(look[6])
	style.top_color = int(look[7])
	style.bot_tex = int(look[8])
	style.bot_color = int(look[9])
	_actor = ToonActor.new()
	_actor.name = called
	_actor.set_meta("called", called)
	_actor.ready.connect(func() -> void:
		_NPC_LOOKS.show(_actor, style, "guild.quill" if job == FOUNDER else "guild.patty", look[10] as Dictionary), CONNECT_ONE_SHOT)
	add_child(_actor)
	_turn(heading)
	_shape()


func _lines() -> PackedStringArray:
	if _job == PERKS:
		if _BOOK.called() == "":
			return ["Hi there! I sell boosters to guilds.", "Come back when you are in one. Quill can help you start your own!"]
		return ["Hi there! Boosters make everyone in your guild earn double for a while.", "The time only counts down while you are playing, and you can add more whenever you like!"]
	var guild := _BOOK.called()
	if guild != "":
		return ["Welcome back! I hope %s is having a Toontastic time." % guild, "To see your guild, open your Friends list and press Guild."]
	if not ToonNet.networked():
		return ["Guilds are for Toons who play together. Come see me when you are playing online!"]
	if not _BOOK.known():
		return ["My ink isn't dry yet! Come back in a moment."]
	var lines: PackedStringArray = ["Welcome to the Guild Desk! A guild is a club for you and your friends.", "Starting one costs %d jellybeans." % _BOOK.PRICE]
	if not _can_pay():
		lines.append("You don't have enough yet. Come back when you do!")
	return lines


func _can_pay() -> bool:
	return _BOOK.my_beans() >= _BOOK.PRICE


func _talk(toon: Node) -> void:
	_talker = self
	_face_player()
	var stayed := true
	for line: String in _lines():
		stayed = await toon.call("chat_line", _actor, line, _reach + _LEAVE)
		if not is_inside_tree():
			return
		if not stayed:
			break
	if is_instance_valid(toon):
		toon.call("end_chat", _actor)
	_talker = null
	_turn(_home)
	if not stayed or not is_instance_valid(toon):
		return
	var hud := toon.call("_hud") as Node
	var friends := hud.get_node_or_null("FriendsList") if hud != null else null
	if friends == null:
		return
	if _job == PERKS:
		if _BOOK.called() != "":
			friends.call("show_guild_shop")
	elif _BOOK.known() and _BOOK.mine().is_empty() and _can_pay():
		friends.call("start_guild")
