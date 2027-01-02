extends Node3D

## A belt that brings lost things, for ever, because nobody ever comes for them. The Hideout has one
## outside and one inside. The things come from hideout_front_bits.glb.

const _SOUND := "res://assets/cog_hq/audio/CHQ_FACT_conveyor_belt.ogg"
const _THINGS := "res://assets/cog_nation/hideout_front_bits.glb"
const _SPEED := 9.0
## How far apart the things lie, and how many kinds there are.
const _GAP := 17.0
const _KINDS := 8
## How far off it is still heard and the things on it are still drawn.
const _HEARD := 130.0
const _SIGHT := 900.0

## How loud it is from right beside it.
var loud := -16.0

var _path := PackedVector3Array()
var _along := PackedFloat32Array()
var _riders: Array[Node3D] = []
var _hum: AudioStreamPlayer


## points: [x, y, z] for the start, each bend and the end.
func lay(points: Array) -> void:
	var run := 0.0
	for point: Array in points:
		var at := Vector3(point[0], point[1], point[2])
		if not _path.is_empty():
			run += at.distance_to(_path[_path.size() - 1])
		_path.append(at)
		_along.append(run)
	var packed := load(_THINGS) as PackedScene
	if _path.size() < 2 or packed == null:
		return
	var things := packed.instantiate() as Node3D
	for index: int in maxi(int(run / _GAP), 1):
		var rider := (things.find_child("Ride%d" % (index % _KINDS), true, false) as Node3D).duplicate() as Node3D
		for part: Node in [rider] + rider.find_children("*", "MeshInstance3D", true, false):
			if part is GeometryInstance3D:
				(part as GeometryInstance3D).visibility_range_end = _SIGHT
		add_child(rider)
		_riders.append(rider)
	things.free()
	_hum = ToonAudio.effect_player()
	_hum.stream = ToonAudio.stream(_SOUND)
	add_child(_hum)
	_hum.finished.connect(_hum.play)


func work(age: float, camera: Camera3D) -> void:
	if _riders.is_empty():
		return
	var whole := _along[_along.size() - 1]
	var step := whole / float(_riders.size())
	for index: int in _riders.size():
		var far := fposmod(age * _SPEED + float(index) * step, whole)
		var bend := 1
		while bend < _along.size() - 1 and _along[bend] < far:
			bend += 1
		var from := _path[bend - 1]
		var way := _path[bend] - from
		_riders[index].position = from + way * (far - _along[bend - 1]) / maxf(_along[bend] - _along[bend - 1], 0.01)
		_riders[index].rotation.y = atan2(way.x, way.z) + float(index * 7 % 5 - 2) * 0.22
	_hear(camera)


func _hear(camera: Camera3D) -> void:
	if camera == null or _hum.stream == null:
		return
	var far := to_local(camera.global_position).distance_to(_path[0])
	if far > _HEARD:
		_hum.stop()
		return
	_hum.volume_db = loud - 20.0 * far / _HEARD
	if not _hum.playing:
		_hum.play()
