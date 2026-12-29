extends Node3D

## DistributedRace. Arrow keys drive, back brakes before it reverses, and
## Control throws the gag. Steering is scaled to these tracks: City Circuit's
## tightest real corners are about 140 units across, so a full-speed kart can
## still turn through them, and braking rotates it harder. A qualifying time
## pays the deposit back, then the place winnings and any leaderboard bonus.

const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _RACES := preload("res://scenes/racing/race_matches.gd")
const _GARAGE := preload("res://scenes/racing/kart_garage.gd")
const _MODEL := preload("res://scenes/racing/kart_model.gd")
const _COLLISION := preload("res://scenes/playgrounds/playground_collision.gd")
const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _RESULTS := preload("res://scenes/racing/race_results.gd")
const _WINDSHIELD := preload("res://scenes/racing/pie_windshield.gd")
const _SCENERY := preload("res://scenes/racing/race_scenery.gd")
const _MOTION := preload("res://scenes/racing/kart_motion.gd")
const _GAGS := preload("res://scenes/battle/gag_paint.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _PROPS := "res://assets/racing/track_props.json"
const _CURVES := "res://assets/racing/tracks/curves.json"
## Every track and wall polygon, sorted by what it is made of.
const _SOLIDS := "res://assets/racing/tracks/surfaces.json"
const _AUDIO := "res://assets/racing/audio/"
const _QBOX := "res://assets/racing/props/qbox.glb"
const _ARROW := "res://assets/racing/maps/boost_arrow.png"
const _GAUGE := preload("res://assets/gui/racing/speedometer_gauge.png")
const _NEEDLE := preload("res://assets/gui/racing/speedometer_spin.png")
const _FACE := preload("res://assets/gui/racing/speedometer_face.png")
const _TICS := preload("res://assets/gui/racing/speedometer_tics.png")
const _RING := preload("res://assets/gui/racing/speedometer_ring.png")
const _GAG_PANEL := preload("res://assets/gui/racing/gag_panel.png")
const _MAP_SPOT := preload("res://assets/gui/racing/racing_mapspot.png")
const _PANEL := preload("res://assets/gui/racing/racing_panel_fg.png")
const _GAG_BANANA := preload("res://assets/gui/tutorial/gags/inventory_bannana_peel.png")
const _GAG_BOOST := preload("res://assets/gui/racing/boost_arrow.png")
const _GAG_ANVIL := preload("res://assets/gui/tutorial/gags/inventory_anvil.png")
const _GAG_PIE := preload("res://assets/gui/tutorial/gags/inventory_creampie.png")
const _LEAVE_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _LEAVE_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _LEAVE_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
const _YELLOW := Color(0.95, 0.95, 0, 1)
const _BLOTS: Array[Color] = [
	Color(0.95, 0.25, 0.2),
	Color(0.25, 0.45, 0.95),
	Color(0.2, 0.75, 0.35),
	Color(0.95, 0.8, 0.2),
]
const _NEEDLE_REST := -75.0
const _SCENE := "res://scenes/racing/kart_race.tscn"
const _SPEEDWAY := "res://scenes/playgrounds/goofy_speedway.tscn"
const _MAX_SPEED := 600.0
const _ENGINE := 50.0
const _BRAKE := 110.0
const _REVERSE := 28.0
## Rolling up or down a hill.
const _GRAVITY := 32.0
## The original lifter's gravity, 32.174 * 3, for a kart that has left the road.
const _FALL := 96.5
## A kart that is driving but going nowhere for this long is put back on the road.
const _STUCK_TIME := 3.0
## hitBanana turns the kart around twice in a second. It keeps its heading.
const _SPIN_TIME := 1.0
## surfaceModifiers' wind resistance. Tall grass holds a kart back and ice hardly does.
const _DRAG: Dictionary[String, float] = {"asphalt": 0.2, "gravel": 0.2, "dirt": 0.3, "grass": 0.4, "ice": 0.01}
## iceAccelFactor. The wheels slip on ice, and the kart slides on instead of turning.
const _ICE_ENGINE := 0.4
const _ICE_GRIP := 0.3
## The road is solid on this layer too, so looking down finds only the road.
const _ROAD_LAYER := 1 << 19
const _VIEW := 52.0
const _TURBO_VIEW := 74.0
## getCountdownColor, from Go! up to three.
const _COUNT_COLORS: Array[Color] = [Color(0.0, 1.0, 0.0), Color(1.0, 1.0, 0.0), Color(1.0, 0.5, 0.0), Color(1.0, 0.0, 0.0)]
## How close to the line two racers must be for a photo finish, by kind of track.
const _PHOTO: Array[Vector2] = [Vector2(0.01, 0.015), Vector2(0.003, 0.004), Vector2(0.002, 0.003)]
const _YAW_SLOW := 140.0
const _YAW_FAST := 100.0
const _RACE_BUS := "RaceTempo"

static var track_id := 0
static var race_type := 0
static var lap_total := 3
static var return_point := Vector3.ZERO
static var return_heading := 0.0
static var armed := false
## Which race of a Grand Prix this is. The deposit is only taken on the first.
static var leg := 0

var _points: PackedVector3Array = PackedVector3Array()
var _kart: CharacterBody3D
var _camera: Camera3D
var _speed := 0.0
var _slide := 0.0
## How fast the road itself has been rising under the kart.
var _climb := 0.0
var _steer := 0.0
var _yaw := 0.0
var _turbo := 0.0
var _spin := 0.0
var _windshield: _WINDSHIELD
var _started := false
var _finished := false
var _results: _RESULTS
var _clock := 0.0
var _laps := 0
var _index := 0
## Track points driven since the starting line. It is below zero on the grid.
var _progress := 0.0
var _last_at := 0.0
var _line_at := 0.0
var _record: Dictionary = {}
var _scenery: _SCENERY
var _motion: _MOTION
var _surface := "gravel"
var _slope := Vector3.UP
var _gap := 0.0
var _faces: _FACES
var _heads: Dictionary[int, Control] = {}
var _photo := false
var _hud_count: Label
var _hud_photo: Label
var _reel: AudioStreamPlayer
var _grid: Array[int] = []
var _gag := 0
var _gag_roll := 0
var _gag_spin := 0.0
var _gag_wait := 0.0
var _pies: Array[Node3D] = []
var _anvil: Node3D
var _flat := -1.0
## The last places the kart drove well, newest last. A lost kart goes back there.
var _good: Array[Vector3] = []
var _good_wait := 0.0
var _stuck := 0.0
var _stuck_index := 0
var _hud_root: Control
var _hud_lap: Label
var _hud_note: Label
var _hud_wrong: Label
var _hud_place: Label
var _hud_suffix: Label
var _hud_speed: Label
var _needle: TextureRect
var _gag_icon: TextureRect
var _map_line: Line2D
var _map_spot: TextureRect
var _lap_mins: Array[Label] = []
var _lap_secs: Array[Label] = []
var _lap_fracs: Array[Label] = []
var _split := 0.0
var _note_left := 0.0
var _wrong := false
var _wrong_blink := 0.0
var _music: AudioStreamPlayer
var _music_shift: AudioEffectPitchShift
var _driver: ToonActor
var _limit := 300.0
var _pose_left := 0.0
var _event_seq := 0
var _loot_seq := 0
var _remotes: Dictionary = {}
var _moving_on := false
var _gone := false
var _paid := false


static func launch(which: int, kind: int, laps: int, point: Vector3, heading: float, which_leg: int = 0) -> void:
	track_id = which
	race_type = kind
	lap_total = laps
	return_point = point
	return_heading = heading
	armed = true
	leg = which_leg
	ToonLoading.change_to(_SCENE)


func _ready() -> void:
	if not armed:
		_leave()
		return
	armed = false
	var fee := _RULES.entry_fee(track_id, race_type) if leg == 0 else 0
	if _GARAGE.tickets() < fee:
		_leave()
		return
	_GARAGE.set_tickets(_GARAGE.tickets() - fee)
	_limit = _RULES.qualifying(track_id) + 60.0
	_build_world()
	_build_kart()
	_build_hud()
	_play_music()
	_lift_iris()
	await get_tree().physics_frame
	_shuffle_grid()
	_place_kart()
	_place_props()
	await _wait_for_all()
	if not is_inside_tree():
		return
	await _countdown()
	if not is_inside_tree():
		return
	_started = true


func _process(delta: float) -> void:
	if _driver != null:
		_driver.pose_synced_loop("sit")
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0 and _hud_count != null and not _finished:
			_hud_count.text = ""
	if _scenery != null:
		_scenery.follow(_camera)
	if _hud_wrong == null:
		return
	if not _wrong:
		_hud_wrong.modulate.a = 0.0
		return
	_wrong_blink += delta
	_hud_wrong.modulate.a = 1.0 if fmod(_wrong_blink, 0.5) < 0.25 else 0.0


func _physics_process(delta: float) -> void:
	_sync_remotes(delta)
	_sync_race()
	if _kart != null:
		_tick_pies(delta)
		_look_down()
		if not _started and not _finished:
			_motion.tick(delta, 0.0, 0.0, true, _slope, _gap, _surface)
			_paint_hud()
		elif _finished:
			_aim_camera(delta)
	if not _started or _finished or _kart == null:
		return
	_clock += delta
	_gag_wait = maxf(_gag_wait - delta, 0.0)
	if _gag_spin > 0.0:
		_gag_spin = maxf(_gag_spin - delta, 0.0)
		if _gag_spin == 0.0:
			_gag = _gag_roll
			_reel.stop()
			_GUI.play_sfx(self, "res://assets/audio/sfx/SZ_MM_gliss.ogg")
	if _turbo > 0.0:
		_turbo = maxf(_turbo - delta, 0.0)
		if _turbo == 0.0:
			_motion.stop_turbo()
	if _clock >= _limit:
		_end(false, "You took too long to finish the race.  Your tickets have not been refunded.  Keep trying!")
		return
	_drive(delta)
	_motion.tick(delta, _speed if _spin <= 0.0 else 0.0, _steer, _gap < 2.5, _slope, _gap, _surface)
	_watch_lap()
	_send_pose(delta)
	_paint_hud()
	if Keybinds.held("jump") or (Input.is_physical_key_pressed(KEY_L) and not Keybinds.typing()):
		_throw_gag()


func _drive(delta: float) -> void:
	if _spin > 0.0:
		_spin = maxf(_spin - delta, 0.0)
		_speed = 0.0
		_slide = 0.0
		_motion.spun = _spun(_spin)
		_kart.velocity = Vector3.ZERO
		_kart.move_and_slide()
		_aim_camera(delta)
		return
	if _flat >= 0.0:
		_tick_flat(delta)
		if _flat >= 0.92:
			_speed = 0.0
			_slide = 0.0
			_kart.velocity = Vector3.ZERO
			_kart.move_and_slide()
			_aim_camera(delta)
			return
	var throttle := 0.0
	var steer_input := 0.0
	if Keybinds.held("forward") or Input.is_physical_key_pressed(KEY_UP):
		throttle = 1.0
	elif Keybinds.held("back") or Input.is_physical_key_pressed(KEY_DOWN):
		throttle = -1.0
	if Keybinds.held("left") or Input.is_physical_key_pressed(KEY_LEFT):
		steer_input = 1.0
	elif Keybinds.held("right") or Input.is_physical_key_pressed(KEY_RIGHT):
		steer_input = -1.0
	_steer = move_toward(_steer, steer_input, delta * 8.0)
	var braking := throttle < 0.0 and _speed > 12.0
	var pace := clampf(absf(_speed) / 200.0, 0.0, 1.0)
	var yaw_rate := lerpf(_YAW_SLOW, _YAW_FAST, pace)
	if not _kart.is_on_floor():
		yaw_rate *= 0.45
	elif braking and absf(_steer) > 0.35:
		yaw_rate *= 1.4
	if _speed < -1.0:
		yaw_rate *= -1.0
	var was_at := _kart.global_position
	var travel := Vector3(_kart.velocity.x, 0.0, _kart.velocity.z)
	_yaw += _steer * yaw_rate * delta
	_kart.rotation.y = deg_to_rad(_yaw)
	var forward := -_kart.global_basis.z
	forward.y = 0.0
	if forward.length_squared() > 0.0001:
		forward = forward.normalized()
	var right := _kart.global_basis.x
	right.y = 0.0
	if right.length_squared() > 0.0001:
		right = right.normalized()
	_speed = travel.dot(forward)
	_slide = travel.dot(right)
	var engine := _ENGINE
	if _turbo > 0.0:
		engine += _ENGINE * 1.5
	var icy := _surface == "ice"
	if icy:
		engine *= _ICE_ENGINE
	var grounded := _kart.is_on_floor()
	# The original engine pushes in the air as well. Only the brakes need the road.
	if grounded or throttle > 0.0:
		if throttle > 0.0:
			_speed += engine * delta
		elif braking:
			_speed = move_toward(_speed, 0.0, _BRAKE * (0.6 if icy else 1.0) * delta)
		elif throttle < 0.0:
			_speed = move_toward(_speed, -36.0, _REVERSE * delta)
		else:
			_speed = move_toward(_speed, 0.0, (3.0 if icy else 18.0) * delta)
		if grounded:
			var slope := Vector3(0.0, -_GRAVITY, 0.0).slide(_kart.get_floor_normal())
			_speed += slope.dot(forward) * delta
		_speed -= _speed * float(_DRAG.get(_surface, 0.2)) * delta
	_speed = clampf(_speed, -36.0, _MAX_SPEED)
	var grip := 12.0
	if absf(_steer) > 0.65 and absf(_speed) > 55.0:
		grip = 5.0
	if braking and absf(_steer) > 0.35:
		grip = 2.2
	if icy:
		grip *= _ICE_GRIP
	# __watchControls turns the whole velocity toward the nose, so a corner
	# bends the speed the kart has. What leaves the slide goes into the drive.
	var pace_before := Vector2(_speed, _slide).length()
	_slide = lerpf(_slide, 0.0, 1.0 - exp(-grip * delta))
	if not braking and _speed > 0.0:
		_speed = maxf(_speed, sqrt(maxf(pace_before * pace_before - _slide * _slide, 0.0)))
	var wish := forward * _speed + right * _slide
	if grounded:
		# Follow the hill without giving up any speed along the ground. Sliding
		# the wish on the slope shortened it again on every single step.
		var up := _kart.get_floor_normal()
		wish.y = -(up.x * wish.x + up.z * wish.z) / maxf(up.y, 0.3)
		_kart.velocity = wish
		_climb = lerpf(_climb, wish.y, 1.0 - exp(-delta / 0.12))
	else:
		_kart.velocity.x = wish.x
		_kart.velocity.z = wish.z
		_kart.velocity.y -= _FALL * delta
		_climb = _kart.velocity.y
	_kart.move_and_slide()
	# A real ramp throws the kart as fast as it was climbing. A kerb touched for
	# one step is no ramp, and must not send it into the sky.
	_kart.velocity.y = minf(_kart.velocity.y, maxf(_climb, 0.0) + 12.0)
	_hold_walls(was_at)
	_scrub_walls(forward)
	# Bouncing off a wall can turn the kart, never make it faster.
	var carried := Vector3(_kart.velocity.x, 0.0, _kart.velocity.z).limit_length(minf(Vector2(wish.x, wish.z).length() + 6.0, _MAX_SPEED))
	_kart.velocity.x = carried.x
	_kart.velocity.z = carried.z
	_speed = carried.dot(forward)
	_slide = carried.dot(right)
	_rescue()
	_watch_stuck(delta, throttle)
	_aim_camera(delta)


## spinCar. Only the kart's body goes round. Where it points stays the same.
func _spun(left: float) -> float:
	return 2.0 * (1.0 - left / _SPIN_TIME) if left > 0.0 else 0.0


## stickCarToGround. What the road under the kart is made of, how it slopes and how
## far down it is. Untagged road keeps the last kind, as it did in the original.
func _look_down() -> void:
	var from := _kart.global_position + Vector3.UP * 3.0
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 120.0, _ROAD_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_gap = 120.0
		return
	_gap = maxf(_kart.global_position.y - (hit["position"] as Vector3).y, 0.0)
	_slope = hit["normal"]
	if _slope.y < 0.0:
		_slope = -_slope
	var kind := String((hit["collider"] as Node).get_meta("surface", "plain"))
	if kind != "plain":
		_surface = kind


func _nose() -> Vector3:
	if _kart == null:
		return Vector3(0.0, 0.0, -1.0)
	var forward := -_kart.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3(0.0, 0.0, -1.0)
	return forward.normalized()


func _scrub_walls(forward: Vector3) -> void:
	for index in _kart.get_slide_collision_count():
		var normal := _kart.get_slide_collision(index).get_normal()
		if absf(normal.y) > 0.45:
			continue
		var flat := Vector3(normal.x, 0.0, normal.z)
		if flat.length_squared() < 0.0001:
			continue
		flat = flat.normalized()
		var into := maxf(0.0, -forward.dot(flat))
		_motion.hit_wall(_speed, -_kart.global_basis.x.dot(flat))
		_kart.velocity += flat * into * absf(_speed) * 0.65
		_speed *= 1.0 - 0.35 * into


## A fast kart can cover more ground in a step than a barrier is thick. When
## the way it came has a wall across it, the kart stays on its own side.
func _hold_walls(was_at: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var lift := Vector3.UP * 3.0
	var path := _kart.global_position - was_at
	if space == null or Vector2(path.x, path.z).length_squared() < 0.01:
		return
	var query := PhysicsRayQueryParameters3D.create(was_at + lift, _kart.global_position + lift)
	query.exclude = [_kart.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	var normal: Vector3 = hit["normal"]
	if absf(normal.y) > 0.45:
		return
	if normal.dot(path) > 0.0:
		normal = -normal
	var flat := Vector3(normal.x, 0.0, normal.z).normalized()
	_kart.global_position = was_at
	_kart.velocity = _kart.velocity.slide(flat) + flat * 6.0


## Drives, but gets nowhere: wedged behind a barrier or against the scenery.
func _watch_stuck(delta: float, throttle: float) -> void:
	_good_wait -= delta
	if _good_wait <= 0.0 and _kart.is_on_floor() and absf(_speed) > 30.0 and not _wrong:
		_good_wait = 0.5
		_good.append(_kart.global_position)
		if _good.size() > 9:
			_good.remove_at(1)
	var moved := posmod(_index - _stuck_index, maxi(_points.size(), 1))
	if throttle == 0.0 or absf(_speed) > 14.0 or (moved > 2 and moved < _points.size() - 2):
		_stuck_index = _index
		_stuck = maxf(_stuck - delta * 2.0, 0.0) if throttle != 0.0 else 0.0
		return
	_stuck += delta
	if _stuck >= _STUCK_TIME:
		_stuck = 0.0
		_back_to_road()


## Puts the kart where it drove well a moment ago, facing along the track. The
## racing line is no use for this: on Airborne Acres it runs outside the fence.
## The first place is the starting grid, and that one is never thrown away.
func _back_to_road() -> void:
	if _good.is_empty():
		return
	var pick := maxi(_good.size() - 3, 0)
	var at := _good[pick]
	_good.resize(maxi(pick, 1))
	_kart.global_position = at + Vector3.UP * 1.0
	_kart.velocity = Vector3.ZERO
	_speed = 0.0
	_slide = 0.0
	_index = _nearest(_index, at)
	_stuck_index = _index
	var ahead := _points[(_index + 3) % _points.size()] - _points[_index]
	_yaw = rad_to_deg(atan2(-ahead.x, -ahead.z))
	_kart.rotation.y = deg_to_rad(_yaw)
	_aim_camera(0.0, true)


func _watch_lap() -> void:
	if _points.is_empty():
		return
	_index = _nearest(_index, _kart.global_position)
	var along := _points[(_index + 1) % _points.size()] - _points[_index]
	var moving := _kart.velocity
	moving.y = 0.0
	_wrong = along.dot(moving) < 0.0 and moving.length_squared() > 4.0
	# Going back over the line takes the lap away again, so the line itself can
	# never be driven over twice for two laps.
	var here := _measure(_index, _kart.global_position)
	_progress += _wrap(here - _last_at)
	_last_at = here
	if _progress < float((_laps + 1) * _points.size()):
		return
	_laps += 1
	# The last lap's time stays up at the finish.
	if _laps < lap_total:
		_split = _clock
	_set_music_tempo(1.0 + float(_laps) * 0.5)
	if _laps >= lap_total:
		_end(true, "")
	else:
		_say("Final Lap!" if _laps == lap_total - 1 else "Lap %d" % (_laps + 1), 0.13, _YELLOW)
		_note_left = 2.0


## Where a spot is along the track, in points and parts of a point.
func _measure(index: int, at: Vector3) -> float:
	var here := _points[index]
	var next := _points[(index + 1) % _points.size()] - here
	var last := here - _points[posmod(index - 1, _points.size())]
	var off := at - here
	var way := next if Vector2(off.x, off.z).dot(Vector2(next.x, next.z)) >= 0.0 else last
	var flat := Vector2(way.x, way.z)
	if flat.length_squared() < 0.0001:
		return float(index)
	return float(index) + clampf(Vector2(off.x, off.z).dot(flat) / flat.length_squared(), -1.0, 1.0)


## The short way round between two places on the loop.
func _wrap(points: float) -> float:
	var whole := float(_points.size())
	return fposmod(points + whole * 0.5, whole) - whole * 0.5


func _nearest(around: int, pos: Vector3) -> int:
	var best := around
	var best_d := INF
	var window := 40
	for step in range(-window, window + 1):
		var index := posmod(around + step, _points.size())
		var gap := _points[index].distance_squared_to(pos)
		if gap < best_d:
			best_d = gap
			best = index
	# Another stretch of road can pass closer than the racing line does, over a
	# bridge or beside it, so only a kart that is really lost looks further.
	if best_d > 40000.0:
		for index in _points.size():
			var gap := _points[index].distance_squared_to(pos)
			if gap < best_d:
				best_d = gap
				best = index
	return best


func _rescue() -> void:
	if _points.is_empty():
		return
	var from := _kart.global_position + Vector3.UP * 3.0
	var space := get_world_3d().direct_space_state
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 50.0)
		if not space.intersect_ray(query).is_empty():
			return
	# Nothing at all below: over the edge of the world. A jump still has the
	# road under it, however far down that is.
	var deep := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 600.0)
	if space != null and not space.intersect_ray(deep).is_empty():
		return
	if _kart.velocity.y > -60.0:
		return
	_back_to_road()


func _throw_gag() -> void:
	if _gag == 0 or _gag_wait > 0.0:
		return
	var thrown := _gag
	_gag = 0
	_gag_wait = 0.4
	if thrown == _RULES.TURBO:
		_boost()
		return
	if thrown == _RULES.BANANA or thrown == _RULES.PIE:
		_GUI.play_sfx(self, _AUDIO + "KART_tossBanana.ogg")
	if _RACES.mine().is_empty():
		if thrown == _RULES.BANANA:
			_drop_peel()
		elif thrown == _RULES.ANVIL:
			_drop_anvil()
		elif thrown == _RULES.PIE:
			_shoot_pie()
		return
	var at := _kart.global_position
	var aim := _nose()
	if thrown == _RULES.BANANA:
		at -= aim * 5.0
	ToonNet.race_act("throw", {
		"gag": thrown,
		"x": at.x,
		"y": at.y,
		"z": at.z,
		"nx": aim.x,
		"ny": aim.y,
		"nz": aim.z,
	})
	_sync_race()


func _boost() -> void:
	_turbo = 3.0
	_motion.start_turbo()


func _drop_peel(at: Vector3 = Vector3.ZERO, placed: bool = false, the_owner: int = -1, seq: int = 0) -> void:
	var peel := Area3D.new()
	peel.position = at if placed else _kart.global_position - _nose() * 5.0
	peel.set_meta("owner", the_owner)
	peel.set_meta("seq", seq)
	peel.set_meta("born", Time.get_ticks_msec())
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.4
	shape.shape = ball
	peel.add_child(shape)
	# DistributedRace copies the banana prop at scale 2.
	var the_show := _prop("banana", 2.0)
	if the_show != null:
		peel.add_child(the_show)
	add_child(peel)
	peel.body_entered.connect(func(body: Node) -> void:
		if body != _kart:
			return
		var mine := int(peel.get_meta("owner", -1)) == ToonNet.peer_id()
		if mine and Time.get_ticks_msec() - int(peel.get_meta("born", 0)) < 600:
			return
		_spin = _SPIN_TIME
		if seq > 0:
			ToonNet.race_act("slip", {"peel": seq})
		peel.queue_free()
	)


## Piejectile. Every racer sees the pie fly from whoever threw it. With a target
## it chases that kart for up to eight seconds.
func _shoot_pie(the_owner: int = 0, target: int = 0) -> void:
	var from: Node3D = _kart
	var pace := _speed
	if the_owner != 0 and the_owner != ToonNet.peer_id():
		from = _remotes.get(the_owner) as Node3D
		if from == null:
			return
		pace = float(from.get_meta("speed", 0.0))
	var aim := -from.global_basis.z
	aim.y = 0.0
	aim = aim.normalized()
	var pie := Node3D.new()
	pie.name = "Pie"
	pie.position = from.global_position + Vector3.UP * 2.0
	var the_show := _prop("creampie", 3.0)
	if the_show != null:
		# FlyingGag tips the pie and copies it at scale 3.
		the_show.rotation_degrees = Vector3(-45.0, 0.0, 0.0)
		pie.add_child(the_show)
	pie.set_meta("aim", aim)
	pie.set_meta("vel", aim * (pace + 50.0) + Vector3.UP * 50.0)
	pie.set_meta("target", target)
	pie.set_meta("life", 8.0 if target != 0 else 3.2)
	pie.set_meta("age", 0.0)
	pie.set_meta("gap", 0.0)
	pie.set_meta("splat", 0.0)
	pie.set_meta("spin", randf_range(-360.0, 360.0))
	add_child(pie)
	_pies.append(pie)


func _kart_of(peer: int) -> Node3D:
	if peer == ToonNet.peer_id():
		return _kart
	return _remotes.get(peer) as Node3D


func _tick_pies(delta: float) -> void:
	var spent: Array[Node3D] = []
	for pie in _pies:
		if not is_instance_valid(pie):
			spent.append(pie)
			continue
		var target := int(pie.get_meta("target"))
		var prey := _kart_of(target) if target != 0 else null
		var resting := float(pie.get_meta("splat"))
		if resting > 0.0:
			resting -= delta
			pie.set_meta("splat", resting)
			if prey != null:
				pie.global_position = prey.global_position + Vector3.UP * 3.0
			if _camera != null and pie.global_position.distance_squared_to(_camera.global_position) > 0.04:
				pie.look_at(_camera.global_position, Vector3.UP)
			if resting <= 0.0:
				pie.queue_free()
				spent.append(pie)
			continue
		var age := float(pie.get_meta("age")) + delta
		pie.set_meta("age", age)
		var ratio := clampf(age / 8.0, 0.0, 1.0)
		var vel := pie.get_meta("vel") as Vector3
		var push := pie.get_meta("aim") as Vector3
		if prey != null:
			var gap := pie.global_position.distance_to(prey.global_position)
			var pace := absf(_speed) if prey == _kart else absf(float(prey.get_meta("speed", 0.0)))
			push = pie.global_position.direction_to(prey.global_position)
			# The engine pushes much harder when the target is getting away.
			if gap - 10.0 / 60.0 > float(pie.get_meta("gap")):
				push *= 150.0 + 150.0 * ratio + pace * (1.0 + ratio) + gap * (1.0 + ratio)
			else:
				push *= 10.0 + 10.0 * ratio + pace * (0.5 + 0.5 * ratio) + gap * (0.5 + 0.5 * ratio)
			pie.set_meta("gap", gap)
		else:
			push *= 100.0
		vel += push * delta
		vel.y -= _FALL * delta
		vel -= vel * (0.2 + 0.8 * ratio) * delta
		var was := pie.global_position
		var now := was + vel * delta
		var road := _ground(Vector3(now.x, maxf(was.y, now.y) + 10.0, now.z)).y + 2.0
		if now.y < road:
			now.y = road
			vel.y = 0.0
		pie.global_position = now
		pie.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(pie.get_meta("spin")) * delta))
		pie.set_meta("vel", vel)
		# A fast pie covers more than its reach in one step, so check the whole step.
		if prey != null and Geometry3D.get_closest_point_to_segment(prey.global_position, was, now).distance_to(prey.global_position) < 7.0:
			_splat(pie)
			if prey == _kart:
				_windshield.splat()
		elif age >= float(pie.get_meta("life")):
			pie.set_meta("target", 0)
			_splat(pie)
	for done in spent:
		_pies.erase(done)


