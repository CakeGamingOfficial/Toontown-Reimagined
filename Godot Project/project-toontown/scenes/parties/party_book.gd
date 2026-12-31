extends RefCounted

## What this game knows about parties: this Toon's own, and every one they can go to. The
## district keeps the real ones, in party_hall.gd, and sends a new copy whenever one changes.

const _SHOP := preload("res://scenes/parties/party_shop.gd")
const _HALL := preload("res://scenes/parties/party_hall.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _SAFE := preload("res://scenes/net/safe_file.gd")
## The last party planned, and before this the party itself.
const _FILE := "user://toon_party.json"
const _PATIENCE := 4000
const _TRIES := 3

static var _mine: Dictionary = {}
static var _others: Array = []
static var _for := ""
static var _answered := false
static var _tries := 0
static var _asked_at := 0
static var _reminded := false


static func _who() -> String:
	return "%d:%d" % [ToonRoster.avatar_id(), ToonNet.peer_id()]


## This Toon's own party, whether it is on or still to come.
static func mine() -> Dictionary:
	return _mine if _for == _who() and float(_mine.get("until", 0.0)) > ToonNet.now() else {}


## Every party this Toon can go to, the ones they are invited to first.
static func others() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if _for == _who():
		for party: Dictionary in _others:
			if float(party["until"]) > ToonNet.now() and not FriendsBook.ignored_av(int(party["av"])):
				found.append(party)
	return found


static func on(party: Dictionary) -> bool:
	return float(party.get("start", 0.0)) <= ToonNet.now() and float(party.get("until", 0.0)) > ToonNet.now()


static func find(key: String) -> Dictionary:
	if key != "" and _SHOP.key_of(mine()) == key:
		return mine()
	for party: Dictionary in others():
		if _SHOP.key_of(party) == key:
			return party
	return {}


## How long until it starts, or how long is left.
static func when(party: Dictionary) -> String:
	if on(party):
		return "%d min left" % maxi(ceili((float(party["until"]) - ToonNet.now()) / 60.0), 1)
	var wait := maxi(ceili((float(party["start"]) - ToonNet.now()) / 60.0), 1)
	if wait < 120:
		return "Starts in %d min" % wait
	if wait < 48 * 60:
		return "Starts in %d hours" % roundi(wait / 60.0)
	return "Starts in %d days" % roundi(wait / 1440.0)


## Toontown Time is the district's clock, and never this computer's.
static func local(unix: float) -> Dictionary:
	var zone := int(Time.get_unix_time_from_datetime_dict(ToonNet.clock()) - ToonNet.now())
	# To the nearest minute, because the two clocks are read a moment apart.
	return Time.get_datetime_dict_from_unix_time(int(unix) + roundi(zone / 60.0) * 60)


static func known() -> bool:
	return _answered and _for == _who()


## The district has not said anything, so it is one from before this.
static func silent() -> bool:
	return not known() and _tries >= _TRIES


## Asks the district until it answers. toon_social.gd calls this over and over.
static func look() -> void:
	var who := _who()
	if who != _for:
		_for = who
		_mine = {}
		_others = []
		_answered = false
		_reminded = false
		_tries = 0
		_asked_at = -_PATIENCE * 10
	if _answered or ToonRoster.avatar_id() <= 0:
		return
	var wait := _PATIENCE if _tries < _TRIES else _PATIENCE * 8
	if Time.get_ticks_msec() - _asked_at < wait:
		return
	if ToonNet.networked() and ToonSocial.lookup(ToonRoster.avatar_id()).is_empty():
		return
	_asked_at = Time.get_ticks_msec()
	_tries += 1
	send("get")


static func send(what: String, more: Dictionary = {}) -> void:
	var social := ToonSocial.live()
	if social == null:
		return
	var msg := {"kind": "party", "do": what}
	msg.merge(more)
	if ToonNet.networked():
		social._send(msg)
	else:
		social._handle(msg, ToonNet.peer_id())


static func plan(pieces: Array, guests: Array, is_public: bool, start: float, theme: String) -> void:
	var layout := _SHOP.pack(pieces)
	_SAFE.write(_FILE, JSON.stringify({"last": layout, "theme": theme}))
	send("plan", {"layout": layout, "guests": guests, "public": is_public, "start": start, "theme": theme})


## The layout this player planned last, or nothing.
static func last() -> String:
	var kept := _kept()
	return String(kept.get("last", kept.get("layout", "")))


static func _kept() -> Dictionary:
	var parsed: Variant = JSON.parse_string(_SAFE.read(_FILE)) if _SAFE.has(_FILE) else null
	return parsed if parsed is Dictionary else {}


## A party from before the district kept them. It was already paid for, so nothing is taken.
static func _hand_over() -> void:
	var old := _kept()
	if not old.has("until") or not mine().is_empty():
		return
	_SAFE.write(_FILE, JSON.stringify({"last": old.get("layout", ""), "theme": old.get("theme", "Star")}))
	if float(old["until"]) <= ToonNet.now() or String(old.get("host", "")) != ToonRoster.selected_style().display_name():
		return
	var guests: Array = []
	var names: Array = old.get("guest_names", [])
	for index: int in (old.get("guests", []) as Array).size():
		guests.append([String(old["guests"][index]).trim_prefix("av:").to_int(), names[index] if index < names.size() else "Toon"])
	_paid = true
	send("plan", {"layout": old.get("layout", ""), "guests": guests, "public": old.get("public", false), "start": old.get("start", 0.0), "theme": old.get("theme", "Star")})


static var _paid := false


## A message from the district. The answer is what to put on the screen, if anything.
static func receive(msg: Dictionary) -> String:
	match String(msg.get("do", "")):
		"state":
			if int(msg.get("av", 0)) != ToonRoster.avatar_id():
				return ""
			_for = _who()
			_mine = msg.get("mine", {})
			_others = msg.get("others", [])
			if not _answered:
				_answered = true
				_hand_over()
				var fresh := others().filter(func(party: Dictionary) -> bool: return bool(party["asked"]) and int(party["said"]) == _HALL.NEW).size()
				if fresh > 0 and not _reminded:
					_reminded = true
					return "You have %s! Look at the Events page of your Shticker Book." % ("a party invitation" if fresh == 1 else "%d party invitations" % fresh)
		"planned":
			if not _paid:
				_BEANS.take_beans(int(msg.get("cost", 0)), true)
			_paid = false
		"cancelled":
			_mine = {}
			_BEANS.add_beans(int(msg.get("beans", 0)))
			return "Your party is cancelled. You got %d jellybeans back." % int(msg.get("beans", 0))
		"refused":
			_paid = false
		"note":
			return String(msg.get("text", ""))
		"over":
			_mine = {}
			var came := int(msg.get("came", 0))
			if came > 0:
				return "Your party is over. %s came. Great job!" % ("1 Toon" if came == 1 else "%d Toons" % came)
	return ""
