extends SceneTree

## Fills the hairline gaps in a street whose ground is one model cut into squares.
##
##   godot --headless --path . -s res://tools/build_ground_seams.gd -- <street.glb> [wall material...]
##
## Upright walls of the materials named after the model are closed too.
## The filling is written next to the model as _seams.res. Finding the gaps in a
## finely cut ground takes a quarter of a second, so it is done here and not when
## a Toon walks in. Run it again whenever the model is exported again. The paint
## stays in the model: each surface only carries the name of its material.

const _SEAMS := preload("res://scenes/streets/curb_seams.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var words := OS.get_cmdline_user_args()
	var path := words[0]
	var model := (load(path) as PackedScene).instantiate() as Node3D
	root.add_child(model)
	var squares: Array[MeshInstance3D] = []
	for part: Node in model.find_children("ground_*", "MeshInstance3D", true, false):
		squares.append(part as MeshInstance3D)
	var filled := ArrayMesh.new()
	var strips := _add(squares, filled)
	for at: int in range(1, words.size()):
		strips += _add(_walls(model, words[at]), filled)
	if filled.get_surface_count() == 0:
		print(path, " has no gaps")
	else:
		var to := path.get_basename() + "_seams.res"
		var error := ResourceSaver.save(filled, to)
		print(to, " strips ", strips, " surfaces ", filled.get_surface_count(), " ", error_string(error))
	model.free()
	quit()


## Only the surfaces with that material, each as a mesh of its own.
func _walls(model: Node3D, material: String) -> Array[MeshInstance3D]:
	var walls: Array[MeshInstance3D] = []
	for part: Node in model.find_children("deco_*", "MeshInstance3D", true, false):
		var whole := part as MeshInstance3D
		for surface: int in whole.mesh.get_surface_count():
			var paint := whole.get_active_material(surface)
			if paint == null or paint.resource_name != material:
				continue
			var alone := ArrayMesh.new()
			alone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole.mesh.surface_get_arrays(surface))
			alone.surface_set_material(0, paint)
			var wall := MeshInstance3D.new()
			wall.mesh = alone
			whole.get_parent().add_child(wall)
			wall.global_transform = whole.global_transform
			walls.append(wall)
	return walls


## Closes the gaps between these and puts the filling into one mesh.
func _add(squares: Array[MeshInstance3D], filled: ArrayMesh) -> int:
	if squares.is_empty():
		return 0
	var strips := _SEAMS.close(squares)
	var seams := squares[0].get_parent().get_node_or_null("street_seams") as MeshInstance3D
	if seams == null:
		return 0
	for surface: int in seams.mesh.get_surface_count():
		filled.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, seams.mesh.surface_get_arrays(surface))
		filled.surface_set_name(filled.get_surface_count() - 1, seams.mesh.surface_get_material(surface).resource_name)
	seams.free()
	return strips
