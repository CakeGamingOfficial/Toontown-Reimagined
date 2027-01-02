extends Node3D

## The dust in The Clean Sweep's cleaning depot: the piles on the floor, the brushes on the back
## wall, the towers of buckets, and his way in over somebody's footprints. The rules of the fight
## are in dust_up.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## street_fight.gd, gag_movie.gd and boss_farewell.gd call the rest through the "dust_show" group.

const _DUST := preload("res://scenes/battle/dust_up.gd")
const _KIT := preload("res://scenes/cogs/sweep_kit.gd")
const _CLOUDS := preload("res://scenes/cogs/boiler_gauge.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _PILE := "res://assets/cog_nation/sweep_pile.glb"
const _PRINT := "res://assets/cog_nation/sweep_print.glb"
const _WIDE := "res://assets/cog_nation/sweep_broom_wide.glb"
const SWISH := "res://assets/cog_nation/sweep_swish.ogg"
const SNEEZE := "res://assets/cog_nation/sweep_achoo.ogg"
const MOTOR := "res://assets/cog_nation/sweep_vacuum.ogg"
const SLIDE := "res://assets/cog_nation/sweep_slide.ogg"
const BUCKETS := "res://assets/cog_nation/sweep_buckets.ogg"
const _POP := "res://assets/audio/sfx/GUI_balloon_popup.ogg"
## Where the piles lie, between the two lines and out of the way of most gags.
const _SPOTS: Array[Vector3] = [Vector3(-7.6, 0.0, 0.2), Vector3(7.6, 0.0, 0.2), Vector3(-3.9, 0.0, 1.6), Vector3(3.9, 0.0, 1.6)]
const _SIZE := 0.95
## The middle of the heap he sweeps together.
const HEAP := Vector3(0.0, 0.0, -1.0)
const GRAY := Color(0.8, 0.75, 0.7)
const FOAM := Color(0.8, 0.93, 1.0)
# The times of his entrance: nobody but the footprints, then he comes down the room on his broom
# and wipes every one of them away, all the way to the Toons' noses.
const _COMES := 2.3
const _STOPS := 6.5
const LEAVES := 14.6
const _BACK := -33.0
const _PRINTS := 17
## How big the toppling towers are, and how long one takes to fall.
const _FALLS := 0.85

## How many piles there are at this moment of the movie.
var dust := 0
var spring := false

var _clock := 0.0
var _full := 0.0
var _piles: Array[Node3D] = []
var _heap: Node3D
var _prints: Array[Node3D] = []
var _ride: Node3D
var _brushes: Array[Node3D] = []
var _stache: Node3D
var _next_puff := 0.0
var _stache_home := Basis.IDENTITY
var _towers: Array[Node3D] = []
var _falls: Dictionary[int, Array] = {}
var _heard: Dictionary[String, bool] = {}
## When seat() was last asked where he is.
var _seated := 0.0


func _ready() -> void:
	add_to_group("dust_show")
	var room := get_parent()
	for part: String in ["L", "R", "T", "U"]:
		var brush := room.find_child("Brush" + part, true, false) as Node3D
		if brush != null:
			_brushes.append(brush)
	_stache = room.find_child("BigStache", true, false) as Node3D
	if _stache != null:
		_stache_home = _stache.basis
	for index: int in 8:
		_towers.append(room.find_child("Tower%d" % index, true, false) as Node3D)
	_heap = _model(_PILE)


func watch(fight: Dictionary, delta: float) -> void:
	_clock += delta
	# His scene is over, or somebody skipped it. The wide broom and the footprints go with it.
	if _ride != null and _clock - _seated > 0.3:
		_ride.queue_free()
		_ride = null
		for left: Node3D in _prints:
			left.queue_free()
		_prints.clear()
	var boss := _DUST.sweeper(fight)
	# While a movie plays, tell() changes these at the right moment.
	if String(fight.get("state", "")) != "movie":
		lay(_DUST.piles(fight))
		if not boss.is_empty():
			spring = bool(boss.get("spring", false))
			_full = 1.0 - float(boss["hp"]) / maxf(float(boss.get("max_hp", 1)), 1.0)
	for index: int in _brushes.size():
		_brushes[index].rotation.z = _clock * (2.6 if spring else 0.7) * (1.0 if index % 2 == 0 else -1.0)
	if _stache != null:
		_stache.basis = _stache_home * Basis(Vector3.BACK, sin(_clock * (7.0 if spring else 1.5)) * 0.09)
	for index: int in _falls:
		_tip(index)


## The floor as it is at this moment of the movie.
func tell(beat: Dictionary) -> void:
	if String(beat.get("kind", "")) == "spring_clean":
		spring = true
	if not beat.has("dust"):
		return
	match String(beat.get("dust_gone", "")):
		"blown":
			blow_away()
		"washed":
			wash_one()
	lay(int(beat["dust"]))


## Keeps the bag on his back as full as he is beaten.
func follow(cog: Node) -> void:
	_KIT.tell(cog, "full", _full)


## He is beaten, and nobody sweeps any more.
func calm() -> void:
	spring = false
	while not _piles.is_empty():
		_melt(_piles.pop_back(), Vector3.ZERO)
	dust = 0


# The piles

func spot_of(index: int) -> Vector3:
	return to_global(_SPOTS[clampi(index, 0, _SPOTS.size() - 1)])


## Makes the number of piles right. New ones drop in, and old ones sink away.
func lay(count: int) -> void:
	dust = count
	while _piles.size() > count:
		_melt(_piles.pop_back(), Vector3.ZERO)
	while _piles.size() < mini(count, _SPOTS.size()):
		_drop(_piles.size())


func _drop(index: int) -> void:
	var pile := _model(_PILE)
	_piles.append(pile)
	pile.visible = true
	pile.position = _SPOTS[index]
	pile.rotation.y = index * 1.9
	pile.scale = Vector3.ONE * 0.01
	var grow := pile.create_tween()
	grow.tween_property(pile, "scale", Vector3(1.3, 0.6, 1.3) * _SIZE, 0.16)
	grow.tween_property(pile, "scale", Vector3(0.9, 1.2, 0.9) * _SIZE, 0.12)
	grow.tween_property(pile, "scale", Vector3.ONE * _SIZE, 0.14)
	blast(to_global(_SPOTS[index]) + Vector3.UP * 0.6, 6, 0.8, Vector3.UP * 0.5)
	_play("res://assets/audio/battle/Toon_bodyfall_synergy.ogg", -9.0, 1.5)


func _melt(pile: Node3D, way: Vector3) -> void:
	if not is_instance_valid(pile):
		return
	var flow := pile.create_tween().set_parallel(true)
	flow.tween_property(pile, "scale", Vector3.ONE * 0.01, 0.45).set_ease(Tween.EASE_IN)
	flow.tween_property(pile, "position", pile.position + way, 0.45)
	flow.chain().tween_callback(pile.queue_free)


## Sound: all of it goes up in the air, in the direction of his mustache.
func blow_away() -> void:
	_play(SWISH, 0.0, 0.8)
	while not _piles.is_empty():
		var pile: Node3D = _piles.pop_back()
		blast(pile.global_position + Vector3.UP, 9, 1.2, Vector3(-pile.position.x * 0.1, 0.9, -1.6))
		_melt(pile, Vector3(-pile.position.x * 0.4, 3.0, -5.0))
	dust = 0


## Squirt: one of them turns into suds.
func wash_one() -> void:
	if _piles.is_empty():
		return
	var pile: Node3D = _piles.pop_back()
	_play("res://assets/audio/sfx/TT_splash2.ogg", -4.0, 1.3)
	for _index: int in 9:
		cloud(pile.global_position + Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 0.9), randf_range(-1.0, 1.0)), randf_range(0.5, 0.9), Vector3.UP * 0.5, 0.9, 0.0, FOAM)
	_melt(pile, Vector3.ZERO)


