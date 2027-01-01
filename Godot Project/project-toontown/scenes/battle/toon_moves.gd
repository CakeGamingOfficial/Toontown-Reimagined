extends Node

## What a Toon's gag looks like beyond the original clip: the Toon winds up and
## follows through, and the gag throws off stars, drops, rings and dust. Nothing
## here moves a hit. Every time is the one GagMovie already plays the gag by.

const _PAINT := preload("res://scenes/battle/gag_paint.gdshader")
const _BIT := preload("res://scenes/battle/gag_bit.gdshader")
const _RING := preload("res://scenes/battle/gag_ring.gdshader")
const _FONT := "res://assets/toons/fonts/LilitaOne-Regular.ttf"
const _TALL := 4.88

## Where the opera singer sings from, on her own model.
const SINGER_MOUTH := Vector3(0.0, 1.25, -0.25)

const _WHITE := Color(1.0, 1.0, 1.0)
const _GOLD := Color(1.0, 0.83, 0.18)
const _PINK := Color(1.0, 0.45, 0.72)
const _RED := Color(0.95, 0.16, 0.2)
const _SKY := Color(0.42, 0.78, 1.0)
const _GREEN := Color(0.36, 0.9, 0.38)
const _DUST := Color(0.95, 0.9, 0.82)
const _MINT := Color(0.62, 1.0, 0.72)
const _PARTY: Array[Color] = [Color(1.0, 0.45, 0.72), Color(1.0, 0.83, 0.18), Color(0.42, 0.78, 1.0), Color(0.36, 0.9, 0.38)]

## Each stretch of a clip that gathers speed: from, to and how sharply. It ends
## on the same frame at the same time, so the gag still leaves the hand on cue.
const _SNAP_THROW := [1.6, 2.7, 1.55]
const _SNAP_BUTTON := [1.5, 2.44, 1.6]
const _SNAP_TOSS := [1.3, 2.3, 1.5]

## Time, stretch (below zero is a squash) and lean toward the Cogs in degrees.
const _BODY_THROW := [[1.2, 0.0, 0.0], [2.1, -0.06, -5.0], [2.5, -0.11, -10.0], [2.7, 0.13, 13.0], [2.9, 0.05, 9.0], [3.2, -0.05, 1.0], [3.45, 0.02, 0.0], [3.65, 0.0, 0.0]]
const _BODY_BUTTON := [[1.7, 0.0, 0.0], [2.2, 0.09, -4.0], [2.46, -0.15, 6.0], [2.64, 0.07, 0.0], [2.82, -0.03, 0.0], [3.0, 0.0, 0.0]]
const _BODY_TOSS := [[1.2, 0.0, 0.0], [1.9, -0.08, -6.0], [2.3, 0.11, 10.0], [2.55, 0.03, 5.0], [2.85, -0.04, 0.0], [3.1, 0.0, 0.0]]

const _SOUND_TINT: Array[Color] = [
	Color(1.0, 0.42, 0.68), Color(0.6, 0.72, 1.0), Color(1.0, 0.8, 0.2), Color(1.0, 0.9, 0.3),
	Color(0.72, 0.72, 1.0), Color(1.0, 0.55, 0.15), Color(1.0, 0.7, 0.95),
]

var _shapes: Dictionary[String, Mesh] = {}

var _host: Node


## The ground only shakes for the Toons in the battle.
var shakes := true


func setup(host: Node) -> void:
	_host = host


## Starts one Toon's gag. The show is handed back to step() and finish().
func begin(actor: ToonActor, track: int, level: int, hit: bool) -> Dictionary:
	var show := {"actor": actor, "track": track, "level": level, "hit": hit, "done": {}, "rings": [], "shake": [], "bodies": [], "keys": [], "snap": []}
	if actor != null:
		show["owner"] = actor.get_instance_id()
		for child: Node in actor.get_children():
			if child is Node3D and String(child.name).is_valid_int():
				(show["bodies"] as Array).append({"node": child, "rest": (child as Node3D).position})
	match track:
		0:
			show["keys"] = _heal_body(level)
		1:
			var thrown := level < 3 or level == 5
			show["keys"] = _BODY_TOSS if thrown else _BODY_BUTTON
			show["snap"] = _SNAP_TOSS if thrown else _SNAP_BUTTON
		2:
			show["keys"] = _lure_body(level)
			if level == 6:
				show["snap"] = _SNAP_BUTTON
		3:
			show["keys"] = _sound_body(level)
		4:
			show["keys"] = _BODY_THROW
			show["snap"] = _SNAP_THROW
		5:
			show["keys"] = _squirt_body(level)
			if level == 0 or level >= 5:
				show["snap"] = _SNAP_BUTTON
		6:
			show["keys"] = _BODY_BUTTON
			show["snap"] = _SNAP_BUTTON
	return show


## The moment of the clip to draw now.
static func clip_time(show: Dictionary, elapsed: float) -> float:
	var snap: Array = show["snap"]
	if snap.is_empty() or elapsed <= float(snap[0]) or elapsed >= float(snap[1]):
		return elapsed
	var part := (elapsed - float(snap[0])) / (float(snap[1]) - float(snap[0]))
	return lerpf(float(snap[0]), float(snap[1]), pow(part, float(snap[2])))


## prop is the gag in the hand. cogs are rows of a Cog and whether it is hit.
func step(show: Dictionary, elapsed: float, prop: Node3D, cogs: Array, friends: Array = []) -> void:
	show["now"] = elapsed
	_bend_body(show, elapsed, cogs)
	match int(show["track"]):
		0:
			_heal(show, elapsed, prop, friends)
		1:
			_trap(show, elapsed, prop, cogs)
		2:
			_lure(show, elapsed, prop, cogs)
		3:
			_sound(show, elapsed, prop, cogs)
		4:
			_throw(show, elapsed, prop, cogs)
		5:
			_squirt(show, elapsed, prop, cogs)
		6:
			_drop(show, elapsed, prop, cogs)
	_step_rings(show, elapsed)
	_step_shake(show, elapsed)


