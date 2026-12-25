extends RefCounted

## Whose estate this Toon is on. Every estate is one of six scenes, picked by
## the owner's Pick a Toon seat, so the scene alone doesn't say whose it is.
## The owner's game shares what their place looks like on "home:<peer>", and a
## guest's game dresses the same scene from that card instead of its own saves.

const _PLACES := preload("res://scenes/places/hood_places.gd")

## The owner's avatar id while visiting. 0 is this Toon's own estate.
static var _owner := 0
static var _keep := false
static var _card: Dictionary = {}
static var _channel := ""


static func visiting() -> bool:
	return _owner > 0


static func owner() -> int:
	return _owner


## Go To, just before the scene changes. Going to your own estate is no visit.
static func visit(av: int) -> void:
	_owner = 0 if av == ToonRoster.avatar_id() else maxi(av, 0)
	_channel = ""
	_card = {}
	_keep = true


## The house door leads to the same Toon's yard.
static func stay() -> void:
	_keep = true


## Every neighborhood calls this first. Any other way onto an estate, such as
## Go Home, is a trip to your own.
static func arrive(path: String) -> void:
	var again := false
	if is_home(path) and not _keep:
		var toon := load("res://scenes/playgrounds/playground_toon.gd") as GDScript
		again = bool(toon.call("reload_resume"))
	if not is_home(path) or not (_keep or again):
		_owner = 0
		_card = {}
		_channel = ""
	_keep = false


## Toontown Central and the streets have their own scripts, so the Toon says so
## too. Standing anywhere else means the visit is over.
static func check(path: String) -> void:
	if not is_home(path):
		_owner = 0
		_card = {}
		_channel = ""


static func leaving_for_visit() -> bool:
	return _keep and _owner > 0


static func is_home(path: String) -> bool:
	return _PLACES.is_estate(path) or _PLACES.is_house(path)


## The owner is home while their card is up. It comes down when they leave.
static func owner_home() -> bool:
	return not _find().is_empty()


## The last card stays, so the place doesn't go bare while guests are sent out.
static func card() -> Dictionary:
	var found := _find()
	if not found.is_empty():
		_card = found
	return _card


static func card_of(av: int) -> Dictionary:
	for channel in ToonNet.channels("home:"):
		var state := ToonNet.latest(channel)
		if int(state.get("av", 0)) == av:
			return state
	return {}


static func owner_peer() -> int:
	if _find().is_empty():
		return 0
	return int(_channel.trim_prefix("home:"))


static func owner_name() -> String:
	return String(card().get("name", "a Toon"))


static func tokens() -> PackedStringArray:
	var out := PackedStringArray()
	for item in card().get("tokens", []):
		out.append(String(item))
	return out


static func _find() -> Dictionary:
	if _owner <= 0:
		return {}
	var state := ToonNet.latest(_channel) if _channel != "" else {}
	if int(state.get("av", 0)) == _owner:
		return state
	_channel = ""
	for channel in ToonNet.channels("home:"):
		var other := ToonNet.latest(channel)
		if int(other.get("av", 0)) == _owner:
			_channel = channel
			return other
	return {}


## Where a Toon is, for telling who is in the same place. An estate also says
## whose it is, and a party says which party.
static func place_key(path: String) -> String:
	if path.ends_with("party_grounds.tscn"):
		var party := load("res://scenes/parties/toon_party.gd") as GDScript
		return "%s?party=%s" % [path, String(party.call("party_key"))]
	if is_home(path):
		return "%s?home=%d" % [path, _owner if _owner > 0 else ToonRoster.avatar_id()]
	return preload("res://scenes/cog_hq/facility_trips.gd").place_key(path)


static func plain(place: String) -> String:
	return place.get_slice("?", 0)


## 0 when the place is not an estate or a house.
static func owner_in(place: String) -> int:
	return int(place.get_slice("?home=", 1)) if place.contains("?home=") else 0


static func possessive(called: String) -> String:
	return called + ("'" if called.ends_with("s") else "'s")
