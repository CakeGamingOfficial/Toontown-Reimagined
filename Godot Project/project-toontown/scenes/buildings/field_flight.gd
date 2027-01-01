extends Node
## The Lawbot Field Office's game. Toons fly down a long shaft of offices with a propeller on
## their backs, past Legal Eagles, Bottom Feeders, whirlwinds and fans. The first one to land
## at the far end opens the exit for everyone. CogdoFlying in the original.
##
## Each player's own computer flies its own Toon and decides when it is hit. The server keeps
## the clock, the Jokes, the exit and whom each eagle is after. Everything that moves by
## itself is worked out from the clock, so every screen agrees.
##
## `_at` is Vector3(along, across, up), as field_flight_rules.gd says, at the Toon's feet.

const _RULES := preload("res://scenes/buildings/field_flight_rules.gd")
const _COURSE := preload("res://scenes/buildings/field_flight_course.gd")
const _COGS := preload("res://scenes/buildings/field_flight_cogs.gd")
const _HUD := preload("res://scenes/buildings/field_flight_hud.gd")
const _BUILDINGS := preload("res://scenes/buildings/building_rules.gd")
const _CARD := preload("res://scenes/buildings/field_card.gd")

const _ARROW := "res://assets/buildings/field_office/field_arrow.glb"
const _SHADOW := "res://assets/neighborhoods/toontown_central/props/drop_shadow.png"
const _MUSIC := "res://assets/audio/bgm/MG_cannon_game.ogg"
const _SAFE_MUSIC := "res://assets/audio/bgm/MG_CogThief.ogg"
const _RUSH := "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg"
## The original's own sounds come first. Until they are in the game, the second one plays.
const _SOUNDS: Dictionary = {
	"joke": ["res://assets/audio/sfx/MG_maze_pickup.ogg"],
	"propeller": ["res://assets/audio/battle/LB_receive_evidence.ogg"],
	"tape": ["res://assets/audio/battle/SA_red_tape.ogg"],
	"tape_on": ["res://assets/audio/sfx/ring_get.ogg"],
	"tape_off": ["res://assets/audio/sfx/ring_miss.ogg"],
	"feather": ["res://assets/audio/emotes/laugh.ogg"],
	"bump": ["res://assets/audio/sfx/AV_collision.ogg"],
	"hint": ["res://assets/audio/sfx/GUI_balloon_popup.ogg"],
	"win": ["res://assets/audio/sfx/MG_win.ogg"],
	"lose": ["res://assets/audio/sfx/MG_lose.ogg"],
	"cry": ["res://assets/audio/sfx/tt_s_ara_cfg_eagleCry.ogg", "res://assets/cogs/audio/ENC_propeller_in.ogg"],
	"hit": ["res://assets/audio/sfx/tt_s_ara_cfg_toonHit.ogg", "res://assets/audio/sfx/MG_cannon_hit_dirt.ogg"],
	"snap": ["res://assets/audio/sfx/tt_s_ara_cfg_propellerBreaks.ogg", "res://assets/audio/sfx/ring_miss.ogg"],
	"caught": ["res://assets/audio/sfx/tt_s_ara_cfg_toonInWhirlwind.ogg", "res://assets/audio/sfx/target_wind_fly_loop.ogg"],
	"fall": ["res://assets/audio/sfx/tt_s_ara_cfg_toonFalls.ogg", "res://assets/audio/sfx/MG_lose.ogg"],
}
const _LOOPS: Dictionary = {
	"mine": ["res://assets/audio/sfx/TB_propeller.ogg"],
	"fan": ["res://assets/audio/sfx/target_wind_fly_loop.ogg"],
	"low": ["res://assets/audio/sfx/tt_s_ara_cfg_propellers_damaged.ogg", "res://assets/audio/sfx/TB_propeller.ogg"],
	"whirl": ["res://assets/audio/sfx/tt_s_ara_cfg_whirlwind.ogg", "res://assets/audio/sfx/target_wind_fly_loop.ogg"],
}

const _INTRO_TIME := 24.0
const _INTRO: PackedStringArray = [
	"Toon Resistance here! This is a %s Field Office!\nThe Legal Eagles have our Jokes,\nand they've feathered their nests with them!",
	"Strap on a propeller and fly to the far end!\nLand on lamps to rest. Fly into propellers to refuel.\nEach feather can heal you once!",
	"Red Tape keeps you safe for 15 seconds.\nThe more Jokes you rescue, the bigger your Toon-Up\nat the end. Good luck!",
]
const _HINT_TIME := 4.0

## Units a second, and how fast each is reached.
const _RUN := 11.2
const _AHEAD := 15.0
const _TAILWIND := 30.0
const _BACKUP := 6.0
const _ACROSS := 10.0
const _PUSH := 40.0
const _CLIMB := 5.5
const _LIFT := 15.0
const _DROP := 10.0
const _DROP_EMPTY := 20.0
const _WIND_MOST := 20.0
const _WIND_FADE := 25.0
const _BURN := 0.08
const _LEAN := 45.0

const _BACK := -52.0
const _CEILING := 30.0
const _PIT := -18.0
const _STEP_UP := 0.8

const _PROP_REACH := 5.5
const _PROP_WAIT := 5.0
const _JOKE_REACH := 3.2
const _FEATHER_REACH := 5.5
const _TAPE_REACH := 4.5
const _EAGLE_REACH := 4.0
const _NEST_REACH := 6.0
const _FEEDER_REACH := 3.5
const _WHIRL_REACH := 4.0
const _DOOR_REACH := 6.0
## An eagle sees a Toon no farther than this into a turn, in radians.
const _ROUND_CORNER := 1.05
## How far ahead of him the arrow points a Toon, where the course turns.
const _POINT_AHEAD := 35.0
const _SAFE := 2.0
const _KNOCK := 0.5
const _KNOCK_SPEED := 30.0
const _SPUN := 1.0
const _FALL_WAIT := 2.0
const _FULL_WAIT := 1.5
const _ASK_AGAIN := 1.0
const _SHUT_WAIT := 3.0
const _LAND_PAST := 12.0

const _FAR := 260.0
const _FOV := 40.2
## The pack against the middle of the back, by the torso's size, in the flower joint's space.
const _PACK_AT: Dictionary = {"s": Vector3(0.27, -1.45, 0.05), "m": Vector3(0.2, -1.05, 0.0), "l": Vector3(0.2, -1.12, 0.0)}
const _PACK_TURN := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
const _SEATS: Array[float] = [-1.7, 1.7, -5.0, 5.0]

enum Mode { STAND, FLY, KNOCK, SPUN, FALL, IN_LIFT, GONE }

## What the exit did to this Toon's Laff: more than 0 for a heal, less for a loss.
var last_heal: int = 0
## For tests: takes the place of the network, with (op, n, x, y, h).
var send_to: Callable

var _live := false
var _playing := false
var _begun := false
var _finished := false
var _settled := false
var _run_id := -1
var _district := 0
var _slug := ""
var _stars := 1
var _party := 1
var _seat := 0
var _steps: Array[Callable] = []
var _root: Node3D
var _course: _COURSE
var _cogs: _COGS
var _hud: _HUD
var _card: Node
var _toon: Node
var _env: Environment
var _camera: Camera3D
var _old_env: Environment
var _old_far := 4000.0

## The server's clock, smoothed. The first 24 seconds are the briefing. `_t` is game seconds.
var _now := -1.0
var _t := 0.0
var _act_at := 0
var _channel := ""

var _mode := Mode.STAND
var _at := Vector3.ZERO
var _go := Vector3.ZERO
var _wind := Vector3.ZERO
var _heading := 180.0
var _spin := 0.0
var _mode_left := 0.0
var _spun_by: _COURSE.Whirl
var _spun_angle := 0.0
var _has_pack := false
var _climbing := false
var _fuel := 0.0
var _blade_count := 3
var _stood := 0.0
var _safe_until := 0.0
var _tape_until := -1.0
var _checkpoint := Vector3.ZERO
var _ended := false
var _open := false
var _opened_at := 0.0
var _alerted := false
var _tune_now := ""

var _asked_joke: Dictionary[int, float] = {}
var _asked_tape: Dictionary[int, float] = {}
var _asked_look: Dictionary[int, float] = {}
var _asked_land := -10.0
var _asked_door := -10.0
var _in_door := false
## Seconds until the exit's doors have shut, once the last Toon is in.
var _shut_left := _SHUT_WAIT
var _taped: Dictionary[int, bool] = {}
var _plucked: Dictionary[int, bool] = {}
var _jokes := 0

