extends "res://scenes/cog_hq/course_game.gd"

## Mole Stomp, played on the field itself like DistributedMoleField. Moles come up all over
## the hills. The red ones are Cog moles, and touching one stomps it. A brown one throws
## the toon across the field. Everyone in the group sees the same moles, since the clock
## and the shuffle are shared, and stomps count for the whole group.

const _SAFE_SPOT := preload("res://scenes/streets/safe_spot.gd")
const _SIZE := 0.75
const _LOW := -2.5
## How near counts as touching: a red mole needs a real stomp, a brown one does not.
const _RED_NEAR := 2.2
const _BROWN_NEAR := 3.0
const _HIGH := 5.0
const _BREAK := 3.0
const _ROUNDS := 4
const _FLING := 3.0
const _FLING_UP := 48.0
const _SINK := 0.35

var _across := 6
var _along := 6
var _gap := Vector2(10.0, 10.0)
var _time := 60.0
var _began := 0.0
var _target := 5
var _round := -1
var _pops: Array[Dictionary] = []
var _hills: Array[Node3D] = []
var _moles: Array[Node3D] = []
var _hits: Dictionary = {}
var _heading_back := 0.0
var _fling: Dictionary = {}
var _eased := 0.0


func _ready() -> void:
	_across = maxi(int(spec.get("numSquaresX", 6)), 1)
	_along = maxi(int(spec.get("numSquaresY", 6)), 1)
	_gap = Vector2(float(spec.get("spacingX", 10.0)), float(spec.get("spacingY", 10.0)))
	_time = float(spec.get("timeToPlay", 60))
	for index: int in _across * _along:
		_add_hill(index)


func holds_camera() -> bool:
	return playing


func win_shared() -> void:
	_finish(true)


func _physics_process(delta: float) -> void:
	if done or toon == null:
		return
	_run_signs(delta)
	if not _fling.is_empty():
		_fly(delta)
	var here: Vector3 = toon.call("battle_point")
	var middle := at((_across - 1) * _gap.x * 0.5, (_along - 1) * _gap.y * 0.5)
	var far := Vector2(here.x - middle.x, here.z - middle.z).length()
	var reach := maxf(_across * _gap.x, _along * _gap.y) * 0.75
	if not playing:
		if heard("over") != null:
			_finish(false)
			return
		if far < reach and absf(here.y - middle.y) < 20.0 and not bool(toon.call("battle_busy")):
			_start()
		return
	if far > reach + 8.0 and _fling.is_empty():
		_stop()
		return
	_run(here)


## The first toon on the field starts the clock for the whole group.
func _start() -> void:
	var now := ToonNet.now()
	var began := float(heard("began", 0.0))
	if began <= 0.0 or now - began > (_time + _BREAK) * _ROUNDS:
		began = now
		tell("target", int(spec.get("molesBase", 4)) + int(spec.get("molesPerPlayer", 1)) * party())
		tell("began", began)
	playing = true
	_eased = 0.0
	_round = -1
	_open_signs()
	_show_title("Mole Stomp!\nJump on the red moles!", 4.0)


func _stop() -> void:
	playing = false
	_close_signs()
	for mole: Node3D in _moles:
		mole.visible = false


func _run(here: Vector3) -> void:
	_began = float(heard("began", _began))
	_target = int(heard("target", _target))
	var passed := maxf(ToonNet.now() - _began, 0.0)
	var round_now := int(passed / (_time + _BREAK))
	var clock := passed - round_now * (_time + _BREAK)
	if round_now != _round:
		if round_now >= _ROUNDS:
			tell("over", true)
			_finish(false)
			return
		_round = round_now
		_shuffle()
	if clock > _time:
		_lose_round()
		return
	var score := _score()
	_show_count("Moles Left: %d" % maxi(_target - score, 0))
	_show_clock(_time - clock)
	_move_moles(clock, here)
	if _score() >= _target:
		_finish(true)


var _lost := -1


func _lose_round() -> void:
	if _lost == _round:
		return
	_lost = _round
	for mole: Node3D in _moles:
		mole.visible = false
	hurt(hazard)
	sound("res://assets/audio/sfx/MG_neg_buzzer.ogg")
	if _round >= _ROUNDS - 1:
		_show_title("Stomp Failed! But the moles left.", _BREAK, Color(1.0, 0.45, 0.3))
	else:
		_show_title("Stomp Failed! Restarting...", _BREAK, Color(1.0, 0.45, 0.3))


