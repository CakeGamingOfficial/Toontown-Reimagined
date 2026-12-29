extends Node3D

## One round of MiniGolf, as DistributedGolfHole showed it. The camera flies
## over each hole, the golfer picks a tee, aims with the arrow keys, and holds
## Control to fill the power bar. The district works out where the ball goes and
## sends a recording, and everyone on the course watches the same one.
##
## The mouse and a controller were not in the original. Holding the right mouse
## button and dragging turns the shot, and the left button swings.

const _HOME := "res://scenes/playgrounds/chip_n_dales_minigolf.tscn"
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _RECORDS := preload("res://scenes/golf/golf_records.gd")
const _GOLFER := preload("res://scenes/golf/minigolf_golfer.gd")
const _HUD := preload("res://scenes/golf/minigolf_hud.gd")
const _SOUNDS := preload("res://scenes/golf/minigolf_sounds.gd")
const _MILL := preload("res://assets/minigolf/golf_windmill.glb")
const _SAILS := preload("res://assets/minigolf/golf_windmill_fan.glb")
const _SHADOW := preload("res://assets/neighborhoods/toontown_central/props/drop_shadow.png")
## The camera sits behind the ball, up a little, and tips down at it.
const _CAMERA_BACK := 23.0
const _CAMERA_UP := 12.0
const _CAMERA_TIP := -16.0
## The camera can swing up as far as straight overhead when the ground is in the way.
const _CAMERA_STEEPEST := -90.0
const _CAMERA_TRIES := 5
## The windmill's sails reach this far from the middle.
const _SAIL_REACH := 5.0
## The original lens is 52 degrees across a 4 by 3 screen, which is this tall.
const _LENS := 40.2
const _TOP_TIME := 2.0
## Degrees a second, gained for every second an arrow key is held.
const _TURN_GAIN := 60.0
const _TURN_MOST := 30.0
const _AIM_SEND := 0.2
const _SHADOW_SIZE := 0.72
const _BLOCK_COLORS: Array[Color] = [Color(1.0, 0.0, 0.5), Color(0.5, 0.5, 1.0), Color(0.5, 1.0, 0.5)]
const _SEE_THROUGH := 0.25

var _hud: _HUD
var _sounds: _SOUNDS
var _world: Node3D
var _camera: Camera3D
var _blocks: Array[Node3D] = []
var _fans: Array[Node3D] = []
var _mill_paint: Array[BaseMaterial3D] = []
## What can stand between the ball and the camera: the ground, and the windmill.
var _ground_faces: Array[Dictionary] = []
var _mill_faces: Array[Dictionary] = []
var _tip := _CAMERA_TIP
var _aimed := false
var _balls: Array[MeshInstance3D] = []
var _shadows: Array[MeshInstance3D] = []
var _golfers: Dictionary = {}
var _hole_id := -1
var _hole_i := -1
var _clock := 0.0
var _told := -1.0
var _phase := ""
var _turn := -1
var _aim := 0.0
var _momentum := 0.0
var _turning := 0
var _aim_sent := 0.0
var _aim_told := 0.0
var _hold := -1.0
var _swung := false
var _top := 0.0
var _want_top := false
var _missed := 0
var _saw := false
var _lost := 0.0
var _leaving := false
var _rewarded := false
var _reward_wait := 0.0
var _pad_was: Dictionary = {}


func _ready() -> void:
	var env := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.45, 0.72, 0.95)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(0.85, 0.9, 0.85)
	env.environment = sky
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 30, 0)
	add_child(sun)
	_world = Node3D.new()
	_world.name = "Green"
	add_child(_world)
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = _LENS
	add_child(_camera)
	_hud = _HUD.new()
	add_child(_hud)
	_hud.quit_pressed.connect(_quit)
	_sounds = _SOUNDS.new()
	add_child(_sounds)
	for color: Color in MiniGolfRules.PLAYER_COLORS:
		_add_ball(color)


