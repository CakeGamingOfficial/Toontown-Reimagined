extends Node3D

## The water in the Wet Blanket's attic: the drips that never stop, the leak that makes them a
## downpour, the bath that hangs over the Toons, and every splash. The rules of the fight are in
## wet_blanket.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## gag_movie.gd calls the rest through the "damp_show" group.

const _WET := preload("res://scenes/battle/wet_blanket.gd")
const PROPS := "res://assets/buildings/boss/damp_%s.glb"
const _RAIN := "res://assets/audio/battle/firehose_spray.ogg"
## Where the roof always leaks, over the buckets on the floor. Blender's y is -z here.
const _DRIPS: Array[Vector3] = [Vector3(-20.5, 0.0, 5.4), Vector3(22.4, 0.0, -4.4), Vector3(-14.6, 0.0, -27.4), Vector3(15.4, 0.0, 26.6), Vector3(26.6, 0.0, 14.0), Vector3(-28.0, 0.0, 28.6), Vector3(30.0, 0.0, -29.0)]
## The bath hangs here, over the Toons, when it is down.
const _HANGS := Vector3(0.0, 17.5, 6.0)
const _AWAY := 40.0
const BATH_SIZE := 0.95

var busy := false
var _leaking := false
var _downpour: CPUParticles3D
var _bath: Node3D
var _empty: Node3D
var _ropes: Array[MeshInstance3D] = []
var _bath_down := 0.0
## Where the bath hangs, on the floor under it.
var _shade: MeshInstance3D
var _puddles: Array[Node3D] = []


func _ready() -> void:
	add_to_group("damp_show")
	for spot: Vector3 in _DRIPS:
		var drip := drops(5, 0.34)
		drip.one_shot = false
		drip.lifetime = 1.35
		drip.gravity = Vector3(0.0, -24.0, 0.0)
		drip.position = spot + Vector3.UP * 24.0
		add_child(drip)
		drip.emitting = true
	_downpour = drops(230, 0.3)
	_downpour.one_shot = false
	_downpour.lifetime = 1.25
	_downpour.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_downpour.emission_box_extents = Vector3(31.0, 0.5, 34.0)
	_downpour.direction = Vector3.DOWN
	_downpour.spread = 2.0
	_downpour.initial_velocity_min = 16.0
	_downpour.initial_velocity_max = 21.0
	_downpour.gravity = Vector3(0.0, -14.0, 0.0)
	_downpour.position.y = 28.0
	add_child(_downpour)
	_bath = take(self, "tub")
	_empty = take(self, "tub_empty")
	for _index: int in 2:
		var cord := CylinderMesh.new()
		cord.top_radius = 0.16
		cord.bottom_radius = 0.16
		cord.height = 1.0
		cord.radial_segments = 8
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.72, 0.58, 0.36)
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cord.material = paint
		var rope := MeshInstance3D.new()
		rope.mesh = cord
		rope.visible = false
		add_child(rope)
		_ropes.append(rope)
	var round := CylinderMesh.new()
	round.top_radius = 1.0
	round.bottom_radius = 1.0
	round.height = 0.01
	round.radial_segments = 40
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.08, 0.2, 0.34)
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	round.material = dark
	_shade = MeshInstance3D.new()
	_shade.mesh = round
	_shade.visible = false
	add_child(_shade)
	for index: int in 9:
		var puddle := take(self, "puddle")
		var turn := index * TAU / 9.0 + 0.3
		var wide := 13.0 + (index % 3) * 4.5
		puddle.position = Vector3(cos(turn) * wide, 0.07, sin(turn) * wide)
		puddle.rotation.y = turn * 3.0
		_puddles.append(puddle)


func watch(fight: Dictionary) -> void:
	# While a movie plays, tell() changes this at the right moment.
	if String(fight.get("state", "")) == "movie":
		return
	var boss := _WET.blanket(fight)
	_set_leak(bool(boss.get("leaking", false)))
	if not busy:
		if _WET.pours(boss):
			lower_bath(1.0)
			if String(fight.get("state", "")) == "input":
				# The Toons pick their gags from up where it hangs. Only its shadow stays in the picture.
				_bath.visible = false
				for rope: MeshInstance3D in _ropes:
					rope.visible = false
		elif _bath_down > 0.0:
			put_away()


## The part of a beat that happens in the room. It comes when the move lands.
func tell(beat: Dictionary) -> void:
	if String(beat.get("kind", "")) == "leak":
		_set_leak(true)


## He is beaten, and so is the weather.
func calm() -> void:
	_set_leak(false)
	put_away()


func _set_leak(on: bool) -> void:
	if on == _leaking:
		return
	_leaking = on
	_downpour.emitting = on
	for index: int in _puddles.size():
		var puddle := _puddles[index]
		puddle.visible = true
		var grow := puddle.create_tween()
		grow.tween_property(puddle, "scale", Vector3.ONE * ((0.8 + (index % 3) * 0.3) if on else 0.01), 2.5 if on else 1.2)
		if not on:
			grow.tween_callback(puddle.hide)
	if on:
		_play(_RAIN)


# The bath

## 0 is up in the rafters and 1 is down over the Toons.
func lower_bath(down: float) -> void:
	_bath_down = down
	_pose_bath(_HANGS + Vector3.UP * (1.0 - down) * (_AWAY - _HANGS.y), 0.0, true)


