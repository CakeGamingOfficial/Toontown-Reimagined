extends Node

## DistributedFactoryElevatorExt. The front and side cars sit on the factory
## exterior. Boarding runs the normal elevator countdown, then the doors close
## and the toon teleports in at that entrance. The same car at the entrance rides
## back to the exterior.

const _MODEL := preload("res://assets/buildings/cog/elevator.glb")
const _INTERIOR := "res://scenes/cog_hq/sellbot_factory.tscn"
const _EXTERIOR := "res://scenes/cog_hq/sellbot_factory_exterior.tscn"
const MAKER := preload("res://scenes/cog_hq/factory_maker.gd")
const _YARD := preload("res://scenes/cog_hq/factory_yard.gd")
## The cars in the yard, in the order of the four Factories.
const _DOORS: Array[String] = ["FactoryFront", "FactorySide", "FactoryWire", "FactoryBody"]
const _SUMMARY := preload("res://scenes/battle/run_summary.gd")
const _MUSIC := "res://assets/buildings/cog/audio/tt_elevator.ogg"
const _OPEN_SFX := "res://assets/buildings/cog/audio/elevator_door_open.ogg"
const _CLOSE_SFX := "res://assets/buildings/cog/audio/elevator_door_close.ogg"
const _HOP_UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _HOP_DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _HOP_OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")

## ElevatorData for a normal elevator.
const _REACH := 5.0
const _COUNTDOWN := 15.0
const _CLOSE_TIME := 2.0
const _BOARD := 1.0
const _BOARD_RUN := 0.75
## Elevator.enterBoarding. Factory elevators leave reverseBoardingCamera off.
const _BOARD_CAM := 1.5
const _EXIT := 1.0
const _SLIDE := 3.5
const _SCALE := 1.05
const _HOP_W := 0.1804 * 20.0 * 0.15
const _HOP_H := 0.1137 * 11.0 * 0.15
## ElevatorPoints. Local Y points into the car. Four toons share the car.
const _SEATS: Array[Vector3] = [
	Vector3(-1.5, 5.0, 0.1), Vector3(1.5, 5.0, 0.1),
	Vector3(-2.5, 3.0, 0.1), Vector3(2.5, 3.0, 0.1),
]
const _OFF: Array[Vector3] = [
	Vector3(-1.5, -5.0, 0.1), Vector3(1.5, -5.0, 0.1),
	Vector3(-2.5, -7.0, 0.1), Vector3(2.5, -7.0, 0.1),
]
## setEntranceId. Panda (x, y, z, heading).
const _FRONT := Vector3(62.74, -85.31, 0.0)
const _FRONT_H := 2.0
const _SIDE := Vector3(-162.25, 26.43, 0.0)
const _SIDE_H := 269.0

static var trip := ""
static var entrance := 0
static var trip_id := 0
## The number the Factory is made from. -1 picks one on the way in, and 0 is the
## original map.
static var layout := -1
static var seat := 0

var _cars: Array[Node3D] = []
var _car: Node3D
var _phase := ""
var _age := 0.0
var _left := 0.0
var _seat := 0
var _ask_wait := 0.0
var _group_told := false
var _danger := false
var _declined := false
var _from := Vector3.ZERO
var _hop: TextureButton
var _clock: Label3D
var _music: AudioStreamPlayer
var _cue := ""
var _cam_from := Vector3.ZERO
var _look_from := Vector3.FORWARD
var _cam_blend := -1.0


## Which of the four Factories this is: Oil, Gear, Wire or Body.
static func kind() -> int:
	return MAKER.kind_of(layout)


static func zone() -> int:
	return 11500 + 100 * kind()


static func riding() -> bool:
	return trip != ""


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	var file := host.scene_file_path.get_file()
	if file != "sellbot_factory_exterior.tscn" and file != "sellbot_factory.tscn":
		return
	if host.get_node_or_null("FactoryElevators") != null:
		return
	var script := load("res://scenes/cog_hq/factory_elevator.gd") as GDScript
	var node := script.new() as Node
	node.name = "FactoryElevators"
	host.add_child(node)


