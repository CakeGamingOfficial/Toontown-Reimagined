extends Node3D

## Every firework show from the original game. July 4, the party summer show, New Year and
## the combo show come from FireworkShow.py: each shell rises on its original velocity, then
## bursts with the card textures from the firework models. The twelve older shows, one Summer
## and one New Year for each playground, come from FireworkShows.py. "july4_1" is the first.
##
## Sparks, comets and stars are drawn by the shaders beside this. All they need is their age,
## so a Toon who walks in halfway through sees the same sky as everyone else.

const _DATA := "res://scenes/effects/firework_shows.json"

const _STARS := preload("res://assets/effects/fireworks/tt_t_efx_ext_fireworkStars_01.png")
const _STARS2 := preload("res://assets/effects/fireworks/tt_t_efx_ext_fireworkStars_02.png")
const _RAYS := preload("res://assets/effects/fireworks/tt_t_efx_ext_fireworkRays.png")
const _BURST_A := preload("res://assets/effects/fireworks/tt_t_efx_ext_fireworkBurst_01.png")
const _BURST_B := preload("res://assets/effects/fireworks/tt_t_efx_ext_fireworkBurst_02.png")
const _GLOW := preload("res://assets/effects/fireworks/tt_t_efx_ext_particleWhiteGlow.png")
const _BLAST := preload("res://assets/effects/fireworks/tt_t_efx_ext_particleBlast.png")
const _SPARKLE := preload("res://assets/effects/fireworks/tt_t_efx_ext_particleSparkle.png")
const _SHARP := preload("res://assets/effects/fireworks/tt_t_efx_ext_particleSpark_sharp.png")
const _SOFT := preload("res://assets/effects/fireworks/tt_t_efx_ext_particleSpark_soft.png")
const _PARTICLE_STARS := preload("res://assets/effects/fireworks/tt_t_efx_ext_particleStars.png")
const _ICECREAM := preload("res://assets/effects/fireworks/icecream.png")
const _SHAPES := preload("res://scenes/effects/firework_shapes.gd")
const _BURST_SHADER := preload("res://scenes/effects/firework_burst.gdshader")
const _COMET_SHADER := preload("res://scenes/effects/firework_comet.gdshader")
const _DUSK_SHADER := preload("res://scenes/effects/firework_dusk.gdshader")
const _STAR_SHADER := preload("res://scenes/effects/firework_stars.gdshader")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")

const _WHISTLE := [
	preload("res://assets/effects/fireworks/firework_whistle_01.ogg"),
	preload("res://assets/effects/fireworks/firework_whistle_02.ogg"),
]
const _BURST_SFX := [
	preload("res://assets/effects/fireworks/firework_explosion_01.ogg"),
	preload("res://assets/effects/fireworks/firework_explosion_02.ogg"),
	preload("res://assets/effects/fireworks/firework_explosion_03.ogg"),
	preload("res://assets/effects/fireworks/firework_distance_01.ogg"),
	preload("res://assets/effects/fireworks/firework_distance_02.ogg"),
	preload("res://assets/effects/fireworks/firework_distance_03.ogg"),
]
const _MUSIC := {
	"july4": preload("res://assets/effects/fireworks/tt_party2.ogg"),
	"summer": preload("res://assets/effects/fireworks/tt_summer.ogg"),
	"newyear": preload("res://assets/effects/fireworks/tt_s_ara_gen_fireworks_auldLangSyne.ogg"),
	"combo": preload("res://assets/effects/fireworks/tt_party2.ogg"),
	"july4_": preload("res://assets/effects/fireworks/firework_music.ogg"),
	"newyear_": preload("res://assets/effects/fireworks/new_years_fireworks_music.ogg"),
}
## The older shows, in the order the original kept its playgrounds.
const _HOMES: Dictionary[String, int] = {
	"toontown_central.tscn": 1, "daisy_gardens.tscn": 2, "donalds_dock.tscn": 3,
	"minnies_melodyland.tscn": 4, "the_burrrgh.tscn": 5, "donalds_dreamland.tscn": 6,
}
## Fireworks.py's own colors, and the pictures its sprite bursts showed.
const _CLASSIC: Array[Color] = [
	Color(1, 1, 1), Color(1, 0.2, 0.2), Color(0.2, 0.2, 1), Color(1, 1, 0.2), Color(0.2, 1, 0.2),
	Color(1, 0.5, 0.5), Color(1, 0.1, 1), Color(0.2, 1, 1), Color(0.9, 0.6, 0.4),
]
## A picture has to hang still long enough to be read.
const _HOLD := {"drag": 5.5, "fall": 1.6, "life": 3.6, "streak": 0.03, "size": 1.25, "twinkle": 0.6}
const _PICTURES: PackedStringArray = ["snowflake", "note", "flower", "icecream"]
## Kinds of our own, past the original's. A picture shell carries "shape".
const _ROCKET := 20
const _CIRCLE := 21
const _HOOP := 22
const _PICTURE := 23
const _POP := 24
## How dark the world gets, and how much of a burst's light lands on it. A burst never
## brightens the ground by more than this, however many go off, so it glows and never strobes.
const _DUSK := Color(0.36, 0.41, 0.66)
const _FLASH := 0.4
## Everything in the show is drawn after the night tint.
const _OVER := 110
const _FINALE := 8.8
const _ROCKET_DATA := "res://scenes/effects/rocket_launch.json"
const _ROCKET_SFX := preload("res://assets/effects/fireworks/rocket_launch.ogg")
const _FIREBALL := preload("res://assets/effects/fireworks/tt_m_efx_fireball.png")
const _SMOKE_TEX := preload("res://assets/effects/fireworks/tt_m_efx_smoke.png")
const _PALETTE: Array[Color] = [
	Color(1, 1, 1, 1),
	Color(1, 0.1, 0.1, 1),
	Color(0.1, 1, 0.1, 1),
	Color(0.3, 1, 0.3, 1),
	Color(0.2, 0.2, 1, 1),
	Color(1, 1, 0.1, 1),
	Color(1, 0.5, 0.1, 1),
	Color(1, 0.1, 1, 1),
	Color(0.1, 1, 1, 1),
	Color(0.1, 0.5, 1, 1),
]
const _TRAILS: Array[Vector3] = [
	Vector3(120, 120, 100),
	Vector3(120, -120, 100),
	Vector3(-120, 120, 100),
	Vector3(-120, -120, 100),
]

