extends "res://scenes/cog_hq/course_game.gd"

## The putting game, played on a board that lies in the room, as in DistributedGolfGreenGame.
## The toon runs up to the board and the camera looks down over it. Three balls of a color
## in a row fall, along with whatever hung on them. Once the white Cog balls are gone the
## puzzle is solved. The group shares one pile of puzzles and one clock.

const _HELP := preload("res://scenes/gui/color_help.gd")
const _GOLFER := preload("res://scenes/golf/minigolf_golfer.gd")
const _GHOST := preload("res://scenes/cog_hq/course_ghost.gdshader")
const _TOY := preload("res://scenes/cog_hq/course_toy.gdshader")
const _PILL := preload("res://scenes/estate/garden_panel.gd")
const _WIDTH := 9
const _HEIGHT := 15
const _WHITE := 3
const _BOMB := 7
const _WILD := 8
const _CELL := Vector2(1.4, 1.12)
const _RADIUS := 0.7
const _LEFT := -6.5626
const _FOOT := -1.68
const _MARGIN := 0.6125
const _SPEED := 14.0
const _DROP := 10.0
const _START := 11.5
const _RUN_UP := 0.75
const _VIEW := 46.8
const _UP := 2.0
const _TILT := 80.0
const _MIDDLE := 3.6
const _HEIGHT_UP := 28.5
const _DOTS := 40
const _DOT_GAP := 1.0
const _STEP := 0.1
const _SEATS: Array[float] = [3.0, -3.0, 6.0, -6.0]
const _HOW := "Shoot balls using the mouse\nMatching three of a color causes the balls to fall\nRemove all Cog balls from the board"
const _COLORS: Array[Color] = [
	Color(0.86, 0.16, 0.16), Color(0.16, 0.38, 0.9), Color(0.16, 0.7, 0.28),
	Color(0.95, 0.95, 0.95), Color(0.12, 0.12, 0.12), Color(0.55, 0.82, 0.95),
	Color(0.95, 0.84, 0.16), Color(0.95, 0.48, 0.08), Color(0.72, 0.28, 0.86),
	Color(0.55, 0.55, 0.55), Color(0.55, 0.08, 0.08), Color(0.08, 0.16, 0.5),
]
const _CODE := "rbgwklyoasRB"
## What Color Symbols calls each color. The dark red is M for maroon and the dark blue N for navy.
const _LETTERS := "RBGWKSYOVAMN"
## Rows of plain lists. Typed as PackedStringArray, reading one back crashes the game.
const _BOARDS: Array[Array] = [
	["rbygl", "r_______b", "byyywgggr", "r_______b", "bggyyyggr", "r_______b", "byylllyyr", "r_______b", "Blllllllr"],
	["rgby", "rrrgggbbb", "rwrgggbwb", "rrryyybbb", "bByyyyyRr"],
	["bygr", "b_y_b_y__", "b_y_b_yw_", "_b_y_b_y_", "_b_y_b_g_", "__b_g_r__", "__b_g_r__", "___b_g_r_", "___b_g_R_"],
	["rgb", "_b__g____", "_r__g____", "_r__r____", "_w__R____"],
	["lbryg", "___bbb___", "___bwb___", "__lgggr__", "rrgggggll", "_ybbbbby_", "__ryyyr__", "_________", "_________"],
	["lbryg", "l_rr__b__", "l__w__b__", "b__b__b__", "b__b__r__", "l__g__r__", "l__g__b__", "y__y__B__", "_________"],
	["byr", "R_______y", "ygggwgggR", "B_______B", "Rgggggggy", "y_______R", "BgggggggB", "R_______y", "BgggggggR"],
	["bygr", "____bb___", "___bwb___", "_y__y____", "_y__y____", "_yggg_bbb", "____y____", "____y____", "__b_y__b_", "__b_y__b_", "__rrRrrr_"],
	["bryg", "b_yr_by_r", "by_rb_yr_", "r_gbwrg_y", "rg_br_gy_", "b_yg_yr_b", "by_gy_Rb_", "_________", "_________"],
	["lyg", "__lyyyyl_", "__lywyl__", "___lyyl__", "___lyl___", "____ll___", "__ygyg___", "lyl___lyl", "_________"],
	["rgbyl", "l_______r", "brbrbw__r", "r_______r", "r__ylblbl", "r_______b", "lglgly__b", "________b", "___yrgrgr"],
	["rgbyl", "b_______r", "bbbw_wrrr", "___b__r__", "__b__r___", "___b__r__", "__g__y___", "___y__g__", "rrrr_bbbb", "lbyy_ggrl"],
	["yrbg", "ry_____yb", "_yrwwby__", "___yyy___", "_rl__gb__", "lr_____bg", "ylyg_gyly", "_________", "_________"],
	["bylr", "rrr_r_r_r", "_w__r_r_r", "____r_r_r", "ggggR_r_r", "______r_r", "ggggggR_r", "________r", "ggggggggR", "_________"],
	["rgbl", "__y_bb_y_", "_y__w_y__", "yyy____yy", "y_gyyyr_y", "y_______y", "byyyyyyl_", "_________", "_________", "_________", "_________"],
	["o", "b_bb_bb_b", "wb_bb_bw_", "b_bbbbb_b", "bb_bb_bb_", "b_bb_bb_b", "bb_bb_bb_", "_________", "_________"],
	["oa", "s________", "sw_______", "s________", "s________", "s________", "s________", "ssssss___", "_________"],
]

