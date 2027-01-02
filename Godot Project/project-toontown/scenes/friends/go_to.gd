extends RefCounted

## The Go To button, from the friends list and from a Toon's panel.

const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _WORN_SUIT := preload("res://scenes/cogs/worn_suit.gd")
## Only the Toons who boarded or lined up together are in these.
const _GAMES: PackedStringArray = ["trolley_ride.tscn", "kart_race.tscn"]


## Why nobody can drop in on this Toon where they are, or "". The district is not looked at.
static func closed(av: int, called: String) -> String:
	var where := ToonSocial.lookup(av)
	var full := String(where.get("place", ""))
	if full == "":
		return "%s went away." % called
	# SuitInterior.setTeleportAvailable(0). Only the Toons who rode up together are in there.
	if bool(where.get("upstairs", false)) or _VISIT.plain(full).get_file() in _GAMES:
		return "%s is busy right now; try again later." % called
	var place := _VISIT.plain(full)
	var owner := _VISIT.owner_in(full)
	if _here() != full:
		# A group in a Cog HQ building rode in together. Nobody drops in on them.
		if _TRIPS.inside(place):
			return "%s is busy right now; try again later." % called
		var kept_out := _WORN_SUIT.kept_out(place)
		if kept_out != "":
			return kept_out
		if full.contains("?party="):
			var party := load("res://scenes/parties/toon_party.gd") as GDScript
			if not bool(party.call("visit_key", full.get_slice("?party=", 1))):
				return "%s is at a private party." % called
		if owner > 0 and owner != ToonRoster.avatar_id():
			if not FriendsBook.knows(owner):
				return "Sorry, %s is in a toon's estate that you are not friends with." % called
			if _VISIT.card_of(owner).is_empty():
				return "%s is busy right now; try again later." % called
	return ""


static func _here() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return ""
	return _VISIT.place_key(tree.current_scene.scene_file_path)


## Takes this Toon to theirs. Returns what to say when it can't, or "".
static func friend(av: int, called: String, host: Node) -> String:
	var where := ToonSocial.lookup(av)
	if not where.is_empty() and int(where.get("district", -1)) != ToonNet.district_id():
		return "You cannot teleport to a friend in a different district."
	var no := closed(av, called)
	if no != "":
		return no
	var full := String(where["place"])
	var tree := Engine.get_main_loop() as SceneTree
	var here := _here()
	var place := _VISIT.plain(full)
	var owner := _VISIT.owner_in(full)
	var point := Vector3(float(where.get("x", 0.0)), float(where.get("y", 0.0)), float(where.get("z", 0.0)))
	var heading := float(where.get("heading", 0.0))
	# The rooms of a Cog building float far above its street, and The Wet Blanket's attic far
	# above Toon Hall. Only the Toons inside have them.
	if (place.begins_with("res://scenes/streets/") or place.ends_with("/toon_hall.tscn")) and point.y > 200.0:
		return "%s is busy right now; try again later." % called
	var toon := tree.current_scene.get_node_or_null("PlaygroundToon") if tree != null and tree.current_scene != null else null
	if toon != null:
		if bool(toon.call("battle_busy")):
			return "You can't leave right now."
		if bool(toon.call("_is_sad")):
			return "You need more laff to teleport."
		var leave := func() -> void:
			if owner > 0:
				_VISIT.visit(owner)
		ToonSocial.visit_av = av
		_tell_them(av)
		toon.call("teleport_to_friend", "" if here == full else place, point, heading, leave)
		return ""
	# The Toontorial has no holes to throw.
	point += Vector3(3.0, 0.0, 0.0)
	if here == full:
		if host == null or not host.has_method("visit_friend"):
			return "You can't reach %s from here." % called
		_tell_them(av)
		host.call("visit_friend", point, heading)
		return ""
	_tell_them(av)
	ToonSocial.visit_on = true
	ToonSocial.visit_scene = place
	ToonSocial.visit_point = point
	ToonSocial.visit_heading = heading
	if owner > 0:
		_VISIT.visit(owner)
	ToonLoading.change_to(place)
	return ""


static func _tell_them(av: int) -> void:
	var social := ToonSocial.live()
	if social != null:
		social.visiting(av)