## Stands the Toon and the camera back up, however the gag ended.
func finish(show: Dictionary) -> void:
	for item: Dictionary in show["bodies"]:
		var node: Variant = item["node"]
		if is_instance_valid(node):
			(node as Node3D).transform = Transform3D(_body_of(show), item["rest"])
	for item: Dictionary in show["rings"]:
		if is_instance_valid(item["node"]):
			(item["node"] as Node).queue_free()
	(show["rings"] as Array).clear()
	var camera: Variant = show.get("camera")
	if camera is Camera3D and is_instance_valid(camera):
		(camera as Camera3D).v_offset = 0.0
		(camera as Camera3D).h_offset = 0.0


# ------------------------------------------------------------------ the Toon

func _bend_body(show: Dictionary, elapsed: float, cogs: Array) -> void:
	var actor: ToonActor = show["actor"]
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var stretch := 0.0
	var lean := 0.0
	var keys: Array = show["keys"]
	for index: int in keys.size() - 1:
		var from: Array = keys[index]
		var to: Array = keys[index + 1]
		if elapsed >= float(from[0]) and elapsed < float(to[0]):
			var part := smoothstep(0.0, 1.0, (elapsed - float(from[0])) / (float(to[0]) - float(from[0])))
			stretch = lerpf(float(from[1]), float(to[1]), part)
			lean = lerpf(float(from[2]), float(to[2]), part)
			if from.size() > 3:
				# Straining: a quick tremble that dies down as the stretch ends.
				stretch += sin(elapsed * 58.0) * float(from[3])
				lean += sin(elapsed * 43.0) * float(from[3]) * 60.0
	var ahead := ahead_of(actor, cogs)
	var bend := Basis(Vector3.UP.cross(ahead).normalized(), deg_to_rad(lean)) * Basis.from_scale(Vector3(1.0 - stretch * 0.55, 1.0 + stretch, 1.0 - stretch * 0.55))
	var world := actor.global_basis
	var local := world.inverse() * bend * world
	var stands := _body_of(show)
	for item: Dictionary in show["bodies"]:
		var node: Variant = item["node"]
		if is_instance_valid(node):
			(node as Node3D).transform = Transform3D(local, Vector3.ZERO) * Transform3D(stands, item["rest"])


## A cheesy effect can start or wear off in the middle of a gag.
func _body_of(show: Dictionary) -> Basis:
	var actor: Variant = show["actor"]
	return (actor as ToonActor).effect_body() if is_instance_valid(actor) else Basis.IDENTITY


func ahead_of(actor: ToonActor, cogs: Array) -> Vector3:
	for row: Dictionary in cogs:
		var cog: Variant = row.get("cog")
		if is_instance_valid(cog) and cog is Node3D and (cog as Node3D).is_inside_tree():
			var way := (cog as Node3D).global_position - actor.global_position
			way.y = 0.0
			if way.length_squared() > 0.1:
				return way.normalized()
	var facing: Vector3 = _host.call("_forward", actor)
	return facing


static func _heal_body(level: int) -> Array:
	match level:
		0:
			return [[0.6, 0.0, 0.0], [1.0, 0.04, 5.0, 0.012], [2.6, 0.04, 5.0, 0.012], [3.0, 0.0, 0.0]]
		1:
			return [[1.2, 0.0, 0.0], [1.7, 0.09, -7.0], [2.0, -0.08, 8.0, 0.02], [3.2, -0.02, 5.0], [3.6, 0.0, 0.0]]
		2:
			return [[1.0, 0.0, 0.0], [1.6, -0.06, -5.0], [2.0, 0.08, 8.0], [2.4, 0.0, 0.0]]
		3:
			return [[0.4, 0.0, 0.0], [0.8, -0.08, 0.0], [1.2, 0.07, 0.0], [1.6, -0.08, 0.0], [2.0, 0.07, 0.0], [2.4, -0.08, 0.0], [2.8, 0.07, 0.0], [3.2, 0.0, 0.0]]
		4:
			return [[0.8, 0.0, 0.0], [1.4, 0.08, -5.0], [2.0, -0.04, 6.0], [2.6, 0.0, 0.0]]
	return []


static func _lure_body(level: int) -> Array:
	match level:
		1, 3:
			var pull := 0.012 if level == 1 else 0.024
			return [[0.8, 0.0, 0.0], [1.4, -0.05, -6.0, pull], [3.6, -0.07, -11.0, pull], [4.0, 0.08, 3.0], [4.4, 0.0, 0.0]]
		5:
			return [[0.6, 0.0, 0.0], [1.2, 0.05, 5.0], [1.8, -0.03, 9.0], [2.4, 0.05, 5.0], [3.0, -0.03, 9.0], [3.6, 0.0, 0.0]]
		6:
			return _BODY_BUTTON
	return [[0.7, 0.0, 0.0], [1.2, -0.08, -9.0], [1.6, 0.10, 10.0], [2.1, 0.0, 2.0], [3.2, 0.0, 2.0], [3.6, -0.08, -9.0, 0.012], [4.8, -0.02, -4.0], [5.2, 0.0, 0.0]]


static func _sound_body(level: int) -> Array:
	if level >= 6:
		return [[1.2, 0.0, 0.0], [1.9, 0.10, -7.0], [2.2, -0.05, 5.0, 0.006], [5.6, 0.02, 7.0, 0.018], [8.2, 0.0, 3.0], [8.8, 0.0, 0.0]]
	var note := 1.7 if level == 2 else 2.45
	var force := 0.012 + 0.005 * float(level)
	return [[note - 1.0, 0.0, 0.0], [note - 0.18, 0.12, -9.0], [note, -0.12, 9.0, force], [note + 0.85, -0.05, 6.0], [note + 1.2, 0.03, 0.0], [note + 1.4, 0.0, 0.0]]


