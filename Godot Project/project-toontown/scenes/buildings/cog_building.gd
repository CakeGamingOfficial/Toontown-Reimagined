extends Node

## The local toon boards a cog building. fillSlot runs them into a seat and
## turns them toward the doors. The countdown sits on the elevator and Hop off
## uses the inventory button. The doors then close and the ride plays each floor.

const _ELEVATOR := preload("res://assets/buildings/cog/elevator.glb")
const _LOBBY := preload("res://assets/buildings/cog/suit_interior.glb")
const _HALL := preload("res://assets/buildings/cog/cubicle_room.glb")
const _OFFICE := preload("res://assets/buildings/cog/boss_suit_office.glb")
const _RUNS := preload("res://scenes/buildings/building_runs.gd")
const _ELEVATOR_MUSIC := "res://assets/buildings/cog/audio/tt_elevator.ogg"
## DistributedBattleBldg.setBossBattle. A normal floor and the top floor
## each have their own indoor battle theme.
const _FLOOR_MUSIC := "res://assets/buildings/cog/audio/encntr_general_bg_indoor.ogg"
const _BOSS_MUSIC := "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg"
## DistributedSuitInterior enterResting, after a floor that is not the top.
const _WAIT_MUSIC := "res://assets/buildings/cog/audio/encntr_toon_winning_indoor.ogg"
const _ELEVATOR_VOL := 0.8
const _BATTLE_VOL := 0.9
const _WAIT_VOL := 0.7
const _OPEN_SFX := "res://assets/buildings/cog/audio/elevator_door_open.ogg"
const _CLOSE_SFX := "res://assets/buildings/cog/audio/elevator_door_close.ogg"
const _HOP_UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _HOP_DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _HOP_OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")
## ElevatorData collRadius. The sphere is centered inside the car.
const REACH := 5.0
## fillSlot runs for 75 percent of TOON_BOARD_ELEVATOR_TIME, then turns.
const _BOARD_RUN := 0.75
const _BOARD_TURN := 0.25
const _BOARD_CAM := 1.5
const _EXIT_RUN := 1.0
## Elevator.enableExitButton. image_scale (20, 1, 11) on a 0.15 node.
const _HOP_W := 0.1804 * 20.0 * 0.15
const _HOP_H := 0.1137 * 11.0 * 0.15
## ElevatorPoints. elevator-in is still the panda marker: X across, Y in from
## the doors, Z up. The toons stand in the car, facing out.
const _SEATS: Array[Vector3] = [
	Vector3(-1.5, 5.0, 0.1), Vector3(1.5, 5.0, 0.1),
	Vector3(-2.5, 3.0, 0.1), Vector3(2.5, 3.0, 0.1),
]
## Street elevator local space is still the panda elevator: X across, Y in, Z up.
const _STAND: Array[Vector3] = [
	Vector3(-1.5, 5.0, 0.1), Vector3(1.5, 5.0, 0.1),
	Vector3(-2.5, 3.0, 0.1), Vector3(2.5, 3.0, 0.1),
]
const _OFF: Array[Vector3] = [
	Vector3(-1.5, -5.0, 0.1), Vector3(1.5, -5.0, 0.1),
	Vector3(-2.5, -7.0, 0.1), Vector3(2.5, -7.0, 0.1),
]
## ElevatorOutPoints. The victory run stops facing the shop.
const _OUT: Array[Vector3] = [
	Vector3(-4.6, -5.2, 0.1), Vector3(4.6, -5.2, 0.1),
	Vector3(-1.6, -6.2, 0.1), Vector3(1.6, -6.2, 0.1),
]
const _EXIT_OPEN := 2.0

var _room: Node3D
var _bubble: SubViewportContainer
var _car: Node3D
var _out: Node3D
var _suits: Node3D
var _layer: CanvasLayer
var _banner: Label
var _music: AudioStreamPlayer
var _tune := ""
var _cue := ""
var _ask := 0.0
var _inside := false
var _return := Vector3.ZERO
var _hidden: Dictionary = {}
var _hop: TextureButton
var _clock: Label3D
var _cam_from := Vector3.ZERO
var _look_from := Vector3.ZERO
var _cam_blend := -1.0
var _avoid := 0
var _sad_told := 0
var _declined := 0
var _exiting := false
var _exit_age := 0.0
var _exit_from := Vector3.ZERO
var _exit_to := Vector3.ZERO
var _exit_heading := 0.0
var _riders: Dictionary = {}
var _remote_exits: Dictionary = {}
var _timing: Dictionary = {}
var _credited_run := 0
var _planted := false
var _plant := Vector3.ZERO
var _plant_heading := 0.0
var _victory_shot := ""
var _victory_cam := Vector3.ZERO
var _victory_look := Vector3.ZERO
var _clock_key := ""
var _clock_left := 0.0
var _clock_age := 0.0
var _reserve_key := ""
var _reserve_left := 0.0
var _reserve_age := 0.0
## Street boarding uses the panda elevator points. The far car uses the interior seats.
var _spots: Array = _STAND
var _floor_out := false
var _board_key := ""
var _ride_token := ""
var _ride_freed: Dictionary = {}
var _maze: Node


func _ready() -> void:
	_suits = Node3D.new()
	_suits.name = "FloorSuits"
	add_child(_suits)
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_banner = Label.new()
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# The elevator and suite lines use the toon font.
	ToonGui.style_label(_banner, Color(1, 1, 1), 28, Color(0, 0, 0), 4)
	_banner.visible = false
	_layer.add_child(_banner)
	_build_hop()
	_build_clock()
	_maze = load("res://scenes/buildings/field_maze.gd").new()
	_maze.name = "FieldMaze"
	add_child(_maze)
	set_process(true)


func _process(delta: float) -> void:
	_ask = maxf(_ask - delta, 0.0)
	_place_banner()
	_place_hop()
	_tick_remote_exits(delta)
	if _exiting:
		var raw := _raw_mine()
		if not raw.is_empty():
			var elevator := _street_elevator(int(raw.get("block", 0)))
			var open := String(raw.get("state", "")) == "boarding" and not bool(raw.get("depart", false))
			if elevator != null and open:
				_step_party(raw, elevator, delta)
		_step_exit(delta)
		_mask_remotes({})
		return
	var run := _mine()
	if run.is_empty():
		_leave()
		_release_riders()
		_offer(delta)
		_mask_remotes({})
		return
	_enter(run)
	_show(run, delta)
	_sync_cogs(run)
	_mask_remotes(run)


func _mine() -> Dictionary:
	var run := _raw_mine()
	if _declined != 0 and int(run.get("id", -1)) == _declined:
		return {}
	return run


func _raw_mine() -> Dictionary:
	var peer := ToonNet.peer_id()
	for item in _rows():
		if not (item is Dictionary):
			continue
		var run: Dictionary = item
		for rider in run.get("toons", []):
			if rider is Dictionary and int((rider as Dictionary).get("id", 0)) == peer:
				return run
	return {}


