extends RefCounted

## The district's book of parties. A party stays here whether or not its host is playing.
## Every rule is checked here, because a changed game could ask for anything. Messages travel
## through toon_social.gd with the kind "party" and a "do". The game's own side is party_book.gd.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _SHOP := preload("res://scenes/parties/party_shop.gd")
const _PATH := "user://parties.json"
## What a guest has said about coming.
const NEW := 0
const YES := 1
const NO := 2
const _TELL_EVERY := 1.0
const _LOOK_EVERY := 1.0
const _SAVE_EVERY := 3.0
## How many parties one Toon is told about.
const _MOST_SHOWN := 40

static var _here: WeakRef

var _social: ToonSocial
## Each party is kept under its host.
var _parties: Dictionary = {}
var _loaded := false
var _unsaved := false
var _stale := false
var _save_in := 0.0
var _tell_in := 0.0
var _look_in := 0.0
## How many Toons are at each party right now, by its key.
var _inside: Dictionary[String, int] = {}


func _init(social: ToonSocial) -> void:
	_social = social
	_here = weakref(self)


static func live() -> Object:
	return _here.get_ref() if _here != null else null


func tick(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = _LOOK_EVERY
		_open()
		_turn()
	_tell_in -= delta
	if _stale and _tell_in <= 0.0:
		_tell_in = _TELL_EVERY
		_stale = false
		for channel: String in ToonNet.channels("toon:"):
			_send_state(int(ToonNet.latest(channel).get("av", 0)), channel.trim_prefix("toon:").to_int())
		if not ToonNet.networked():
			_send_state(ToonRoster.avatar_id(), ToonNet.peer_id())
	_save_in -= delta
	if _unsaved and _save_in <= 0.0:
		_save_in = _SAVE_EVERY
		_unsaved = false
		_SAFE.write_soon(_PATH, JSON.stringify({"parties": _parties}))


## Starts the parties whose time has come, and takes away the ones that are over.
func _turn() -> void:
	var now := ToonNet.now()
	for host: String in _parties.keys():
		var party: Dictionary = _parties[host]
		if float(party["until"]) <= now:
			_parties.erase(host)
			_inside.erase(_SHOP.key_of(party))
			_tell_to(host.to_int(), {"do": "over", "came": (party.get("came", {}) as Dictionary).size()})
			_change()
		elif float(party["start"]) <= now and not bool(party.get("told", false)):
			party["told"] = true
			_tell_to(host.to_int(), {"do": "started", "mine": true, "party": _card(party, host.to_int())})
			for guest: String in party["guests"]:
				if int((party["guests"][guest] as Dictionary)["said"]) != NO:
					_tell_to(guest.to_int(), {"do": "started", "mine": false, "party": _card(party, guest.to_int())})
			_change()


func handle(msg: Dictionary, peer: int) -> void:
	_open()
	var av := _av_of(peer)
	# The Toon is still on the way in. Their game asks again.
	if av <= 0:
		return
	var party: Dictionary = _parties.get(str(av), {})
	match String(msg.get("do", "")):
		"get":
			_send_state(av, peer)
		"plan":
			_plan(av, peer, msg)
		"cancel":
			if party.is_empty():
				return
			if float(party["start"]) <= ToonNet.now():
				_note(peer, "Your party has already started!")
				return
			_parties.erase(str(av))
			_social._tell(peer, {"kind": "party", "do": "cancelled", "beans": int(int(party["cost"]) * _SHOP.REFUND)})
			for guest: String in party["guests"]:
				if int((party["guests"][guest] as Dictionary)["said"]) != NO:
					_note(_social._peer_of(guest.to_int()), "%s's party has been cancelled." % party["name"])
			_change()
		"begin":
			if not party.is_empty() and float(party["start"]) > ToonNet.now():
				party["start"] = floorf(ToonNet.now())
				party["until"] = float(party["start"]) + _SHOP.LENGTH
				_change()
				_look_in = 0.0
		"public":
			if not party.is_empty():
				party["public"] = bool(msg.get("on", false))
				_change()
		"invite":
			if not party.is_empty():
				_ask(party, msg.get("guests", []))
				_change()
		"reply":
			_reply(av, int(msg.get("host", 0)), YES if bool(msg.get("yes", false)) else NO)


func _open() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("parties") is Dictionary):
		return
	var kept: Dictionary = parsed["parties"]
	for host: String in kept:
		# A piece that has been taken out of the game since would spoil the whole layout.
		if kept[host] is Dictionary and not _SHOP.unpack(String((kept[host] as Dictionary).get("layout", ""))).is_empty():
			_parties[host] = kept[host]


func _change() -> void:
	_unsaved = true
	_stale = true


func _av_of(peer: int) -> int:
	if not ToonNet.networked():
		return ToonRoster.avatar_id()
	return int(ToonNet.latest("toon:%d" % peer).get("av", 0))


