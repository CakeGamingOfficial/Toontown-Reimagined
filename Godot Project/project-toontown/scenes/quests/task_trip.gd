extends RefCounted

## The Teleport button on a ToonTask. A Toon can pay jellybeans to go straight
## to the shopkeeper or Toon HQ the task sends them to. They land on the
## sidewalk in front of the door, so a building the Cogs have taken still has
## to be won back first.

## The price for each playground and its streets, in the order Toons reach
## them. Change these numbers to change the prices.
const COST := {
	2000: 10,  # Toontown Central
	1000: 20,  # Donald's Dock
	5000: 30,  # Daisy Gardens
	4000: 40,  # Minnie's Melodyland
	3000: 50,  # The Brrrgh
	9000: 60,  # Donald's Dreamland
}
## Anywhere that is not on the list.
const OTHER_COST := 10

const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _BLDG := preload("res://scenes/interiors/shop_door.gd")
const _TOON_HALL := 2513
const _LIBRARY := 2518
const _BANK := 2514


## Where this task's button goes and what it costs. Empty when the task has
## nobody to see yet, or the Toon is already in that room.
static func plan(card: Dictionary, scene_path: String, tasks: ToonTasks) -> Dictionary:
	var kind := String(card.get("kind", ""))
	if not bool(card.get("ready", false)) and not bool(card.get("on_the_way", false)) and not (kind in ["visit", "deliver", "track"]):
		return {}
	var here := _LINKS.zone_for_scene(scene_path)
	if here == 0:
		here = _PLACES.hood_for_scene(scene_path)
	var turn := String(card.get("turn_in", ""))
	var trip := {}
	if turn == "hq":
		if _PLACES.has_officers(scene_path):
			return {}
		trip = {"kind": "hq", "zone": _hq_branch(here, tasks), "place": "the nearest Toon HQ"}
	elif turn.is_valid_int():
		var zone := int(turn)
		trip = {"kind": "shop", "zone": zone, "place": String(card.get("building", ""))}
		if zone == _TOON_HALL:
			if _PLACES.is_toon_hall(scene_path):
				return {}
			trip["kind"] = "hall"
		elif zone == _LIBRARY:
			if _PLACES.is_library(scene_path):
				return {}
			trip["kind"] = "library"
		elif zone == _BANK:
			if _PLACES.is_bank(scene_path):
				return {}
			trip["kind"] = "bank"
		elif _BLDG.record(zone).is_empty():
			return {}
		elif _PLACES.is_shop(scene_path) and _BLDG.zone == zone:
			return {}
		if String(trip["place"]) == "":
			trip["place"] = "the shop"
	else:
		return {}
	var scene := _LINKS.scene_for_zone(int(trip["zone"]))
	if scene == "" or not ResourceLoader.exists(scene):
		return {}
	trip["scene"] = scene
	trip["hood"] = _LINKS.hood_of(int(trip["zone"]))
	# Going back for a new item is free.
	trip["cost"] = 0 if bool(card.get("free_trip", false)) else int(COST.get(int(trip["hood"]), OTHER_COST))
	return trip


## Any Toon HQ will do, so use this street's own, then this playground's.
static func _hq_branch(here: int, tasks: ToonTasks) -> int:
	if here > 0:
		if _LINKS.has_toon_hq(here):
			return _LINKS.branch_of(here)
		# The Hideout only for a Toon who has found it.
		var near := _LINKS.hood_of(here)
		if _LINKS.has_toon_hq(near) and (near != 20000 or (tasks != null and tasks.has_teleport(near))):
			return _LINKS.hood_of(here)
	var last := tasks.return_hood() if tasks != null else 0
	return last if last > 0 and _LINKS.has_toon_hq(last) else 2000
