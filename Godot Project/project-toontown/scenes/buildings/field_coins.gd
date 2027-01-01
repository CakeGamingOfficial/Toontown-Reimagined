extends Node
## Inflation, the Cashbot Field Office's game. Toons roll giant coins into four Money Bags
## until each one swells up into a ball, and push the balls into the coin slots. Every slot
## opens one lock on the vault door, and all four open the way out for 60 seconds.
## cog_building.gd drives this the way it drives the Office Maze, with the same functions.
## The Cogs and coins come from field_coins_sim.gd, and the server's half is in
## field_coins_rules.gd. Nothing is loaded, built or thrown away while the game is going.

const _ART := "res://assets/buildings/field_office/cashbot/"
const _ROOM := _ART + "vault_room.glb"
const _EXIT := _ART + "vault_exit.glb"
const _SLOT := _ART + "coin_slot.glb"
const _MACHINE := _ART + "coin_machine.glb"
const _COIN := _ART + "giant_coin.glb"
const _BALL := _ART + "money_bags_ball.glb"
const _PIG := _ART + "piggy_bank.glb"
const _PIECES := _ART + "piggy_bank_pieces.glb"
const _MEMO := "res://assets/buildings/field_office/field_maze_memo.glb"
const _ARROW := "res://assets/buildings/field_office/field_arrow.glb"
const _BOOM := "res://assets/battle/props/explosion.glb"
const _SIM := preload("res://scenes/buildings/field_coins_sim.gd")
const _GAME := preload("res://scenes/buildings/field_coins_rules.gd")
const _PLACE := preload("res://scenes/buildings/field_coins_place.gd")
const _ROOMS := preload("res://scenes/buildings/field_coins_rooms.gd")
const _LAYOUTS := preload("res://scenes/buildings/field_coins_layouts.gd")
const _HUD := preload("res://scenes/buildings/field_coins_hud.gd")
const _CARD := preload("res://scenes/buildings/field_card.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")

const _MUSIC := "res://assets/cog_hq/audio/CHQ_FACT_bg.ogg"
const _RUSH := "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg"
const _PRINT := "res://assets/cog_hq/audio/CHQ_FACT_switch_popup.ogg"
const _ROLL := "res://assets/cog_hq/audio/CHQ_FACT_conveyor_belt.ogg"
const _LET_GO := "res://assets/audio/sfx/AA_pie_throw_only.ogg"
const _CLINK := "res://assets/audio/sfx/ice_tire_bump.ogg"
const _GULP := "res://assets/audio/battle/AA_squirt_glasswater.ogg"
const _SWELL := "res://assets/audio/battle/toonbldg_grow.ogg"
const _POP := "res://assets/audio/sfx/GUI_balloon_popup.ogg"
const _STOMP := "res://assets/audio/sfx/tt_s_ara_cmg_cogStomp.ogg"
const _HIT := "res://assets/audio/sfx/tt_s_ara_cmg_toonHit.ogg"
const _STEAL := "res://assets/audio/battle/SA_pick_pocket.ogg"
const _STRIKE := "res://assets/audio/sfx/ice_crate_bump.ogg"
const _LOCK := "res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg"
const _DOOR := "res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg"
const _OINK := "res://assets/audio/dial/AV_pig_exclaim.mp3"
const _SMASH := "res://assets/audio/battle/AA_drop_flowerpot.ogg"
const _PICKUP := "res://assets/audio/sfx/MG_maze_pickup.ogg"
const _WIN := "res://assets/audio/sfx/MG_win.ogg"
const _LOSE := "res://assets/audio/sfx/MG_lose.ogg"
const _SOUNDS: Array[String] = [_PRINT, _ROLL, _LET_GO, _CLINK, _GULP, _SWELL, _POP, _STOMP, _HIT, _STEAL, _STRIKE, _LOCK, _DOOR, _OINK, _SMASH, _PICKUP, _WIN, _LOSE]
const _VOICES := 8

const _TICK := 0.05
const _INTRO_TIME := 24.0
const _ALERT := 60.0
const _EXIT_TIME := 60.0
const _PERFECT := 90.0
const _MAX_TIME := 210.0
const _RUN := 11.2
const _RUN_COIN := 9.5
const _RUN_BALL := 7.0
const _TURN_COIN := 360.0
const _TURN_BALL := 140.0
const _HOP := 15.0
const _GRAVITY := 33.0
const _COIN_OUT := 3.2
const _BALL_OUT := 5.5
const _COIN_TOUCH := 3.4
const _BALL_TOUCH := 5.6
const _AIM_BAG := 25.0
const _AIM_THIEF := 12.0
const _AIM_FAR := 34.0
const _SLIP_TIME := 2.25
const _HURT_WAIT := 2.0
const _PUSH_OUT := 8.0
## A Short Change grows out of his corner, and shrinks back into it, over this long.
const _COME_OUT := 0.4
const _FLOOR_NORTH := -48.0
## The camera can't see the last few units in front of the elevator.
const _FLOOR_SOUTH := 44.0
const _FLOOR_SIDE := 48.0
const _START_Z := 40.0
const _EXIT_AT := Vector2(0.0, -46.0)
const _EXIT_REACH := 4.5
const _PIG_REACH := 4.5
const _HEAL_INK := Color(0.0, 0.9, 0.0)
const _RIDE_FOV := 52.0
const _FOV := 40.2
## The camera is above the ceiling. Everything nearer than this is not drawn, which cuts the
## ceiling away and touches nothing under 16 high.
const _NEAR := 21.0
const _REACH := 44.0
const _LOCK_TIME := 0.5
const _DOOR_TIME := 1.5
const _GUIDE_BAG := 2
const _INTRO_COIN := 4

const _INTRO: PackedStringArray = [
	"Toon Resistance here! This is a %s Field Office!\nFour greedy Money Bags have our Jokes,\nand they've locked the vault door!",
	"They can't say no to money, so give them too much!\nWalk into a giant coin to grab it, then press %s\nto roll it at a Money Bags. Watch him swell!",
	"When he's round as a ball, push him into a coin slot!\nFour slots open the vault. Hop over their stomps,\nand don't let the Short Changes shortchange you!",
]
const _LOCKS_OPEN: PackedStringArray = ["", "One lock open! Three to go!", "Two locks open! Two to go!", "Three locks open! One to go!", ""]


## One Money Bags on the screen, with his warning, his ring and the ball he turns into.
class BagLook:
	var actor: StreetCog
	var size := 1.0
	var tag: Label3D
	var warn: MeshInstance3D
	var ring: MeshInstance3D
	var ball: Node3D
	var at := Vector2.ZERO
	var h := 0.0
	var swell := 0.0
	var swell_from := 0.0
	var swell_to := 0.0
	var swell_age := 1.0
	var walked := Vector2.ZERO
	## How long a friend's ball has stood still.
	var still := 0.0


class ThiefLook:
	var actor: StreetCog
	var size := 1.0
	var at := Vector2.ZERO
	var h := 0.0
	var bowl_wait := 0.0


class Joke:
	var node: Node3D
	var from := Vector2.ZERO
	var at := Vector2.ZERO
	var age := -1.0
	var asked := false


class Pig:
	var whole: Node3D
	var broken: Node3D
	var pieces: Array[Node3D] = []
	var rests: Array[Vector3] = []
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
## How many coins the server asks for now. It drops when somebody leaves or goes sad.
var _need_now := 0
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
var _spot := Vector2.ZERO
var _high := 0.0
var _rise := 0.0
var _heading := 0.0
var _speed := 0.0
## Whether a direction is held down. Walking into a ball that doesn't give has no speed.
var _pressing := false
var _slip := 0.0
var _hurt := 0.0
var _jump_was := true
var _hold := 0
var _hold_pose := ""
var _ask_wait := 0.0
var _grab_wait := 0.0
var _turned_away := 0.0
var _memos := 0
var _slots_done := 0
var _shake := 0.0
var _near_was := 0.05
var _intro_phase := -1
var _intro_from := Vector3.ZERO
var _intro_basis := Basis.IDENTITY
var _look_at := Vector2.ZERO
var _bags: Array[BagLook] = []
var _thieves: Array[ThiefLook] = []
var _jokes: Array[Joke] = []
var _pigs: Array[Pig] = []
var _booms: Array[Boom] = []
var _boom_mats: Array[Material] = []
var _coins: MultiMesh
var _coin_at := PackedVector2Array()
var _coin_h := PackedFloat32Array()
var _coin_spin := PackedFloat32Array()
var _levers: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _print_age: Array[float] = [9.0, 9.0]
var _lights: Array[MeshInstance3D] = []
var _locks: Array[Node3D] = []
var _lock_home: Array[Vector3] = []
var _lock_age: Array[float] = [-1.0, -1.0, -1.0, -1.0]
var _door: Node3D
var _red: StandardMaterial3D
var _green: StandardMaterial3D
var _lit: StandardMaterial3D
var _pointer: Node3D
var _coin_arrow: Node3D
var _voices: Array[AudioStreamPlayer] = []
var _cut: Array[float] = []
var _voice_at := 0
var _loop: AudioStreamPlayer
var _streams: Dictionary[String, AudioStream] = {}
var _peers := PackedInt32Array()
var _pals: Array[ToonActor] = []
var _standing := PackedInt32Array()
var _party_wait := 0.0
var _free_wait := 0.0
var _map_wait := 0.0
var _faces_done: Array[bool] = [false, false, false, false]


