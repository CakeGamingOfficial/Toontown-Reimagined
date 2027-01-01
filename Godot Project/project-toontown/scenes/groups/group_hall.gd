extends RefCounted

## The district's list of groups looking for more Toons. Nothing is kept when it closes. Every
## rule is checked here, because a changed game could ask for anything. Messages travel through
## toon_social.gd with the kind "group" and a "do". The game's own side is group_book.gd.

const _LIST := preload("res://scenes/groups/group_list.gd")
const _TICK := 0.5
## A Toon who drops out has this long to come back.
const _GRACE := 120.0
## A game with the finder open asks again well before this runs out.
const _WATCH := 14.0
const _MOST_GROUPS := 120
## How long before one Toon can start another group.
const _REST := 4.0

var _social: ToonSocial
var _groups: Array[Dictionary] = []
var _next := 1
var _look_in := 0.0
var _stale := false
## Peers with the finder open, and until when.
var _watching: Dictionary[int, float] = {}
var _rested: Dictionary[int, float] = {}


func _init(social: ToonSocial) -> void:
	_social = social


func tick(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = _TICK
	_drop_away()
	if not _stale:
		return
	_stale = false
	var told: Dictionary[int, bool] = {}
	for peer: int in _watching:
		told[peer] = true
	for group: Dictionary in _groups:
		for member: Dictionary in group["members"]:
			told[_peer(int(member["av"]))] = true
	for peer: int in told:
		_send_state(peer)


func handle(msg: Dictionary, peer: int) -> void:
	var av := _av_of(peer)
	if av <= 0:
		return
	var mine := _group_of(av)
	var lead := not mine.is_empty() and _leader(mine) == av
	match String(msg.get("do", "")):
		"look":
			_watching[peer] = ToonNet.now() + _WATCH
			_send_state(peer)
		"get":
			_send_state(peer)
		"make":
			_make(av, peer, msg)
		"join":
			_join(av, peer, int(msg.get("id", 0)))
		"leave":
			if not mine.is_empty():
				_take_out(mine, av)
				_say(mine, "%s left your group." % _name(av), av)
				_send_state(peer)
		"kick":
			var who := int(msg.get("av", 0))
			if lead and who != av and _has(mine, who):
				_take_out(mine, who)
				(mine["out"] as Array).append(who)
				_note(who, "You were taken out of the %s group." % _title(mine))
				_send_state(_peer(who))
		"close":
			if lead:
				_say(mine, "The %s group is closed." % _title(mine), av)
				_shut(mine)
		"ready":
			for member: Dictionary in mine.get("members", []):
				if int(member["av"]) == av:
					member["ready"] = bool(msg.get("on", false))
					_stale = true
		"mode":
			if lead and _LIST.has_mode(String(mine["what"])):
				mine["hard"] = bool(msg.get("on", false))
				_stale = true
				_say(mine, "Your group is in %s now." % ("Hard Mode" if bool(mine["hard"]) else "standard mode"), av)
		"note":
			var note := int(msg.get("note", 0))
			if lead and note >= 0 and note < _LIST.NOTES.size():
				mine["note"] = note
				_stale = true


func _make(av: int, peer: int, msg: Dictionary) -> void:
	var row := _LIST.find(String(msg.get("what", "")))
	var now := ToonNet.now()
	if row.is_empty() or not _group_of(av).is_empty() or _groups.size() >= _MOST_GROUPS or now < _rested.get(av, 0.0):
		_send_state(peer)
		return
	_rested[av] = now + _REST
	_groups.append({
		"id": _next, "what": row["id"], "note": clampi(int(msg.get("note", 0)), 0, _LIST.NOTES.size() - 1),
		"laff": clampi(int(msg.get("laff", 0)), 0, 200), "at": now, "out": [], "full": false,
		"hard": bool(msg.get("hard", false)) and _LIST.has_mode(String(row["id"])),
		"members": [_member(av)],
	})
	_next += 1
	_stale = true
	_look_in = 0.0


func _join(av: int, peer: int, id: int) -> void:
	var why := ""
	var found: Dictionary = {}
	for group: Dictionary in _groups:
		if int(group["id"]) == id:
			found = group
	if found.is_empty():
		why = "That group is gone."
	elif not _group_of(av).is_empty():
		why = "You are already in a group."
	elif (found["out"] as Array).has(av):
		why = "The leader took you out of that group."
	elif (found["members"] as Array).size() >= _room(found):
		why = "That group is full."
	elif int(_state(av).get("max_hp", 999)) < int(found["laff"]):
		why = "That group is for Toons with %d laff or more." % int(found["laff"])
	if why != "":
		_social._tell(peer, {"kind": "group", "do": "note", "text": why, "av": 0})
		_send_state(peer)
		return
	(found["members"] as Array).append(_member(av))
	_say(found, "%s joined your %s group!" % [_name(av), _title(found)], av)
	if (found["members"] as Array).size() >= _room(found) and not bool(found["full"]):
		found["full"] = true
		_say(found, "Your %s group is full. Time to meet up!" % _title(found), 0)
	_stale = true
	_look_in = 0.0


## A Toon who logged out is dropped once their time is up.
func _drop_away() -> void:
	var now := ToonNet.now()
	for peer: int in _watching.keys():
		if _watching[peer] < now:
			_watching.erase(peer)
	for index: int in range(_groups.size() - 1, -1, -1):
		var group := _groups[index]
		for member: Dictionary in (group["members"] as Array).duplicate():
			var here := _peer(int(member["av"])) > 0
			if here:
				if float(member["gone"]) > 0.0:
					_stale = true
				member["gone"] = 0.0
			elif float(member["gone"]) <= 0.0:
				member["gone"] = now
				_stale = true
			elif now - float(member["gone"]) > _GRACE:
				_take_out(group, int(member["av"]))
				_say(group, "%s left your group." % String(member["name"]), 0)


func _take_out(group: Dictionary, av: int) -> void:
	var led := _leader(group) == av
	var members: Array = group["members"]
	for index: int in range(members.size() - 1, -1, -1):
		if int((members[index] as Dictionary)["av"]) == av:
			members.remove_at(index)
	group["full"] = false
	_stale = true
	if members.is_empty():
		_groups.erase(group)
	elif led:
		# Somebody who is here leads next, if anybody is.
		for index: int in members.size():
			if float((members[index] as Dictionary)["gone"]) <= 0.0:
				members.push_front(members.pop_at(index))
				break
		_note(_leader(group), "You lead the %s group now." % _title(group))


func _shut(group: Dictionary) -> void:
	var peers: Array[int] = []
	for member: Dictionary in group["members"]:
		peers.append(_peer(int(member["av"])))
	_groups.erase(group)
	_stale = true
	for peer: int in peers:
		_send_state(peer)


func _member(av: int) -> Dictionary:
	return {"av": av, "name": _name(av), "ready": false, "gone": 0.0}


static func _leader(group: Dictionary) -> int:
	return int(((group["members"] as Array)[0] as Dictionary)["av"]) if not (group["members"] as Array).is_empty() else 0


static func _has(group: Dictionary, av: int) -> bool:
	return (group.get("members", []) as Array).any(func(member: Dictionary) -> bool: return int(member["av"]) == av)


func _group_of(av: int) -> Dictionary:
	for group: Dictionary in _groups:
		if _has(group, av):
			return group
	return {}


## Who leads the group this Toon is in, or 0 without one.
func leader_of(av: int) -> int:
	var group := _group_of(av)
	return _leader(group) if not group.is_empty() else 0


## 1 when this Toon's group is set to Hard Mode, 0 for standard, and -1 when nobody set it.
func mode_of(av: int) -> int:
	var group := _group_of(av)
	return int(bool(group["hard"])) if not group.is_empty() and _LIST.has_mode(String(group["what"])) else -1


func _room(group: Dictionary) -> int:
	return int(_LIST.find(String(group["what"])).get("most", 4))


func _title(group: Dictionary) -> String:
	return String(_LIST.find(String(group["what"])).get("name", "Toon"))


func _state(av: int) -> Dictionary:
	return ToonSocial.lookup(av)


func _name(av: int) -> String:
	return _social._name_of(av) if ToonNet.networked() else _social._my_name()


func _peer(av: int) -> int:
	return _social._peer_of(av) if ToonNet.networked() else ToonNet.peer_id()


func _av_of(peer: int) -> int:
	return int(ToonNet.latest("toon:%d" % peer).get("av", 0)) if ToonNet.networked() else ToonRoster.avatar_id()


func _note(av: int, text: String, about := 0) -> void:
	_social._tell(_peer(av), {"kind": "group", "do": "note", "text": text, "av": about})


## To everyone in a group but the Toon it is about.
func _say(group: Dictionary, text: String, about: int) -> void:
	for member: Dictionary in group["members"]:
		if int(member["av"]) != about:
			_note(int(member["av"]), text, about)


func _send_state(peer: int) -> void:
	if peer <= 0:
		return
	var av := _av_of(peer)
	var shown: Array[Dictionary] = []
	for group: Dictionary in _groups:
		if not _watching.has(peer) and not _has(group, av):
			continue
		var card := group.duplicate(true)
		card.erase("out")
		shown.append(card)
	_social._tell(peer, {"kind": "group", "do": "state", "av": av, "groups": shown})
