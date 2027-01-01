extends Node3D

## One round of minigolf. The district already rolled the ball. This plays that path, with
## the camera, the golfer, the sounds, and the power bar following along.
## Left and Right turn round the ball, slowly at first and quicker the longer they are held.
## Dragging with the right mouse button or the right stick aims too, and Forward faces the
## cup. Hold Jump or the left button and let go to swing. The bar is the original
## three-second cycle. The score card records trophies, cups, and best scores.

const _HELP := preload("res://scenes/gui/color_help.gd")
const _HOME := "res://scenes/playgrounds/chip_n_dales_minigolf.tscn"
const _MILL := preload("res://assets/minigolf/golf_windmill_b.glb")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _RECORDS := preload("res://scenes/golf/golf_records.gd")
const _GOLFER := preload("res://scenes/golf/minigolf_golfer.gd")
const _HUD := preload("res://scenes/golf/golf_hud.gd")
const _SOUNDS := "res://assets/minigolf/audio/"
const _BOARD_COLORS: Array[Color] = [Color(0.95, 0.45, 0.7), Color(0.3, 0.6, 1.0), Color(0.35, 0.85, 0.4)]
## How quickly the toon turns, in radians a second, and how fast that builds while held.
const _TURN_FROM := 0.12
const _TURN_TO := 1.25
const _TURN_BUILD := 0.75
const _MOUSE_AIM := 0.0035
const _FAR := 15.0
const _PITCH := 0.42
const _STEEPEST := 1.35
const _NEAR_CUP := 4.0

var _world: Node3D
var _movers: Array[Node3D] = []
var _camera: Camera3D
var _hud: _HUD
var _balls: Array[MeshInstance3D] = []
var _shadows: Array[MeshInstance3D] = []
var _dots: Array[MeshInstance3D] = []
var _golfers: Dictionary = {}
var _walls: TriangleMesh
var _middle := Vector3.ZERO
var _span := Vector2(20.0, 20.0)
var _stance := Vector3.ZERO
var _stance_aim := 0.0
var _feet := 0.0
var _feet_key := ""
var _hole_id := -1
var _token := ""
var _shot := -1
## Seconds since the club started moving, or below 0 when no ball is on its way.
var _swing_age := -1.0
var _played := {}
var _bump_at := 0
var _nearest := 99.0
var _aim := 0.0
var _turning := 0.0
var _turn_speed := 0.0
var _hold := -1.0
var _pad_swing := false
var _pad_left := false
var _pad_right := false
var _pad_forward := false
var _awarded := -1
var _aim_sent := 0.0
var _top := false
var _glide := 0.0
var _fly_age := 0.0
var _pitch := _PITCH
var _pitch_goal := _PITCH
var _look_wait := 0.0
var _zoom := 1.0
var _view_at := Vector3.ZERO
var _view_aim := 0.0
var _fresh := true
var _rest_age := 0.0
var _leaving := false
var _saw := false
var _lost := 0.0
var _music: AudioStreamPlayer
var _sent_home := -1.0
var _time := 0.0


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
	_camera.fov = 48.0
	add_child(_camera)
	var ball_mesh := _golf_ball()
	for index in MiniGolfRules.PLAYERS:
		var ball := MeshInstance3D.new()
		ball.mesh = ball_mesh
		ball.material_override = _paint(MiniGolfRules.BALL_COLORS[index], ball_mesh)
		ball.visible = false
		add_child(ball)
		_balls.append(ball)
		_HELP.crown_mark(ball, str(index + 1), 0.45, Vector3(0.0, 0.6, 0.0))
		var shadow := _flat(0.42, Color(0.0, 0.0, 0.0, 0.5))
		add_child(shadow)
		_shadows.append(shadow)
	for index in 9:
		var dot := _flat(0.2, Color(1.0, 0.95, 0.3, 0.95 - 0.085 * index))
		add_child(dot)
		_dots.append(dot)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_hud = _HUD.new()
	layer.add_child(_hud)
	_hud.left_course.connect(_quit)
	_music = ToonAudio.music_player()
	var tune := ToonAudio.stream(_SOUNDS + "GZ_PlayGolf.ogg") as AudioStreamOggVorbis
	if tune != null:
		tune.loop = true
		_music.stream = tune
		_music.volume_db = linear_to_db(0.7)
		add_child(_music)
		_music.play()


