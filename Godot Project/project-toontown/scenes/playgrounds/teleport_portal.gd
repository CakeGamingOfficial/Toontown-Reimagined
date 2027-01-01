extends Node3D

## The portable hole from phase_3.5 portal-mod. Its channel is one joint,
## scale_portal, played at 24 fps. Matrices stay in Panda's Z-up space because
## the toon root already turns that space upright.

const _MODEL := "res://assets/props/portal.glb"
const _CLIP := "res://assets/props/portal_hole.json"
const _RIM := preload("res://scenes/playgrounds/teleport_rim.gdshader")
## Seconds into the clip: the hole is open on the floor, and the Toon is through it.
const _DOWN := 1.8
const _GONE := 3.12
## The pictures of the holes Clarabelle sells, made by tools/teleports/holes.py. The hole in them is 100
## across the middle and the picture reaches 170.
const _ART := "res://assets/toons/accessories/holes/"
const _REACH := 1.7
const _BITS := 9
const _MODEL_OF := preload("res://scenes/catalog/item_model.gd")
## The dust each one kicks up. White is the usual.
const _DUST := {
	"flowers": Color(0.72, 0.9, 0.5), "lily": Color(0.6, 0.88, 1.0), "donut": Color(1.0, 0.76, 0.87), "space": Color(0.68, 0.55, 1.0),
	"candy": Color(1.0, 0.72, 0.84), "lava": Color(0.5, 0.42, 0.48), "sea": Color(0.97, 0.88, 0.66), "record": Color(0.8, 0.6, 1.0),
	"pumpkin": Color(1.0, 0.7, 0.36), "gears": Color(0.78, 0.8, 0.86), "burrow": Color(0.72, 0.53, 0.36), "mouth": Color(1.0, 0.65, 0.72),
	"treasure": Color(1.0, 0.86, 0.42), "storm": Color(0.62, 0.64, 0.8), "party": Color(1.0, 0.8, 0.9), "roulette": Color(1.0, 0.85, 0.5), "drain": Color(0.7, 0.92, 1.0),
}
## What flies out of these is white in the picture, and comes in candy colors.
const _PAINTED: PackedStringArray = ["donut", "paint", "party"]
const _CANDY: Array[Color] = [Color(1.0, 0.86, 0.2), Color(1.0, 0.45, 0.72), Color(0.35, 0.8, 1.0), Color(0.55, 0.92, 0.4), Color(0.8, 0.6, 1.0)]

var _joint: Node3D
var _frames: Array[Transform3D] = []
var _rim: MeshInstance3D
var _center := Vector3.ZERO
var _radius := 1.0
var _full := 1.0
var _last := -1.0
var _opened := -10000
var _coming := false
## Which of Clarabelle's holes this is. Nothing for the one every Toon has.
var _look := ""
var _bits: Array[MeshInstance3D] = []


## The teleport this Toon has on, from the accessory list. Empty for the usual one.
static func worn_by(actor: Node) -> Dictionary:
	if actor == null or not is_instance_valid(actor):
		return {}
	var worn: Variant = actor.get_meta("accessories", {})
	if not (worn is Dictionary) or not (worn as Dictionary).has("teleport"):
		return {}
	var row := _MODEL_OF.record({"id": int((worn as Dictionary)["teleport"])})
	return row if String(row.get("slot", "")) == "teleport" else {}


## How the Toon's body stretches as they dive in, by seconds into the teleport clip.
static func dive_shape(seconds: float) -> Vector3:
	var crouch := smoothstep(2.3, 2.5, seconds) * (1.0 - smoothstep(2.5, 2.62, seconds))
	var stretch := smoothstep(2.6, 2.75, seconds)
	return _shape(1.0 - 0.1 * crouch + 0.26 * stretch)


## The same for popping out, by seconds since the Toon showed up.
static func pop_shape(seconds: float) -> Vector3:
	return _shape(1.0 + 0.28 * exp(-4.5 * seconds) * cos(seconds * 7.0))


static func _shape(tall: float) -> Vector3:
	var wide := 1.0 / sqrt(maxf(tall, 0.1))
	return Vector3(wide, wide, tall)