func _score() -> int:
	var found := {}
	var head := "%s:hit:%d:" % [key(), _round]
	for mark: String in _TRIPS.marks():
		if mark.begins_with(head):
			found[mark.trim_prefix(head).to_int()] = true
	found.merge(_hits)
	return found.size()


## MoleFieldBase's schedule. The moles come faster as the round goes on.
func _shuffle() -> void:
	_pops.clear()
	_hits.clear()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([key(), int(_began), _round])
	var when := 3.0
	var rise := 1.0
	var stay := 7.0
	var sink := 1.0
	var wait := 1.5
	var order: Array[int] = []
	while when < _time:
		if order.is_empty():
			for index: int in _hills.size():
				order.append(index)
			for index: int in range(order.size() - 1, 0, -1):
				var other := dice.randi_range(0, index)
				var held := order[index]
				order[index] = order[other]
				order[other] = held
		var hill: int = order.pop_back()
		_pops.append({"at": when, "hill": hill, "red": dice.randi_range(0, 3) == 0, "rise": rise, "stay": stay, "sink": sink})
		when += rise + wait
		rise = maxf(rise * 0.95, 0.5)
		stay = maxf(stay * 0.95, 3.0)
		sink = maxf(sink * 0.95, 0.5)
		wait = maxf(wait * 0.95, 0.25)
	for mole: Node3D in _moles:
		mole.visible = false


func _move_moles(clock: float, here: Vector3) -> void:
	var up: Dictionary = {}
	for index: int in _pops.size():
		var pop: Dictionary = _pops[index]
		var age := clock - float(pop["at"])
		var length := float(pop["rise"]) + float(pop["stay"]) + float(pop["sink"])
		if age < 0.0:
			break
		if age > length:
			continue
		var height := minf(minf(age / float(pop["rise"]), 1.0), (length - age) / float(pop["sink"]))
		var hill := int(pop["hill"])
		var mole := _moles[hill]
		up[hill] = true
		var gone: bool = _hits.has(index) or heard("hit:%d:%d" % [_round, index]) != null
		if gone:
			if not pop.has("struck"):
				pop["struck"] = clock
				pop["struck_from"] = height
				_burst(mole.global_position)
			height = float(pop["struck_from"]) * (1.0 - clampf((clock - float(pop["struck"])) / _SINK, 0.0, 1.0))
		mole.visible = height > 0.01
		mole.get_child(0).visible = bool(pop["red"])
		mole.get_child(1).visible = not bool(pop["red"])
		mole.position.y = lerpf(_LOW, 0.0, smoothstep(0.0, 1.0, height))
		mole.rotation.y = sin(clock * 2.0 + hill) * 0.5
		if gone:
			mole.rotation.y += clock * 30.0
			continue
		if height < 0.35 or not _fling.is_empty() or bool(toon.call("battle_busy")):
			continue
		var gap := here - _hills[hill].global_position
		var near := Vector2(gap.x, gap.z).length()
		if gap.y > _HIGH or near > (_RED_NEAR if bool(pop["red"]) else _BROWN_NEAR):
			continue
		if bool(pop["red"]):
			_hits[index] = true
			tell("hit:%d:%d" % [_round, index], true)
			sound("res://assets/audio/sfx/MG_cannon_hit_dirt.ogg")
			sound("res://assets/audio/sfx/MG_maze_pickup.ogg")
		else:
			_throw(here, clock)
	for hill: int in _moles.size():
		if not up.has(hill):
			_moles[hill].visible = false