func _rows() -> Array:
	var snap := ToonNet.latest("runs:%d:%s" % [_district(), _slug()])
	var rows: Variant = snap.get("rows", [])
	if rows is Array:
		return rows
	return []


func _offer(_delta: float) -> void:
	if _ask > 0.0:
		return
	var toon := _toon()
	if toon == null or bool(toon.call("battle_busy")):
		_banner.visible = false
		return
	var buildings := _buildings()
	if buildings == null:
		return
	var here: Vector3 = toon.call("battle_point")
	if _avoid != 0:
		var left := _street_elevator(_avoid)
		if left == null or _away_from(left, here):
			_avoid = 0
			_declined = 0
	var best := 0
	var best_dist := REACH
	for item in _building_rows():
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if String(row.get("state", "")) == "clearing":
			continue
		var block := int(row.get("block", 0))
		if block == _avoid:
			continue
		var elevator := _street_elevator(block)
		if elevator == null:
			continue
		var dist := _car_gap(elevator, here)
		if dist > REACH:
			continue
		if dist < best_dist:
			best = block
			best_dist = dist
	if best == 0:
		_sad_told = 0
		return
	_ask = 1.2
	var hp: Vector2i = toon.call("battle_hp")
	if hp.x <= 0:
		# Told once. Walking away from the elevator arms it again.
		if _sad_told != best:
			_sad_told = best
			toon.call("tell_too_sad")
		return
	_return = buildings.call("elevator_spot", best)
	ToonNet.ask_board(_district(), _slug(), best, str(toon.call("battle_name")), hp.x, hp.y)


func _enter(run: Dictionary) -> void:
	if _inside:
		return
	_inside = true
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", true)
	_ensure_room(run)


func _leave() -> void:
	if not _inside:
		_banner.visible = false
		return
	_inside = false
	_banner.visible = false
	if _bubble != null:
		_bubble.visible = false
	_hide_board_gui()
	_release_riders()
	_cam_blend = -1.0
	_quiet()
	_release_street()
	_clear_cogs()
	if _room != null:
		_room.queue_free()
		_room = null
		_car = null
	var toon := _toon()
	if toon == null:
		return
	if _planted:
		toon.call("visit_friend", _plant, _plant_heading)
		_planted = false
	else:
		var back := _return
		back.y += 0.2
		toon.call("visit_friend", back, 0.0)
	toon.call("hold_for_battle", false)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		camera.fov = 52.0
	_victory_shot = ""


func _show(run: Dictionary, delta: float) -> void:
	var state := String(run.get("state", ""))
	if state != "maze" and _maze != null and _maze.has_method("busy") and _maze.call("busy") == true:
		var made := false
		if _maze.has_method("reached_exit"):
			made = _maze.call("reached_exit") == true
		_maze.call("shutdown", made)
	_place_bubble(run, state)
	if state == "exit" or state == "liberating":
		_present_victory(run, delta)
		return
	if state != "maze":
		_ensure_room(run)
	if _room != null:
		_room.visible = state != "maze"
	var block := int(run.get("block", 0))
	var buildings := _buildings()
	var fight := _fight_of(run)
	var fight_state := String(fight.get("state", ""))
	var closed := 0.0
	if state == "closing":
		closed = 1.0 - clampf(float(run.get("left", 0.0)) / 2.0, 0.0, 1.0)
		_once("close", _CLOSE_SFX)
	elif state == "riding":
		var elapsed := 6.0 - float(run.get("left", 0.0))
		closed = 1.0 if elapsed < 4.0 else 1.0 - clampf((elapsed - 4.0) / 2.0, 0.0, 1.0)
		if elapsed >= 4.0:
			_once("open", _OPEN_SFX)
	elif state == "resting" or state == "floorboard":
		# enterResting closes the car you arrived in.
		closed = 1.0
	var out_closed := 1.0
	if state == "resting" or state == "floorboard":
		# The far car is the one that goes up. It stays open while you board.
		out_closed = 0.0
		_once("floor-open", _OPEN_SFX)
	elif fight_state == "reserves":
		var elapsed := _reserve_elapsed(fight, delta)
		var hold := float(fight.get("reserve_hold", 3.0))
		# openTime, then the hold, then SUIT_LEAVE_ELEVATOR_TIME, then closeTime.
		if elapsed < 2.0:
			out_closed = 1.0 - clampf(elapsed / 2.0, 0.0, 1.0)
			_once("reserves", _OPEN_SFX)
		elif elapsed < hold + 2.0:
			out_closed = 0.0
		else:
			out_closed = clampf((elapsed - hold - 2.0) / 2.0, 0.0, 1.0)
			_once("reserves-close", _CLOSE_SFX)
	_slide(_car, closed)
	_slide(_out, out_closed)
	if buildings != null:
		var outside := 0.0
		if state == "closing":
			outside = closed
		elif state != "boarding":
			outside = 1.0
		buildings.call("set_doors", block, outside)
		var story := -1
		if state == "riding" or state == "battle" or state == "victory" or state == "failed" or state == "resting" or state == "floorboard":
			story = int(run.get("floor", 0))
		buildings.call("set_story", block, story)
		var floors := int(run.get("floors", 1))
		if _car != null:
			buildings.call("paint_elevator", _car, floors, story)
		if _out != null:
			buildings.call("paint_elevator", _out, floors, story)
	# The countdown stays on the street, so the street song keeps playing
	# until the ride. From there the building owns the music.
	if state == "riding":
		_hold_street()
		_play_music(_ELEVATOR_MUSIC, _ELEVATOR_VOL)
	elif state == "battle":
		_hold_street()
		if fight_state == "reward" and not _boss_floor(run):
			_play_music(_WAIT_MUSIC, _WAIT_VOL)
		elif _boss_floor(run):
			_play_music(_BOSS_MUSIC, _BATTLE_VOL)
		else:
			_play_music(_FLOOR_MUSIC, _BATTLE_VOL)
	elif state == "resting" or state == "floorboard":
		_hold_street()
		_play_music(_WAIT_MUSIC, _WAIT_VOL)
	elif state == "suite":
		_hold_street()
		_banner.visible = true
		_banner.text = "Oh no, they've got the shop keeper!\nDefeat the Cogs and free the captive."
		_present_suite(run)
		return
	elif state == "maze":
		_hold_street()
		_banner.visible = true
		_banner.text = "Mover & Shaker Field Office"
		var walker := _toon()
		if walker != null:
			walker.call("hold_for_battle", false)
		if _maze != null and _maze.has_method("begin"):
			_maze.call("begin", run, _RUNS.room_origin(block) + Vector3(90.0, 0.0, 90.0), walker)
			_maze.call("play", delta, walker)
		return
	elif state == "victory" or state == "failed":
		_hold_street()
		_quiet()
	else:
		_quiet()
	_banner.visible = true
	if state == "boarding" or state == "closing":
		_banner.visible = false
		_present_board(run, delta)
		return
	if state == "resting":
		_banner.visible = false
		_offer_next(run)
		return
	if state == "floorboard":
		_banner.visible = false
		_present_out(run, delta)
		return
	_hide_board_gui()
	_release_riders()
	if state == "riding":
		_banner.visible = false
		_aim_ride(6.0 - float(run.get("left", 0.0)))
		_pose_ride(run, delta)
		return
	elif state == "victory":
		_banner.text = "You took the building back!"
	elif state == "failed":
		_banner.text = "The Cogs kept the building."
	elif fight_state == "reserves":
		_banner.visible = false
	elif state == "battle":
		_banner.visible = false
	else:
		_banner.text = "The elevator is closing"
	if state == "battle":
		return
	var toon := _toon()
	if toon == null or _car == null:
		return
	var seat := _seat(run)
	toon.call("visit_friend", seat, 180.0)


