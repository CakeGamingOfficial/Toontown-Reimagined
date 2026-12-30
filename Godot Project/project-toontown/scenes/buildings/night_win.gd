extends RefCounted

## What the Toons see when the Night Auditor is beaten. The Z's he collected float back out,
## a giant alarm clock bounces in and wakes up all of Dreamland, GOOD MORNING! rolls down over
## it, and what he was carrying lands in front: his ledger with the blueprint piece on it, and
## a bill that was never paid.
##
## props is the "win" list of boss_places.gd: the banner, the clock, the ledger, the blueprint
## piece, the bill for the pens, three sheep, and seven Z's.

const _SCRAPS := preload("res://scenes/battle/cog_scraps.gd")
const _SFX := "res://assets/audio/sfx/"
const _LINES := "res://assets/buildings/boss/blueprint_lines.png"
const _SPOT := Vector3(0.0, 0.0, -7.0)
const _LANDS := 0.8
const _RINGS := 1.5
const _BANNER := 2.0
const _SHEEP := 5
const _Z := 8
const _Z_COUNT := 7


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, delta: float) -> void:
	var at := room.global_position
	_pose_clock(props[1], at, age)
	_pose_banner(props[0], at, age)
	_float_down(props[2], at + _SPOT + Vector3(-6.0, 1.9, 5.4), 1.0, age, 0.9, 0.35)
	_float_down(props[3], at + _SPOT + Vector3(-5.7, 5.0, 6.2), 1.5, age, 1.0, PI * 0.5 + 0.3)
	_float_down(props[4], at + _SPOT + Vector3(6.0, 2.9, 5.4), 2.0, age, 1.0, 0.3)
	for index: int in 3:
		_pose_sheep(props[_SHEEP + index], at, index, age)
	for index: int in _Z_COUNT:
		_pose_z(props[_Z + index], at, index, age)
	_once(props[0], "land", age >= _LANDS, "res://assets/audio/battle/AA_drop_bigweight.ogg")
	_once(props[0], "ring", age >= _RINGS, _SFX + "telephone_ring.ogg")
	_once(props[0], "wake", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_once(props[0], "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	if _once(props[0], "scraps", age >= _LANDS, ""):
		var scraps := _SCRAPS.new()
		room.add_child(scraps)
		scraps.throw(24, at + _SPOT + Vector3.UP * 0.6, at.y, "m", 9.0, 16.0, 1.15, 8.0)
		props.append(scraps)
	if _once(props[0], "drawn", true, ""):
		_draw_plan(props[3])
	if props.size() > _Z + _Z_COUNT:
		props[_Z + _Z_COUNT].call("tick", delta)
	_aim(camera, at, age)


## The blueprint piece is plain blue, so the plan is drawn on the side that faces the Toons.
static func _draw_plan(piece: Node3D) -> void:
	var plan := Sprite3D.new()
	plan.texture = load(_LINES) as Texture2D
	plan.pixel_size = 2.55 / 512.0
	plan.double_sided = false
	plan.shaded = false
	plan.position = Vector3(-0.06, 0.0, 0.03)
	plan.rotation.y = -PI * 0.5
	piece.add_child(plan)


static func _pose_clock(clock: Node3D, at: Vector3, age: float) -> void:
	var fall := clampf(age / _LANDS, 0.0, 1.0)
	var into := maxf(age - _LANDS, 0.0)
	var bounce := absf(sin(into * 7.0)) * exp(-into * 4.0) * 2.4
	# It rings in bursts, hopping from one foot to the other.
	var ringing := 1.0 if age > _RINGS and fmod(age - _RINGS, 1.6) < 1.15 else 0.0
	var tilt := sin(age * 38.0) * 0.07 * ringing
	bounce += absf(sin(age * 19.0)) * 0.3 * ringing
	clock.global_transform = Transform3D(Basis(Vector3.BACK, tilt).scaled(Vector3.ONE * 1.05), at + _SPOT + Vector3.UP * (lerpf(34.0, 0.0, fall * fall) + bounce))


static func _pose_banner(banner: Node3D, at: Vector3, age: float) -> void:
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.global_transform = Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)), at + _SPOT + Vector3(0.0, lerpf(36.0, 14.6, fall * fall) + bob, 0.0))


static func _float_down(prop: Node3D, to: Vector3, when: float, age: float, size: float, turn: float) -> void:
	var fall := clampf((age - when) / 2.2, 0.0, 1.0)
	var sway := (1.0 - fall) * 1.5
	prop.visible = age > when
	var bob := sin(age * 2.0 + when) * 0.12 if fall >= 1.0 else 0.0
	prop.global_transform = Transform3D(Basis.from_euler(Vector3(sin(age * 2.3) * sway * 0.35, turn, sin(age * 1.9) * sway * 0.3)).scaled(Vector3.ONE * size), to + Vector3(sin(age * 2.3) * sway, (1.0 - fall) * 13.0 + bob, 0.0))


## The sheep he was counting go home, one hop at a time. They face -X.
static func _pose_sheep(sheep: Node3D, at: Vector3, index: int, age: float) -> void:
	var since := age - 2.6 - index * 0.75
	sheep.visible = since > 0.0
	if since <= 0.0:
		return
	var hop := absf(sin(since * 5.2))
	sheep.global_transform = Transform3D(Basis(Vector3.BACK, cos(since * 5.2) * 0.16).scaled(Vector3.ONE * 0.85), at + _SPOT + Vector3(23.0 - since * 11.0, hop * 2.6, -4.5))


static func _pose_z(letter: Node3D, at: Vector3, index: int, age: float) -> void:
	var since := age - 0.3 - index * 0.4
	letter.visible = since > 0.0 and since < 4.6
	if not letter.visible:
		return
	var size := _pop(since) * (0.55 + 0.16 * (index % 4)) * clampf((4.6 - since) * 3.0, 0.02, 1.0)
	var side := float((index * 3) % 7 - 3) * 3.4
	letter.global_transform = Transform3D(Basis(Vector3.BACK, sin(since * 2.0 + index) * 0.3).scaled(Vector3.ONE * size), at + _SPOT + Vector3(side + sin(since * 1.7 + index) * 1.3, 1.5 + since * 4.4, 1.0))


## Grows a little too big, and settles.
static func _pop(since: float) -> float:
	var grown := clampf(since / 0.3, 0.0, 1.0)
	return maxf(grown * (1.0 + sin(grown * PI) * 0.5), 0.01)


static func _aim(camera: Camera3D, at: Vector3, age: float) -> void:
	var bump := exp(-(age - _LANDS) * 5.0) * 0.35 if age >= _LANDS else 0.0
	camera.global_position = at + Vector3(-2.5 + age * 0.4, 6.4, 20.0 - age * 0.25) + Vector3(sin(age * 63.0), sin(age * 71.0), 0.0) * bump
	camera.look_at(at + _SPOT + Vector3(0.0, 8.0, 0.0), Vector3.UP)
	camera.fov = 58.0


## Plays a sound the first time this is due, and says whether that was now.
static func _once(owner: Node3D, id: String, due: bool, sound: String) -> bool:
	var key := "win_" + id
	if not due or owner.has_meta(key):
		return false
	owner.set_meta(key, true)
	if sound == "":
		return true
	var player := ToonAudio.effect_player()
	player.stream = load(sound) as AudioStream
	owner.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return true
