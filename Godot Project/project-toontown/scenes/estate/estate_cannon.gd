extends Node3D

## DistributedCannon and DistributedTarget. The 48 hour catalog rental generates
## them. Six cannons sit on CannonGlobals.cannonDrops.
## Walking into the 1.5 sphere loads you. Arrows aim, Control fires, and twenty
## seconds without a shot puts you back beside the barrel. Flight is Trajectory
## at 80 with gravity 32. The target model sits at panda (0, 0, 40), scale 3,
## with the original sphere of radius 3.5. A hit scores PinballTarget, 350, and
## adds 1 to the multiplier. Each cannon keeps a bumper cloud at panda
## (0, -20, 40), scale 4. Delete or Insert, once above height 15, moves that
## cloud to the toon and ignores it for a quarter second. A hit scores 100 and
## bounces at 0.4. Three rings of bumper clouds sit on cloudOrigin at height 30:
## twelve at radius 40 scoring 150, twelve at 60 scoring 200, and twelve at 20
## scoring 250. startCloudPlatforms returns before the drift track, so the rings
## stay put. The sky plane, 300 above that origin, scores 150. A house wall and a
## fence bounce at 0.2, a roof at 0.3 and a garden statue at 0.4. The ground ends
## the flight. Hitting the target in shot after shot heals more each time.
## The Toons who live here use the cannons too, which estate_family.gd runs.

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _RIDER := preload("res://scenes/estate/cannon_rider.gd")
const _BOARD := preload("res://scenes/estate/cannon_board.gd")
const _SPEED := 80.0
const _GRAVITY := 32.0
const _TIMEOUT := 20.0
const _YAW_MIN := -55.0
const _YAW_MAX := 50.0
const _PITCH_MIN := 15.0
const _PITCH_MAX := 85.0
const _TURN := 15.0
const _TARGET_RADIUS := 3.5 * 3.0
## How springy each thing is, and what it is worth.
const _WALL := [0.2, 50, 3.0]
const _FENCE := [0.2, 25, 3.0]
const _ROOF := [0.3, 100, 3.0]
const _STATUE_BOUNCE := 0.4
## The estate's water, and how long a Toon stays head down in the dirt.
const _WATER := -0.83
const _STUCK := 1.0
## Each hit on the target in a row heals this much more than the last.
const _HEAL := 3
const _HEAL_MOST := 30
const _TARGET_BOUNCE := 0.1
const _BUMPER_BOUNCE := 0.4
const _BUMPER_SCORE := 100
const _LOW_SCORE := 150
const _MED_SCORE := 200
const _HIGH_SCORE := 250
## loadSkyCollision. The plane sits 300 above cloudOrigin, which is at height 30.
const _SKY := 330.0
## bumper_cloud collision box, in the exported model's local space.
const _BOX_LO := Vector3(-0.846157, -0.0071607, -0.848489)
const _BOX_HI := Vector3(0.85082, 1.68982, 0.848489)
const _DROPS: Array[Vector4] = [
	Vector4(-110.0, -66.0, 0.025, -64.0),
	Vector4(65.68, -71.1, 0.025, 24.0),
	Vector4(-53.7788, -104.5, 0.72, -24.0),
	Vector4(39.58, 1.53, 8.2, 101.2),
	Vector4(61.3, 62.78, 0.031, 171.2),
	Vector4(-43.8, 75.2, 0.025, -158.15),
]

var _rigs: Array[Node3D] = []
var _barrels: Array[Node3D] = []
var _heads: Array[float] = []
var _bumpers: Array[Node3D] = []
var _rings: Array[Node3D] = []
var _ring_score: Array[int] = []
var _ring_in: Array[bool] = []
var _target: Node3D
var _target_home := Vector3.ZERO
var _occupied := -1
var _aim_yaw := 0.0
var _pitch := 15.0
var _wait := 0.0
var _flying := false
var _in_target := false
var _vel := Vector3.ZERO
var _body: CharacterBody3D
var _layer := 1
var _armed := true
var _score := 0
var _first := Vector3.ZERO
var _air := 0.0
var _bounced := false
var _spin := 0.0
var _heading := 0.0
var _lying := 0.0
var _crashed := -1.0
var _rider: _RIDER
var _board: _BOARD
var _hit_target := false
var _streak := 0
var _whizz: AudioStreamPlayer
var _puffs: Array[Dictionary] = []
var _statues: Array[Array] = []
## The frame each cannon was last held by a Toon who lives here.
var _lent: Array[int] = [-9, -9, -9, -9, -9, -9]
var _mult := 1
## Kept until the game closes. The high score is everybody's.
static var _best := 0
static var _high := 0
static var _holder := ""
var _fire_down := false
var _adjust: AudioStreamPlayer
var _bounce := 0.0
var _bounce_from := Vector3.ZERO
var _bumper_used := false
var _bumper_wait := 0.0
var _in_bumper := false
var _in_sky := false