## addSplatEffect. The cream-pie splat faces the camera for a second.
func _splat(pie: Node3D) -> void:
	for child in pie.get_children():
		child.queue_free()
	var the_show := _prop("splat", 1.4)
	if the_show != null:
		_GAGS.tint(the_show, Color(1.0, 0.98, 0.9))
		pie.add_child(the_show)
	pie.set_meta("splat", 1.0)


func _drop_anvil() -> void:
	if _kart == null or _flat >= 0.0:
		return
	if _anvil != null and is_instance_valid(_anvil):
		_anvil.queue_free()
	var weight := _prop("anvil", 1.0)
	if weight == null:
		return
	weight.name = "Anvil"
	# dropOnMe starts the anvil overhead at scale (7, 9, 7) and drops it in one second.
	weight.position = Vector3(0.0, 50.0, 0.0)
	weight.scale = Vector3(7.0, 9.0, 7.0)
	_kart.add_child(weight)
	_anvil = weight
	_flat = 0.0


func _tick_flat(delta: float) -> void:
	var before := _flat
	_flat += delta
	if _anvil != null and is_instance_valid(_anvil):
		var fall := clampf(_flat / 1.0, 0.0, 1.0)
		_anvil.position.y = lerpf(50.0, 0.6, fall)
		if _flat >= 1.0:
			_anvil.scale.y = lerpf(9.0, 4.0, clampf((_flat - 1.0) / 0.2, 0.0, 1.0))
		if _flat >= 1.2:
			_anvil.queue_free()
			_anvil = null
	if before < 0.92 and _flat >= 0.92:
		_GUI.play_sfx(self, _AUDIO + "KART_Gag_Hit_Anvil.ogg")
	_motion.squash = _pressed(_flat)
	if _flat >= 2.0:
		_flat = -1.0


