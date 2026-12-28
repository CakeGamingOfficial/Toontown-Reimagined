extends Node3D

## The tutorial building the way DistributedTutorialInterior leaves it after
## the intro: the furnished room, the street outside the window, Tutorial Tom
## at the desk, and the toon saved from Make a Toon standing on the rug.

const TOONTOWN_SKY := preload("res://scenes/sky/toontown_sky.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _ARRIVAL := preload("res://scenes/playgrounds/playground_toon.gd")
const _MOTION := preload("res://scenes/interiors/door_motion.gd")
const _FLAT := preload("res://assets/neighborhoods/toontown_central/ttc_paint.gd")
const _BLDG := preload("res://scenes/interiors/shop_door.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _WALK_FEEL := preload("res://scenes/playgrounds/walk_feel.gd")
const _UI_SETTINGS := preload("res://scenes/shticker/ui_settings.gd")
const _GUIDE := preload("res://scenes/interiors/tutorial_guide.gd")
const _DRESS := preload("res://scenes/interiors/tutorial_dress.gd")
const _RECORD := preload("res://scenes/interiors/tutorial_record.gd")
const _ChatSettings := preload("res://scenes/shticker/chat_settings.gd")
const MUSIC_PATH := "res://assets/neighborhoods/tutorial_zone/audio/TC_SZ.ogg"
const MUSIC_VOLUME := 0.8

# Quest script tutorial_mickey, after FREE_LOCALTOON. The script's spot, Panda
# (1.6, 9.8, 0) H 14, put the armchair in front of the camera.
const START_POSITION := Vector3(-1.4, 0.0, -10.6)
const START_HEADING := -8.0
# npc_origin_0 from the tutorial interior. Tom's DNA is NPC 20000.
const TOM_POSITION := Vector3(1.0, 0.0, -22.5)
const TOM_HEADING := 180.0
const WELCOME := "Hey, you must be the new Toon in town! Use the MOVEMENT KEYS to come over here."
# OTPGlobals, with ToonSpeedFactor applied.
const FORWARD_SPEED := 20.0
const REVERSE_SPEED := 10.0
const TURN_SPEED := 100.0
## The slowest a barely tilted stick walks, as a share of the full speed.
const STICK_CREEP := 0.35
# GravityWalker default gravity, and OTPGlobals.ToonJumpForce. Control jumps.
const GRAVITY := 64.348
const JUMP_FORCE := 24.0
const JUMP_LOCK := 0.2
# GravityWalker: impact faster than 30 plays the land animation and waits 0.3s.
const HARD_LAND := -30.0
const HARD_LOCK := 0.3
const COLLISION_PATH := "res://assets/interiors/toontorial/tom_shop.json"
const STREET_FLOOR_PATH := "res://assets/interiors/toontorial/town_shop_floor.json"
const STREET_WALL_PATH := "res://assets/interiors/toontorial/town_shop.json"
const PLAZA_FLOOR_PATH := "res://assets/interiors/toontorial/town_plaza_floor.json"
const PLAZA_WALL_PATH := "res://assets/interiors/toontorial/town_plaza.json"

var _camera: Camera3D
var _player: ToonActor
var _body: CharacterBody3D
var _heading := START_HEADING
var _eye_height := 3.0
var _jumping := false
var _jump_lock := 0.0
var _billboards: Array[Dictionary] = []
var _nametags: Nametags
var _remotes: RemoteToons
var _bubble: Control
var _cutscene := false
var _locked := false
var _welcome_done := false
var _welcome_voiced := false
var _fading := false
var _loadout: ToonLoadout
var _panel: GagPanel
var _meter: LaffMeter
var _briefing: TutorialBriefing
var _tasks: ToonTasks
var _book: ShtickerBook
var _speed: SpeedChat
var _line: PanelContainer
var _line_label: Label
var _line_left := 0.0
var _flunky: Flunky
var _battle: StreetBattle
var _guide: Node
var _outside_dress: Node3D
var _may_skip := false
var _skipping := false
# Far enough out that the camera has room behind the toon.
var _return_spot := Vector3(-29.0, -0.4, -24.5)
var _return_heading := 180.0
var _gate: StaticBody3D
var _shaft: Node3D
var _tunnel_ready := false
var _door_dialog: Control
var _door_stopped := false
var _gate_armed := true
var _hq
var _shop: Node3D
var _plaza := false
var _cam_yaw := 0.0
var _cam_pitch := 0.0
var _cam_distance := 1.0
var _camera_held := false
var _exit_cam := false
var _exit_shot_pos := Vector3.ZERO
var _exit_shot_look := Vector3.ZERO
var _cam_steering := false
var _feel := _WALK_FEEL.new()
var _shown_heading := 0.0
var _gliding := false
var _gait_speed := 0.0
var _gait_turning := false
var _gait_jumping := false
var _right_yaw := 0.0
var _running := false
var _reversing := false
const _CAM_PITCH_HOME := 0.0
const _CAM_PITCH_MIN := -18.0
const _CAM_PITCH_MAX := 42.0
const _CAM_DIST_MIN := 0.38
const _CAM_DIST_MAX := 2.1
const _DOOR := Vector2(-14.2, -24.5)
const _NEED_GAGS := "You need gags! Go talk to\nTutorial Tom!"


func _ready() -> void:
	var tasks := ToonTasks.for_selected()
	if tasks.in_playground:
		_ARRIVAL.teleport_in = true
		ToonLoading.change_to(_PLACES.scene_for(tasks.last_hood))
		return
	TOONTOWN_SKY.ensure(self, "tt")
	_camera = get_node_or_null("Camera") as Camera3D
	if _camera:
		_camera.keep_aspect = Camera3D.KEEP_WIDTH
		_camera.fov = 52.0
		_camera.far = 4000.0
		_camera.current = true
	_ready_music()
	_build_collision()
	_collect_billboards(self)
	_build_bubble()
	_spawn_toons()
	_ready_loadout()
	_spawn_flunky()
	_add_outside_floor()
	add_solid(STREET_WALL_PATH, "StreetWalls")
	_build_exit_gate()
	_start_battle()
	_place_shop_shell()
	_place_camera()
	var geometry := get_node_or_null("Geometry")
	if geometry:
		close_landmark_doors(geometry)
		_DRESS.shop(_find(geometry, "Interior"))
	_outside_dress = _DRESS.outside(self, _find(geometry, "Street"), _shop)
	_may_skip = _RECORD.finished_before()
	_guide = _GUIDE.new()
	_guide.name = "Guide"
	add_child(_guide)
	_guide.call("setup", self, _camera, _may_skip)
	if _tasks != null and _tasks.book_ready():
		_open_plaza()
	else:
		# tutorial_mickey. A toon who already has the book comes back on the
		# street instead of watching Mickey run in again.
		_begin_arrival()
	# The welcome card and the Flunky tag are created at the control origin.
	# Place them before the first draw so they do not flash in the corner.
	_place_tags()
	_place_bubble()
	_paint_room()


func _process(delta: float) -> void:
	TOONTOWN_SKY.ensure(self, "tt")
	_glide(delta)
	if _cutscene or _locked or _fading or (_book != null and _book.is_open()):
		_release_camera_mouse(true)
	_show_shop_shell()
	var tom := get_node_or_null("Tutorial Tom") as ToonActor
	if tom:
		# The welcome and the quest movie both keep him in the talk cycle
		# unless a gesture (the pointing hand, the raised hand) is playing.
		if _cutscene or not _welcome_done:
			tom.set_dialogue(delta)
		else:
			tom.set_locomotion(0.0, false, false, delta)
	MagicWords.maintain(self)
	var book_open := _book != null and _book.is_open()
	if MagicWords.detached_camera() and not _cutscene and not _camera_held and not book_open:
		MagicWords.fly_camera(_camera, delta)
	elif _exit_cam:
		_frame_shop_exit()
	elif not _camera_held and (not _cutscene or (_hq != null and _hq.inside())):
		_stick_look(delta)
		_place_camera()
	_face_billboards()
	_place_tags()
	if _gate != null and _briefing != null and _briefing.finished:
		_gate.queue_free()
		_gate = null
	if _door_dialog != null and Input.is_action_just_pressed("ui_accept"):
		_close_need_gags()
	if not _cutscene and not _welcome_done:
		_place_bubble()
	elif _bubble and (_cutscene or _welcome_done):
		_bubble.visible = false
	_idle_flippy(delta)
	_place_line()


func _physics_process(delta: float) -> void:
	if _locked or _door_stopped:
		return
	if _hq != null and _hq.inside():
		_walk(delta)
		if not _cutscene:
			_hq.consider_inside(_body)
		return
	_walk(delta)
	_approach_tom()
	_try_door()
	_try_battle()
	_consider_flippy()
	_try_tunnel()
	if _hq != null and not _cutscene:
		_hq.consider(_body)


func _spawn_toons() -> void:
	var style := _player_style()
	if style:
		_body = CharacterBody3D.new()
		_body.name = "Player"
		_body.floor_snap_length = 0.6
		_body.floor_max_angle = deg_to_rad(50.0)
		_body.safe_margin = 0.04
		_body.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		_body.up_direction = Vector3.UP
		add_child(_body)
		# Sit just above the floor so the capsule is not already inside it.
		_body.position = START_POSITION + Vector3(0.0, 0.2, 0.0)
		_player = _spawn(style, Vector3.ZERO, START_HEADING, _body)
		_player.footsteps = true
		_player.paced = true
		_add_capsule()
		_add_tag(_player, style.display_name(), "player")
		_player.set_meta("av", ToonRoster.avatar_id())
		var current := get_tree().current_scene
		var here := current.scene_file_path if current != null else ""
		if ToonSocial.visit_on and ToonSocial.visit_scene == here and _body != null:
			ToonSocial.visit_on = false
			_body.global_position = ToonSocial.visit_point
			_face(_player, ToonSocial.visit_heading)
		_remotes = RemoteToons.new()
		_remotes.name = "RemoteToons"
		add_child(_remotes)
		_remotes.bind(self, _body, _player, _nametag_board())
	var tom := _spawn(_tom_style(), TOM_POSITION, TOM_HEADING, self)
	tom.follows_ground = true
	_add_tag(tom, "Tutorial Tom", "npc")
	_cache_eye_height()


func _player_style() -> ToonStyle:
	var selected := ToonRoster.selected_style()
	if selected:
		return selected
	for index in ToonRoster.SLOT_COUNT:
		var slot := ToonRoster.get_slot(index)
		if slot:
			return slot
	return null


func _tom_style() -> ToonStyle:
	# TutorialBuildingAI colors and clothes. The head he wears is the tall
	# skull with the short muzzle.
	var style := ToonStyle.new()
	style.first_name = "Tutorial"
	style.last_name = "Tom"
	style.gender = "m"
	style.head = "dls"
	style.torso = "ms"
	style.legs = "m"
	style.arm_color = 7
	style.glove_color = 0
	style.leg_color = 7
	style.head_color = 7
	style.top_tex = 2
	style.top_color = 6
	style.bot_tex = 2
	style.bot_color = 16
	return style


func _spawn(style: ToonStyle, where: Vector3, heading: float, parent: Node) -> ToonActor:
	var actor := ToonActor.new()
	actor.name = style.display_name()
	parent.add_child(actor)
	actor.position = where
	actor.show_style(style)
	_face(actor, heading)
	actor.set_locomotion(0.0, false, false, 0.0)
	return actor


func fit_hq_body() -> void:
	# The radius-1 tube stands on the landing and floats over the 45-degree stairs.
	var collision := _body.get_node_or_null("BodyCapsule") as CollisionShape3D
	if collision == null:
		return
	var shape := collision.shape as CapsuleShape3D
	if shape == null:
		return
	shape.radius = 0.35
	shape.height = maxf(shape.height, shape.radius * 2.0 + 0.2)
	collision.shape = shape


func restore_street_body() -> void:
	var collision := _body.get_node_or_null("BodyCapsule") as CollisionShape3D
	if collision == null:
		return
	var shape := collision.shape as CapsuleShape3D
	if shape == null:
		return
	shape.radius = 1.0
	shape.height = maxf(shape.height, shape.radius * 2.0 + 0.2)
	collision.shape = shape


func _add_capsule() -> void:
	# Avatar.initializeBodyCollisions uses a tube of radius 1.
	var height := 3.0
	var head := _find(_player, "def_head")
	if head:
		height = maxf(head.global_position.y - _body.global_position.y + 0.5, 2.4)
	var shape := CapsuleShape3D.new()
	shape.radius = 1.0
	shape.height = maxf(height, shape.radius * 2.0 + 0.2)
	var collision := CollisionShape3D.new()
	collision.name = "BodyCapsule"
	collision.shape = shape
	collision.position = Vector3(0.0, shape.height * 0.5, 0.0)
	_body.add_child(collision)


func _build_collision() -> void:
	if not FileAccess.file_exists(COLLISION_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COLLISION_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var faces := PackedVector3Array()
	for triangle in parsed.get("triangles", []):
		if triangle.size() < 9:
			continue
		var a := Vector3(float(triangle[0]), float(triangle[1]), float(triangle[2]))
		var b := Vector3(float(triangle[3]), float(triangle[4]), float(triangle[5]))
		var c := Vector3(float(triangle[6]), float(triangle[7]), float(triangle[8]))
		faces.append(a)
		faces.append(b)
		faces.append(c)
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var solid := StaticBody3D.new()
	solid.name = "InteriorCollision"
	var collision := CollisionShape3D.new()
	collision.shape = shape
	solid.add_child(collision)
	add_child(solid)
	_add_floor_slab(faces)


func add_solid(path: String, node_name: String) -> void:
	if get_node_or_null(node_name) != null or not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var faces := PackedVector3Array()
	for triangle in parsed.get("triangles", []):
		if triangle.size() < 9:
			continue
		faces.append(Vector3(float(triangle[0]), float(triangle[1]), float(triangle[2])))
		faces.append(Vector3(float(triangle[3]), float(triangle[4]), float(triangle[5])))
		faces.append(Vector3(float(triangle[6]), float(triangle[7]), float(triangle[8])))
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var solid := StaticBody3D.new()
	solid.name = node_name
	var collision := CollisionShape3D.new()
	collision.shape = shape
	solid.add_child(collision)
	add_child(solid)


func _add_floor_slab(faces: PackedVector3Array) -> void:
	# The exported floor is a handful of huge, paper-thin triangles. Jolt drops
	# a character straight through those when the capsule starts on top of them.
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	var found := false
	for index in range(0, faces.size(), 3):
		var a := faces[index]
		var b := faces[index + 1]
		var c := faces[index + 2]
		var normal := (b - a).cross(c - a)
		if absf(normal.y) < absf(normal.x) or absf(normal.y) < absf(normal.z) or normal.y <= 0.0:
			continue
		if absf(a.y - b.y) > 0.05 or absf(a.y - c.y) > 0.05 or a.y > 0.25:
			continue
		found = true
		for point in [a, b, c]:
			low = low.min(point)
			high = high.max(point)
	if not found:
		return
	var slab := StaticBody3D.new()
	slab.name = "Floor"
	var box := BoxShape3D.new()
	box.size = Vector3(high.x - low.x, 1.0, high.z - low.z)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = Vector3((low.x + high.x) * 0.5, high.y - 0.5, (low.z + high.z) * 0.5)
	slab.add_child(collision)
	add_child(slab)


func _walk(delta: float) -> void:
	if _player == null or _body == null:
		return
	# Doors measure from where the toon really is.
	_player.position = Vector3.ZERO
	var stood := _body.position
	var faced := _shown_heading
	_feel.begin()
	var forward_held := _KEYS.held("forward")
	var back_held := _KEYS.held("back")
	var left_held := _KEYS.held("left")
	var right_held := _KEYS.held("right")
	var aim_held := _KEYS.aim_held()
	# The book clips replace walking until the toon closes it.
	if _player != null and (_player.holding_book() or _player.holding_emote()):
		forward_held = false
		back_held = false
		left_held = false
		right_held = false
	# Right-click turns the side keys into a full run across the camera.
	if MagicWords.detached_camera():
		forward_held = false
		back_held = false
		left_held = false
		right_held = false
	var strafe := 0.0
	if aim_held and not forward_held and not back_held:
		if left_held:
			strafe += 1.0
		if right_held:
			strafe -= 1.0
	var turn := 0.0
	if strafe == 0.0:
		if left_held:
			turn += _KEYS.amount("left")
		if right_held:
			turn -= _KEYS.amount("right")
	# A side key with forward or back walks on the slant and leaves the camera
	# where it is. Letting go of forward or back goes back to turning.
	var slant := 0.0
	if strafe == 0.0 and forward_held != back_held and left_held != right_held and _UI_SETTINGS.diagonal_on():
		if _KEYS.pressed("left" if left_held else "right"):
			slant = _feel.slant(1.0 if left_held else -1.0, forward_held)
			turn = 0.0
	_heading += _feel.turn(turn * TURN_SPEED, delta)
	var speed := 0.0
	var turning := turn != 0.0
	var running := forward_held and not back_held
	var reversing := back_held and not forward_held
	# A right-click orbit made while standing is the new forward or back.
	# Adopt it on the first step, without waiting for another drag.
	if (running and not _running) or (reversing and not _reversing):
		_adopt_right_aim()
	_running = running
	_reversing = reversing
	var move_heading := _heading
	var side_step := 0.0
	if strafe != 0.0:
		side_step = _cam_yaw + 90.0 * strafe
		move_heading = _heading + side_step
		speed = FORWARD_SPEED
	elif running:
		speed = FORWARD_SPEED
	elif reversing:
		speed = -REVERSE_SPEED
	if slant != 0.0:
		side_step = slant
		move_heading = _heading + slant
	speed *= lerpf(STICK_CREEP, 1.0, _KEYS.stride())
	var forward := _forward(move_heading)
	speed *= MagicWords.run_scale()
	var on_floor := _body.is_on_floor()
	var ground := _feel.move(Vector2(forward.x, forward.z) * speed, on_floor, delta)
	_body.velocity.x = ground.x
	_body.velocity.z = ground.y
	var jumped := false
	var impact := _body.velocity.y
	if on_floor:
		if _jump_lock > 0.0:
			_jump_lock = maxf(_jump_lock - delta, 0.0)
	var may_jump := not _player.holding_book()
	if _feel.wants_jump(_KEYS.held("jump"), may_jump, on_floor, _jump_lock > 0.0, _jumping, delta):
		_body.velocity.y = JUMP_FORCE
		jumped = true
		_jumping = true
	elif on_floor:
		_body.velocity.y = -2.0
		_jumping = false
	else:
		_body.velocity.y -= GRAVITY * delta
		impact = _body.velocity.y
	# Snap would glue a rising toon back onto the floor.
	_body.floor_snap_length = 0.0 if _body.velocity.y > 0.0 else 0.6
	_body.move_and_slide()
	# Sidewalks sit at -0.5. Anything under -2 has left the street. The HQ pit is at -5.
	var void_y := -2.0
	if _hq != null and _hq.inside():
		void_y = -12.0
	if _body.position.y < void_y and not MagicWords.noclip():
		_body.velocity = Vector3.ZERO
		_body.position = _return_spot
		_heading = _return_heading
		_feel.stop()
		_jumping = false
	elif not on_floor and _body.is_on_floor() and not jumped:
		_jumping = false
		if impact < HARD_LAND:
			_player.hard_land()
			_jump_lock = HARD_LOCK
		elif impact < -5.0:
			_jump_lock = JUMP_LOCK
			_player.soft_land()
	_face(_player, _heading + _feel.face(side_step, delta))
	_gait_speed = speed
	_gait_turning = turning
	_gait_jumping = _jumping or jumped
	_feel.stepped(_body.position - stood, _shown_heading - faced)
	if _remotes != null:
		_remotes.note(_heading + side_step, speed, turning, _jumping or jumped, not _player.visible)


## The walk runs 60 times a second. Draw the toon and play its legs on every
## frame, on the way from the last step to this one.
func _glide(delta: float) -> void:
	if _player == null:
		return
	if not _feel.walking() or _locked or _door_stopped:
		if _gliding:
			_gliding = false
			_feel.settle()
			_player.position = Vector3.ZERO
		return
	_gliding = true
	_player.position = _feel.moved_behind()
	var facing := _shown_heading
	_face(_player, facing + _feel.faced_behind())
	_shown_heading = facing
	_player.set_locomotion(_gait_speed, _gait_turning, _gait_jumping, delta)


func _place_camera() -> void:
	if _camera == null:
		return
	var feet := START_POSITION
	var heading := START_HEADING
	if _player:
		feet = _player.global_position
		heading = _heading + _feel.turned_behind()
	# Taken once from the toon's legs, torso, and head. A live head joint
	# follows the idle and the jump, and that bob is what makes the camera sick.
	# The resting camera sits at that height, the original distance behind.
	var height := _eye_height
	var zoom := _feel.zoom(_cam_distance)
	var orbit := heading + _cam_yaw + _feel.glide_yaw
	var forward := _forward(orbit)
	var target := feet + Vector3(0.0, height, 0.0)
	var distance := 9.0 * (height / 3.0) * zoom
	var pitch := deg_to_rad(_cam_pitch + _feel.glide_pitch)
	var horizontal := distance * cos(pitch)
	var cam := target - forward * horizontal + Vector3(0.0, distance * sin(pitch), 0.0)
	# Behind the toon here is the shop wall. Shorten that line until the camera
	# clears the wall, so it stays behind them instead of swinging to their side.
	if not _in_toms_shop() and not _plaza and cam.x > -20.6:
		var wall_x := -20.6
		if absf(forward.x) > 0.05:
			var pull := clampf((target.x - wall_x) / forward.x, 1.5, horizontal)
			var lift := 0.0
			if horizontal > 0.01:
				lift = distance * sin(pitch) * (pull / horizontal)
			cam = target - forward * pull + Vector3(0.0, lift, 0.0)
		if cam.x > wall_x:
			cam.x = wall_x
	_camera.global_position = cam
	if cam.distance_squared_to(target) > 0.04:
		_camera.look_at(target, Vector3.UP)


func _cache_eye_height() -> void:
	_eye_height = 3.0
	if _player == null:
		return
	_eye_height = _player.clamped_height()


func _face(actor: Node3D, heading: float) -> void:
	# show_style stands the Z-up parts up and adds a turn for Make a Toon.
	# Replace that with the Panda heading. Positive H is a left turn.
	if actor == _player:
		_shown_heading = heading
	var body_scale := actor.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * body_scale)


func _stick_look(delta: float) -> void:
	if _cutscene or _locked or _fading or (_book != null and _book.is_open()):
		return
	var look := _KEYS.look_eased()
	if look.length_squared() < 0.0001:
		return
	var yaw := -look.x * 110.0 * delta
	_cam_pitch = clampf(_cam_pitch + look.y * 70.0 * delta, _CAM_PITCH_MIN, _CAM_PITCH_MAX)
	var steering := _KEYS.held("forward") or _KEYS.held("back")
	if _KEYS.aim_held() and steering:
		if not _cam_steering:
			_heading += _cam_yaw
			_feel.heading_jumped(_cam_yaw)
			_cam_yaw = 0.0
			_cam_steering = true
		_heading += yaw
		_right_yaw = 0.0
	else:
		_cam_steering = false
		_cam_yaw += yaw
		if _KEYS.aim_held():
			_right_yaw += yaw


func _steer_camera(event: InputEvent) -> void:
	if _cutscene or _locked or _fading or (_book != null and _book.is_open()):
		_release_camera_mouse(true)
		return
	if event is InputEventJoypadButton:
		var pad := event as InputEventJoypadButton
		if pad.pressed and pad.button_index == JOY_BUTTON_RIGHT_STICK:
			_feel.recenter(_cam_yaw, _cam_pitch - _CAM_PITCH_HOME)
			_cam_yaw = 0.0
			_right_yaw = 0.0
			_cam_pitch = _CAM_PITCH_HOME
			_cam_distance = 1.0
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		var drag := button.button_index == MOUSE_BUTTON_LEFT or button.button_index == MOUSE_BUTTON_RIGHT
		if drag and button.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif drag:
			_release_camera_mouse()
		if not button.pressed:
			return
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_distance = maxf(_CAM_DIST_MIN, _cam_distance - 0.14)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_distance = minf(_CAM_DIST_MAX, _cam_distance + 0.14)
		elif button.button_index == MOUSE_BUTTON_MIDDLE:
			_feel.recenter(_cam_yaw, _cam_pitch - _CAM_PITCH_HOME)
			_cam_yaw = 0.0
			_right_yaw = 0.0
			_cam_pitch = _CAM_PITCH_HOME
			_cam_distance = 1.0
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var left := (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		var right := (motion.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
		if not left and not right:
			return
		var drag := _KEYS.drag(motion.relative)
		var yaw := -drag.x * 0.18
		# Down looks down. The camera climbs the sphere and stays aimed at the toon.
		_cam_pitch = clampf(_cam_pitch + drag.y * 0.1, _CAM_PITCH_MIN, _CAM_PITCH_MAX)
		var steering := _KEYS.held("forward") or _KEYS.held("back")
		if right and steering:
			# Forward and back keep the camera behind the toon and follow the drag.
			if not _cam_steering:
				_heading += _cam_yaw
				_feel.heading_jumped(_cam_yaw)
				_cam_yaw = 0.0
				_cam_steering = true
			_heading += yaw
			_right_yaw = 0.0
		else:
			_cam_steering = false
			_cam_yaw += yaw
			if right:
				_right_yaw += yaw


func _adopt_right_aim() -> void:
	if absf(_right_yaw) < 0.01:
		return
	_heading += _right_yaw
	_feel.heading_jumped(_right_yaw)
	_cam_yaw -= _right_yaw
	_right_yaw = 0.0


func _release_camera_mouse(force := false) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if not force and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _tag_hidden(actor: Node3D, point: Vector3) -> bool:
	if _camera == null or _camera.is_position_behind(point):
		return true
	# The player's own card floats above his head, so his body is not in the way.
	if actor == _player:
		return false
	# Harry stands inside the HQ trimesh. A ray from the interior camera hits
	# that shell before his card, so the card never appears.
	if _actor_in_hq(actor):
		return false
	var world := get_world_3d()
	if world == null:
		return false
	var origin := _camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, point)
	query.collide_with_areas = false
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	# Tom's card was drawing on top of the player. A body or a wall in front hides it.
	return origin.distance_to(hit.position) < origin.distance_to(point) - 0.3


func _actor_in_hq(actor: Node) -> bool:
	var node: Node = actor
	while node != null:
		if node.name == "HQInterior":
			return true
		node = node.get_parent()
	return false


func _forward(heading: float) -> Vector3:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	return upright * Vector3(0, 1, 0)


func _hud() -> CanvasLayer:
	var layer := get_node_or_null("Hud") as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "Hud"
		add_child(layer)
	return layer


func hud() -> CanvasLayer:
	return _hud()


func set_cutscene(active: bool, hide_player: bool = true) -> void:
	_cutscene = active
	_locked = active
	if _player == null:
		return
	# Quest close-ups look through the spot the player walks to, so those
	# shots hide the actor. The arrival and the battle keep them in frame.
	if not active:
		_settle_player()
		_player.visible = true
	elif hide_player:
		_player.visible = false
	# The mesh hide is local. Publish a stand so other toons see you there
	# instead of the last walk, and instead of a missing toon.
	if active and hide_player and _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)


## Scenes place the toon a little above the ground. Left there, the toon would
## fall that gap and play a landing the moment the player got control.
func _settle_player() -> void:
	if _body == null or not _body.is_inside_tree():
		return
	_body.velocity = Vector3.ZERO
	_jumping = false
	var drop := Vector3.DOWN * 1.2
	if not _body.test_move(_body.global_transform, drop):
		return
	_body.move_and_collide(drop)
	# Tells the body it is standing, so the first step does not count as a landing.
	_body.floor_snap_length = 0.6
	_body.apply_floor_snap()


func in_cutscene() -> bool:
	return _cutscene or _door_stopped


func hold_camera(held: bool) -> void:
	_camera_held = held


func dismiss_welcome() -> void:
	_welcome_done = true
	if _bubble:
		_bubble.visible = false


func quiet_shop_speech() -> void:
	# The plaza camera can see the shop Tom's spot. His greeting stays in the
	# building; the street cutscene speaks with its own actor.
	dismiss_welcome()
	var briefing := get_node_or_null("Briefing")
	if briefing != null and briefing.has_method("hide_speech"):
		briefing.call("hide_speech")


func face_tom(heading: float) -> void:
	var tom := get_node_or_null("Tutorial Tom") as Node3D
	if tom:
		_face(tom, heading)


func place_player(where: Vector3, heading: float) -> void:
	if _body == null or _player == null:
		return
	_body.position = where
	_heading = heading
	_face(_player, heading)


func note_plaza(where: Vector3, heading: float) -> void:
	_return_spot = where
	_return_heading = heading


func settle_camera() -> void:
	_place_camera()


func add_nametag(actor: Node3D, text: String, color: Color) -> void:
	_add_tag(actor, text, "npc", color)


func prepare_hq() -> void:
	if _hq == null:
		_hq = load("res://scenes/interiors/tutorial_hq.gd").new()
		_hq.name = "TutorialHQ"
		add_child(_hq)
	_hq.setup(self)


func face_actor(actor: Node3D, heading: float) -> void:
	_face(actor, heading)
	if actor == _player:
		_heading = heading


## SuitPlannerTutorialAI.requestBattle. A street owns the battle cell, the
## way SuitPlannerBase.battlePosDict does for every zone. The cog who starts
## the fight walks here; the cell is not his. Panda (35, 20, 0), through the
## street backdrop at (-17, 42) heading 180.
func battle_cell() -> Vector3:
	return Vector3(-52.0, 0.0, -22.0)


func _start_battle() -> void:
	_battle = StreetBattle.new()
	_battle.name = "StreetBattle"
	add_child(_battle)
	_battle.setup(self, _body, _player, _flunky, _loadout, _tasks, _camera, _meter, _book, _hud())


func _try_battle() -> void:
	if _battle == null or _briefing == null or not _briefing.finished or _body == null:
		return
	_battle.consider(_body.global_position)


func adopt_record(record: Dictionary) -> void:
	if _loadout != null:
		_loadout.apply_dict(record)
	if _tasks != null:
		_tasks.apply_dict(record)


func _ready_loadout() -> void:
	_loadout = ToonLoadout.for_selected()
	_panel = GagPanel.new()
	_panel.name = "GagPanel"
	_panel.setup(_loadout)
	_panel.visible = false
	_hud().add_child(_panel)
	_meter = LaffMeter.new()
	_meter.name = "LaffMeter"
	_meter.setup(_player_style())
	_meter.follow(_loadout)
	_meter.visible = false
	_hud().add_child(_meter)
	_briefing = TutorialBriefing.new()
	_briefing.name = "Briefing"
	add_child(_briefing)
	_briefing.setup(self, _meter, _loadout)
	_tasks = ToonTasks.for_selected()
	ToonNet.claim_toon()
	# The claim puts the bank row back, including experience and Laff from a
	# lesson the player left early. Start this one from empty tracks and full Laff.
	_loadout.resume_tutorial()
	if _tasks.has_laff_meter():
		_meter.visible = true
		_dock_meter()
	var view_port := get_viewport()
	if view_port != null and not view_port.size_changed.is_connected(_dock_meter):
		view_port.size_changed.connect(_dock_meter)
	_book = ShtickerBook.new()
	_book.name = "ShtickerBook"
	_hud().add_child(_book)
	_book.setup(_tasks, _loadout)
	_speed = SpeedChat.new()
	_speed.name = "SpeedChat"
	_hud().add_child(_speed)
	_speed.setup(_tasks)
	_speed.phrase_said.connect(say_line)
	var friends := FriendsList.new()
	friends.name = "FriendsList"
	_hud().add_child(friends)
	var avatar_panel := (load("res://scenes/toons/toon_avatar_panel.gd") as GDScript).new() as Control
	avatar_panel.name = "ToonAvatarPanel"
	_hud().add_child(avatar_panel)


func tasks() -> ToonTasks:
	return _tasks


func _dock_meter() -> void:
	if _meter == null or not _meter.visible:
		return
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	_meter.dock(view)


func local_toon() -> ToonActor:
	return _player


func shticker() -> ShtickerBook:
	return _book


func speedchat() -> SpeedChat:
	return _speed


func say_line(text: String) -> void:
	if _line == null:
		_line = PanelContainer.new()
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_line.z_index = 15
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.98)
		box.border_color = Color(0.05, 0.05, 0.05)
		box.set_border_width_all(3)
		box.set_corner_radius_all(16)
		box.content_margin_left = 12
		box.content_margin_right = 16
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		_line.add_theme_stylebox_override("panel", box)
		_line_label = Label.new()
		_line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ToonGui.style_label(_line_label, Color(0.05, 0.05, 0.08), 22, Color(0, 0, 0, 0), 0)
		_line.add_child(_line_label)
		Nametags.under(_hud()).add_child(_line)
	ToonGui.show_speech(_line_label, text, 22)
	_line_left = maxf(2.8, float(text.length()) * 0.045)
	_line.visible = _book == null or not _book.is_open()
	_place_line()
	ToonSpeech.speak(_player, text)


func _spawn_flunky() -> void:
	_flunky = Flunky.new()
	_flunky.name = "Flunky"
	add_child(_flunky)
	_flunky.pace_outside()
	var flunky_tag := _add_tag(_flunky, "Flunky\n%s\nLevel %d" % [Cog.dept_name("c"), _flunky.cog_level], "cog")
	flunky_tag.set_meta("cog_name", "Flunky")
	flunky_tag.set_meta("dept", "c")


func _place_shop_shell() -> void:
	# TT_A1 is the shop Tom is standing in. The room export leaves the shell out
	# so it does not box in the interior. It goes back on once you step outside.
	var packed := load("res://assets/interiors/toontorial/tutorial_shop.glb") as PackedScene
	if packed == null:
		return
	_shop = packed.instantiate()
	_shop.name = "TutorialShop"
	add_child(_shop)
	_show_shop_shell()


func _paint_room() -> void:
	var geometry := get_node_or_null("Geometry")
	if geometry:
		_FLAT.paint(geometry)
	if _shop:
		_FLAT.paint(_shop)


func _in_toms_shop() -> bool:
	return _body != null and not _plaza and _body.position.x > -16.2 and _body.position.z > -30.2 and _body.position.z < 10.2


func _show_shop_shell() -> void:
	var inside := _in_toms_shop()
	var room := _find(get_node_or_null("Geometry"), "Interior")
	if room:
		room.visible = inside
	var tom := get_node_or_null("Tutorial Tom") as Node3D
	if tom:
		tom.visible = inside
	if _shop:
		_shop.visible = not inside and not _plaza


func paint_flat(node: Node) -> void:
	_FLAT.paint(node)


func open_plaza() -> void:
	# The reward street replaces the shop block. Leave the shop collision on and
	# it becomes a wall in the middle of that street, because the mesh is hidden.
	_plaza = true
	var street := get_node_or_null("TutorialStreet") as Node3D
	if street != null:
		_DRESS.plaza(street, TutorialFlippy.SHIFT_X, -TutorialFlippy.SHIFT_Y)
	if is_instance_valid(_outside_dress):
		_outside_dress.queue_free()
	if _shop:
		_shop.visible = false
	for node_name in ["InteriorCollision", "Floor", "OutsideFloor", "ExitGate", "StreetWalls"]:
		var body := get_node_or_null(node_name) as CollisionObject3D
		if body:
			body.collision_layer = 0
			body.collision_mask = 0


func lay_ground(path: String, top: float, node_name: String) -> void:
	if get_node_or_null(node_name) != null:
		return
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_ARRAY:
		return
	var slab := StaticBody3D.new()
	slab.name = node_name
	for entry in parsed:
		if typeof(entry) != TYPE_ARRAY or entry.size() < 4:
			continue
		var box := BoxShape3D.new()
		box.size = Vector3(float(entry[2]), 1.0, float(entry[3]))
		var collision := CollisionShape3D.new()
		collision.shape = box
		collision.position = Vector3(float(entry[0]), top - 0.5, float(entry[1]))
		slab.add_child(collision)
	add_child(slab)


func _build_exit_gate() -> void:
	# TutorialBuildingAI locks the inside door with TALK_TO_TOM until the
	# gag handoff. The wall fills the doorway the exit check uses.
	var gate := StaticBody3D.new()
	gate.name = "ExitGate"
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 4.2, 8.0)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = Vector3(_DOOR.x - 0.6, 2.1, _DOOR.y)
	gate.add_child(collision)
	add_child(gate)
	_gate = gate