static func _squirt_body(level: int) -> Array:
	match level:
		0:
			return [[1.9, 0.0, 0.0], [2.32, 0.10, -7.0], [2.5, -0.09, 9.0, 0.01], [2.85, 0.03, 2.0], [3.1, 0.0, 0.0]]
		1:
			return [[1.2, 0.0, 0.0], [2.4, 0.05, -3.0], [3.2, 0.12, -10.0], [3.42, -0.10, 12.0], [3.75, 0.03, 2.0], [4.0, 0.0, 0.0]]
		2:
			return [[1.2, 0.0, 0.0], [1.85, -0.03, 3.0], [2.0, 0.02, -7.0, 0.012], [2.42, 0.0, -4.0], [2.7, 0.0, 0.0]]
		3:
			return [[1.0, 0.0, 0.0], [1.6, -0.05, 2.0, 0.014], [2.2, -0.08, 5.0], [2.32, 0.09, -8.0], [2.7, 0.0, 0.0]]
		4:
			return [[2.3, 0.0, 0.0], [2.75, -0.06, 6.0], [2.9, 0.02, -7.0, 0.02], [4.7, 0.02, -7.0, 0.02], [5.0, 0.0, 0.0]]
	return _BODY_BUTTON


# ------------------------------------------------------------------ the gags

func _throw(show: Dictionary, elapsed: float, pie: Node3D, cogs: Array) -> void:
	var level := int(show["level"])
	var tint := pie_color(level)
	var big := 0.6 + 0.13 * float(level)
	if _at(show, "leave", elapsed, 2.7) and _usable(pie):
		_burst(show, "puff", [_DUST], pie.global_position, 10, 0.10 + 0.016 * level, 3.4, 0.4, 0.0)
	if _between(elapsed, 2.7, 3.1) and _usable(pie) and pie.visible:
		var trail := _follow(show, "trail", "blob", [tint, tint.lightened(0.35)], 46, 0.11 + 0.012 * level, 0.42)
		trail.global_position = pie.global_position
		if level >= 5:
			_follow(show, "glitter", "star", _PARTY, 34, 0.30, 0.55).global_position = pie.global_position
	else:
		_stop(show, ["trail", "glitter"])
	if elapsed >= 3.0 and not _seen(show, "land"):
		for cog: Node3D in _struck(cogs):
			var face := cog.global_position + Vector3.UP * _TALL
			# From behind the word, so SPLAT! stays readable.
			var behind := _behind(face, 0.7)
			_burst(show, "blob", [tint, tint.lightened(0.3), tint.darkened(0.12)], behind, 24 + 8 * level, 0.10 + 0.017 * level, 8.0 + level * 0.6, 0.95, -17.0, Vector3.UP, 180.0, 0.5 * big)
			_burst(show, "drip", [tint, tint.lightened(0.2)], behind, 6 + level, 0.15 + 0.012 * level, 2.2, 1.1, -7.0, Vector3.UP, 180.0, 0.7 * big)
			_ring(show, face, Vector3.ZERO, tint.lightened(0.35), 0.4, 3.4 * big, 0.32, 0.2)
			_burst(show, "star", [_GOLD, _WHITE], face, 4 + level, 0.45 + 0.05 * level, 5.0, 0.6, -3.0)
			if level >= 5:
				_burst(show, "spark", _PARTY, face, 26, 0.32, 8.5, 0.9, -9.0)
				_ring(show, face, Vector3.ZERO, _PINK, 0.4, 7.0, 0.5, 0.14)
		if not _struck(cogs).is_empty():
			_shake(show, elapsed, 0.03 + 0.022 * level, 0.35)


## What a pie leaves behind.
static func pie_color(level: int) -> Color:
	match level:
		0, 5:
			return Color(1.0, 0.5, 0.75)
		2, 4:
			return Color(1.0, 0.96, 0.78)
		6:
			return Color(1.0, 0.82, 0.92)
	return Color(0.5, 0.17, 0.68)


func _squirt(show: Dictionary, elapsed: float, nozzle: Node3D, cogs: Array) -> void:
	var level := int(show["level"])
	if level >= 5:
		_sky(show, elapsed, level, cogs)
		return
	var starts: Array[float] = [2.5, 3.4167, 2.0, 2.2583, 2.8]
	var holds: Array[float] = [0.3, 0.2, 0.4, 0.2, 2.0]
	var start := starts[level]
	var stop := start + holds[level]
	var from := nozzle.global_position if _usable(nozzle) else Vector3.INF
	if show.has("from"):
		from = show["from"]
	if level == 3 and _between(elapsed, 1.5, start) and from.is_finite():
		_follow(show, "fizz", "blob", [_WHITE, _SKY.lightened(0.4)], 22, 0.07, 0.5).global_position = from
	else:
		_stop(show, ["fizz"])
	if _between(elapsed, start, stop) and from.is_finite():
		var spit := _follow(show, "spit", "blob", [_SKY, _WHITE, _SKY.lightened(0.3)], 40 + 14 * level, 0.07 + 0.012 * level, 0.45, 3.0, -9.0)
		spit.global_position = from
		var index := 0
		for cog: Node3D in _struck(cogs):
			if elapsed >= start + 0.1:
				var chest := cog.global_position + Vector3.UP * _TALL * 0.66
				var splash := _follow(show, "splash%d" % index, "blob", [_SKY, _WHITE, _SKY.lightened(0.35)], 70 + 24 * level, 0.10 + 0.018 * level, 0.6, 5.5, -15.0)
				splash.global_position = chest
			index += 1
	else:
		_stop(show, ["spit", "splash0", "splash1", "splash2", "splash3"])
	if elapsed >= start + 0.1 and not _seen(show, "wet"):
		for cog: Node3D in _struck(cogs):
			var chest := cog.global_position + Vector3.UP * _TALL * 0.66
			_ring(show, chest, Vector3.ZERO, _SKY.lightened(0.3), 0.3, 2.6 + level * 0.5, 0.35, 0.18)
			_burst(show, "puff", [Color(0.88, 0.96, 1.0)], chest, 6 + level * 2, 0.28 + 0.05 * level, 3.0, 0.55, 1.0)
		if level == 4 and not _struck(cogs).is_empty():
			_shake(show, elapsed, 0.045, 1.9)