## The shape of a kart this long after an anvil was let go over it.
func _pressed(flat: float) -> Vector3:
	if flat >= 0.92 and flat < 1.7:
		return Vector3(1.0, 0.1, 1.0)
	if flat >= 1.7 and flat < 2.0:
		return Vector3(1.0, lerpf(2.0, 1.0, (flat - 1.7) / 0.3), 1.0)
	return Vector3.ONE


func _prop(gag_name: String, prop_scale: float) -> Node3D:
	var the_show := _GAGS.make(gag_name)
	if the_show != null:
		the_show.scale = Vector3.ONE * prop_scale
	return the_show


func _gag_texture(which: int) -> Texture2D:
	match which:
		_RULES.TURBO:
			return _GAG_BOOST
		_RULES.ANVIL:
			return _GAG_ANVIL
		_RULES.PIE:
			return _GAG_PIE
		_:
			return _GAG_BANANA


## The reel slows onto the rolled gag. A fixed cycle always eased out on the pie.
func _spinning_gag() -> int:
	var order: Array[int] = [_RULES.BANANA, _RULES.TURBO, _RULES.ANVIL, _RULES.PIE]
	var stop := order.find(_gag_roll)
	if stop < 0:
		stop = 0
	var steps := 8 * order.size()
	var cycle := clampf(1.0 - _gag_spin / 2.0, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - cycle, 3.0)
	var shown := mini(int(eased * float(steps + 1)), steps)
	return order[(shown + stop) % order.size()]


