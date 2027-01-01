extends RefCounted

## The district's half of gifts from Clarabelle's Cattlelog. A gift is kept here, on the disk,
## until the game of the Toon it is for says it has it, so it can wait for a friend who is not
## playing. One that can't be used goes back to whoever sent it as jellybeans, the same way.
## Messages travel through toon_social.gd with the kind "present". The game's own side is
## gift_book.gd.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://gifts.json"
## CatalogItem.isGift. Fishing rods, name tags and garden things are only for yourself, and a
## house would move a friend out of theirs.
const KINDS: PackedStringArray = ["clothing", "accessory", "furniture", "window", "wallpaper", "flooring", "moulding", "wainscoting", "phrase", "emote", "trick", "doodle", "rental"]
## ToontownGlobals.MaxMailboxContents.
const MOST := 30
const _DEAREST := 10000
const _AGAIN := 20000
const _DAY := 86400
## Days before a gift nobody came for goes back, and before jellybeans nobody came for are gone.
const _KEEP_GIFT := 60
const _KEEP_BEANS := 365
const _REMEMBER := 2000

var _social: ToonSocial
## What is waiting for each Toon, by avatar number.
var _mail: Dictionary = {}
## Gifts that were already taken in, so one that is sent twice only counts once.
var _seen: Array = []
var _loaded := false
var _wait := 0.0
## When each thing was last sent to a game, by its number and that player.
var _told: Dictionary[String, int] = {}


func _init(social: ToonSocial) -> void:
	_social = social


func handle(msg: Dictionary, peer: int) -> void:
	_open()
	var av := int(ToonNet.latest("toon:%d" % peer).get("av", 0))
	# The Toon is still on the way in. Their game asks again.
	if av <= 0:
		return
	match String(msg.get("do", "")):
		"can":
			var to_av := int(msg.get("to_av", 0))
			_social._tell(peer, {"kind": "present", "do": "can", "to_av": to_av, "ok": _gifts_for(to_av) < MOST})
		"send":
			_take(msg, av, peer)
		"got":
			_drop(av, String(msg.get("id", "")))
		"no":
			_send_back(av, String(msg.get("id", "")), String(msg.get("why", "")).left(12))


func tick(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	_open()
	for key: String in _mail.keys():
		_clear_old(int(key))
		var peer := _social._peer_of(int(key))
		if peer > 0:
			_deliver(int(key), peer)


func _take(msg: Dictionary, av: int, peer: int) -> void:
	var id := String(msg.get("id", "")).left(60)
	var raw: Variant = msg.get("item", {})
	var to_av := int(msg.get("to_av", 0))
	if id == "" or raw is not Dictionary:
		return
	if not _seen.has(id):
		var item := {"kind": String((raw as Dictionary).get("kind", "")).left(20), "id": int((raw as Dictionary).get("id", -1)), "color_index": int((raw as Dictionary).get("color_index", 0))}
		var row := {
			"id": id, "do": "gift", "from_av": av, "from": String(msg.get("from_name", "Toon")).left(40),
			"to_av": to_av, "to_name": String(msg.get("to_name", "Toon")).left(40), "item": item,
			"name": String(msg.get("name", "")).left(80), "price": clampi(int(msg.get("price", 0)), 0, _DEAREST), "at": _now(),
		}
		if to_av <= 0 or to_av == av or not KINDS.has(item["kind"]):
			_back(row, "sent")
		elif _gifts_for(to_av) >= MOST:
			_back(row, "full")
		else:
			_add(to_av, row)
		_seen.append(id)
		_seen = _seen.slice(-_REMEMBER)
		# It is on the disk before the sender hears that it arrived. They keep asking until then.
		if not _save():
			_seen.erase(id)
			_remove(to_av, id)
			_remove(av, id)
			return
		print("%s sent a gift to %s." % [row["from"], row["to_name"]])
	var there := _social._peer_of(to_av)
	_social._tell(peer, {"kind": "present", "do": "sent", "id": id, "home": there > 0})
	if there > 0:
		_deliver(to_av, there)
	_deliver(av, peer)


func _deliver(av: int, peer: int) -> void:
	var now := Time.get_ticks_msec()
	for row: Dictionary in _rows(av):
		var key := "%s %d" % [row["id"], peer]
		if _told.has(key) and now - _told[key] < _AGAIN:
			continue
		_told[key] = now
		var msg := row.duplicate(true)
		msg["kind"] = "present"
		msg["av"] = av
		_social._tell(peer, msg)


## Their game has it.
func _drop(av: int, id: String) -> void:
	if _remove(av, id):
		_save()


func _send_back(av: int, id: String, why: String) -> void:
	for row: Dictionary in _rows(av):
		if String(row["id"]) == id and String(row["do"]) == "gift":
			_remove(av, id)
			_back(row, why)
			_save()
			return


func _back(row: Dictionary, why: String) -> void:
	var back := row.duplicate(true)
	back["do"] = "back"
	back["why"] = why
	back["at"] = _now()
	_add(int(row["from_av"]), back)


func _clear_old(av: int) -> void:
	var changed := false
	for row: Dictionary in _rows(av).duplicate():
		var days := float(_now() - int(row["at"])) / _DAY
		if String(row["do"]) == "gift" and days > _KEEP_GIFT:
			_remove(av, String(row["id"]))
			_back(row, "old")
			changed = true
		elif days > _KEEP_BEANS:
			_remove(av, String(row["id"]))
			changed = true
	if changed:
		_save()


func _rows(av: int) -> Array:
	return _mail.get(str(av), [])


func _gifts_for(av: int) -> int:
	return _rows(av).filter(func(row: Dictionary) -> bool: return String(row["do"]) == "gift").size()


func _add(av: int, row: Dictionary) -> void:
	var rows := _rows(av)
	rows.append(row)
	_mail[str(av)] = rows


func _remove(av: int, id: String) -> bool:
	var rows := _rows(av)
	for index: int in rows.size():
		if String(rows[index]["id"]) == id:
			rows.remove_at(index)
			if rows.is_empty():
				_mail.erase(str(av))
			for key: String in _told.keys():
				if key.begins_with(id + " "):
					_told.erase(key)
			return true
	return false


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _open() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
	if parsed is Dictionary:
		_mail = (parsed as Dictionary).get("mail", {})
		_seen = (parsed as Dictionary).get("seen", [])


func _save() -> bool:
	return _SAFE.write(_PATH, JSON.stringify({"mail": _mail, "seen": _seen}))
