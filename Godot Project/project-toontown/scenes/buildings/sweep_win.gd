extends RefCounted

## What the Toons see when The Clean Sweep is beaten. His vacuum bursts, and everything he has ever
## taken from a Toon comes out of it: a hundred left gloves, joke books, whoopee cushions and a whole
## lot of confetti. The second key of the Broom Closet falls out last.
##
## props is the "win" list of boss_places.gd: the curtain with the sign, the vacuum, the key, three
## whoopee cushions and four joke books.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _SFX := "res://assets/audio/sfx/"
const _NATION := "res://assets/cog_nation/"
const _SPOT := Vector3(0.0, 0.0, -7.0)
const _BURSTS := 1.0
const _BANNER := 2.0
const _KEY := 4.2
const _WORDS := "WHAT A MESS!"
const _INK := Color(0.72, 0.16, 0.34)
const _FONT := "res://assets/toons/fonts/LilitaOne-Regular.ttf"
const _GLOVES := 100
const _DROP := 26.0
const _PAPER: Array[Color] = [Color(0.95, 0.3, 0.3), Color(1.0, 0.8, 0.2), Color(0.3, 0.75, 0.4), Color(0.3, 0.6, 0.95), Color(0.85, 0.45, 0.9), Color(1.0, 0.55, 0.75)]


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, _delta: float) -> void:
	var at := room.global_position
	var spot := at + _SPOT
	_pose_vacuum(props[1], spot, age)
	_pose_banner(props[0], spot, age)
	if _USUAL._once(props[0], "burst", age >= _BURSTS, _SFX + "MG_cannon_hit_dirt.ogg"):
		for color: Color in _PAPER:
			_confetti(room, spot + Vector3.UP * 3.0, color)
	_USUAL._once(props[0], "raspberry", age >= _BURSTS, _NATION + "sweep_cushion.ogg")
	_pose_gloves(room, spot, age - _BURSTS)
	for index: int in 3:
		_pose_cushion(props[3 + index], spot, index, age - _BURSTS)
	for index: int in 4:
		_pose_book(props[6 + index], spot, index, age - _BURSTS)
	_pose_key(props[2], spot, age)
	_USUAL._once(props[0], "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(props[0], "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	_USUAL._once(props[0], "key", age >= _KEY, _SFX + "MG_pairing_match.ogg")
	var jolt := exp(-(age - _BURSTS) * 5.0) * 0.4 if age >= _BURSTS else 0.0
	camera.global_position = at + Vector3(2.5 - age * 0.4, 6.4, 19.0 - age * 0.25) + Vector3(sin(age * 63.0), sin(age * 71.0), 0.0) * jolt
	camera.look_at(spot + Vector3(0.0, 7.2, 0.0), Vector3.UP)
	camera.fov = 58.0


## One bag, and everything is still in it.
static func _pose_vacuum(vacuum: Node3D, spot: Vector3, age: float) -> void:
	vacuum.visible = age < _BURSTS
	var fat := clampf(age / _BURSTS, 0.0, 1.0)
	var hum := sin(age * 61.0) * 0.07 * fat
	vacuum.global_transform = Transform3D(Basis(Vector3.UP, 1.1).scaled(Vector3(1.0 + hum, 1.0 - hum, 1.0 + hum) * 2.0), spot + Vector3.UP * (3.1 + absf(sin(age * 13.0)) * fat))
	var bag := vacuum.find_child("Bag", true, false) as Node3D
	if bag != null:
		bag.scale = Vector3(2.6 + fat * 1.3, 1.6 + fat * 0.5, 2.6 + fat * 1.3)


static func _pose_banner(banner: Node3D, spot: Vector3, age: float) -> void:
	if not banner.has_node("Words"):
		var words := Label3D.new()
		words.name = "Words"
		words.text = _WORDS
		words.font = load(_FONT) as Font
		words.font_size = 128
		words.outline_size = 0
		words.modulate = _INK
		words.pixel_size = 19.0 / words.font.get_string_size(_WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
		words.position = Vector3(0.0, 0.1, 0.95)
		banner.add_child(words)
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.visible = age >= _BANNER
	banner.global_transform = Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)).scaled(Vector3.ONE * 0.8), spot + Vector3(0.0, lerpf(36.0, 11.6, fall * fall) + bob, -2.0))


## Where something is that was thrown from the middle, and lies still where it lands.
static func _thrown(since: float, speed: Vector3, from: float) -> Vector3:
	var lands := (speed.y + sqrt(speed.y * speed.y + 2.0 * _DROP * from)) / _DROP
	var time := minf(since, lands)
	var high := maxf(from + speed.y * time - 0.5 * _DROP * time * time, 0.0)
	if since > lands:
		# One small bounce.
		var after := since - lands
		high = maxf(4.0 * after - 0.5 * _DROP * after * after, 0.0)
	return Vector3(speed.x * time, high, speed.z * time)


