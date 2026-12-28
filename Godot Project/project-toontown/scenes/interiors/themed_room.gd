extends RefCounted

## Gives a Toon HQ, Gag Shop, Clothing Store or Doodle Shop the look of the playground it is in. The
## original room stays underneath for its doors, blackboards, sign, periscope
## and the places its Toons stand. Only what the new model replaces is taken
## out. The models come from tools/build_interiors.py.

const _MODELS := "res://assets/interiors/themed/%s.glb"
const _CODES: Dictionary = {
	1000: "dd", 2000: "tt", 3000: "br", 4000: "mm", 5000: "dg", 7000: "ff", 9000: "dl", 19000: "aa",
}
const _SCOPE: Dictionary = {
	"tt": Color(0.62, 0.86, 0.84), "dd": Color(0.96, 0.78, 0.42), "dg": Color(0.66, 0.90, 0.56), "mm": Color(1.0, 0.84, 0.42),
	"br": Color(0.70, 0.90, 1.0), "dl": Color(0.86, 0.80, 1.0), "ff": Color(0.92, 0.90, 0.84),
	"aa": Color(1.0, 0.82, 0.52),
}
const _HQ_OLD: Array[String] = ["ceiling", "floor", "hand_railing", "LowerWalls", "center_counter"]
## The aquarium, its fish, the bowls and the pictures of pets all stay.
const _PET_OLD: Array[String] = [
	"PetShopInteriorRoom", "PetShopInteriorRoomFloor", "PetShopInteriorDesk", "PetShopInteriorSideCounterL",
	"PetShopInteriorSideCounterR", "AquariumTop", "ShadowsGround", "shadow_ShadowsGround", "rug", "ShadowCircle49", "g2",
]
## The playgrounds' own Clothing Stores. They came in two shapes, and the
## bigger one is what the themed store is built around.
const CLOTHING: Array[int] = [1508, 2521, 3509, 4506, 5503, 9506, 19521]
const CLOTHING_PLAN := 3509
const _SHOP_OLD: Array[String] = [
	"ceiling", "floor", "external", "crates", "crates_1", "crates_2",
	"random_tc1_TI_wallpaper_border", "random_tc1_TI_wallpaper", "random_tc1_TI_wainscotting",
]


static func dress_hq(room: Node3D, zone: int) -> void:
	var code := _code(zone)
	var shell := _model("hq_" + code)
	if shell == null:
		return
	_clear(room, _HQ_OLD)
	# The lab window is one of the walls, and it is the one with nothing past it.
	var walls := room.find_child("o1", true, false)
	if walls != null:
		for found: Node in walls.find_children("*", "MeshInstance3D", true, false):
			var wall := found as MeshInstance3D
			var box := wall.get_aabb()
			if box.size.x > 0.5 or absf(box.position.x - 26.0) > 0.5:
				wall.hide()
	room.add_child(shell)
	_paint_scope(room, _SCOPE[code] as Color)
	var props := _model("hq_%s_props" % code)
	if props == null:
		return
	room.add_child(props)
	for found: Node in props.find_children("*", "MeshInstance3D", true, false):
		(found as MeshInstance3D).create_trimesh_collision()


static func dress_gag_shop(room: Node3D, hood: int) -> void:
	var shell := _model("gag_" + _code(hood))
	if shell == null:
		return
	_clear(room, _SHOP_OLD)
	room.add_child(shell)


static func dress_pet_shop(room: Node3D, hood: int) -> void:
	var shell := _model("pet_" + _code(hood))
	if shell == null:
		return
	_clear(room, _PET_OLD)
	room.add_child(shell)


static func has_clothing(zone: int) -> bool:
	return zone in CLOTHING and ResourceLoader.exists(_MODELS % ("wear_" + _code(zone)))


## Call it after the plain shop has been stripped to its door and markers.
static func dress_clothing(room: Node3D, zone: int) -> void:
	var shell := _model("wear_" + _code(zone))
	if shell != null:
		room.add_child(shell)


static func _code(zone: int) -> String:
	return String(_CODES.get(zone - posmod(zone, 1000), "tt"))


static func _model(title: String) -> Node3D:
	var path := _MODELS % title
	if not ResourceLoader.exists(path):
		push_warning("Themed room is missing: %s" % path)
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var model := packed.instantiate() as Node3D
	model.name = "Themed_" + title
	return model


## Freed right away, so nothing makes them solid or finds them by name.
static func _clear(room: Node3D, names: Array[String]) -> void:
	for title: String in names:
		var old := room.find_child(title, true, false)
		if old != null:
			old.get_parent().remove_child(old)
			old.free()


static func _paint_scope(room: Node3D, tint: Color) -> void:
	var scope := room.find_child("periscope", true, false)
	if scope == null:
		return
	for found: Node in scope.find_children("*", "MeshInstance3D", true, false):
		var part := found as MeshInstance3D
		if part.get_parent().name == "look" or part.name == "look":
			continue
		for surface in part.mesh.get_surface_count():
			var paint := part.get_active_material(surface) as BaseMaterial3D
			if paint == null:
				continue
			var fresh := paint.duplicate() as BaseMaterial3D
			fresh.albedo_color = paint.albedo_color * tint
			part.set_surface_override_material(surface, fresh)
