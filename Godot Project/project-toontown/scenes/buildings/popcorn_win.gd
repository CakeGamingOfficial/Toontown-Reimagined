extends RefCounted

## What the Toons see when the Mastermind is beaten. They dance up to their knees in popcorn, with
## more of it raining in through the hole in the roof. A bucket stands beside everyone, the
## scarecrow's head comes down last and wears a pile of popcorn for a hat, and the banner says
## what happened: NOBODY THOUGHT OF THAT!
##
## props is the "win" list of boss_places.gd: the banner, the piece of the blueprint, the scarecrow's
## head, four buckets, and three heaps.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _TANK := preload("res://scenes/battle/tank_show.gd")
const _SFX := "res://assets/audio/sfx/"
const _SPOT := Vector3(0.0, 0.0, -7.0)
const _BUCKETS := 3
const _HEAPS := 7
const _BANNER := 1.5
const _HEAD := 3.9
const _FLOOR := 900
const _RAIN := 110


static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, _delta: float) -> void:
	var at := room.global_position
	var spot := at + _SPOT
	if _USUAL._once(props[1], "start", true, "res://assets/buildings/boss/mastermind_popping.ogg"):
		_spread(room)
	_pose_rain(room, age)
	_pose_banner(props[0], spot, age)
	_USUAL._float_down(props[1], spot + Vector3(-6.6, 4.6, 5.5), 2.0, age, 1.35, 0.35)
	_pose_head(props[2], spot + Vector3(9.8, 1.5, 3.5), age)
	for index: int in 4:
		_pose_bucket(props[_BUCKETS + index], spot, index, age)
	var piles: Array[Vector3] = [Vector3(0.0, 0.0, -11.0), Vector3(-15.0, 0.0, -4.0), Vector3(15.5, 0.0, -4.5)]
	var wide: Array[Vector3] = [Vector3(17.0, 7.5, 6.0), Vector3(9.0, 9.0, 8.0), Vector3(9.0, 8.0, 8.0)]
	for index: int in 3:
		props[_HEAPS + index].visible = true
		props[_HEAPS + index].global_transform = Transform3D(Basis(Vector3.UP, index * 1.3) * Basis.from_scale(wide[index]), spot + piles[index])
	_USUAL._once(props[0], "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(props[0], "cheer", age >= _BANNER + 0.4, _SFX + "KART_Applause_3.ogg")
	camera.global_position = at + Vector3(3.0 - age * 0.5, 6.2, 20.5 - age * 0.3)
	camera.look_at(spot + Vector3(0.0, 7.4, 0.0), Vector3.UP)
	camera.fov = 58.0


static func _many(room: Node3D, kind: String, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _TANK.mesh_of("kernel")
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.name = kind
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 60.0
	room.add_child(node)
	return many


## Popcorn all over the floor, deeper toward the back.
static func _spread(room: Node3D) -> void:
	var many := _many(room, "WinPopcorn", _FLOOR)
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	for index: int in _FLOOR:
		var near := luck.randf()
		# It is only up to their ankles in front, or a short Toon would be gone.
		var front := smoothstep(0.3, 0.5, near)
		var size := luck.randf_range(1.7, 3.0) * lerpf(1.0, 0.62, front)
		var place := _SPOT + Vector3(luck.randf_range(-19.0, 19.0), lerpf(0.1 + luck.randf() * 0.9, -0.25, front), lerpf(-8.0, 13.0, near))
		many.set_instance_transform(index, Transform3D(Basis.from_euler(Vector3(luck.randf(), luck.randf(), luck.randf()) * TAU).scaled(Vector3.ONE * size), place))
	_many(room, "WinRain", _RAIN)


static func _pose_rain(room: Node3D, age: float) -> void:
	var rain := room.get_node_or_null("WinRain") as MultiMeshInstance3D
	if rain == null:
		return
	for index: int in _RAIN:
		var clock := age * 0.5 + fmod(index * 0.618, 1.0)
		var turn := floori(clock)
		var part := fmod(clock, 1.0)
		var side := (fmod(index * 0.755 + turn * 0.37, 1.0) - 0.5) * 34.0
		var deep := fmod(index * 0.569 + turn * 0.61, 1.0) * 19.0 - 9.0
		rain.multimesh.set_instance_transform(index, Transform3D(Basis.from_euler(Vector3(clock * 7.0 + index, index, clock * 5.0)).scaled(Vector3.ONE * 2.1), _SPOT + Vector3(side, 25.0 * (1.0 - part), deep)))


static func _pose_banner(banner: Node3D, spot: Vector3, age: float) -> void:
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.global_transform = Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)).scaled(Vector3.ONE * 0.92), spot + Vector3(0.0, lerpf(36.0, 14.6, fall * fall) + bob, -2.0))


## One for everybody, and they hop to the music.
static func _pose_bucket(bucket: Node3D, spot: Vector3, index: int, age: float) -> void:
	var since := age - 0.7 - index * 0.18
	bucket.visible = since > 0.0
	_USUAL._once(bucket, "pop", since > 0.0, "res://assets/buildings/boss/mastermind_pop.ogg")
	var grown := clampf(since / 0.35, 0.0, 1.0)
	var beat := absf(sin(maxf(since, 0.0) * 4.4 + index * 0.4))
	var places: Array[Vector3] = [Vector3(-4.6, 0.5, 7.4), Vector3(4.8, 0.5, 7.2), Vector3(-8.0, 0.6, 1.5), Vector3(7.6, 0.6, 0.8)]
	bucket.global_transform = Transform3D(Basis(Vector3.BACK, sin(since * 4.4 + index) * 0.14).scaled(Vector3(1.0, 0.94 + beat * 0.1, 1.0) * maxf(1.05 * grown * (1.0 + 0.4 * sin(grown * PI)), 0.01)), spot + places[index] + Vector3.UP * beat * 0.7)


## The scarecrow's head comes through the roof as well. It is the only one who saw this coming.
static func _pose_head(head: Node3D, at: Vector3, age: float) -> void:
	var fall := clampf((age - _HEAD) / 0.55, 0.0, 1.0)
	var since := maxf(age - _HEAD - 0.55, 0.0)
	head.visible = fall > 0.0
	_USUAL._once(head, "whistle", age >= _HEAD - 0.8, "res://assets/audio/battle/incoming_whistleALT.ogg")
	_USUAL._once(head, "lands", fall >= 1.0, "res://assets/audio/battle/Toon_bodyfall_synergy.ogg")
	var hop := absf(sin(since * 8.0)) * exp(-since * 2.4) * 2.4
	head.global_transform = Transform3D((Basis(Vector3.UP, -0.45 + (1.0 - fall) * 7.0 + sin(since * 1.6) * 0.3) * Basis(Vector3.BACK, 0.2 * sin(since * 6.0) * exp(-since))).scaled(Vector3.ONE * 1.25), at + Vector3.UP * (30.0 * (1.0 - fall * fall) + hop))
