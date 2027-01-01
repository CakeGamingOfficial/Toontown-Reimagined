extends SceneTree
## Cuts the reusable pieces out of the maze's own rooms and saves each as one small mesh.
const CUT := {
	"maze_desks_a": [8, ["maze6_grouping6"], [3, 4, 9, 2]],
	"maze_desks_b": [8, ["maze3_grouping3a", "maze3_grouping3b"], [4, 9, 8, 3]],
	"maze_desks_c": [5, ["maze3_grouping3", "maze3_floorShadow_grouping3"], [6, 7, 7, 5]],
	"maze_desks_d": [5, ["maze4_grouping4", "maze4_floorShadow_grouping4"], [4, 5, 3, 3]],
	"maze_desks_e": [9, ["maze6_grouping6"], [7, 3, 5, 3]],
	"maze_litter": [5, ["maze7_floorPaperGrouping"], [0, 0, 16, 16]],
	"maze_cooler_stand": [5, ["mazeGame_floorShadow", "mazeGame_base"], []],
}
func _init() -> void:
	await process_frame
	for key: String in CUT:
		var c: Array = CUT[key]
		var room := (load("res://assets/buildings/field_office/field_maze_quadrant%d.glb" % c[0]) as PackedScene).instantiate() as Node3D
		var by := {}
		for part: String in c[1]:
			var n := room.find_child(part, true, false) as Node3D
			if n == null: print("O missing ", key, " ", part); continue
			var t := n.transform; var up := n.get_parent()
			while up != room: t = (up as Node3D).transform * t; up = up.get_parent()
			t = room.transform * t
			if key == "maze_cooler_stand":
				var s := room.find_child("mazeGame_waterCooler", true, false) as Node3D
				var st := s.transform; var u := s.get_parent()
				while u != room: st = (u as Node3D).transform * st; u = u.get_parent()
				t = Transform3D(Basis.IDENTITY, Vector3.ZERO) * Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -(room.transform * st).origin) * t
			for m: MeshInstance3D in [n] + n.find_children("*", "MeshInstance3D", true, false):
				if not m is MeshInstance3D: continue
				for i in m.mesh.get_surface_count():
					var mat := m.mesh.surface_get_material(i)
					if not by.has(mat): by[mat] = SurfaceTool.new()
					(by[mat] as SurfaceTool).append_from(m.mesh, i, t)
		var mid := Vector3.ZERO
		if not (c[2] as Array).is_empty():
			var b: Array = c[2]; mid = Vector3(-24.0 + 3.0 * (b[0] + b[2] * 0.5), 0.0, 24.0 - 3.0 * (b[1] + b[3] * 0.5))
		var out := ArrayMesh.new()
		for mat: Material in by:
			var st := by[mat] as SurfaceTool
			var moved := SurfaceTool.new(); moved.append_from(st.commit(), 0, Transform3D(Basis.IDENTITY, -mid))
			moved.index(); moved.commit(out)
			out.surface_set_material(out.get_surface_count() - 1, mat.duplicate())
		_save(out, key)
		room.free()
	for thing: String in KITS:
		_kit(thing)
	quit()


var _meshes: Dictionary[String, ArrayMesh] = {}
var _folder := OS.get_environment("OUT") + "/part5/sellbot_parts/" if OS.get_environment("OUT") != "" else "res://assets/buildings/field_office/"


func _save(made: ArrayMesh, called: String) -> void:
	var path := _folder + called + ".res"
	ResourceSaver.save(made, path, ResourceSaver.FLAG_COMPRESS)
	print("O %s surfaces %d corners %d KB %d" % [called, made.get_surface_count(), range(made.get_surface_count()).reduce(func(sum: int, index: int) -> int: return sum + made.surface_get_array_len(index), 0), FileAccess.open(path, FileAccess.READ).get_length() / 1024])


