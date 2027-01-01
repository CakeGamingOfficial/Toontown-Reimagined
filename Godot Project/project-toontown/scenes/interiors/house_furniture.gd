extends RefCounted

## Accepted cattlelog furniture and window views. Furniture that has been
## dragged into the room stands where house_layout saved it. The rest waits
## in the attic. A window fills a hole only once the attic has seated it,
## the way bringWindowFromAttic fills a slot. The first visit seats every
## window the house already owned so the holes stay filled.

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _LAYOUT := preload("res://scenes/interiors/house_layout.gd")
const _SPROCKETS := preload("res://scenes/catalog/sprocket_items.gd")
const _FILE := "res://assets/estate/furniture/house_catalog.json"
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _ROOMS := preload("res://scenes/interiors/house_rooms.gd")
const _DIR := "res://assets/estate/furniture/"
const _SLOTS: PackedStringArray = [
	"windowcut_a", "windowcut_b", "windowcut_c", "windowcut_d", "windowcut_e", "windowcut_f",
	# The second storey, and the last one is over the stairs.
	"windowcut_g", "windowcut_h", "windowcut_i", "windowcut_j", "windowcut_k", "windowcut_l", "windowcut_m",
]
## A new house looks out of one hole in each room.
const _STARTERS: Array[int] = [0, 2, 6, 8, 12]
## The way into the room from each hole, in the house model's own space.
const _INWARD: Array[Vector3] = [
	Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0),
	Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 1, 0),
]
const _RUG := 4
const _PAINTING := 8
const _ON_TABLE := 16
const _IS_TABLE := 32
const _BANK := 1
const _CLOSET_FLAG := 2
const _PHONE := 64
const _TRUNK := 256

## What every house comes with. These are part of the room's own model, so each
## is lifted out of it and becomes a piece the attic can move.
const _STARTER := "s_"
const _HOUSE_PIECES := {
	"s_bed": {"node": "bed", "name": "Bed", "flags": 0},
	"s_closet": {"node": "closet", "name": "Wardrobe", "flags": 2},
	"s_bank": {"node": "bank", "name": "Jellybean Bank", "flags": 1},
	"s_phone": {"node": "phone", "name": "Phone", "flags": 64},
	"s_fireplace": {"node": "fireplace", "name": "Fireplace", "flags": 0},
	"s_chair1": {"node": "chair", "name": "Armchair", "flags": 0},
	"s_chair2": {"node": "chair2", "name": "Armchair", "flags": 0},
	"s_chair3": {"node": "chair3", "name": "Armchair", "flags": 0},
	"s_rug1": {"node": "rug", "name": "Large Rug", "flags": 4},
	"s_rug2": {"node": "rug2", "name": "Oval Rug", "flags": 4},
	"s_rug3": {"node": "rug3", "name": "Round Rug", "flags": 4},
}

static var _molds: Dictionary = {}
static var _loaded := false
static var _book: Dictionary = {}
static var _packed: Dictionary = {}


static func place(host: Node) -> void:
	if host == null or host.get_node_or_null("OrderedFurniture") != null:
		return
	_LAYOUT.fresh_guest()
	settle()
	_load()
	var root := Node3D.new()
	root.name = "OrderedFurniture"
	var house_rows := _lift_house_pieces(host)
	host.add_child(root)
	if not _LAYOUT.known():
		_LAYOUT.seed(_grid(owned_of("furniture")))
	_LAYOUT.seed_starters(house_rows)
	_stock(host, root)
	var slots := PackedStringArray()
	if _LAYOUT.has_windows():
		slots = _LAYOUT.windows()
	else:
		for token in owned_of("window"):
			if slots.size() >= _SLOTS.size():
				break
			slots.append(token)
		_LAYOUT.set_windows(slots)
	_match_walls(host)
	for index in _STARTERS:
		if index >= slots.size() or slots[index].is_empty():
			fill_window(host, index, "")
	for index in slots.size():
		if index >= _SLOTS.size() or slots[index].is_empty():
			continue
		fill_window(host, index, slots[index])


## A guest sees the owner move things. Everything is put down again where the
## owner's card says it goes.
static func refill(host: Node) -> void:
	var root := host.get_node_or_null("OrderedFurniture") as Node3D if host != null else null
	if root == null:
		place(host)
		return
	for piece in root.get_children():
		piece.free()
	_stock(host, root)
	var slots := _LAYOUT.windows()
	for index in _SLOTS.size():
		fill_window(host, index, slots[index] if index < slots.size() else "")


