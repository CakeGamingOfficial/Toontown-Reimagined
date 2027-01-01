extends RefCounted

## What a catalog item is called, and the model to show for it.

const _ACCESSORIES := "res://assets/toons/accessories/catalog.json"
const _BOARD := preload("res://scenes/catalog/board_items.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _TAGS := preload("res://scenes/toons/tag_looks.gd")
const _WEAR := preload("res://scenes/pets/doodle_wear.gd")
const _BODY := preload("res://scenes/toons/toon_body.gdshader")
const _HOUSE := preload("res://scenes/estate/estate_house.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _SPROCKETS := preload("res://scenes/catalog/sprocket_items.gd")
const _STATUE := preload("res://scenes/estate/garden_statue.gd")
const _SHOE_LEGS := "res://assets/toons/parts/legs_s.glb"
const _SHORTS := "res://assets/toons/parts/torso_ms.glb"
const _SKIRT := "res://assets/toons/parts/torso_md.glb"
const _KINDS := {
	"clothing": "Clothing", "accessory": "Accessory", "gloves": "Gloves", "emote": "Emotion", "phrase": "SpeedChat",
	"nametag": "Name Tag", "furniture": "Furniture", "wallpaper": "Wallpaper", "flooring": "Flooring",
	"moulding": "Moulding", "wainscoting": "Wainscoting", "window": "Window", "pole": "Fishing Rod",
	"rental": "Rental Item", "garden": "Garden Supplies", "house": "House", "trick": "Doodle Training",
	"doodle": "Doodle Outfit",
}
## Panda's models have Z up.
const _STAND := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))

static var _book: Dictionary = {}
static var _coming: Dictionary = {}
static var _reader := -1
## One glove off a small Toon, standing on its cuff with the back of the hand in front.
static var _glove: ArrayMesh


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


## Reads the list of accessories on another thread, for whoever will need it soon. It is long.
static func read_ahead() -> void:
	if _book.is_empty() and _reader < 0:
		_reader = WorkerThreadPool.add_task(_read)


static func _read() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ACCESSORIES))
	if parsed is Dictionary:
		_coming = parsed


static func record(item: Dictionary) -> Dictionary:
	if _book.is_empty():
		if _reader < 0:
			_read()
		else:
			WorkerThreadPool.wait_for_task_completion(_reader)
			_reader = -1
		if not _coming.is_empty():
			_book = _coming
			_coming = {}
			(_book.get("items", {}) as Dictionary).merge(_BOARD.accessories())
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
	return String(item.get("kind", "")) in ["clothing", "accessory", _GLOVE_BOOK.KIND, "furniture", "window", "house", "doodle"]


## The files that make() needs for a piece of clothing, an accessory, a pair of gloves or
## furniture from a Sprocket Shop, for whoever wants to read them ahead of time.
static func files(item: Dictionary) -> Array[String]:
	var found: Array[String] = []
	match String(item.get("kind", "")):
		"clothing":
			found = [_SKIRT if bool(item.get("skirt", false)) else _SHORTS, String(item.get("map", "")), String(item.get("sleeve", ""))]
		"accessory":
			var row := record(item)
			found = [_SHOE_LEGS if String(row.get("slot", "")) == "shoes" else String(row.get("model", "")), String(row.get("texture", ""))]
		_GLOVE_BOOK.KIND:
			found.assign(_GLOVE_BOOK.files(String(_GLOVE_BOOK.by_id(int(item.get("id", 0))).get("design", ""))))
			if _glove == null:
				found.append(_SHORTS)
		"furniture":
			found = _SPROCKETS.files(str(int(item.get("id", -1))))
	return found.filter(func(path: String) -> bool: return path != "" and ResourceLoader.exists(path))


