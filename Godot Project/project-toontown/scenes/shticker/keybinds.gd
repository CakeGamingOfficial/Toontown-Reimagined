class_name Keybinds
extends RefCounted

## The Controls page of the Shticker Book. Movement reads these keys, and the
## book writes them to disk so a rebind survives closing the game.
## The same page has a Controller list. The left stick still walks and the
## right stick still orbits. Every other pad control is one of these binds.
## An axis bind is stored as 1000 plus the axis index so it cannot collide
## with a button index.

const _PATH := "user://keybinds.cfg"
const _AXIS := 1000

const ACTIONS: PackedStringArray = ["forward", "back", "left", "right", "jump", "dive", "book", "gags", "tasks", "cogs", "speedchat", "position", "metrics", "interface", "run", "camera", "look_up", "look_down", "use", "menu", "photo", "auto"]
const LABELS: PackedStringArray = [
	"Move Up", "Move Down", "Move Left", "Move Right", "Jump / Swim Up", "Swim Down", "Shticker Book", "Gags", "ToonTasks", "Cog Gallery", "SpeedChat++", "Position", "Metrics", "Hide Interface", "Run On/Off", "Camera View", "Look Up", "Look Down", "Use", "Toon Menu", "Photo Mode", "Auto-Run",
]
const DEFAULTS: Array[int] = [KEY_W, KEY_S, KEY_A, KEY_D, KEY_CTRL, KEY_C, KEY_I, KEY_HOME, KEY_END, KEY_G, KEY_T, KEY_F1, KEY_F2, KEY_F3, KEY_R, KEY_TAB, KEY_PAGEUP, KEY_PAGEDOWN, KEY_E, KEY_Q, KEY_P, KEY_X]

const PAD_ACTIONS: PackedStringArray = ["forward", "back", "left", "right", "jump", "dive", "use", "book", "gags", "tasks", "cogs", "speedchat", "aim", "cancel", "position", "metrics", "interface", "run", "camera", "look_up", "look_down", "menu", "photo", "auto"]
const PAD_LABELS: PackedStringArray = [
	"Move Up", "Move Down", "Move Left", "Move Right", "Jump / Swim Up", "Swim Down", "Use", "Shticker Book", "Gags", "ToonTasks", "Cog Gallery", "SpeedChat++", "Aim", "Back", "Position", "Metrics", "Hide Interface", "Run On/Off", "Camera View", "Look Up", "Look Down", "Toon Menu", "Photo Mode", "Auto-Run",
]
const PAD_DEFAULTS: Array[int] = [
	int(JOY_BUTTON_DPAD_UP), int(JOY_BUTTON_DPAD_DOWN), int(JOY_BUTTON_DPAD_LEFT), int(JOY_BUTTON_DPAD_RIGHT),
	int(JOY_BUTTON_A), _AXIS + int(JOY_AXIS_TRIGGER_LEFT), int(JOY_BUTTON_Y), int(JOY_BUTTON_START), int(JOY_BUTTON_LEFT_SHOULDER), int(JOY_BUTTON_RIGHT_SHOULDER), -1,
	int(JOY_BUTTON_X), _AXIS + int(JOY_AXIS_TRIGGER_RIGHT), int(JOY_BUTTON_B), -1, -1, -1, int(JOY_BUTTON_LEFT_STICK), -1, -1, -1, int(JOY_BUTTON_BACK), -1, -1,
]

const _DEAD := 0.22

static var _keys: Dictionary = {}
static var _pad: Dictionary = {}
static var _axis_high: Dictionary = {}
static var _ready := false
## The controller was the last thing the player touched. toon_cursor.gd keeps this.
static var on_pad := false
## The Toon walks by itself until something stops it. playground_toon.gd looks after this.
static var auto_run := false
## How fast the mouse and the right stick turn the camera. 1 is the usual speed.
static var _mouse_speed := 1.0
static var _stick_speed := 1.0
static var _flip_look := false
static var _pad_ids := PackedInt32Array()
static var _pad_frame := -1
static var _left := Vector2.ZERO
static var _right := Vector2.ZERO


