extends RefCounted

## What the Toons see when the Branch Manager is beaten. His empty chair comes to a stop, a green
## sprout grows out of the seat, and his bird lands on the back of it and takes over. Acorns rain,
## HE'S BEEN LET GO! comes down, and at the very end so does the saw.
##
## props is the "win" list of boss_places.gd: the banner, the chair, the sprout, the bird, the
## piece of the blueprint, the briefcase, the saw, and sixteen acorns.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _SFX := "res://assets/audio/sfx/"
const _SPOT := Vector3(0.0, 0.0, -7.0)
const _ACORN := 7
const _SPROUTS := 1.1
const _BIRD := 2.0
const _BANNER := 2.6
const _SAW := 4.3
const _CHAIR := 0.8
const _SEAT := 3.85
const _BACK := 10.1


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, _delta: float) -> void:
	var at := room.global_position
	var spot := at + _SPOT
	if _USUAL._once(props[1], "chair", true, "res://assets/audio/battle/AA_drop_boat_miss.ogg"):
		# This is the same chair, so the other one can't still be at his desk.
		var show := room.get_tree().get_first_node_in_group("timber_show")
		if show != null:
			(show.call("chair") as Node3D).visible = false
			show.call("burst", spot + Vector3.UP, 60, 3.0)
	var turn := -5.2 * exp(-age * 1.6)
	props[1].global_transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * _CHAIR), spot)
	_pose_sprout(props[2], spot + Vector3(0.0, _SEAT * _CHAIR, 0.35), turn, age)
	_pose_bird(props[3], spot + Vector3(0.0, _BACK * _CHAIR, -0.3), age)
	_pose_banner(props[0], spot, age)
	_USUAL._float_down(props[4], spot + Vector3(-5.4, 2.5, 6.6), 2.2, age, 1.0, 0.25)
	_USUAL._float_down(props[5], spot + Vector3(5.4, 1.2, 6.2), 2.6, age, 1.0, -0.35)
	_pose_saw(props[6], spot + Vector3(9.0, 0.0, 2.0), age)
	for index: int in props.size() - _ACORN:
		_pose_acorn(props[_ACORN + index], spot, index, age)
	_USUAL._once(props[0], "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(props[0], "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	camera.global_position = at + Vector3(-2.5 + age * 0.4, 6.0, 19.0 - age * 0.25)
	camera.look_at(spot + Vector3(0.0, 7.6, 0.0), Vector3.UP)
	camera.fov = 58.0


static func _pose_banner(banner: Node3D, spot: Vector3, age: float) -> void:
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.global_transform = Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)), spot + Vector3(0.0, lerpf(38.0, 15.0, fall * fall) + bob, -1.0))


static func _pose_sprout(sprout: Node3D, at: Vector3, turn: float, age: float) -> void:
	var since := age - _SPROUTS
	sprout.visible = since > 0.0
	_USUAL._once(sprout, "pop", since > 0.0, _SFX + "GUI_balloon_popup.ogg")
	var grown := clampf(since / 0.9, 0.0, 1.0)
	var size := maxf(grown * (1.0 + 0.4 * sin(grown * PI)), 0.01)
	sprout.global_transform = Transform3D((Basis(Vector3.UP, turn + age * 0.3) * Basis(Vector3.BACK, sin(age * 2.6) * 0.12)).scaled(Vector3.ONE * size), at)


## Down it comes from the side, and it hops once when it lands. Then it looks over its office.
static func _pose_bird(bird: Node3D, at: Vector3, age: float) -> void:
	var along := clampf((age - _BIRD + 0.9) / 0.9, 0.0, 1.0)
	bird.visible = along > 0.0
	var since := maxf(age - _BIRD, 0.0)
	var from := at + Vector3(-16.0, 9.0, 4.0)
	var hop := absf(sin(since * 7.0)) * exp(-since * 2.2) * 0.9
	_USUAL._once(bird, "lands", age >= _BIRD, _SFX + "MG_pairing_jumping_signal.ogg")
	var flap := sin(age * 34.0) * 0.16 * (1.0 - along)
	var look := sin(since * 1.7) * 0.5 if since > 0.8 else 0.0
	bird.global_transform = Transform3D((Basis(Vector3.UP, lerpf(1.1, look, smoothstep(0.7, 1.0, along))) * Basis(Vector3.BACK, flap)).scaled(Vector3.ONE * 0.95), from.lerp(at, 1.0 - pow(1.0 - along, 2.0)) + Vector3.UP * hop)


## Every acorn falls, bounces twice, and falls again somewhere else.
static func _pose_acorn(acorn: Node3D, spot: Vector3, index: int, age: float) -> void:
	var clock := age * 0.55 - 0.1 - fmod(index * 0.377, 1.0)
	acorn.visible = clock > 0.0
	if clock <= 0.0:
		return
	var turn := floori(clock)
	var part := fmod(clock, 1.0)
	var side := fmod(index * 0.618 + turn * 0.37, 1.0) * 28.0 - 14.0
	var near := fmod(index * 0.414 + turn * 0.61, 1.0) * 9.0 - 1.0
	var high := 21.0 * (1.0 - pow(part / 0.5, 2.0)) if part < 0.5 else (4.2 * (1.0 - pow((part - 0.68) / 0.18, 2.0)) if part < 0.86 else 1.2 * (1.0 - pow((part - 0.93) / 0.07, 2.0)))
	acorn.global_transform = Transform3D(Basis.from_euler(Vector3(clock * 9.0 + index, index, clock * 6.0)).scaled(Vector3.ONE * 0.95), spot + Vector3(side, maxf(high, 0.0) + 0.6, near))


## It has been falling ever since he let it go. It sticks in the floor, and wobbles.
static func _pose_saw(blade: Node3D, at: Vector3, age: float) -> void:
	var fall := clampf((age - _SAW) / 0.35, 0.0, 1.0)
	blade.visible = fall > 0.0
	_USUAL._once(blade, "whistle", age >= _SAW - 0.9, "res://assets/audio/battle/incoming_whistleALT.ogg")
	_USUAL._once(blade, "sticks", fall >= 1.0, "res://assets/audio/battle/AA_drop_flowerpot.ogg")
	var since := maxf(age - _SAW - 0.35, 0.0)
	blade.global_transform = Transform3D((Basis(Vector3.BACK, 0.22 + sin(since * 30.0) * 0.16 * exp(-since * 2.2)) * Basis(Vector3.RIGHT, PI)).scaled(Vector3.ONE * 1.2), at + Vector3.UP * lerpf(34.0, 3.6, fall))
