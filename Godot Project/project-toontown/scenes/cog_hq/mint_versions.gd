extends RefCounted

## The second version of each hazard room in a made Mint. The room, its hazards, what
## they cost and its barrels are the same. The rhythm, the Goons' rounds and which
## barrel stands where are not. The floor's number picks the versions, so everyone in
## the group gets the same ones. The original floors never have one.

const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _BATTLES: PackedStringArray = ["2", "4", "6", "9", "12", "15"]

## Goons walk these points in their room, across and along.
const _ROOMS: Dictionary[String, Dictionary] = {
	# The stomper hangs at the top and then drops, and the gear turns the other way.
	"1": {
		"swap": [["barrel-10045", "barrel-10005"], ["barrel-10047", "barrel-10037"]],
		"things": {
			"stomp-10049": {"motion": 4, "period": 4.0},
			"gear-10020": {"speed": 5.0},
		},
	},
	# They hang at the top and drop, the middle one against the other two.
	"3": {
		"things": {
			"stomp-10000": {"motion": 4, "period": 3.6, "phase": 0.0},
			"stomp-10001": {"motion": 4, "period": 3.6, "phase": 0.5},
			"stomp-10002": {"motion": 4, "period": 3.6, "phase": 0.0},
		},
	},
	"5": {
		"goons": {
			10002: [[-65.0, -9.0], [-65.0, 9.0], [-52.0, 9.0], [-52.0, -9.0]],
			10004: [[-38.0, -11.0], [-38.0, 13.0]],
			10006: [[-27.0, -2.0], [-6.0, -2.0]],
			10009: [[7.0, -13.0], [23.0, -13.0]],
		},
	},
	"7": {
		"things": {
			"stomp-10016": {"motion": 4, "period": 5.0},
		},
	},
	# Two quick gears and two slow ones. The gaps between their teeth come round as often.
	"8": {
		"things": {
			"gear-10006": {"speed": 3.0},
			"gear-10007": {"speed": -5.0},
			"gear-10009": {"speed": 3.0},
			"gear-10014": {"speed": -5.0},
		},
	},
	# The middle one holds a Toon longer, and the ones at the ends go down sooner.
	"10": {
		"things": {
			"platform-10003": {"sink": 1.5, "rise": 1.5},
			"platform-10000": {"sink": 3.0, "rise": 3.0},
			"platform-10001": {"sink": 1.5, "rise": 1.5},
		},
	},
	# They all came down together. Here every other one is up while the rest are down.
	"11": {
		"swap": [["barrel-10169", "barrel-10181"], ["barrel-10171", "barrel-10177"]],
		"things": {
			"stomp-10054": {"phase": 0.5},
			"stomp-10056": {"phase": 0.5},
			"stomp-10058": {"phase": 0.5},
			"stomp-10166": {"phase": 0.5},
		},
	},
	# Longer rides and longer stops, and the last one runs a little behind the others.
	"13": {
		"things": {
			"mixer-10004": {"period": 10.0, "phase": 0.0, "wait": 0.3},
			"mixer-10005": {"period": 10.0, "phase": 0.5, "wait": 0.3},
			"mixer-10006": {"period": 10.0, "phase": 0.4, "wait": 0.3},
		},
	},
	"14": {
		"goons": {
			10001: [[-14.0, -38.0], [14.0, -38.0]],
			10005: [[-13.0, 43.0], [13.0, 43.0]],
			10006: [[-46.0, 20.0], [-36.0, 20.0], [-36.0, 30.0], [-46.0, 30.0]],
			10014: [[-30.0, -25.0], [-37.0, -33.0], [-45.0, -12.0], [-53.0, -21.0]],
			10016: [[44.0, 14.0], [44.0, 34.0]],
			10018: [[36.0, -26.0], [56.0, -26.0]],
			10021: [[-88.0, -7.0], [-76.0, 9.0]],
			10024: [[78.0, -7.0], [90.0, 9.0]],
		},
	},
	# The belt runs along with a Toon, the stompers come out one after the other, and
	# the two lifts trade speeds.
	"16": {
		"things": {
			"belt-10011": {"speed": -2.0},
			"stomp-10015": {"phase": 0.0},
			"stomp-10017": {"phase": 0.25},
			"stomp-10018": {"phase": 0.5},
			"stomp-10019": {"phase": 0.75},
			"mixer-10005": {"period": 5.0},
			"mixer-10006": {"period": 10.0},
		},
		"goons": {
			10014: [[-4.0, 9.0], [4.0, 9.0], [4.0, 1.0], [-4.0, 1.0]],
			10025: [[4.0, -11.0], [-4.0, -11.0], [-4.0, -4.0], [4.0, -4.0]],
		},
	},
}


## Marks each hazard room with its version, 0 or 1, and sends the Goons of a second
## version on their other rounds.
## The version of each battle room. mint_redesign.gd has what is different in them.
static func of_battles(mint: int, number: int) -> Dictionary[String, int]:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 4099 + mint + 50
	var found: Dictionary[String, int] = {}
	for id: String in _BATTLES:
		found[id] = dice.randi_range(0, 1)
	return found


static func choose(mint: int, number: int, the_floor: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 4099 + mint
	for piece: Dictionary in the_floor["pieces"]:
		if String(piece["kind"]) == "room" and _NEW.is_new(int(piece["id"])):
			piece["version"] = dice.randi_range(0, 1)
	for id: String in _ROOMS:
		var version := dice.randi_range(0, 1)
		for piece: Dictionary in the_floor["pieces"]:
			if String(piece["kind"]) != "room" or str(int(piece["id"])) != id:
				continue
			piece["version"] = version
			if version == 1 and _ROOMS[id].has("goons"):
				_send(the_floor["goons"], int(id), _ROOMS[id]["goons"], _at(piece))


static func _send(goons: Array, room: int, rounds: Dictionary, at: Transform3D) -> void:
	for goon: Dictionary in goons:
		if int(goon["in"]) != room or not rounds.has(int(goon["id"])):
			continue
		var route: Array[Vector3] = []
		for spot: Array in rounds[int(goon["id"])]:
			route.append(at * Vector3(float(spot[0]), 0.0, float(spot[1])))
		goon["route"] = route


static func _at(piece: Dictionary) -> Transform3D:
	var sides: Array[Vector3] = []
	for key: String in ["x", "y", "z", "o"]:
		var row: Array = piece[key]
		sides.append(Vector3(row[0], row[1], row[2]))
	return Transform3D(Basis(sides[0], sides[1], sides[2]), sides[3])


## What is different about each hazard of this room, by its name.
static func changes(piece: Dictionary) -> Dictionary:
	if int(piece.get("version", 0)) != 1 or not _ROOMS.has(str(int(piece["id"]))):
		return {}
	return (_ROOMS[str(int(piece["id"]))] as Dictionary).get("things", {})


## Trades the places of a second version's barrels.
static func swap_barrels(piece: Dictionary, found: Dictionary) -> void:
	if int(piece.get("version", 0)) != 1 or not _ROOMS.has(str(int(piece["id"]))):
		return
	for pair: Array in (_ROOMS[str(int(piece["id"]))] as Dictionary).get("swap", []):
		var one := found.get(pair[0]) as Node3D
		var other := found.get(pair[1]) as Node3D
		if one == null or other == null:
			continue
		var place := one.global_transform
		one.global_transform = other.global_transform
		other.global_transform = place
