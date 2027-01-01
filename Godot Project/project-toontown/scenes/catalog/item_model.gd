extends RefCounted

## What a catalog item is called, and the model to show for it.

const _ACCESSORIES := "res://assets/toons/accessories/catalog.json"
const _TAGS := preload("res://scenes/toons/tag_looks.gd")
const _WEAR := preload("res://scenes/pets/doodle_wear.gd")
const _BODY := preload("res://scenes/toons/toon_body.gdshader")
const _HOUSE := preload("res://scenes/estate/estate_house.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _STATUE := preload("res://scenes/estate/garden_statue.gd")
const _SHOE_LEGS := "res://assets/toons/parts/legs_s.glb"
const _HANDS := "res://assets/toons/parts/torso_ms.glb"
const _SHORTS := "res://assets/toons/parts/torso_ms.glb"
const _SKIRT := "res://assets/toons/parts/torso_md.glb"
const _KINDS := {
	"clothing": "Clothing", "accessory": "Accessory", "emote": "Emotion", "phrase": "SpeedChat",
	"nametag": "Name Tag", "furniture": "Furniture", "wallpaper": "Wallpaper", "flooring": "Flooring",
	"moulding": "Moulding", "wainscoting": "Wainscoting", "window": "Window", "pole": "Fishing Rod",
	"rental": "Rental Item", "garden": "Garden Supplies", "house": "House", "trick": "Doodle Training",
	"doodle": "Doodle Outfit",
}
## Panda's models have Z up.
const _STAND := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))

static var _book: Dictionary = {}
static var _pair: ArrayMesh


static func kind_name(kind: String, item: Dictionary = {}) -> String:
	if kind == "accessory" and String(record(item).get("slot", "")) == "teleport":
		return "Teleport"
	if kind == "accessory" and is_drawn(item):
		return "Name Tag" if String(record(item).get("slot", "")) == "nametag" else "Name Font"
	return String(_KINDS.get(kind, ""))


## Accessories are listed under a code. Their real names are kept with their models.
static func title(item: Dictionary) -> String:
	var kind := String(item.get("kind", ""))
	var words := String(item.get("name", ""))
	# A name from the Developer page.
	if String(item.get("label", "")) != "":
		return String(item["label"])
	if kind == "accessory":
		words = String(record(item).get("name", ""))
	return words if words != "" else kind_name(kind)


static func record(item: Dictionary) -> Dictionary:
	if _book.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ACCESSORIES))
		if parsed is Dictionary:
			_book = parsed
	var found: Variant = (_book.get("items", {}) as Dictionary).get(str(int(item.get("id", -1))), {})
	return found if found is Dictionary else {}


## Name tags and name fonts have no model. tag_looks.gd draws them.
static func is_drawn(item: Dictionary) -> bool:
	return String(item.get("kind", "")) == "accessory" and _TAGS.drawn(String(record(item).get("slot", "")))


static func has_model(item: Dictionary) -> bool:
	if is_drawn(item):
		return false
	if String(item.get("kind", "")) == "garden":
		return _STATUE.known(int(item.get("id", -1)))
	return String(item.get("kind", "")) in ["clothing", "accessory", "furniture", "window", "house", "doodle"]


## One name for each different model.
static func key(item: Dictionary) -> String:
	var called := "%s/%d/%d/%s" % [String(item.get("kind", "")), int(item.get("id", -1)), int(item.get("color", 0)), String(item.get("map", ""))]
	if String(item.get("kind", "")) == "clothing" and String(item.get("map", "")) == "":
		called += "/%s/%d/%s" % [String(item.get("piece", "")), int(item.get("tex", 0)), bool(item.get("skirt", false))]
	return called


