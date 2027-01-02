extends Node3D

## The Nine-to-Five: the trains that race round Cog Nation city on the raised track and stop at
## every part of it. The track and the speed come from tools/pipeline_pass/city_track.py. Where a train is only depends on the server's clock, so every player sees
## the same train in the same place and nothing has to be sent for it. A Toon who stands at the
## yellow line while a train waits hops into the nearest free seat. playground_toon.gd asks
## holds_camera() and aim(), the same as it does for the slide in Acorn Acres.

const _MODEL := "res://assets/cog_nation/cog_train.glb"
const _CARD := preload("res://scenes/gui/boarding_card.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _GO_SFX := "res://assets/cog_hq/audio/CBHQ_TRAIN_pass.ogg"
const _STOP_SFX := "res://assets/cog_hq/audio/CBHQ_TRAIN_stopstart.ogg"
const _HOP_SFX := "res://assets/audio/sfx/MG_sfx_vine_game_jump.ogg"
## What a rider tells the others: this, the train and the seat.
const RIDE := "ride-"
const _FEATS := preload("res://scenes/achievements/achievements.gd")
const TRAINS := 5
## Which cars each train pulls, by the department they are painted for.
const _CARS: Array[Array] = [[0, 1, 2], [3, 4, 0], [2, 3, 1], [4, 1, 0], [3, 2, 4]]
## How far the middle of the engine and of each car is from the middle of the train.
const _PLACES: Array[float] = [44.7, 14.2, -15.3, -44.8]
const _WAIT := 11.0
## The last moment to hop on before the train leaves.
const _LAST_CALL := 1.3
const _HOP_TIME := 0.6
const _HOP_HIGH := 3.0
## How deep the strip by the yellow line is that a Toon boards from, and where one lands.
const _STRIP := 5.5
const _LAND := 9.5
const _CAM_BACK := 20.0
## How far down the view looks, and how far ahead of the toon it aims.
const _CAM_DOWN := 29.0
const _CAM_AHEAD := 5.0
## How much further down it looks in a steep drop.
const _CAM_DIVE := 12.0
## Where the head of a sitting toon is, from its feet.
const _SIT_EYES := 2.6
## The view is this much wider than on foot, and gets wider still up to this speed.
const _WIDE_LENS := 10.0
const _WILD := 130.0
const _WIDER := 20.0
const _WIND_SFX := "res://assets/audio/sfx/target_wind_fly_loop.ogg"
const _LIFT_SFX := "res://assets/cog_hq/audio/CHQ_FACT_conveyor_belt.ogg"
const _WHEE_SFX := "res://assets/audio/sfx/teleport_whee.ogg"
const _TURN_KEYS := 90.0

var _wide := 330.0
var _plat := 24.6
var _edge := 336.0
## Every few steps along the track: where it is, and how far it leans in degrees.
var _path: PackedVector3Array = []
var _lean: PackedFloat32Array = []
var _step := 4.0
var _length := 1.0
## Seconds between two entries of a way's table.
var _tick := 0.05
var _seats: Array[Vector3] = []
## As {name, at, place, start, go, way}: the angle of a stop, how far along the track it is, when
## a train comes in, how long the way to the next one takes and how far along it is at each tick.
var _stops: Array[Dictionary] = []
var _round := 1.0
var _clock := 0.0
## As {engine, cars, state, steam, voice}.
var _trains: Array[Dictionary] = []
var _boards: Array[Label3D] = []
var _host: Node
var _rider: CharacterBody3D
var _mine := Vector2i(-1, -1)
var _phase := ""
var _hop := 0.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _turn_from := 0.0
var _heading := 0.0
var _drop := 1.2
var _getting_off := false
var _rest := 0.0
var _near_view := Vector3.ZERO
var _aboard := 0.0
var _eyes := 3.0
var _look := Vector2.ZERO
var _card: _CARD
var _told := 0.0
var _speed := 0.0
## How many stations this ride has passed.
var _stations := 0
var _at_stop := -1
## How the Toon was turned on its own body before it sat down.
var _stood := Basis.IDENTITY
var _last_place := 0.0
var _lens := 0.0
var _whee := 0.0
var _wind: AudioStreamPlayer
var _clank: AudioStreamPlayer


## Runs after the other Toons have been moved, and puts the ones who ride in their seats.
class Followers extends Node:
	var train: Node3D

	func _process(_delta: float) -> void:
		train.call("seat_others")


static func place(host: Node3D, plan: Dictionary, boards: Array[Label3D]) -> void:
	if host == null or host.has_node("CogTrain") or not plan.has("rail"):
		return
	var train := (load("res://scenes/cog_nation/city_train.gd") as GDScript).new() as Node3D
	train.name = "CogTrain"
	train.call("lay", plan, boards)
	host.add_child.call_deferred(train)


func lay(plan: Dictionary, boards: Array[Label3D]) -> void:
	var rail: Dictionary = plan["rail"]
	_wide = float(rail["wide"])
	_plat = float(rail["plat"])
	_edge = float(rail["edge"])
	_step = float(rail["step"])
	_length = float(rail["total"])
	_tick = float(rail["tick"])
	for row: Array in rail["path"]:
		_path.append(Vector3(row[0], row[1], row[2]))
		_lean.append(float(row[3]))
	_boards = boards
	for row: Array in plan["seat"]:
		_seats.append(Vector3(row[0], row[1], row[2]))
	var rows: Array = rail["stops"]
	var start := 0.0
	for index: int in rows.size():
		var row: Array = rows[index]
		var way := PackedFloat32Array(rail["legs"][index] as Array)
		var go := float(way.size() - 1) * _tick
		_stops.append({"name": String(row[1]), "at": float(row[0]), "place": float(row[2]), "start": start, "go": go, "way": way})
		start += _WAIT + go
	_round = start


func _ready() -> void:
	# The toon's own step places the camera, so the train has to move first.
	process_priority = -5
	_clock = ToonNet.now()
	var packed := load(_MODEL) as PackedScene
	if packed == null:
		set_process(false)
		return
	var model := packed.instantiate()
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		_paint((part as MeshInstance3D).mesh)
	for index: int in TRAINS:
		var cars: Array[Node3D] = []
		for which: int in _CARS[index]:
			cars.append(_piece(model, "Car%d" % which))
		var engine := _piece(model, "Engine")
		var voice := ToonAudio.effect_3d()
		voice.unit_size = 26.0
		voice.max_distance = 300.0
		voice.volume_db = -9.0
		engine.add_child(voice)
		_trains.append({"engine": engine, "cars": cars, "state": {}, "steam": _smoke(engine), "voice": voice})
	model.free()
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_card = _CARD.new()
	layer.add_child(_card)
	_card.hopped_off.connect(_ask_off)
	_wind = _hum(_WIND_SFX)
	_clank = _hum(_LIFT_SFX)
	var followers := Followers.new()
	followers.name = "Followers"
	followers.train = self
	followers.process_priority = 5
	add_child(followers)
	_run_trains()


## A sound that only the rider hears, over and over. It starts out silent.
func _hum(path: String) -> AudioStreamPlayer:
	var voice := ToonAudio.effect_player()
	var sound := (load(path) as AudioStream).duplicate() as AudioStream
	sound.set("loop", true)
	voice.stream = sound
	voice.volume_db = -60.0
	add_child(voice)
	return voice


func _paint(mesh: Mesh) -> void:
	for index: int in mesh.get_surface_count():
		var paint := mesh.surface_get_material(index) as BaseMaterial3D
		if paint != null:
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true


func _piece(model: Node, title: String) -> Node3D:
	var hold := Node3D.new()
	hold.name = title
	add_child(hold)
	var part := model.find_child(title, true, false)
	if part != null:
		var copy := part.duplicate() as Node3D
		copy.transform = Transform3D.IDENTITY
		hold.add_child(copy)
		for item: Node in [copy] + copy.find_children("*", "MeshInstance3D", true, false):
			if item is MeshInstance3D:
				(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return hold


func _smoke(engine: Node3D) -> CPUParticles3D:
	var steam := CPUParticles3D.new()
	steam.name = "Steam"
	steam.position = Vector3(0.0, 18.4, 7.4)
	steam.amount = 26
	steam.lifetime = 1.7
	steam.direction = Vector3.UP
	steam.spread = 12.0
	steam.initial_velocity_min = 7.0
	steam.initial_velocity_max = 11.0
	steam.gravity = Vector3.UP * 2.0
	steam.scale_amount_min = 0.8
	steam.scale_amount_max = 1.5
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.0))
	steam.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(0.95, 0.95, 1.0, 0.85), Color(0.8, 0.8, 0.88, 0.5), Color(0.6, 0.6, 0.7, 0.0)])
	steam.color_ramp = fade
	var puff := SphereMesh.new()
	puff.radius = 1.3
	puff.height = 2.6
	puff.radial_segments = 10
	puff.rings = 5
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	puff.material = paint
	steam.mesh = puff
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	engine.add_child(steam)
	return steam