func _add_ball(color: Color) -> void:
	var ball := MeshInstance3D.new()
	var model := (load(MiniGolfRules.BALL_MODEL) as PackedScene).instantiate()
	var found := model.find_children("*", "MeshInstance3D", true, false)
	ball.mesh = (found[0] as MeshInstance3D).mesh
	var paint := ball.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
	paint.albedo_color = color
	ball.material_override = paint
	model.free()
	ball.visible = false
	add_child(ball)
	_balls.append(ball)
	var shadow := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * _SHADOW_SIZE
	shadow.mesh = flat
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_texture = _SHADOW
	dark.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
	shadow.material_override = dark
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visible = false
	add_child(shadow)
	_shadows.append(shadow)


func _process(delta: float) -> void:
	if _leaving:
		return
	var game := MiniGolf.mine()
	if game.is_empty():
		# The round takes a moment to reach a player who has just arrived.
		_lost += delta
		if _saw or _lost > 4.0:
			_home()
		return
	if int(game["hole_i"]) != _hole_i:
		_hole_i = int(game["hole_i"])
		_build_hole(int(game["hole"]))
	if not _saw:
		_saw = true
		ToonNet.minigolf_act("here", 0, 0.0, 0.0)
	_keep_time(game, delta)
	var phase := String(game["phase"])
	if phase != _phase or int(game["turn"]) != _turn:
		_change(game, phase)
	var slot := (game["avs"] as Array).find(ToonRoster.avatar_id())
	var mine := slot >= 0 and slot == _turn and phase in ["tee", "aim"]
	_turning = 0
	if mine:
		_play(game, delta)
	elif phase == "aim":
		_aim = lerp_angle(_aim, float(game["aim"]), 1.0 - exp(-10.0 * delta))
	var shot := MiniGolf.shot_of(game) if phase == "roll" else {}
	_move_balls(game, shot, delta)
	_move_obstacles()
	_move_golfers(game, shot, delta)
	_move_camera(game, delta)
	_sounds.follow(_clock - float(game["since"]) if phase == "roll" else -1.0, int(game["shot"]), shot)
	if phase == "card":
		_finish(game, slot, delta)
	var power := MiniGolfRules.power_from_hold(_hold) if _hold >= 0.0 else -1
	_hud.show_game(game, slot, mine and not _swung, power, float(game["timer"]), delta)


## The district sends its clock ten times a second. This runs on between sends,
## so the sliding blocks and the ball stay smooth and together.
func _keep_time(game: Dictionary, delta: float) -> void:
	_clock += delta
	var told := float(game["clock"])
	if told == _told:
		return
	_told = told
	if absf(told - _clock) > 0.3:
		_clock = told
	else:
		_clock = lerpf(_clock, told, 0.1)


## A new turn, or a new part of the same one.
func _change(game: Dictionary, phase: String) -> void:
	var before := _phase
	_phase = phase
	_turn = int(game["turn"])
	_hold = -1.0
	_momentum = 0.0
	if phase in ["fly", "tee", "aim"]:
		_tip = _CAMERA_TIP
		_aim = float(game["aim"])
		_aim_told = _aim
		_swung = false
		_hud.remind(false)
	if phase == "sunk":
		_call_shot(game)
	if phase == "card":
		_hud.hide_board()
	elif before == "roll" and phase != "roll":
		_hud.flash_board()
	if phase == "fly":
		_want_top = false
		_top = 0.0
	var slot := (game["avs"] as Array).find(ToonRoster.avatar_id())
	if slot >= 0:
		var missed := int((game["missed"] as Array)[slot])
		if missed > _missed:
			_hud.warn()
		_missed = missed


func _call_shot(game: Dictionary) -> void:
	var strokes := int(((game["scores"] as Array)[_turn] as Array)[_hole_i])
	var info := MiniGolfRules.hole(_hole_id)
	var sunk := _lie(game, _turn).distance_to(info["cup"]) <= MiniGolfRules.ROLL.IN_CUP
	_hud.show_result(MiniGolfRules.shot_name(strokes, int(info["par"]), sunk))
	if strokes == 1:
		_sounds.play("Golf_Hole_In_One")
	elif not sunk:
		_sounds.play("Golf_Sad_Noise_Kicked_Off_Hole")


func _lie(game: Dictionary, slot: int) -> Vector3:
	var spot: Array = (game["lies"] as Array)[slot]
	return Vector3(float(spot[0]), float(spot[1]), float(spot[2]))