func _add_outside_floor() -> void:
	# One slab reaches under the whole town and past the end of the tunnel,
	# so a toon can never step off the edge of it and fall.
	lay_ground(STREET_FLOOR_PATH, -0.5, "OutsideFloor")


func _approach_tom() -> void:
	if _briefing == null or _briefing.started or _body == null:
		return
	var tom := get_node_or_null("Tutorial Tom") as Node3D
	if tom == null:
		return
	var here := Vector2(_body.position.x, _body.position.z)
	var there := Vector2(tom.position.x, tom.position.z)
	var distance := here.distance_to(there)
	var pushing := _KEYS.held("forward") and _body.get_real_velocity().length() < 0.4
	if distance < 8.0 or (distance < 12.0 and pushing):
		_briefing.start()


func _open_plaza() -> void:
	# The playground loads while the toon is still on the street, so the
	# tunnel iris is not stuck on a black screen.
	_LINKS.request_scene(_PLACES.scene_for(_PLACES.TTC))
	# A toon who already has the book comes back on the street outside HQ,
	# looking down toward the tunnel, instead of starting over in the shop.
	if get_node_or_null("TutorialStreet") == null:
		var packed := load("res://assets/neighborhoods/tutorial_zone/tutorial_zone.glb") as PackedScene
		if packed == null:
			return
		var zone := packed.instantiate()
		zone.name = "TutorialStreet"
		add_child(zone)
		# The street colors are already the Panda values. A lit material on
		# top of them is what blows this block out after the battle.
		_FLAT.paint(zone)
		_hide_named(zone, "sky")
		adopt_billboards(zone)
		close_landmark_doors(zone)
	var interior := get_node_or_null("Geometry") as Node3D
	if interior:
		interior.visible = false
	dismiss_welcome()
	var tom := get_node_or_null("Tutorial Tom") as Node3D
	if tom:
		tom.visible = false
	if _flunky:
		_flunky.visible = false
	prepare_hq()
	var placed := false
	if _hq != null and _hq.has_method("stand_at_tunnel"):
		placed = bool(_hq.call("stand_at_tunnel"))
	if not placed:
		if interior:
			interior.visible = true
		if tom:
			tom.visible = true
		if _flunky:
			_flunky.visible = true
		return
	open_plaza()
	lay_ground(PLAZA_FLOOR_PATH, 0.0, "PlazaFloor")
	add_solid(PLAZA_WALL_PATH, "PlazaWalls")
	if _body:
		_body.velocity = Vector3.ZERO
	settle_camera()


