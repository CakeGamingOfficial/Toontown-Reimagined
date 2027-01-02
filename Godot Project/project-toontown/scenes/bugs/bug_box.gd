extends RefCounted

## The server's box of bug reports. Each one is a small file, with its picture beside it, in
## user://bug_reports. bug_poster.gd puts them on the owner's private GitHub page. Messages
## travel through toon_social.gd with the kind "bug". Everything in them comes from a player,
## so nothing is trusted: sizes, names and how many are all checked here.

const _MAIL := preload("res://scenes/bugs/bug_mail.gd")
const _POSTER := preload("res://scenes/bugs/bug_poster.gd")
const FOLDER := "user://bug_reports/"
const _PICTURE_MOST := 320000
## One player may send as many as the whole server takes.
const _PER_HOUR := 60
const _ALL_PER_HOUR := 60
const _HOUR := 3600
const _KEEP := 400
const _AT_ONCE := 20
const _GIVE_UP := 120
const _FACTS: Array[String] = ["Toon", "Place", "Standing at", "District", "Ping", "Speed", "Laff", "ToonTasks", "Game files", "Computer", "Window", "Playing for", "When", "Errors"]
const _TOO_MANY := "That's a lot of bug reports! This one goes out later."
const _FULL := "The bug report box is full. Yours goes out later."

var _social: ToonSocial
var _coming: Dictionary[int, Dictionary] = {}
## When each player sent one. The key is where they connect from, and it is never saved.
var _sent: Dictionary[String, Array] = {}
var _all: Array[int] = []
var _poster: Node


func _init(social: ToonSocial) -> void:
	_social = social


## Starts the posting once the server is up.
func wake() -> void:
	if _poster == null and ToonNet.is_dedicated():
		_poster = _POSTER.new()
		_social.add_child(_poster)


func handle(msg: Dictionary, peer: int) -> void:
	if not ToonNet.is_dedicated():
		return
	var id := String(msg.get("id", ""))
	if not _good_id(id):
		return
	match String(msg.get("do", "")):
		"start":
			_start(id, msg, peer)
		"part":
			_part(id, msg, peer)


static func _good_id(id: String) -> bool:
	return id.length() == 24 and id.is_valid_hex_number() and not id.contains("-") and not id.contains("+")


func _start(id: String, msg: Dictionary, peer: int) -> void:
	_forget_old()
	# The answer to the last piece was lost on the way.
	if FileAccess.file_exists(FOLDER + id + ".json"):
		_tell(peer, id, "got")
		return
	var words := String(msg.get("words", "")).strip_edges().left(_MAIL.MOST_LETTERS)
	var want := int(msg.get("bytes", 0))
	var said: Variant = msg.get("info", {})
	if words == "" or want < 0 or want > _PICTURE_MOST or not (said is Dictionary):
		_tell(peer, id, "no")
		return
	if not _may(peer) or _coming.size() >= _AT_ONCE:
		_tell(peer, id, "later", _TOO_MANY)
		return
	if not _room():
		_tell(peer, id, "later", _FULL)
		return
	var info := {}
	for fact: String in _FACTS:
		if (said as Dictionary).has(fact):
			info[fact] = _MAIL.hide_names(str((said as Dictionary)[fact]).left(6000 if fact == "Errors" else 300))
	# The district knows who this is, whatever the report says.
	var state := ToonNet.latest("toon:%d" % peer)
	if int(state.get("av", 0)) > 0:
		info["Toon"] = "%s (%d)" % [String(state.get("name", "Toon")).left(60), int(state["av"])]
	_coming[peer] = {"id": id, "words": words, "info": info, "want": want, "bytes": PackedByteArray(), "at": _now()}
	_next(peer)


func _part(id: String, msg: Dictionary, peer: int) -> void:
	if not _coming.has(peer) or String(_coming[peer]["id"]) != id:
		return
	var one := _coming[peer]
	var data: Variant = msg.get("data")
	var bytes: PackedByteArray = one["bytes"]
	if not (data is PackedByteArray) or (data as PackedByteArray).is_empty() or int(msg.get("at", -1)) != bytes.size() or bytes.size() + (data as PackedByteArray).size() > int(one["want"]):
		_coming.erase(peer)
		_tell(peer, id, "no")
		return
	bytes.append_array(data)
	one["bytes"] = bytes
	one["at"] = _now()
	_next(peer)


