extends RefCounted

## What the five Sprocket Shops sell. Each Cog HQ has its own shop, and nothing in it is for sale
## anywhere else. Everything belongs to the Toon who bought it.
##
## They have a file of their own, because the tools that export the original game's furniture and
## clothes write over theirs. Everything that reads those files adds these rows to them. The
## gloves are in the glove book like all the others, and so is their price.

const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _CHEESY := preload("res://scenes/toons/cheesy.gd")
const _PAINT := preload("res://scenes/battle/gag_paint.gd")
const _PORTRAIT := preload("res://scenes/buildings/mascot_painting.gd")
const _MOTION := preload("res://scenes/interiors/furniture_motion.gd")
const _PATH := "res://assets/catalog/sprocket_items.json"

static var _file: Dictionary = {}


static func _data() -> Dictionary:
	if _file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PATH))
		_file = parsed if parsed is Dictionary else {"furniture": {}, "clothes": [], "shops": {}}
	return _file


## The cards for house_catalog.json's "furniture", by number as text.
static func furniture() -> Dictionary:
	return _data()["furniture"]


## The rows for issue.json's "clothes".
static func clothes() -> Array:
	return _data()["clothes"]


## The department of every shop.
static func shops() -> Array[String]:
	var found: Array[String] = []
	found.assign((_data()["shops"] as Dictionary).keys())
	return found


## Who runs the shop at one Cog HQ.
static func ranger(dept: String) -> String:
	return String(((_data()["shops"] as Dictionary).get(dept, {}) as Dictionary).get("ranger", ""))


## What one shop sells. Each row can be shown and bought, and has its price in "sprockets". A Toon
## in a skirt sees the skirts.
static func shop(dept: String, skirts: bool) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in ((_data()["shops"] as Dictionary).get(dept, {}) as Dictionary).get("rows", []):
		var id := int(row["id"])
		var item := {}
		match String(row["kind"]):
			"furniture":
				var card := furniture()[str(id)] as Dictionary
				item = {"kind": "furniture", "id": id, "name": String(card["name"])}
				if card.has("portrait"):
					item["portrait"] = String(card["portrait"])
			"effect":
				item = {"kind": "effect", "id": id, "name": _CHEESY.NAMES[id], "minutes": int(row["minutes"])}
			_GLOVE_BOOK.KIND:
				item = _GLOVE_BOOK.item(id)
				item["sprockets"] = int(_GLOVE_BOOK.by_id(id)["sprockets"])
			_:
				for piece: Dictionary in clothes():
					if int(piece["id"]) == id and (String(piece["piece"]) == "shirt" or bool(piece["skirt"]) == skirts):
						item = piece.duplicate()
		if row.has("sprockets"):
			item["sprockets"] = int(row["sprockets"])
		found.append(item)
	return found


## The files that make() needs, for whoever wants to read them ahead of time.
static func files(id: String) -> Array[String]:
	var found: Array[String] = []
	var card := furniture().get(id, {}) as Dictionary
	if card.has("portrait"):
		found = _PORTRAIT.files(String(card["portrait"]))
	for part: Dictionary in card.get("parts", []):
		found.append(String(part["model"]))
	return found


## A piece of furniture that stands on the floor in the middle of a plain holder. A portrait has
## its middle there instead, for the wall.
static func make(id: String) -> Node3D:
	var card := furniture().get(id, {}) as Dictionary
	if card.is_empty():
		return null
	var holder := Node3D.new()
	if card.has("portrait"):
		var painting := _PORTRAIT.framed(String(card["portrait"]))
		if painting != null:
			holder.add_child(painting)
	for row: Dictionary in card.get("parts", []):
		var piece := _part(String(row["model"]), String(row["only"]))
		if piece == null:
			continue
		holder.add_child(piece)
		var at := row["at"] as Array
		piece.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
		piece.scale = Vector3.ONE * float(row["scale"])
		if row.has("move"):
			_set_moving(holder, piece, String(row["move"]), String(row["how"]))
	if holder.get_child_count() == 0:
		holder.free()
		return null
	return holder


## A model, or one of the props in it. Each prop stands at its own spot in the file.
static func _part(path: String, only: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var found := load(path)
	if found is Mesh:
		return _painted(found as Mesh)
	if found is not PackedScene:
		return null
	var piece := (found as PackedScene).instantiate() as Node3D
	if piece == null or only == "":
		return piece
	for prop: Node in piece.get_children():
		if String(prop.name) == only:
			(prop as Node3D).position = Vector3.ZERO
		else:
			piece.remove_child(prop)
			prop.free()
	return piece


## The water cooler gag is in the baked cooler, and its paint is a shader the gags share.
static func _painted(mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	for surface: int in mesh.get_surface_count():
		var bare := mesh.surface_get_material(surface)
		if bare != null and bare.resource_name in ["paint", "glass"]:
			piece.set_surface_override_material(surface, _PAINT.paint(bare.resource_name))
	return piece


## A part that moves does not count for how big the piece is, or that would change all the time.
static func _set_moving(holder: Node3D, piece: Node3D, called: String, how: String) -> void:
	var part := piece.find_child(called, true, false) as MeshInstance3D
	if part == null:
		return
	part.set_meta("loose", true)
	var motion := _MOTION.new()
	motion.part = part
	motion.how = how
	holder.add_child(motion)
	motion.aabb = piece.transform * part.transform * part.get_aabb()