func _hide_named(node: Node, piece: String) -> void:
	if piece in node.name.to_lower():
		if node is Node3D:
			(node as Node3D).visible = false
		return
	for child in node.get_children():
		_hide_named(child, piece)


func _consider_flippy() -> void:
	if _tasks == null or not _tasks.book_ready() or _tasks.met_flippy or _body == null:
		return
	var street := get_node_or_null("TutorialStreet") as Node3D
	if street == null or not street.visible:
		return
	if get_node_or_null("FlippyMovie") != null:
		return
	var flippy := street.get_node_or_null("Flippy") as ToonActor
	if flippy == null:
		flippy = TutorialFlippy.spawn(street, self)
	var here := Vector2(_body.global_position.x, _body.global_position.z)
	var there := Vector2(flippy.global_position.x, flippy.global_position.z)
	var distance := here.distance_to(there)
	var pushing := _KEYS.held("forward") and _body.get_real_velocity().length() < 0.4
	if distance < 8.0 or (distance < 12.0 and pushing):
		var movie := TutorialFlippy.new()
		movie.name = "FlippyMovie"
		add_child(movie)
		movie.play(self, flippy)


func _idle_flippy(delta: float) -> void:
	if _cutscene:
		return
	var street := get_node_or_null("TutorialStreet") as Node3D
	if street == null:
		return
	var flippy := street.get_node_or_null("Flippy") as ToonActor
	if flippy == null or not flippy.is_visible_in_tree():
		return
	flippy.set_locomotion(0.0, false, false, delta)


