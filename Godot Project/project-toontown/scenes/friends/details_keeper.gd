extends RefCounted

## The server's copy of every Toon's Details, so a friend's page is right up to date also
## when they are away. Each game sends its own in when something changes (friend_memory.gd).
## One small file for each Toon in user://toon_details. Messages travel through
## toon_social.gd. What they say is checked by friend_facts.gd where it is shown.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _MEMORY := preload("res://scenes/friends/friend_memory.gd")
const _FOLDER := "user://toon_details/"
## Milliseconds between two from the same player.
const _SOONEST := 1500

var _last: Dictionary[int, int] = {}


## Only for the Toon this player is in the game with.
func keep(msg: Dictionary, av: int, peer: int) -> void:
	var now := Time.get_ticks_msec()
	if av <= 0 or now - _last.get(peer, -_SOONEST) < _SOONEST:
		return
	_last[peer] = now
	if _last.size() > 500:
		for old: int in _last.keys():
			if now - _last[old] > 600000:
				_last.erase(old)
	var card := _MEMORY.parts_of(msg)
	var text := JSON.stringify({"card": card, "seen": int(Time.get_unix_time_from_system())})
	if card.is_empty() or text.length() > _MEMORY.LONGEST:
		return
	DirAccess.make_dir_recursive_absolute(_FOLDER)
	_SAFE.write_soon(_path(av), text)


## The answer for somebody who is asking about a Toon who is away. Empty when there is none.
func answer(av: int) -> Dictionary:
	if av <= 0 or not _SAFE.has(_path(av)):
		return {}
	var found: Variant = JSON.parse_string(_SAFE.read(_path(av)))
	if not found is Dictionary or not (found as Dictionary).get("card") is Dictionary:
		return {}
	var card: Dictionary = found["card"]
	card["kind"] = "card_give"
	card["from_av"] = av
	# The two clocks may not agree, so this says how long ago it was.
	card["ago"] = maxi(int(Time.get_unix_time_from_system()) - int((found as Dictionary).get("seen", 0)), 0)
	return card


func _path(av: int) -> String:
	return "%s%d.json" % [_FOLDER, av]
