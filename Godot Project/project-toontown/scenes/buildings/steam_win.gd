extends RefCounted

## What the Toons see when the Pressure Point is beaten. Nobody needs the big boiler any more, so it
## runs a bath: a giant shower head comes down, warm water pours out of it, and ducks bounce
## around in it. Umbrellas float down for everybody. His hat lands last and tips out the first key
## of the Broom Closet.
##
## props is the "win" list of boss_places.gd: the curtain with the sign, the shower head, the hat,
## the key, three umbrellas and four ducks.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _SFX := "res://assets/audio/sfx/"
const _SPOT := Vector3(0.0, 0.0, -7.0)
const _WATER := 1.1
const _BANNER := 2.2
const _HAT := 3.3
const _KEY := 4.1
const _WORDS := "ALL STEAMED OUT!"
const _INK := Color(0.66, 0.14, 0.1)
const _FONT := "res://assets/toons/fonts/LilitaOne-Regular.ttf"


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, _delta: float) -> void:
	var at := room.global_position
	var spot := at + _SPOT
	_pose_banner(props[0], spot, age)
	var down := clampf(age / 0.9, 0.0, 1.0)
	var bob := exp(-maxf(age - 0.9, 0.0) * 3.0) * sin(maxf(age - 0.9, 0.0) * 14.0) * 0.5
	props[1].global_transform = Transform3D(Basis(Vector3.BACK, sin(age * 2.1) * 0.05), spot + Vector3(0.0, lerpf(36.0, 21.5, down * down) + bob, -5.0))
	if _USUAL._once(props[0], "water", age >= _WATER, "res://assets/cog_nation/steam_hiss.ogg"):
		_rain(room, spot + Vector3(0.0, 21.0, -5.0))
	_USUAL._once(props[0], "splash", age >= _WATER + 0.3, _SFX + "TT_splash2.ogg")
	for index: int in 3:
		_USUAL._float_down(props[4 + index], spot + Vector3([-9.6, 9.8, 3.4][index], [3.2, 3.6, 1.4][index], [2.6, 2.0, 7.4][index]), 1.7 + index * 0.35, age, [0.5, 0.5, 0.34][index], index * 1.3)
	for index: int in 4:
		_pose_duck(props[7 + index], spot, index, age)
	_pose_hat(props[2], spot, age)
	_pose_key(props[3], spot, age)
	_USUAL._once(props[0], "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(props[0], "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	_USUAL._once(props[0], "key", age >= _KEY, _SFX + "MG_pairing_match.ogg")
	camera.global_position = at + Vector3(-2.5 + age * 0.4, 6.0, 19.0 - age * 0.25)
	camera.look_at(spot + Vector3(0.0, 7.4, 0.0), Vector3.UP)
	camera.fov = 58.0


static func _pose_banner(banner: Node3D, spot: Vector3, age: float) -> void:
	if not banner.has_node("Words"):
		var words := Label3D.new()
		words.name = "Words"
		words.text = _WORDS
		words.font = load(_FONT) as Font
		words.font_size = 128
		words.outline_size = 0
		words.modulate = _INK
		words.pixel_size = 18.0 / words.font.get_string_size(_WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, 128).x
		words.position = Vector3(0.0, 0.3, 0.95)
		banner.add_child(words)
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.visible = age >= _BANNER
	banner.global_transform = Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)).scaled(Vector3.ONE * 0.72), spot + Vector3(0.0, lerpf(36.0, 12.6, fall * fall) + bob, -1.0))


static func _pose_duck(duck: Node3D, spot: Vector3, index: int, age: float) -> void:
	var since := age - 1.5 - index * 0.2
	duck.visible = since > 0.0
	if since <= 0.0:
		return
	var fall := clampf(since / 0.55, 0.0, 1.0)
	var hop := (1.0 - fall * fall) * 20.0 if fall < 1.0 else absf(sin((since - 0.55) * (4.4 + index * 0.45))) * (0.5 + 2.4 * exp(-(since - 0.55) * 1.3))
	var to := Vector3([-5.6, 5.8, -12.4, 12.6][index], 0.05, [1.4, 0.6, -2.0, -2.4][index])
	var squash := 1.0 - 0.16 * exp(-absf(hop) * 3.0)
	duck.global_transform = Transform3D((Basis(Vector3.UP, [0.5, -0.6, 0.9, -0.9][index] + sin(since * 2.2 + index) * 0.35) * Basis(Vector3.BACK, sin(since * 5.0 + index) * 0.1)).scaled(Vector3(1.0, squash, 1.0) * [0.62, 0.55, 0.72, 0.66][index]), spot + to + Vector3.UP * hop)
	_USUAL._once(duck, "quack", fall >= 1.0, "res://assets/audio/battle/AA_sound_bikehorn.ogg" if index == 0 else "")


## It drops in upside down, and there is something in it.
static func _pose_hat(hat: Node3D, spot: Vector3, age: float) -> void:
	var fall := clampf((age - _HAT) / 0.6, 0.0, 1.0)
	hat.visible = age >= _HAT
	var tip := smoothstep(_KEY - 0.25, _KEY, age)
	var into := maxf(age - _HAT - 0.6, 0.0)
	hat.global_transform = Transform3D((Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, lerpf(PI, PI * 0.56, tip) + (1.0 - fall) * 7.0 + exp(-into * 5.0) * sin(into * 20.0) * 0.14)).scaled(Vector3.ONE * 2.1), spot + Vector3(-2.3, lerpf(22.0, lerpf(2.5, 2.1, tip), fall * fall), 4.0))
	_USUAL._once(hat, "lands", fall >= 1.0, "res://assets/audio/battle/AA_drop_bigweight.ogg")


static func _pose_key(key: Node3D, spot: Vector3, age: float) -> void:
	var since := age - _KEY
	key.visible = since > 0.0
	if since <= 0.0:
		return
	var along := clampf(since / 0.7, 0.0, 1.0)
	var size := _USUAL._pop(since) * 1.15
	key.global_transform = Transform3D((Basis(Vector3.UP, since * 1.9) * Basis(Vector3.BACK, 0.16)).scaled(Vector3.ONE * size), spot + Vector3(lerpf(-1.6, 1.0, along), lerpf(2.4, 7.0, along) + sin(along * PI) * 2.0 + sin(since * 2.4) * 0.16 * along, 5.4))


## Warm water, and a lot of it.
static func _rain(room: Node3D, at: Vector3) -> void:
	var drop := BoxMesh.new()
	drop.size = Vector3(0.07, 0.95, 0.07)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.62, 0.86, 0.98, 0.75)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = paint
	var water := CPUParticles3D.new()
	water.amount = 300
	water.lifetime = 0.72
	water.mesh = drop
	water.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	water.emission_sphere_radius = 4.6
	water.direction = Vector3.DOWN
	water.spread = 9.0
	water.initial_velocity_min = 24.0
	water.initial_velocity_max = 30.0
	water.gravity = Vector3(0.0, -18.0, 0.0)
	room.add_child(water)
	water.global_position = at
	water.emitting = true
