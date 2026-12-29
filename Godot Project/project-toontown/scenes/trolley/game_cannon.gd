extends "res://scenes/trolley/trolley_minigame.gd"

## Cannon Game, from DistributedCannonGame and CannonGameGlobals.
## Aiming shows the toon's head in the barrel. Flight loops swim. The open top of
## the tower is the only score. The sides and the ground send the toon back in.
## The jar counts 23 down to 5 and freezes when a shot will land in the water.
## Whoever lands first ends the game, and everyone gets what the jar held.

const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _CANNON_Y := -130.0
const _CANNON_Z := 20.0
const _CANNON_GAP := 12.0
const _TOWER_Y_RANGE := 200
const _TOWER_HEIGHT := 43.85
const _TOWER_RADIUS := 10.5
const _BUCKET_HEIGHT := 36.0
const _VELOCITY := 94.0
const _GRAVITY := 32.0
const _GAME_TIME := 90.0
const _LAND_TIME := 2.0
const _HEAD_PITCH := -45.0
const _WHISTLE := _VELOCITY * 0.55
const _PULL_MIN := 20.0
const _PULL_MAX := 40.0
const _LOOK_OFFSET := 80.0
const _TOWER_NEAR := 150.0
const _HIT_GROUND := 0
const _HIT_TOWER := 1
const _HIT_WATER := 2
const _AIM := 0
const _FLY := 1
const _LAND := 2

## The aiming pad, in the original's screen units.
const _PAD_AT := Vector2(0.7, -0.553333)
const _PAD_SCALE := 0.8
const _PAD_KEYS := {
	"fire": Vector2(0.0115741, 0.00505051), "up": Vector2(0.0115741, 0.221717), "down": Vector2(0.0136112, -0.210101),
	"left": Vector2(-0.199352, -0.000505269), "right": Vector2(0.219167, -0.00101024),
}


## One rider: their cannon, their toon, and the shot they have in the air.
class Gunner extends RefCounted:
	var peer := 0
	var rig: Node3D
	var barrel: Node3D
	var muzzle: Node3D
	var toon: ToonActor
	var mode := _AIM
	var yaw := 0.0
	var pitch := 10.0
	var body_scale := 1.0
	var height := 3.0
	var head_local := Vector3.ZERO
	var has_head := false
	var hidden: Array[MeshInstance3D] = []
	var start := Vector3.ZERO
	var velocity := Vector3.ZERO
	var launch_at := 0.0
	var impact := 0.0
	var hit := _HIT_GROUND
	var whistled := false
	var whizz: AudioStreamPlayer
	var land_left := 0.0
	var slide_from := Vector3.ZERO
	var slide_to := Vector3.ZERO