static func held(action: String) -> bool:
	_ensure()
	if typing():
		return false
	if Input.is_physical_key_pressed(_code(action)):
		return true
	if _pointer() and (action == "forward" or action == "back" or action == "left" or action == "right" or action == "jump" or action == "dive"):
		return false
	if _pad_pressed(action):
		return true
	return _direction_down(action)


## Walking forward, by the key or by Auto-Run. Minigames ask for the key itself with held().
static func ahead() -> bool:
	return auto_run or held("forward")


## The bound control, or a second key a minigame has always had, such as an arrow.
## Once that second key is given to something else, it only does that.
static func either(action: String, second: Key) -> bool:
	return held(action) or (Input.is_physical_key_pressed(second) and spare(second, action) and not typing())


## Nothing else on the Controls page has this key.
static func spare(keycode: Key, but := "") -> bool:
	return key_owner(keycode, but) == ""


## How to play, with the keys this player really uses.
static func words(text: String) -> String:
	if on_pad:
		return _pad_words(text)
	var said := text.replace("arrow keys", "movement keys")
	var jump := label("jump")
	if jump != "Ctrl":
		said = said.replace("the Ctrl key", "the %s key" % jump).replace("Ctrl", jump)
	var use := label("use")
	if use != "E":
		said = said.replace("Press E ", "Press %s " % use).replace(" E steps", " %s steps" % use)
	return said


static func has_pad() -> bool:
	return on_pad or not Input.get_connected_joypads().is_empty()


static func _pad_words(text: String) -> String:
	var jump := pad_label("jump")
	var use := pad_label("use")
	var said := text.replace("the arrow keys", "the left stick").replace("your movement keys", "the left stick").replace("arrow keys", "left stick").replace("movement keys", "left stick")
	said = said.replace("the Ctrl key", jump).replace("the Control key", jump).replace("Control to", jump + " to").replace("Ctrl", jump)
	said = said.replace("the Delete key", use).replace("Press Delete", "Press " + use)
	return said.replace("Press E ", "Press %s " % use).replace(" E steps", " %s steps" % use)


## What to press for an action, on whichever of the two is being used.
static func hint(action: String) -> String:
	if not on_pad:
		return label(action)
	return "the left stick" if action in ["forward", "back", "left", "right"] else pad_label(action)


## All four ways to walk, as one hint.
static func walk_hint() -> String:
	return "the left stick" if on_pad else "%s, %s, %s, %s" % [label("forward"), label("left"), label("back"), label("right")]


## Pies and evidence are thrown with Delete, the mouse, or the Use button of a controller.
static func throw_held() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_DELETE) or (on_pad and pad_held("use"))


## The bound pad button, or the left stick. The keyboard key is left out,
## so a minigame can poll the controller beside its own key handler.
static func pad_held(action: String) -> bool:
	_ensure()
	if typing():
		return false
	if _pad_pressed(action):
		return true
	return _direction_down(action)


## The bound key or button only. The left stick leans gradually, so it is left out.
static func pressed(action: String) -> bool:
	_ensure()
	if not held(action):
		return false
	return Input.is_physical_key_pressed(_code(action)) or _pad_pressed(action)


## Right stick, after the deadzone. X is right, Y is down.
static func look() -> Vector2:
	if typing():
		return Vector2.ZERO
	return Vector2(_axis(JOY_AXIS_RIGHT_X), _axis(JOY_AXIS_RIGHT_Y))


## The right stick for turning the camera. The first bit of tilt past the
## deadzone moves it slowly, and a full tilt is as fast as ever.
static func look_eased() -> Vector2:
	var raw := look()
	var tilt := Vector2(_past_dead(raw.x), _past_dead(raw.y))
	return tilt * Vector2(sqrt(absf(tilt.x)), sqrt(absf(tilt.y))) * _look_scale(stick_speed())


## A mouse drag for turning the camera, at the speed and the way up chosen in Options.
static func drag(moved: Vector2) -> Vector2:
	return moved * _look_scale(mouse_speed())


static func _look_scale(speed: float) -> Vector2:
	return Vector2(speed, -speed if _flip_look else speed)


