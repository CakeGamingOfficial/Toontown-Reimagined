extends Node

## DistributedBossElevator. The lobby elevator boards only when the department
## promotion meter is full. The countdown is ElevatorData for the V.P., C.F.O.,
## C.J., and C.E.O. cars: 30 seconds.

const _VP_ELEVATOR := "res://assets/cog_hq/cog_hq_elevator.glb"
const _SLIDE := "res://assets/cog_hq/audio/CHQ_FACT_door_open_sliding.ogg"
const _FINAL := "res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg"
const _REACH := 7.5
const _COUNTDOWN := 30.0
const _CLOSE_TIME := 4.0
const _BOARD := 1.0
const _BOARD_RUN := 0.75
const _BOARD_CAM := 1.5
const _EXIT := 1.0
## ElevatorData width for the V.P. car. Open is the exported rest pose.
const _WIDTH := 11.5
## CollisionSphere(0, 5, 0, collRadius) and BigElevatorPoints[0] / JumpOutOffsets[0].
const _SPHERE := Vector3(0.0, 5.0, 0.0)
## BigElevatorPoints.
const _PLACES: Array[Vector3] = [
	Vector3(-2.5, 9.0, 0.1), Vector3(2.5, 9.0, 0.1), Vector3(-8.0, 9.0, 0.1), Vector3(8.0, 9.0, 0.1),
	Vector3(-2.5, 4.0, 0.1), Vector3(2.5, 4.0, 0.1), Vector3(-8.0, 4.0, 0.1), Vector3(8.0, 4.0, 0.1),
]
## In front of a doorway with no car: how far across, and how far out.
const _DOOR_PLACES: Array[Vector2] = [
	Vector2(-1.5, 4.0), Vector2(1.5, 4.0), Vector2(-4.5, 4.0), Vector2(4.5, 4.0),
	Vector2(-1.5, 7.0), Vector2(1.5, 7.0), Vector2(-4.5, 7.0), Vector2(4.5, 7.0),
]
const _JUMP := Vector3(-1.5, -5.0, 0.0)
const _HOP_W := 0.1804 * 20.0 * 0.15
const _HOP_H := 0.1137 * 11.0 * 0.15
const _HOP_UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _HOP_DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _HOP_OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")
const _REJECT := "You cannot board this elevator until you have earned a promotion."

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _ROOMS := {
	"sellbot_lobby.tscn": {"boss": "res://scenes/cog_hq/sellbot_vp.tscn", "dept": 3, "marker": "elevator_locator"},
	"cashbot_lobby.tscn": {"boss": "res://scenes/cog_hq/cashbot_cfo.tscn", "dept": 2, "marker": "elevator_locator"},
	"lawbot_lobby.tscn": {"boss": "res://scenes/cog_hq/lawbot_cj.tscn", "dept": 1, "marker": "elevator_locator"},
	"bossbot_lobby.tscn": {"boss": "res://scenes/cog_hq/bossbot_ceo.tscn", "dept": 0, "marker": "elevator_locator"},
}

static var trip := ""

var _dept := 0
var _boss := ""
var _door: Node3D
var _car: Node3D
var _left := 0.0
var _boarding := false
var _phase := ""
var _age := 0.0
var _from := Vector3.ZERO
var _away := false
var _refused := false
var _group_told := false
var _danger := false
var _pulled := 0
var _cue := ""
var _cam_from := Vector3.ZERO
var _look_from := Vector3.FORWARD
var _cam_blend := 0.0
var _hop: TextureButton
var _note: Label
var _clock: Label3D


