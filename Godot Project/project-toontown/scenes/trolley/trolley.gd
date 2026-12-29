extends Node

## DistributedTrolley. The car drives in along the station, waits, and leaves
## once somebody is aboard. Keys and wheels spin the way animateTrolley does.
## A solo ride then picks a one-player game from MinigamePlayerMatrix.

const ENTER_TIME := 2.0
const EXIT_TIME := 5.0
const COUNTDOWN := 10.0
const BOARD_TIME := 0.75
const SIT_TIME := 0.25
const EXIT_RUN := 1.0
const BOARD_CAM := 1.5
const LEAVE_CAM := 3.0
const RIDE_SCENE := "res://scenes/trolley/trolley_ride.tscn"
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _HOP_UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _HOP_DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _HOP_OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")
const _HOP_W := 0.1804 * 20.0 * 0.15
const _HOP_H := 0.1137 * 11.0 * 0.15
const AWAY_SFX := "res://assets/audio/sfx/SZ_trolley_away.ogg"
const BELL_SFX := "res://assets/audio/sfx/SZ_trolley_bell.ogg"

const _REACH := 8.0

var _host: Node
var _car: Node3D
var _station: Node3D
var _rest := Vector3.ZERO
var _keys: Array[Node3D] = []
var _front: Array[Node3D] = []
var _back: Array[Node3D] = []
var _key_rest: Array[Transform3D] = []
var _front_rest: Array[Transform3D] = []
var _back_rest: Array[Transform3D] = []
var _clock: Label3D
var _exit: TextureButton
var _mode := "enter"
var _age := 0.0
var _countdown := COUNTDOWN
var _aboard := false
var _departing := false
var _body: CharacterBody3D
var _actor: Node3D
var _sit := 0.0
var _from := Vector3.ZERO
var _pose := ""
var _sit_len := -1.0
var _seat := -1
var _place := ""
var _seat_wait := 0.0
var _exiting := false
var _exit_age := 0.0
var _board_lock := 0.0
var _cam_from := Vector3.ZERO
var _look_from := Vector3.ZERO
var _cam_blend := 1.0
var _leave_blend := 0.0
var _fog: ColorRect


func setup(host: Node) -> bool:
	_host = host
	var root := host.get_parent()
	if root == null:
		queue_free()
		return false
	_car = root.find_child("trolley_car", true, false) as Node3D
	if _car == null:
		queue_free()
		return false
	_station = _car.get_parent() as Node3D
	_rest = _car.position
	_collect(_car, "key", _keys, _key_rest)
	_collect(_car, "front_wheels", _front, _front_rest)
	_collect(_car, "back_wheels", _back, _back_rest)
	if _car.has_meta("trolley_skip_enter") and bool(_car.get_meta("trolley_skip_enter")):
		_car.position = _rest
		_mode = "wait"
		_age = 0.0
	else:
		_car.position.x = _rest.x - _travel()
	_clock = Label3D.new()
	_clock.name = "TrolleyClock"
	_clock.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_clock.modulate = Color(0.9, 0.1, 0.1)
	_clock.font = ToonGui.sign_font()
	_clock.font_size = 64
	_clock.pixel_size = 0.05
	_clock.outline_size = 10
	_clock.outline_modulate = Color(0.2, 0.0, 0.0)
	_clock.position = _dna(Vector3(15.86, 13.82, 11.68))
	_clock.visible = false
	if _station != null:
		_station.add_child(_clock)
	_build_exit()
	_build_fog()
	if _mode != "wait":
		_mode = "enter"
		_age = 0.0
		_play(AWAY_SFX)
	return true


## Everyone at the station sees the same trolley. The host's clock says when it leaves, and it
## drives back in empty after that.
func _follow_clock() -> void:
	if _departing:
		return
	if _place == "":
		_place = _place_name()
	var until := ToonNet.trolley_clock(_place)
	var past := ToonNet.now() * 1000.0 - float(until)
	_countdown = clampf(-past / 1000.0, 0.0, COUNTDOWN) if until > 0 else COUNTDOWN
	_clock.visible = until > 0 and past < 0.0
	if until <= 0 or past >= ToonNet.TROLLEY_LEAVES_MS + ToonNet.TROLLEY_RETURNS_MS:
		if _mode != "enter":
			_mode = "wait"
			_car.position = _rest
	elif past < 0.0:
		if _mode != "enter":
			_mode = "countdown"
	elif past < ToonNet.TROLLEY_LEAVES_MS:
		if _mode != "leave":
			_depart()
			_age = past / 1000.0
	elif not _aboard and _mode == "leave":
		_mode = "enter"
		_age = (past - ToonNet.TROLLEY_LEAVES_MS) / 1000.0
		_play(AWAY_SFX)