func _place_line() -> void:
	if _line == null or _camera == null:
		return
	_line_left = maxf(_line_left - get_process_delta_time(), 0.0)
	if _line_left <= 0.0 or _player == null or not _player.visible or (_book != null and _book.is_open()):
		_line.visible = false
		return
	var head := _find(_player, "def_head")
	var point := _player.global_position + Vector3(0.0, 3.6, 0.0)
	if head:
		point = head.global_position + Vector3(0.0, 0.7, 0.0)
	if _camera.is_position_behind(point):
		_line.visible = false
		return
	_line.visible = true
	_line.reset_size()
	var screen := _camera.unproject_position(point)
	_line.position = screen - Vector2(_line.size.x * 0.5, _line.size.y + 8.0)


func _try_door() -> void:
	if _fading or _briefing == null or _body == null or _door_stopped:
		return
	var here := Vector2(_body.position.x, _body.position.z)
	if not _briefing.finished:
		_try_locked_door(here)
		return
	if not _KEYS.held("forward"):
		return
	if here.distance_to(_DOOR) > 4.5 or _body.position.x < -16.5:
		return
	_leave_toms_shop()


## The same leave as every other toon door: stand on the right jamb, the right
## panel swings, then the walk through irises out. The street is already in
## this scene, so the iris lifts on that shop's outside door as the toon steps out.
func _leave_toms_shop() -> void:
	_fading = true
	_locked = true
	if _body:
		_body.velocity = Vector3.ZERO
	var origin := _find(self, "door_origin")
	var door := _shop_door(origin)
	if origin != null and door != null and _style_shop_door(door):
		# The player is on the +X side of this door, inside the shop.
		_ready_shop_door(door, Vector3(1.0, 0.0, 0.0))
		if _MOTION.open_in(self, door):
			await _line_up_shop(origin)
			await _walk_out_shop(origin)
			_shut_shop_door(door)
		else:
			await _cover_shop()
	else:
		await _cover_shop()
	await _step_out_of_shop()
	_locked = false
	_fading = false


