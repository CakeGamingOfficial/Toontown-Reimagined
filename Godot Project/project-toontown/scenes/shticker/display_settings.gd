class_name DisplaySettings
extends RefCounted

## Window mode, resolution, and picture quality from the Shticker Book Video tab.

const _PATH := "user://display.cfg"
const _MODES: PackedStringArray = ["fullscreen", "windowed", "borderless"]
const _SIZES: Array[Vector2i] = [
	Vector2i(640, 480),
	Vector2i(800, 600),
	Vector2i(1024, 768),
	Vector2i(1280, 720),
	Vector2i(1280, 800),
	Vector2i(1366, 768),
	Vector2i(1440, 900),
	Vector2i(1600, 900),
	Vector2i(1680, 1050),
	Vector2i(1920, 1080),
	Vector2i(1920, 1200),
	Vector2i(2560, 1080),
	Vector2i(2560, 1440),
	Vector2i(3440, 1440),
	Vector2i(3840, 2160),
]

static var _mode := "windowed"
static var _vsync := true
## "toontown" is the town's own short day, "real" is the computer's clock, and "day" is always
## daytime.
const SKY_CLOCKS: Array[String] = ["toontown", "real", "day"]
static var _sky_clock := "toontown"
static var _width := 0
static var _height := 0
static var _ready := false
## Frames a second. 0 has no limit.
const FRAME_LIMITS: Array[int] = [0, 30, 60, 120, 144, 165, 240]
## How large the 3D picture is drawn before it fills the window.
const SHARPNESS: Array[float] = [0.5, 0.6, 0.75, 0.85, 1.0]
const SMOOTH_NAMES: PackedStringArray = ["Off", "Some", "Lots"]
const QUALITY_NAMES: PackedStringArray = ["Fast", "Balanced", "Fancy"]
## Sharpness, smooth edges and sun shadows for each of those.
const _QUALITY: Array[Array] = [[0.75, 0, false], [1.0, 0, true], [1.0, 2, true]]
static var _frame_limit := 0
static var _sharpness := 1.0
static var _smooth := 0
static var _shadows := true
static var _weather := true
static var _doodle_along := true
static var _other_doodles := true


static func mode() -> String:
	_ensure()
	return _mode


static func mode_label() -> String:
	match mode():
		"fullscreen":
			return "Fullscreen"
		"borderless":
			return "Borderless Windowed"
		_:
			return "Windowed"


static func cycle_mode(by := 1) -> void:
	_ensure()
	var index := _MODES.find(_mode)
	if index < 0:
		index = 0
	_mode = _MODES[posmod(index + by, _MODES.size())]
	_apply()
	_save()


static func resolution() -> Vector2i:
	_ensure()
	if _width >= 640 and _height >= 480:
		return Vector2i(_width, _height)
	if _mode == "windowed":
		var window := DisplayServer.window_get_size()
		if window.x >= 640 and window.y >= 480:
			return window
	return _screen_size()


static func resolution_label() -> String:
	var size := resolution()
	return "%d x %d" % [size.x, size.y]


static func resolutions() -> Array[Vector2i]:
	var screen := _screen_size()
	var list: Array[Vector2i] = []
	for size in _SIZES:
		if size.x <= screen.x and size.y <= screen.y and not list.has(size):
			list.append(size)
	if screen.x >= 640 and screen.y >= 480 and not list.has(screen):
		list.append(screen)
	var current := resolution()
	if current.x >= 640 and current.y >= 480 and not list.has(current):
		list.append(current)
	if list.is_empty():
		list.append(Vector2i(1280, 720))
	return list


static func cycle_resolution(by := 1) -> void:
	var list := resolutions()
	var current := resolution()
	var index := list.find(current)
	if index < 0:
		index = 0
	var next: Vector2i = list[posmod(index + by, list.size())]
	_width = next.x
	_height = next.y
	_apply()
	_save()


static func fullscreen() -> bool:
	return mode() != "windowed"


static func vsync_on() -> bool:
	_ensure()
	return _vsync


static func set_fullscreen(enabled: bool) -> void:
	_ensure()
	_mode = "borderless" if enabled else "windowed"
	_apply()
	_save()


static func day_cycle_on() -> bool:
	_ensure()
	return _sky_clock != "day"


static func sky_clock() -> String:
	_ensure()
	return _sky_clock


static func set_sky_clock(which: String) -> void:
	_ensure()
	if _sky_clock == which or not SKY_CLOCKS.has(which):
		return
	_sky_clock = which
	_save()
	_apply_picture()


static func frame_limit() -> int:
	_ensure()
	return _frame_limit


static func set_frame_limit(frames: int) -> void:
	_ensure()
	_frame_limit = maxi(frames, 0)
	_apply_picture()
	_save()


static func sharpness() -> float:
	_ensure()
	return _sharpness


static func set_sharpness(part: float) -> void:
	_ensure()
	_sharpness = clampf(part, 0.5, 1.0)
	_apply_picture()
	_save()


static func smooth_edges() -> int:
	_ensure()
	return _smooth


static func set_smooth_edges(level: int) -> void:
	_ensure()
	_smooth = clampi(level, 0, SMOOTH_NAMES.size() - 1)
	_apply_picture()
	_save()


## The shadows the Day and Night sun throws.
static func shadows_on() -> bool:
	_ensure()
	return _shadows


static func set_shadows(on: bool) -> void:
	_ensure()
	_shadows = on
	_apply_picture()
	_save()


## Your doodle follows you around the playgrounds and streets.
static func doodle_along() -> bool:
	_ensure()
	return _doodle_along