## setFactoryInteriorZone uses how = teleportIn. The landing is the floor in
## front of the entrance car. The seat is inside the elevator.
static func arrival(host: Node, which: int, into_factory: bool) -> Dictionary:
	if into_factory:
		var the_car := _find(host, "FactoryExitFront" if which == 0 else "FactoryExitSide")
		if the_car == null:
			the_car = _find(host, "FactoryExitSide" if which == 0 else "FactoryExitFront")
		if the_car == null:
			return {}
		var the_out := -the_car.global_transform.basis.y
		the_out.y = 0.0
		return {
			"point": the_car.global_transform * _spot(seat),
			"heading": _heading(the_out),
		}
	var car := _find(host, _DOORS[clampi(which, 0, _DOORS.size() - 1)])
	if car == null:
		return {}
	var out := -car.global_transform.basis.y
	out.y = 0.0
	return {
		"point": car.global_transform * _spot(seat),
		"heading": _heading(out),
	}


static func _spot(which: int) -> Vector3:
	return _OFF[clampi(which, 0, _OFF.size() - 1)]


static func _seat_at(which: int) -> Vector3:
	return _SEATS[clampi(which, 0, _SEATS.size() - 1)]


func _ready() -> void:
	var host := get_parent()
	if host == null:
		return
	if host.scene_file_path.get_file() == "sellbot_factory.tscn":
		_interior(host)
	else:
		_exterior(host)
	_build_hop()
	_build_clock()


func _process(delta: float) -> void:
	_place_hop()
	_ask_wait = maxf(_ask_wait - delta, 0.0)
	if _phase == "left":
		return
	if _pulled_out():
		return
	if _phase == "":
		var joined := _accepted()
		if not joined.is_empty():
			_begin_board(joined["car"] as Node3D, int(joined["seat"]))
			return
		_offer()
		return
	_age += delta
	if _phase == "board":
		_step_board()
	elif _phase == "wait":
		_sync_wait()
	elif _phase == "close":
		_slide(clampf(_age / _CLOSE_TIME, 0.0, 1.0))
		_stand()
		if _age >= _CLOSE_TIME:
			_hold_depart()
	elif _phase == "hop":
		_show_clock(false)
		_step_hop()


func _exterior(host: Node) -> void:
	var geom := host.get_node_or_null("Geometry") as Node3D
	if geom == null:
		return
	_cars.append(_car_on(geom, "FactoryFront", _to_godot(_FRONT), _world_basis(_FRONT_H), true))
	_cars.append(_car_on(geom, "FactorySide", _to_godot(_SIDE), _world_basis(_SIDE_H), true))
	for index: int in [2, 3]:
		var car := _car_on(geom, _DOORS[index], _to_godot(_FRONT), _world_basis(_FRONT_H), true)
		_YARD.add_entrance(geom, _cars[0], car, -1.0 if index == 2 else 1.0)
		_cars.append(car)
	for index: int in _cars.size():
		_cars[index].set_meta("entrance", index)
		_YARD.add_sign(geom, _cars[index], geom.find_child("FactoryDoor%d" % index, true, false) as Node3D, MAKER.TITLES[index], index)


func _interior(host: Node) -> void:
	if host.has_meta("made_factory"):
		_made_car(host)
		return
	var front := _car_on(_find(host, "ZONE03"), "FactoryExitFront", Vector3.ZERO, _panda_basis(180.0), false)
	var side := _car_on(_find(host, "ZONE16"), "FactoryExitSide", Vector3.ZERO, _panda_basis(180.0), false)
	if front != null:
		front.set_meta("entrance", 0)
		_cars.append(front)
	if side != null:
		side.set_meta("entrance", 1)
		_cars.append(side)


## A made Factory has one way in, whichever door of the building it was.
func _made_car(host: Node) -> void:
	var made: Dictionary = host.get_meta("made_factory")
	var side := String((made["pieces"] as Array)[0]["id"]) == "side_entrance"
	var car := _car_on(_find(host, "ZONE16" if side else "ZONE03"), "FactoryExitSide" if side else "FactoryExitFront", Vector3.ZERO, _panda_basis(180.0), false)
	if car != null:
		car.set_meta("entrance", entrance)
		_cars.append(car)


