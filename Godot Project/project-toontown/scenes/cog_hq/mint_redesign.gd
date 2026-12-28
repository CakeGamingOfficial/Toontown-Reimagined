extends RefCounted

## What changes in the original Mint battle rooms on a made floor, so that every row
## has to be beaten and any of them can be first. The original floors never use this.
## Places are inside the room, the way mint_parts.json has them.

## Where a row stands now: the middle of it, the step from one Cog to the next, and
## the way it is turned. Rows that are not here stay where they were.
const _ROWS: Dictionary = {
	"12": {
		0: [Vector3(0, 0, -55), Vector3(4, 0, 0), 180.0],
		1: [Vector3(0, 0, -7), Vector3(4, 0, 0), 180.0],
		2: [Vector3(-27, 0, 36), Vector3(4, 0, 0), 180.0],
	},
	"15": {
		1: [Vector3(-96, 0, -13), Vector3(4, 0, 0), 180.0],
	},
}
## The shelves and pallets that are taken out to make another way through.
const _GONE: Dictionary = {"12": [6, 7, 25, 34], "2": [2]}
## What a row guards: the barrel, the row, where it stands and the way its sign faces.
const _CAGES: Dictionary = {
	"12": [["healBarrel", 2, Vector3(0, 0, 21.5), 0.0], ["gagBarrel", 0, Vector3(0, 0, -36.5), 180.0]],
	"15": [["healBarrel", 2, Vector3(20, 0, -46), -90.0], ["gagBarrel", 3, Vector3(20, 0, 49), -90.0]],
	"2": [["healBarrel", 0, Vector3(-26, 10, -66), 90.0], ["gagBarrel", 3, Vector3(-36, 0, -39.5), 0.0]],
}
## The Boiler Room's valves: the row that guards it, where it stands and the way it faces.
const _VALVES: Dictionary = {
	"2": [[0, Vector3(26, 10, -76), -40.0], [1, Vector3(-66, 0, 18), 90.0], [2, Vector3(36.5, 0, 24), -90.0], [3, Vector3(-20, 0, -42.5), 0.0]],
}
## Rooms whose stairs are put on the other side as well, and where the middle of the two is.
const _STAIRS: Dictionary = {"2": -1.27}

## The second version of each room: the same parts, written the same way. A part that is
## not here is the first version's. "add" is more pallets: where one stands and its turn.
const _SECOND: Dictionary[String, Dictionary] = {
	"2": {
		"rows": {
			0: [Vector3(21, 10.1833, -64), Vector3(4, 0, 0), 180.0],
			1: [Vector3(-38, 0, 27), Vector3(4, 0, 0), 0.0],
			2: [Vector3(18, 0, 24), Vector3(0, 0, 4), -90.0],
			3: [Vector3(-8, 0, -10), Vector3(0, 0, 4), -90.0],
		},
		"cages": [["gagBarrel", 0, Vector3(-26, 10, -66), 90.0], ["healBarrel", 3, Vector3(-36, 0, -39.5), 0.0]],
		"valves": [[0, Vector3(26, 10, -76), 0.0], [1, Vector3(-66, 0, 18), 90.0], [2, Vector3(36.5, 0, 24), -90.0], [3, Vector3(-20, 0, -42.5), 0.0]],
	},
	"4": {
		"rows": {0: [Vector3(12, 0, -6), Vector3(2.83, 0, 2.83), 135.0]},
		"add": [[Vector3(-14, 0, 13), 90.0], [Vector3(26, 0, -13), 90.0]],
	},
	"6": {
		"rows": {0: [Vector3(22, 0, -16), Vector3(4, 0, 0), 180.0]},
		"add": [[Vector3(-52, 0, 15), 90.0], [Vector3(-52, 0, -15), 90.0]],
	},
	"9": {
		"rows": {0: [Vector3(10, 0, -6), Vector3(0, 0, 4), 90.0]},
		"add": [[Vector3(-11, 0, 2), 0.0]],
	},
	"12": {
		"rows": {
			0: [Vector3(8, 0, -57), Vector3(0, 0, 4), 90.0],
			1: [Vector3(-20, 0, -7), Vector3(0, 0, 4), -90.0],
			2: [Vector3(39, 0, 18), Vector3(4, 0, 0), 180.0],
		},
		"gone": [8, 9, 26, 35],
		"cages": [["gagBarrel", 2, Vector3(0, 0, 21.5), 0.0], ["healBarrel", 0, Vector3(0, 0, -36.5), 180.0]],
	},
	"15": {
		"rows": {
			0: [Vector3(96, 0, -14), Vector3(4, 0, 0), 180.0],
			1: [Vector3(-96, 0, 14), Vector3(4, 0, 0), 0.0],
			2: [Vector3(16, 0, -33), Vector3(0, 0, 4), 90.0],
			3: [Vector3(-18, 0, 38), Vector3(4, 0, 0), 0.0],
		},
		"cages": [["gagBarrel", 2, Vector3(40, 0, -32), -90.0], ["healBarrel", 3, Vector3(4, 0, 46), 180.0]],
	},
}