var _plan: Array[Dictionary] = []
var _live: Array[Dictionary] = []
var _pieces: Array[Dictionary] = []
var _dice := RandomNumberGenerator.new()
var _dusk: ShaderMaterial
var _dusk_view: MeshInstance3D
var _flash := 0.0
var _flash_color := Color.WHITE
var _stars: ShaderMaterial
var _world: Environment
var _fog_light := 1.0
var _booms := 0
var _next := 0
var _clock := 0.0
var _end := 8.0
var _restore_at := 6.0
var _show := "summer"
var _music: AudioStreamPlayer
var _hood: AudioStreamPlayer
var _started := false
var _announced := false
var _ended := false
var _replaced := false
var _night_sent := -1.0
var _quad: QuadMesh
var _delay := 0.0
var _rocket_frames := PackedFloat32Array()
var _rockets: Array[Dictionary] = []
var _rocket_hunt := 0
var _rocket_sound := false


func setup(show_name: String, at: int, delay: float) -> void:
	_show = _canonical(show_name)
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE
	_place()
	# The host's clock, and dice that everyone rolls the same.
	_clock = ToonNet.now() - float(at) - delay
	_dice.seed = hash("%s:%d" % [_show, at])
	_ready_world()
	_delay = delay
	if delay > 0.0:
		_arm_rockets()
		_step_rockets()
	if not _load():
		queue_free()
		return
	if _clock > _end:
		queue_free()
		return
	_hood = _music_player()
	if _hood != null:
		_hood.stream_paused = true


func takeover() -> void:
	_replaced = true
	_light_world(1.0)
	name = "FireworkShowDone"
	queue_free()


func _exit_tree() -> void:
	_drop_rocket()
	if _replaced:
		return
	_set_night(1.0)
	_light_world(1.0)
	# The day cycle only paints when the hour moves, so ask it to put its own light back.
	var day: Variant = get_parent().get("_day") if get_parent() != null else null
	if day is Node and (day as Node).has_method("wake"):
		(day as Node).call("wake")
	if _music != null:
		_music.stop()
	if _hood != null and is_instance_valid(_hood):
		_hood.stream_paused = false


func _process(delta: float) -> void:
	_clock += delta
	_step_rockets()
	_night()
	if _clock >= 0.0 and not _announced:
		_announced = true
		_say(_opening())
		_say(_instructions())
	if _clock >= 2.0 and not _started:
		_started = true
		_begin_music()
	while _next < _plan.size() and float(_plan[_next]["time"]) <= _clock:
		_launch(_plan[_next])
		_next += 1
	_step_shells()
	_step_pieces()
	_flash = maxf(_flash - delta * 1.4, 0.0)
	if _clock >= _restore_at and not _ended:
		_ended = true
		_say(_closing())
		if _music != null:
			_music.stop()
		if _hood != null and is_instance_valid(_hood):
			_hood.stream_paused = false
			_hood = null
	if _clock > _end:
		queue_free()


func _canonical(show_name: String) -> String:
	match show_name:
		"party":
			return "july4"
		"newyears":
			return "newyear"
		"july4", "summer", "newyear", "combo":
			return show_name
	if show_name.get_slice("_", 0) in ["july4", "newyear"] and int(show_name.get_slice("_", 1)) in range(1, 7):
		return show_name
	return "summer"


func _load() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_DATA))
	if not (parsed is Dictionary) or not (parsed as Dictionary).has(_show):
		return false
	var book: Dictionary = (parsed as Dictionary)[_show]
	if book.has("shots"):
		_load_classic(book["shots"])
		return not _plan.is_empty()
	var shells: Array = book["shells"]
	var sections: Array = book["sections"]
	var cursor := 0.0
	var delay_sum := 0.0
	for section in sections:
		var bounds: Array = section
		var start := clampi(int(bounds[0]), 0, shells.size())
		var finish := clampi(int(bounds[1]), start, shells.size())
		var local := 2.0
		for index in range(start, finish):
			var row: Array = shells[index]
			_schedule(cursor + local + 2.0, row)
			var gap := float(row[7])
			local += gap
			delay_sum += gap
		cursor += local - 2.0
	_finish(2.0 + delay_sum)
	_plan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["time"]) < float(b["time"]))
	return not _plan.is_empty()


## One of the older shows. Its rockets only fly, and its bursts are timed to go off on top.
func _load_classic(shots: Array) -> void:
	var last := 0.0
	for row: Array in shots:
		var time := 4.0 + float(row[0])
		var style := int(row[1])
		var amp := float(row[4])
		var spot := Vector3(float(row[5]), float(row[6]), maxf(48.0 + float(row[7]) * 0.7, 52.0 if style in [2, 3, 6] else 36.0))
		var first := _CLASSIC[int(row[2])]
		var second := _CLASSIC[int(row[3])]
		last = time
		match style:
			1:
				_push(time, _ROCKET, Vector3(0.0, 0.0, 17.0 * amp / 2.0), spot, 1.0, first, second, 2.0, 0.0)
			5:
				_push(time, _POP, Vector3.ZERO, spot, 1.0, first, second, 0.0, 0.0)
			6:
				_push(time, _PICTURE, Vector3.ZERO, spot, clampf(16.0 + amp * 0.6, 20.0, 42.0), first, first, 0.0, 0.0, _PICTURES[mini(int(row[3]), 3)])
			2:
				_push(time, _HOOP, Vector3.ZERO, spot, clampf(14.0 + amp * 2.0, 18.0, 50.0), first, second, 0.0, 0.0)
			_:
				var wide := amp * (1.5 if style == 3 else (0.5 if style == 4 else 1.0))
				_push(time, _CIRCLE, Vector3.ZERO, spot, clampf(12.0 + wide * 2.6, 14.0, 62.0), first, second, 0.0, 0.0)
	_finish(last + 1.0)
	_plan.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["time"]) < float(b["time"]))


