class_name CogCloth
extends RefCounted

## The sharp suit and face pictures. Every Cog model carries its own small copy of
## its department's jacket, trousers and sleeves, and of its face. This puts the
## shared sharp ones from assets/cogs/cloth, faces and bits on instead. The seams
## and lines sit in the same places, so nothing on the models had to change.

const _COGS := "res://assets/cogs/"
const _DEPTS: Dictionary = {
	"boss": ["cr", "ds", "f", "hh", "mm", "p", "tbc", "ym", "flunky"],
	"law": ["ac", "b", "bf", "bs", "bw", "dt", "le", "sd"],
	"cash": ["bc", "ls", "mb", "nc", "pp", "rb", "sc", "tw"],
	"sell": ["cc", "gh", "m", "mh", "ms", "nd", "tf", "tm"],
}
## The badge sheet is each model's picture 7, but these three also wear glasses.
const _LATE_BADGE: PackedStringArray = ["bc", "ds", "f", "flunky"]
const _PARTS: Dictionary = {"0": "leg", "4": "blazer", "5": "sleeve"}
## The falling-apart models number their pictures differently.
const _FALLING: Dictionary = {
	"flunky_lose_0": "boss_leg", "flunky_lose_5": "boss_blazer", "flunky_lose_6": "boss_sleeve", "flunky_lose_3": "law_sleeve",
	"a_4": "boss_leg", "a_5": "boss_blazer", "a_2": "boss_sleeve",
	"b_0": "sell_leg", "b_5": "sell_blazer", "b_3": "sell_sleeve",
	"c_0": "law_leg", "c_5": "law_blazer", "c_3": "law_sleeve",
}

## Each Cog's face picture. Some share one sheet.
const _FACES: Dictionary = {
	"cc": "four", "gh": "four", "tm": "tm", "nd": "nd", "ms": "ms", "tf": "tf", "m": "m", "mh": "mh",
	"sc": "four", "pp": "two", "tw": "tw", "bc": "four_b", "nc": "nc", "mb": "four", "ls": "four_c", "rb": "rb",
	"b": "b", "dt": "dt", "ac": "four_b", "bs": "four_b", "sd": "sd", "le": "four_c", "bw": "four_c", "bf": "bf",
	"f": "f", "p": "p", "ym": "mh", "mm": "four", "ds": "four_b", "hh": "four_c", "cr": "cr", "tbc": "four_b",
}

## The four big bosses' pictures, by number. They share most of their metal.
const _BOSSES: Dictionary = {
	"sellbot_vp": {0: "body_0", 1: "body_1", 2: "body_2", 3: "body_3", 4: "body_4", 5: "vp_5", 6: "body_6", 7: "body_8"},
	"cashbot_boss": {0: "body_0", 1: "body_1", 2: "body_2", 3: "body_3", 4: "body_4", 5: "cfo_5", 6: "body_6", 7: "body_8", 9: "cfo_9"},
	"lawbot_cj": {0: "body_0", 1: "body_1", 2: "body_2", 3: "body_3", 4: "body_4", 5: "cj_5", 6: "cj_6", 8: "cj_8", 9: "cj_9", 10: "cj_10"},
	"bossbot_ceo_body": {0: "body_0", 1: "body_1", 2: "body_2", 3: "body_3", 4: "body_4", 5: "ceo_5", 6: "body_6", 7: "ceo_7", 8: "body_8", 9: "ceo_9", 10: "ceo_10", 11: "ceo_11"},
}

static var _names: Dictionary = {}


## Models share their materials, so each model is only changed the first time.
static func sharpen(node: Node) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for index: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(index) as BaseMaterial3D
			if material == null or material.albedo_texture == null:
				continue
			var cloth := _sharp(material.albedo_texture.resource_path)
			if cloth != null:
				material.albedo_texture = cloth
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for child: Node in node.get_children():
		sharpen(child)


static func _sharp(path: String) -> Texture2D:
	if not path.begins_with(_COGS):
		return null
	if _names.is_empty():
		_list_names()
	var wanted := String(_names.get(path.trim_prefix(_COGS).get_basename(), ""))
	if wanted == "":
		return null
	return load(_COGS + wanted + ".png") as Texture2D


static func _list_names() -> void:
	for dept: String in _DEPTS:
		for code: String in _DEPTS[dept]:
			for part: String in _PARTS:
				var file := "%s_%s" % [code, part]
				_names[file if code == "flunky" else "suits/" + file] = "cloth/%s_%s" % [dept, _PARTS[part]]
			var body := code if code == "flunky" else "suits/" + code
			_names[body + "_2"] = "bits/cuff"
			_names[body + ("_8" if code in _LATE_BADGE else "_7")] = "bits/badges"
	for file: String in _FALLING:
		_names[file if file.begins_with("flunky") else "lose/" + file] = "cloth/" + String(_FALLING[file])
	for code: String in _FACES:
		_names["suits/%s_6" % code] = "faces/" + String(_FACES[code])
		_names["heads/%s_0" % code] = "faces/" + String(_FACES[code])
	for boss: String in _BOSSES:
		var pictures: Dictionary = _BOSSES[boss]
		for number: int in pictures:
			_names["bosses/%s_%d" % [boss, number]] = "bosses/sharp/" + String(pictures[number])
	_names["bosses/cashbot_boss_10"] = "bits/badges"
	_names["flunky_6"] = "faces/f"
	_names["flunky_lose_7"] = "faces/f"
	# These two take their glasses from the Penny Pincher's sheet.
	for code: String in ["bc", "ds"]:
		_names["suits/%s_7" % code] = "faces/two"
		_names["heads/%s_1" % code] = "faces/two"