func _sky(show: Dictionary, elapsed: float, level: int, cogs: Array) -> void:
	_press(show, elapsed)
	if level == 5:
		if elapsed >= 2.9 and not _seen(show, "bolt"):
			for cog: Node3D in _struck(cogs):
				var head := cog.global_position + Vector3.UP * _TALL
				_burst(show, "spark", [Color(1.0, 0.92, 0.3), _WHITE], head, 20, 0.42, 7.0, 0.55, -4.0)
				_ring(show, head, Vector3.ZERO, Color(1.0, 0.93, 0.4), 0.4, 4.6, 0.35, 0.2)
				_ring(show, cog.global_position + Vector3.UP * 0.08, Vector3.UP, _SKY.lightened(0.3), 0.4, 5.0, 0.6, 0.16)
			if not _struck(cogs).is_empty():
				_shake(show, elapsed, 0.1, 0.4)
		if _between(elapsed, 2.9, 6.1):
			var index := 0
			for cog: Node3D in _struck(cogs):
				var puddle := _follow(show, "rain%d" % index, "blob", [_SKY, _WHITE], 52, 0.09, 0.45, 3.0, -12.0, 1.5)
				puddle.global_position = cog.global_position + Vector3.UP * 0.15
				index += 1
		else:
			_stop(show, ["rain0", "rain1", "rain2", "rain3"])
		return
	var number := 0
	for row: Dictionary in cogs:
		var cog := row.get("cog") as Node3D if is_instance_valid(row.get("cog")) else null
		if cog == null:
			continue
		var delay := float(int(cog.get_meta("do_id", 0)) % 5) * 0.12
		if not show.has("ground%d" % number):
			show["ground%d" % number] = cog.global_position
		var ground: Vector3 = show["ground%d" % number]
		if _between(elapsed, 2.0 + delay, 2.6 + delay):
			_follow(show, "rumble%d" % number, "puff", [Color(0.66, 0.47, 0.28), Color(0.8, 0.62, 0.42)], 26, 0.22, 0.5, 2.6, -8.0, 0.8).global_position = ground
		else:
			_stop(show, ["rumble%d" % number])
		if elapsed >= 2.6 + delay and not _seen(show, "burst%d" % number):
			_burst(show, "puff", [Color(0.66, 0.47, 0.28), Color(0.8, 0.62, 0.42)], ground, 20, 0.42, 7.5, 0.9, -14.0, Vector3.UP, 62.0)
			_ring(show, ground + Vector3.UP * 0.08, Vector3.UP, _SKY.lightened(0.4), 0.5, 8.0, 0.7, 0.14)
			_shake(show, elapsed, 0.14, 0.8)
		if _between(elapsed, 2.7 + delay, 4.2 + delay):
			_follow(show, "jet%d" % number, "blob", [_SKY, _WHITE, _SKY.lightened(0.35)], 130, 0.2, 1.1, 13.0, -20.0, 0.5, Vector3.UP, 24.0).global_position = ground + Vector3.UP
		else:
			_stop(show, ["jet%d" % number])
		number += 1


func _drop(show: Dictionary, elapsed: float, _prop: Node3D, cogs: Array) -> void:
	_press(show, elapsed)
	var level := int(show["level"])
	var falls: Array[float] = [0.5, 0.1667, 0.0417, 0.4583, 0.4583, 0.4583, 0.0833]
	if elapsed < 4.3 + falls[level] or _seen(show, "crash"):
		return
	var heavy := float(level) / 6.0
	var hit := false
	for row: Dictionary in cogs:
		var cog := row.get("cog") as Node3D if is_instance_valid(row.get("cog")) else null
		if cog == null:
			continue
		var ground := cog.global_position
		var struck := bool(row.get("hit", false))
		if not struck and level >= 3:
			ground += (_host.call("_forward", cog) as Vector3) * 5.0
		if struck or level >= 1:
			_land(show, ground, 0.55 + heavy * 1.5)
		if struck:
			hit = true
			var head := ground + Vector3.UP * (_TALL if level < 3 else 2.6)
			_burst(show, "star", [_GOLD, _WHITE, _GOLD.lightened(0.3)], head, 6 + level * 2, 0.5 + heavy * 0.35, 5.5 + heavy * 3.0, 0.8, -6.0)
			_ring(show, head, Vector3.ZERO, _GOLD.lightened(0.3), 0.4, 3.2 + heavy * 5.0, 0.35, 0.2)
			match level:
				0:
					_burst(show, "puff", [Color(0.86, 0.42, 0.24), Color(0.4, 0.26, 0.16)], head, 14, 0.17, 5.0, 0.8, -16.0)
				1:
					_burst(show, "puff", [Color(0.93, 0.78, 0.5)], head, 24, 0.13, 4.5, 0.9, -13.0)
				5:
					_burst(show, "note", _PARTY, head, 18, 0.62, 6.5, 1.2, -2.0)
				6:
					_burst(show, "blob", [_SKY, _WHITE], ground, 44, 0.24, 11.0, 1.1, -18.0, Vector3.UP, 70.0)
	_shake(show, elapsed, (0.05 + heavy * 0.24) * (1.0 if hit else 0.6), 0.35 + heavy * 0.4)


func _trap(show: Dictionary, elapsed: float, prop: Node3D, cogs: Array) -> void:
	var level := int(show["level"])
	var thrown := level < 3 or level == 5
	if not thrown:
		_press(show, elapsed)
	if not _usable(prop) or not prop.visible:
		return
	if thrown and _between(elapsed, 2.3, 3.2):
		var tints: Array = [[_GOLD, _WHITE], [_WHITE, Color(0.75, 0.84, 1.0)], _PARTY, [], [], [Color(1.0, 0.6, 0.15), _GOLD]][level]
		_follow(show, "trail", "spark", tints, 30, 0.24, 0.4).global_position = prop.global_position
	else:
		_stop(show, ["trail"])
	var lands: Array[float] = [3.2, 3.4, 3.15, 2.55, 2.55, 3.2, 2.55]
	if elapsed >= lands[level] and not _seen(show, "down"):
		_land(show, prop.global_position, 0.55 if thrown else (0.95 if level < 6 else 1.6))
		if level == 6:
			_shake(show, elapsed, 0.09, 0.7)
	if elapsed >= (3.45 if level != 2 else 3.5) and not _seen(show, "ready"):
		# The trap is set. A wink says so.
		_burst(show, "spark", [_WHITE, _GOLD], prop.global_position + Vector3.UP * 0.5, 7, 0.42, 2.2, 0.6, 0.0, Vector3.UP, 80.0)
		_ring(show, prop.global_position + Vector3.UP * 0.1, Vector3.UP, _GOLD, 0.5, 4.2 if level < 6 else 9.0, 0.5, 0.12)
	if cogs.is_empty():
		return


