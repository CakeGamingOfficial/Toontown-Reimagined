extends SceneTree

## Bakes the Water Cooler that Marge Inn sells into one upright mesh.
##
##   godot --headless --path . -s res://tools/build_sprocket_cooler.gd
##
## The stand is the one in the Field Office maze, and the bottle on it is the water cooler gag. The
## maze is a big file to read for one stand, and the gag lies on its side, so neither is any use in
## a house as it is. The gag's surfaces only keep the names of their materials: sprocket_items.gd
## gives them the paint of the gags. Run it again when either model changes.

const _MAZE := preload("res://scenes/buildings/field_maze.gd")
const _ROOM := "res://assets/buildings/field_office/field_maze_quadrant1.glb"
const _BOTTLE := "res://assets/battle/gags/watercooler.glb"
const _OUT := "res://assets/estate/furniture/sprocket_cooler.res"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var baked := ArrayMesh.new()
	var room := (load(_ROOM) as PackedScene).instantiate() as Node3D
	var stand := room.find_child("mazeGame_base", true, false) as MeshInstance3D
	var place := _place(stand, room)
	var box := place * stand.get_aabb()
	place.origin -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for surface: int in stand.mesh.get_surface_count():
		_add(baked, stand.mesh, surface, place, stand.get_active_material(surface))
	var bottle := (load(_BOTTLE) as PackedScene).instantiate() as Node3D
	var up := Transform3D(_MAZE._COOLER_UP.scaled(Vector3.ONE * _MAZE._COOLER_SIZE), Vector3(0.0, box.size.y, 0.0) - _MAZE._COOLER_FOOT * _MAZE._COOLER_SIZE)
	for node: Node in bottle.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for surface: int in part.mesh.get_surface_count():
			var bare := part.mesh.surface_get_material(surface)
			var named := StandardMaterial3D.new()
			named.resource_name = bare.resource_name if bare != null else "paint"
			_add(baked, part.mesh, surface, up * _place(part, bottle), named)
	room.free()
	bottle.free()
	var saved := ResourceSaver.save(baked, _OUT, ResourceSaver.FLAG_COMPRESS)
	print("O %s, size %s from %s, %d surfaces, %d bytes" % [error_string(saved), baked.get_aabb().size, baked.get_aabb().position, baked.get_surface_count(), FileAccess.get_file_as_bytes(_OUT).size()])
	quit(0 if saved == OK else 1)


## Where a part stands in its model.
func _place(part: Node3D, model: Node3D) -> Transform3D:
	var place := part.transform
	var above := part.get_parent()
	while above != model and above is Node3D:
		place = (above as Node3D).transform * place
		above = above.get_parent()
	return place


func _add(into: ArrayMesh, from: Mesh, surface: int, place: Transform3D, paint: Material) -> void:
	var tool := SurfaceTool.new()
	tool.append_from(from, surface, place)
	tool.set_material(paint)
	tool.commit(into)