## `row` is a teleport from the accessory list. One with an act of its own has no hole.
func setup(row: Dictionary = {}) -> void:
	if not row.has("act"):
		_look = String(row.get("look", ""))
	var packed := load(_MODEL) as PackedScene
	if packed == null:
		return
	var model := packed.instantiate()
	add_child(model)
	_joint = find_child("scale_portal", true, false) as Node3D
	_open_hole(model)
	_read_clip()
	_measure(model)
	if _look == "":
		_make_rim()
	else:
		_make_floor(model)
	pose_at(0.0)
	_last = -1.0


func pose_at(seconds: float) -> void:
	if _joint == null or _frames.size() <= 1:
		return
	var time := clampf(seconds * 24.0, 0.0, float(_frames.size() - 1))
	var frame := mini(int(time), _frames.size() - 1)
	var following := mini(frame + 1, _frames.size() - 1)
	var blend := 0.0 if following == frame else time - float(frame)
	var pose := _blend(_frames[frame], _frames[following], blend)
	_note(seconds)
	var on_floor := seconds > _DOWN - 0.1
	var wide := Vector3.ONE
	if on_floor:
		# The rim jiggles like jelly after it opens.
		var age := float(Time.get_ticks_msec() - _opened) / 1000.0
		var jiggle := 0.24 * exp(-4.5 * age) * cos(age * 17.0) if age < 1.5 else 0.0
		wide = Vector3(1.0 + jiggle, 1.0 - jiggle, 1.0)
		pose = Transform3D(Basis.from_scale(wide), _center - wide * _center) * pose
	_joint.transform = pose
	if not _bits.is_empty():
		_raise_bits(on_floor, clampf(pose.basis.x.length() / _full, 0.0, 1.0))
	if _rim != null:
		var open := clampf(_blend(_frames[frame], _frames[following], blend).basis.x.length() / _full, 0.0, 1.0)
		_rim.visible = on_floor and open > 0.03
		var across := _radius * 2.0 * 1.34 * maxf(open, 0.01)
		_rim.transform = Transform3D(Basis.from_scale(Vector3(across * wide.x, across * wide.y, 1.0)), _center + Vector3(0.0, 0.0, 0.05))


## Puffs and stars go off once as the clip passes their moment. An arrival plays the end of
## the clip backwards, so the hole opens instead of shutting.
func _note(seconds: float) -> void:
	var before := _last
	_last = seconds
	if before < 0.0:
		_coming = seconds > _GONE
		return
	if before < _DOWN and seconds >= _DOWN:
		_opened = Time.get_ticks_msec()
		_puff(14)
	elif _coming and before > 3.2 and seconds <= 3.2:
		_opened = Time.get_ticks_msec()
		_puff(14)
		_stars(18)
	elif not _coming and before < _GONE and seconds >= _GONE and before > _DOWN:
		_puff(8)
		_stars(22)


func _measure(model: Node) -> void:
	pose_at(2.4)
	_last = -1.0
	var frame := mini(int(2.4 * 24.0), _frames.size() - 1)
	if frame >= 0:
		_full = maxf(_frames[frame].basis.x.length(), 0.01)
	var box := AABB()
	var found := false
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var placed := mesh.transform
		var above := mesh.get_parent()
		while above != self and above is Node3D:
			placed = (above as Node3D).transform * placed
			above = above.get_parent()
		var part := placed * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	if found:
		_center = box.get_center()
		_radius = maxf(maxf(box.size.x, box.size.y) * 0.5, 0.1)


func _make_rim() -> void:
	_rim = MeshInstance3D.new()
	_rim.name = "Rim"
	_rim.mesh = QuadMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = _RIM
	_rim.material_override = paint
	_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rim.visible = false
	add_child(_rim)


## The painted hole takes the place of the plain one, and its cutouts stand around it.
func _make_floor(model: Node) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = false
	var open := _joint.transform
	var disc := floor_picture(_look)
	_joint.add_child(disc)
	disc.transform = open.affine_inverse() * Transform3D(Basis.from_scale(Vector3(_radius, _radius, 1.0)), _center + Vector3(0.0, 0.0, 0.05))
	for index in _BITS:
		var bit := cutout(_look, index % 3)
		var turn := TAU * (float(index) + 0.5) / float(_BITS)
		bit.position = _center + Vector3(sin(turn), cos(turn), 0.0) * _radius * 1.32
		bit.visible = false
		add_child(bit)
		_bits.append(bit)