func _end(finished: bool, reason: String) -> void:
	if _finished:
		return
	_finished = true
	_started = false
	_motion.hush()
	_reel.stop()
	if _music != null:
		create_tween().tween_property(_music, "volume_db", -60.0, 3.0)
	if finished:
		# The kart drives off, and the camera turns round to see the rest come in.
		_kart.visible = false
	var result := {}
	if finished:
		ToonNet.race_act("finish", {"time": _clock})
		var place := _RACES.my_place()
		var waits := 0
		while place <= 0 and waits < 60 and is_inside_tree():
			await get_tree().create_timer(0.05).timeout
			place = _RACES.my_place()
			waits += 1
		if place <= 0:
			place = _standing()
		var row := _RACES.my_finish()
		_clock = float(row.get("clock", _clock))
		var racers: int = _RACES.entered(_RACES.mine())
		var qualified := _clock <= _RULES.qualifying(track_id)
		result = _GARAGE.finish_race(track_id, race_type, _clock, qualified, place, racers, int(row.get("bonus", 0)))
		result["place"] = place
		result["points"] = row.get("points", [])
		result["total"] = float(row.get("total", _clock))
	if not is_inside_tree():
		return
	if not reason.is_empty():
		_hud_note.text = reason
		await get_tree().create_timer(4.0).timeout
		if is_inside_tree():
			_leave()
		return
	_show_results(result)


## RaceGUI.enableResultMode. The driving display goes away, and the cards stay
## until the exit button is pressed.
func _show_results(result: Dictionary) -> void:
	ToonTasks.for_selected().note_play("race")
	_hud_root.visible = false
	_map_line.visible = false
	var racers: int = _RACES.entered(_RACES.mine())
	_results = _RESULTS.new()
	_hud_root.get_parent().add_child(_results)
	_results.setup(track_id, race_type, racers, result)
	_results.closed.connect(_after_results)
	var style := ToonRoster.selected_style()
	var tickets := int(result.get("fee", 0)) + int(result.get("winnings", 0)) + int(result.get("bonus", 0))
	_results.place_racer(ToonNet.peer_id(), int(result.get("place", 1)), _GARAGE.racer_name(), style, _clock, tickets, result.get("points", []), float(result.get("total", _clock)), true)
	# The crowd is louder for a better place, and for beating more racers.
	var cheer := clampi(int(result.get("place", 1)) + 4 - racers, 1, 4)
	_GUI.play_sfx(self, "res://assets/audio/sfx/KART_Applause_%d.ogg" % cheer)


## The others come in while the cards are up.
func _sync_results(race: Dictionary) -> void:
	if _results == null or not is_instance_valid(_results):
		return
	var listed: Variant = race.get("home", [])
	if not (listed is Array):
		return
	var fee := _RULES.entry_fee(track_id, race_type)
	for item in listed as Array:
		if not (item is Dictionary):
			continue
		var racer: Dictionary = item
		if int(racer.get("peer", 0)) == ToonNet.peer_id():
			continue
		var place := int(racer.get("place", 0))
		var seconds := float(racer.get("clock", 0.0))
		var qualified := seconds <= _RULES.qualifying(track_id)
		var tickets := 0
		if qualified:
			if race_type != _RULES.CIRCUIT:
				tickets = fee + _RULES.winnings_for(place, _RACES.entered(race), fee, race_type, true)
			tickets += int(racer.get("bonus", 0))
		var dressed: Variant = racer.get("style", {})
		var style: ToonStyle = null
		if dressed is Dictionary and not (dressed as Dictionary).is_empty():
			style = ToonStyle.from_dict(dressed)
		_results.place_racer(int(racer.get("peer", 0)), place, String(racer.get("name", "Toon")), style, seconds, tickets, racer.get("points", []), float(racer.get("total", seconds)), false)
	if race_type != _RULES.CIRCUIT or not bool(race.get("over", false)):
		return
	var final_rows: Array = race.get("final", [])
	if final_rows.is_empty():
		_results.leg_over(int(race.get("legs_left", 0)))
	elif not _paid:
		_paid = true
		_results.circuit_over(final_rows, _GARAGE.finish_circuit(_RACES.my_final()))


func _after_results() -> void:
	if race_type == _RULES.CIRCUIT and int(_RACES.mine().get("legs_left", 0)) > 0:
		ToonNet.race_act("next", {})
		return
	_leave()


## sendToonsToNextCircuitRace. The district has moved everyone to the next track.
func _next_leg(race: Dictionary) -> bool:
	if _moving_on:
		return true
	if int(race.get("leg", 0)) <= leg:
		return false
	_moving_on = true
	launch(int(race.get("track", 0)), race_type, int(race.get("laps", lap_total)), return_point, return_heading, int(race.get("leg", 0)))
	return true


func _lift_iris() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 1)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var fade := create_tween()
	fade.tween_property(shade, "color:a", 0.0, 0.6)
	fade.tween_callback(layer.queue_free)


## waitingForReady. The countdown starts once everyone has loaded the track.
func _wait_for_all() -> void:
	ToonNet.race_act("ready", {})
	var until := Time.get_ticks_msec() + int((_RULES.READY_WAIT + 5.0) * 1000.0)
	while is_inside_tree() and String(_RACES.mine().get("phase", "")) == "enter" and Time.get_ticks_msec() < until:
		_hud_note.text = "Waiting for other players..."
		await get_tree().process_frame


func _countdown() -> void:
	_hud_note.text = _RULES.info_text(track_id)
	for step in range(_RULES.RACE_COUNTDOWN, 0, -1):
		_say(str(step), 0.6, _COUNT_COLORS[mini(step, _COUNT_COLORS.size() - 1)])
		_GUI.play_sfx(self, _AUDIO + "KART_raceStart1.ogg")
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return
	_hud_note.text = ""
	_say("GO!", 0.6, _COUNT_COLORS[0])
	_GUI.play_sfx(self, _AUDIO + "KART_raceStart2.ogg")
	_note_left = 1.0


## The big words in the middle of the screen.
func _say(words: String, size: float, ink: Color) -> void:
	_hud_count.text = words
	_hud_count.set_meta("ink", ink)
	_hud_count.set_meta("size", size)
	_style_at(_hud_count, get_viewport().get_visible_rect().size, 0.0, 0.0, size, 2.0, 0.8)


func _build_world() -> void:
	var curves: Variant = JSON.parse_string(FileAccess.get_file_as_string(_CURVES))
	var slug := _RULES.model_slug(track_id)
	if curves is Dictionary:
		_record = (curves as Dictionary).get(slug, {})
	var key := "reverse" if _RULES.reversed(track_id) else "forward"
	for item in _record.get(key, []):
		if item is Array and (item as Array).size() >= 3:
			var row: Array = item
			_points.append(Vector3(float(row[0]), float(row[1]), float(row[2])))
	var packed := load(String(_record.get("model", ""))) as PackedScene
	var geom: Node3D = null
	if packed != null:
		geom = packed.instantiate() as Node3D
		geom.name = "Track"
		geom.set_script(_COLLISION)
		# The skyline moves along with the camera, so it must not be a wall.
		var skyline := geom.find_child("polySurface8", true, false)
		if skyline != null:
			skyline.set_meta("no_solid", true)
		add_child(geom)
	# The visible pieces with cutout textures never became solid. The original
	# track and wall polygons are the floor and the barriers.
	_add_track_solids(slug)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	_scenery = _SCENERY.new()
	_scenery.name = "Scenery"
	add_child(_scenery)
	_scenery.dress(slug, geom)
	if not _points.is_empty():
		var line := _start_marker()
		_line_at = _measure(_nearest(0, line), line)


func _add_track_solids(slug: String) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_SOLIDS))
	if not (parsed is Dictionary):
		return
	var kinds: Dictionary = (parsed as Dictionary).get(slug, {})
	for kind: String in kinds:
		var raw: Array = kinds[kind]
		var faces := PackedVector3Array()
		var cursor := 0
		while cursor + 2 < raw.size():
			faces.append(Vector3(float(raw[cursor]), float(raw[cursor + 1]), float(raw[cursor + 2])))
			cursor += 3
		if faces.size() < 3:
			continue
		var body := StaticBody3D.new()
		body.name = "Solid_" + kind
		body.collision_layer = 1 if kind == "wall" else 1 | _ROAD_LAYER
		body.collision_mask = 0
		body.set_meta("surface", kind)
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		add_child(body)