func _lure(show: Dictionary, elapsed: float, prop: Node3D, cogs: Array) -> void:
	var level := int(show["level"])
	var caught: Array[float] = [3.5, 3.7, 3.5, 3.7, 3.5, 2.6, 3.8]
	match level:
		1, 3:
			var reach := 1.0 if level == 1 else 1.55
			var beat := int((elapsed - 1.0) / 0.22)
			if _between(elapsed, 1.0, 4.4) and _usable(prop) and beat != int(show.get("beat", -1)):
				show["beat"] = beat
				for cog: Node3D in _all(cogs):
					# The pull runs from the Cog back to the magnet and closes in on it.
					_ring(show, cog.global_position + Vector3.UP * 2.8, prop.global_position - cog.global_position - Vector3.UP * 2.8, _RED if beat % 2 == 0 else _SKY, 2.6 * reach, 0.7 * reach, 0.6, 0.2, prop.global_position)
		5:
			var beat := int((elapsed - 1.1) / 0.2)
			if _between(elapsed, 1.1, 3.5) and _usable(prop) and beat != int(show.get("beat", -1)):
				show["beat"] = beat
				for cog: Node3D in _all(cogs):
					var head := cog.global_position + Vector3.UP * _TALL
					_ring(show, prop.global_position, head - prop.global_position, _PINK if beat % 2 == 0 else _GOLD, 0.7, 3.4, 0.7, 0.24, head)
		6:
			_press(show, elapsed)
			if _between(elapsed, 2.6, 6.6) and _usable(prop):
				_follow(show, "dazzle", "star", _PARTY, 16, 0.32, 0.9, 1.4, 0.0, 2.0).global_position = prop.global_position + Vector3.UP * 3.7
			else:
				_stop(show, ["dazzle"])
			if elapsed >= 2.55 and not _seen(show, "stand") and _usable(prop):
				_land(show, prop.global_position, 0.7)
		_:
			if elapsed >= 1.55 and not _seen(show, "cast") and _usable(prop):
				_burst(show, "spark", [_WHITE, _GOLD], prop.global_position + Vector3.UP, 7, 0.3, 3.0, 0.5, 0.0)
			if _between(elapsed, 1.8, 3.5):
				var index := 0
				for cog: Node3D in _all(cogs):
					var nose := cog.global_position + (_host.call("_forward", cog) as Vector3) * 1.9 + Vector3.UP * 2.6
					_follow(show, "money%d" % index, "text$", [_GREEN, _GOLD], 5 + level * 2, 0.55 + 0.08 * level, 0.9, 1.3, 1.5, 0.7).global_position = nose
					index += 1
			else:
				_stop(show, ["money0", "money1", "money2", "money3"])
	if elapsed >= caught[level] and not _seen(show, "caught"):
		for cog: Node3D in _struck(cogs):
			var head := cog.global_position + Vector3.UP * (_TALL + 1.0)
			_burst(show, "heart" if level < 5 else "star", [_PINK, _GOLD], head, 9, 0.5, 3.2, 1.1, 0.5, Vector3.UP, 70.0)
			_ring(show, head - Vector3.UP * 0.8, Vector3.ZERO, _PINK, 0.4, 3.0, 0.4, 0.18)


func _sound(show: Dictionary, elapsed: float, horn: Node3D, cogs: Array) -> void:
	var level := int(show["level"])
	var tint := _SOUND_TINT[level]
	if elapsed >= 1.05 and not _seen(show, "appear") and _usable(horn):
		_burst(show, "star", [tint, _WHITE], horn.global_position, 7, 0.32, 2.6, 0.45, 0.0)
	if not _usable(horn):
		return
	var actor: ToonActor = show["actor"]
	var note := 1.7 if level == 2 else (2.15 if level >= 6 else 2.45)
	var lasts := 0.8 if level < 6 else 5.6
	var every := 0.16 if level < 6 else 0.4
	var ahead := ahead_of(actor, cogs)
	var mouth := horn.global_position + ahead * (0.9 + 0.12 * level)
	if level >= 6:
		mouth = horn.to_global(SINGER_MOUTH)
	if _between(elapsed, note, note + lasts):
		var beat := int((elapsed - note) / every)
		if beat != int(show.get("beat", -1)) and level < 6:
			show["beat"] = beat
			var far := mouth + ahead * 11.0 + Vector3.UP * 0.8
			_ring(show, mouth, ahead, tint if beat % 2 == 0 else _WHITE, 0.6, 5.0 + 0.9 * level, 0.6, 0.12, far)
		_follow(show, "notes", "note", [tint, _WHITE, _GOLD], 16 + level * 2, 0.46 + 0.03 * level, 0.85, 7.0, 1.0, 0.4, ahead, 32.0).global_position = mouth
	else:
		_stop(show, ["notes"])
	if elapsed >= note and not _seen(show, "blast"):
		_burst(show, "puff", [_DUST], mouth, 9 + level * 2, 0.12 + 0.02 * level, 5.5, 0.4, 0.0, ahead, 45.0)
		if level < 6:
			_shake(show, elapsed, 0.02 + 0.025 * level, 0.7)
	var react := 5.8 if level >= 6 else 2.8
	if elapsed >= react and not _seen(show, "heard"):
		for cog: Node3D in _struck(cogs):
			var head := cog.global_position + Vector3.UP * _TALL
			_burst(show, "star", [tint, _GOLD], head, 7 + level, 0.42 + 0.03 * level, 5.0, 0.7, -4.0)
			_ring(show, head, Vector3.ZERO, tint, 0.4, 3.0 + 0.4 * level, 0.35, 0.2)
		if level >= 6:
			_shake(show, elapsed, 0.2, 0.9)


