extends Node3D

## The front of Protobot HQ at the end of Pitchfork Place, where the other gates on
## Funny Farm streets are barns. It is seated the same way as barn_gate() in
## farm_yard.gd: local +Y points out of the doorway, local +Z is up, and
## tunnel_origin is on the floor of the doorway, so the tunnel trip is the same.
## The model comes from Claude outputs/protobots/tools/proto_gate.py.txt.

const _MODEL := preload("res://assets/cog_hq/protobot/proto_gate.glb")
const _INK := Color(1.0, 0.7, 0.28)
const _BOARD := Vector2(26.0, 5.0)
## Half the doorway, how far in the back wall is, and how high the ceiling is.
const _HOLE := 8.0
const _DEEP := 26.4
const _CEILING := 13.9
## Tall enough to stand above the merry-go-round, so it shows from farther off.
const _SEEN_FROM := 520.0

var _age: float = 0.0
var _gears: Array[Node3D] = []
var _lamp: Node3D
var _crane: Node3D


func build() -> void:
	var origin: Node3D = Node3D.new()
	origin.name = "tunnel_origin"
	add_child(origin)
	var model: Node3D = _MODEL.instantiate() as Node3D
	model.name = "ProtobotFront"
	model.set_meta("no_solid", true)
	# The model's up (Y) becomes Z and its front (+Z) becomes +Y.
	model.basis = Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0))
	add_child(model)
	_paint(model)
	for index: int in [1, 2]:
		_gears.append(model.find_child("GateGear%d" % index, true, false) as Node3D)
	_lamp = model.find_child("GateLamp", true, false) as Node3D
	_crane = model.find_child("GateCrane", true, false) as Node3D
	_letter("PROTOBOT HQ")
	# Plain boxes, the way the barns do it: both sides, over the door, the back
	# of the way in, the floor, and the two wings.
	var side: float = 19.0 - _HOLE
	for way: float in [-1.0, 1.0]:
		_solid(Vector3(side, 30.0, 70.0), Vector3(way * (_HOLE + side * 0.5), -15.0, 35.0))
		_solid(Vector3(20.0, 30.0, 38.0), Vector3(way * 28.0, -23.0, 19.0))
	_solid(Vector3(_HOLE * 2.0, 30.0, 56.0), Vector3(0.0, -15.0, _CEILING + 28.0))
	_solid(Vector3(_HOLE * 2.0, 1.6, _CEILING), Vector3(0.0, -_DEEP + 0.8, _CEILING * 0.5))
	_solid(Vector3(38.0, 30.0, 1.0), Vector3(0.0, -15.0, -0.45))
	for found: Node in find_children("*", "GeometryInstance3D", true, false):
		(found as GeometryInstance3D).visibility_range_end = _SEEN_FROM


func _process(delta: float) -> void:
	_age += delta
	for index: int in _gears.size():
		if _gears[index] != null:
			_gears[index].rotation = Vector3(0.0, _age * (0.4 if index == 0 else -0.48), 0.0)
	if _lamp != null:
		_lamp.visible = fposmod(_age, 1.6) < 1.0
	if _crane != null:
		_crane.rotation = Vector3(0.0, 0.0, sin(_age * 0.15) * 0.35)


## The light is painted into the model, the same as the rest of Protobot HQ.
func _paint(model: Node3D) -> void:
	for found: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = found as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for index: int in part.mesh.get_surface_count():
			var paint: BaseMaterial3D = part.mesh.surface_get_material(index) as BaseMaterial3D
			if paint == null:
				continue
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
			paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func _letter(words: String) -> void:
	var label: Label3D = Label3D.new()
	label.name = "GateName"
	label.text = words
	label.font = ToonGui.suit_font()
	label.font_size = 110
	label.modulate = _INK
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var size: Vector2 = label.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(_BOARD.x / maxf(size.x, 1.0), _BOARD.y / maxf(label.font.get_ascent(label.font_size), 1.0))
	# Reads from outside the doorway, which is local +Y.
	label.transform = Transform3D(Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0)), Vector3(0.0, 1.6, 21.4))
	add_child(label)


func _solid(size: Vector3, at: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "GateSolid"
	body.position = at
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