## All of them slide to one spot while he sweeps. part goes from 0 to 1.
func gather(part: float, to: Vector3) -> void:
	for pile: Node3D in _piles:
		if not pile.has_meta("from"):
			pile.set_meta("from", pile.position)
			pile.set_meta("size", _SIZE)
		pile.position = (pile.get_meta("from") as Vector3).lerp(to, part)
		pile.rotation.y += part * 0.1


## They are one heap now, or nothing at all.
func heap_up(at: Vector3, size: float) -> void:
	while not _piles.is_empty():
		(_piles.pop_back() as Node3D).queue_free()
	dust = 0
	_heap.visible = size > 0.02
	_heap.position = at
	_heap.scale = Vector3.ONE * maxf(size, 0.01)


# A new Cog

## It gets up out of the heap. Gives back its shape, from nothing to what it will be.
func rise(key: int, slot: Vector3, elapsed: float) -> Vector3:
	var at := to_local(slot)
	var out := clampf((elapsed - 1.0) / 0.35, 0.0, 1.0)
	var shake := sin(elapsed * 41.0) * 0.06 * clampf(elapsed, 0.0, 1.0) * (1.0 - out)
	heap_up(at, (1.55 + shake) * (1.0 - smoothstep(1.0, 1.7, elapsed)))
	var id := str(key)
	if elapsed >= 0.15 and _first("rustle" + id):
		_play(SWISH, -3.0, 1.3)
	if elapsed >= 1.0 and _first("pop" + id):
		_play(_POP, 2.0, 0.8)
		blast(slot + Vector3.UP * 1.5, 20, 1.6, Vector3.UP * 0.9)
	if elapsed >= 1.35 and _first("tickle" + id):
		_play(SNEEZE, -3.0, 1.45)
	if elapsed >= 2.62 and _first("sneeze" + id):
		blast(slot + Vector3.UP * 4.5 + Vector3.BACK * 1.6, 9, 0.9, Vector3.BACK * 1.5)
	if out <= 0.0:
		return Vector3.ONE * 0.01
	var after := elapsed - 1.35
	var squash := exp(-maxf(after, 0.0) * 5.0) * cos(after * 16.0) * 0.28
	# It breathes in, and in, and then bends over.
	var breath := smoothstep(1.6, 2.5, elapsed) * 0.12 - smoothstep(2.58, 2.66, elapsed) * 0.3 + smoothstep(2.7, 3.1, elapsed) * 0.18
	return Vector3(1.0 + squash - breath * 0.4, 1.0 - squash + breath, 1.0 + squash - breath * 0.4) * maxf(out, 0.01)


