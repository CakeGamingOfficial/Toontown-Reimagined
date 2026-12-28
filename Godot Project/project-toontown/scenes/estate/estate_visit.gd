extends RefCounted

## Whose estate this Toon is on, and who lives in each of its houses. All six
## Toons in a player's Pick a Toon seats share one estate, with a house each.
## The scenes are the same yard. Which one is loaded only says whose Toon the
## player is, so the scene alone doesn't say whose estate it is.
## The owner's game shares what their place looks like on "home:<peer>", and a
## guest's game dresses the same scene from that card instead of its own saves.

const SEATS := 6
const _CLOSET := "res://scenes/catalog/catalog_closet.gd"

const _PLACES := preload("res://scenes/places/hood_places.gd")

## The owner's avatar id while visiting. 0 is this Toon's own estate.
static var _owner := 0
static var _keep := false
static var _card: Dictionary = {}
static var _channel := ""
## The house this Toon is in, or came out of last.
static var _seat := -1
static var _inside := false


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
	_inside = _PLACES.is_house(path)
	if _inside:
		_seat = clampi(int(path.get_basename().right(1)), 0, SEATS - 1)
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
	_inside = _PLACES.is_house(path)
	if not is_home(path):
		_owner = 0
		_card = {}
		_channel = ""


static func leaving_for_visit() -> bool:
	return _keep and _owner > 0


static func is_home(path: String) -> bool:
	return _PLACES.is_estate(path) or _PLACES.is_house(path)


## The seat of the Toon whose estate this is. The house door leads back to it.
static func yard_seat() -> int:
	return clampi(int(card().get("slot", 0)) if visiting() else ToonRoster.selected_index(), 0, SEATS - 1)


## The house this Toon is in, or the one they just left.
static func house_seat() -> int:
	return _seat if _seat >= 0 else yard_seat()


## Whether a house or garden is this Toon's own. Their other Toons live in the rest.
static func mine(seat: int) -> bool:
	return not visiting() and seat == clampi(ToonRoster.selected_index(), 0, SEATS - 1)


## Whether this Toon may decorate, and whether the bank and closet are theirs.
static func own_room() -> bool:
	return not visiting() and (not _inside or mine(_seat))


## The Toon whose house this is. Out of doors it is whoever's estate it is.
static func resident_id() -> int:
	if _inside:
		return av_in(_seat)
	return _owner if visiting() else ToonRoster.avatar_id()


static func lived_in(seat: int) -> bool:
	return av_in(seat) > 0


static func av_in(seat: int) -> int:
	if visiting():
		return int(resident(seat).get("av", 0))
	var style := ToonRoster.get_slot(seat)
	return style.av_id if style != null else 0


static func name_in(seat: int) -> String:
	if visiting():
		return String(resident(seat).get("name", ""))
	var style := ToonRoster.get_slot(seat)
	return style.display_name() if style != null else ""


static func house_in(seat: int) -> int:
	if visiting():
		return int(resident(seat).get("house", 0))
	return int((load(_CLOSET) as GDScript).call("house_of", av_in(seat)))


static func mail_in(seat: int) -> bool:
	if visiting():
		return bool(resident(seat).get("mail", false))
	return bool((load(_CLOSET) as GDScript).call("mail_for", av_in(seat)))


## What a guest has been told about the Toon in one of the houses. The card
## itself is about the Toon who is home, and "family" has all six.
static func resident(seat: int) -> Dictionary:
	var family: Array = card().get("family", [])
	if seat >= 0 and seat < family.size() and family[seat] is Dictionary and not (family[seat] as Dictionary).is_empty():
		return family[seat]
	return card() if seat == int(card().get("slot", -1)) else {}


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


## What the Toon in this house has bought.
static func tokens() -> PackedStringArray:
	if not visiting():
		return (load(_CLOSET) as GDScript).call("tokens_of", resident_id())
	var out := PackedStringArray()
	for item in resident(house_seat()).get("tokens", []):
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