## The round pad under the buttons.
class Pad extends Control:
	func _draw() -> void:
		var hub := size * 0.5
		var by := size.x * 0.5
		draw_circle(hub + Vector2(0.0, by * 0.05), by * 0.98, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
		draw_circle(hub, by * 0.97, _FORM.INK, true, -1.0, true)
		draw_circle(hub, by * 0.92, _FORM.BLUE.darkened(0.15), true, -1.0, true)
		draw_circle(hub, by * 0.8, _FORM.BLUE.lightened(0.25), true, -1.0, true)


## A pad button. An empty way is the fire button.
class PadKey extends _FORM.Press:
	var way := Vector2.ZERO

	func _draw() -> void:
		var by := minf(size.x, size.y) * 0.5 - 1.5
		var hub := size * 0.5
		draw_circle(hub + Vector2(0.0, by * 0.1), by, tint.darkened(0.5), true, -1.0, true)
		if sunk():
			hub.y += by * 0.08
		draw_circle(hub, by, _FORM.INK, true, -1.0, true)
		draw_circle(hub, by * 0.88, tint.lightened(0.25) if lit() else tint, true, -1.0, true)
		draw_circle(hub - Vector2(0.0, by * 0.2), by * 0.58, Color(tint.lightened(0.4), 0.8), true, -1.0, true)
		if way == Vector2.ZERO:
			_ART.fit(self, caption, hub, px, by * 1.7, Color.WHITE, 0.5, _FORM.INK, maxi(int(px * 0.25), 2))
			return
		var side := way.orthogonal()
		draw_colored_polygon(PackedVector2Array([hub + way * by * 0.55, hub - way * by * 0.3 + side * by * 0.55, hub - way * by * 0.3 - side * by * 0.55]), Color.WHITE)


var _guns: Array[Gunner] = []
var _me: Gunner
var _tower_x := 0.0
var _tower_y := 40.0
var _cannon_x := 0.0
var _aim_sent := -10.0
var _pullback := _PULL_MIN
## When the first shot that will reach the water lands. The jar stops there.
var _clock_stop := -1.0
var _first_splash := INF
# How many shots each rider has fired.
var _shots: Dictionary[int, int] = {}
var _won := false
var _adjust: AudioStreamPlayer
var _fire_down := false
var _pad: Pad
var _keys: Dictionary[String, PadKey] = {}


func _init() -> void:
	title = "Cannon Game"
	instructions = "Shoot your toon into the water tower as quickly as you can. Use the mouse or the arrow keys to aim the cannon. Be quick and win a big reward for everyone! Splash down with your very first shot for a Perfect bonus!"
	duration = _GAME_TIME


func _build() -> void:
	var stage := _show("res://assets/minigames/cannon_set.glb")
	_place_tower(stage)
	var count := party_size()
	var mine := clampi(party_index(), 0, count - 1)
	_cannon_x = _slot_x(mine, count)
	_make_toon(_panda(_cannon_x, _CANNON_Y, _CANNON_Z))
	# Each rider's toon follows the shots they tell us about, not a running position.
	_remotes.queue_free()
	_remotes = null
	for i in count:
		var gun := _add_cannon(i, count)
		gun.toon = _toon if i == mine else _seat_mate(i)
		_remember_head(gun, ToonRoster.selected_style() if i == mine else _style_for(i))
		for clip: String in ["slip-forward", "swim", "run"]:
			gun.toon.ensure_clip(clip)
		_guns.append(gun)
	_me = _guns[mine]
	for gun in _guns:
		_pose_cannon(gun)
		_load_toon(gun)
	_aim_view()
	_make_pad()
	show_board("jar")
	# A game nobody wins still pays one jellybean.
	score = 1


func begin() -> void:
	super.begin()
	if _board != null:
		_board.prime(_jar_points(0.0))
	_pad.visible = true
	_share_aim(true)


func _process(delta: float) -> void:
	_place_tags()
	_read_notes()
	for gun in _guns:
		if gun.mode == _AIM:
			gun.toon.set_locomotion(0.0, false, false, delta)
	if not playing:
		return
	duration -= delta
	if not _won:
		_layout_clock(false)
	# A shot that is on its way to the water still counts after the bell.
	if duration <= 0.0 and (_clock_stop < 0.0 or _elapsed() > _clock_stop + _LAND_TIME * 2.0):
		_end()
		return
	_play(delta)
	if _over or _board == null:
		return
	_board.sync(_jar_points(_reward_time()))


func _play(delta: float) -> void:
	_pose_others()
	if _me.mode == _AIM and not _won:
		_steer(delta)
	var airborne := false
	for gun in _guns:
		if gun.mode == _FLY:
			_fly(gun, delta)
		elif gun.mode == _LAND:
			_land(gun, delta)
		airborne = airborne or gun.mode != _AIM
	_pad.visible = _me.mode == _AIM and not _won
	# After a win the game waits for the toons still in the air.
	if _won and not airborne:
		_end()


func _heard(peer: int, note: Array) -> void:
	match String(note[0]):
		"shot":
			_shots[peer] = int(_shots.get(peer, 0)) + 1
			for gun in _guns:
				if gun.peer == peer and gun != _me and gun.mode == _AIM:
					gun.yaw = clampf(float(note[1]), -20.0, 20.0)
					gun.pitch = clampf(float(note[2]), 10.0, 85.0)
					_launch(gun, float(note[3]))
		"splash":
			if int(_shots.get(peer, 0)) == 1 and not _flawless.has(peer):
				_flawless.append(peer)
			# The latest shot sets the prize, unless somebody was already in the water by then.
			if float(note[2]) >= _first_splash:
				return
			score = _raw_score(float(note[1]))
			_first_splash = minf(_first_splash, float(note[1]))
			if _clock_stop < 0.0:
				_clock_stop = float(note[1])


func _steer(delta: float) -> void:
	var move := _stick()
	move.x += float(_keys["right"].is_pressed()) - float(_keys["left"].is_pressed())
	move.y += float(_keys["up"].is_pressed()) - float(_keys["down"].is_pressed())
	move = move.clampf(-1.0, 1.0)
	var before := Vector2(_me.yaw, _me.pitch)
	# Left increases heading. Up raises the barrel.
	_me.yaw = clampf(_me.yaw - move.x * 15.0 * delta, -20.0, 20.0)
	_me.pitch = clampf(_me.pitch + move.y * 15.0 * delta, 10.0, 85.0)
	_pose_cannon(_me)
	if not is_equal_approx(before.x, _me.yaw) or not is_equal_approx(before.y, _me.pitch):
		_share_aim(false)
		if _adjust == null:
			_adjust = _loop_sfx("MG_cannon_adjust", 0.6)
	elif _adjust != null:
		_hush_adjust()
		_share_aim(true)
	var fire := Keybinds.held("jump") or Input.is_physical_key_pressed(KEY_SPACE)
	if fire and not _fire_down:
		_shoot()
	_fire_down = fire


func _hush_adjust() -> void:
	if _adjust != null:
		_adjust.stop()
		_adjust.queue_free()
		_adjust = null


func _shoot() -> void:
	if not playing or _won or _me.mode != _AIM:
		return
	_hush_adjust()
	var now := _elapsed()
	_launch(_me, now)
	tell(["shot", _me.yaw, _me.pitch, now])
	if _me.hit == _HIT_WATER:
		tell(["splash", now + _me.impact, now])


func _pose_cannon(gun: Gunner) -> void:
	gun.rig.rotation_degrees = Vector3(0.0, gun.yaw, 0.0)
	if gun.barrel != null:
		gun.barrel.rotation_degrees = Vector3(gun.pitch, 0.0, 0.0)


## __loadToonInCannon. The head sits in the mouth. The body stays out of sight.
func _load_toon(gun: Gunner) -> void:
	gun.mode = _AIM
	gun.toon.end_action("slip-forward")
	gun.toon.clear_gesture()
	_hide_body(gun)
	_orient_in_cannon(gun)
	if gun == _me:
		_pullback = _PULL_MIN
		_aim_view()


func _remember_head(gun: Gunner, style: ToonStyle) -> void:
	gun.body_scale = gun.toon.transform.basis.get_scale().x
	if style != null:
		gun.height = style.avatar_height()
	var look := gun.toon.find_child("head_look", true, false) as Node3D
	if look == null:
		return
	gun.head_local = gun.toon.to_local(look.global_position)
	gun.has_head = true


func _orient_in_cannon(gun: Gunner) -> void:
	if gun.muzzle == null:
		return
	if not gun.has_head:
		gun.toon.global_position = gun.muzzle.global_position
		return
	if gun.toon.get_parent() != gun.muzzle:
		gun.toon.reparent(gun.muzzle, false)
	var pitch := deg_to_rad(_HEAD_PITCH)
	var face := Vector3(0.0, cos(pitch), sin(pitch))
	var up := Vector3(0.0, -sin(pitch), cos(pitch))
	gun.toon.basis = Basis(face.cross(up), face, up).scaled(Vector3.ONE * gun.body_scale)
	gun.toon.position = -(gun.toon.basis * gun.head_local)


## Hides everything but the heads. Each level of detail has its own head.
func _hide_body(gun: Gunner) -> void:
	var looks := gun.toon.find_children("head_look", "Node3D", true, false)
	for node in gun.toon.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not mesh.visible or looks.any(func(look: Node) -> bool: return look.is_ancestor_of(mesh)):
			continue
		mesh.visible = false
		gun.hidden.append(mesh)


func _show_body(gun: Gunner) -> void:
	for mesh in gun.hidden:
		if is_instance_valid(mesh) and mesh.name != "drop_shadow":
			mesh.visible = true
	gun.hidden.clear()


func _launch(gun: Gunner, at: float) -> void:
	_pose_cannon(gun)
	var head := gun.muzzle.global_position if gun.muzzle != null else gun.toon.global_position
	gun.start = _to_panda(head)
	var rotation := deg_to_rad(gun.yaw)
	var angle := deg_to_rad(gun.pitch)
	var horiz := _VELOCITY * cos(angle)
	gun.velocity = Vector3(horiz * -sin(rotation), horiz * cos(rotation), _VELOCITY * sin(angle))
	gun.launch_at = at
	gun.hit = _predict(gun)
	_show_body(gun)
	if gun.toon.get_parent() != self:
		gun.toon.reparent(self, true)
	gun.toon.play_gesture("swim", 1.0, true)
	_sfx("MG_cannon_fire_alt")
	gun.whistled = false
	gun.mode = _FLY
	_fly(gun, 0.0)


func _fly(gun: Gunner, delta: float) -> void:
	# A friend's clock can run a moment ahead of ours.
	var now := maxf(_elapsed() - gun.launch_at, 0.0)
	var t := minf(now, gun.impact)
	var vel := _vel_at(gun, t)
	var run := Vector2(vel.x, vel.y).length()
	var theta: float = 0.0 if run < 0.001 else rad_to_deg(atan(vel.z / run))
	_place(gun, _pos_at(gun, t), gun.yaw, -90.0 + theta)
	gun.toon.set_locomotion(0.0, false, false, delta)
	if gun == _me:
		_flight_view(vel)
	if not gun.whistled and -vel.z > _WHISTLE and t < gun.impact - 0.5:
		gun.whistled = true
		gun.whizz = _loop_sfx("MG_cannon_whizz", 0.7)
	if now >= gun.impact:
		_arrive(gun)


func _arrive(gun: Gunner) -> void:
	if gun.whizz != null:
		gun.whizz.stop()
		gun.whizz.queue_free()
		gun.whizz = null
	gun.land_left = _LAND_TIME
	gun.mode = _LAND
	if gun.hit == _HIT_WATER:
		gun.toon.clear_gesture()
		_place(gun, _pos_at(gun, gun.impact), gun.yaw, 0.0)
		_sfx("MG_cannon_splash")
		_won = true
		_hush_adjust()
		if gun == _me:
			_sfx("MG_win", 0.8)
		return
	if gun.hit == _HIT_TOWER:
		_bonk_tower(gun)
		return
	_place(gun, _pos_at(gun, gun.impact), gun.yaw, -150.0)
	gun.toon.play_gesture("run", 2.0, true)
	_sfx("MG_cannon_hit_dirt")


func _bonk_tower(gun: Gunner) -> void:
	var pos := _pos_at(gun, gun.impact)
	var away := Vector3(pos.x - _tower_x, pos.y - _tower_y, 0.0)
	if away.length() < 0.001:
		away = Vector3(0.0, 1.0, 0.0)
	away = away.normalized()
	var heading := rad_to_deg(asin(clampf(away.x, -1.0, 1.0)))
	var span := _TOWER_HEIGHT - _BUCKET_HEIGHT
	var along := clampf(pos.z - _BUCKET_HEIGHT, 0.0, span) / span
	var hit := pos + away * (0.75 * along)
	_face(gun, heading, 94.0)
	gun.toon.global_position = _panda(hit.x, hit.y, hit.z)
	hit.z -= 1.0
	gun.slide_from = gun.toon.global_position
	gun.slide_to = _panda(hit.x, hit.y, hit.z)
	gun.toon.pose_action("slip-forward", 25.0 / 24.0)
	_sfx("MG_cannon_hit_tower")


func _land(gun: Gunner, delta: float) -> void:
	gun.land_left -= delta
	if gun.hit == _HIT_TOWER:
		var started := _LAND_TIME - 0.5
		if gun.land_left < started:
			var blend := clampf((started - gun.land_left) / started, 0.0, 1.0)
			gun.toon.global_position = gun.slide_from.lerp(gun.slide_to, blend * blend)
	else:
		gun.toon.set_locomotion(0.0, false, false, delta)
	if gun.land_left > 0.0:
		return
	# Once somebody has won, nobody climbs back into a cannon.
	if _won:
		gun.mode = _AIM
	else:
		_load_toon(gun)


## __calcToonImpact. The water disc sits on the lip. The cylinder is the bucket wall.
func _predict(gun: Gunner) -> int:
	var water := _disc(gun, Vector3(_tower_x, _tower_y, _TOWER_HEIGHT), _TOWER_RADIUS)
	if water >= 0.0:
		gun.impact = water
		return _HIT_WATER
	var tower := _cylinder(gun, Vector3(_tower_x, _tower_y, _BUCKET_HEIGHT), _TOWER_RADIUS, _TOWER_HEIGHT - _BUCKET_HEIGHT)
	if tower >= 0.0:
		gun.impact = tower
		return _HIT_TOWER
	gun.impact = maxf(_plane(gun, 0.0), 0.0)
	return _HIT_GROUND


func _reaches(gun: Gunner, height: float) -> bool:
	return _z_at(gun, maxf(gun.velocity.z / _GRAVITY, 0.0)) >= height


func _plane(gun: Gunner, height: float) -> float:
	var a := -_GRAVITY * 0.5
	var b := gun.velocity.z
	var c := gun.start.z - height
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	var t: float = -b / (2.0 * a) if disc == 0.0 else (-b - sqrt(disc)) / (2.0 * a)
	if t < 0.0:
		return -1.0
	return t


func _disc(gun: Gunner, center: Vector3, radius: float) -> float:
	if not _reaches(gun, center.z):
		return -1.0
	var t := _plane(gun, center.z)
	if t < 0.0:
		return -1.0
	var pos := _pos_at(gun, t)
	var offset := Vector2(pos.x - center.x, pos.y - center.y)
	if offset.length_squared() < radius * radius:
		return t
	return -1.0


func _cylinder(gun: Gunner, bottom: Vector3, radius: float, height: float) -> float:
	if not _reaches(gun, bottom.z):
		return -1.0
	var span := _enter_leave(gun, Vector2(bottom.x, bottom.y), radius)
	if span.x < 0.0 and span.y < 0.0:
		return -1.0
	var enter := _pos_at(gun, span.x)
	var leave := _pos_at(gun, span.y)
	var top := bottom.z + height
	if enter.z > top and leave.z > top:
		return -1.0
	if enter.z < top and enter.z > bottom.z and span.x > 0.0:
		return span.x
	return -1.0


func _enter_leave(gun: Gunner, center: Vector2, radius: float) -> Vector2:
	var origin := Vector2(gun.start.x, gun.start.y)
	var step := Vector2(gun.velocity.x, gun.velocity.y)
	var speed := step.length()
	if speed < 0.001:
		return Vector2(-1.0, -1.0)
	var direction := step / speed
	var toward := origin - center
	var b := direction.dot(toward)
	var c := toward.dot(toward) - radius * radius
	var under := b * b - c
	if under <= 0.0:
		return Vector2(-1.0, -1.0)
	var root := sqrt(under)
	return Vector2((-b - root) / speed, (-b + root) / speed)


func _pos_at(gun: Gunner, t: float) -> Vector3:
	return Vector3(gun.start.x + gun.velocity.x * t, gun.start.y + gun.velocity.y * t, _z_at(gun, t))


func _vel_at(gun: Gunner, t: float) -> Vector3:
	return Vector3(gun.velocity.x, gun.velocity.y, gun.velocity.z - _GRAVITY * t)


func _z_at(gun: Gunner, t: float) -> float:
	return gun.start.z + gun.velocity.z * t - 0.5 * _GRAVITY * t * t


## The toon turns about its middle, so its feet hang half its height below the arc.
func _place(gun: Gunner, panda_pos: Vector3, heading: float, pitch: float) -> void:
	_face(gun, heading, pitch)
	var up := gun.toon.global_basis.z.normalized()
	gun.toon.global_position = _panda(panda_pos.x, panda_pos.y, panda_pos.z) - up * gun.height * 0.5


## setHpr(heading, pitch, 0). The head, which is the toon's up axis, follows the arc.
func _face(gun: Gunner, heading: float, pitch: float) -> void:
	var h := deg_to_rad(heading)
	var p := deg_to_rad(pitch)
	var forward := Vector3(-sin(h), cos(h), 0.0)
	var up := Vector3(0.0, 0.0, 1.0)
	var face := forward * cos(p) + up * sin(p)
	var raised := up * cos(p) - forward * sin(p)
	var face_godot := _panda(face.x, face.y, face.z).normalized()
	var up_godot := _panda(raised.x, raised.y, raised.z).normalized()
	gun.toon.global_basis = Basis(face_godot.cross(up_godot), face_godot, up_godot).scaled(Vector3.ONE * gun.body_scale)


## This keeps counting past the bell, for the shot that is still in the air then.
func _elapsed() -> float:
	return maxf(_GAME_TIME - duration, 0.0)


func _reward_time() -> float:
	return minf(_elapsed(), _clock_stop) if _clock_stop >= 0.0 else _elapsed()


func _raw_score(t: float) -> int:
	return int(23.0 - 18.0 * (t / _GAME_TIME) + 0.5)


func _jar_points(t: float) -> int:
	return int(float(_raw_score(t)) * _score_mult() + 0.5)


func _score_mult() -> float:
	var ride := get_parent()
	var hood := 1.0
	if ride != null and ride.has_method("_multiplier"):
		hood = float(ride.call("_multiplier"))
	var holidays := load("res://scenes/shticker/calendar_holidays.gd") as GDScript
	if holidays == null:
		return hood
	return hood * float(holidays.bean_scale("trolley"))


## getTowerPosition. A new spot each round. Near towers stay toward the middle.
func _place_tower(stage: Node3D) -> void:
	var y_min := int(float(_TOWER_Y_RANGE) * 0.3)
	var y_roll := shared_range(y_min, _TOWER_Y_RANGE)
	var x_range := int(float(_TOWER_Y_RANGE) / 2.0)
	var x_roll := shared_range(0, x_range)
	var x := float(x_roll - int(float(x_range) / 2.0))
	x *= float(y_roll) / float(_TOWER_Y_RANGE)
	_tower_x = x
	_tower_y = float(y_roll - int(float(_TOWER_Y_RANGE) / 2.0))
	if stage == null:
		return
	var tower := stage.find_child("toon_cannon_water_tower_egg", true, false) as Node3D
	if tower == null:
		return
	# The set root stands the model up, so this local point is the Panda position.
	tower.position = Vector3(_tower_x, _tower_y, 0.0)


func _aim_view() -> void:
	_camera.position = _panda(_cannon_x, _CANNON_Y - 25.0, _CANNON_Z + 7.0)
	_camera.rotation = Vector3.ZERO


## One cannon per rider. DistributedCannonGame spaces them by CANNON_X_SPACING.
func _slot_x(index: int, count: int) -> float:
	return float(index) * _CANNON_GAP - float(count - 1) * _CANNON_GAP * 0.5


func _seat_mate(index: int) -> ToonActor:
	var actor := ToonActor.new()
	add_child(actor)
	actor.show_style(_style_for(index))
	var rider: Dictionary = _RIDE.riders[index] if index < _RIDE.riders.size() else {}
	var worn: Variant = rider.get("accessories", {})
	if worn is Dictionary and not (worn as Dictionary).is_empty():
		actor.wear_accessories(worn)
	_tags.add(actor, party_name(index), "player")
	return actor


func _style_for(index: int) -> ToonStyle:
	var rider: Dictionary = _RIDE.riders[index] if index < _RIDE.riders.size() else {}
	var look: Variant = rider.get("style", {})
	if look is Dictionary and (look as Dictionary).has("head"):
		return ToonStyle.from_dict(look)
	return ToonStyle.random_named("f" if index % 2 == 0 else "m")


func _add_cannon(index: int, count: int) -> Gunner:
	var gun := Gunner.new()
	gun.peer = party_peer(index)
	var rig := Node3D.new()
	rig.name = "CannonRig%d" % index
	add_child(rig)
	rig.position = _panda(_slot_x(index, count), _CANNON_Y, _CANNON_Z)
	var barrel: Node3D = null
	var model := _prop("res://assets/minigames/toon_cannon.glb")
	if model != null:
		rig.add_child(model)
		barrel = model.find_child("cannon", true, false) as Node3D
	if barrel != null:
		var muzzle := Node3D.new()
		muzzle.name = "Muzzle"
		barrel.add_child(muzzle)
		# ToonHead.setPosHpr(0, 6, 0, 0, -45, 0) on the barrel node.
		muzzle.position = Vector3(0.0, 6.0, 0.0)
		gun.muzzle = muzzle
	gun.rig = rig
	gun.barrel = barrel
	return gun


func _share_aim(force: bool) -> void:
	if party_size() <= 1:
		return
	var now := _elapsed()
	if not force and now - _aim_sent < 0.5:
		return
	_aim_sent = now
	ToonNet.note_cannon(_me.yaw, _me.pitch)


func _pose_others() -> void:
	if party_size() <= 1:
		return
	var raw: Variant = ToonNet.minigame_state().get("aims", {})
	var aims: Dictionary = raw if raw is Dictionary else {}
	for gun in _guns:
		if gun == _me or gun.mode != _AIM or _won:
			continue
		# A body built for a new distance shows up whole.
		if Engine.get_process_frames() % 20 == 0:
			_hide_body(gun)
		var aim: Variant = aims.get(str(gun.peer), [])
		if aim is Array and (aim as Array).size() >= 2:
			gun.yaw = float((aim as Array)[0])
			gun.pitch = float((aim as Array)[1])
			_pose_cannon(gun)


func _make_pad() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_pad = Pad.new()
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.modulate.a = 0.9
	_pad.visible = false
	layer.add_child(_pad)
	var ways := {"fire": Vector2.ZERO, "up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
	for key: String in ways:
		var button := PadKey.new("FIRE" if key == "fire" else "", _FORM.RED if key == "fire" else _FORM.YELLOW)
		button.way = ways[key]
		_pad.add_child(button)
		_keys[key] = button
	_keys["fire"].pressed.connect(_shoot)
	_lay_pad()


func _on_view_resized() -> void:
	super._on_view_resized()
	_lay_pad()


func _lay_pad() -> void:
	var disc := _aspect_rect(_PAD_AT.x, _PAD_AT.y, 0.72 * _PAD_SCALE, 0.72 * _PAD_SCALE)
	_pad.position = disc.position
	_pad.size = disc.size
	_pad.queue_redraw()
	for key: String in _keys:
		var side := (0.23 if key == "fire" else 0.17) * _PAD_SCALE
		var at := _PAD_AT + (_PAD_KEYS[key] as Vector2) * _PAD_SCALE
		var box := _aspect_rect(at.x, at.y, side, side)
		_keys[key].put(Rect2(box.position - disc.position, box.size), _font_px(0.06))


func _flight_view(vel: Vector3) -> void:
	var pos := _to_panda(_toon.global_position)
	var look := Vector3(_tower_x, _tower_y, -_TOWER_HEIGHT * 0.5)
	var toward_tower := pos - Vector3(_tower_x, _tower_y, _TOWER_HEIGHT)
	var dist := toward_tower.length()
	var multiplier := 0.0
	if dist < _TOWER_NEAR and dist > 0.001 and vel.length() > 0.001:
		var perp := Vector3(0.0, 0.0, 1.0).cross(vel)
		if perp.length() > 0.001:
			perp = perp.normalized()
			if toward_tower.dot(perp) > 0.0:
				perp = -perp
			var nearness := 1.0 - dist / _TOWER_NEAR
			var curve := nearness * nearness
			multiplier = -2.0 * curve * nearness + 3.0 * curve
			look += perp * (multiplier * _LOOK_OFFSET)
			_pullback = maxf(_pullback, _PULL_MIN + multiplier * (_PULL_MAX - _PULL_MIN))
	var away := pos - look
	if away.length() < 0.001:
		return
	var cam := pos + away.normalized() * _pullback
	_camera.global_position = _panda(cam.x, cam.y, cam.z)
	_camera.look_at(_toon.global_position, Vector3.UP)


func _to_panda(godot: Vector3) -> Vector3:
	return Vector3(godot.x, -godot.z, godot.y)