func _ready() -> void:
	# Lower priorities run first. The street camera is 0, so this aims after it.
	process_priority = 20


func busy() -> bool:
	return _live


## Every model and picture the vault needs, for whoever wants to read them ahead of time.
static func files(layout: int) -> PackedStringArray:
	var found := _LAYOUTS.files(layout)
	found.append_array(PackedStringArray([_ROOM, _EXIT, _SLOT, _MACHINE, _COIN, _BALL, _PIG, _PIECES, _MEMO, _ARROW, _BOOM]))
	found.append_array(PackedStringArray(["res://assets/cogs/suits/mb.glb", "res://assets/cogs/suits/sc.glb"]))
	found.append_array(_HUD.files())
	found.append_array(_CARD.files())
	return found


## Where the elevator's doors stand, from the middle of the vault.
static func elevator_frame() -> Transform3D:
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0.0, 0.0, 49.5))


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
	_place = _PLACE.new()
	_place.open(int(run.get("layout", 1)))
	_card = card
	_root = Node3D.new()
	_root.name = "FieldCoins"
	_root.position = origin
	add_child(_root)
	# All of it in one frame would freeze the elevator ride, so _process does a little each frame.
	_rooms = _ROOMS.new()
	_steps = [_build_mats, _build_room]
	_steps.append_array(_rooms.steps(_root, _place))
	_steps.append_array([_build_exit, _build_slots, _build_machines, _build_pigs, _build_coins, _build_rings, _build_booms, _build_jokes, _build_arrows] as Array[Callable])
	for index: int in _GAME.BAGS:
		_steps.append(_build_bag.bind(index))
	for index: int in _GAME.thieves(_stars, _party_size):
		_steps.append(_build_thief.bind(index))
	_steps.append(_warm_clip.bind(true, "effort"))
	_steps.append(_warm_clip.bind(true, "glower"))
	_steps.append(_warm_clip.bind(false, "flatten"))
	_steps.append(_build_voices)
	for path: String in _SOUNDS:
		_steps.append(_build_sound.bind(path))
	_steps.append(_build_hud)
	_steps.append(_build_card)
	_steps.append(_show_start)


## Builds for this long, or all that is left when there is no time to wait.
func _build_some(budget_usec: int) -> void:
	var from := Time.get_ticks_usec()
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		step.call()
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
	_grab_wait = maxf(_grab_wait - delta, 0.0)
	_read_party(delta)
	_catch_up(_now - _INTRO_TIME)
	_read_need(run)
	_refresh_hold()
	_place_cogs(delta)
	if over and not _sad:
		_end_game(run)
	elif not _left and not _sad:
		_walk(delta)
		_touch_things(delta)
		_reach_exit()
	elif not _sad:
		_speed = 0.0
		_toon.call("walk_held", 0.0, delta)
	_draw_coins(delta)
	_draw_balls(delta)
	_draw_machines(delta)
	_draw_door(delta)
	_draw_jokes(delta)
	_draw_pigs(delta)
	_draw_booms(delta)
	_draw_arrows()
	_roll_sound()
	_draw_hud(delta)


func _start(run: Dictionary) -> void:
	_playing = true
	last_heal = 0
	var index := 0
	var mine := _me()
	var toons: Array = run.get("toons", [])
	for item: Variant in toons:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == mine:
			_seat = index
		index += 1
	# The server counted the party as this floor began, and everybody has to use that number.
	var game: Variant = run.get("game")
	_party_size = clampi(int((game as Dictionary).get("party", toons.size())) if game is Dictionary else toons.size(), 1, 4)
	_need_now = 0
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


## The Toons stand in a row by the elevator and the Cogs come out.
func _begin_game() -> void:
	_begun = true
	if _card != null:
		_card.call("quiet")
	for index: int in _bags.size():
		var look := _bags[index]
		var bag := _sim.bags[index]
		look.at = Vector2(bag.x, bag.z)
		look.swell = 0.0
		look.swell_to = 0.0
		look.swell_age = 1.0
		look.actor.visible = true
		look.tag.visible = true
		_write_tag(index)
	for index: int in _coin_at.size():
		_coin_at[index] = Vector2(_sim.coins[index].x, _sim.coins[index].z)
	_spot = Vector2((float(_seat) - float(_party_size - 1) * 0.5) * 4.0, _START_Z)
	_look_at = _spot
	_heading = 0.0
	_high = 0.0
	_toon.call("visit_friend", _to_world(_spot, 0.0), _heading)
	_hud.visible = true
	_hint("find", "Grab a giant coin!", 0.0)


func _reach_exit() -> void:
	var far := _spot.distance_to(_EXIT_AT)
	if not _sim.opened:
		if far < _EXIT_REACH + 1.5:
			_hint("shut", "Four coin slots, four locks.\nFill them all to open the vault!", 3.0)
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
	if _playing:
		if is_instance_valid(_toon):
			_toon.call("show_street_buttons", true)
			var actor := _actor()
			if actor != null and _hold_pose != "":
				actor.clear_gesture()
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
	_acts = []
	_act_at = 0
	_now = -1.0
	_part = 0.0
	_behind = 0.0
	_opened_at = -1.0
	_alerted = false
	_hints.clear()
	_high = 0.0
	_rise = 0.0
	_speed = 0.0
	_pressing = false
	_slip = 0.0
	_hurt = 0.0
	_jump_was = true
	_hold = 0
	_hold_pose = ""
	_ask_wait = 0.0
	_grab_wait = 0.0
	_turned_away = 0.0
	_memos = 0
	_slots_done = 0
	_shake = 0.0
	_intro_phase = -1
	_bags.clear()
	_thieves.clear()
	_jokes.clear()
	_pigs.clear()
	_booms.clear()
	_boom_mats.clear()
	_coins = null
	_levers.clear()
	_lamps.clear()
	_print_age = [9.0, 9.0]
	_lights.clear()
	_locks.clear()
	_lock_home.clear()
	_lock_age = [-1.0, -1.0, -1.0, -1.0]
	_door = null
	_pointer = null
	_coin_arrow = null
	_voices.clear()
	_cut.clear()
	_voice_at = 0
	_loop = null
	_streams.clear()
	_peers.clear()
	_pals.clear()
	_standing.clear()
	_party_wait = 0.0
	_free_wait = 0.0
	_map_wait = 0.0
	_faces_done = [false, false, false, false]
	for child: Node in get_children():
		child.queue_free()


# ---- Building the vault ----


func _build_mats() -> void:
	_red = _glow(Color(1.0, 0.16, 0.1))
	_green = _glow(Color(0.25, 1.0, 0.3))
	_lit = _glow(Color(1.0, 0.95, 0.45))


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


func _build_room() -> void:
	_put(_ROOM, Vector3.ZERO, 0.0)


func _build_exit() -> void:
	var made := _put(_EXIT, Vector3(0.0, 0.0, -49.9), 0.0)
	_door = made.find_child("door", true, false) as Node3D
	for index: int in 4:
		var lock := made.find_child("lock%d" % (index + 1), true, false) as Node3D
		_locks.append(lock)
		_lock_home.append(lock.position)
	# What shows through the doorway once the door is open.
	var card := QuadMesh.new()
	card.size = Vector2(12.0, 12.5)
	card.material = _glow(Color(0.02, 0.09, 0.05))
	var dark := MeshInstance3D.new()
	dark.mesh = card
	dark.position = Vector3(0.0, 6.4, -49.95)
	_root.add_child(dark)


