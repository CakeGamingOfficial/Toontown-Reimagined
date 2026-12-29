extends RefCounted

## The Estate's pond has no fisherman, so this bucket is where the catch is sold. Walking
## up to it opens the same panel a fisherman does. playground_toon.gd looks for its name.
## tools/build_acorn_pond.py makes the model.

const NAME := "FishBucket"
const _MODEL := preload("res://assets/neighborhoods/toon_estate/fish_bucket.glb")
## On the grass behind the piers and the rack of rods, with its front away from the pond
## and room to walk between.
const _AT := Vector3(67.0, 0.0, 131.0)
const _TURN := 90.0


static func place(host: Node3D) -> void:
	if host == null or host.has_node(NAME):
		return
	var body := StaticBody3D.new()
	body.name = NAME
	body.collision_layer = 1
	body.collision_mask = 0
	host.add_child(body)
	body.position = _AT
	body.rotation_degrees.y = _TURN
	body.add_child(_MODEL.instantiate())
	var the_round := CylinderShape3D.new()
	the_round.radius = 1.1
	the_round.height = 2.4
	_solid(body, the_round, Vector3(0.0, 1.2, 0.0))
	var board := BoxShape3D.new()
	board.size = Vector3(4.0, 4.6, 0.5)
	_solid(body, board, Vector3(0.0, 2.3, -1.35))
	# The board is written on both sides, so it can be read from the pond too.
	_write(body, Vector3(0.0, 3.36, -1.18), 0.0)
	_write(body, Vector3(0.0, 3.36, -1.44), 180.0)


static func _solid(body: StaticBody3D, shape: Shape3D, at: Vector3) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)


static func _write(body: Node3D, at: Vector3, turn: float) -> void:
	var label := Label3D.new()
	label.text = "Sell Fish"
	label.font = ToonGui.sign_font()
	label.font_size = 96
	label.pixel_size = 0.0053
	label.outline_size = 0
	label.modulate = Color(0.36, 0.18, 0.08)
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(label)
	label.position = at
	label.rotation_degrees.y = turn