func _shop_door(origin: Node3D) -> Node3D:
	if origin == null:
		return null
	for child in origin.get_children():
		if child is Node3D and str(child.name).begins_with("door_double_"):
			return child as Node3D
	return null


func _style_shop_door(door: Node3D) -> bool:
	for child in door.get_children():
		var piece := str(child.name)
		var renamed := ""
		if piece.ends_with("_hole_left"):
			renamed = "doorFrameHoleLeft"
		elif piece.ends_with("_hole_right"):
			renamed = "doorFrameHoleRight"
		elif piece.ends_with("_left"):
			renamed = "leftDoor"
		elif piece.ends_with("_right"):
			renamed = "rightDoor"
		elif piece.ends_with("_flat"):
			renamed = "door_flat"
		if not renamed.is_empty():
			child.name = renamed
	return _MOTION.find_part(door, "rightDoor") != null


func _line_up_shop(origin: Node3D) -> void:
	var spot := origin.to_global(Vector3(1.5, -5.0, 0.025))
	spot.y = _body.global_position.y
	await _shop_stride(spot, 0.5, _shop_heading(origin))
	if _player != null:
		_player.set_locomotion(0.0, false, false, 0.0)
	if _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)
	await get_tree().create_timer(0.5).timeout


func _walk_out_shop(origin: Node3D) -> void:
	var goal := origin.to_global(Vector3(1.5, 2.0, 0.025))
	goal.y = _body.global_position.y
	_camera_held = true
	var start := _body.global_position
	var flat := goal - start
	flat.y = 0.0
	if flat.length_squared() > 0.04:
		_heading = rad_to_deg(atan2(-flat.x, -flat.z))
		_face(_player, _heading)
	var duration := 1.0
	var clock := 0.0
	var cover: ColorRect = null
	var cam_from := Vector3.ZERO
	var look_from := Vector3.ZERO
	var cam_height := _eye_height
	if _camera != null and _player != null:
		cam_from = _into_toon(_camera.global_position)
		look_from = _into_toon(_camera.global_position - _camera.global_transform.basis.z * 8.0)
	while clock < duration:
		var delta := minf(get_process_delta_time(), 0.05)
		if delta <= 0.0:
			delta = 0.016
		clock += delta
		var next := start.lerp(goal, _ease_in(clampf(clock / duration, 0.0, 1.0)))
		next.y = start.y
		_body.global_position = next
		if _player != null:
			_player.set_locomotion(4.0, false, false, delta)
		if _remotes != null:
			_remotes.note(_heading, 4.0, false, false, false)
		if _camera != null and _player != null:
			var blend := _ease_in_out(clampf(clock / duration, 0.0, 1.0))
			var local := cam_from.lerp(Vector3(0.0, -8.0, cam_height), blend)
			_camera.global_position = _from_toon(local)
			var look := _from_toon(look_from.lerp(Vector3(0.0, 0.0, cam_height), blend))
			if _camera.global_position.distance_squared_to(look) > 0.04:
				_camera.look_at(look, Vector3.UP)
		if clock >= duration * 0.5:
			if cover == null:
				cover = _shop_cover()
			cover.color.a = clampf((clock - duration * 0.5) / (duration * 0.5), 0.0, 1.0)
		await get_tree().process_frame
	if _player != null:
		_player.set_locomotion(0.0, false, false, 0.0)
	if _remotes != null:
		_remotes.note(_heading, 0.0, false, false, false)
	if cover == null:
		cover = _shop_cover()
	cover.color.a = 1.0


