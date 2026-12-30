extends RefCounted

## What the Toons see when the Abominable Lawbot is beaten. Three jokes that were kept as
## evidence crack their ice one after the other, and all of the jokes jump out. CASE DISMISSED!
## comes down over them, with the two halves of his gavel and the bark that was frozen inside it.
##
## props is the "win" list of boss_places.gd: the banner, the bark, the top and the handle of the
## gavel, three blocks of ice, six jokes, and six snowflakes.

const _USUAL := preload("res://scenes/buildings/night_win.gd")
const _SFX := "res://assets/audio/sfx/"
const _SPOT := Vector3(0.0, 0.0, -7.0)
const _BLOCK := 4
const _JOKE := 7
const _FLAKE := 13
const _FLAKES := 6
const _BANNER := 2.3
## When each block cracks, and where it stands.
const _CRACKS: Array[float] = [0.7, 1.2, 1.7]
const _STANDS: Array[Vector3] = [Vector3(-7.2, 0.0, 0.0), Vector3(7.2, 0.0, 0.0), Vector3(0.0, 0.0, -1.0)]
const _SIZE := 1.35


## age is how long the scene has been going.
static func pose(room: Node3D, props: Array[Node3D], camera: Camera3D, age: float, _delta: float) -> void:
	var at := room.global_position
	var spot := at + _SPOT
	_pose_banner(props[0], spot, age)
	_USUAL._float_down(props[1], spot + Vector3(-5.6, 2.6, 6.6), 2.0, age, 1.0, 0.25)
	_USUAL._float_down(props[2], spot + Vector3(5.2, 1.5, 6.6), 2.3, age, 0.9, -0.5)
	_USUAL._float_down(props[3], spot + Vector3(7.0, 2.0, 5.8), 2.6, age, 0.9, 0.4)
	for index: int in _CRACKS.size():
		_pose_block(room, props[_BLOCK + index], spot + _STANDS[index], index, age)
		for more: int in 2:
			_pose_joke(props[_JOKE + index + more * 3], spot + _STANDS[index], index, more, age)
	for index: int in _FLAKES:
		_pose_flake(props[_FLAKE + index], spot, index, age)
	_USUAL._once(props[0], "win", age >= _BANNER, _SFX + "MG_pairing_all_matched.ogg")
	_USUAL._once(props[0], "cheer", age >= _BANNER + 0.3, _SFX + "KART_Applause_3.ogg")
	camera.global_position = at + Vector3(-2.5 + age * 0.4, 6.0, 19.0 - age * 0.25)
	camera.look_at(spot + Vector3(0.0, 7.4, 0.0), Vector3.UP)
	camera.fov = 58.0


static func _pose_banner(banner: Node3D, spot: Vector3, age: float) -> void:
	var fall := clampf((age - _BANNER) / 0.7, 0.0, 1.0)
	var into := maxf(age - _BANNER - 0.7, 0.0)
	var bob := exp(-into * 3.0) * sin(into * 13.0) * 0.7
	banner.global_transform = Transform3D(Basis(Vector3.BACK, 0.04 * exp(-into * 0.8) * cos(into * 4.0)), spot + Vector3(0.0, lerpf(36.0, 13.4, fall * fall) + bob, 0.0))


## It shakes harder and harder, and then it is gone.
static func _pose_block(room: Node3D, block: Node3D, at: Vector3, index: int, age: float) -> void:
	var left := _CRACKS[index] - age
	block.visible = left > 0.0
	if block.visible:
		var shake := sin(age * 52.0) * 0.07 * clampf(1.0 - left * 1.6, 0.0, 1.0)
		block.global_transform = Transform3D(Basis.from_euler(Vector3(0.0, 0.3 - 0.3 * index, shake)).scaled(Vector3.ONE * _SIZE), at)
		return
	if _USUAL._once(block, "cracked", true, ""):
		_USUAL._once(room, "glass%d" % index, true, "res://assets/audio/battle/AA_sound_Opera_Singer_Cog_Glass.ogg")
		_USUAL._once(room, "horn%d" % index, true, "res://assets/audio/battle/AA_sound_bikehorn.ogg" if index == 1 else _SFX + "GUI_balloon_popup.ogg")
		room.get_tree().call_group("snow_show", "puff", at + Vector3.UP * 2.0, 70)


## A joke jumps out, lands, and can't stop hopping. The second one goes over to the side.
static func _pose_joke(joke: Node3D, at: Vector3, index: int, more: int, age: float) -> void:
	var since := age - _CRACKS[index] - more * 0.12
	joke.visible = since > 0.0
	if since <= 0.0:
		return
	var along := clampf(since / 0.8, 0.0, 1.0)
	var way := 0.0 if more == 0 else (3.6 if index == 0 else -3.6)
	if index == 2:
		way = -2.0 if more == 0 else 2.0
	var hop := sin(along * PI) * 6.5 if along < 1.0 else absf(sin((since - 0.8) * (5.0 + index * 0.4 + more * 0.3))) * 1.5
	var turn := along * TAU * 2.0 if along < 1.0 else sin(since * 4.0) * 0.5
	joke.global_transform = Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.BACK, sin(since * 7.0 + index) * 0.18)).scaled(Vector3.ONE * _USUAL._pop(since) * 1.5), at + Vector3(way * along, hop, 1.6 * along))


static func _pose_flake(flake: Node3D, spot: Vector3, index: int, age: float) -> void:
	var fall := fmod(age * 0.16 + index * 0.171, 1.0)
	var side := float((index * 3) % _FLAKES) / float(_FLAKES - 1) * 26.0 - 13.0
	flake.global_transform = Transform3D(Basis.from_euler(Vector3(age * 0.9 + index, age * 1.3, 0.0)).scaled(Vector3.ONE * 0.8), spot + Vector3(side + sin(age + index) * 1.2, 17.0 - fall * 19.0, 3.0 - (index % 3) * 2.0))