## __aimTask and __chooseTeeTask, with the keys, the controller, and the mouse.
func _play(game: Dictionary, delta: float) -> void:
	var left := _held("left", KEY_LEFT)
	var right := _held("right", KEY_RIGHT)
	var swing := _held("jump", KEY_CTRL) or _KEYS.pad_held("use")
	var hit := swing and not bool(_pad_was.get("swing", false))
	if _phase == "tee":
		if left and not bool(_pad_was.get("left", false)):
			_change_tee(game, -1)
		if right and not bool(_pad_was.get("right", false)):
			_change_tee(game, 1)
		if hit:
			ToonNet.minigolf_act("ready", 0, 0.0, 0.0)
	elif not _swung:
		_turn_shot(left, right, delta)
		if hit and _hold < 0.0:
			_start_swing()
		if _hold >= 0.0:
			_hold += delta
			var let_go := not swing and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			# Someone still holding when the minute is up swings with what they have.
			if let_go or float(game["timer"]) <= 0.15:
				_let_go(game)
	_pad_was = {"left": left, "right": right, "swing": swing}


func _held(action: String, key: Key) -> bool:
	return _KEYS.held(action) or (not _KEYS.typing() and Input.is_physical_key_pressed(key))


func _turn_shot(left: bool, right: bool, delta: float) -> void:
	if _held("forward", KEY_UP) or _held("back", KEY_DOWN):
		_momentum = 0.0
		_aim = _cup_aim()
	elif left != right:
		var way := 1.0 if right else -1.0
		if _momentum * way < 0.0:
			_momentum = 0.0
		_momentum = clampf(_momentum + way * _TURN_GAIN * delta, -_TURN_MOST, _TURN_MOST)
		_turning = int(way)
		_hud.hide_board()
	else:
		_momentum = 0.0
	_aim += deg_to_rad(_momentum) * delta
	var stick := _KEYS.look().x
	if absf(stick) > 0.0:
		_aim += deg_to_rad(_TURN_MOST) * stick * delta
		_turning = 1 if stick > 0.0 else -1
	_aim_sent += delta
	if _aim_sent > _AIM_SEND and _aim != _aim_told:
		_aim_sent = 0.0
		_aim_told = _aim
		ToonNet.minigolf_act("aim", 0, _aim, 0.0)


func _cup_aim() -> float:
	var way: Vector3 = (MiniGolfRules.hole(_hole_id)["cup"] as Vector3) - _balls[_turn].position
	return atan2(way.z, way.x) if Vector2(way.x, way.z).length() > 0.01 else _aim


func _change_tee(game: Dictionary, step: int) -> void:
	var tees: Array = MiniGolfRules.hole(_hole_id)["tees"]
	var now := 0
	for index: int in tees.size():
		if _lie(game, _turn).distance_to(tees[index]) < 0.1:
			now = index
	ToonNet.minigolf_act("tee", posmod(now + step, tees.size()), 0.0, 0.0)


func _start_swing() -> void:
	_hold = 0.0
	_hud.hide_board()


func _let_go(game: Dictionary) -> void:
	var power := MiniGolfRules.power_from_hold(_hold)
	var strokes := int(((game["scores"] as Array)[_turn] as Array)[_hole_i])
	_hud.remind(power < 15 and strokes == 0)
	ToonNet.minigolf_act("swing", 0, _hold, _aim)
	_hold = -1.0
	_swung = true


func _unhandled_input(event: InputEvent) -> void:
	if _KEYS.event_is(event, "camera") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_TAB):
		if _phase != "fly" and _phase != "load":
			_want_top = not _want_top
		return
	var game := MiniGolf.mine()
	if game.is_empty() or _turn < 0 or _swung or int((game["avs"] as Array)[_turn]) != ToonRoster.avatar_id():
		return
	if event is InputEventMouseMotion and _phase == "aim" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_aim += (event as InputEventMouseMotion).screen_relative.x * 0.004
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
			return
		if _phase == "tee":
			ToonNet.minigolf_act("ready", 0, 0.0, 0.0)
		elif _phase == "aim" and _hold < 0.0:
			_start_swing()


