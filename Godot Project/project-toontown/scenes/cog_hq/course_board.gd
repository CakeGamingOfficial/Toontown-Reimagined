extends Node

## Picks the Cogs for one floor. facility_trips.gd keeps them.

const _RUN := preload("res://scenes/cog_hq/course_run.gd")
const _CATALOG := "res://assets/cogs/catalog.json"
const _BOSSBOTS: PackedStringArray = ["f", "p", "ym", "mm", "ds", "hh", "cr", "tbc"]

## The Club President swings a golf club, and only the tall body knows how.
const _PRESIDENT := "tbc"


func roll(plan: Dictionary, toons: int) -> Array:
	var catalog := _read(_CATALOG)
	var by_code := {}
	for item in catalog.get("cogs", []):
		if item is Dictionary:
			by_code[str((item as Dictionary)["code"])] = item
	var rooms: Dictionary = _RUN.book().get("rooms", {})
	var roster: Array = []
	var next_id := 1
	var piece_index := 0
	for item in plan.get("pieces", []):
		if not (item is Dictionary):
			continue
		var piece: Dictionary = item
		if str(piece.get("kind", "")) != "room":
			piece_index += 1
			continue
		var spec: Variant = rooms.get(str(int(piece.get("room", 0))), {})
		var cogs: Array = []
		if piece.has("cogs"):
			cogs = preload("res://scenes/cog_hq/party_scale.gd").fit_rows(piece["cogs"], toons)
		elif spec is Dictionary:
			cogs = (spec as Dictionary).get("cogs", [])
		for cog_item in cogs:
			if not (cog_item is Dictionary):
				continue
			var cog: Dictionary = cog_item
			var boss := int(cog.get("boss", 0)) == 1
			# His outfit needs a suit to go on.
			var suit := _suit(by_code, int(cog.get("level", 1)), int(cog.get("skeleton", 0)) == 1 and not boss, _PRESIDENT if boss else "")
			if suit.is_empty():
				continue
			suit["level"] = preload("res://scenes/cog_hq/party_scale.gd").level(int(suit.get("level", 1)), toons)
			suit["parent"] = int(cog.get("parent", 0))
			suit["pos"] = cog.get("pos", [0.0, 0.0, 0.0])
			suit["h"] = float(cog.get("h", 0.0))
			suit["cell"] = int(cog.get("cell", 0))
			suit["piece"] = piece_index
			suit["boss"] = int(cog.get("boss", 0))
			if boss:
				suit["name"] = "Club President"
				suit["outfit"] = preload("res://scenes/cogs/cog_outfits.gd").PRESIDENT
			suit["revives"] = int(cog.get("revives", 0))
			suit["hidden"] = false
			suit["virtual"] = false
			roster.append({
				"do_id": next_id,
				"phase": 1,
				"position": [0.0, 0.0, 0.0],
				"yaw": 0.0,
				"cog": suit,
			})
			next_id += 1
		piece_index += 1
	return roster


func _suit(by_code: Dictionary, level: int, skeleton: bool, wanted := "") -> Dictionary:
	var low := maxi(level - 4, 1)
	var high := mini(level, 8)
	if high < low:
		high = low
	var code := wanted if wanted != "" else _BOSSBOTS[randi_range(low, high) - 1]
	var row: Variant = by_code.get(code)
	if not (row is Dictionary):
		return {}
	var source: Dictionary = row
	var suit := {
		"code": code,
		"name": str(source.get("name", "Cog")),
		"dept": "c",
		"body": str(source.get("body", "c")),
		"height": float(source.get("height", 4.0)),
		"level": level,
	}
	if not skeleton:
		return suit
	suit["name"] = "Skelecog"
	suit["skeleton"] = true
	var body := str(suit["body"])
	var model := "res://assets/cogs/suits/robot_%s.glb" % body
	var walk := "res://assets/cogs/anims/robot_%s/walk.walk" % body
	var neutral := "res://assets/cogs/anims/robot_%s/neutral.walk" % body
	if FileAccess.file_exists(model) and FileAccess.file_exists(walk) and FileAccess.file_exists(neutral):
		suit["model"] = model
		suit["walk"] = walk
		suit["neutral"] = neutral
		suit["scale"] = float(source.get("scale", 1.0))
	return suit


func _read(path: String) -> Dictionary:
	if path.ends_with("cogs/catalog.json"):
		return CogCatalog.data()
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	return {}