func _process(delta: float) -> void:
	if _leaving:
		return
	var game := MiniGolf.mine()
	if game.is_empty():
		_no_game(delta)
		return
	_saw = true
	_lost = 0.0
	var hole_id := int(game.get("hole", 0))
	if hole_id != _hole_id:
		_hole_id = hole_id
		_build_hole(MiniGolfRules.hole(hole_id))
		_fly_age = 0.0
		_top = false
		_fresh = true
	var phase := String(game.get("phase", ""))
	var token := "%d:%s:%d:%d" % [int(game.get("shot", 0)), phase, int(game.get("turn", 0)), int(game.get("hole_i", 0))]
	if token != _token:
		_token = token
		_aim = float(game.get("aim", _aim))
		_hold = -1.0
		_rest_age = 0.0
		_entered(game, phase)
	elif phase == "tee":
		_aim = float(game.get("aim", _aim))
	_rest_age += delta
	_follow_shot(game, phase, delta)
	_play(game, phase, delta)
	_move_obstacles(_clock(game, delta))
	_move_balls(game, phase)
	_move_toon(game, phase, delta)
	_show_line(game, phase)
	_aim_camera(game, phase, delta)
	_hud.game = game
	_hud.mine = _my_turn(game)
	_hud.high = _top
	_hud.power = MiniGolfRules.power_from_hold(_hold) if _hold >= 0.0 else -1


func _no_game(delta: float) -> void:
	_hud.game = {}
	if MiniGolf.sent_home() and _sent_home < 0.0:
		_sent_home = 5.0
		_hud.shout("Time to go!", "You missed two swings in a row, so the others are playing on.", Color(0.86, 0.16, 0.14))
		_sound("Golf_Sad_Noise_Kicked_Off_Hole")
	if _sent_home >= 0.0:
		_sent_home -= delta
		if _sent_home < 0.0:
			_home()
		return
	_lost += delta
	if _saw or _lost > 2.0:
		_home()


## The district's clock arrives ten times a second. This runs smoothly in between.
func _clock(game: Dictionary, delta: float) -> float:
	_time += delta
	var told := float(game.get("clock", 0.0))
	if absf(told - _time) > 0.3:
		_time = told
	return _time


func _entered(game: Dictionary, phase: String) -> void:
	var turn := int(game.get("turn", 0))
	if phase == "aim" or phase == "tee":
		_swing_age = -1.0
		_turn_speed = 0.0
	if phase != "rest":
		return
	var strokes := int(((game["scores"] as Array)[turn] as Array)[int(game["hole_i"])])
	var par := int(MiniGolfRules.hole(_hole_id)["par"])
	match String(game.get("note", "")):
		"in":
			_cheer(strokes, par)
		"out":
			_hud.call_score(strokes, par, false)
			_sound("Golf_Sad_Noise_Kicked_Off_Hole")
		"lost":
			_hud.tell("Off the course! The ball goes back to where it was last on the grass.", Color(0.95, 0.45, 0.15))
		"missed":
			var who := String((game["names"] as Array)[turn])
			if _my_turn(game):
				_hud.shout("Time's up!", "That cost you a swing. Miss the next one and you go home.", Color(0.86, 0.16, 0.14))
			else:
				_hud.tell("%s ran out of time to swing." % who, Color(0.95, 0.45, 0.15))
		_:
			if _nearest < 1.2:
				_sound("Golf_Crowd_Miss", 0.8)
			if _my_turn(game) and strokes == 1 and _hud.last_power < 15:
				_hud.tell("Hold the swing longer to hit the ball further.", Color(0.16, 0.53, 0.9))


func _cheer(strokes: int, par: int) -> void:
	if _played.has("cheer%d" % _shot):
		return
	_played["cheer%d" % _shot] = true
	_hud.call_score(strokes, par, true)
	if strokes == 1:
		_sound("Golf_Hole_In_One")
	_sound("Golf_Crowd_Applause")


