extends RefCounted

## DistributedHouseInterior.__colorWalls. The wallpaper, moulding, flooring,
## and wainscoting chosen from the attic are painted on the matching wall
## pieces. Until one is chosen, the newest accepted item of that kind is
## used. The ceiling takes the wallpaper color, darkened.

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _LAYOUT := preload("res://scenes/interiors/house_layout.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _ROOMS := preload("res://scenes/interiors/house_rooms.gd")
const _FILE := "res://assets/catalog/surfaces.json"

## What goes in front of a choice made for the second storey.
const UP := "up_"

static var _loaded := false
static var _book: Dictionary = {}
static var _textures: Dictionary = {}


static func apply(host: Node) -> void:
	if host == null:
		return
	_FURNITURE.settle()
	_load()
	var tokens := _FURNITURE.bought()
	var paper := _row("wallpaper", _pick(tokens, "wallpaper"))
	var mould := _row("moulding", _pick(tokens, "moulding"))
	var the_floor := _row("flooring", _pick(tokens, "flooring"))
	var wain := _row("wainscoting", _pick(tokens, "wainscoting"))
	# Anything the owner has not chosen is the house's own.
	if paper.is_empty():
		paper = _ROOMS.surface("wallpaper")
	if mould.is_empty():
		mould = _ROOMS.surface("moulding")
	if the_floor.is_empty():
		the_floor = _ROOMS.surface("flooring")
	if wain.is_empty():
		wain = _ROOMS.surface("wainscoting")
	if paper.is_empty() and mould.is_empty() and the_floor.is_empty() and wain.is_empty():
		return
	# Upstairs matches downstairs until the owner picks something else for it.
	var above := {"wallpaper": paper, "moulding": mould, "flooring": the_floor, "wainscoting": wain}
	for part: String in above:
		var chosen := _LAYOUT.surface(UP + part)
		if chosen != "":
			above[part] = _ROOMS.surface(part) if chosen.get_slice(":", 1) == "own" else _row(part, int(chosen.get_slice(":", 1)))
	var loft := host.get_node_or_null("HouseRoom/Upstairs/UpRoom")
	var shared: Dictionary = {}
	for node in host.find_children("*", "", true, false):
		var kind := _kind(String(node.name))
		if kind == "":
			continue
		var up := loft != null and loft.is_ancestor_of(node)
		var row: Dictionary = above["wallpaper"] if up else paper
		if kind == "moulding":
			row = above["moulding"] if up else mould
		elif kind == "floor":
			row = above["flooring"] if up else the_floor
		elif kind == "wainscoting":
			row = above["wainscoting"] if up else wain
		if row.is_empty():
			continue
		var meshes: Array[MeshInstance3D] = []
		if node is MeshInstance3D:
			meshes.append(node)
		for child in node.find_children("*", "MeshInstance3D", true, false):
			if _kind(String(child.name)) == "":
				meshes.append(child)
		for mesh in meshes:
			if mesh.mesh == null:
				# A hole with a window in it.
				continue
			var stamp := String(row.get("texture", ""))
			if kind == "border":
				stamp = String(row.get("border", stamp))
			elif kind == "ceiling":
				stamp = "ceiling"
			var key := kind + ":" + stamp + (":up" if up else "")
			if not shared.has(key):
				shared[key] = _material(mesh, row, kind)
			var mat := shared[key] as Material
			for index in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(index, mat)


static func _kind(node_name: String) -> String:
	var called := node_name.to_lower()
	if "border" in called:
		return "border"
	if called.begins_with("ceiling"):
		return "ceiling"
	if called.begins_with("floor"):
		return "floor"
	if called.begins_with("wall_") and "_top" in called:
		return "moulding"
	if called.begins_with("wall_") and "_bottom" in called:
		return "wainscoting"
	if called.begins_with("wall_") or called.begins_with("windowcut"):
		return "wallpaper"
	return ""


static func _material(mesh: MeshInstance3D, row: Dictionary, kind: String) -> StandardMaterial3D:
	var current := mesh.get_active_material(0)
	var mat := StandardMaterial3D.new()
	if current is StandardMaterial3D:
		mat = (current as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_repeat = true
	mat.vertex_color_use_as_albedo = false
	var color := _color(row.get("color", []))
	var path := String(row.get("texture", ""))
	if kind == "border":
		path = String(row.get("border", path))
		color = _color(row.get("border_color", row.get("color", [])))
	if kind == "ceiling":
		color = _color(row["ceiling"]) if row.has("ceiling") else Color(color.r * 0.66, color.g * 0.66, color.b * 0.66, color.a)
		mat.albedo_color = color
		return mat
	var tex := _texture(path)
	if tex != null:
		mat.albedo_texture = tex
	if bool(row.get("own", false)):
		var size := 0.5 if kind == "wallpaper" else 1.0
		mat.uv1_scale = Vector3(size, size, 1.0)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_color = color
	return mat


static func _color(value: Variant) -> Color:
	if value is Array and (value as Array).size() >= 3:
		var rgba: Array = value
		var alpha := 1.0
		if rgba.size() > 3:
			alpha = float(rgba[3])
		return Color(float(rgba[0]), float(rgba[1]), float(rgba[2]), alpha)
	return Color.WHITE


static func _texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _textures.has(path):
		return _textures[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_textures[path] = tex
	return tex


static func _row(kind: String, item_id: int) -> Dictionary:
	if item_id < 0:
		return {}
	var table: Variant = _book.get(kind, {})
	if table is Dictionary:
		var row: Variant = (table as Dictionary).get(str(item_id), {})
		if row is Dictionary:
			return row
	return {}


static func _pick(tokens: PackedStringArray, kind: String) -> int:
	var chosen := _LAYOUT.surface(kind)
	var bits := chosen.split(":")
	if bits.size() >= 2 and bits[0] == kind:
		return -1 if bits[1] == "own" else int(bits[1])
	return _last(tokens, kind)


## The one that is up: what the owner chose, or else the newest they own.
static func in_use(kind: String, up: bool = false) -> String:
	if up and _LAYOUT.surface(UP + kind) != "":
		return _LAYOUT.surface(UP + kind)
	var tokens := _FURNITURE.bought()
	var found := _pick(tokens, kind)
	if found >= 0 and not _row(kind, found).is_empty():
		for token in tokens:
			if token.begins_with("%s:%d:" % [kind, found]) or token == "%s:%d" % [kind, found]:
				return token
	return kind + ":own"


## The picture and color for its button.
static func swatch(token: String) -> Dictionary:
	_load()
	var kind := token.get_slice(":", 0)
	var own := token.get_slice(":", 1) == "own"
	var row := _ROOMS.surface(kind) if own else _row(kind, int(token.get_slice(":", 1)))
	return {"texture": _texture(String(row.get("texture", ""))), "color": _color(row.get("color", []))}


static func _last(tokens: PackedStringArray, kind: String) -> int:
	var found := -1
	for token in tokens:
		var bits := token.split(":")
		if bits.size() < 2 or bits[0] != kind:
			continue
		found = int(bits[1])
	return found


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(_FILE):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FILE))
	if parsed is Dictionary:
		_book = parsed
