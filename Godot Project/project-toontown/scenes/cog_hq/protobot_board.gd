extends RefCounted

## The Cogs waiting in the four Protobot buildings. facility_trips.gd keeps them. Each group is one fight of Cogs as different as can be, and the last has the boss.

const _SCALE := preload("res://scenes/cog_hq/party_scale.gd")
## [level, across, north] for each Cog. The first one of the last group is the boss.
const _GROUPS: Array = [
	[
		[[9, -5.0, 37.0], [9, 0.0, 39.0], [9, 5.0, 37.0]],
		[[9, -5.0, 276.0], [10, 0.0, 278.0], [9, 5.0, 276.0]],
		[[12, 0.0, 349.0], [10, -7.0, 346.0], [10, 7.0, 346.0], [10, 11.0, 342.0]],
	],
	[
		[[10, -5.0, 39.0], [10, 0.0, 41.0], [10, 5.0, 39.0]],
		[[10, -7.5, 270.0], [11, -2.5, 272.0], [11, 2.5, 272.0], [10, 7.5, 270.0]],
		[[14, 0.0, 491.0], [11, -7.0, 488.0], [11, 7.0, 488.0], [11, 11.0, 484.0]],
	],
	[
		[[11, -5.0, 39.0], [11, 0.0, 41.0], [11, 5.0, 39.0]],
		[[11, -7.5, 310.0], [12, -2.5, 312.0], [12, 2.5, 312.0], [11, 7.5, 310.0]],
		[[12, -7.5, 594.0], [12, -2.5, 596.0], [12, 2.5, 596.0], [12, 7.5, 594.0]],
		[[16, 0.0, 686.0], [12, -7.0, 683.0], [12, 7.0, 683.0], [12, 12.0, 679.0]],
	],
	[
		[[6, -5.0, 37.0], [7, 0.0, 39.0], [6, 5.0, 37.0]],
		[[10, 0.0, 323.0], [7, -7.0, 320.0], [8, 7.0, 320.0]],
	],
]
## The second set of helpers waits in the glass tubes behind the Mastermind, one for
## each toon. They come out when one Cog or none is left standing.
const _TUBES: Array = [[12, -18.0, 698.0], [12, 18.0, 698.0], [12, 0.0, 702.0]]
const _TUBE_PLACE := 2
## Which Cogs besides the boss are v3.0, as [group, place in it], for each building.
## Blueprint Hall and the Concept Lab only have their boss. The boss of every building is one.
const _THIRD: Array = [[], [[1, 1]], [[1, 1], [2, 1], [2, 2]], []]
## How far above its own levels a Protobot may be. The Test Chamber has pushed them.
const _PUSHED: Array[int] = [4, 4, 8, 4]
## Only met at the end of the Test Chamber, so it is not in the Cog list: nothing
## that picks from the list can put it on a street or in an invasion.
const _MASTERMIND := {"code": "mt", "name": "The Mastermind", "body": "a", "height": 8.95, "head_tall": 2.4, "type": 8}
## Which Cog the boss of each place is, their own name, and how much too big they are.
const _BOSSES: Array[Dictionary] = [
	{"code": "rd", "name": "Head Drafter", "size": 2.0},
	{"code": "te", "name": "Works Manager", "size": 2.3},
	{"code": "mt", "name": "The Mastermind", "size": 1.75},
	{"code": "tk", "name": "Head of Ideas", "size": 1.8},
]


static func roll(toons: int, which: int = 0) -> Array:
	var groups: Array = _GROUPS[clampi(which, 0, _GROUPS.size() - 1)]
	var leader: Dictionary = _BOSSES[clampi(which, 0, _BOSSES.size() - 1)]
	var protobots: Array[Dictionary] = []
	for row: Dictionary in CogCatalog.cog_rows():
		if String(row.get("dept", "")) == "p":
			protobots.append(row)
	protobots.append(_MASTERMIND)
	var made: Array = []
	for cell: int in groups.size():
		var used: PackedStringArray = []
		for index: int in (groups[cell] as Array).size():
			var plan: Array = groups[cell][index]
			var level := int(plan[0])
			var boss := cell == groups.size() - 1 and index == 0
			var able: Array[Dictionary] = []
			var again: Array[Dictionary] = []
			for row: Dictionary in protobots:
				var rank := int(row.get("type", 1))
				if (boss and String(row["code"]) == String(leader["code"])) or (not boss and row != _MASTERMIND and level >= rank and level <= rank + _PUSHED[clampi(which, 0, _PUSHED.size() - 1)]):
					(again if used.has(String(row["code"])) else able).append(row)
			# Few Protobots get as high as the last rooms ask, so one may come twice.
			if able.is_empty():
				able = again
			if able.is_empty():
				continue
			var pick: Dictionary = able.pick_random()
			used.append(String(pick["code"]))
			var suit := _suit(pick, _SCALE.level(level, toons), plan, cell, leader if boss else {})
			if boss or [cell, index] in _THIRD[clampi(which, 0, _THIRD.size() - 1)]:
				StreetSuits.dress_v3(suit)
			if boss and which == _TUBE_PLACE:
				suit["outfit"] = preload("res://scenes/cogs/cog_outfits.gd").WARDEN
			made.append({"do_id": 0, "phase": 1, "position": [0.0, 0.0, 0.0], "yaw": 0.0, "cog": suit})
	if which == _TUBE_PLACE:
		var spares: Array[Dictionary] = protobots.filter(func(row: Dictionary) -> bool: return int(row.get("type", 1)) >= 4 and row != _MASTERMIND)
		spares.shuffle()
		for tube: int in mini(toons, _TUBES.size()):
			var spare := _suit(spares[tube], _SCALE.level(int(_TUBES[tube][0]), toons), _TUBES[tube], groups.size() - 1, {})
			spare["tube"] = tube if tube == 0 else 3 - tube
			made.append({"do_id": 0, "phase": 1, "position": [0.0, 0.0, 0.0], "yaw": 0.0, "cog": spare})
	return made


static func _suit(row: Dictionary, level: int, plan: Array, cell: int, leader: Dictionary) -> Dictionary:
	var suit := {
		"code": String(row["code"]), "name": String(row["name"]), "dept": "p", "body": String(row["body"]),
		"height": float(row["height"]), "head_tall": float(row.get("head_tall", 0.0)),
		"level": level, "cell": cell, "pos": [float(plan[1]), 0.0, -float(plan[2])],
	}
	if not leader.is_empty():
		var size := float(leader["size"])
		suit["boss"] = 1
		suit["name"] = String(leader["name"])
		suit["size"] = size
		suit["height"] = float(row["height"]) * size
		suit["head_tall"] = float(row.get("head_tall", 0.0)) * size
	return suit
