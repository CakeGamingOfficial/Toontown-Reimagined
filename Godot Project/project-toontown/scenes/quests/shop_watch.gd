extends RefCounted

## Tells a Toon when the Cogs have the building a ToonTask sends them to, and which other
## districts still have it open. Then they can win it back or go to one of those. In a Cog
## County another Cog building would come right back, so there it only names a district. Every game
## already hears about the buildings of every district.

const _DOOR := preload("res://scenes/interiors/shop_door.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _SUITS := preload("res://scenes/streets/street_suits.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const RED := Color(0.86, 0.14, 0.16)
## The tasks that are about seeing somebody. Any other one is once its work is done.
const _TRIPS: PackedStringArray = ["visit", "deliver", "track"]


## The districts where the building is open, when the Cogs have it in this one. Empty when the
## Toon can walk right in, or has nobody to see yet.
static func look(card: Dictionary) -> Dictionary:
	var zone := _shop_of(card)
	if zone == 0:
		return {}
	var row: Dictionary = _DOOR.record(zone)
	var slug := String(_SUITS.ZONE_SLUG.get(_LINKS.branch_of(zone), ""))
	if row.is_empty() or slug == "":
		return {}
	var block := int(row.get("block", 0))
	var here := ToonNet.district_id()
	if not _taken(here, slug, block):
		return {}
	var open := PackedStringArray()
	var full := PackedStringArray()
	for district: Dictionary in ToonNet.district_rows():
		var id := int(district.get("id", 0))
		# The Cogs hold every building of a Cog County.
		if id == here or id <= 0 or not bool(district.get("available", true)) or _HOLIDAYS.is_county(id):
			continue
		if ToonNet.latest(_channel(id, slug)).has("rows") and not _taken(id, slug, block):
			var room := int(district.get("avatar_count", 0)) <= ToonNet.MID_POP
			(open if room else full).append(String(district.get("name", "")))
	# A full one is only worth a mention when there is no other.
	return {"open": full if open.is_empty() else open, "county": _HOLIDAYS.is_county(here)}


## One line for the tracker and the small cards.
static func brief(found: Dictionary) -> String:
	var open: PackedStringArray = found["open"]
	if open.is_empty():
		return "Taken by Cogs in every district!"
	if found["county"]:
		return "Closed in Cog Counties. Try %s" % open[0]
	return "Taken by Cogs! Try %s" % open[0]


## Two lines for the whole poster.
static func words(found: Dictionary) -> PackedStringArray:
	var open: PackedStringArray = found["open"]
	if open.is_empty():
		return ["Cogs have this building in every district!", "Win it back in a Toon District." if found["county"] else "Win it back to get inside."]
	if found["county"]:
		return ["Shops are closed in Cog Counties.", "Try %s." % open[0]]
	return ["Cogs took over this building!", "Win it back, or try %s." % open[0]]


## The shop the Toon has to walk into now, or 0.
static func _shop_of(card: Dictionary) -> int:
	if not bool(card.get("ready", false)) and not bool(card.get("on_the_way", false)) and not String(card.get("kind", "")) in _TRIPS:
		return 0
	var turn := String(card.get("turn_in", ""))
	return int(turn) if turn.is_valid_int() else 0


static func _channel(district: int, slug: String) -> String:
	return "buildings:%d:%s" % [district, slug]


static func _taken(district: int, slug: String, block: int) -> bool:
	for row: Variant in ToonNet.latest(_channel(district, slug)).get("rows", []):
		if row is Dictionary and int((row as Dictionary).get("block", -1)) == block:
			# One that was just won back is turning into the shop again.
			return String((row as Dictionary).get("state", "suit")) != "liberating"
	return false
