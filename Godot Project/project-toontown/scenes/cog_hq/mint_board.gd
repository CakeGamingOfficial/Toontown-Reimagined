extends Node

## LevelSuitPlannerAI for one mint ride. Cashbot suits are rolled from the
## battle level, the way SuitDNA.getRandomSuitType does. A battle is the cogs
## that share a room and a battle cell.

const _FLOORS := preload("res://scenes/cog_hq/mint_floor.gd")
const _SCALE := preload("res://scenes/cog_hq/party_scale.gd")
const _CATALOG := "res://assets/cogs/catalog.json"
const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
## The Supervisor is one of these. The smaller Cashbots cannot hit hard enough at his level.
const _SUPERVISORS: PackedStringArray = ["nc", "mb", "ls", "rb"]
const _CASHBOTS: PackedStringArray = ["sc", "pp", "tw", "bc", "nc", "mb", "ls", "rb"]


func roll(mint: int, floor_num: int, toons: int) -> Array:
	var catalog := _read_json(_CATALOG)
	var by_code := {}
	for item in catalog.get("cogs", []):
		if item is Dictionary:
			by_code[str((item as Dictionary)["code"])] = item
	var the_floor := _FLOORS.floor_plan(mint, floor_num)
	var roster: Array = []
	for spec: Dictionary in _SCALE.fit_rows(the_floor.get("cogs", []), toons):
		var level := int(spec.get("level", 10))
		var boss := int(spec.get("boss", 0)) == 1
		# He was always a Skelecog, and his outfit needs a suit to go on.
		var suit := _suit(by_code, level, int(spec.get("skeleton", 0)) == 1 and not boss, _SUPERVISORS[randi() % _SUPERVISORS.size()] if boss else "")
		if suit.is_empty():
			continue
		suit["level"] = _SCALE.level(int(suit.get("level", 1)), toons)
		suit["pos"] = spec.get("pos", [0.0, 0.0, 0.0])
		suit["yaw"] = float(spec.get("yaw", 0.0))
		suit["cell"] = int(spec.get("room", 0)) * 100 + int(spec.get("cell", 0))
		suit["boss"] = boss
		if boss:
			suit["name"] = "Mint Supervisor"
			suit["outfit"] = _OUTFITS.SUPERVISOR
		roster.append({
			"do_id": 0,
			"mint": mint,
			"phase": 1,
			"position": [0.0, 0.0, 0.0],
			"yaw": 0.0,
			"cog": suit,
		})
	return roster


func _suit(by_code: Dictionary, level: int, skeleton: bool, wanted: String = "") -> Dictionary:
	var low := maxi(level - 4, 1)
	var high := mini(level, 8)
	if high < low:
		high = low
	var code := wanted if wanted != "" else _CASHBOTS[randi_range(low, high) - 1]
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
