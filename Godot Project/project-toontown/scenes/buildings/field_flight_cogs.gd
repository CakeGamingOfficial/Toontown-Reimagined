extends Node3D
## The Legal Eagles and Bottom Feeders of the Lawbot Field Office. Where each one is comes
## from the game's clock alone, so a slow computer or a late Toon is right at once. The one
## thing a player's own computer decides is whether it was hit.

const _RULES := preload("res://scenes/buildings/field_flight_rules.gd")
const _COURSE := preload("res://scenes/buildings/field_flight_course.gd")

enum Part { HOME, RISE, WATCH, WIND, SWOOP, PASS, CLIMB, BACK }

## An eagle's middle, above its feet and above the foot of its nest.
const _MIDDLE := 4.0
const _SEAT := 8.0
const _FEEDER_SIZE := 0.8
const _SEE := 240.0
const _TOP := 42.0
## Frames of the landing clip where a Cog hangs from its propeller.
const _HANG_FRAMES := 10
const _FPS := 24.0

var eagles: Array[Eagle] = []
var feeders: Array[Feeder] = []
var _course: _COURSE
var _stars := 1
var _party := 1
var _pace := 1.0
var _guide: StreetCog


class Eagle:
	var id := 0
	var section := 0
	var nest := Vector3.ZERO
	var actor: StreetCog
	var start := -1000.0
	var free_at := -1.0
	var peer := 0
	var part := Part.HOME
	## Where its middle is now, and where it was the last time.
	var at := Vector3.ZERO
	var was := Vector3.ZERO
	var from := Vector3.ZERO
	var aim := Vector3.ZERO
	var pulled := Vector3.ZERO
	## Where the Toon it is after was last seen.
	var seen := Vector3.ZERO
	var heading := 0.0
	## Its propeller is out.
	var winged := false


class Feeder:
	var section := 0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var phase := 0.0
	var at := Vector3.ZERO
	var actor: StreetCog


static func files() -> PackedStringArray:
	return PackedStringArray(["res://assets/cogs/suits/le.glb", "res://assets/cogs/suits/bf.glb", "res://assets/cogs/props/propeller.glb"])


func steps(course: _COURSE, stars: int, party: int) -> Array[Callable]:
	_course = course
	_stars = stars
	_party = party
	_pace = _RULES.PACE[clampi(stars, 1, 5) - 1]
	var found: Array[Callable] = []
	for index in course.layouts.size():
		var from := Vector3(float(index) * _RULES.SECTION, 0.0, 0.0)
		var table: Dictionary = _RULES.table(course.layout, course.layouts[index])
		if not _RULES.nest_empty(index, stars):
			for nest: Vector3 in table["nests"]:
				var eagle := Eagle.new()
				eagle.id = eagles.size()
				eagle.section = index
				eagle.nest = from + nest
				eagle.at = _seat(eagle)
				eagle.was = eagle.at
				eagles.append(eagle)
				found.append(_dress_eagle.bind(eagle))
				found.append(_wing.bind(eagle, true))
		for row: Array in table["feeders"]:
			var feeder := Feeder.new()
			feeder.section = index
			feeder.from = from + (row[0] as Vector3)
			feeder.to = from + (row[1] as Vector3)
			feeder.phase = float(row[2])
			feeders.append(feeder)
			found.append(_dress_feeder.bind(feeder))
			found.append(_wing.bind(feeder, false))
	found.append(_dress_guide)
	# A Cog's pose is worked out the first time it is shown. These are shown now, a few at a
	# time, so that none has to be worked out in the middle of the game.
	for first in range(0, _HANG_FRAMES + 1, 2):
		found.append(_warm.bind("landing", first, 2))
	for first in range(0, 64, 2):
		found.append(_warm_rest.bind(2))
	for first in range(0, 120, 2):
		found.append(_warm.bind("glower", first, 2))
	return found


func _seat(eagle: Eagle) -> Vector3:
	return eagle.nest + Vector3(0.0, 0.0, _SEAT)


static func _row(code: String) -> Dictionary:
	for item: Variant in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return (item as Dictionary).duplicate()
	return {"code": code, "name": code, "dept": "l", "body": "a" if code == "le" else "c", "height": 5.0, "level": 1}


func _make(code: String) -> StreetCog:
	var cog := StreetCog.new()
	add_child(cog)
	cog.present(_row(code), {})
	cog.set_process(false)
	cog.visible = false
	return cog


func _dress_eagle(eagle: Eagle) -> void:
	eagle.actor = _make("le")
	_place(eagle.actor, eagle.at, 0.0, 0.0, 1.0, _MIDDLE)


func _dress_feeder(feeder: Feeder) -> void:
	feeder.actor = _make("bf")