## The cutouts spring up one after another as the hole opens, and go back down with it.
func _raise_bits(on_floor: bool, open: float) -> void:
	var age := float(Time.get_ticks_msec() - _opened) / 1000.0
	for index in _bits.size():
		var own := age - 0.03 * float(index)
		var tall := (1.0 - exp(-9.0 * own) * cos(own * 15.0)) * open if own > 0.0 and on_floor else 0.0
		_bits[index].visible = tall > 0.03
		if _bits[index].visible:
			var wide := _radius * (0.85 if index % 3 == 0 else 0.7)
			_bits[index].scale = Vector3(wide * open, wide * tall, wide * open)


## The hole from above, a yard across the hole itself, flat in Panda's Z-up space.
static func floor_picture(look: String) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	disc.name = "Floor"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0 * _REACH
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_texture = load(_ART + look + ".png") as Texture2D
	# Always under the cutouts.
	paint.render_priority = -1
	quad.material = paint
	disc.mesh = quad
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return disc


## One of the four little pictures that go with a hole. It turns to the camera and stands on its bottom edge.
static func cutout(look: String, index: int) -> MeshInstance3D:
	var bit := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0.0, 0.48, 0.0)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	paint.billboard_keep_scale = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pick_bit(paint, look, index)
	quad.material = paint
	bit.mesh = quad
	bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bit


static func _pick_bit(paint: StandardMaterial3D, look: String, index: int) -> void:
	paint.albedo_texture = load(_ART + look + "_bits.png") as Texture2D
	paint.texture_repeat = false
	paint.uv1_scale = Vector3(0.25, 1.0, 1.0)
	paint.uv1_offset = Vector3(0.25 * float(index), 0.0, 0.0)


## The hole lying open with its cutouts up, for a picture of it. It has Z up.
static func model(look: String) -> Node3D:
	var shown := Node3D.new()
	shown.add_child(floor_picture(look))
	for index in _BITS:
		var bit := cutout(look, index % 3)
		var turn := TAU * (float(index) + 0.5) / float(_BITS)
		bit.position = Vector3(sin(turn), cos(turn), 0.01) * 1.32
		bit.scale = Vector3.ONE * (0.85 if index % 3 == 0 else 0.7)
		shown.add_child(bit)
	return shown


## Cartoon dust thrown out along the ground.
func _puff(count: int) -> void:
	var dust := _burst(count, 0.55)
	if dust == null:
		return
	var round_dot := GradientTexture2D.new()
	round_dot.fill = GradientTexture2D.FILL_RADIAL
	round_dot.fill_from = Vector2(0.5, 0.5)
	round_dot.fill_to = Vector2(1.0, 0.5)
	round_dot.gradient = Gradient.new()
	round_dot.gradient.offsets = PackedFloat32Array([0.0, 0.72, 0.92])
	round_dot.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var quad := QuadMesh.new()
	quad.material = _sticker(round_dot)
	dust.mesh = quad
	dust.direction = Vector3.UP
	dust.spread = 88.0
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 6.5
	dust.gravity = Vector3(0.0, 1.5, 0.0)
	dust.damping_min = 7.0
	dust.damping_max = 11.0
	dust.scale_amount_min = 0.7
	dust.scale_amount_max = 1.3
	dust.color = _DUST.get(_look, Color(1.0, 0.99, 0.94, 0.9))
	dust.emitting = true