func _present_victory(run: Dictionary, delta: float) -> void:
	_drop_floor()
	_credit_building(run)
	_banner.visible = run.get("cogdo", false) == true
	_hide_board_gui()
	var block := int(run.get("block", 0))
	var buildings := _buildings()
	var elevator := _street_elevator(block)
	if buildings != null:
		buildings.call("set_story", block, -1)
	var state := String(run.get("state", ""))
	var left := _smooth_left(run, delta)
	var elapsed := (_EXIT_OPEN + _EXIT_RUN) - left
	if state == "liberating":
		elapsed = _EXIT_OPEN + _EXIT_RUN
	if run.get("cogdo", false) == true and elapsed > 4.0:
		_banner.text = "Bye!"
	var closed := 0.0
	if elapsed < _EXIT_OPEN:
		closed = 1.0 - clampf(elapsed / _EXIT_OPEN, 0.0, 1.0)
		if elapsed > 0.05:
			_once("victory-open", _OPEN_SFX)
	if buildings != null:
		buildings.call("set_doors", block, closed)
	if elevator == null:
		return
	var face_out := _out_heading(elevator)
	var face_in := wrapf(face_out + 180.0, 0.0, 360.0)
	var run_age := clampf(elapsed - _EXIT_OPEN, 0.0, _EXIT_RUN)
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var rider: Dictionary = item
		var peer := int(rider.get("id", 0))
		var seat := index
		if rider.has("seat"):
			seat = int(rider.get("seat", index))
		var stand: Vector3 = _STAND[seat % _STAND.size()]
		var out_point: Vector3 = _OUT[seat % _OUT.size()]
		var mid := Vector3(stand.x, stand.y - 5.0, stand.z)
		var local := stand
		var heading := face_out
		var running := false
		if run_age <= 0.0:
			local = stand
		elif run_age < 0.25:
			local = stand.lerp(mid, run_age / 0.25)
			heading = _heading_of(elevator.global_transform.basis * (mid - stand))
			running = true
		elif run_age < 0.75:
			local = mid.lerp(out_point, (run_age - 0.25) / 0.5)
			heading = _heading_of(elevator.global_transform.basis * (out_point - mid))
			running = true
		else:
			local = out_point
			var turn := clampf((run_age - 0.75) / 0.25, 0.0, 1.0)
			var traveled := _heading_of(elevator.global_transform.basis * (out_point - mid))
			heading = rad_to_deg(lerp_angle(deg_to_rad(traveled), deg_to_rad(face_in), turn))
		var pos: Vector3 = elevator.global_transform * local
		if not _riders.has(peer):
			_riders[peer] = {"pose": ""}
		var info: Dictionary = _riders[peer]
		_put_rider(peer, pos, heading, running, delta, info)
		if peer == ToonNet.peer_id():
			_planted = true
			_plant = pos
			_plant_heading = heading
		index += 1
	_aim_victory(elevator, state == "liberating")


func _drop_floor() -> void:
	if _room == null:
		return
	_room.queue_free()
	_room = null
	_car = null
	_out = null
	_clear_cogs()
	_quiet()
	_release_street()


func _credit_building(run: Dictionary) -> void:
	var run_id := int(run.get("id", 0))
	if _credited_run == run_id:
		return
	var mine := false
	for item in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == ToonNet.peer_id():
			mine = int((item as Dictionary).get("hp", 0)) > 0
	if not mine:
		return
	_credited_run = run_id
	var tasks := ToonTasks.live()
	if tasks == null:
		return
	var host := get_parent()
	var path := ""
	if host != null:
		path = host.scene_file_path
	if path == "" and get_tree().current_scene != null:
		path = get_tree().current_scene.scene_file_path
	var zone := int(preload("res://scenes/interiors/shop_door.gd").street_zone(path))
	if bool(run.get("cogdo", false)):
		var rewards = load("res://scenes/cog_hq/boss_rewards.gd")
		var line := String(rewards.call("grant_field_sos", int(run.get("difficulty", 0))))
		if line != "" and _banner != null:
			_banner.text = line
		# A field office is its own objective. It does not count as a cog building.
		tasks.note_field(zone, _victor_laff(run))
		return
	# A shared building counts for a task about any of its departments.
	var depts := String(run.get("mix", ""))
	if depts == "":
		depts = String(run.get("track", ""))
	tasks.note_building(depts, int(run.get("floors", 1)), zone, _victor_laff(run))


func _victor_laff(run: Dictionary) -> Array:
	var found: Array = []
	var me := ToonNet.peer_id()
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if int(toon.get("id", -1)) == me:
			continue
		if int(toon.get("hp", 1)) <= 0:
			continue
		found.append(int(toon.get("max_hp", 0)))
	return found


func _reserve_elapsed(fight: Dictionary, delta: float) -> float:
	var span := maxf(float(fight.get("reserve_span", 3.0)), 0.1)
	var posted := float(fight.get("left", span))
	var key := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if key != _reserve_key:
		_reserve_key = key
		_reserve_left = posted
		_reserve_age = 0.0
	elif absf(posted - (_reserve_left - _reserve_age)) > 0.75:
		_reserve_left = posted
		_reserve_age = 0.0
	else:
		_reserve_age += delta
	return clampf(span - maxf(_reserve_left - _reserve_age, 0.0), 0.0, span)


func _smooth_left(run: Dictionary, delta: float) -> float:
	var key := "%s:%s" % [run.get("id", 0), run.get("state", "")]
	var posted := float(run.get("left", 0.0))
	if key != _clock_key:
		_clock_key = key
		_clock_left = posted
		_clock_age = 0.0
	elif absf(posted - (_clock_left - _clock_age)) > 0.45:
		_clock_left = posted
		_clock_age = 0.0
	else:
		_clock_age += delta
	return maxf(_clock_left - _clock_age, 0.0)


func _aim_victory(elevator: Node3D, high: bool) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or elevator == null:
		return
	var shot := "high" if high else "low"
	if _victory_shot != shot:
		_victory_shot = shot
		var height := 17.0 if high else 9.4
		_victory_cam = _before(elevator, 32.5, height)
		_victory_look = elevator.global_transform * Vector3(0.0, 0.0, 5.0)
	camera.global_position = _victory_cam
	camera.fov = 75.0 if high else 52.0
	if camera.global_position.distance_squared_to(_victory_look) > 0.04:
		camera.look_at(_victory_look, Vector3.UP)


