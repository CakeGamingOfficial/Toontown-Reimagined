extends Node
## Trial and Error, the Protobot Field Office's game. Four Think Tanks each try out an awful
## gadget on the Toons. Every trial lights some red buttons, and pressing them all overheats
## the one who runs it. Four of them open the way out for 60 seconds.
## cog_building.gd drives this the way it drives the Office Maze, with the same functions.
## The trials and Rough Drafts come from field_trials_sim.gd, and the server's half is in
## field_trials_rules.gd. Nothing is loaded, built or thrown away while the game is going.

const _ART := "res://assets/buildings/field_office/protobot/"
const _EXIT := _ART + "test_exit.glb"
const _BUTTON := _ART + "wrong_button.glb"
const _PLATFORM := _ART + "float_platform.glb"
const _HOT_HEAD := _ART + "think_tank_overheated.glb"
const _MEMO := "res://assets/buildings/field_office/field_maze_memo.glb"
const _ARROW := "res://assets/buildings/field_office/field_arrow.glb"
const _BOOM := "res://assets/battle/props/explosion.glb"
const _SIM := preload("res://scenes/buildings/field_trials_sim.gd")
const _GAME := preload("res://scenes/buildings/field_trials_rules.gd")
const _PLACE := preload("res://scenes/buildings/field_trials_place.gd")
const _ROOMS := preload("res://scenes/buildings/field_trials_rooms.gd")
const _SHEET := preload("res://scenes/buildings/field_trials_sheet.gd")
const _HUD := preload("res://scenes/buildings/field_trials_hud.gd")
const _CARD := preload("res://scenes/buildings/field_card.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _DARK := preload("res://scenes/buildings/field_trials_dark.gdshader")

const _MUSIC := "res://assets/cog_hq/audio/CHQ_FACT_bg.ogg"
const _RUSH := "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg"
const _LIGHT_UP := "res://assets/cog_hq/audio/CHQ_FACT_switch_popup.ogg"
const _PUSH := "res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg"
const _DOOR := "res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg"
const _SPY := "res://assets/cog_hq/audio/CHQ_GOON_tractor_beam_alarmed.ogg"
const _PULL := "res://assets/cog_hq/audio/CBHQ_CFO_magnet_on.ogg"
const _LAMPS_OFF := "res://assets/cog_hq/audio/LB_laser_beam_off_2.ogg"
const _LAMPS_ON := "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg"
const _FREEZE := "res://assets/audio/sfx/MG_sfx_ice_force_increase_3sec.ogg"
const _SHRINK := "res://assets/audio/battle/SA_head_shrink_only.ogg"
const _GROW := "res://assets/audio/battle/SA_head_grow_back_only.ogg"
const _STEAM := "res://assets/audio/battle/SA_hot_air.ogg"
const _THUD := "res://assets/audio/battle/Toon_bodyfall_synergy.ogg"
const _HIT := "res://assets/audio/sfx/tt_s_ara_cmg_toonHit.ogg"
const _BUBBLE := "res://assets/audio/sfx/GUI_balloon_popup.ogg"
const _PICKUP := "res://assets/audio/sfx/MG_maze_pickup.ogg"
const _WIN := "res://assets/audio/sfx/MG_win.ogg"
const _LOSE := "res://assets/audio/sfx/MG_lose.ogg"
const _SOUNDS: Array[String] = [_LIGHT_UP, _PUSH, _DOOR, _SPY, _PULL, _LAMPS_OFF, _LAMPS_ON, _FREEZE, _SHRINK, _GROW, _STEAM, _THUD, _HIT, _BUBBLE, _PICKUP, _WIN, _LOSE]
const _VOICES := 8

const _TICK := 0.05
const _INTRO_TIME := 24.0
const _ALERT := 60.0
const _EXIT_TIME := 60.0
const _PERFECT := 90.0
const _MAX_TIME := 210.0
const _RUN := 11.2
const _RUN_SMALL := 8.5
const _HOP := 15.0
const _GRAVITY := 33.0
## In Low Gravity a jump is a little higher and takes twice as long.
const _HOP_LOW := 8.6
const _GRAVITY_LOW := 9.0
## A jump still counts this long after a Toon steps off an edge.
const _LATE_JUMP := 0.15
## How quickly this Toon's feet grip on the ice, a second.
const _GRIP := 2.2
const _SMALL := 0.55
const _DECK_UP := 5.0
const _STEP_UP := 2.4
const _SLIP_TIME := 2.25
const _HURT_WAIT := 2.0
const _PUSH_OUT := 8.0
const _BODY := 2.6
const _BODY_SMALL := 2.1
## Higher than this, nobody on the floor can reach a Toon.
const _SAFE_UP := 2.0
const _EXIT_AT := Vector2(0.0, -41.0)
const _EXIT_REACH := 4.5
const _BUBBLE_REACH := 3.6
const _HEAL_INK := Color(0.0, 0.9, 0.0)
const _RIDE_FOV := 52.0
const _FOV := 40.2
const _NEAR := 5.0
const _REACH := 50.0
const _DOOR_TIME := 1.5
const _MOST_SPOTS := 24
## Nothing stands here in any room, so the briefing shows a Rough Draft in it.
const _INTRO_DRAFT := Vector2(0.0, 35.0)

const _INTRO: PackedStringArray = [
	"Toon Resistance here! This is a %s Field Office!\nFour Think Tanks have our Jokes, and they test\ntheir awful gadgets on any Toon who comes by!",
	"Every trial lights up some red buttons. Get close\nto one and press %s to jump on it. Press them all,\nand the Think Tank who runs the trial overheats!",
	"Rough Drafts run after every Toon they see,\nso get out of sight behind the walls!\nFour hot heads, and the big door opens!",
]
const _TIPS: PackedStringArray = [
	"LOW GRAVITY!\nHop up the platforms to the buttons!",
	"SLIPPERY ICE!\nYou'll slide, and so will they!",
	"SHRINK!\nTiny Toons are hard to spot!",
	"LIGHTS OUT!\nFollow the glow of the red buttons!",
]
const _HOLE_TIP := "SHRINK!\nTiny Toons are hard to spot,\nand they fit through the mouse holes!"
const _HOT_LINES: PackedStringArray = ["", "One hot head! Three to go!", "Two hot heads! Two to go!", "Three hot heads! One to go!", ""]


class Stand:
	var node: Node3D
	var cap: MeshInstance3D
	var cap_y := 0.0
	var glow: MeshInstance3D
	var deck: Node3D
	var stair: Node3D
	var deck_mesh: MeshInstance3D
	var stair_mesh: MeshInstance3D
	var shadows: Array[MeshInstance3D] = []
	## How far its platforms are up, 0 to 1, and how far the button is out.
	var lift := 0.0
	var out := 0.0
	var thin := false


class Look:
	var actor: StreetCog
	var size := 1.0
	var tag: Label3D
	var at := Vector2.ZERO
	var h := 0.0
	var told := 9.0


class Tank:
	var actor: StreetCog
	var head: MeshInstance3D
	var lamp: MeshInstance3D
	var puffs: Array[MeshInstance3D] = []
	var hot := -1.0


class Joke:
	var node: Node3D
	var from := Vector2.ZERO
	var at := Vector2.ZERO
	var age := -1.0
	var asked := false


class Bubble:
	var skin: MeshInstance3D
	var tag: Label3D
	var used := false
	var age := -1.0


class Boom:
	var node: MeshInstance3D
	var age := -1.0


## What the exit did to this Toon's Laff: more than 0 for a heal, less for a loss.
var last_heal: int = 0
## For tests: called in place of the server with op, n, x, y and h.
var send_to: Callable
## For tests: which Toon of the party this is, so that two can be tried on one computer.
var play_as := 0
var _live := false
var _playing := false
var _begun := false
var _finished := false
var _settled := false
var _sad := false
var _left := false
var _run_id := -1
var _district := 0
var _slug := ""
var _stars := 1
var _party_size := 1
var _seat := 0
var _seed := 1
var _toon: Node
var _card: Node
var _hud: _HUD
var _root: Node3D
var _steps: Array[Callable] = []
var _sim: _SIM
var _place: _PLACE
var _rooms: _ROOMS
var _acts: Array = []
var _act_at := 0
var _now := -1.0
## How far this frame is between the last two steps, 0 to 1, and behind the server's clock.
var _part := 0.0
var _behind := 0.0
var _opened_at := -1.0
var _alerted := false
var _hints: Dictionary[String, bool] = {}
var _effect := -1
var _spot := Vector2.ZERO
var _glide := Vector2.ZERO
var _high := 0.0
var _rise := 0.0
var _air := false
var _late := 0.0
var _heading := 0.0
var _speed := 0.0
var _slip := 0.0
var _hurt := 0.0
var _jump_was := true
var _ask_wait := 0.0
var _look_wait := 0.0
## How small Toons are now, 0 to 1, and how dark it is.
var _small := 0.0
var _dark := 0.0
var _icy := 0.0
var _sizes: Dictionary[ToonActor, float] = {}
var _memos := 0
var _dropped := 0
var _hot := 0
var _near_was := 0.05
var _intro_phase := -1
var _intro_from := Vector3.ZERO
var _intro_basis := Basis.IDENTITY
var _look_at := Vector2.ZERO
var _stands: Array[Stand] = []
var _drafts: Array[Look] = []
var _tanks: Array[Tank] = []
var _jokes: Array[Joke] = []
var _bubbles: Array[Bubble] = []
var _booms: Array[Boom] = []
var _boom_mats: Array[Material] = []
var _rings: Array[MeshInstance3D] = []
var _glow_mesh: ArrayMesh
var _shadow_mesh: ArrayMesh
var _hot_mesh: Mesh
var _hot_mats: Array[Material] = []
var _gray: StandardMaterial3D
var _solid_deck: Material
var _thin_deck: StandardMaterial3D
var _ice: MeshInstance3D
var _ice_mat: StandardMaterial3D
var _dark_rect: ColorRect
var _dark_mat: ShaderMaterial
var _dark_spots := PackedVector4Array()
var _dark_inks := PackedVector3Array()
var _dark_count := 0
var _board_words: Label3D
var _door: Node3D
var _red: StandardMaterial3D
var _green: StandardMaterial3D
var _lit: StandardMaterial3D
var _pointer: Node3D
var _bob_arrow: Node3D
var _voices: Array[AudioStreamPlayer] = []
var _cut: Array[float] = []
var _voice_at := 0
var _streams: Dictionary[String, AudioStream] = {}
var _peers := PackedInt32Array()
var _pals: Array[ToonActor] = []
var _party_wait := 0.0
var _map_wait := 0.0
var _faces_done: Array[bool] = [false, false, false, false]


func _ready() -> void:
	# Lower priorities run first. The street camera is 0, so this aims after it.
	process_priority = 20


func busy() -> bool:
	return _live


## Every model and picture the lab needs, for whoever wants to read them ahead of time.
static func files(layout: int) -> PackedStringArray:
	var found := _ROOMS.files(_GAME.clean_layout(layout))
	found.append_array(PackedStringArray([_EXIT, _BUTTON, _PLATFORM, _HOT_HEAD, _MEMO, _ARROW, _BOOM]))
	found.append_array(PackedStringArray(["res://assets/cogs/heads/rd.glb", "res://assets/cogs/heads/tk.glb"]))
	found.append_array(_HUD.files())
	found.append_array(_CARD.files())
	return found


## Where the elevator's doors stand, from the middle of the lab.
static func elevator_frame() -> Transform3D:
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0.0, 0.0, 44.5))