func _build_slots() -> void:
	for at: Vector2 in _place.slots:
		var made := _put(_SLOT, Vector3(at.x, 0.0, at.y), 90.0 if at.x < 0.0 else -90.0)
		var light := made.find_child("light", true, false) as MeshInstance3D
		light.material_override = _red
		_lights.append(light)


func _build_machines() -> void:
	for row: Array in _place.table["machines"]:
		var made := _put(_MACHINE, Vector3(float(row[0]), 0.0, float(row[1])), 90.0 * float(row[2]))
		_levers.append(made.find_child("lever", true, false) as Node3D)
		_lamps.append(made.find_child("light", true, false) as MeshInstance3D)


func _build_pigs() -> void:
	for row: Array in _place.table["pigs"]:
		var at := Vector2(float(row[0]), float(row[1]))
		var turn := float(row[2])
		var pig := Pig.new()
		pig.whole = _put(_PIG, Vector3(at.x, 0.0, at.y), turn)
		pig.broken = _put(_PIECES, Vector3(at.x, 0.0, at.y), turn)
		pig.broken.visible = false
		for index: int in 6:
			var piece := pig.broken.find_child("piece%d" % (index + 1), true, false) as Node3D
			pig.pieces.append(piece)
			pig.rests.append(piece.position)
		pig.tag = _sign("+%d" % _RULES.small_heal(_stars), _HEAL_INK, Color(0.0, 0.25, 0.0), 0.03)
		pig.tag.position = Vector3(at.x, 6.4, at.y)
		pig.tag.visible = false
		_pigs.append(pig)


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


## All twenty coins are drawn together.
func _build_coins() -> void:
	var made := (load(_COIN) as PackedScene).instantiate()
	var source := made.find_child("giant_coin", true, false) as MeshInstance3D
	if source == null:
		source = made as MeshInstance3D
	_coins = MultiMesh.new()
	_coins.transform_format = MultiMesh.TRANSFORM_3D
	_coins.mesh = source.mesh
	_coins.instance_count = _SIM.POOL
	made.free()
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _coins
	shown.custom_aabb = AABB(Vector3(-52.0, -1.0, -52.0), Vector3(104.0, 12.0, 104.0))
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(shown)
	_coin_at.resize(_SIM.POOL)
	_coin_h.resize(_SIM.POOL)
	_coin_spin.resize(_SIM.POOL)
	for index: int in _SIM.POOL:
		_coin_h[index] = 90.0
		_coin_spin[index] = 0.0
		var on_spot: bool = index < _place.spots.size()
		_coin_at[index] = _place.spots[index] if on_spot else Vector2.ZERO
		_coins.set_instance_transform(index, _coin_stands(_coin_at[index], 90.0, 0.0) if on_spot else _nowhere())


func _nowhere() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0.0, -0.5, 0.0))


func _coin_stands(at: Vector2, h: float, spin: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(h) + PI * 0.5) * Basis(Vector3.BACK, spin), Vector3(at.x, 2.0, at.y))


## A flat ring 1 across for each stomp, and a round red warning under it. Each is stretched
## to its size, so all of them share two meshes and two materials.
func _build_rings() -> void:
	var round := CylinderMesh.new()
	round.top_radius = 1.0
	round.bottom_radius = 1.0
	round.height = 0.02
	round.radial_segments = 40
	round.rings = 1
	round.cap_bottom = false
	round.material = _haze(Color(1.0, 0.12, 0.08, 0.34))
	var wave := TorusMesh.new()
	wave.inner_radius = 0.9
	wave.outer_radius = 1.0
	wave.rings = 40
	wave.ring_segments = 6
	wave.material = _haze(Color(1.0, 0.82, 0.2, 0.85))
	for index: int in _GAME.BAGS:
		var look := BagLook.new()
		look.warn = _flat(round)
		look.ring = _flat(wave)
		look.ball = _put(_BALL, Vector3(0.0, _GAME.BALL_R, 0.0), 0.0)
		look.ball.visible = false
		_bags.append(look)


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
	_coin_arrow = _arrow(packed, paint, 8.0)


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


func _build_bag(index: int) -> void:
	var look := _bags[index]
	look.actor = _make_cog("mb")
	look.size = look.actor.scale.x
	look.tag = _sign("", Color(1.0, 0.85, 0.15), Color(0.25, 0.15, 0.0), 0.028)
	look.tag.visible = false


func _build_thief(_index: int) -> void:
	var look := ThiefLook.new()
	look.actor = _make_cog("sc")
	look.size = look.actor.scale.x
	_thieves.append(look)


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


## The first use of a movement reads it from the disk, so each is used once behind the doors.
func _warm_clip(bags: bool, key: String) -> void:
	if bags:
		for look: BagLook in _bags:
			look.actor.play_attack(key, 0.1)
			look.actor.play_step(false, 0.0)
	else:
		for look: ThiefLook in _thieves:
			look.actor.play_attack(key, 0.1)
			look.actor.play_step(false, 0.0)


func _build_voices() -> void:
	for index: int in _VOICES:
		var player := ToonAudio.effect_player()
		add_child(player)
		_voices.append(player)
		_cut.append(0.0)
	_loop = ToonAudio.effect_player()
	_loop.volume_db = linear_to_db(0.3)
	add_child(_loop)