func _place_bubble(run: Dictionary, state: String) -> void:
	var cogdo: bool = run.get("cogdo", false) == true
	var office := cogdo and (state == "suite" or state == "exit" or state == "liberating" or state == "battle")
	if not office:
		if _bubble != null:
			_bubble.visible = false
		return
	if _bubble == null:
		_bubble = _bubble_view()
		if _bubble == null or _layer == null:
			return
		_layer.add_child(_bubble)
		_layer.move_child(_banner, -1)
	_bubble.visible = state != "battle"
	var view := get_viewport().get_visible_rect().size
	_bubble.position = Vector2(view.x * 0.5 - 340.0, 24.0)
	_bubble.size = Vector2(680.0, 170.0)
	if state == "suite" or state == "exit" or state == "liberating":
		_banner.position = _bubble.position + Vector2(70.0, 36.0)
		_banner.size = Vector2(540.0, 100.0)


func _bubble_view() -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.stretch = true
	var view := SubViewport.new()
	view.transparent_bg = true
	view.own_world_3d = true
	view.size = Vector2i(680, 170)
	box.add_child(view)
	var stage := Node3D.new()
	view.add_child(stage)
	var packed := load("res://assets/buildings/field_office/field_flythru.glb") as PackedScene
	if packed == null:
		return box
	var model := packed.instantiate() as Node3D
	if model == null:
		return box
	stage.add_child(model)
	var keep := _exact_name(model, "chatBubble")
	if keep != null:
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var under := false
			var walk: Node = mesh
			while walk != null:
				if walk == keep:
					under = true
					break
				walk = walk.get_parent()
			mesh.visible = under
	var bounds := _merged_bounds(model)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	stage.add_child(cam)
	if bounds.size.length() > 0.01:
		var center := bounds.get_center()
		var size := bounds.size
		var axis := 0
		var thin := size.x
		if size.y < thin:
			axis = 1
			thin = size.y
		if size.z < thin:
			axis = 2
		var span := maxf(size.x, maxf(size.y, size.z))
		var offset := Vector3.ZERO
		offset[axis] = span
		cam.global_position = center + offset
		var up := Vector3.UP if axis != 1 else Vector3.BACK
		if cam.global_position.distance_squared_to(center) > 0.0001:
			cam.look_at(center, up)
		cam.size = span * 1.2
	var light := DirectionalLight3D.new()
	light.light_energy = 1.6
	stage.add_child(light)
	if bounds.size.length() > 0.01:
		light.global_position = cam.global_position
		light.look_at(bounds.get_center(), Vector3.UP)
	return box


func _merged_bounds(root: Node) -> AABB:
	var box := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.visible:
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		if first:
			box = world
			first = false
		else:
			box = box.merge(world)
	return box


func _present_suite(run: Dictionary) -> void:
	_ensure_room(run)
	if _room == null:
		return
	var captive := _room.get_node_or_null("Captive") as ToonActor
	if captive == null:
		captive = _make_captive(int(run.get("block", 0)))
	var toon := _toon()
	if toon != null:
		toon.call("visit_friend", _room.global_position + Vector3(0.0, 0.2, 6.0), 0.0)
		toon.call("hold_for_battle", true)
	var camera := get_viewport().get_camera_3d()
	if camera == null or captive == null:
		return
	camera.global_position = captive.global_position + Vector3(0.0, 5.0, 10.0)
	camera.fov = 52.0
	var look := captive.global_position + Vector3(0.0, 3.0, 0.0)
	if camera.global_position.distance_squared_to(look) > 0.04:
		camera.look_at(look, Vector3.UP)


func _make_captive(block: int) -> ToonActor:
	var actor := ToonActor.new()
	actor.name = "Captive"
	_room.add_child(actor)
	actor.position = Vector3(-3.0, 0.2, -2.0)
	var style := _captive_style(block)
	if style != null:
		actor.show_style(style)
		actor.name = style.first_name
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	actor.transform.basis = upright.rotated(Vector3.UP, deg_to_rad(180.0))
	actor.play_gesture("cringe", 1.0, true)
	return actor


func _captive_style(block: int) -> ToonStyle:
	var door := preload("res://scenes/interiors/shop_door.gd")
	var path := ""
	var host := get_parent()
	if host != null:
		path = host.scene_file_path
	var street := int(door.street_zone(path))
	var zone := street - street % 100 + 500 + block
	var row: Dictionary = door.record(zone)
	var npcs: Array = row.get("npcs", [])
	if npcs.is_empty() or not (npcs[0] is Dictionary):
		return null
	var npc: Dictionary = npcs[0]
	var dna: Array = npc.get("dna", [])
	if dna.size() < 14:
		return null
	var style := ToonStyle.new()
	style.first_name = String(npc.get("name", "Shopkeeper"))
	style.head = String(dna[0])
	style.torso = String(dna[1])
	style.legs = String(dna[2])
	style.gender = String(dna[3])
	style.arm_color = int(dna[4])
	style.glove_color = int(dna[5])
	style.leg_color = int(dna[6])
	style.head_color = int(dna[7])
	style.top_tex = int(dna[8])
	style.top_color = int(dna[9])
	style.bot_tex = int(dna[12])
	style.bot_color = int(dna[13])
	return style


func _ensure_room(run: Dictionary) -> void:
	var block := int(run.get("block", 0))
	var kind := String(run.get("room", "lobby"))
	if kind == "":
		kind = "lobby"
	if _room != null and int(_room.get_meta("block", -1)) == block and String(_room.get_meta("kind", "")) == kind:
		return
	if _room != null:
		_room.queue_free()
		_clear_cogs()
	var packed := _LOBBY
	if kind == "hall":
		packed = _HALL
	elif kind == "office":
		packed = _OFFICE
	_room = packed.instantiate() as Node3D
	if _room == null:
		return
	_room.name = "SuitFloor"
	_room.set_meta("block", block)
	_room.set_meta("kind", kind)
	_room.position = _RUNS.room_origin(block)
	add_child(_room)
	_solid_room(_room)
	# The floor model marks elevator-in and elevator-out. The cars hang on those.
	_car = _park_car("In", _find(_room, "elevator-in"))
	_out = _park_car("Out", _find(_room, "elevator-out"))
	_slide(_car, 1.0)
	_slide(_out, 1.0)


func _park_car(car_name: String, anchor: Node3D) -> Node3D:
	var car := _ELEVATOR.instantiate() as Node3D
	if car == null or _room == null:
		return null
	car.name = car_name
	if anchor != null:
		anchor.add_child(car)
	else:
		_room.add_child(car)
	car.transform = Transform3D.IDENTITY
	# elevator-in is panda Z-up. The import spins the car onto Godot Y, which
	# lays it on its side in that marker. Clearing the spin stands it up.
	_drop_spin(car)
	preload("res://scenes/streets/street_buildings.gd").frame_solid(car)
	_car_floor(car)
	return car


