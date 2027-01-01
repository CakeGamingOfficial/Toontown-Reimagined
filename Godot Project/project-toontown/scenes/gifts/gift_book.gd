extends RefCounted

## This game's side of gifts from Clarabelle's Cattlelog. It pays for a gift and keeps asking
## the district to take it until it does, puts gifts from friends in the mailbox, and gives the
## jellybeans back for one that a friend can't use. The district's side is gift_post.gd.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _EDITS := preload("res://scenes/catalog/catalog_edits.gd")
const _POST := preload("res://scenes/gifts/gift_post.gd")
const _CATALOG := "res://scenes/catalog/catalog_book.gd"
const _PATH := "user://gifts_mine.json"
const _AGAIN := 10.0
const _REMEMBER := 300
## Why a gift came back. The first %s is the friend and the second is the gift.
const _WHY := {
	"has": "%s already has the %s", "fit": "%s can't wear the %s", "full": "%s's mailbox is too full for the %s",
	"old": "%s never picked up the %s",
}
const _WHY_ELSE := "%s couldn't get the %s"

## Gifts that are paid for, until the district says it has them, by number.
static var _out: Dictionary = {}
## The numbers of what each Toon has already been given, by avatar number.
static var _had: Dictionary = {}
static var _loaded := false
static var _wait := 0.0


static func can_gift(item: Dictionary) -> bool:
	return _POST.KINDS.has(String(item.get("kind", ""))) and not _MODEL.is_drawn(item) and int(item.get("price", 0)) > 0


## Asks the district if a friend has room for a gift. It answers with "can".
static func ask(av: int) -> void:
	_send({"do": "can", "to_av": av})


## Pays for a gift and sends it. Gives its number, or nothing when there are not enough jellybeans.
static func send(av: int, called: String, item: Dictionary) -> String:
	_open()
	var price := int(item.get("price", 0))
	if not _BEANS.take_beans(price):
		return ""
	var me := ToonRoster.avatar_id()
	var id := "%d-%d-%d" % [me, int(Time.get_unix_time_from_system()), randi()]
	_out[id] = {
		"from": me, "to_av": av, "to_name": called, "name": _MODEL.title(item), "price": price,
		"item": {"kind": String(item["kind"]), "id": int(item["id"]), "color_index": int(item.get("color_index", 0))},
	}
	_save()
	_post(id)
	return id


## Runs all the time. A gift the district has not answered about is sent again.
static func look(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _AGAIN
	_open()
	if _out.is_empty() or not ToonNet.networked():
		return
	for id: String in _out:
		if int(_out[id]["from"]) == ToonRoster.avatar_id():
			_post(id)


static func _post(id: String) -> void:
	var msg := (_out[id] as Dictionary).duplicate(true)
	msg.erase("from")
	msg["do"] = "send"
	msg["id"] = id
	_send(msg)


## A message from the district. Gives what to tell the player, if anything.
static func receive(msg: Dictionary) -> String:
	_open()
	var id := String(msg.get("id", ""))
	match String(msg.get("do", "")):
		"sent":
			if _out.erase(id):
				_save()
		"gift":
			return _take_gift(msg, id)
		"back":
			return _take_back(msg, id)
	return ""


static func _take_gift(msg: Dictionary, id: String) -> String:
	# Another Toon is being played now, or this one is not in the world yet. The district keeps it.
	if int(msg.get("av", 0)) != ToonRoster.avatar_id() or ToonTasks.live() == null:
		return ""
	if _has(id):
		_send({"do": "got", "id": id})
		return ""
	var asked: Variant = msg.get("item", {})
	var item := find(asked) if asked is Dictionary else {}
	# A newer game sent it. It waits until this one is up to date.
	if item.is_empty():
		return ""
	var from_av := int(msg.get("from_av", 0))
	var style := ToonRoster.selected_style()
	var cut := String(item.get("gender", ""))
	var why := ""
	if not FriendsBook.has_id("av:%d" % from_av) or FriendsBook.ignored_av(from_av):
		why = "sent"
	elif cut != "" and style != null and cut != style.gender:
		why = "fit"
	elif _CLOSET.owns(item) or _CLOSET.toon_bound(item):
		why = "has"
	elif _CLOSET.mail_count() + _CLOSET.mail_waiting() >= _POST.MOST:
		why = "full"
	if why != "":
		_send({"do": "no", "id": id, "why": why})
		return ""
	var called := String(msg.get("from", "Toon"))
	item["name"] = _MODEL.title(item)
	_CLOSET.order_gift(item, called, id, int(msg.get("at", 0)))
	_note(id)
	_send({"do": "got", "id": id})
	return "%s sent you a gift! Look in the mailbox at your estate%s." % [called, "" if _CLOSET.arrived(item) else " in a little while"]


static func _take_back(msg: Dictionary, id: String) -> String:
	if int(msg.get("av", 0)) != ToonRoster.avatar_id() or ToonTasks.live() == null:
		return ""
	var line := ""
	if not _has(id):
		var price := maxi(int(msg.get("price", 0)), 0)
		_BEANS.add_beans(price)
		_out.erase(id)
		_note(id)
		line = "%s, so you got your %d jellybeans back." % [String(_WHY.get(String(msg.get("why", "")), _WHY_ELSE)) % [String(msg.get("to_name", "Your friend")), String(msg.get("name", "gift"))], price]
	_send({"do": "got", "id": id})
	return line


## The whole item, out of this game's own Cattlelog. Only its number comes from the sender.
static func find(asked: Dictionary) -> Dictionary:
	var kind := String(asked.get("kind", ""))
	if not _POST.KINDS.has(kind):
		return {}
	var book := _CLOSET.issue()
	var rows: Array = []
	for week: Variant in book.get("weeks", []):
		rows.append_array(week)
	for month: Dictionary in book.get("months", []):
		rows.append_array(month.get("items", []))
		for draw: Dictionary in month.get("draws", []):
			rows.append_array(draw.get("items", []))
	rows.append_array((load(_CATALOG) as GDScript).call("standing"))
	rows.append_array(book.get("clothes", []).filter(func(row: Dictionary) -> bool: return not row.has("prize")))
	for edit: Variant in _EDITS.table().values():
		if edit is Dictionary and (edit as Dictionary).get("item") is Dictionary:
			rows.append(edit["item"])
	for row: Dictionary in rows:
		if String(row.get("kind", "")) == kind and int(row.get("id", -1)) == int(asked.get("id", -2)) and int(row.get("color_index", 0)) == int(asked.get("color_index", 0)):
			return _EDITS.applied(row).duplicate(true)
	return {}


static func _has(id: String) -> bool:
	return (_had.get(str(ToonRoster.avatar_id()), []) as Array).has(id) or _CLOSET.has_gift(id)


static func _note(id: String) -> void:
	var key := str(ToonRoster.avatar_id())
	var ids: Array = _had.get(key, [])
	ids.append(id)
	_had[key] = ids.slice(-_REMEMBER)
	_save()


static func _send(msg: Dictionary) -> void:
	var social := ToonSocial.live()
	if social == null:
		return
	msg["kind"] = "present"
	msg["from_av"] = ToonRoster.avatar_id()
	msg["from_name"] = social._my_name()
	social._send(msg)


static func _open() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
	if parsed is Dictionary:
		_out = (parsed as Dictionary).get("out", {})
		_had = (parsed as Dictionary).get("had", {})


static func _save() -> void:
	_SAFE.write(_PATH, JSON.stringify({"out": _out, "had": _had}))
