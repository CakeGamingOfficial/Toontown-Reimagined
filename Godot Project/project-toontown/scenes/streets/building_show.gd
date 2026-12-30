extends Node3D

## What goes on around a Cog building. When one comes down on a shop it is grim: storm clouds,
## a dark street, soot, sparks and scrap metal. When the Toons take the shop back it is a party,
## with confetti cannons and the music of a won battle. street_buildings.gd moves the buildings
## and says how far along they are. This only listens for the moments to go by, so a Toon who
## walks up late misses what is over. Nothing here touches the game's timing.

const _SCRAPS := preload("res://scenes/battle/cog_scraps.gd")
## Seconds into the takeover: the tower lets go, and it hits the ground.
const PLUNGE := 5.3
const LAND := 6.8
## How high it starts, and where it hangs before it lets go.
const HIGH := 125.0
const HANG := 40.0
## Seconds into the takedown when another part of the tower gives out.
const _LEAKS: Array[float] = [0.3, 1.0, 1.6, 2.2, 2.7, 3.1, 3.45, 3.75]
const _SINK := 4.3
const _FAR := 150.0
const _QUAKE_FAR := 70.0
const _QUAKE_TIME := 0.7
const _SOOT := Color(0.24, 0.22, 0.28, 0.96)
const _CREAM := Color(1.0, 0.98, 0.92, 0.9)
const _CANNON := preload("res://assets/parties/cannon.glb")
const _BANG := "res://assets/audio/sfx/MG_cannon_fire_alt.ogg"
## What plays while the reward panel fills in, so it is the tune of a finished gag track.
const _TUNE := "res://assets/audio/sfx/ENC_Win.mp3"
const _TUNE_AT := 5.35
const _TUNE_TIME := 5.6
## The cannons pop up, and fire this many times.
const _ROLL_IN := 4.0
const _SHOTS: Array[float] = [4.9, 5.7, 6.5]
const _CANNON_TILT := 64.0
## Where a cannon may stand, counted from the door: along the front, and out on the sidewalk.
## The first clear spot wins, as big as it fits.
const _BESIDE: Array[float] = [14.0, 15.5, 12.5, 17.0, 11.0, 18.5, 9.5, 20.0]
const _OUT: Array[float] = [6.5, 5.0, 8.0]
const _SIZES: Array[float] = [1.25, 1.0, 0.8]
const _CONFETTI: Array[Color] = [Color(1.0, 0.27, 0.32), Color(1.0, 0.82, 0.16), Color(0.3, 0.82, 0.34), Color(0.26, 0.62, 1.0), Color(0.78, 0.42, 0.96), Color(1.0, 0.56, 0.18)]
const _STORM := Color(0.16, 0.15, 0.22, 0.97)
## The street goes this dark, and is this far away when it stops being dark at all.
const _GLOOM := 0.9
const _GLOOM_FAR := 120.0

static var _puff: GradientTexture2D
static var _shade_paint: ShaderMaterial
static var _dark_ink: Shader

var out := Vector3.BACK
var dept := "c"
var street: Node3D

var _last := -1.0
var _shadow: MeshInstance3D
var _quake := 0.0
var _camera: Camera3D
var _scraps: Node3D
var _storm: CPUParticles3D
var _dark: ShaderMaterial
var _sheet: ColorRect
var _cannons: Array[Node3D] = []
## Where each cannon goes, and how big. Found once, before the shop starts to grow.
var _spots: Array[Dictionary] = []
var _looked := false


## front: the middle of the doorway, on the ground. way: out into the street.
func place(front: Vector3, way: Vector3, track: String) -> void:
	out = way
	dept = track if not track.is_empty() else "c"
	global_transform = Transform3D(Basis(Vector3.UP.cross(way), Vector3.UP, way), front)