func holds_camera() -> bool:
	return _rider != null


func _process(delta: float) -> void:
	# The server's clock, without the small jumps it makes when it is measured again.
	var truth := ToonNet.now()
	_clock += delta
	if absf(truth - _clock) > 1.5:
		_clock = truth
	else:
		_clock = lerpf(_clock, truth, 1.0 - exp(-3.0 * delta))
	_run_trains()
	_tell(delta)
	if _host == null or not is_instance_valid(_host):
		_host = get_parent().get_node_or_null("PlaygroundToon")
	if _host == null:
		return
	_rest = maxf(_rest - delta, 0.0)
	if _rider != null:
		_ride(delta)
	elif _rest <= 0.0:
		_offer()


## Where a train is: {stop, moving, left, angle, place}. The stop is the one it waits at, or the one it left.
func _where(index: int) -> Dictionary:
	var at := fposmod(_clock + _round * float(index) / float(TRAINS), _round)
	for number: int in range(_stops.size() - 1, -1, -1):
		var stop := _stops[number]
		var gone := at - float(stop["start"])
		if gone < 0.0:
			continue
		if gone < _WAIT:
			return {"stop": number, "moving": false, "left": _WAIT - gone, "angle": float(stop["at"]), "place": float(stop["place"])}
		gone -= _WAIT
		var way: PackedFloat32Array = stop["way"]
		var entry := clampf(gone / _tick, 0.0, float(way.size() - 1))
		var low := mini(floori(entry), way.size() - 2)
		return {"stop": number, "moving": true, "left": float(stop["go"]) - gone, "angle": float(stop["at"]), "place": float(stop["place"]) + lerpf(way[low], way[low + 1], entry - float(low))}
	return {"stop": 0, "moving": false, "left": _WAIT, "angle": float(_stops[0]["at"]), "place": float(_stops[0]["place"])}