var _time := 120.0
var _count_boards := 4
var _began := 0.0
var _left_early := false
var _seat := 0
var _run_from := Vector3.ZERO
var _run_age := 0.0
var _heading := 0.0
var _old_view := 0.0
var _board := -1
var _said_solved: Dictionary = {}
var _grid := PackedInt32Array()
var _balls: Dictionary = {}
var _notch := 0
var _slide := 0.0
var _drop_left := _DROP
var _pattern := PackedInt32Array()
var _next := 0
var _angle := 0.0
var _loaded := -1
var _loaded_ball: Node3D
var _bomb_next := false
var _flying := false
var _spot := Vector2.ZERO
var _way := Vector2.UP
var _failing := 0.0
var _table: Node3D
var _rack: Node3D
var _wall: Node3D
var _buttons: Array[TextureButton] = []
var _how: Label
var _paints: Dictionary = {}
var _golfer: Node3D
var _swing := 9.0
var _swing_aim := 0.0
var _dots: Array[MeshInstance3D] = []
var _path := PackedVector2Array()
var _path_for: Array = []
var _path_end := Vector2i(-1, -1)
var _path_match := false
var _ghost: MeshInstance3D
var _ring: MeshInstance3D
var _ghost_paint: ShaderMaterial
var _ring_paint: StandardMaterial3D
var _carry := 0.0
var _gears: Array[Node3D] = []
var _rail_glow: ShaderMaterial
var _tray: Node3D
var _tray_ball: Node3D
var _tray_color := -1
var _clock := 0.0


func _ready() -> void:
	_time = float(spec.get("timeToPlay", 120))
	_count_boards = int(spec.get("puzzleBase", 4)) + int(spec.get("puzzlePerPlayer", 1))
	_build_table()


func holds_camera() -> bool:
	return playing


func win_shared() -> void:
	_finish(true)


func _physics_process(delta: float) -> void:
	if done or toon == null:
		return
	_run_signs(delta)
	_began = float(heard("began", 0.0))
	var left := _began + _time - ToonNet.now()
	if _began > 0.0 and left <= 0.0:
		_finish(false)
		return
	var here: Vector3 = toon.call("battle_point")
	var far := Vector2(here.x - global_position.x, here.z - global_position.z).length()
	if not playing:
		if far > _START + 4.0:
			_left_early = false
		elif far < _START and absf(here.y - global_position.y) < 12.0 and not _left_early and not bool(toon.call("battle_busy")):
			_start(here)
		return
	_show_clock(left)
	_count_boards = int(heard("boards", _count_boards))
	if _run_age < _RUN_UP:
		_run_up(delta)
		return
	_hear_group()
	if done:
		return
	_run_board(delta)


func _start(here: Vector3) -> void:
	if _began <= 0.0:
		_began = ToonNet.now()
		_count_boards = int(spec.get("puzzleBase", 4)) + int(spec.get("puzzlePerPlayer", 1)) * party()
		tell("boards", _count_boards)
		tell("began", _began)
	playing = true
	_seat = 0
	while _seat < _SEATS.size() - 1 and heard("seat:%d" % _seat) != null and String(heard("seat:%d" % _seat)) != _me():
		_seat += 1
	tell("seat:%d" % _seat, _me())
	_run_from = here
	_run_age = 0.0
	_board = -1
	for index: int in _count_boards:
		if heard("solved:%d" % index) != null:
			_said_solved[index] = true
	toon.call("hold_for_battle", true)
	var ahead := at(0.0, 0.0) - at(0.0, 1.0)
	_heading = rad_to_deg(atan2(-ahead.x, -ahead.z))
	_open_signs()
	_open_buttons()
	_table.visible = true
	if _golfer == null:
		_golfer = _GOLFER.new()
		_table.add_child(_golfer)
		_golfer.call("dress", ToonRoster.selected_style())
	# Clear of the balls, in the open part of the table.
	_title.offset_top = _tall() * 0.55
	_show_title("Golf Green!", 2.0)
	_how.visible = true
	get_tree().create_timer(6.0).timeout.connect(_hide_how)


func _me() -> String:
	return ToonRoster.selected_style().display_name()


func _run_up(delta: float) -> void:
	_run_age += delta
	var along := minf(_run_age / _RUN_UP, 1.0)
	var goal := at(_SEATS[_seat], 14.5)
	goal.y = _run_from.y
	toon.call("visit_friend", _run_from.lerp(goal, along), _heading)
	toon.call("walk_held", 12.0 if along < 1.0 else 0.0, delta)
	if along >= 1.0:
		# The golfer on the table takes over from here, on this screen.
		(toon.call("battle_actor") as Node3D).visible = false
		toon.call("show_street_buttons", false)
		_next_board()


## What the others solved: their puzzle comes off the pile, and a bomb ball comes here.
func _hear_group() -> void:
	var solved := 0
	for index: int in _count_boards:
		var who: Variant = heard("solved:%d" % index)
		if who == null:
			continue
		solved += 1
		if _said_solved.has(index):
			continue
		_said_solved[index] = true
		if String(who) == _me():
			continue
		_show_title("%s solved a Puzzle!" % who, 2.5, Color(0.6, 1.0, 0.6))
		_bomb_next = true
		if not _flying:
			_load_ball()
		if index == _board and _failing <= 0.0:
			_next_board()
	_show_count("Puzzles Left: %d" % (_count_boards - solved))
	if solved >= _count_boards:
		_finish(true)


