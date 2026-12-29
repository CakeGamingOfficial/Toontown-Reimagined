extends RefCounted

## Toontown never had lamps. Every Toon, Cog and classic character shows the
## colors painted on it, just as bright from every side. A model fresh from its
## file listens to whatever lamp is near and gets a dark side, so this turns
## that off.


## Models share their materials, so a second copy of one is already done.
static func use(node: Node) -> void:
	if node == null:
		return
	var part := node as MeshInstance3D
	if part != null:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part.mesh != null:
			for index: int in part.mesh.get_surface_count():
				_flat(part.mesh.surface_get_material(index))
				_flat(part.get_surface_override_material(index))
		_flat(part.material_override)
	for child: Node in node.get_children():
		use(child)


static func _flat(material: Material) -> void:
	var paint := material as BaseMaterial3D
	if paint != null and paint.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