func can_board() -> bool:
	return _car != null and _board_lock <= 0.0 and (_mode == "wait" or _mode == "countdown") and not _aboard and not _seats_full()


## Trolley.enterBoarding parents the camera to the car and holds it there
## until the rider gets off. The follow camera would stay inside the car.
func holds_camera() -> bool:
	return _aboard and _car != null


func near(body: Node3D) -> bool:
	if _car == null or body == null:
		return false
	var door := _board_global()
	var offset := body.global_position - door
	offset.y = 0.0
	if offset.length() > _board_reach():
		return false
	return body.global_position.y >= door.y - 2.5


func board(body: CharacterBody3D, actor: Node3D) -> bool:
	_place = _place_name()
	var assigned := ToonNet.claim_trolley_seat(_place)
	if ToonNet.is_authority() and assigned < 0:
		return false
	_aboard = true
	_body = body
	_actor = actor
	_sit = 0.0
	_pose = ""
	_seat = assigned
	_seat_wait = 0.0
	_exiting = false
	_exit_age = 0.0
	_from = _car.global_transform.affine_inverse() * body.global_position
	_remember_camera()
	ToonNet.join_trolley_clock(_place)
	_exit.visible = true
	return true


func tick(delta: float) -> void:
	if _car == null:
		return
	if _board_lock > 0.0:
		_board_lock = maxf(_board_lock - delta, 0.0)
	if _aboard:
		_cam_blend = minf(_cam_blend + delta / BOARD_CAM, 1.0)
	_follow_clock()
	_place_exit_button()
	if _mode == "enter":
		_age += delta
		var t := clampf(_age / ENTER_TIME, 0.0, 1.0)
		_roll(_ease_out(t), ENTER_TIME, _travel())
		if t >= 1.0:
			_mode = "wait"
			_car.position = _rest
			_reset_spin()
	elif _mode == "countdown":
		_paint_clock()
	elif _mode == "leave":
		_age += delta
		var t := clampf(_age / EXIT_TIME, 0.0, 1.0)
		_roll(_ease_in(t), EXIT_TIME, _travel())
	if _aboard:
		_place_rider(delta)
	if _mode == "leave" and _age >= EXIT_TIME and _aboard and not _departing:
		_departing = true
		_go_play()
	if _mode == "leave":
		_leave_blend = clampf(_age / LEAVE_CAM, 0.0, 1.0)
	_paint_fog()


func _depart() -> void:
	_mode = "leave"
	_age = 0.0
	_clock.visible = false
	_exit.visible = false
	_play(BELL_SFX)
	_play(AWAY_SFX)


func _go_play() -> void:
	var ride := load("res://scenes/trolley/trolley_ride.gd") as GDScript
	ride.players = _rider_count()
	# Only Play Again avoids the last game. A new ride can draw any of them.
	ride.previous_id = 0
	ride.seat = maxi(_seat, 0)
	ride.riders = _rider_cards()
	# Held through the rules screen so every rider copies the same seat row.
	ride.place = _place if _place != "" else _place_name()
	ride.hood = _host._hood if _host != null else 2000
	ride.return_scene = _host._scene_path() if _host != null else ""
	ToonLoading.change_to(RIDE_SCENE)


func _roll(t: float, seconds: float, distance: float) -> void:
	var span := _travel()
	var start := _rest.x - span if _mode == "enter" else _rest.x
	var end := _rest.x if _mode == "enter" else _rest.x + span
	_car.position.x = lerpf(start, end, t)
	var key_angle := deg_to_rad(float(int(round(seconds))) * 360.0 * t)
	var wheel_angle := deg_to_rad(distance / (2.0 * PI * 0.95) * 360.0 * t)
	_spin(_keys, _key_rest, key_angle)
	_spin(_front, _front_rest, wheel_angle)
	_spin(_back, _back_rest, wheel_angle)


