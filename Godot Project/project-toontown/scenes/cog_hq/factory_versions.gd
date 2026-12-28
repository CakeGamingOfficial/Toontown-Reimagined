extends RefCounted

## The second version of each hazard room in a made Factory. The room, its hazards,
## what they cost and its barrels are the same. The rhythm, the Goons' rounds and
## which barrel stands where are not. The Factory's number picks the versions, so
## everyone in the group gets the same ones.

const _ROOMS := {
	# The first three come down one after the other, so a Toon can run along behind the
	# wave. The last four keep one beat and take turns.
	"stompers": {
		"swap": [["healBarrel-20092", "gagBarrel-20093"]],
		"things": {
			20003: {"period": 2.5, "phase": 0.0},
			20002: {"period": 2.5, "phase": 0.72},
			20001: {"period": 2.5, "phase": 0.44},
			20004: {"period": 2.0, "phase": 0.0},
			20005: {"period": 2.0, "phase": 0.5},
			20006: {"period": 2.0, "phase": 0.5},
			20007: {"period": 2.0, "phase": 0.0},
		},
	},
	# The same four speeds, fastest first, and every other gear turns the other way. The
	# belt runs away from the way in, not toward it.
	"lava": {
		"swap": [["healBarrel-20011", "gagBarrel-20020"], ["beanBarrel-10011", "gagBarrel-20021"]],
		"things": {
			10005: {"speed": -2.0},
			10006: {"deg": -47.0},
			10007: {"deg": 40.0},
			10008: {"deg": -30.0},
			10009: {"deg": 20.0},
		},
	},
	# These were worked out so that every jump comes round, and a crossing takes about as
	# long as in the first version.
	"paint": {
		"swap": [["beanBarrel-20017", "gagBarrel-10025"], ["gagBarrel-10021", "gagBarrel-10024"]],
		"things": {
			10020: {"phase": 0.75},
			10019: {"phase": 0.25},
			10018: {"phase": 0.75},
			10017: {"phase": 0.25},
		},
	},
	# Two Goons walked the whole way round together. Here each has half of it.
	"east_catwalk": {
		"things": {
			20072: {"points": [[-2.993, -21.085, 0.0], [5.209, -20.966, 0.0], [3.1, 45.0, 0.0]]},
			20071: {"points": [[-3.549, 57.295, 0.0], [2.164, 74.742, 0.0], [-50.439, 78.55, 0.0], [-52.042, 58.831, 0.0]]},
			20089: {"points": [[39.1847, -76.5356, -5.0], [0.7872, -74.4461, -5.0], [0.7267, -48.1899, -5.0], [0.7872, -74.4461, -5.0]]},
		},
	},
	# One Goon had the whole long walkway. Here the one round the corner takes half.
	"west_catwalk": {
		"things": {
			20014: {"points": [[99.2, 140.0, -0.011], [104.93, 140.0, -0.0117], [105.7746, 243.0112, -0.0126], [100.3517, 242.8524, -0.0126]]},
			20074: {"points": [[7.674, 40.5656, -0.0005], [78.0889, 39.366, -0.0081], [101.0, 40.0, -0.0106], [102.0, 128.0, -0.0114], [101.0, 40.0, -0.0106], [78.0889, 39.366, -0.0081]]},
			20013: {"points": [[2.788, 37.0751, 0.0002], [2.7569, -21.3427, 0.0]]},
			20016: {"points": [[247.7017, 233.8996, -5.0126], [247.0155, 224.1624, -5.0126], [152.1217, 222.4403, -5.0126], [249.4565, 223.4788, -5.0126]]},
		},
	},
}


## Marks each hazard room with its version, 0 or 1.
static func choose(number: int, pieces: Array[Dictionary]) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 4099 + 5000
	for id: String in _ROOMS:
		var version := dice.randi_range(0, 1)
		for piece: Dictionary in pieces:
			if String(piece["id"]) == id:
				piece["version"] = version


## What changes about each hazard of a made Factory, by its number.
static func changes(made: Dictionary) -> Dictionary[int, Dictionary]:
	var found: Dictionary[int, Dictionary] = {}
	for piece: Dictionary in made.get("pieces", []):
		if int(piece.get("version", 0)) == 1:
			var things: Dictionary = _ROOMS[piece["id"]]["things"]
			for id: int in things:
				found[id] = things[id]
	return found


## Trades the places of a second version's barrels. The room has to be standing where
## the map has it.
static func swap_barrels(piece: Dictionary, zones: Dictionary[int, Node3D], pieces: GDScript) -> void:
	if int(piece.get("version", 0)) != 1:
		return
	for pair: Array in (_ROOMS[piece["id"]] as Dictionary).get("swap", []):
		var both: Array[Node3D] = []
		for called: String in pair:
			for number: int in zones:
				var barrel := zones[number].find_child(called, true, false) as Node3D
				if barrel != null:
					both.append(barrel)
		if both.size() != 2:
			continue
		var places: Array[Transform3D] = [pieces.call("in_map", both[0]), pieces.call("in_map", both[1])]
		for index: int in 2:
			var above: Transform3D = pieces.call("in_map", both[index].get_parent())
			both[index].transform = above.affine_inverse() * places[1 - index]
