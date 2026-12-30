extends RefCounted

## Puts Tom's shop and the town around it in place of the scenery that came with the scene.
## Toon HQ and the doors toons use are still the original ones, and the tunnel is the
## new Toontown Central one that the streets have.
## tools/build_tutorial_town.py makes the models, the walls and the words on the signs.

const _SHOP := preload("res://assets/interiors/toontorial/tom_shop.glb")
const _FRONT := preload("res://assets/interiors/toontorial/tom_front.glb")
const _TOWN := preload("res://assets/interiors/toontorial/town.glb")
const _WORDS_PATH := "res://assets/interiors/toontorial/town_words.json"
const _PROPS_PATH := "res://assets/interiors/toontorial/town_props.json"
const _PROPS := "res://assets/interiors/toontorial/props/"
const _GATES := preload("res://scenes/places/tunnel_gates.gd")
const _INK := Color(0.24, 0.17, 0.34)
# What stays when the old street is put away.
const _KEEP: Array[String] = ["tb1_toon_landmark_hqTT", "linktunnel_"]
# The street outside Tom's window stands the other way around from the one after the fight.
const _OUTSIDE := Transform3D(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(-17.0, -0.5, -42.0))


static func shop(room: Node3D) -> void:
	if room == null or room.get_node_or_null("TomShop") != null:
		return
	var inside := room.get_node_or_null("g1")
	if inside != null:
		for part: Node in inside.get_children():
			if part is Node3D and part.name != &"door_origin":
				(part as Node3D).visible = false
	_add(room, _SHOP, "TomShop", "shop", Transform3D.IDENTITY)


## The town as it is seen through Tom's window and during the fight.
static func outside(host: Node3D, old_street: Node, old_front: Node3D) -> Node3D:
	_put_away(old_street)
	_new_tunnel(old_street)
	if old_front != null:
		_only_the_door(old_front)
		_add(old_front, _FRONT, "TomFront", "front", _OUTSIDE)
	return _add(host, _TOWN, "ShopTown", "town", _OUTSIDE)


## The town after the fight, with Toon HQ in the middle of it.
static func plaza(street: Node3D, shift_x: float, shift_y: float) -> void:
	if street.get_node_or_null("Town") != null:
		return
	_put_away(street)
	_new_tunnel(street)
	var place := Transform3D(Basis.IDENTITY, Vector3(shift_x, 0.0, shift_y))
	_add(street, _FRONT, "TomFront", "front", place)
	_add(street, _TOWN, "Town", "town", place)


## The trip through it is still measured from the old tunnel's nodes, which stay.
static func _new_tunnel(street: Node) -> void:
	if street == null:
		return
	for found: Node in street.find_children("linktunnel_*", "Node3D", true, false):
		_GATES.dress(found as Node3D, "tt")


static func _add(parent: Node3D, model: PackedScene, title: String, signs: String, place: Transform3D) -> Node3D:
	var piece := model.instantiate() as Node3D
	piece.name = title
	parent.add_child(piece)
	piece.global_transform = place
	_write(piece, signs)
	_furnish(piece, signs)
	return piece


## The Meshy models. Every one of a kind shares its mesh, and the ones in another color their picture too.
static func _furnish(parent: Node3D, where: String) -> void:
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PROPS_PATH))
	if typeof(all) != TYPE_DICTIONARY:
		return
	var painted := {}
	for entry: Dictionary in (all as Dictionary).get(where, []):
		var title := String(entry["model"])
		var piece := (load(_PROPS + title + ".glb") as PackedScene).instantiate() as Node3D
		var at: Array = entry["at"]
		var size: Array = entry["size"]
		piece.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
		piece.rotation_degrees.y = float(entry["turn"])
		piece.scale = Vector3(float(size[0]), float(size[1]), float(size[0]))
		parent.add_child(piece)
		var color := String(entry["picture"])
		if color == "":
			continue
		var key := title + "_" + color
		for part: Node in [piece] + piece.find_children("*", "MeshInstance3D", true, false):
			var skin := part as MeshInstance3D
			if skin == null:
				continue
			if not painted.has(key):
				var paint := skin.get_active_material(0).duplicate() as BaseMaterial3D
				paint.albedo_texture = load(_PROPS + key + ".jpg")
				painted[key] = paint
			skin.set_surface_override_material(0, painted[key])


## Hides the old street, apart from the buildings toons go into.
static func _put_away(node: Node) -> void:
	if node == null:
		return
	for part: Node in node.get_children():
		var title := String(part.name)
		if _KEEP.any(func(kept: String) -> bool: return title.begins_with(kept)):
			continue
		if title.begins_with("tb2_toon_landmark_TT_A1"):
			_only_the_door(part)
		elif _holds_kept(part):
			_put_away(part)
			if part is MeshInstance3D:
				(part as MeshInstance3D).mesh = null
		elif part is Node3D:
			(part as Node3D).visible = false


static func _holds_kept(node: Node) -> bool:
	for title: String in _KEEP + ["tb2_toon_landmark_TT_A1"]:
		if node.find_child(title + "*", true, false) != null:
			return true
	return false


## The door hangs off the old building's walls, so the walls lose their shape instead of being hidden.
static func _only_the_door(node: Node) -> void:
	if String(node.name).begins_with("door_"):
		return
	if node is MeshInstance3D:
		(node as MeshInstance3D).mesh = null
	for part: Node in node.get_children():
		_only_the_door(part)


static func _write(parent: Node3D, signs: String) -> void:
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(_WORDS_PATH))
	if typeof(all) != TYPE_DICTIONARY:
		return
	for entry: Dictionary in (all as Dictionary).get(signs, []):
		var at: Array = entry["at"]
		var tall := float(entry["tall"])
		var label := Label3D.new()
		label.text = String(entry["text"])
		label.font = ToonGui.font()
		label.font_size = 96
		label.outline_size = 0
		label.pixel_size = tall / 96.0
		label.modulate = _INK
		label.shaded = false
		label.double_sided = false
		label.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
		label.rotation_degrees = Vector3(0.0, float(entry["turn"]), float(entry.get("tilt", 0.0)))
		parent.add_child(label)