func prepare(run: Dictionary, origin: Vector3, card: Node = null) -> void:
	if _live and _run_id == int(run.get("id", -1)):
		return
	clear()
	_live = true
	_run_id = int(run.get("id", -1))
	_district = int(run.get("district", 0))
	_slug = String(run.get("slug", ""))
	_stars = clampi(int(run.get("office_stars", 1)), 1, _RULES.MAX_STARS)
	_seed = maxi(int(run.get("maze_seed", 1)), 1)
	_party_size = _RULES.maze_team(run)
	_card = card
	_root = Node3D.new()
	_root.name = "FieldTrials"
	_root.position = origin
	add_child(_root)
	_place = _PLACE.new()
	_steps = [_open_place.bind(int(run.get("layout", 1)))]


## The room's math takes a few frames' worth of time, so it has a turn of its own. All of it in
## one frame would freeze the elevator ride, and _process does a little each frame.
func _open_place(layout: int) -> void:
	_place.open(layout)
	_rooms = _ROOMS.new()
	_steps = [_build_mats]
	_steps.append_array(_rooms.steps(_root, _place))
	_steps.append(_build_exit)
	for index: int in _place.buttons.size():
		_steps.append(_build_stand.bind(index))
	_steps.append_array([_build_bubbles, _build_ice, _build_rings, _build_dark, _build_booms, _build_jokes, _build_arrows, _load_hot_head] as Array[Callable])
	for index: int in _GAME.TRIALS:
		_steps.append(_build_tank.bind(index))
	for index: int in _GAME.drafts(_stars, _party_size):
		_steps.append(_build_draft.bind(index))
	_steps.append(_build_voices)
	for path: String in _SOUNDS:
		_steps.append(_build_sound.bind(path))
	_steps.append(_build_hud)
	_steps.append(_build_card)


## Builds for this long, or all that is left when there is no time to wait. A job that isn't
## finished says so and goes back to the front.
func _build_some(budget_usec: int) -> void:
	var from := Time.get_ticks_usec()
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		var more: Variant = step.call()
		if more is bool and bool(more):
			_steps.push_front(step)
		if budget_usec > 0 and Time.get_ticks_usec() - from > budget_usec:
			return


func play(run: Dictionary, delta: float, toon: Node) -> void:
	if toon == null or not _live or _root == null:
		return
	_toon = toon
	_build_some(0)
	if _body() == null:
		return
	if not _playing:
		_start(run)
	_tick_clock(delta)
	_hud.tick(delta)
	_tick_voices(delta)
	var over := String(run.get("state", "")) == "mazeend"
	if _now < _INTRO_TIME and not over:
		_play_intro(delta)
		return
	if not _begun:
		_begin_game()
	_hurt = maxf(_hurt - delta, 0.0)
	_slip = maxf(_slip - delta, 0.0)
	_ask_wait = maxf(_ask_wait - delta, 0.0)
	_read_party(delta)
	_read_needs(run)
	_catch_up(_now - _INTRO_TIME)
	_change_effect()
	_place_drafts(delta)
	_move_stands(delta)
	if over and not _sad:
		_end_game(run)
	elif not _left and not _sad:
		_walk(delta)
		_touch_things(delta)
		_reach_exit()
	elif not _sad:
		_speed = 0.0
		_toon.call("walk_held", 0.0, delta)
	_size_toons(delta)
	_draw_effects(delta)
	_draw_tanks(delta)
	_draw_door()
	_draw_jokes(delta)
	_draw_bubbles(delta)
	_draw_booms(delta)
	_draw_arrows()
	_draw_hud(delta)


func _start(run: Dictionary) -> void:
	_playing = true
	last_heal = 0
	var index := 0
	var mine := _me()
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == mine:
			_seat = index
		index += 1
	# The server counted the party as this floor began, and everybody has to use that number.
	var game: Variant = run.get("game")
	if game is Dictionary:
		_party_size = clampi(int((game as Dictionary).get("party", _party_size)), 1, 4)
	_sim = _SIM.new()
	_sim.tell = _hear
	_sim.begin(_seed, _stars, _party_size, _place)
	_toon.call("hold_for_battle", true)
	_toon.call("show_street_buttons", false)
	_tune(_MUSIC, 0.8)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_near_was = camera.near
		_intro_from = camera.global_position
		_intro_basis = camera.global_basis.orthonormalized()


## The server publishes the clock twenty times a second. Following it a hair behind keeps
## the Cogs smooth, and no message is ever used late.
func _tick_clock(delta: float) -> void:
	var told := float(ToonNet.latest(_channel()).get("age", 0.0))
	if _now < 0.0 or absf(told - _now) > 2.0:
		_now = told
		return
	var gap := told - _now
	_now = clampf(_now + delta * (1.0 + clampf((gap - 0.08) * 2.0, -0.5, 2.0)), _now, maxf(told, _now))


func _channel() -> String:
	return "cogdo:%d:%s:%d" % [_district, _slug, _run_id]


## The Toons stand in a row by the elevator, and the sign says what comes first.
func _begin_game() -> void:
	_begun = true
	if _card != null:
		_card.call("quiet")
	for index: int in _drafts.size():
		_drafts[index].actor.visible = true
		if index < _sim.drafts.size():
			_drafts[index].at = Vector2(_sim.drafts[index].x, _sim.drafts[index].z)
	_spot = Vector2((float(_seat) - float(_party_size - 1) * 0.5) * 4.0, _PLACE.START.y)
	_look_at = _spot
	for bubble: Bubble in _bubbles:
		bubble.skin.visible = true
		bubble.tag.visible = true
	_heading = 0.0
	_high = 0.0
	_air = false
	_glide = Vector2.ZERO
	_toon.call("visit_friend", _to_world(_spot, 0.0), _heading)
	_hud.visible = true
	_hud.say("The first trial is...", 2.5)
	_name_trial(_sim.order[0])


func _reach_exit() -> void:
	var far := _spot.distance_to(_EXIT_AT)
	if not _sim.opened:
		if far < _EXIT_REACH:
			_hint("shut", "Overheat all four Think Tanks\nto open this door!", 3.0)
		return
	if far > _EXIT_REACH:
		return
	_left = true
	_end_hop()
	_report("door", 0, 0.0, 0.0, 0.0)
	_sfx(_WIN)
	_tune("", 0.0)
	_hud.say("Waiting for other Toons..." if _party_size > 1 else "")


## Five seconds on whoever is left, then the elevator.
func _end_game(run: Dictionary) -> void:
	_speed = 0.0
	if _finished:
		_toon.call("walk_held", 0.0, 0.0)
		return
	_finished = true
	_end_hop()
	var actor := _actor()
	if actor != null:
		actor.clear_gesture()
	if (run.get("maze_doors", []) as Array).has(_me()):
		_left = true
		_hud.say("")
		return
	_memos = 0
	_hud.set_memos(0)
	_sfx(_LOSE)
	_hud.say("Oh no, time ran out! You lost your Jokes.", 5.0)
	if actor != null:
		actor.play_gesture("sad-neutral", 1.0, true)


