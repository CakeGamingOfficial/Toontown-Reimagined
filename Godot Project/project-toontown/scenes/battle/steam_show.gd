extends Node3D

## The steam in the Pressure Point's boiler room: the needle on the face of the big boiler, the
## furnace he lives in, the pipe that bursts, and every cloud. The rules of the fight are in
## under_pressure.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## gag_movie.gd calls the rest through the "steam_show" group.

const _HEAT := preload("res://scenes/battle/under_pressure.gd")
const _GAUGE := preload("res://scenes/cogs/boiler_gauge.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const HISS := "res://assets/cog_nation/steam_hiss.ogg"
const WHISTLE := "res://assets/cog_nation/steam_whistle.ogg"
const _BANG := "res://assets/audio/sfx/MG_cannon_hit_dirt.ogg"
const _KNOCK := "res://assets/audio/sfx/GUI_knock_3.ogg"
const _POP := "res://assets/audio/battle/AA_drop_bigweight.ogg"
## Where the pipes leak once one of them has burst, and which way.
const _LEAKS: Array = [
	[Vector3(-33.6, 22.0, -6.0), Vector3(1.0, -0.25, 0.1)], [Vector3(33.6, 22.0, 9.0), Vector3(-1.0, -0.25, 0.0)],
	[Vector3(-14.0, 32.0, -14.0), Vector3(0.1, -1.0, 0.2)], [Vector3(33.6, 22.0, -18.0), Vector3(-1.0, -0.3, 0.3)],
]
## The one that bursts first, by the big boiler.
const _BURSTS := Vector3(19.0, 20.0, -32.6)
# The times of his entrance: the doors get a knock, then another one, and fly open. He gets stuck
# halfway, and pops out like a cork.
const _KNOCKS: Array[float] = [0.7, 1.3, 1.9]
const OPENS := 2.5
const _STUCK := 3.3
const _POPS := 5.6
const LANDS := 6.15
const LEAVES := 13.7
const _OPEN := 2.0

var _clock := 0.0
var _steam := 2.0
var _shown := 2.0
var _burst := false
var _needle: Node3D
var _eyes: Node3D
var _left: Node3D
var _right: Node3D
var _left_home := Basis.IDENTITY
var _right_home := Basis.IDENTITY
var _swing := 0.0
var _want := 0.0
var _next := 0.0
var _heard: Dictionary[String, bool] = {}
var _boss_id := 0


func _ready() -> void:
	add_to_group("steam_show")
	var room := get_parent()
	_needle = room.find_child("BigNeedle", true, false) as Node3D
	_eyes = room.find_child("Eyes", true, false) as Node3D
	_left = room.find_child("FireL", true, false) as Node3D
	_right = room.find_child("FireR", true, false) as Node3D
	if _left != null and _right != null:
		_left_home = _left.basis
		_right_home = _right.basis


func watch(fight: Dictionary, delta: float) -> void:
	_clock += delta
	var boss := _HEAT.boiler(fight)
	# While a movie plays, tell() changes these at the right moment.
	if String(fight.get("state", "")) != "movie" and not boss.is_empty():
		_steam = float(_HEAT.gauge(boss))
		_burst = bool(boss.get("burst", false))
		_boss_id = int(boss.get("id", 0))
	_shown = move_toward(_shown, _steam, delta * (12.0 if _steam < _shown else 4.0))
	if _needle != null:
		_needle.rotation.z = _GAUGE.turn(_shown) + sin(_clock * 37.0) * 0.05 * maxf(_shown - 5.0, 0.0) * 0.3 + sin(_clock * 2.3) * 0.02
	_swing = move_toward(_swing, _want, delta * (9.0 if _want > _swing else 2.2))
	_pose_doors(0.0)
	_next -= delta
	if _next <= 0.0:
		_next = 0.16 if _burst else lerpf(1.6, 0.35, _shown / 10.0)
		if _burst:
			for leak: Array in _LEAKS:
				cloud(to_global(leak[0]), 1.0, (leak[1] as Vector3).normalized() * 2.4, 0.9)
		# The big boiler breathes through its teeth.
		cloud(to_global(Vector3(randf_range(-6.0, 6.0), 16.6, -30.6)), lerpf(0.8, 1.7, _shown / 10.0), Vector3(0.0, 0.3, 1.2), 1.4)


func pressure() -> float:
	return _steam


## The gauge as it is at this moment of the movie.
func tell(beat: Dictionary, cog: Node) -> void:
	if beat.has("steam"):
		_steam = float(beat["steam"])
		_GAUGE.show_on(cog, _steam)
	if String(beat.get("kind", "")) == "pipe_burst":
		_burst = true


## Keeps his own gauge the same as the boiler's.
func follow(cog: Node) -> void:
	_GAUGE.show_on(cog, _steam)


## He is beaten, and everything cools off.
func calm() -> void:
	_burst = false
	_steam = 0.0


# The furnace

func _pose_doors(shake: float) -> void:
	if _left == null or _right == null:
		return
	var turn := _swing * _OPEN
	_left.basis = _left_home * Basis(Vector3.UP, -turn - shake)
	_right.basis = _right_home * Basis(Vector3.UP, turn + shake)


func _out() -> Vector3:
	var turn := deg_to_rad(_PLACES.FURNACE_TURN)
	return Vector3(sin(turn), 0.0, cos(turn))


## Where he is at this moment of his scene: [the spot, his turn, his shape], or nothing once he walks.
func seat(elapsed: float) -> Array:
	var ahead := _out()
	var mouth := to_global(_PLACES.FURNACE + ahead * 4.6 + Vector3.UP * 3.0)
	var knock := 0.0
	for index: int in _KNOCKS.size():
		var since := elapsed - _KNOCKS[index]
		if since >= 0.0:
			knock = maxf(knock, exp(-since * 11.0) * (0.1 + index * 0.07))
			if _first("knock%d" % index):
				_play(_KNOCK, 3.0, 0.5)
				_play(_POP, -7.0 + index * 3.0, 0.9 + index * 0.1)
				blast(mouth, 4 + index * 2, 0.8, ahead * 1.2)
	_want = 1.0 if elapsed >= OPENS and elapsed < LEAVES + 1.2 else 0.0
	_pose_doors(knock)
	if elapsed >= OPENS and _first("open"):
		_play(_BANG, 2.0)
		_play(HISS)
		blast(mouth, 22, 1.7, ahead * 1.6)
	var along := -1.0
	var shape := Vector3(0.86, 0.72, 0.86).lerp(Vector3(1.62, 0.78, 1.0), smoothstep(_STUCK - 0.25, _STUCK, elapsed))
	var up := 0.05
	if elapsed < _POPS:
		along = lerpf(-1.0, 3.9, smoothstep(OPENS + 0.15, _STUCK, elapsed))
		var tug := elapsed - _STUCK
		if tug > 0.0:
			# He pulls, and only gets wider.
			var pull := sin(tug * 7.5)
			along += pull * 0.35 + tug * 0.25
			shape = Vector3(1.62 - pull * 0.14, 0.78 + pull * 0.06, 1.0)
			for index: int in 4:
				if tug > 0.2 + index * 0.5 and _first("tug%d" % index):
					_play("res://assets/buildings/boss/branch_creak.ogg", -2.0, 1.2 + index * 0.12)
	else:
		if _first("pop"):
			_play("res://assets/buildings/boss/mastermind_pop.ogg", 5.0, 0.7)
			_play(_BANG, -2.0, 1.3)
			blast(mouth, 14, 1.3, ahead * 1.3)
		var hop := clampf((elapsed - _POPS) / (LANDS - _POPS), 0.0, 1.0)
		var reach := (_PLACES.FURNACE_STANDS - _PLACES.FURNACE).length()
		along = lerpf(4.5, reach, hop)
		up = sin(hop * PI) * 3.6
		var after := maxf(elapsed - LANDS, 0.0)
		var squash := exp(-after * 5.0) * cos(after * 17.0) * 0.24 if hop >= 1.0 else -0.16 * sin(hop * PI)
		shape = Vector3(1.0 + squash * 0.7, 1.0 - squash, 1.0 + squash * 0.7).lerp(Vector3(1.3, 0.8, 1.0), 1.0 - hop)
		if hop >= 1.0 and _first("land"):
			_play(_POP, 1.0)
			blast(to_global(_PLACES.FURNACE + ahead * reach), 12, 1.4, Vector3.UP * 0.5)
	if elapsed >= LEAVES:
		return []
	return [to_global(_PLACES.FURNACE + ahead * along + Vector3.UP * (up if elapsed >= _POPS else 0.05)), deg_to_rad(_PLACES.FURNACE_FACES), shape]


# Steam

func burst_pipe() -> void:
	_burst = true
	var at := to_global(_BURSTS)
	_play(_BANG, 3.0)
	_play(HISS, 4.0)
	blast(at, 34, 2.8, Vector3(-1.0, -0.4, 1.0) * 2.4)


## A lot of clouds at the same time, all around one spot.
func blast(at: Vector3, count: int, size: float, way := Vector3.UP) -> void:
	for _index: int in count:
		var off := Vector3(randf_range(-1.0, 1.0), randf_range(-0.7, 0.9), randf_range(-1.0, 1.0)) * size
		cloud(at + off, size * randf_range(0.6, 1.2), way + off * 0.5 / maxf(size, 0.1), randf_range(0.9, 1.7))


## A ring of it over the floor, from him out to everybody.
func wave(at: Vector3, far: float) -> void:
	for index: int in 72:
		var turn := index * TAU / 36.0 + randf_range(-0.05, 0.05)
		var out := Vector3(cos(turn), 0.03, sin(turn))
		# The big ones roll in front, and the small ones on top of them come behind.
		var front := index < 36
		var size := randf_range(2.0, 2.8) if front else randf_range(1.3, 1.9)
		cloud(at + out * 2.0 + Vector3.UP * (randf_range(0.8, 1.8) if front else randf_range(2.4, 4.4)), size, out * far * (1.0 if front else 0.85) / size / 3.9, randf_range(1.5, 1.8), 0.45)


func cloud(at: Vector3, size: float, way := Vector3.UP, seconds := 1.3, stays := 0.0) -> void:
	_GAUGE.puff(self, at, size, way, seconds, stays)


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