## Any Toon on the estate can rent them for everybody, guests included.
static func _rented() -> bool:
	if _VISIT.visiting():
		return bool(_VISIT.card().get("cannons", false))
	for seat in _VISIT.SEATS:
		if _CLOSET.cannons_of(_VISIT.av_in(seat)):
			return true
	return false


static func rented() -> bool:
	return _rented()


static func place(host: Node) -> void:
	var existing := host.get_node_or_null("EstateCannons")
	if not _rented():
		if existing != null:
			existing.queue_free()
		return
	if existing != null:
		return
	var yard: Node = load("res://scenes/estate/estate_cannon.gd").new()
	yard.name = "EstateCannons"
	host.add_child(yard)


# ---- For the Toons who live here ----

func rig_at(index: int) -> Node3D:
	return _rigs[index]


func barrel_at(index: int) -> Node3D:
	return _barrels[index]


## True while the player is in that cannon.
func taken(index: int) -> bool:
	return _occupied == index


## Turns a cannon for one of them, and keeps the player out of it.
func lend(index: int, yaw: float, pitch: float) -> void:
	if taken(index):
		return
	_lent[index] = Engine.get_process_frames()
	_turn_to(index, yaw, pitch)


func bang(index: int) -> void:
	_smoke(index)
	_sound_at("MG_cannon_fire_alt", mouth_at(index))


func thud(at: Vector3) -> void:
	_dust(at)
	_sound_at("MG_cannon_hit_dirt", at)


func mouth_at(index: int) -> Vector3:
	return _RIDER.mouth(_barrels[index])


## How fast a shot leaves a cannon turned this way.
static func shot(index: int, yaw: float, pitch: float) -> Vector3:
	var heading := deg_to_rad(_DROPS[index].w + yaw)
	var angle := deg_to_rad(pitch)
	return Vector3(-sin(heading) * cos(angle), sin(angle), -cos(heading) * cos(angle)) * _SPEED


static func drop(index: int) -> Vector4:
	return _DROPS[index]


static func count() -> int:
	return _DROPS.size()


## True when that spot is in a cloud or the target.
func in_the_way(at: Vector3) -> bool:
	if at.distance_to(_target_home) < _TARGET_RADIUS + 2.0:
		return true
	for cloud: Node3D in _rings + _bumpers:
		if at.distance_to(cloud.global_position + Vector3.UP * 3.4) < 7.5:
			return true
	return false


# ---- The high score ----

static func high_score() -> Array:
	return [_high, _holder]


static func note_high(score: int, holder: String) -> void:
	if score > _high:
		_high = score
		_holder = holder.left(40)


func holds_camera() -> bool:
	return _occupied >= 0


func aim(camera: Camera3D) -> void:
	if camera == null or _occupied < 0:
		return
	if (_flying or _crashed >= 0.0) and _body != null:
		var back := _first
		back.y = 0.0
		if back.length() < 0.2:
			back = Vector3(0.0, 0.0, 1.0)
		back = back.normalized()
		camera.global_position = _body.global_position - back * 30.0 + Vector3(0.0, 10.0, 0.0)
		camera.look_at(_body.global_position, Vector3.UP)
		return
	var barrel := _barrels[_occupied]
	if barrel == null:
		return
	camera.global_position = barrel.global_transform * Vector3(0.5, -2.0, 2.5)
	camera.look_at(barrel.global_transform * Vector3(0.0, 6.0, 0.0), Vector3.UP)