func _unhandled_input(event: InputEvent) -> void:
	if _KEYS.typing():
		return
	if _KEYS.event_is(event, "camera"):
		_top = not _top
		return
	if event is InputEventMouseButton and event.pressed:
		var wheel := (event as InputEventMouseButton).button_index
		if wheel == MOUSE_BUTTON_WHEEL_UP or wheel == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom * (0.9 if wheel == MOUSE_BUTTON_WHEEL_UP else 1.1), 0.6, 1.7)
			return
	var game := MiniGolf.mine()
	if game.is_empty():
		return
	var phase := String(game.get("phase", ""))
	var click := event as InputEventMouseButton
	var pad := event is InputEventJoypadButton
	var jump := (event is InputEventKey or pad) and _KEYS.matches(event, "jump")
	var down := jump and event.is_pressed()
	var up := jump and not event.is_pressed()
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		down = click.pressed
		up = not click.pressed
	if phase == "fly":
		if down:
			ToonNet.minigolf_act("fly", 0, 0.0, 0.0)
		return
	if not _my_turn(game):
		return
	if phase == "tee":
		if down:
			ToonNet.minigolf_act("ready", 0, 0.0, 0.0)
		elif pad and event.is_pressed():
			_step_tee(game, int(_KEYS.matches(event, "right")) - int(_KEYS.matches(event, "left")))
		elif event is InputEventKey and event.is_pressed():
			if _KEYS.matches(event, "left") or (event as InputEventKey).keycode == KEY_LEFT:
				_step_tee(game, -1)
			elif _KEYS.matches(event, "right") or (event as InputEventKey).keycode == KEY_RIGHT:
				_step_tee(game, 1)
	elif phase == "aim":
		if down:
			_hold = 0.0
		elif up and _hold >= 0.0:
			_release()
		elif click != null and click.button_index == MOUSE_BUTTON_RIGHT and click.pressed and _hold >= 0.0:
			_hold = -1.0
		elif pad and event.is_pressed() and _KEYS.event_is_cancel(event) and _hold >= 0.0:
			_hold = -1.0
		elif pad and event.is_pressed() and _KEYS.matches(event, "use"):
			_face_cup()
		elif event is InputEventKey and event.is_pressed() and (_KEYS.matches(event, "forward") or (event as InputEventKey).keycode == KEY_UP):
			_face_cup()
		elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and _hold < 0.0:
			_aim += (event as InputEventMouseMotion).screen_relative.x * _MOUSE_AIM


func _face_cup() -> void:
	if _hold < 0.0:
		_aim = _cup_aim()
		_turn_speed = 0.0


## From behind the ball, the tees run left to right or right to left.
func _step_tee(game: Dictionary, step: int) -> void:
	var tees: Array = MiniGolfRules.hole(_hole_id)["tees"]
	if tees.size() < 2 or step == 0:
		return
	var across: Vector3 = (tees[tees.size() - 1] as Vector3) - (tees[0] as Vector3)
	var aim := float(game.get("aim", _aim))
	if across.dot(Vector3(-sin(aim), 0.0, cos(aim))) < 0.0:
		step = -step
	ToonNet.minigolf_act("tee", int(game.get("tee", 1)) + step, 0.0, 0.0)


func _release() -> void:
	var hold := maxf(_hold, 0.0)
	_hold = -1.0
	_hud.last_power = MiniGolfRules.power_from_hold(hold)
	ToonNet.minigolf_act("swing", 0, hold, _aim)


func _play(game: Dictionary, phase: String, delta: float) -> void:
	if phase == "card" and int(game.get("id", -1)) != _awarded:
		if _RECORDS.award(int(game.get("id", -1)), game):
			_awarded = int(game.get("id", -1))
			_hud.rewards = _RECORDS.note().split("\n", false)
			ToonTasks.for_selected().note_play("golf")
			var place := maxi((game.get("ranks", []) as Array).find((game["avs"] as Array).find(ToonRoster.avatar_id())), 0)
			ToonGui.play_sfx(self, "res://assets/audio/sfx/KART_Applause_%d.ogg" % (clampi(place, 0, 3) + 1))
	var swing := _KEYS.pad_held("jump") or _KEYS.pad_held("use")
	_turning = 0.0
	if phase == "fly" and swing and not _pad_swing:
		ToonNet.minigolf_act("fly", 0, 0.0, 0.0)
	if not _my_turn(game):
		_hold = -1.0
		_pad_swing = swing
		return
	if phase == "tee":
		if _KEYS.pad_held("left") and not _pad_left:
			_step_tee(game, -1)
		if _KEYS.pad_held("right") and not _pad_right:
			_step_tee(game, 1)
		if swing and not _pad_swing:
			ToonNet.minigolf_act("ready", 0, 0.0, 0.0)
	elif phase == "aim":
		if swing and not _pad_swing and _hold < 0.0:
			_hold = 0.0
		elif not swing and _pad_swing and _hold >= 0.0:
			_release()
		if _KEYS.pad_held("forward") and not _pad_forward:
			_face_cup()
		if _hold >= 0.0:
			_hold += delta
		else:
			_turn(delta)
		_aim_sent += delta
		if _aim_sent > 0.12 and _token.contains(":aim:"):
			_aim_sent = 0.0
			ToonNet.minigolf_act("aim", 0, _aim, 0.0)
	else:
		_hold = -1.0
	_pad_left = _KEYS.pad_held("left")
	_pad_right = _KEYS.pad_held("right")
	_pad_forward = _KEYS.pad_held("forward")
	_pad_swing = swing