static func mouse_speed() -> float:
	_ensure()
	return _mouse_speed


static func stick_speed() -> float:
	_ensure()
	return _stick_speed


static func flip_look() -> bool:
	_ensure()
	return _flip_look


static func set_look(mouse: float, stick: float, flip: bool) -> void:
	_ensure()
	_mouse_speed = clampf(mouse, 0.2, 3.0)
	_stick_speed = clampf(stick, 0.2, 3.0)
	_flip_look = flip
	_save()


## How far a direction is pushed, from 0 to 1. A key or a button is all the way.
## The left stick counts from the edge of its deadzone.
static func amount(action: String) -> float:
	if not held(action):
		return 0.0
	if Input.is_physical_key_pressed(_code(action)) or _pad_pressed(action):
		return 1.0
	var along := _axis(JOY_AXIS_LEFT_X) if action == "left" or action == "right" else _axis(JOY_AXIS_LEFT_Y)
	return absf(_past_dead(along))


## How hard the toon is being pushed along, from 0 to 1. The whole tilt of the
## stick counts, so curving to one side does not slow a run down.
static func stride() -> float:
	for action: String in ["forward", "back", "left", "right"]:
		if held(action) and (Input.is_physical_key_pressed(_code(action)) or _pad_pressed(action)):
			return 1.0
	var tilt := Vector2(_axis(JOY_AXIS_LEFT_X), _axis(JOY_AXIS_LEFT_Y)).length()
	return clampf(_past_dead(tilt), 0.0, 1.0)


## Worn sticks rarely reach a full 1.0, so the last few percent count as full.
static func _past_dead(value: float) -> float:
	return signf(value) * clampf((absf(value) - _DEAD) / (0.95 - _DEAD), 0.0, 1.0)


## Right mouse button, or the bound Aim control. Held, side steps run across the camera.
static func aim_held() -> bool:
	if typing():
		return false
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return true
	_ensure()
	return _pad_pressed("aim")


## The bound Use key or button. Cranes and golf tees use it.
static func use_held() -> bool:
	if typing():
		return false
	_ensure()
	return Input.is_physical_key_pressed(_code("use")) or _pad_pressed("use")