func _next(peer: int) -> void:
	var one := _coming[peer]
	var bytes: PackedByteArray = one["bytes"]
	if bytes.size() < int(one["want"]):
		_social._tell(peer, {"kind": "bug", "do": "more", "id": one["id"], "at": bytes.size()})
		return
	_coming.erase(peer)
	var id := String(one["id"])
	if not _save(id, one):
		_tell(peer, id, "later", "The bug report could not be saved. It goes out later.")
		return
	_count(peer)
	print("Bug report %s from %s." % [id, String((one["info"] as Dictionary).get("Toon", "somebody"))])
	_tell(peer, id, "got")
	if _poster != null:
		_poster.call("hurry")


func _save(id: String, one: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var bytes: PackedByteArray = one["bytes"]
	var has_picture := bytes.size() > 3 and bytes[0] == 0xFF and bytes[1] == 0xD8 and bytes[2] == 0xFF
	if has_picture:
		var picture := FileAccess.open(FOLDER + id + ".jpg", FileAccess.WRITE)
		if picture == null:
			return false
		picture.store_buffer(bytes)
		picture.close()
	return put(id, {"words": one["words"], "info": one["info"], "picture": has_picture, "at": _now(), "posted": 0})


static func put(id: String, report: Dictionary) -> bool:
	var file := FileAccess.open(FOLDER + id + ".json.new", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	return DirAccess.rename_absolute(FOLDER + id + ".json.new", FOLDER + id + ".json") == OK


static func read(id: String) -> Dictionary:
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + id + ".json"))
	return found if found is Dictionary else {}


static func all_ids() -> Array[String]:
	var ids: Array[String] = []
	if DirAccess.dir_exists_absolute(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER):
			if file.ends_with(".json"):
				ids.append(file.get_basename())
	ids.sort()
	return ids


## Makes room by letting go of the oldest ones that are already on GitHub.
func _room() -> bool:
	var ids := all_ids()
	if ids.size() < _KEEP:
		return true
	for id: String in ids:
		if int(read(id).get("posted", 0)) != 0:
			for ending: String in [".json", ".jpg"]:
				if FileAccess.file_exists(FOLDER + id + ending):
					DirAccess.remove_absolute(FOLDER + id + ending)
			return true
	return false


func _tell(peer: int, id: String, what: String, text := "") -> void:
	_social._tell(peer, {"kind": "bug", "do": what, "id": id, "text": text})


func _from(peer: int) -> String:
	var link := _social.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var line := link.get_peer(peer) if link != null else null
	return line.get_remote_address() if line != null else str(peer)


func _may(peer: int) -> bool:
	return (_sent.get(_from(peer), []) as Array).size() < _PER_HOUR and _all.size() < _ALL_PER_HOUR


func _count(peer: int) -> void:
	var from := _from(peer)
	if not _sent.has(from):
		_sent[from] = []
	_sent[from].append(_now())
	_all.append(_now())


func _forget_old() -> void:
	var since := _now() - _HOUR
	_all.assign(_all.filter(func(at: int) -> bool: return at > since))
	for from: String in _sent.keys():
		_sent[from] = _sent[from].filter(func(at: int) -> bool: return at > since)
		if _sent[from].is_empty():
			_sent.erase(from)
	for peer: int in _coming.keys():
		if _now() - int(_coming[peer]["at"]) > _GIVE_UP:
			_coming.erase(peer)


## The answer to "tt reports", and "tt reports test" which makes one up.
func order(rest: String) -> String:
	if rest == "test":
		var made := put("%08x%016x" % [_now(), (randi() << 31) ^ randi()], {"words": "This is only a test. The bug reports work!", "info": {"Toon": "The server"}, "picture": false, "at": _now(), "posted": 0}) if DirAccess.make_dir_recursive_absolute(FOLDER) == OK else false
		if _poster != null:
			_poster.call("hurry", true)
		return "A test report is on its way. Look at the page in a few seconds." if made else "The test report could not be saved."
	var ids := all_ids()
	var waiting := ids.filter(func(id: String) -> bool: return int(read(id).get("posted", 0)) == 0).size()
	return "%d bug %s here, %d not on GitHub yet.\n%s" % [ids.size(), "report" if ids.size() == 1 else "reports", waiting, String(_poster.call("status")) if _poster != null else "Posting has not started."]


static func _now() -> int:
	return int(Time.get_unix_time_from_system())