func _ready() -> void:
	for index in _DROPS.size():
		var the_drop := _DROPS[index]
		var rig := Node3D.new()
		rig.name = "Cannon%d" % index
		add_child(rig)
		rig.position = _ground(_panda(the_drop.x, the_drop.y, 30.0))
		rig.rotation.y = deg_to_rad(the_drop.w)
		var model := _prop("res://assets/minigames/toon_cannon.glb")
		var barrel: Node3D = rig
		if model != null:
			rig.add_child(model)
			var found := model.find_child("cannon", true, false) as Node3D
			if found != null:
				barrel = found
		_rigs.append(rig)
		_barrels.append(barrel)
		_heads.append(the_drop.w)
		_bumpers.append(_bumper(rig))
	_target = _prop("res://assets/estate/cannon/target.glb")
	if _target == null:
		var stand_in := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = _TARGET_RADIUS
		ball.height = _TARGET_RADIUS * 2.0
		stand_in.mesh = ball
		_target = stand_in
	else:
		_target.scale = Vector3.ONE * 3.0
	_target.name = "Target"
	_target_home = _panda(0.0, 0.0, 40.0)
	_target.position = _target_home
	add_child(_target)
	_place_rings()
	_board = _BOARD.new()
	add_child(_board)
	_board.fired.connect(_launch)


func _process(delta: float) -> void:
	if not _rented():
		_end_rental()
		return
	_spring_target(delta)
	_tick_puffs(delta)
	if _occupied < 0:
		_watch_entry()
		return
	if _crashed >= 0.0:
		_lie_there(delta)
		return
	if _flying:
		_fly(delta)
		return
	_aim_barrel(delta)
	_wait += delta
	if _wait >= _TIMEOUT and not _flying:
		_exit_cannon()


func _watch_entry() -> void:
	var body := _player()
	if body == null:
		return
	var held := false
	var host := _keeper()
	if host != null and host.has_method("is_held"):
		held = bool(host.call("is_held"))
	if held:
		_armed = body.global_position.distance_to(_nearest(body.global_position)) > 3.0
		return
	var nearest := -1
	var reach := 1.5
	for index in _rigs.size():
		var gap := body.global_position.distance_to(_rigs[index].global_position)
		if gap < reach and Engine.get_process_frames() - _lent[index] > 2:
			reach = gap
			nearest = index
	if nearest < 0:
		_armed = true
		return
	if not _armed:
		return
	_enter(nearest, body)


func _enter(index: int, body: CharacterBody3D) -> void:
	var host := _keeper()
	if host != null and host.has_method("hold_for_race"):
		host.call("hold_for_race", true)
	_occupied = index
	_body = body
	_layer = body.collision_layer
	body.collision_layer = 0
	body.velocity = Vector3.ZERO
	_aim_yaw = 0.0
	_pitch = _PITCH_MIN
	_wait = 0.0
	_flying = false
	_in_target = false
	_fire_down = false
	_crashed = -1.0
	_score = 0
	_mult = 1
	var toon := _actor() as ToonActor
	var style := ToonRoster.selected_style()
	_rider = _RIDER.new(toon, style.avatar_height() if style != null else 3.5) if toon != null else null
	_pose()
	_board.open()
	_show_score()


func _aim_barrel(delta: float) -> void:
	var yaw_dir := 0.0
	if Input.is_physical_key_pressed(KEY_LEFT):
		yaw_dir += 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT):
		yaw_dir -= 1.0
	var pitch_dir := 0.0
	if Input.is_physical_key_pressed(KEY_UP):
		pitch_dir += 1.0
	if Input.is_physical_key_pressed(KEY_DOWN):
		pitch_dir -= 1.0
	var pushed := _board.held()
	yaw_dir = clampf(yaw_dir - pushed.x, -1.0, 1.0)
	pitch_dir = clampf(pitch_dir + pushed.y, -1.0, 1.0)
	var before := Vector2(_aim_yaw, _pitch)
	_aim_yaw = clampf(_aim_yaw + yaw_dir * _TURN * delta, _YAW_MIN, _YAW_MAX)
	_pitch = clampf(_pitch + pitch_dir * _TURN * delta, _PITCH_MIN, _PITCH_MAX)
	_pose()
	var toon := _actor() as ToonActor
	if toon != null:
		toon.set_locomotion(0.0, false, false, delta)
	var moving := not is_equal_approx(before.x, _aim_yaw) or not is_equal_approx(before.y, _pitch)
	_loop_adjust(moving)
	var fire := Keybinds.held("jump") or Input.is_physical_key_pressed(KEY_SPACE)
	if fire and not _fire_down:
		_fire_down = true
		_launch()
		return
	_fire_down = fire


func _turn_to(index: int, yaw: float, pitch: float) -> void:
	var rig := _rigs[index]
	rig.rotation.y = deg_to_rad(_heads[index] + yaw)
	var barrel := _barrels[index]
	if barrel != rig:
		barrel.rotation_degrees = Vector3(pitch, 0.0, 0.0)
	# The barrel covers less of the ground the more it points up.
	var shadow := rig.find_child("square_drop_shadow", true, false) as Node3D
	if shadow != null:
		shadow.scale = Vector3(1.0, 1.0 - 0.5 * pitch / 90.0, 1.0)