static func set_doodle_along(on: bool) -> void:
	_ensure()
	_doodle_along = on
	_save()
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.current_scene != null:
		var toon := tree.current_scene.get_node_or_null("PlaygroundToon")
		if toon != null:
			toon.call("doodle_choice")


## Whether the doodles that follow other players are shown.
static func other_doodles() -> bool:
	_ensure()
	return _other_doodles


static func set_other_doodles(on: bool) -> void:
	_ensure()
	_other_doodles = on
	_save()


## Rain, fog and snow in the playgrounds and streets.
static func weather_on() -> bool:
	_ensure()
	return _weather


static func set_weather(on: bool) -> void:
	_ensure()
	_weather = on
	_save()


## Which of QUALITY_NAMES the picture settings add up to, or -1 for a mix.
static func quality() -> int:
	_ensure()
	return _QUALITY.find([_sharpness, _smooth, _shadows])


static func set_quality(level: int) -> void:
	_ensure()
	var mix: Array = _QUALITY[clampi(level, 0, _QUALITY.size() - 1)]
	_sharpness = float(mix[0])
	_smooth = int(mix[1])
	_shadows = bool(mix[2])
	_apply_picture()
	_save()


## Everything on the Video tab but the window's own shape.
static func restore_picture() -> void:
	_ensure()
	_frame_limit = 0
	_sky_clock = "toontown"
	_weather = true
	_doodle_along = true
	_other_doodles = true
	set_quality(1)
	set_vsync(true)


static func set_vsync(enabled: bool) -> void:
	_ensure()
	_vsync = enabled
	_apply()
	_save()


static func apply() -> void:
	_ensure()
	_apply()


static func _ensure() -> void:
	if _ready:
		return
	_ready = true
	var config := ConfigFile.new()
	config.load(_PATH)
	if config.has_section_key("display", "mode"):
		_mode = String(config.get_value("display", "mode", "windowed"))
	elif bool(config.get_value("display", "fullscreen", false)):
		# The old switch was Godot's borderless fullscreen.
		_mode = "borderless"
	else:
		_mode = "windowed"
	if not _MODES.has(_mode):
		_mode = "windowed"
	_vsync = bool(config.get_value("display", "vsync", true))
	_sky_clock = str(config.get_value("display", "sky_clock", "toontown"))
	if not SKY_CLOCKS.has(_sky_clock):
		_sky_clock = "toontown"
	_width = int(config.get_value("display", "width", 0))
	_height = int(config.get_value("display", "height", 0))
	_frame_limit = maxi(int(config.get_value("display", "frame_limit", 0)), 0)
	_sharpness = clampf(float(config.get_value("display", "sharpness", 1.0)), 0.5, 1.0)
	_smooth = clampi(int(config.get_value("display", "smooth", 0)), 0, SMOOTH_NAMES.size() - 1)
	_shadows = bool(config.get_value("display", "shadows", true))
	_weather = bool(config.get_value("display", "weather", true))
	_doodle_along = bool(config.get_value("display", "doodle_along", true))
	_other_doodles = bool(config.get_value("display", "other_doodles", true))


static func _apply_picture() -> void:
	# A district server draws nothing.
	if DisplayServer.get_name() == "headless":
		return
	Engine.max_fps = _frame_limit
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	tree.root.scaling_3d_scale = _sharpness
	tree.root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][_smooth]
	var cycle := tree.current_scene.get_node_or_null("DayCycle") if tree.current_scene != null else null
	if cycle != null and cycle.has_method("wake"):
		cycle.call("wake")


static func _apply() -> void:
	var size := resolution()
	# A frameless window that covers the screen exactly is taken for real fullscreen by some
	# graphics drivers, and an HDR monitor goes black each time the player leaves it. Godot's
	# own shared fullscreen keeps a one pixel edge, so the desktop stays in charge.
	var shared := _mode == "borderless" and size == _screen_size()
	var borderless := _mode == "borderless" and not shared
	match _mode:
		"fullscreen":
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if shared else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, borderless)
	# Leave an untouched windowed frame where the player put it.
	if borderless or (_mode == "windowed" and _width >= 640 and _height >= 480):
		DisplayServer.window_set_size(size)
		_center(size)
	var vsync := DisplayServer.VSYNC_ENABLED if _vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync)
	_apply_picture()


static func _center(size: Vector2i) -> void:
	var screen_index := DisplayServer.window_get_current_screen()
	var screen := DisplayServer.screen_get_size(screen_index)
	var origin := DisplayServer.screen_get_position(screen_index)
	var pos := origin + (screen - size) / 2
	DisplayServer.window_set_position(pos)


static func _screen_size() -> Vector2i:
	var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	if screen.x < 2 or screen.y < 2:
		return Vector2i(1920, 1080)
	return screen


static func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("display", "mode", _mode)
	config.set_value("display", "fullscreen", _mode != "windowed")
	config.set_value("display", "vsync", _vsync)
	config.set_value("display", "sky_clock", _sky_clock)
	config.set_value("display", "width", _width)
	config.set_value("display", "height", _height)
	config.set_value("display", "frame_limit", _frame_limit)
	config.set_value("display", "sharpness", _sharpness)
	config.set_value("display", "smooth", _smooth)
	config.set_value("display", "shadows", _shadows)
	config.set_value("display", "weather", _weather)
	config.set_value("display", "doodle_along", _doodle_along)
	config.set_value("display", "other_doodles", _other_doodles)
	config.save(_PATH)