# His way in

func _path(part: float) -> Vector3:
	var ends := _PLACES.SWEEP_STANDS
	return Vector3(sin(part * TAU * 1.5) * 8.5 * (1.0 - part * part), 0.0, lerpf(_BACK, ends.z, part)) + Vector3(ends.x * part, 0.0, 0.0)


## Somebody walked all the way down the room, and it was not with clean shoes.
func _lay_prints() -> void:
	for index: int in _PRINTS:
		var part := 0.1 + 0.86 * index / float(_PRINTS - 1)
		var way := _path(part + 0.01) - _path(part)
		var print_ := _model(_PRINT)
		var side := Vector3.UP.cross(way).normalized() * (0.62 if index % 2 == 0 else -0.62)
		print_.position = _path(part) + side + Vector3.UP * 0.03
		print_.rotation.y = atan2(-way.x, -way.z)
		print_.scale = Vector3.ONE * 1.25
		print_.visible = true
		print_.set_meta("part", part)
		_prints.append(print_)
	_ride = _model(_WIDE)
	_ride.visible = false


## Where he is at this moment of his scene: [the spot, his turn, how far he leans back, how far
## along he is from 0 to 1], or nothing once he walks.
func seat(elapsed: float) -> Array:
	_seated = _clock
	if elapsed < LEAVES and _first("prints"):
		_lay_prints()
	if elapsed >= LEAVES:
		if _ride != null:
			_ride.queue_free()
			_ride = null
		return []
	var along := clampf((elapsed - _COMES) / (_STOPS - _COMES), 0.0, 1.0)
	# He is fast at first and brakes at the end.
	var part := sin(along * PI * 0.5)
	var at := _path(part)
	var way := _path(minf(part + 0.01, 1.0)) - _path(maxf(part - 0.01, 0.0))
	var faces := atan2(-way.x, -way.z)
	var brake := smoothstep(0.82, 1.0, along)
	faces = lerp_angle(faces, PI, brake)
	if elapsed >= _COMES - 0.5 and _first("starts"):
		_play(MOTOR, -4.0, 1.3)
	if elapsed >= _COMES and _first("slides"):
		_play(SLIDE, -2.0, 0.8)
	if elapsed >= _COMES + 2.1 and _first("slides2"):
		_play(SLIDE, -2.0, 0.95)
	for index: int in range(_prints.size() - 1, -1, -1):
		var print_ := _prints[index]
		if part >= float(print_.get_meta("part")):
			_play("res://assets/audio/sfx/GUI_balloon_popup.ogg", -9.0, randf_range(1.5, 1.9))
			for _bubble: int in 2:
				cloud(print_.global_position + Vector3(randf_range(-0.7, 0.7), 0.3, randf_range(-0.7, 0.7)), 0.55, Vector3.UP * 0.6, 0.7, 0.0, FOAM)
			print_.queue_free()
			_prints.remove_at(index)
	if elapsed >= _STOPS - 0.35 and _first("brakes"):
		_play(SWISH, 3.0, 0.9)
		blast(to_global(at) + Vector3.BACK * 1.5, 8, 0.8, Vector3.BACK * 0.8)
	if _ride != null:
		_ride.visible = elapsed >= _COMES - 0.05
	if _ride == null:
		return [to_global(at), faces, 0.0, along]
	# He holds on to the other end of it, and the vacuum on his back does the pushing.
	_ride.position = at + Vector3(-sin(faces), 0.0, -cos(faces)) * 3.7 + Vector3.UP * 0.03
	_ride.rotation.y = faces + PI
	var speed := cos(along * PI * 0.5) if along > 0.0 else 0.0
	var lean := speed * 0.22 - smoothstep(_STOPS + 0.1, _STOPS + 0.5, elapsed) * 0.2 * (1.0 - smoothstep(9.0, 9.4, elapsed))
	_next_puff -= get_process_delta_time()
	if speed > 0.1 and elapsed >= _COMES and _next_puff <= 0.0:
		_next_puff = 0.06
		cloud(to_global(at + Vector3(sin(faces), 0.0, cos(faces)) * 2.4 + Vector3.UP * 5.0), 0.9, Vector3(sin(faces), 0.1, cos(faces)) * 1.2, 0.8)
	return [to_global(at), faces, lean, along]