func _heal(show: Dictionary, elapsed: float, prop: Node3D, friends: Array) -> void:
	var level := int(show["level"])
	var actor: ToonActor = show["actor"]
	match level:
		0:
			_while(show, "tickle", _between(elapsed, 0.8, 2.6) and _usable(prop), "leaf", [_GOLD, Color(1.0, 0.95, 0.65)], 9, 0.34, 1.0, prop, Vector3.ZERO, 1.6, -1.5)
		1:
			if _between(elapsed, 2.2, 3.3) and _usable(prop):
				var ahead := ahead_of(actor, [])
				_follow(show, "joke", "textHA!", _PARTY, 7, 0.7, 0.9, 5.5, 1.2, 0.3, ahead, 26.0).global_position = prop.global_position + ahead * 1.6
			else:
				_stop(show, ["joke"])
		2:
			_while(show, "kiss", _between(elapsed, 1.5, 2.6), "heart", [_PINK, _RED], 12, 0.42, 0.9, actor, Vector3.UP * 2.6, 2.4, 1.2)
		3:
			_while(show, "dance", _between(elapsed, 0.5, 4.4), "note", _PARTY, 11, 0.5, 1.1, actor, Vector3.UP * 2.4, 2.6, 0.6)
		4:
			if elapsed >= 1.5 and elapsed < 3.4:
				var goal: Node3D = friends[0] if not friends.is_empty() and is_instance_valid(friends[0]) else actor
				var flown := (elapsed - 1.5) / 1.9
				var spot := actor.global_position.lerp(goal.global_position + Vector3.UP * 2.2, flown) + Vector3.UP * (sin(flown * PI) * 1.8 + 1.4 * (1.0 - flown))
				var side := Vector3(cos(elapsed * 11.0), sin(elapsed * 14.0) * 0.5, sin(elapsed * 11.0)) * 0.55
				_follow(show, "pixie", "spark", [_MINT, _WHITE, _GOLD, _PINK], 95, 0.32, 0.85, 1.1, -1.6, 0.25).global_position = spot + side
				_follow(show, "pixie2", "star", [_GOLD, _MINT], 40, 0.24, 0.7, 0.9, -1.2, 0.2).global_position = spot - side
			else:
				_stop(show, ["pixie", "pixie2"])
		5:
			_while(show, "juggle", _between(elapsed, 0.8, 7.0), "star", _PARTY, 13, 0.34, 0.9, actor, Vector3.UP * 4.6, 2.0, -3.0)
		6:
			_while(show, "climb", _between(elapsed, 1.6, 5.8), "spark", [_WHITE, _GOLD], 9, 0.3, 0.8, actor, Vector3.UP * 2.0, 1.6, 0.0)
	# The laff lands a beat into every Toon-Up. The pixie dust gets there first.
	var joy := 3.35 if level == 4 else 1.4
	if elapsed >= joy and not _seen(show, "joy"):
		var shape: String = ["star", "star", "heart", "note", "star", "star", "heart"][level]
		for friend: Variant in friends:
			if not is_instance_valid(friend) or not (friend is Node3D) or not (friend as Node3D).is_inside_tree():
				continue
			var feet := (friend as Node3D).global_position
			_burst(show, shape, [_MINT, _GREEN, _GOLD, _WHITE], feet + Vector3.UP * 0.9, 16 + level * 4, 0.36 + 0.03 * level, 3.6, 1.35, 1.0, Vector3.UP, 38.0, 1.1)
			_burst(show, "plus", [_GREEN, _MINT], feet + Vector3.UP * 1.2, 7 + level, 0.42, 2.8, 1.3, 1.2, Vector3.UP, 28.0, 0.9)
			for turn: int in 3:
				_ring(show, feet + Vector3.UP * (0.12 + turn * 0.02), Vector3.UP, _MINT if turn != 1 else _WHITE, 2.9 - 0.4 * turn, 2.0, 0.95, 0.12, feet + Vector3.UP * (4.2 - turn * 0.7))


## The red button goes down for every gag that falls, pops up or is wheeled in.
func _press(show: Dictionary, elapsed: float) -> void:
	if elapsed < 2.44 or _seen(show, "press"):
		return
	var actor: ToonActor = show["actor"]
	if not is_instance_valid(actor):
		return
	var hand := actor.find_child("def_joint_left_hold", true, false) as Node3D
	var at := hand.global_position if hand != null else actor.global_position + Vector3.UP * 1.8
	_burst(show, "star", [_RED.lightened(0.3), _GOLD], at + Vector3.UP * 0.5, 8, 0.28, 3.2, 0.45, -2.0, Vector3.UP, 75.0)
	_ring(show, at + Vector3.UP * 0.4, Vector3.ZERO, _GOLD, 0.2, 1.7, 0.28, 0.22)


# ------------------------------------------------------------------ the pieces

static func _between(elapsed: float, from: float, to: float) -> bool:
	return elapsed >= from and elapsed < to


static func _usable(node: Variant) -> bool:
	return is_instance_valid(node) and node is Node3D and (node as Node3D).is_inside_tree()


static func _at(show: Dictionary, id: String, elapsed: float, when: float) -> bool:
	return elapsed >= when and not _seen(show, id)


## False the first time, true ever after.
static func _seen(show: Dictionary, id: String) -> bool:
	var done: Dictionary = show["done"]
	if done.has(id):
		return true
	done[id] = true
	return false


static func _struck(cogs: Array) -> Array[Node3D]:
	return _all(cogs.filter(func(row: Dictionary) -> bool: return bool(row.get("hit", false))))


static func _all(cogs: Array) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for row: Dictionary in cogs:
		if _usable(row.get("cog")):
			found.append(row["cog"])
	return found