## The owner moved to another house without leaving the room. They are holding the
## phone, so pieces are dressed where they stand and none is taken away.
static func redress(host: Node) -> void:
	for id: String in _molds:
		var holder := _molds[id] as Node3D
		if is_instance_valid(holder) and holder.get_child_count() > 0:
			_ROOMS.dress(id, holder.get_child(0) as Node3D, holder)
	var root := host.get_node_or_null("OrderedFurniture") as Node3D
	if root == null:
		return
	for piece in root.get_children():
		var id := item_id(String(piece.get_meta("token", "")))
		if not _ROOMS.dresses(id):
			continue
		var solid := piece.get_node_or_null("Solid")
		if solid != null:
			piece.remove_child(solid)
			solid.free()
		_ROOMS.dress(id, piece.get_child(0) as Node3D, piece as Node3D)
		make_solid(piece as Node3D)
	refresh_billboards(host)


static func _stock(host: Node, root: Node3D) -> void:
	var tokens := owned_furniture()
	var clear := _LAYOUT.made_way()
	var blocking := PackedStringArray()
	for token in tokens:
		var spot: Dictionary = _LAYOUT.spot(token)
		if spot.is_empty():
			continue
		var model := make(item_id(token))
		if model == null:
			continue
		model.name = token.replace(":", "_")
		model.set_meta("token", token)
		model.position = Vector3(float(spot.get("x", 0.0)), maxf(float(spot.get("y", 0.02)), 0.0), float(spot.get("z", 0.0)))
		model.rotation.y = deg_to_rad(float(spot.get("h", 0.0)))
		model.rotation.z = deg_to_rad(float(spot.get("r", 0.0)))
		root.add_child(model)
		if not clear and _on_stairs(model):
			blocking.append(token)
			root.remove_child(model)
			model.free()
			continue
		make_solid(model)
		(load("res://scenes/slots/casino_show.gd") as GDScript).call("dress", model, item_id(token))
	if not clear:
		_LAYOUT.make_way(blocking)
	refresh_billboards(host)


## Whether a piece stands or hangs where the archway to the stairs is now.
static func _on_stairs(model: Node3D) -> bool:
	var spot := AABB(Vector3(-20.0, 0.0, -0.6), Vector3(4.0, 11.0, 7.2))
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if spot.intersects(mesh.global_transform * mesh.get_aabb()):
			return true
	return false


## Takes the bed, the bank, and the rest out of the room's model. Each keeps
## its own node inside a plain holder that stands on the floor and turns the
## way the piece does, so the bank and the phone still work wherever they go.
static func _lift_house_pieces(host: Node) -> Array:
	for old in _molds.values():
		if is_instance_valid(old):
			(old as Node).free()
	_molds.clear()
	var rows: Array = []
	for id: String in _HOUSE_PIECES:
		var source := host.find_child(String(_HOUSE_PIECES[id]["node"]), true, false) as Node3D
		if source == null:
			continue
		var stood := source.global_transform
		var side := stood.basis.x
		var yaw := atan2(-side.z, side.x)
		var holder := Node3D.new()
		var at := Transform3D(Basis(Vector3.UP, yaw), stood.origin)
		source.owner = null
		source.get_parent().remove_child(source)
		holder.add_child(source)
		source.transform = at.affine_inverse() * stood
		_ROOMS.dress(id, source, holder)
		_molds[id] = holder
		rows.append({
			"token": "furniture:%s:0" % id, "x": stood.origin.x, "y": stood.origin.y, "z": stood.origin.z,
			"h": rad_to_deg(yaw), "r": 0.0,
		})
	return rows


## What a piece from a Sprocket Shop is called. The Catalog has the names of the others.
static func shop_name(id: String) -> String:
	return String((_SPROCKETS.furniture().get(id, {}) as Dictionary).get("name", ""))


static func is_starter(id: String) -> bool:
	return id.begins_with(_STARTER)


static func starter_name(id: String) -> String:
	return String((_HOUSE_PIECES.get(id, {}) as Dictionary).get("name", ""))


## A bought piece has no walls of its own, and toons walked through it.
static func make_solid(model: Node3D) -> void:
	var id := item_id(String(model.get_meta("token", "")))
	if (is_starter(id) and not model.has_meta("dressed")) or is_rug(id) or is_painting(id) or on_table(id):
		return
	var inverse := model.global_transform.affine_inverse()
	var box := AABB()
	var found := false
	for node in model.find_children("*", "MeshInstance3D", true, false):
		if is_loose(node):
			continue
		var mesh := node as MeshInstance3D
		var part: AABB = (inverse * mesh.global_transform) * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	if not found:
		return
	var body := StaticBody3D.new()
	body.name = "Solid"
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	# The shape carries the size. A scaled body is not allowed.
	var grown := model.scale
	block.size = box.size * grown
	shape.shape = block
	body.add_child(shape)
	model.add_child(body)
	body.global_transform = Transform3D(model.global_transform.basis.orthonormalized(), model.global_transform * box.get_center())