## The elevator ground is a flat polygon over the hole in the suit floor.
func _car_floor(car: Node3D) -> void:
	if car.get_node_or_null("CarFloor") != null:
		return
	var body := StaticBody3D.new()
	body.name = "CarFloor"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# ground mesh: X -4..4, Y 0.8..6.8, top at Z 0.1.
	box.size = Vector3(8.0, 6.0, 0.2)
	shape.shape = box
	shape.position = Vector3(0.0, 3.8, 0.0)
	body.add_child(shape)
	car.add_child(body)


func _sync_cogs(run: Dictionary) -> void:
	var wanted := {}
	for item in run.get("cogs", []):
		if item is Dictionary:
			wanted[int((item as Dictionary).get("id", 0))] = item
	for item in _fight_of(run).get("cogs", []):
		if item is Dictionary and not wanted.has(int((item as Dictionary).get("id", 0))):
			wanted[int((item as Dictionary).get("id", 0))] = item
	var have := {}
	for child in _suits.get_children():
		have[int(child.get_meta("do_id", 0))] = child
	for id in have.keys():
		if wanted.has(int(id)):
			continue
		var actor: Variant = have[id]
		if not is_instance_valid(actor) or not (actor is Node):
			continue
		var body := actor as Node
		# A drop is still falling when the roster drops a dead cog. Freeing it
		# here crashes the movie on the next frame.
		if bool(body.get_meta("in_fight", false)):
			if body.has_method("fly_away"):
				body.call("fly_away")
			continue
		body.queue_free()
	for id in wanted.keys():
		if have.has(int(id)):
			continue
		var cog: Dictionary = wanted[id]
		var actor := StreetCog.new()
		actor.name = "FloorCog%d" % int(id)
		_suits.add_child(actor)
		var spot := _vec(cog.get("pos", cog.get("from", [])))
		# setup() is the street drop. A floor has no path, so that call removes
		# the suit. present() leaves it standing where the floor placed it.
		actor.present(cog, _suit_timing())
		actor.set_meta("do_id", int(id))
		actor.hold_fight(true, spot, deg_to_rad(float(cog.get("from_h", cog.get("h", 0.0)))))


func _suit_timing() -> Dictionary:
	if not _timing.is_empty():
		return _timing
	var parsed := CogCatalog.data()
	if not parsed.is_empty():
		var timing: Variant = parsed.get("timing", {})
		if timing is Dictionary:
			_timing = timing
	return _timing


func _clear_cogs() -> void:
	for child in _suits.get_children():
		child.queue_free()


## The spot a rider stands in while the doors are open, before the battle run.
func arrival_seat(index: int) -> Vector3:
	if _car == null or _SEATS.is_empty():
		return Vector3.ZERO
	return _car.global_transform * _SEATS[index % _SEATS.size()]


func _seat(run: Dictionary) -> Vector3:
	if _car == null:
		return _RUNS.room_origin(int(run.get("block", 0)))
	return _car.global_transform * _SEATS[_seat_index(run) % _SEATS.size()]


## __playElevator parents each toon to the in car, setHpr(180) facing out the
## doors, and loop('neutral') for the whole ride.
func _pose_ride(run: Dictionary, delta: float) -> void:
	var heading := _ride_heading()
	var toon := _toon()
	if toon == null or _car == null:
		return
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var rider: Dictionary = item
		var peer := int(rider.get("id", 0))
		var seat := index
		if rider.has("seat"):
			seat = int(rider.get("seat", index))
		var spot: Vector3 = _car.global_transform * _SEATS[seat % _SEATS.size()]
		var actor: ToonActor = null
		if peer == ToonNet.peer_id():
			toon.call("visit_friend", spot, heading)
			actor = toon.call("battle_actor")
		else:
			toon.call("pin_remote", peer, spot, heading)
			actor = toon.call("remote_actor", peer)
		if actor != null:
			var token := "%s:%s" % [int(run.get("id", 0)), int(run.get("floor", 0))]
			if _ride_token != token:
				_ride_token = token
				_ride_freed.clear()
			if not _ride_freed.has(peer):
				_ride_freed[peer] = true
				actor.clear_gesture()
				actor.end_action("victory")
			actor.set_locomotion(0.0, false, false, delta)
		index += 1


## setHpr(180) faces the car's -Y, out the doors.
func _ride_heading() -> float:
	return _out_heading(_car)


func _seat_index(run: Dictionary) -> int:
	var index := 0
	var peer := ToonNet.peer_id()
	for rider in run.get("toons", []):
		if rider is Dictionary and int((rider as Dictionary).get("id", 0)) == peer:
			if (rider as Dictionary).has("seat"):
				return int((rider as Dictionary).get("seat", index))
			return index
		index += 1
	return 0


## fillSlot parents the toon to the street elevator, runs to ElevatorPoints, and
## turns to face out. The camera eases to the boarding shot over 1.5 seconds.
func _present_board(run: Dictionary, delta: float) -> void:
	_spots = _STAND
	var elevator := _street_elevator(int(run.get("block", 0)))
	var open := String(run.get("state", "")) == "boarding" and not bool(run.get("depart", false))
	_paint_clock(elevator, open, float(run.get("left", 0.0)))
	if _hop != null:
		_hop.visible = open
	if elevator == null:
		return
	if _cam_blend < 0.0:
		_remember_cam()
	_cam_blend = minf(_cam_blend + delta / _BOARD_CAM, 1.0)
	_aim_board(elevator)
	_step_party(run, elevator, delta)


## DistributedSuitInterior enterResting. Control is the toon's, and the far
## elevator is the one that goes up.
func _offer_next(run: Dictionary) -> void:
	_hide_board_gui()
	_spots = _STAND
	var toon := _toon()
	if toon != null and not _floor_out:
		toon.call("hold_for_battle", false)
	if _out == null or toon == null or _ask > 0.0:
		return
	var here: Vector3 = toon.call("battle_point")
	if _floor_out:
		if not _inside_out(here):
			_floor_out = false
		return
	if not _inside_out(here):
		return
	_ask = 1.2
	_board_key = ""
	_riders.clear()
	_cam_blend = -1.0
	ToonNet.ask_next(_district(), _slug(), int(run.get("block", 0)))


func _present_out(run: Dictionary, delta: float) -> void:
	if _floor_out or _out == null:
		_hide_board_gui()
		return
	var key := "floor:%s:%s" % [int(run.get("id", 0)), int(run.get("floor", 0))]
	if _board_key != key:
		_board_key = key
		_riders.clear()
		_cam_blend = -1.0
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", true)
	_spots = _SEATS
	var open := not bool(run.get("depart", false))
	_paint_clock(_out, open, float(run.get("left", 0.0)))
	if _hop != null:
		_hop.visible = open
	if _cam_blend < 0.0:
		_remember_cam()
	_cam_blend = minf(_cam_blend + delta / _BOARD_CAM, 1.0)
	_aim_interior(_out)
	_step_party(run, _out, delta)
	_spots = _STAND


