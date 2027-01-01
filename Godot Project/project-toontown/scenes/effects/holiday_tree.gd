extends Node3D

## The big holiday tree and its gifts. The original kept it in Toontown Central's winter
## storage but never placed it, so the spot is ours: the open lawn by the pond.

const _TREE := preload("res://assets/holidays/winter/prop_christmas_tree.glb")
const _SPOT := Vector3(-22.0, 0.0, 42.0)
## A toon this close when the tree appears is let out before it turns solid.
const _CLEAR := 11.0
## Only the trunk is solid under the branches, so a toon can walk between the gifts.
const _TRUNK := 1.0
## The gifts are a little smaller to bump into than they look, so nobody catches on a corner.
const _GIFT := 0.85

var _solid: StaticBody3D


static func place(host: Node3D) -> void:
	if not host.scene_file_path.ends_with("toontown_central.tscn"):
		return
	var tree: Node3D = (load("res://scenes/effects/holiday_tree.gd") as GDScript).new()
	# The decorations are taken down by this name.
	tree.name = "HolidayProp"
	tree.position = _SPOT
	host.add_child(tree)


func _ready() -> void:
	var model := _TREE.instantiate() as Node3D
	# The model is Z-up, like everything from the original.
	model.rotation.x = -PI * 0.5
	add_child(model)
	_make_solid(model)
	_harden()


func _process(_delta: float) -> void:
	_harden()


func _make_solid(model: Node3D) -> void:
	_solid = StaticBody3D.new()
	_solid.name = "Solid"
	_solid.collision_layer = 0
	_solid.collision_mask = 0
	add_child(_solid)
	var trunk := CylinderShape3D.new()
	trunk.radius = _TRUNK
	trunk.height = 18.0
	_add_shape(trunk, Transform3D(Basis.IDENTITY, Vector3(0.0, 9.0, 0.0)))
	var gifts := model.find_child("gifts", true, false)
	if gifts == null:
		return
	for part in gifts.find_children("*", "MeshInstance3D", true, false):
		var gift := part as MeshInstance3D
		if gift.mesh != null:
			var middle := gift.mesh.get_aabb().get_center()
			var smaller := Transform3D(Basis.from_scale(Vector3(_GIFT, _GIFT, 1.0)), Vector3(middle.x, middle.y, 0.0) * (1.0 - _GIFT))
			var hull := PackedVector3Array()
			for point in gift.mesh.get_faces():
				hull.append(smaller * point)
			var shape := ConvexPolygonShape3D.new()
			shape.points = hull
			_add_shape(shape, global_transform.affine_inverse() * gift.global_transform)


func _add_shape(shape: Shape3D, at: Transform3D) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = at
	_solid.add_child(holder)


## The holiday can begin while a toon is standing on this very spot.
func _harden() -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	var body: Node3D = toon.get("_body") as Node3D if toon != null else null
	if body != null:
		var away := body.global_position - global_position
		if Vector2(away.x, away.z).length() < _CLEAR:
			return
	_solid.collision_layer = 1
	set_process(false)
