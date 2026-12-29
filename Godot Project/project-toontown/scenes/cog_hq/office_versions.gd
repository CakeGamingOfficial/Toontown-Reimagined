extends RefCounted

## A second version of each D.A. Office hazard room. The walls, floor and exits stay
## the same, and so do the number of hazards and what they take off. The office and the
## number of a made run pick the versions, so everyone in a group gets the same ones.
## The original runs never have a second version.

const _REDESIGN := preload("res://scenes/cog_hq/mint_redesign.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _BOILER := 4
const _MINT_BOILER := "2"
## The second place of a battle room's row, the way mint_redesign.gd writes one. The
## Boiler Room is the Mint's and has its rows there.
const _ROWS: Dictionary[int, Array] = {
	104: [Vector3(-88.0, 0.0, 0.0), Vector3(0.0, 0.0, 4.0), 90.0],
	105: [Vector3(24.0, 0.0, -12.0), Vector3(4.0, 0.0, 0.0), 180.0],
}

## "things" is what changes about a hazard, by its id, written the way offices.json
## writes it. A light can also start part of the way along ("lightStart") or go to its
## marks in the other order ("lightBack"), and a mover can start later ("shift").
## "goons" are new rounds: spots on the room's floor, as x and z. "swap" trades the
## places of two barrels.
const _ROOMS: Dictionary[int, Dictionary] = {
	3: {
		"swap": [[100013, 100014]],
		"things": {
			100000: {"period": 2.6, "phaseShift": 0.5},
			100001: {"period": 2.6, "phaseShift": 0.0},
			100009: {"period": 2.6, "phaseShift": 0.25},
			100010: {"period": 2.6, "phaseShift": 0.75},
			100002: {"lightStart": 0.5},
			100005: {"lightStart": 0.5},
		},
	},
	5: {
		"goons": {
			10002: [[-64.0, 6.0], [-46.0, 6.0]],
			10004: [[-28.0, -14.0], [-28.0, 14.0]],
			10006: [[-14.0, -4.0], [2.0, -4.0], [2.0, 12.0], [-14.0, 12.0]],
			10009: [[16.0, -16.0], [-12.0, -16.0]],
		},
	},
	6: {
		"swap": [[10169, 10181], [10171, 10177]],
		"things": {
			10054: {"phaseShift": 0.5},
			10056: {"phaseShift": 0.5},
			10058: {"phaseShift": 0.5},
			10166: {"phaseShift": 0.5},
		},
	},
	7: {
		"things": {
			100000: {"lightBack": true, "lightStart": 0.5},
			100004: {"lightBack": true, "lightStart": 0.3},
			100008: {"lightBack": true, "lightStart": 0.6},
			100012: {"lightStart": 0.5},
			100034: {"lightStart": 0.5},
			100037: {"lightBack": true, "lightStart": 0.2},
			100041: {"lightStart": 0.5},
		},
	},
	9: {
		"goons": {
			100001: [[-60.0, -8.0], [-30.0, -34.0], [30.0, -34.0], [60.0, -8.0], [30.0, -34.0], [-30.0, -34.0]],
		},
	},
	11: {
		"things": {
			100006: {"motion": 4, "phaseShift": 0.5},
			100007: {"motion": 4, "phaseShift": 0.0},
			100018: {"motion": 3, "period": 3.0},
			100014: {"lightStart": 0.5},
		},
	},
	12: {
		"swap": [[100016, 100017]],
		"things": {
			100011: {"shift": 0.5},
			100001: {"lightBack": true, "lightStart": 0.4},
			100002: {"lightBack": true, "lightStart": 0.8},
			100003: {"lightBack": true, "lightStart": 0.4},
			100004: {"lightBack": true, "lightStart": 0.6},
			100005: {"lightBack": true, "lightStart": 0.2},
		},
	},
	100: {
		"goons": {
			10001: [[38.0, -38.0], [38.0, -14.0]],
			10008: [[20.0, 8.0], [44.0, 8.0]],
			10012: [[10.0, 28.0], [10.0, 6.0]],
			10020: [[-62.0, -12.0], [-42.0, -12.0]],
			10047: [[-24.0, -38.0], [-4.0, -38.0], [-14.0, -22.0]],
			10052: [[-60.0, 28.0], [-44.0, 28.0], [-50.0, 10.0]],
			10057: [[4.0, -20.0], [4.0, 2.0]],
		},
	},
	101: {
		"things": {
			10004: {"phaseShift": 0.75},
			10013: {"phaseShift": 0.0},
			10014: {"phaseShift": 0.5},
			10016: {"phaseShift": 0.25},
			10022: {"phaseShift": 0.4},
			10023: {"phaseShift": 0.0},
			10039: {"phaseShift": 0.4},
			10040: {"phaseShift": 0.0},
			10030: {"phaseShift": 0.25},
			10051: {"phaseShift": 0.25},
			10053: {"phaseShift": 0.25},
			10055: {"phaseShift": 0.25},
			10006: {"lightStart": 0.5},
			10010: {"lightStart": 0.5},
			10018: {"lightStart": 0.5},
			10024: {"lightStart": 0.5},
			10025: {"lightStart": 0.5},
			10041: {"lightStart": 0.5},
			10042: {"lightStart": 0.5},
			10060: {"lightStart": 0.5},
			10062: {"lightStart": 0.5},
			10063: {"lightStart": 0.5},
			10065: {"lightStart": 0.5},
		},
	},
	102: {
		"goons": {
			10005: [[-95.0, -12.0], [-42.0, -22.0], [-95.0, 12.0]],
			10011: [[-30.0, -28.0], [0.0, -46.0], [8.0, -30.0]],
			10017: [[32.0, -20.0], [56.0, -18.0], [48.0, -34.0], [32.0, -36.0]],
			10022: [[26.0, 30.0], [56.0, 12.0], [56.0, 30.0]],
		},
	},
	103: {
		"things": {
			10010: {"shift": 0.5},
			10035: {"shift": 0.5},
			10037: {"shift": 0.5},
			10041: {"phaseShift": 0.5},
			10043: {"phaseShift": 0.5},
			10056: {"lightBack": true, "lightStart": 0.5},
			10057: {"lightBack": true, "lightStart": 0.5},
			10071: {"lightBack": true, "lightStart": 0.5},
			10072: {"lightBack": true, "lightStart": 0.5},
		},
	},
}


## Marks each hazard room of a made run with its version, 0 or 1.
static func choose(office: int, number: int, run: Array[Dictionary]) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 4099 + office
	var picked: Dictionary[int, int] = {}
	for room: int in _ROOMS:
		picked[room] = dice.randi_range(0, 1)
	for the_floor: Dictionary in run:
		for piece: Dictionary in the_floor["pieces"]:
			if picked.has(int(piece.get("room", -1))):
				piece["version"] = picked[int(piece["room"])]
	_choose_battles(office, number, run)
	_choose_new(office, number, run)


static func _choose_new(office: int, number: int, run: Array[Dictionary]) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 4099 + office + 75
	var version := dice.randi_range(0, 1)
	for the_floor: Dictionary in run:
		for piece: Dictionary in the_floor["pieces"]:
			var room := int(piece.get("room", -1))
			if not _NEW.is_new(room):
				continue
			piece["version"] = version
			if _NEW.rows(room) == 0:
				continue
			var spots: Array = (load(_NEW.path(room)) as GDScript).call("cogs", version)
			for index: int in spots.size():
				piece["cogs"][index]["pos"] = spots[index]["pos"]
				piece["cogs"][index]["yaw"] = spots[index]["yaw"]


static func _choose_battles(office: int, number: int, run: Array[Dictionary]) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 4099 + office + 50
	var picked: Dictionary[int, int] = {_BOILER: dice.randi_range(0, 1)}
	for room: int in _ROWS:
		picked[room] = dice.randi_range(0, 1)
	for the_floor: Dictionary in run:
		for index: int in (the_floor["pieces"] as Array).size():
			var piece: Dictionary = the_floor["pieces"][index]
			var room := int(piece.get("room", -1))
			if not picked.has(room):
				continue
			piece["version"] = picked[room]
			for lock: Dictionary in the_floor["locks"]:
				if int(lock["piece"]) == index:
					lock["version"] = picked[room]
			if picked[room] == 1:
				_move_rows(piece["cogs"], _REDESIGN.second_rows(_MINT_BOILER) if room == _BOILER else {0: _ROWS[room]})


static func _move_rows(cogs: Array[Dictionary], rows: Dictionary) -> void:
	var placed: Dictionary[int, int] = {}
	for cog: Dictionary in cogs:
		var cell := int(cog["cell"])
		_REDESIGN.stand(cog, rows[cell], int(placed.get(cell, 0)))
		placed[cell] = int(placed.get(cell, 0)) + 1
		# These places are in the room, not by one of its marks.
		cog["parent"] = 0


## What is different about each hazard of this room, by its id.
static func changes(piece: Dictionary) -> Dictionary:
	return _part(piece, "things", {})


## The new rounds of this room's Goons, by the Goon's id.
static func rounds(piece: Dictionary) -> Dictionary:
	return _part(piece, "goons", {})


## The barrels that trade places, two at a time.
static func swaps(piece: Dictionary) -> Array:
	return _part(piece, "swap", [])


static func _part(piece: Dictionary, part: String, none: Variant) -> Variant:
	if int(piece.get("version", 0)) != 1 or not _ROOMS.has(int(piece["room"])):
		return none
	return (_ROOMS[int(piece["room"])] as Dictionary).get(part, none)
