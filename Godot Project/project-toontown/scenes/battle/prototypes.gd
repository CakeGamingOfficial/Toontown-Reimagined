extends RefCounted

## The Chief Research Director's Prototypes: one-use battle items. A Toon can hold
## 100 of each. In a battle a choice with track TRACK is one of these, and its level says
## which. The two rays do nothing to a boss or a supervisor.

const TRACK := -7
const SHRINK := 0
const FREEZE := 1
const OVERCLOCK := 2
const COUNT := 3
const SHRUNK := 0.6
const FROZEN_TURNS := 2
const BOOST := 1.25
const SECONDS := 4.6
const NAMES: PackedStringArray = ["Shrink Ray", "Freeze Ray", "Overclock"]
const WHAT: PackedStringArray = [
	"One Cog does half damage for the rest of the fight.",
	"One Cog misses its next two turns.",
	"Everyone's gags do 25% more this round.",
]
const INKS: Array[Color] = [Color(0.86, 0.36, 1.0), Color(0.45, 0.88, 1.0), Color(1.0, 0.68, 0.16)]
## How far up each ring of the ice is, and how wide.
const _BODY: PackedVector2Array = [Vector2(0.0, 1.16), Vector2(0.14, 1.06), Vector2(0.42, 0.98), Vector2(0.72, 1.0), Vector2(0.92, 0.94)]
const _CAP: PackedVector2Array = [Vector2(0.91, 0.9), Vector2(0.93, 1.1), Vector2(0.99, 0.98), Vector2(1.05, 0.55)]
const _ICE := preload("res://scenes/battle/ice.gdshader")
const _ICON := "res://assets/gui/battle/prototype_%d.png"
const _MODEL := "res://assets/cog_hq/prototypes/%s.glb"
const _MODELS: PackedStringArray = ["shrink", "freeze", "overclock"]
## Where a hand holds each ray. The Overclock stands on the palm.
const GRIPS: PackedVector3Array = [Vector3(0, -0.38, 0.42), Vector3(0, -0.4, -0.1)]


static func icon(which: int) -> Texture2D:
	var path := _ICON % which
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func needs_cog(which: int) -> bool:
	return which == SHRINK or which == FREEZE


## Whether a ray would do anything to this Cog.
static func works_on(which: int, cog: Dictionary) -> bool:
	if int(cog.get("hp", 0)) <= 0 or bool(cog.get("boss", false)):
		return false
	if which == SHRINK:
		return not bool(cog.get("shrunk", false))
	return int(cog.get("frozen", 0)) <= 0


static func can_use(which: int, cogs: Array) -> bool:
	if not needs_cog(which):
		return true
	return cogs.any(func(cog: Variant) -> bool: return cog is Dictionary and works_on(which, cog))


# How it looks


## The gadget, about a unit and a half long. A ray points along -Z and the Overclock's dial
## faces +Z. The shading is painted into the picture, so no light is needed.
static func prop(which: int) -> Node3D:
	var made := (load(_MODEL % _MODELS[which]) as PackedScene).instantiate() as Node3D
	made.name = "Prototype"
	for part: Node in made.find_children("*", "MeshInstance3D", true, false):
		var shape := part as MeshInstance3D
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index: int in shape.get_surface_override_material_count():
			var skin := shape.get_active_material(index).duplicate() as BaseMaterial3D
			skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			shape.set_surface_override_material(index, skin)
	return made


static func tip(ray: Node3D) -> Vector3:
	return ray.global_transform * Vector3(0, 0, -0.95)


