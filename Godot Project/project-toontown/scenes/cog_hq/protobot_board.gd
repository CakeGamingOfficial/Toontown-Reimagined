extends RefCounted

## The Cogs waiting in the four Protobot buildings. facility_trips.gd keeps them. Each group is one fight of Cogs as different as can be, and the last has the boss.
## protobot_maker.gd says which rooms they stand in.

const _SCALE := preload("res://scenes/cog_hq/party_scale.gd")
const _MAKER := preload("res://scenes/cog_hq/protobot_maker.gd")
## The kinds in a full row for each building: 1 for a plain Cog, 2 for a v2.0 and 3 for
## a v3.0. A smaller group loses the last ones first.
const _MIX: Array = [[1, 2, 2, 2], [1, 2, 2, 3], [1, 2, 3, 3], [1, 1, 2, 2]]
## The same for the helpers of the boss, who takes the first place in his row.
const _HELPERS: Array = [[1, 2, 2], [1, 2, 2], [1, 2, 3], [1, 2, 2]]
## Every row is somewhere from the first level to the last, and gets harder on the way.
const _LEVELS := Vector2i(10, 12)
const _BOSS_LEVELS: Array[int] = [13, 14, 15, 12]
## Where a row stands around the middle of its room, and where the helpers do.
const _SPOTS: Array[Vector2] = [Vector2(-2.5, 2), Vector2(2.5, 2), Vector2(-7.5, 0), Vector2(7.5, 0)]
const _TRIO: Array[Vector2] = [Vector2(0, 2), Vector2(-5, 0), Vector2(5, 0)]
const _BESIDE: Array[Vector2] = [Vector2(-7, -3), Vector2(7, -3), Vector2(11, -7)]
## The second set of helpers waits in the glass tubes behind the Mastermind, one for
## each toon. They come out when one Cog or none is left standing.
const _TUBES: Array = [[12, -18.0, 698.0], [12, 18.0, 698.0], [12, 0.0, 702.0]]
const _TUBE_PLACE := 2
## How far above its own levels a Protobot may be. These buildings push them.
const _PUSHED := 8
## Only met at the end of the Test Chamber, so it is not in the Cog list: nothing
## that picks from the list can put it on a street or in an invasion.
const _MASTERMIND := {"code": "mt", "name": "The Mastermind", "body": "a", "height": 8.95, "head_tall": 2.4, "type": 8}
## Which Cog the boss of each place is, the title they go by, and how much too big they are.
const _BOSSES: Array[Dictionary] = [
	{"code": "rd", "name": "Lab Warden", "size": 2.0},
	{"code": "te", "name": "Lab Warden", "size": 2.3},
	{"code": "mt", "name": "The Mastermind", "size": 1.75},
	{"code": "tk", "name": "Lab Warden", "size": 1.8},
]


static func roll(toons: int, which: int, number: int) -> Array:
	var hall := clampi(which, 0, _MIX.size() - 1)
	var leader: Dictionary = _BOSSES[hall]
	var protobots: Array[Dictionary] = []
	for row: Dictionary in CogCatalog.cog_rows():
		if String(row.get("dept", "")) == "p":
			protobots.append(row)
	var made: Array = []
	var rows := _MAKER.rows(hall, number)
	for cell: int in rows.size():
		var room: Dictionary = rows[cell]
		var middle: float = float(_MAKER.ROOMS[int(room["building"])][int(room["room"])]["row"]) + float(room["shift"])
		var last := cell == rows.size() - 1
		var size := _SCALE.row_size(toons)
		var kinds: Array = (_HELPERS[hall] as Array).slice(0, size - 1) if last else (_MIX[hall] as Array).slice(0, size)
		var used: PackedStringArray = []
		if last:
			var boss: Dictionary = _MASTERMIND if String(leader["code"]) == String(_MASTERMIND["code"]) else protobots.filter(func(row: Dictionary) -> bool: return String(row["code"]) == String(leader["code"]))[0]
			var suit := _suit(boss, _SCALE.level(_BOSS_LEVELS[hall], toons), Vector2(0.0, middle), cell, leader)
			StreetSuits.dress_v3(suit)
			suit["outfit"] = preload("res://scenes/cogs/cog_outfits.gd").WARDEN
			made.append(_row(suit))
		# The hardest level comes nearer with every row.
		var top := roundi(lerpf(_LEVELS.x, _LEVELS.y, float(cell) / maxf(rows.size() - 1, 1.0)))
		for index: int in kinds.size():
			var level := _LEVELS.y if last else maxi(top - (kinds.size() - 1 - index) % 2, _LEVELS.x)
			var pick := _pick(protobots, level, used)
			used.append(String(pick["code"]))
			var spot: Vector2 = _BESIDE[index] if last else (_TRIO[index] if kinds.size() == 3 else _SPOTS[index])
			var suit := _suit(pick, _SCALE.level(level, toons), Vector2(spot.x, middle + spot.y), cell, {})
			if int(kinds[index]) == 2:
				StreetSuits.dress_v2(suit)
			elif int(kinds[index]) == 3:
				StreetSuits.dress_v3(suit)
			made.append(_row(suit))
	if hall == _TUBE_PLACE:
		var shift := float((rows[-1] as Dictionary)["shift"])
		var spares: Array[Dictionary] = protobots.filter(func(row: Dictionary) -> bool: return int(row.get("type", 1)) >= 4)
		spares.shuffle()
		for tube: int in mini(toons, _TUBES.size()):
			var spare := _suit(spares[tube], _SCALE.level(int(_TUBES[tube][0]), toons), Vector2(_TUBES[tube][1], float(_TUBES[tube][2]) + shift), rows.size() - 1, {})
			spare["tube"] = tube if tube == 0 else 3 - tube
			made.append(_row(spare))
	return made


static func _row(suit: Dictionary) -> Dictionary:
	return {"do_id": 0, "phase": 1, "position": [0.0, 0.0, 0.0], "yaw": 0.0, "cog": suit}


## Any Protobot that can be this level. Nobody comes twice in a row.
static func _pick(protobots: Array[Dictionary], level: int, used: PackedStringArray) -> Dictionary:
	var able: Array[Dictionary] = protobots.filter(func(row: Dictionary) -> bool:
		var rank := int(row.get("type", 1))
		return level >= rank and level <= rank + _PUSHED and not used.has(String(row["code"])))
	return able.pick_random()


static func _suit(row: Dictionary, level: int, at: Vector2, cell: int, leader: Dictionary) -> Dictionary:
	var suit := {
		"code": String(row["code"]), "name": String(row["name"]), "dept": "p", "body": String(row["body"]),
		"height": float(row["height"]), "head_tall": float(row.get("head_tall", 0.0)),
		"level": level, "cell": cell, "pos": [at.x, 0.0, -at.y],
	}
	if not leader.is_empty():
		var size := float(leader["size"])
		suit["boss"] = 1
		suit["name"] = String(leader["name"])
		suit["size"] = size
		suit["height"] = float(row["height"]) * size
		suit["head_tall"] = float(row.get("head_tall", 0.0)) * size
	return suit