## What each thing is made of: [model, size, x, y, z, heading, tint], from its own middle.
const KITS: Dictionary = {
	"chart": [["res://assets/buildings/field_office/sellbot/penthouse_props.glb:prop3", 0.92, 0.0, 0.0, 0.0, 0.0, "c4c0c4"]],
	"horn": [["res://assets/buildings/field_office/sellbot/penthouse_props.glb:prop2", 0.95, 0.0, 0.0, 0.0, 0.0, "c4c0c4"]],
	"cup": [
		["box:plinth", 1.0, 0.0, 0.0, 0.0, 0.0],
		["res://assets/buildings/field_office/sellbot/penthouse_props.glb:prop1", 0.72, 0.0, 1.4, 0.0, 0.0, "dcd8dc"],
	],
	"cabinets": [
		["res://assets/buildings/field_office/field_maze_cabinet.glb", Vector3(1.0, 1.25, 0.8), -2.95, 0.0, 0.0, 0.0],
		["res://assets/buildings/field_office/field_maze_cabinet.glb", Vector3(1.0, 1.25, 0.8), 0.0, 0.0, 0.0, 0.0],
		["res://assets/buildings/field_office/field_maze_cabinet.glb", Vector3(1.0, 1.25, 0.8), 2.95, 0.0, 0.0, 0.0],
	],
	"rack": [["box:rack", 1.0, 0.0, 0.0, 0.0, 0.0]],
	"boxes": [["box:boxes", 1.0, 0.0, 0.0, 0.0, 0.0]],
	"box_pile": [["box:box_pile", 1.0, 0.0, 0.0, 0.0, 0.0]],
	"cart": [["res://assets/buildings/field_office/bossbot/mail_cart.glb", 0.86, 0.0, 0.0, 0.0, 0.0, "c4c0c4"]],
	"case": [["box:case", 1.0, 0.0, 0.0, 0.0, 0.0]],
	"case_cup": [
		["box:case", 1.0, 0.0, 0.0, 0.0, 0.0],
		["res://assets/buildings/field_office/sellbot/penthouse_props.glb:prop1", 0.4, 0.0, 2.25, 0.0, 0.0, "dcd8dc"],
	],
	"case_gear": [["box:case", 1.0, 0.0, 0.0, 0.0, 0.0], ["res://assets/buildings/field_office/sprocket.glb", 1.05, 0.0, 2.25, 0.0, 0.0, "e6e0d8"]],
	"screen": [["res://assets/buildings/field_office/field_maze_divider.glb", 1.0, 0.0, 0.0, 0.0, 0.0, "c4c0c4"]],
	"big_cup": [
		["box:big_plinth", 1.0, 0.0, 0.0, 0.0, 0.0],
		["res://assets/buildings/field_office/sellbot/penthouse_props.glb:prop1", 1.45, 0.0, 2.4, 0.0, 0.0, "f0ecf0"],
	],
	"gear": [["box:plinth", 1.0, 0.0, 0.0, 0.0, 0.0], ["res://assets/buildings/field_office/sprocket.glb", 2.4, 0.0, 1.4, 0.0, 0.0, "e6e0d8"]],
	"desk": [
		["res://assets/estate/furniture/desk_only_wo_phone.glb", Vector3(2.0, 1.35, 1.55), 0.0, 0.0, 0.6, 0.0, "d2a888"],
		["res://assets/estate/furniture/deskChair.glb", 1.15, 0.0, 0.0, -1.75, 0.0, "c0606c"],
		["res://assets/estate/furniture/lampADesat.glb", 0.9, 2.6, 4.1, 0.5, 0.0, "c4c0c4"],
	],
	"books": [["res://assets/buildings/field_office/lawbot/penthouse_props.glb:prop1", Vector3(0.95, 1.1, 1.0), 0.0, 0.0, 0.0, 0.0, "d8ccc8"]],
	"globe": [["res://assets/buildings/field_office/bossbot/penthouse_props.glb:prop3", 0.95, 0.0, 0.0, 0.0, 0.0, "c4c0c4"]],
	"couch": [["res://assets/estate/furniture/couch_2personDesat.glb", Vector3(1.12, 1.0, 0.82), 0.0, 0.0, 0.0, 0.0, "b04a58"]],
	"table": [["res://assets/cog_hq/banquet_table.glb", 0.58, 0.0, 0.0, 0.0, 0.0, "e0c8b0"]],
	"plant": [["box:plant", 1.0, 0.0, 0.0, 0.0, 0.0]],
	"coats": [["res://assets/estate/furniture/coatrack.glb", 1.05, 0.0, 0.0, 0.0, 0.0, "c4c0c4"]],
	"counter": [["box:counter", 1.0, 0.0, 0.0, 0.0, 0.0]],
}