func _shop_stride(goal: Vector3, duration: float, facing: float) -> void:
	if _player == null or _body == null:
		return
	var start := _body.global_position
	_heading = facing
	_face(_player, facing)
	var clock := 0.0
	while clock < duration:
		var delta := minf(get_process_delta_time(), 0.05)
		if delta <= 0.0:
			delta = 0.016
		clock += delta
		var next := start.lerp(goal, _ease_in_out(clampf(clock / duration, 0.0, 1.0)))
		next.y = start.y
		_body.global_position = next
		_player.set_locomotion(4.0, false, false, delta)
		if _remotes != null:
			_remotes.note(_heading, 4.0, false, false, false)
		await get_tree().process_frame
	_player.set_locomotion(0.0, false, false, 0.0)


func _shop_heading(origin: Node3D) -> float:
	var dir := origin.global_transform.basis.y
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return _heading
	return rad_to_deg(atan2(-dir.x, -dir.z))


func _cover_shop() -> void:
	var cover := _shop_cover()
	var tween := create_tween()
	tween.tween_property(cover, "color:a", 1.0, 0.3)
	await tween.finished


## avatarExitTrack on the street door. The iris is already down. The shop
## shell comes back, the left panel opens, and the toon walks out of it.
func _step_out_of_shop() -> void:
	var ext := _exterior_shop_door()
	var outward := Vector3(-1.0, 0.0, 0.0)
	# One step out of the doorway, then stop on the sidewalk in front of the shop.
	var start := Vector3(-21.0, -0.4, _return_spot.z)
	var goal := _return_spot
	if ext != null:
		# Same kit the street shops swing. This shell only baked the flat.
		_BLDG._add_panels(ext)
		_ready_shop_door(ext, outward)
	start.y = -0.4
	goal.y = -0.4
	_body.global_position = start
	_heading = rad_to_deg(atan2(-outward.x, -outward.z))
	_face(_player, _heading)
	_show_shop_shell()
	_camera_held = true
	_hold_shop_exit(goal)
	if ext != null:
		_MOTION._swing_named(self, ext, "leftDoor", "doorFrameHoleLeft", -100.0, 0.0)
	# The window pace is only the cutscene. He is on the street when it lifts.
	if _flunky:
		_flunky.walk_street()
	var cover := _shop_cover()
	cover.color.a = 1.0
	var fade := create_tween()
	fade.tween_property(cover, "color:a", 0.0, 0.2)
	await _shop_stride(goal, 0.9, _heading)
	if ext != null:
		_MOTION._close_named(self, ext, "leftDoor", "doorFrameHoleLeft", -100.0, true)
	cover.queue_free()
	_exit_cam = false
	_camera_held = false
	_place_camera()


func _exterior_shop_door() -> Node3D:
	if _shop == null:
		return null
	return _find(_shop, "door_double_round_ur")


## avatarExitTrack. The camera sits five units back through the doorway at eye
## height, heading out, so the toon walks away from it onto the sidewalk.
func _hold_shop_exit(stand: Vector3) -> void:
	_exit_shot_look = stand + Vector3(0.0, _eye_height, 0.0)
	_exit_shot_pos = Vector3(-17.0, _exit_shot_look.y + 0.4, stand.z)
	_exit_cam = true
	_frame_shop_exit()


func _frame_shop_exit() -> void:
	if _camera == null:
		return
	_camera.global_position = _exit_shot_pos
	if _exit_shot_pos.distance_squared_to(_exit_shot_look) > 0.04:
		_camera.look_at(_exit_shot_look, Vector3.UP)


## Keep the painted flat as the closed door. Only the right opening comes
## forward, and both leaves stay hidden until the swing shows one of them.
func _ready_shop_door(door: Node3D, toward: Vector3) -> void:
	_seat_open_leaves(door, toward)
	for hole_name in ["doorFrameHoleLeft", "doorFrameHoleRight"]:
		var hole := _MOTION.find_part(door, hole_name)
		if hole == null:
			continue
		hole.visible = false
		if hole_name != "doorFrameHoleRight" or hole.has_meta("shop_hole"):
			continue
		hole.set_meta("shop_hole", true)
		var axis := hole.global_transform.basis.y
		var along := 0.12
		if axis.dot(toward) < 0.0:
			along = -0.12
		hole.position.y += along


## The swinging leaf is built through the painted card. Pull it toward the
## side the toon is standing on and cut the texture, or the open door
## flickers against the frame.
func _seat_open_leaves(door: Node3D, toward: Vector3) -> void:
	for part_name in ["leftDoor", "rightDoor"]:
		var panel := _MOTION.find_part(door, part_name)
		if panel == null:
			continue
		panel.visible = false
		if panel.has_meta("door_paint"):
			continue
		panel.set_meta("door_paint", true)
		var meshes: Array[MeshInstance3D] = []
		_leaf_meshes(panel, meshes)
		for mesh in meshes:
			var axis := mesh.global_transform.basis.y
			var along := 0.2
			if axis.dot(toward) < 0.0:
				along = -0.2
			mesh.position.y += along
			var source := mesh.get_active_material(0) as StandardMaterial3D
			if source == null:
				continue
			var copy := source.duplicate() as StandardMaterial3D
			copy.cull_mode = BaseMaterial3D.CULL_DISABLED
			copy.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			copy.alpha_scissor_threshold = 0.5
			copy.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
			mesh.material_override = copy


