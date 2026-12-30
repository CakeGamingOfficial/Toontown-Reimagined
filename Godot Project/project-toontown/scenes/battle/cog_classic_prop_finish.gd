extends RefCounted
## On-demand material override for original Cog attack instances only.
const _STOCK := preload("res://scenes/battle/gag_paint.gdshader")
const _LOOK := preload("res://scenes/battle/cog_classic_prop.gdshader")
const _GRAIN := preload("res://assets/battle/gags/cog_classic_coating_grain.png")
const _PARAMETERS := [&"tint", &"picture", &"use_picture", &"bend_points", &"bend_normals", &"bends", &"bend_frame"]
const _CLOTH := ["clip-on-tie", "half-windsor", "power-tie", "sandbag", "baseball"]
const _PAPER := ["1dollar", "bounced-check", "pink-slip", "newspaper", "shredder-paper", "pad"]
const _PROPS := ["1dollar", "baseball", "bird", "bounced-check", "calculator", "can", "cheese", "cigar", "clip-on-tie", "dagger", "evil-eye", "golf-ball", "golf-club", "half-windsor", "lawbook", "newspaper", "pad", "pen", "pencil", "phone", "pink-slip", "power-tie", "receiver", "redtape", "rollodex", "rubber-stamp", "sandbag", "sharpener", "shredder", "shredder-paper", "smile", "tape-band", "teeth", "test-tube", "watercooler"]

static func apply(prop: Node3D, prop_name: String) -> void:
	if not _PROPS.has(prop_name) or not bool(prop.get_meta("repainted", false)):
		return
	var profile := 1.0 if _CLOTH.has(prop_name) else (2.0 if _PAPER.has(prop_name) else 0.0)
	for found in prop.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := found as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var bounds := mesh_node.mesh.get_aabb()
		if mesh_node.material_override != null:
			var look := _replace(mesh_node.material_override, bounds, profile)
			if look != null:
				mesh_node.material_override = look
			continue
		for surface in range(mesh_node.mesh.get_surface_count()):
			var look := _replace(mesh_node.get_surface_override_material(surface), bounds, profile)
			if look != null:
				mesh_node.set_surface_override_material(surface, look)

static func _replace(source: Material, bounds: AABB, profile: float) -> ShaderMaterial:
	var prior := source as ShaderMaterial
	if prior == null or prior.shader != _STOCK:
		return null
	var fresh := ShaderMaterial.new()
	fresh.shader = _LOOK
	fresh.render_priority = prior.render_priority
	fresh.next_pass = prior.next_pass
	for key in _PARAMETERS:
		var value: Variant = prior.get_shader_parameter(key)
		if value != null:
			fresh.set_shader_parameter(key, value)
	fresh.set_shader_parameter("coating_grain", _GRAIN)
	fresh.set_shader_parameter("surface_profile", profile)
	fresh.set_shader_parameter("mesh_min", bounds.position)
	var s := bounds.size
	fresh.set_shader_parameter("mesh_inv_size", Vector3(1.0 / maxf(s.x, 0.0001), 1.0 / maxf(s.y, 0.0001), 1.0 / maxf(s.z, 0.0001)))
	return fresh