## Where the picture is taken from.
static func angle(item: Dictionary) -> Vector3:
	match String(item.get("kind", "")):
		"accessory":
			if String(record(item).get("slot", "")) == "teleport":
				return Vector3(0.0, 0.45, 1.0) if record(item).has("act") else Vector3(0.0, 0.85, 1.0)
			if String(record(item).get("slot", "")) == "gloves":
				return Vector3(0.12, 0.1, 1.0)
			if String(record(item).get("slot", "")) == "backpack":
				return Vector3(-0.55, 0.45, -1.0)  # The side that shows when it is worn.
		"doodle":
			# A tail bow shows from behind. The rest faces the way the doodle does.
			return Vector3(0.3, 0.5, 1.0) if int(item.get("id", 0)) >= 200 else Vector3(-0.35, 0.35, -1.0)
		"clothing":
			return Vector3(-0.2, 0.12, -1.0)  # Toons face away from the camera until they are turned.
		"window":
			return Vector3(0.18, 0.08, 1.0)
		"furniture":
			var id := str(int(item.get("id", -1)))
			if _FURNITURE.is_rug(id):
				return Vector3(0.0, 1.0, 0.45)
			if _FURNITURE.is_painting(id):
				return Vector3(0.18, 0.08, 1.0)
	return Vector3(0.55, 0.45, 1.0)


static func make(item: Dictionary) -> Node3D:
	match String(item.get("kind", "")):
		"clothing":
			return _clothes(item)
		"accessory":
			return _accessory(record(item))
		"doodle":
			return _WEAR.make(int(item.get("id", 0)) / 100, int(item.get("id", 0)) % 100)
		"garden":
			return _STATUE.make(int(item.get("id", -1)), 0, false)
		"house":
			return _HOUSE.picture(int(item.get("id", 0)), ToonRoster.selected_index())
		"furniture", "window":
			return _FURNITURE.sample("%s:%d:0" % [String(item["kind"]), int(item.get("id", -1))])
	return null


static func _stood(model: Node3D) -> Node3D:
	var stand := Node3D.new()
	stand.basis = _STAND
	stand.add_child(model)
	return stand


## The shirt or the shorts off a small Toon, with no Toon in them.
static func _clothes(item: Dictionary) -> Node3D:
	var body := (load(_SKIRT if bool(item.get("skirt", false)) else _SHORTS) as PackedScene).instantiate() as Node3D
	var shirt := String(item.get("piece", "")) == "shirt"
	var tint := ToonStyle.clothes_color(int(item.get("color", 0)))
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var part := String(mesh.name)
		if not (part.begins_with("torso") or part.begins_with("sleeves")):
			part = String(mesh.get_parent().name)
		var sleeve := part.begins_with("sleeves")
		mesh.visible = (sleeve or part.begins_with("torso-top")) if shirt else part.begins_with("torso-bot")
		if mesh.visible:
			var paint := tint.darkened(0.35) if part.ends_with("cap") else tint
			var cloth := _texture(String(item.get("sleeve" if sleeve else "map", "")))
			if cloth == null:
				cloth = _plain(item, shirt, sleeve)
			mesh.material_override = _material(cloth, paint)
	return _stood(body)


## What a Toon starts out in has a number instead of a picture file.
static func _plain(item: Dictionary, shirt: bool, sleeve: bool) -> Texture2D:
	var number := int(item.get("tex", 0))
	if sleeve:
		return ToonActor._SLEEVE[clampi(number, 0, ToonActor._SLEEVE.size() - 1)]
	if shirt:
		return ToonActor._SHIRT[clampi(number, 0, ToonActor._SHIRT.size() - 1)]
	if bool(item.get("skirt", false)):
		return ToonActor._SKIRT
	return ToonActor._SHORTS[clampi(number, 0, ToonActor._SHORTS.size() - 1)]