func _build_kart() -> void:
	_kart = CharacterBody3D.new()
	_kart.name = "Racer"
	var shape := CollisionShape3D.new()
	# The original kart is one ball against the walls. A ball also rolls over
	# the joins in the road that caught the corners of a box.
	var ball := SphereShape3D.new()
	ball.radius = 1.5
	shape.shape = ball
	shape.position.y = 1.5
	_kart.add_child(shape)
	# Kart.__createLODKart turns the body 180. The bam nose points the other
	# way, so without this the kart drives hood-first the wrong direction.
	var model := _MODEL.build()
	model.rotate_y(PI)
	_kart.add_child(model)
	# Kart.baseScale. The exported body is the unscaled bam.
	_kart.scale = Vector3(2.0, 2.0, 2.0)
	_kart.floor_snap_length = 1.5
	_kart.floor_max_angle = deg_to_rad(50.0)
	add_child(_kart)
	_seat_driver()
	_motion = _MOTION.new()
	_motion.name = "Motion"
	_kart.add_child(_motion)
	_motion.setup(_kart, int(_GARAGE.dna()[0]), true)
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = _VIEW
	_camera.far = 8000.0
	add_child(_camera)


func _seat_driver() -> void:
	var style := ToonRoster.selected_style()
	if style == null:
		return
	var seat := Node3D.new()
	seat.name = "ToonSeat"
	# The seat is (0, -1.3, -7) on the suspension, after the body turn.
	# That is this spot in the kart, before baseScale. The half scale cancels
	# baseScale so the toon keeps its own size.
	seat.position = Vector3(0.0, 0.1555, -0.1238)
	seat.scale = Vector3(0.5, 0.5, 0.5)
	_kart.add_child(seat)
	_driver = ToonActor.new()
	_driver.name = "Driver"
	_driver.footsteps = false
	seat.add_child(_driver)
	_driver.show_style(style)
	var body_scale := _driver.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	_driver.transform.basis = upright.scaled(Vector3.ONE * body_scale)
	_tuck_driver(_driver)
	_driver.pose_synced_loop("sit")


func _tuck_driver(actor: ToonActor) -> void:
	# DistributedVehicle.enterControlled hides the legs and feet, drops the
	# shadow, and sets the head to 1.75 while the toon loops sit.
	for shadow in actor.find_children("drop_shadow", "MeshInstance3D", true, false):
		shadow.visible = false
	var torso := _torso_of(actor)
	if torso != null:
		for mesh in actor.find_children("*", "MeshInstance3D", true, false):
			if _under(mesh, torso):
				continue
			mesh.visible = false
	for look in actor.find_children("head_look", "Node3D", true, false):
		for child in look.get_children():
			if child is Node3D:
				(child as Node3D).scale = Vector3(1.75, 1.75, 1.75)


func _torso_of(actor: Node) -> Node:
	var hips := actor.find_child("joint_hips", true, false)
	if hips == null:
		return null
	for child in hips.get_children():
		if child.find_child("def_head", true, false) != null:
			return child
	return null


func _under(node: Node, ancestor: Node) -> bool:
	var cursor := node
	while cursor != null:
		if cursor == ancestor:
			return true
		cursor = cursor.get_parent()
	return false


func _place_kart() -> void:
	var at := _grid_start()
	if at == Vector3.INF:
		at = _start_marker()
	if _points.is_empty():
		_kart.global_position = at + Vector3.UP
		return
	_index = _nearest(0, at)
	_last_at = _measure(_index, at)
	_progress = _wrap(_last_at - _line_at)
	var floor_at := _ground(at + Vector3.UP * 30.0)
	_kart.global_position = floor_at + Vector3.UP * 0.2
	var ahead := _points[(_index + 8) % _points.size()] - _points[_index]
	ahead.y = 0.0
	if ahead.length_squared() > 0.01:
		# rotation.y points the kart's nose, local -Z, along the racing line.
		_yaw = rad_to_deg(atan2(-ahead.x, -ahead.z))
	_kart.rotation.y = deg_to_rad(_yaw)
	_good = [_kart.global_position]
	_aim_camera(0.0, true)


## startingPlaces is a new order every race. Everyone works it out from who is in the
## race and which one it is, so they all agree without having to be told.
func _shuffle_grid() -> void:
	var race := _RACES.mine()
	var dice := RandomNumberGenerator.new()
	if race.is_empty():
		dice.randomize()
	else:
		dice.seed = hash([int(race.get("id", 0)), leg, track_id])
	_grid = [0, 1, 2, 3]
	for index: int in range(3, 0, -1):
		var other := dice.randi_range(0, index)
		var held := _grid[index]
		_grid[index] = _grid[other]
		_grid[other] = held


func _grid_start(slot: int = -1) -> Vector3:
	if slot < 0:
		slot = _seat_index()
	if slot < _grid.size():
		slot = _grid[slot]
	var starts: Array = _record.get("starts", [])
	if starts.is_empty():
		return Vector3.INF
	var pick := clampi(slot, 0, starts.size() - 1)
	if not (starts[pick] is Dictionary):
		return Vector3.INF
	var pos: Variant = (starts[pick] as Dictionary).get("pos", [])
	if pos is Array and (pos as Array).size() >= 3:
		var row: Array = pos
		return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return Vector3.INF


func _ground(from: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	if space == null:
		return from
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 80.0)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return from + Vector3.DOWN * 28.0
	return hit.position


func _place_props() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PROPS))
	if not (parsed is Dictionary):
		return
	var record: Dictionary = (parsed as Dictionary).get(str(track_id), {})
	var slot := 0
	for item in record.get("gags", []):
		if item is Array and (item as Array).size() >= 3:
			var row: Array = item
			_make_gag(slot, _RULES.world(Vector3(float(row[0]), float(row[1]), float(row[2]))))
			slot += 1
	for item in record.get("boosts", []):
		if item is Array and (item as Array).size() >= 2:
			var row: Array = item
			var pos: Array = row[0]
			var hpr: Array = row[1]
			if pos.size() >= 3:
				var heading := float(hpr[0]) if not hpr.is_empty() else 0.0
				_make_boost(_RULES.world(Vector3(float(pos[0]), float(pos[1]), float(pos[2]))), heading)


func _make_gag(slot: int, at: Vector3) -> void:
	var pad := Area3D.new()
	pad.position = _ground(at + Vector3.UP * 20.0) + Vector3.UP * 2.0
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 4.0
	shape.shape = ball
	pad.add_child(shape)
	var packed := load(_QBOX) as PackedScene
	if packed != null:
		var box := packed.instantiate() as Node3D
		if box != null:
			# RaceGag.genGag grows the question box to scale 4.
			box.scale = Vector3.ONE * 4.0
			pad.add_child(box)
	pad.set_meta("slot", slot)
	add_child(pad)
	pad.body_entered.connect(_take_gag.bind(pad))


func _take_gag(body: Node, pad: Area3D) -> void:
	if body != _kart or _gag != 0 or _gag_spin > 0.0 or pad == null or not pad.visible:
		return
	# GagFreq follows the racer's place. The district rolls the box once,
	# so the same question mark cannot pay two karts.
	if not _RACES.mine().is_empty() and pad.has_meta("slot"):
		pad.visible = false
		pad.set_deferred("monitoring", false)
		pad.set_meta("pending", Time.get_ticks_msec())
		ToonNet.race_act("box", {"slot": int(pad.get_meta("slot"))})
		_sync_race()
		return
	_roll_gag(_RULES.gag_type(_standing(), randi() % 6))
	pad.visible = false
	pad.set_deferred("monitoring", false)
	get_tree().create_timer(5.0).timeout.connect(func() -> void:
		if is_instance_valid(pad):
			pad.visible = true
			pad.set_deferred("monitoring", true)
	)


## The box breaks open and the reel starts to turn.
func _roll_gag(which: int) -> void:
	_gag_roll = which
	_gag = 0
	_gag_spin = 2.0
	_GUI.play_sfx(self, _AUDIO + "KART_getGag.ogg")
	_reel.play()


func _make_boost(at: Vector3, panda_heading: float) -> void:
	var pad := Area3D.new()
	pad.position = _ground(at + Vector3.UP * 20.0) + Vector3.UP * 0.15
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# genArrow's tube runs about 60 units along the boost, under three scale-24 cards.
	box.size = Vector3(10.0, 2.0, 72.0)
	shape.shape = box
	shape.position = Vector3(0.0, 0.0, -24.0)
	pad.add_child(shape)
	# Panda heading 0 faces +Y. Positive heading turns toward -X.
	var rad := deg_to_rad(panda_heading)
	var aim := Vector3(-sin(rad), 0.0, -cos(rad))
	if aim.length_squared() > 0.01:
		pad.basis = Basis.looking_at(aim, Vector3.UP)
	var art := load(_ARROW) as Texture2D
	if art != null:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_texture = art
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		for step in 3:
			var card := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(24.0, 24.0)
			card.mesh = quad
			card.material_override = material
			# The card faces +Z, with the arrow tip toward +Y. Pitch -90 lays it on
			# the road and sends that tip along local -Z, the boost direction.
			card.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			card.position = Vector3(0.0, 0.08, -24.0 * float(step))
			pad.add_child(card)
	add_child(pad)
	pad.body_entered.connect(_take_boost.bind(pad))


func _take_boost(body: Node, pad: Area3D) -> void:
	if body != _kart or pad == null or bool(pad.get_meta("cooling", false)):
		return
	if _nose().dot(-pad.global_basis.z) < 0.7:
		return
	pad.set_meta("cooling", true)
	_boost()
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if is_instance_valid(pad):
			pad.set_meta("cooling", false)
	)


func _start_marker() -> Vector3:
	var marker: Dictionary = _record.get("lap_start_rev" if _RULES.reversed(track_id) else "lap_start", {})
	var pos: Variant = marker.get("pos", [])
	if pos is Array and (pos as Array).size() >= 3:
		var row: Array = pos
		return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return _points[0] if not _points.is_empty() else Vector3.ZERO