## The propeller and the hanging pose are read now, so nothing is read in the middle of the game.
func _wing(row: RefCounted, seated: bool) -> void:
	var cog := row.get("actor") as StreetCog
	cog.call("_attach_propeller")
	cog.play_attack("landing", 0.0)
	if seated:
		cog.call("_detach_propeller")


func _dress_guide() -> void:
	_guide = _make("le")
	_guide.call("_attach_propeller")
	_guide.call("_detach_propeller")
	_guide.visible = true
	_place(_guide, guide_middle(), 0.0, 0.0, 1.0, _MIDDLE)


static func guide_middle() -> Vector3:
	return _COURSE.guide_place() + Vector3(0.0, 0.0, _SEAT)


func _warm(clip: String, first: int, count: int) -> void:
	for frame in range(first, first + count):
		if _guide != null:
			_guide.play_attack(clip, (float(frame) + 0.5) / _FPS)
		if clip == "landing" and not feeders.is_empty() and feeders[0].actor != null:
			feeders[0].actor.play_attack(clip, (float(frame) + 0.5) / _FPS)


func _warm_rest(count: int) -> void:
	for _frame in count:
		if _guide != null:
			_guide.play_step(false, 1.0 / _FPS)


## The briefing's own eagle glares at the camera, then takes off.
func play_guide(since: float, delta: float) -> void:
	if _guide == null:
		return
	var away := maxf(since - 5.0, 0.0)
	if since < 0.0:
		_guide.play_step(false, delta)
	elif away <= 0.0:
		_guide.play_attack("glower", since)
	else:
		_guide.call("_attach_propeller")
		_hang(_guide, since, delta)
	_place(_guide, guide_middle() + Vector3(0.0, 0.0, 6.0 * away * away), 0.0, 0.0, 1.0, _MIDDLE)


func drop_guide() -> void:
	if _guide != null:
		_guide.queue_free()
		_guide = null


## Hanging from the propeller, legs kicking a little.
func _hang(cog: StreetCog, t: float, delta: float) -> void:
	cog.play_attack("landing", (float(_HANG_FRAMES) * 0.5 + float(_HANG_FRAMES - 1) * 0.5 * sin(t * 5.0)) / _FPS)
	cog.call("_spin_propeller", delta, true)


## The middle of a Cog goes here. A lean of 90 is flat on its front.
func _place(cog: StreetCog, middle: Vector3, heading: float, lean: float, size: float, half: float) -> void:
	var facing := _course.line.facing(middle.x) * Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, -deg_to_rad(lean))
	cog.transform = Transform3D(facing.scaled_local(Vector3.ONE * size), _course.line.spot(middle) - facing.y * half)


## Heading 0 looks back along the course, at the Toons.
static func _facing(way: Vector3) -> float:
	return atan2(way.y, -way.x)


func busy(id: int, peer: int, stamp: float) -> Eagle:
	if id < 0 or id >= eagles.size():
		return null
	var eagle := eagles[id]
	eagle.start = stamp
	eagle.peer = peer
	eagle.free_at = stamp + _RULES.eagle_round(_stars, _party)
	eagle.seen = Vector3.ZERO
	eagle.part = Part.RISE
	return eagle


## True while the eagle is in its nest, or almost.
func at_home(eagle: Eagle, t: float) -> bool:
	return t < eagle.start or t >= eagle.start + _RULES.rest_from(_stars) + _RULES.HOME


func _part_at(eagle: Eagle, since: float) -> Part:
	var star := clampi(_stars, 1, 5) - 1
	if since < 0.0 or since >= _RULES.rest_from(_stars) + _RULES.HOME:
		return Part.HOME
	var left := since - _RULES.TAKE_OFF
	if left < 0.0:
		return Part.RISE
	left -= _RULES.WATCH[star]
	if left < 0.0:
		return Part.WATCH
	left -= _RULES.WIND[star]
	if left < 0.0:
		return Part.WIND
	left -= _RULES.SWOOP[star]
	if left < 0.0:
		return Part.SWOOP
	left -= _RULES.PASS
	if left < 0.0:
		return Part.PASS
	return Part.CLIMB if left < _RULES.CLIMB else Part.BACK


