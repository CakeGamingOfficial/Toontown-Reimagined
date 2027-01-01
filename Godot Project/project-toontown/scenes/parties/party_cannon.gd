extends "res://scenes/parties/party_activity.gd"

## Party cannons. Arrows aim the barrel, Control fires, and the arrows steer in
## the air. Clouds pay CannonJellyBeanReward (2) each. The party caps that at
## CannonMaxTotalReward. One toon fits in each cannon, and everyone at the party
## sees it turn.

const _SAFE_SPOT := preload("res://scenes/streets/safe_spot.gd")
const _SPEED := 80.0
const _GRAVITY := 32.0
const _YAW_MIN := -55.0
const _YAW_MAX := 50.0
const _PITCH_MIN := 15.0
const _PITCH_MAX := 85.0
const _TURN := 25.0
const _STEER := 26.0
const _CAP := 200
const _TIMEOUT := 30.0
const _CLOUD_SCALE := 7.0
const _CLOUD_REACH := 8.0
## In front of the cannon: distance, bearing, height. Each sits on an arc the
## barrel can reach.
const _CLOUDS: Array[Vector3] = [
	Vector3(42, 0, 30), Vector3(46, 28, 38), Vector3(46, -28, 34), Vector3(50, 50, 28), Vector3(50, -50, 40),
	Vector3(70, 14, 46), Vector3(70, -14, 36), Vector3(74, 40, 42), Vector3(74, -40, 50),
	Vector3(96, 0, 44), Vector3(100, 26, 36), Vector3(100, -26, 40),
]

var _marker: Node3D
var _barrel: Node3D
var _yaw := 0.0
var _pitch := 45.0
var _flying := false
var _vel := Vector3.ZERO
var _air := 0.0
var _wait := 0.0
var _hits := 0
var _clouds: Array[Node3D] = []
var _used: Array[bool] = []
var _fire_was := true
var _mine := false
var _asked := 0.0
var _turn_wait := 0.0


func begin() -> void:
	tell("claim")


func holds_camera() -> bool:
	return _mine and not over


func on_heard(kind: String, _data: Dictionary) -> void:
	if kind == "busy":
		done(0, "Somebody is in this cannon. Wait for your turn!")
	elif kind == "yours" and not _mine:
		_mine = true
		_climb_in()


func _climb_in() -> void:
	show_title("Party Cannon", "Aim with the arrow keys. Press Control or Space to fire.\nHit the clouds for 2 jellybeans each. Esc climbs out.")
	_marker = get_meta("marker") as Node3D if has_meta("marker") else null
	if _marker != null:
		for found in _marker.find_children("cannon*", "MeshInstance3D", true, false):
			_barrel = found as Node3D
	for at in _CLOUDS:
		var cloud := prop("res://assets/estate/cannon/bumper_cloud.glb")
		if cloud == null:
			continue
		# The sky hides everything called cloud1, taking it for a painted sky card.
		var puff := cloud.find_child("cloud1", true, false)
		if puff != null:
			puff.name = "bumper_puff"
		cloud.scale = Vector3.ONE * _CLOUD_SCALE
		add_child(cloud)
		var angle := deg_to_rad(at.y)
		cloud.position = Vector3(-sin(angle) * at.x, at.z - 0.84 * _CLOUD_SCALE, -cos(angle) * at.x)
		_tint(cloud, Color(1, 1, 1))
		_clouds.append(cloud)
		_used.append(false)
	_pose()


func leave_early() -> void:
	_beside()
	done(0, "")


func aim(camera: Camera3D) -> void:
	if _flying:
		var back := Vector3(_vel.x, 0.0, _vel.z)
		if back.length() < 0.5:
			back = Vector3(0, 0, -1)
		var want := body.global_position - back.normalized() * 26.0 + Vector3(0.0, 9.0, 0.0)
		want.y = maxf(want.y, 3.0)
		camera.global_position = camera.global_position.lerp(want, 0.18)
		camera.look_at(body.global_position + Vector3(0, 1, 0), Vector3.UP)
		return
	var way := _way()
	# Tips up with the barrel, so whatever it points at is on the screen.
	camera.global_position = origin - way * 21.0 + Vector3(0.0, 7.5, 0.0)
	camera.look_at(origin + Vector3(0.0, 5.0 + _pitch * 0.17, 0.0), Vector3.UP)


func _way() -> Vector3:
	var turn := deg_to_rad(_yaw)
	return Vector3(-sin(turn), 0.0, -cos(turn))


func _process(delta: float) -> void:
	if over or body == null:
		return
	if not _mine:
		_asked += delta
		if _asked > 6.0:
			done(0, "Nobody answered. Please try again in a moment.")
		return
	if wants_out(delta) and not _flying:
		leave_early()
		return
	if not _flying:
		_aim_barrel(delta)
		return
	_air += delta
	var move := stick()
	var ahead := Vector3(_vel.x, 0.0, _vel.z).normalized()
	_vel += (ahead.cross(Vector3.UP) * move.x + ahead * move.y) * _STEER * delta
	_vel.y -= _GRAVITY * delta
	var before := body.global_position
	body.global_position += _vel * delta
	_lie_along()
	pace(0.0, false, delta, "swim")
	_touch_clouds()
	if body.global_position.y <= origin.y + 0.4 and _vel.y < 0.0:
		_land(before)
	elif _air > 20.0:
		_land(before)