## Off to a spot on the floor, and over it goes. along and tipped are from 0 to 1.
func move_bath(to: Vector3, along: float, tipped: float) -> void:
	_bath_down = 1.0
	var there := to_local(to)
	there.y = 15.5
	_pose_bath(_HANGS.lerp(there, along) + Vector3.UP * sin(along * PI) * 1.2, tipped, tipped < 0.6 and not has_meta("poured"))
	if tipped >= 0.6:
		set_meta("poured", true)


func put_away() -> void:
	_bath_down = 0.0
	remove_meta("poured")
	_bath.visible = false
	_empty.visible = false
	_shade.visible = false
	for rope: MeshInstance3D in _ropes:
		rope.visible = false


func _pose_bath(at: Vector3, tipped: float, full: bool) -> void:
	_bath.visible = full
	_empty.visible = not full
	var sway := sin(Time.get_ticks_msec() * 0.0016) * 0.04
	var turned := Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, tipped * 2.3)
	for tub: Node3D in [_bath, _empty]:
		tub.transform = Transform3D(turned.scaled(Vector3.ONE * BATH_SIZE), at)
	_shade.visible = true
	_shade.position = Vector3(at.x, 0.09, at.z)
	_shade.scale = Vector3(7.4, 1.0, 4.4) * clampf(1.0 - (at.y - _HANGS.y) / (_AWAY - _HANGS.y), 0.05, 1.0)
	for index: int in 2:
		var ring := at + turned * Vector3(-7.0 if index == 0 else 7.0, 1.4, 0.0) * BATH_SIZE
		var rope := _ropes[index]
		rope.visible = true
		rope.position = Vector3(ring.x, (ring.y + 34.0) * 0.5, ring.z)
		rope.scale = Vector3(1.0, 34.0 - ring.y, 1.0)


## Water runs into the bath from the hole over it.
func tap(seconds: float) -> void:
	shower(to_global(_HANGS + Vector3.UP * 11.0), 0.7, seconds, 200)


## All of it, down on one spot.
func pour(at: Vector3, seconds: float) -> void:
	var from := at + Vector3.UP * 14.0
	shower(from, 4.6, seconds, 520, 0.62)
	var clock := create_tween()
	clock.tween_interval(0.35)
	clock.tween_callback(splash.bind(at + Vector3.UP * 0.4, 150, 13.0))
	clock.tween_interval(0.4)
	clock.tween_callback(splash.bind(at + Vector3.UP * 0.4, 110, 10.0))


# Water

## Rain on one spot, for this long.
func shower(from: Vector3, wide: float, seconds: float, count := 150, size := 0.3) -> void:
	var rain := drops(count, size)
	rain.one_shot = false
	rain.lifetime = 0.62
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	rain.emission_sphere_radius = wide
	rain.direction = Vector3.DOWN
	rain.spread = 4.0
	rain.initial_velocity_min = 14.0
	rain.initial_velocity_max = 20.0
	rain.gravity = Vector3(0.0, -16.0, 0.0)
	add_child(rain)
	rain.global_position = from
	rain.emitting = true
	var clock := rain.create_tween()
	clock.tween_interval(seconds)
	clock.tween_callback(func() -> void: rain.emitting = false)
	clock.tween_interval(rain.lifetime + 0.1)
	clock.tween_callback(rain.queue_free)


## Water that jumps up and falls back down.
func splash(at: Vector3, count := 60, fast := 8.0) -> void:
	var burst := drops(count, 0.36)
	burst.lifetime = 1.0
	burst.explosiveness = 0.95
	burst.direction = Vector3.UP
	burst.spread = 68.0
	burst.initial_velocity_min = fast * 0.45
	burst.initial_velocity_max = fast * 1.25
	burst.gravity = Vector3(0.0, -22.0, 0.0)
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


## A bucketful, from here to there in this many seconds.
func arc(from: Vector3, to: Vector3, seconds: float) -> void:
	var pull := Vector3(0.0, -18.0, 0.0)
	var speed := (to - from - pull * 0.5 * seconds * seconds) / seconds
	var gush := drops(90, 0.42)
	gush.lifetime = seconds
	gush.explosiveness = 0.72
	gush.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gush.emission_sphere_radius = 0.4
	gush.direction = speed.normalized()
	gush.spread = 5.0
	gush.initial_velocity_min = speed.length() * 0.95
	gush.initial_velocity_max = speed.length() * 1.06
	gush.gravity = pull
	add_child(gush)
	gush.global_position = from
	gush.emitting = true
	gush.finished.connect(gush.queue_free)


func _play(path: String) -> void:
	var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## Blue drops, a little longer than they are wide. Whoever asks for them says where they go.
static func drops(count: int, size: float) -> CPUParticles3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.45, 0.76, 1.0, 0.86)
	var bead := SphereMesh.new()
	bead.radius = size * 0.32
	bead.height = size * 1.25
	bead.radial_segments = 8
	bead.rings = 4
	bead.material = paint
	var water := CPUParticles3D.new()
	water.emitting = false
	water.one_shot = true
	water.amount = count
	water.mesh = bead
	water.scale_amount_min = 0.6
	water.scale_amount_max = 1.35
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return water


static func take(host: Node, prop: String) -> Node3D:
	var held := (load(PROPS % prop) as PackedScene).instantiate() as Node3D
	host.add_child(held)
	held.visible = false
	return held