func _point(place: float) -> Vector3:
	var at := fposmod(place, _length) / _length * float(_path.size())
	var low := floori(at) % _path.size()
	return _path[low].lerp(_path[(low + 1) % _path.size()], at - floorf(at))


## On the rails, this far along. +Z runs along with the train and +X is the side of the platforms.
func _on_rail(place: float) -> Transform3D:
	var front := _point(place + 8.0)
	var back := _point(place - 8.0)
	var way := (front - back).normalized()
	var out := Vector3.UP.cross(way).normalized()
	var at := fposmod(place, _length) / _length * float(_lean.size())
	var low := floori(at) % _lean.size()
	var lean := deg_to_rad(lerpf(_lean[low], _lean[(low + 1) % _lean.size()], at - floorf(at)))
	var up := way.cross(out)
	return Transform3D(Basis(out, up, way).rotated(way, lean), (front + back) * 0.25 + _point(place) * 0.5)


func _run_trains() -> void:
	for index: int in _trains.size():
		var train := _trains[index]
		var was: Dictionary = train["state"]
		var state := _where(index)
		train["state"] = state
		var place := float(state["place"])
		(train["engine"] as Node3D).transform = _on_rail(place + _PLACES[0])
		var cars: Array = train["cars"]
		for car: int in cars.size():
			(cars[car] as Node3D).transform = _on_rail(place + _PLACES[car + 1])
		var moving := bool(state["moving"])
		(train["steam"] as CPUParticles3D).speed_scale = 1.0 if moving else 0.55
		if was.is_empty():
			continue
		var voice := train["voice"] as AudioStreamPlayer3D
		if moving and not bool(was["moving"]):
			_say(voice, _GO_SFX)
		elif moving and float(state["left"]) < 2.6 and float(was["left"]) >= 2.6:
			_say(voice, _STOP_SFX)