static func event_is_cancel(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return false
		return key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE
	_ensure()
	if event is InputEventJoypadMotion:
		if not matches(event, "cancel"):
			return false
		return _axis_edge(event as InputEventJoypadMotion)
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		if not button.pressed:
			return false
		var code := _pad_code("cancel")
		return code >= 0 and code < _AXIS and code == int(button.button_index)
	return false


## SpeedChat and the name box keep the letters. Polling the key would walk
## the toon on every W, A, S, or D in the sentence.
static func typing() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	var focused := tree.root.gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit


static func event_is(event: InputEvent, action: String) -> bool:
	if typing():
		return false
	if event is InputEventKey and not (event as InputEventKey).pressed:
		return false
	if event is InputEventJoypadButton and not (event as InputEventJoypadButton).pressed:
		return false
	if event is InputEventJoypadMotion:
		if not matches(event, action):
			return false
		return _axis_edge(event as InputEventJoypadMotion)
	if not (event is InputEventKey) and not (event is InputEventJoypadButton):
		return false
	return matches(event, action)


## Press or release. The gag and ToonTask panels stay up for as long as the key is held.
static func matches(event: InputEvent, action: String) -> bool:
	_ensure()
	if event is InputEventJoypadButton:
		var button := event as InputEventJoypadButton
		var code := _pad_code(action)
		return code >= 0 and code < _AXIS and code == int(button.button_index)
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		var code := _pad_code(action)
		return code >= _AXIS and code - _AXIS == int(motion.axis)
	if not (event is InputEventKey):
		return false
	var key := event as InputEventKey
	if key.echo:
		return false
	var keycode := key.physical_keycode
	if keycode == KEY_NONE:
		keycode = key.keycode
	return _normalize(keycode) == _code(action)


static func label(action: String) -> String:
	_ensure()
	return key_name(_code(action))


## What is printed on the key. Other countries put other letters in the same places.
static func key_name(keycode: Key) -> String:
	if keycode == KEY_NONE:
		return "None"
	var printed := KEY_NONE
	if keycode >= KEY_SPACE and keycode < KEY_SPECIAL and DisplayServer.get_name() != "headless":
		printed = DisplayServer.keyboard_get_label_from_physical(keycode)
	return OS.get_keycode_string(keycode if printed == KEY_NONE else printed).replace("Page", "Page ")


static func pad_label(action: String) -> String:
	_ensure()
	var code := _pad_code(action)
	if code < 0:
		return "None"
	if code >= _AXIS:
		return _axis_name(code - _AXIS)
	return _button_name(code)


static func assign(action: String, keycode: Key) -> void:
	_ensure()
	if not ACTIONS.has(action):
		return
	var chosen := _normalize(keycode)
	if chosen == KEY_NONE or chosen == KEY_ESCAPE:
		return
	var previous := _code(action)
	for other in ACTIONS:
		if other != action and _code(other) == chosen:
			_keys[other] = previous
	_keys[action] = chosen
	_save()


static func pad_axis(axis: JoyAxis) -> int:
	return _AXIS + int(axis)


static func clear_pad(action: String) -> void:
	_ensure()
	if not PAD_ACTIONS.has(action):
		return
	_pad[action] = -1
	_save()


static func restore_keys() -> void:
	_ensure()
	for index in ACTIONS.size():
		_keys[ACTIONS[index]] = DEFAULTS[index]
	_save()


## The other action a key would be taken from, or nothing.
static func key_owner(keycode: Key, but: String) -> String:
	_ensure()
	if keycode == KEY_NONE:
		return ""
	for other in ACTIONS:
		if other != but and _code(other) == _normalize(keycode):
			return other
	return ""


static func restore_pad() -> void:
	_ensure()
	for index in PAD_ACTIONS.size():
		_pad[PAD_ACTIONS[index]] = PAD_DEFAULTS[index]
	_save()


static func assign_pad(action: String, code: int) -> void:
	_ensure()
	if not PAD_ACTIONS.has(action) or code < 0:
		return
	var previous := _pad_code(action)
	for other in PAD_ACTIONS:
		if other != action and _pad_code(other) == code:
			_pad[other] = previous
	_pad[action] = code
	_save()


## D-pad (or whatever those four actions were rebound to) while a menu cursor is up.
static func pointer_nudge() -> Vector2:
	_ensure()
	var pad := Vector2.ZERO
	if _pad_pressed("left"):
		pad.x -= 1.0
	if _pad_pressed("right"):
		pad.x += 1.0
	if _pad_pressed("forward"):
		pad.y -= 1.0
	if _pad_pressed("back"):
		pad.y += 1.0
	return pad


## The bound Jump control clicks a menu. South does that until Jump is moved.
static func pointer_click(event: InputEvent) -> bool:
	return event_is(event, "jump")


static func _ensure() -> void:
	if _ready:
		return
	_ready = true
	var config := ConfigFile.new()
	config.load(_PATH)
	_mouse_speed = clampf(float(config.get_value("look", "mouse", 1.0)), 0.2, 3.0)
	_stick_speed = clampf(float(config.get_value("look", "stick", 1.0)), 0.2, 3.0)
	_flip_look = bool(config.get_value("look", "flip", false))
	# Position took F1. A saved Metrics bind that is still F1 moves to F2.
	var had_position := config.has_section_key("keys", "position")
	var metrics_saved := int(config.get_value("keys", "metrics", KEY_F1))
	for index in ACTIONS.size():
		var name := ACTIONS[index]
		if name == "metrics" and not had_position and metrics_saved == KEY_F1:
			_keys[name] = KEY_F2
		else:
			_keys[name] = int(config.get_value("keys", name, DEFAULTS[index]))
	for index in PAD_ACTIONS.size():
		var pad_name := PAD_ACTIONS[index]
		_pad[pad_name] = int(config.get_value("pad", pad_name, PAD_DEFAULTS[index]))
	# Auto-Run came last, so it takes whichever key is left when the others have theirs.
	var new_auto := not config.has_section_key("keys", "auto")
	if new_auto:
		_keys["auto"] = KEY_NONE
	# Run came later. Someone may already use its key or button for something else.
	if not config.has_section_key("keys", "run"):
		for free: Key in [KEY_R, KEY_Z, KEY_X, KEY_F4]:
			_keys["run"] = free
			if _only("run", _keys, ACTIONS):
				break
	if not config.has_section_key("pad", "run") and not _only("run", _pad, PAD_ACTIONS):
		_pad["run"] = -1
	if not config.has_section_key("keys", "use"):
		for left: Key in [KEY_E, KEY_F, KEY_X, KEY_Z, KEY_NONE]:
			_keys["use"] = left
			if _only("use", _keys, ACTIONS):
				break
	if not config.has_section_key("keys", "cogs"):
		for unused: Key in [KEY_G, KEY_H, KEY_J, KEY_K, KEY_NONE]:
			_keys["cogs"] = unused
			if _only("cogs", _keys, ACTIONS):
				break
	if not config.has_section_key("keys", "dive"):
		for open: Key in [KEY_C, KEY_V, KEY_X, KEY_Z]:
			_keys["dive"] = open
			if _only("dive", _keys, ACTIONS):
				break
	if not config.has_section_key("pad", "dive") and not _only("dive", _pad, PAD_ACTIONS):
		_pad["dive"] = -1
	if not config.has_section_key("keys", "camera"):
		for spare: Key in [KEY_TAB, KEY_C, KEY_V, KEY_F5]:
			_keys["camera"] = spare
			if _only("camera", _keys, ACTIONS):
				break
	if not config.has_section_key("pad", "camera") and not _only("camera", _pad, PAD_ACTIONS):
		_pad["camera"] = -1
	# The Toon Menu took the Back button from Camera View, which had it until then.
	if not config.has_section_key("pad", "menu"):
		if int(_pad["camera"]) == int(JOY_BUTTON_BACK):
			_pad["camera"] = -1
		if not _only("menu", _pad, PAD_ACTIONS):
			_pad["menu"] = -1
	for added: Array in [["menu", KEY_Q, KEY_X], ["photo", KEY_P, KEY_O]]:
		if not config.has_section_key("keys", String(added[0])):
			for left_over: Key in [added[1], added[2], KEY_NONE]:
				_keys[added[0]] = left_over
				if _only(String(added[0]), _keys, ACTIONS):
					break
	for tilt: String in ["look_up", "look_down"]:
		if not config.has_section_key("keys", tilt) and not _only(tilt, _keys, ACTIONS):
			_keys[tilt] = KEY_NONE
	if new_auto:
		for last: Key in [KEY_X, KEY_V, KEY_Z, KEY_F4, KEY_NONE]:
			_keys["auto"] = last
			if _only("auto", _keys, ACTIONS):
				break


static func _only(action: String, binds: Dictionary, actions: PackedStringArray) -> bool:
	for other in actions:
		if other != action and int(binds.get(other, -1)) == int(binds.get(action, -1)):
			return false
	return true


static func _save() -> void:
	var config := ConfigFile.new()
	config.load(_PATH)
	for name in ACTIONS:
		config.set_value("keys", name, _code(name))
	for name in PAD_ACTIONS:
		config.set_value("pad", name, _pad_code(name))
	config.set_value("look", "mouse", _mouse_speed)
	config.set_value("look", "stick", _stick_speed)
	config.set_value("look", "flip", _flip_look)
	config.save(_PATH)


static func _code(action: String) -> Key:
	return _normalize(int(_keys.get(action, KEY_NONE)) as Key)


static func _pad_code(action: String) -> int:
	return int(_pad.get(action, -1))


static func _normalize(keycode: Key) -> Key:
	# Shift+Tab can arrive as a key of its own.
	return KEY_TAB if keycode == KEY_BACKTAB else keycode


static func _pointer() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	var cursor := tree.root.get_node_or_null("ToonCursor")
	if cursor == null or not cursor.has_method("pointer_active"):
		return false
	return bool(cursor.call("pointer_active"))


static func _direction_down(action: String) -> bool:
	var stick := Vector2(_axis(JOY_AXIS_LEFT_X), _axis(JOY_AXIS_LEFT_Y))
	if action == "forward":
		return stick.y < -_DEAD
	if action == "back":
		return stick.y > _DEAD
	if action == "left":
		return stick.x < -_DEAD
	if action == "right":
		return stick.x > _DEAD
	return false


static func _pad_pressed(action: String) -> bool:
	var code := _pad_code(action)
	if code < 0:
		return false
	if code >= _AXIS:
		return _axis((code - _AXIS) as JoyAxis) > 0.45
	return _pad_down(code)


static func _axis_edge(motion: InputEventJoypadMotion) -> bool:
	var axis := int(motion.axis)
	var high := motion.axis_value > 0.55
	var was := bool(_axis_high.get(axis, false))
	if motion.axis_value < 0.35:
		_axis_high[axis] = false
		return false
	if high and not was:
		_axis_high[axis] = true
		return true
	return false


static func _pad_down(button: int) -> bool:
	_poll_pad()
	for id in _pad_ids:
		if Input.is_joy_button_pressed(id, button as JoyButton):
			return true
	return false


static func _axis(axis: JoyAxis) -> float:
	_poll_pad()
	if axis == JOY_AXIS_LEFT_X:
		return _left.x
	if axis == JOY_AXIS_LEFT_Y:
		return _left.y
	if axis == JOY_AXIS_RIGHT_X:
		return _right.x
	if axis == JOY_AXIS_RIGHT_Y:
		return _right.y
	return _read_axis(axis)


## Walking asks for the stick once per direction, every physics frame. One
## read per drawn frame is enough, and it keeps Toontown Central from polling
## the pad dozens of times while the toon is only standing there.
static func _poll_pad() -> void:
	var frame := Engine.get_process_frames()
	if frame == _pad_frame:
		return
	_pad_frame = frame
	_pad_ids = Input.get_connected_joypads()
	_left = Vector2(_read_axis(JOY_AXIS_LEFT_X), _read_axis(JOY_AXIS_LEFT_Y))
	_right = Vector2(_read_axis(JOY_AXIS_RIGHT_X), _read_axis(JOY_AXIS_RIGHT_Y))


static func _read_axis(axis: JoyAxis) -> float:
	var best := 0.0
	for id in _pad_ids:
		var value := Input.get_joy_axis(id, axis)
		if absf(value) > absf(best):
			best = value
	if absf(best) < _DEAD:
		return 0.0
	return best


static func _button_name(button: int) -> String:
	match button:
		JOY_BUTTON_A:
			return "A"
		JOY_BUTTON_B:
			return "B"
		JOY_BUTTON_X:
			return "X"
		JOY_BUTTON_Y:
			return "Y"
		JOY_BUTTON_BACK:
			return "Back"
		JOY_BUTTON_GUIDE:
			return "Guide"
		JOY_BUTTON_START:
			return "Start"
		JOY_BUTTON_LEFT_STICK:
			return "Left Stick"
		JOY_BUTTON_RIGHT_STICK:
			return "Right Stick"
		JOY_BUTTON_LEFT_SHOULDER:
			return "LB"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "RB"
		JOY_BUTTON_DPAD_UP:
			return "D-pad Up"
		JOY_BUTTON_DPAD_DOWN:
			return "D-pad Down"
		JOY_BUTTON_DPAD_LEFT:
			return "D-pad Left"
		JOY_BUTTON_DPAD_RIGHT:
			return "D-pad Right"
		JOY_BUTTON_TOUCHPAD:
			return "Touchpad"
		_:
			if button >= JOY_BUTTON_PADDLE1 and button <= JOY_BUTTON_PADDLE4:
				return "Paddle %d" % (button - int(JOY_BUTTON_PADDLE1) + 1)
			return "Button %d" % button


static func _axis_name(axis: int) -> String:
	match axis:
		JOY_AXIS_TRIGGER_LEFT:
			return "Left Trigger"
		JOY_AXIS_TRIGGER_RIGHT:
			return "Right Trigger"
		_:
			return "Axis %d" % axis