## Whoever got out gets Laff for the score. Whoever missed it loses some, but never the
## last point.
func settle(run: Dictionary) -> void:
	if not _live or not _playing or _settled:
		return
	_settled = true
	var loadout := _loadout()
	if loadout != null and loadout.hp > 0:
		var had := loadout.hp
		if (run.get("maze_doors", []) as Array).has(_me()):
			var memos := (run.get("maze_memos", []) as Array).size()
			_toon.call("heal", int(round(_score(memos, float(run.get("maze_time", _GAME.LIMIT))) * float(_RULES.big_heal(_stars)))))
		else:
			var penalty := mini(_RULES.missed_exit(_stars), loadout.hp - 1)
			if penalty > 0:
				loadout.take_damage(penalty)
				loadout.save()
		last_heal = loadout.hp - had
		_report_laff(loadout)
	var actor := _actor()
	if actor != null:
		actor.clear_gesture()


func _score(memos: int, taken: float) -> float:
	var on_time := 1.0 - clampf(taken - _PERFECT, 0.0, _MAX_TIME) / _MAX_TIME
	return clampf(float(memos) / float(_GAME.most_jokes(_stars, _party_size)) * 0.7 + on_time * 0.5, 0.0, 1.0)


## The top floor's battle reads Laff from the visit, not from this Toon.
func _report_laff(loadout: ToonLoadout) -> void:
	_report("laff", loadout.hp, float(loadout.max_hp), 0.0, 0.0)


func clear() -> void:
	for actor: ToonActor in _sizes:
		if is_instance_valid(actor):
			actor.scale = Vector3.ONE * _sizes[actor]
	_sizes.clear()
	if _playing:
		if is_instance_valid(_toon):
			_toon.call("show_street_buttons", true)
		var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
		if camera != null:
			camera.keep_aspect = Camera3D.KEEP_WIDTH
			camera.fov = _RIDE_FOV
			camera.near = _near_was
	if is_instance_valid(_card):
		_card.call("quiet")
	_live = false
	_playing = false
	_begun = false
	_finished = false
	_settled = false
	_sad = false
	_left = false
	_run_id = -1
	_party_size = 1
	_seat = 0
	_card = null
	_hud = null
	_root = null
	_steps.clear()
	_sim = null
	_place = null
	_rooms = null
	_acts = []
	_act_at = 0
	_now = -1.0
	_part = 0.0
	_behind = 0.0
	_opened_at = -1.0
	_alerted = false
	_hints.clear()
	_effect = -1
	_glide = Vector2.ZERO
	_high = 0.0
	_rise = 0.0
	_air = false
	_speed = 0.0
	_slip = 0.0
	_hurt = 0.0
	_jump_was = true
	_ask_wait = 0.0
	_look_wait = 0.0
	_small = 0.0
	_dark = 0.0
	_icy = 0.0
	_memos = 0
	_dropped = 0
	_hot = 0
	_intro_phase = -1
	_stands.clear()
	_drafts.clear()
	_tanks.clear()
	_jokes.clear()
	_bubbles.clear()
	_booms.clear()
	_boom_mats.clear()
	_rings.clear()
	_hot_mesh = null
	_hot_mats.clear()
	_ice = null
	_dark_rect = null
	_dark_mat = null
	_board_words = null
	_door = null
	_pointer = null
	_bob_arrow = null
	_voices.clear()
	_cut.clear()
	_voice_at = 0
	_streams.clear()
	_peers.clear()
	_pals.clear()
	_party_wait = 0.0
	_map_wait = 0.0
	_faces_done = [false, false, false, false]
	for child: Node in get_children():
		child.queue_free()


# ---- Building the lab ----


func _build_mats() -> void:
	_red = _glow(Color(1.0, 0.16, 0.1))
	_green = _glow(Color(0.25, 1.0, 0.3))
	_lit = _glow(Color(1.0, 0.95, 0.45))
	_gray = _glow(Color(0.29, 0.31, 0.345))