func _aim_camera(delta: float, snap: bool = false) -> void:
	if _camera == null or _kart == null:
		return
	var forward := -_kart.global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return
	forward = forward.normalized()
	if not _kart.visible:
		# Up over the line and round to face the racers who are still coming.
		forward = -forward
		var above := _kart.global_position - forward * 33.0 + Vector3.UP * 26.0
		var turn := 1.0 - exp(-2.0 * delta)
		_camera.global_position = _camera.global_position.lerp(above, turn)
		_camera.fov = move_toward(_camera.fov, _VIEW, 22.0 * delta)
		var facing := Basis.looking_at(forward * 40.0 - Vector3.UP * 9.0, Vector3.UP)
		_camera.global_basis = Basis(_camera.global_basis.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), turn))
		return
	# DistributedVehicle puts the camera at (0, -33, 16) with pitch -10.
	# Turbo pulls that arm in to (0, -25, 16) and leaves the height alone.
	var back := 25.0 if _turbo > 0.0 else 33.0
	var want := _kart.global_position - forward * back + Vector3.UP * 16.0
	var look := want + forward * 40.0 - Vector3.UP * (40.0 * tan(deg_to_rad(10.0)))
	_camera.fov = move_toward(_camera.fov, _TURBO_VIEW if _turbo > 0.0 else _VIEW, 22.0 * delta)
	if snap:
		_camera.global_position = want
	else:
		var weight := 1.0 - exp(-7.0 * delta)
		_camera.global_position = _camera.global_position.lerp(want, weight)
	_camera.look_at(look, Vector3.UP)