## Ours, after the original's last shell: a fan of quick shells, then a picture in sparks.
func _finish(from: float) -> void:
	var newyear := _show.begins_with("newyear")
	var colors: Array[Color] = [Color(1.0, 0.25, 0.2), Color(1.0, 0.95, 0.85), Color(0.3, 0.45, 1.0)]
	if newyear:
		colors = [Color(1.0, 0.8, 0.3), Color(0.9, 0.95, 1.0), Color(0.75, 0.4, 1.0)]
	elif _show != "july4" and not _show.begins_with("july4_"):
		colors = [Color(1.0, 0.45, 0.75), Color(1.0, 0.85, 0.3), Color(0.35, 0.9, 0.9)]
	for index: int in 15:
		var side := float((index * 7) % 15 - 7) / 7.0
		var kind := [4, 2, 10][index % 3] as int
		var rise := Vector3(side * 34.0, 0.0, _dice.randf_range(74.0, 100.0))
		_push(from + float(index) * 0.17, kind, rise, Vector3(side * 28.0, 0.0, 0.0), 1.15, colors[index % 3], colors[(index + 1) % 3], 1.4, 1.0)
	var at := from + 5.2
	if newyear:
		var today := ToonNet.clock()
		var year := int(today.get("year", 2027)) + (1 if int(today.get("month", 1)) == 12 else 0)
		_push(at, _PICTURE, Vector3.ZERO, Vector3(0.0, 0.0, 80.0), 46.0, colors[0], Color.WHITE, 0.0, 0.0, str(year))
	else:
		for index: int in 3:
			var spot := Vector3(float(index - 1) * 58.0, 0.0, 78.0 if index == 1 else 48.0)
			_push(at + 0.12 * float(index), _PICTURE, Vector3.ZERO, spot, 30.0 if index == 1 else 22.0, colors[index], colors[index], 0.0, 0.0, "star")
	_restore_at = from + _FINALE
	_end = _restore_at + 4.0


func _schedule(time: float, row: Array) -> void:
	var kind := int(row[0])
	var vel := _vec(row[1])
	var pos := _vec(row[2])
	var the_scale := _number(row[3], 1.0 + _dice.randf() * 0.5)
	var primary := _color(row[4])
	var secondary := _color(row[5])
	var trail := _number(row[6], _dice.randf_range(1.2, 2.0))
	if kind == 11:
		_push(time, 0, Vector3(0, 0, 80.0 * the_scale), pos, the_scale / 1.2, primary, secondary, 1.5, 1.0)
		_push(time, 0, Vector3(-25.0 * the_scale, 0, 115.0 * the_scale), pos, the_scale / 1.6, primary, secondary, 1.7, 1.0)
		_push(time, 0, Vector3(25.0 * the_scale, 0, 115.0 * the_scale), pos, the_scale / 1.6, primary, secondary, 1.7, 1.0)
		return
	if kind == 13:
		for stripe in range(4):
			var ink := Color(1, 0, 0, 1) if stripe % 2 == 0 else Color(1, 1, 1, 1)
			var shifted := pos + Vector3(-20.0 * the_scale + 10.0 * float(stripe) * the_scale, 0, 0)
			_push(time + 0.25 * float(stripe), 9, Vector3(-30.0 * the_scale, 0, 150.0 * the_scale - 20.0 * float(stripe)), shifted, the_scale * 3.0, ink, ink, 2.5, 1.0)
		_push(time + 1.5, 15, Vector3(20, 0, 90), pos, the_scale * 1.5, Color.WHITE, Color.WHITE, 1.25, 1.0)
		return
	_push(time, kind, vel, pos, the_scale, primary, secondary, trail, 1.0)


func _push(time: float, kind: int, vel: Vector3, pos: Vector3, the_scale: float, primary: Color, secondary: Color, trail: float, grav: float, shape := "") -> void:
	if time < _clock - 5.0:
		return
	_plan.append({
		"time": time,
		"kind": kind,
		"vel": _godot(vel),
		"start": _godot(pos),
		"scale": the_scale,
		"c1": primary,
		"c2": secondary,
		"burst": trail,
		"grav": grav,
		"shape": shape,
	})


func _launch(shell: Dictionary) -> void:
	var born: Dictionary = shell.duplicate()
	var age := maxf(0.0, _clock - float(shell["time"]))
	var burst := float(shell["burst"])
	if age > burst + 4.5:
		return
	born["boomed"] = false
	born["fx"] = float(shell["scale"]) / 7.0
	if burst > 0.0:
		_rise(born)
		if age < burst:
			_whistle()
	_live.append(born)


## The shell on its way up, with the sparks it leaves behind it.
func _rise(shell: Dictionary) -> void:
	var kind := int(shell["kind"])
	var primary: Color = shell["c1"]
	var secondary: Color = shell["c2"]
	var wide := 0.9
	var linger := 0.55
	if kind in [3, 4, 8]:
		linger = 0.45
		wide = 1.1
		secondary = primary
	elif kind == 9 or kind == 10:
		linger = 1.7
		wide = 1.5
	elif kind != _ROCKET:
		# Most shells climb in plain white, so the color is the surprise.
		primary = Color.WHITE
		secondary = Color(1.0, 0.75, 0.4)
	_comet(float(shell["time"]), shell["start"], shell["vel"], 32.0 * float(shell["grav"]), float(shell["burst"]), linger, wide, primary, secondary, kind == _ROCKET)


func _step_shells() -> void:
	for index: int in range(_live.size() - 1, -1, -1):
		var shell := _live[index]
		var burst := float(shell["burst"])
		if _clock - float(shell["time"]) < burst:
			continue
		_live.remove_at(index)
		# A long flight that never bursts, and the older rockets, just burn out.
		if int(shell["kind"]) == 9 or int(shell["kind"]) == _ROCKET:
			continue
		_boom(shell)


func _step_pieces() -> void:
	for index: int in range(_pieces.size() - 1, -1, -1):
		var piece := _pieces[index]
		if _clock >= float(piece["end"]):
			(piece["node"] as Node).queue_free()
			_pieces.remove_at(index)
			continue
		(piece["mat"] as ShaderMaterial).set_shader_parameter("age", _clock - float(piece["from"]))