func _car_on(parent: Node3D, car_name: String, pos: Vector3, basis: Basis, outside: bool) -> Node3D:
	if parent == null:
		return null
	var car := _MODEL.instantiate() as Node3D
	car.name = car_name
	parent.add_child(car)
	_drop_spin(car)
	car.position = pos
	car.basis = Basis(basis.x * _SCALE, basis.y * _SCALE, basis.z * _SCALE)
	_hide_named(car, "light_panel")
	_hide_named(car, "light_panel_frame")
	_remember_doors(car)
	car.set_meta("outside", outside)
	car.set_meta("ready", outside)
	return car


func _offer() -> void:
	if _danger:
		return
	var toon := _toon()
	if toon == null or bool(toon.call("battle_busy")) or _ask_wait > 0.0:
		return
	var here: Vector3 = toon.call("battle_point")
	for car in _cars:
		if car == null:
			continue
		_arm(car, here)
		if not bool(car.get_meta("ready")):
			continue
		if not bool(car.get_meta("outside")) and int(car.get_meta("entrance")) != entrance:
			continue
		if not _in_door(car, here):
			continue
		if bool(car.get_meta("outside")) and _declined:
			return
		_ask_wait = 0.4
		if bool(car.get_meta("outside")):
			var gate := BoardingParty.gate(toon, "sellbot_factory_exterior.tscn", int(car.get_meta("entrance")), _group_told)
			if gate < 1:
				_group_told = true
				return
			_group_told = false
			_confirm_in(car, "the %s" % MAKER.TITLES[int(car.get_meta("entrance"))])
			return
		_request_board(car)
		return
	_group_told = false
	_declined = false


func _confirm_in(car: Node3D, the_place: String) -> void:
	_danger = true
	var toon := _toon()
	var ok := true
	if toon != null and toon.has_method("confirm_danger"):
		ok = await toon.confirm_danger(the_place, int(car.get_meta("entrance")))
	_danger = false
	if not ok:
		_declined = true
		return
	if not is_inside_tree() or car == null:
		return
	toon = _toon()
	if toon == null:
		return
	var here: Vector3 = toon.call("battle_point")
	if not _in_door(car, here):
		return
	if BoardingParty.leading():
		BoardingParty.request("board", {"dest": int(car.get_meta("entrance"))})
		return
	_request_board(car)


## The arrival seat is inside the car. Ready flips once the toon has walked out.
func _arm(car: Node3D, here: Vector3) -> void:
	if bool(car.get_meta("outside")) or bool(car.get_meta("ready")):
		return
	var local := car.global_transform.affine_inverse() * here
	if local.y < -6.0:
		car.set_meta("ready", true)


func _in_door(car: Node3D, here: Vector3) -> bool:
	if absf(here.y - car.global_position.y) > 6.0:
		return false
	var local := car.global_transform.affine_inverse() * here
	if bool(car.get_meta("outside")):
		return Vector2(local.x, local.y).length() < _REACH
	return absf(local.x) < 3.2 and local.y > -2.0 and local.y < 2.0


func _begin_board(car: Node3D, seat_index: int) -> void:
	var toon := _toon()
	if toon == null:
		return
	_car = car
	_seat = seat_index
	_phase = "board"
	_age = 0.0
	_cue = ""
	_from = BoardingParty.approach(toon, car.global_transform * _seat_at(seat_index))
	toon.call("hold_for_battle", true)
	_remember_cam()
	_slide(0.0)


func _step_board() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		_release()
		return
	var snap := _snap(_car)
	if str(snap.get("state", "")) == "closing":
		_begin_close()
		return
	if str(snap.get("state", "")) == "depart":
		_depart()
		return
	var seat_at: Vector3 = _car.global_transform * _seat_at(_seat)
	var toward := _heading(seat_at - _from)
	var face := toward
	if _age >= _BOARD * _BOARD_RUN:
		face = _heading(-_car.global_transform.basis.y)
	var blend := clampf(_age / _BOARD, 0.0, 1.0)
	toon.call("visit_friend", _from.lerp(seat_at, blend), face if _age >= _BOARD * _BOARD_RUN else toward)
	_animate(16.0 if _age < _BOARD * _BOARD_RUN else 0.0)
	_aim()
	if _age >= _BOARD:
		_phase = "wait"
		_age = 0.0
		_animate(0.0)
		if _hop != null:
			_hop.visible = true