## A tap nudges the aim a hair. Holding the key swings round quicker and quicker.
func _turn(delta: float) -> void:
	var push := 0.0
	if not _KEYS.typing():
		if _KEYS.either("right", KEY_RIGHT):
			push += 1.0
		if _KEYS.either("left", KEY_LEFT):
			push -= 1.0
	if push == 0.0:
		_turn_speed = 0.0
	else:
		if _turn_speed == 0.0 or signf(push) != signf(_turn_speed):
			_turn_speed = push * _TURN_FROM
		_turn_speed = clampf(_turn_speed + push * _TURN_BUILD * delta, -_TURN_TO, _TURN_TO)
	var stick := _KEYS.look().x
	var speed := _turn_speed + stick * absf(stick) * 1.4
	_aim += speed * delta
	_turning = speed


## Keeps the ball's own clock running and plays what it hits on the way.
func _follow_shot(game: Dictionary, phase: String, delta: float) -> void:
	var shot := int(game.get("shot", 0))
	if phase != "roll":
		if phase == "rest" and _swing_age >= 0.0:
			_swing_age += delta
		_shot = shot
		return
	var path: Array = game.get("path", [])
	if path.is_empty():
		return
	var length := MiniGolfRules.CONTACT + float(game.get("shot_time", 0.0))
	var told := length - float(game.get("timer", 0.0))
	if shot != _shot or _swing_age < 0.0:
		_shot = shot
		_swing_age = clampf(told, 0.0, 0.3)
		_bump_at = 0
		_nearest = 99.0
		_played.clear()
	else:
		_swing_age += delta
		if absf(told - _swing_age) > 0.35:
			_swing_age = told
	var age := _swing_age - MiniGolfRules.CONTACT
	if age < 0.0:
		return
	if not _played.has("hit"):
		_played["hit"] = true
		_sound("Golf_Hit_Ball")
	var bumps: Array = game.get("bumps", [])
	while _bump_at + 1 < bumps.size() and float(bumps[_bump_at]) <= age:
		_sound("Golf_Hit_Barrier_3" if String(bumps[_bump_at + 1]) == "mover" else "Golf_Hit_Barrier_%d" % (1 + _bump_at / 2 % 2), 0.7)
		_bump_at += 2
	var cup: Vector3 = MiniGolfRules.hole(_hole_id)["cup"]
	var gap := _along(path, age).distance_to(cup)
	_nearest = minf(_nearest, gap)
	if gap < _NEAR_CUP and not _played.has("near"):
		_played["near"] = true
		_sound("Golf_Crowd_Buildup", 0.8)
	var drop := float(game.get("drop_at", -1.0))
	if drop >= 0.0 and age >= drop and not _played.has("drop"):
		_played["drop"] = true
		_sound("Golf_Ball_Goes_In_Start")
	if drop >= 0.0 and age >= drop + 0.35 and not _played.has("rest"):
		_played["rest"] = true
		_sound("Golf_Ball_Rest_In_Cup")
		var turn := int(game.get("turn", 0))
		_cheer(int(((game["scores"] as Array)[turn] as Array)[int(game["hole_i"])]), int(MiniGolfRules.hole(_hole_id)["par"]))