## Where the tower is during the takeover: its height, how far it leans, and its stretch.
static func fall(elapsed: float) -> Vector3:
	if elapsed < PLUNGE:
		# It swings in fast, then hangs over the shop, rocking.
		var along := 1.0 - pow(1.0 - elapsed / PLUNGE, 2.6)
		var rock := sin(elapsed * 2.6) * 0.07 * smoothstep(0.0, 0.8, elapsed) * (1.0 - smoothstep(PLUNGE - 0.6, PLUNGE, elapsed))
		# A little hop up before it lets go.
		var hop := sin(clampf((elapsed - PLUNGE + 0.55) / 0.55, 0.0, 1.0) * PI) * 4.0
		return Vector3(lerpf(HIGH, HANG, along) + hop, rock, 1.0)
	var drop := clampf((elapsed - PLUNGE) / (LAND - PLUNGE), 0.0, 1.0)
	return Vector3(HANG * (1.0 - drop * drop), 0.0, 1.0 + 0.14 * smoothstep(0.1, 0.8, drop))


## How tall the tower stands after it hits, against its real height.
static func bounce(after: float) -> float:
	var marks: Array[float] = [0.0, 0.14, 0.42, 0.68, 0.94, 1.2]
	var tall: Array[float] = [1.0, 0.52, 1.2, 0.9, 1.05, 1.0]
	for index: int in marks.size() - 1:
		if after <= marks[index + 1]:
			var blend := smoothstep(marks[index], marks[index + 1], after)
			return lerpf(tall[index], tall[index + 1], blend)
	return 1.0


## How tall the shop still is. It shivers while the shadow grows, ducks, and is flattened.
static func shop_tall(elapsed: float) -> float:
	var fear := smoothstep(1.5, PLUNGE, elapsed)
	var tall := 1.0 - 0.035 * fear * absf(sin(elapsed * 17.0))
	tall -= 0.2 * smoothstep(PLUNGE - 0.2, PLUNGE + 0.7, elapsed)
	return maxf(lerpf(tall, 0.01, smoothstep(LAND - 0.24, LAND, elapsed)), 0.01)


## Where the tower is during the takedown: how tall, how far it leans, how far it shivers.
static func fail(elapsed: float) -> Vector3:
	if elapsed < 3.9:
		var worse := elapsed / 3.9
		var jolt := 0.0
		for at: float in _LEAKS:
			if elapsed >= at:
				jolt = maxf(jolt, 1.0 - (elapsed - at) / 0.35)
		var tall := 1.0 - 0.2 * worse * worse - 0.09 * jolt + 0.03 * sin(elapsed * 9.0)
		var lean := sin(elapsed * 3.1) * 0.075 * worse
		return Vector3(tall, lean, sin(elapsed * 44.0) * (0.12 + 0.34 * jolt) * smoothstep(0.0, 0.3, elapsed))
	# One big breath in, and it goes down like a balloon.
	var tall_now := lerpf(0.8, 1.14, smoothstep(3.9, 4.15, elapsed))
	tall_now = lerpf(tall_now, 0.01, smoothstep(4.15, 4.75, elapsed))
	return Vector3(tall_now, 0.0, 0.0)


func taking(elapsed: float) -> void:
	_set_shadow(elapsed)
	var dread := smoothstep(0.0, 2.6, elapsed) * (1.0 - smoothstep(LAND + 0.3, 8.0, elapsed))
	# Two pale flashes of lightning inside the clouds, far enough apart to be easy on the eyes.
	_darken(dread, maxf(_flash(elapsed, 1.9), _flash(elapsed, 4.3)))
	if elapsed < PLUNGE:
		_gather()
	elif _storm != null:
		_storm.emitting = false
	if _passed(PLUNGE, elapsed):
		_sparks(Vector3(0.0, HANG, 3.0), 40, 12.0, 1.0)
	if _passed(LAND, elapsed):
		_dust(70, 27.0, 7.5, _SOOT, 2.0)
		_sparks(Vector3(0.0, 1.0, 4.0), 120, 30.0, 1.0)
		_ring()
		_throw(26, Vector3(0.0, 3.0, 5.0), 15.0, 17.0)
		_shake(0.75)
	_last = elapsed