## DistributedVPElevator.setupElevator. The car is parented to elevator_locator
## and turned 180. The locator is still in the lobby's panda axes.
static func place_car(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	if host.scene_file_path.get_file() != "sellbot_lobby.tscn":
		return
	if host.find_child("VpElevator", true, false) != null:
		return
	var locator := host.find_child("elevator_locator", true, false) as Node3D
	if locator == null:
		return
	var packed := load(_VP_ELEVATOR) as PackedScene
	if packed == null:
		return
	var car := packed.instantiate() as Node3D
	if car == null:
		return
	car.name = "VpElevator"
	locator.add_child(car)
	car.basis = Basis(Vector3(-1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1))
	car.position = Vector3.ZERO
	_hide_frame(car)


static func _hide_frame(node: Node) -> void:
	var called := str(node.name)
	if called == "big_frame" or called.begins_with("big_frame@"):
		if node is Node3D:
			(node as Node3D).visible = false
	for child in node.get_children():
		_hide_frame(child)


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	var file := host.scene_file_path.get_file()
	if not _ROOMS.has(file) or host.get_node_or_null("BossGate") != null:
		return
	var node := (load("res://scenes/cog_hq/boss_gate.gd") as GDScript).new() as Node
	node.name = "BossGate"
	host.add_child(node)


static func arrival(host: Node) -> Dictionary:
	var gate := host.get_node_or_null("BossGate")
	if gate == null or not gate.has_method("drop"):
		return {}
	return gate.call("drop")


func drop() -> Dictionary:
	if _door == null:
		return {}
	var forward := -_door.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		# The markers keep panda's axes, and the room is behind them. Only the
		# V.P.'s is turned round.
		forward = _door.global_transform.basis.y * (1.0 if _car != null else -1.0)
		forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3(0, 0, 1)
	forward = forward.normalized()
	return {"point": _door.global_position + forward * 6.0 + Vector3(0, 0.4, 0), "heading": _heading(forward)}


func _ready() -> void:
	var host := get_parent()
	if host == null:
		return
	var room: Dictionary = _ROOMS.get(host.scene_file_path.get_file(), {})
	_dept = int(room.get("dept", 0))
	_boss = String(room.get("boss", ""))
	_car = host.find_child("VpElevator", true, false) as Node3D
	_door = _find(host, String(room.get("marker", "")))
	if _door == null:
		_door = _find_any(host, ["elevator_locator", "LBElevator1", "elevator", "door_origin_0"])
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_note = Label.new()
	_note.visible = false
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_note.position = Vector2(-220, 80)
	_note.size = Vector2(440, 48)
	layer.add_child(_note)
	_hop = TextureButton.new()
	_hop.texture_normal = _HOP_UP
	_hop.texture_pressed = _HOP_DN
	_hop.texture_hover = _HOP_OVER
	_hop.ignore_texture_size = true
	_hop.stretch_mode = TextureButton.STRETCH_SCALE
	_hop.visible = false
	_hop.pressed.connect(_board)
	layer.add_child(_hop)
	var caption := Label.new()
	caption.text = "Hop off" if _car != null else "Board"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hop.add_child(caption)
	if _car != null:
		_hop.self_modulate = Color(0.5, 0.5, 0.5, 1.0)
		_hop.focus_mode = Control.FOCUS_NONE
		_hop.pressed.disconnect(_board)
		_hop.pressed.connect(_hop_off)
		ToonGui.button_sounds(_hop)
		caption.modulate = Color(2.0, 2.0, 2.0, 1.0)
		_build_clock()
	ToonGui.style_label(caption, Color.WHITE, 16, Color(0, 0, 0, 0), 0)
	ToonGui.style_label(_note, Color(1, 0.95, 0.7), 18, Color(0.15, 0.05, 0.2), 4)


func _process(delta: float) -> void:
	if _boss == "":
		return
	if _car != null:
		_ride(delta)
		return
	if _door == null:
		return
	if _line_up(delta):
		return
	var body := _body()
	var close := body != null and body.global_position.distance_to(_door.global_position) <= _REACH
	if not close:
		if _boarding:
			_TRIPS.unseat()
		_boarding = false
		_left = 0.0
		_hop.visible = false
		_note.visible = false
		return
	_hop.visible = not _boarding
	_note.visible = true
	if _boarding:
		_left = _TRIPS.seconds_left(_kind(), 0, _left - delta)
		_note.text = "The elevator leaves in %d..." % ceili(_left)
		if _left <= 0.0:
			_depart()
	else:
		_note.text = "Board the elevator"
	_place_hop()


## Walking into the open car starts the countdown. The digits sit on the frame.
func _ride(delta: float) -> void:
	_place_hop()
	if _phase == "":
		var due := BoardingParty.take_pull(_pulled)
		if not due.is_empty():
			_pulled = int(due.get("token", 0))
			_start_board()
			return
		_offer()
		return
	_age += delta
	if _phase == "board" or _phase == "wait":
		_left = _TRIPS.seconds_left(_kind(), 0, maxf(_left - delta, 0.0))
		_show_clock(true)
		if _hop != null:
			_hop.visible = true
		if _phase == "board":
			_step_board()
		else:
			_stand()
		if _left <= 0.0:
			_begin_close()
	elif _phase == "close":
		_show_clock(false)
		if _hop != null:
			_hop.visible = false
		_slide(clampf(_age / _CLOSE_TIME, 0.0, 1.0))
		_stand()
		_once("close", _SLIDE)
		if _age >= _CLOSE_TIME:
			_once("shut", _FINAL)
			_depart()
	elif _phase == "hop":
		_show_clock(false)
		_step_hop()


func _offer() -> void:
	if _danger:
		return
	var toon := _toon()
	if toon == null or bool(toon.call("battle_busy")):
		return
	var here: Vector3 = toon.call("battle_point")
	if not _in_sphere(here):
		_away = false
		_refused = false
		_group_told = false
		return
	if _away or _refused:
		return
	var file := ""
	if get_parent() != null:
		file = get_parent().scene_file_path.get_file()
	var gate := BoardingParty.gate(toon, file, 0, _group_told)
	if gate < 1:
		_group_told = true
		_refused = true
		return
	_group_told = false
	_confirm_boss(BoardingParty.leading())


func _confirm_boss(lead: bool) -> void:
	_danger = true
	var toon := _toon()
	var ok := true
	if toon != null and toon.has_method("confirm_danger"):
		ok = await toon.confirm_danger("this boss battle")
	_danger = false
	if not ok:
		_refused = true
		return
	if not is_inside_tree():
		return
	if lead:
		BoardingParty.request("board", {"dest": 0})
		_away = true
		return
	_start_board()


func _start_board() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		return
	_phase = "board"
	_age = 0.0
	_left = _COUNTDOWN
	_cue = ""
	_TRIPS.seat(_kind(), 0)
	_from = BoardingParty.approach(toon, _car.global_transform * _seat())
	toon.call("hold_for_battle", true)
	_remember_cam()


func _in_sphere(here: Vector3) -> bool:
	if _car == null:
		return false
	var local: Vector3 = _car.global_transform.affine_inverse() * here
	if local.distance_to(_SPHERE) <= _REACH:
		return true
	# The cab is solid, so the toon stops on the lobby side of the sphere.
	return absf(local.x) < 8.0 and local.y < 1.0 and local.y > -_REACH and absf(local.z) < 6.0


## One place each, so a group does not stand inside each other.
func _seat() -> Vector3:
	return _PLACES[_TRIPS.spot() % _PLACES.size()]


func _step_board() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		_release()
		return
	var seat: Vector3 = _car.global_transform * _seat()
	var toward := _heading(seat - _from)
	var face := toward
	if _age >= _BOARD * _BOARD_RUN:
		face = _out_heading()
	var blend := clampf(_age / _BOARD, 0.0, 1.0)
	toon.call("visit_friend", _from.lerp(seat, blend), face)
	_animate(16.0 if _age < _BOARD * _BOARD_RUN else 0.0)
	_aim()
	if _age >= _BOARD:
		_phase = "wait"
		_age = 0.0
		_animate(0.0)


func _stand() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		return
	toon.call("visit_friend", _car.global_transform * _seat(), _out_heading())
	_animate(0.0)
	_aim()


func _begin_close() -> void:
	_phase = "close"
	_age = 0.0
	if _hop != null:
		_hop.visible = false
	_show_clock(false)


func _hop_off() -> void:
	if _phase != "board" and _phase != "wait":
		return
	_phase = "hop"
	_age = 0.0
	_TRIPS.unseat()
	var toon := _toon()
	_from = toon.call("battle_point") if toon != null else Vector3.ZERO
	if _hop != null:
		_hop.visible = false
	_show_clock(false)


func _step_hop() -> void:
	var toon := _toon()
	if toon == null or _car == null:
		_release()
		return
	var dest: Vector3 = _car.global_transform * _JUMP
	var blend := clampf(_age / _EXIT, 0.0, 1.0)
	toon.call("visit_friend", _from.lerp(dest, blend), _out_heading())
	_animate(16.0 if blend < 1.0 else 0.0)
	_aim()
	if _age >= _EXIT:
		_release()


func _release() -> void:
	_phase = ""
	_away = true
	_show_clock(false)
	_slide(0.0)
	if _hop != null:
		_hop.visible = false
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", false)


func _slide(closed: float) -> void:
	if _car == null:
		return
	var left := _find(_car, "left-door")
	var right := _find(_car, "right-door")
	if left != null:
		left.position.x = _WIDTH * closed
	if right != null:
		right.position.x = -_WIDTH * closed


func _out_heading() -> float:
	if _car == null:
		return 0.0
	var out := -_car.global_transform.basis.y
	out.y = 0.0
	return _heading(out)


## The other players are told too. Without that they keep seeing the last thing
## the toon did, which is running in.
func _animate(speed: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.call("walk_held", speed, get_process_delta_time())


func _aim() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or (_car == null and _door == null):
		return
	var dest := Vector3.ZERO
	var look := Vector3.ZERO
	if _car != null:
		dest = _car.global_transform * Vector3(0.0, -16.0, 5.5)
		look = _car.global_transform * Vector3(0.0, 0.0, 5.5)
	else:
		var out: Vector3 = (drop()["point"] as Vector3) - _door.global_position
		out.y = 0.0
		look = _door.global_position + Vector3(0.0, 4.0, 0.0)
		dest = look + out.normalized() * 22.0 + Vector3(0.0, 2.0, 0.0)
	_cam_blend = minf(_cam_blend + get_process_delta_time() / _BOARD_CAM, 1.0)
	camera.global_position = _cam_from.lerp(dest, clampf(_cam_blend, 0.0, 1.0))
	var focus: Vector3 = _look_from.lerp(look, clampf(_cam_blend, 0.0, 1.0))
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
	var right := Vector3.UP.cross(face)
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	right = right.normalized()
	var at: Vector3 = _car.global_transform * Vector3(0.0, 2.0, 7.5)
	_clock.global_transform = Transform3D(Basis(right, Vector3.UP, face).orthonormalized(), at)
	var text := str(ceili(_left) if _left > 0.0 else 0)
	if _clock.text != text:
		_clock.text = text
	_clock.visible = true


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


func _once(token: String, path: String) -> void:
	if _cue == token:
		return
	_cue = token
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	player.volume_db = linear_to_db(0.7)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


## The three lobbies with a doorway and no car. GO lines the group up in front of
## it, everyone on their own spot, and they leave together.
func _line_up(delta: float) -> bool:
	var toon := _toon()
	if toon == null:
		return false
	if _phase == "":
		var due := BoardingParty.take_pull(_pulled)
		if due.is_empty():
			return false
		_pulled = int(due.get("token", 0))
		_phase = "door"
		_age = 0.0
		_left = _COUNTDOWN
		_boarding = true
		_TRIPS.seat(_kind(), 0)
		_from = BoardingParty.approach(toon, _door_place())
		toon.call("hold_for_battle", true)
		_remember_cam()
		(_hop.get_child(0) as Label).text = "Hop off"
	_age += delta
	var place := _door_place()
	var blend := clampf(_age / _BOARD, 0.0, 1.0)
	toon.call("visit_friend", _from.lerp(place, blend), _heading(place - _from) if blend < 1.0 else float(drop()["heading"]))
	_animate(16.0 if blend < 1.0 else 0.0)
	_aim()
	_left = _TRIPS.seconds_left(_kind(), 0, _left - delta)
	_note.visible = true
	_note.text = "The elevator leaves in %d..." % ceili(maxf(_left, 0.0))
	_hop.visible = true
	_place_hop()
	if _left <= 0.0:
		_depart()
	return true


func _door_place() -> Vector3:
	var spot := _DOOR_PLACES[_TRIPS.spot() % _DOOR_PLACES.size()]
	var out: Vector3 = (drop()["point"] as Vector3) - _door.global_position
	out.y = 0.0
	out = out.normalized()
	var at := _door.global_position + out * spot.y + out.cross(Vector3.UP) * spot.x
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 4.0, 0.0), at - Vector3(0.0, 8.0, 0.0))
	var body := _body() as CollisionObject3D
	if body != null:
		ray.exclude = [body.get_rid()]
	var hit := _door.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] if not hit.is_empty() else at