## Simple pieces made of blocks until they have their own models: [middle, size, color].
const BOXES: Dictionary = {
	"rack": [
		[Vector3(-8.6, 4.0, -2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")], [Vector3(-8.6, 4.0, 2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")],
		[Vector3(-2.9, 4.0, -2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")], [Vector3(-2.9, 4.0, 2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")],
		[Vector3(2.9, 4.0, -2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")], [Vector3(2.9, 4.0, 2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")],
		[Vector3(8.6, 4.0, -2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")], [Vector3(8.6, 4.0, 2.4), Vector3(0.35, 8.0, 0.35), Color("c8a11e")],
		[Vector3(0.0, 0.5, 0.0), Vector3(17.6, 0.25, 5.2), Color("5a6070")], [Vector3(0.0, 3.3, 0.0), Vector3(17.6, 0.25, 5.2), Color("5a6070")],
		[Vector3(0.0, 6.1, 0.0), Vector3(17.6, 0.25, 5.2), Color("5a6070")], [Vector3(-7.25, 1.33, -1.25), Vector3(1.76, 1.41, 2.2), Color("b98a55")],
		[Vector3(-7.25, 1.33, -2.375), Vector3(0.67, 0.49, 0.12), Color("f2ead2")],
		[Vector3(-3.14, 1.56, -1.25), Vector3(1.53, 1.87, 2.2), Color("b98a55")],
		[Vector3(-3.14, 1.56, -2.375), Vector3(0.59, 0.66, 0.12), Color("f2ead2")],
		[Vector3(-0.89, 1.28, -1.25), Vector3(2.68, 1.33, 2.2), Color("a87a48")],
		[Vector3(-0.89, 1.28, -2.375), Vector3(0.99, 0.46, 0.12), Color("f2ead2")],
		[Vector3(1.52, 1.61, -1.25), Vector3(1.85, 1.99, 2.2), Color("a87a48")], [Vector3(1.52, 1.61, -2.375), Vector3(0.7, 0.7, 0.12), Color("f2ead2")],
		[Vector3(3.72, 1.64, -1.25), Vector3(2.24, 2.04, 2.2), Color("d2a86f")], [Vector3(3.72, 1.64, -2.375), Vector3(0.84, 0.71, 0.12), Color("f2ead2")],
		[Vector3(-6.85, 1.27, 1.25), Vector3(2.54, 1.31, 2.2), Color("a87a48")], [Vector3(-4.38, 1.5, 1.25), Vector3(2.11, 1.76, 2.2), Color("c79a63")],
		[Vector3(-4.38, 1.5, 2.375), Vector3(0.79, 0.61, 0.12), Color("f2ead2")], [Vector3(-2.28, 1.71, 1.25), Vector3(1.79, 2.18, 2.2), Color("a87a48")],
		[Vector3(-2.28, 1.71, 2.375), Vector3(0.68, 0.76, 0.12), Color("f2ead2")], [Vector3(-0.09, 1.66, 1.25), Vector3(2.29, 2.07, 2.2), Color("b98a55")],
		[Vector3(-0.09, 1.66, 2.375), Vector3(0.85, 0.72, 0.12), Color("f2ead2")], [Vector3(2.07, 1.62, 1.25), Vector3(1.71, 2.0, 2.2), Color("8e2438")],
		[Vector3(2.07, 1.62, 2.375), Vector3(0.65, 0.7, 0.12), Color("f2ead2")], [Vector3(4.16, 1.77, 1.25), Vector3(2.18, 2.29, 2.2), Color("c79a63")],
		[Vector3(4.16, 1.77, 2.375), Vector3(0.81, 0.8, 0.12), Color("f2ead2")], [Vector3(6.5, 1.74, 1.25), Vector3(2.21, 2.25, 2.2), Color("a87a48")],
		[Vector3(6.5, 1.74, 2.375), Vector3(0.82, 0.79, 0.12), Color("f2ead2")], [Vector3(1.73, 4.52, -1.25), Vector3(2.26, 2.2, 2.2), Color("d2a86f")],
		[Vector3(1.73, 4.52, -2.375), Vector3(0.84, 0.77, 0.12), Color("f2ead2")], [Vector3(3.9, 4.4, -1.25), Vector3(1.78, 1.96, 2.2), Color("a87a48")],
		[Vector3(3.9, 4.4, -2.375), Vector3(0.67, 0.69, 0.12), Color("f2ead2")], [Vector3(5.77, 4.5, -1.25), Vector3(1.67, 2.16, 2.2), Color("b98a55")],
		[Vector3(5.77, 4.5, -2.375), Vector3(0.64, 0.76, 0.12), Color("f2ead2")], [Vector3(7.49, 4.57, -1.25), Vector3(1.47, 2.31, 2.2), Color("c79a63")],
		[Vector3(7.49, 4.57, -2.375), Vector3(0.57, 0.81, 0.12), Color("f2ead2")], [Vector3(-6.77, 4.4, 1.25), Vector3(2.71, 1.97, 2.2), Color("a87a48")],
		[Vector3(-4.46, 4.36, 1.25), Vector3(1.61, 1.88, 2.2), Color("c79a63")], [Vector3(-4.46, 4.36, 2.375), Vector3(0.62, 0.66, 0.12), Color("f2ead2")],
		[Vector3(-2.62, 4.3, 1.25), Vector3(1.76, 1.75, 2.2), Color("c79a63")], [Vector3(-0.59, 4.19, 1.25), Vector3(2.01, 1.54, 2.2), Color("a87a48")],
		[Vector3(-0.59, 4.19, 2.375), Vector3(0.75, 0.54, 0.12), Color("f2ead2")], [Vector3(5.31, 4.61, 1.25), Vector3(2.18, 2.39, 2.2), Color("b98a55")],
		[Vector3(5.31, 4.61, 2.375), Vector3(0.82, 0.84, 0.12), Color("f2ead2")], [Vector3(-6.82, 7.38, -1.25), Vector3(2.62, 2.32, 2.2), Color("a87a48")],
		[Vector3(-4.29, 7.23, -1.25), Vector3(2.14, 2.02, 2.2), Color("d2a86f")], [Vector3(1.9, 7.4, -1.25), Vector3(1.62, 2.37, 2.2), Color("c79a63")],
		[Vector3(3.89, 7.13, -1.25), Vector3(2.05, 1.82, 2.2), Color("b98a55")], [Vector3(3.89, 7.13, -2.375), Vector3(0.77, 0.64, 0.12), Color("f2ead2")],
		[Vector3(5.89, 7.21, -1.25), Vector3(1.65, 1.97, 2.2), Color("d2a86f")], [Vector3(7.55, 7.35, -1.25), Vector3(1.35, 2.27, 2.2), Color("a87a48")],
		[Vector3(-4.78, 6.91, 1.25), Vector3(2.02, 1.39, 2.2), Color("8e2438")], [Vector3(-2.5, 6.95, 1.25), Vector3(2.24, 1.45, 2.2), Color("b98a55")],
		[Vector3(-2.5, 6.95, 2.375), Vector3(0.84, 0.51, 0.12), Color("f2ead2")], [Vector3(3.99, 7.29, 1.25), Vector3(1.96, 2.13, 2.2), Color("b98a55")],
		[Vector3(3.99, 7.29, 2.375), Vector3(0.74, 0.75, 0.12), Color("f2ead2")], [Vector3(6.24, 7.36, 1.25), Vector3(2.26, 2.27, 2.2), Color("d2a86f")],
		[Vector3(6.24, 7.36, 2.375), Vector3(0.84, 0.8, 0.12), Color("f2ead2")],
	],
	"boxes": [
		[Vector3(0.0, 0.25, 0.0), Vector3(5.4, 0.5, 5.4), Color("8a6a3e")], [Vector3(-1.3, 1.75, -1.3), Vector3(2.5, 2.4, 2.5), Color("b98a55")],
		[Vector3(-1.3, 1.78, -1.3), Vector3(0.45, 2.44, 2.54), Color("e0c48c")], [Vector3(1.3, 1.75, -1.3), Vector3(2.5, 2.4, 2.5), Color("c79a63")],
		[Vector3(1.3, 1.78, -1.3), Vector3(0.45, 2.44, 2.54), Color("e0c48c")], [Vector3(-1.3, 1.75, 1.3), Vector3(2.5, 2.4, 2.5), Color("a87a48")],
		[Vector3(-1.3, 1.78, 1.3), Vector3(0.45, 2.44, 2.54), Color("e0c48c")], [Vector3(1.3, 1.75, 1.3), Vector3(2.5, 2.4, 2.5), Color("d2a86f")],
		[Vector3(1.3, 1.78, 1.3), Vector3(0.45, 2.44, 2.54), Color("e0c48c")], [Vector3(-1.1, 4.2, -0.9), Vector3(2.3, 2.4, 2.3), Color("c79a63")],
		[Vector3(-1.1, 4.23, -0.9), Vector3(0.45, 2.44, 2.34), Color("e0c48c")], [Vector3(1.2, 4.1, 0.6), Vector3(2.2, 2.4, 2.2), Color("b98a55")],
		[Vector3(1.2, 4.13, 0.6), Vector3(0.45, 2.44, 2.24), Color("e0c48c")],
	],
	"box_pile": [
		[Vector3(0.0, 1.2, 0.0), Vector3(2.5, 2.4, 2.5), Color("b98a55")], [Vector3(0.0, 1.25, 0.0), Vector3(0.5, 2.42, 2.54), Color("e0c48c")],
		[Vector3(0.15, 3.3, 0.1), Vector3(2.0, 1.8, 2.0), Color("c79a63")], [Vector3(0.15, 3.35, 0.1), Vector3(0.4, 1.82, 2.04), Color("e0c48c")],
	],
	"case": [
		[Vector3(0.0, 1.0, 0.0), Vector3(2.9, 2.0, 2.9), Color("27345e")], [Vector3(0.0, 2.1, 0.0), Vector3(3.0, 0.25, 3.0), Color("e2b23a")],
		[Vector3(0.0, 0.15, 0.0), Vector3(3.0, 0.3, 3.0), Color("e2b23a")], [Vector3(0.0, 2.24, 0.0), Vector3(2.5, 0.1, 2.5), Color("8fb4e0")],
	],
	"plinth": [[Vector3(0.0, 0.6, 0.0), Vector3(5.6, 1.2, 5.6), Color("27345e")], [Vector3(0.0, 1.3, 0.0), Vector3(5.9, 0.25, 5.9), Color("e2b23a")]],
	"big_plinth": [
		[Vector3(0.0, 0.5, 0.0), Vector3(11.6, 1.0, 11.6), Color("27345e")], [Vector3(0.0, 1.1, 0.0), Vector3(11.9, 0.25, 11.9), Color("e2b23a")],
		[Vector3(0.0, 1.7, 0.0), Vector3(8.6, 1.0, 8.6), Color("8e2438")], [Vector3(0.0, 2.3, 0.0), Vector3(8.9, 0.25, 8.9), Color("e2b23a")],
	],
	"counter": [
		[Vector3(0.0, 1.7, 0.0), Vector3(17.6, 3.4, 2.4), Color("6b3d22")], [Vector3(0.0, 3.5, 0.0), Vector3(17.9, 0.3, 3.0), Color("a5683a")],
		[Vector3(0.0, 1.9, 1.25), Vector3(15.0, 1.6, 0.1), Color("8e2438")], [Vector3(0.0, 1.9, 1.3), Vector3(6.0, 0.9, 0.1), Color("e2b23a")],
	],
	"plant": [
		[Vector3(0.0, 0.8, 0.0), Vector3(1.7, 1.6, 1.7), Color("8e2438")], [Vector3(0.0, 1.65, 0.0), Vector3(1.9, 0.25, 1.9), Color("e2b23a")],
		[Vector3(0.0, 2.6, 0.0), Vector3(0.3, 2.0, 0.3), Color("6b4a2a")], [Vector3(0.0, 3.4, 0.0), Vector3(2.6, 1.1, 2.6), Color("2f7a3a")],
		[Vector3(0.1, 4.4, -0.1), Vector3(2.0, 1.1, 2.0), Color("3c8f48")], [Vector3(-0.1, 5.3, 0.1), Vector3(1.2, 0.9, 1.2), Color("52a95c")],
	],
}


## A model as one mesh, with one surface for each material. "file.glb:part" is one part of a
## file, and "box:name" is made here.
func _mesh(told: String) -> ArrayMesh:
	if _meshes.has(told):
		return _meshes[told]
	var made := ArrayMesh.new()
	if told.begins_with("box:"):
		made = _boxes(BOXES[told.trim_prefix("box:")])
	elif told.get_slice(":", 1).ends_with(".res"):
		made = load(told) as ArrayMesh
	else:
		var path := "res:" + told.get_slice(":", 1)
		var whole := (load(path) as PackedScene).instantiate()
		var part := whole.find_child(told.get_slice(":", 2), true, false) if told.get_slice_count(":") > 2 else whole
		var tools: Dictionary[Material, SurfaceTool] = {}
		_join(part, Transform3D.IDENTITY, tools)
		for skin: Material in tools:
			tools[skin].commit(made)
			made.surface_set_material(made.get_surface_count() - 1, skin)
		whole.free()
		# Stood in the middle, on the floor.
		var box := made.get_aabb()
		var moved := ArrayMesh.new()
		for index in made.get_surface_count():
			var tool := SurfaceTool.new()
			tool.append_from(made, index, Transform3D(Basis.IDENTITY, -Vector3(box.get_center().x, box.position.y, box.get_center().z)))
			tool.commit(moved)
			moved.surface_set_material(index, made.surface_get_material(index))
		made = moved
	_meshes[told] = made
	return made


func _join(node: Node, place: Transform3D, tools: Dictionary[Material, SurfaceTool]) -> void:
	if node is Node3D:
		place = place * (node as Node3D).transform
	var shape := node as MeshInstance3D
	if shape != null and shape.mesh != null and shape.visible and not String(shape.name).to_lower().contains("shadow"):
		for index in shape.mesh.get_surface_count():
			var skin := shape.get_active_material(index)
			if not tools.has(skin):
				tools[skin] = SurfaceTool.new()
			tools[skin].append_from(shape.mesh, index, place)
	for child in node.get_children():
		_join(child, place, tools)


## Rows of [middle, size, color] as one mesh.
func _boxes(rows: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in rows:
		var mid: Vector3 = row[0]
		var half := (row[1] as Vector3) * 0.5
		var ink: Color = row[2]
		for out: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD]:
			var side := Vector3.BACK if absf(out.x) > 0.5 else Vector3.RIGHT
			var up := out.cross(side)
			var shade := 1.0 if out.y > 0.5 else (0.82 if absf(out.z) > 0.5 else 0.66)
			tool.set_normal(out)
			for point: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var lit := ink * shade
				lit.a = 1.0
				tool.set_color(lit)
				tool.add_vertex(mid + (out + side * point.x + up * point.y) * half)
	var made := tool.commit()
	made.surface_set_material(0, _paint("", Color.WHITE))
	return made


func _paint(art: String, ink: Color) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.albedo_color = ink
	skin.roughness = 1.0
	skin.metallic_specular = 0.0
	return skin


static func _size(told: Variant) -> Vector3:
	return told as Vector3 if told is Vector3 else Vector3.ONE * float(told)


## Everything one thing is made of as one mesh, tinted, with a surface for each material.
func _kit(thing: String) -> void:
	var tools: Dictionary[String, SurfaceTool] = {}
	var skins: Dictionary[String, Material] = {}
	for part: Array in KITS[thing]:
		var mesh := _mesh(String(part[0]))
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(float(part[5]))).scaled_local(_size(part[1])), Vector3(float(part[2]), float(part[3]), float(part[4])))
		var ink := String(part[6]) if part.size() > 6 else ""
		for index in mesh.get_surface_count():
			var skin := mesh.surface_get_material(index)
			var key := "plain" if String(part[0]).begins_with("box:") else "%d%s" % [skin.get_instance_id(), ink]
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
				skins[key] = skin.duplicate()
				if ink != "" and skins[key] is BaseMaterial3D:
					(skins[key] as BaseMaterial3D).albedo_color *= Color(ink)
			tools[key].append_from(mesh, index, place)
	var made := ArrayMesh.new()
	for key: String in tools:
		tools[key].index()
		tools[key].commit(made)
		made.surface_set_material(made.get_surface_count() - 1, skins[key])
	_save(made, "maze_" + thing)
