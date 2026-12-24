extends RefCounted

## The Teleport button on a ToonTask. A Toon can pay jellybeans to go straight
## to the shopkeeper or Toon HQ the task sends them to. They land on the
## sidewalk in front of the door, so a building the Cogs have taken still has
## to be won back first.

## Change these two numbers to change the price.
const NEAR_COST := 10
const FAR_COST := 25

const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _BLDG := preload("res://scenes/interiors/shop_door.gd")
const _TOON_HALL := 2513
const _LIBRARY := 2518


## Where this task's button goes and what it costs. Empty when the task has
## nobody to see yet, or the Toon is already in that room.
static func plan(card: Dictionary, scene_path: String, tasks: ToonTasks) -> Dictionary:
	var kind := String(card.get("kind", ""))
	if not bool(card.get("ready", false)) and not (kind in ["visit", "deliver", "track"]):
		return {}
	var here := _LINKS.zone_for_scene(scene_path)
	if here == 0:
		here = _PLACES.hood_for_scene(scene_path)
	var turn := String(card.get("turn_in", ""))
	var trip := {}
	if turn == "hq":
		if _PLACES.is_toon_hq(scene_path):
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
	var near := here > 0 and _LINKS.hood_of(here) == int(trip["hood"])
	trip["cost"] = NEAR_COST if near else FAR_COST
	return trip


## Any Toon HQ will do, so use this street's own, then this playground's.
static func _hq_branch(here: int, tasks: ToonTasks) -> int:
	if here > 0:
		if _LINKS.has_toon_hq(here):
			return _LINKS.branch_of(here)
		if _LINKS.has_toon_hq(_LINKS.hood_of(here)):
			return _LINKS.hood_of(here)
	var last := tasks.return_hood() if tasks != null else 0
	return last if last > 0 and _LINKS.has_toon_hq(last) else 2000