func _say(voice: AudioStreamPlayer3D, path: String) -> void:
	if _host != null and is_instance_valid(_host) and bool(_host.get("_battle_hold")):
		return
	voice.stream = load(path) as AudioStream
	voice.play()


## The board at each stop says how long the next train takes.
func _tell(delta: float) -> void:
	_told -= delta
	if _told > 0.0:
		return
	_told = 0.25
	for number: int in mini(_boards.size(), _stops.size()):
		var soonest := INF
		var here := -1.0
		for train: Dictionary in _trains:
			var state: Dictionary = train["state"]
			if int(state["stop"]) == number and not bool(state["moving"]):
				here = float(state["left"])
		if here < 0.0:
			for index: int in TRAINS:
				var at := fposmod(_clock + _round * float(index) / float(TRAINS), _round)
				soonest = minf(soonest, fposmod(float(_stops[number]["start"]) - at, _round))
		var words := "ALL ABOARD!  %d" % ceili(here) if here >= 0.0 else "NEXT TRAIN  %d:%02d" % [ceili(soonest) / 60, ceili(soonest) % 60]
		if _boards[number].text != words:
			_boards[number].text = words


func _seat_at(train: int, seat: int) -> Transform3D:
	var cars: Array = _trains[train]["cars"]
	var car := cars[clampi(seat / _seats.size(), 0, cars.size() - 1)] as Node3D
	return car.transform * Transform3D(Basis.IDENTITY, _seats[seat % _seats.size()])


func _turn_of(at: Transform3D) -> float:
	return rad_to_deg(atan2(-at.basis.z.x, -at.basis.z.z))


func _offer() -> void:
	var toon := _host.call("local_toon") as Node3D
	var body := toon.get_parent() as CharacterBody3D if toon != null else null
	if body == null or not bool(_host.call("may_be_carried")) or bool(_host.call("is_held")):
		return
	var feet := body.global_position
	var out := Vector2(feet.x, feet.z).length()
	if absf(feet.y - _plat) > 2.5 or out < _edge - 1.0 or out > _edge + _STRIP:
		return
	for index: int in _trains.size():
		var state: Dictionary = _trains[index]["state"]
		if bool(state["moving"]) or float(state["left"]) < _LAST_CALL:
			continue
		var along := deg_to_rad(wrapf(rad_to_deg(atan2(feet.z, feet.x)) - float(state["angle"]), -180.0, 180.0)) * _wide
		if absf(along) > 70.0:
			continue
		var seat := _free_seat(index, feet)
		if seat >= 0 and _seat_at(index, seat).origin.distance_to(feet) < 20.0:
			_board(body, toon as ToonActor, index, seat)
		return


## The platform where somebody in this seat gets off next, for a friend who teleports to them.
func platform_for(ride: String) -> Vector3:
	var words := ride.split("-")
	if words.size() != 3 or not words[1].is_valid_int() or _stops.is_empty():
		return Vector3.INF
	var state := _where(clampi(int(words[1]), 0, TRAINS - 1))
	var number := int(state["stop"])
	if bool(state["moving"]):
		number = (number + 1) % _stops.size()
	var angle := deg_to_rad(float(_stops[number]["at"]))
	return Vector3(cos(angle), 0.0, sin(angle)) * (_edge + _LAND) + Vector3.UP * (_plat + 0.1)


## The nearest seat that nobody else sits in, or -1.
func _free_seat(train: int, feet: Vector3) -> int:
	var taken := {}
	for other: ToonActor in _others():
		var seat := _seat_of(other)
		if seat.x == train:
			taken[seat.y] = true
	var best := -1
	var gap := INF
	for seat: int in _seats.size() * (_trains[train]["cars"] as Array).size():
		var far := _seat_at(train, seat).origin.distance_squared_to(feet)
		if not taken.has(seat) and far < gap:
			gap = far
			best = seat
	return best


func _others() -> Array[ToonActor]:
	return preload("res://scenes/cog_hq/facility_trips.gd").others(get_parent())


