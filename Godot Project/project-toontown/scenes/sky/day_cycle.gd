extends Node

## Day and night over the playgrounds and streets. A Toontown day lasts an hour, from the
## game's shared clock, so everyone in a district sees the same sky. The sky turns through
## sunrise, day, sunset and a starry night, the town takes on the color of the hour, and the
## streetlamps, windows and fireflies come out in the evening (night_lights.gd).
## At midday everything looks just as it was painted. Donald's Dreamland is always night.
## Indoors, Cog HQs and the Toontorial stay as they are.

const _DISPLAY := preload("res://scenes/shticker/display_settings.gd")
const _LIGHTS := preload("res://scenes/sky/night_lights.gd")
const _TINT := preload("res://scenes/sky/town_night.gdshader")
const _FIREWORK_SHOW := preload("res://scenes/effects/firework_show.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _WEATHER := preload("res://scenes/sky/weather.gd")
const _WEATHER_SHOW := preload("res://scenes/sky/weather_show.gd")

## Seconds in a Toontown day.
const DAY_LONG := 3600.0
## How far through that hour each time of day comes. Night runs through the top of the hour,
## when the firework shows are.
const _DIAL: Array[Vector2] = [Vector2(0.0, 5.0), Vector2(0.1, 7.75), Vector2(0.66, 16.4), Vector2(0.78, 20.0), Vector2(1.0, 29.0)]
const _DIAL_START := 480.0
## Cog building rooms hang this high over their street, and they have their own light.
const _ROOMS_ABOVE := 200.0
## Drawn over the town, and under the lamps, the Halloween decorations and the fireworks.
const _OVER := 88
const _STEP := 0.2

## The colors of each hour: how much they replace the painted sky, straight up, the horizon,
## the clouds, the town, and the stars.
const _HOURS: Array[Dictionary] = [
	{"at": 0.0, "mix": 1.0, "top": Color(0.035, 0.06, 0.24), "low": Color(0.16, 0.24, 0.55), "cloud": Color(0.36, 0.43, 0.74), "town": Color(0.46, 0.54, 0.86), "stars": 1.0},
	{"at": 4.4, "mix": 1.0, "top": Color(0.045, 0.07, 0.26), "low": Color(0.2, 0.25, 0.56), "cloud": Color(0.38, 0.43, 0.74), "town": Color(0.47, 0.54, 0.86), "stars": 1.0},
	{"at": 5.3, "mix": 1.0, "top": Color(0.13, 0.18, 0.46), "low": Color(0.72, 0.44, 0.6), "cloud": Color(0.66, 0.5, 0.74), "town": Color(0.66, 0.64, 0.86), "stars": 0.4},
	{"at": 6.1, "mix": 1.0, "top": Color(0.3, 0.47, 0.8), "low": Color(1.0, 0.66, 0.46), "cloud": Color(1.0, 0.78, 0.74), "town": Color(0.92, 0.82, 0.82), "stars": 0.0},
	{"at": 7.0, "mix": 0.6, "top": Color(0.3, 0.6, 0.94), "low": Color(1.0, 0.88, 0.66), "cloud": Color(1.0, 0.94, 0.86), "town": Color(1.0, 0.95, 0.88), "stars": 0.0},
	{"at": 8.6, "mix": 0.0, "top": Color(0.3, 0.6, 0.94), "low": Color(0.8, 0.9, 1.0), "cloud": Color.WHITE, "town": Color.WHITE, "stars": 0.0},
	{"at": 15.6, "mix": 0.0, "top": Color(0.3, 0.56, 0.9), "low": Color(1.0, 0.9, 0.66), "cloud": Color.WHITE, "town": Color.WHITE, "stars": 0.0},
	{"at": 17.0, "mix": 0.6, "top": Color(0.32, 0.5, 0.84), "low": Color(1.0, 0.8, 0.44), "cloud": Color(1.0, 0.9, 0.72), "town": Color(1.0, 0.93, 0.8), "stars": 0.0},
	{"at": 18.1, "mix": 1.0, "top": Color(0.36, 0.34, 0.68), "low": Color(1.0, 0.6, 0.34), "cloud": Color(1.0, 0.68, 0.54), "town": Color(0.98, 0.78, 0.68), "stars": 0.0},
	{"at": 19.0, "mix": 1.0, "top": Color(0.16, 0.15, 0.44), "low": Color(0.76, 0.34, 0.46), "cloud": Color(0.66, 0.44, 0.68), "town": Color(0.7, 0.62, 0.82), "stars": 0.35},
	{"at": 20.2, "mix": 1.0, "top": Color(0.035, 0.06, 0.24), "low": Color(0.16, 0.24, 0.55), "cloud": Color(0.36, 0.43, 0.74), "town": Color(0.46, 0.54, 0.86), "stars": 1.0},
	{"at": 24.0, "mix": 1.0, "top": Color(0.035, 0.06, 0.24), "low": Color(0.16, 0.24, 0.55), "cloud": Color(0.36, 0.43, 0.74), "town": Color(0.46, 0.54, 0.86), "stars": 1.0},
]

static var forced_hour := -1.0

var _sun: DirectionalLight3D
var _lights: Node3D
var _sheet: MeshInstance3D
var _paint: ShaderMaterial
var _kind := "tt"
var _cleared := true
var _fog_known := false
var _fog_sky := 1.0
var _fog_color := Color.WHITE
## The fog the place was made with: whether there is any, how thick, and where it begins and ends.
var _fog_made: Array = [false, 1.0, 10.0, 100.0]
var _fog_mode := Environment.FOG_MODE_EXPONENTIAL
var _show: Node3D
var _weather := ""
## How gray it is, and what was last painted.
var _wet := 0.0
var _painted_wet := 0.0
var _painted_weather := ""
var _ambient_known := false
var _ambient_energy := 1.0
var _wait := 0.0
var _painted_hour := -1.0
var _town := Color.WHITE
## How brightly the lamps burn, from 0 to 1.
var lamps := 0.0
## 0 at night, and over 0.46 when the lamps are out. -1 when there is no day and night here.
## The estates light their houses by it.
var _painted_day := -1.0


## Called every frame by a place that has day and night.
static func attend(host: Node3D) -> void:
	var cycle := host.get_node_or_null("DayCycle")
	if cycle == null:
		cycle = (load("res://scenes/sky/day_cycle.gd") as GDScript).new()
		cycle.name = "DayCycle"
		host.add_child(cycle)
	cycle.call("follow", host)


static func set_forced_hour(hour: float) -> void:
	forced_hour = hour


static func clock_hour() -> float:
	return forced_hour


## The hour of the day outside, from 0 to 24. ~settime replaces the clock.
static func hour_now() -> float:
	if forced_hour >= 0.0:
		return fposmod(forced_hour, 24.0)
	if _DISPLAY.sky_clock() == "real":
		var now := Time.get_time_dict_from_system()
		return float(now.get("hour", 12)) + float(now.get("minute", 0)) / 60.0 + float(now.get("second", 0)) / 3600.0
	var part := fposmod(ToonNet.now() - _DIAL_START, DAY_LONG) / DAY_LONG
	for mark in range(1, _DIAL.size()):
		if part <= _DIAL[mark].x:
			return fposmod(remap(part, _DIAL[mark - 1].x, _DIAL[mark].x, _DIAL[mark - 1].y, _DIAL[mark].y), 24.0)
	return 0.0


func follow(host: Node3D) -> void:
	# A district server draws nothing.
	if DisplayServer.get_name() == "headless":
		return
	_kind = str(host.get("sky_kind"))
	var timed := forced_hour >= 0.0 or _DISPLAY.day_cycle_on()
	var outdoor := _outdoor(host)
	var sort := _WEATHER.over(host) if outdoor else {"kind": "", "much": 0.0}
	_weather = String(sort["kind"])
	_wet = float(sort["much"])
	if not outdoor or (not timed and _wet <= 0.0):
		_rain_on("", 0.0)
		if not _cleared:
			_clear(host)
		return
	_cleared = false
	_wait -= get_process_delta_time()
	if _wait <= 0.0 or _painted_hour < 0.0:
		_wait = _STEP
		# With Always Day it is noon behind the clouds.
		var hour := hour_now() if timed else 12.0
		if absf(hour - _painted_hour) > 0.002 or absf(_wet - _painted_wet) > 0.004 or (_wet <= 0.0 and _painted_wet > 0.0) or _weather != _painted_weather:
			_painted_hour = hour
			_painted_wet = _wet
			_painted_weather = _weather
			_turn(host, 0.0 if _kind == "dl" else hour)
	_shade(host)
	_rain_on(_weather, _wet)


## Nothing falls inside the rooms of the Cog buildings, which hang over their streets.
func _rain_on(kind: String, much: float) -> void:
	if _show == null:
		if much <= 0.0:
			return
		_show = _WEATHER_SHOW.new()
		_show.name = "Weather"
		add_child(_show)
	var camera := get_viewport().get_camera_3d()
	var inside := camera != null and camera.global_position.y > _ROOMS_ABOVE
	_show.call("follow", camera, "" if inside else kind, much)


## The sky of an hour under clouds: gray, but never brighter than that hour is.
func _cloud_over(look: Dictionary) -> Dictionary:
	var town: Color = look["town"]
	var light := town.get_luminance()
	var gray := Color(0.52, 0.58, 0.66) if _weather == "rain" else Color(0.8, 0.84, 0.9)
	var under := gray * town * light
	var thick := _wet * (0.9 if _weather == "rain" else 0.8)
	var changed := look.duplicate()
	changed["mix"] = maxf(float(look["mix"]), thick)
	changed["top"] = (look["top"] as Color).lerp(under * 0.86, thick)
	changed["low"] = (look["low"] as Color).lerp(under * 1.16, thick)
	changed["cloud"] = (look["cloud"] as Color).lerp(under * 1.3, thick)
	changed["stars"] = float(look["stars"]) * (1.0 - _wet)
	var dull := Color(0.8, 0.86, 0.93) if _weather == "rain" else Color(0.93, 0.95, 0.98)
	changed["town"] = town.lerp(town * dull, _wet)
	return changed


func wake() -> void:
	_painted_hour = -1.0


func _outdoor(host: Node3D) -> bool:
	var path := host.scene_file_path
	if _kind == "cog" or path.contains("/interiors/") or path.contains("/cog_hq/"):
		return false
	return not _PLACES.is_house(path) and not path.ends_with("tutorial_zone.tscn")


## The two marks an hour is between, blended.
static func look_at_hour(hour: float) -> Dictionary:
	for mark in range(1, _HOURS.size()):
		var late := _HOURS[mark]
		if hour > float(late["at"]):
			continue
		var early := _HOURS[mark - 1]
		var part := smoothstep(float(early["at"]), float(late["at"]), hour)
		var look := {}
		for key: String in early:
			look[key] = lerp(early[key], late[key], part)
		return look
	return _HOURS[0]


func _turn(host: Node3D, hour: float) -> void:
	var look := look_at_hour(hour)
	if _wet > 0.0:
		look = _cloud_over(look)
	lamps = smoothstep(17.7, 19.0, hour) if hour > 12.0 else 1.0 - smoothstep(5.2, 6.3, hour)
	_painted_day = (1.0 - lamps) * 0.46
	_town = look["town"]
	if _kind == "dl":
		# It was painted as night already, so the town only sinks a little.
		_town = Color(0.8, 0.82, 0.94)
	elif _kind == "br":
		# Snow gives back what light there is.
		_town = _town.lerp(Color.WHITE, 0.16)
	if host.has_meta("night_town"):
		# Nobody should have to guess where a race turns.
		_town = _town.lerp(Color.WHITE, 0.24)
	_turn_sky(host, hour, look)
	_turn_sun(host, hour)
	_turn_air(host, look)


func _turn_sky(host: Node3D, hour: float, look: Dictionary) -> void:
	var sky := host.get_node_or_null("ToontownSky")
	if sky == null or not sky.has_method("set_hour"):
		return
	var blend := float(look["mix"])
	var sun_up := sin((hour - 6.0) / 12.0 * PI)
	var sun := smoothstep(-0.24, -0.05, sun_up)
	var clear := 1.0
	match str(sky.get("kind")):
		"mm":
			# The sunset there is the painted one. Only the night is new.
			blend = 1.0 - smoothstep(4.6, 6.2, hour) if hour < 12.0 else smoothstep(18.4, 20.0, hour)
			clear = blend
			blend = maxf(blend, _wet * 0.8)
			sun = 0.0
		"br":
			clear = 0.75
			sun *= 0.35
		"dl":
			blend = 0.0
			clear = 0.6
			sun = 0.0
	clear *= 1.0 - _wet
	sun *= 1.0 - _wet
	var moon_part := fposmod(hour - 18.6, 24.0) / 10.6
	var moon := 0.0
	if moon_part < 1.0:
		moon = smoothstep(0.0, 0.1, moon_part) * smoothstep(1.0, 0.9, moon_part)
	var moon_way := _way(moon_part, 34.0, -0.5)
	if _kind == "dl":
		moon = 1.0
		moon_way = _way(0.4, 34.0, -0.5)
	var town := _town
	sky.call("set_hour", {
		"hour_mix": blend,
		"hour_top": look["top"],
		"hour_low": look["low"],
		"hour_cloud": Color.WHITE.lerp(look["cloud"], minf(blend * 1.6, 1.0)),
		"hour_land": town,
		"star_glow": float(look["stars"]) * clear,
		"sun_way": _way((hour - 6.0) / 12.0, 64.0, 0.35),
		"sun_glow": sun,
		"sun_shine": Color(1.0, 0.93, 0.7).lerp(Color(1.0, 0.7, 0.34), 1.0 - smoothstep(0.0, 0.5, sun_up)),
		"moon_way": moon_way,
		"moon_glow": moon * (1.0 - _wet),
	})


## Where something that rises in the east and sets in the west is, part of the way over.
static func _way(part: float, top: float, lean: float) -> Vector3:
	var turn := PI * part
	var high := deg_to_rad(top) * sin(turn)
	var around := lerpf(PI * 0.12, PI * 0.88, clampf(part, -0.2, 1.2)) + PI
	return Vector3(cos(around) * cos(high), sin(high), (sin(around) + lean) * cos(high)).normalized()


## Soft shadows from the sun. What light it adds is taken off the light all around, so a wall in
## the sun is as bright as it was painted.
func _turn_sun(host: Node3D, hour: float) -> void:
	if _sun == null:
		_sun = DirectionalLight3D.new()
		_sun.name = "DaySun"
		_sun.shadow_blur = 1.6
		_sun.light_angular_distance = 0.5
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_max_distance = 90.0
		_sun.directional_shadow_blend_splits = true
		_sun.directional_shadow_fade_start = 0.75
		_sun.shadow_bias = 0.06
		_sun.light_specular = 0.0
		host.add_child(_sun)
	var high := sin((hour - 6.0) / 12.0 * PI)
	var strong := smoothstep(0.02, 0.3, high) * (0.0 if _kind == "dl" else 0.6 if _kind == "br" else 1.0) * (1.0 - _wet)
	# The race tracks have a sun of their own.
	_sun.visible = strong > 0.01 and _DISPLAY.shadows_on() and not host.has_meta("night_town")
	_sun.light_energy = 0.14 * strong
	_sun.shadow_enabled = _sun.visible
	if _sun.visible:
		# Never so low that a shadow runs right across the playground.
		var way := _way((hour - 6.0) / 12.0, 64.0, 0.35)
		way.y = maxf(way.y, 0.42)
		_sun.look_at_from_position(Vector3.ZERO, -way.normalized(), Vector3.UP)


func _turn_air(host: Node3D, look: Dictionary) -> void:
	var world := host.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null or world.environment == null:
		return
	var env := world.environment
	if not _fog_known:
		_fog_sky = env.fog_sky_affect
		_fog_color = env.fog_light_color
		_fog_made = [env.fog_enabled, env.fog_density, env.fog_depth_begin, env.fog_depth_end]
		_fog_mode = env.fog_mode
		_fog_known = true
	if not _ambient_known:
		_ambient_energy = env.ambient_light_energy
		_ambient_known = true
	# White haze would hide the colors of the evening.
	env.fog_sky_affect = _fog_sky * (1.0 - 0.93 * float(look["mix"]))
	_mist(env)
	env.fog_light_color = _fog_color.lerp(look["low"], 0.55 * float(look["mix"]))
	if _wet > 0.0:
		env.fog_light_color = env.fog_light_color.lerp(Color(0.68, 0.74, 0.82) if _weather == "rain" else Color(0.86, 0.9, 0.95), _wet)
	env.ambient_light_energy = _ambient_energy * (1.0 - (_sun.light_energy * 0.85 if _sun != null and _sun.visible else 0.0))


## Fog hides what is far away. Rain and snow do it a little.
func _mist(env: Environment) -> void:
	if _wet <= 0.0:
		if env.fog_enabled != bool(_fog_made[0]) or env.fog_mode != _fog_mode or env.fog_depth_end != float(_fog_made[3]):
			_unmist(env)
		return
	var had := bool(_fog_made[0])
	var end := 130.0 if _weather == "fog" else 340.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = lerpf(float(_fog_made[1]) if had else 0.0, 0.94 if _weather == "fog" else 0.62, _wet)
	env.fog_depth_begin = 4.0
	env.fog_depth_end = lerpf(float(_fog_made[3]) if had else 400.0, end, _wet)


func _unmist(env: Environment) -> void:
	env.fog_enabled = bool(_fog_made[0])
	env.fog_mode = _fog_mode
	env.fog_density = float(_fog_made[1])
	env.fog_depth_begin = float(_fog_made[2])
	env.fog_depth_end = float(_fog_made[3])


## The sheet over the town. A firework show and the Halloween night bring darkness of their own,
## and two at once would be nearly black, so this one gives way by just that much.
func _shade(host: Node3D) -> void:
	if _sheet == null:
		_paint = ShaderMaterial.new()
		_paint.shader = _TINT
		_paint.render_priority = _OVER
		var card := QuadMesh.new()
		card.size = Vector2.ONE
		_sheet = MeshInstance3D.new()
		_sheet.name = "TownLight"
		_sheet.mesh = card
		_sheet.material_override = _paint
		_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sheet.extra_cull_margin = 16384.0
		host.add_child(_sheet)
		_lights = _LIGHTS.new()
		_lights.name = "NightLights"
		host.add_child(_lights)
	var camera := get_viewport().get_camera_3d()
	var indoors := camera != null and camera.global_position.y > _ROOMS_ABOVE
	var town := _town
	for other in [_dark_of(_FIREWORK_SHOW.playing(host), "_dusk", "_dusk_view"), _dark_of(host.get_node_or_null("HalloweenNight"), "_tint", "_view")]:
		var dark: Vector3 = other
		town = Color(minf(town.r / maxf(dark.x, 0.05), 1.0), minf(town.g / maxf(dark.y, 0.05), 1.0), minf(town.b / maxf(dark.z, 0.05), 1.0))
	_sheet.visible = not indoors and (town.r < 0.998 or town.g < 0.998 or town.b < 0.998)
	if _sheet.visible:
		_paint.set_shader_parameter("tint", Vector3(town.r, town.g, town.b))
		_paint.set_shader_parameter("heaven", Vector3(town.r, town.g, town.b) if _kind == "dl" else Vector3.ONE)
	_lights.call("follow", host, camera, 0.0 if indoors else lamps, _paint, _kind)


static func _dark_of(node: Node, paint: String, view: String) -> Vector3:
	if node == null:
		return Vector3.ONE
	var sheet := node.get(paint) as ShaderMaterial
	var seen := node.get(view) as Node3D
	if sheet == null or seen == null or not seen.visible:
		return Vector3.ONE
	var tint: Variant = sheet.get_shader_parameter("tint")
	return tint if tint is Vector3 else Vector3.ONE


func _clear(host: Node) -> void:
	_cleared = true
	_painted_hour = -1.0
	_painted_day = -1.0
	lamps = 0.0
	if _sun != null:
		_sun.visible = false
	if _sheet != null:
		_sheet.visible = false
		_lights.call("put_out")
	var sky := host.get_node_or_null("ToontownSky")
	if sky != null and sky.has_method("set_hour"):
		sky.call("set_hour", {"hour_mix": 0.0, "hour_cloud": Color.WHITE, "hour_land": Color.WHITE, "star_glow": 0.0, "sun_glow": 0.0, "moon_glow": 0.0})
	var world := host.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		if _fog_known:
			world.environment.fog_sky_affect = _fog_sky
			world.environment.fog_light_color = _fog_color
			_unmist(world.environment)
		if _ambient_known:
			world.environment.ambient_light_energy = _ambient_energy