func _glow(ink: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = ink
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return made


func _put(path: String, at: Vector3, turn: float) -> Node3D:
	var made := (load(path) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation_degrees.y = turn
	_root.add_child(made)
	return made


func _sign(text: String, ink: Color, edge: Color, size: float) -> Label3D:
	var made := Label3D.new()
	made.text = text
	made.font = ToonGui.sign_font()
	made.font_size = 64
	made.pixel_size = size
	made.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	made.modulate = ink
	made.outline_size = 16
	made.outline_modulate = edge
	_root.add_child(made)
	return made


func _haze(ink: Color) -> StandardMaterial3D:
	var made := _glow(ink)
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return made


func _flat(mesh: Mesh) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.visible = false
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(made)
	return made


func _build_exit() -> void:
	var made := _put(_EXIT, Vector3(0.0, 0.0, -44.9), 0.0)
	_door = made.find_child("door", true, false) as Node3D
	# What shows through the doorway once the door is down.
	var card := QuadMesh.new()
	card.size = Vector2(13.6, 12.2)
	card.material = _glow(Color(0.02, 0.05, 0.1))
	var dark := MeshInstance3D.new()
	dark.mesh = card
	dark.position = Vector3(0.0, 6.2, -44.6)
	_root.add_child(dark)
	_board_words = _sign("", Color.WHITE, Color(0.0, 0.1, 0.3), 0.032)
	_board_words.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_board_words.outline_size = 0
	_board_words.rotation_degrees.x = -14.0
	_board_words.position = Vector3(-18.3, 4.7, -41.55)


func _build_stand(index: int) -> void:
	var at := _place.buttons[index]
	var stand := Stand.new()
	stand.node = _put(_BUTTON, Vector3(at.x, 0.0, at.y), 0.0)
	stand.cap = stand.node.find_child("button", true, false) as MeshInstance3D
	stand.cap_y = stand.cap.position.y
	stand.cap.position.y = stand.cap_y - 0.75
	stand.cap.material_override = _gray
	if index == 0:
		_make_shared()
	stand.glow = _flat(_glow_mesh)
	stand.deck = _put(_PLATFORM, Vector3(at.x, 0.0, at.y), 0.0)
	stand.deck.scale = Vector3.ONE * _PLACE.DECK / 5.0
	var stair := _place.stairs[index]
	stand.stair = _put(_PLATFORM, Vector3(stair.x, 0.0, stair.y), 0.0)
	stand.stair.scale = Vector3.ONE * _PLACE.STEP / 5.0
	stand.deck_mesh = stand.deck.find_child("float_platform", true, false) as MeshInstance3D
	stand.stair_mesh = stand.stair.find_child("float_platform", true, false) as MeshInstance3D
	if stand.deck_mesh == null:
		stand.deck_mesh = stand.deck as MeshInstance3D
		stand.stair_mesh = stand.stair as MeshInstance3D
	for spot: Vector2 in [at, stair]:
		var shadow := _flat(_shadow_mesh)
		shadow.position = Vector3(spot.x, 0.095, spot.y)
		stand.shadows.append(shadow)
	stand.deck.visible = false
	stand.stair.visible = false
	if _thin_deck == null:
		var drawn := stand.deck_mesh.get_active_material(0) as BaseMaterial3D
		_thin_deck = drawn.duplicate() as StandardMaterial3D
		_thin_deck.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_thin_deck.albedo_color.a = 0.3
	_stands.append(stand)


## The red light round a lit button, and the shadow under a platform.
func _make_shared() -> void:
	var light := _SHEET.new()
	light.soft_ring(Vector2.ZERO, 1.9, 4.2, 0.0, Color(1.0, 0.25, 0.1, 0.8), Color(1.0, 0.25, 0.1, 0.0), 0.0, TAU, 28)
	_glow_mesh = light.mesh(_ROOMS.paper("", true))
	var shadow := _SHEET.new()
	shadow.soft_ring(Vector2.ZERO, 0.0, 4.4, 0.0, Color(0.0, 0.0, 0.05, 0.55), Color(0.0, 0.0, 0.05, 0.0), 0.0, TAU, 20)
	_shadow_mesh = shadow.mesh(_ROOMS.paper("", true))


## Every Laff bubble floats over a little vent.
func _build_bubbles() -> void:
	var vent := _SHEET.new()
	vent.can(Vector3.ZERO, 1.5, 1.3, 0.3, Color(0.91, 0.447, 0.11))
	vent.can(Vector3(0.0, 0.3, 0.0), 1.0, 1.0, 0.07, Color(0.133, 0.188, 0.29))
	var vent_mesh := vent.mesh(_ROOMS.paper("", false))
	var skin := _SHEET.new()
	skin.ball(Vector3.ZERO, Vector3.ONE * 1.25, Color(1.0, 0.604, 0.847, 0.55), 16)
	skin.ball(Vector3(-0.5, 0.8, 0.7), Vector3.ONE * 0.26, Color(1.0, 1.0, 1.0, 0.95), 8)
	skin.ball(Vector3(1.4, -1.3, 0.3), Vector3.ONE * 0.35, Color(1.0, 0.604, 0.847, 0.6), 8)
	skin.ball(Vector3(-1.2, -1.6, 0.5), Vector3.ONE * 0.22, Color(1.0, 0.604, 0.847, 0.6), 8)
	var skin_mesh := skin.mesh(_ROOMS.paper("", true))
	for at: Vector2 in _place.bubbles:
		var base := _flat(vent_mesh)
		base.position = Vector3(at.x, 0.0, at.y)
		base.visible = true
		var bubble := Bubble.new()
		bubble.skin = _flat(skin_mesh)
		bubble.skin.position = Vector3(at.x, 2.6, at.y)
		bubble.tag = _sign("+%d" % _RULES.small_heal(_stars), _HEAL_INK, Color(0.0, 0.25, 0.0), 0.03)
		bubble.tag.position = Vector3(at.x, 5.0, at.y)
		# They stay away until the briefing is over, so that one can't hide what it shows.
		bubble.tag.visible = false
		_bubbles.append(bubble)


## One see-through sheet over the floor and the water, with skate lines on it.
func _build_ice() -> void:
	var sheet := _SHEET.new()
	var ink := Color(0.8, 0.94, 1.0, 0.6)
	sheet.plain(Vector3(-44, 0.12, -44), Vector3(44, 0.12, -44), Vector3(44, 0.12, 44), Vector3(-44, 0.12, 44), ink)
	for row: Array in _place.table["pools"]:
		sheet.plain(Vector3(float(row[0]), 0.5, float(row[1])), Vector3(float(row[2]), 0.5, float(row[1])), Vector3(float(row[2]), 0.5, float(row[3])), Vector3(float(row[0]), 0.5, float(row[3])), ink)
	for index: int in 110:
		var at := Vector2(fmod(float(index) * 37.7, 84.0) - 42.0, fmod(float(index) * 23.3, 82.0) - 41.0)
		var way := Vector2.from_angle(-0.7 + 0.15 * float(index % 3)) * (1.5 + float(index % 4))
		sheet.bar(at, at + way, 0.28, 0.14, Color(1.0, 1.0, 1.0, 0.8))
	_ice_mat = _ROOMS.paper("", true)
	_ice_mat.render_priority = -1
	_ice = _flat(sheet.mesh(_ice_mat))


## Purple rings show where a tiny Toon is, even behind a wall.
func _build_rings() -> void:
	var sheet := _SHEET.new()
	for index: int in 3:
		var from := 1.3 + float(index) * 0.45
		sheet.ring(Vector2.ZERO, from, from + 0.17, 0.0, Color(0.82, 0.4, 1.0, 0.95 - float(index) * 0.27), 0.0, TAU, 28)
	var paint := _ROOMS.paper("", true)
	paint.no_depth_test = true
	paint.render_priority = 1
	var mesh := sheet.mesh(paint)
	for index: int in 4:
		_rings.append(_flat(mesh))


func _build_dark() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_dark_rect = ColorRect.new()
	_dark_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark_mat = ShaderMaterial.new()
	_dark_mat.shader = _DARK
	_dark_rect.material = _dark_mat
	_dark_rect.visible = false
	layer.add_child(_dark_rect)
	_dark_spots.resize(_MOST_SPOTS)
	_dark_inks.resize(_MOST_SPOTS)


## Ten cards from the battle's explosion, shown one after another facing the camera.
func _build_booms() -> void:
	var made := (load(_BOOM) as PackedScene).instantiate()
	for index: int in 10:
		var found := made.find_child("boom%d" % index, true, false) as MeshInstance3D
		var source := found.get_active_material(0) as BaseMaterial3D if found != null else null
		if source == null:
			continue
		# Every frame is one square of the same sheet.
		var marks: PackedVector2Array = found.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var low := marks[0]
		var high := marks[0]
		for mark: Vector2 in marks:
			low = low.min(mark)
			high = high.max(mark)
		var card := _glow(Color.WHITE)
		card.albedo_texture = source.albedo_texture
		card.uv1_offset = Vector3(low.x, low.y, 0.0)
		card.uv1_scale = Vector3(high.x - low.x, high.y - low.y, 1.0)
		card.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		card.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		card.cull_mode = BaseMaterial3D.CULL_DISABLED
		_boom_mats.append(card)
	made.free()
	var quad := QuadMesh.new()
	quad.size = Vector2(8.0, 8.0)
	for index: int in 4:
		var boom := Boom.new()
		boom.node = _flat(quad)
		_booms.append(boom)


func _build_jokes() -> void:
	var packed := load(_MEMO) as PackedScene
	for index: int in _GAME.most_jokes(_stars, _party_size):
		var joke := Joke.new()
		joke.node = Node3D.new()
		var memo := packed.instantiate() as Node3D
		memo.scale = Vector3.ONE * 1.3
		joke.node.add_child(memo)
		joke.node.visible = false
		_root.add_child(joke.node)
		_jokes.append(joke)


func _build_arrows() -> void:
	var packed := load(_ARROW) as PackedScene
	var paint := _glow(Color(1.0, 1.0, 0.0))
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.alpha_scissor_threshold = 0.5
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pointer = _arrow(packed, paint, 5.0)
	_bob_arrow = _arrow(packed, paint, 8.0)


func _arrow(packed: PackedScene, paint: StandardMaterial3D, size: float) -> Node3D:
	var made := Node3D.new()
	var arrow := packed.instantiate() as Node3D
	arrow.scale = Vector3.ONE * size
	for item: Node in arrow.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		var drawn := mesh.get_active_material(0) as BaseMaterial3D
		if drawn != null:
			paint.albedo_texture = drawn.albedo_texture
		mesh.material_override = paint
	made.add_child(arrow)
	made.visible = false
	_root.add_child(made)
	return made


func _load_hot_head() -> void:
	var source := (load(_HOT_HEAD) as PackedScene).instantiate()
	var found := source.find_child("thinktank", true, false) as MeshInstance3D
	_hot_mesh = found.mesh
	for surface: int in found.mesh.get_surface_count():
		_hot_mats.append(found.get_active_material(surface))
	source.free()


func _build_tank(index: int) -> void:
	var booth := _rooms.booths[index]
	var tank := Tank.new()
	tank.actor = _make_cog("tk")
	_root.remove_child(tank.actor)
	booth.add_child(tank.actor)
	tank.actor.position = Vector3(0.0, 1.1, 3.4)
	tank.actor.rotation_degrees.y = 180.0
	tank.actor.visible = true
	tank.actor.play_attack("finger-wag", 0.1)
	tank.actor.play_step(false, float(index) * 0.4)
	tank.head = tank.actor.find_child("thinktank", true, false) as MeshInstance3D
	tank.lamp = booth.find_child("light", true, false) as MeshInstance3D
	var ball := SphereMesh.new()
	ball.radius = 0.6
	ball.height = 1.2
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = _haze(Color(0.95, 0.97, 1.0, 0.5))
	for puff: int in 4:
		var made := _flat(ball)
		_root.remove_child(made)
		booth.add_child(made)
		tank.puffs.append(made)
	_tanks.append(tank)
	_paint_booth(index, false)


func _paint_booth(index: int, running: bool) -> void:
	var tank := _tanks[index]
	if tank.hot >= 0.0:
		_rooms.glass[index].albedo_color = Color(1.0, 0.45, 0.25, 0.3)
		tank.lamp.material_override = _red
	elif running:
		_rooms.glass[index].albedo_color = Color(1.0, 0.95, 0.5, 0.24)
		tank.lamp.material_override = _lit
	else:
		_rooms.glass[index].albedo_color = Color(0.65, 0.88, 1.0, 0.16)
		tank.lamp.material_override = _gray


func _build_draft(_index: int) -> void:
	var look := Look.new()
	look.actor = _make_cog("rd")
	look.size = look.actor.scale.x
	look.tag = _sign("!", Color(1.0, 0.82, 0.12), Color(0.75, 0.12, 0.06), 0.045)
	look.tag.visible = false
	# The first use of a movement reads it from the disk.
	look.actor.play_attack("flatten", 0.1)
	look.actor.play_step(false, 0.0)
	_drafts.append(look)


func _make_cog(code: String) -> StreetCog:
	var row := {"code": code, "name": code, "dept": "m", "body": "c", "height": 4.0, "level": 1}
	for item: Variant in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			row = (item as Dictionary).duplicate()
			break
	var cog := StreetCog.new()
	_root.add_child(cog)
	cog.present(row, {})
	cog.set_process(false)
	cog.visible = false
	return cog


func _build_voices() -> void:
	for index: int in _VOICES:
		var player := ToonAudio.effect_player()
		add_child(player)
		_voices.append(player)
		_cut.append(0.0)


func _build_sound(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream != null:
		_streams[path] = stream


func _build_hud() -> void:
	_hud = _HUD.new()
	_hud.place = _place
	add_child(_hud)


func _build_card() -> void:
	if _card == null:
		_card = _CARD.new()
		add_child(_card)
	_card.call("finish")


# ---- The briefing ----


func _play_intro(delta: float) -> void:
	var third := _INTRO_TIME / 3.0
	var phase := clampi(int(_now / third), 0, _INTRO.size() - 1)
	if phase != _intro_phase:
		_intro_phase = phase
		match phase:
			0:
				_card.call("say", _INTRO[0] % _RULES.star_words(_stars), "", false, _stars)
			1:
				_card.call("say", _INTRO[1] % _jump_key())
			_:
				_card.call("say", _INTRO[phase])
		for index: int in _drafts.size():
			_drafts[index].actor.visible = phase == 2 and index == 0
	for tank: Tank in _tanks:
		tank.actor.play_step(false, delta)
	# The button lights up and goes down again while the camera looks at it.
	var clock := _now - third
	var stand := _stands[_intro_button()]
	stand.out = 1.0 if phase == 1 and clock > 1.5 and clock < 6.0 else 0.0
	if phase == 1 and clock > 1.5 and clock < 1.5 + delta * 1.5:
		_sfx(_LIGHT_UP, 0.6)
	_show_button(stand, _place.buttons[_intro_button()])
	if phase == 2:
		_drafts[0].actor.position = Vector3(_INTRO_DRAFT.x, 0.0, _INTRO_DRAFT.y)
		_drafts[0].actor.rotation_degrees.y = 180.0
		_drafts[0].actor.play_step(true, delta)


func _intro_button() -> int:
	return _GAME.lit(_seed, _sim.needs, 0)[0]


func _aim_intro(camera: Camera3D) -> void:
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = _FOV
	var third := _INTRO_TIME / 3.0
	if _now < third:
		var ease_in := smoothstep(0.0, 1.0, _now / 4.0)
		var from := _root.to_global(Vector3(0.0, 17.0, 14.0))
		camera.global_position = _intro_from.lerp(from, ease_in)
		var look := Basis.looking_at(_root.to_global(Vector3(0.0, 5.0, -44.0)) - from, Vector3.UP)
		camera.global_basis = _intro_basis.slerp(look, ease_in)
		return
	var at := _place.buttons[_intro_button()]
	if _now >= third * 2.0:
		at = _INTRO_DRAFT
	camera.global_position = _root.to_global(Vector3(at.x, 15.0, at.y + 13.0))
	camera.look_at(_root.to_global(Vector3(at.x, 2.5, at.y)), Vector3.UP)


func _process(delta: float) -> void:
	if not _steps.is_empty():
		_build_some(4000)
	if not _live or not _playing or _root == null or _sim == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or _body() == null:
		return
	if not _begun:
		_aim_intro(camera)
		return
	# One angle, 60 degrees down. It slides along with the Toon until the walls.
	var goal := Vector2(clampf(_spot.x, -20.0, 20.0), clampf(_spot.y, -26.0, 26.0))
	_look_at = _look_at.lerp(goal, 1.0 - exp(-14.0 * delta))
	var tilt := deg_to_rad(60.0)
	var back := Vector3(0.0, sin(tilt), cos(tilt))
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = _FOV
	camera.near = _NEAR
	camera.global_position = _to_world(_look_at, 0.0) + back * _REACH
	camera.look_at(camera.global_position - back, Vector3.UP)
	_light_spots(camera)


# ---- Messages and the shared steps ----


## Playing alone runs the same server code on this computer.
func _report(op: String, n: int, x: float, y: float, h: float) -> void:
	if send_to.is_valid():
		send_to.call(op, n, x, y, h)
		return
	if ToonNet.networked():
		ToonNet.cogdo_act(_district, _slug, _run_id, op, n, x, y, h)
		return
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null:
		runs.call("cogdo_act", _district, _slug, _run_id, _me(), op, n, x, y, h)


func _catch_up(target: float) -> void:
	var raw: Variant = ToonNet.latest(_channel() + ":acts").get("acts", [])
	if raw is Array:
		_acts = raw
	var guard := 0
	while _sim.age + _TICK <= target + 0.0001 and guard < 7000:
		guard += 1
		var next := _sim.age + _TICK
		_behind = target - next
		while _act_at < _acts.size() and float((_acts[_act_at] as Array)[3]) <= next + 0.0001:
			_act_at += 1
			_use_act(_acts[_act_at - 1])
		_sim.step()
	_behind = 0.0
	_part = clampf((target - _sim.age) / _TICK, 0.0, 1.0)


func _use_act(act: Array) -> void:
	if act.size() < 7:
		return
	var op := String(act[0])
	var peer := int(act[1])
	var n := int(act[2])
	var mine := peer == _me()
	match op:
		"press", "see", "bump":
			_sim.act(op, peer, n, float(act[4]), float(act[5]))
			if mine and op == "press":
				_ask_wait = 0.0
			if op == "bump" and not mine and _behind < 0.5:
				var actor := _pal(peer)
				if actor != null:
					actor.play_emote(14)
		"open":
			_sim.act(op, 0, 0, 0.0, 0.0)
			_open_door(float(act[3]))
		"memo":
			_take_joke(n, mine)
		"drink":
			if not mine:
				_float_laff(_pal(peer), clampi(int(act[4]), 0, _RULES.small_heal(_stars)))


## How many buttons the coming trials have. The server writes each down a whole break ahead.
func _read_needs(run: Dictionary) -> void:
	var game: Variant = run.get("game")
	if game is Dictionary and (game as Dictionary).get("needs") is Array:
		var told: Array = (game as Dictionary)["needs"]
		if told.size() > _sim.needs.size():
			_sim.needs = told.duplicate()


## What happened in a step. After a freeze the steps are only caught up with, so nothing is
## heard then.
func _hear(what: int, n: int, at: Vector2) -> void:
	var late := _behind > 0.5
	match what:
		_SIM.TELL_NEXT:
			_name_trial(n)
		_SIM.TELL_START:
			_paint_booth(_sim.booths[_sim.trial], true)
			if late or _left or _finished:
				return
			_sfx(_LIGHT_UP, 0.8)
			match n:
				_GAME.GRAVITY:
					_sfx(_PULL, 0.7, 2.0)
				_GAME.ICE:
					_sfx(_FREEZE, 0.7, 1.6)
				_GAME.SHRINK:
					_sfx(_SHRINK, 0.8)
				_GAME.DARK:
					_sfx(_LAMPS_OFF, 0.8, 1.5)
			_hud.say(_HOLE_TIP if n == _GAME.SHRINK and not _place.mouse_holes.is_empty() else _TIPS[n], 4.5)
		_SIM.TELL_PRESS:
			_throw_joke(n)
			if not late:
				_near_sfx(_PUSH, at, 1.0)
		_SIM.TELL_HOT:
			_hot += 1
			_overheat(n)
			if late or _left or _finished:
				return
			_sfx(_STEAM, 0.8, 2.5)
			if _hot < _GAME.TRIALS:
				_hud.say(_HOT_LINES[_hot], 3.0)
		_SIM.TELL_FADE:
			if not late:
				_hint("fade", "His gadget ran out of power!\nNow press the last buttons!", 4.0)
		_SIM.TELL_SPY:
			if not late and _sim.drafts[n].peer == _me():
				_sfx(_SPY, 0.35, 0.7)
				_hint("spy", "A Rough Draft saw you! Run and hide!", 3.0)
		_SIM.TELL_FALL:
			if not late:
				_near_sfx(_THUD, at, 0.9)
				_hint("fell", "Wham! He slid right into a wall!", 3.0)


func _name_trial(n: int) -> void:
	_board_words.text = _GAME.NAMES[n].replace(" ", "\n")


func _overheat(index: int) -> void:
	var tank := _tanks[index]
	tank.hot = 0.0
	if tank.head != null and _hot_mesh != null:
		tank.head.material_override = null
		for surface: int in tank.head.mesh.get_surface_count():
			tank.head.set_surface_override_material(surface, null)
		tank.head.mesh = _hot_mesh
		for surface: int in _hot_mats.size():
			tank.head.set_surface_override_material(surface, _hot_mats[surface])
	_paint_booth(index, false)


func _open_door(stamp: float) -> void:
	if _opened_at >= 0.0:
		return
	_opened_at = stamp
	_hud.open_vault()
	_board_words.text = "TEST\nFAILED"
	if _finished or _left:
		return
	_quiet_sfx(_DOOR, 1.0)
	_tune(_RUSH, 0.9)
	_hud.say("THE DOOR IS OPEN FOR 60 SECONDS!\nGET THERE FAST FOR A BIGGER TOON-UP", 0.0)


# ---- The party ----


## Four times a second: who is here.
func _read_party(delta: float) -> void:
	_party_wait -= delta
	if _party_wait > 0.0:
		return
	_party_wait = 0.25
	var rows: Variant = ToonNet.latest("runs:%d:%s" % [_district, _slug]).get("rows", [])
	if not (rows is Array):
		return
	for item: Variant in rows as Array:
		if not (item is Dictionary) or int((item as Dictionary).get("id", -1)) != _run_id:
			continue
		_peers.clear()
		_pals.clear()
		for rider: Variant in (item as Dictionary).get("toons", []):
			if rider is Dictionary and int((rider as Dictionary).get("id", 0)) != _me():
				var peer := int((rider as Dictionary).get("id", 0))
				_peers.append(peer)
				_pals.append(_toon.call("remote_actor", peer) as ToonActor)
		return


func _pal(peer: int) -> ToonActor:
	for index: int in _peers.size():
		if _peers[index] == peer and is_instance_valid(_pals[index]):
			return _pals[index]
	return null


# ---- The trials ----


func _change_effect() -> void:
	var now := _sim.effect()
	if now == _effect:
		return
	var was := _effect
	_effect = now
	var heard := _behind < 0.5 and not _left and not _finished
	if was == _GAME.SHRINK:
		if heard:
			_sfx(_GROW, 0.8)
		if not _left and not _sad:
			_spot = _place.grow_spot(_spot)
	elif was == _GAME.DARK and heard:
		_sfx(_LAMPS_ON, 0.6, 1.0)
	_glide = Vector2.ZERO if now != _GAME.ICE else _forward(_heading) * _speed


## Everybody is small together, and every player's screen sizes all of them.
func _size_toons(delta: float) -> void:
	var was := _small
	_small = move_toward(_small, 1.0 if _effect == _GAME.SHRINK else 0.0, delta / 0.5)
	_rooms.wall_paint.set_shader_parameter("give", _small)
	if _small > 0.0:
		_rooms.wall_paint.set_shader_parameter("peek", _to_world(_spot, 0.0))
	if _small <= 0.0 and was <= 0.0:
		return
	var size := lerpf(1.0, _SMALL, _small)
	_size_toon(_actor(), size, 0)
	for index: int in 3:
		_size_toon(_pals[index] if index < _pals.size() and is_instance_valid(_pals[index]) else null, size, index + 1)


func _size_toon(actor: ToonActor, size: float, index: int) -> void:
	var ring := _rings[index]
	ring.visible = actor != null and _small > 0.05 and actor.is_visible_in_tree() and not (index == 0 and _left)
	if actor == null:
		return
	if not _sizes.has(actor):
		_sizes[actor] = actor.scale.x
	actor.scale = Vector3.ONE * _sizes[actor] * size
	if ring.visible:
		var at := _root.to_local(actor.global_position)
		ring.position = Vector3(at.x, at.y + 0.15, at.z)
		ring.scale = Vector3.ONE * (_small * (1.0 + 0.08 * sin(_now * 5.0)))


func _draw_effects(delta: float) -> void:
	_icy = move_toward(_icy, 1.0 if _effect == _GAME.ICE else 0.0, delta / 0.8)
	_ice.visible = _icy > 0.0
	if _ice.visible:
		_ice_mat.albedo_color.a = _icy
	_dark = move_toward(_dark, 1.0 if _effect == _GAME.DARK and not _left else 0.0, delta / 0.7)
	_dark_rect.visible = _dark > 0.0
	if _rooms.coil_ring != null and _effect == _GAME.GRAVITY:
		_rooms.coil_ring.rotate_y(delta * 5.0)
	if _rooms.blower_fan != null and _effect == _GAME.ICE:
		_rooms.blower_fan.rotate_object_local(Vector3.BACK, delta * 14.0)
	if _rooms.ray_barrel != null:
		var kick := 1.0 - clampf((_sim.age - _sim.live_from) / 0.6, 0.0, 1.0) if _effect == _GAME.SHRINK else 0.0
		_rooms.ray_barrel.scale = Vector3.ONE * (1.0 + 0.25 * kick)


## Where the holes in the dark are, from what the camera sees right now.
func _light_spots(camera: Camera3D) -> void:
	if not _dark_rect.visible:
		return
	_dark_count = 0
	var view := get_viewport().get_visible_rect().size
	_light(camera, view, _to_world(_spot, 1.5), 0.27, 1.0, Color(0.1, 0.08, 0.02))
	for actor: ToonActor in _pals:
		if is_instance_valid(actor) and actor.is_visible_in_tree():
			_light(camera, view, actor.global_position + Vector3.UP * 1.5, 0.22, 1.0, Color(0.1, 0.08, 0.02))
	for index: int in _stands.size():
		if _sim.lit[index] == 1:
			_light(camera, view, _to_world(_place.buttons[index], 3.0), 0.14, 0.85, Color(0.55, 0.03, 0.0))
	for index: int in mini(_drafts.size(), _sim.drafts.size()):
		if _sim.drafts[index].state == _SIM.CHASE:
			_light(camera, view, _to_world(_drafts[index].at, 4.0), 0.15, 0.8, Color(0.15, 0.15, 0.05))
	if _sim.live():
		var booth := _rooms.booths[_sim.booths[_sim.trial]]
		_light(camera, view, booth.to_global(Vector3(0.0, 7.0, 4.0)), 0.26, 0.9, Color(0.1, 0.1, 0.02))
	for index: int in _bubbles.size():
		if not _bubbles[index].used:
			_light(camera, view, _to_world(_place.bubbles[index], 2.6), 0.1, 0.75, Color(0.3, 0.1, 0.25))
	_dark_mat.set_shader_parameter("spots", _dark_spots)
	_dark_mat.set_shader_parameter("inks", _dark_inks)
	_dark_mat.set_shader_parameter("count", _dark_count)
	_dark_mat.set_shader_parameter("shape", view.x / maxf(view.y, 1.0))
	_dark_mat.set_shader_parameter("thick", _dark)


func _light(camera: Camera3D, view: Vector2, at: Vector3, reach: float, bright: float, ink: Color) -> void:
	if _dark_count >= _MOST_SPOTS:
		return
	var seen := camera.unproject_position(at) / view
	if seen.x < -0.3 or seen.x > 1.3 or seen.y < -0.4 or seen.y > 1.4:
		return
	_dark_spots[_dark_count] = Vector4(seen.x, seen.y, reach, bright)
	_dark_inks[_dark_count] = Vector3(ink.r, ink.g, ink.b)
	_dark_count += 1


func _move_stands(delta: float) -> void:
	for index: int in _stands.size():
		var stand := _stands[index]
		var lit := _sim.lit[index] == 1
		var up := 1.0 if lit and _effect == _GAME.GRAVITY else 0.0
		var out := 1.0 if lit else 0.0
		if stand.lift == up and stand.out == out and up == 0.0 and out == 0.0:
			continue
		stand.lift = move_toward(stand.lift, up, delta)
		stand.out = move_toward(stand.out, out, delta / 0.15)
		_show_button(stand, _place.buttons[index])
		stand.deck.visible = stand.lift > 0.02
		stand.stair.visible = stand.deck.visible
		for shadow: MeshInstance3D in stand.shadows:
			shadow.visible = stand.deck.visible
		stand.deck.position.y = stand.lift * _DECK_UP
		stand.stair.position.y = stand.lift * _STEP_UP
		# A platform turns see-through when this Toon is behind or under it.
		var away := _spot - _place.buttons[index]
		var thin := stand.deck.visible and _high < stand.lift * _DECK_UP - 1.0 and absf(away.x) < _PLACE.DECK + 0.6 and away.y > -_PLACE.DECK - 3.4 and away.y < _PLACE.DECK
		if thin != stand.thin:
			stand.thin = thin
			stand.deck_mesh.material_override = _thin_deck if thin else null


func _show_button(stand: Stand, at: Vector2) -> void:
	stand.node.position.y = stand.lift * _DECK_UP
	stand.cap.position.y = stand.cap_y - 0.75 * (1.0 - stand.out)
	stand.cap.material_override = null if stand.out > 0.5 else _gray
	stand.glow.visible = stand.out > 0.5
	stand.glow.position = Vector3(at.x, stand.lift * _DECK_UP + 0.15, at.y)
	stand.glow.scale = Vector3.ONE * (1.0 + 0.08 * sin(_now * 5.0))


# ---- This player's Toon ----


func _walk(delta: float) -> void:
	var push := Vector2.ZERO
	var jump := false
	if _slip <= 0.0 and not Keybinds.typing():
		push.x = float(_pressed("right", KEY_RIGHT)) - float(_pressed("left", KEY_LEFT))
		push.y = float(_pressed("back", KEY_DOWN)) - float(_pressed("forward", KEY_UP))
		push = push.normalized()
		var down := Keybinds.either("jump", KEY_CTRL)
		jump = down and not _jump_was
		_jump_was = down
	if push != Vector2.ZERO:
		_heading = _way(push)
	var want := push * (_RUN_SMALL if _effect == _GAME.SHRINK else _RUN)
	_glide = _glide + (want - _glide) * minf(_GRIP * delta, 1.0) if _effect == _GAME.ICE else want
	var goal := _spot + _glide * delta
	var at := _push_out(goal, _glide.length() * delta + _PUSH_OUT * delta)
	if _effect == _GAME.ICE and delta > 0.0 and at.distance_to(goal) > 0.001:
		# A wall takes away the speed that went into it.
		var out := (at - goal).normalized()
		_glide -= out * minf(_glide.dot(out), 0.0)
	_spot = at
	_late = maxf(_late - delta, 0.0)
	if jump and (not _air or _late > 0.0):
		_air = true
		_late = 0.0
		_rise = _HOP_LOW if _effect == _GAME.GRAVITY else _HOP
	_fall(delta)
	_keep_inside()
	_speed = want.length()
	_toon.call("visit_friend", _to_world(_spot, _high), _heading)
	var actor := _actor()
	if _air and actor != null:
		_toon.call("party_pose", _heading, _speed, true, "")
		actor.set_locomotion(_speed, false, true, delta)
	else:
		_toon.call("walk_held", _speed, delta)


## The floor here, or the highest platform under this Toon's feet.
func _ground() -> float:
	var found := 0.0
	for index: int in _stands.size():
		var lift := _stands[index].lift
		if lift <= 0.02:
			continue
		for deck: int in 2:
			var away := _spot - (_place.buttons[index] if deck == 0 else _place.stairs[index])
			var half := (_PLACE.DECK if deck == 0 else _PLACE.STEP) + 0.4
			var top := lift * (_DECK_UP if deck == 0 else _STEP_UP)
			if absf(away.x) < half and absf(away.y) < half and _high > top - 0.7:
				found = maxf(found, top)
	return found


func _fall(delta: float) -> void:
	var ground := _ground()
	if not _air and _high > ground + 0.3:
		_air = true
		_late = _LATE_JUMP
		_rise = 0.0
	if not _air:
		_high = ground
		return
	_rise -= (_GRAVITY_LOW if _effect == _GAME.GRAVITY else _GRAVITY) * delta
	_high += _rise * delta
	if _rise <= 0.0 and _high <= ground:
		_high = ground
		_rise = 0.0
		_air = false


func _end_hop() -> void:
	_high = 0.0
	_rise = 0.0
	_air = false
	_glide = Vector2.ZERO
	if _begun:
		_toon.call("visit_friend", _to_world(_spot, 0.0), _heading)


## Nobody leaves the lab. A place that makes no sense goes back to the start.
func _keep_inside() -> void:
	if not _spot.is_finite() or not is_finite(_high):
		_spot = _PLACE.START
		_glide = Vector2.ZERO
		_high = 0.0
		_rise = 0.0
	_spot.x = clampf(_spot.x, -_PLACE.SIDE, _PLACE.SIDE)
	_spot.y = clampf(_spot.y, -_PLACE.SIDE, _PLACE.SOUTH)


## Slides a Toon round whatever is in the way. `most` is how far it may move them.
func _push_out(at: Vector2, most: float) -> Vector2:
	var reach := _PLACE.SMALL_R if _small > 0.5 and _effect == _GAME.SHRINK else 1.0
	var clear := at
	for attempt: int in 5:
		var deepest := 0.001
		var push := Vector2.ZERO
		for index: int in _place.near(clear.x, clear.y):
			if index >= _place.first_stand:
				# A stand that rides on its platform is only in the way up there.
				var lifted := _stands[index - _place.first_stand].lift * _DECK_UP
				if _high > lifted + 3.2 or _high < lifted - 1.5:
					continue
			var out := _place.away(index, clear.x, clear.y)
			if reach - out.z > deepest:
				deepest = reach - out.z
				push = Vector2(out.x, out.y) * (reach - out.z + 0.002)
		if push == Vector2.ZERO:
			break
		clear += push
	return at + (clear - at).limit_length(most)


func _touch_things(delta: float) -> void:
	_gather()
	_try_bubbles()
	if _slip > 0.0:
		return
	_try_press()
	_try_hits()
	if _slip <= 0.0 and not _sad:
		_be_seen(delta)


func _try_press() -> void:
	if not _air or _ask_wait > 0.0 or not _sim.live():
		return
	for index: int in _stands.size():
		if _sim.lit[index] == 0 or _spot.distance_to(_place.buttons[index]) > _GAME.PRESS:
			continue
		var up := _stands[index].lift * _DECK_UP
		if _high < up - 0.6 or _high > up + 5.0:
			_hint("climb", "Jump on the low platform first!", 3.0)
			continue
		_ask_wait = 0.5
		_report("press", index, _spot.x, _spot.y, 0.0)
		return


func _try_hits() -> void:
	if _hurt > 0.0 or not _sim.live() or _high > _SAFE_UP:
		return
	var reach := _BODY_SMALL if _effect == _GAME.SHRINK else _BODY
	for index: int in mini(_drafts.size(), _sim.drafts.size()):
		if _sim.drafts[index].awake() and _sim.drafts[index].age > 0.1 and _spot.distance_to(_drafts[index].at) < reach:
			_take_hit(index)
			return


## Everybody says for themselves which Rough Drafts can see them, and where they are.
func _be_seen(delta: float) -> void:
	for look: Look in _drafts:
		look.told += delta
	_look_wait -= delta
	if _look_wait > 0.0 or not _sim.live() or _hurt > 0.0 or _air or _high > _SAFE_UP:
		return
	_look_wait = 0.2
	for index: int in mini(_drafts.size(), _sim.drafts.size()):
		var draft := _sim.drafts[index]
		var look := _drafts[index]
		if not draft.awake() or draft.state == _SIM.CHASE and draft.peer != _me():
			continue
		if look.told < (0.9 if draft.state == _SIM.CHASE else 0.4) or _spot.distance_to(look.at) > _sim.sight():
			continue
		if _place.sees(look.at, _spot):
			look.told = 0.0
			_report("see", index, _spot.x, _spot.y, 0.0)


func _take_hit(index: int) -> void:
	var loadout := _loadout()
	_sfx(_HIT)
	_report("bump", index, _spot.x, _spot.y, 0.0)
	if loadout != null:
		loadout.take_damage(_GAME.hurts(_stars))
		loadout.save()
		_report_laff(loadout)
		if loadout.hp <= 0:
			_go_sad()
			return
	_slip = _SLIP_TIME
	_hurt = _SLIP_TIME + _HURT_WAIT
	_end_hop()
	var actor := _actor()
	if actor != null:
		actor.clear_gesture()
		actor.play_emote(14)


## A Toon who runs out of Laff here goes sad the way one does in battle.
func _go_sad() -> void:
	_sad = true
	_end_hop()
	_report("sad", 0, 0.0, 0.0, 0.0)
	var fight := _street_fight()
	if fight != null:
		fight.call("_begin_sad", _me(), {})


## The street's battles. They also know how a Toon goes sad and how Laff numbers look.
func _street_fight() -> Node:
	var host := get_parent()
	var place := host.get_parent() if host != null else null
	if place != null:
		for child: Node in place.get_children():
			if child.has_method("_begin_sad"):
				return child
	return null


## Each bubble pops for the one Toon it healed. Friends still see theirs.
func _try_bubbles() -> void:
	for index: int in _bubbles.size():
		var bubble := _bubbles[index]
		if bubble.used or _slip > 0.0 or _spot.distance_to(_place.bubbles[index]) > _BUBBLE_REACH:
			continue
		var loadout := _loadout()
		if loadout == null or loadout.hp <= 0 or loadout.hp >= loadout.max_hp:
			return
		bubble.used = true
		bubble.age = 0.0
		bubble.tag.visible = false
		_hud.pig_left[index] = false
		var had := loadout.hp
		_toon.call("heal", _RULES.small_heal(_stars))
		_report("drink", index, float(loadout.hp - had), 0.0, 0.0)
		_report_laff(loadout)
		_sfx(_BUBBLE)
		_float_laff(_actor(), loadout.hp - had)
		return


func _float_laff(actor: ToonActor, gained: int) -> void:
	var fight := _street_fight()
	if fight == null or actor == null or gained <= 0 or _behind > 0.5:
		return
	fight.call("_float_hp", actor, "+%d" % gained, _HEAL_INK)
	# The camera is further away here than in a battle.
	if actor.has_meta("hp_text") and actor.get_meta("hp_text") is Label3D:
		(actor.get_meta("hp_text") as Label3D).pixel_size = 0.035


# ---- Jokes ----


## Every pressed button drops one, and it lands where a Toon can reach it.
func _throw_joke(button: int) -> void:
	if _dropped >= _jokes.size():
		return
	var joke := _jokes[_dropped]
	_dropped += 1
	joke.from = _place.buttons[button]
	joke.at = _place.drops[button]
	joke.age = 0.0
	joke.node.visible = true


func _gather() -> void:
	for index: int in _jokes.size():
		var joke := _jokes[index]
		if joke.age > 0.5 and not joke.asked and joke.node.visible and _spot.distance_to(joke.at) < 2.0:
			joke.asked = true
			_report("memo", index, 0.0, 0.0, 0.0)


## The counter is this Toon's own. The score at the end counts everybody's.
func _take_joke(index: int, mine: bool) -> void:
	if index < 0 or index >= _jokes.size():
		return
	_jokes[index].node.visible = false
	_jokes[index].asked = true
	if mine and not _finished:
		_memos += 1
		_hud.set_memos(_memos)
		_quiet_sfx(_PICKUP, 1.0)


# ---- Drawing ----


## Where the camera can't see, a Cog only moves. There is no need to pose him.
func _in_view(at: Vector2) -> bool:
	return absf(at.x - _look_at.x) < 42.0 and at.y - _look_at.y < 26.0 and at.y - _look_at.y > -38.0


func _place_drafts(delta: float) -> void:
	for index: int in mini(_drafts.size(), _sim.drafts.size()):
		var look := _drafts[index]
		var draft := _sim.drafts[index]
		look.at = Vector2(lerpf(draft.was_x, draft.x, _part), lerpf(draft.was_z, draft.z, _part))
		look.actor.position = Vector3(look.at.x, 0.0, look.at.y)
		look.tag.visible = draft.state == _SIM.CHASE or draft.state == _SIM.REST
		if look.tag.visible:
			look.tag.position = Vector3(look.at.x, 8.6, look.at.y)
			look.tag.text = "!" if draft.state == _SIM.CHASE else "..."
		look.actor.visible = _in_view(look.at)
		if not look.actor.visible:
			continue
		if draft.state == _SIM.FALLEN:
			look.actor.play_attack("flatten", draft.age)
			continue
		look.h = rad_to_deg(rotate_toward(deg_to_rad(look.h), deg_to_rad(draft.h), 9.0 * delta))
		look.actor.rotation_degrees.y = look.h
		var pace := Vector2(draft.x - draft.was_x, draft.z - draft.was_z).length() / _TICK
		look.actor.play_step(pace > 0.3, delta * (pace / 5.0 if pace > 0.3 else 1.0))


func _draw_tanks(delta: float) -> void:
	var running := _sim.booths[_sim.trial] if _sim.live() else -1
	for index: int in _tanks.size():
		var tank := _tanks[index]
		var at := Vector2(_place.booths[index].x, _place.booths[index].y)
		if tank.hot >= 0.0:
			tank.hot += delta
			for puff: int in tank.puffs.size():
				var part := fposmod(tank.hot * 0.5 + float(puff) * 0.25, 1.0)
				var node := tank.puffs[puff]
				node.visible = true
				node.position = Vector3(sin(float(puff) * 2.4 + tank.hot) * 0.9, 8.4 + part * 4.5, 3.4)
				node.scale = Vector3.ONE * (0.4 + part * 1.3) * (1.0 - part * part)
		if not _in_view(at):
			continue
		if index == running:
			tank.actor.play_attack("finger-wag", fmod(_sim.age - _sim.live_from, 3.5))
		else:
			tank.actor.play_step(false, delta)


func _draw_door() -> void:
	if _opened_at >= 0.0:
		_door.position.y = -12.6 * smoothstep(0.0, 1.0, (_now - _INTRO_TIME - _opened_at) / _DOOR_TIME)


func _draw_jokes(delta: float) -> void:
	for index: int in _jokes.size():
		var joke := _jokes[index]
		if joke.age < 0.0 or not joke.node.visible:
			continue
		joke.age += delta
		var t := minf(joke.age / 0.5, 1.0)
		var at := joke.from.lerp(joke.at, t)
		joke.node.position = Vector3(at.x, 1.4 + 14.0 * t * (1.0 - t) + 0.25 * sin(joke.age * 3.0), at.y)
		# Tipped up at the camera, and swinging a little.
		joke.node.rotation = Vector3(-0.5, sin(joke.age * 2.0) * 0.5, 0.0)


func _draw_bubbles(delta: float) -> void:
	for index: int in _bubbles.size():
		var bubble := _bubbles[index]
		if bubble.used:
			bubble.age += delta
			bubble.skin.visible = bubble.age < 0.15
			bubble.skin.scale = Vector3.ONE * (1.0 + bubble.age * 4.0)
		else:
			bubble.skin.position.y = 2.6 + 0.25 * sin(_now * 2.0 + float(index))


func _boom(at: Vector2, high: float, size: float) -> void:
	if _boom_mats.is_empty():
		return
	for boom: Boom in _booms:
		if boom.age < 0.0:
			boom.age = 0.0
			boom.node.position = Vector3(at.x, high, at.y)
			boom.node.scale = Vector3.ONE * size
			boom.node.material_override = _boom_mats[0]
			boom.node.visible = true
			return


func _draw_booms(delta: float) -> void:
	for boom: Boom in _booms:
		if boom.age < 0.0:
			continue
		boom.age += delta
		var frame := int(boom.age * 24.0)
		if frame >= _boom_mats.size() + 4:
			boom.age = -1.0
			boom.node.visible = false
			continue
		boom.node.material_override = _boom_mats[mini(frame, _boom_mats.size() - 1)]


## One arrow points at the nearest lit button or the way out, and one bobs over the first
## button until somebody has pressed one.
func _draw_arrows() -> void:
	var goal := _EXIT_AT
	var shown := _sim.opened
	if _sim.live():
		var best := INF
		for index: int in _stands.size():
			var far := _spot.distance_to(_place.buttons[index])
			if _sim.lit[index] == 1 and far < best:
				best = far
				goal = _place.buttons[index]
				shown = true
	shown = shown and not _left and not _finished and not _sad
	_pointer.visible = shown and _spot.distance_to(goal) > 6.0
	if _pointer.visible:
		var away := (goal - _spot).normalized()
		var ahead := Vector3(away.x, 0.0, away.y)
		_pointer.position = Vector3(_spot.x, 6.5 + _high, _spot.y)
		_pointer.basis = Basis(ahead, Vector3.UP.cross(ahead), Vector3.UP)
	_bob_arrow.visible = shown and _sim.trial == 0 and _dropped == 0 and _sim.live()
	if _bob_arrow.visible:
		var up := 7.0 + sin(_now * 4.0) * 0.8 + (_DECK_UP if _effect == _GAME.GRAVITY else 0.0)
		_bob_arrow.position = Vector3(goal.x, up, goal.y)
		# The art points right, so a quarter turn points it down at the button.
		_bob_arrow.basis = Basis(Vector3.DOWN, Vector3.LEFT, Vector3.BACK)


func _draw_hud(delta: float) -> void:
	var clock := _now - _INTRO_TIME
	if _opened_at >= 0.0:
		_hud.set_clock(_EXIT_TIME - (clock - _opened_at))
	else:
		_hud.set_clock(_GAME.LIMIT - clock)
		if not _alerted and clock >= _GAME.LIMIT - _ALERT and not _finished:
			_alerted = true
			_tune(_RUSH, 0.9)
			_hud.say("Hurry up! 60 seconds to go!", 3.0)
	_map_wait -= delta
	if _map_wait > 0.0:
		return
	_map_wait = 0.1
	for index: int in _GAME.TRIALS:
		var part := 0.0
		if index == _sim.trial and _sim.live():
			part = 1.0 - float(_sim.lit_count) / maxf(float(_sim.needs[index]), 1.0)
		_hud.set_bag(index, part, _HUD.DONE if index < _sim.trial else _HUD.EATING)
	if _sim.live():
		_hud.set_title("%s: %d BUTTON%s LEFT" % [_GAME.NAMES[_sim.order[_sim.trial]], _sim.lit_count, "" if _sim.lit_count == 1 else "S"])
	else:
		_hud.set_title("THINK TANKS:")
	_hud.lit = _sim.lit
	_hud.draft_at.resize(_drafts.size())
	for index: int in _drafts.size():
		_hud.draft_at[index] = _drafts[index].at
	_hud.move_marks()
	_face(0, _actor(), _spot, not _left)
	for index: int in 3:
		var actor: ToonActor = _pals[index] if index < _pals.size() and is_instance_valid(_pals[index]) else null
		var at := _root.to_local(actor.global_position) if actor != null else Vector3.ZERO
		_face(index + 1, actor, Vector2(at.x, at.z), actor != null and actor.visible and absf(at.x) < 48.0 and absf(at.z) < 48.0)
	if not _hints.has("bubble"):
		var loadout := _loadout()
		if loadout != null and loadout.hp * 2 < loadout.max_hp:
			for index: int in _bubbles.size():
				if not _bubbles[index].used and _spot.distance_to(_place.bubbles[index]) < 22.0:
					_hint("bubble", "Pink bubbles give Laff!\nEach one works once.", 4.0)


func _face(index: int, actor: ToonActor, at: Vector2, shown: bool) -> void:
	if not _faces_done[index] and actor != null:
		_faces_done[index] = true
		_hud.dress_face(index, actor.species(), actor.head_color())
	_hud.place_face(index, at, shown and _faces_done[index])


# ---- Sounds and small things ----


func _tune(path: String, volume: float) -> void:
	var host := get_parent()
	if host == null:
		return
	if path == "":
		if host.has_method("_quiet"):
			host.call("_quiet")
	elif host.has_method("_play_music"):
		host.call("_play_music", path, volume)


## Eight players take turns, so nothing is made in the middle of the game.
func _sfx(path: String, volume: float = 1.0, seconds: float = 0.0) -> void:
	if not _streams.has(path) or _voices.is_empty():
		return
	for attempt: int in _VOICES:
		_voice_at = (_voice_at + 1) % _VOICES
		if not _voices[_voice_at].playing:
			break
	var player := _voices[_voice_at]
	player.stream = _streams[path]
	player.volume_db = linear_to_db(maxf(volume, 0.001))
	_cut[_voice_at] = seconds
	player.play()


func _quiet_sfx(path: String, volume: float) -> void:
	if _behind <= 0.5:
		_sfx(path, volume)


## Softer the further away it is.
func _near_sfx(path: String, at: Vector2, volume: float, seconds: float = 0.0) -> void:
	var near := 1.0 - _spot.distance_to(at) / 55.0
	if near > 0.05 and _begun:
		_sfx(path, volume * near, seconds)


func _tick_voices(delta: float) -> void:
	for index: int in _cut.size():
		if _cut[index] > 0.0:
			_cut[index] -= delta
			if _cut[index] <= 0.0:
				_voices[index].stop()


## Each hint is only worth saying once. One with no time stays until the next.
func _hint(key: String, line: String, seconds: float) -> void:
	if _hints.has(key) or _left or _finished or _behind > 0.5:
		return
	_hints[key] = true
	_hud.say(line, seconds)


func _jump_key() -> String:
	var called := Keybinds.label("jump")
	return called if called != "" else "Ctrl"


## The arrow keys work here too, unless the player gave them another job.
func _pressed(action: String, arrow: Key) -> bool:
	return Keybinds.either(action, arrow)


## Heading 0 looks at the big door.
func _forward(heading: float) -> Vector2:
	var turn := deg_to_rad(heading)
	return Vector2(-sin(turn), -cos(turn))


func _way(toward: Vector2) -> float:
	return rad_to_deg(atan2(-toward.x, -toward.y))


func _to_world(at: Vector2, high: float) -> Vector3:
	return _root.global_position + Vector3(at.x, high, at.y)


func _me() -> int:
	return play_as if play_as > 0 else ToonNet.peer_id()


func _loadout() -> ToonLoadout:
	return _toon.call("battle_loadout") as ToonLoadout if is_instance_valid(_toon) else null


## The Toon's body stands in the street beside the script that drives it.
func _body() -> Node3D:
	if not is_instance_valid(_toon) or _toon.get_parent() == null:
		return null
	return _toon.get_parent().get_node_or_null("Player") as Node3D


func _actor() -> ToonActor:
	return _toon.call("battle_actor") as ToonActor if is_instance_valid(_toon) else null
