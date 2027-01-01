extends RefCounted

## Everything that raises what this Toon earns right now, and where each part comes from: their
## own boosts, their guild's boosters, events, a Cog invasion, and the place they are fighting in.
## They all multiply. The medals on the screen and in the gag menus show these rows, and
## fight_parts is also what the battle itself pays by.
##
## A row is one thing that is raised: {"kind", "of", "title", "times", "parts", "on", "left",
## "note"}. "of" is a gag track, a suit's department or -1 for all. "left" is the seconds until
## the first of its parts runs out, or -1. A part is {"from", "times", "left", "until",
## "counts"}, and "counts" is false when a bigger boost of the same sort is used instead.

const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _GUILD := preload("res://scenes/guilds/guild_boosts.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _BUILDING := preload("res://scenes/buildings/building_rules.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
## The same as HARD_CREDIT in street_fights.gd, which loads this script.
const _HARD_CREDIT := 1.5
const _DOUBLE_BEANS := 200
const _DOUBLE_GAGS := 25
## The events that only double the jellybeans from one thing. calendar_holidays.gd's bean_scale
## goes by the same ones.
const _BEAN_EVENTS: Array[Dictionary] = [
	{"where": "fishing", "ids": [98]},
	{"where": "Trolley Games", "ids": [97]},
	{"where": "parties", "ids": [49, 99]},
]
## ToontownBattleGlobals.getMintCreditMultiplier.
const _MINTS: Dictionary[int, float] = {12500: 2.0, 12600: 2.5, 12700: 3.0, 12800: 3.5}
## getCountryClubCreditMultiplier goes by the course.
const _COURSES: Array[float] = [2.0, 2.5, 3.0, 2.75]


## Every row for this Toon. In a battle, give it the fight to count the place as well.
static func rows(fight: Dictionary = {}) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if ToonRoster.avatar_id() <= 0:
		return found
	var mine := _BOOSTS.rows()
	_add_beans(found, mine)
	_add_gags(found, mine, fight)
	_add_promotion(found, mine, fight)
	for row: Dictionary in mine:
		if not bool(row["on"]):
			var part := _own_part(row)
			part["until"] = "waiting for its turn"
			part["left"] = -1.0
			found.append({"kind": row["kind"], "of": row["of"], "title": _title(row), "times": part["times"], "parts": [part], "on": false, "left": -1.0, "note": "It starts when another boost runs out. It has %s of play time left." % _BOOSTS.time_words(float(row["left"]))})
	return found


static func _add_beans(found: Array[Dictionary], mine: Array[Dictionary]) -> void:
	var parts := _shared(_GUILD.BEANS)
	if _HOLIDAYS.running(_DOUBLE_BEANS):
		parts.append(_part("Double Jellybeans event", 2.0, "until the event ends"))
	var doubled := not parts.is_empty()
	_add_own(parts, mine, _BOOSTS.BEANS, -1)
	if not parts.is_empty():
		var row := _row(_BOOSTS.BEANS, -1, "Jellybeans", parts)
		if doubled:
			row["note"] = "ToonTasks, Bounties and Bingo only get Just for Fun boosts."
		found.append(row)
	for event: Dictionary in _BEAN_EVENTS:
		for id: int in event["ids"]:
			if _HOLIDAYS.running(id):
				var more := parts.duplicate()
				more.append(_part("Double Beans for %s" % event["where"], 2.0, "until the event ends"))
				var row := _row(_BOOSTS.BEANS, -1, "Jellybeans from %s" % event["where"], more)
				if id == 98:
					row["note"] = "Fish Bingo only gets Just for Fun boosts."
				found.append(row)
				break


static func _add_gags(found: Array[Dictionary], mine: Array[Dictionary], fight: Dictionary) -> void:
	var parts := _shared(_GUILD.GAGS)
	parts.append_array(_open_parts(ToonNet.district_id(), not _in_facility()) if fight.is_empty() else fight_parts(fight))
	var every := parts.duplicate()
	_add_own(every, mine, _BOOSTS.GAGS, -1)
	if not every.is_empty():
		found.append(_row(_BOOSTS.GAGS, -1, "Gag experience", every))
	for own: Dictionary in mine:
		if bool(own["on"]) and own["kind"] == _BOOSTS.GAGS and int(own["of"]) >= 0:
			var these := parts.duplicate()
			_add_own(these, mine, _BOOSTS.GAGS, int(own["of"]))
			found.append(_row(_BOOSTS.GAGS, int(own["of"]), _title(own), these))


static func _add_promotion(found: Array[Dictionary], mine: Array[Dictionary], fight: Dictionary) -> void:
	var parts := _shared(_GUILD.PROMOTION)
	# An invasion or a place means nothing to a Toon with no suit to promote.
	if _HOLIDAYS.invading() and (not parts.is_empty() or _has_suit()):
		parts.append(_part("Cog invasion", 2.0, "until the invasion ends"))
	var place := _promotion_place(fight)
	var here := int(place.get("of", -1))
	if here >= 0 and _promotable(here):
		# This place only pays its own department, so that is the one to show.
		var these := parts.duplicate()
		if float(place["part"]["times"]) > 1.0:
			these.append(place["part"])
		_add_own(these, mine, _BOOSTS.PROMOTION, here)
		if not these.is_empty():
			found.append(_row(_BOOSTS.PROMOTION, here, _title({"kind": _BOOSTS.PROMOTION, "of": here}), these))
		return
	if place.has("part") and here < 0 and _has_suit():
		parts.append(place["part"])
	var every := parts.duplicate()
	_add_own(every, mine, _BOOSTS.PROMOTION, -1)
	if not every.is_empty():
		found.append(_row(_BOOSTS.PROMOTION, -1, "Cog suit promotion", every))
	for own: Dictionary in mine:
		if bool(own["on"]) and own["kind"] == _BOOSTS.PROMOTION and int(own["of"]) >= 0:
			var these := parts.duplicate()
			_add_own(these, mine, _BOOSTS.PROMOTION, int(own["of"]))
			found.append(_row(_BOOSTS.PROMOTION, int(own["of"]), _title(own), these))


static func _has_suit() -> bool:
	return range(5).any(_promotable)


static func _promotable(dept: int) -> bool:
	return DisguisePage.suit_complete(dept) and not DisguisePage.suit_maxed(dept)


## What the place multiplies suit promotion by, as {"of", "part"}. The numbers are the ones
## street_fight.gd and disguise_page.gd pay by. "of" is -1 where every department is paid.
static func _promotion_place(fight: Dictionary) -> Dictionary:
	var here := "in this battle"
	if int(fight.get("building", 0)) != 0:
		var stage := int(fight.get("floor", 0))
		return {"of": -1, "part": _part("Building floor %d" % (stage + 1), 1.0 + stage * 0.5, "on this floor")} if stage > 0 else {}
	if _in_factory(fight):
		return {"of": 3, "part": _part("Sellbot Factory", 4.0 + 0.5 * int(fight.get("factory_kind", 0)), here)}
	if _MINTS.has(int(fight.get("mint", 0))):
		return {"of": 2, "part": _part("Cashbot Mint", _MINTS[int(fight["mint"])], here)}
	var facility: Dictionary = fight.get("facility", {})
	match String(facility.get("kind", "")):
		"office":
			return {"of": 1, "part": _part("D.A. Office floor %d" % (int(facility["floor"]) + 1), 1.0 + float(facility["floor"]) * 0.5, "on this floor")}
		"course":
			return {"of": 0, "part": _part("Cog Golf Course", _COURSES[clampi(int(facility["which"]), 0, 3)], here)}
		"blueprint":
			return {"of": 4, "part": _part("Protobot facility", _TRIPS.PROTO_CREDIT[clampi(int(facility["which"]), 0, _TRIPS.PROTO_CREDIT.size() - 1)], here)}
	return {}


static func _in_factory(fight: Dictionary) -> bool:
	var slug := String(fight.get("slug", ""))
	return slug == "sellbot_factory" or slug.begins_with("sellbot_factory:")


static func _title(row: Dictionary) -> String:
	return _BOOSTS.title(row).left(1).to_upper() + _BOOSTS.title(row).substr(1)


## The guild's booster and the one from a daily gift, which every row of a kind shares. They
## never double twice: the gift's time waits while the guild's is on.
static func _shared(kind: String) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var gift := _GUILD.own_seconds(kind)
	var left := _GUILD.seconds(kind) - gift
	if left > 0:
		var part := _part("Your guild's booster", float(_GUILD.times(kind)))
		part["left"] = float(left)
		parts.append(part)
	if gift > 0:
		var part := _part("Daily Gift", float(_GUILD.times(kind)))
		if left > 0:
			part["counts"] = false
			part["until"] = "waiting for its turn"
		else:
			part["left"] = float(gift)
		parts.append(part)
	return parts


## This Toon's own boosts that reach a track or a department. Only the biggest one counts.
static func _add_own(parts: Array[Dictionary], mine: Array[Dictionary], kind: String, of: int) -> void:
	var best: Dictionary = {}
	for row: Dictionary in mine:
		if not bool(row["on"]) or row["kind"] != kind or not int(row["of"]) in [-1, of]:
			continue
		var part := _own_part(row)
		parts.append(part)
		if best.is_empty() or float(part["times"]) > float(best["times"]):
			if not best.is_empty():
				best["counts"] = false
			best = part
		else:
			part["counts"] = false


static func _own_part(row: Dictionary) -> Dictionary:
	var part := _part("Just for Fun boost", 1.0 + int(row["more"]) / 100.0)
	part["left"] = float(row["left"])
	return part


static func _part(from: String, times: float, until := "") -> Dictionary:
	return {"from": from, "times": times, "left": -1.0, "until": until, "counts": true}


static func _row(kind: String, of: int, title: String, parts: Array[Dictionary]) -> Dictionary:
	var left := -1.0
	for part: Dictionary in parts:
		var its := float(part["left"])
		if its >= 0.0 and bool(part["counts"]) and (left < 0.0 or its < left):
			left = its
	return {"kind": kind, "of": of, "title": title, "times": product(parts), "parts": parts, "on": true, "left": left, "note": ""}


static func product(parts: Array[Dictionary]) -> float:
	var times := 1.0
	for part: Dictionary in parts:
		if bool(part["counts"]):
			times *= float(part["times"])
	return times


## What counts in every battle of a district: the Double Gag Experience event, or an invasion.
## They never add up. An invasion means nothing in the facilities.
static func _open_parts(district: int, invaded: bool) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	if invaded and _HOLIDAYS.invasion_scale(district) > 1:
		parts.append(_part("Cog invasion", float(_HOLIDAYS.invasion_scale(district)), "until the invasion ends"))
	if _HOLIDAYS.exp_scale() > 1:
		var event := _part("Double Gag Experience event", float(_HOLIDAYS.exp_scale()), "until the event ends")
		if not parts.is_empty():
			parts[0]["counts"] = false
			parts[0]["until"] = "the event counts instead"
		parts.append(event)
	return parts


## Whether this Toon is in a Factory, Mint, D.A. Office, Golf Course or Protobot facility.
static func _in_facility() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	return tree != null and tree.current_scene != null and _TRIPS.inside(tree.current_scene.scene_file_path)


## What a fight multiplies gag experience by, before anyone's own boosts.
static func fight_parts(fight: Dictionary) -> Array[Dictionary]:
	var here := "in this battle"
	# A boss battle goes by its round alone.
	var boss_round := int(fight.get("boss_round", 0))
	if boss_round > 0:
		return [_part("Boss battle", float(1 + boss_round), here)]
	var facility: Dictionary = fight.get("facility", {})
	var parts := _open_parts(int(fight.get("district", 0)), facility.is_empty() and not _in_factory(fight) and not _MINTS.has(int(fight.get("mint", 0))))
	if bool(fight.get("tough", false)):
		parts.append(_part("Hard Mode mini-boss", _HARD_CREDIT, here))
	if int(fight.get("building", 0)) != 0:
		var stage := int(fight.get("floor", 0))
		if stage > 0:
			parts.append(_part("Building floor %d" % (stage + 1), 1.0 + stage * 0.5, "on this floor"))
		var depts := int(fight.get("departments", 1))
		if _BUILDING.exp_scale(depts) > 1.0:
			parts.append(_part("%d departments in one building" % depts, _BUILDING.exp_scale(depts), "in this building"))
	# ToontownBattleGlobals.getFactoryCreditMultiplier. Factory gag credit is doubled.
	if _in_factory(fight):
		parts.append(_part("Sellbot Factory", 2.0 + 0.5 * int(fight.get("factory_kind", 0)), here))
	var minted := int(fight.get("mint", 0))
	if _MINTS.has(minted):
		parts.append(_part("Cashbot Mint", _MINTS[minted], here))
	# getStageCreditMultiplier goes by the floor.
	match String(facility.get("kind", "")):
		"office":
			if int(facility["floor"]) > 0:
				parts.append(_part("D.A. Office floor %d" % (int(facility["floor"]) + 1), 1.0 + float(facility["floor"]) * 0.5, "on this floor"))
		"course":
			parts.append(_part("Cog Golf Course", _COURSES[clampi(int(facility["which"]), 0, 3)], here))
		"blueprint":
			parts.append(_part("Protobot facility", _TRIPS.PROTO_CREDIT[clampi(int(facility["which"]), 0, _TRIPS.PROTO_CREDIT.size() - 1)], here))
	return parts


## "+150%"
static func percent(times: float) -> String:
	return "+%d%%" % roundi((times - 1.0) * 100.0)


## "2.5x"
static func times_words(times: float) -> String:
	return number(times) + "x"


static func number(times: float) -> String:
	return String.num(times, 2).trim_suffix(".0")