func losing(elapsed: float) -> void:
	if not _looked:
		_look_around()
	for index: int in _LEAKS.size():
		if not _passed(_LEAKS[index], elapsed):
			continue
		var side := -1.0 if index % 2 == 0 else 1.0
		var spot := Vector3(side * randf_range(3.0, 8.5), randf_range(12.0, 34.0), 3.0)
		_smoke(spot, Vector3(side * 0.7, 0.5, 0.8), 12, 4.0)
		_confetti(spot, Vector3(side * 0.4, 0.8, 0.7), 26, 13.0)
		_throw(3 + index / 2, spot, 6.0, 7.0)
	if _passed(_SINK, elapsed):
		_dust(54, 19.0, 6.0, _CREAM, 1.4)
		_throw(16, Vector3(0.0, 8.0, 4.0), 11.0, 15.0)
		_shake(0.22)
	_set_cannons(elapsed)
	for at: float in _SHOTS:
		if _passed(at, elapsed):
			_fire(at == _SHOTS[0])
	if _passed(_TUNE_AT, elapsed):
		_play_tune()
	_last = elapsed


## Two party cannons grow out of the sidewalk, kick back with every shot, and stay to the end.
func _set_cannons(elapsed: float) -> void:
	if elapsed < _ROLL_IN:
		return
	if _cannons.is_empty():
		for spot: Dictionary in _spots:
			var cannon := _CANNON.instantiate() as Node3D
			var mount := Node3D.new()
			add_child(mount)
			mount.add_child(cannon)
			mount.position = spot["at"]
			mount.set_meta("size", spot["size"])
			# The model, and the barrel in it, are both called cannon. The barrel is the deepest.
			var barrel := cannon
			for part: Node in cannon.find_children("cannon*", "Node3D", true, false):
				if not String(part.name).contains("base"):
					barrel = part as Node3D
			mount.set_meta("barrel", barrel)
			# It points in over the shop's front and a little out to the street.
			mount.rotation_degrees.y = float(spot["side"]) * 108.0
			for shade: Node in cannon.find_children("square_drop_shadow", "", true, false):
				(shade as Node3D).hide()
			_cannons.append(mount)
	var up := clampf((elapsed - _ROLL_IN) / 0.6, 0.0, 1.0)
	var tall := smoothstep(0.0, 0.7, up) + sin(up * PI) * 0.16
	var kick := 0.0
	for at: float in _SHOTS:
		if elapsed >= at:
			kick = maxf(1.0 - (elapsed - at) / 0.4, 0.0)
	# They fold away just before the shop is all done.
	tall *= 1.0 - smoothstep(7.5, 7.95, elapsed)
	var wide := minf(tall, 1.0) * (1.0 + kick * 0.12)
	for mount: Node3D in _cannons:
		mount.scale = Vector3(wide, tall * (1.0 - kick * 0.18), wide).max(Vector3.ONE * 0.01) * float(mount.get_meta("size"))
		mount.visible = tall > 0.02
		(mount.get_meta("barrel") as Node3D).rotation_degrees.x = _CANNON_TILT


## Lamp posts, trees, signs, other doors and the shops next door all keep the cannons away.
func _look_around() -> void:
	_looked = true
	if street == null:
		return
	var taken: Array[AABB] = []
	_gather_things(street, global_transform.affine_inverse(), taken)
	var space := get_world_3d().direct_space_state
	for side: float in [-1.0, 1.0]:
		var spot := _clear_spot(side, taken, space)
		if not spot.is_empty():
			_spots.append(spot)


func _clear_spot(side: float, taken: Array[AABB], space: PhysicsDirectSpaceState3D) -> Dictionary:
	for size: float in _SIZES:
		for ahead: float in _OUT:
			for beside: float in _BESIDE:
				var at := Vector3(side * beside, 0.0, ahead)
				var ray := PhysicsRayQueryParameters3D.create(to_global(at + Vector3.UP * 5.0), to_global(at + Vector3.DOWN * 4.0), 1)
				var ground := space.intersect_ray(ray)
				if not ground.is_empty():
					at.y = to_local(ground["position"] as Vector3).y
				if absf(at.y) > 1.5:
					continue
				var room := AABB(at + Vector3(-2.7, 0.6, -2.7) * size, Vector3(5.4, 7.0, 5.4) * size)
				if _is_clear(room, taken, space):
					return {"at": at + Vector3.UP * 0.02, "size": size, "side": side}
	return {}