## Cog levels for four toons on a made floor: the lowest and highest in a row, the
## Supervisor, and the three beside him.
const _LEVELS: Dictionary = {
	12500: [7, 9, 10, 9],
	12600: [8, 9, 11, 9],
	12700: [8, 10, 11, 10],
	12800: [9, 10, 12, 10],
}


## The room as it stands on a made floor. The one handed in is not touched.
static func room(id: String, original: Dictionary, version: int = 0) -> Dictionary:
	var fights := 0
	for block: Dictionary in original["cogs"]:
		fights = maxi(fights, int(block["cell"]) + 1)
	if fights == 0 or bool(original.get("boss", false)):
		return original
	var made := original.duplicate(true)
	# A battle starts when a toon walks into a row. The door keeps the way out.
	made["blockers"] = []
	var rows: Dictionary = _part(id, "rows", version, _ROWS.get(id, {}))
	var placed: Dictionary = {}
	for cog: Dictionary in made["cogs"]:
		var cell := int(cog["cell"])
		if not rows.has(cell):
			continue
		stand(cog, rows[cell], int(placed.get(cell, 0)))
		placed[cell] = int(placed.get(cell, 0)) + 1
	var gone: Array = _part(id, "gone", version, _GONE.get(id, []))
	var props: Array = []
	for index: int in (original["props"] as Array).size():
		if not gone.has(index):
			props.append(original["props"][index])
	for more: Array in _part(id, "add", version, []):
		var turned := Basis(Vector3.UP, deg_to_rad(more[1]))
		var at: Vector3 = more[0]
		props.append({
			"kind": "mintProductPallet", "o": [at.x, at.y, at.z],
			"x": [turned.x.x, turned.x.y, turned.x.z], "y": [turned.y.x, turned.y.y, turned.y.z], "z": [turned.z.x, turned.z.y, turned.z.z],
		})
	made["props"] = props
	made["locks"] = fights
	return made


## Puts one Cog of four in its row: the first is 0.
static func stand(cog: Dictionary, row: Array, index: int) -> void:
	var spot: Vector3 = row[0] + row[1] * (index - 1.5)
	cog["pos"] = [spot.x, spot.y, spot.z]
	cog["yaw"] = row[2]


static func has_second(id: String) -> bool:
	return _SECOND.has(id)


## The rows of the second version, by their number.
static func second_rows(id: String) -> Dictionary:
	return _SECOND[id]["rows"]


static func _part(id: String, part: String, version: int, first: Variant) -> Variant:
	return first if version != 1 or not _SECOND.has(id) else (_SECOND[id] as Dictionary).get(part, first)


static func cages(id: String, version: int = 0) -> Array:
	return _part(id, "cages", version, _CAGES.get(id, []))


static func valves(id: String, version: int = 0) -> Array:
	return _part(id, "valves", version, _VALVES.get(id, []))


static func has_stairs(id: String) -> bool:
	return _STAIRS.has(id)


static func stairs_middle(id: String) -> float:
	return _STAIRS[id]


## The same number always gives the same levels.
static func set_levels(mint: int, floor_num: int, cogs: Array) -> void:
	if not _LEVELS.has(mint):
		return
	var set_to: Array = _LEVELS[mint]
	var final := -1
	for cog: Dictionary in cogs:
		if int(cog.get("boss", 0)) == 1:
			final = int(cog["room"])
	var dice := RandomNumberGenerator.new()
	dice.seed = floor_num * 11 + mint
	for cog: Dictionary in cogs:
		if int(cog.get("boss", 0)) == 1:
			cog["level"] = set_to[2]
		elif int(cog["room"]) == final:
			cog["level"] = set_to[3]
		else:
			cog["level"] = dice.randi_range(set_to[0], set_to[1])