## Ice round a Cog: a rough cut crystal, spikes at its feet, and a frosty cap
## with icicles hanging off it. Its size is the Cog's own, before any shrinking. It grows up from
## the floor and breaks when the freeze is over.
static func ice(cog: Node3D, on: bool, tall: float = 6.0) -> void:
	var block := cog.get_node_or_null("IceBlock") as Node3D
	if not on:
		if block != null:
			shatter(cog, block, tall)
		return
	if block != null:
		return
	block = shell(tall)
	block.name = "IceBlock"
	cog.add_child(block)
	block.scale = Vector3(1.0, 0.05, 1.0)
	var grow := block.create_tween()
	grow.tween_property(block, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func shell(tall: float) -> Node3D:
	var block := Node3D.new()
	# The same shape on every player's screen.
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	var wide := clampf(tall / 6.0, 1.0, 1.4)
	var top := tall + 1.1
	_ice_part(block, _crystal(dice, _BODY, top, wide), 0.3)
	_ice_part(block, _crystal(dice, _CAP, top, wide), 0.75)
	for index: int in 9:
		var the_round := TAU * (float(index) + dice.randf_range(-0.3, 0.3)) / 9.0
		var spike := _ice_part(block, _spike(dice, dice.randf_range(0.32, 0.55), dice.randf_range(1.1, 2.4)), 0.5)
		spike.position = Vector3(cos(the_round) * 2.0 * wide, -0.1, sin(the_round) * 1.7 * wide)
		spike.rotation = Vector3(sin(the_round) * 0.5, dice.randf() * TAU, -cos(the_round) * 0.5)
	for index: int in 11:
		var the_round := TAU * (float(index) + dice.randf_range(-0.3, 0.3)) / 11.0
		var icicle := _ice_part(block, _spike(dice, dice.randf_range(0.15, 0.26), dice.randf_range(0.6, 1.6)), 0.7)
		icicle.position = Vector3(cos(the_round) * 1.86 * wide, top * 0.94, sin(the_round) * 1.58 * wide)
		icicle.rotation.x = PI
	return block


static func shatter(cog: Node3D, block: Node3D, tall: float) -> void:
	block.name = "Broken"
	block.queue_free()
	# A room can clear out anything beside its Cogs that is not one of them.
	var room := cog.get_tree().current_scene if cog.is_inside_tree() else null
	if room == null:
		return
	var chips := sparks(Color(0.86, 0.97, 1.0), 60, 9.0)
	var chip := PrismMesh.new()
	chip.size = Vector3(0.42, 0.6, 0.2)
	chip.material = _skin(Color(0.78, 0.94, 1.0))
	chips.mesh = chip
	chips.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	chips.emission_box_extents = Vector3(1.5, tall * 0.45, 1.3) * cog.global_basis.get_scale().x
	chips.particle_flag_rotate_y = true
	chips.scale_amount_min = 1.0
	chips.scale_amount_max = 2.4
	chips.angle_max = 360.0
	chips.angular_velocity_max = 400.0
	chips.gravity = Vector3(0, -16, 0)
	room.add_child(chips)
	chips.global_position = cog.global_position + Vector3(0, tall * 0.5, 0) * cog.global_basis.get_scale().y
	chips.emitting = true
	chips.finished.connect(chips.queue_free)
	var noise := ToonAudio.effect_player()
	noise.stream = load("res://assets/audio/battle/AA_sound_Opera_Singer_Cog_Glass.ogg") as AudioStream
	room.add_child(noise)
	noise.finished.connect(noise.queue_free)
	noise.play()


static func _ice_part(block: Node3D, mesh: ArrayMesh, clear_part: float) -> MeshInstance3D:
	var skin := ShaderMaterial.new()
	skin.shader = _ICE
	skin.set_shader_parameter("clear_part", clear_part)
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = skin
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.add_child(made)
	return made


static func _crystal(dice: RandomNumberGenerator, steps: PackedVector2Array, tall: float, broad: float) -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	for step: Vector2 in steps:
		var ring := PackedVector3Array()
		for side: int in 9:
			var the_round := TAU * (float(side) + dice.randf_range(-0.16, 0.16)) / 9.0
			var wide := step.y * dice.randf_range(0.93, 1.09)
			var up := step.x * tall
			if step.x > 0.0 and step.x < 0.9:
				up += dice.randf_range(-0.28, 0.28)
			ring.append(Vector3(cos(the_round) * 1.95 * wide * broad, up, sin(the_round) * 1.65 * wide * broad))
		rings.append(ring)
	return _cut(dice, rings, Vector3(0.2, tall * 1.1, 0.1))


static func _spike(dice: RandomNumberGenerator, wide: float, tall: float) -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	for step: Vector2 in [Vector2(0.0, 1.0), Vector2(0.55, 0.72)]:
		var ring := PackedVector3Array()
		for side: int in 5:
			var the_round := TAU * float(side) / 5.0
			ring.append(Vector3(cos(the_round) * wide * step.y, step.x * tall, sin(the_round) * wide * step.y))
		rings.append(ring)
	return _cut(dice, rings, Vector3(dice.randf_range(-0.1, 0.1) * wide, tall, 0))


## Joins the rings with flat sides, each a slightly different shade, up to a point.
static func _cut(dice: RandomNumberGenerator, rings: Array[PackedVector3Array], point: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var sides := rings[0].size()
	for level: int in rings.size():
		for side: int in sides:
			var next := (side + 1) % sides
			var low_a := rings[level][side]
			var low_b := rings[level][next]
			if level == rings.size() - 1:
				_face(tool, dice, [low_a, low_b, point], point.y)
				continue
			var high_a := rings[level + 1][side]
			var high_b := rings[level + 1][next]
			_face(tool, dice, [low_a, low_b, high_a], point.y)
			_face(tool, dice, [low_b, high_b, high_a], point.y)
	tool.generate_normals()
	return tool.commit()


static func _face(tool: SurfaceTool, dice: RandomNumberGenerator, corners: Array[Vector3], tall: float) -> void:
	var shade := dice.randf_range(0.72, 1.12)
	for corner: Vector3 in corners:
		var up := corner.y / tall
		var frost := maxf(1.0 - up * 5.0, (up - 0.82) * 4.5)
		tool.set_color(Color(shade, shade, shade, clampf(frost, 0.0, 1.0)))
		tool.add_vertex(corner)


static func beam(ink: Color) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = "PrototypeBeam"
	var shape := CylinderMesh.new()
	shape.top_radius = 0.5
	shape.bottom_radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 14
	var skin := _skin(Color(ink, 0.8))
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	shape.material = skin
	made.mesh = shape
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


static func stretch(made: Node3D, from: Vector3, to: Vector3, wide: float) -> void:
	var way := to - from
	if way.length() < 0.05:
		return
	var side := way.normalized().cross(Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
	made.global_transform = Transform3D(Basis(side * wide, way, side.cross(way.normalized()) * wide), (from + to) * 0.5)


static func sparks(ink: Color, amount: int, speed: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.one_shot = true
	made.emitting = false
	made.amount = amount
	made.lifetime = 0.9
	made.explosiveness = 0.85
	made.direction = Vector3.UP
	made.spread = 100.0
	made.initial_velocity_min = speed * 0.4
	made.initial_velocity_max = speed
	made.gravity = Vector3(0, -7, 0)
	made.scale_amount_min = 0.4
	var shape := SphereMesh.new()
	shape.radius = 0.13
	shape.height = 0.26
	shape.radial_segments = 8
	shape.rings = 4
	shape.material = _skin(ink)
	made.mesh = shape
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	made.scale_amount_curve = fade
	return made


static func _skin(ink: Color) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = ink
	return skin