## The path is keys of time, x, y, z.
func _along(path: Array, age: float) -> Vector3:
	var last := path.size() / 4 - 1
	var low := 0
	var high := last
	while high - low > 1:
		var middle := (low + high) / 2
		if float(path[middle * 4]) <= age:
			low = middle
		else:
			high = middle
	var from := Vector3(float(path[low * 4 + 1]), float(path[low * 4 + 2]), float(path[low * 4 + 3]))
	var to := Vector3(float(path[high * 4 + 1]), float(path[high * 4 + 2]), float(path[high * 4 + 3]))
	var gap := float(path[high * 4]) - float(path[low * 4])
	return from.lerp(to, clampf((age - float(path[low * 4])) / maxf(gap, 0.0001), 0.0, 1.0))


func _move_balls(game: Dictionary, phase: String) -> void:
	var lies: Array = game.get("lies", [])
	var turn := int(game.get("turn", 0))
	var ins: Array = game.get("ins", [])
	for index in _balls.size():
		var ball := _balls[index]
		var here := index * 3 + 2 < lies.size() and phase != "card"
		# On the tee, the toons who have not swung yet would all stand on one spot.
		if here and index != turn and int(((game["scores"] as Array)[index] as Array)[int(game["hole_i"])]) == 0:
			here = false
		ball.visible = here
		_shadows[index].visible = here
		if not here:
			continue
		var spot := Vector3(float(lies[index * 3]), float(lies[index * 3 + 1]), float(lies[index * 3 + 2]))
		if index == turn and phase == "roll":
			var path: Array = game.get("path", [])
			if _swing_age >= 0.0 and not path.is_empty():
				spot = _along(path, maxf(_swing_age - MiniGolfRules.CONTACT, 0.0))
			else:
				spot = _stance
		var moved := spot - ball.position
		moved.y = 0.0
		if moved.length() > 0.0005 and moved.length() < 3.0:
			ball.basis = Basis(Vector3.UP.cross(moved.normalized()), moved.length() / MiniGolfRules.BALL_RADIUS) * ball.basis.orthonormalized()
		ball.position = spot
		var under := MiniGolfRules.ground_at(_hole_id, spot)
		_shadows[index].visible = under <= spot.y and not (index < ins.size() and bool(ins[index]) and phase != "roll")
		_shadows[index].position = Vector3(spot.x, under + 0.03, spot.z)
		var high := clampf((spot.y - under) / 6.0, 0.0, 0.6)
		_shadows[index].scale = Vector3.ONE * (1.0 - high)


## Dots on the grass that show which way the ball will leave.
func _show_line(game: Dictionary, phase: String) -> void:
	var on := phase == "aim" and _my_turn(game)
	var way := Vector3(cos(_aim), 0.0, sin(_aim))
	for index in _dots.size():
		var dot := _dots[index]
		dot.visible = on
		if not on:
			continue
		var spot := _stance + way * (1.0 + 0.85 * index + fmod(_time * 0.6, 0.85))
		spot.y = MiniGolfRules.ground_at(_hole_id, spot + Vector3.UP * 0.5) + 0.05
		dot.position = spot
		dot.visible = absf(spot.y - _stance.y) < 2.0


func _move_toon(game: Dictionary, phase: String, delta: float) -> void:
	var turn := int(game.get("turn", 0))
	var golfer: _GOLFER = null
	if phase != "card" and phase != "fly":
		golfer = _golfer(game, turn) as _GOLFER
	for other: Node3D in _golfers.values():
		other.visible = other == golfer
	if golfer == null:
		return
	if phase == "tee" or phase == "aim":
		var aim := float(game.get("aim", _aim))
		var turning := _turning
		if _my_turn(game) and phase == "aim":
			aim = _aim
		else:
			var eased := lerp_angle(_stance_aim, aim, 1.0 - exp(-12.0 * delta))
			turning = angle_difference(_stance_aim, eased) / maxf(delta, 0.001)
			if absf(turning) < 0.08:
				turning = 0.0
			aim = eased
		var lies: Array = game["lies"]
		_stance = Vector3(float(lies[turn * 3]), float(lies[turn * 3 + 1]), float(lies[turn * 3 + 2]))
		_stance_aim = aim
		_find_feet(turn)
		golfer.address(_stance, _feet, aim, turning if phase == "aim" else 0.0, delta)
	elif phase == "roll" or phase == "rest":
		var note := String(game.get("note", ""))
		if phase == "rest" and (note == "out" or note == "missed" or note == "lost"):
			golfer.sulk(_rest_age)
			return
		var drop := float(game.get("drop_at", -1.0))
		if drop >= 0.0:
			drop += MiniGolfRules.CONTACT
		if _swing_age < 0.0:
			golfer.address(_stance, _feet, _stance_aim, 0.0, delta)
		else:
			golfer.swing(_stance, _feet, _stance_aim, _swing_age, drop)