## Point3(-35, 0, 8), HPR (-90, 0, 0): thirty-five units off the open side,
## looking back at the bench. The hop takes 1.5 seconds, then the shot stays.
func aim(camera: Camera3D) -> void:
	if camera == null or _car == null:
		return
	var dest := _camera_dest()
	var look := _camera_look()
	var t := clampf(_cam_blend, 0.0, 1.0)
	var pos := _cam_from.lerp(dest, t)
	var focus := _look_from.lerp(look, t)
	# Trolley.enterTrolleyLeaving swings beside the car over 3 seconds.
	if _leave_blend > 0.0:
		var u := _ease_in_out(clampf(_leave_blend, 0.0, 1.0))
		var beside := _camera_leave_pos()
		var beside_look := _camera_leave_look()
		pos = pos.lerp(beside, u)
		focus = focus.lerp(beside_look, u)
	camera.global_position = pos
	if camera.global_position.distance_squared_to(focus) > 0.04:
		var up := Vector3.UP if _y_up_car() else _car.global_basis.z
		if not _y_up_car() and up.dot(Vector3.UP) < 0.0:
			up = -up
		camera.look_at(focus, up if up.length_squared() > 0.01 else Vector3.UP)


func _remember_camera() -> void:
	_cam_blend = 0.0
	var camera := _host._camera as Camera3D if _host != null else null
	if camera == null or _car == null:
		_cam_from = _camera_dest() if _car != null else Vector3.ZERO
		_look_from = _camera_look() if _car != null else Vector3.FORWARD
		return
	_cam_from = camera.global_position
	_look_from = _cam_from - camera.global_basis.z * 12.0


## fillSlot runs to the step, turns to face out of the car, plays sit-start,
## and then loops sit. The seat drop waits through the first quarter of
## sit-start and lands during the second quarter.
func _place_rider(delta: float) -> void:
	if not _aboard or _body == null:
		return
	if _exiting:
		_place_exit(delta)
		return
	_read_seat()
	if _seat < 0:
		_seat_wait += delta
		if _seat_wait > 1.5:
			_drop_off()
		return
	_sit += delta
	var length := _sit_length()
	var sat := BOARD_TIME + SIT_TIME
	var local := _seat_point()
	if _sit < BOARD_TIME:
		local = _from.lerp(_step_point(), clampf(_sit / BOARD_TIME, 0.0, 1.0))
		_play_run(delta)
		_face_heading(_approach_heading())
	elif _sit < sat:
		local = _step_point()
		var u := clampf((_sit - BOARD_TIME) / SIT_TIME, 0.0, 1.0)
		_play_run(delta)
		var heading := rad_to_deg(lerp_angle(deg_to_rad(_approach_heading()), deg_to_rad(_sit_heading()), u))
		_face_heading(heading)
	elif length > 0.0 and _sit < sat + length:
		local = _seat_local(_sit - sat, length)
		_play_clip("sit-start", delta, false)
		_face_heading(_sit_heading())
	else:
		local = _seat_point()
		if length > 0.0:
			_play_clip("sit", delta, true)
		else:
			_stand(delta)
		_face_heading(_sit_heading())
	_body.global_position = _car.global_transform * local
	_body.velocity = Vector3.ZERO
	_publish_pose()


func _place_exit(delta: float) -> void:
	_exit_age += delta
	var length := _sit_length()
	if length > 0.0 and _exit_age < length:
		var u := _exit_age / length
		var local := _seat_point()
		if u >= 0.5 and u < 0.75:
			local = _seat_point().lerp(_step_point(), (u - 0.5) / 0.25)
		elif u >= 0.75:
			local = _step_point()
		_body.global_position = _car.global_transform * local
		_body.velocity = Vector3.ZERO
		_play_reverse_sit(delta)
		_face_heading(_sit_heading())
		_publish_pose()
		return
	var start := _car.global_transform * _step_point()
	var dest := _off_point()
	var run_t := _exit_age - length
	if run_t < EXIT_RUN:
		if _pose != "off":
			_pose = "off"
			var rising := _toon()
			if rising != null:
				rising.clear_gesture()
		var u := clampf(run_t / EXIT_RUN, 0.0, 1.0)
		_body.global_position = start.lerp(dest, u)
		_body.velocity = Vector3.ZERO
		var move := dest - start
		move.y = 0.0
		if move.length_squared() > 0.0001 and _host != null:
			_face_heading(_host._heading_toward(move))
		_play_run(delta)
		_publish_pose()
		return
	_body.global_position = dest
	_drop_off()


