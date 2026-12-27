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

## Cog levels for four toons on a made floor: the lowest and highest in a row, the
## Supervisor, and the three beside him.
const _LEVELS: Dictionary = {
	12500: [7, 9, 10, 9],
	12600: [8, 9, 11, 9],
	12700: [8, 10, 11, 10],
}


## The room as it stands on a made floor. The one handed in is not touched.
static func room(id: String, original: Dictionary) -> Dictionary:
	var fights := 0
	for block: Dictionary in original["cogs"]:
		fights = maxi(fights, int(block["cell"]) + 1)
	if fights == 0 or bool(original.get("boss", false)):
		return original
	var made := original.duplicate(true)
	# A battle starts when a toon walks into a row. The door keeps the way out.
	made["blockers"] = []
	var rows: Dictionary = _ROWS.get(id, {})
	var placed: Dictionary = {}
	for cog: Dictionary in made["cogs"]:
		var cell := int(cog["cell"])
		if not rows.has(cell):
			continue
		var row: Array = rows[cell]
		var spot: Vector3 = row[0] + row[1] * (float(placed.get(cell, 0)) - 1.5)
		placed[cell] = int(placed.get(cell, 0)) + 1
		cog["pos"] = [spot.x, spot.y, spot.z]
		cog["yaw"] = row[2]
	var props: Array = []
	for index: int in (original["props"] as Array).size():
		if not (_GONE.get(id, []) as Array).has(index):
			props.append(original["props"][index])
	made["props"] = props
	made["locks"] = fights
	return made


static func cages(id: String) -> Array:
	return _CAGES.get(id, [])


static func valves(id: String) -> Array:
	return _VALVES.get(id, [])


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
