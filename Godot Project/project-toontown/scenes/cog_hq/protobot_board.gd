extends RefCounted

## The Cogs waiting in Blueprint Hall. facility_trips.gd keeps them. Each group
## is one fight, all different: the front desk, the archive and the Head Drafter's office.

const _SCALE := preload("res://scenes/cog_hq/party_scale.gd")
const _BOSS_SIZE := 2.0
## [level, across, north] for each Cog. The first one of the last group is the boss.
const _GROUPS: Array = [
	[[8, -5.0, 37.0], [9, 0.0, 39.0], [8, 5.0, 37.0]],
	[[9, -5.0, 276.0], [10, 0.0, 278.0], [9, 5.0, 276.0]],
	[[12, 0.0, 349.0], [10, -7.0, 346.0], [10, 7.0, 346.0], [10, 11.0, 342.0]],
]


static func roll(toons: int) -> Array:
	var protobots: Array[Dictionary] = []
	for row: Dictionary in CogCatalog.cog_rows():
		if String(row.get("dept", "")) == "p":
			protobots.append(row)
	var made: Array = []
	for cell: int in _GROUPS.size():
		var used: PackedStringArray = []
		for index: int in (_GROUPS[cell] as Array).size():
			var plan: Array = _GROUPS[cell][index]
			var level := int(plan[0])
			var boss := cell == _GROUPS.size() - 1 and index == 0
			var able: Array[Dictionary] = []
			for row: Dictionary in protobots:
				var rank := int(row.get("type", 1))
				if used.has(String(row["code"])):
					continue
				if (boss and rank == 1) or (not boss and level >= rank and level <= rank + 4):
					able.append(row)
			if able.is_empty():
				continue
			var pick: Dictionary = able.pick_random()
			used.append(String(pick["code"]))
			made.append({"do_id": 0, "phase": 1, "position": [0.0, 0.0, 0.0], "yaw": 0.0, "cog": _suit(pick, _SCALE.level(level, toons), plan, cell, boss)})
	return made


static func _suit(row: Dictionary, level: int, plan: Array, cell: int, boss: bool) -> Dictionary:
	var suit := {
		"code": String(row["code"]), "name": String(row["name"]), "dept": "p", "body": String(row["body"]),
		"height": float(row["height"]), "head_tall": float(row.get("head_tall", 0.0)),
		"level": level, "cell": cell, "pos": [float(plan[1]), 0.0, -float(plan[2])],
	}
	if boss:
		suit["boss"] = 1
		suit["name"] = "Head Drafter"
		suit["size"] = _BOSS_SIZE
		suit["height"] = float(row["height"]) * _BOSS_SIZE
		suit["head_tall"] = float(row.get("head_tall", 0.0)) * _BOSS_SIZE
	return suit