func _get_off() -> void:
	if not _aboard or _mode != "countdown" or _body == null or _exiting:
		return
	_exit.visible = false
	# emptySlot reverses sit-start once the toon is in the seat, then runs off.
	if _pose == "sit":
		_exiting = true
		_exit_age = 0.0
		_pose = ""
		return
	_drop_off()


func _drop_off() -> void:
	_aboard = false
	_exiting = false
	_pose = ""
	_exit.visible = false
	if _body != null:
		_body.global_position = _off_point()
		_body.velocity = Vector3.ZERO
	_stand(0.016)
	ToonNet.release_trolley_seat(_place)
	_seat = -1
	_board_lock = 1.5
	if _host != null:
		_host._locked = false


func _off_point() -> Vector3:
	if _body == null:
		return Vector3.ZERO
	var mark := _car.find_child("trolley_exit", true, false) as Node3D if _car != null else null
	if mark != null:
		return mark.global_position
	if _station == null:
		return _body.global_position
	return _station.global_transform * _dna(Vector3(21.0 - float(maxi(_seat, 0)) * 3.0, -5.0, 0.2))


func _seat_local(age: float, length: float) -> Vector3:
	var u := age / length
	if u < 0.25:
		return _step_point()
	if u < 0.5:
		return _step_point().lerp(_seat_point(), (u - 0.25) / 0.25)
	return _seat_point()


func _seat_point() -> Vector3:
	var row := -4.5 + float(clampi(_seat, 0, 3)) * 3.0
	return _mark_local("trolley_seat", _dna(Vector3(-3.9, row, 3.0)))


func _step_point() -> Vector3:
	var row := -4.5 + float(clampi(_seat, 0, 3)) * 3.0
	return _mark_local("trolley_step", _dna(Vector3(-5.0, row, 1.4)))


func _place_name() -> String:
	if _host != null and _host.has_method("_scene_path"):
		return str(_host.call("_scene_path")).get_file()
	return ""


func _rider_cards() -> Array:
	var place := _place if _place != "" else _place_name()
	var me := ToonNet.peer_id()
	var group: Array = []
	var listed := false
	for index in range(4):
		var the_owner := ToonNet.trolley_seat_owner(place, index)
		if the_owner == 0:
			continue
		group.append(_rider_card(the_owner))
		if the_owner == me:
			listed = true
	if not listed and group.size() < 4:
		group.append(_rider_card(me))
	return group


func _rider_card(peer: int) -> Dictionary:
	var state := ToonNet.latest("toon:%d" % peer)
	var style: Variant = state.get("style", {})
	var worn: Variant = state.get("accessories", {})
	var the_name := String(state.get("name", ""))
	if peer == ToonNet.peer_id():
		var mine := ToonRoster.selected_style()
		if mine != null:
			style = mine.to_dict()
			the_name = mine.display_name()
		worn = _CLOSET.accessory_ids()
	if not (style is Dictionary):
		style = {}
	if not (worn is Dictionary):
		worn = {}
	return {"peer": peer, "name": the_name, "style": style, "accessories": worn}


func _rider_count() -> int:
	var place := _place if _place != "" else _place_name()
	var count := 0
	for index in range(4):
		if ToonNet.trolley_seat_owner(place, index) != 0:
			count += 1
	return maxi(count, 1)


func _seats_full() -> bool:
	var place := _place_name()
	if place == "":
		return false
	for index in range(4):
		if ToonNet.trolley_seat_owner(place, index) == 0:
			return false
	return true


func _read_seat() -> void:
	if _place == "":
		_place = _place_name()
	var found := ToonNet.trolley_seat(_place, ToonNet.peer_id())
	if found < 0 or found == _seat:
		return
	_seat = found
	_sit = 0.0
	_pose = ""
	_sit_len = -1.0
	_seat_wait = 0.0
	if _body != null and _car != null:
		_from = _car.global_transform.affine_inverse() * _body.global_position