func _pose() -> void:
	if _occupied < 0:
		return
	_turn_to(_occupied, _aim_yaw, _pitch)
	_heading = _heads[_occupied] + _aim_yaw
	if _body != null:
		_body.global_position = mouth_at(_occupied)
		_body.velocity = Vector3.ZERO
	if _rider != null:
		_rider.in_barrel(_barrels[_occupied])


func _launch() -> void:
	if _occupied < 0 or _flying or _crashed >= 0.0:
		return
	_loop_adjust(false)
	_board.aiming(false)
	_flying = true
	(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "cannon")
	_in_target = false
	_in_bumper = false
	_in_sky = false
	_bumper_used = false
	_bumper_wait = 0.0
	_bounced = false
	_hit_target = false
	_air = 0.0
	_first = shot(_occupied, _aim_yaw, _pitch)
	_vel = _first
	_find_statues()
	bang(_occupied)


func _fly(delta: float) -> void:
	if _body == null:
		_exit_cannon()
		return
	_air += delta
	var start := _body.global_position
	_vel.y -= _GRAVITY * delta
	var step := _vel * delta
	if _hit_along(start, step):
		return
	_body.global_position = start + step
	_body.velocity = Vector3.ZERO
	_bumper_wait = maxf(_bumper_wait - delta, 0.0)
	_move_bumper()
	_touch_target()
	_touch_bumper()
	_touch_rings()
	_touch_statues()
	_touch_sky()
	if _body.global_position.y < -20.0 or _body.global_position.y > 1000.0:
		_exit_cannon()
		return
	if _vel.y < -30.0 and _whizz == null and not _bounced:
		_whizz = _sfx("res://assets/audio/sfx/MG_cannon_whizz.ogg")
	_show_flight(delta)


func _show_flight(delta: float) -> void:
	var at := _body.global_position
	if _rider != null:
		if _bounced:
			_heading += _spin * 360.0 * delta
			_rider.tumble(at, _heading, _lying)
		else:
			_lying = rad_to_deg(atan2(_vel.y, Vector2(_vel.x, _vel.z).length())) - 90.0
			_rider.fly(at, _heading, _lying + 90.0, _air, _ground(at).y)
	var host := _keeper()
	if host != null and host.has_method("party_pose"):
		host.call("party_pose", _heading, 0.0, false, "swim")


## True when the flight has changed: a bounce, or the end of it.
func _hit_along(start: Vector3, step: Vector3) -> bool:
	var space := get_world_3d()
	if space == null or step.length() < 0.001:
		return false
	var end := start + step
	if _body != null and end.y <= _WATER and start.y > _WATER and _ground(end).y < _WATER - 0.5:
		_hit_water(start.lerp(end, (start.y - _WATER) / maxf(start.y - end.y, 0.001)))
		return true
	var skip: Array[RID] = []
	if _body != null:
		skip.append(_body.get_rid())
	for _try in 6:
		var query := PhysicsRayQueryParameters3D.create(start, end)
		query.exclude = skip
		var hit := space.direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return false
		var normal: Vector3 = hit["normal"]
		var spot: Vector3 = hit["position"]
		var solid := hit["collider"] as Node
		var from := _hit_kind(solid)
		if from == "house" or from == "fence":
			_body.global_position = spot + normal * 0.3
			var worth: Array = _FENCE if from == "fence" else (_ROOF if normal.y > 0.3 else _WALL)
			_bounce_off(normal, float(worth[0]), int(worth[1]), float(worth[2]))
			return true
		# Trees and benches are flown through, unless they are landed on.
		if normal.y > (0.3 if from == "land" else 0.55) and _vel.y <= 0.0 and (from == "land" or spot.y < _ground(spot).y + 4.0):
			_land(spot)
			return true
		skip.append(hit["rid"])
	return false


## What a solid thing on the estate counts as.
func _hit_kind(solid: Node) -> String:
	if solid == null:
		return "prop"
	if String(solid.name).begins_with("HouseSolid"):
		return "house"
	var geometry := get_parent().get_node_or_null("Geometry")
	if geometry == null or not geometry.is_ancestor_of(solid):
		return "prop"
	var mesh := solid.get_parent() as MeshInstance3D
	if mesh != null and geometry.has_method("_estate_fence") and bool(geometry.call("_estate_fence", mesh)):
		return "fence"
	return "land"