func _leave_line() -> void:
	_phase = ""
	_boarding = false
	_TRIPS.unseat()
	(_hop.get_child(0) as Label).text = "Board"
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", false)


func _board() -> void:
	if _phase == "door":
		_leave_line()
		return
	if _danger:
		return
	if BoardingParty.waiting_on_leader():
		var toon := _toon()
		if toon != null and toon.has_method("show_popup"):
			toon.call("show_popup", BoardingParty.leader_line())
		return
	if not DisguisePage.ready_for_promotion(_dept):
		_note.text = _REJECT
		_note.visible = true
		return
	_confirm_hop()


func _confirm_hop() -> void:
	_danger = true
	var toon := _toon()
	var ok := true
	if toon != null and toon.has_method("confirm_danger"):
		ok = await toon.confirm_danger("this boss battle")
	_danger = false
	if not ok or not is_inside_tree():
		return
	if BoardingParty.leading() and BoardingParty.has_active_group():
		BoardingParty.request("board", {"dest": 0})
		return
	_boarding = true
	_left = _COUNTDOWN
	_TRIPS.seat(_kind(), 0)


func _kind() -> String:
	return _TRIPS.boss_of_lobby(get_parent().scene_file_path.get_file())


func _depart() -> void:
	trip = "in"
	ToonLoading.change_to(_boss)