## The far car is the same panda elevator. -Y is out the doors, Z is up.
func _aim_interior(car: Node3D) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var dest: Vector3 = car.global_transform * Vector3(0.0, -8.0, 4.0)
	var look: Vector3 = car.global_transform * Vector3(0.0, 2.0, 3.0)
	var blend := clampf(_cam_blend, 0.0, 1.0)
	camera.global_position = _cam_from.lerp(dest, blend)
	var focus := _look_from.lerp(look, blend)
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func _hop_floor(run: Dictionary) -> void:
	_floor_out = true
	_board_key = ""
	_riders.erase(ToonNet.peer_id())
	_cam_blend = -1.0
	_hide_board_gui()
	var toon := _toon()
	if toon != null and _out != null:
		var here: Vector3 = toon.call("battle_point")
		var flat: Vector3 = _room.global_position - _out.global_position if _room != null else Vector3.ZERO
		flat.y = 0.0
		var heading := _out_heading(_out)
		var spot := here
		if flat.length_squared() > 0.04:
			heading = _heading_of(flat)
			spot = _out.global_position + flat.normalized() * 6.0
			spot.y = here.y
		toon.call("visit_friend", spot, heading)
		toon.call("hold_for_battle", false)
	ToonNet.ask_floor_hop(_district(), _slug(), int(run.get("block", 0)))


func _inside_out(here: Vector3) -> bool:
	if _out == null:
		return false
	var spot: Vector3 = _out.global_transform * Vector3(0.0, 1.0, -2.5)
	if absf(here.y - spot.y) > 3.0:
		return false
	return Vector2(here.x - spot.x, here.z - spot.z).length() <= 3.5


func _solid_room(room: Node) -> void:
	if room is MeshInstance3D:
		var mesh := room as MeshInstance3D
		var low := str(mesh.name).to_lower()
		if mesh.mesh != null and not low.contains("shadow") and not low.contains("shad"):
			mesh.create_trimesh_collision()
			var body := mesh.get_node_or_null(str(mesh.name) + "_col") as StaticBody3D
			if body != null:
				body.collision_layer = 1
				body.collision_mask = 0
	for child in room.get_children():
		_solid_room(child)


func _step_party(run: Dictionary, elevator: Node3D, delta: float) -> void:
	var block := int(run.get("block", 0))
	var index := 0
	for item in run.get("toons", []):
		if not (item is Dictionary):
			continue
		var rider: Dictionary = item
		var peer := int(rider.get("id", 0))
		var seat := index
		if rider.has("seat"):
			seat = int(rider.get("seat", index))
		_step_rider(peer, seat, block, elevator, delta)
		index += 1
	_drop_boarded_riders()


func _step_rider(peer: int, seat: int, block: int, elevator: Node3D, delta: float) -> void:
	if peer == ToonNet.peer_id() and (_exiting or _floor_out):
		return
	var spots: Array = _spots if not _spots.is_empty() else _STAND
	var point: Vector3 = spots[seat % spots.size()]
	var goal := elevator.global_transform * point
	var face_out := _out_heading(elevator)
	if not _riders.has(peer):
		var start := _rider_point(peer, goal)
		var travel := goal - start
		travel.y = 0.0
		var face := face_out
		if travel.length_squared() > 0.04:
			face = _heading_of(travel)
		_riders[peer] = {
			"age": 0.0,
			"from": start,
			"face": face,
			"pose": "",
			"block": block,
			"seat": seat,
			"at": start,
		}
	var info: Dictionary = _riders[peer]
	info["age"] = float(info.get("age", 0.0)) + delta
	info["block"] = block
	info["seat"] = seat
	var age := float(info["age"])
	var from: Vector3 = info["from"]
	var approach := float(info["face"])
	var pos := goal
	var heading := face_out
	var running := false
	if age < _BOARD_RUN:
		pos = from.lerp(goal, clampf(age / _BOARD_RUN, 0.0, 1.0))
		heading = approach
		running = true
	elif age < _BOARD_RUN + _BOARD_TURN:
		var turn := clampf((age - _BOARD_RUN) / _BOARD_TURN, 0.0, 1.0)
		heading = rad_to_deg(lerp_angle(deg_to_rad(approach), deg_to_rad(face_out), turn))
		running = true
	info["at"] = pos
	_put_rider(peer, pos, heading, running, delta, info)


func _put_rider(peer: int, pos: Vector3, heading: float, running: bool, delta: float, info: Dictionary) -> void:
	var toon := _toon()
	if toon == null:
		return
	var local := peer == ToonNet.peer_id()
	var actor: ToonActor = null
	if local:
		toon.call("visit_friend", pos, heading)
		actor = toon.call("battle_actor")
	else:
		toon.call("pin_remote", peer, pos, heading)
		actor = toon.call("remote_actor", peer)
	if actor == null:
		return
	var pose := String(info.get("pose", ""))
	if running:
		if pose != "run":
			info["pose"] = "run"
			actor.clear_gesture()
		actor.set_locomotion(9.0, false, false, delta)
		return
	if pose != "stand":
		info["pose"] = "stand"
		actor.clear_gesture()
	actor.set_locomotion(0.0, false, false, delta)


func _rider_point(peer: int, fallback: Vector3) -> Vector3:
	var toon := _toon()
	if toon == null:
		return fallback
	if peer == ToonNet.peer_id():
		return toon.call("battle_point")
	var actor: ToonActor = toon.call("remote_actor", peer)
	if actor == null:
		return fallback
	return actor.global_position


func _drop_boarded_riders() -> void:
	var mine := ToonNet.peer_id()
	var gone: Array[int] = []
	for peer in _riders.keys():
		if _still_aboard(int(peer)):
			continue
		gone.append(int(peer))
	for peer in gone:
		var info: Dictionary = _riders[peer]
		_riders.erase(peer)
		if peer == mine:
			continue
		_start_remote_exit(peer, info)


func _still_aboard(peer: int) -> bool:
	for item in _rows():
		if not (item is Dictionary):
			continue
		for rider in (item as Dictionary).get("toons", []):
			if rider is Dictionary and int((rider as Dictionary).get("id", 0)) == peer:
				return true
	return false


func _start_remote_exit(peer: int, info: Dictionary) -> void:
	var elevator := _street_elevator(int(info.get("block", 0)))
	var seat := int(info.get("seat", 0))
	var from: Vector3 = info.get("at", Vector3.ZERO)
	var dest := from
	if elevator != null:
		dest = elevator.global_transform * _OFF[seat % _OFF.size()]
	var travel := dest - from
	travel.y = 0.0
	var heading := _out_heading(elevator) if elevator != null else 0.0
	if travel.length_squared() > 0.04:
		heading = _heading_of(travel)
	_remote_exits[peer] = {
		"age": 0.0,
		"from": from,
		"to": dest,
		"heading": heading,
	}


func _tick_remote_exits(delta: float) -> void:
	var done: Array[int] = []
	for peer in _remote_exits.keys():
		var info: Dictionary = _remote_exits[peer]
		info["age"] = float(info.get("age", 0.0)) + delta
		var age := float(info["age"])
		var from: Vector3 = info["from"]
		var dest: Vector3 = info["to"]
		var heading := float(info["heading"])
		var running := age < _EXIT_RUN
		var pos := from.lerp(dest, clampf(age / _EXIT_RUN, 0.0, 1.0))
		_put_remote(int(peer), pos, heading, running, delta)
		if not running:
			done.append(int(peer))
	for peer in done:
		_remote_exits.erase(peer)
		var toon := _toon()
		if toon != null:
			toon.call("unpin_remote", peer)