func _land(at: Vector3) -> void:
	_quiet_whizz()
	thud(at)
	if not _hit_target:
		_streak = 0
	if _over_fence(at):
		# There is no gate in the fence. Coming down past it would strand
		# the toon, so they start again beside their cannon.
		_exit_cannon()
		return
	_body.global_position = at + Vector3(0.0, 0.2, 0.0)
	_flying = false
	_crashed = 0.0
	_heading = _heads[_occupied] + _aim_yaw


func _lie_there(delta: float) -> void:
	_crashed += delta
	if _rider != null and _body != null:
		_rider.crash(_body.global_position, _heading, _crashed)
	if _crashed >= _STUCK:
		_stand_up()


## Up again, looking back at the cannon.
func _stand_up() -> void:
	var away := _rigs[_occupied].global_position - _body.global_position
	_heading = rad_to_deg(atan2(-away.x, -away.z))
	_release()


func _hit_water(at: Vector3) -> void:
	_quiet_whizz()
	if not _hit_target:
		_streak = 0
	_body.global_position = at
	_sfx("res://assets/audio/sfx/MG_cannon_splash.ogg")
	var play := get_parent().find_child("LiquidPlay", true, false)
	if play != null and play.has_method("splash"):
		play.call("splash", at, [Color(0.8, 0.95, 1.0), Color(0.6, 0.85, 1.0)] as Array[Color], 1.0)
	_release()


## A line from the middle of the yard crosses the fence only on its way out.
func _over_fence(at: Vector3) -> bool:
	var geometry := get_parent().get_node_or_null("Geometry")
	if geometry == null or not geometry.has_method("_estate_fence"):
		return false
	var middle := Vector2(0.0, 30.0)
	var spot := Vector2(at.x, at.z)
	for node in geometry.find_children("fence*", "MeshInstance3D", true, false):
		var fence := node as MeshInstance3D
		if fence.mesh == null or not bool(geometry.call("_estate_fence", fence)):
			continue
		var faces := fence.mesh.get_faces()
		for index in range(0, faces.size() - 2, 3):
			for edge in 3:
				var a := fence.global_transform * faces[index + edge]
				var b := fence.global_transform * faces[index + (edge + 1) % 3]
				if Geometry2D.segment_intersects_segment(middle, spot, Vector2(a.x, a.z), Vector2(b.x, b.z)) != null:
					return true
	return false


func _touch_target() -> void:
	if _body == null or _target == null:
		return
	var gap := _body.global_position - _target.global_position
	if gap.length() > _TARGET_RADIUS or gap.length() < 0.001:
		_in_target = false
		return
	if _in_target or _vel.dot(gap) > 0.0:
		return
	_in_target = true
	var incoming := _vel.normalized() if _vel.length() > 0.001 else gap.normalized()
	_bounce_off(gap.normalized(), _TARGET_BOUNCE, 350, 2.0)
	_kick_target(incoming)
	if not _hit_target:
		_hit_target = true
		_streak += 1
		var host := _keeper()
		if host != null and host.has_method("heal"):
			host.call("heal", mini(_HEAL * _streak, _HEAL_MOST))


## __hitBumper. The speed that counts is what the shot would have had by now if it
## had never hit anything.
func _bounce_off(normal: Vector3, kr: float, points: int, turns := 5.0) -> void:
	var fall := _first + Vector3.DOWN * _GRAVITY * _air
	var speed := fall.length()
	if speed < 0.001:
		return
	_vel = (normal * 2.0 + fall / speed) * (kr * speed)
	_bounced = true
	_spin = turns
	_quiet_whizz()
	_sfx("res://assets/audio/battle/AA_drop_sandbag.ogg")
	_score += points
	_mult += 1
	var total := _score * _mult
	_best = maxi(_best, total)
	if total > int(_shown_high()[0]):
		var style := ToonRoster.selected_style()
		var me := style.display_name() if style != null else "Toon"
		note_high(total, me)
		if _VISIT.visiting():
			ToonNet.home_act(_VISIT.owner_peer(), "pinball", {"score": total, "name": me})
	_show_score()


## A guest sees the owner's high score.
func _shown_high() -> Array:
	var kept: Variant = _VISIT.card().get("pinball", []) if _VISIT.visiting() else []
	if kept is Array and (kept as Array).size() == 2 and int(kept[0]) > _high:
		return [int(kept[0]), String(kept[1])]
	return high_score()