func _boom(shell: Dictionary) -> void:
	var time := float(shell["time"]) + float(shell["burst"])
	var flown := float(shell["burst"])
	var vel: Vector3 = shell["vel"]
	var node := Node3D.new()
	node.position = (shell["start"] as Vector3) + vel * flown - Vector3(0.0, 16.0 * float(shell["grav"]) * flown * flown, 0.0)
	add_child(node)
	get_tree().create_timer(5.0).timeout.connect(node.queue_free)
	var kind := int(shell["kind"])
	var primary: Color = shell["c1"]
	var secondary: Color = shell["c2"]
	if kind >= _ROCKET:
		_boom_classic(node, shell, time)
		return
	var effect_scale := float(shell["fx"])
	var wide := 370.0 * effect_scale
	_burst_sound(wide)
	_shine(primary, wide)
	_smoke(node, primary, wide)
	_bloom(node, _GLOW, Color(primary, 0.55), 1200.0 * effect_scale, 3600.0 * effect_scale, 0.0, 0.5, 0.0)
	_bloom(node, _BLAST, Color.WHITE, 100.0 * effect_scale, 400.0 * effect_scale, 0.0, 0.15, 0.0)
	_bloom(node, _BLAST, primary, 250.0 * effect_scale, 1000.0 * effect_scale, 0.0, 0.3, 0.0)
	match kind:
		0:
			_bloom(node, _STARS, primary, 700.0 * effect_scale, 750.0 * effect_scale, 0.2, 1.25, 0.0)
			_bloom(node, _RAYS, primary, 100.0 * effect_scale, 700.0 * effect_scale, 0.0, 0.25, 0.0)
			_sparks(node, "ball", time, wide, primary, secondary, {})
		1:
			_bloom(node, _RAYS, primary, 75.0 * effect_scale, 525.0 * effect_scale, 0.0, 0.25, 0.0)
			_sparks(node, "wide", time, wide * 1.1, primary, secondary, {"twinkle": 0.9, "life": 2.4})
		2:
			_bloom(node, _RAYS, primary, 100.0 * effect_scale, 700.0 * effect_scale, 0.0, 0.25, 0.0)
			_sparks(node, "wide", time, wide * 1.1, primary, primary, {"life": 2.3})
			_sparks(node, "ball", time, wide * 0.5, secondary, Color.WHITE, {"twinkle": 1.0, "life": 2.6, "size": 1.1})
		15:
			_sparks(node, "ball", time, wide * 0.6, primary, Color(0.7, 0.8, 1.0), {"twinkle": 1.0, "life": 2.4})
		3, 4:
			_bloom(node, _BURST_A, primary, 200.0 * effect_scale, 700.0 * effect_scale, 0.0, 1.25, 0.0)
			_bloom(node, _BURST_B, primary, 250.0 * effect_scale, 720.0 * effect_scale, 0.0, 1.0, 0.0)
			# A chrysanthemum hangs in the air on long golden threads.
			_sparks(node, "wide", time, wide * 1.15, primary, secondary, {"streak": 0.4, "life": 3.0, "fall": 11.0, "size": 1.05})
			if kind == 4:
				_sparks(node, "ball", time + 0.12, wide * 0.45, secondary, Color.WHITE, {"twinkle": 1.0, "size": 1.1})
		5, 6:
			_bloom(node, _PARTICLE_STARS, primary, 50.0 * effect_scale, 75.0 * effect_scale, 0.0, 1.0, 0.0)
			var tilt := Basis.from_euler(Vector3(_dice.randf_range(0.9, 1.4), _dice.randf_range(-0.6, 0.6), 0.0))
			_sparks(node, "ring", time, wide * 1.15, primary, primary, {"fall": 3.0, "size": 1.2}, tilt)
			if kind == 6:
				_sparks(node, "ball", time, wide * 0.55, secondary, secondary, {"fall": 3.0})
		7:
			_bloom(node, _RAYS, primary, 100.0 * effect_scale, 700.0 * effect_scale, 0.0, 0.25, 0.0)
			_sparks(node, "ball", time, wide * 0.7, primary, Color(1.0, 0.9, 0.4), {"swirl": 5.0, "drag": 1.2, "life": 2.6, "streak": 0.16})
		8, 10:
			_explode_trails(node, primary, effect_scale, time)
			_sparks(node, "crown", time, wide * 0.8, primary, secondary, {"streak": 0.3, "fall": 12.0, "life": 2.4})
		14:
			_puff(node, _ICECREAM, Color.WHITE, 48, 3.25, 18.0 * effect_scale, 22.0 * effect_scale, 0.5 * 18.0 * effect_scale, 150.0 * effect_scale, -0.25, false)
			_sparks(node, "icecream", time, wide * 1.1, Color(1.0, 0.8, 0.55), Color(1.0, 0.65, 0.8), _HOLD)


## The older bursts. Their size is already the distance the sparks fly.
func _boom_classic(node: Node3D, shell: Dictionary, time: float) -> void:
	var wide := float(shell["scale"])
	var primary: Color = shell["c1"]
	var secondary: Color = shell["c2"]
	if int(shell["kind"]) == _POP:
		_burst_sound(12.0)
		_bloom(node, _BLAST, primary, 4.0, 16.0, 0.0, 0.2, 0.0)
		return
	_burst_sound(wide)
	_shine(primary, wide)
	_smoke(node, primary, wide)
	_bloom(node, _GLOW, Color(primary, 0.5), wide * 2.0, wide * 5.0, 0.0, 0.4, 0.0)
	_bloom(node, _RAYS, primary, wide * 0.3, wide * 1.8, 0.0, 0.25, 0.0)
	match int(shell["kind"]):
		_HOOP:
			var tilt := Basis.from_euler(Vector3(_dice.randf_range(-1.3, 1.3), _dice.randf_range(-1.0, 1.0), 0.0))
			_sparks(node, "ring", time, wide, primary, secondary, {"fall": 3.0, "size": 1.1}, tilt)
		_PICTURE:
			# Turned around, because the toons watch from behind the show's own front.
			_sparks(node, String(shell["shape"]), time, wide, primary, secondary, _HOLD, Basis(Vector3.UP, PI))
		_:
			_sparks(node, "ball" if wide < 34.0 else "wide", time, wide, primary, secondary, {"life": 2.0 if wide < 34.0 else 2.6, "twinkle": 0.8, "size": 1.0 if wide < 20.0 else 1.35})


func _explode_trails(node: Node3D, color: Color, effect_scale: float, time: float) -> void:
	for vel: Vector3 in _TRAILS:
		var jitter := Vector3(_dice.randf_range(-20, 20), _dice.randf_range(-20, 20), _dice.randf_range(0, 50))
		_comet(time, node.position, _godot((vel + jitter) * effect_scale), 19.2, 2.1, 1.5, 1.3, color, Color(1.0, 0.85, 0.5), false)


## One burst of sparks. `look` holds what differs from the shader's own settings.
func _sparks(node: Node3D, shape: String, time: float, wide: float, primary: Color, secondary: Color, look: Dictionary, turned := Basis.IDENTITY) -> void:
	var life := float(look.get("life", 2.0))
	var mat := ShaderMaterial.new()
	mat.shader = _BURST_SHADER
	mat.set_shader_parameter("radius", wide)
	mat.set_shader_parameter("first", primary)
	mat.set_shader_parameter("second", secondary)
	for part: String in look:
		mat.set_shader_parameter(part, look[part])
	var piece := _piece(shape, mat, time, life)
	piece.position = node.position
	piece.basis = turned