func _put_remote(peer: int, pos: Vector3, heading: float, running: bool, delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.call("pin_remote", peer, pos, heading)
	var actor: ToonActor = toon.call("remote_actor", peer)
	if actor == null:
		return
	if running:
		actor.set_locomotion(9.0, false, false, delta)
		return
	actor.clear_gesture()
	actor.set_locomotion(0.0, false, false, delta)


func _hop_off() -> void:
	if _exiting:
		return
	var run := _raw_mine()
	if run.is_empty():
		return
	if String(run.get("state", "")) == "floorboard":
		_hop_floor(run)
		return
	if String(run.get("state", "")) != "boarding" or bool(run.get("depart", false)):
		return
	var block := int(run.get("block", 0))
	var elevator := _street_elevator(block)
	var toon := _toon()
	_exit_from = toon.call("battle_point") if toon != null else Vector3.ZERO
	_exit_to = _exit_from
	if elevator != null:
		_exit_to = elevator.global_transform * _OFF[_seat_index(run) % _OFF.size()]
	var travel := _exit_to - _exit_from
	travel.y = 0.0
	if travel.length_squared() > 0.04:
		_exit_heading = _heading_of(travel)
	else:
		_exit_heading = _out_heading(elevator)
	_exit_age = 0.0
	_exiting = true
	_declined = int(run.get("id", 0))
	_avoid = block
	_riders.erase(ToonNet.peer_id())
	if _hop != null:
		_hop.visible = false
	if _clock != null:
		_clock.visible = false
	ToonNet.ask_hop(_district(), _slug(), block)


func _step_exit(delta: float) -> void:
	var run := _raw_mine()
	if not run.is_empty():
		var state := String(run.get("state", ""))
		if state != "boarding" or bool(run.get("depart", false)):
			_exiting = false
			_declined = 0
			_avoid = 0
			_hide_board_gui()
			return
	_exit_age += delta
	var along := clampf(_exit_age / _EXIT_RUN, 0.0, 1.0)
	_move_local(_exit_from.lerp(_exit_to, along), _exit_heading, true, delta)
	var elevator := _street_elevator(_avoid)
	if elevator != null:
		if _cam_blend < 0.0:
			_remember_cam()
		_cam_blend = minf(_cam_blend + delta / _BOARD_CAM, 1.0)
		_aim_board(elevator)
	if along < 1.0:
		return
	_exiting = false
	_inside = false
	_cam_blend = -1.0
	_hide_board_gui()
	_move_local(_exit_to, _exit_heading, false, delta)
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", false)
	_quiet()
	_release_street()
	_clear_cogs()
	if _room != null:
		_room.queue_free()
		_room = null
		_car = null
		_out = null


func _move_local(pos: Vector3, heading: float, running: bool, delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	toon.call("visit_friend", pos, heading)
	var actor: ToonActor = toon.call("battle_actor")
	if actor == null:
		return
	if running:
		actor.set_locomotion(9.0, false, false, delta)
		return
	actor.clear_gesture()
	actor.set_locomotion(0.0, false, false, delta)


## Elevator.enterBoarding. The shot sits in front of the open doors.
func _aim_board(elevator: Node3D) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var dest := _before(elevator, 16.0, 5.5)
	var look: Vector3 = elevator.global_transform * Vector3(0.0, 0.0, 5.5)
	var blend := clampf(_cam_blend, 0.0, 1.0)
	camera.global_position = _cam_from.lerp(dest, blend)
	var focus := _look_from.lerp(look, blend)
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


## A spot out in front of the doors. The distance is in street units, so a
## smaller doorway does not pull the camera in.
func _before(elevator: Node3D, distance: float, height: float) -> Vector3:
	var out := (elevator.global_basis * Vector3(0.0, -1.0, 0.0)).normalized()
	return elevator.global_transform * Vector3(0.0, 0.0, height) + out * distance


func _remember_cam() -> void:
	_cam_blend = 0.0
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_cam_from = Vector3.ZERO
		_look_from = Vector3.FORWARD
		return
	_cam_from = camera.global_position
	_look_from = _cam_from - camera.global_basis.z * 12.0


## startCountdownClock. Sign-font digits on the car, just inside the frame.
func _paint_clock(elevator: Node3D, show: bool, left: float) -> void:
	if _clock == null:
		return
	if not show or elevator == null:
		_clock.visible = false
		return
	var face := elevator.global_transform.basis * Vector3(0.0, -1.0, 0.0)
	face.y = 0.0
	if face.length_squared() < 0.0001:
		face = Vector3.FORWARD
	face = face.normalized()
	var right := Vector3.UP.cross(face)
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	right = right.normalized()
	var at: Vector3 = elevator.global_transform * Vector3(0.0, 2.0, 7.5)
	_clock.global_transform = Transform3D(Basis(right, Vector3.UP, face).orthonormalized().scaled(Vector3.ONE * minf(elevator.global_basis.z.length(), 1.0)), at)
	var whole := ceili(left) if left > 0.0 else 0
	var text := str(whole)
	if _clock.text != text:
		_clock.text = text
	_clock.visible = true


func _hide_board_gui() -> void:
	if _hop != null:
		_hop.visible = false
	if _clock != null:
		_clock.visible = false


func _release_riders() -> void:
	if _riders.is_empty():
		return
	var toon := _toon()
	var mine := ToonNet.peer_id()
	for peer in _riders.keys():
		if toon == null:
			continue
		if int(peer) == mine:
			var actor: ToonActor = toon.call("battle_actor")
			if actor != null:
				actor.clear_gesture()
				actor.set_locomotion(0.0, false, false, 0.0)
			continue
		toon.call("unpin_remote", int(peer))
	_riders.clear()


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
	# The button tint is the gray image. The caption stays the light text color.
	caption.modulate = Color(2.0, 2.0, 2.0, 1.0)
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hop.add_child(caption)
	layer.add_child(_hop)


func _build_clock() -> void:
	var root := Node3D.new()
	root.name = "ElevatorClock"
	add_child(root)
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
	root.add_child(_clock)


func _place_hop() -> void:
	if _hop == null:
		return
	var view := get_viewport().get_visible_rect().size
	ToonGui.place(_hop, view, 0.0, 0.8, _HOP_W, _HOP_H)
	var caption := _hop.get_child(0) as Label
	if caption == null:
		return
	ToonGui.style_label(caption, Color(0.9, 0.9, 0.9), maxi(int(round(0.12 * view.y * 0.5)), 8), Color(0, 0, 0, 0), 0)


func _street_elevator(block: int) -> Node3D:
	var buildings := _buildings()
	if buildings == null or not buildings.has_method("elevator_node"):
		return null
	var elevator: Variant = buildings.call("elevator_node", block)
	if elevator is Node3D and is_instance_valid(elevator):
		return elevator
	return null


## CollisionSphere(0, 5, 0, collRadius) on the elevator model. The sphere fills
## the car and meets the doorway. A disk of that radius around the door would
## board you from the sidewalk.
func _car_gap(elevator: Node3D, here: Vector3) -> float:
	var local: Vector3 = elevator.global_transform.affine_inverse() * here
	return local.distance_to(Vector3(0.0, 5.0, 0.0))


func _away_from(elevator: Node3D, here: Vector3) -> bool:
	return _car_gap(elevator, here) > REACH


func _out_heading(elevator: Node3D) -> float:
	if elevator == null:
		return 0.0
	var out := elevator.global_transform.basis * Vector3(0.0, -1.0, 0.0)
	out.y = 0.0
	if out.length_squared() < 0.0001:
		return 0.0
	return _heading_of(out)


func _heading_of(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))


func _aim_ride(elapsed: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _car == null:
		return
	var bob := 4.0
	if elapsed < 0.5:
		bob = 4.0
	elif elapsed < 1.0:
		bob = lerpf(4.0, 3.8, (elapsed - 0.5) / 0.5)
	elif elapsed < 1.5:
		bob = lerpf(3.8, 4.0, (elapsed - 1.0) / 0.5)
	elif elapsed < 2.5:
		bob = 4.0
	elif elapsed < 3.0:
		bob = lerpf(4.0, 4.2, (elapsed - 2.5) / 0.5)
	elif elapsed < 4.0:
		bob = lerpf(4.2, 4.0, (elapsed - 3.0) / 1.0)
	# camera.setPos(0, 14, height), setH(180). Behind the toons, level, out the doors.
	camera.global_position = _car.global_transform * Vector3(0.0, 14.0, bob)
	var look: Vector3 = _car.global_transform * Vector3(0.0, 0.0, bob)
	if camera.global_position.distance_squared_to(look) > 0.04:
		camera.look_at(look, Vector3.UP)


func _fight_of(run: Dictionary) -> Dictionary:
	var want := int(run.get("fight", 0))
	if want == 0:
		return {}
	var snap := ToonNet.latest("fights:%d:%s" % [_district(), _slug()])
	var rows: Variant = snap.get("rows", [])
	if not (rows is Array):
		return {}
	for item in rows:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == want:
			return item
	return {}


func _boss_floor(run: Dictionary) -> bool:
	return int(run.get("floor", 0)) + 1 >= maxi(int(run.get("floors", 1)), 1)


func _play_music(path: String, volume: float) -> void:
	if _tune == path and _music != null and _music.playing:
		return
	_tune = path
	var stream := ToonAudio.stream(path) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	if _music == null:
		_music = ToonAudio.music_player()
		_music.name = "BuildingMusic"
		add_child(_music)
	_music.stream = stream
	_music.volume_db = linear_to_db(volume)
	_music.play()


func _quiet() -> void:
	_tune = ""
	if _music != null:
		_music.stop()


var _street: AudioStreamPlayer
var _street_on := false


func _hold_street() -> void:
	if _street != null and is_instance_valid(_street):
		return
	_street = _street_player()
	if _street == null:
		return
	_street_on = _street.playing
	_street.stop()


func _release_street() -> void:
	var player := _street
	var resume := _street_on
	_street = null
	_street_on = false
	if resume and player != null and is_instance_valid(player):
		player.play()


func _street_player() -> AudioStreamPlayer:
	var current: Node = self
	while current != null:
		for child in current.get_children():
			if child == _music:
				continue
			var player := child as AudioStreamPlayer
			if player != null and str(player.name) == "StreetMusic":
				return player
		current = current.get_parent()
	return null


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


func _slide(car: Node3D, closed: float) -> void:
	if car == null:
		return
	var left := _find(car, "left-door")
	if left == null:
		left = _find(car, "left_door")
	var right := _find(car, "right-door")
	if right == null:
		right = _find(car, "right_door")
	var slide := 3.5 * clampf(closed, 0.0, 1.0)
	if left != null:
		left.position.x = slide
	if right != null:
		right.position.x = -slide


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


func _dept_color(track: String) -> Color:
	if track == "l":
		return Color(0.45, 0.48, 0.62)
	if track == "m":
		return Color(0.4, 0.55, 0.45)
	if track == "s":
		return Color(0.55, 0.42, 0.55)
	return Color(0.55, 0.48, 0.45)


func _place_banner() -> void:
	var view := get_viewport().get_visible_rect().size
	if _banner == null or view.y < 1.0:
		return
	_banner.position = Vector2(view.x * 0.5 - 220.0, view.y * 0.18)
	_banner.size = Vector2(440.0, 48.0)


func _buildings() -> Node:
	return get_parent().get_node_or_null("StreetBuildings")


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


func _mask_remotes(run: Dictionary) -> void:
	var toon := _toon()
	if toon == null or not toon.has_method("remote_actor"):
		return
	var mine := int(run.get("id", -1))
	var away := {}
	for item in _rows():
		if not (item is Dictionary):
			continue
		var other: Dictionary = item
		var together := mine > 0 and int(other.get("id", 0)) == mine
		var state := String(other.get("state", ""))
		var gone := state == "riding" or state == "battle" or state == "victory" or state == "failed" or state == "resting" or state == "floorboard" or state == "maze"
		if together or not gone:
			continue
		for rider in other.get("toons", []):
			if rider is Dictionary:
				away[int((rider as Dictionary).get("id", 0))] = true
	for peer in _hidden.keys():
		if away.has(int(peer)):
			continue
		var actor: ToonActor = toon.call("remote_actor", int(peer))
		if actor != null:
			actor.visible = true
	_hidden = away
	for peer in away.keys():
		var actor: ToonActor = toon.call("remote_actor", int(peer))
		if actor != null:
			actor.visible = false


func _building_rows() -> Array:
	var snap := ToonNet.latest("buildings:%d:%s" % [_district(), _slug()])
	var rows: Variant = snap.get("rows", [])
	if rows is Array:
		return rows
	return []


func _district() -> int:
	var buildings := _buildings()
	if buildings != null:
		return int(buildings.get("district_id"))
	return ToonNet.district_id()


func _slug() -> String:
	var buildings := _buildings()
	if buildings != null:
		return str(buildings.get("street_slug"))
	return ""


func _exact_name(root: Node, needle: String) -> Node:
	if root == null:
		return null
	if str(root.name) == needle:
		return root
	for child in root.get_children():
		var found := _exact_name(child, needle)
		if found != null:
			return found
	return null


func _find(root: Node, needle: String) -> Node3D:
	if root == null:
		return null
	var wanted := needle.to_lower()
	if str(root.name).to_lower().contains(wanted) and root is Node3D:
		return root
	for child in root.get_children():
		var found := _find(child, needle)
		if found != null:
			return found
	return null


func _vec(value: Variant) -> Vector3:
	if value is Array:
		var row: Array = value
		if row.size() >= 3:
			return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return Vector3.ZERO
