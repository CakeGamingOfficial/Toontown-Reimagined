extends RefCounted

## What belongs to a Toon is saved under the Toon's own number, not under the seat they sit in.
##
## These saves used to go by seat, in files such as jellybeans.json. Those files are left just as
## they were, and everything new goes to jellybeans_by_id.json. So an older version of the game
## still opens, and still has each Toon as they were before the change. A Toon whose number is not
## in the new file yet takes what the old file has for their seat.

const _SAFE := preload("res://scenes/net/safe_file.gd")
## Every save that used to go by seat.
const FILES: Array[String] = [
	"user://toon_loadout.json", "user://toon_tasks.json", "user://jellybeans.json",
	"user://fish_tank.json", "user://doodle.json", "user://garden.json",
	"user://slots.json", "user://know_how.json",
]


static func path_for(old_path: String) -> String:
	return old_path.trim_suffix(".json") + "_by_id.json"


## What is saved for the Toon in this seat. Empty for a new Toon, and for an empty seat.
static func row(old_path: String, seat: int) -> Dictionary:
	return _find(_toons(old_path), old_path, seat)


## The same for all six seats, in order.
static func rows(old_path: String) -> Array[Dictionary]:
	var toons := _toons(old_path)
	var found: Array[Dictionary] = []
	for seat: int in ToonRoster.SLOT_COUNT:
		found.append(_find(toons, old_path, seat))
	return found


static func keep(old_path: String, seat: int, what: Dictionary, soon := true) -> bool:
	return keep_all(old_path, {seat: what}, soon)


## Rows by seat. Toons who are not among them keep what they have, and an empty seat saves nothing.
static func keep_all(old_path: String, by_seat: Dictionary, soon := true) -> bool:
	var toons := _toons(old_path)
	var any := false
	for seat: int in by_seat:
		var who := _who(seat)
		if not who.is_empty():
			toons[who] = by_seat[seat]
			any = true
	return any and _store(old_path, toons, soon)


## A Toon was just made here. They start with nothing, whatever the old files have for this seat.
static func begin(av_id: int) -> void:
	for old_path: String in FILES:
		var toons := _toons(old_path)
		if av_id > 0 and not toons.has(str(av_id)):
			toons[str(av_id)] = {}
			_store(old_path, toons, true)


## A Toon was deleted, and everything of theirs goes too.
static func forget(av_id: int) -> void:
	for old_path: String in FILES:
		var toons := _toons(old_path)
		if av_id > 0 and toons.erase(str(av_id)):
			_store(old_path, toons, true)


static func _who(seat: int) -> String:
	var style := ToonRoster.get_slot(seat)
	return str(style.av_id) if style != null and style.av_id > 0 else ""


static func _find(toons: Dictionary, old_path: String, seat: int) -> Dictionary:
	var who := _who(seat)
	if who.is_empty():
		return {}
	if toons.get(who) is Dictionary:
		return toons[who]
	var stored: Variant = _parse(old_path).get("slots")
	if stored is Array and seat < (stored as Array).size() and stored[seat] is Dictionary:
		return stored[seat]
	return {}


static func _toons(old_path: String) -> Dictionary:
	var found: Variant = _parse(path_for(old_path)).get("toons")
	return found if found is Dictionary else {}


static func _parse(path: String) -> Dictionary:
	if not _SAFE.has(path):
		return {}
	var text := _SAFE.read(path)
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	return parsed if parsed is Dictionary else {}


static func _store(old_path: String, toons: Dictionary, soon: bool) -> bool:
	var text := JSON.stringify({"toons": toons})
	return _SAFE.write_soon(path_for(old_path), text) if soon else _SAFE.write(path_for(old_path), text)