## The first puzzle nobody has taken. With none left over, it helps with someone else's.
func _next_board() -> void:
	var spare := -1
	var chosen := -1
	for index: int in _count_boards:
		if heard("solved:%d" % index) != null:
			continue
		var taker: Variant = heard("taken:%d" % index)
		if taker == null or String(taker) == _me():
			chosen = index
			break
		spare = index
	_board = chosen if chosen >= 0 else spare
	if _board < 0:
		return
	if chosen >= 0:
		tell("taken:%d" % _board, _me())
	_deal()


func _deal() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([key(), int(_began)])
	var order: Array[int] = []
	for index: int in _BOARDS.size():
		order.insert(dice.randi_range(0, order.size()), index)
	var rows: Array = _BOARDS[order[_board % order.size()]]
	_grid.resize(_WIDTH * _HEIGHT)
	_grid.fill(-1)
	for ball_node: Node3D in _balls.values():
		ball_node.queue_free()
	_balls.clear()
	for row: int in range(1, rows.size()):
		var text: String = rows[row]
		for column: int in text.length():
			var color := _CODE.find(text[column])
			var x := text.length() - column - 1
			var z := _HEIGHT - row
			if color >= 0 and x < _WIDTH and z >= 0:
				_put(Vector2i(x, z), color)
	_pattern.clear()
	for letter: String in String(rows[0]):
		for _twice: int in 2:
			_pattern.insert(randi() % (_pattern.size() + 1), _CODE.find(letter))
	_next = 0
	_notch = 0
	_slide = 0.0
	_drop_left = _DROP
	_failing = 0.0
	_flying = false
	_load_ball()


func _run_board(delta: float) -> void:
	if _failing > 0.0:
		_failing -= delta
		if _failing <= 0.0:
			_deal()
		return
	var turn := Input.get_axis("ui_left", "ui_right")
	if turn != 0.0:
		_angle = clampf(_angle + turn * delta * 1.2, -PI * 0.5 + 0.2, PI * 0.5 - 0.2)
	_show_path()
	_show_golfer(delta)
	var before := _drop_left
	_drop_left -= delta
	for tick: int in [3, 2, 1]:
		if before > tick and _drop_left <= tick:
			sound("res://assets/audio/sfx/MG_maze_pickup.ogg", -12.0)
			_rack.position.x = 0.12 if tick % 2 == 0 else -0.12
			_rail_glow.set_shader_parameter("glow", 1.0)
	if _drop_left <= 0.0:
		_drop_left = _DROP
		_notch += 1
		_slide = 1.0
		sound("res://assets/audio/battle/Toon_bodyfall_synergy.ogg", -6.0)
	_slide = maxf(_slide - delta * 2.0, 0.0)
	_clock += delta
	_rail_glow.set_shader_parameter("glow", move_toward(float(_rail_glow.get_shader_parameter("glow")), 0.0, delta * 1.5))
	for index: int in _gears.size():
		_gears[index].rotation.y += delta * (6.0 if _slide > 0.0 else 0.25) * (1.0 if index % 2 == 0 else -1.0)
	_rack.position.x = lerpf(_rack.position.x, 0.0, minf(delta * 8.0, 1.0))
	_rack.position.z = (_notch - _slide) * _CELL.y
	if _flying:
		_fly(delta)
	elif _loaded_ball != null:
		_loaded_ball.position = _on_table(Vector2(0.0, _FOOT))
	if _lowest() <= _notch and _slide <= 0.0:
		_fail()


func _fail() -> void:
	_failing = 1.0
	_flying = false
	sound("res://assets/audio/sfx/MG_neg_buzzer.ogg")
	for ball_node: Node3D in _balls.values():
		(ball_node.get_child(0) as MeshInstance3D).material_override = _paint(4)


func _lowest() -> int:
	for z: int in _HEIGHT:
		for x: int in _WIDTH:
			if _grid[x + z * _WIDTH] != -1:
				return z
	return _HEIGHT


## Where a spot on the board is, in this game's own space. The rack slides down over it.
func _on_table(spot: Vector2) -> Vector3:
	return Vector3(-spot.x, _UP + 0.75, spot.y - 10.0)


func _cell_spot(cell: Vector2i) -> Vector2:
	return Vector2(_LEFT + _MARGIN + cell.x * _CELL.x + (_CELL.x * 0.5 if cell.y % 2 == 0 else 0.0), _FOOT + _MARGIN + cell.y * _CELL.y)


func _put(cell: Vector2i, color: int) -> void:
	_grid[cell.x + cell.y * _WIDTH] = color
	var ball_node := _make_ball(color)
	_rack.add_child(ball_node)
	ball_node.position = _on_table(_cell_spot(cell))
	_balls[cell] = ball_node