func _move_balls(game: Dictionary, shot: Dictionary, delta: float) -> void:
	var teed: Array = game["teed"]
	var ins: Array = game["ins"]
	var gone: Array = game["gone"]
	var course := MiniGolfRules.course(_hole_id)
	for slot: int in _balls.size():
		var ball := _balls[slot]
		var shown := slot < teed.size() and _phase not in ["load", "fly", "card"]
		if shown:
			var up := slot == _turn
			shown = not bool(gone[slot]) or (up and _phase == "roll")
			shown = shown and (bool(teed[slot]) or up) and (not bool(ins[slot]) or (up and _phase == "roll"))
		ball.visible = shown
		_shadows[slot].visible = shown
		if not shown:
			continue
		var at := _lie(game, slot)
		if slot == _turn and _phase == "roll":
			at = _follow(ball, shot, _clock - float(game["since"]) - MiniGolfRules.ROLL.CONTACT, delta)
		ball.position = at
		_shadows[slot].position = Vector3(at.x, course.ground(at + Vector3.UP * 0.1) + 0.03, at.z)


## playBackFrame. The ball slides between the kept moments and spins as it goes.
func _follow(ball: MeshInstance3D, shot: Dictionary, age: float, delta: float) -> Vector3:
	var track: PackedFloat32Array = shot.get("track", PackedFloat32Array())
	if track.size() < 14 or age <= 0.0:
		# The lie moves on as soon as the shot is worked out, before the club lands.
		return Vector3(track[1], track[2], track[3]) if track.size() > 6 else ball.position
	var low := 0
	var high := floori(track.size() / 7.0) - 1
	while high - low > 1:
		var middle := floori((low + high) / 2.0)
		if track[middle * 7] <= age:
			low = middle
		else:
			high = middle
	var from := low * 7
	var to := high * 7
	var along := clampf((age - track[from]) / maxf(track[to] - track[from], 0.0001), 0.0, 1.0)
	var spin := Vector3(track[from + 4], track[from + 5], track[from + 6]).lerp(Vector3(track[to + 4], track[to + 5], track[to + 6]), along)
	if spin.length() > 0.01 and along < 1.0:
		ball.basis = (Basis(spin.normalized(), spin.length() * delta) * ball.basis).orthonormalized()
	return Vector3(track[from + 1], track[from + 2], track[from + 3]).lerp(Vector3(track[to + 1], track[to + 2], track[to + 3]), along)


func _move_obstacles() -> void:
	for block: Node3D in _blocks:
		block.transform = MiniGolfRules.block_place(block.get_meta("mover"), _clock)
	for fan: Node3D in _fans:
		var mover: Dictionary = fan.get_meta("mover")
		fan.transform = Transform3D(MiniGolfRules.ROLL.turned(_clock), MiniGolfRules.ROLL.hub(mover["origin"]))


func _move_golfers(game: Dictionary, shot: Dictionary, delta: float) -> void:
	var up: _GOLFER = null
	if _turn >= 0 and _phase in ["tee", "aim", "roll", "sunk"]:
		up = _golfer(game, _turn)
	for golfer: _GOLFER in _golfers.values():
		golfer.visible = golfer == up
	if up == null:
		return
	if _phase == "tee" or _phase == "aim":
		var turning := _turning
		if turning == 0 and int((game["avs"] as Array)[_turn]) != ToonRoster.avatar_id():
			var lean := angle_difference(_aim, float(game["aim"]))
			turning = int(signf(lean)) if absf(lean) > 0.01 else 0
		up.address(_balls[_turn].position, MiniGolfRules.course(_hole_id), _aim, turning, delta)
		return
	if _phase == "sunk":
		shot = MiniGolf.shot_of(game)
	var age := _clock - float(game["since"])
	if _phase == "sunk":
		age += MiniGolfRules.ROLL.CONTACT + float(shot.get("time", 0.0))
	up.swing(age, _balls[_turn].position, shot)