static func _seat_of(actor: ToonActor) -> Vector2i:
	var words := String(actor.get_meta("ride", "")).split("-")
	if words.size() != 3 or not words[1].is_valid_int() or not words[2].is_valid_int():
		return Vector2i(-1, -1)
	return Vector2i(clampi(int(words[1]), 0, TRAINS - 1), maxi(int(words[2]), 0))


func _board(body: CharacterBody3D, toon: ToonActor, train: int, seat: int) -> void:
	_host.call("hold_for_race", true)
	_rider = body
	_mine = Vector2i(train, seat)
	_phase = "in"
	_hop = 0.0
	_hop_from = body.global_position
	_turn_from = float(_host.get("_heading"))
	_heading = _turn_from
	_drop = _hips(toon)
	_stood = _standing(toon)
	_getting_off = false
	_stations = 0
	_at_stop = -1
	_aboard = 0.0
	_look = Vector2.ZERO
	_eyes = float(_host.get("_eye_height"))
	var camera := get_viewport().get_camera_3d()
	_near_view = camera.global_position - body.global_position if camera != null else Vector3(0.0, 5.0, 12.0)
	ToonGui.play_sfx(self, _HOP_SFX)


## How high the hips of a sitting Toon are, so that it sits on the seat and not in it.
func _hips(toon: ToonActor) -> float:
	if toon == null:
		return 1.2
	toon.pose_action("sit", 47.0 / 24.0)
	var joint := toon.find_child("joint_hips", true, false) as Node3D
	var high := joint.global_position.y - toon.global_position.y if joint != null else 1.2
	toon.end_action("sit")
	toon.release_pose()
	return maxf(high, 0.4)


func _ask_off() -> void:
	if _rider == null or _phase != "sit":
		return
	# Before the train stops, the button only says that the next stop is the one.
	_getting_off = not _getting_off


func _ride(delta: float) -> void:
	if not is_instance_valid(_rider) or not is_instance_valid(_host):
		_rider = null
		_card.visible = false
		_hush()
		return
	_aboard += delta
	var toon := _host.call("local_toon") as ToonActor
	var seat := _seat_at(_mine.x, _mine.y)
	var chair := seat.origin - seat.basis.y.normalized() * _drop
	if _phase == "sit":
		_heading = _turn_of(seat)
		_host.call("visit_friend", chair, _heading)
		if toon != null:
			toon.pose_synced_loop("sit")
			_tip(toon, seat, _stood)
		_host.call("party_pose", _heading, 0.0, false, "%s%d-%d" % [RIDE, _mine.x, _mine.y])
		_make_room()
		var state: Dictionary = _trains[_mine.x]["state"]
		_feel(state, delta)
		_show_card(state)
		_count_stop(state)
		if _getting_off and not bool(state["moving"]):
			_FEATS.note_once("stop:%d" % int(state["stop"]))
			_climb_out(toon, seat.origin)
		return
	_hop = minf(_hop + delta / _HOP_TIME, 1.0)
	var target := chair if _phase == "in" else _hop_to
	var point := _hop_from.lerp(target, _hop)
	point.y += _HOP_HIGH * 4.0 * _hop * (1.0 - _hop)
	if _phase == "in":
		_heading = rad_to_deg(lerp_angle(deg_to_rad(_turn_from), deg_to_rad(_turn_of(seat)), _hop))
	_host.call("visit_friend", point, _heading)
	if toon != null:
		toon.set_locomotion(0.0, false, true, delta)
	_host.call("party_pose", _heading, 0.0, true, "")
	if _hop < 1.0:
		return
	if _phase == "in":
		_phase = "sit"
		return
	_rider = null
	_phase = ""
	_mine = Vector2i(-1, -1)
	_rest = 1.0
	_host.call("hold_for_race", false)
	if toon != null:
		toon.soft_land()


## A Toon leans back and sideways with the car. stood is how its model is turned when it stands
## up facing north, which is not upright by itself.
func _tip(toon: ToonActor, seat: Transform3D, stood: Basis) -> void:
	toon.global_basis = seat.basis.orthonormalized() * Basis(Vector3.UP, PI) * stood


## How the model of a Toon is turned when it stands up and faces north.
func _standing(toon: ToonActor) -> Basis:
	if toon == null:
		return Basis.IDENTITY
	return Basis.from_euler(Vector3(toon.rotation.x, 0.0, toon.rotation.z)).scaled_local(toon.scale)