func _aim_barrel(delta: float) -> void:
	_wait += delta
	var move := stick()
	_yaw = clampf(_yaw - move.x * _TURN * delta, _YAW_MIN, _YAW_MAX)
	_pitch = clampf(_pitch + move.y * _TURN * delta, _PITCH_MIN, _PITCH_MAX)
	_pose()
	_turn_wait -= delta
	if _turn_wait <= 0.0:
		_turn_wait = 0.15
		tell("aim", {"yaw": _yaw, "pitch": _pitch}, true)
	show_score("Clouds: %d" % _clouds.size())
	show_clock(_TIMEOUT - _wait)
	var fire := pressing()
	if (fire and not _fire_was) or _wait >= _TIMEOUT:
		_launch()
	_fire_was = fire


## The toon waits in the barrel with their head out.
func _pose() -> void:
	if _marker != null:
		_marker.rotation_degrees.y = _yaw
	var mouth := origin + Vector3(0.0, 2.0, 0.0) + _aimed() * 3.2
	if _barrel != null:
		_barrel.rotation_degrees = Vector3(_pitch, 0.0, 0.0)
		mouth = _barrel.global_transform * Vector3(0.0, 3.2, 0.0)
	body.global_position = mouth
	body.velocity = Vector3.ZERO
	heading = _yaw
	if actor != null:
		# Leaning along the barrel, feet first.
		actor.set_meta("party_tilt", true)
		actor.rotation_degrees = Vector3(-90.0 - (90.0 - _pitch), _yaw, 0.0)


func _aimed() -> Vector3:
	var up := deg_to_rad(_pitch)
	return _way() * cos(up) + Vector3.UP * sin(up)


func _launch() -> void:
	_flying = true
	(load("res://scenes/achievements/achievements.gd") as GDScript).call("note", "cannon")
	_air = 0.0
	_vel = _aimed() * _SPEED
	body.global_position += _aimed() * 3.0
	sound("MG_cannon_fire_alt")
	_clock.text = ""
	show_title("Party Cannon", "Steer with the arrow keys!")
	if actor != null:
		# Walking on dry land would end the swim.
		actor.set_meta("party_fly", true)
		actor.set_swimming(true)


func _lie_along() -> void:
	if actor == null:
		return
	heading = heading_of(_vel)
	var climb := rad_to_deg(atan2(_vel.y, Vector2(_vel.x, _vel.z).length()))
	actor.rotation_degrees = Vector3(-90.0 - (90.0 - climb) * 0.4, wrapf(heading, -180.0, 180.0), 0.0)
	show_score("Clouds hit: %d" % _hits)


func _touch_clouds() -> void:
	for index in _clouds.size():
		if _used[index]:
			continue
		var cloud := _clouds[index]
		var middle := cloud.global_position + Vector3(0.0, 0.84 * _CLOUD_SCALE, 0.0)
		var gap := body.global_position - middle
		if gap.length() > _CLOUD_REACH:
			continue
		_used[index] = true
		_hits += 1
		_tint(cloud, Color(1.0, 0.65, 0.85))
		sound("ring_get")
		var tween := cloud.create_tween()
		tween.tween_property(cloud, "scale", Vector3.ONE * _CLOUD_SCALE * 1.25, 0.12)
		tween.tween_property(cloud, "scale", Vector3.ONE * _CLOUD_SCALE, 0.25)
		# A springy cloud: the toon keeps going and pops up again.
		_vel.y = maxf(absf(_vel.y) * 0.5, 24.0)
		_vel.x *= 0.8
		_vel.z *= 0.8


func _land(_before: Vector3) -> void:
	var at := Vector3(body.global_position.x, origin.y + 0.2, body.global_position.z)
	sound("MG_cannon_hit_dirt")
	stop_tilt()
	var skip: Array[RID] = [body.get_rid()]
	if _outside(at) or body.global_position.y > 20.0 or _SAFE_SPOT.touches(get_world_3d().direct_space_state, at, skip):
		_beside()
	else:
		stand(at, heading)
	var beans := mini(_hits * 2, maxi(_CAP - int(book.get("cannon", 0)), 0))
	book["cannon"] = int(book.get("cannon", 0)) + beans
	if _hits == 0:
		done(0, "")
		return
	done(beans, "You hit %d %s!\nJellybeans earned: " % [_hits, "cloud" if _hits == 1 else "clouds"] + "%d")


func stop_tilt() -> void:
	if actor != null and actor.has_meta("party_fly"):
		actor.remove_meta("party_fly")
		actor.set_swimming(false)
	if actor != null and actor.has_meta("party_tilt"):
		actor.remove_meta("party_tilt")


## Coming down past the wall would leave the toon stuck out there.
func _outside(at: Vector3) -> bool:
	var middle := Vector3(-10.0, 3.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(middle, Vector3(at.x, 3.0, at.z))
	query.exclude = [body.get_rid()]
	query.hit_back_faces = true
	var space := get_world_3d().direct_space_state
	for _try in 12:
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return false
		var parent := (hit["collider"] as Node).get_parent()
		if parent != null and String(parent.name).begins_with("partyGrounds_wall"):
			return true
		query.exclude = query.exclude + [hit["rid"]]
	return false


func _beside() -> void:
	stop_tilt()
	if _marker != null:
		_marker.rotation_degrees.y = 0.0
	stand(origin + Vector3(0.0, 0.2, 6.5), 180.0)


func let_go() -> void:
	stop_tilt()
	super.let_go()


func _tint(root: Node, color: Color) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var inst := mesh as MeshInstance3D
		var source := inst.get_active_material(0) as StandardMaterial3D
		var shade := StandardMaterial3D.new()
		if source != null:
			shade.albedo_texture = source.albedo_texture
		shade.albedo_color = color
		inst.material_override = shade