func _build_sound(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	if path == _ROLL:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_loop.stream = stream
		return
	_streams[path] = stream


func _build_hud() -> void:
	_hud = _HUD.new()
	_hud.place = _place
	add_child(_hud)
	_hud.thief_at.resize(0)


func _build_card() -> void:
	if _card == null:
		_card = _CARD.new()
		add_child(_card)
	_card.call("finish")


## The vault as the doors open on it: coins and pigs, and the Cogs still away.
func _show_start() -> void:
	for look: BagLook in _bags:
		look.actor.visible = false
	for look: ThiefLook in _thieves:
		look.actor.visible = false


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
	# The east machine prints the coin on its middle spot while the camera looks at it.
	var since := _now - third - 2.0
	var goal := _place.spots[_INTRO_COIN]
	var chute := _place.chutes[1]
	if phase == 0 or since < 0.0:
		_coins.set_instance_transform(_INTRO_COIN, _nowhere())
	else:
		if since < 0.5 and _print_age[1] > 2.0:
			_print_age[1] = 0.0
			_sfx(_PRINT, 0.6)
		var part := clampf((since - 0.3) / 1.2, 0.0, 1.0)
		var at := chute.lerp(goal, part)
		var turn := lerpf(-90.0, 90.0, clampf((since - 1.5) / 0.4, 0.0, 1.0))
		_coins.set_instance_transform(_INTRO_COIN, _coin_stands(at, turn, -part * chute.distance_to(goal) * 0.5 * signf(goal.x - chute.x)))
	_draw_machines(delta)
	var guide := _bags[_GUIDE_BAG]
	guide.actor.visible = phase == 2
	if phase != 2:
		return
	var clock := _now - third * 2.0
	var full := smoothstep(2.0, 2.4, clock) - smoothstep(5.0, 5.6, clock)
	var swell := (full + sin(clampf((clock - 2.0) / 0.6, 0.0, 1.0) * PI) * 0.15) * 0.75
	var stand := _place.homes[_GUIDE_BAG].get_center()
	guide.at = stand
	_size_bag(guide, swell, 1.0, 1.0)
	guide.actor.position = Vector3(stand.x, 0.0, stand.y)
	guide.actor.rotation_degrees.y = rad_to_deg(atan2(-12.0, -12.0))
	if clock > 5.0:
		guide.actor.play_attack("glower", clock - 5.0)
	else:
		guide.actor.play_step(false, delta)


func _aim_intro(camera: Camera3D) -> void:
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = _FOV
	var third := _INTRO_TIME / 3.0
	if _now < third:
		var ease_in := smoothstep(0.0, 1.0, _now / 4.0)
		var from := _root.to_global(Vector3(0.0, 13.0, -22.0))
		camera.global_position = _intro_from.lerp(from, ease_in)
		var look := Basis.looking_at(_root.to_global(Vector3(0.0, 7.0, -49.0)) - from, Vector3.UP)
		camera.global_basis = _intro_basis.slerp(look, ease_in)
	elif _now < third * 2.0:
		camera.global_position = _root.to_global(Vector3(_place.spots[_INTRO_COIN].x + 3.0, 12.0, _place.spots[_INTRO_COIN].y + 18.0))
		camera.look_at(_root.to_global(Vector3((_place.spots[_INTRO_COIN].x + _place.chutes[1].x) * 0.5, 3.0, _place.spots[_INTRO_COIN].y)), Vector3.UP)
	else:
		var stand := _place.homes[_GUIDE_BAG].get_center()
		camera.global_position = _root.to_global(Vector3(stand.x + 12.0, 9.0, stand.y + 12.0))
		camera.look_at(_root.to_global(Vector3(stand.x, 4.0, stand.y)), Vector3.UP)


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
	var goal := Vector2(clampf(_spot.x, -23.0, 23.0), clampf(_spot.y, -38.0, 33.0))
	_look_at = _look_at.lerp(goal, 1.0 - exp(-14.0 * delta))
	_shake = maxf(_shake - 2.2 * delta, 0.0)
	var rumble := sin(_now * 48.0) * minf(_shake, 5.0) * 0.08
	var tilt := deg_to_rad(60.0)
	var back := Vector3(0.0, sin(tilt), cos(tilt))
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = _FOV
	camera.near = _NEAR
	camera.global_position = _to_world(_look_at, 0.0) + back * _REACH + Vector3(rumble, rumble * 0.35, 0.0)
	camera.look_at(camera.global_position - back, Vector3.UP)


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
	var x := float(act[4])
	var z := float(act[5])
	var mine := peer == _me()
	match op:
		"grab", "roll", "drop", "lose", "free", "slot", "feed", "bowl":
			_sim.act(op, peer, n, x, z, float(act[6]))
			if mine and op != "feed" and op != "bowl":
				_ask_wait = 0.0
			if mine and op == "grab" and not _has_in_sim(n):
				# It was swallowed or carried off first, so these hands are empty after all.
				_report("drop", n, _spot.x, _spot.y, 0.0)
			if op == "lose" and mine:
				_hint("lost", "Hey! That Short Change took your coin!", 3.0)
				_quiet_sfx(_STEAL, 1.0)
		"open":
			_sim.act(op, 0, 0, 0.0, 0.0, 0.0)
			_open_vault(float(act[3]))
		"memo":
			_take_joke(n, mine)
		"drink":
			if not mine:
				_float_laff(_pal(peer), clampi(int(x), 0, _RULES.small_heal(_stars)))
		"bump":
			var actor := _pal(peer)
			if not mine and actor != null and _behind < 0.5:
				actor.play_emote(14)


func _has_in_sim(n: int) -> bool:
	if n >= _GAME.BALL:
		var bag := _sim.bags[clampi(n - _GAME.BALL, 0, _GAME.BAGS - 1)]
		return bag.state == _SIM.PUSHED and bag.peer == _me()
	var coin := _sim.coin_of(n)
	return coin != null and coin.state == _SIM.HELD and coin.peer == _me()


## What happened in a step. After a freeze the steps are only caught up with, so nothing is
## heard then, and coins that were swallowed long ago are not reported again.
func _hear(what: int, a: int, b: int, x: float, z: float) -> void:
	var at := Vector2(x, z)
	var late := _behind > 0.5
	match what:
		_SIM.TELL_PRINT:
			if not late:
				_print_age[a] = 0.0
				_near_sfx(_PRINT, at, 0.35)
		_SIM.TELL_CLINK:
			if not late:
				_near_sfx(_CLINK, at, 0.8)
		_SIM.TELL_EAT:
			# With nobody else standing there is no other computer to say it after a freeze.
			if _behind < 2.0 or _standing.size() < 2:
				_report("feed", b, float(a), x, z)
			_swell(a)
			if not late:
				_near_sfx(_GULP, at, 1.0, 1.0)
				_near_sfx(_SWELL, at, 0.5)
				_hint("gulp", "Gulp! He wants more!", 3.0)
		_SIM.TELL_STOMP:
			if not late:
				var far := _spot.distance_to(at)
				_shake = maxf(_shake, 1.2 * float(b) * (1.0 - far / 30.0))
				_near_sfx(_STOMP, at, 0.9)
		_SIM.TELL_FULL:
			_swell(a)
			_bags[a].tag.text = "FULL!"
			if not late:
				_near_sfx(_SWELL, at, 1.0)
		_SIM.TELL_POP:
			_bags[a].at = at
			_bags[a].walked = at
			_bags[a].ball.basis = Basis.IDENTITY
			_throw_jokes(a * 2, at, 5.0)
			if not late:
				_near_sfx(_POP, at, 1.0)
				_boom(at, 5.0, 1.3)
				_hint("ball", "He's all puffed up!\nPush him into a coin slot!", 5.0)
		_SIM.TELL_STOLEN:
			if not late:
				_near_sfx(_STEAL, at, 0.6)
				_hint("steal", "Hey! A Short Change is swiping a coin!", 3.0)
		_SIM.TELL_BOWLED:
			if b == 1:
				_throw_jokes(_GAME.BAGS * 2 + a * 2, at, 2.5)
			if not late:
				_near_sfx(_STRIKE, at, 1.0)
				_hint("strike", "Strike!", 2.0)
		_SIM.TELL_PUFF:
			if not late:
				_boom(at, 2.5, 0.7)
		_SIM.TELL_SLOT:
			_slots_done += 1
			_lights[b].material_override = _green
			_lock_age[b] = 0.0
			_hud.set_slot(b)
			if not late:
				_quiet_sfx(_LOCK, 1.0)
				if _slots_done < _GAME.BAGS:
					_hud.say(_LOCKS_OPEN[_slots_done], 3.0)


func _open_vault(stamp: float) -> void:
	if _opened_at >= 0.0:
		return
	_opened_at = stamp
	_hud.open_vault()
	if _finished or _left:
		return
	_quiet_sfx(_DOOR, 1.0)
	_tune(_RUSH, 0.9)
	_hud.say("THE VAULT IS OPEN FOR 60 SECONDS!\nGET THERE FAST FOR A BIGGER TOON-UP", 0.0)


# ---- The party ----


## Four times a second: who is here, and who can still hold something.
func _read_party(delta: float) -> void:
	_free_wait = maxf(_free_wait - delta, 0.0)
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
		_standing.clear()
		for rider: Variant in (item as Dictionary).get("toons", []):
			if not (rider is Dictionary):
				continue
			var peer := int((rider as Dictionary).get("id", 0))
			if int((rider as Dictionary).get("hp", 0)) > 0:
				_standing.append(peer)
			if peer != _me():
				_peers.append(peer)
				_pals.append(_toon.call("remote_actor", peer) as ToonActor)
		_free_lost()
		return


## A Toon who left or went sad drops what they had. Anybody may say so.
func _free_lost() -> void:
	if _free_wait > 0.0 or _standing.is_empty():
		return
	for coin: _SIM.Coin in _sim.coins:
		if coin.state == _SIM.HELD and not _standing.has(coin.peer):
			_free_wait = 1.5
			_report("free", coin.serial, 0.0, 0.0, 0.0)
	for index: int in _sim.bags.size():
		var bag := _sim.bags[index]
		if bag.state == _SIM.PUSHED and not _standing.has(bag.peer):
			_free_wait = 1.5
			_report("free", _GAME.BALL + index, 0.0, 0.0, 0.0)


func _pal(peer: int) -> ToonActor:
	for index: int in _peers.size():
		if _peers[index] == peer and is_instance_valid(_pals[index]):
			return _pals[index]
	return null


# ---- This player's Toon ----


## What the shared steps say is in this Toon's hands.
func _refresh_hold() -> void:
	var mine := _me()
	var found := 0
	for coin: _SIM.Coin in _sim.coins:
		if coin.state == _SIM.HELD and coin.peer == mine:
			found = coin.serial
	for index: int in _sim.bags.size():
		if _sim.bags[index].state == _SIM.PUSHED and _sim.bags[index].peer == mine:
			found = _GAME.BALL + index
	if found == _hold:
		return
	var had := _hold
	_hold = found
	_turned_away = 0.0
	if found == 0:
		_grab_wait = 0.6
		_end_pose()
		if had < _GAME.BALL and _hints.has("roll") and not _hints.has("rolled"):
			_hints["rolled"] = true
			_hud.say("")
	elif found >= _GAME.BALL:
		_heading = _way(_bags[found - _GAME.BALL].at - _spot)
	else:
		_hint("roll", "Press %s to roll it at a Money Bags!" % _jump_key(), 0.0)


func _let_go(op: String) -> void:
	if _ask_wait > 0.0:
		return
	_ask_wait = 1.0
	var at := _bags[_hold - _GAME.BALL].at if _hold >= _GAME.BALL else _held_coin_at()
	_report(op, _hold, at.x, at.y, _heading)


## The coin stays this side of the walls and the machines, even with a Toon right up to them.
func _held_coin_at() -> Vector2:
	var at := _spot + _forward(_heading) * _COIN_OUT
	at.x = clampf(at.x, -_GAME.COIN_EDGE, _GAME.COIN_EDGE)
	at.y = clampf(at.y, -_GAME.COIN_EDGE, _GAME.COIN_EDGE)
	return at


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
	if _hold != 0 and (_slip > 0.0 or _sim.opened) and _ask_wait <= 0.0:
		_let_go("drop")
	var was := _spot
	if _hold >= _GAME.BALL:
		_push_ball(push, delta)
		if jump and _ask_wait <= 0.0:
			_let_go("drop")
			_hop()
	else:
		_go(push, delta)
		if jump:
			if _hold > 0:
				_roll()
			elif _high <= 0.0:
				_hop()
	_fall(delta)
	_keep_inside()
	_pressing = push != Vector2.ZERO
	_speed = was.distance_to(_spot) / maxf(delta, 0.0001) if push != Vector2.ZERO else 0.0
	_toon.call("visit_friend", _to_world(_spot, _high), _heading)
	_pose(push != Vector2.ZERO, delta)
	if _hold >= _GAME.BALL:
		_try_slot()


func _go(push: Vector2, delta: float) -> void:
	var step := Vector2.ZERO
	if push != Vector2.ZERO:
		var want := _way(push)
		if _hold > 0:
			var gap := wrapf(want - _heading, -180.0, 180.0)
			_heading = wrapf(_heading + clampf(gap, -_TURN_COIN * delta, _TURN_COIN * delta), -180.0, 180.0)
			step = _forward(_heading) * _RUN_COIN * clampf(cos(deg_to_rad(gap)) + 0.3, 0.0, 1.0) * delta
		else:
			_heading = want
			step = push * _RUN * delta
	_spot = _push_out(_spot + step, step.length() + _PUSH_OUT * delta)


func _hop() -> void:
	_rise = _HOP
	_high = 0.001


func _fall(delta: float) -> void:
	if _high <= 0.0:
		return
	_rise -= _GRAVITY * delta
	_high = maxf(_high + _rise * delta, 0.0)
	if _high <= 0.0:
		_rise = 0.0


func _end_hop() -> void:
	_high = 0.0
	_rise = 0.0
	if _begun:
		_toon.call("visit_friend", _to_world(_spot, 0.0), _heading)


## Nobody leaves the vault. A place that makes no sense goes back to the start.
func _keep_inside() -> void:
	if not _spot.is_finite() or not is_finite(_high):
		_spot = Vector2(0.0, _START_Z)
		_high = 0.0
		_rise = 0.0
	_spot.x = clampf(_spot.x, -_FLOOR_SIDE, _FLOOR_SIDE)
	_spot.y = clampf(_spot.y, _FLOOR_NORTH, _FLOOR_SOUTH)


## Slides a Toon round whatever is in the way. `most` is how far it may move them, so someone
## who ends up inside a ball is eased out of it.
func _push_out(at: Vector2, most: float) -> Vector2:
	at += (_place.out_of(at.x, at.y, _GAME.TOON_R) - at).limit_length(most)
	for index: int in _pigs.size():
		if not _pigs[index].used:
			at = _round(at, _place.pigs[index], _PLACE.PIG_R + _GAME.TOON_R, most)
	for index: int in _bags.size():
		var state := _sim.bags[index].state
		if state >= _SIM.FULL and state <= _SIM.PUSHED and _hold != _GAME.BALL + index:
			at = _round(at, _bags[index].at, _GAME.BALL_R + _GAME.TOON_R, most)
	return at


func _round(at: Vector2, middle: Vector2, reach: float, most: float) -> Vector2:
	var away := at - middle
	var far := away.length()
	if far >= reach:
		return at
	var way := away / far if far > 0.01 else Vector2.DOWN
	return at + way * minf(reach - far, most)


## A ball stays 5.5 in front. Turning swings it round the Toon, and if it can't go somewhere
## then neither can they.
func _push_ball(push: Vector2, delta: float) -> void:
	if push == Vector2.ZERO:
		_turned_away = 0.0
		return
	var gap := wrapf(_way(push) - _heading, -180.0, 180.0)
	if absf(gap) > 100.0:
		# Pulling away lets go of him.
		_turned_away += delta
		if _turned_away > 0.12:
			_let_go("drop")
		return
	_turned_away = 0.0
	var mine := _hold - _GAME.BALL
	var ball := _spot + _forward(_heading) * _BALL_OUT
	var turned := _heading + clampf(gap, -_TURN_BALL * delta, _TURN_BALL * delta)
	var swung := _spot + _forward(turned) * _BALL_OUT
	if _ball_fits(mine, swung, ball):
		_heading = wrapf(turned, -180.0, 180.0)
		ball = swung
	var step := _forward(_heading) * _RUN_BALL * delta
	if not _shove(mine, ball, step):
		if not _shove(mine, ball, Vector2(step.x, 0.0)):
			_shove(mine, ball, Vector2(0.0, step.y))
	# Close to an open slot, he drifts onto its middle line by himself.
	ball = _spot + _forward(_heading) * _BALL_OUT
	for slot: int in _GAME.SLOTS:
		var hole := _place.slots[slot]
		if signf(ball.x) == signf(hole.x) and absf(ball.x) > absf(hole.x) - 12.0 and absf(ball.y - hole.y) < 5.0 and _sim.slot_free(slot):
			_shove(mine, ball, Vector2(0.0, clampf(hole.y - ball.y, -4.0 * delta, 4.0 * delta)))


func _shove(mine: int, ball: Vector2, step: Vector2) -> bool:
	if step == Vector2.ZERO or not _ball_fits(mine, ball + step, ball) or not _toon_fits(mine, _spot + step, _spot):
		return false
	_spot += step
	return true


## Clear, or at least less in the way than it was.
func _ball_fits(mine: int, to: Vector2, from: Vector2) -> bool:
	var deep := _ball_deep(mine, to)
	return deep <= 0.0 or deep < _ball_deep(mine, from) - 0.00001


func _ball_deep(mine: int, at: Vector2) -> float:
	var side := 42.0
	for slot: int in _GAME.SLOTS:
		var hole := _place.slots[slot]
		if signf(at.x) == signf(hole.x) and absf(at.y - hole.y) < _GAME.LANE and _sim.slot_free(slot):
			side = _GAME.LANE_END
	var deep := maxf(absf(at.x) - side, absf(at.y) - 37.0)
	deep = maxf(deep, (absf(at.x) + absf(at.y) - 74.0) * 0.7)
	deep = maxf(deep, _place.deep(at.x, at.y, _GAME.BALL_R))
	for pig: Vector2 in _place.pigs:
		deep = maxf(deep, _GAME.in_circle(at.x, at.y, pig, _PLACE.PIG_R + _GAME.BALL_R))
	for index: int in _sim.bags.size():
		if index == mine or _sim.bags[index].state >= _SIM.SLOTTED:
			continue
		var reach := _sim.bags[index].reach() if _sim.bags[index].hungry() else _GAME.BALL_R
		deep = maxf(deep, _GAME.in_circle(at.x, at.y, _bags[index].at, _GAME.BALL_R + reach))
	return deep


func _toon_fits(mine: int, to: Vector2, from: Vector2) -> bool:
	var deep := _toon_deep(mine, to)
	return deep <= 0.0 or deep < _toon_deep(mine, from) - 0.00001


func _toon_deep(mine: int, at: Vector2) -> float:
	var deep := maxf(absf(at.x) - _FLOOR_SIDE, maxf(at.y - _FLOOR_SOUTH, _FLOOR_NORTH - at.y))
	deep = maxf(deep, _place.deep(at.x, at.y, _GAME.TOON_R))
	for index: int in _pigs.size():
		if not _pigs[index].used:
			deep = maxf(deep, _GAME.in_circle(at.x, at.y, _place.pigs[index], _PLACE.PIG_R + _GAME.TOON_R))
	for index: int in _sim.bags.size():
		var state := _sim.bags[index].state
		if index != mine and state >= _SIM.FULL and state <= _SIM.PUSHED:
			deep = maxf(deep, _GAME.in_circle(at.x, at.y, _bags[index].at, _GAME.BALL_R + _GAME.TOON_R))
	return deep


func _try_slot() -> void:
	var ball := _spot + _forward(_heading) * _BALL_OUT
	if _ask_wait > 0.0 or absf(ball.x) < _GAME.SLOT_X:
		return
	for slot: int in _GAME.SLOTS:
		var hole := _place.slots[slot]
		if signf(ball.x) == signf(hole.x) and absf(ball.y - hole.y) < _GAME.SLOT_LINE and _sim.slot_free(slot):
			_ask_wait = 1.0
			_report("slot", _hold, float(slot), 0.0, 0.0)
			return


## The coin turns itself toward a Money Bags nearly in front, or else a Short Change. This is
## worked out before it is sent, so everybody sees it roll the same way.
func _roll() -> void:
	if _ask_wait > 0.0:
		return
	var from := _held_coin_at()
	var aim := _heading
	var best := _AIM_BAG
	for index: int in _sim.bags.size():
		var bag := _sim.bags[index]
		if bag.hungry():
			var pace := _forward(bag.h) * (5.0 - 1.5 * bag.part()) if bag.state == _SIM.WALK else Vector2.ZERO
			var turn := _lead(from, _bags[index].at, pace)
			var gap := absf(wrapf(turn - _heading, -180.0, 180.0))
			if gap < best and from.distance_to(_bags[index].at) < _AIM_FAR:
				best = gap
				aim = turn
	if best >= _AIM_BAG:
		best = _AIM_THIEF
		for index: int in _sim.thieves.size():
			var thief := _sim.thieves[index]
			if thief.loose():
				var turn := _lead(from, _thieves[index].at, Vector2(thief.x - thief.was_x, thief.z - thief.was_z) / _TICK)
				var gap := absf(wrapf(turn - _heading, -180.0, 180.0))
				if gap < best and from.distance_to(_thieves[index].at) < _AIM_FAR:
					best = gap
					aim = turn
	_send_roll(from, aim)


func _lead(from: Vector2, at: Vector2, pace: Vector2) -> float:
	return _way(at + pace * from.distance_to(at) / _SIM.COIN_SPEED - from)


func _send_roll(from: Vector2, aim: float) -> void:
	_ask_wait = 1.0
	_sfx(_LET_GO, 0.7)
	_report("roll", _hold, from.x, from.y, aim)


## Arms up behind a coin or a ball. The clip goes to the others only when it changes.
func _pose(moving: bool, delta: float) -> void:
	var actor := _actor()
	if actor == null:
		return
	if _hold != 0 and _slip <= 0.0 and _high <= 0.0:
		var clip := "catch-run" if moving else "catch-neutral"
		if clip != _hold_pose:
			_hold_pose = clip
			actor.play_gesture(clip, 1.0, true)
		_toon.call("party_pose", _heading, _speed, false, clip)
		actor.set_locomotion(_speed, false, false, delta)
		return
	_end_pose()
	if _high > 0.0:
		_toon.call("party_pose", _heading, _speed, true, "")
		actor.set_locomotion(_speed, false, true, delta)
	else:
		_toon.call("walk_held", _speed, delta)


func _end_pose() -> void:
	if _hold_pose == "":
		return
	_hold_pose = ""
	var actor := _actor()
	if actor != null and _slip <= 0.0:
		actor.clear_gesture()


func _touch_things(delta: float) -> void:
	_gather()
	_try_pigs()
	if _slip > 0.0:
		return
	_try_hits(delta)
	if _slip > 0.0 or _sad:
		return
	_try_steal()
	if _hold > 0 and _hold < _GAME.BALL and _ask_wait <= 0.0:
		_walk_coin_in()
	if _hold >= _GAME.BALL:
		_bowl_with_ball(delta)
	if _hold == 0 and _ask_wait <= 0.0 and _grab_wait <= 0.0 and not _sim.opened and _high < 1.0:
		_try_grab()


func _try_grab() -> void:
	for index: int in _sim.bags.size():
		var bag := _sim.bags[index]
		if bag.state != _SIM.BALL and bag.state != _SIM.PUSHED:
			continue
		# A friend who has stood about with him for a long time has let go in all but name.
		if bag.state == _SIM.PUSHED and (_sim.age - bag.held_at < _GAME.HOLD_TIME + 0.3 or _bags[index].still < 3.0):
			continue
		var away := _bags[index].at - _spot
		if away.length() < _BALL_TOUCH and _pressing and _forward(_heading).dot(away.normalized()) > 0.5:
			_ask_wait = 1.0
			_report("grab", _GAME.BALL + index, 0.0, 0.0, 0.0)
			return
	for coin: _SIM.Coin in _sim.coins:
		if coin.state == _SIM.RESTING and _GAME.in_circle(_spot.x, _spot.y, Vector2(coin.x, coin.z), _COIN_TOUCH) > 0.0:
			_ask_wait = 1.0
			_report("grab", coin.serial, 0.0, 0.0, 0.0)
			return


func _walk_coin_in() -> void:
	var at := _held_coin_at()
	for index: int in _sim.bags.size():
		var bag := _sim.bags[index]
		if bag.hungry() and at.distance_to(_bags[index].at) < _GAME.COIN_R + bag.reach() + 0.5:
			_send_roll(at, _way(_bags[index].at - at))
			return


func _bowl_with_ball(delta: float) -> void:
	var ball := _spot + _forward(_heading) * _BALL_OUT
	for index: int in _sim.thieves.size():
		var look := _thieves[index]
		look.bowl_wait = maxf(look.bowl_wait - delta, 0.0)
		if look.bowl_wait <= 0.0 and _sim.thieves[index].loose() and ball.distance_to(look.at) < _GAME.BALL_R + _GAME.THIEF_R + 0.3:
			look.bowl_wait = 1.0
			_report("bowl", index, look.at.x, look.at.y, 0.0)


func _try_steal() -> void:
	if _hold <= 0 or _hold >= _GAME.BALL or _ask_wait > 0.0:
		return
	var at := _held_coin_at()
	for index: int in _sim.thieves.size():
		if _sim.thieves[index].state == _SIM.SEEK and at.distance_to(_thieves[index].at) < 2.6:
			_ask_wait = 1.0
			_report("lose", _hold, at.x, at.y, float(index))
			return


func _try_hits(delta: float) -> void:
	if _hurt > 0.0 or _sim.opened:
		return
	for index: int in _sim.bags.size():
		var bag := _sim.bags[index]
		if bag.ring >= 0.0 and _high < 1.0:
			var edge := _ring_now(bag)
			var far := _spot.distance_to(Vector2(bag.ring_x, bag.ring_z))
			if far < edge + 1.0 and far > edge - 1.0 - _SIM.RING_SPEED * delta:
				_take_hit(bag.ring_stage)
				return
		if bag.hungry() and _spot.distance_to(_bags[index].at) < bag.reach() + _GAME.TOON_R:
			_take_hit(2)
			return
	for index: int in _sim.thieves.size():
		var thief := _sim.thieves[index]
		# One who is still growing out of his corner can't be seen coming yet.
		if thief.loose() and thief.age > _COME_OUT and _high < 3.0 and _spot.distance_to(_thieves[index].at) < 2.2:
			_take_hit(1)
			return


func _take_hit(base: int) -> void:
	var loadout := _loadout()
	_sfx(_HIT)
	_report("bump", base, _spot.x, _spot.y, 0.0)
	if _hold != 0:
		_ask_wait = 0.0
		_let_go("drop")
	if loadout != null:
		# Hits grow with the stars.
		loadout.take_damage(base + int(round(float(base) * 9.0 * _RULES.star_part(_stars))))
		loadout.save()
		_report_laff(loadout)
		if loadout.hp <= 0:
			_go_sad()
			return
	_end_pose()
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
	_end_pose()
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


## Each pig bursts for the one Toon it healed. Friends still see theirs whole.
func _try_pigs() -> void:
	if _slip > 0.0:
		return
	for index: int in _pigs.size():
		var pig := _pigs[index]
		if pig.used or _spot.distance_to(_place.pigs[index]) > _PIG_REACH:
			continue
		var loadout := _loadout()
		if loadout == null or loadout.hp <= 0 or loadout.hp >= loadout.max_hp:
			return
		pig.used = true
		pig.age = 0.0
		pig.whole.visible = false
		pig.broken.visible = true
		pig.tag.visible = false
		_hud.pig_left[index] = false
		var had := loadout.hp
		_toon.call("heal", _RULES.small_heal(_stars))
		_report("drink", index, float(loadout.hp - had), 0.0, 0.0)
		_report_laff(loadout)
		_sfx(_OINK, 0.8)
		_sfx(_SMASH, 0.7)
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


## Two fly out, one to each side, and land where a Toon can reach them.
func _throw_jokes(first: int, from: Vector2, side: float) -> void:
	for index: int in 2:
		if first + index >= _jokes.size():
			return
		var joke := _jokes[first + index]
		if joke.age >= 0.0:
			continue
		var at := from + Vector2(side if index == 1 else -side, 0.0)
		at.x = clampf(at.x, -43.0, 43.0)
		at.y = clampf(at.y, -43.0, 42.0)
		# A wall may be between them, and then it lands on this side.
		at = from.lerp(at, _place.reach_along(from, at, 1.5))
		at = _place.out_of(at.x, at.y, 1.5)
		joke.from = from
		joke.at = at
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


func _ring_now(bag: _SIM.Bag) -> float:
	return _SIM.RING_FROM + maxf(bag.ring - _TICK * (1.0 - _part), 0.0) * _SIM.RING_SPEED


## Where the camera can't see, a Cog only moves. There is no need to pose him.
func _in_view(at: Vector2) -> bool:
	return absf(at.x - _look_at.x) < 38.0 and at.y - _look_at.y < 24.0 and at.y - _look_at.y > -36.0


func _place_cogs(delta: float) -> void:
	for index: int in _bags.size():
		_place_bag(index, delta)
	for index: int in _thieves.size():
		if index < _sim.thieves.size():
			_place_thief(index, delta)


func _place_bag(index: int, delta: float) -> void:
	var look := _bags[index]
	var bag := _sim.bags[index]
	var age := bag.age - _TICK * (1.0 - _part)
	look.warn.visible = bag.state == _SIM.WARN or bag.state == _SIM.HOP
	look.ring.visible = bag.ring >= 0.0
	if look.ring.visible:
		var edge := _ring_now(bag)
		look.ring.position = Vector3(bag.ring_x, 0.12, bag.ring_z)
		look.ring.scale = Vector3(edge, edge * 0.5, edge)
	if bag.state > _SIM.FULL:
		look.actor.visible = false
		look.tag.visible = false
		return
	look.at = Vector2(lerpf(bag.was_x, bag.x, _part), lerpf(bag.was_z, bag.z, _part))
	look.h = rad_to_deg(rotate_toward(deg_to_rad(look.h), deg_to_rad(bag.h), 4.0 * delta))
	if look.swell_age < 1.0:
		look.swell_age = minf(look.swell_age + delta / 0.4, 1.0)
		var t := look.swell_age - 1.0
		# A little past its size and back.
		look.swell = lerpf(look.swell_from, look.swell_to, 1.0 + 2.9 * t * t * t + 1.9 * t * t)
	if look.warn.visible:
		var size := _SIM.ring_size(bag.stage)
		look.warn.position = Vector3(look.at.x, 0.07, look.at.y)
		look.warn.scale = Vector3(size, 1.0, size)
	if not _in_view(look.at):
		look.actor.position = Vector3(look.at.x, 0.0, look.at.y)
		return
	var wide := 1.0
	var tall := 1.0
	var up := 0.0
	match bag.state:
		_SIM.WALK:
			look.actor.play_step(true, delta * (5.0 - 1.5 * bag.part()) / 4.0)
		_SIM.WARN:
			tall = 1.0 - 0.24 * smoothstep(0.0, 0.4, age)
			wide = 1.0 + 0.12 * smoothstep(0.0, 0.4, age)
			look.actor.play_attack("effort", age * 1.5)
		_SIM.HOP:
			var t := clampf(age / _SIM.HOP_TIME, 0.0, 1.0)
			up = 16.0 * t * (1.0 - t)
			tall = 1.06
			look.actor.play_step(false, delta)
		_SIM.LAND:
			var flat := maxf(1.0 - age / 0.25, 0.0)
			tall = 1.0 - 0.28 * flat
			wide = 1.0 + 0.16 * flat
			look.actor.play_step(false, delta)
		_SIM.GULP:
			var bulge := sin(clampf(age / _SIM.GULP_TIME, 0.0, 1.0) * TAU * 1.5) * (1.0 - age / _SIM.GULP_TIME)
			tall = 1.0 - 0.1 * bulge
			wide = 1.0 + 0.08 * bulge
			look.actor.play_step(false, delta)
		_SIM.FULL:
			var shiver := sin(age * 30.0) * 0.05 * (1.0 + age)
			tall = 1.0 + shiver
			wide = 1.0 - shiver
			look.actor.play_step(false, delta)
	_size_bag(look, look.swell, wide, tall)
	look.actor.position = Vector3(look.at.x, up, look.at.y)
	look.actor.rotation_degrees.y = look.h
	look.tag.position = Vector3(look.at.x, 8.6 + 1.9 * look.swell + up, look.at.y)


func _size_bag(look: BagLook, swell: float, wide: float, tall: float) -> void:
	var side := look.size * (1.0 + 0.55 * swell) * wide
	look.actor.scale = Vector3(side, look.size * (1.0 + 0.25 * swell) * tall, side)


func _swell(index: int) -> void:
	var look := _bags[index]
	look.swell_from = look.swell
	look.swell_to = _sim.bags[index].part()
	look.swell_age = 0.0
	_write_tag(index)


func _write_tag(index: int) -> void:
	var bag := _sim.bags[index]
	var need := mini(bag.need, _need_now) if _need_now > 0 else bag.need
	_bags[index].tag.text = "%d/%d" % [mini(bag.fed, need - 1), need]


func _read_need(run: Dictionary) -> void:
	var game: Variant = run.get("game")
	var need := int((game as Dictionary).get("need", 0)) if game is Dictionary else 0
	if need <= 0 or need == _need_now:
		return
	_need_now = need
	for index: int in _bags.size():
		if _sim.bags[index].hungry():
			_write_tag(index)


func _place_thief(index: int, delta: float) -> void:
	var look := _thieves[index]
	var thief := _sim.thieves[index]
	look.at = Vector2(lerpf(thief.was_x, thief.x, _part), lerpf(thief.was_z, thief.z, _part))
	var size := 1.0
	match thief.state:
		_SIM.AWAY, _SIM.LEFT:
			# He goes back into his corner, or has not come out of it yet.
			size = 1.0 - thief.age / _COME_OUT
		_SIM.SEEK:
			size = minf(thief.age / _COME_OUT, 1.0)
	look.actor.visible = size > 0.02 and _in_view(look.at)
	if not look.actor.visible:
		return
	look.actor.scale = Vector3.ONE * look.size * size
	look.actor.position = Vector3(look.at.x, 0.0, look.at.y)
	if thief.state == _SIM.FLAT:
		look.actor.play_attack("flatten", thief.age)
		return
	look.h = rad_to_deg(rotate_toward(deg_to_rad(look.h), deg_to_rad(thief.h), 9.0 * delta))
	look.actor.rotation_degrees.y = look.h
	look.actor.play_step(true, delta * (1.6 if thief.state == _SIM.FLEE else 1.0))


func _draw_coins(delta: float) -> void:
	for index: int in _SIM.POOL:
		var coin := _sim.coins[index]
		if coin.state == _SIM.NONE:
			_coins.set_instance_transform(index, _nowhere())
			continue
		if coin.state == _SIM.STOLEN:
			for who: int in _sim.thieves.size():
				if _sim.thieves[who].coin == index and _sim.thieves[who].state == _SIM.CARRY:
					_coin_at[index] = _thieves[who].at
			_coins.set_instance_transform(index, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(_coin_at[index].x, 5.4, _coin_at[index].y)))
			continue
		var was := _coin_at[index]
		var at := Vector2(lerpf(coin.was_x, coin.x, _part), lerpf(coin.was_z, coin.z, _part))
		if coin.state == _SIM.HELD:
			if coin.serial == _hold:
				at = was.move_toward(_held_coin_at(), 34.0 * delta)
				_coin_h[index] = _heading
			else:
				var actor := _pal(coin.peer)
				if actor != null:
					at = was.move_toward(_pal_front(actor, _COIN_OUT), 34.0 * delta)
					_coin_h[index] = _pal_way(actor)
		elif coin.state == _SIM.RESTING:
			# It comes to rest with a face to the camera.
			var face := 90.0 if absf(wrapf(_coin_h[index] - 90.0, -180.0, 180.0)) < 90.0 else -90.0
			_coin_h[index] = rad_to_deg(rotate_toward(deg_to_rad(_coin_h[index]), deg_to_rad(face), 5.0 * delta))
		else:
			_coin_h[index] = coin.h
			if coin.state == _SIM.PRINTING and coin.age < 0.1:
				was = at
		_coin_spin[index] = wrapf(_coin_spin[index] - was.distance_to(at) * 0.5, -PI, PI)
		_coin_at[index] = at
		_coins.set_instance_transform(index, _coin_stands(at, _coin_h[index], _coin_spin[index]))


