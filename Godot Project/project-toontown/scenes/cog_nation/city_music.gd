extends Node

## The music of the Cog Nation city: one march for all of it, and a part for every district that
## comes in over it the closer a Toon gets. They are one stream, so they never drift apart, and
## whoever stops or starts the music of a neighborhood need not know about it.
## tools/cog_nation_music/city_march.py writes the files.

const _FILES := "res://assets/cog_nation/music/%s.ogg"
const _MARCH := "city_march"
## Each district's part, where its middle is, and how loud it may get.
const _PARTS: Array[Array] = [
	["over_sellbot", Vector2(-1222.0, -445.0), 0.95],
	["over_cashbot", Vector2(-610.0, -1148.0), 1.0],
	["over_lawbot", Vector2(610.0, -1148.0), 0.8],
	["over_bossbot", Vector2(1222.0, -445.0), 0.7],
	["over_protobot", Vector2(1148.0, 610.0), 0.9],
]
## A part is at its loudest this near to the middle of its district, and gone this far off.
const _NEAR := 300.0
const _FAR := 760.0
const _SILENT := -60.0
## How much of the way a part goes to where it should be in a second.
const _EASE := 1.4

var _song: AudioStreamSynchronized
var _loud := PackedFloat32Array()


func _ready() -> void:
	_song = AudioStreamSynchronized.new()
	_song.stream_count = _PARTS.size() + 1
	var names: Array[String] = [_MARCH]
	for part: Array in _PARTS:
		names.append(String(part[0]))
		_loud.append(0.0)
	for index: int in names.size():
		var stream := ToonAudio.stream(_FILES % names[index]) as AudioStreamOggVorbis
		if stream == null:
			# The tune of the neighborhood goes on without it.
			queue_free()
			return
		stream.loop = true
		_song.set_sync_stream(index, stream)
		_song.set_sync_stream_volume(index, 0.0 if index == 0 else _SILENT)
	# The neighborhood makes its player once everything in it is ready.
	_take_over.call_deferred()


func _take_over() -> void:
	var player := _find_host().get_node_or_null("NeighborhoodMusic") as AudioStreamPlayer
	if player == null:
		queue_free()
		return
	var playing := player.playing
	player.stream = _song
	if playing:
		player.play()


func _find_host() -> Node:
	return get_parent().get_parent()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := Vector2(camera.global_position.x, camera.global_position.z)
	for index: int in _PARTS.size():
		var away := at.distance_to(_PARTS[index][1] as Vector2)
		var want := (1.0 - smoothstep(_NEAR, _FAR, away)) * float(_PARTS[index][2])
		if is_equal_approx(_loud[index], want):
			continue
		_loud[index] = move_toward(lerpf(_loud[index], want, 1.0 - exp(-delta * _EASE)), want, delta * 0.02)
		_song.set_sync_stream_volume(index + 1, maxf(linear_to_db(_loud[index]), _SILENT))
