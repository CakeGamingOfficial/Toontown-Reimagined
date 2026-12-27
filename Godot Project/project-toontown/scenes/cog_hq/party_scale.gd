extends RefCounted

## Factories, mints, offices, golf courses, and the four bosses are tuned
## for four toons. Each missing toon lowers every cog by one level. Four or
## more stay on the original numbers. Hit points are Cog.hp_for_level.

## Cogs in a row for one, two, three and four toons. The mints, offices and courses use this.
const ROW_SIZES: Array[int] = [2, 3, 4, 4]

static var _by_peer: Dictionary = {}


static func note_group(members: Array) -> void:
	var count := 0
	for id in members:
		if int(id) > 0:
			count += 1
	if count < 1:
		count = 1
	for id in members:
		var peer := int(id)
		if peer > 0:
			_by_peer[peer] = count


static func for_peer(peer: int) -> int:
	return maxi(int(_by_peer.get(peer, 1)), 1)


static func level(base: int, toons: int) -> int:
	var party := clampi(toons, 1, 4)
	return maxi(base - (4 - party), 1)


static func row_size(toons: int) -> int:
	return ROW_SIZES[clampi(toons, 1, 4) - 1]


## Takes Cogs out of every row that is too long for the group. A row is the Cogs
## with the same room and cell.
static func fit_rows(cogs: Array, toons: int) -> Array:
	var rows: Dictionary = {}
	for spec: Dictionary in cogs:
		var key := int(spec.get("room", 0)) * 100 + int(spec.get("cell", 0))
		if not rows.has(key):
			rows[key] = []
		(rows[key] as Array).append(spec)
	var kept: Array = []
	for row: Array in rows.values():
		kept.append_array(_fit_row(row, row_size(toons)))
	return kept


## The boss always stays. The others go from whichever kind there is most of, so
## the mix of levels and Skelecogs holds. A row that ranks its Cogs loses the highest
## rank first. Whoever is left closes up to the middle.
static func _fit_row(row: Array, size: int) -> Array:
	if row.size() <= size:
		return row
	var staying := row.duplicate()
	while staying.size() > size:
		var counts: Dictionary = {}
		for spec: Dictionary in staying:
			counts[_kind(spec)] = int(counts.get(_kind(spec), 0)) + 1
		var going := -1
		for index: int in staying.size():
			if int(staying[index].get("boss", 0)) == 1:
				continue
			if going < 0 or _spare(staying[index], counts) >= _spare(staying[going], counts):
				going = index
		if going < 0:
			break
		staying.remove_at(going)
	var made: Array = []
	for index: int in staying.size():
		var place := float(row.size() - staying.size()) * 0.5 + float(index)
		var from := _spot(row[floori(place)])
		var to := _spot(row[ceili(place)])
		var at := from.lerp(to, place - floorf(place))
		var spec := (staying[index] as Dictionary).duplicate()
		spec["pos"] = [at.x, at.y, at.z]
		made.append(spec)
	return made


static func _spare(spec: Dictionary, counts: Dictionary) -> int:
	return int(spec.get("rank", counts[_kind(spec)]))


static func _kind(spec: Dictionary) -> String:
	return "%d:%d" % [int(spec.get("level", 1)), int(spec.get("skeleton", 0))]


static func _spot(spec: Dictionary) -> Vector3:
	var pos: Array = spec["pos"]
	return Vector3(pos[0], pos[1], pos[2])