func _aim_camera(game: Dictionary, phase: String, delta: float) -> void:
	if phase == "fly":
		_fly_age += delta
		# A toon who comes late joins the flight where everybody else is.
		var told := MiniGolfRules.flight_time(_hole_id) - float(game.get("timer", 0.0))
		if absf(told - _fly_age) > 0.4:
			_fly_age = told
		_camera.transform = MiniGolfRules.flight_at(_hole_id, _fly_age)
		_fresh = true
		return
	if phase == "card":
		_camera.transform = _from_above()
		return
	var turn := clampi(int(game.get("turn", 0)), 0, _balls.size() - 1)
	var focus := _balls[turn].position
	var aim := _stance_aim
	if phase == "aim" and _my_turn(game):
		aim = _aim
	if _fresh:
		_fresh = false
		_view_at = focus
		_view_aim = aim
		_pitch = _PITCH
	_view_at = _view_at.lerp(focus, 1.0 - exp(-(14.0 if phase == "roll" else 7.0) * delta))
	_view_aim = lerp_angle(_view_aim, aim, 1.0 - exp(-(30.0 if phase == "aim" and _my_turn(game) else 8.0) * delta))
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = 0.12
		_pitch_goal = _clear_pitch()
	_pitch = lerpf(_pitch, _pitch_goal, 1.0 - exp(-4.0 * delta))
	var close := Transform3D(Basis.IDENTITY, _camera_spot(_pitch)).looking_at(_view_at + Vector3.UP * 1.4, Vector3.UP)
	_glide = move_toward(_glide, 1.0 if _top else 0.0, delta / 0.9)
	if _glide <= 0.0:
		_camera.transform = close
	else:
		_camera.transform = close.interpolate_with(_from_above(), smoothstep(0.0, 1.0, _glide))


func _camera_spot(pitch: float) -> Vector3:
	var back := Vector3(-cos(_view_aim), 0.0, -sin(_view_aim))
	return _view_at + (back * cos(pitch) + Vector3.UP * sin(pitch)) * _FAR * _zoom


## Climbs until no hill, tree, or windmill stands between the camera and the ball.
func _clear_pitch() -> float:
	if _walls == null:
		return _PITCH
	var pitch := _PITCH
	while pitch < _STEEPEST:
		if _walls.intersect_segment(_camera_spot(pitch), _view_at + Vector3.UP * 0.7).is_empty():
			return pitch
		pitch += 0.13
	return _STEEPEST


## The whole hole from the air, turned so its long side runs across the screen.
func _from_above() -> Transform3D:
	var view := get_viewport().get_visible_rect().size
	var wide := maxf(_span.x, _span.y) + 6.0
	var deep := minf(_span.x, _span.y) + 6.0
	var half := tan(deg_to_rad(_camera.fov * 0.5))
	var height := maxf(deep * 0.5 / half * 1.25, wide * 0.5 / (half * view.x / maxf(view.y, 1.0)))
	var up := Vector3.FORWARD if _span.x >= _span.y else Vector3.RIGHT
	return Transform3D(Basis.looking_at(Vector3.DOWN, up), _middle + Vector3.UP * height)


## The floor beside the ball can be the course edge, so the feet look for it.
func _find_feet(turn: int) -> void:
	var key := "%d:%d:%.1f:%s" % [_hole_id, turn, _stance_aim, str(_stance.snapped(Vector3.ONE * 0.2))]
	if key == _feet_key:
		return
	_feet_key = key
	var spot := _stance - Vector3(-sin(_stance_aim), 0.0, cos(_stance_aim)) * 2.0
	spot.y = _stance.y - MiniGolfRules.BALL_RADIUS
	_feet = maxf(MiniGolfRules.ground_at(_hole_id, spot), spot.y)