func _begin_close() -> void:
	_phase = "close"
	_age = 0.0
	if _hop != null:
		_hop.visible = false
	_show_clock(false)
	_once("close", _CLOSE_SFX)
	_play_music()


## DistributedFactory.enterForemanReward sends the whole group out after the win.
func win_leave() -> void:
	var toon := _toon()
	var payload := {
		"trip": trip_id,
		"district": ToonNet.district_id(),
	}
	if toon != null:
		var hp: Vector2i = toon.call("battle_hp")
		payload["name"] = str(toon.call("battle_name"))
		payload["hp"] = hp.x
		payload["max"] = hp.y
	ToonNet.factory_act("leave", payload)


func _depart() -> void:
	if _phase == "left" or _car == null:
		return
	var snap := _snap(_car)
	var mine := _listed(snap)
	var outside := bool(_car.get_meta("outside"))
	# Walking out does not finish the factory. The foreman battle does.
	trip = "in" if outside else "out"
	entrance = int(_car.get_meta("entrance"))
	if outside:
		trip_id = int(snap.get("trip", 0))
		layout = int(snap.get("layout", 0))
		_SUMMARY.start(MAKER.TITLES[MAKER.kind_of(layout)])
	else:
		trip_id = 0
		layout = -1
	if not mine.is_empty():
		seat = int(mine.get("seat", 0))
	_phase = "left"
	ToonLoading.change_to(_INTERIOR if outside else _EXTERIOR)


func _hop_off() -> void:
	if _phase != "wait" or _car == null:
		return
	var action := "hop" if bool(_car.get_meta("outside")) else "exit_hop"
	ToonNet.factory_act(action, {
		"district": ToonNet.district_id(),
		"entrance": int(_car.get_meta("entrance")),
		"trip": trip_id,
	})
	_phase = "hop"
	_age = 0.0
	_from = _toon().call("battle_point") if _toon() != null else Vector3.ZERO
	if _hop != null:
		_hop.visible = false
	_show_clock(false)
	_once("open", _OPEN_SFX)


func _step_hop() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		_release()
		return
	var dest: Vector3 = _car.global_transform * _spot(_seat)
	var face := _heading(-_car.global_transform.basis.y)
	var blend := clampf(_age / _EXIT, 0.0, 1.0)
	toon.call("visit_friend", _from.lerp(dest, blend), face)
	_animate(16.0 if blend < 1.0 else 0.0)
	_aim()
	if _age >= _EXIT:
		_car.set_meta("ready", true)
		_release()


func _stand() -> void:
	if _car == null:
		return
	var toon := _toon()
	if toon == null:
		return
	var face := _heading(-_car.global_transform.basis.y)
	toon.call("visit_friend", _car.global_transform * _seat_at(_seat), face)
	_animate(0.0)
	_aim()


func _sync_wait() -> void:
	if _car == null:
		_release()
		return
	var snap := _snap(_car)
	_left = float(snap.get("left", 0.0))
	var state := str(snap.get("state", "open"))
	if state == "closing":
		_begin_close()
		return
	if state == "depart":
		_depart()
		return
	if _listed(snap).is_empty():
		_release()
		return
	_show_clock(true)
	_stand()
	if _hop != null:
		_hop.visible = true


func _hold_depart() -> void:
	_stand()
	if _car == null:
		return
	if str(_snap(_car).get("state", "")) == "depart":
		_depart()


## The factory is won. The Toon jumps into its hole, and then it is outside.
func _drop_out() -> void:
	_phase = "hole"
	var toon := _toon()
	if toon != null and toon.has_method("leave_by_hole"):
		await toon.call("leave_by_hole")
		if not is_inside_tree():
			return
	_depart()