## Moves one eagle to where it is at `t`. `target` is the middle of the Toon it is after, or
## zero when nobody can see that Toon.
func move(eagle: Eagle, t: float, delta: float, target: Vector3) -> void:
	var star := clampi(_stars, 1, 5) - 1
	var since := t - eagle.start
	var before := eagle.part
	eagle.part = _part_at(eagle, since)
	eagle.was = eagle.at
	if target != Vector3.ZERO:
		eagle.seen = target
	elif eagle.seen == Vector3.ZERO:
		eagle.seen = eagle.nest + Vector3(-40.0, 0.0, 6.0)
	var home := _seat(eagle)
	var wind_from := _RULES.TAKE_OFF + _RULES.WATCH[star]
	var lean := 0.0
	var way := eagle.seen - eagle.at
	match eagle.part:
		Part.HOME:
			eagle.at = home
			way = Vector3(-1.0, 0.0, 0.0)
		Part.RISE:
			eagle.at = home + Vector3(0.0, 0.0, 5.0 * smoothstep(0.0, _RULES.TAKE_OFF, since))
			eagle.from = eagle.at
		Part.WATCH:
			if before == Part.HOME:
				eagle.from = home + Vector3(0.0, 0.0, 5.0)
			var goal := Vector3(eagle.nest.x - 7.0, eagle.seen.y, maxf(eagle.seen.z, eagle.nest.z + 5.0))
			eagle.from = eagle.from.move_toward(goal, 16.0 * delta)
			eagle.at = eagle.from + Vector3(0.0, 0.0, 0.4 * sin(t * 4.0))
		Part.WIND:
			if before != Part.WIND:
				# The aim is fixed here, once. From now on it can be dodged.
				eagle.aim = eagle.seen
				eagle.from = eagle.at
				eagle.pulled = eagle.from - (eagle.aim - eagle.from).normalized() * 4.0
			var amount := smoothstep(0.0, 1.0, (since - wind_from) / _RULES.WIND[star])
			eagle.at = eagle.from.lerp(eagle.pulled, amount)
			way = eagle.aim - eagle.from
			lean = -18.0 * amount
		Part.SWOOP, Part.PASS:
			if before < Part.WIND:
				eagle.aim = eagle.seen
				eagle.pulled = eagle.from
			way = eagle.aim - eagle.pulled
			var done := (since - wind_from - _RULES.WIND[star]) / _RULES.SWOOP[star]
			if eagle.part == Part.SWOOP:
				eagle.at = eagle.pulled.lerp(eagle.aim, done)
			else:
				eagle.at = eagle.aim + way.normalized() * 10.0 * (since - wind_from - _RULES.WIND[star] - _RULES.SWOOP[star])
			lean = 62.0 * smoothstep(0.0, 0.25, done)
			# It goes over and under things, never through the floor of the shaft.
			eagle.at.z = maxf(eagle.at.z, -14.0)
		Part.CLIMB:
			if before != Part.CLIMB:
				eagle.from = eagle.at
			var up := (since - _RULES.rest_from(_stars) + _RULES.CLIMB) / _RULES.CLIMB
			eagle.at = eagle.from.lerp(Vector3(eagle.from.x, eagle.from.y, _TOP), up * up)
			way = eagle.aim - eagle.pulled
			lean = 62.0 * (1.0 - up)
		Part.BACK:
			var down := (since - _RULES.rest_from(_stars)) / _RULES.HOME
			eagle.at = Vector3(home.x, home.y, _TOP).lerp(home, smoothstep(0.0, 1.0, down))
			way = Vector3(-1.0, 0.0, 0.0)
	if Vector2(way.x, way.y).length_squared() > 1.0 or eagle.part == Part.HOME:
		eagle.heading = lerp_angle(eagle.heading, _facing(way), 1.0 - exp(-10.0 * delta))
	var shown := _course.shows(eagle.section)
	if eagle.actor == null:
		return
	if eagle.actor.visible != shown:
		eagle.actor.visible = shown
	if not shown:
		return
	# busy() has already moved it on to RISE, so the last part can't say whether this is new.
	var flies := eagle.part != Part.HOME
	if flies != eagle.winged:
		eagle.winged = flies
		eagle.actor.call("_attach_propeller" if flies else "_detach_propeller")
	if eagle.part == Part.HOME:
		eagle.actor.play_step(false, delta)
	else:
		_hang(eagle.actor, t, delta)
	_place(eagle.actor, eagle.at, eagle.heading, lean, 1.0, _MIDDLE)


func move_feeder(feeder: Feeder, t: float, delta: float) -> void:
	# The table's place is the Feeder's feet, and 2.5 up is its middle.
	feeder.at = _RULES.feeder_at(feeder.from, feeder.to, feeder.phase, _pace, t) + Vector3(0.0, 0.0, 2.5)
	if feeder.actor == null:
		return
	var shown := _course.shows(feeder.section)
	if feeder.actor.visible != shown:
		feeder.actor.visible = shown
	if not shown:
		return
	var way := _RULES.feeder_at(feeder.from, feeder.to, feeder.phase, _pace, t + 0.1) - feeder.at
	_hang(feeder.actor, t + feeder.phase, delta)
	way.z = 0.0
	var heading := _facing(way + Vector3(-1.5, 0.0, 0.0))
	_place(feeder.actor, feeder.at + Vector3(0.0, 0.0, 0.5 * sin(t * 3.0 + feeder.phase)), heading, 14.0, _FEEDER_SIZE, 2.0)