## A part that moves by itself, such as the blades of a fan. It does not count for the size of its
## piece, or that would change all the time.
static func is_loose(part: Node) -> bool:
	return part.has_meta("loose")


static func refresh_billboards(host: Node) -> void:
	if host != null and host.has_method("_ready_billboards"):
		host.call("_ready_billboards")


static func settle() -> void:
	if not _VISIT.own_room():
		return
	for token in _LAYOUT.sweep():
		if is_starter(item_id(token)):
			_LAYOUT.discard(token)
		else:
			_CLOSET.drop_catalog(token)


## What the owner of this house has bought from Clarabelle and the Sprocket Shops.
static func bought() -> PackedStringArray:
	return _CLOSET.catalog_tokens() if _VISIT.own_room() else _VISIT.tokens()


## Everything this toon can put in a house, the house's own pieces included.
static func owned() -> PackedStringArray:
	var tokens := bought()
	for id: String in _molds:
		var token := "furniture:%s:0" % id
		if not _LAYOUT.is_gone(token):
			tokens.append(token)
	return tokens


static func owned_furniture() -> PackedStringArray:
	var tokens := PackedStringArray()
	for token in owned():
		if token.begins_with("furniture:"):
			tokens.append(token)
	return tokens


static func owned_of(kind: String) -> PackedStringArray:
	var tokens := PackedStringArray()
	var prefix := kind + ":"
	for token in bought():
		if token.begins_with(prefix):
			tokens.append(token)
	return tokens


static func item_id(token: String) -> String:
	var bits := token.split(":")
	if bits.size() < 2:
		return ""
	return bits[1]


static func is_painting(id: String) -> bool:
	return int(_card(id).get("flags", 0)) & _PAINTING != 0


static func is_rug(id: String) -> bool:
	return int(_card(id).get("flags", 0)) & _RUG != 0


static func on_table(id: String) -> bool:
	return int(_card(id).get("flags", 0)) & _ON_TABLE != 0


static func is_table(id: String) -> bool:
	return int(_card(id).get("flags", 0)) & _IS_TABLE != 0


static func fixed_line(id: String) -> String:
	var flags := int(_card(id).get("flags", 0))
	if flags & _BANK:
		return "You can't delete your bank!"
	if flags & _CLOSET_FLAG:
		return "You can't delete your wardrobe!"
	if flags & _PHONE:
		return "You can't delete your phone!"
	return ""


## Accessories are kept in the wardrobe, so a trunk from before that is only for show.
static func is_trunk(id: String) -> bool:
	return int(_card(id).get("flags", 0)) & _TRUNK != 0


static func fill_window(host: Node, index: int, token: String) -> void:
	if host == null or index < 0 or index >= _SLOTS.size():
		return
	var plug := host.find_child(_SLOTS[index], true, false) as Node3D
	if plug == null:
		return
	for child in plug.get_children():
		if not (child is CollisionObject3D):
			child.free()
	for piece in _pieces(host, index):
		if piece.has_meta("wall_piece"):
			piece.mesh = piece.get_meta("wall_piece") as Mesh
	if token.is_empty():
		if index in _STARTERS:
			_put_starter(host, index)
		return
	var bits := token.split(":")
	if bits.size() < 2:
		return
	_load()
	_put_window(host, _book.get("windows", {}).get(bits[1], {}), index)


static func _card(id: String) -> Dictionary:
	if is_starter(id):
		return _HOUSE_PIECES.get(id, {})
	_load()
	var card: Variant = _book.get("furniture", {}).get(id, {})
	if card is Dictionary:
		return card
	return {}


## Which house the pieces that came with it are dressed for.
static func look_name() -> String:
	return _ROOMS.look_name()


## A piece or a window view on its own, for its picture.
static func sample(token: String) -> Node3D:
	if not token.begins_with("window:"):
		return make(item_id(token))
	_load()
	var row: Variant = _book.get("windows", {}).get(item_id(token), {})
	return _spawn(String((row as Dictionary).get("model", ""))) if row is Dictionary else null


## Some catalog furniture has no model, so it could never be put in a room.
static func known(id: String) -> bool:
	_load()
	return (_book.get("furniture", {}) as Dictionary).has(id)