## Which way a leaning Toon faces, in radians.
func _yaw_of(toon: ToonActor) -> float:
	var stood := (toon.get_meta("ride_stood") as Basis).orthonormalized()
	var ahead := (toon.transform.basis.orthonormalized() * stood.inverse()) * Vector3.BACK
	return atan2(ahead.x, ahead.z)


## Two Toons can pick the same seat at the same moment. The one who came to the game later moves over.
func _make_room() -> void:
	for other: ToonActor in _others():
		if _seat_of(other) == _mine and int(other.get_meta("peer", 0)) < ToonNet.peer_id():
			var free := _free_seat(_mine.x, _seat_at(_mine.x, _mine.y).origin)
			if free >= 0:
				_mine.y = free
			return


## Every station the train comes into while the Toon is on it.
func _count_stop(state: Dictionary) -> void:
	if bool(state["moving"]) or _at_stop == int(state["stop"]):
		return
	if _at_stop >= 0:
		_stations += 1
		_FEATS.note("train")
		if _stations == _stops.size():
			_FEATS.note_once("train_round")
	_at_stop = int(state["stop"])


## The wind, the clatter on the way up, and a cheer when it goes over the top.
func _feel(state: Dictionary, delta: float) -> void:
	var place := float(state["place"])
	var gone := wrapf(place - _last_place, -_length * 0.5, _length * 0.5)
	_last_place = place
	if delta > 0.0 and absf(gone) < 60.0:
		_speed = lerpf(_speed, gone / delta, 1.0 - exp(-6.0 * delta))
	var slope := (_point(place + 6.0) - _point(place - 6.0)).normalized().y
	_loud(_wind, clampf((_speed - 40.0) / 90.0, 0.0, 1.0) * 0.8)
	_loud(_clank, 0.35 if slope > 0.2 and _speed < 62.0 and _speed > 8.0 else 0.0)
	_whee = maxf(_whee - delta, 0.0)
	if slope < -0.45 and _whee <= 0.0:
		_whee = 7.0
		ToonGui.play_sfx(self, _WHEE_SFX)


func _loud(voice: AudioStreamPlayer, much: float) -> void:
	var now := move_toward(db_to_linear(voice.volume_db), much, get_process_delta_time() * 1.6)
	voice.volume_db = linear_to_db(maxf(now, 0.001))
	if now > 0.01 and not voice.playing:
		voice.play()
	elif now <= 0.01 and voice.playing:
		voice.stop()


func _hush() -> void:
	_speed = 0.0
	for voice: AudioStreamPlayer in [_wind, _clank]:
		voice.stop()
		voice.volume_db = -60.0


func _climb_out(toon: ToonActor, from: Vector3) -> void:
	_hush()
	_phase = "out"
	_hop = 0.0
	_getting_off = false
	_card.visible = false
	_hop_from = _rider.global_position
	var flat := Vector3(from.x, 0.0, from.z).normalized()
	_hop_to = flat * (_edge + _LAND) + Vector3.UP * (_plat + 0.1)
	# Out of the train it looks the way it is going: at the stairs.
	_heading = rad_to_deg(atan2(-flat.x, -flat.z))
	if toon != null:
		toon.transform.basis = _stood
	_near_view = -flat * 11.0 + Vector3.UP * (_eyes + 2.0)
	if toon != null:
		toon.release_pose()
		toon.clear_gesture()
	ToonGui.play_sfx(self, _HOP_SFX)


func _show_card(state: Dictionary) -> void:
	var moving := bool(state["moving"])
	var stop := int(state["stop"])
	var next := String(_stops[(stop + 1) % _stops.size()]["name"]).capitalize()
	var under := "Hop off here, or ride on to %s." % next
	if moving:
		under = "You are hopping off there. Press again to stay." if _getting_off else "Press Hop Off to get off at the next stop."
	_card.about("Next stop: %s" % next if moving else String(_stops[stop]["name"]).capitalize(), under, Color(0.24, 0.38, 0.72), 4)
	var names: PackedStringArray = [ToonRoster.selected_style().display_name()]
	for other: ToonActor in _others():
		if _seat_of(other).x == _mine.x and names.size() < 4:
			names.append(ToonActor.name_of(other))
	_card.riders(names, [Color(0.27, 0.68, 0.25), Color(0.94, 0.55, 0.16), Color(0.24, 0.55, 0.9), Color(0.75, 0.35, 0.8)] as Array[Color])
	_card.show_time(float(state["left"]), float(_stops[stop]["go"]) if moving else _WAIT)
	_card.visible = true


