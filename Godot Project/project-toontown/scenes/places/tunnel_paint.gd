extends RefCounted

## The classic tunnel is two models: a short entry ring, then the long shaft.
## The ring is tinted by its material and the shaft by its vertex colors. The
## importer decodes vertex colors once more than the material, so any tinted
## tunnel turns a different color one step inside.
##
## Both pieces take the ring's tint here. The shaft's vertices keep only their
## shade, which is the fade into the dark. This has to run before a street is
## batched, because the batch bakes the tint into the mesh.


static func match_shafts(node: Node) -> void:
	var rings: Dictionary[String, Color] = {}
	for child: Node in node.get_children():
		var ring := child as MeshInstance3D
		if ring != null and _is_ring(ring):
			rings[_part(ring)] = (ring.get_active_material(0) as StandardMaterial3D).albedo_color
	for child: Node in node.get_children():
		var shaft := child as MeshInstance3D
		if shaft != null and String(shaft.name).begins_with("s_tunnel_") and rings.has(_part(shaft)):
			_paint(shaft, rings[_part(shaft)])
		match_shafts(child)


static func _part(node: Node) -> String:
	return "ceiling" if String(node.name).contains("ceiling") else "walls"


## The Cog HQ tunnels shade their ring with vertex colors too, so those two
## pieces already agree.
static func _is_ring(piece: MeshInstance3D) -> bool:
	var piece_name := String(piece.name)
	if not piece_name.begins_with("tunnel_walls") and not piece_name.begins_with("tunnel_ceiling"):
		return false
	var mesh := piece.mesh as ArrayMesh
	if mesh == null or mesh.get_surface_count() == 0:
		return false
	if mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
		return false
	return piece.get_active_material(0) is StandardMaterial3D


static func _paint(shaft: MeshInstance3D, tint: Color) -> void:
	var mesh := shaft.mesh as ArrayMesh
	if mesh == null:
		return
	var painted := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var material: Material = shaft.get_active_material(surface)
		# The untextured black quad is the end wall. It has no vertex colors.
		if arrays[Mesh.ARRAY_COLOR] is PackedColorArray and material is StandardMaterial3D:
			var standard := material.duplicate() as StandardMaterial3D
			arrays[Mesh.ARRAY_COLOR] = _shades(arrays[Mesh.ARRAY_COLOR], standard.vertex_color_is_srgb)
			standard.albedo_color = tint
			standard.vertex_color_use_as_albedo = true
			standard.vertex_color_is_srgb = false
			material = standard
		painted.add_surface_from_arrays(mesh.surface_get_primitive_type(surface), arrays)
		painted.surface_set_material(surface, material)
	for surface: int in shaft.get_surface_override_material_count():
		shaft.set_surface_override_material(surface, null)
	shaft.mesh = painted


static func _shades(colors: PackedColorArray, decode: bool) -> PackedColorArray:
	var brightest := 0.0
	for color: Color in colors:
		brightest = maxf(brightest, color.get_luminance())
	var shades := PackedColorArray()
	for color: Color in colors:
		var shade := color.get_luminance() / brightest if brightest > 0.0 else 0.0
		var gray := Color(shade, shade, shade, color.a)
		shades.append(gray.srgb_to_linear() if decode else gray)
	return shades