static func make(id: String) -> Node3D:
	if is_starter(id):
		var mold: Variant = _molds.get(id)
		return (mold as Node3D).duplicate() as Node3D if is_instance_valid(mold) else null
	_load()
	var card: Dictionary = _book.get("furniture", {}).get(id, {})
	if card.is_empty():
		return null
	if card.has("parts"):
		return _SPROCKETS.make(id)
	var model := _spawn(String(card.get("model", "")))
	if model == null:
		return null
	model.scale = Vector3.ONE * float(card.get("scale", 1.0))
	return model


## The grid the house used before a layout existed, so a furnished room
## does not jump into the attic the first time the editor is available.
static func _grid(tokens: PackedStringArray) -> Array:
	var rows: Array = []
	var floor_index := 0
	var painting_index := 0
	for token in tokens:
		var at := Vector3.ZERO
		var heading := 0.0
		if is_painting(item_id(token)):
			at = Vector3(14.6, 1.7, -6.0 + float(painting_index) * 2.8)
			heading = -90.0
			painting_index += 1
		else:
			var column := floor_index % 4
			var line := int(floor_index / 4.0)
			at = Vector3(-12.0 + float(column) * 4.5, 0.02, 1.0 + float(line) * 3.6)
			floor_index += 1
		rows.append({"token": token, "x": at.x, "y": at.y, "z": at.z, "h": heading})
	return rows


static func _put_window(host: Node, row: Variant, index: int) -> bool:
	if not (row is Dictionary) or (row as Dictionary).is_empty():
		return false
	var plug := host.find_child(_SLOTS[index], true, false) as Node3D
	if plug == null:
		return false
	var model := _spawn(String((row as Dictionary).get("model", "")))
	if model == null:
		return false
	var seat := _seat(host, index)
	_open_hole(host, index)
	plug.add_child(model)
	# The frame's middle sits a little above the view's own zero.
	model.transform = seat["at"] * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.195, 0.0))
	return true


## A hole is closed by two pieces, the paper and the strip of border under it.
static func _pieces(host: Node, index: int) -> Array[MeshInstance3D]:
	var pieces: Array[MeshInstance3D] = []
	for piece_name: String in [_SLOTS[index], _SLOTS[index] + "_border"]:
		var piece := host.find_child(piece_name, true, false) as MeshInstance3D
		if piece != null:
			pieces.append(piece)
	return pieces


## Where a window goes: the middle of the hole, standing up, facing the room.
## The house model's own space has Z up.
static func _seat(host: Node, index: int) -> Dictionary:
	var box := AABB()
	var found := false
	for piece in _pieces(host, index):
		var mesh: Mesh = piece.mesh if piece.mesh != null else piece.get_meta("wall_piece", null) as Mesh
		if mesh == null:
			continue
		box = box.merge(mesh.get_aabb()) if found else mesh.get_aabb()
		found = true
	var inward := _INWARD[index]
	var up := Vector3(0.0, 0.0, 1.0)
	return {
		"at": Transform3D(Basis(up.cross(inward), up, inward), box.get_center()),
		"wide": maxf(box.size.x, box.size.y),
		"tall": box.size.z,
	}


## The piece of wall that fills an empty hole is kept, so taking a window down
## closes the hole again.
static func _open_hole(host: Node, index: int) -> void:
	for piece in _pieces(host, index):
		if piece.mesh != null:
			piece.set_meta("wall_piece", piece.mesh)
		piece.mesh = null


## A plain window onto the yard, for a house that has not bought a view yet.
## It is drawn here: hills, a sky, and a white frame.
static func _put_starter(host: Node, index: int) -> void:
	var plug := host.find_child(_SLOTS[index], true, false) as Node3D
	if plug == null:
		return
	var seat := _seat(host, index)
	var wide: float = seat["wide"]
	var tall: float = seat["tall"]
	if wide < 0.5 or tall < 0.5:
		return
	_open_hole(host, index)
	var root := Node3D.new()
	root.name = "StarterWindow"
	plug.add_child(root)
	root.transform = seat["at"]
	var view := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, tall)
	view.mesh = quad
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_texture = _yard_view()
	view.material_override = glass
	root.add_child(view)
	var bar := 0.32
	_bar(root, Vector3(0.0, tall * 0.5, 0.0), Vector3(wide + bar, bar, 0.36))
	_bar(root, Vector3(0.0, -tall * 0.5, 0.0), Vector3(wide + bar * 2.4, bar, 0.7))
	_bar(root, Vector3(-wide * 0.5, 0.0, 0.0), Vector3(bar, tall, 0.36))
	_bar(root, Vector3(wide * 0.5, 0.0, 0.0), Vector3(bar, tall, 0.36))
	_bar(root, Vector3.ZERO, Vector3(0.18, tall, 0.2))
	_bar(root, Vector3.ZERO, Vector3(wide, 0.18, 0.2))