## The target jumps back 1.5, swings 1 past its place and comes to rest.
func _kick_target(dir: Vector3) -> void:
	_bounce = 0.55
	_bounce_from = dir


func _spring_target(delta: float) -> void:
	if _target == null or _bounce <= 0.0:
		return
	_bounce = maxf(_bounce - delta, 0.0)
	var spent := 0.55 - _bounce
	var far := 0.0
	if spent < 0.1:
		far = lerpf(0.0, 1.5, spent / 0.1)
	elif spent < 0.35:
		far = lerpf(1.5, -1.0, (spent - 0.1) / 0.25)
	else:
		far = lerpf(-1.0, 0.0, (spent - 0.35) / 0.2)
	_target.position = _target_home + _bounce_from * far


func _end_rental() -> void:
	if _occupied >= 0:
		_exit_cannon()
	var tree := get_tree()
	if tree != null:
		for node in tree.root.find_children("*", "SpeedChat", true, false):
			if node.has_method("alert"):
				node.call("alert", "The Cannon Game rental is over.")
				break
	queue_free()


func _exit_cannon() -> void:
	_loop_adjust(false)
	if _occupied >= 0 and _body != null:
		var beside := _rigs[_occupied].to_global(Vector3(2.0, 0.0, 4.0))
		_body.global_position = _ground(beside) + Vector3(0.0, 0.2, 0.0)
	_release()


func _release() -> void:
	_flying = false
	_crashed = -1.0
	_occupied = -1
	_armed = false
	_quiet_whizz()
	_board.visible = false
	if _rider != null:
		_rider.let_go(_heading)
		if is_instance_valid(_rider.actor):
			_rider.actor.position = Vector3.ZERO
		_rider = null
	if _body != null and is_instance_valid(_body):
		_body.collision_layer = _layer
		_body.velocity = Vector3.ZERO
		var host := _keeper()
		if host != null and host.has_method("party_pose"):
			host.call("party_pose", _heading, 0.0, false, "")
		if host != null and host.has_method("hold_for_race"):
			host.call("hold_for_race", false)
	_body = null


func _show_score() -> void:
	var high := _shown_high()
	_board.show_scores(int(high[0]), String(high[1]), _best, _score, _mult)


# ---- Statues ----

## Every garden statue on the estate as [box, score]. They only move when a garden is changed.
func _find_statues() -> void:
	_statues.clear()
	for node in get_tree().get_nodes_in_group("garden_statues"):
		var statue := node as Node3D
		var box := AABB()
		for part in statue.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			if mesh.is_visible_in_tree():
				var area := mesh.global_transform * mesh.get_aabb()
				box = area if box.size == Vector3.ZERO else box.merge(area)
		_statues.append([box.grow(1.0), int(statue.get_meta("score", 500)), false])


func _touch_statues() -> void:
	if _body == null:
		return
	var at := _body.global_position
	for statue in _statues:
		var box: AABB = statue[0]
		if not box.has_point(at):
			statue[2] = false
			continue
		if bool(statue[2]):
			continue
		statue[2] = true
		var away := (at - box.get_center()) / box.size
		var normal := Vector3.UP
		if absf(away.x) > absf(away.y) and absf(away.x) > absf(away.z):
			normal = Vector3(signf(away.x), 0.0, 0.0)
		elif absf(away.z) > absf(away.y):
			normal = Vector3(0.0, 0.0, signf(away.z))
		_bounce_off(normal, _STATUE_BOUNCE, int(statue[1]))
		return


# ---- Smoke and dust ----

func _smoke(index: int) -> void:
	var puff := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 3.0
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://assets/effects/fireworks/tt_m_efx_smoke.png") as Texture2D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.billboard_keep_scale = true
	card.material = paint
	puff.mesh = card
	puff.scale = Vector3.ONE * 0.5
	add_child(puff)
	puff.global_position = _barrels[index].global_transform * Vector3(0.0, 6.0, -1.0)
	var tween := puff.create_tween().set_parallel()
	tween.tween_property(puff, "scale", Vector3.ONE * 3.0, 0.5)
	tween.tween_property(paint, "albedo_color:a", 0.0, 0.5)
	tween.chain().tween_callback(puff.queue_free)


func _dust(at: Vector3) -> void:
	var cloud := _prop("res://assets/effects/dust_cloud.glb")
	if cloud == null:
		return
	for node in cloud.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var paint := StandardMaterial3D.new()
		var own := mesh.get_active_material(0) as StandardMaterial3D
		if own != null:
			paint = own.duplicate() as StandardMaterial3D
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = paint
	add_child(cloud)
	cloud.scale = Vector3.ONE * 0.35
	cloud.global_position = at + Vector3.UP * 1.2
	_puffs.append({"cloud": cloud, "age": 0.0})
	_tick_puffs(0.0)