func _build_hud() -> void:
	# RaceGUI and the kart speedometer. Cards are the phase_6 and phase_4
	# karting models, and the words are the sign font in the original spots.
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_hud_root = Control.new()
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_hud_root)
	_windshield = _WINDSHIELD.new()
	_hud_root.add_child(_windshield)
	_map_line = Line2D.new()
	_map_line.width = 2.0
	_map_line.default_color = Color.WHITE
	_map_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_map_line.z_index = -1
	layer.add_child(_map_line)
	_map_spot = _card(_MAP_SPOT, "MapSpot")
	var body := _dna_color(1)
	var accessory := _dna_color(2)
	_card(_GAUGE, "Gauge")
	_needle = _card(_NEEDLE, "Needle")
	var face := _card(_FACE, "Face")
	face.modulate = Color(1, 1, 1).lerp(accessory, 0.5)
	var tics := _card(_TICS, "Tics")
	tics.modulate = body.lerp(Color.WHITE, 0.5)
	var ring := _card(_RING, "Ring")
	ring.modulate = body.lerp(Color.WHITE, 0.5)
	_map_spot.modulate = body
	_card(_GAG_PANEL, "Panel")
	_gag_icon = _card(_GAG_BANANA, "Gag")
	_gag_icon.visible = false
	_faces = _FACES.new()
	add_child(_faces)
	_reel = ToonAudio.effect_player()
	var ticking := ToonAudio.stream("res://assets/audio/sfx/tick_counter.ogg") as AudioStreamOggVorbis
	if ticking != null:
		ticking.loop = true
	_reel.stream = ticking
	add_child(_reel)
	_hud_place = _sign(_YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_place.text = "1"
	_hud_suffix = _sign(_YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_suffix.text = "st"
	_hud_lap = _sign(_YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_speed = _sign(body, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_speed.text = "0"
	_hud_wrong = _sign(Color(0.95, 0, 0, 1), HORIZONTAL_ALIGNMENT_CENTER)
	_hud_wrong.text = "Wrong\nWay!"
	_hud_wrong.modulate.a = 0.0
	_hud_note = _sign(_YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hud_count = _sign(_YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_photo = _sign(_YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
	_hud_photo.text = "Photo Finish!"
	_hud_photo.visible = false
	for lap in lap_total:
		_lap_mins.append(_sign(_YELLOW, HORIZONTAL_ALIGNMENT_RIGHT))
		_lap_secs.append(_sign(_YELLOW, HORIZONTAL_ALIGNMENT_RIGHT))
		_lap_fracs.append(_sign(_YELLOW, HORIZONTAL_ALIGNMENT_RIGHT))
		_lap_mins[lap].text = "0'"
		_lap_secs[lap].text = "00''"
		_lap_fracs[lap].text = "00"
		if lap > 0:
			_lap_mins[lap].visible = false
			_lap_secs[lap].visible = false
			_lap_fracs[lap].visible = false
	var leave := TextureButton.new()
	leave.texture_normal = _LEAVE_UP
	leave.texture_pressed = _LEAVE_DOWN
	leave.texture_hover = _LEAVE_HOVER
	leave.ignore_texture_size = true
	leave.stretch_mode = TextureButton.STRETCH_SCALE
	leave.focus_mode = Control.FOCUS_NONE
	leave.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_GUI.button_sounds(leave)
	leave.pressed.connect(_leave_early)
	_hud_root.add_child(leave)
	var leave_caption := _sign(Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	leave_caption.text = "Leave Race"
	_hud_root.set_meta("leave", leave)
	_hud_root.set_meta("leave_caption", leave_caption)
	_build_map()
	var view := get_viewport()
	if view != null and not view.size_changed.is_connected(_layout_hud):
		view.size_changed.connect(_layout_hud)
	_layout_hud()
	_paint_hud()


func _card(art: Texture2D, node_name: String) -> TextureRect:
	var card := TextureRect.new()
	card.name = node_name
	card.texture = art
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hud_root.add_child(card)
	return card


func _sign(color: Color, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_meta("ink", color)
	_GUI.style_sign(label, color, 16, Color(0, 0, 0, 0), 0)
	_hud_root.add_child(label)
	return label


func _build_map() -> void:
	_map_line.clear_points()
	if _points.is_empty():
		return
	var the_scale := 0.00025 * _map_factor() * 0.25
	for point in _points:
		_map_line.add_point(Vector2(point.x * the_scale, point.z * the_scale))


func _map_factor() -> float:
	# TrackDict's map scale. The country tracks use 0.75. The others use 1.
	if track_id == 20 or track_id == 21 or track_id == 62 or track_id == 63:
		return 0.75
	return 1.0


func _dna_color(field: int) -> Color:
	return _color_in(_GARAGE.dna(), field)


func _color_in(dna: Array, field: int) -> Color:
	if field < 0 or field >= dna.size():
		return Color.WHITE
	var card := _MODEL.item(int(dna[field]))
	var parts: Variant = card.get("color", [])
	if not (parts is Array) or (parts as Array).size() < 3:
		return Color.WHITE
	var row: Array = parts
	return Color(float(row[0]), float(row[1]), float(row[2]), 1.0)


func _layout_hud() -> void:
	if _hud_root == null:
		return
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	var unit := view.y * 0.5
	# The line is already in aspect units. Scale it up to pixels and sit it
	# on the map at (1.1, 0.75).
	_map_line.position = Vector2(view.x * 0.5 + 1.1 * unit, view.y * 0.5 - 0.75 * unit)
	_map_line.scale = Vector2(unit, unit)
	# LineSegs.setThickness(2) is a screen width. The map scale must not fatten it.
	_map_line.width = 2.0 / unit
	_GUI.place(_map_spot, view, 1.1, 0.75, 0.0469, 0.0469)
	_GUI.place(_hud_root.get_node("Gauge") as Control, view, 1.24, -0.98, 0.75, 0.75)
	_GUI.place(_needle, view, 1.24, -0.98, 0.75, 0.75)
	_GUI.place(_hud_root.get_node("Face") as Control, view, 1.24, -0.98, 0.75, 0.75)
	_GUI.place(_hud_root.get_node("Tics") as Control, view, 1.24, -0.98, 0.75, 0.75)
	_GUI.place(_hud_root.get_node("Ring") as Control, view, 1.24, -0.98, 0.75, 0.75)
	_GUI.place(_hud_root.get_node("Panel") as Control, view, -1.13, -0.5, 0.25, 0.25)
	_GUI.place(_gag_icon, view, -1.13, -0.5, 0.14, 0.14)
	_style_at(_hud_place, view, -1.2, -0.81, 0.35, 0.4, 0.5)
	_style_at(_hud_suffix, view, -0.98, -0.8, 0.1, 0.3, 0.16)
	_style_at(_hud_lap, view, 1.1, 0.45, 0.1, 0.4, 0.16)
	_style_at(_hud_speed, view, 1.2, -0.905, 0.18, 0.4, 0.24)
	_style_at(_hud_wrong, view, 1.1, 0.85, 0.1, 0.5, 0.28)
	_style_at(_hud_note, view, 0.0, 0.56, 0.055, 1.9, 0.5)
	_style_at(_hud_count, view, 0.0, 0.0, float(_hud_count.get_meta("size", 0.6)), 2.0, 0.8)
	_style_at(_hud_photo, view, 0.0, -0.1, 0.2, 2.2, 0.4)
	var bar := _bar()
	_GUI.place(bar, view, 0.0, 0.93, 1.6, 0.01)
	for lap in lap_total:
		var along := (2.0 * float(lap) + 1.0) / float(lap_total * 2)
		var at := lerpf(-0.8, 0.8, along)
		_edge_at(_lap_mins[lap], view, at - 0.06, 0.84, 0.06)
		_edge_at(_lap_secs[lap], view, at + 0.06, 0.84, 0.06)
		_edge_at(_lap_fracs[lap], view, at + 0.14, 0.84, 0.06)
	for lap in range(lap_total + 1):
		var the_hash := _hash(lap)
		var hash_x := lerpf(-0.8, 0.8, float(lap) / float(lap_total))
		_GUI.place(the_hash, view, hash_x, 0.93, 0.01, 0.05)
	var leave := _hud_root.get_meta("leave") as Control
	var caption := _hud_root.get_meta("leave_caption") as Label
	_GUI.place(leave, view, -0.99, 0.925, 0.118, 0.118)
	var px := maxi(int(round(0.04 * view.y * 0.5)), 1)
	_GUI.style_label(caption, Color.WHITE, px, Color(0, 0, 0, 0), 0)
	_GUI.place(caption, view, -0.99, 0.855, 0.45, 0.08)


func _bar() -> ColorRect:
	var found := _hud_root.get_node_or_null("Progress") as ColorRect
	if found != null:
		return found
	var bar := ColorRect.new()
	bar.name = "Progress"
	bar.color = Color.WHITE
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.z_index = -1
	_hud_root.add_child(bar)
	for lap in range(lap_total + 1):
		var the_hash := ColorRect.new()
		the_hash.name = "Hash%d" % lap
		the_hash.color = Color.WHITE
		the_hash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		the_hash.z_index = -1
		_hud_root.add_child(the_hash)
	return bar


func _hash(lap: int) -> ColorRect:
	return _hud_root.get_node("Hash%d" % lap) as ColorRect


func _style_at(label: Label, view: Vector2, x: float, z: float, text_scale: float, width: float, height: float) -> void:
	var px := maxi(int(round(text_scale * view.y * 0.5)), 1)
	var ink := _YELLOW
	if label.has_meta("ink"):
		ink = label.get_meta("ink") as Color
	_GUI.style_sign(label, ink, px, Color(0, 0, 0, 0), 0)
	_GUI.place(label, view, x, z, width, height)


func _edge_at(label: Label, view: Vector2, right: float, z: float, text_scale: float) -> void:
	# The original time is right-aligned, so the given x is the right edge.
	_style_at(label, view, right - 0.07, z, text_scale, 0.14, 0.1)


func _paint_hud() -> void:
	if _hud_lap == null:
		return
	var showing := mini(_laps + 1, lap_total)
	_hud_lap.text = "%d/%d" % [showing, lap_total]
	var place := _standing()
	_hud_place.text = str(place) if not _photo else ""
	_hud_suffix.text = _place_suffix(place) if not _photo else ""
	_hud_photo.visible = _photo
	var shown := clampf(_speed, 0.0, _MAX_SPEED)
	_hud_speed.text = str(int(shown / 3.0))
	var sweep := clampf(shown / 3.0 / 120.0 * 110.0, 0.0, 110.0)
	if _needle != null:
		_needle.rotation_degrees = _NEEDLE_REST + sweep
	if _gag_icon != null:
		# waitingOnGag flips the panel, then updateGag shows the gag that was rolled.
		var spinning := _gag_spin > 0.0
		_gag_icon.visible = spinning or _gag != 0
		if spinning:
			_gag_icon.texture = _gag_texture(_spinning_gag())
		else:
			_gag_icon.texture = _gag_texture(_gag)
	var lap_index := mini(_laps, lap_total - 1)
	if lap_index >= 0 and lap_index < _lap_mins.size():
		var elapsed := maxf(_clock - _split, 0.0)
		var minutes := int(elapsed / 60.0)
		var seconds := int(elapsed) % 60
		var fraction := int((elapsed - floor(elapsed)) * 100.0)
		_lap_mins[lap_index].text = "%d'" % minutes
		_lap_secs[lap_index].text = "%02d''" % seconds
		_lap_fracs[lap_index].text = "%02d" % fraction
		_lap_mins[lap_index].visible = true
		_lap_secs[lap_index].visible = true
		_lap_fracs[lap_index].visible = true
	var view := get_viewport().get_visible_rect().size
	if view.y > 2.0 and not _points.is_empty():
		var world := 0.00025 * _map_factor() * 0.25
		var spot := _points[_index]
		_GUI.place(_map_spot, view, 1.1 + spot.x * world, 0.75 - spot.z * world, 0.0469, 0.0469)
		_place_blips(view, world)
		_place_heads(view)


## RaceHeadFrame. Everyone's head goes along the bar on a card in their kart's color.
## Your own is a little bigger and in front.
func _place_heads(view: Vector2) -> void:
	var whole := float(maxi(_points.size() * lap_total, 1))
	var mine := clampf(_progress / whole, 0.0, 1.0)
	var me := ToonNet.peer_id()
	var here: Array[int] = [me]
	var near := _PHOTO[clampi(_RULES.genre(track_id), 0, 2)] / 1.6
	var listed: Variant = _RACES.mine().get("racers", [])
	for item: Variant in listed if listed is Array else []:
		if not (item is Dictionary):
			continue
		var racer: Dictionary = item
		var peer := int(racer.get("peer", 0))
		if peer == me or peer == 0:
			continue
		here.append(peer)
		var along := clampf((float(racer.get("along", 0.0)) - float(_points.size())) / whole, 0.0, 1.0)
		if bool(racer.get("done", false)):
			along = 1.0
		elif 1.0 - mine < near.x and 1.0 - along < near.y:
			_photo = true
		_place_head(view, peer, along, 0.15, racer.get("style", {}), racer.get("dna", []))
	var style := ToonRoster.selected_style()
	_place_head(view, me, mine, 0.1875, style.to_dict() if style != null else {}, _GARAGE.dna())
	for peer: int in _heads.keys():
		if not here.has(peer):
			_heads[peer].queue_free()
			_heads.erase(peer)


func _place_head(view: Vector2, peer: int, along: float, size: float, style: Dictionary, dna: Array) -> void:
	var card := _heads.get(peer) as Control
	if card == null:
		card = _card(_PANEL, "Head%d" % absi(peer))
		card.modulate = Color.WHITE
		card.self_modulate = _color_in(dna, 1)
		card.z_index = 1 if peer != ToonNet.peer_id() else 2
		var face := TextureRect.new()
		face.name = "Face"
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.anchor_left = 0.0
		face.anchor_right = 1.0
		face.anchor_top = -0.2
		face.anchor_bottom = 1.16
		card.add_child(face)
		_heads[peer] = card
	var picture := card.get_node("Face") as TextureRect
	if picture.texture == null:
		# The friends list keeps its own pictures by number, so these stay clear of them.
		picture.texture = _faces.face(1000000000 + absi(peer) % 1000000000, style, {})
	_GUI.place(card, view, lerpf(-0.8, 0.8, along), 0.93, size, size * 0.5)


func _send_pose(delta: float) -> void:
	if _RACES.mine().is_empty() or _kart == null:
		return
	_pose_left -= delta
	if _pose_left > 0.0:
		return
	_pose_left = 0.1
	# One lap is added, so that nobody is ever below zero on the grid.
	var along := _progress + float(_points.size())
	var spot := _kart.global_position
	ToonNet.race_act("pose", {
		"x": spot.x,
		"y": spot.y,
		"z": spot.z,
		"yaw": _yaw,
		"speed": _speed,
		"lap": _laps,
		"along": along,
	})


func _sync_race() -> void:
	var race := _RACES.mine()
	if race.is_empty() or _next_leg(race):
		return
	_apply_events(race)
	_apply_loot(race)
	_apply_boxes(race)
	_sync_results(race)


func _apply_events(race: Dictionary) -> void:
	var listed: Variant = race.get("events", [])
	if not (listed is Array):
		return
	for item in listed as Array:
		if not (item is Dictionary):
			continue
		var event: Dictionary = item
		var seq := int(event.get("seq", 0))
		if seq <= _event_seq:
			continue
		_event_seq = seq
		var gag := int(event.get("gag", 0))
		var the_owner := int(event.get("owner", 0))
		var target := int(event.get("target", 0))
		var at := Vector3(float(event.get("x", 0.0)), float(event.get("y", 0.0)), float(event.get("z", 0.0)))
		if gag == _RULES.BANANA:
			_drop_peel(at, true, the_owner, seq)
		elif gag == _RULES.SLIP:
			_clear_peel(target)
			var slid := _remotes.get(the_owner) as Node3D
			if slid != null:
				slid.set_meta("spin", _SPIN_TIME)
		elif gag == _RULES.PIE:
			_shoot_pie(the_owner, target)
		elif gag == _RULES.ANVIL and target == ToonNet.peer_id():
			_drop_anvil()
		elif gag == _RULES.ANVIL:
			_anvil_remote(target)


func _clear_peel(seq: int) -> void:
	for child in get_children():
		if child is Area3D and int(child.get_meta("seq", 0)) == seq and seq > 0:
			child.queue_free()


func _apply_loot(race: Dictionary) -> void:
	var listed: Variant = race.get("loot", [])
	if not (listed is Array):
		return
	var mine := ToonNet.peer_id()
	for item in listed as Array:
		if not (item is Dictionary):
			continue
		var card: Dictionary = item
		if int(card.get("peer", 0)) != mine:
			continue
		var seq := int(card.get("seq", 0))
		if seq <= _loot_seq:
			continue
		_loot_seq = seq
		_roll_gag(int(card.get("gag", _RULES.BANANA)))


func _apply_boxes(race: Dictionary) -> void:
	var listed: Variant = race.get("down", [])
	if not (listed is Array):
		return
	var down: Array = listed
	var now := Time.get_ticks_msec()
	for child in get_children():
		if not (child is Area3D) or not child.has_meta("slot"):
			continue
		var pad := child as Area3D
		var slot := int(pad.get_meta("slot"))
		var pending := int(pad.get_meta("pending", 0))
		var taken := false
		for held in down:
			if int(held) == slot:
				taken = true
		var hidden := taken or (pending > 0 and now - pending < 1000)
		if not hidden:
			pad.set_meta("pending", 0)
		pad.visible = not hidden
		pad.set_deferred("monitoring", not hidden)


func _sync_remotes(delta: float) -> void:
	var race := _RACES.mine()
	var listed: Variant = race.get("racers", [])
	var want: Dictionary = {}
	if listed is Array:
		var racers: Array = listed
		for index in racers.size():
			if not (racers[index] is Dictionary):
				continue
			var racer: Dictionary = racers[index]
			var peer := int(racer.get("peer", 0))
			if peer == 0 or peer == ToonNet.peer_id():
				continue
			want[peer] = true
			var the_show := _remotes.get(peer) as Node3D
			if the_show == null:
				the_show = _make_remote(racer, index)
				_remotes[peer] = the_show
			_follow_remote(the_show, racer, index, delta)
	var gone: Array = []
	for key in _remotes.keys():
		if not want.has(key):
			gone.append(key)
	for key in gone:
		var old := _remotes[key] as Node3D
		if old != null and is_instance_valid(old):
			var blip := old.get_meta("blip") as TextureRect
			if blip != null:
				blip.queue_free()
			old.queue_free()
		_remotes.erase(key)


func _make_remote(racer: Dictionary, slot: int) -> Node3D:
	var root := Node3D.new()
	root.name = "RemoteKart"
	add_child(root)
	var dna: Array = []
	var row: Variant = racer.get("dna", [])
	if row is Array:
		dna = row
	var model := _MODEL.build(dna)
	model.rotate_y(PI)
	root.add_child(model)
	root.scale = Vector3(2.0, 2.0, 2.0)
	var dressed: Variant = racer.get("style", {})
	if dressed is Dictionary and not (dressed as Dictionary).is_empty():
		var seat := Node3D.new()
		seat.name = "ToonSeat"
		seat.position = Vector3(0.0, 0.1555, -0.1238)
		seat.scale = Vector3(0.5, 0.5, 0.5)
		root.add_child(seat)
		var actor := ToonActor.new()
		actor.name = "Driver"
		actor.footsteps = false
		seat.add_child(actor)
		actor.show_style(ToonStyle.from_dict(dressed))
		var body_scale := actor.transform.basis.get_scale().x
		var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
		actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)
		_tuck_driver(actor)
		actor.pose_synced_loop("sit")
	var moving := _MOTION.new()
	moving.name = "Motion"
	root.add_child(moving)
	moving.setup(root, int(dna[0]) if not dna.is_empty() else 0, false)
	var label := Label3D.new()
	label.text = String(racer.get("name", "Toon"))
	label.font = _GUI.sign_font()
	label.font_size = 42
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = _BLOTS[slot % _BLOTS.size()]
	label.outline_modulate = Color.WHITE
	label.position = Vector3(0.0, 2.4, 0.0)
	root.add_child(label)
	if _hud_root != null:
		var blip := TextureRect.new()
		blip.texture = _MAP_SPOT
		blip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		blip.stretch_mode = TextureRect.STRETCH_SCALE
		blip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blip.modulate = _color_in(dna, 1)
		_hud_root.add_child(blip)
		root.set_meta("blip", blip)
	root.set_meta("flat", -1.0)
	var park := _grid_start(slot)
	if park != Vector3.INF:
		root.global_position = park
	return root


func _follow_remote(the_show: Node3D, racer: Dictionary, slot: int, delta: float) -> void:
	var driver := the_show.get_node_or_null("ToonSeat/Driver") as ToonActor
	if driver != null:
		driver.pose_synced_loop("sit")
	_tick_remote_flat(the_show, delta)
	var speed := float(racer.get("speed", 0.0))
	the_show.set_meta("speed", speed)
	if bool(racer.get("done", false)):
		# A kart that has finished rolls on for six seconds, then it is gone.
		var home := float(the_show.get_meta("home", 0.0)) + delta
		the_show.set_meta("home", home)
		the_show.visible = home < 6.0
	var motion := the_show.get_node("Motion") as _MOTION
	var was := the_show.rotation.y
	var sliding := float(the_show.get_meta("spin", 0.0))
	if sliding > 0.0:
		sliding = maxf(sliding - delta, 0.0)
		the_show.set_meta("spin", sliding)
		motion.spun = _spun(sliding)
	var spot := Vector3(float(racer.get("x", 0.0)), float(racer.get("y", 0.0)), float(racer.get("z", 0.0)))
	var parked := spot.length_squared() < 4.0 and float(racer.get("along", 0.0)) <= 0.0
	if parked:
		if not bool(the_show.get_meta("parked", false)):
			var grid := _grid_start(slot)
			if grid != Vector3.INF:
				the_show.global_position = grid
			# On the grid everyone faces up the road.
			the_show.rotation.y = deg_to_rad(_yaw)
			the_show.set_meta("parked", true)
		motion.tick_other(delta, 0.0, 0.0, Vector3.UP, 0.0)
		return
	if not bool(the_show.get_meta("got", false)):
		the_show.global_position = spot
		the_show.rotation.y = deg_to_rad(float(racer.get("yaw", 0.0)))
		if not parked:
			the_show.set_meta("got", true)
		return
	var weight := 1.0 - exp(-12.0 * delta)
	the_show.global_position = the_show.global_position.lerp(spot, weight)
	the_show.rotation.y = lerp_angle(the_show.rotation.y, deg_to_rad(float(racer.get("yaw", 0.0))), weight)
	var from := the_show.global_position + Vector3.UP * 3.0
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 120.0, _ROAD_LAYER))
	var up := Vector3.UP
	var gap := 0.0
	if not hit.is_empty():
		up = hit["normal"] if (hit["normal"] as Vector3).y >= 0.0 else -(hit["normal"] as Vector3)
		gap = maxf(the_show.global_position.y - (hit["position"] as Vector3).y, 0.0)
	motion.tick_other(delta, speed, rad_to_deg(angle_difference(was, the_show.rotation.y)) / maxf(delta, 0.001), up, gap)


func _anvil_remote(peer: int) -> void:
	var the_show := _remotes.get(peer) as Node3D
	if the_show == null or float(the_show.get_meta("flat", -1.0)) >= 0.0:
		return
	var weight := _prop("anvil", 1.0)
	if weight == null:
		return
	weight.position = Vector3(0.0, 50.0, 0.0)
	weight.scale = Vector3(7.0, 9.0, 7.0)
	the_show.add_child(weight)
	the_show.set_meta("anvil", weight)
	the_show.set_meta("flat", 0.0)


func _tick_remote_flat(the_show: Node3D, delta: float) -> void:
	var flat := float(the_show.get_meta("flat", -1.0))
	if flat < 0.0:
		return
	flat += delta
	the_show.set_meta("flat", flat)
	var weight: Node3D = the_show.get_meta("anvil") as Node3D if the_show.has_meta("anvil") else null
	if weight != null and is_instance_valid(weight):
		weight.position.y = lerpf(50.0, 0.6, clampf(flat / 1.0, 0.0, 1.0))
		if flat >= 1.0:
			weight.scale.y = lerpf(9.0, 4.0, clampf((flat - 1.0) / 0.2, 0.0, 1.0))
		if flat >= 1.2:
			weight.queue_free()
			the_show.remove_meta("anvil")
	(the_show.get_node("Motion") as _MOTION).squash = _pressed(flat)
	if flat >= 2.0:
		the_show.set_meta("flat", -1.0)


func _place_blips(view: Vector2, world: float) -> void:
	for key in _remotes.keys():
		var the_show := _remotes[key] as Node3D
		if the_show == null:
			continue
		var blip := the_show.get_meta("blip") as TextureRect
		if blip == null:
			continue
		var spot := the_show.global_position
		_GUI.place(blip, view, 1.1 + spot.x * world, 0.75 - spot.z * world, 0.0469, 0.0469)


func _seat_index() -> int:
	var listed: Variant = _RACES.mine().get("racers", [])
	if not (listed is Array):
		return 0
	var peer := ToonNet.peer_id()
	var racers: Array = listed
	for index in racers.size():
		if racers[index] is Dictionary and int((racers[index] as Dictionary).get("peer", 0)) == peer:
			return index
	return 0


func _standing() -> int:
	var listed: Variant = _RACES.mine().get("racers", [])
	if not (listed is Array):
		return 1
	var mine := _progress + float(_points.size())
	if _finished:
		var official := _RACES.my_place()
		if official > 0:
			return official
		mine = 1.0e12
	var place := 1
	var peer := ToonNet.peer_id()
	for item in listed as Array:
		if not (item is Dictionary):
			continue
		var racer: Dictionary = item
		if int(racer.get("peer", 0)) == peer:
			continue
		var along := float(racer.get("along", 0.0))
		if bool(racer.get("done", false)):
			along = 1.0e12
		if along > mine:
			place += 1
	return place


func _place_suffix(place: int) -> String:
	var teen := place % 100
	if teen >= 11 and teen <= 13:
		return "th"
	match place % 10:
		1:
			return "st"
		2:
			return "nd"
		3:
			return "rd"
		_:
			return "th"


func _play_music() -> void:
	var path := "res://assets/racing/audio/" + _RULES.music_file(track_id)
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	_ensure_race_bus()
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.bus = _RACE_BUS
	_music.volume_db = linear_to_db(0.7)
	add_child(_music)
	_music.play()
	_set_music_tempo(1.0)


func _ensure_race_bus() -> void:
	var index := AudioServer.get_bus_index(_RACE_BUS)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, _RACE_BUS)
		# The Options page turns the music down on this bus.
		AudioServer.set_bus_send(index, "Music")
	if AudioServer.get_bus_effect_count(index) == 0:
		var shift := AudioEffectPitchShift.new()
		shift.pitch_scale = 1.0
		AudioServer.add_bus_effect(index, shift)
	_music_shift = AudioServer.get_bus_effect(index, 0) as AudioEffectPitchShift


## The lap tempo is the original 1 + laps * 0.5. Playing the stream faster
## also raises its pitch, so the bus shifts that pitch back down.
func _set_music_tempo(tempo: float) -> void:
	if _music == null:
		return
	var rate := maxf(tempo, 0.01)
	_music.pitch_scale = rate
	if _music_shift == null:
		return
	var index := AudioServer.get_bus_index(_RACE_BUS)
	if index < 0:
		return
	var faster := rate > 1.01
	AudioServer.set_bus_effect_enabled(index, 0, faster)
	_music_shift.pitch_scale = 1.0 / rate


func _leave_early() -> void:
	if _finished:
		return
	_finished = true
	_started = false
	_hud_note.text = "Leaving the race."
	_leave()


## Any other way off the track, such as a teleport, still has to free the
## racers who are waiting on this one.
func _exit_tree() -> void:
	if not _moving_on and not _gone:
		ToonNet.race_act("exit", {})


func _leave() -> void:
	_gone = true
	ToonNet.race_act("exit", {})
	var pads = load("res://scenes/racing/speedway_racing.gd")
	pads.park_return(return_point, return_heading)
	ToonLoading.change_to(_SPEEDWAY)