var _hints: Dictionary[String, bool] = {}
var _hint_text := ""
var _hint_left := 0.0
var _warning := ""
var _intro_phase := -1
var _intro_from := Transform3D.IDENTITY

## Under the root, not along the course. `_cam_turn` is how far it has turned to the right.
var _eye := Vector3.ZERO
var _cam_from := Vector3.ZERO
var _cam_turn := 0.0
var _turn_from := 0.0
var _cam_blend := 1.0
var _cam_high := 0.0
var _cam_back := 20.0
var _cam_tilt := 12.5
var _tilt_basis := Basis.IDENTITY
var _tilt_was := -1.0

var _mates: Array[Mate] = []
var _mate_wait := 0.0
var _lights: Array[StandardMaterial3D] = []
var _shadow: MeshInstance3D
var _pointer: Node3D
var _first_look: Node3D
var _streams: Dictionary[String, AudioStream] = {}
var _voices: Array[AudioStreamPlayer] = []
var _voice := 0
var _loops: Dictionary[String, AudioStreamPlayer] = {}
var _bump_wait := 0.0


## One Toon in the party, as this screen draws him. Number 0 is this player.
class Mate:
	var peer := 0
	var actor: ToonActor
	var pack: Node3D
	var light: MeshInstance3D
	var rotor: Node3D
	var blades: Array[MeshInstance3D] = []
	var ring: Node3D
	var tape_until := -1.0
	var joint: Node3D
	var joints: Dictionary[Node3D, Node3D] = {}
	## Backpacks put away while the propeller is on.
	var stowed: Array[Node3D] = []
	var pack_at := Vector3.ZERO
	var size := 1.0
	var last := Vector3.ZERO
	var jump_left := 0.0
	var hid := false


func _ready() -> void:
	# Lower priorities run first. The street camera is 0, so this aims after it.
	process_priority = 20


func busy() -> bool:
	return _live


## Every model and picture of the game, for whoever wants to read them ahead of time.
static func files(layout: int = 1) -> PackedStringArray:
	var found := _COURSE.files(layout)
	found.append_array(_COGS.files())
	found.append_array(_HUD.files())
	found.append(_ARROW)
	found.append(_SHADOW)
	found.append_array(_CARD.files())
	return found


## Where the elevator's doors stand. The course runs away from the street, so this is
## Sellbot's turned round.
static func elevator_frame() -> Transform3D:
	return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0.0, 0.0, -26.9))


func prepare(run: Dictionary, origin: Vector3, card: Node = null) -> void:
	if _live and _run_id == int(run.get("id", -1)):
		return
	clear()
	_live = true
	_run_id = int(run.get("id", -1))
	_district = int(run.get("district", 0))
	_slug = String(run.get("slug", ""))
	_channel = "cogdo:%d:%s:%d" % [_district, _slug, _run_id]
	_stars = clampi(int(run.get("office_stars", 1)), 1, _BUILDINGS.MAX_STARS)
	_card = card
	_root = Node3D.new()
	_root.name = "FieldFlight"
	_root.position = origin
	add_child(_root)
	_course = _COURSE.new()
	_root.add_child(_course)
	_cogs = _COGS.new()
	_root.add_child(_cogs)
	var toons: Array = run.get("toons", [])
	_party = clampi(toons.size(), 1, 4)
	# All of it in one frame would freeze the elevator ride, so _process does a little each frame.
	_steps = _course.steps(_RULES.plan(maxi(int(run.get("maze_seed", 1)), 1), _stars), _stars, _RULES.layout_of(run))
	_steps.append(_build_air)
	_steps.append(_build_looks)
	for index in _party:
		_steps.append(_build_mate.bind(index))
	for sound: String in _SOUNDS:
		_steps.append(_read_sound.bind(sound))
	_steps.append(_build_voices)
	if _card != null and _card.has_method("finish"):
		_steps.append(_card.call.bind("finish"))
	_steps.append(_build_first_look)
	_steps.append(_course.let_draw)
	_steps.append(_build_hud)
	_steps.append(_course.let_draw)
	_steps.append_array(_cogs.steps(_course, _stars, _party))


## Builds for this long, or all that is left when there is no time to wait.
func _build_some(budget_usec: int) -> void:
	var from := Time.get_ticks_usec()
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		# A step says true when what it made should be drawn before the next one starts.
		var drawn: Variant = step.call()
		if budget_usec > 0 and (drawn is bool or Time.get_ticks_usec() - from > budget_usec):
			return


## The shaft's own dark air. It hides the far end, so only a few sections have to be drawn.
func _build_air() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = _course.air
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color.WHITE
	_env.ambient_light_energy = 0.6
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = _course.air
	_env.fog_light_energy = 1.0
	_env.fog_density = 1.0
	_env.fog_sky_affect = 0.0
	var fog: Vector2 = _course.look.get("fog", Vector2(60.0, 230.0))
	_env.fog_depth_begin = fog.x
	_env.fog_depth_end = fog.y


func _build_looks() -> void:
	for ink: Color in [Color(0.2, 1.0, 0.3), Color(1.0, 0.9, 0.1), Color(1.0, 0.12, 0.1)]:
		var lamp := StandardMaterial3D.new()
		lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lamp.albedo_color = ink
		_lights.append(lamp)
	# A shadow on whatever is below the Toon shows where he would land.
	_shadow = MeshInstance3D.new()
	var card := PlaneMesh.new()
	card.size = Vector2(4.4, 4.4)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color(0.0, 0.0, 0.0, 0.6)
	shade.albedo_texture = load(_SHADOW) as Texture2D
	card.material = shade
	_shadow.mesh = card
	_shadow.visible = false
	_root.add_child(_shadow)
	_pointer = Node3D.new()
	_pointer.visible = false
	_root.add_child(_pointer)
	var packed := load(_ARROW) as PackedScene
	if packed != null:
		var arrow := packed.instantiate() as Node3D
		arrow.scale = Vector3.ONE * 6.0
		_pointer.add_child(arrow)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(1.0, 1.0, 0.0)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.alpha_scissor_threshold = 0.5
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		for node: Node in arrow.find_children("*", "MeshInstance3D", true, false):
			var drawn := (node as MeshInstance3D).get_active_material(0) as BaseMaterial3D
			if drawn != null:
				paint.albedo_texture = drawn.albedo_texture
			(node as MeshInstance3D).material_override = paint


## The graphics card needs a moment the first time it draws a new kind of paint. Everything
## that first shows up in the middle of the game is drawn in the briefing, too small to see.
func _build_first_look() -> void:
	_first_look = Node3D.new()
	_first_look.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.01), _RULES.spot(Vector3(-14.0, 0.0, 5.0)))
	_root.add_child(_first_look)
	for wanted: String in ["duct", "ring1", "red_tape_ring", "propeller_pack", "light"]:
		var shown := _course.piece(wanted, _first_look, Transform3D.IDENTITY)
		var found := _course.part(wanted)
		if found != null and wanted in ["duct", "ring1"]:
			shown.material_override = found.ghost
	for shown: Node3D in [_shadow, _pointer]:
		var twin := shown.duplicate() as Node3D
		twin.visible = true
		_first_look.add_child(twin)


func _build_mate(_index: int) -> void:
	var mate := Mate.new()
	mate.pack = Node3D.new()
	mate.pack.visible = false
	_root.add_child(mate.pack)
	_course.piece("propeller_pack", mate.pack, Transform3D.IDENTITY)
	_course.piece("hub", mate.pack, Transform3D.IDENTITY)
	mate.light = _course.piece("light", mate.pack, Transform3D.IDENTITY)
	mate.light.material_override = _lights[0]
	mate.rotor = Node3D.new()
	mate.rotor.position = Vector3(0.0, 1.06, -0.45)
	mate.pack.add_child(mate.rotor)
	for blade in 3:
		mate.blades.append(_course.piece("propeller%d" % (blade + 1), mate.rotor, Transform3D.IDENTITY))
	mate.ring = _course.piece("red_tape_ring", _root, Transform3D.IDENTITY)
	mate.ring.visible = false
	_mates.append(mate)


func _build_hud() -> void:
	_hud = _HUD.new()
	add_child(_hud)
	_hud.build(_party)
	if _card == null:
		_card = _CARD.new()
		add_child(_card)


static func _pick(paths: Array) -> String:
	for path: String in paths:
		if ToonAudio.present(path):
			return path
	return ""


func _read_sound(sound: String) -> void:
	_streams[sound] = ToonAudio.stream(_pick(_SOUNDS[sound]))