func _tick_puffs(delta: float) -> void:
	for puff: Dictionary in _puffs.duplicate():
		puff["age"] = float(puff["age"]) + delta
		var cloud := puff["cloud"] as Node3D
		var frames := cloud.find_child("frames", true, false)
		var at := int(float(puff["age"]) * 24.0)
		if frames == null or at >= frames.get_child_count():
			cloud.queue_free()
			_puffs.erase(puff)
			continue
		for index in frames.get_child_count():
			(frames.get_child(index) as Node3D).visible = index == at


func _player() -> CharacterBody3D:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as CharacterBody3D


## The walking body hangs on the estate itself. The script that moves it, and
## that can hold it still, sits beside it.
func _keeper() -> Node:
	var host := get_parent()
	return host.get_node_or_null("PlaygroundToon") if host != null else null


func _actor() -> Node:
	if _body == null:
		return null
	for child in _body.get_children():
		if child is ToonActor:
			return child
	return null


func _nearest(at: Vector3) -> Vector3:
	var best := _rigs[0].global_position
	var gap := at.distance_to(best)
	for rig in _rigs:
		var next := at.distance_to(rig.global_position)
		if next < gap:
			gap = next
			best = rig.global_position
	return best


func _ground(at: Vector3) -> Vector3:
	var space := get_world_3d()
	if space == null:
		return Vector3(at.x, 0.2, at.z)
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 40.0, at + Vector3.DOWN * 80.0)
	var hit := space.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector3(at.x, 0.2, at.z)
	return hit.position


func _bumper(rig: Node3D) -> Node3D:
	var cloud := _prop("res://assets/estate/cannon/bumper_cloud.glb")
	if cloud == null:
		cloud = Node3D.new()
	cloud.name = "Bumper"
	cloud.scale = Vector3.ONE * 4.0
	cloud.position = _panda(0.0, -20.0, 40.0)
	_tint(cloud, Color(0.52, 0.8, 0.98, 1.0))
	rig.add_child(cloud)
	return cloud


func _tint(root: Node, color: Color) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var inst := mesh as MeshInstance3D
		var source := inst.get_active_material(0) as StandardMaterial3D
		var shade := StandardMaterial3D.new()
		if source != null:
			shade.albedo_texture = source.albedo_texture
		shade.albedo_color = color
		inst.material_override = shade


func _move_bumper() -> void:
	if _bumper_used or _body == null or _occupied < 0:
		return
	if _body.global_position.y <= 15.0:
		return
	var pressed := Input.is_physical_key_pressed(KEY_DELETE) or Input.is_physical_key_pressed(KEY_INSERT)
	if not pressed:
		return
	_bumper_used = true
	_bumpers[_occupied].position = _rigs[_occupied].to_local(_body.global_position)
	_bumper_wait = 0.25
	_in_bumper = false


func _touch_bumper() -> void:
	if _body == null or _occupied < 0 or _bumper_wait > 0.0:
		return
	var cloud := _bumpers[_occupied]
	var local := cloud.global_transform.affine_inverse() * _body.global_position
	if local.x < _BOX_LO.x or local.x > _BOX_HI.x or local.y < _BOX_LO.y or local.y > _BOX_HI.y or local.z < _BOX_LO.z or local.z > _BOX_HI.z:
		_in_bumper = false
		return
	if _in_bumper:
		return
	var faces: Array[Vector3] = [
		Vector3(local.x - _BOX_LO.x, -1.0, 0.0),
		Vector3(_BOX_HI.x - local.x, 1.0, 0.0),
		Vector3(local.y - _BOX_LO.y, 0.0, -1.0),
		Vector3(_BOX_HI.y - local.y, 0.0, 1.0),
		Vector3(local.z - _BOX_LO.z, 0.0, 0.0),
		Vector3(_BOX_HI.z - local.z, 0.0, 0.0),
	]
	var best := 0
	for i in faces.size():
		if faces[i].x < faces[best].x:
			best = i
	var normal := Vector3.ZERO
	if best < 2:
		normal = Vector3(faces[best].y, 0.0, 0.0)
	elif best < 4:
		normal = Vector3(0.0, faces[best].z, 0.0)
	elif best == 4:
		normal = Vector3(0.0, 0.0, -1.0)
	else:
		normal = Vector3(0.0, 0.0, 1.0)
	normal = (cloud.global_transform.basis * normal).normalized()
	if _vel.dot(normal) > 0.0:
		return
	_in_bumper = true
	_bounce_off(normal, _BUMPER_BOUNCE, _BUMPER_SCORE)