# Spring cleaning

func open_up(cog: Node3D) -> void:
	spring = true
	_play(MOTOR, 3.0, 1.1)
	_play("res://assets/audio/sfx/MG_cannon_hit_dirt.ogg", -2.0, 1.2)
	blast(cog.global_position + Vector3.UP * 8.0, 26, 2.2, Vector3.UP * 1.0 + Vector3.BACK * 0.8)


# The towers of buckets

func tower_at(index: int) -> Vector3:
	return _towers[index].global_position if index < _towers.size() and _towers[index] != null else global_position


## One goes over, in the direction something came from.
func topple(index: int, way: Vector3) -> void:
	if index >= _towers.size() or _towers[index] == null or _falls.has(index):
		return
	_falls[index] = [_clock, Vector3(way.x, 0.0, way.z).normalized(), _towers[index].basis]
	_play(BUCKETS, 2.0, randf_range(0.9, 1.15))
	blast(_towers[index].global_position + Vector3.UP * 2.0, 7, 1.2, way.normalized() * 0.8)


func _tip(index: int) -> void:
	var row: Array = _falls[index]
	var since := _clock - float(row[0])
	var over := clampf(since / _FALLS, 0.0, 1.0)
	over = over * over
	var after := maxf(since - _FALLS, 0.0)
	over -= absf(sin(after * 9.0)) * exp(-after * 4.5) * 0.14
	_towers[index].basis = Basis(Vector3.UP.cross(row[1] as Vector3).normalized(), over * 1.5) * (row[2] as Basis)
	if since >= _FALLS and _first("down%d" % index):
		_play("res://assets/audio/battle/AA_drop_bigweight.ogg", -7.0, 1.3)


# Dust

## A lot of clouds at the same time, all around one spot.
func blast(at: Vector3, count: int, size: float, way := Vector3.UP) -> void:
	for _index: int in count:
		var off := Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.9), randf_range(-1.0, 1.0)) * size
		cloud(at + off, size * randf_range(0.6, 1.2), way + off * 0.5 / maxf(size, 0.1), randf_range(0.8, 1.5))


## A rolling wall of it, from his broom to the Toons.
func wave(from: Vector3, far: float) -> void:
	for index: int in 54:
		var side := (index % 18) / 17.0 * 2.0 - 1.0
		var size := randf_range(1.5, 2.3)
		var at := from + Vector3(side * 7.5, randf_range(0.6, 1.6) + (index / 18) * 1.1, (index / 18) * -1.3)
		cloud(at, size, Vector3(side * 0.35, 0.05, 1.0) * far / size / 3.9, randf_range(1.2, 1.6), 0.4)


func cloud(at: Vector3, size: float, way := Vector3.UP, seconds := 1.3, stays := 0.0, tint := GRAY) -> void:
	_CLOUDS.puff(self, at, size, way, seconds, stays, tint)


func _model(path: String) -> Node3D:
	var node := (load(path) as PackedScene).instantiate() as Node3D
	node.visible = false
	for item: Node in node.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _first(key: String) -> bool:
	if _heard.has(key):
		return false
	_heard[key] = true
	return true


func _play(path: String, volume := 0.0, pitch := 1.0) -> void:
	var player := ToonAudio.effect_player()
	player.stream = load(path) as AudioStream
	player.volume_db = volume
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