func _pal_front(actor: ToonActor, out: float) -> Vector2:
	var at := _root.to_local(actor.global_position)
	return Vector2(at.x, at.z) + _forward(_pal_way(actor)) * out


## A Toon's body is modeled facing along its own y.
func _pal_way(actor: ToonActor) -> float:
	var front := actor.global_basis.y
	return _way(Vector2(front.x, front.z))


func _draw_balls(delta: float) -> void:
	for index: int in _bags.size():
		var bag := _sim.bags[index]
		var look := _bags[index]
		look.ball.visible = bag.state >= _SIM.BALL and bag.state <= _SIM.SLOTTED
		if not look.ball.visible:
			continue
		var at := Vector2(lerpf(bag.was_x, bag.x, _part), lerpf(bag.was_z, bag.z, _part))
		if bag.state == _SIM.PUSHED:
			if _hold == _GAME.BALL + index:
				at = look.at.move_toward(_spot + _forward(_heading) * _BALL_OUT, 24.0 * delta)
			else:
				var actor := _pal(bag.peer)
				at = look.at.move_toward(_pal_front(actor, _BALL_OUT), 24.0 * delta) if actor != null else look.at
		elif bag.state == _SIM.BALL:
			at = look.at.move_toward(at, 24.0 * delta)
		elif bag.state == _SIM.SLOTTED:
			at = look.at.move_toward(at, 30.0 * delta)
		var step := at - look.walked
		var far := step.length()
		look.still = look.still + delta if far < 0.5 * delta else 0.0
		if far > 0.0005:
			var over := Vector3.UP.cross(Vector3(step.x, 0.0, step.y) / far).normalized()
			look.ball.basis = (Basis(over, far / _GAME.BALL_R) * look.ball.basis).orthonormalized()
		look.walked = at
		look.at = at
		look.ball.position = Vector3(at.x, _GAME.BALL_R, at.y)