## A brown mole sends the toon spinning up into the air, down onto some other hill square.
func _throw(here: Vector3, clock: float) -> void:
	var goal := here
	var space := get_world_3d().direct_space_state
	for _try: int in 24:
		var hill := randi() % _hills.size()
		var next := _hills[hill].global_position + global_basis * Vector3(_gap.x * 0.5, 0.0, _gap.y * 0.5)
		next.y = here.y
		if _SAFE_SPOT.touches(space, next) or _SAFE_SPOT.floor_at(space, next) == Vector3.INF:
			continue
		goal = next
		var safe := goal.distance_to(here) > 12.0
		for pop: Dictionary in _pops:
			if not bool(pop["red"]) and _hills[int(pop["hill"])].global_position.distance_to(goal) < 4.0 and absf(float(pop["at"]) - clock) < 6.0:
				safe = false
		if safe:
			break
	goal.y = here.y
	_heading_back = float(toon.get("_heading"))
	_fling = {"from": here, "to": goal, "age": 0.0}
	toon.call("hold_for_battle", true)
	ToonSpeech.speak(toon.call("battle_actor"), "Whoa!")
	sound("res://assets/audio/dial/AV_pig_howl.mp3")
	sound("res://assets/audio/sfx/MG_Tag_C.ogg")
	get_tree().create_timer(0.5).timeout.connect(sound.bind("res://assets/audio/sfx/MG_cannon_whizz.ogg"))


func _fly(delta: float) -> void:
	_fling["age"] = float(_fling["age"]) + delta
	var along := minf(float(_fling["age"]) / _FLING, 1.0)
	var spot := (_fling["from"] as Vector3).lerp(_fling["to"], along)
	# Up at the original's speed, and down again as it lands.
	spot.y += _FLING_UP * _FLING * along * (1.0 - along) * 0.5
	toon.call("visit_friend", spot, _heading_back + along * 360.0 * 4.0)
	toon.call("walk_held", 0.0, delta)
	if along < 1.0:
		return
	_fling = {}
	toon.call("visit_friend", spot, _heading_back)
	toon.call("hold_for_battle", false)
	(toon.call("battle_actor") as ToonActor).hard_land()
	sound("res://assets/audio/battle/Toon_bodyfall_synergy.ogg")


func _process(delta: float) -> void:
	_eased = minf(_eased + delta, 1.0)
	# A held toon leaves the camera alone, so a flying one is followed from here.
	if playing and not _fling.is_empty():
		aim(get_viewport().get_camera_3d())


## Pulled back and up, so the hills all around the toon can be seen.
func aim(camera: Camera3D) -> void:
	if camera == null or toon == null:
		return
	var actor: Node3D = toon.call("battle_actor")
	var feet := actor.global_position
	var heading := float(toon.get("_heading")) + float(toon.get("_cam_yaw"))
	if not _fling.is_empty():
		heading = _heading_back
		feet.y = lerpf((_fling["from"] as Vector3).y, feet.y, 0.6)
	var ahead: Vector3 = toon.call("_forward", heading)
	var tall := 3.5
	var spot := feet - ahead * (22.0 * tall / 3.0) * 0.8 + Vector3.UP * (tall + 12.0)
	var goal := Transform3D(Basis.IDENTITY, spot).looking_at(feet + Vector3.UP * tall + ahead * 4.0)
	camera.global_transform = camera.global_transform.interpolate_with(goal, smoothstep(0.0, 1.0, _eased)) if _eased < 1.0 else goal


func _finish(won: bool) -> void:
	if done:
		return
	done = true
	if not _fling.is_empty():
		_fling = {}
		toon.call("hold_for_battle", false)
	var was_playing := playing
	playing = false
	for mole: Node3D in _moles:
		mole.visible = false
	if was_playing:
		_show_count("")
		_clock_face.visible = false
		_clock_number.visible = false
		_show_title("Mole Stomp successful!" if won else "Stomp Failed! But the moles left.", 3.0)
		sound("res://assets/audio/sfx/MG_pairing_match_bonus_both.ogg" if won else "res://assets/audio/sfx/MG_neg_buzzer.ogg")
		get_tree().create_timer(3.0).timeout.connect(_close_signs)
	beaten.emit(won)


func _burst(spot: Vector3) -> void:
	var bits := CPUParticles3D.new()
	var tooth := drum(0.22, 0.22, 0.1)
	tooth.radial_segments = 8
	tooth.material = paint(Color(0.62, 0.64, 0.68), 0.35)
	bits.mesh = tooth
	bits.amount = 18
	bits.lifetime = 0.8
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.direction = Vector3.UP
	bits.spread = 70.0
	bits.initial_velocity_min = 7.0
	bits.initial_velocity_max = 12.0
	bits.gravity = Vector3.DOWN * 26.0
	bits.angular_velocity_min = -400.0
	bits.angular_velocity_max = 400.0
	add_child(bits)
	bits.global_position = spot + Vector3.UP * 2.0
	bits.emitting = true
	get_tree().create_timer(1.2).timeout.connect(bits.queue_free)