func _golfer(game: Dictionary, slot: int) -> _GOLFER:
	var av := int((game["avs"] as Array)[slot])
	if _golfers.has(av):
		return _golfers[av]
	var style: ToonStyle = null
	if av == ToonRoster.avatar_id():
		style = ToonRoster.selected_style()
	else:
		var worn: Variant = ToonNet.latest("toon:%d" % int((game["peers"] as Array)[slot])).get("style", {})
		if worn is Dictionary and not (worn as Dictionary).is_empty():
			style = ToonStyle.from_dict(worn)
	if style == null:
		return null
	var golfer := _GOLFER.new()
	add_child(golfer)
	golfer.dress(style)
	_golfers[av] = golfer
	return golfer


func _move_camera(game: Dictionary, delta: float) -> void:
	if _phase == "load" or _phase == "fly":
		_camera.transform = MiniGolfRules.fly_view(_hole_id, _clock - float(game["since"]) if _phase == "fly" else 0.0)
		return
	var info := MiniGolfRules.hole(_hole_id)
	var ball: Vector3 = _balls[_turn].position if _turn >= 0 else info["cup"]
	var ahead := Vector3(cos(_aim), 0.0, sin(_aim))
	if _phase == "aim":
		var wanted := _clear_tip(ball, ahead)
		# A new shot starts with a clear view. After that the camera eases into place.
		_tip = lerpf(_tip, wanted, minf(delta, 1.0)) if _aimed else wanted
	_aimed = _phase == "aim"
	var behind := _view_from(ball, ahead, _tip)
	_top = move_toward(_top, 1.0 if _want_top else 0.0, delta / _TOP_TIME)
	if _top > 0.0:
		var above := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), info["top"])
		behind = behind.interpolate_with(above, _top)
	_camera.transform = behind
	_look_through(ball)


## The usual spot behind the ball, swung up and over it by the tip.
func _view_from(ball: Vector3, ahead: Vector3, tip: float) -> Transform3D:
	var side := ahead.cross(Vector3.UP)
	var view := Basis.looking_at(ahead, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(_CAMERA_TIP))
	var over := Basis(side, deg_to_rad(tip - _CAMERA_TIP))
	return Transform3D(over * view, ball + over * (Vector3.UP * _CAMERA_UP - ahead * _CAMERA_BACK))


## _adjustCamera. Halves its way to the lowest tip that can see the ball.
func _clear_tip(ball: Vector3, ahead: Vector3) -> float:
	var lower := _CAMERA_TIP
	var upper := _CAMERA_STEEPEST
	var tip := lower
	for attempt: int in _CAMERA_TRIES:
		var middle := (lower + upper) * 0.5
		var eye := _view_from(ball, ahead, tip).origin
		if _crosses(_ground_faces, ball + (eye - ball).normalized() * 0.4, eye):
			lower = tip
		else:
			upper = tip
			if absf(lower - upper) < 1.0:
				break
		tip = middle
	return upper


func _crosses(faces: Array[Dictionary], from: Vector3, to: Vector3) -> bool:
	for piece: Dictionary in faces:
		var back: Transform3D = piece["back"]
		if not (piece["mesh"] as TriangleMesh).intersect_segment(back * from, back * to).is_empty():
			return true
	return false


func _keep_faces(root: Node, out: Array[Dictionary]) -> void:
	for piece: Node in root.find_children("*", "MeshInstance3D", true, false):
		var shape := piece as MeshInstance3D
		if shape.is_visible_in_tree() and shape.mesh != null:
			out.append({"mesh": shape.mesh.generate_triangle_mesh(), "back": shape.global_transform.affine_inverse()})


## updateTranslucentObjects. A windmill in front of the ball goes see-through.
func _look_through(ball: Vector3) -> void:
	if _mill_paint.is_empty():
		return
	var eye := _camera.position
	var hidden := _crosses(_mill_faces, eye, ball)
	for fan: Node3D in _fans:
		hidden = hidden or Geometry3D.get_closest_point_to_segment(fan.position, eye, ball).distance_to(fan.position) < _SAIL_REACH
	for paint: BaseMaterial3D in _mill_paint:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if hidden else BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.albedo_color.a = _SEE_THROUGH if hidden else 1.0