func _is_clear(room: AABB, taken: Array[AABB], space: PhysicsDirectSpaceState3D) -> bool:
	for thing: AABB in taken:
		if thing.intersects(room):
			return false
	var box := BoxShape3D.new()
	box.size = room.size
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = box
	ask.collision_mask = 1
	ask.transform = global_transform * Transform3D(Basis.IDENTITY, room.get_center())
	for hit: Dictionary in space.intersect_shape(ask, 8):
		# Toons and Cogs walk on.
		if not (hit["collider"] is CharacterBody3D):
			return false
	return true


## Everything that stands near the shop, as boxes seen from its door. The ground and the walls
## that run the length of the block are left out by their size.
func _gather_things(node: Node, into: Transform3D, taken: Array[AABB]) -> void:
	if node == self or node == get_parent():
		return
	var called := String(node.name).to_lower()
	if called.contains("shadow") or called.contains("sky"):
		return
	if called.contains("door_origin") and node is Node3D:
		var door := into * (node as Node3D).global_position
		if absf(door.x) > 4.0:
			taken.append(AABB(door + Vector3(-3.0, -2.0, -2.0), Vector3(6.0, 10.0, 12.0)))
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		var box := into * mesh.global_transform * mesh.get_aabb()
		if box.size.y > 1.2 and box.size.x < 26.0 and box.size.z < 26.0 and box.position.x < 28.0 and box.end.x > -28.0 and box.position.z < 16.0 and box.end.z > 1.0:
			taken.append(box)
	for child: Node in node.get_children():
		_gather_things(child, into, taken)


func _fire(big: bool) -> void:
	for mount: Node3D in _cannons:
		var way := (global_basis.inverse() * (mount.global_basis * Vector3.FORWARD)).normalized()
		way = (way * cos(deg_to_rad(_CANNON_TILT)) + Vector3.UP * sin(deg_to_rad(_CANNON_TILT))).normalized()
		var mouth := mount.position + (Vector3.UP * 1.9 + way * 5.5) * float(mount.get_meta("size"))
		_confetti(mouth, way, 190 if big else 130, 44.0)
		_smoke(mouth, way, 14, 3.4)
	if _cannons.is_empty():
		# No room for a cannon anywhere. The confetti goes off by the door.
		_confetti(Vector3(0.0, 4.0, 5.0), Vector3(0.0, 1.0, 0.25).normalized(), 200, 40.0)
	_shake(0.12)
	var bang := ToonAudio.effect_player()
	bang.stream = load(_BANG) as AudioStream
	bang.volume_db = -6.0
	add_child(bang)
	bang.play()
	bang.finished.connect(bang.queue_free)


func _play_tune() -> void:
	var stream := load(_TUNE) as AudioStream
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = -5.0
	add_child(speaker)
	speaker.play()
	var fade := speaker.create_tween()
	fade.tween_interval(_TUNE_TIME - 1.2)
	fade.tween_property(speaker, "volume_db", -50.0, 1.2)
	fade.tween_callback(speaker.queue_free)