static func _pose_gloves(room: Node3D, spot: Vector3, since: float) -> void:
	var heap := room.get_node_or_null("LeftGloves") as MultiMeshInstance3D
	if heap == null:
		var model := (load(_NATION + "sweep_glove.glb") as PackedScene).instantiate()
		var piece := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = piece.mesh
		many.instance_count = _GLOVES
		heap = MultiMeshInstance3D.new()
		heap.name = "LeftGloves"
		heap.multimesh = many
		heap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(heap)
		model.free()
	heap.visible = since > 0.0
	heap.global_position = spot
	if since <= 0.0:
		return
	for index: int in _GLOVES:
		# The same hundred every time, for everybody.
		var turn := index * 2.39996
		var out := 2.5 + 9.5 * sqrt(fmod(index * 0.618, 1.0))
		var speed := Vector3(cos(turn) * out * 1.25, 13.0 + 11.0 * fmod(index * 0.377, 1.0), sin(turn) * out * 0.62)
		var when := since - (index % 10) * 0.035
		if when <= 0.0:
			heap.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
			continue
		var place := _thrown(when, speed, 3.0)
		var still := clampf(1.0 - (when - 1.2) * 2.0, 0.0, 1.0)
		var flat := Basis(Vector3.UP, turn * 3.0) * Basis(Vector3.RIGHT, -PI * 0.44)
		var spins := Basis.from_euler(Vector3(when * 7.0 + index, when * 5.0, when * 6.0 + index * 2.0))
		heap.multimesh.set_instance_transform(index, Transform3D(Basis(flat.get_rotation_quaternion().slerp(spins.get_rotation_quaternion(), still)).scaled(Vector3.ONE * 0.62), place + Vector3.UP * (0.12 + (index % 5) * 0.06)))


## They come down and say so.
static func _pose_cushion(cushion: Node3D, spot: Vector3, index: int, since: float) -> void:
	cushion.visible = since > 0.0
	if since <= 0.0:
		return
	var to := Vector3([-6.4, 6.6, 0.4][index], 0.0, [3.2, 2.6, 6.2][index])
	var flies := 0.9 + index * 0.35
	var part := clampf(since / flies, 0.0, 1.0)
	var hop := sin(part * PI) * 8.0 + 3.0 * (1.0 - part)
	var after := maxf(since - flies, 0.0)
	if part >= 1.0:
		hop = absf(sin(after * 5.0)) * 2.0 * exp(-after * 1.1)
	var flat := 1.0 - 0.35 * exp(-hop * 3.0) * exp(-after * 0.5)
	cushion.global_transform = Transform3D((Basis(Vector3.UP, index * 1.7 + since) * Basis(Vector3.BACK, (1.0 - part) * 7.0)).scaled(Vector3(2.0 - flat, flat, 2.0 - flat) * 1.25), spot + to * part + Vector3.UP * (hop + 0.1))
	_USUAL._once(cushion, "sits", part >= 1.0, _NATION + "sweep_cushion.ogg")


static func _pose_book(book: Node3D, spot: Vector3, index: int, since: float) -> void:
	_USUAL._float_down(book, spot + Vector3([-9.4, 9.6, -4.0, 4.6][index], [3.6, 4.0, 2.2, 1.8][index], [2.4, 1.8, 6.8, 7.2][index]), 0.5 + index * 0.3, maxf(since, 0.0), 1.15, [0.5, -0.5, 0.3, -0.35][index])


static func _pose_key(key: Node3D, spot: Vector3, age: float) -> void:
	var since := age - _KEY
	key.visible = since > 0.0
	if since <= 0.0:
		return
	# It drops, bounces once on the gloves, and stays up to be looked at.
	var falls := clampf(since / 0.5, 0.0, 1.0)
	var up := smoothstep(0.5, 1.1, since)
	var high := lerpf(lerpf(20.0, 1.6, falls * falls), 6.4 + sin(since * 2.4) * 0.16, up)
	key.global_transform = Transform3D((Basis(Vector3.UP, since * 1.9) * Basis(Vector3.BACK, 0.16 + (1.0 - up) * since * 6.0)).scaled(Vector3.ONE * 1.25), spot + Vector3(0.0, high, 5.0))


static func _confetti(room: Node3D, at: Vector3, color: Color) -> void:
	var bit := QuadMesh.new()
	bit.size = Vector2(0.34, 0.22)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	bit.material = paint
	var paper := CPUParticles3D.new()
	paper.amount = 60
	paper.lifetime = 5.5
	paper.one_shot = true
	paper.explosiveness = 0.95
	paper.mesh = bit
	paper.direction = Vector3.UP
	paper.spread = 50.0
	paper.initial_velocity_min = 13.0
	paper.initial_velocity_max = 27.0
	paper.damping_min = 5.0
	paper.damping_max = 9.0
	paper.gravity = Vector3(0.0, -5.0, 0.0)
	paper.particle_flag_rotate_y = true
	paper.angle_min = 0.0
	paper.angle_max = 360.0
	paper.angular_velocity_min = -260.0
	paper.angular_velocity_max = 260.0
	room.add_child(paper)
	paper.global_position = at
	paper.emitting = true