func _draw_machines(delta: float) -> void:
	for index: int in 2:
		var age := _print_age[index]
		if age > 3.0:
			continue
		_print_age[index] = age + delta
		_levers[index].rotation.x = 0.9 * sin(clampf(age / 0.7, 0.0, 1.0) * PI)
		_lamps[index].material_override = _lit if age < 1.0 and fposmod(age, 0.25) < 0.125 else null


func _draw_door(delta: float) -> void:
	for index: int in _lock_age.size():
		if _lock_age[index] < 0.0 or _lock_age[index] > _LOCK_TIME:
			continue
		_lock_age[index] += delta
		var t := smoothstep(0.0, 1.0, _lock_age[index] / _LOCK_TIME)
		_locks[index].rotation.z = -PI * 0.5 * t
		_locks[index].position = _lock_home[index] + Vector3(0.0, 0.0, 0.6 * t)
	if _opened_at >= 0.0:
		var t := smoothstep(0.0, 1.0, (_now - _INTRO_TIME - _opened_at) / _DOOR_TIME)
		_door.rotation_degrees.y = -110.0 * t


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


func _draw_pigs(delta: float) -> void:
	for index: int in _pigs.size():
		var pig := _pigs[index]
		pig.tag.visible = not pig.used and not _left and not _finished
		if pig.age < 0.0 or pig.age > 0.6:
			continue
		pig.age += delta
		var t := clampf(pig.age / 0.6, 0.0, 1.0)
		for piece: int in pig.pieces.size():
			pig.pieces[piece].position = pig.rests[piece] * lerpf(0.4, 1.0, t) + Vector3(0.0, 8.0 * t * (1.0 - t), 0.0)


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