func _confetti(spot: Vector3, way: Vector3, count: int, push: float) -> void:
	var colors := Gradient.new()
	var stops := PackedFloat32Array()
	for index: int in _CONFETTI.size():
		stops.append(float(index) / float(_CONFETTI.size()))
	colors.offsets = stops
	colors.colors = PackedColorArray(_CONFETTI)
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var bits := _burst(count, 4.0, null, Vector2(1.0, 0.62))
	bits.position = spot
	bits.direction = way
	bits.spread = 20.0
	bits.initial_velocity_min = push * 0.5
	bits.initial_velocity_max = push
	bits.damping_min = push * 0.3
	bits.damping_max = push * 0.45
	bits.gravity = Vector3(0.0, -9.0, 0.0)
	bits.angle_min = 0.0
	bits.angle_max = 360.0
	bits.angular_velocity_min = -420.0
	bits.angular_velocity_max = 420.0
	bits.scale_amount_min = 0.7
	bits.scale_amount_max = 1.4
	bits.scale_amount_curve = _curve([Vector2(0.0, 1.0), Vector2(0.85, 1.0), Vector2(1.0, 0.0)])
	bits.color_initial_ramp = colors
	bits.emitting = true


static func _flash(elapsed: float, at: float) -> float:
	return smoothstep(at - 0.07, at, elapsed) * (1.0 - smoothstep(at, at + 0.45, elapsed))


## Lays the dark over the street and under the buttons. It is a picture of gloom, not a lamp,
## because the streets light everything the same.
func _darken(deep: float, flash: float) -> void:
	if _sheet == null:
		if _dark_ink == null:
			_dark_ink = Shader.new()
			_dark_ink.code = "shader_type canvas_item;\nuniform sampler2D street : hint_screen_texture, repeat_disable, filter_linear;\nuniform float deep = 0.0;\nuniform float flash = 0.0;\nvoid fragment() {\n\tvec3 seen = texture(street, SCREEN_UV).rgb;\n\tfloat edge = smoothstep(0.2, 0.95, length((UV - 0.5) * vec2(1.25, 1.35)));\n\tfloat grey = dot(seen, vec3(0.3, 0.59, 0.11));\n\tvec3 grim = mix(vec3(grey), seen, 0.38) * mix(0.62, 0.24, edge) * vec3(0.9, 0.92, 1.06);\n\tgrim = mix(grim, vec3(grey) * 1.25 + vec3(0.14, 0.15, 0.2), flash * 0.7);\n\tCOLOR = vec4(mix(seen, grim, deep), 1.0);\n}\n"
		_dark = ShaderMaterial.new()
		_dark.shader = _dark_ink
		var layer := CanvasLayer.new()
		layer.layer = -5
		_sheet = ColorRect.new()
		_sheet.material = _dark
		_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_sheet)
		add_child(layer)
	var eye := get_viewport().get_camera_3d()
	var near := 0.0
	if eye != null and is_visible_in_tree():
		near = 1.0 - smoothstep(_GLOOM_FAR * 0.5, _GLOOM_FAR, eye.global_position.distance_to(global_position))
	_sheet.visible = deep * near > 0.004
	_dark.set_shader_parameter("deep", deep * near * _GLOOM)
	_dark.set_shader_parameter("flash", flash)


## Black clouds roll in over the roof, and the tower comes down through them.
func _gather() -> void:
	if _storm != null:
		return
	_storm = _burst(90, 3.4, _puff_picture(), Vector2(17.0, 17.0))
	_storm.one_shot = false
	_storm.explosiveness = 0.0
	_storm.position = Vector3(0.0, 58.0, 0.0)
	_storm.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_storm.emission_box_extents = Vector3(38.0, 3.5, 16.0)
	_storm.direction = Vector3.RIGHT
	_storm.spread = 180.0
	_storm.flatness = 1.0
	_storm.gravity = Vector3.ZERO
	_storm.initial_velocity_min = 1.0
	_storm.initial_velocity_max = 4.0
	_storm.scale_amount_min = 0.7
	_storm.scale_amount_max = 1.4
	_storm.scale_amount_curve = _curve([Vector2(0.0, 0.5), Vector2(0.4, 1.0), Vector2(1.0, 1.15)])
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(_STORM, 0.0), _STORM, _STORM, Color(_STORM, 0.0)])
	_storm.color_ramp = ramp
	_storm.emitting = true