func _pulled_out() -> bool:
	for car in _cars:
		if car == null:
			continue
		if not bool(car.get_meta("outside")) and int(car.get_meta("entrance")) != entrance:
			continue
		var snap := _snap(car)
		if str(snap.get("state", "")) != "depart":
			continue
		if _listed(snap).is_empty():
			continue
		_car = car
		if bool(car.get_meta("outside")):
			_depart()
		else:
			_drop_out()
		return true
	return false


func _accepted() -> Dictionary:
	for car in _cars:
		if car == null:
			continue
		if not bool(car.get_meta("outside")) and int(car.get_meta("entrance")) != entrance:
			continue
		var snap := _snap(car)
		var state := str(snap.get("state", ""))
		if state != "open" and state != "boarding":
			continue
		var mine := _listed(snap)
		if mine.is_empty():
			continue
		return {"car": car, "seat": int(mine.get("seat", 0))}
	return {}


func _request_board(car: Node3D) -> void:
	var toon := _toon()
	if toon == null:
		return
	var hp: Vector2i = toon.call("battle_hp")
	var action := "board" if bool(car.get_meta("outside")) else "exit_board"
	ToonNet.factory_act(action, {
		"district": ToonNet.district_id(),
		"entrance": int(car.get_meta("entrance")),
		"trip": trip_id,
		"name": str(toon.call("battle_name")),
		"hp": hp.x,
		"max": hp.y,
	})


func _snap(car: Node3D) -> Dictionary:
	if car == null:
		return {}
	return ToonNet.latest(_channel(car))


func _channel(car: Node3D) -> String:
	if bool(car.get_meta("outside")):
		return "factory-car:%d:%d" % [ToonNet.district_id(), int(car.get_meta("entrance"))]
	return "factory-out:%d" % trip_id


func _listed(snap: Dictionary) -> Dictionary:
	var me := ToonNet.peer_id()
	for item in snap.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == me:
			return item
	return {}


func _release() -> void:
	_phase = ""
	_car = null
	_show_clock(false)
	if _hop != null:
		_hop.visible = false
	_quiet()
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


## Elevator.enterBoarding. Parent the shot to the car and ease to (0, -16, 5.5)
## over 1.5 seconds. Heading 0 looks along local +Y, into the open doors.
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
	_look_from = _cam_from - camera.global_basis.z * 12.0


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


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
	# TextNode keeps the baseline on (0, 2, 7.5). Bottom alignment parks the
	# descent there instead, so the digits rise into the top of the frame.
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
	var stream := ToonAudio.stream(_MUSIC)
	if stream == null:
		return
	if _music == null:
		_music = ToonAudio.music_player()
		_music.name = "ElevatorMusic"
		add_child(_music)
	_music.stream = stream
	_music.volume_db = linear_to_db(0.8)
	_music.play()


func _quiet() -> void:
	if _music != null:
		_music.stop()


func _once(token: String, path: String) -> void:
	if _cue == token:
		return
	_cue = token
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player := ToonAudio.effect_player()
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


func _hide_named(node: Node, piece: String) -> void:
	if str(node.name) == piece or str(node.name).begins_with(piece + "@"):
		if node is Node3D:
			(node as Node3D).visible = false
	for child in node.get_children():
		_hide_named(child, piece)


static func _panda_basis(heading: float) -> Basis:
	var yaw := deg_to_rad(heading)
	return Basis(
		Vector3(cos(yaw), -sin(yaw), 0.0),
		Vector3(-sin(yaw), cos(yaw), 0.0),
		Vector3(0.0, 0.0, 1.0)
	)


static func _world_basis(heading: float) -> Basis:
	var panda := _panda_basis(heading)
	return Basis(_to_godot(panda.x), _to_godot(panda.y), _to_godot(panda.z))


static func _to_godot(panda: Vector3) -> Vector3:
	return Vector3(panda.x, panda.z, -panda.y)


static func _heading(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))


static func _find(node: Node, node_name: String) -> Node3D:
	if node == null:
		return null
	if node is Node3D and str(node.name) == node_name:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, node_name)
		if found != null:
			return found
	return null