static func _bar(root: Node3D, at: Vector3, size: Vector3) -> void:
	var piece := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	piece.mesh = shape
	piece.position = at
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shade := 0.97 if size.z > 0.5 else (0.9 if size.z > 0.3 else 0.84)
	paint.albedo_color = Color(shade, shade, shade * 0.96)
	piece.material_override = paint
	root.add_child(piece)


static var _yard: ImageTexture


static func _yard_view() -> ImageTexture:
	if _yard != null:
		return _yard
	var wide := 256
	var tall := 112
	var image := Image.create(wide, tall, false, Image.FORMAT_RGB8)
	for x in wide:
		var far := 0.60 + 0.07 * sin(float(x) * 0.031) + 0.02 * sin(float(x) * 0.083)
		var near := 0.76 + 0.06 * sin(float(x) * 0.021 + 2.0)
		for y in tall:
			var down := float(y) / float(tall)
			var ink := Color(0.36, 0.68, 0.98).lerp(Color(0.80, 0.93, 1.0), down * 1.4)
			for puff: Vector3 in [Vector3(60.0, 26.0, 15.0), Vector3(78.0, 22.0, 18.0), Vector3(97.0, 27.0, 14.0), Vector3(186.0, 38.0, 12.0), Vector3(200.0, 34.0, 15.0), Vector3(216.0, 39.0, 11.0)]:
				var away := Vector2((float(x) - puff.x) * 0.75, float(y) - puff.y).length()
				ink = ink.lerp(Color(1.0, 1.0, 1.0), clampf((puff.z - away) / 5.0, 0.0, 1.0) * 0.9)
			if down > far:
				ink = Color(0.45, 0.76, 0.42).lerp(Color(0.34, 0.66, 0.34), (down - far) * 4.0)
			if down > near:
				ink = Color(0.30, 0.64, 0.26).lerp(Color(0.18, 0.48, 0.18), (down - near) * 3.5)
			image.set_pixel(x, y, ink)
	_yard = ImageTexture.create_from_image(image)
	return _yard


## The walls are shaded corner to corner and the pieces that fill the window
## holes are one flat shade, so an empty hole read as a pale patch. Each corner
## of a piece takes the shade of the wall it touches.
static func _match_walls(host: Node) -> void:
	var corners: Array[Dictionary] = []
	for node in host.find_children("wall_*", "MeshInstance3D", true, false):
		var wall := node as MeshInstance3D
		if wall.mesh == null or wall.get_surface_override_material_count() < 1 or wall.get_surface_override_material(0) != null:
			continue
		var arrays := wall.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if arrays[Mesh.ARRAY_COLOR] == null:
			continue
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for index in mini(points.size(), colors.size()):
			corners.append({"at": wall.global_transform * points[index], "color": colors[index]})
	if corners.is_empty():
		return
	for node in host.find_children("windowcut_*", "MeshInstance3D", true, false):
		var plug := node as MeshInstance3D
		if plug.mesh == null or plug.has_meta("matched") or plug.get_surface_override_material(0) != null:
			continue
		var paint := plug.get_active_material(0) as StandardMaterial3D
		if paint == null:
			continue
		plug.set_meta("matched", true)
		var arrays := plug.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		for point in points:
			var at := plug.global_transform * point
			var gap := INF
			var shade := Color.WHITE
			for corner in corners:
				var next := at.distance_squared_to(corner["at"])
				if next < gap:
					gap = next
					shade = corner["color"]
			colors.append(shade)
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mixed := paint.duplicate() as StandardMaterial3D
		mixed.albedo_color = Color.WHITE
		mixed.vertex_color_use_as_albedo = true
		mesh.surface_set_material(0, mixed)
		plug.mesh = mesh


static func _spawn(file_name: String) -> Node3D:
	if file_name.is_empty():
		return null
	var path := _DIR + file_name
	if not _packed.has(path):
		_packed[path] = load(path) if ResourceLoader.exists(path) else null
	var packed := _packed[path] as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate()
	if node is Node3D:
		if file_name.contains("UWfountain"):
			preload("res://scenes/liquids/liquids.gd").dress(node)
		return node
	node.free()
	return null


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FILE)) if FileAccess.file_exists(_FILE) else null
	if parsed is Dictionary:
		_book = parsed
	var cards := _book.get_or_add("furniture", {}) as Dictionary
	cards.merge(_SPROCKETS.furniture())