## Hot metal. Each spark is a short streak along the way it flies.
func _sparks(spot: Vector3, count: int, push: float, life: float) -> void:
	var bits := _burst(count, life, null, Vector2(0.16, 1.5))
	bits.position = spot
	var paint := (bits.mesh as QuadMesh).material as StandardMaterial3D
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bits.particle_flag_align_y = true
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(minf(float(count) * 0.06, 8.0), 0.5, 0.5)
	bits.direction = Vector3(0.0, 0.75, 0.6)
	bits.spread = 75.0
	bits.initial_velocity_min = push * 0.35
	bits.initial_velocity_max = push
	bits.gravity = Vector3(0.0, -34.0, 0.0)
	bits.scale_amount_curve = _curve([Vector2(0.0, 1.0), Vector2(0.6, 0.8), Vector2(1.0, 0.0)])
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.92, 0.66), Color(1.0, 0.55, 0.14), Color(0.8, 0.14, 0.04)])
	bits.color_ramp = ramp
	bits.emitting = true


func _passed(moment: float, elapsed: float) -> bool:
	if _last < 0.0 or _last >= moment or elapsed < moment or elapsed - moment > 0.6:
		return false
	var eye := get_viewport().get_camera_3d()
	return is_visible_in_tree() and eye != null and eye.global_position.distance_to(global_position) < _FAR


func _throw(count: int, spot: Vector3, push: float, lift: float) -> void:
	if _scraps == null:
		_scraps = _SCRAPS.new() as Node3D
		add_child(_scraps)
	# A building of several departments loses gears of all of them.
	for index: int in dept.length():
		var share := (count + index) / dept.length()
		_scraps.call("throw", share, to_global(spot), global_position.y + 0.1, dept[index], push, lift, 2.6, 2.6)


## Round and nearly solid, so it reads as a drawn puff and not as fog.
static func _puff_picture() -> GradientTexture2D:
	if _puff == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.62, 0.86, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(0.97, 0.97, 0.98, 0.95), Color(0.86, 0.86, 0.9, 0.45), Color(0.8, 0.8, 0.86, 0.0)])
		_puff = GradientTexture2D.new()
		_puff.gradient = fade
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
		_puff.width = 64
		_puff.height = 64
	return _puff


func _burst(count: int, life: float, picture: Texture2D, wide: Vector2) -> CPUParticles3D:
	var bits := CPUParticles3D.new()
	bits.emitting = false
	var card := QuadMesh.new()
	card.size = wide
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	if picture != null:
		paint.albedo_texture = picture
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	card.material = paint
	bits.mesh = card
	bits.amount = count
	bits.lifetime = life
	bits.one_shot = true
	bits.explosiveness = 0.94
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.finished.connect(bits.queue_free)
	add_child(bits)
	return bits


static func _curve(points: Array[Vector2]) -> Curve:
	var line := Curve.new()
	line.max_value = 2.0
	for point: Vector2 in points:
		line.add_point(point)
	return line


## Clouds that roll out along the ground, mostly toward the street.
func _dust(count: int, push: float, wide: float, tint: Color, life: float) -> void:
	var bits := _burst(count, life, _puff_picture(), Vector2(wide, wide))
	bits.position = Vector3(0.0, 1.0, 0.5)
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(11.0, 0.8, 1.0)
	bits.direction = Vector3(0.0, 0.16, 1.0)
	bits.spread = 88.0
	bits.flatness = 0.86
	bits.initial_velocity_min = push * 0.45
	bits.initial_velocity_max = push
	bits.damping_min = push * 0.7
	bits.damping_max = push * 0.9
	bits.gravity = Vector3(0.0, 1.6, 0.0)
	bits.scale_amount_min = 0.6
	bits.scale_amount_max = 1.25
	bits.scale_amount_curve = _curve([Vector2(0.0, 0.35), Vector2(0.25, 1.0), Vector2(1.0, 1.25)])
	bits.color_ramp = _fade(tint)
	bits.emitting = true


