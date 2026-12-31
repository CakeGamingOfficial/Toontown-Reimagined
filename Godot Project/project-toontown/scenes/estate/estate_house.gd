extends Node3D

## One of the six houses on an estate. Every Toon starts with the same cottage, painted for the
## seat they sit in, and can order another shape from Clarabelle's Cattlelog.
## tools/estate_houses models them. This stands the right one on the lot, under the
## old "esHouse_" marker, so the door, mailbox and garden all find it where they did.

const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _MODEL := "res://assets/estate/houses/estate_houses.glb"
const _SOLID := "res://assets/estate/houses/estate_houses.json"
## The front door's place on the lot. x is out of the house and z is up.
const _DOOR := Vector3(7.15, 0.0, 0.0)
const _HINGE := 2.3
const _LOOK := 0.5
## The number is what a save and a visitor's game know the house by. Never reuse one.
const SHOP: Array[Dictionary] = [
	{"id": 0, "model": "base", "name": "Cozy Cottage", "price": 0},
	{"id": 1, "model": "mushroom", "name": "Mushroom Manor", "price": 2000},
	{"id": 2, "model": "pumpkin", "name": "Pumpkin Patch Palace", "price": 2000},
	{"id": 3, "model": "treehouse", "name": "Treetop Hideaway", "price": 2500},
	{"id": 4, "model": "bigtop", "name": "Big Top Tent", "price": 2500},
	{"id": 5, "model": "pie", "name": "Cream Pie Place", "price": 3000},
	{"id": 6, "model": "lighthouse", "name": "Lighthouse Lookout", "price": 3500},
	{"id": 7, "model": "spooky", "name": "Spooky Manor", "price": 3500},
	{"id": 8, "model": "rocket", "name": "Rocket Ranch", "price": 4000},
]

static var _paints: Dictionary = {}

var seat := 0
var _shown := -1
var _wait := _LOOK
var _lit: MeshInstance3D
var _glow: StandardMaterial3D


## Clears the old model off the lot and builds the new one there.
static func place(host: Node, slot: int) -> void:
	var lot := host.find_child("esHouse_%d" % clampi(slot, 0, 5), true, false) as Node3D
	if lot == null or lot.get_node_or_null("EstateHouse") != null or not ResourceLoader.exists(_MODEL):
		return
	for old in lot.get_children():
		lot.remove_child(old)
		old.free()
	var house := (load("res://scenes/estate/estate_house.gd") as GDScript).new() as Node3D
	house.name = "EstateHouse"
	house.set("seat", clampi(slot, 0, 5))
	lot.add_child(house)


static func wanted(slot: int) -> int:
	return _VISIT.house_in(slot)


static func row(id: int) -> Dictionary:
	for item in SHOP:
		if int(item["id"]) == id:
			return item
	return SHOP[0]


## A bare model for the catalog's picture.
static func picture(id: int, slot: int) -> Node3D:
	var root := Node3D.new()
	if not ResourceLoader.exists(_MODEL):
		return root
	var kind := _kind(id, slot)
	var model := (load(_MODEL) as PackedScene).instantiate()
	for part: Array in [[kind, 0.0], [kind + "_door", _DOOR.x]]:
		var piece := MeshInstance3D.new()
		piece.mesh = _mesh(model, String(part[0]))
		piece.position.z = float(part[1])
		root.add_child(piece)
	model.free()
	return root


static func _kind(id: int, slot: int) -> String:
	var kind := String(row(id)["model"])
	return "base%d" % clampi(slot, 0, 5) if kind == "base" else kind


static func _mesh(model: Node, piece: String) -> Mesh:
	var found := model.find_child(piece, true, false) as MeshInstance3D
	return found.mesh if found != null else null


func _ready() -> void:
	_build(wanted(seat))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _LOOK
	# The mail was opened, or a guest has just heard which house this is.
	if wanted(seat) != _shown and not _busy():
		_build(wanted(seat))
	_light()


## Not while somebody is walking through the door.
func _busy() -> bool:
	var leaf := get_node_or_null("door_origin/door_0/rightDoor") as Node3D
	return leaf != null and leaf.visible


