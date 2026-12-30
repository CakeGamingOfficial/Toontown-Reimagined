extends RefCounted

## What the Toons see when the Critic is beaten. A banner with his new opinion of them rolls
## down over the spot where he stood, the stars they earned pop out one by one, and the crowd
## throws roses until the picture is over.
##
## props is the "win" list of boss_places.gd: the banner, five stars, and nine roses.

const _SCRAPS := preload("res://scenes/battle/cog_scraps.gd")
const _SFX := "res://assets/audio/sfx/"
const _SPOT := Vector3(0.0, 0.0, -6.0)
const _DROP := 0.9
const _STARS_FROM := 1.7
const _STAR_GAP := 0.38
const _STAR_COUNT := 5
const _ROSES_FROM := 6


## age is how long the scene has been going, and stars is how many the Toons earned.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, delta: float, stars: int) -> void:
	var at := room.global_position
	_pose_banner(props[0], at, age)
	for index: int in _STAR_COUNT:
		_pose_star(props[1 + index], at, index, stars, age)
	for index: int in range(_ROSES_FROM, _ROSES_FROM + 9):
		_pose_rose(props[index], at, index - _ROSES_FROM, age)
	_once(props[0], "crowd", age >= 0.1, _SFX + "KART_Applause_4.ogg")
	_once(props[0], "more", age >= 4.2, _SFX + "KART_Applause_3.ogg")
	for index: int in stars:
		_once(props[0], "star%d" % index, age >= _STARS_FROM + index * _STAR_GAP, "res://assets/audio/battle/SA_writeoff_ding_only.ogg")
	if _once(props[0], "land", age >= _DROP, _SFX + "SZ_MM_cymbal.ogg"):
		var scraps := _SCRAPS.new()
		room.add_child(scraps)
		scraps.throw(26, at + _SPOT + Vector3.UP * 0.6, at.y, "l", 9.0, 16.0, 1.15, 8.0)
		props.append(scraps)
		var beans := Label3D.new()
		beans.font = ToonGui.font()
		beans.text = "%d jellybeans!" % (stars * 10)
		beans.font_size = 120
		beans.outline_size = 34
		beans.outline_modulate = Color(0.24, 0.06, 0.26)
		beans.modulate = Color(1.0, 0.87, 0.3)
		beans.pixel_size = 0.012
		room.add_child(beans)
		props.append(beans)
	if props.size() > _ROSES_FROM + 9:
		props[_ROSES_FROM + 9].call("tick", delta)
		var beans := props[_ROSES_FROM + 10] as Label3D
		var into := age - _STARS_FROM - stars * _STAR_GAP - 0.2
		beans.visible = into > 0.0
		beans.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * _pop(into)), at + _SPOT + Vector3(0.0, 4.9, 3.0))
	_aim(camera, at, age)


## Grows a little too big, and settles.
static func _pop(since: float) -> float:
	var grown := clampf(since / 0.3, 0.0, 1.0)
	return maxf(grown * (1.0 + sin(grown * PI) * 0.5), 0.01)


static func _pose_banner(banner: Node3D, at: Vector3, age: float) -> void:
	var fall := clampf(age / _DROP, 0.0, 1.0)
	var into := maxf(age - _DROP, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	var lean := 0.05 * exp(-into * 0.8) * cos(into * 4.0)
	banner.global_transform = Transform3D(Basis(Vector3.BACK, lean), at + _SPOT + Vector3(0.0, lerpf(34.0, 13.6, fall * fall) + bob, 0.0))


static func _pose_star(star: Node3D, at: Vector3, index: int, stars: int, age: float) -> void:
	var since := age - _STARS_FROM - index * _STAR_GAP
	star.visible = index < stars and since > 0.0
	if not star.visible:
		return
	var spot := at + _SPOT + Vector3((index - (stars - 1) * 0.5) * 3.6, 7.6 + sin(age * 3.0 + index) * 0.25, 1.5)
	star.global_transform = Transform3D(Basis(Vector3.UP, sin(age * 2.4 + index * 0.7) * 0.4 + (1.0 - clampf(since / 0.5, 0.0, 1.0)) * TAU).scaled(Vector3.ONE * _pop(since) * 3.0), spot)


## Out of the seats on the right, over the floor, and there they stay.
static func _pose_rose(rose: Node3D, at: Vector3, index: int, age: float) -> void:
	var since := age - 1.1 - index * 0.42
	rose.visible = since > 0.0
	if since <= 0.0:
		return
	var from := Vector3(20.0 + (index % 3) * 5.0, 4.0 + (index % 3) * 2.0, float((index * 5) % 9) * 2.6 - 2.0)
	var to := _SPOT + Vector3(float((index * 4) % 9 - 4) * 2.1, 0.35, 3.5 + float((index * 7) % 5) * 1.3)
	var along := minf(since / 1.15, 1.0)
	var spin := along * (7.0 + index)
	rose.global_transform = Transform3D(Basis.from_euler(Vector3(PI * 0.5, spin, 0.0)).scaled(Vector3.ONE * 1.3), at + from.lerp(to, along) + Vector3.UP * sin(along * PI) * 5.0)


static func _aim(camera: Camera3D, at: Vector3, age: float) -> void:
	var bump := exp(-maxf(age - _DROP, 0.0) * 5.0) * 0.25 if age >= _DROP else 0.0
	camera.global_position = at + Vector3(-3.0 + age * 0.45, 6.6, 19.5 - age * 0.25) + Vector3(sin(age * 63.0), sin(age * 71.0), 0.0) * bump
	camera.look_at(at + _SPOT + Vector3(0.0, 8.6, 0.0), Vector3.UP)
	camera.fov = 58.0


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
