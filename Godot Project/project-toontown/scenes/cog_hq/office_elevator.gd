extends Node

## DistributedLawOfficeElevatorExt. Offices A through D stand on the D.A. lobby
## markers. The car at the end of a floor rides to the next floor, and the last
## floor returns to the lobby.

const _RUN := preload("res://scenes/cog_hq/office_run.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _OFFICE := "res://scenes/cog_hq/lawbot_office.tscn"
const _LOBBY := "res://scenes/cog_hq/lawbot_da_lobby.tscn"
const _SUMMARY := preload("res://scenes/battle/run_summary.gd")
const _MUSIC := "res://assets/buildings/cog/audio/tt_elevator.ogg"
const _OPEN_SFX := "res://assets/buildings/cog/audio/elevator_door_open.ogg"
const _CLOSE_SFX := "res://assets/buildings/cog/audio/elevator_door_close.ogg"
const _HOP_UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _HOP_DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _HOP_OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")

const _REACH := 5.0
const _COUNTDOWN := 15.0
const _CLOSE_TIME := 2.0
## How long the closed car waits for the server to say which trip this is.
const _ANSWER := 5.0
const _BOARD := 1.0
const _BOARD_RUN := 0.75
const _BOARD_CAM := 1.5
const _EXIT := 1.0
const _SLIDE := 3.5
const _HOP_W := 0.1804 * 20.0 * 0.15
const _HOP_H := 0.1137 * 11.0 * 0.15
## ElevatorPoints. Four toons share the car.
const _PLACES: Array[Vector3] = [
	Vector3(-1.5, 5.0, 0.1), Vector3(1.5, 5.0, 0.1),
	Vector3(-2.5, 3.0, 0.1), Vector3(2.5, 3.0, 0.1),
]
const _JUMP := Vector3(-1.5, -5.0, 0.1)
const _NAMES: PackedStringArray = ["LAWBOT A OFFICE", "LAWBOT B OFFICE", "LAWBOT C OFFICE", "LAWBOT D OFFICE"]

var _cars: Array[Node3D] = []
var _car: Node3D
var _phase := ""
var _age := 0.0
var _left := 0.0
var _from := Vector3.ZERO
var _hop: TextureButton
var _clock: Label3D
var _music: AudioStreamPlayer
var _cam_from := Vector3.ZERO
var _look_from := Vector3.FORWARD
var _cam_blend := -1.0
var _warned := false
var _danger := false
var _declined := false
var _group_told := false
var _pulled := 0
## The Protobot HQ doors take these over. They are a trip of another kind.
var _kind := "office"
var _lobby_file := "lawbot_da_lobby.tscn"
var _called := "this office"
var _count_from := _COUNTDOWN


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	var file := host.scene_file_path.get_file()
	if file != "lawbot_da_lobby.tscn" and file != "lawbot_office.tscn":
		return
	if host.get_node_or_null("OfficeElevators") != null:
		return
	var script := load("res://scenes/cog_hq/office_elevator.gd") as GDScript
	var node := script.new() as Node
	node.name = "OfficeElevators"
	host.add_child(node)


static func arrival(host: Node, into_office: bool) -> Dictionary:
	if into_office:
		var spawn := _find(host, "OfficeSpawn")
		if spawn == null:
			return {}
		var forward := spawn.global_transform.basis.y
		forward.y = 0.0
		return {"point": spawn.global_position, "heading": _heading(forward)}
	var car := _find(host, "OfficeCar%d" % _RUN.office)
	if car == null:
		return {}
	var out := -car.global_transform.basis.y
	out.y = 0.0
	return {"point": car.global_transform * _JUMP, "heading": _heading(out)}


func _ready() -> void:
	var host := get_parent()
	if host == null:
		return
	if host.scene_file_path.get_file() == "lawbot_office.tscn":
		_floor_cars(host)
	else:
		_lobby_cars(host)
	_build_hop()
	_build_clock()


func _process(delta: float) -> void:
	_place_hop()
	if _phase == "":
		var due := BoardingParty.take_pull(_pulled)
		if not due.is_empty():
			_pulled = int(due.get("token", 0))
			_board_office(int(due.get("dest", 0)))
			return
		_offer()
		return
	_age += delta
	if _phase == "board":
		_step_board()
	elif _phase == "wait":
		_left = maxf(_left - delta, 0.0)
		if _car != null and bool(_car.get_meta("outside")):
			_left = _TRIPS.seconds_left(_kind, int(_car.get_meta("office", 0)), _left)
		_show_clock(true)
		_stand()
		if _left <= 0.0:
			_begin_close()
	elif _phase == "close":
		_slide(clampf(_age / _CLOSE_TIME, 0.0, 1.0))
		_stand()
		if _age >= _CLOSE_TIME:
			_depart()
	elif _phase == "hop":
		_show_clock(false)
		_step_hop()


func _lobby_cars(host: Node) -> void:
	var model_path := str(_RUN.book().get("elevators", {}).get("lobby", ""))
	if model_path.is_empty() or not FileAccess.file_exists(model_path):
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		return
	var geom := host.get_node_or_null("Geometry") as Node3D
	if geom == null:
		return
	for index in 4:
		var origin := _find(geom, "elevator_origin_%d" % index)
		if origin == null:
			continue
		var car := packed.instantiate() as Node3D
		car.name = "OfficeCar%d" % index
		origin.add_child(car)
		_drop_spin(car)
		_remember_doors(car)
		car.set_meta("outside", true)
		car.set_meta("ready", true)
		car.set_meta("office", index)
		car.set_meta("exit", false)
		_cars.append(car)
		_sign(geom, index)


func _floor_cars(host: Node) -> void:
	var model_path := str(_RUN.book().get("elevators", {}).get("floor", ""))
	if model_path.is_empty() or not FileAccess.file_exists(model_path):
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		return
	var rooms: Dictionary = _RUN.book().get("rooms", {})
	for child in host.get_children():
		if not str(child.name).begins_with("Piece"):
			continue
		var piece := child as Node3D
		if piece == null:
			continue
		var spec: Variant = rooms.get(str(int(piece.get_meta("room", 0))), {})
		if not (spec is Dictionary):
			continue
		for ent in (spec as Dictionary).get("entities", []):
			if not (ent is Dictionary) or str((ent as Dictionary).get("type", "")) != "elevatorMarker":
				continue
			var marker := _find(piece, "ent-%d" % int((ent as Dictionary).get("id", 0)))
			if marker == null:
				continue
			var car := packed.instantiate() as Node3D
			car.name = "OfficeFloorCar"
			marker.add_child(car)
			_drop_spin(car)
			_remember_doors(car)
			car.set_meta("outside", false)
			car.set_meta("ready", false)
			car.set_meta("office", _RUN.office)
			car.set_meta("exit", true)
			_cars.append(car)


func _sign(geom: Node, index: int) -> void:
	var origin := _find(geom, "elevator_signorigin_%d" % index) as Node3D
	if origin == null:
		return
	# DistributedLawOfficeElevatorExt paints the suit-font name on the frame,
	# at elevator_signorigin. That locator is still Panda: Z is up.
	var label := Label3D.new()
	label.text = _NAMES[index]
	label.font = ToonGui.suit_font()
	label.font_size = 100
	label.pixel_size = 0.02
	label.modulate = Color(0.87, 0.87, 0.87, 1.0)
	label.outline_size = 0
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.width = 0.0
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The name is a decal on the elevator plate. Depth write is off in the
	# original, because the plate is the same surface and would hide the letters.
	label.no_depth_test = true
	origin.add_child(label)
	# The locator's Y points through the plate into the car. The lobby is the
	# other side, and that is the face the letters have to show.
	var toward := -origin.global_basis.y
	var up := origin.global_basis.z
	if toward.length_squared() < 0.0001 or up.length_squared() < 0.0001:
		return
	toward = toward.normalized()
	up = up.normalized()
	var right := up.cross(toward).normalized()
	up = toward.cross(right)
	label.global_basis = Basis(right, up, toward)
	label.global_position = origin.global_position + toward * 0.35
	preload("res://scenes/cog_hq/facility_rank.gd").hang(geom, "lawbot_da_lobby.tscn", index, 7.0, label.global_transform, Vector3(0.0, 2.55, 1.6))


func _offer() -> void:
	if _danger:
		return
	var toon := _toon()
	if toon == null or bool(toon.call("battle_busy")):
		return
	var here: Vector3 = toon.call("battle_point")
	for car in _cars:
		if car == null:
			continue
		_arm(car, here)
		if not bool(car.get_meta("ready")):
			continue
		if not _in_door(car, here):
			continue
		if bool(car.get_meta("outside")):
			var office := int(car.get_meta("office", 0))
			var gate := BoardingParty.gate(toon, _lobby_file, office, _group_told)
			if gate < 1:
				_group_told = true
				return
			_group_told = false
		elif not _floor_open():
			return
		if _deeper(car) and _declined:
			return
		if _deeper(car):
			_confirm_in(car, _called)
			return
		_warned = false
		_begin_board(car)
		return
	_group_told = false
	_declined = false


func _deeper(car: Node3D) -> bool:
	if bool(car.get_meta("outside")):
		return true
	return _RUN.has_next()


func _confirm_in(car: Node3D, the_place: String) -> void:
	_danger = true
	var toon := _toon()
	var ok := true
	if toon != null and toon.has_method("confirm_danger"):
		ok = await toon.confirm_danger(the_place, int(car.get_meta("office", 0)) if bool(car.get_meta("outside")) else -1)
	_danger = false
	if not ok:
		_declined = true
		return
	if not is_inside_tree() or car == null or _toon() == null:
		return
	if bool(car.get_meta("outside")) and BoardingParty.leading():
		BoardingParty.request("board", {"dest": int(car.get_meta("office", 0))})
		return
	_warned = false
	_begin_board(car)


func _floor_open() -> bool:
	var cogs := get_parent().get_node_or_null("StreetSuits")
	if cogs != null and cogs.has_method("floor_clear"):
		return bool(cogs.call("floor_clear"))
	return true


func _arm(car: Node3D, here: Vector3) -> void:
	if bool(car.get_meta("outside")) or bool(car.get_meta("ready")):
		return
	var local := car.global_transform.affine_inverse() * here
	if local.y < -6.0:
		car.set_meta("ready", true)


func _in_door(car: Node3D, here: Vector3) -> bool:
	if absf(here.y - car.global_position.y) > 8.0:
		return false
	var local := car.global_transform.affine_inverse() * here
	if bool(car.get_meta("outside")):
		return Vector2(local.x, local.y).length() < _REACH
	return absf(local.x) < 3.2 and local.y > -2.0 and local.y < 2.0


func _board_office(index: int) -> void:
	for car in _cars:
		if car != null and bool(car.get_meta("outside")) and int(car.get_meta("office", -1)) == index:
			_begin_board(car)
			return


func _begin_board(car: Node3D) -> void:
	var toon := _toon()
	if toon == null:
		return
	_car = car
	_phase = "board"
	_age = 0.0
	_from = BoardingParty.approach(toon, car.global_transform * _seat())
	toon.call("hold_for_battle", true)
	if bool(car.get_meta("outside")):
		_TRIPS.seat(_kind, int(car.get_meta("office", 0)))
	_remember_cam()
	_slide(0.0)


func _step_board() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		_release()
		return
	var seat: Vector3 = _car.global_transform * _seat()
	var toward := _heading(seat - _from)
	var face := toward
	if _age >= _BOARD * _BOARD_RUN:
		face = _heading(-_car.global_transform.basis.y)
	var blend := clampf(_age / _BOARD, 0.0, 1.0)
	toon.call("visit_friend", _from.lerp(seat, blend), face if _age >= _BOARD * _BOARD_RUN else toward)
	_animate(16.0 if _age < _BOARD * _BOARD_RUN else 0.0)
	_aim()
	if _age >= _BOARD:
		_phase = "wait"
		_age = 0.0
		_left = _count_from
		_animate(0.0)
		if _hop != null:
			_hop.visible = true


func _begin_close() -> void:
	_phase = "close"
	_age = 0.0
	if _hop != null:
		_hop.visible = false
	_show_clock(false)
	_once(_CLOSE_SFX)
	_play_music()


func _depart() -> void:
	if _car == null:
		_release()
		return
	var outside := bool(_car.get_meta("outside"))
	if outside:
		var which := int(_car.get_meta("office", 0))
		var seat := _TRIPS.seated("office", which)
		if seat.is_empty() and _age < _CLOSE_TIME + _ANSWER:
			return
		_phase = "gone"
		if seat.is_empty():
			_RUN.begin(which)
		else:
			_RUN.begin_at(which, int(seat["layout"]))
		var office_names: PackedStringArray = ["Lawbot A Office", "Lawbot B Office", "Lawbot C Office", "Lawbot D Office"]
		_SUMMARY.start(office_names[_RUN.office])
		ToonLoading.change_to(_OFFICE)
		return
	_phase = "gone"
	if _RUN.has_next():
		_RUN.advance()
		ToonLoading.change_to(_OFFICE)
		return
	_RUN.trip = "out"
	await _SUMMARY.present()
	ToonLoading.change_to(_LOBBY)


func win_leave() -> void:
	if _phase == "gone":
		return
	_phase = "gone"
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null:
		await toon.call("leave_by_hole")
		if not is_inside_tree():
			return
	_RUN.trip = "out"
	ToonLoading.change_to(_LOBBY)


func _hop_off() -> void:
	if _phase != "wait":
		return
	_phase = "hop"
	_age = 0.0
	if _car != null and bool(_car.get_meta("outside")):
		_TRIPS.unseat()
	_from = _toon().call("battle_point") if _toon() != null else Vector3.ZERO
	if _hop != null:
		_hop.visible = false
	_show_clock(false)
	_once(_OPEN_SFX)


func _step_hop() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		_release()
		return
	var dest: Vector3 = _car.global_transform * _JUMP
	var face := _heading(-_car.global_transform.basis.y)
	var blend := clampf(_age / _EXIT, 0.0, 1.0)
	toon.call("visit_friend", _from.lerp(dest, blend), face)
	_animate(16.0 if blend < 1.0 else 0.0)
	_aim()
	if _age >= _EXIT:
		_car.set_meta("ready", true)
		_release()


func _seat() -> Vector3:
	return _PLACES[_TRIPS.spot() % _PLACES.size()]


func _stand() -> void:
	if _car == null:
		return
	var toon := _toon()
	if toon == null:
		return
	var face := _heading(-_car.global_transform.basis.y)
	toon.call("visit_friend", _car.global_transform * _seat(), face)
	_animate(0.0)
	_aim()


func _release() -> void:
	_phase = ""
	_car = null
	_show_clock(false)
	if _hop != null:
		_hop.visible = false
	if _music != null:
		_music.stop()
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", false)


func _slide(closed: float) -> void:
	if _car == null:
		return
	var amount := _SLIDE * clampf(closed, 0.0, 1.0)
	for door_name in ["left-door", "left_door", "right-door", "right_door"]:
		var door := _find(_car, door_name)
		if door == null or not door.has_meta("open_x"):
			continue
		var the_sign := -1.0 if door_name.begins_with("right") else 1.0
		door.position.x = float(door.get_meta("open_x")) + the_sign * amount


func _remember_doors(car: Node) -> void:
	for door_name in ["left-door", "left_door", "right-door", "right_door"]:
		var door := _find(car, door_name)
		if door != null:
			door.set_meta("open_x", door.position.x)


## The other players are told too. Without that they keep seeing the last thing
## the toon did, which is running in.
func _animate(speed: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.call("walk_held", speed, get_process_delta_time())


func _aim() -> void:
	if _car == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var dest: Vector3 = _car.global_transform * Vector3(0.0, -16.0, 5.5)
	var look: Vector3 = _car.global_transform * Vector3(0.0, 0.0, 5.5)
	_cam_blend = minf(_cam_blend + get_process_delta_time() / _BOARD_CAM, 1.0)
	var blend := clampf(_cam_blend, 0.0, 1.0)
	camera.global_position = _cam_from.lerp(dest, blend)
	var focus := _look_from.lerp(look, blend)
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func _remember_cam() -> void:
	_cam_blend = 0.0
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_cam_from = Vector3.ZERO
		_look_from = Vector3.FORWARD
		return
	_cam_from = camera.global_position
	_look_from = _cam_from + (-camera.global_transform.basis.z) * 4.0


func _show_clock(show: bool) -> void:
	if _clock == null or _car == null:
		return
	if not show:
		_clock.visible = false
		return
	var face := -_car.global_transform.basis.y
	face.y = 0.0
	if face.length_squared() < 0.0001:
		face = Vector3.FORWARD
	face = face.normalized()
	var right := Vector3.UP.cross(face).normalized()
	var at: Vector3 = _car.global_transform * Vector3(0.0, 2.0, 7.5)
	_clock.global_transform = Transform3D(Basis(right, Vector3.UP, face).orthonormalized(), at)
	var text := str(ceili(_left) if _left > 0.0 else 0)
	if _clock.text != text:
		_clock.text = text
	_clock.visible = true


func _build_hop() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ElevatorHop"
	layer.layer = 30
	add_child(layer)
	_hop = TextureButton.new()
	_hop.name = "HopOff"
	_hop.texture_normal = _HOP_UP
	_hop.texture_pressed = _HOP_DN
	_hop.texture_hover = _HOP_OVER
	_hop.ignore_texture_size = true
	_hop.stretch_mode = TextureButton.STRETCH_SCALE
	_hop.focus_mode = Control.FOCUS_NONE
	_hop.visible = false
	_hop.self_modulate = Color(0.5, 0.5, 0.5, 1.0)
	_hop.pressed.connect(_hop_off)
	ToonGui.button_sounds(_hop)
	var caption := Label.new()
	caption.text = "Hop off"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.modulate = Color(2.0, 2.0, 2.0, 1.0)
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hop.add_child(caption)
	layer.add_child(_hop)


func _build_clock() -> void:
	_clock = Label3D.new()
	_clock.name = "Clock"
	_clock.font = ToonGui.sign_font()
	_clock.font_size = 110
	_clock.pixel_size = 2.0 / 110.0
	_clock.modulate = Color(0.5, 0.5, 0.5, 1.0)
	_clock.outline_size = 0
	_clock.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_clock.offset = Vector2(0.0, -_clock.font.get_descent(_clock.font_size))
	_clock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clock.visible = false
	add_child(_clock)


func _place_hop() -> void:
	if _hop == null or not _hop.visible:
		return
	var view := get_viewport().get_visible_rect().size
	ToonGui.place(_hop, view, 0.0, 0.8, _HOP_W, _HOP_H)
	var caption := _hop.get_child(0) as Label
	if caption != null:
		ToonGui.style_label(caption, Color(0.9, 0.9, 0.9), maxi(int(round(0.12 * view.y * 0.5)), 8), Color(0, 0, 0, 0), 0)


func _play_music() -> void:
	var stream := ToonAudio.stream(_MUSIC) as AudioStreamOggVorbis
	if stream == null:
		return
	if _music == null:
		_music = AudioStreamPlayer.new()
		_music.name = "ElevatorMusic"
		add_child(_music)
	_music.stream = stream
	_music.play()


func _once(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _drop_spin(root: Node3D) -> void:
	for child in root.get_children():
		if not (child is Node3D):
			continue
		var body := child as Node3D
		var basis := body.basis
		var z_up := basis.x.distance_to(Vector3(1, 0, 0)) < 0.02
		z_up = z_up and basis.y.distance_to(Vector3(0, 0, -1)) < 0.02
		z_up = z_up and basis.z.distance_to(Vector3(0, 1, 0)) < 0.02
		if z_up:
			body.basis = Basis.IDENTITY
		return


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


static func _LAFF(index: int) -> int:
	var mins: PackedInt32Array = [0, 81, 86, 96]
	return mins[clampi(index, 0, 3)]


static func _heading(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))


static func _find(node: Node, node_name: String) -> Node3D:
	if node == null:
		return null
	if node is Node3D and (str(node.name) == node_name or str(node.name).begins_with(node_name + "@")):
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, node_name)
		if found != null:
			return found
	return null