func _add_hill(index: int) -> void:
	var hill := Node3D.new()
	hill.position = Vector3(float(index % _across) * _gap.x, 0.0, -float(index / _across) * _gap.y)
	add_child(hill)
	_hills.append(hill)
	var dirt := paint(Color(0.45, 0.29, 0.15))
	shape(hill, ball(), dirt, Vector3.ZERO, Vector3(2.3, 0.55, 2.3))
	shape(hill, drum(1.15, 1.3, 0.12), paint(Color(0.14, 0.08, 0.04)), Vector3(0.0, 0.52, 0.0))
	var clod := ball(0.4)
	for lump: int in 9:
		var way := lump * TAU / 9.0 + index
		shape(hill, clod, paint(Color(0.5, 0.33, 0.18) if lump % 2 == 0 else Color(0.38, 0.24, 0.12)), Vector3(sin(way) * 1.5, 0.42, cos(way) * 1.5), Vector3(1.0, 0.7, 1.0) * (0.8 + 0.3 * (lump % 3)))
	var mole := Node3D.new()
	mole.scale = Vector3.ONE * _SIZE * 1.35
	mole.visible = false
	hill.add_child(mole)
	_moles.append(mole)
	_dress(mole, true)
	_dress(mole, false)


## Our own mole. The red one is a Cog in disguise: steel cheeks, a bolt on each side and a
## light on its head.
func _dress(mole: Node3D, red: bool) -> void:
	var body := Node3D.new()
	mole.add_child(body)
	var fur := paint(Color(0.82, 0.1, 0.1) if red else Color(0.47, 0.3, 0.18))
	var pale := paint(Color(0.7, 0.72, 0.76), 0.3) if red else paint(Color(0.78, 0.62, 0.45))
	var trunk := CapsuleMesh.new()
	trunk.radius = 0.95
	trunk.height = 3.0
	shape(body, trunk, fur, Vector3(0.0, 1.1, 0.0))
	shape(body, ball(), pale, Vector3(0.0, 1.55, 0.72), Vector3(0.62, 0.45, 0.55))
	shape(body, ball(), paint(Color(0.12, 0.12, 0.14) if red else Color(0.95, 0.5, 0.6), 0.3), Vector3(0.0, 1.78, 1.22), Vector3(0.22, 0.18, 0.18))
	shape(body, block(Vector3(0.34, 0.3, 0.1)), paint(Color(1.0, 1.0, 0.94)), Vector3(0.0, 1.16, 1.14))
	for side: float in [-1.0, 1.0]:
		shape(body, ball(), paint(Color.WHITE, 0.3), Vector3(side * 0.36, 2.12, 0.68), Vector3(0.25, 0.32, 0.2))
		shape(body, ball(), paint(Color(0.05, 0.05, 0.05), 0.2), Vector3(side * 0.33, 2.1, 0.85), Vector3(0.11, 0.15, 0.08))
		shape(body, ball(), pale, Vector3(side * 0.95, 0.95, 0.55), Vector3(0.36, 0.2, 0.42))
		if red:
			shape(body, block(Vector3(0.5, 0.12, 0.14)), paint(Color(0.12, 0.12, 0.14)), Vector3(side * 0.36, 2.44, 0.74), Vector3.ONE, Vector3(0.0, 0.0, side * 22.0))
			shape(body, drum(0.2, 0.2, 0.34), pale, Vector3(side * 0.98, 1.9, 0.0), Vector3.ONE, Vector3(0.0, 0.0, 90.0))
		else:
			shape(body, ball(), fur, Vector3(side * 0.68, 2.42, 0.0), Vector3(0.24, 0.26, 0.14))
	if red:
		shape(body, drum(0.05, 0.05, 0.5), pale, Vector3(0.0, 2.8, 0.0))
		var glow := paint(Color(1.0, 0.85, 0.2))
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.75, 0.1)
		shape(body, ball(0.16), glow, Vector3(0.0, 3.1, 0.0))