## One arrow points the way, and one bobs over a coin until the first one is picked up.
func _draw_arrows() -> void:
	var goal := Vector2.ZERO
	var shown := false
	if not _left and not _finished and not _sad:
		if _sim.opened:
			goal = _EXIT_AT
			shown = true
		elif _hold >= _GAME.BALL:
			var best := INF
			for slot: int in _GAME.SLOTS:
				if _sim.slot_free(slot) and _spot.distance_to(_place.slots[slot]) < best:
					best = _spot.distance_to(_place.slots[slot])
					goal = _place.slots[slot]
					shown = true
	_pointer.visible = shown
	if shown:
		var away := goal - _spot
		_pointer.position = Vector3(_spot.x, 6.5 + _high, _spot.y)
		if away.length_squared() > 0.04:
			away = away.normalized()
			var ahead := Vector3(away.x, 0.0, away.y)
			_pointer.basis = Basis(ahead, Vector3.UP.cross(ahead), Vector3.UP)
	var teach := not _hints.has("roll") and not _left and not _finished
	_coin_arrow.visible = false
	if teach:
		var near := INF
		for coin: _SIM.Coin in _sim.coins:
			var far := _spot.distance_squared_to(Vector2(coin.x, coin.z))
			if coin.state == _SIM.RESTING and far < near:
				near = far
				_coin_arrow.visible = true
				_coin_arrow.position = Vector3(coin.x, 7.0 + sin(_now * 4.0) * 0.8, coin.z)
		# The art points right, so a quarter turn points it down at the coin.
		_coin_arrow.basis = Basis(Vector3.DOWN, Vector3.LEFT, Vector3.BACK)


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
	var hidden := 0
	for index: int in _bags.size():
		var bag := _sim.bags[index]
		_hud.bag_at[index] = _bags[index].at
		_hud.bag_ink[index] = Color(1.0, 0.8, 0.12) if bag.hungry() else (Color(0.3, 0.85, 0.3) if bag.state < _SIM.SLOTTED else Color.TRANSPARENT)
		_hud.set_bag(index, bag.part(), _HUD.EATING if bag.hungry() else (_HUD.ROUND if bag.state < _SIM.SLOTTED else _HUD.DONE))
	for index: int in _sim.thieves.size():
		if _sim.thieves[index].state == _SIM.AWAY or _sim.thieves[index].state == _SIM.LEFT:
			hidden += 1
	_hud.thief_at.resize(_sim.thieves.size() - hidden)
	var used := 0
	for index: int in _sim.thieves.size():
		if _sim.thieves[index].state != _SIM.AWAY and _sim.thieves[index].state != _SIM.LEFT:
			_hud.thief_at[used] = _thieves[index].at
			used += 1
	_hud.move_marks()
	_face(0, _actor(), _spot, not _left)
	for index: int in 3:
		var actor: ToonActor = _pals[index] if index < _pals.size() and is_instance_valid(_pals[index]) else null
		var at := _root.to_local(actor.global_position) if actor != null else Vector3.ZERO
		_face(index + 1, actor, Vector2(at.x, at.z), actor != null and actor.visible and absf(at.x) < 52.0 and absf(at.z) < 52.0)
	if not _hints.has("pig"):
		var loadout := _loadout()
		if loadout != null and loadout.hp * 2 < loadout.max_hp:
			for index: int in _pigs.size():
				if not _pigs[index].used and _spot.distance_to(_place.pigs[index]) < 22.0:
					_hint("pig", "Piggy banks give Laff!\nEach one works once.", 4.0)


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


func _roll_sound() -> void:
	var rolling := _hold != 0 and _speed > 1.0 and not _finished and not _left
	if rolling != _loop.playing and _loop.stream != null:
		_loop.playing = rolling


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


## Heading 0 looks at the vault door.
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