func seat_others() -> void:
	for other: ToonActor in _others():
		var seat := _seat_of(other)
		if seat.x < 0 or seat.x >= _trains.size():
			if other.has_meta("ride_stood"):
				other.transform.basis = Basis(Vector3.UP, _yaw_of(other)) * (other.get_meta("ride_stood") as Basis)
				other.remove_meta("ride_stood")
			continue
		if not other.has_meta("ride_hips"):
			other.set_meta("ride_hips", _hips(other))
		var at := _seat_at(seat.x, seat.y)
		other.global_position = at.origin - at.basis.y.normalized() * float(other.get_meta("ride_hips"))
		if not other.has_meta("ride_stood"):
			other.set_meta("ride_stood", _standing(other))
		_tip(other, at, other.get_meta("ride_stood") as Basis)
		other.pose_synced_loop("sit")


func _unhandled_input(event: InputEvent) -> void:
	if _rider == null or not event is InputEventMouseMotion:
		return
	var drag := event as InputEventMouseMotion
	if drag.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) != 0:
		_look.x = wrapf(_look.x - drag.relative.x * 0.3, -180.0, 180.0)
		_look.y = clampf(_look.y + drag.relative.y * 0.2, -30.0, 45.0)


## The view rides along behind the toon, tips and leans with the train, and gets wider when it
## goes fast. Dragging the mouse, or left and right, looks round.
func aim(camera: Camera3D) -> void:
	if camera == null or _rider == null or not is_instance_valid(_rider):
		return
	var delta := get_process_delta_time()
	if _phase == "sit":
		_look.x = wrapf(_look.x + (float(_KEYS.held("left")) - float(_KEYS.held("right"))) * _TURN_KEYS * delta, -180.0, 180.0)
	var feet := _rider.global_position
	var sunk := smoothstep(0.0, 0.8, _aboard) if _phase != "out" else 0.0
	var spot := feet + Vector3.UP * lerpf(_eyes + 0.8, _SIT_EYES, sunk)
	var seat := _near_view
	var up := Vector3.UP
	var ahead := Vector3.ZERO
	if _phase != "out":
		var car := _seat_at(_mine.x, _mine.y).basis.orthonormalized() * Basis(Vector3.UP, PI)
		var level := Basis(Vector3.UP, deg_to_rad(_turn_of(_seat_at(_mine.x, _mine.y))))
		var ease_in := sunk
		# On the way down the car behind swings up, so the view climbs over it.
		var dive := clampf(car.z.y * 1.6, 0.0, 1.0)
		var hug := lerpf(0.75, 1.0, dive)
		var turn := level.slerp(car, hug * ease_in) * Basis(Vector3.UP, deg_to_rad(_look.x)) * Basis(Vector3.RIGHT, deg_to_rad(-_look.y - _CAM_DOWN - _CAM_DIVE * dive))
		ahead = level.slerp(car, hug * ease_in) * Basis(Vector3.UP, deg_to_rad(_look.x)) * Vector3(0.0, 0.0, -_CAM_AHEAD * ease_in)
		up = level.slerp(car, 0.6 * ease_in).y
		seat = _near_view.lerp(spot - feet + turn * Vector3(0.0, 0.0, _CAM_BACK), ease_in)
	camera.global_position = feet + seat
	_host.call("_step_off_walls", spot, delta)
	if camera.global_position.distance_squared_to(spot) > 0.04:
		camera.look_at(spot + ahead + up * lerpf(2.0, 0.0, sunk), up)
	# The lens goes back to what it was by the time the toon is off.
	camera.fov -= _lens
	_lens = lerpf(_lens, _WIDE_LENS + _WIDER * clampf((_speed - 50.0) / (_WILD - 50.0), 0.0, 1.0) if _phase == "sit" else 0.0, 1.0 - exp(-4.0 * delta))
	if _phase == "out" and _hop > 0.9:
		_lens = 0.0
	camera.fov += _lens
