extends RefCounted

## What the Toons see when the Groundbreaker is beaten. A giant rubber stamp comes down on
## his plan of the new road and leaves GROUND BROKEN! on it. Then the floor of the dig splits
## open where he stood, and daisies burst up through his scraps.
##
## props is the "win" list of boss_places.gd: the ink, the stamp, the crack, three bunches of
## flowers for under the plan and three for the crack.

const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _SCRAPS := preload("res://scenes/battle/cog_scraps.gd")
const _SFX := "res://assets/audio/sfx/"
const _THUD := "res://assets/audio/battle/SA_rubber_stamp.ogg"
## The middle of the plan on the wall, from the middle of the room, and the way it faces.
const _PLAN := Vector3(27.9, 6.6, 8.0)
const _FACE := -PI * 0.5
const _TILT := 0.09
const _HIT := 1.05
const _LIFT := 1.45
const _CUT := 3.2
const _BURST := 3.8
const _SPLIT := Vector3(0.0, 0.05, -4.0)


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, delta: float) -> void:
	var at := room.global_position
	_pose_stamp(at, props, age)
	for index in 3:
		var side := float(index - 1)
		_pop(props[3 + index], at + Vector3(26.2 + absf(side) * 0.6, 0.0, 8.0 + side * 6.4), 1.75 + absf(side) * 0.22, 0.85, side, age)
	var split := smoothstep(_BURST - 0.25, _BURST + 0.1, age)
	props[2].global_transform = Transform3D(Basis.from_scale(Vector3(split, maxf(split, 0.001), split).max(Vector3.ONE * 0.001) * 1.25), at + _SPLIT)
	for index in 3:
		var side := float(index - 1)
		_pop(props[6 + index], at + _SPLIT + Vector3(side * 2.7, 0.0, 0.9 - absf(side) * 1.6), _BURST + 0.12 + absf(side) * 0.25, 1.65 - absf(side) * 0.55, side * 0.9, age)
	_once(props[0], "stamp", age >= _HIT, _THUD)
	_once(props[0], "sprout", age >= 1.75, _SFX + "GUI_balloon_popup.ogg")
	if _once(props[0], "burst", age >= _BURST, _SFX + "MG_cannon_hit_dirt.ogg"):
		props.append(_burst(room, at + _SPLIT))
	if props.size() > 9:
		props[9].call("tick", delta)
	_aim(camera, at, age)


static func _pose_stamp(at: Vector3, props: Array[Node3D], age: float) -> void:
	var turn := Basis(Vector3.UP, _FACE) * Basis(Vector3.BACK, _TILT)
	props[0].visible = age >= _HIT
	props[0].global_transform = Transform3D(turn, at + _PLAN)
	# Down fast, held there a moment, and away again over the camera.
	var off := 1.0 - pow(clampf((age - 0.45) / (_HIT - 0.45), 0.0, 1.0), 3.0)
	if age > _LIFT:
		off = pow(clampf((age - _LIFT) / 0.6, 0.0, 1.0), 2.0)
	props[1].visible = age > 0.3 and age < _LIFT + 0.6
	props[1].global_transform = Transform3D(turn * Basis(Vector3.RIGHT, -off * 0.5), at + _PLAN + Vector3(-0.1 - off * 15.0, off * 13.0, 0.0))


## A bunch of flowers springs up, a little too tall at first.
static func _pop(flowers: Node3D, at: Vector3, when: float, size: float, turn: float, age: float) -> void:
	var into := age - when
	var grown := 0.001
	if into > 0.0:
		grown = 1.0 - exp(-into * 7.0) * cos(into * 13.0)
	var thin := 1.0 + (1.0 - grown) * 0.35
	var sway := sin(age * 2.1 + turn * 2.0) * 0.05
	flowers.visible = into > 0.0
	flowers.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, turn * 0.5, sway)).scaled(Vector3(grown * thin, grown, grown * thin).max(Vector3.ONE * 0.001) * size), at)


## The scraps join the props, so they are cleared away with them.
static func _burst(room: Node3D, at: Vector3) -> Node3D:
	var dirt := _GROUND.spray(room, at)
	dirt.amount = 60
	dirt.restart()
	var scraps := _SCRAPS.new()
	room.add_child(scraps)
	scraps.throw(26, at + Vector3.UP * 0.6, at.y, "s", 9.0, 16.0, 1.15, 8.0)
	return scraps


static func _aim(camera: Camera3D, at: Vector3, age: float) -> void:
	if age < _CUT:
		var shake := exp(-maxf(age - _HIT, 0.0) * 6.0) * 0.45 if age >= _HIT else 0.0
		camera.global_position = at + Vector3(8.5 + age * 0.5, 6.4, 9.5) + Vector3(0.0, sin(age * 71.0), sin(age * 57.0)) * shake
		camera.look_at(at + Vector3(28.0, 6.1, 8.0), Vector3.UP)
		camera.fov = 48.0
		return
	var into := age - _CUT
	var jolt := exp(-maxf(age - _BURST, 0.0) * 5.0) * 0.3 if age >= _BURST else 0.0
	camera.global_position = at + Vector3(3.2 - into * 0.5, 5.0 + into * 0.4, 12.5 - into * 0.25) + Vector3(sin(age * 63.0), sin(age * 71.0), 0.0) * jolt
	camera.look_at(at + _SPLIT + Vector3(0.0, 3.6, 0.0), Vector3.UP)
	camera.fov = 52.0


## Plays a sound the first time this is due, and says whether that was now.
static func _once(owner: Node3D, id: String, due: bool, sound: String) -> bool:
	var key := "win_" + id
	if not due or owner.has_meta(key):
		return false
	owner.set_meta(key, true)
	var player := ToonAudio.effect_player()
	player.stream = load(sound) as AudioStream
	owner.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return true