func _golfer(game: Dictionary, turn: int) -> Node3D:
	var avs: Array = game.get("avs", [])
	if turn < 0 or turn >= avs.size():
		return null
	var av := int(avs[turn])
	if _golfers.has(av):
		return _golfers[av]
	var style: ToonStyle = null
	var effect := 0
	if av == ToonRoster.avatar_id():
		style = ToonRoster.selected_style()
		effect = ToonTasks.live().effect_now()
	else:
		var peers: Array = game.get("peers", [])
		if turn < peers.size():
			var seen := ToonNet.latest("toon:%d" % int(peers[turn]))
			var worn: Variant = seen.get("style", {})
			effect = preload("res://scenes/toons/cheesy.gd").known(int(seen.get("effect", 0)))
			if worn is Dictionary and not (worn as Dictionary).is_empty():
				style = ToonStyle.from_dict(worn)
	if style == null:
		return null
	var golfer: Node3D = _GOLFER.new()
	add_child(golfer)
	golfer.call("dress", style, effect)
	_golfers[av] = golfer
	return golfer


func _build_hole(info: Dictionary) -> void:
	for child in _world.get_children():
		child.queue_free()
	_movers.clear()
	_feet_key = ""
	_walls = null
	var packed := load(String(info["model"])) as PackedScene
	if packed == null:
		return
	var hole := packed.instantiate()
	hole.name = "Hole"
	_world.add_child(hole)
	_hide_walls(hole)
	_show_barriers(hole, _hole_id)
	var faces := PackedVector3Array()
	for piece: MeshInstance3D in hole.find_children("*", "MeshInstance3D", true, false):
		if piece.is_visible_in_tree() and piece.mesh != null:
			faces.append_array(piece.global_transform * piece.mesh.get_faces())
	for record: Dictionary in MiniGolfRules.movers(_hole_id):
		var anchor := Node3D.new()
		anchor.set_meta("record", record)
		if String(record.get("kind", "")) == "fan":
			anchor.transform = MiniGolfRules.fan_root(record)
			var mill := _MILL.instantiate()
			anchor.add_child(mill)
			var fan := mill.find_child("windmillFan0", true, false)
			if fan is Node3D:
				anchor.set_meta("fan", fan)
			_add_creak(anchor)
		else:
			anchor.transform = MiniGolfRules.slide_transform(record, 0.0)
			var board := MeshInstance3D.new()
			var box := BoxMesh.new()
			var size: Array = record.get("size", [1.0, 1.0])
			box.size = Vector3(float(size[0]), float(size[1]), 1.0)
			board.mesh = box
			var paint := StandardMaterial3D.new()
			paint.albedo_color = _BOARD_COLORS[_movers.size() % _BOARD_COLORS.size()]
			board.material_override = paint
			anchor.add_child(board)
		_world.add_child(anchor)
		_movers.append(anchor)
	for anchor: Node3D in _movers:
		var stand := anchor.find_child("windmillBase0", true, false)
		if stand != null:
			for piece: MeshInstance3D in stand.find_children("*", "MeshInstance3D", true, false):
				faces.append_array(piece.global_transform * piece.mesh.get_faces())
	if faces.size() >= 3:
		_walls = TriangleMesh.new()
		_walls.create_from_faces(faces)
	_measure()


## How big the grass is, for the view from above.
func _measure() -> void:
	var low := Vector3.INF
	var high := -Vector3.INF
	for point: Vector3 in MiniGolfRules.course_of(_hole_id)["points"]:
		low = low.min(point)
		high = high.max(point)
	_middle = (low + high) * 0.5
	_middle.y = high.y
	_span = Vector2(high.x - low.x, high.z - low.z)


## GolfHoleBase hides golfBarrier, every node named collision and one digit.
## They are the walls that keep the ball on the course, tinted for the editor.
func _hide_walls(hole: Node) -> void:
	for wall: Node in hole.find_children("collision?", "Node3D", true, false):
		(wall as Node3D).visible = false