func _load_ball() -> void:
	if _loaded_ball != null:
		_loaded_ball.queue_free()
	if _pattern.is_empty():
		return
	_loaded = _BOMB if _bomb_next else _pattern[_next % _pattern.size()]
	_loaded_ball = _make_ball(_loaded)
	_table.add_child(_loaded_ball)
	_loaded_ball.position = _on_table(Vector2(0.0, _FOOT))
	_loaded_ball.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_loaded_ball, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# The tray shows what comes after this one.
	var after := _pattern[(_next if _bomb_next else _next + 1) % _pattern.size()]
	if after != _tray_color or _tray_ball == null:
		if _tray_ball != null:
			_tray_ball.queue_free()
		_tray_color = after
		_tray_ball = _make_ball(after)
		_tray.add_child(_tray_ball)
		_tray_ball.position = Vector3(0.0, 0.85, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not playing or done or _run_age < _RUN_UP:
		return
	if event is InputEventMouse:
		_aim_at((event as InputEventMouse).position)
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_shoot()
	elif event.is_action_pressed("ui_accept"):
		_shoot()
	elif not (event.is_action("ui_left") or event.is_action("ui_right")):
		return
	get_viewport().set_input_as_handled()


func _aim_at(screen: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var plane := Plane(Vector3.UP, at(0.0, 0.0, _UP + 0.75))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if hit == null:
		return
	var local := to_local(hit)
	var toward := Vector2(-local.x, local.z + 10.0) - Vector2(0.0, _FOOT)
	_angle = clampf(atan2(toward.x, maxf(toward.y, 0.01)), -PI * 0.5 + 0.2, PI * 0.5 - 0.2)


func _shoot() -> void:
	if _flying or _failing > 0.0 or _board < 0 or _loaded_ball == null:
		return
	_flying = true
	_carry = 0.0
	_spot = Vector2(0.0, _FOOT + (_notch - _slide) * _CELL.y)
	_way = Vector2(sin(_angle), cos(_angle))
	_swing = 0.0
	_swing_aim = _angle
	sound("res://assets/minigolf/audio/Golf_Hit_Ball.ogg")


## The ball flies among the balls of the rack, so it is moved in the rack's own rows. The
## steps are always the same length, so the guide and the shot come out alike.
func _fly(delta: float) -> void:
	_carry += _SPEED * delta
	while _carry >= _STEP and _flying:
		_carry -= _STEP
		var before := _way.x
		_advance()
		if _way.x != before:
			sound("res://assets/minigolf/audio/Golf_Hit_Ball.ogg", -14.0)
		if _touches(_spot):
			_stick()
	if _flying and _loaded_ball != null:
		_loaded_ball.position = _on_table(_spot - Vector2(0.0, (_notch - _slide) * _CELL.y))
		# Only the ball turns. Its shadow stays flat on the grass.
		(_loaded_ball.get_child(0) as Node3D).rotate(Vector3(_way.y, 0.0, _way.x).normalized(), delta * 14.0)


func _advance() -> void:
	var side := -_LEFT - _MARGIN
	_spot += _way * _STEP
	if absf(_spot.x) > side:
		_spot.x = signf(_spot.x) * (side * 2.0 - absf(_spot.x))
		_way.x = -_way.x


func _touches(spot: Vector2) -> bool:
	if spot.y >= _cell_spot(Vector2i(0, _HEIGHT - 1)).y:
		return true
	for cell: Vector2i in _balls:
		if _cell_spot(cell).distance_to(spot) < _RADIUS * 1.65:
			return true
	return false


## The empty place a ball that stops here settles into.
func _place_for(spot: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near := INF
	for z: int in _HEIGHT:
		for x: int in _WIDTH:
			var cell := Vector2i(x, z)
			var gap := _cell_spot(cell).distance_to(spot)
			if _grid[x + z * _WIDTH] == -1 and gap < near:
				near = gap
				best = cell
	return best


func _stick() -> void:
	_flying = false
	var best := _place_for(_spot)
	var color := _loaded
	if color == _BOMB:
		_bomb_next = false
	else:
		_next += 1
	_load_ball()
	if best.x < 0:
		_fail()
		return
	_put(best, color)
	if color == _BOMB:
		var blast: Array[Vector2i] = [best]
		blast.append_array(_neighbors(best.x, best.y))
		_knock(blast)
		sound("res://assets/audio/sfx/MG_cannon_hit_dirt.ogg")
	else:
		var matched := _gather(best, color)
		if matched.size() >= 3:
			_knock(matched)
			_cheer(matched.size(), best)
			sound("res://assets/audio/sfx/MG_pairing_match.ogg")
		else:
			sound("res://assets/minigolf/audio/Golf_Hit_Ball.ogg", -8.0)
	_knock(_floaters())
	if not _grid.has(_WHITE):
		_solve()


func _solve() -> void:
	sound("res://assets/audio/sfx/MG_pairing_match_bonus_both.ogg")
	_show_title("Puzzle Solved!", 2.0, Color(0.6, 1.0, 0.6))
	reward_gag()
	_said_solved[_board] = true
	tell("solved:%d" % _board, _me())
	_next_board()


## Struck balls jump, throw confetti in their color, and drop off the front of the table.
func _knock(cells: Array[Vector2i]) -> void:
	var order := 0
	for cell: Vector2i in cells:
		if not _balls.has(cell):
			continue
		var color := _color_at(cell)
		_grid[cell.x + cell.y * _WIDTH] = -1
		var ball_node: Node3D = _balls[cell]
		_balls.erase(cell)
		var from := ball_node.position
		(ball_node.get_child(1) as Node3D).visible = false
		var side := randf_range(-1.6, 1.6)
		var hop := create_tween()
		hop.tween_interval(order * 0.035)
		hop.tween_callback(_confetti.bind(ball_node, color))
		hop.tween_property(ball_node, "position", from + Vector3(side * 0.4, 2.4, 0.3), 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		hop.parallel().tween_property(ball_node, "scale", Vector3.ONE * 1.25, 0.18)
		hop.tween_property(ball_node, "position", from + Vector3(side, -1.5, -5.0), 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		hop.parallel().tween_property(ball_node, "scale", Vector3.ONE * 0.05, 0.42)
		hop.tween_callback(ball_node.queue_free)
		order += 1


func _confetti(ball_node: Node3D, color: int) -> void:
	if not is_instance_valid(ball_node):
		return
	var bits := CPUParticles3D.new()
	var scrap := block(Vector3(0.24, 0.04, 0.16))
	scrap.material = _paint(color)
	bits.mesh = scrap
	bits.amount = 10
	bits.lifetime = 0.6
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.direction = Vector3.UP
	bits.spread = 80.0
	bits.initial_velocity_min = 4.0
	bits.initial_velocity_max = 8.0
	bits.gravity = Vector3.DOWN * 14.0
	bits.angular_velocity_min = -500.0
	bits.angular_velocity_max = 500.0
	_table.add_child(bits)
	bits.global_position = ball_node.global_position
	bits.emitting = true
	get_tree().create_timer(1.0).timeout.connect(bits.queue_free)


## A bigger match gets a bigger cheer, floating up from where it was made.
func _cheer(count: int, cell: Vector2i) -> void:
	var words := "Nice Putt!"
	if count >= 7:
		words = "FORE!"
	elif count >= 5:
		words = "Super Shot!"
	var sign_board := Label3D.new()
	sign_board.text = words
	sign_board.font = ToonGui.font()
	sign_board.font_size = 96
	sign_board.outline_size = 26
	sign_board.modulate = Color(1.0, 0.92, 0.2)
	sign_board.outline_modulate = Color(0.75, 0.2, 0.1)
	sign_board.pixel_size = 0.014 + 0.0015 * mini(count, 8)
	sign_board.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_board.no_depth_test = true
	sign_board.render_priority = 4
	sign_board.outline_render_priority = 3
	_table.add_child(sign_board)
	var spot := _cell_spot(cell) - Vector2(0.0, _notch * _CELL.y)
	sign_board.position = _on_table(Vector2(clampf(spot.x, -3.5, 3.5), spot.y)) + Vector3.UP * 2.0
	sign_board.scale = Vector3.ONE * 0.3
	var rise := create_tween()
	rise.tween_property(sign_board, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.tween_property(sign_board, "position", sign_board.position + Vector3(0.0, 0.0, 1.2), 0.7)
	rise.parallel().tween_property(sign_board, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	rise.parallel().tween_property(sign_board, "outline_modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	rise.tween_callback(sign_board.queue_free)


## A see-through trail along the shot, bouncing off the sides, and a see-through ball in the
## very place the shot will settle. The ring turns gold when it would make a match.
func _show_path() -> void:
	var open := not _flying and _failing <= 0.0 and _loaded_ball != null
	var rows := (_notch - _slide) * _CELL.y
	if open:
		var now := [_angle, rows, _grid.duplicate(), _loaded]
		if now != _path_for:
			_path_for = now
			_plan_path(rows)
	var every := maxi(roundi(_DOT_GAP / _STEP), 1)
	var at_step := 9 + int(fmod(_clock * 1.5, _DOT_GAP) / _STEP)
	var color := _COLORS[4 if _loaded == _BOMB else _loaded]
	for index: int in _DOTS:
		var step := at_step + index * every
		var dot := _dots[index]
		dot.visible = open and step < _path.size() - 6
		if dot.visible:
			dot.position = _on_table(_path[step] - Vector2(0.0, rows))
	_ghost.visible = open and _path_end.x >= 0
	_ring.visible = _ghost.visible
	if not _ghost.visible:
		return
	_ghost_paint.set_shader_parameter("color", Color.from_hsv(fmod(_clock * 0.3, 1.0), 0.6, 1.0) if _loaded == _WILD else color)
	_ghost.position = _on_table(_cell_spot(_path_end) - Vector2(0.0, rows))
	var beat := 0.5 + 0.5 * sin(_clock * 6.0)
	_ghost.scale = Vector3.ONE * (1.0 + 0.05 * beat)
	_ring.position = _ghost.position + Vector3.DOWN * 0.6
	_ring.scale = Vector3.ONE * (1.0 + (0.14 if _path_match else 0.05) * beat)
	_ring_paint.albedo_color = Color(1.0, 0.85, 0.15, 0.95) if _path_match else Color(1.0, 1.0, 1.0, 0.6)


## Plays the shot ahead of time, with the same steps the ball will take.
func _plan_path(rows: float) -> void:
	var kept := [_spot, _way]
	_spot = Vector2(0.0, _FOOT + rows)
	_way = Vector2(sin(_angle), cos(_angle))
	_path.clear()
	while _path.size() < 1200:
		_advance()
		_path.append(_spot)
		if _touches(_spot):
			break
	_path_end = _place_for(_spot)
	_spot = kept[0]
	_way = kept[1]
	_path_match = _loaded == _BOMB
	if _path_end.x >= 0 and not _path_match:
		var here := _path_end.x + _path_end.y * _WIDTH
		_grid[here] = _loaded
		_path_match = _gather(_path_end, _loaded).size() >= 3
		_grid[here] = -1


## The toon stands at the ball with a putter, and swings with each shot.
func _show_golfer(delta: float) -> void:
	_swing += delta
	var ball_at := to_global(_on_table(Vector2(0.0, _FOOT)))
	var turn := _swing_aim if _swing < 0.5 else _angle
	var toward := global_basis * Vector3(-sin(turn), 0.0, cos(turn))
	var aim_way := atan2(toward.z, toward.x)
	var ground := at(0.0, 0.0, _UP + 0.05).y
	if _swing < 0.5:
		# The ball is already on its way, so the swing starts where the club meets it.
		_golfer.call("swing", ball_at, ground, aim_way, 10.0 / 24.0 + _swing, -1.0)
	else:
		_golfer.call("address", ball_at, ground, aim_way, 0.0, delta)


func _gather(from: Vector2i, color: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var stack: Array[Vector2i] = [from]
	while not stack.is_empty():
		var cell: Vector2i = stack.pop_back()
		var there := _color_at(cell)
		if found.has(cell) or there < 0:
			continue
		if there != color and there != _WILD and color != _WILD:
			continue
		found.append(cell)
		stack.append_array(_neighbors(cell.x, cell.y))
	return found


## Balls that no longer hang from the far wall.
func _floaters() -> Array[Vector2i]:
	var held := {}
	var stack: Array[Vector2i] = []
	for x: int in _WIDTH:
		stack.append(Vector2i(x, _HEIGHT - 1))
	while not stack.is_empty():
		var cell: Vector2i = stack.pop_back()
		if held.has(cell) or _color_at(cell) < 0:
			continue
		held[cell] = true
		stack.append_array(_neighbors(cell.x, cell.y))
	var loose: Array[Vector2i] = []
	for cell: Vector2i in _balls:
		if not held.has(cell):
			loose.append(cell)
	return loose


func _color_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= _WIDTH or cell.y >= _HEIGHT:
		return -1
	return _grid[cell.x + cell.y * _WIDTH]


func _neighbors(x: int, z: int) -> Array[Vector2i]:
	var spots: Array[Vector2i] = [Vector2i(x - 1, z), Vector2i(x + 1, z)]
	if z % 2 == 0:
		spots.append(Vector2i(x, z + 1))
		spots.append(Vector2i(x + 1, z + 1))
		spots.append(Vector2i(x, z - 1))
		spots.append(Vector2i(x + 1, z - 1))
	else:
		spots.append(Vector2i(x, z + 1))
		spots.append(Vector2i(x - 1, z + 1))
		spots.append(Vector2i(x, z - 1))
		spots.append(Vector2i(x - 1, z - 1))
	return spots


func aim(camera: Camera3D) -> void:
	if camera == null:
		return
	if _old_view <= 0.0:
		_old_view = camera.fov
	# The original stands lower and cuts off both ends. From here the whole table shows,
	# with room for the signs above it and the task line below.
	var ahead := (at(0.0, 11.0) - at(0.0, 12.0)) * cos(deg_to_rad(_TILT)) + Vector3.DOWN * sin(deg_to_rad(_TILT))
	var spot := at(0.0, _MIDDLE, _UP) - ahead * _HEIGHT_UP
	var goal := Transform3D(Basis.looking_at(ahead, Vector3.UP), spot)
	var along := smoothstep(0.0, 1.0, clampf(_run_age / _RUN_UP, 0.0, 1.0))
	camera.global_transform = camera.global_transform.interpolate_with(goal, along)
	var wanted := _VIEW
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		# This camera counts its view from side to side, and the table is measured up and down.
		var view := get_viewport().get_visible_rect().size
		wanted = rad_to_deg(2.0 * atan(tan(deg_to_rad(_VIEW) * 0.5) * view.x / view.y))
	camera.fov = lerpf(_old_view, wanted, along)


func _process(_delta: float) -> void:
	# A held toon leaves the camera alone.
	if playing:
		aim(get_viewport().get_camera_3d())


func _leave() -> void:
	_left_early = true
	_put_down()
	_close_signs()


func _put_down() -> void:
	if not playing:
		return
	playing = false
	_table.visible = false
	tell("seat:%d" % _seat, null)
	if _board >= 0 and heard("solved:%d" % _board) == null:
		tell("taken:%d" % _board, null)
	for button: TextureButton in _buttons:
		button.queue_free()
	_buttons.clear()
	if _how != null:
		_how.queue_free()
		_how = null
	var camera := get_viewport().get_camera_3d()
	if camera != null and _old_view > 0.0:
		camera.fov = _old_view
	_old_view = 0.0
	(toon.call("battle_actor") as Node3D).visible = true
	toon.call("show_street_buttons", true)
	toon.call("hold_for_battle", false)


func _finish(won: bool) -> void:
	if done:
		return
	done = true
	var was_playing := playing
	_put_down()
	if was_playing:
		_show_count("")
		_clock_face.visible = false
		_clock_number.visible = false
		if won:
			var left := maxi(int(_began + _time - ToonNet.now()), 0)
			reward_gag()
			toon.call("heal", left)
			_show_title("All Puzzles Solved!\n+%d Laff" % left, 3.0)
			sound("res://assets/audio/sfx/MG_pairing_match_bonus_both.ogg")
		else:
			hurt(hazard)
			_show_title("Time's Up!", 3.0, Color(1.0, 0.45, 0.3))
			sound("res://assets/audio/sfx/MG_neg_buzzer.ogg")
		get_tree().create_timer(3.0).timeout.connect(_close_signs)
	beaten.emit(won)


func _open_buttons() -> void:
	var view := get_viewport().get_visible_rect().size
	for index: int in 2:
		var button := _PILL.pill(["How to Play", "Exit"][index])
		_layer.add_child(button)
		button.size = Vector2(view.y * 0.2, view.y * 0.06)
		button.position = Vector2(view.x - button.size.x * 1.1, view.y * (0.82 + index * 0.075))
		ToonGui.style_label(button.get_node("Caption") as Label, Color(0.1, 0.1, 0.12), int(view.y * 0.028), Color.TRANSPARENT, 0)
		_buttons.append(button)
	_buttons[0].pressed.connect(func() -> void: _how.visible = not _how.visible)
	_buttons[1].pressed.connect(_leave)
	_how = Label.new()
	_how.text = _HOW
	_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_how.size = Vector2(view.y * 0.46, view.y * 0.34)
	_how.position = Vector2(view.x - _how.size.x - view.y * 0.02, view.y * 0.46)
	_how.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_how.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(_how, Color.WHITE, int(view.y * 0.034), Color(0.05, 0.2, 0.08), int(view.y * 0.007))
	_layer.add_child(_how)


func _hide_how() -> void:
	if _how != null:
		_how.visible = false


## A little golf green on a stand: mown grass between padded rails, with a gear rail along
## the far end that comes nearer as the balls drop.
func _build_table() -> void:
	_table = Node3D.new()
	_table.visible = false
	add_child(_table)
	var near := _FOOT - 13.4
	var far := _FOOT + _MARGIN + (_HEIGHT - 1) * _CELL.y - 10.0 + 1.6
	var long := far - near
	var middle := (near + far) * 0.5
	var wide := -_LEFT * 2.0 + 0.2
	# The rough around it, with bunkers, flowers and a flag.
	shape(_table, block(Vector3(wide + 9.0, 0.3, long + 3.0)), _toy(Color(0.16, 0.42, 0.14), 0.0, "grass"), Vector3(0.0, _UP - 0.45, middle))
	shape(_table, block(Vector3(wide, 0.2, long)), _toy(Color(0.3, 0.72, 0.28), 0.0, "grass"), Vector3(0.0, _UP - 0.1, middle))
	var sand := _toy(Color(0.95, 0.84, 0.58), 0.0)
	var lip := _toy(Color(0.36, 0.62, 0.2), 0.0)
	for bunker: Array in [[9.0, -7.5, 1.5, 2.4], [-9.1, 1.5, 1.4, 2.8], [9.2, 4.0, 1.3, 1.8], [-9.0, -9.5, 1.6, 1.7]]:
		var hollow := Vector3(bunker[0], _UP - 0.3, bunker[1])
		shape(_table, drum(1.0, 1.0, 0.06), lip, hollow, Vector3(float(bunker[2]) + 0.25, 1.0, float(bunker[3]) + 0.25))
		shape(_table, drum(1.0, 1.0, 0.1), sand, hollow, Vector3(bunker[2], 1.0, bunker[3]))
	for flower: int in 14:
		var bloom := Vector3((8.0 + fmod(flower * 1.7, 2.6)) * (1.0 if flower % 2 == 0 else -1.0), _UP - 0.2, near + 1.0 + flower * long / 14.0)
		for petal: int in 5:
			var way := petal * TAU / 5.0
			shape(_table, ball(0.13), _toy([Color(1.0, 0.45, 0.6), Color(1.0, 0.9, 0.3), Color(0.75, 0.6, 1.0)][flower % 3], 0.2), bloom + Vector3(sin(way), 0.0, cos(way)) * 0.17)
		shape(_table, ball(0.11), _toy(Color(1.0, 0.75, 0.1), 0.2), bloom + Vector3.UP * 0.06)
	# Padded rails with a brass line, and a golf ball on each corner post.
	var wood := _toy(Color(0.62, 0.27, 0.13), 0.35)
	var brass := _toy(Color(1.0, 0.78, 0.25), 0.7)
	for side: float in [-1.0, 1.0]:
		var rail := CapsuleMesh.new()
		rail.radius = 0.42
		rail.height = long + 0.8
		shape(_table, rail, wood, Vector3(side * (wide * 0.5 + 0.4), _UP + 0.3, middle), Vector3.ONE, Vector3(90.0, 0.0, 0.0))
		shape(_table, block(Vector3(0.1, 0.06, long)), brass, Vector3(side * (wide * 0.5 + 0.4), _UP + 0.72, middle))
		for end: float in [near, far]:
			var post := Vector3(side * (wide * 0.5 + 0.4), _UP + 0.5, end)
			shape(_table, drum(0.75, 0.6, 0.8), brass, post)
			shape(_table, ball(0.62), _toy(Color(0.97, 0.97, 0.94), 0.7, "dimples"), post + Vector3.UP * 0.75)
	var front := CapsuleMesh.new()
	front.radius = 0.3
	front.height = wide + 0.6
	shape(_table, front, wood, Vector3(0.0, _UP + 0.15, near), Vector3.ONE, Vector3(0.0, 0.0, 90.0))
	# The mat the ball is struck from, and the tray with the one after it.
	shape(_table, drum(1.15, 1.15, 0.05), _toy(Color(0.24, 0.6, 0.24), 0.0), Vector3(0.0, _UP + 0.02, _FOOT - 10.0))
	shape(_table, drum(1.0, 1.0, 0.06), _toy(Color(0.42, 0.84, 0.36), 0.0), Vector3(0.0, _UP + 0.03, _FOOT - 10.0))
	_tray = Node3D.new()
	_tray.position = Vector3(4.6, _UP, _FOOT - 11.1)
	_table.add_child(_tray)
	shape(_tray, drum(1.15, 1.25, 0.3), brass, Vector3(0.0, 0.15, 0.0))
	shape(_tray, drum(0.95, 0.95, 0.32), _toy(Color(0.5, 0.14, 0.14), 0.0), Vector3(0.0, 0.16, 0.0))
	var words := Label3D.new()
	words.text = "NEXT"
	words.font = ToonGui.font()
	words.font_size = 64
	words.outline_size = 18
	words.outline_modulate = Color(0.1, 0.25, 0.08)
	words.pixel_size = 0.013
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	words.position = Vector3(0.0, 0.6, 1.75)
	_tray.add_child(words)
	_rack = Node3D.new()
	_table.add_child(_rack)
	_wall = Node3D.new()
	_rack.add_child(_wall)
	var edge := far - 0.5
	var steel := _toy(Color(0.6, 0.63, 0.7), 0.6)
	_rail_glow = _toy(Color(0.72, 0.16, 0.13), 0.5)
	shape(_wall, block(Vector3(wide, 0.9, 0.7)), _rail_glow, Vector3(0.0, _UP + 0.5, edge))
	for tooth: int in 7:
		var spot := Vector3((tooth - 3) * wide / 7.0, _UP + 1.0, edge)
		_gears.append(gear(_wall, 0.95, steel, spot))
		shape(_wall, ball(0.28), brass, spot + Vector3.UP * 0.1)
	_ghost_paint = ShaderMaterial.new()
	_ghost_paint.shader = _GHOST
	for _dot: int in _DOTS:
		var dot := shape(_table, ball(_RADIUS * 0.45), _ghost_paint, Vector3.ZERO)
		dot.visible = false
		_dots.append(dot)
	_ghost = shape(_table, ball(_RADIUS * 0.96), _ghost_paint, Vector3.ZERO)
	_ring_paint = StandardMaterial3D.new()
	_ring_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var hoop := TorusMesh.new()
	hoop.inner_radius = _RADIUS * 1.0
	hoop.outer_radius = _RADIUS * 1.25
	_ring = shape(_table, hoop, _ring_paint, Vector3.ZERO)


func _toy(color: Color, gloss: float, kind := "") -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _TOY
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("gloss", gloss)
	mat.set_shader_parameter("glow", 0.0)
	if kind != "":
		mat.set_shader_parameter(kind, true)
	return mat


func _paint(color: int) -> ShaderMaterial:
	if not _paints.has(color):
		_paints[color] = _toy(_COLORS[color], 0.65, "rainbow" if color == _WILD else "dimples")
	return _paints[color]


func _make_ball(color: int) -> Node3D:
	var root := Node3D.new()
	var skin := shape(root, ball(_RADIUS * 0.96), _paint(4 if color == _BOMB else color), Vector3.ZERO)
	if not _paints.has("shade"):
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.0, 0.08, 0.0, 0.32)
		dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_paints["shade"] = dark
		_paints["iron"] = _toy(Color(0.2, 0.21, 0.26), 0.5)
		_paints["red"] = _toy(Color(1.0, 0.12, 0.08), 0.6)
		_paints["red"].set_shader_parameter("glow", 0.35)
		_paints["brass"] = _toy(Color(1.0, 0.78, 0.25), 0.7)
	shape(root, drum(_RADIUS, _RADIUS, 0.02), _paints["shade"], Vector3(0.2, -0.68, -0.2))
	if color == _WHITE:
		# A Cog ball: an iron band, cogwheel ears and a cross pair of eyes.
		for side: float in [-1.0, 1.0]:
			shape(skin, ball(), _paints["red"], Vector3(side * 0.22, 0.6, 0.02), Vector3(0.17, 0.1, 0.13))
			shape(skin, block(Vector3(0.36, 0.1, 0.11)), _paints["iron"], Vector3(side * 0.22, 0.68, 0.17), Vector3.ONE, Vector3(0.0, side * 24.0, 0.0))
			gear(skin, 0.3, _paints["iron"], Vector3(side * 0.55, 0.42, 0.18))
		shape(skin, block(Vector3(0.44, 0.08, 0.09)), _paints["iron"], Vector3(0.0, 0.6, -0.26))
	elif color == _BOMB:
		shape(skin, drum(0.2, 0.2, 0.26), _paints["iron"], Vector3(0.0, _RADIUS, 0.1))
		shape(skin, ball(0.2), _paints["brass"], Vector3(0.0, _RADIUS * 1.3, 0.1))
		shape(skin, ball(0.12), _paints["red"], Vector3(0.0, _RADIUS * 1.5, 0.1))
	elif color != _WILD:
		_HELP.crown_mark(root, _LETTERS.substr(color, 1), _RADIUS * 1.15, Vector3.ZERO)
	return root