## One name for each different model.
static func key(item: Dictionary) -> String:
	if String(item.get("kind", "")) == _GLOVE_BOOK.KIND:
		return "%s/%d" % [_GLOVE_BOOK.KIND, int(item.get("id", 0))]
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
			if String(record(item).get("slot", "")) == "backpack":
				return Vector3(-0.55, 0.45, -1.0)  # The side that shows when it is worn.
		"doodle":
			# A tail bow shows from behind. The rest faces the way the doodle does.
			return Vector3(0.3, 0.5, 1.0) if int(item.get("id", 0)) >= 200 else Vector3(-0.35, 0.35, -1.0)
		"clothing":
			return Vector3(-0.2, 0.12, -1.0)  # Toons face away from the camera until they are turned.
		_GLOVE_BOOK.KIND:
			return Vector3(0.08, 0.12, 1.0)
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
		_GLOVE_BOOK.KIND:
			return _gloves(int(item.get("id", 0)))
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


## The shirt or the shorts off a small Toon, with no Toon in them. The Toon stays in memory, or a
## shelf of clothes would read the same file again for each piece.
static func _clothes(item: Dictionary) -> Node3D:
	var body := (_AHEAD.take(_SKIRT if bool(item.get("skirt", false)) else _SHORTS, true) as PackedScene).instantiate() as Node3D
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


static func _accessory(row: Dictionary) -> Node3D:
	var model: Node3D = null
	if String(row.get("slot", "")) == "teleport":
		# Loaded here because the hole reads its record from this script.
		var path := "res://scenes/playgrounds/teleport_%s.gd" % ("acts" if row.has("act") else "portal")
		return _stood((load(path) as GDScript).call("model", String(row.get("look", ""))) as Node3D)
	if String(row.get("slot", "")) == "shoes":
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
		var paint := _material(found, Color.WHITE)
		paint.set_shader_parameter("clear_parts", ToonActor.clear_parts(mesh))
		mesh.material_override = paint
	return _stood(model)


## One large glove in the colors the pair comes in. Number 0 is Classic.
static func _gloves(id: int) -> Node3D:
	if _glove == null:
		_glove = _cut_glove()
	var style := ToonStyle.new()
	style.put_on_gloves(ToonStyle.fresh_gloves(id))
	var own := _glove.surface_get_material(0) as BaseMaterial3D
	var paint := _material(null, Color.WHITE)
	ToonActor.paint_gloves(paint, style, own.albedo_texture if own != null else null)
	var hand := MeshInstance3D.new()
	hand.mesh = _glove
	hand.material_override = paint
	# Whoever shows this measures the meshes under it.
	var stand := Node3D.new()
	stand.add_child(hand)
	return stand


## Both hands of a Toon are one mesh, and they hang down. This takes the right one and turns it so
## that the fingers point up. It is done once.
static func _cut_glove() -> ArrayMesh:
	var body := (_AHEAD.take(_SHORTS) as PackedScene).instantiate()
	var hands := (body.find_child("hands", true, false) as MeshInstance3D).mesh
	var whole := hands.surface_get_arrays(0)
	var spots: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
	var ways: PackedVector3Array = whole[Mesh.ARRAY_NORMAL]
	var places: PackedVector2Array = whole[Mesh.ARRAY_TEX_UV]
	var corners: PackedInt32Array = whole[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var tips := Vector3.ZERO
	var cuff := Vector3.ZERO
	var back := Vector3.ZERO
	var many := Vector2.ZERO
	for corner in corners:
		if spots[corner].x < 0.0:
			continue
		kept.append(corner)
		# The picture has the cuff on its left, the fingers on its right and the back below.
		if places[corner].x > 0.6:
			tips += spots[corner]
			many.x += 1.0
		elif places[corner].x < 0.3:
			cuff += spots[corner]
			many.y += 1.0
		if places[corner].y > 0.5:
			back += ways[corner]
	var up := (tips / maxf(many.x, 1.0) - cuff / maxf(many.y, 1.0)).normalized()
	var front := (back - up * back.dot(up)).normalized()
	var turn := Basis(up.cross(front), up, front).transposed()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner in kept:
		tool.set_normal(turn * ways[corner])
		tool.set_uv(places[corner])
		tool.add_vertex(turn * spots[corner])
	tool.index()
	tool.set_material(hands.surface_get_material(0))
	body.free()
	return tool.commit()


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