func _show_barriers(hole: Node, hole_id: int) -> void:
	var slots: Array = MiniGolfRules.blockers(hole_id)
	var pending: Array[Node] = [hole]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children():
			pending.append(child)
		var the_name := String(node.name).to_lower()
		if not the_name.begins_with("locator"):
			continue
		var digits := the_name.trim_prefix("locator")
		if not digits.is_valid_int():
			continue
		var barrier := false
		for piece in node.get_children():
			if String(piece.name).to_lower().contains("blocker"):
				barrier = true
		if not barrier or not (node is Node3D):
			continue
		var keep := false
		var slot := digits.to_int()
		for listed in slots:
			if int(listed) == slot:
				keep = true
		(node as Node3D).visible = keep


func _move_obstacles(when: float) -> void:
	for anchor in _movers:
		var record: Dictionary = anchor.get_meta("record", {})
		if String(record.get("kind", "")) == "fan":
			var fan: Variant = anchor.get_meta("fan", null)
			if fan is Node3D:
				(fan as Node3D).transform = MiniGolfRules.fan_spin(when)
		else:
			anchor.transform = MiniGolfRules.slide_transform(record, when)


func _my_turn(game: Dictionary) -> bool:
	var avs: Array = game.get("avs", [])
	var turn := int(game.get("turn", 0))
	if turn < 0 or turn >= avs.size():
		return false
	return int(avs[turn]) == ToonRoster.avatar_id()


func _cup_aim() -> float:
	var info := MiniGolfRules.hole(_hole_id)
	var cup: Vector3 = info["cup"]
	var game := MiniGolf.mine()
	var turn := int(game.get("turn", 0))
	var lies: Array = game.get("lies", [])
	if lies.size() < (turn + 1) * 3:
		return _aim
	var aim := Vector2(cup.x - float(lies[turn * 3]), cup.z - float(lies[turn * 3 + 2]))
	if aim.length_squared() < 0.0001:
		return _aim
	return aim.angle()


func _home() -> void:
	if _leaving:
		return
	_leaving = true
	var arrival := load("res://scenes/playgrounds/playground_toon.gd")
	arrival.teleport_in = true
	ToonLoading.change_to(_HOME)


## The windmill turns with a sound that fades with distance.
func _add_creak(mill: Node3D) -> void:
	var stream := ToonAudio.stream(_SOUNDS + "Golf_Windmill_Loop.ogg") as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	var creak := AudioStreamPlayer3D.new()
	creak.stream = stream
	creak.bus = &"SFX"
	creak.unit_size = 14.0
	creak.volume_db = linear_to_db(0.7)
	creak.position = Vector3(0.0, 5.0, 0.0)
	creak.autoplay = true
	mill.add_child(creak)


func _quit() -> void:
	ToonNet.minigolf_act("leave", 0, 0.0, 0.0)
	_home()


func _sound(called: String, loud := 1.0) -> void:
	var stream := ToonAudio.stream(_SOUNDS + called + ".ogg")
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	player.volume_db = linear_to_db(loud)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _paint(color: Color, mesh: Mesh) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.45
	var own := mesh.surface_get_material(0) as BaseMaterial3D if mesh.get_surface_count() > 0 else null
	if own != null:
		mat.albedo_texture = own.albedo_texture
	return mat


## A soft round spot that lies on the grass.
func _flat(radius: float, color: Color) -> MeshInstance3D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	var round_spot := GradientTexture2D.new()
	round_spot.gradient = fade
	round_spot.fill = GradientTexture2D.FILL_RADIAL
	round_spot.fill_from = Vector2(0.5, 0.5)
	round_spot.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = round_spot
	mat.albedo_color = color
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	plane.material = mat
	var spot := MeshInstance3D.new()
	spot.mesh = plane
	spot.visible = false
	return spot


func _golf_ball() -> Mesh:
	var packed := load(MiniGolfRules.BALL_MODEL) as PackedScene
	var found := _first_mesh(packed.instantiate() if packed != null else null)
	if found != null:
		return found
	var sphere := SphereMesh.new()
	sphere.radius = MiniGolfRules.BALL_RADIUS
	sphere.height = MiniGolfRules.BALL_RADIUS * 2.0
	return sphere


func _first_mesh(node: Node) -> Mesh:
	if node == null:
		return null
	var found := _seek_mesh(node)
	node.free()
	return found


func _seek_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for child in node.get_children():
		var found := _seek_mesh(child)
		if found != null:
			return found
	return null