func _build_hole(hole_id: int) -> void:
	_hole_id = hole_id
	for child: Node in _world.get_children():
		child.queue_free()
	_blocks.clear()
	_fans.clear()
	_mill_paint.clear()
	_mill_faces.clear()
	_ground_faces.clear()
	var info := MiniGolfRules.hole(hole_id)
	var packed := load(String(info["model"])) as PackedScene
	if packed == null:
		return
	var hole := packed.instantiate()
	hole.name = "Hole"
	_world.add_child(hole)
	# GolfHoleBase hides golfBarrier, every node named collision and one digit.
	# They are the walls that keep the ball on the course, tinted for the editor.
	for wall: Node in hole.find_children("collision?", "Node3D", true, false):
		(wall as Node3D).visible = false
	_show_barriers(hole, info["blockers"])
	_keep_faces(hole, _ground_faces)
	for mover: Dictionary in info["movers"]:
		if String(mover["kind"]) == "mill":
			_add_mill(mover)
		else:
			_add_block(mover)


func _show_barriers(hole: Node, kept: Array) -> void:
	for node: Node in hole.find_children("locator*", "Node3D", true, false):
		var digits := String(node.name).trim_prefix("locator")
		if digits.is_valid_int():
			(node as Node3D).visible = kept.has(digits.to_int())


func _add_block(mover: Dictionary) -> void:
	var block := MeshInstance3D.new()
	var box := BoxMesh.new()
	var size: Vector2 = mover["size"]
	box.size = Vector3(size.x, size.y, 1.0)
	block.mesh = box
	var paint := StandardMaterial3D.new()
	# The first of a hole's colors depends on the hole, so everyone sees the same ones.
	paint.albedo_color = _BLOCK_COLORS[(_hole_id + _blocks.size()) % _BLOCK_COLORS.size()]
	block.material_override = paint
	block.set_meta("mover", mover)
	_world.add_child(block)
	_blocks.append(block)


func _add_mill(mover: Dictionary) -> void:
	var base := Node3D.new()
	base.position = mover["origin"]
	base.add_child(_MILL.instantiate())
	_world.add_child(base)
	var fan := Node3D.new()
	fan.set_meta("mover", mover)
	fan.add_child(_SAILS.instantiate())
	_world.add_child(fan)
	_fans.append(fan)
	for piece: Node in base.find_children("*", "MeshInstance3D", true, false) + fan.find_children("*", "MeshInstance3D", true, false):
		var shape := piece as MeshInstance3D
		for surface: int in shape.mesh.get_surface_count():
			var paint := shape.mesh.surface_get_material(surface) as BaseMaterial3D
			if paint == null:
				continue
			paint = paint.duplicate()
			shape.set_surface_override_material(surface, paint)
			_mill_paint.append(paint)
	_keep_faces(base, _mill_faces)


## The final score board, with the box of prizes under it.
func _finish(game: Dictionary, slot: int, delta: float) -> void:
	if _rewarded or slot < 0:
		return
	if _reward_wait == 0.0:
		if _RECORDS.award(int(game["id"]), game):
			ToonTasks.for_selected().note_play("golf")
		var won := _RECORDS.prize()
		ToonNet.minigolf_act("prize", _mask(won.get("trophies", [])), float(_mask(won.get("cups", []))), 0.0)
	_reward_wait += delta
	var waiting := false
	for other: int in (game["avs"] as Array).size():
		if not bool((game["gone"] as Array)[other]) and ((game["prizes"] as Array)[other] as Array).is_empty():
			waiting = true
	if waiting and _reward_wait < 2.0:
		return
	_rewarded = true
	_hud.show_rewards(game, slot, _RECORDS.prize())
	_hud.rewards.finished.connect(_quit)


func _mask(which: Array) -> int:
	var out := 0
	for index: int in which:
		out |= 1 << index
	return out


func _quit() -> void:
	ToonNet.minigolf_act("leave", 0, 0.0, 0.0)
	_home()


func _home() -> void:
	if _leaving:
		return
	_leaving = true
	var arrival := load("res://scenes/playgrounds/playground_toon.gd")
	arrival.teleport_in = true
	ToonLoading.change_to(_HOME)
