extends RefCounted
## Controls the indicator baked into the standard Cog Building v3 GLBs.
## Pass the imported GLB root or a wrapper containing one building.
## This helper does not mount a nameplate.

static func set_floor_count(building_glb: Node3D, floor_count: int) -> void:
	var indicator := building_glb.find_child("ElevatorFloorLights", true, false) as Node3D
	if indicator == null:
		push_warning("No baked elevator floor indicator was found.")
		return
	var lens_template := indicator.get_node_or_null("FloorLens1") as MeshInstance3D
	var bezel_template := indicator.get_node_or_null("FloorBezel1") as MeshInstance3D
	if lens_template == null or bezel_template == null:
		return
	var old_extras := indicator.get_node_or_null("ExtraFloorSockets")
	if old_extras != null:
		indicator.remove_child(old_extras)
		old_extras.queue_free()

	var amber := _material(Color("ffc15c"), true)
	var dark := _material(Color("6b573b"))
	var sockets := maxi(5, floor_count)
	var pitch := 0.159 if sockets == 5 else minf(0.159, 0.780 / float(sockets))
	var diameter_scale := pitch / 0.159
	var extras: Node3D
	if sockets > 5:
		extras = Node3D.new()
		extras.name = "ExtraFloorSockets"
		indicator.add_child(extras)
	for i in range(sockets):
		var lens: MeshInstance3D
		var bezel: MeshInstance3D
		if i < 5:
			lens = indicator.get_node_or_null(NodePath("FloorLens%d" % (i + 1))) as MeshInstance3D
			bezel = indicator.get_node_or_null(NodePath("FloorBezel%d" % (i + 1))) as MeshInstance3D
		else:
			lens = _copy_socket(lens_template, extras)
			bezel = _copy_socket(bezel_template, extras)
		var x := (float(i) - float(sockets - 1) * 0.5) * pitch
		if lens != null:
			lens.position.x = x
			lens.scale = Vector3(diameter_scale, diameter_scale, 1.0)
			lens.material_override = amber if i < floor_count else dark
		if bezel != null:
			bezel.position.x = x
			bezel.scale = Vector3(diameter_scale, diameter_scale, 1.0)

static func _copy_socket(template: MeshInstance3D, parent: Node3D) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = template.mesh
	instance.position.z = template.position.z
	parent.add_child(instance)
	return instance

static func _material(color: Color, lit: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.68
	material.emission_enabled = lit
	if lit:
		material.emission = color
		material.emission_energy_multiplier = 1.0
	return material