func _smoke(spot: Vector3, way: Vector3, count: int, wide: float) -> void:
	var bits := _burst(count, 1.5, _puff_picture(), Vector2(wide, wide))
	bits.position = spot
	bits.explosiveness = 0.55
	bits.direction = way
	bits.spread = 34.0
	bits.initial_velocity_min = 3.0
	bits.initial_velocity_max = 8.0
	bits.damping_min = 3.0
	bits.damping_max = 5.0
	bits.gravity = Vector3(0.0, 4.0, 0.0)
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.1
	bits.scale_amount_curve = _curve([Vector2(0.0, 0.3), Vector2(0.4, 1.0), Vector2(1.0, 1.5)])
	bits.color_ramp = _fade(_CREAM)
	bits.emitting = true


static func _fade(tint: Color) -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([tint, tint, Color(tint, 0.0)])
	return ramp


## A dark round patch that grows and hardens while the tower comes down.
func _set_shadow(elapsed: float) -> void:
	if elapsed >= LAND + 0.1:
		if _shadow != null:
			_shadow.queue_free()
			_shadow = null
		return
	if _shadow == null:
		_shadow = MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(2.0, 2.0)
		if _shade_paint == null:
			var ink := Shader.new()
			ink.code = "shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled;\ninstance uniform float dark = 0.0;\ninstance uniform float wall = -1.0;\nvarying float ahead;\nvoid vertex() {\n\tahead = VERTEX.z;\n}\nvoid fragment() {\n\tif (ahead < wall) discard;\n\tfloat far = length(UV * 2.0 - 1.0);\n\tALBEDO = vec3(0.05, 0.04, 0.1);\n\tALPHA = (1.0 - smoothstep(0.55, 1.0, far)) * dark;\n}\n"
			_shade_paint = ShaderMaterial.new()
			_shade_paint.shader = ink
			# Under the see-through parts of the shop fronts.
			_shade_paint.render_priority = -8
		sheet.material = _shade_paint
		_shadow.mesh = sheet
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shadow.position = Vector3(0.0, 0.16, 1.0)
		add_child(_shadow)
	var near := 1.0 - fall(elapsed).x / HIGH
	_shadow.scale = Vector3.ONE * lerpf(5.0, 17.0, near)
	# The part behind the shop front would show through its door.
	_shadow.set_instance_shader_parameter("wall", -0.8 / _shadow.scale.z)
	_shadow.set_instance_shader_parameter("dark", lerpf(0.0, 0.8, smoothstep(0.0, 0.9, near)))


## A flat ring that races out from under the tower.
func _ring() -> void:
	var ring := MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.82
	hoop.outer_radius = 1.0
	hoop.rings = 40
	hoop.ring_segments = 6
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.1, 0.09, 0.13, 0.8)
	hoop.material = paint
	ring.mesh = hoop
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0.0, 0.35, 0.0)
	ring.scale = Vector3(7.0, 1.0, 7.0)
	add_child(ring)
	var grow := ring.create_tween().set_parallel()
	grow.tween_property(ring, "scale", Vector3(30.0, 0.4, 30.0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	grow.tween_property(paint, "albedo_color:a", 0.0, 0.6)
	grow.chain().tween_callback(ring.queue_free)


## Only the picture shakes, through the camera's own offsets, so nobody is moved.
func _shake(hard: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var away := eye.global_position.distance_to(global_position)
	if away >= _QUAKE_FAR:
		return
	_still()
	_camera = eye
	_quake = _QUAKE_TIME
	set_meta("hard", hard * (1.0 - away / _QUAKE_FAR))


func _still() -> void:
	if _camera != null and is_instance_valid(_camera):
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
	_camera = null


func _process(delta: float) -> void:
	if _scraps != null:
		_scraps.call("tick", delta)
	if _quake <= 0.0 or not is_instance_valid(_camera):
		return
	_quake -= delta
	var left := maxf(_quake, 0.0) / _QUAKE_TIME
	var hard := float(get_meta("hard", 0.0)) * left * left
	_camera.h_offset = sin(_quake * 71.0) * hard
	_camera.v_offset = sin(_quake * 59.0) * hard
	if _quake <= 0.0:
		_still()


func _exit_tree() -> void:
	_still()
