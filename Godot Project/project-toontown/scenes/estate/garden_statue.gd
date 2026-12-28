extends Node3D

## A statue Clarabelle sells for a holiday, standing in a garden. The two snow ones
## melt as the days go by, and Flappy Cog waves.

const _DIR := "res://assets/estate/garden/"
const _FLAPPY := "res://assets/parties/decor/tube_cog.glb"
const _DECOR := preload("res://scenes/parties/party_decor.gd")
## By its number in GardenGlobals.Specials: the model and its size.
const _MODELS := {
	130: [_DIR + "tt_m_prp_ext_snowman.glb", 1.0],
	131: [_DIR + "tt_m_prp_ext_snowDoodle.glb", 1.0],
	135: [_FLAPPY, 0.5],
}

## The flat pictures of the snow ones, which turn to face whoever is looking.
var _cards: Array[Node3D] = []


static func known(id: int) -> bool:
	return _MODELS.has(id)


## moving is off for a picture in the Cattlelog.
static func make(id: int, stage: int, moving := true) -> Node3D:
	var row: Array = _MODELS.get(id, [])
	if row.is_empty() or not ResourceLoader.exists(String(row[0])):
		return null
	var statue := (load("res://scenes/estate/garden_statue.gd") as GDScript).new() as Node3D
	var model := (load(String(row[0])) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * float(row[1])
	statue.add_child(model)
	for node in model.find_children("growthStage_*", "Node3D", true, false):
		(node as Node3D).visible = String(node.name) == "growthStage_%d" % clampi(stage, 0, 2)
	for node in model.find_children("*__billboard*", "MeshInstance3D", true, false):
		if (node.get_parent() as Node3D).visible:
			(statue.get("_cards") as Array[Node3D]).append(node as Node3D)
			_both_sides(node as MeshInstance3D)
	if id == 135 and moving:
		_DECOR.dress(model, 20)
	return statue


static func _both_sides(mesh: MeshInstance3D) -> void:
	for surface in mesh.get_surface_override_material_count():
		var paint := mesh.get_active_material(surface) as BaseMaterial3D
		if paint == null or paint.cull_mode == BaseMaterial3D.CULL_DISABLED:
			continue
		paint = paint.duplicate() as BaseMaterial3D
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.set_surface_override_material(surface, paint)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for card in _cards:
		var away := camera.global_position - card.global_position
		var face := -card.global_basis.y
		away.y = 0.0
		face.y = 0.0
		if away.length() > 0.01 and face.length() > 0.0001:
			card.global_basis = card.global_basis.rotated(Vector3.UP, face.signed_angle_to(away, Vector3.UP))