func _place_rings() -> void:
	var origin := Node3D.new()
	origin.name = "CloudOrigin"
	origin.position = _panda(0.0, 0.0, 30.0)
	add_child(origin)
	_ring(origin, 40.0, 0.0, _LOW_SCORE)
	_ring(origin, 60.0, 40.0, _MED_SCORE)
	_ring(origin, 20.0, 80.0, _HIGH_SCORE)


func _ring(origin: Node3D, radius: float, z_offset: float, score: int) -> void:
	for i in 12:
		var cloud := _prop("res://assets/estate/cannon/bumper_cloud.glb")
		if cloud == null:
			continue
		cloud.name = "cloud-%d-1" % score
		cloud.scale = Vector3.ONE * 4.0
		var theta := TAU * float(i) / 12.0
		cloud.position = _panda(radius * cos(theta), radius * sin(theta), float(absi(hash("%d %d" % [score, i])) % 400) * 0.01 + z_offset)
		origin.add_child(cloud)
		_rings.append(cloud)
		_ring_score.append(score)
		_ring_in.append(false)


func _touch_rings() -> void:
	if _body == null:
		return
	for i in _rings.size():
		var normal := _box_face(_rings[i])
		if normal == Vector3.ZERO:
			_ring_in[i] = false
			continue
		if _ring_in[i] or _vel.dot(normal) > 0.0:
			continue
		_ring_in[i] = true
		_bounce_off(normal, _BUMPER_BOUNCE, _ring_score[i])
		return


func _touch_sky() -> void:
	if _body == null:
		return
	if _body.global_position.y < _SKY:
		_in_sky = false
		return
	if _in_sky or _vel.y <= 0.0:
		return
	_in_sky = true
	_bounce_off(Vector3.DOWN, _BUMPER_BOUNCE, _LOW_SCORE)


func _box_face(cloud: Node3D) -> Vector3:
	var local := cloud.global_transform.affine_inverse() * _body.global_position
	if local.x < _BOX_LO.x or local.x > _BOX_HI.x or local.y < _BOX_LO.y or local.y > _BOX_HI.y or local.z < _BOX_LO.z or local.z > _BOX_HI.z:
		return Vector3.ZERO
	var depth: Array[float] = [
		local.x - _BOX_LO.x, _BOX_HI.x - local.x,
		local.y - _BOX_LO.y, _BOX_HI.y - local.y,
		local.z - _BOX_LO.z, _BOX_HI.z - local.z,
	]
	var best := 0
	for i in depth.size():
		if depth[i] < depth[best]:
			best = i
	var normal := Vector3.ZERO
	if best == 0:
		normal = Vector3.LEFT
	elif best == 1:
		normal = Vector3.RIGHT
	elif best == 2:
		normal = Vector3.DOWN
	elif best == 3:
		normal = Vector3.UP
	elif best == 4:
		normal = Vector3(0.0, 0.0, -1.0)
	else:
		normal = Vector3(0.0, 0.0, 1.0)
	return (cloud.global_transform.basis * normal).normalized()


func _panda(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)


func _prop(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	# The sky hides everything called cloud1, taking it for a painted sky card.
	var puff := node.find_child("cloud1", true, false)
	if puff != null:
		puff.name = "bumper_puff"
	return node


## Heard from where it happens, for what somebody else does.
func _sound_at(called: String, at: Vector3) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load("res://assets/audio/sfx/%s.ogg" % called) as AudioStream
	player.unit_size = 30.0
	player.max_distance = 220.0
	add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()


func _quiet_whizz() -> void:
	if is_instance_valid(_whizz):
		_whizz.queue_free()
	_whizz = null


func _sfx(path: String) -> AudioStreamPlayer:
	var stream := load(path) as AudioStream
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _loop_adjust(on: bool) -> void:
	if not on:
		if _adjust != null:
			_adjust.stop()
			_adjust.queue_free()
			_adjust = null
		return
	if _adjust != null:
		return
	var stream := load("res://assets/audio/sfx/MG_cannon_adjust.ogg") as AudioStream
	if stream == null:
		return
	_adjust = AudioStreamPlayer.new()
	_adjust.stream = stream
	add_child(_adjust)
	_adjust.play()