## A pair of gloves hanging side by side. One shows its back, as on a Toon, and the other
## its palm. Both are made from a Toon's right hand.
static func _hands() -> Node3D:
	if _pair == null:
		var points := PackedVector3Array()
		var places := PackedVector2Array()
		var body := (load(_HANDS) as PackedScene).instantiate() as Node3D
		for node in body.find_children("hands*", "MeshInstance3D", true, false):
			var tool := MeshDataTool.new()
			for surface in (node as MeshInstance3D).mesh.get_surface_count():
				tool.create_from_surface((node as MeshInstance3D).mesh, surface)
				for face in tool.get_face_count():
					if tool.get_vertex(tool.get_face_vertex(face, 0)).x > 0.0:
						for corner in 3:
							points.append(tool.get_vertex(tool.get_face_vertex(face, corner)))
							places.append(tool.get_vertex_uv(tool.get_face_vertex(face, corner)))
		body.free()
		_pair = _hang(points, places)
	var hands := MeshInstance3D.new()
	hands.mesh = _pair
	return hands


## On the picture, left to right is cuff to fingertips, and the lower half is the back.
static func _hang(points: PackedVector3Array, places: PackedVector2Array) -> ArrayMesh:
	var ends: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var sides: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var many: Array[int] = [0, 0, 0, 0]
	var hub := Vector3.ZERO
	for index in points.size():
		hub += points[index] / points.size()
		var end := 0 if places[index].x < 0.15 else (1 if places[index].x > 0.6 else -1)
		if end >= 0:
			ends[end] += points[index]
			many[end] += 1
		if places[index].x > 0.2 and places[index].x < 0.75:
			var half := 1 if places[index].y > 0.5 else 0
			sides[half] += points[index]
			many[2 + half] += 1
	var up := (ends[0] / many[0] - ends[1] / many[1]).normalized()
	var out := (sides[1] / many[3] - sides[0] / many[2])
	out = (out - up * out.dot(up)).normalized()
	var over := out.cross(up)
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	for hand: float in [-1.0, 1.0]:
		for index in points.size():
			var at := points[index] - hub
			# The Toon's models have Z up, and the picture is taken from -Y.
			var flat := Vector3(-at.dot(over) * hand, at.dot(out) * hand, at.dot(up))
			made.set_uv(places[index])
			made.add_vertex(flat.rotated(Vector3(0.0, 1.0, 0.0), hand * -0.16) + Vector3(hand * 0.42, 0.0, 0.0))
	made.generate_normals()
	made.generate_tangents()
	return made.commit()


static func _accessory(row: Dictionary) -> Node3D:
	var model: Node3D = null
	if String(row.get("slot", "")) == "teleport":
		# Loaded here because the hole reads its record from this script.
		var path := "res://scenes/playgrounds/teleport_%s.gd" % ("acts" if row.has("act") else "portal")
		return _stood((load(path) as GDScript).call("model", String(row.get("look", ""))) as Node3D)
	if String(row.get("slot", "")) == "gloves":
		model = _hands()
	elif String(row.get("slot", "")) == "shoes":
		model = (load(_SHOE_LEGS) as PackedScene).instantiate() as Node3D
		var shoe := model.find_child(String(row.get("mesh", "")), true, false)
		if shoe == null:
			model.free()
			return null
		for node in model.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).visible = node == shoe or shoe.is_ancestor_of(node)
	else:
		var path := String(row.get("model", ""))
		if path == "" or not ResourceLoader.exists(path):
			return null
		model = (load(path) as PackedScene).instantiate() as Node3D
	var texture := _texture(String(row.get("texture", "")))
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	for node in meshes:
		var mesh := node as MeshInstance3D
		var found := texture
		if found == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			var own := mesh.mesh.surface_get_material(0) as BaseMaterial3D
			if own != null:
				found = own.albedo_texture
		mesh.material_override = _material(found, Color.WHITE)
	return _stood(model)


static func _material(texture: Texture2D, color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _BODY
	material.set_shader_parameter("albedo_color", color)
	material.set_shader_parameter("use_albedo_texture", 1.0 if texture != null else 0.0)
	if texture != null:
		material.set_shader_parameter("albedo_texture", texture)
	return material


static func _texture(path: String) -> Texture2D:
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null
