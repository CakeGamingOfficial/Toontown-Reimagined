extends Node

## Takes the pictures for the Shticker Book's map. README.md in this folder has the steps.

const _PLACES := preload("res://scenes/shticker/map_places.gd")
const _TILT := 42.0
## One picture is this many model units wide and tall, its island a little below the middle.
const _SPAN := 2.5
const _LIFT := 0.36


## Pictures of the models in one folder, on nothing, into another. Each is taken three
## ways and then inked.
func shoot(models: String, out: String, names: PackedStringArray, side: int = 1024) -> void:
	var paints: Array[Dictionary] = []
	var views: Array[SubViewport] = []
	var stands: Array[Node3D] = []
	for kind: int in 3:
		var view := SubViewport.new()
		view.size = Vector2i(side, side)
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_4X if kind == 0 else Viewport.MSAA_DISABLED
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(view)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = _SPAN
		camera.near = 0.1
		camera.far = 40.0
		view.add_child(camera)
		camera.rotation_degrees = Vector3(-_TILT, 0.0, 0.0)
		camera.position = camera.basis * Vector3(0.0, _LIFT, 10.0)
		camera.current = true
		var stand := Node3D.new()
		view.add_child(stand)
		views.append(view)
		stands.append(stand)
		var kinds: Dictionary[String, ShaderMaterial] = {}
		for glow: String in ["", "glow", "flat"]:
			var paint := ShaderMaterial.new()
			paint.shader = load("res://tools/worldmap/toon.gdshader") as Shader
			paint.set_shader_parameter("pass_kind", kind)
			paint.set_shader_parameter("glow", 1.0 if glow == "glow" else 0.75 if glow == "flat" else 0.0)
			kinds[glow] = paint
		paints.append(kinds)
	var desk := SubViewport.new()
	desk.size = Vector2i(side, side)
	desk.transparent_bg = true
	desk.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(desk)
	var sheet := ColorRect.new()
	sheet.size = Vector2(desk.size)
	var ink := ShaderMaterial.new()
	ink.shader = load("res://tools/worldmap/ink.gdshader") as Shader
	ink.set_shader_parameter("lit", views[0].get_texture())
	ink.set_shader_parameter("plain", views[1].get_texture())
	ink.set_shader_parameter("facing", views[2].get_texture())
	ink.set_shader_parameter("side", float(side))
	sheet.material = ink
	desk.add_child(sheet)
	for title: String in names:
		var file := GLTFDocument.new()
		var state := GLTFState.new()
		if file.append_from_file(models.path_join(title + ".glb"), state) != OK:
			push_warning("No model for " + title)
			continue
		# Small scenery is shrunk a lot, so its lines start out thicker.
		ink.set_shader_parameter("line", 6.5 if _PLACES.is_place(title) else 13.0)
		for kind: int in 3:
			var model := file.generate_scene(state) as Node3D
			model.rotation_degrees.x = -90.0
			for node: Node in model.find_children("*", "MeshInstance3D", true, false):
				var part := node as MeshInstance3D
				for surface: int in part.mesh.get_surface_count():
					var bare := part.mesh.surface_get_material(surface)
					var made := String(bare.resource_name) if bare != null else ""
					part.set_surface_override_material(surface, paints[kind].get(made, paints[kind][""]) as ShaderMaterial)
			stands[kind].add_child(model)
		for _frame: int in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		desk.get_texture().get_image().save_png(out.path_join(title + ".png"))
		for stand: Node3D in stands:
			stand.get_child(0).free()
	desk.free()
	for view: SubViewport in views:
		view.free()


## The sea and the land, at twice the sheet's size.
func shoot_land(out: String) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(_PLACES.SHEET * 2.0)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var sheet := ColorRect.new()
	sheet.size = Vector2(view.size)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://tools/worldmap/land.gdshader") as Shader
	var areas := PackedVector4Array()
	var grounds := PackedVector4Array()
	for row: Dictionary in _PLACES.AREAS:
		var at: Vector2 = row["at"]
		var ground: Color = row["ground"]
		areas.append(Vector4(at.x, at.y, float(row["size"]) * 0.61, 1.0 if String(row["scenery"]) == "rubble" else 0.0))
		grounds.append(Vector4(ground.r, ground.g, ground.b, 1.0))
	var waters := PackedVector4Array()
	var depths := PackedFloat32Array()
	for water: Array in _PLACES.WATERS:
		waters.append(Vector4(water[0], water[1], water[2], water[3]))
		depths.append(water[4])
	paint.set_shader_parameter("area_count", areas.size())
	paint.set_shader_parameter("water_count", waters.size())
	areas.resize(32)
	grounds.resize(32)
	waters.resize(32)
	depths.resize(32)
	paint.set_shader_parameter("areas", areas)
	paint.set_shader_parameter("grounds", grounds)
	paint.set_shader_parameter("waters", waters)
	paint.set_shader_parameter("depths", depths)
	paint.set_shader_parameter("sheet", _PLACES.SHEET)
	sheet.material = paint
	view.add_child(sheet)
	for _frame: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(out.path_join("_land.png"))
	view.free()
	var note := FileAccess.open(out.path_join("_map.json"), FileAccess.WRITE)
	note.store_string(JSON.stringify(_note()))


## The list, written out for paint.py.
func _note() -> Dictionary:
	var areas: Array[Dictionary] = []
	for row: Dictionary in _PLACES.AREAS:
		var at: Vector2 = row["at"]
		areas.append({"zone": row["zone"], "picture": row["picture"], "at": [at.x, at.y], "size": row["size"], "road": (row["road"] as Color).to_html(false), "scenery": row["scenery"]})
	var roads: Array[Dictionary] = []
	for road: Dictionary in _PLACES.ROADS:
		var line: Array[Array] = []
		for point: Vector2 in road["path"]:
			line.append([point.x, point.y])
		roads.append({"line": line, "from": road["from"], "to": road["to"], "streets": road["streets"], "gate": [_PLACES.gate(road).x, _PLACES.gate(road).y]})
	return {"areas": areas, "roads": roads, "waters": _PLACES.WATERS}