func _build_voices() -> void:
	for _index in 4:
		var player := ToonAudio.effect_player()
		add_child(player)
		_voices.append(player)
	for sound: String in _LOOPS:
		var stream := ToonAudio.stream(_pick(_LOOPS[sound])) as AudioStreamOggVorbis
		if stream == null:
			continue
		stream.loop = true
		var player := ToonAudio.effect_player()
		player.stream = stream
		add_child(player)
		_loops[sound] = player


func _sfx(sound: String, volume: float = 1.0) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null or _voices.is_empty():
		return
	_voice = (_voice + 1) % _voices.size()
	var player := _voices[_voice]
	player.stream = stream
	player.volume_db = linear_to_db(maxf(volume, 0.001))
	player.play()


func _hum(sound: String, volume: float, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer = _loops.get(sound)
	if player == null:
		return
	if volume <= 0.01:
		if player.playing:
			player.stop()
		return
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = pitch
	if not player.playing:
		player.play()


func _hush() -> void:
	for sound: String in _loops:
		(_loops[sound] as AudioStreamPlayer).stop()


func _tune(path: String, volume: float) -> void:
	if path == _tune_now:
		return
	_tune_now = path
	var host := get_parent()
	if host == null:
		return
	if path == "" and host.has_method("_quiet"):
		host.call("_quiet")
	elif host.has_method("_play_music"):
		host.call("_play_music", path, volume)


func play(run: Dictionary, delta: float, toon: Node) -> void:
	if toon == null or not _live:
		return
	_toon = toon
	_build_some(0)
	if _body() == null or _root == null or _actor() == null:
		return
	if not _playing:
		_start(run)
	_tick_clock(delta)
	var over := String(run.get("state", "")) == "mazeend"
	if _now < _INTRO_TIME and not over:
		_play_intro(delta)
		return
	if not _begun:
		_begin_game()
	_t = _now - _INTRO_TIME
	_warning = ""
	_read_acts()
	_course.show_near(_course.index_at(_at.x))
	_course.tick(_t, delta)
	if _course.look.has("flash"):
		_env.background_color = _course.air_at(_t)
		_env.fog_light_color = _env.background_color
	_move_cogs(delta)
	_bump_wait = maxf(_bump_wait - delta, 0.0)
	if over and _mode != Mode.GONE:
		_end_game(run)
		if _mode == Mode.IN_LIFT:
			_shut_left = maxf(_shut_left - delta, 0.0)
			_step_in(minf(delta, 1.0 / 15.0))
	elif _mode != Mode.GONE:
		_move(delta)
		if _mode == Mode.STAND or _mode == Mode.FLY:
			_gather()
			_touch()
			_reach_end()
		elif _mode == Mode.IN_LIFT and not _in_door and _t - _asked_door > _ASK_AGAIN:
			_asked_door = _t
			_report("door", 0)
	if _open:
		# They open in a second. When the last Toon has stepped in they shut again.
		_course.set_doors(maxf(1.0 - clampf(_t - _opened_at, 0.0, 1.0), 1.0 - minf(_shut_left, 1.0)))
	elif _t >= _RULES.LIMIT - 60.0 and not _alerted:
		_alerted = true
		_say("Hurry up! 60 seconds to go!", _HINT_TIME)
	_pose(delta)
	_watch_mates(delta)
	_choose_music()
	_draw_hud(delta)


func _start(run: Dictionary) -> void:
	_playing = true
	last_heal = 0
	var mine := ToonNet.peer_id()
	var index := 0
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == mine:
			_seat = int((item as Dictionary).get("seat", index))
		index += 1
	var others := 1
	for item: Variant in run.get("toons", []):
		var peer := int((item as Dictionary).get("id", 0)) if item is Dictionary else 0
		if peer == mine:
			_mates[0].peer = peer
		elif peer != 0 and others < _mates.size():
			_mates[others].peer = peer
			others += 1
	_toon.call("hold_for_battle", true)
	_toon.call("show_street_buttons", false)
	_tune(_MUSIC, 0.8)
	_camera = get_viewport().get_camera_3d()
	if _camera != null:
		_old_env = _camera.environment
		_old_far = _camera.far
		_camera.environment = _env
		_camera.far = _FAR
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.fov = _FOV
		_intro_from = _root.global_transform.affine_inverse() * _camera.global_transform.orthonormalized()
	_find_mates()


## The server publishes the clock twenty times a second. Following it a hair behind keeps
## everything smooth.
func _tick_clock(delta: float) -> void:
	var told := float(ToonNet.latest(_channel).get("age", 0.0))
	if _now < 0.0 or absf(told - _now) > 2.0:
		if _begun:
			# Back from another window. The Toon stays where it was, safe for a moment.
			_safe_until = maxf(_safe_until, told - _INTRO_TIME + _SAFE)
		_now = told
		return
	var gap := told - _now
	_now = clampf(_now + delta * (1.0 + clampf((gap - 0.08) * 2.0, -0.5, 2.0)), _now, maxf(told, _now))


func _play_intro(delta: float) -> void:
	var phase := clampi(int(_now / 8.0), 0, _INTRO.size() - 1)
	if phase != _intro_phase:
		_intro_phase = phase
		if _card != null:
			if phase == 0:
				_card.call("say", _INTRO[phase] % _BUILDINGS.star_words(_stars), "", false, _stars)
			else:
				_card.call("say", _INTRO[phase])
	_course.tick(_now, delta)
	_cogs.play_guide(_now - 16.0, delta)


## The briefing is over. The Toons stand in a row in front of the elevator.
func _begin_game() -> void:
	_begun = true
	_t = _now - _INTRO_TIME
	if _card != null:
		_card.call("quiet")
	_first_look.queue_free()
	_first_look = null
	_cogs.drop_guide()
	_course.drop_guide_nest()
	_checkpoint = Vector3(-14.0, 0.0, 0.0)
	_at = Vector3(-30.0, -7.5 + 5.0 * float(_seat), 0.0)
	_heading = 180.0
	_mode = Mode.STAND
	_cam_high = 0.0
	_cam_blend = 1.0
	_hud.visible = true
	_dress_marks()
	_hint("start", "You need a propeller to fly!", 0.0)


func _say(line: String, seconds: float = 0.0) -> void:
	if line != "" and line != _hint_text:
		_sfx("hint", 0.5)
	_hint_text = line
	_hint_left = seconds


## Each hint is only worth saying once. A hint with no time stays until the next.
func _hint(key: String, line: String, seconds: float = _HINT_TIME) -> void:
	if _hints.has(key):
		return
	_hints[key] = true
	_say(line, seconds)


func _fly_key() -> String:
	var called := Keybinds.label("jump")
	return called if called != "" else "Ctrl"


## The arrow keys and Ctrl work here too, unless the player gave them another job.
func _pressed(action: String, spare: Key) -> bool:
	return Keybinds.either(action, spare)


## Moves this player's Toon. A slow computer slows it down instead of throwing it through a wall.
func _move(delta: float) -> void:
	var ahead := float(_pressed("forward", KEY_UP)) - float(_pressed("back", KEY_DOWN))
	var across := float(_pressed("right", KEY_RIGHT)) - float(_pressed("left", KEY_LEFT))
	var up := _pressed("jump", KEY_CTRL)
	var span := minf(delta, 4.0 / 60.0)
	var count := clampi(ceili(span * 60.0 - 0.001), 1, 4)
	var dt := span / float(count)
	_climbing = false
	for _step in count:
		match _mode:
			Mode.STAND:
				_stand(ahead, across, up, dt)
			Mode.FLY:
				_fly(ahead, across, up, dt)
			Mode.KNOCK:
				_mode_left -= dt
				_spin += 720.0 * dt
				_slide(Vector3(-_KNOCK_SPEED * dt, 0.0, 0.0))
				if _mode_left <= 0.0:
					_let_go()
			Mode.SPUN:
				_whirl_round(dt)
			Mode.FALL:
				_mode_left -= dt
				_go.z = maxf(_go.z - 30.0 * dt, -40.0)
				_at.z = maxf(_at.z + _go.z * dt, -40.0)
				if _mode_left <= 0.0:
					_start_again()
			Mode.IN_LIFT:
				_step_in(dt)


func _stand(ahead: float, across: float, up: bool, dt: float) -> void:
	var way := Vector2(ahead, across)
	_wind = _course.wind_at(_at)
	# Holding the button while landing at the far end must not lift him off again.
	var landed := _at.x >= _course.length + 5.0 and _at.z < _RULES.END_FLOOR + 1.0
	if (up and _has_pack and _fuel > 0.0 and not _ended and not landed) or (_wind != Vector3.ZERO and not _ended):
		_mode = Mode.FLY
		_go = Vector3(clampf(ahead * _RUN, -_BACKUP, _RUN), clampf(across * _RUN, -_ACROSS, _ACROSS), 3.0 if up else 0.0)
		_fly(ahead, across, up, dt)
		return
	if way != Vector2.ZERO:
		way = way.normalized()
		_heading = rad_to_deg(lerp_angle(deg_to_rad(_heading), atan2(way.y, -way.x), 1.0 - exp(-18.0 * dt)))
		_walk_axis(Vector3(way.x * _RUN * dt / _course.line.stretch(_at), 0.0, 0.0))
		_walk_axis(Vector3(0.0, way.y * _RUN * dt, 0.0))
		_keep_in()
		var floor_at := _course.ground_under(_at)
		if _at.z - floor_at > _STEP_UP:
			_mode = Mode.FLY
			_go = Vector3(way.x * _RUN, way.y * minf(_RUN, _ACROSS), 0.0)
			_go.x = maxf(_go.x, -_BACKUP)
			return
		_at.z = floor_at
	_refill(dt)


## A step along one way. A low step is climbed and anything higher is a wall.
func _walk_axis(step: Vector3) -> void:
	var next := _at + step
	if _course.line.walled(next):
		return
	if _course.solid_at(next) == null:
		_at = next
		return
	next.z += _STEP_UP
	if _course.solid_at(next) == null:
		_at = next


## An empty tank can never leave a Toon stuck. Standing on anything fills it again.
func _refill(dt: float) -> void:
	if not _has_pack or _ended or _fuel > 0.0:
		_stood = 0.0
		return
	if _stood == 0.0:
		_bring_back_lamp()
	_stood += dt
	if _stood >= _FULL_WAIT:
		_fill_up()


func _bring_back_lamp() -> void:
	var best: _COURSE.Prop = null
	for at in range(maxi(_course.index_at(_at.x) - 1, 0), _course.index_at(_at.x) + 1):
		for prop: _COURSE.Prop in _course.sections[at].props:
			if prop.lamp and prop.at.x <= _at.x + 7.0 and (best == null or prop.at.x > best.at.x):
				best = prop
	if best != null:
		best.back_at = _t


func _fill_up() -> void:
	_stood = 0.0
	_fuel = 1.0
	_blade_count = 3
	_sfx("propeller", 0.8)


func _fly(ahead: float, across: float, up: bool, dt: float) -> void:
	var tail := _open and not _ended
	var most := _TAILWIND if tail else _AHEAD
	if ahead > 0.0:
		_go.x = minf(_go.x + _PUSH * dt, most)
	elif ahead < 0.0:
		_go.x = maxf(_go.x - _PUSH * dt, -_BACKUP)
	else:
		_go.x = move_toward(_go.x, 0.0, (5.0 if _go.x > 0.0 else 3.0) * dt)
	if across != 0.0:
		_go.y = clampf(_go.y + across * _PUSH * dt, -_ACROSS, _ACROSS)
		_spin = move_toward(_spin, -across * _LEAN, (60.0 if _spin * across > 0.0 else 45.0) * dt)
	else:
		_go.y = move_toward(_go.y, 0.0, _ACROSS * dt)
		_spin = move_toward(_spin, 0.0, 60.0 * dt)
	# Over the far platform the propeller only lets a Toon down, so nobody hangs there.
	var climbs := up and _has_pack and _fuel > 0.0 and _at.x < _course.length + _LAND_PAST
	if climbs:
		_climbing = true
		_go.z = minf(_go.z + _LIFT * dt, _CLIMB)
		if not tail:
			_burn_fuel(dt)
	else:
		var pull := _DROP + (_PUSH * 0.5 if ahead < 0.0 else 0.0)
		_go.z = maxf(_go.z - pull * dt, -(_DROP if _fuel > 0.0 else _DROP_EMPTY))
	var push := _course.wind_at(_at)
	if push != Vector3.ZERO:
		_wind = (_wind + push * dt).limit_length(_WIND_MOST)
	else:
		_wind = _wind.move_toward(Vector3.ZERO, _WIND_FADE * dt)
	_heading = 180.0
	_slide((_go + _wind) * dt)


func _burn_fuel(dt: float) -> void:
	var before := _blade_count
	_fuel = maxf(_fuel - _BURN * dt, 0.0)
	_blade_count = 3 if _fuel > 0.66 else (2 if _fuel > 0.33 else (1 if _fuel > 0.0 else 0))
	if _blade_count >= before:
		return
	_sfx("snap", 0.8)
	if _blade_count == 2:
		_hint("low", "You're low on fuel! Grab a propeller.")
	elif _blade_count == 0:
		_say("Out of fuel! Glide to a lamp.", _HINT_TIME)


## Moves along, then across, then up or down, and leaves out only the part that something
## solid is in the way of, so a Toon slides along things.
func _slide(step: Vector3) -> void:
	_step_out()
	# In a bend the inside is shorter. A Toon is as fast there as anywhere.
	var next := Vector3(_at.x + step.x / _course.line.stretch(_at), _at.y, _at.z)
	if _course.solid_at(next) == null and not _course.line.walled(next):
		_at = next
	elif step.x != 0.0:
		_bump(absf(_go.x))
		_go.x = 0.0
		_wind.x = 0.0
	next = Vector3(_at.x, _at.y + step.y, _at.z)
	if _course.solid_at(next) == null:
		_at = next
	elif step.y != 0.0:
		_go.y = 0.0
		_wind.y = 0.0
	next = Vector3(_at.x, _at.y, _at.z + step.z)
	var under := _course.solid_at(next)
	if under == null:
		_at = next
	elif step.z < 0.0:
		_at.z = under.high.z
		_bump(-_go.z)
		_go.z = 0.0
		_wind.z = 0.0
		if _mode == Mode.FLY:
			_go = Vector3.ZERO
			_wind = Vector3.ZERO
			_spin = 0.0
			_stood = 0.0
			_mode = Mode.STAND
	else:
		_go.z = 0.0
		_wind.z = 0.0
	_keep_in()


## Nobody leaves the shaft: walls on each side, the elevator behind, a ceiling, and nothing
## under the platform at the end.
func _keep_in() -> void:
	_at.x = clampf(_at.x, _BACK, _course.length + 50.0)
	var room := _course.line.room_at(_at.x)
	_at.y = clampf(_at.y, room.x, room.y)
	if not _has_pack:
		_at.x = minf(_at.x, -5.0)
	if _ended:
		_at.x = maxf(_at.x, _course.length + 5.0)
	elif _at.x > _course.length + 2.0 and _at.z < _RULES.END_FLOOR - 2.5:
		_at.x = _course.length + 2.0
	var top := float(_course.look.get("top", _CEILING))
	if _at.z > top:
		_at.z = top
		_go.z = minf(_go.z, 0.0)
		_wind.z = minf(_wind.z, 0.0)


## A Toon who is somehow inside something comes out of the nearest side that is open.
func _step_out() -> void:
	for _try in 3:
		var solid := _course.solid_at(_at)
		if solid == null:
			return
		var best := Vector3(_at.x, _at.y, solid.high.z)
		var far := solid.high.z - _at.z
		var out := 0.91
		for exit: Vector3 in [Vector3(solid.low.x - out, _at.y, _at.z), Vector3(solid.high.x + out, _at.y, _at.z), Vector3(_at.x, solid.low.y - out, _at.z), Vector3(_at.x, solid.high.y + out, _at.z)]:
			var room := _course.line.room_at(exit.x)
			if exit.y >= room.x and exit.y <= room.y and exit.distance_to(_at) < far and _course.solid_at(exit) == null:
				far = exit.distance_to(_at)
				best = exit
		_at = best


func _bump(speed: float) -> void:
	if speed < 4.0 or _bump_wait > 0.0:
		return
	_bump_wait = 0.5
	_sfx("bump", clampf(speed / 15.0, 0.2, 0.7))


func _middle() -> Vector3:
	return _at + Vector3(0.0, 0.0, _COURSE.TALL * 0.5)


func _wrapped() -> bool:
	return _t < _tape_until


## Everything a Toon can pick up near it.
func _gather() -> void:
	var middle := _middle()
	var here := _course.index_at(_at.x)
	if not _course.lamps.is_empty():
		for lamp: Vector3 in _course.lamps:
			if lamp.x > _at.x:
				break
			if lamp.x > _checkpoint.x:
				_checkpoint = lamp
	for index in range(maxi(here - 1, 0), mini(here + 2, _course.sections.size())):
		var section := _course.sections[index]
		if not _ended:
			for prop: _COURSE.Prop in section.props:
				if _t >= prop.back_at and _course.line.apart(middle, prop.at) < _PROP_REACH * _PROP_REACH:
					_take_propeller(prop)
		for at in section.jokes.size():
			var id := index * _RULES.JOKES + at
			if section.got[at] or _course.line.apart(middle, section.jokes[at]) > _JOKE_REACH * _JOKE_REACH:
				continue
			if _t - float(_asked_joke.get(id, -10.0)) > _ASK_AGAIN:
				_asked_joke[id] = _t
				_report("memo", id)
		if section.tape_node != null and not _taped.has(index) and _course.line.apart(middle, section.tape) < _TAPE_REACH * _TAPE_REACH:
			if _t - float(_asked_tape.get(index, -10.0)) > _ASK_AGAIN:
				_asked_tape[index] = _t
				_report("tape", index)
		if not _plucked.has(index) and _course.line.apart(middle, section.feather) < _FEATHER_REACH * _FEATHER_REACH:
			_pluck(index)


func _take_propeller(prop: _COURSE.Prop) -> void:
	if _has_pack and _fuel > 0.985:
		return
	prop.back_at = _t + _PROP_WAIT
	var first := not _has_pack
	_has_pack = true
	_fill_up()
	if first:
		_find_mates()
		_say("Hold %s to fly up!" % _fly_key(), 0.0)


## Each feather heals a Toon once. At full Laff it is left for later.
func _pluck(index: int) -> void:
	var loadout := _loadout()
	if loadout == null or loadout.hp <= 0:
		return
	if loadout.hp >= loadout.max_hp:
		_hint("full", "You're full of Laff!\nSave this feather for later.")
		return
	_plucked[index] = true
	_course.sections[index].feather_node.visible = false
	var had := loadout.hp
	_toon.call("heal", _BUILDINGS.small_heal(_stars))
	_report("drink", index, float(loadout.hp - had))
	_report_laff(loadout)
	_sfx("feather", 0.8)
	_float_heal(_actor(), loadout.hp - had)


func _float_heal(actor: ToonActor, gained: int) -> void:
	var fight := _street_fight()
	if fight == null or actor == null or gained <= 0:
		return
	fight.call("_float_hp", actor, "+%d" % gained, Color(0.0, 0.9, 0.0))
	if not actor.has_meta("hp_text"):
		return
	var number := actor.get_meta("hp_text") as Label3D
	if number != null:
		number.pixel_size = 0.035


## The street's battles. They also know how a Toon goes sad and how Laff numbers look.
func _street_fight() -> Node:
	var host := get_parent()
	if host == null or host.get_parent() == null:
		return null
	for child in host.get_parent().get_children():
		if child.has_method("_begin_sad"):
			return child
	return null


## Everything that can hurt a Toon. A hit throws it back, and then nothing can for a while.
func _touch() -> void:
	if _t < _safe_until or _wrapped() or _ended:
		return
	var middle := _middle()
	for eagle: _COGS.Eagle in _cogs.eagles:
		if absf(eagle.nest.x - _at.x) > 200.0:
			continue
		if eagle.part == _COGS.Part.HOME:
			if _course.line.apart(middle, eagle.at) < _NEST_REACH * _NEST_REACH:
				_hurt(_RULES.EAGLE_HIT)
				return
		elif eagle.peer == _mates[0].peer and (eagle.part == _COGS.Part.SWOOP or eagle.part == _COGS.Part.PASS):
			# It can cross several units in one frame, so the whole way counts.
			if _course.line.apart(Geometry3D.get_closest_point_to_segment(middle, eagle.was, eagle.at), middle) < _EAGLE_REACH * _EAGLE_REACH:
				_hurt(_RULES.EAGLE_HIT)
				return
	for feeder: _COGS.Feeder in _cogs.feeders:
		if _course.line.apart(middle, feeder.at) < _FEEDER_REACH * _FEEDER_REACH:
			_hurt(_RULES.FEEDER_HIT)
			return
	for whirl: _COURSE.Whirl in _course.sections[_course.index_at(_at.x)].whirls:
		var away := Vector2(_at.x - whirl.row.x, _at.y - _whirl_middle(whirl))
		if Vector2(away.x * _course.line.stretch(_at), away.y).length_squared() < _WHIRL_REACH * _WHIRL_REACH:
			_spun_by = whirl
			_spun_angle = away.angle()
			_hurt(_RULES.WHIRL_HIT)
			return


func _whirl_middle(whirl: _COURSE.Whirl) -> float:
	return _RULES.whirl_across(whirl.row, _RULES.PACE[_stars - 1], _t)


func _hurt(base: int) -> void:
	var spun := _spun_by != null
	var stood := _mode == Mode.STAND
	_sfx("hit")
	_go = Vector3.ZERO
	_wind = Vector3.ZERO
	_mode = Mode.SPUN if spun else Mode.KNOCK
	_mode_left = _SPUN if spun else _KNOCK
	_safe_until = _t + _mode_left + (_KNOCK if spun else 0.0) + _SAFE
	if spun:
		_sfx("caught", 0.7)
	if not _lose_laff(_RULES.hit(base, _stars), 0):
		return
	if stood and not spun:
		_actor().play_emote(14)


## True while the Toon still has Laff. `least` is what it always keeps.
func _lose_laff(amount: int, least: int) -> bool:
	var loadout := _loadout()
	if loadout == null:
		return true
	var lost := mini(amount, maxi(loadout.hp - least, 0))
	if lost > 0:
		loadout.take_damage(lost)
		loadout.save()
		_report_laff(loadout)
	if loadout.hp > 0:
		return true
	_go_sad()
	return false


func _whirl_round(dt: float) -> void:
	_mode_left -= dt
	if _spun_by == null:
		_mode = Mode.KNOCK
		_mode_left = _KNOCK
		return
	_spun_angle += TAU * 2.0 * dt
	_spin += 900.0 * dt
	_at.x = _spun_by.row.x + cos(_spun_angle) * 3.0
	_at.y = _whirl_middle(_spun_by) + sin(_spun_angle) * 3.0
	_at.z = minf(_at.z + 2.0 * dt, float(_course.look.get("top", _CEILING)))
	if _mode_left <= 0.0:
		_at.x = _spun_by.row.x - 3.0
		_spun_by = null
		_mode = Mode.KNOCK
		_mode_left = _KNOCK
		_move_camera_over()


## Back in control after a hit.
func _let_go() -> void:
	_spin = 0.0
	_stood = 0.0
	_mode = Mode.FLY
	if _at.z - _course.ground_under(_at) < 0.05:
		_mode = Mode.STAND


func _drop_in() -> void:
	_mode = Mode.FALL
	_mode_left = _FALL_WAIT
	_sfx("fall", 0.5)
	_hint("fall", "Watch that first step!")


func _start_again() -> void:
	_stand_at_checkpoint()
	_fuel = 1.0 if _has_pack else 0.0
	_blade_count = 3
	_safe_until = _t + _SAFE
	_lose_laff(_RULES.hit(_RULES.FALL_HIT, _stars), 1)


func _stand_at_checkpoint() -> void:
	_at = _checkpoint
	_go = Vector3.ZERO
	_wind = Vector3.ZERO
	_spin = 0.0
	_stood = 0.0
	_heading = 180.0
	_spun_by = null
	_mode = Mode.STAND
	_cam_high = _at.z
	_move_camera_over()


## A Toon who runs out of Laff goes sad the way one does in battle.
func _go_sad() -> void:
	_stand_at_checkpoint()
	_mode = Mode.GONE
	_hush()
	_say("", 0.0)
	_place_toon()
	_actor().visible = true
	_mates[0].pack.visible = false
	_mates[0].ring.visible = false
	_shadow.visible = false
	_tape_until = -1.0
	_report("sad", 0)
	var fight := _street_fight()
	if fight != null:
		fight.call("_begin_sad", ToonNet.peer_id(), {})


## The far platform. The first Toon there opens the exit for everyone.
func _reach_end() -> void:
	if _at.z < _PIT and not _ended:
		_drop_in()
		return
	if not _ended:
		if _mode != Mode.STAND or _at.x < _course.length + 5.0 or _at.z > _RULES.END_FLOOR + 1.0:
			return
		_ended = true
		_spin = 0.0
		_fuel = 0.0
		_sfx("win", 0.7)
		if _open:
			_say("THE EXIT IS OPEN FOR 60 SECONDS!\nHead for the elevator!", 0.0)
	if not _open:
		if _t - _asked_land > _ASK_AGAIN:
			_asked_land = _t
			_report("land", 0)
		return
	if Vector2(_course.length + _RULES.END_DOOR - _at.x, _at.y).length() < _DOOR_REACH and _t - _opened_at > 0.8:
		_mode = Mode.IN_LIFT
		_asked_door = _t
		_tape_until = -1.0
		_mates[0].tape_until = -1.0
		_report("door", 0)
		_say("Waiting for other Toons..." if _party > 1 else "", 0.0)


## Into the elevator, to a place of its own, and round to face the doors.
func _step_in(dt: float) -> void:
	var goal := Vector3(_course.length + _RULES.END_DOOR + 3.4, _SEATS[_seat % _SEATS.size()], _RULES.END_FLOOR)
	# Through the middle of the doorway first.
	if _at.x < _course.length + _RULES.END_DOOR + 0.6:
		goal = Vector3(_course.length + _RULES.END_DOOR + 1.0, clampf(goal.y, -2.0, 2.0), _RULES.END_FLOOR)
	var way := goal - _at
	if way.length() > 0.05:
		_at = _at.move_toward(goal, _RUN * dt)
		_heading = rad_to_deg(lerp_angle(deg_to_rad(_heading), atan2(way.y, -way.x), 1.0 - exp(-14.0 * dt)))
		_mode_left = 1.0
	else:
		_mode_left = 0.0
		_heading = rad_to_deg(lerp_angle(deg_to_rad(_heading), 0.0, 1.0 - exp(-10.0 * dt)))


## Five seconds on whoever is left, then the elevator.
func _end_game(run: Dictionary) -> void:
	if _finished:
		return
	_finished = true
	_hush()
	_tape_until = -1.0
	if (run.get("maze_doors", []) as Array).has(ToonNet.peer_id()):
		_say("", 0.0)
		return
	if not _ended:
		_stand_at_checkpoint()
	_jokes = 0
	_go = Vector3.ZERO
	_mode = Mode.STAND
	_sfx("lose")
	_say("Oh no, time ran out! You lost your jokes.", 5.0)
	_actor().play_gesture("sad-neutral", 1.0, true)


## A Toon in the exit gets Laff for the score. One who missed it loses some, but never the
## last point.
func settle(run: Dictionary) -> void:
	if not _live or not _playing or _settled:
		return
	_settled = true
	var loadout := _loadout()
	if loadout != null and loadout.hp > 0:
		var had := loadout.hp
		if (run.get("maze_doors", []) as Array).has(ToonNet.peer_id()):
			var jokes := (run.get("maze_memos", []) as Array).size()
			var part := _RULES.score(jokes, _course.layouts.size(), float(run.get("maze_time", _RULES.LIMIT + _RULES.EXIT_TIME)))
			_toon.call("heal", roundi(part * float(_BUILDINGS.big_heal(_stars))))
		else:
			_lose_laff(_BUILDINGS.missed_exit(_stars), 1)
		last_heal = loadout.hp - had
		_report_laff(loadout)
	var actor := _actor()
	if actor != null:
		actor.clear_gesture()


## Where the Toon a Cog is after is, or zero when this screen can't see it.
func _middle_of(peer: int) -> Vector3:
	if peer == _mates[0].peer:
		return _middle() if _mode != Mode.GONE and _mode != Mode.IN_LIFT and _mode != Mode.FALL else Vector3.ZERO
	for mate: Mate in _mates:
		if mate.peer == peer and mate.actor != null and is_instance_valid(mate.actor):
			var local := _root.to_local(mate.actor.global_position)
			return _course.line.place_of(local) + Vector3(0.0, 0.0, _COURSE.TALL * 0.5)
	return Vector3.ZERO


func _move_cogs(delta: float) -> void:
	var middle := _middle()
	var hunts := (_mode == Mode.FLY) and not _open and not _wrapped() and _t >= _safe_until and not _ended
	for eagle: _COGS.Eagle in _cogs.eagles:
		var before := eagle.part
		_cogs.move(eagle, _t, delta, _middle_of(eagle.peer) if eagle.part < _COGS.Part.WIND and eagle.start >= 0.0 else Vector3.ZERO)
		if eagle.part == _COGS.Part.HOME:
			if hunts and _t >= eagle.free_at + 0.1 and _sees(eagle, middle) and _t - float(_asked_look.get(eagle.id, -10.0)) > _ASK_AGAIN:
				_asked_look[eagle.id] = _t
				_report("look", eagle.id)
			continue
		# Nothing can hurt a Toon on the far platform, or once the time is up.
		if eagle.peer != _mates[0].peer or _mode == Mode.GONE or _mode == Mode.IN_LIFT or _ended or _finished:
			continue
		if eagle.part == _COGS.Part.WIND or eagle.part == _COGS.Part.SWOOP:
			if before != eagle.part and eagle.part == _COGS.Part.WIND:
				_sfx("cry", 0.9)
			_warning = "Incoming Eagle! Move!"
		elif eagle.part < _COGS.Part.WIND and _warning == "":
			_warning = "A Legal Eagle has noticed you!"
	for feeder: _COGS.Feeder in _cogs.feeders:
		_cogs.move_feeder(feeder, _t, delta)


## A cone 60 degrees wide that points back along the course.
func _sees(eagle: _COGS.Eagle, middle: Vector3) -> bool:
	var away := eagle.at - middle
	if away.x < 5.0:
		return false
	# Nobody sees round a corner.
	if absf(_course.line.turn_at(eagle.nest.x) - _course.line.turn_at(_at.x)) > _ROUND_CORNER:
		return false
	var far := away.length()
	return far < 85.0 and away.x / far > 0.866


func _read_acts() -> void:
	var raw: Variant = ToonNet.latest(_channel + ":acts").get("acts")
	if not (raw is Array):
		return
	var acts := raw as Array
	while _act_at < acts.size():
		var act := acts[_act_at] as Array
		if act.size() > 3 and float(act[3]) > _t + 0.0001:
			return
		_act_at += 1
		if act.size() > 3:
			_apply(String(act[0]), int(act[1]), int(act[2]), float(act[3]), float(act[4]) if act.size() > 4 else 0.0)


func _apply(op: String, peer: int, n: int, stamp: float, x: float) -> void:
	var mine := peer == _mates[0].peer
	match op:
		"memo":
			if _course.take_joke(n) and mine:
				_jokes += 1
				_sfx("joke")
				_hint("joke", "You saved a Joke!\nMore Jokes, bigger Toon-Up!")
		"look":
			_cogs.busy(n, peer, stamp)
		"tape":
			for mate: Mate in _mates:
				if mate.peer == peer:
					mate.tape_until = stamp + _RULES.TAPE_TIME
			if mine:
				_taped[n] = true
				if n >= 0 and n < _course.sections.size() and _course.sections[n].tape_node != null:
					_course.sections[n].tape_node.visible = false
				if _t < stamp + _RULES.TAPE_TIME:
					_tape_until = stamp + _RULES.TAPE_TIME
					_sfx("tape")
					_sfx("tape_on", 0.7)
					_say("Red Tape protects you!", _RULES.TAPE_TIME)
		"drink":
			if mine:
				# Only a player who came back late learns about its own feathers here.
				if not _plucked.has(n) and n >= 0 and n < _course.sections.size():
					_plucked[n] = true
					_course.sections[n].feather_node.visible = false
			else:
				_float_heal(_remote(peer), clampi(int(x), 0, _BUILDINGS.small_heal(_stars)))
		"door":
			if mine:
				_in_door = true
			for mate: Mate in _mates:
				if mate.peer == peer:
					mate.tape_until = -1.0
		"open":
			_open_exit(stamp)


func _open_exit(stamp: float) -> void:
	if _open:
		return
	_open = true
	_opened_at = stamp
	_alerted = true
	if _mode == Mode.GONE:
		return
	if _ended:
		_say("THE EXIT IS OPEN FOR 60 SECONDS!\nHead for the elevator!", 0.0)
	else:
		_say("THE EXIT IS OPEN FOR 60 SECONDS!\nThere's a tailwind, so hold on to your hat!", 6.0)


func _choose_music() -> void:
	if _finished or _mode == Mode.GONE:
		_tune("", 0.0)
	elif _open or _alerted:
		_tune(_RUSH, 0.9)
	elif _wrapped():
		_tune(_SAFE_MUSIC, 0.8)
	else:
		_tune(_MUSIC, 0.8)


## Which way the Toon faces in the street. `_heading` only knows the course, where 180 is on.
func _facing_now() -> float:
	return _heading + _spin - rad_to_deg(_course.line.turn_at(_at.x))


func _place_toon() -> void:
	_toon.call("visit_friend", _root.to_global(_course.line.spot(_at)), _facing_now())


## Puts the Toon where it is, moves its legs, and tells everyone else.
func _pose(delta: float) -> void:
	if _mode == Mode.GONE:
		return
	_place_toon()
	var actor := _actor()
	var turned := _facing_now()
	var flies := _mode == Mode.FLY or _mode == Mode.KNOCK or _mode == Mode.SPUN or _mode == Mode.FALL
	if flies:
		_toon.call("party_pose", turned, _go.x, true, "")
		actor.set_locomotion(maxf(_go.x, 1.0), false, true, delta)
	else:
		var walking := _mode == Mode.STAND and not _finished and _walks()
		_toon.call("walk_held", _RUN if walking or (_mode == Mode.IN_LIFT and _mode_left > 0.0) else 0.0, delta)
	# A Toon who can't be hurt just now blinks.
	var shown := _finished or not (_t < _safe_until and fposmod(_t, 0.25) > 0.15)
	if _mode == Mode.FALL:
		shown = _mode_left > _FALL_WAIT - 0.5
	if actor.visible != shown:
		actor.visible = shown
	var below := _course.ground_under(_at) if _mode == Mode.FLY else -1000.0
	_shadow.visible = below > -100.0 and shown
	if _shadow.visible:
		_shadow.position = _course.line.spot(Vector3(_at.x, _at.y, below + 0.12))
	var points := _open and not _finished and _mode != Mode.IN_LIFT and _mode != Mode.FALL
	if _pointer.visible != points:
		_pointer.visible = points
	if points:
		var goal := Vector3(_course.length + _RULES.END_DOOR, 0.0, _RULES.END_FLOOR)
		if not _course.line.straight and _at.x + _POINT_AHEAD < _course.length:
			# Along the course, not through the walls.
			goal = Vector3(_at.x + _POINT_AHEAD, _at.y * 0.5, 0.0)
		var door := _course.line.spot(goal)
		var here := _course.line.spot(_at)
		var way := door - here
		way.y = 0.0
		way = way.normalized() if way.length_squared() > 0.01 else Vector3.BACK
		# Tipped up, or it would be seen edge on.
		var tipped := (way + Vector3.UP * 1.1).normalized()
		_pointer.transform = Transform3D(Basis(tipped, Vector3.UP.cross(way), tipped.cross(Vector3.UP.cross(way))), here + Vector3(0.0, 8.0, 0.0))
	_sound_out()


func _walks() -> bool:
	return _pressed("forward", KEY_UP) or _pressed("back", KEY_DOWN) or _pressed("left", KEY_LEFT) or _pressed("right", KEY_RIGHT)


func _sound_out() -> void:
	if _finished:
		return
	var flies := _mode == Mode.FLY and _fuel > 0.0
	_hum("mine", 0.4 if flies and _blade_count > 1 else 0.0, 1.1 if _climbing else 0.7)
	_hum("low", 0.4 if flies and _blade_count == 1 else 0.0, 0.5 if not _climbing else 0.65)
	_hum("fan", clampf(_wind.length() / _WIND_MOST, 0.0, 1.0) * 0.6)
	var near := 60.0
	for index in range(maxi(_course.index_at(_at.x) - 1, 0), mini(_course.index_at(_at.x) + 2, _course.sections.size())):
		for whirl: _COURSE.Whirl in _course.sections[index].whirls:
			near = minf(near, Vector2(whirl.row.x - _at.x, _whirl_middle(whirl) - _at.y).length())
	_hum("whirl", 0.5 * (1.0 - near / 60.0))


## Looks the party up again. The Toon of somebody far away may not be there yet.
func _find_mates() -> void:
	for index in _mates.size():
		var mate := _mates[index]
		if mate.peer == 0:
			continue
		var actor := _actor() if index == 0 else _remote(mate.peer)
		if actor == mate.actor and (actor == null or is_instance_valid(actor)):
			continue
		_give_back(mate)
		mate.actor = actor
		mate.joint = null
		mate.joints.clear()
		mate.last = Vector3.ZERO
		if _begun:
			_hud.dress_mark(index, actor)


## A friend may be out of sight for a while, and then his own backpack must be back on.
func _give_back(mate: Mate) -> void:
	for stowed: Variant in mate.stowed:
		if is_instance_valid(stowed):
			(stowed as Node3D).visible = true
	mate.stowed.clear()
	if mate.hid and is_instance_valid(mate.actor):
		mate.actor.visible = true
	mate.hid = false
	mate.jump_left = 0.0


func _dress_marks() -> void:
	for index in _mates.size():
		_hud.dress_mark(index, _mates[index].actor)


func _remote(peer: int) -> ToonActor:
	return _toon.call("remote_actor", peer) as ToonActor


## The joint of the body that is showing now. A Toon has a simpler one for further away.
func _joint_of(mate: Mate) -> Node3D:
	if mate.joint != null and is_instance_valid(mate.joint) and mate.joint.is_visible_in_tree():
		return mate.joint
	for body: Node3D in mate.actor.lod_bodies():
		if not body.visible:
			continue
		if not mate.joints.has(body):
			mate.joints[body] = body.find_child("def_joint_attachFlower", true, false) as Node3D
			for node: Node in body.find_children("catalog_backpack", "Node3D", true, false):
				if (node as Node3D).visible:
					(node as Node3D).visible = false
					mate.stowed.append(node as Node3D)
			var torso := String(mate.actor.get("_built_torso"))
			mate.pack_at = _PACK_AT.get(torso.substr(0, 1), _PACK_AT["m"])
		mate.joint = mate.joints[body]
	return mate.joint


## Everybody's propeller, Red Tape and marker.
func _watch_mates(delta: float) -> void:
	_mate_wait -= delta
	if _mate_wait <= 0.0:
		_mate_wait = 0.5
		_find_mates()
	for index in _mates.size():
		var mate := _mates[index]
		var mine := index == 0
		if mate.actor == null or not is_instance_valid(mate.actor) or (mine and _mode == Mode.GONE):
			mate.pack.visible = false
			mate.ring.visible = false
			_hud.set_mark(index, 0.0, false)
			continue
		var here := _root.to_local(mate.actor.global_position)
		if not mine:
			_hide_jumps(mate, here, delta)
		var place := _course.line.place_of(here)
		var along := place.x / maxf(_course.length, 1.0)
		var near := absf(place.y) < 60.0 and along > -0.5 and along < 1.5
		_hud.set_mark(index, along, near)
		var wears := near and mate.actor.visible and (_has_pack if mine else true)
		var joint := _joint_of(mate) if wears else null
		mate.pack.visible = wears and joint != null
		if mate.pack.visible:
			var back := joint.global_transform
			mate.size = back.basis.x.length()
			mate.pack.global_transform = Transform3D((back.basis.orthonormalized() * _PACK_TURN).scaled_local(Vector3.ONE * mate.size), back * mate.pack_at)
			_turn_blades(mate, mine, delta)
		var wrapped := not _finished and _t < mate.tape_until and near and mate.actor.visible
		if wrapped and mate.tape_until - _t < 5.0:
			wrapped = fposmod(_t, 0.4) < 0.25
		mate.ring.visible = wrapped
		if wrapped:
			mate.ring.position = here + Vector3(0.0, 1.1, 0.0)
			mate.ring.rotate_y(delta * 4.0)


func _turn_blades(mate: Mate, mine: bool, delta: float) -> void:
	var turns := 1.5
	if mine:
		turns = 0.0 if _mode == Mode.STAND or _mode == Mode.IN_LIFT else (2.5 if _climbing else 1.5)
		var look := 0
		if _warning != "":
			look = 2 if _warning.begins_with("Incoming") else 1
		mate.light.material_override = _lights[look]
		for blade in 3:
			mate.blades[blade].visible = blade < _blade_count or _ended
	mate.rotor.rotate_y(TAU * turns * delta)


## A friend who starts again after a fall crosses a lot of the shaft at once. Nobody sees it.
func _hide_jumps(mate: Mate, here: Vector3, delta: float) -> void:
	if mate.last != Vector3.ZERO and delta > 0.0 and here.distance_to(mate.last) > maxf(70.0 * delta, 3.0):
		mate.jump_left = 0.15
	mate.last = here
	if mate.jump_left > 0.0:
		mate.jump_left -= delta
		if mate.actor.visible:
			mate.actor.visible = false
			mate.hid = true
	elif mate.hid:
		mate.actor.visible = true
		mate.hid = false


func _draw_hud(delta: float) -> void:
	_hud.fit()
	if _hint_left > 0.0:
		_hint_left -= delta
		if _hint_left <= 0.0:
			_hint_text = ""
	if _has_pack and _climbing and _hint_text.begins_with("Hold "):
		_say("", 0.0)
	if _tape_until > 0.0 and _t >= _tape_until and not _finished:
		_tape_until = -1.0
		_sfx("tape_off", 0.7)
		_say("Your Red Tape ran out.", 3.0)
	if _warning != "" and _mode != Mode.IN_LIFT:
		_hud.say(_warning, true)
	else:
		_hud.say(_hint_text, false)
	_hud.blink(_t)
	_hud.show_gauge(not _ended)
	_hud.set_fuel(_fuel if _has_pack else 0.0)
	_hud.set_blades(_blade_count if _has_pack else 0)
	_hud.set_jokes(_jokes)
	_hud.set_tape(clampf((_tape_until - _t) / _RULES.TAPE_TIME, 0.0, 1.0))
	_hud.set_clock(_RULES.EXIT_TIME - (_t - _opened_at) if _open else _RULES.LIMIT - _t)


## Holds the view where it is, then slides it over to the Toon.
func _move_camera_over() -> void:
	_cam_from = _eye
	_turn_from = _cam_turn
	_cam_blend = 0.0


func _process(delta: float) -> void:
	if not _steps.is_empty():
		_build_some(4000)
	if not _live or not _playing or _root == null or _camera == null or not is_instance_valid(_camera):
		return
	if not _begun:
		_aim_intro()
		return
	if _mode == Mode.GONE and _finished:
		return
	_aim(delta)


func _aim(delta: float) -> void:
	var ends := _ended or _mode == Mode.IN_LIFT
	_cam_back = move_toward(_cam_back, 26.0 if ends else 20.0, 8.0 * delta)
	_cam_tilt = move_toward(_cam_tilt, 18.0 if ends else 12.5, 8.0 * delta)
	if _cam_tilt != _tilt_was:
		_tilt_was = _cam_tilt
		var down := deg_to_rad(_cam_tilt)
		_tilt_basis = Basis.looking_at(Vector3(0.0, -sin(down), cos(down)), Vector3.UP)
	if _mode != Mode.FALL and _mode != Mode.SPUN:
		# It follows up and down a little late, and never far behind.
		var gap := _at.z - _cam_high
		if absf(gap) > 0.5:
			_cam_high += (gap - signf(gap) * 0.5) * (1.0 - exp(-(3.0 if gap > 0.0 else 9.0) * delta))
		_cam_high = clampf(_cam_high, _at.z - 15.0, _at.z + 15.0)
		var tilt := deg_to_rad(_cam_tilt)
		var room := _course.line.room_at(_at.x)
		var focus := Vector3(minf(_at.x, _course.length + 44.0), clampf(_at.y, room.x + 10.0, room.y - 10.0), _cam_high + _COURSE.TALL)
		# It looks a little ahead round a bend, and goes round with the Toon.
		_cam_turn = _course.line.look_at(_at.x)
		_eye = _course.line.spot(focus) + Basis(Vector3.UP, -_cam_turn) * Vector3(0.0, sin(tilt), -cos(tilt)) * _cam_back
	var eye := _eye
	var turn := _cam_turn
	if _cam_blend < 1.0:
		_cam_blend = minf(_cam_blend + delta / 0.4, 1.0)
		eye = _cam_from.lerp(_eye, smoothstep(0.0, 1.0, _cam_blend))
		turn = lerp_angle(_turn_from, _cam_turn, smoothstep(0.0, 1.0, _cam_blend))
	_camera.global_transform = Transform3D(_root.global_basis * Basis(Vector3.UP, -turn) * _tilt_basis, _root.to_global(eye))
	_course.clear_view(_course.line.place_of(eye), _middle(), _course.index_at(_at.x))


## The briefing: over the start platform, a propeller, the first lamp and a Legal Eagle.
func _aim_intro() -> void:
	var eye := Vector3(-30.0, 0.0, 11.0)
	var look := Vector3(40.0, 0.0, 0.0)
	if _now < 8.0:
		var shot := _shot(eye + Vector3(_now * 1.5, 0.0, 0.0), look)
		var blend := smoothstep(0.0, 1.0, _now / 5.0)
		_camera.global_transform = _root.global_transform * Transform3D(Basis(_intro_from.basis.get_rotation_quaternion().slerp(shot.basis.get_rotation_quaternion(), blend)), _intro_from.origin.lerp(shot.origin, blend))
		return
	if _now < 12.0:
		look = Vector3(-14.0, 0.0, 5.0)
		eye = look + Vector3(-13.0, 7.0 - (_now - 8.0), 3.0)
	elif _now < 16.0 and not _course.lamps.is_empty():
		look = _course.lamps[0] + Vector3(0.0, 0.0, 1.0)
		eye = look + Vector3(-28.0, 9.0 - (_now - 12.0) * 2.0, 10.0)
	else:
		look = _COGS.guide_middle() + Vector3(0.0, 0.0, 1.0)
		eye = look + Vector3(-20.0, -7.0 + (_now - 16.0) * 0.6, 1.5)
	_camera.global_transform = _root.global_transform * _shot(eye, look)


static func _shot(eye: Vector3, look: Vector3) -> Transform3D:
	var from := _RULES.spot(eye)
	return Transform3D(Basis.looking_at(_RULES.spot(look) - from, Vector3.UP), from)


## Playing alone runs the same server code on this computer.
func _report(op: String, n: int, x: float = 0.0, y: float = 0.0, h: float = 0.0) -> void:
	if send_to.is_valid():
		send_to.call(op, n, x, y, h)
		return
	if ToonNet.networked():
		ToonNet.cogdo_act(_district, _slug, _run_id, op, n, x, y, h)
		return
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null:
		runs.call("cogdo_act", _district, _slug, _run_id, ToonNet.peer_id(), op, n, x, y, h)


## The top floor's battle reads Laff from the visit, not from this Toon.
func _report_laff(loadout: ToonLoadout) -> void:
	_report("laff", loadout.hp, float(loadout.max_hp))


func _loadout() -> ToonLoadout:
	return _toon.call("battle_loadout") as ToonLoadout if _toon != null and is_instance_valid(_toon) else null


## The Toon's body stands in the street beside the script that drives it.
func _body() -> Node3D:
	if _toon == null or not is_instance_valid(_toon) or _toon.get_parent() == null:
		return null
	return _toon.get_parent().get_node_or_null("Player") as Node3D


func _actor() -> ToonActor:
	if _toon == null or not is_instance_valid(_toon):
		return null
	return _toon.call("battle_actor") as ToonActor


## Can come at any time, even before prepare(). Everything borrowed goes back.
func clear() -> void:
	for mate: Mate in _mates:
		_give_back(mate)
	if _playing:
		if _camera != null and is_instance_valid(_camera):
			_camera.environment = _old_env
			_camera.far = _old_far
			_camera.keep_aspect = Camera3D.KEEP_WIDTH
			_camera.fov = 52.0
		if _toon != null and is_instance_valid(_toon):
			var actor := _actor()
			if actor != null and _mode != Mode.GONE:
				actor.visible = true
			_toon.call("show_street_buttons", true)
	if _card != null and is_instance_valid(_card) and _card.has_method("quiet"):
		_card.call("quiet")
	_mates.clear()
	_steps.clear()
	_streams.clear()
	_voices.clear()
	_loops.clear()
	_lights.clear()
	_hints.clear()
	_asked_joke.clear()
	_asked_tape.clear()
	_asked_look.clear()
	_taped.clear()
	_plucked.clear()
	_card = null
	_course = null
	_cogs = null
	_hud = null
	_env = null
	_old_env = null
	_camera = null
	_shadow = null
	_pointer = null
	_first_look = null
	_spun_by = null
	_root = null
	_live = false
	_playing = false
	_begun = false
	_finished = false
	_settled = false
	_run_id = -1
	_seat = 0
	_now = -1.0
	_t = 0.0
	_act_at = 0
	_mode = Mode.STAND
	_at = Vector3.ZERO
	_go = Vector3.ZERO
	_wind = Vector3.ZERO
	_spin = 0.0
	_mode_left = 0.0
	_has_pack = false
	_climbing = false
	_fuel = 0.0
	_blade_count = 3
	_stood = 0.0
	_safe_until = 0.0
	_tape_until = -1.0
	_ended = false
	_open = false
	_opened_at = 0.0
	_alerted = false
	_tune_now = ""
	_asked_land = -10.0
	_asked_door = -10.0
	_in_door = false
	_shut_left = _SHUT_WAIT
	_jokes = 0
	_hint_text = ""
	_hint_left = 0.0
	_warning = ""
	_intro_phase = -1
	_cam_back = 20.0
	_cam_tilt = 12.5
	_tilt_was = -1.0
	_cam_blend = 1.0
	_cam_turn = 0.0
	_mate_wait = 0.0
	_bump_wait = 0.0
	for child in get_children():
		child.queue_free()