func _sit_length() -> float:
	if _sit_len >= 0.0:
		return _sit_len
	var toon := _toon()
	_sit_len = toon.action_length("sit-start") if toon != null else 0.0
	return _sit_len


func _approach_heading() -> float:
	if _car == null or _host == null:
		return 0.0
	var travel := _car.global_transform.basis * (_step_point() - _from)
	travel.y = 0.0
	if travel.length_squared() < 0.0001:
		return _sit_heading()
	return _host._heading_toward(travel)


func _sit_heading() -> float:
	if _car == null or _host == null:
		return 0.0
	var ahead := _car.global_basis.z if _y_up_car() else -_car.global_basis.x
	ahead.y = 0.0
	if ahead.length_squared() < 0.0001:
		return 0.0
	return _host._heading_toward(ahead)


func _face_heading(heading: float) -> void:
	if _actor != null and _host != null:
		_host._face(_actor, heading)


func _toon() -> ToonActor:
	return _actor as ToonActor


func _play_run(delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.release_pose()
	if _pose != "run" and _pose != "off":
		_pose = "run"
		toon.clear_gesture()
	toon.play_run(delta)


func _play_clip(suffix: String, delta: float, loop: bool) -> void:
	var toon := _toon()
	if toon == null:
		return
	if suffix == "sit" and loop:
		_pose = "sit"
		toon.pose_synced_loop("sit")
		return
	toon.release_pose()
	if _pose != suffix:
		_pose = suffix
		toon.play_gesture(suffix, 1.0, loop)
	toon.set_locomotion(0.0, false, false, delta)


func _play_reverse_sit(delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.release_pose()
	if _pose != "stand":
		_pose = "stand"
		toon.play_gesture("sit-start", -1.0, false)
	toon.set_locomotion(0.0, false, false, delta)


func _stand(delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.release_pose()
	toon.clear_gesture()
	toon.set_locomotion(0.0, false, false, delta)


func _publish_pose() -> void:
	if _host == null or _actor == null:
		return
	var remotes := _host.get_node_or_null("RemoteToons") as RemoteToons
	if remotes == null:
		return
	var anim := "neutral"
	if _pose == "run" or _pose == "off":
		anim = "run"
	elif _pose == "sit":
		anim = "sit"
	elif _pose == "sit-start" or _pose == "stand":
		anim = "sit-start"
	remotes.note_anim(RemoteToons.facing(_actor), anim)


func _paint_clock() -> void:
	_clock.text = str(int(_countdown))


## The red Hop off button from the original trolley, the same one the golf karts have.
func _build_exit() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TrolleyExit"
	layer.layer = 30
	add_child(layer)
	_exit = TextureButton.new()
	_exit.texture_normal = _HOP_UP
	_exit.texture_pressed = _HOP_DN
	_exit.texture_hover = _HOP_OVER
	_exit.ignore_texture_size = true
	_exit.stretch_mode = TextureButton.STRETCH_SCALE
	_exit.focus_mode = Control.FOCUS_NONE
	_exit.visible = false
	_exit.self_modulate = Color(1.0, 0.0, 0.0)
	_exit.pressed.connect(_get_off)
	ToonGui.button_sounds(_exit)
	var caption := Label.new()
	caption.text = "Hop off"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit.add_child(caption)
	layer.add_child(_exit)


func _place_exit_button() -> void:
	if not _exit.visible:
		return
	var view := get_viewport().get_visible_rect().size
	ToonGui.place(_exit, view, 0.0, 0.8, _HOP_W, _HOP_H)
	ToonGui.style_label(_exit.get_child(0) as Label, Color(1.0, 1.0, 0.65), maxi(roundi(0.06 * view.y), 8), Color(0, 0, 0, 0), 0)


func _collect(root: Node, node_name: String, into: Array[Node3D], rests: Array[Transform3D]) -> void:
	var found := root.find_child(node_name, true, false) as Node3D
	if found == null:
		return
	into.append(found)
	rests.append(found.transform)


func _spin(nodes: Array[Node3D], rests: Array[Transform3D], angle: float) -> void:
	for index in nodes.size():
		var rest := rests[index]
		var axis := rest.basis.z
		if axis.length_squared() < 0.0001:
			continue
		nodes[index].transform = Transform3D(rest.basis.rotated(axis.normalized(), angle), rest.origin)


func _reset_spin() -> void:
	_spin(_keys, _key_rest, 0.0)
	_spin(_front, _front_rest, 0.0)
	_spin(_back, _back_rest, 0.0)


func _build_fog() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TrolleyFog"
	layer.layer = 20
	add_child(layer)
	_fog = ColorRect.new()
	_fog.color = Color(0.0, 0.0, 0.0, 1.0)
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fog)


## The station fog swallows the car on the way in and on the way out.
## Enter is opaque behind x = rest - 22 and clear by rest - 15.
## Leave is clear until 15 units down the track and black by 22.
func _paint_fog() -> void:
	if _fog == null:
		return
	var traveled := _car.position.x - _rest.x
	var amount := 0.0
	var start := 15.0 * _unit()
	var span := 7.0 * _unit()
	if _mode == "enter":
		amount = clampf((-start - traveled) / span, 0.0, 1.0)
	elif _mode == "leave":
		amount = clampf((traveled - start) / span, 0.0, 1.0)
	_fog.color.a = amount


func _ease_in_out(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


func _ease_in(t: float) -> float:
	return t * t * t


## DNA stations were modeled in Panda feet. A smaller custom car sets
## trolley_unit on trolley_car (see farm_yard.gd).
func _unit() -> float:
	if _car != null and _car.has_meta("trolley_unit"):
		return float(_car.get_meta("trolley_unit"))
	return 1.0


func _travel() -> float:
	return 35.0 * _unit()


func _dna(point: Vector3) -> Vector3:
	var p := point
	# Panda DNA props carry Z-up offsets. Godot glTF cars use Y-up in car space.
	if _y_up_car():
		p = Vector3(point.x, point.z, point.y)
	return p * _unit()


func _y_up_car() -> bool:
	return _car != null and _car.has_meta("trolley_y_up") and bool(_car.get_meta("trolley_y_up"))


func _mark_local(the_name: String, fallback: Vector3) -> Vector3:
	if _car == null:
		return fallback
	var mark := _car.find_child(the_name, true, false) as Node3D
	if mark == null:
		return fallback
	return _car.global_transform.affine_inverse() * mark.global_position


func _camera_global(the_name: String, dna_fallback: Vector3) -> Vector3:
	if _car == null:
		return Vector3.ZERO
	var mark := _car.find_child(the_name, true, false) as Node3D
	if mark != null:
		return mark.global_position
	return _car.global_transform * _dna(dna_fallback)


func _camera_dest() -> Vector3:
	return _camera_global("trolley_cam", Vector3(-35.0, 0.0, 8.0))


func _camera_look() -> Vector3:
	var mark := _car.find_child("trolley_cam_look", true, false) as Node3D if _car != null else null
	if mark != null:
		return mark.global_position
	var seat := _car.find_child("trolley_seat", true, false) as Node3D if _car != null else null
	if _y_up_car() and seat != null:
		return seat.global_position + Vector3(0.0, 0.8, 0.0)
	return _camera_global("trolley_cam_look", Vector3(0.0, 0.0, 8.0))


func _camera_leave_pos() -> Vector3:
	if _y_up_car():
		var base := _camera_dest()
		return base + Vector3(0.0, 4.0, 0.0)
	return _car.global_transform * _dna(Vector3(0.0, 18.55, 3.75))


func _camera_leave_look() -> Vector3:
	if _y_up_car():
		return _camera_look()
	return _car.global_transform * _dna(Vector3(0.0, -4.0, 3.75))


func _board_global() -> Vector3:
	var mark := _car.find_child("trolley_board", true, false) as Node3D
	if mark != null:
		return mark.global_position
	return _car.global_transform * _dna(Vector3(-8.0, 0.0, 1.2))


func _board_reach() -> float:
	if _car != null and _car.has_meta("trolley_reach"):
		return float(_car.get_meta("trolley_reach"))
	return maxf(_REACH * _unit(), _REACH)


func _play(path: String) -> void:
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
