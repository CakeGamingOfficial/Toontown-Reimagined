extends Node

## LevelSuitPlannerAI for one mint ride. Cashbot suits are rolled from the
## battle level, the way SuitDNA.getRandomSuitType does. A battle is the cogs
## that share a room and a battle cell.

const _FLOORS := preload("res://scenes/cog_hq/mint_floor.gd")
const _CATALOG := "res://assets/cogs/catalog.json"
const _CASHBOTS: PackedStringArray = ["sc", "pp", "tw", "bc", "nc", "mb", "ls", "rb"]


func roll(mint: int, floor_num: int, toons: int) -> Array:
	var catalog := _read_json(_CATALOG)
	var by_code := {}
	for item in catalog.get("cogs", []):
		if item is Dictionary:
			by_code[str((item as Dictionary)["code"])] = item
	var floor := _floor(mint, floor_num)
	var roster: Array = []
	for item in floor.get("cogs", []):
		if not (item is Dictionary):
			continue
		var spec: Dictionary = item
		var level := int(spec.get("level", 10))
		var suit := _suit(by_code, level, int(spec.get("skeleton", 0)) == 1)
		if suit.is_empty():
			continue
		suit["level"] = preload("res://scenes/cog_hq/party_scale.gd").level(int(suit.get("level", 1)), toons)
		suit["pos"] = spec.get("pos", [0.0, 0.0, 0.0])
		suit["yaw"] = float(spec.get("yaw", 0.0))
		suit["cell"] = int(spec.get("room", 0)) * 100 + int(spec.get("cell", 0))
		suit["boss"] = int(spec.get("boss", 0)) == 1
		roster.append({
			"do_id": 0,
			"mint": mint,
			"phase": 1,
			"position": [0.0, 0.0, 0.0],
			"yaw": 0.0,
			"cog": suit,
		})
	return roster


func _floor(mint: int, floor_num: int) -> Dictionary:
	var book := _FLOORS.data()
	var layouts: Variant = book.get("layouts", {})
	if not (layouts is Dictionary):
		return {}
	var mint_floors: Variant = (layouts as Dictionary).get(str(mint), {})
	if not (mint_floors is Dictionary):
		return {}
	var floor: Variant = (mint_floors as Dictionary).get(str(floor_num), {})
	if floor is Dictionary:
		return floor
	return {}


func _suit(by_code: Dictionary, level: int, skeleton: bool) -> Dictionary:
	var low := maxi(level - 4, 1)
	var high := mini(level, 8)
	if high < low:
		high = low
	var code := _CASHBOTS[randi_range(low, high) - 1]
	var row: Variant = by_code.get(code)
	if not (row is Dictionary):
		return {}
	var source: Dictionary = row
	var body := str(source.get("body", "c"))
	var suit := {
		"code": code,
		"name": str(source.get("name", "Cog")),
		"dept": "m",
		"body": body,
		"height": float(source.get("height", 4.0)),
		"level": level,
	}
	if not skeleton:
		return suit
	suit["name"] = "Skelecog"
	suit["skeleton"] = true
	var model := "res://assets/cogs/suits/robot_%s.glb" % body
	var walk := "res://assets/cogs/anims/robot_%s/walk.walk" % body
	var neutral := "res://assets/cogs/anims/robot_%s/neutral.walk" % body
	if FileAccess.file_exists(model) and FileAccess.file_exists(walk) and FileAccess.file_exists(neutral):
		suit["model"] = model
		suit["walk"] = walk
		suit["neutral"] = neutral
		suit["scale"] = float(source.get("scale", 1.0))
	return suit


func _read_json(path: String) -> Dictionary:
	if path.ends_with("cogs/catalog.json"):
		return CogCatalog.data()
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	return {}