func _comet(time: float, from: Vector3, vel: Vector3, pull: float, burn: float, linger: float, wide: float, primary: Color, secondary: Color, eased: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = _COMET_SHADER
	mat.set_shader_parameter("speed", vel)
	mat.set_shader_parameter("pull", pull)
	mat.set_shader_parameter("burn", burn)
	mat.set_shader_parameter("linger", linger)
	mat.set_shader_parameter("size", wide)
	mat.set_shader_parameter("first", primary)
	mat.set_shader_parameter("second", secondary)
	mat.set_shader_parameter("eased", 1.0 if eased else 0.0)
	_piece("comet", mat, time, burn + linger).position = from


func _piece(shape: String, mat: ShaderMaterial, time: float, life: float) -> MeshInstance3D:
	mat.render_priority = _OVER
	mat.set_shader_parameter("age", _clock - time)
	var piece := MeshInstance3D.new()
	piece.mesh = _SHAPES.mesh(shape)
	piece.material_override = mat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	_pieces.append({"node": piece, "mat": mat, "from": time, "end": time + life})
	return piece


## A burst lights up the whole place for a moment, from where it went off.
func _shine(color: Color, wide: float) -> void:
	var more := clampf(wide / 60.0, 0.15, 1.0)
	_flash_color = color.lerp(Color.WHITE, 0.3) if _flash < 0.05 else _flash_color.lerp(color.lerp(Color.WHITE, 0.3), 0.5)
	_flash = minf(maxf(_flash, more), 1.0)


## The puff left behind once the sparks are gone, still a little lit by them.
func _smoke(node: Node3D, color: Color, wide: float) -> void:
	if wide < 24.0:
		return
	var puff := _sprite(node, _SMOKE_TEX, Color(color.lerp(Color(0.5, 0.52, 0.6), 0.75), 0.0), wide * 0.8)
	var mat := puff.material_override as StandardMaterial3D
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.render_priority = _OVER - 2
	var drift := create_tween()
	drift.tween_property(mat, "albedo_color:a", 0.13, 0.7)
	drift.parallel().tween_property(puff, "scale", Vector3.ONE * wide * 1.7, 4.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	drift.parallel().tween_property(puff, "position", Vector3(wide * 0.25, -wide * 0.12, 0.0), 4.2)
	drift.parallel().tween_property(mat, "albedo_color:a", 0.0, 3.4).set_delay(0.8)


func _sprite(parent: Node3D, tex: Texture2D, color: Color, size: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _quad
	mesh.material_override = _mat(tex, color)
	mesh.scale = Vector3.ONE * maxf(size, 0.01)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


func _bloom(parent: Node3D, tex: Texture2D, color: Color, start_size: float, end_size: float, fade_in: float, fade_out: float, delay: float) -> void:
	var mesh := _sprite(parent, tex, Color(color.r, color.g, color.b, 0.0), start_size)
	var mat := mesh.material_override as StandardMaterial3D
	if fade_in <= 0.0:
		mat.albedo_color = color
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	if fade_in > 0.0:
		tw.tween_property(mat, "albedo_color", color, fade_in)
	tw.parallel().tween_property(mesh, "scale", Vector3.ONE * end_size, maxf(fade_out, 0.05))
	tw.parallel().tween_property(mat, "albedo_color", Color(color.r, color.g, color.b, 0.0), maxf(fade_out, 0.05))
	tw.chain().tween_callback(mesh.queue_free)


func _puff(parent: Node3D, tex: Texture2D, color: Color, amount: int, life: float, speed_min: float, speed_max: float, size: float, radius: float, gravity: float, ring: bool) -> CPUParticles3D:
	var bits := CPUParticles3D.new()
	bits.mesh = _quad
	bits.material_override = _mat(tex, Color.WHITE)
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.amount = amount
	bits.lifetime = life
	bits.direction = Vector3.UP
	bits.spread = 180.0
	bits.initial_velocity_min = speed_min
	bits.initial_velocity_max = maxf(speed_max, speed_min + 0.1)
	bits.scale_amount_min = maxf(size, 0.05)
	bits.scale_amount_max = maxf(size, 0.05)
	bits.gravity = Vector3(0, gravity, 0)
	bits.color = color
	bits.emitting = true
	if ring:
		bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		bits.emission_ring_radius = radius
		bits.emission_ring_inner_radius = radius * 0.85
	else:
		bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		bits.emission_sphere_radius = radius
	parent.add_child(bits)
	return bits


func _mat(tex: Texture2D, color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = tex
	mat.albedo_color = color
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_fog = true
	mat.render_priority = _OVER
	return mat


func _whistle() -> void:
	var player := ToonAudio.effect_player()
	player.stream = _WHISTLE[randi() % _WHISTLE.size()]
	player.volume_db = linear_to_db(0.075)
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


## A big burst is louder and deeper. The boom comes a moment after the flash, as it does from
## far away.
func _burst_sound(wide: float) -> void:
	if _booms >= 10:
		return
	_booms += 1
	var player := ToonAudio.effect_player()
	player.stream = _BURST_SFX[randi() % _BURST_SFX.size()]
	player.volume_db = linear_to_db(clampf(0.3 + wide / 110.0, 0.35, 0.8))
	player.pitch_scale = clampf(1.25 - wide / 200.0, 0.88, 1.2) * randf_range(0.95, 1.05)
	add_child(player)
	player.finished.connect(func() -> void:
		_booms -= 1
		player.queue_free())
	get_tree().create_timer(0.14).timeout.connect(player.play)


func _begin_music() -> void:
	var stream: AudioStream = _MUSIC.get(_show if _MUSIC.has(_show) else _show.get_slice("_", 0) + "_")
	if stream == null:
		return
	_music = ToonAudio.music_player()
	_music.stream = stream
	_music.volume_db = linear_to_db(0.8)
	add_child(_music)
	_music.play(maxf(0.0, _clock - 2.0))


func _night() -> void:
	var amount := 1.0
	if _clock >= 0.0 and _clock < 2.5:
		amount = 1.0 - _clock / 2.5
	elif _clock >= 2.5 and _clock < _restore_at:
		amount = 0.0
	elif _clock >= _restore_at:
		amount = clampf((_clock - _restore_at) / 2.5, 0.0, 1.0)
	_set_night(amount)
	_light_world(amount)


## The place as it was, so the show can dim it and hand it back.
func _ready_world() -> void:
	var world := get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		_world = world.environment
		_fog_light = _world.fog_light_energy
	_dusk = ShaderMaterial.new()
	_dusk.shader = _DUSK_SHADER
	_dusk.render_priority = _OVER - 10
	_dusk_view = _everywhere("NightTint", _quad, _dusk)
	_stars = ShaderMaterial.new()
	_stars.shader = _STAR_SHADER
	_stars.render_priority = _OVER - 5
	_everywhere("NightStars", _SHAPES.mesh("stars"), _stars)


## Something that is always in view, wherever the camera looks.
func _everywhere(title: String, mesh: Mesh, mat: ShaderMaterial) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.name = title
	made.mesh = mesh
	made.material_override = mat
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.extra_cull_margin = 16384.0
	add_child(made)
	return made


## 1 is the place's own light and 0 is the middle of the show, plus whatever is bursting.
func _light_world(amount: float) -> void:
	var dark := 1.0 - amount
	var lit := _flash * _flash * _FLASH
	if _world != null:
		# Donald's Dock is hazy, and white haze would hide the whole sky.
		_world.fog_light_energy = _fog_light * lerpf(1.0, 0.3, dark)
	if _dusk != null:
		var tint := Color.WHITE.lerp(_DUSK + _flash_color * lit, dark)
		_dusk.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
		_dusk_view.visible = dark > 0.002
	if _stars != null:
		_stars.set_shader_parameter("shown", dark)


## Where to look: about the middle of the sky the shells fill.
func heart() -> Vector3:
	return global_position + Vector3.UP * 95.0


func _set_night(amount: float) -> void:
	if absf(amount - _night_sent) < 0.05 and amount > 0.02 and amount < 0.98:
		return
	_night_sent = amount
	var host := get_parent()
	if host == null:
		return
	var sky := host.get_node_or_null("ToontownSky")
	if sky != null and sky.has_method("set_night"):
		# Not all the way to black. A deep blue still shows the clouds and hills.
		sky.call("set_night", lerpf(0.4, 1.0, amount))


func _place() -> void:
	var host := get_parent()
	var file := ""
	if host != null:
		file = host.scene_file_path.get_file()
	var panda := Vector3(150, 0, 80)
	var party := false
	if file == "party_grounds.tscn":
		panda = Vector3(0, -400, 120)
		party = true
	elif file in ["the_burrrgh.tscn", "walrus_way.tscn", "sleet_street.tscn", "polar_place.tscn"]:
		panda = Vector3(-200, -60, 50)
	elif file in ["minnies_melodyland.tscn", "tenor_terrace.tscn", "alto_avenue.tscn", "baritone_boulevard.tscn"]:
		panda = Vector3(150, -25, 40)
	elif file in ["donalds_dreamland.tscn", "pajama_place.tscn", "lullaby_lane.tscn"]:
		panda = Vector3(-160, 0, 80)
	elif file in ["daisy_gardens.tscn", "elm_street.tscn", "maple_street.tscn", "oak_street.tscn"]:
		panda = Vector3(-80, -50, 60)
	elif file in ["donalds_dock.tscn", "lighthouse_lane.tscn", "seaweed_street.tscn", "barnacle_boulevard.tscn", "driftwood_drive.tscn"]:
		panda = Vector3(150, 0, 50)
	elif file == "goofy_speedway.tscn":
		panda = Vector3(60, -350, 80)
	elif file == "acorn_acres.tscn":
		panda = Vector3(-450, -80, 140)
	if not party:
		# A little farther off and lower than the original stood them, so a whole show fits in
		# one look up from the middle of the playground.
		panda = Vector3(panda.x, panda.y, 0.0).normalized() * maxf(Vector2(panda.x, panda.y).length(), 190.0) + Vector3(0.0, 0.0, 145.0 if file == "acorn_acres.tscn" else 25.0)
	var placed := _godot(panda)
	position = placed
	if party:
		scale = Vector3.ONE * 1.8
	# Straight up is up. Only the way it faces follows where it stands.
	var away := Vector3(placed.x, 0.0, placed.z).normalized()
	if away.length_squared() < 0.001:
		away = Vector3(0, 0, 1)
	var side := Vector3.UP.cross(away)
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized()
	basis = Basis(side, away.cross(side).normalized(), away)


func _opening() -> String:
	match _show.get_slice("_", 0):
		"july4":
			return "Toon HQ: Welcome to summer fireworks! Enjoy the show!"
		"newyear":
			return "Toon HQ: Happy New Year! Enjoy the fireworks show!"
		"combo":
			return "Toon HQ: Enjoy lots of Laffs with Toon fireworks!"
		_:
			return "Party fireworks are about to start! Enjoy the show!"


func _closing() -> String:
	match _show.get_slice("_", 0):
		"july4":
			return "Toon HQ: Hope you enjoyed the show! Have a great summer!"
		"newyear":
			return "Toon HQ: Hope you enjoyed the show! Happy New Year!"
		"combo":
			return "Toon HQ: Thank you, Toons! Hope you enjoyed the show!"
		_:
			return "Hope you enjoyed the show!"


## Names whatever Look Up is set to right now, on the keyboard or else on the controller.
func _instructions() -> String:
	var who := "" if _show == "summer" else "Toon HQ: "
	var key := Keybinds.label("look_up")
	if key == "" and Keybinds.pad_label("look_up") != "None":
		key = Keybinds.pad_label("look_up")
	if key == "":
		return who + "Look up to see the show!"
	return who + "Hit the \"%s\" key to see the show!" % key


func _say(text: String) -> void:
	var chat := get_tree().root.find_child("SpeedChat", true, false)
	if chat != null and chat.has_method("alert"):
		chat.call("alert", text)


func _music_player() -> AudioStreamPlayer:
	var host := get_parent()
	if host == null:
		return null
	var music := host.get_node_or_null("NeighborhoodMusic") as AudioStreamPlayer
	if music == null:
		music = host.get_node_or_null("PlaygroundMusic") as AudioStreamPlayer
	return music


## One show node per playground. The token keeps a relayed copy from starting twice.
static func present(host: Node, show_name: String, at: int = -1, delay: float = 0.0) -> void:
	if host == null:
		return
	if at < 0:
		at = int(ToonNet.now())
	var token := "%s:%d:%.1f" % [show_name, at, delay]
	if String(host.get_meta("dev_show", "")) == token and host.get_node_or_null("FireworkShow") != null:
		return
	host.set_meta("dev_show", token)
	host.set_meta("show_at", at)
	var existing := host.get_node_or_null("FireworkShow")
	if existing != null and existing.has_method("takeover"):
		existing.call("takeover")
	var the_show := (load("res://scenes/effects/firework_show.gd") as GDScript).new() as Node
	the_show.name = "FireworkShow"
	host.add_child(the_show)
	the_show.call("setup", show_name, at, delay)


## dev:fireworks is the shared record. A party launch stays on the party grounds.
## ~fireworks plays in the playground it was started in, or in every playground
## when the word was "all".
static func follow(host: Node) -> void:
	if host == null:
		return
	if _playground_file(host.scene_file_path.get_file()):
		_watch_holiday(host)
	var state: Dictionary = ToonNet.latest("dev:fireworks")
	var the_show := String(state.get("show", ""))
	if the_show == "":
		return
	var here := host.scene_file_path.get_file()
	var delay := float(state.get("delay", 0.0))
	if delay > 0.0:
		if here != "party_grounds.tscn":
			return
	else:
		var hood := String(state.get("hood", ""))
		var there := String(state.get("scene", ""))
		if hood == "all":
			if not _playground_file(here):
				return
		elif there != "" and there != here:
			return
	# A later show, like the one on the hour, has taken this one's place.
	var at := int(state.get("at", 0))
	if int(host.get_meta("show_at", 0)) > at:
		return
	present(host, the_show, at, delay)


## The show that is up in this place right now, or null.
static func playing(host: Node) -> Node3D:
	return host.get_node_or_null("FireworkShow") as Node3D if host != null else null


## In firework season there is a show in every playground at the top of each hour. It is
## worked out from the host's clock, so nobody has to send it and everyone sees the same one.
static func _watch_holiday(host: Node) -> void:
	var second := int(ToonNet.now())
	if int(host.get_meta("show_look", 0)) == second:
		return
	host.set_meta("show_look", second)
	var season := _HOLIDAYS.firework_season()
	if season == "":
		return
	var clock := ToonNet.clock()
	var past := int(clock.get("minute", 0)) * 60 + int(clock.get("second", 0))
	if past >= 3540 and int(host.get_meta("show_soon", -1)) != int(clock.get("hour", 0)):
		host.set_meta("show_soon", int(clock.get("hour", 0)))
		var chat := host.get_tree().root.find_child("SpeedChat", true, false)
		if chat != null and chat.has_method("alert"):
			chat.call("alert", "Toon HQ: The fireworks start in one minute! Find a good spot!")
	var at := second - past
	if past > 110 or int(host.get_meta("show_at", 0)) >= at:
		return
	present(host, _show_of_the_hour(host, season, int(clock.get("hour", 0))), at)


## The big show, then this playground's own older one, then one from another playground.
static func _show_of_the_hour(host: Node, season: String, hour: int) -> String:
	match hour % 4:
		0:
			return season
		2:
			return "combo" if season == "july4" else season
		3:
			return "%s_%d" % [season, int(float(hour) / 4.0) % 6 + 1]
	return "%s_%d" % [season, _HOMES.get(host.scene_file_path.get_file(), hour % 6 + 1)]


static func _playground_file(file: String) -> bool:
	return file in [
		"toontown_central.tscn",
		"donalds_dock.tscn",
		"daisy_gardens.tscn",
		"minnies_melodyland.tscn",
		"the_burrrgh.tscn",
		"donalds_dreamland.tscn",
		"goofy_speedway.tscn",
		"acorn_acres.tscn",
		"acorn_oaks.tscn",
	]


func _vec(value: Variant) -> Vector3:
	if value is String:
		if String(value) == "rv":
			return Vector3(_dice.randi_range(-60, 60), _dice.randi_range(10, 30), _dice.randi_range(125, 150))
		return Vector3.ZERO
	if value is Array and (value as Array).size() >= 4:
		var row: Array = value
		return Vector3(float(row[1]), float(row[2]), float(row[3]))
	return Vector3.ZERO


func _color(value: Variant) -> Color:
	if value is String or ((value is int or value is float) and int(value) == -1):
		return _PALETTE[_dice.randi() % _PALETTE.size()]
	if value is Array and (value as Array).size() >= 5:
		var row: Array = value
		return Color(float(row[1]), float(row[2]), float(row[3]), float(row[4]))
	return Color.WHITE


func _number(value: Variant, rolled: float) -> float:
	if value is String:
		return rolled
	return float(value)


func _godot(panda: Vector3) -> Vector3:
	return Vector3(panda.x, panda.z, -panda.y)


## Party lever only. The launch plays on the pad while the show clock is still
## waiting out the original 5 second post-launch delay.
func _arm_rockets() -> void:
	if _rockets.size() > 0:
		return
	if _rocket_frames.is_empty():
		var file := FileAccess.open(_ROCKET_DATA, FileAccess.READ)
		if file == null:
			return
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if parsed is Dictionary:
			var rows: Variant = (parsed as Dictionary).get("frames", [])
			if rows is Array:
				_rocket_frames = PackedFloat32Array(rows)
	if _rocket_frames.size() < 16:
		return
	var host := get_parent()
	if host == null:
		return
	for node in host.find_children("joint1", "Node3D", true, false):
		var joint := node as Node3D
		if joint == null or not _is_rocket_joint(joint):
			continue
		var rocket := joint.get_parent() as Node3D
		if rocket == null:
			continue
		_rockets.append({
			"joint": joint,
			"rocket": rocket,
			"locator": _rocket_locator(joint),
			"lit": false,
			"fire": null,
			"smoke": null,
		})


func _is_rocket_joint(joint: Node3D) -> bool:
	var here: Node = joint
	while here != null:
		if String(here.name).contains("rocket_locator"):
			return true
		here = here.get_parent()
	return false


func _rocket_locator(joint: Node3D) -> Node3D:
	var here := joint.get_parent()
	while here != null:
		if String(here.name).contains("rocket_locator"):
			return here
		here = here.get_parent()
	return joint.get_parent()


func _step_rockets() -> void:
	if _delay <= 0.0:
		return
	if _rockets.is_empty():
		if _rocket_hunt < 120:
			_rocket_hunt += 1
			_arm_rockets()
		if _rockets.is_empty():
			return
	var t := _clock + _delay
	var flying := t < 8.0
	for item in _rockets:
		if not is_instance_valid(item["joint"]) or not is_instance_valid(item["rocket"]):
			continue
		var joint := item["joint"] as Node3D
		var rocket := item["rocket"] as Node3D
		if flying:
			_rocket_pose(joint, t)
			# Panda roll is around local Y, which this model still uses.
			rocket.basis = Basis(Vector3(0, 1, 0), deg_to_rad(_rocket_roll(t)))
			rocket.visible = true
			if t >= 2.0 and not bool(item["lit"]):
				item["lit"] = true
				_light_rocket(item)
		else:
			rocket.visible = false
			_quench_rocket(item)
	if flying and t >= 2.0 and not _rocket_sound:
		_rocket_sound = true
		_play_rocket_sound(t - 2.0)
	elif not flying:
		_rocket_sound = true


func _rocket_roll(t: float) -> float:
	if t <= 4.0:
		return 0.0
	if t >= 8.0:
		return -60.0
	return -60.0 * (t - 4.0) / 4.0


func _rocket_pose(joint: Node3D, t: float) -> void:
	var count := int(_rocket_frames.size() / 16)
	if count <= 0:
		return
	var frame := clampf(t * 24.0, 0.0, float(count - 1))
	var i0 := int(frame)
	var i1 := mini(i0 + 1, count - 1)
	joint.transform = _rocket_xf(i0).interpolate_with(_rocket_xf(i1), frame - float(i0))


func _rocket_xf(index: int) -> Transform3D:
	var o := index * 16
	var m := _rocket_frames
	return Transform3D(
		Vector3(m[o], m[o + 1], m[o + 2]),
		Vector3(m[o + 4], m[o + 5], m[o + 6]),
		Vector3(m[o + 8], m[o + 9], m[o + 10]),
		Vector3(m[o + 12], m[o + 13], m[o + 14])
	)


func _light_rocket(item: Dictionary) -> void:
	var joint := item["joint"] as Node3D
	var burned := maxf(_clock + _delay - 2.0, 0.0)
	var fire := CPUParticles3D.new()
	fire.name = "RocketFire"
	fire.local_coords = true
	fire.amount = 50
	fire.lifetime = 0.5
	fire.preprocess = minf(burned, 0.5)
	fire.explosiveness = 0.0
	fire.mesh = _quad
	fire.material_override = _rocket_mat(_FIREBALL, true)
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire.emission_box_extents = Vector3(0.5, 0.05, 0.05)
	fire.position = Vector3(0.5, 0.0, 0.0)
	fire.direction = Vector3(0, 0, -1)
	fire.spread = 25.0
	fire.initial_velocity_min = 0.2
	fire.initial_velocity_max = 1.0
	fire.gravity = Vector3(0, 0, -22.5)
	fire.scale_amount_min = 1.0
	fire.scale_amount_max = 4.0
	var fire_ramp := Gradient.new()
	fire_ramp.set_color(0, Color(1, 1, 1, 0.69))
	fire_ramp.set_color(1, Color(0.73, 0.40, 0.11, 0.0))
	fire.color_ramp = fire_ramp
	fire.visibility_aabb = AABB(Vector3(-8, -8, -16), Vector3(16, 16, 20))
	joint.add_child(fire)
	item["fire"] = fire
	var locator := item["locator"] as Node3D
	if locator == null:
		return
	var smoke := CPUParticles3D.new()
	smoke.name = "RocketSmoke"
	smoke.local_coords = true
	smoke.position = Vector3(0, 0, 16)
	smoke.scale = Vector3(2, 2, 3)
	smoke.amount = 40
	smoke.lifetime = 4.0
	smoke.preprocess = minf(burned, 4.0)
	smoke.explosiveness = 0.0
	smoke.mesh = _quad
	smoke.material_override = _rocket_mat(_SMOKE_TEX, false)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(1, 1, 0.15)
	smoke.direction = Vector3(0, 0, 1)
	smoke.spread = 180.0
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 2.4
	smoke.gravity = Vector3(0, 0, -2.5)
	smoke.scale_amount_min = 2.0
	smoke.scale_amount_max = 4.0
	var smoke_ramp := Gradient.new()
	smoke_ramp.set_color(0, Color(1, 1, 1, 0.0))
	smoke_ramp.add_point(0.15, Color(1, 1, 1, 0.47))
	smoke_ramp.set_color(1, Color(0.588, 0.588, 0.588, 0.0))
	smoke.color_ramp = smoke_ramp
	smoke.visibility_aabb = AABB(Vector3(-12, -12, -8), Vector3(24, 24, 24))
	locator.add_child(smoke)
	item["smoke"] = smoke


func _rocket_mat(tex: Texture2D, additive: bool) -> StandardMaterial3D:
	var mat := _mat(tex, Color.WHITE)
	if not additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	return mat


func _quench_rocket(item: Dictionary) -> void:
	# The flames and smoke can already be gone (freed) by the time this runs.
	if is_instance_valid(item["fire"]):
		var fire := item["fire"] as CPUParticles3D
		fire.emitting = false
		fire.queue_free()
	item["fire"] = null
	if not is_instance_valid(item["smoke"]):
		item["smoke"] = null
		return
	var smoke := item["smoke"] as CPUParticles3D
	if not smoke.emitting:
		return
	smoke.emitting = false
	var mat := smoke.material_override as StandardMaterial3D
	if mat == null:
		smoke.queue_free()
		return
	var fade := smoke.create_tween()
	fade.tween_property(mat, "albedo_color", Color(1, 1, 1, 0), 2.0)
	fade.tween_callback(smoke.queue_free)


func _play_rocket_sound(offset: float) -> void:
	var player := ToonAudio.effect_player()
	player.stream = _ROCKET_SFX
	player.volume_db = 0.0
	add_child(player)
	player.finished.connect(player.queue_free)
	var length := _ROCKET_SFX.get_length()
	if length <= 0.0 or offset < length:
		player.play(maxf(offset, 0.0))
	else:
		player.queue_free()


func _drop_rocket() -> void:
	var t := _clock + _delay
	for item in _rockets:
		if is_instance_valid(item["fire"]):
			(item["fire"] as Node).queue_free()
		if is_instance_valid(item["smoke"]):
			(item["smoke"] as Node).queue_free()
		if is_instance_valid(item["rocket"]) and (t >= 8.0 or bool(item.get("lit", false))):
			(item["rocket"] as Node3D).visible = false
	_rockets.clear()