func _build(id: int) -> void:
	_shown = id
	for old in get_children():
		remove_child(old)
		old.free()
	var kind := _kind(id, seat)
	var model := (load(_MODEL) as PackedScene).instantiate()
	# The models face +z with y up. The lot faces +x with z up.
	var turned := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
	var shell := _piece(_mesh(model, kind), Transform3D(turned, Vector3.ZERO))
	shell.name = "Shell"
	add_child(shell)
	_lit = _piece(_mesh(model, kind + "_lit"), Transform3D(turned, Vector3.ZERO))
	_lit.name = "Lit"
	_lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.albedo_color = Color(1.0, 0.85, 0.45, 0.0)
	# Over the night that day_cycle.gd lays on the town.
	_glow.render_priority = 91
	_lit.material_override = _glow
	_lit.visible = false
	add_child(_lit)
	_hang_door()
	_block(kind, turned)
	model.free()
	_light()


## Named the way every other door is, so door_motion.gd can swing it.
func _hang_door() -> void:
	var origin := Node3D.new()
	origin.name = "door_origin"
	origin.position = _DOOR
	add_child(origin)
	var door := Node3D.new()
	door.name = "door_0"
	# x runs across the door, z is up and y goes into the house.
	door.basis = Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
	origin.add_child(door)
	hang(door, _shown, seat)


## The leaves, for the front of the house and for the same door seen from inside.
static func hang(door: Node3D, id: int, slot: int) -> void:
	var kind := _kind(id, slot)
	var model := (load(_MODEL) as PackedScene).instantiate()
	var upright := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3.ZERO)
	var flat := _piece(_mesh(model, kind + "_door"), upright)
	flat.name = "door_flat"
	door.add_child(flat)
	for side: Array in [["rightDoor", "_right", _HINGE], ["leftDoor", "_left", -_HINGE]]:
		var leaf := Node3D.new()
		leaf.name = String(side[0])
		leaf.position = Vector3(float(side[2]), -0.2, 0.0)
		leaf.visible = false
		door.add_child(leaf)
		leaf.add_child(_piece(_mesh(model, kind + String(side[1])), upright))
	for side: Array in [["doorFrameHoleRight", "hole_right"], ["doorFrameHoleLeft", "hole_left"]]:
		var hole := Node3D.new()
		hole.name = String(side[0])
		hole.visible = false
		door.add_child(hole)
		hole.add_child(_piece(_mesh(model, String(side[1])), Transform3D.IDENTITY))
	model.free()


func _block(kind: String, turned: Basis) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_SOLID))
	if not (parsed is Dictionary):
		return
	var body := StaticBody3D.new()
	body.name = "HouseSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	body.basis = turned
	add_child(body)
	for shape: Array in (parsed as Dictionary).get(kind, []):
		var node := CollisionShape3D.new()
		if int(shape[0]) == 0:
			var post := CylinderShape3D.new()
			post.radius = float(shape[3])
			post.height = float(shape[4]) + 3.0
			node.shape = post
			node.position = Vector3(float(shape[1]), post.height * 0.5 - 3.0, float(shape[2]))
		else:
			var box := BoxShape3D.new()
			box.size = Vector3(float(shape[4]), float(shape[5]), float(shape[6]))
			node.shape = box
			node.position = Vector3(float(shape[1]), float(shape[2]), float(shape[3]))
		body.add_child(node)


static func _piece(mesh: Mesh, at: Transform3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.transform = at
	if mesh != null:
		for surface in mesh.get_surface_count():
			piece.set_surface_override_material(surface, _paint(mesh.surface_get_material(surface)))
	return piece


## The model carries its own shading. Taking the yard's light too lets it dim at night.
static func _paint(from: Material) -> Material:
	var base := from as StandardMaterial3D
	if base == null:
		return from
	var key := base.resource_name
	if not _paints.has(key):
		var paint := base.duplicate() as StandardMaterial3D
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 1.0
		paint.metallic_specular = 0.0
		_paints[key] = paint
	return _paints[key]


## The windows come on in the evening, in the houses somebody lives in.
func _light() -> void:
	if _glow == null or not is_inside_tree():
		return
	var scene := get_tree().current_scene
	var day := scene.get_node_or_null("DayCycle") if scene != null else null
	var bright := float(day.get("_painted_day")) if day != null else -1.0
	var glow := 1.0 - clampf(bright * 2.2, 0.0, 1.0) if bright >= 0.0 else 0.0
	_lit.visible = glow > 0.02 and _VISIT.lived_in(seat)
	_glow.albedo_color.a = 0.85 * glow
