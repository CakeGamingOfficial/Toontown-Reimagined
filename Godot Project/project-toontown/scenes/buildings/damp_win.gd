extends RefCounted

## What the Toons see when the Wet Blanket is beaten. The plug shakes, squeaks, and shoots out of
## the Silly Meter's pipe with all of the confetti that was stuck behind it. LAUGHED OUT OF TOWN!
## comes down over it, ducks and buckets come down with it, and a few fish in party hats jump
## out of the puddles. They have no idea how they got there.
##
## props is the "win" list of boss_places.gd: the banner, the plug, a duck, a fish, three buckets,
## three more fish, the mop, and two more ducks.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _DRIP := preload("res://scenes/battle/damp_show.gd")
const _SFX := "res://assets/audio/sfx/"
const _SPOT := Vector3(0.0, 0.0, -7.0)
const _POPS := 1.5
const _BANNER := 2.3
const _FISH: Array[int] = [3, 7, 8, 9]
const _DUCKS: Array[int] = [2, 11, 12]


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, _delta: float) -> void:
	var at := room.global_position
	var spot := at + _SPOT
	_pose_banner(props[0], spot, age)
	_pose_plug(props[1], spot, age)
	for index: int in _DUCKS.size():
		_pose_duck(props[_DUCKS[index]], spot, index, age)
	for index: int in 3:
		_USUAL._float_down(props[4 + index], spot + Vector3([-9.4, 9.0, 4.8][index], 1.3, [3.0, 3.6, 6.4][index]), 2.5 + index * 0.25, age, 1.0, index * 1.3)
	for index: int in _FISH.size():
		_pose_fish(room, props[_FISH[index]], spot, index, age)
	_USUAL._float_down(props[10], spot + Vector3(-5.4, 5.4, 6.4), 2.2, age, 0.9, 0.4)
	if _USUAL._once(props[0], "squeak", age >= 0.5, "res://assets/audio/battle/AA_sound_bikehorn.ogg"):
		pass
	if _USUAL._once(props[0], "pop", age >= _POPS, _SFX + "MG_cannon_hit_dirt.ogg"):
		_confetti(room, spot + Vector3.UP * 1.0)
	_USUAL._once(props[0], "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(props[0], "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	camera.global_position = at + Vector3(-2.5 + age * 0.4, 6.0, 19.0 - age * 0.25)
	camera.look_at(spot + Vector3(0.0, 7.4, 0.0), Vector3.UP)
	camera.fov = 58.0


static func _pose_banner(banner: Node3D, spot: Vector3, age: float) -> void:
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.global_transform = Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)).scaled(Vector3.ONE * 0.84), spot + Vector3(0.0, lerpf(36.0, 13.0, fall * fall) + bob, 0.0))


## It swells up, shakes, and then it is only a dot in the rafters.
static func _pose_plug(plug: Node3D, spot: Vector3, age: float) -> void:
	var left := _POPS - age
	var up := maxf(-left, 0.0)
	plug.visible = up < 1.2
	var hold := clampf(1.0 - left / _POPS, 0.0, 1.0)
	var shake := sin(age * 48.0) * 0.12 * hold if left > 0.0 else 0.0
	plug.global_transform = Transform3D(Basis.from_euler(Vector3(up * 7.0, up * 5.0, shake)).scaled(Vector3.ONE * (0.9 + hold * 0.35)), spot + Vector3(shake, 2.6 + up * 34.0 - up * up * 4.0, 0.0))


static func _pose_duck(duck: Node3D, spot: Vector3, index: int, age: float) -> void:
	var since := age - _POPS - index * 0.14
	duck.visible = since > 0.0
	if since <= 0.0:
		return
	var along := clampf(since / 0.95, 0.0, 1.0)
	var to := Vector3([-7.0, 7.4, 0.6][index], 1.1, [1.6, 1.2, 3.4][index])
	var hop := sin(along * PI) * 9.0 if along < 1.0 else absf(sin((since - 0.95) * (4.6 + index * 0.5))) * 0.9
	duck.global_transform = Transform3D((Basis(Vector3.UP, along * TAU * 2.0 + sin(since * 3.0) * 0.4) * Basis(Vector3.BACK, sin(since * 6.0 + index) * 0.12)).scaled(Vector3.ONE * (1.7 if index < 2 else 1.1)), spot + to * Vector3(along, 1.0, along) + Vector3.UP * hop)


## Up out of a puddle, one look around, and back in.
static func _pose_fish(room: Node3D, fish: Node3D, spot: Vector3, index: int, age: float) -> void:
	var since := age - 3.0 - index * 0.55
	var clock := fmod(maxf(since, 0.0), 2.3)
	fish.visible = since > 0.0 and clock < 1.2
	if not fish.visible:
		return
	var along := clock / 1.2
	var x: float = [-3.6, 3.4, -10.6, 10.8][index]
	var lean := lerpf(1.1, -1.1, along) * (-1.0 if index % 2 == 0 else 1.0)
	fish.global_transform = Transform3D((Basis(Vector3.BACK, lean) * Basis(Vector3.UP, 0.0 if index % 2 == 1 else PI)).scaled(Vector3.ONE * 0.95), spot + Vector3(x + (along - 0.5) * 2.4 * (1.0 if index % 2 == 1 else -1.0), sin(along * PI) * 6.2, 5.0 - (index % 3)))
	if _USUAL._once(fish, "jump%d" % floori(since / 2.3), true, _SFX + "TT_splash2.ogg" if index == 0 else ""):
		room.get_tree().call_group("damp_show", "splash", spot + Vector3(x, 0.2, 5.0 - (index % 3)), 24, 6.0)


## Paper in every color, up through the hole and down over everybody.
static func _confetti(room: Node3D, at: Vector3) -> void:
	var card := QuadMesh.new()
	card.size = Vector2(0.34, 0.22)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	card.material = paint
	var bits := CPUParticles3D.new()
	bits.emitting = false
	bits.one_shot = true
	bits.amount = 420
	bits.lifetime = 6.0
	bits.explosiveness = 0.86
	bits.mesh = card
	bits.direction = Vector3.UP
	bits.spread = 34.0
	bits.initial_velocity_min = 14.0
	bits.initial_velocity_max = 34.0
	bits.damping_min = 5.0
	bits.damping_max = 9.0
	bits.gravity = Vector3(0.0, -6.0, 0.0)
	bits.angular_velocity_min = -400.0
	bits.angular_velocity_max = 400.0
	bits.particle_flag_rotate_y = true
	bits.color_initial_ramp = _colors()
	room.add_child(bits)
	bits.global_position = at
	bits.emitting = true


static func _colors() -> Gradient:
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	ramp.offsets = PackedFloat32Array([0.0, 0.17, 0.34, 0.5, 0.67, 0.84])
	ramp.colors = PackedColorArray([Color(1.0, 0.3, 0.35), Color(1.0, 0.8, 0.15), Color(0.3, 0.85, 0.4), Color(0.25, 0.65, 1.0), Color(0.75, 0.4, 0.95), Color(1.0, 0.55, 0.8)])
	return ramp