func _leaf_meshes(node: Node, meshes: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		meshes.append(node as MeshInstance3D)
	for child in node.get_children():
		_leaf_meshes(child, meshes)


func _shut_shop_door(door: Node3D) -> void:
	var right := _MOTION.find_part(door, "rightDoor")
	if right != null and right.has_meta("closed_basis"):
		right.transform.basis = right.get_meta("closed_basis")
		right.visible = false
	var left := _MOTION.find_part(door, "leftDoor")
	if left != null:
		left.visible = false
	for hole_name in ["doorFrameHoleRight", "doorFrameHoleLeft"]:
		var hole := _MOTION.find_part(door, hole_name)
		if hole != null:
			hole.visible = false
	var flat := _MOTION.find_part(door, "door_flat")
	if flat != null:
		flat.visible = true


func _shop_cover() -> ColorRect:
	var existing := _hud().get_node_or_null("ShopFade") as ColorRect
	if existing != null:
		return existing
	var fade := ColorRect.new()
	fade.name = "ShopFade"
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud().add_child(fade)
	return fade


func _into_toon(world: Vector3) -> Vector3:
	return _toon_axes().inverse() * (world - _player.global_position)


func _from_toon(local: Vector3) -> Vector3:
	return _player.global_position + _toon_axes() * local


func _toon_axes() -> Basis:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	return upright.rotated(Vector3.UP, deg_to_rad(_heading))


func _ease_in(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c


func _ease_in_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	if c < 0.5:
		return 2.0 * c * c
	return -2.0 * c * c + 4.0 * c - 1.0


func _try_locked_door(here: Vector2) -> void:
	if here.distance_to(_DOOR) > 5.2:
		_gate_armed = true
		return
	if not _gate_armed or not _pushing_the_gate():
		return
	_show_need_gags()


func _pushing_the_gate() -> bool:
	if _body == null:
		return false
	for index in _body.get_slide_collision_count():
		var hit := _body.get_slide_collision(index)
		if hit.get_collider() == _gate:
			return true
	return _KEYS.held("forward") and Vector2(_body.position.x, _body.position.z).distance_to(_DOOR) < 2.6


func show_notice(message: String) -> void:
	_open_dialog(message)


func _show_need_gags() -> void:
	_open_dialog(_NEED_GAGS)
	_gate_armed = false


func _open_dialog(message: String) -> void:
	if _door_dialog != null:
		return
	_door_stopped = true
	if _body:
		_body.velocity = Vector3.ZERO
	var view := get_viewport().get_visible_rect().size
	var panel := TextureRect.new()
	panel.texture = load("res://assets/gui/tutorial/dialog/dialog_box.png")
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_SCALE
	panel.modulate = Color(1.0, 1.0, 0.75)
	panel.size = Vector2(minf(view.x * 0.46, 760.0), minf(view.y * 0.38, 440.0))
	panel.position = (view - panel.size) * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud().add_child(panel)
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = Vector2(panel.size.x * 0.08, panel.size.y * 0.08)
	label.size = Vector2(panel.size.x * 0.84, panel.size.y * 0.42)
	ToonGui.settle(label, Vector2(panel.size.x * 0.84, panel.size.y * 0.42))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(label, Color(0.05, 0.05, 0.05), int(panel.size.y * 0.11), Color(0, 0, 0, 0), 0)
	panel.add_child(label)
	var button := TextureButton.new()
	button.texture_normal = load("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
	button.texture_hover = load("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
	button.texture_pressed = load("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_NONE
	var diameter := panel.size.y * 0.18
	button.size = Vector2(diameter, diameter)
	button.position = Vector2((panel.size.x - diameter) * 0.5, panel.size.y * 0.56)
	button.pressed.connect(_close_need_gags)
	panel.add_child(button)
	var ok := Label.new()
	ok.text = "OK"
	ok.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ok.position = Vector2(0, button.position.y + diameter)
	ok.size = Vector2(panel.size.x, panel.size.y * 0.14)
	ok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(ok, Color(0.05, 0.05, 0.05), int(panel.size.y * 0.09), Color(0, 0, 0, 0), 0)
	panel.add_child(ok)
	_door_dialog = panel


func _close_need_gags() -> void:
	if _door_dialog:
		_door_dialog.queue_free()
		_door_dialog = null
	_door_stopped = false
	if _hq != null and _hq.inside():
		return
	if _body != null and _body.position.x < _DOOR.x + 0.4:
		_body.position.x = _DOOR.x + 1.1


func _shaft_origin() -> Node3D:
	if is_instance_valid(_shaft):
		return _shaft
	# The shop glb has its own copy of the shaft. The one the toon walks into
	# is on the street that opens after the book.
	var street := get_node_or_null("TutorialStreet")
	if street == null:
		return null
	var link := _LINKS.find_link(street, "tt", 0)
	if link == null:
		return null
	_shaft = _LINKS.origin_under(link)
	return _shaft


func _try_tunnel() -> void:
	if _cutscene or _locked or _fading or _body == null or _tasks == null:
		return
	if not _tasks.met_flippy or get_node_or_null("TunnelExit") != null:
		return
	var origin := _shaft_origin()
	if origin == null:
		return
	var local := _LINKS.local_on(origin, _body.global_position)
	if not _LINKS.in_mouth(local):
		_tunnel_ready = true
		return
	if not _tunnel_ready or not _KEYS.held("forward"):
		return
	_tunnel_ready = false
	var exit: Node = (load("res://scenes/interiors/tutorial_tunnel.gd") as GDScript).new()
	exit.name = "TunnelExit"
	add_child(exit)
	exit.call("play", self)


func _unhandled_input(event: InputEvent) -> void:
	if _peek_hotkey(event):
		return
	_steer_camera(event)
	if in_cutscene():
		return
	if _briefing == null or not _briefing.finished or _panel == null:
		return
	if _battle != null and _battle.active():
		return
	if _KEYS.event_is(event, "book") or _KEYS.event_is_cancel(event):
		if _book != null and _tasks != null and _tasks.book_ready():
			_book.toggle_hotkey()
			get_viewport().set_input_as_handled()
			return
		_panel.visible = not _panel.visible
		_panel.scale = Vector2.ONE
		if _panel.visible:
			_panel.layout_quest(get_viewport().get_visible_rect().size)
			_panel.refresh()
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE):
			if _book != null and _tasks != null and _tasks.book_ready():
				_book.toggle_hotkey()
				get_viewport().set_input_as_handled()



func _peek_hotkey(event: InputEvent) -> bool:
	if _book == null:
		return false
	var pressed := false
	if event is InputEventKey:
		pressed = (event as InputEventKey).pressed
	elif event is InputEventJoypadButton:
		pressed = (event as InputEventJoypadButton).pressed
	elif event is InputEventJoypadMotion:
		pressed = (event as InputEventJoypadMotion).axis_value > 0.55
	else:
		return false
	var which := ""
	if _KEYS.matches(event, "gags"):
		which = "gags"
	elif _KEYS.matches(event, "tasks"):
		which = "tasks"
	else:
		return false
	if not pressed:
		_book.hide_peek(which)
		get_viewport().set_input_as_handled()
		return true
	if in_cutscene() or (_battle != null and _battle.active()) or _book.is_open():
		return true
	if _briefing == null or not _briefing.finished or _tasks == null or not _tasks.book_ready():
		return true
	_book.show_peek(which)
	get_viewport().set_input_as_handled()
	return true


func _build_bubble() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.96)
	box.border_color = Color(0, 0, 0)
	box.set_border_width_all(3)
	box.set_corner_radius_all(16)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ToonGui.style_label(label, Color(0.05, 0.05, 0.05), 22, Color(0, 0, 0, 0), 0)
	ToonGui.show_speech(label, WELCOME, 22)
	panel.add_child(label)
	panel.visible = false
	Nametags.under(_hud()).add_child(panel)
	_bubble = panel


func _add_tag(actor: Node3D, text: String, kind: String, text_tint: Color = Color(0, 0, 0, 0)) -> Control:
	return _nametag_board().add(actor, text, kind, text_tint)


func _nametag_board() -> Nametags:
	if _nametags == null:
		_nametags = Nametags.new()
		_nametags.name = "Nametags"
		add_child(_nametags)
		_nametags.occlude = _hide_nametag
		_nametags.cog_clicked.connect(_on_cog_tag)
	_nametags.camera = _camera
	_nametags.layer = Nametags.under(_hud())
	return _nametags


func _hide_nametag(actor: Node3D, point: Vector3) -> bool:
	# Cog nametags stay up whenever the suit is on screen. The shop wall
	# sits between the camera and the name, and that ray was hiding it.
	if not (actor is Cog) and _tag_hidden(actor, point):
		return true
	return actor == _flunky and (_in_toms_shop() or (_battle != null and _battle.hides_flunky_tag()))


func _on_cog_tag(actor: Node3D, tag: Control) -> void:
	if in_cutscene() or not (actor is Cog):
		return
	var cog_name := String(tag.get_meta("cog_name", "Cog"))
	var friends := _hud().get_node_or_null("FriendsList") as FriendsList
	var choosing := friends != null and friends.picking()
	var panel := _cog_panel()
	panel.show_cog(actor as Cog, cog_name, String(tag.get_meta("dept", "c")))
	# New Friend is waiting for a nametag. A cog is asked through that same dialog.
	if choosing:
		friends.offer_cog(cog_name)


func _cog_panel() -> CogPanel:
	var existing := _hud().get_node_or_null("CogPanel") as CogPanel
	if existing != null:
		return existing
	var panel := CogPanel.new()
	panel.name = "CogPanel"
	_hud().add_child(panel)
	return panel


func _place_tags() -> void:
	if _camera == null or _nametags == null:
		return
	_nametag_board().place()


func _place_bubble() -> void:
	if _bubble == null or _camera == null:
		return
	var tom := get_node_or_null("Tutorial Tom") as Node3D
	if tom == null or not tom.visible:
		_bubble.visible = false
		return
	var point := tom.global_position + Vector3(0.0, 5.1, 0.0)
	_place_control(_bubble, point, Vector2(150, -70))
	if _bubble.visible and not _welcome_voiced:
		_welcome_voiced = true
		ToonSpeech.npc(tom, WELCOME)


func _place_control(control: Control, world: Vector3, nudge: Vector2) -> void:
	if _camera.is_position_behind(world):
		control.visible = false
		return
	var view := _camera.get_viewport().get_visible_rect().size
	if view.x < 2.0 or view.y < 2.0:
		control.visible = false
		return
	control.reset_size()
	var screen := _camera.unproject_position(world)
	control.position = screen - control.size * Vector2(0.5, 1.0) + nudge
	control.visible = true


func _ready_music() -> void:
	var stream := ToonAudio.stream(MUSIC_PATH) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	var player := ToonAudio.music_player()
	player.name = "ToontorialMusic"
	player.stream = stream
	player.volume_db = linear_to_db(MUSIC_VOLUME)
	add_child(player)
	player.play()


func adopt_billboards(root: Node) -> void:
	# The reward street is instantiated after _ready, so its trees and lamp
	# heads are not in the list collected with the shop block.
	_collect_billboards(root)


func face_billboards() -> void:
	_face_billboards()


func _begin_arrival() -> void:
	if _player == null or _body == null:
		return
	var movie := (load("res://scenes/interiors/tutorial_mickey.gd") as GDScript).new() as Node
	movie.name = "MickeyMovie"
	add_child(movie)
	if _may_skip:
		# Someone here has already been through this once.
		set_cutscene(true, false)
		var skip: bool = await _GUIDE.ask(_hud(), "Welcome back!", "You have finished the Toontorial before. Would you like to play it again, or go straight to Toontown Central?", "Play It", "Skip It")
		if not is_inside_tree():
			return
		if skip:
			skip_toontorial()
			return
		set_cutscene(false)
	movie.call("play", self)


func may_skip_now() -> bool:
	return _may_skip and _free_to_walk() and (_battle == null or not _battle.active())


func _free_to_walk() -> bool:
	return not (_cutscene or _locked or _fading or _door_stopped or _skipping or get_node_or_null("TunnelExit") != null or (_book != null and _book.is_open()))


## Straight to Toontown Central, with everything the lesson would have handed out.
func skip_toontorial() -> void:
	if _skipping or _tasks == null or _loadout == null:
		return
	_skipping = true
	_locked = true
	_RECORD.grant(_tasks, _loadout)
	_RECORD.note_finished()
	_LINKS.request_scene(_PLACES.scene_for(_PLACES.TTC))
	await _cover_shop()
	if not is_inside_tree():
		return
	_ARRIVAL.from_toontorial = true
	ToonLoading.change_to(_PLACES.scene_for(_PLACES.TTC))


## What the player should do now. Empty while a scene is playing.
func guide_goal() -> Dictionary:
	if _tasks == null or _briefing == null or _body == null or _skipping:
		return {}
	if _battle != null and _battle.active():
		if _battle.choosing():
			return {"id": "gag", "words": "Pick a gag to use on the Flunky!", "step": 2, "low": true}
		return {}
	if not _free_to_walk():
		return {}
	if not _briefing.finished:
		if _briefing.started:
			return {}
		return {"id": "tom", "words": "Walk over to Tutorial Tom", "step": 1, "side": 0.18, "keys": ["move", "look"], "spot": Vector3(1.0, 1.6, -16.4), "ground": Vector3(1.0, 0.0, -16.4)}
	var inside: bool = _hq != null and bool(_hq.inside())
	if not _plaza:
		if _in_toms_shop():
			return {"id": "door", "words": "Go outside and stop that Cog!", "step": 2, "keys": ["move", "jump"], "spot": Vector3(-13.6, 6.4, -24.5), "ground": Vector3(-12.6, 0.0, -24.5)}
		return {"id": "flunky", "words": "Walk into the Flunky to start a battle", "step": 2, "spot": _flunky.global_position + Vector3(0.0, 7.4, 0.0), "ground": _flunky.global_position}
	if not _tasks.book_ready():
		if inside:
			var harry: Vector3 = _hq.harry_spot()
			return {"id": "harry", "words": "Talk to HQ Harry", "step": 4, "spot": harry + Vector3(0.0, 6.2, 0.0), "ground": harry}
		var front: Vector3 = _hq.front_step() if _hq != null else Vector3.INF
		return {"id": "hq", "words": "Go inside Toon HQ for your reward", "step": 3, "keys": ["move", "jump"], "spot": front + Vector3(0.0, 8.0, 0.0), "ground": front}
	if inside:
		var out: Vector3 = _hq.exit_spot()
		return {"id": "leave", "words": "Go out the other door to meet Flippy", "step": 5, "spot": out + Vector3(0.0, 6.4, 0.0), "ground": out}
	if not _tasks.met_flippy:
		var flippy := get_node_or_null("TutorialStreet/Flippy") as Node3D
		if flippy == null:
			return {}
		return {"id": "flippy", "words": "Say hello to Flippy", "step": 5, "keys": ["move"], "spot": flippy.global_position + Vector3(0.0, 6.0, 0.0), "ground": flippy.global_position}
	var origin := _shaft_origin()
	if origin == null:
		return {}
	# The arrow hangs out front. The ring lies where the trip really starts.
	var mouth := _LINKS.world_on(origin, Vector3(0.0, 16.0, 0.0))
	return {"id": "tunnel", "words": "Go through the tunnel to Toontown Central!", "step": 6, "side": 0.7, "keys": ["walk"], "spot": mouth + Vector3(0.0, 6.0, 0.0), "ground": _LINKS.world_on(origin, Vector3(0.0, -2.0, 0.0))}


func close_landmark_doors(root: Node) -> void:
	var doors: Array[Node3D] = []
	_gather_hq_doors(root, doors)
	for door in doors:
		var other: Node3D = null
		for candidate in doors:
			if candidate != door:
				other = candidate
				break
		_close_one_landmark_door(door, other)
	_patch_hq_ground(root)


func _gather_hq_doors(node: Node, found: Array[Node3D]) -> void:
	var node_name := String(node.name)
	if (node_name == "door_0" or node_name == "door_1") and node is Node3D and _under_hq(node):
		found.append(node as Node3D)
	for child in node.get_children():
		_gather_hq_doors(child, found)


func _under_hq(node: Node) -> bool:
	var parent := node.get_parent()
	while parent != null:
		if String(parent.name).contains("hqTT"):
			return true
		parent = parent.get_parent()
	return false


func _close_one_landmark_door(door: Node3D, _other: Node3D) -> void:
	# The painted flat faces the street. The swinging panels are the same
	# doors seen up close, so they stay. Only the black frame hole is hidden.
	# Shifting or scaling the flat buried it in the wall and left the arch empty.
	var flat := _find_door_part(door, "door_flat")
	for prefix in ["doorFrameHoleRight", "doorFrameHoleLeft"]:
		var part := _find_door_part(door, prefix)
		if part == null:
			continue
		if flat != null and flat.is_ancestor_of(part):
			var kept := part.global_transform
			part.reparent(door)
			part.global_transform = kept
		part.visible = false
	if flat:
		flat.visible = true
		_show_both_sides_tree(flat)
	for prefix in ["leftDoor", "rightDoor"]:
		var panel := _find_door_part(door, prefix)
		if panel:
			panel.visible = true
			_show_both_sides_tree(panel)


func _patch_hq_ground(street: Node) -> void:
	# The first street stopped just inside the shop-side door, so the HQ sat over
	# a void. The gap is fixed in the door's own space: door_0's local Y runs
	# out through that doorway, and local X runs along the front of the building.
	var door: Node3D = null
	for child_door in _hq_doors(street):
		if String(child_door.name) == "door_0":
			door = child_door
			break
	if door == null or door.get_node_or_null("HQGroundPatch") != null:
		return
	var body := StaticBody3D.new()
	body.name = "HQGroundPatch"
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	# Local Z is up. Keep a full slab under the patch so the capsule can stand on it.
	solid.size = Vector3(10.6, 11.0, 1.0)
	shape.shape = solid
	shape.position = Vector3(0.0, 0.0, -0.48)
	body.add_child(shape)
	door.add_child(body)
	body.position = Vector3(4.85, -4.79, 0.0)


func _hq_doors(street: Node) -> Array[Node3D]:
	var doors: Array[Node3D] = []
	_gather_hq_doors(street, doors)
	return doors


func _find_door_part(door: Node, prefix: String) -> Node3D:
	if String(door.name).begins_with(prefix) and door is Node3D:
		return door as Node3D
	for child in door.get_children():
		var found := _find_door_part(child, prefix)
		if found:
			return found
	return null


func _show_both_sides_tree(node: Node) -> void:
	if node is MeshInstance3D:
		_show_both_sides(node as MeshInstance3D)
	for child in node.get_children():
		if String(child.name).begins_with("doorFrameHole"):
			continue
		_show_both_sides_tree(child)


func _show_both_sides(mesh_instance: MeshInstance3D) -> void:
	var mesh := mesh_instance.mesh
	if mesh == null:
		return
	for surface in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface)
		if material == null:
			material = mesh_instance.get_active_material(surface)
		if material is StandardMaterial3D:
			var standard := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
			standard.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.surface_set_material(surface, standard)


func _collect_billboards(node: Node) -> void:
	if node is Node3D and str(node.name).contains("__billboard"):
		var already := false
		for item in _billboards:
			if item["node"] == node:
				already = true
				break
		if not already:
			_billboards.append({"node": node, "rest": (node as Node3D).global_transform.basis})
			if node is MeshInstance3D:
				_show_both_sides(node as MeshInstance3D)
			for child in node.get_children():
				if child is MeshInstance3D:
					_show_both_sides(child as MeshInstance3D)
	for child in node.get_children():
		_collect_billboards(child)


func _face_billboards() -> void:
	if _camera == null:
		return
	var kept: Array[Dictionary] = []
	for item in _billboards:
		var raw: Variant = item["node"]
		if not is_instance_valid(raw):
			continue
		var node := raw as Node3D
		if node == null:
			continue
		kept.append(item)
		# Mickey's ears are sphere3. Yawing that joint like a shop sign
		# swings the ears across his eyes for the whole cutscene, including
		# while a line of dialogue is waiting for a click.
		if String(node.name).begins_with("sphere3"):
			continue
		var rest := item["rest"] as Basis
		var span := maxf(rest.x.length(), maxf(rest.y.length(), rest.z.length()))
		if span < 0.05:
			continue
		var face := Vector3(-rest.y.x, 0.0, -rest.y.z)
		var to_target := _camera.global_position - node.global_position
		to_target.y = 0.0
		if face.length() < 0.0001 or to_target.length() < 0.0001:
			continue
		var turned := node.global_transform
		turned.basis = rest.rotated(Vector3.UP, face.signed_angle_to(to_target, Vector3.UP))
		node.global_transform = turned
	_billboards = kept


func _find(node: Node, wanted: String) -> Node3D:
	if node == null:
		return null
	if String(node.name) == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, wanted)
		if found:
			return found
	return null