func _behind(spot: Vector3, depth: float) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return spot
	return spot + (spot - camera.global_position).normalized() * depth


func _keep(show: Dictionary, node: Node3D) -> void:
	node.set_meta("gag_owner", int(show.get("owner", 0)))
	_host.add_child(node)
	var kept: Array = _host.get("_spawned")
	kept.append(node)


## Dust rolls out along the ground from where something heavy came down.
func _land(show: Dictionary, ground: Vector3, size: float) -> void:
	var dust := _cloud("puff", [_DUST, Color(0.86, 0.8, 0.72)], 22 + int(size * 20.0), 0.13 * size + 0.09, 0.7)
	var way := dust.process_material as ParticleProcessMaterial
	way.direction = Vector3(1.0, 0.12, 0.0)
	way.spread = 180.0
	way.flatness = 0.92
	way.initial_velocity_min = 3.5 * size + 2.0
	way.initial_velocity_max = 7.0 * size + 2.5
	way.damping_min = 4.0
	way.damping_max = 7.0
	way.emission_sphere_radius = 0.6 * size
	way.gravity = Vector3(0.0, 0.8, 0.0)
	_fire(show, dust, ground + Vector3.UP * 0.25)
	_ring(show, ground + Vector3.UP * 0.07, Vector3.UP, _DUST, 0.6, 5.0 * size + 1.0, 0.45, 0.12)


func _burst(show: Dictionary, shape: String, tints: Array, at: Vector3, amount: int, size: float, speed: float, life: float, pull: float, way := Vector3.UP, spread := 180.0, wide := 0.15) -> void:
	var cloud := _cloud(shape, tints, amount, size, life)
	_aim(cloud, speed, pull, way, spread, wide)
	_fire(show, cloud, at)


func _fire(show: Dictionary, cloud: GPUParticles3D, at: Vector3) -> void:
	cloud.one_shot = true
	cloud.explosiveness = 0.94
	_keep(show, cloud)
	cloud.global_position = at
	cloud.emitting = true


## A stream that goes on for as long as it is asked for, left behind as it moves.
func _follow(show: Dictionary, id: String, shape: String, tints: Array, amount: int, size: float, life: float, speed := 1.2, pull := -2.0, wide := 0.12, way := Vector3.UP, spread := 180.0) -> GPUParticles3D:
	var held: Variant = show.get("follow_" + id)
	if is_instance_valid(held):
		(held as GPUParticles3D).emitting = true
		return held
	var cloud := _cloud(shape, tints, amount, size, life)
	_aim(cloud, speed, pull, way, spread, wide)
	_keep(show, cloud)
	show["follow_" + id] = cloud
	return cloud


func _stop(show: Dictionary, ids: Array[String]) -> void:
	for id: String in ids:
		var held: Variant = show.get("follow_" + id)
		if is_instance_valid(held):
			(held as GPUParticles3D).emitting = false


func _while(show: Dictionary, id: String, on: bool, shape: String, tints: Array, amount: int, size: float, life: float, near: Node3D, lift: Vector3, speed: float, pull: float) -> void:
	if on and _usable(near):
		_follow(show, id, shape, tints, amount, size, life, speed, pull, 0.7).global_position = near.global_position + lift
	else:
		_stop(show, [id])


static func _aim(cloud: GPUParticles3D, speed: float, pull: float, way: Vector3, spread: float, wide: float) -> void:
	var process := cloud.process_material as ParticleProcessMaterial
	process.direction = way
	process.spread = spread
	process.initial_velocity_min = speed * 0.45
	process.initial_velocity_max = speed
	process.gravity = Vector3(0.0, pull, 0.0)
	process.emission_sphere_radius = wide


func _cloud(shape: String, tints: Array, amount: int, size: float, life: float) -> GPUParticles3D:
	var cloud := GPUParticles3D.new()
	cloud.amount = maxi(amount, 1)
	cloud.lifetime = life
	cloud.local_coords = false
	cloud.fixed_fps = 60
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.visibility_aabb = AABB(Vector3(-14, -10, -14), Vector3(28, 26, 28))
	var solid := shape == "puff" or shape == "blob" or shape == "drip"
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.scale_min = size * 0.6
	process.scale_max = size * 1.25
	var grow := Curve.new()
	if shape == "puff":
		grow.add_point(Vector2(0.0, 0.35))
		grow.add_point(Vector2(0.28, 1.0))
		grow.add_point(Vector2(1.0, 0.0))
	else:
		grow.add_point(Vector2(0.0, 0.5))
		grow.add_point(Vector2(0.14, 1.0))
		grow.add_point(Vector2(0.62, 0.85))
		grow.add_point(Vector2(1.0, 0.0))
	var sizes := CurveTexture.new()
	sizes.curve = grow
	process.scale_curve = sizes
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var stops := PackedFloat32Array()
	var colors := PackedColorArray()
	for index: int in tints.size():
		stops.append(float(index) / float(tints.size()))
		# The alpha of a solid drop is its finish: dust is matte and water shines.
		colors.append(Color(tints[index] as Color, 1.0 if not solid else (0.0 if shape == "puff" else 0.67)))
	ramp.offsets = stops
	ramp.colors = colors
	var picks := GradientTexture1D.new()
	picks.gradient = ramp
	process.color_initial_ramp = picks
	if not solid:
		var upright := shape == "heart" or shape == "plus" or shape == "note" or shape.begins_with("text")
		process.angle_min = -18.0 if upright else -180.0
		process.angle_max = 18.0 if upright else 180.0
		process.angular_velocity_min = -30.0 if upright else -260.0
		process.angular_velocity_max = 30.0 if upright else 260.0
	cloud.process_material = process
	cloud.draw_pass_1 = _shape(shape)
	return cloud


func _ring(show: Dictionary, at: Vector3, way: Vector3, tint: Color, from: float, to: float, life: float, width: float, goal := Vector3.INF) -> void:
	var ring := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	ring.mesh = card
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := ShaderMaterial.new()
	look.shader = _RING
	look.set_shader_parameter("tint", Color(tint, 0.95))
	look.set_shader_parameter("width", width)
	ring.material_override = look
	_keep(show, ring)
	ring.global_position = at
	ring.scale = Vector3.ONE * 0.01
	(show["rings"] as Array).append({"node": ring, "look": look, "born": float(show["now"]), "life": life, "from": from, "to": to, "at": at, "goal": goal if goal.is_finite() else at, "way": way.normalized()})