## Candy-colored stars popping up out of the hole.
func _stars(count: int) -> void:
	var stars := _burst(count, 0.9)
	if stars == null:
		return
	if _look == "":
		var star := _star_mesh()
		star.surface_set_material(0, _sticker(null))
		stars.mesh = star
	else:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 2.2
		var paint := _sticker(null)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pick_bit(paint, _look, 3)
		quad.material = paint
		stars.mesh = quad
	stars.direction = Vector3.UP
	stars.spread = 32.0
	stars.initial_velocity_min = 7.0
	stars.initial_velocity_max = 13.0
	stars.gravity = Vector3(0.0, -19.0, 0.0)
	stars.angle_min = -180.0
	stars.angle_max = 180.0
	stars.angular_velocity_min = -320.0
	stars.angular_velocity_max = 320.0
	stars.scale_amount_min = 0.3
	stars.scale_amount_max = 0.6
	if _look != "" and not _PAINTED.has(_look):
		stars.emitting = true
		return
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	for index in _CANDY.size():
		offsets.append(float(index) / float(_CANDY.size()))
	ramp.offsets = offsets
	ramp.colors = PackedColorArray(_CANDY)
	stars.color_initial_ramp = ramp
	stars.emitting = true


## It stands in the place itself, so it plays on after the hole has gone.
func _burst(count: int, seconds: float) -> CPUParticles3D:
	if not is_inside_tree() or not is_visible_in_tree():
		return null
	var host := get_tree().current_scene
	if host == null:
		return null
	var burst := CPUParticles3D.new()
	burst.name = "TeleportBurst"
	burst.emitting = false
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.amount = count
	burst.lifetime = seconds
	burst.local_coords = false
	var size := global_basis.get_scale().x
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = _radius * 0.7 * size
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.5))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	burst.scale_amount_curve = shrink
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(burst)
	burst.global_position = to_global(_center) + Vector3(0.0, 0.2, 0.0)
	burst.finished.connect(burst.queue_free)
	return burst


func _sticker(picture: Texture2D) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	if picture != null:
		paint.albedo_texture = picture
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint


func _star_mesh() -> ArrayMesh:
	var points := PackedVector3Array()
	for index in 10:
		for step: int in [-1, index, index + 1]:
			if step < 0:
				points.append(Vector3.ZERO)
				continue
			var reach := 1.0 if step % 2 == 0 else 0.48
			var turn := TAU * float(step) / 10.0
			points.append(Vector3(sin(turn), cos(turn), 0.0) * reach)
	var sheet: Array = []
	sheet.resize(Mesh.ARRAY_MAX)
	sheet[Mesh.ARRAY_VERTEX] = points
	var star := ArrayMesh.new()
	star.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sheet)
	return star


func _blend(from: Transform3D, to: Transform3D, weight: float) -> Transform3D:
	# Column lerp keeps the squash and the spin. Basis.slerp would force the hole round.
	var the_basis := Basis()
	the_basis.x = from.basis.x.lerp(to.basis.x, weight)
	the_basis.y = from.basis.y.lerp(to.basis.y, weight)
	the_basis.z = from.basis.z.lerp(to.basis.z, weight)
	return Transform3D(the_basis, from.origin.lerp(to.origin, weight))


func _open_hole(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mesh := mesh_instance.mesh
		if mesh != null:
			for index in mesh.get_surface_count():
				var standard := mesh.surface_get_material(index) as StandardMaterial3D
				if standard == null:
					continue
				var sided := standard.duplicate() as StandardMaterial3D
				sided.cull_mode = BaseMaterial3D.CULL_DISABLED
				sided.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mesh_instance.set_surface_override_material(index, sided)
	for child in node.get_children():
		_open_hole(child)


func _read_clip() -> void:
	if not FileAccess.file_exists(_CLIP):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_CLIP))
	if not parsed is Dictionary:
		return
	var record: Dictionary = parsed
	var rows: Array = record.get("matrices", [])
	for row in rows:
		if not row is Array:
			continue
		var cells := PackedFloat32Array()
		cells.resize(16)
		var values: Array = row
		if values.size() < 16:
			continue
		for index in 16:
			cells[index] = float(values[index])
		_frames.append(_matrix(cells))


func _matrix(cells: PackedFloat32Array) -> Transform3D:
	# Same cell order as the glTF joint, without orthonormalizing, so the
	# hole can squash flat and spin as it opens.
	var the_basis := Basis(
		Vector3(cells[0], cells[1], cells[2]),
		Vector3(cells[4], cells[5], cells[6]),
		Vector3(cells[8], cells[9], cells[10])
	)
	return Transform3D(the_basis, Vector3(cells[12], cells[13], cells[14]))
