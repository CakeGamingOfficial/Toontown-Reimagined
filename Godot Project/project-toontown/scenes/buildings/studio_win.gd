extends RefCounted

## What the Toons see when the Metronome is beaten. His tape machine spins faster and faster,
## the reels fly off, and every laugh he stole pours out of it. Then a sign with OFF THE BEAT!
## on it drops down over the scraps where he stood, and the laughs bounce around it.
##
## props is the "win" list of boss_places.gd: two reels, the sign, and nine laughs.

const _SCRAPS := preload("res://scenes/battle/cog_scraps.gd")
const _SFX := "res://assets/audio/sfx/"
const _LAUGH := "res://assets/audio/emotes/laugh.ogg"
## The middle of the two reels on the tape machine, from the middle of the room.
const _MACHINE := Vector3(27.0, 11.0, 8.0)
const _REEL_GAP := 4.6
const _FACE := -PI * 0.5
const _BREAK := 1.5
const _CUT := 3.4
const _DROP := 3.9
const _SPOT := Vector3(0.0, 0.0, -4.0)


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, delta: float) -> void:
	var at := room.global_position
	for index: int in 2:
		_pose_reel(props[index], at, float(index * 2 - 1), age)
	_pose_sign(props[2], at, age)
	for index: int in 9:
		if age < _CUT:
			_pour(props[3 + index], at, index, age)
		else:
			_bounce(props[3 + index], at, index, age)
	_once(props[0], "spin", age >= 0.2, "res://assets/audio/battle/incoming_whistleALT.ogg")
	_once(props[0], "break", age >= _BREAK, _SFX + "MG_cannon_hit_dirt.ogg")
	_once(props[0], "laugh", age >= _BREAK + 0.15, _LAUGH)
	_once(props[0], "again", age >= _DROP + 0.7, _LAUGH)
	if _once(props[0], "sign", age >= _DROP, _SFX + "SZ_MM_cymbal.ogg"):
		var scraps := _SCRAPS.new()
		room.add_child(scraps)
		scraps.throw(26, at + _SPOT + Vector3.UP * 0.6, at.y, "p", 9.0, 16.0, 1.15, 8.0)
		props.append(scraps)
	if props.size() > 12:
		props[12].call("tick", delta)
	_aim(camera, at, age)


static func _pose_reel(reel: Node3D, at: Vector3, side: float, age: float) -> void:
	var spin := age * age * 9.0
	var spot := at + _MACHINE + Vector3(0.0, 0.0, side * _REEL_GAP)
	var shake := clampf((age - 0.6) / (_BREAK - 0.6), 0.0, 1.0) * 0.25
	spot += Vector3(-shake * absf(sin(age * 60.0)), sin(age * 73.0) * shake, 0.0)
	var tumble := 0.0
	if age > _BREAK:
		# Off the machine, and rolling over the floor.
		var free := age - _BREAK
		spot = at + _MACHINE + Vector3(-13.0 * free, 7.0 * free - 13.0 * free * free, side * (_REEL_GAP + 7.0 * free))
		spot.y = maxf(spot.y, at.y + 4.1)
		tumble = side * free * 0.7
	reel.visible = age < _CUT
	reel.global_transform = Transform3D(Basis(Vector3.UP, _FACE + tumble) * Basis(Vector3.BACK, -side * spin), spot)


## The laughs shoot out of the machine at the Toons.
static func _pour(laugh: Node3D, at: Vector3, index: int, age: float) -> void:
	var free := age - _BREAK - index * 0.13
	laugh.visible = free > 0.0
	if free <= 0.0:
		return
	var way := Vector3(-11.0 - (index % 3) * 2.0, 3.5 + (index % 4) * 1.6, ((index * 4) % 9 - 4) * 1.9)
	var spot := at + _MACHINE + way * free + Vector3.DOWN * 4.0 * free * free
	var size := minf(free * 4.0, 1.0) * (0.85 + (index % 3) * 0.2)
	laugh.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, _FACE + 0.35 + sin(age * 5.0 + index) * 0.3, sin(age * 8.0 + index * 2.0) * 0.35)).scaled(Vector3.ONE * size), spot)


## They hop up and down around the sign, one after the other.
static func _bounce(laugh: Node3D, at: Vector3, index: int, age: float) -> void:
	var side := float(index - 4)
	var free := maxf(age - _CUT - absf(side) * 0.12, 0.0)
	var hop := absf(sin(free * 4.6 + index * 0.9))
	var squash := 1.0 + (1.0 - hop) * 0.12
	var near := absf(side) * 0.35
	laugh.visible = free > 0.0
	var spot := at + _SPOT + Vector3(side * 3.9, 1.3 + hop * 2.4, 1.0 + near + float(index % 2) * 1.5)
	laugh.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, -side * 0.06, sin(free * 4.6 + index) * 0.16)).scaled(Vector3(squash, 1.0 / squash, 1.0) * 0.72 * clampf(free * 5.0, 0.01, 1.0)), spot)


## The sign drops on its ropes, and swings until it hangs still.
static func _pose_sign(board: Node3D, at: Vector3, age: float) -> void:
	board.visible = age >= _CUT
	var fall := clampf((age - _CUT) / (_DROP - _CUT), 0.0, 1.0)
	var into := maxf(age - _DROP, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 14.0) * 0.8
	var lean := 0.12 * exp(-into * 0.9) * cos(into * 5.0) if into > 0.0 else 0.12
	board.global_transform = Transform3D(Basis(Vector3.BACK, lean), at + _SPOT + Vector3(0.0, lerpf(22.0, 9.0, fall * fall) + bob, 0.0))


static func _aim(camera: Camera3D, at: Vector3, age: float) -> void:
	if age < _CUT:
		var jolt := exp(-maxf(age - _BREAK, 0.0) * 5.0) * 0.4 if age >= _BREAK else 0.0
		camera.global_position = at + Vector3(4.0 - 13.0 * smoothstep(_BREAK - 0.1, _BREAK + 0.7, age), 7.4, 9.5) + Vector3(0.0, sin(age * 71.0), sin(age * 57.0)) * jolt
		camera.look_at(at + _MACHINE + Vector3(0.0, -2.0, 0.0), Vector3.UP)
		camera.fov = 52.0
		return
	var into := age - _CUT
	var bump := exp(-maxf(age - _DROP, 0.0) * 5.0) * 0.25 if age >= _DROP else 0.0
	camera.global_position = at + Vector3(2.4 - into * 0.5, 5.6, 21.0 - into * 0.3) + Vector3(sin(age * 63.0), sin(age * 71.0), 0.0) * bump
	camera.look_at(at + _SPOT + Vector3(0.0, 5.9, 0.0), Vector3.UP)
	camera.fov = 54.0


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