func _step_rings(show: Dictionary, elapsed: float) -> void:
	var left: Array = []
	var camera := get_viewport().get_camera_3d()
	for item: Dictionary in show["rings"]:
		var held: Variant = item["node"]
		if not is_instance_valid(held):
			continue
		var ring := held as MeshInstance3D
		var age := (elapsed - float(item["born"])) / float(item["life"])
		if age >= 1.0:
			ring.queue_free()
			continue
		left.append(item)
		var eased := 1.0 - pow(1.0 - age, 2.0)
		var way: Vector3 = item["way"]
		if way == Vector3.ZERO and camera != null:
			way = camera.global_basis.z
		var up := Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT
		var side := up.cross(way).normalized()
		var travel := age if item["goal"] != item["at"] else 0.0
		ring.global_transform = Transform3D(Basis(side, way.cross(side), way).scaled(Vector3.ONE * maxf(lerpf(float(item["from"]), float(item["to"]), eased), 0.01)), (item["at"] as Vector3).lerp(item["goal"], travel))
		(item["look"] as ShaderMaterial).set_shader_parameter("fade", clampf(age * 9.0, 0.0, 1.0) * (1.0 - smoothstep(0.55, 1.0, age)))
	show["rings"] = left


func _shake(show: Dictionary, elapsed: float, force: float, lasts: float) -> void:
	if not shakes:
		return
	show["shake"] = [elapsed, lasts, force]


func _step_shake(show: Dictionary, elapsed: float) -> void:
	var shake: Array = show["shake"]
	if shake.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	show["camera"] = camera
	var part := (elapsed - float(shake[0])) / float(shake[1])
	var force := float(shake[2]) * maxf(1.0 - part, 0.0)
	camera.v_offset = sin(elapsed * 61.0) * force
	camera.h_offset = sin(elapsed * 47.0) * force * 0.6
	if part >= 1.0:
		show["shake"] = []


func _shape(kind: String) -> Mesh:
	if _shapes.has(kind):
		return _shapes[kind]
	var made: Mesh = null
	if kind == "puff" or kind == "blob" or kind == "drip":
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0 if kind != "drip" else 3.4
		ball.radial_segments = 12
		ball.rings = 6
		var paint := ShaderMaterial.new()
		paint.shader = _PAINT
		ball.material = paint
		made = ball
	else:
		var look := ShaderMaterial.new()
		look.shader = _BIT
		if kind.begins_with("text"):
			var words := TextMesh.new()
			words.text = kind.trim_prefix("text")
			words.font = load(_FONT)
			words.font_size = 96
			words.pixel_size = 0.011
			words.depth = 0.0
			words.material = look
			made = words
		else:
			made = _flat(_outline(kind), look)
	_shapes[kind] = made
	return made


static func _outline(kind: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	match kind:
		"heart":
			for index: int in 32:
				var turn := TAU * float(index) / 32.0
				points.append(Vector2(16.0 * pow(sin(turn), 3.0), 13.0 * cos(turn) - 5.0 * cos(2.0 * turn) - 2.0 * cos(3.0 * turn) - cos(4.0 * turn)) / 32.0)
		"plus":
			for spot: Vector2 in [Vector2(-0.16, 0.5), Vector2(0.16, 0.5), Vector2(0.16, 0.16), Vector2(0.5, 0.16), Vector2(0.5, -0.16), Vector2(0.16, -0.16), Vector2(0.16, -0.5), Vector2(-0.16, -0.5), Vector2(-0.16, -0.16), Vector2(-0.5, -0.16), Vector2(-0.5, 0.16), Vector2(-0.16, 0.16)]:
				points.append(spot)
		"note":
			for index: int in 14:
				var turn := lerpf(0.35, TAU - 0.1, float(index) / 13.0)
				points.append(Vector2(-0.14 + cos(turn) * 0.25, -0.34 + sin(turn) * 0.19))
			for spot: Vector2 in [Vector2(0.21, -0.25), Vector2(0.21, 0.12), Vector2(0.36, 0.02), Vector2(0.44, -0.12), Vector2(0.47, 0.12), Vector2(0.35, 0.29), Vector2(0.21, 0.42), Vector2(0.21, 0.55), Vector2(0.10, 0.55)]:
				points.append(spot)
			points.reverse()
		"leaf":
			for index: int in 24:
				var turn := TAU * float(index) / 24.0
				points.append(Vector2(sin(turn) * 0.17 * (1.0 + 0.25 * cos(turn)), cos(turn) * 0.55))
		"spark":
			for index: int in 8:
				var turn := TAU * float(index) / 8.0
				points.append(Vector2(sin(turn), cos(turn)) * (0.55 if index % 2 == 0 else 0.13))
		_:
			for index: int in 10:
				var turn := TAU * float(index) / 10.0
				points.append(Vector2(sin(turn), cos(turn)) * (0.52 if index % 2 == 0 else 0.25))
	return points


## The shape in front of a darker, slightly bigger copy of itself.
static func _flat(points: PackedVector2Array, look: Material) -> ArrayMesh:
	var corners := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var cuts := Geometry2D.triangulate_polygon(points)
	for layer: int in 2:
		var ring := points
		if layer == 0:
			var wider := Geometry2D.offset_polygon(points, 0.075, Geometry2D.JOIN_ROUND)
			if not wider.is_empty():
				ring = wider[0]
		var first := corners.size()
		for spot: Vector2 in ring:
			corners.append(Vector3(spot.x, spot.y, 0.0))
			colors.append(Color(0.5, 0.42, 0.55) if layer == 0 else Color.WHITE)
		for index: int in (Geometry2D.triangulate_polygon(ring) if layer == 0 else cuts):
			indices.append(first + index)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, look)
	return mesh
