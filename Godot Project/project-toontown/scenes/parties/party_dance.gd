extends "res://scenes/parties/party_activity.gd"

## Party dance floor. Arrow keys walk the floor and build a code. A code that
## matches a pattern plays that dance. The 10-move floor uses the short list.
## The 20-move floor adds the rest. Walking off the floor leaves.

const _SPEED := 12.0
const _TIMEOUT := 1.5
const _FLOOR := 21.5
const _REVERSE: PackedStringArray = []

const _MOVES: Array = [
	{"code": "dduu", "anim": "slip-backward", "name": "The Backfall", "extra": false},
	{"code": "ldddud", "anim": "happy-dance", "name": "The Happy Dance", "extra": false},
	{"code": "lll", "anim": "sidestep-left", "name": "Left", "extra": false},
	{"code": "rdu", "anim": "struggle", "name": "The Shuffle Hop", "extra": false},
	{"code": "rrr", "anim": "sidestep-right", "name": "Right", "extra": false},
	{"code": "rulu", "anim": "running-jump", "name": "The Running Toon", "extra": false},
	{"code": "udlr", "anim": "bad-putt", "name": "The Putt", "extra": false},
	{"code": "udllrr", "anim": "victory", "name": "The Victory Dance", "extra": false},
	{"code": "ulu", "anim": "jump", "name": "The Jump!", "extra": false},
	{"code": "uudd", "anim": "slip-forward", "name": "The Fall", "extra": false},
	{"code": "ddd", "anim": "duck", "name": "Down", "extra": true},
	{"code": "drul", "anim": "sad-walk", "name": "Tired", "extra": true},
	{"code": "ldr", "anim": "pushbutton", "name": "The Mimetoon", "extra": true},
	{"code": "ldu", "anim": "sprinkle-dust", "name": "Pixie Dust", "extra": true},
	{"code": "llrr", "anim": "firehose", "name": "The Firetoon", "extra": true},
	{"code": "lrlr", "anim": "wave", "name": "Hello Goodbye", "extra": true},
	{"code": "rlrl", "anim": "confused", "name": "Very Dizzy", "extra": true},
	{"code": "uddd", "anim": "reel-neutral", "name": "The Fishertoon", "extra": true},
	{"code": "udud", "anim": "angry", "name": "Rock n' Roll", "extra": true},
	{"code": "uuu", "anim": "applause", "name": "Up", "extra": true},
]

var _wide := false
var _patterns: Array = []
var _limit := 0
var _code := ""
var _since := 0.0
var _move := ""
var _move_left := 0.0
var _age := 0.0
var _up := false
var _down := false
var _left := false
var _right := false


func begin() -> void:
	_wide = act_id == 9 or act_id == 16
	for row in _MOVES:
		var move: Dictionary = row
		if bool(move.get("extra", false)) and not _wide:
			continue
		_patterns.append(move)
		_limit = maxi(_limit, String(move.get("code", "")).length())
	show_title("Party Dance Floor", "Tap 3 or more arrow keys in a row to find a dance move.\nThere are %d of them! Walk off the floor to leave." % _patterns.size())
	_clock.text = ""
	stand(Vector3(body.global_position.x, origin.y + 0.5, body.global_position.z), heading_of(origin - body.global_position))


func aim(camera: Camera3D) -> void:
	var lean := (body.global_position - origin) * 0.75
	lean.y = 0.0
	camera.global_position = origin + Vector3(0.0, 17.0, 31.0) + lean
	camera.look_at(origin + Vector3(0.0, 2.0, 0.0) + lean, Vector3.UP)


func leave_early() -> void:
	done(0, "")


func _process(delta: float) -> void:
	if over or body == null:
		return
	_age += delta
	if _move_left > 0.0:
		_move_left = maxf(_move_left - delta, 0.0)
		if _move_left == 0.0:
			actor.clear_gesture()
	var up := Input.is_physical_key_pressed(KEY_UP) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP)
	var down := Input.is_physical_key_pressed(KEY_DOWN) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN)
	var left := Input.is_physical_key_pressed(KEY_LEFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT)
	var right := Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT)
	_tap(up, _up, "u")
	_tap(down, _down, "d")
	_tap(left, _left, "l")
	_tap(right, _right, "r")
	_up = up
	_down = down
	_left = left
	_right = right
	var move := stick().limit_length(1.0)
	var moving := move.length() > 0.1 and _move_left <= 0.0
	var at := body.global_position
	if moving:
		var way := Vector3(move.x, 0.0, -move.y)
		at += way * _SPEED * delta
		heading = rad_to_deg(lerp_angle(deg_to_rad(heading), deg_to_rad(heading_of(way)), 1.0 - exp(-12.0 * delta)))
	stand(at, heading)
	pace(6.0 if moving else 0.0, false, delta)
	_paint_steps()
	var flat := Vector2(at.x - origin.x, at.z - origin.z).length()
	if flat > _FLOOR or wants_out(delta):
		leave_early()


func _tap(down: bool, was: bool, letter: String) -> void:
	if not down or was:
		return
	if _since > 0.0 and _age - _since >= _TIMEOUT:
		_code = ""
	_since = _age
	_code += letter
	var matched := ""
	var anim := ""
	var possible := 0
	for row in _patterns:
		var move: Dictionary = row
		var code := String(move.get("code", ""))
		if code == _code:
			matched = String(move.get("name", ""))
			anim = String(move.get("anim", ""))
		elif code.begins_with(_code):
			possible += 1
	if matched != "":
		_play_move(anim, matched)
		_code = ""
	elif _code.length() >= _limit or possible == 0:
		_code = ""
		_move = ""


func _play_move(anim: String, title: String) -> void:
	_move = title
	if anim == "running-jump":
		anim = "rjump"
	if actor.action_length(anim) <= 0.0:
		return
	# Dances face the camera.
	heading = 180.0
	var reverse := _REVERSE.has(anim)
	actor.play_gesture(anim, -1.0 if reverse else 1.0, reverse)
	_move_left = clampf(actor.action_length(anim), 0.8, 3.5)
	sound("ring_get", 0.6)


func _paint_steps() -> void:
	var arrows := ""
	for letter in _code:
		arrows += {"u": "Up  ", "d": "Down  ", "l": "Left  ", "r": "Right  "}[letter]
	if _move_left > 0.0 and _move != "":
		show_score(_move)
	elif arrows != "":
		show_score(arrows.strip_edges())
	else:
		show_score("")
