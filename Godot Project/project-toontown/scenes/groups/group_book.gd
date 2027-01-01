extends RefCounted

## What this game knows about groups looking for Toons. The district keeps the real list, in
## group_hall.gd. All of it only comes while the Group Finder is open, and this Toon's own
## group always does.

const _LIST := preload("res://scenes/groups/group_list.gd")
const _AGAIN := 5000

static var _groups: Array = []
static var _for := ""
static var _asked_at := -100000
static var _asks := 0
static var _answered := false


static func _who() -> String:
	return "%d:%d" % [ToonRoster.avatar_id(), ToonNet.peer_id()]


static func groups() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if _for == _who():
		found.assign(_groups.filter(func(group: Dictionary) -> bool: return not FriendsBook.ignored_av(leader(group))))
	return found


static func mine() -> Dictionary:
	if _for == _who():
		for group: Dictionary in _groups:
			if has(group, ToonRoster.avatar_id()):
				return group
	return {}


static func has(group: Dictionary, av: int) -> bool:
	return (group.get("members", []) as Array).any(func(member: Dictionary) -> bool: return int(member["av"]) == av)


static func leader(group: Dictionary) -> int:
	var members: Array = group.get("members", [])
	return int((members[0] as Dictionary)["av"]) if not members.is_empty() else 0


static func known() -> bool:
	return _answered and _for == _who()


## The district has not said anything, so it is one from before this.
static func silent() -> bool:
	return not known() and _asks >= 3


## Keeps the list coming while the finder is open.
static func look(now := false) -> void:
	if _for != _who():
		_for = _who()
		_groups = []
		_answered = false
		_asks = 0
	if not now and Time.get_ticks_msec() - _asked_at < (_AGAIN if _answered else 1500):
		return
	_asked_at = Time.get_ticks_msec()
	_asks += 1
	send("look")


static func send(what: String, more: Dictionary = {}) -> void:
	var social := ToonSocial.live()
	if social == null:
		return
	var msg := {"kind": "group", "do": what}
	msg.merge(more)
	if ToonNet.networked():
		social._send(msg)
	else:
		social._handle(msg, ToonNet.peer_id())


## A message from the district. The answer is what to put at the side of the screen, if anything.
static func receive(msg: Dictionary) -> String:
	match String(msg.get("do", "")):
		"state":
			if int(msg.get("av", 0)) == ToonRoster.avatar_id():
				_for = _who()
				_groups = msg.get("groups", [])
				_answered = true
		"note":
			return String(msg.get("text", ""))
	return ""


## Members of this Toon's group standing in the same place, by peer.
static func beside() -> Array[int]:
	var found: Array[int] = []
	var me := ToonNet.latest("toon:%d" % ToonNet.peer_id())
	for channel: String in ToonNet.channels("toon:"):
		var state := ToonNet.latest(channel)
		var peer := channel.trim_prefix("toon:").to_int()
		if peer != ToonNet.peer_id() and has(mine(), int(state.get("av", 0))) and String(state.get("place", "")) == String(me.get("place", "?")) and int(state.get("district", -1)) == int(me.get("district", -2)):
			found.append(peer)
	return found