func _place_hop() -> void:
	if _hop == null:
		return
	var view := get_viewport()
	if view == null:
		return
	if _car != null:
		if not _hop.visible:
			return
		var size := view.get_visible_rect().size
		ToonGui.place(_hop, size, 0.0, 0.8, _HOP_W, _HOP_H)
		var caption := _hop.get_child(0) as Label
		if caption != null:
			ToonGui.style_label(caption, Color(0.9, 0.9, 0.9), maxi(int(round(0.12 * size.y * 0.5)), 8), Color(0, 0, 0, 0), 0)
		return
	_hop.size = Vector2(72, 36)
	_hop.position = view.get_visible_rect().size * 0.5 + Vector2(-36, 40)
	if _phase == "door":
		_hop.size = Vector2(110, 40)
		_hop.position = Vector2(view.get_visible_rect().size.x * 0.5 - 55.0, _note.position.y + _note.size.y + 6.0)


func _body() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as Node3D


func _find_any(host: Node, names: Array) -> Node3D:
	for marker in names:
		var found := _find(host, String(marker))
		if found != null:
			return found
	return null


func _find(host: Node, marker: String) -> Node3D:
	if marker == "":
		return null
	var found := host.find_child(marker, true, false)
	return found as Node3D


func _heading(forward: Vector3) -> float:
	return rad_to_deg(atan2(-forward.x, -forward.z))