func _plan(av: int, peer: int, msg: Dictionary) -> void:
	if _parties.has(str(av)):
		_social._tell(peer, {"kind": "party", "do": "refused", "text": "You can only host one party at a time, sorry."})
		return
	var layout := String(msg.get("layout", "")).left(6000)
	var pieces := _SHOP.unpack(layout)
	var now := ToonNet.now()
	var start := float(msg.get("start", 0.0))
	if pieces.is_empty() or not is_finite(start) or start > now + _SHOP.AHEAD + 86400:
		_social._tell(peer, {"kind": "party", "do": "refused", "text": "The party planners could not read that. Please try again."})
		return
	start = floorf(maxf(start, now))
	var theme := String(msg.get("theme", ""))
	var state := ToonNet.latest("toon:%d" % peer)
	var called := String(state.get("name", ""))
	if called == "" and not ToonNet.networked():
		called = ToonRoster.selected_style().display_name()
	var party := {
		"av": av, "name": called if called != "" else "A Toon", "start": start, "until": start + _SHOP.LENGTH,
		"public": bool(msg.get("public", true)), "theme": theme if _SHOP.THEMES.has(theme) else "Star",
		"layout": layout, "cost": _SHOP.cost(pieces), "guests": {}, "came": {}, "told": false,
		"style": state.get("style", {}), "worn": state.get("accessories", {}),
	}
	_parties[str(av)] = party
	_social._tell(peer, {"kind": "party", "do": "planned", "cost": party["cost"], "start": start})
	_ask(party, msg.get("guests", []))
	_change()


## Each guest is a pair, the Toon and what the host calls them.
func _ask(party: Dictionary, asked: Variant) -> void:
	if not (asked is Array):
		return
	var guests: Dictionary = party["guests"]
	for pair: Variant in asked:
		if not (pair is Array) or (pair as Array).size() < 2 or guests.size() >= _SHOP.GUESTS:
			continue
		var guest := int(pair[0])
		if guest <= 0 or guest == int(party["av"]) or guests.has(str(guest)):
			continue
		guests[str(guest)] = {"name": String(pair[1]).left(40), "said": NEW}
		_tell_to(guest, {"do": "invited", "party": _card(party, guest)})


func _reply(av: int, host: int, said: int) -> void:
	var party: Dictionary = _parties.get(str(host), {})
	if party.is_empty() or not (party["guests"] as Dictionary).has(str(av)):
		return
	var guest: Dictionary = party["guests"][str(av)]
	if int(guest["said"]) == said:
		return
	guest["said"] = said
	_note(_social._peer_of(host), ("%s is coming to your party!" if said == YES else "%s can't come to your party.") % _social._name_of(av))
	_change()


# ---- The party grounds ask these ------------------------------------------------------


func _find(key: String) -> Dictionary:
	_open()
	var party: Dictionary = _parties.get(key.get_slice("-", 0), {})
	return party if _SHOP.key_of(party) == key else {}


## Whether this Toon may walk in: "in", "full", "private", "early", "over", or "wait" when the
## district does not know who they are yet.
func door(peer: int, key: String, inside: int) -> String:
	var party := _find(key)
	var av := _av_of(peer)
	var now := ToonNet.now()
	if av <= 0:
		return "wait"
	if party.is_empty() or float(party["until"]) <= now:
		return "over"
	if float(party["start"]) > now:
		return "early"
	if av != int(party["av"]):
		if not bool(party["public"]) and not (party["guests"] as Dictionary).has(str(av)):
			return "private"
		if inside >= _SHOP.MOST:
			return "full"
		(party["came"] as Dictionary)[str(av)] = true
	_unsaved = true
	return "in"


func crowd(key: String, inside: int) -> void:
	if _inside.get(key, 0) != inside:
		_inside[key] = inside
		_stale = true


func hosts(peer: int, key: String) -> bool:
	return not _find(key).is_empty() and _av_of(peer) == key.get_slice("-", 0).to_int()


## The fireworks can be set off once at each party.
func light(key: String) -> bool:
	var party := _find(key)
	if party.is_empty() or bool(party.get("lit", false)):
		return false
	party["lit"] = true
	_change()
	return true


# ---- Telling ----------------------------------------------------------------------------


func _note(peer: int, text: String) -> void:
	_social._tell(peer, {"kind": "party", "do": "note", "text": text})


func _tell_to(av: int, msg: Dictionary) -> void:
	msg["kind"] = "party"
	var peer := _social._peer_of(av)
	if not ToonNet.networked() and av == ToonRoster.avatar_id():
		peer = ToonNet.peer_id()
	_social._tell(peer, msg)


## What a Toon who is not the host gets to know.
func _card(party: Dictionary, av: int) -> Dictionary:
	var guest: Dictionary = (party["guests"] as Dictionary).get(str(av), {})
	return {
		"av": party["av"], "name": party["name"], "start": party["start"], "until": party["until"],
		"public": party["public"], "theme": party["theme"], "layout": party["layout"],
		"style": party["style"], "worn": party["worn"], "inside": _inside.get(_SHOP.key_of(party), 0),
		"asked": not guest.is_empty(), "said": int(guest.get("said", NEW)), "lit": bool(party.get("lit", false)),
	}


func _send_state(av: int, peer: int) -> void:
	if av <= 0 or peer <= 0:
		return
	var mine: Dictionary = {}
	var others: Array[Dictionary] = []
	for host: String in _parties:
		var party: Dictionary = _parties[host]
		if host == str(av):
			mine = _card(party, av)
			mine["guests"] = party["guests"]
			mine["cost"] = party["cost"]
		elif bool(party["public"]) or (party["guests"] as Dictionary).has(str(av)):
			others.append(_card(party, av))
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["asked"]) != bool(b["asked"]):
			return bool(a["asked"])
		return float(a["start"]) < float(b["start"]))
	_social._tell(peer, {"kind": "party", "do": "state", "av": av, "mine": mine, "others": others.slice(0, _MOST_SHOWN)})
