extends RefCounted

## What each friend's Details said the last time they were online, so the page still opens
## while they are away. It asks quietly, one friend at a time, and keeps the answers in a
## file of their own. Only this computer has them.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _FACTS := preload("res://scenes/friends/friend_facts.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _PATH := "user://friend_details.json"
## Seconds between two looks at the same friend.
const _AGAIN := 300.0
const _MOST := 150
## A changed game could send anything, so a huge one is not kept.
const _LONGEST := 40000
const _PARTS: PackedStringArray = ["hp", "max", "exp", "open", "counts", "tasks", "slots", "training", "suits", "sos", "unites", "summons", "pink", "prototypes", "doodle"]

static var _loaded := false
static var _kept := {}
## When each friend was asked, in seconds since the game started.
static var _asked := {}


## Asks one online friend whose answer is missing or old.
static func look() -> void:
	var social := ToonSocial.live()
	if social == null or not ToonNet.networked():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var all: Array[int] = []
	for friend: Dictionary in FriendsBook.page(1):
		all.append(FriendsBook.avatar_of(friend))
	for member: String in _GUILD.members():
		all.append(int(member))
	for av: int in all:
		if av <= 0 or av == ToonRoster.avatar_id() or now - float(_asked.get(av, -_AGAIN)) < _AGAIN or not ToonSocial.online(av):
			continue
		_asked[av] = now
		social.request_card(av)
		return


## Any answer from a friend is worth keeping, also one the player asked for.
static func keep(raw: Dictionary) -> void:
	var av := int(raw.get("from_av", 0))
	if String(raw.get("kind", "")) != "card_give" or not (FriendsBook.knows(av) or _GUILD.has(av)):
		return
	var card := {}
	for part: String in _PARTS:
		if raw.has(part):
			card[part] = raw[part]
	if JSON.stringify(card).length() > _LONGEST:
		return
	# The list only notes a face while it is open.
	FriendsBook.note_look(av, ToonSocial.lookup(av))
	_ensure()
	_kept[str(av)] = {"card": card, "seen": int(Time.get_unix_time_from_system())}
	while _kept.size() > _MOST:
		var oldest := ""
		for key: String in _kept:
			if oldest == "" or _seen(key) < _seen(oldest):
				oldest = key
		_kept.erase(oldest)
	_SAFE.write_soon(_PATH, JSON.stringify(_kept))


static func has(av: int) -> bool:
	_ensure()
	return av > 0 and _kept.has(str(av))


## Checked the same way as one that just came in. Empty when there is none.
static func card(av: int) -> Dictionary:
	if not has(av):
		return {}
	var saved: Variant = (_kept[str(av)] as Dictionary).get("card")
	return _FACTS.clean(saved) if saved is Dictionary else {}


static func laff(av: int) -> Vector2i:
	if not has(av):
		return Vector2i.ZERO
	var saved := card(av)
	return Vector2i(int(saved.get("hp", 0)), int(saved.get("max", 0)))


## "Seen 3 hours ago", or nothing for a friend who was never online with this Toon.
static func seen(av: int) -> String:
	if not has(av):
		return ""
	var minutes := maxi(int(Time.get_unix_time_from_system()) - _seen(str(av)), 0) / 60
	if minutes < 10:
		return "Seen just now"
	if minutes < 60:
		return "Seen %d minutes ago" % minutes
	var hours := minutes / 60
	if hours < 24:
		return "Seen %d hour%s ago" % [hours, "" if hours == 1 else "s"]
	var days := hours / 24
	return "Seen %d day%s ago" % [days, "" if days == 1 else "s"]


static func _seen(key: String) -> int:
	return int((_kept[key] as Dictionary).get("seen", 0))


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not _SAFE.has(_PATH):
		return
	var found: Variant = JSON.parse_string(_SAFE.read(_PATH))
	if found is Dictionary:
		for key: Variant in found:
			if found[key] is Dictionary:
				_kept[str(key)] = found[key]
