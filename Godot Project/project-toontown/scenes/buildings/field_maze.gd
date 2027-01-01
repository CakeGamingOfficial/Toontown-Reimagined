extends Node

## DistCogdoMazeGame. CogdoMazeFactory joins nine quadrant rooms. The big cogs
## are Mover & Shakers. Defeating every one opens the exit. Name Droppers and
## Cold Callers drop memos, and the memo count plus the clock make the score.
## Water balloons come from the coolers, and each one heals a Toon once. A cabinet only
## pops a balloon. The stars of the office set how many Cogs there are and how hard they hit.

const _DATA := "res://assets/buildings/field_office/field_maze.json"
const _LEVEL := "res://assets/buildings/field_office/field_maze_level.glb"
const _DIVIDER := "res://assets/buildings/field_office/field_maze_divider.glb"
const _EXIT := "res://assets/buildings/field_office/field_maze_exit.glb"
const _MEMO := "res://assets/buildings/field_office/field_maze_memo.glb"
const _BALLOON := "res://assets/buildings/field_office/field_maze_balloon.glb"
const _MAP_FRAME := "res://assets/buildings/field_office/minimap_frame.png"
const _MAP_ICONS := "res://assets/buildings/field_office/minimap_icons.png"
const _ARROW := "res://assets/buildings/field_office/field_arrow.glb"
const _SHADOW := "res://assets/cog_hq/square_drop_shadow.jpg"
const _BOSS_ART := "res://assets/buildings/field_office/field_boss_gui_0.png"
const _BOSS_ICON := "res://assets/buildings/field_office/field_boss_gui_1.png"
const _MEMO_ART := "res://assets/buildings/field_office/field_memo_card_0.png"
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _BOOM := "res://assets/battle/props/explosion.glb"
const _CARD := preload("res://scenes/buildings/field_card.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _LAYOUTS := preload("res://scenes/buildings/field_maze_layouts.gd")
const _ROOMS := preload("res://scenes/buildings/field_maze_rooms.gd")
const _BUILDINGS := preload("res://scenes/streets/street_buildings.gd")
const _PAINT := preload("res://scenes/battle/gag_paint.gd")
const _CABINET := "res://assets/buildings/field_office/field_maze_cabinet.glb"
## One of the Night Auditor's paper stacks on its own, so his whole office isn't loaded for it.
const _PAPERS := "res://assets/buildings/field_office/maze_papers.res"
const _MUSIC := "res://assets/cog_hq/audio/CHQ_FACT_bg.ogg"
const _RUSH := "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg"
const _PICKUP := "res://assets/audio/sfx/MG_maze_pickup.ogg"
const _THROW := "res://assets/audio/sfx/AA_pie_throw_only.ogg"
const _HIT := "res://assets/audio/sfx/MG_cannon_hit_dirt.ogg"
const _FILL := "res://assets/audio/sfx/tt_s_ara_cmg_waterCoolerFill.ogg"
## The first second is the Toon drinking. The rest is him spitting it out.
const _GULP := "res://assets/audio/battle/AA_squirt_glasswater.ogg"
const _STOMP := "res://assets/audio/sfx/tt_s_ara_cmg_cogStomp.ogg"
const _QUAKE := "res://assets/audio/sfx/tt_s_ara_cmg_groundquake.ogg"
const _LAND := "res://assets/audio/sfx/tt_s_ara_cmg_itemHitsFloor.ogg"
const _DROP_HIT := "res://assets/audio/sfx/tt_s_ara_cmg_toonHit.ogg"
const _SPLAT := "res://assets/audio/sfx/SA_watercooler_spray_only.ogg"
const _WIN := "res://assets/audio/sfx/MG_win.ogg"
const _LOSE := "res://assets/audio/sfx/MG_lose.ogg"
const _SPIN := "res://assets/audio/battle/Cog_Death.ogg"
const _FALL_APART := "res://assets/audio/battle/ENC_cogfall_apart.ogg"
const _ANGRY := "res://assets/audio/sfx/tt_s_ara_cmg_bossCogAngry.ogg"
const _SPLASH := "res://assets/buildings/field_office/field_splash.glb"
const _LAFF_HEADS: Dictionary = {
	"d": preload("res://assets/gui/tutorial/laff/doghead.png"),
	"c": preload("res://assets/gui/tutorial/laff/cathead.png"),
	"h": preload("res://assets/gui/tutorial/laff/horsehead.png"),
	"m": preload("res://assets/gui/tutorial/laff/mousehead.png"),
	"r": preload("res://assets/gui/tutorial/laff/bunnyhead.png"),
	"f": preload("res://assets/gui/tutorial/laff/duckhead.png"),
	"p": preload("res://assets/gui/tutorial/laff/monkeyhead.png"),
	"b": preload("res://assets/gui/tutorial/laff/bearhead.png"),
	"s": preload("res://assets/gui/tutorial/laff/pighead.png"),
	"w": preload("res://assets/gui/tutorial/laff/sheephead.png"),
	"g": preload("res://assets/gui/tutorial/laff/froghead.png"),
}
const _STOMP_WAIT := 0.53
const _BOSS_REACH := 25.0
const _DROP_REACH := 20.0
const _VICTORY_TIME := 217.0 / 24.0

const _CELL := 3.0
const _ROOM := 16
const _GRID := 3
const _FRAME := 1
const _SPAN := 51.0
const _TIMEOUT := 240.0
const _ALERT := 60.0
const _EXIT_TIME := 60.0
const _PERFECT := 90.0
const _MAX_TIME := 210.0
const _RUN := 11.2
const _THROW_TIME := 0.5
const _THROW_REACH := 18.0
const _HURT_WAIT := 2.0
const _BALLOON_WAIT := 1.2
const _HINT_TIME := 6.0
const _TICK := 0.05
## CogdoMazeLocalPlayer. The hit is slip-backward for 2.25 seconds.
const _SLIP_TIME := 2.25
## OrthoDrive stops a toon one unit from a wall.
const _WALL := 1.0
## CogdoMazeDrop. The shadow comes first, then the fall, the shake and the fade.
const _SHADOW_TIME := 2.0
const _FALL_TIME := 1.0
const _SHAKE_TIME := 1.3
const _FADE_TIME := 1.0
## CogdoMazeSuit.doDeathTrack plays lose from frame 80 to 140.
const _LOSE_FROM := 80.0 / 24.0
const _LOSE_FOR := 60.0 / 24.0
## CogdoMazeBossSuit.startWalkAnim loops frames 43 to 81 at one and a half speed.
const _STOMP_FROM := 43.0 / 24.0
const _STOMP_SPAN := 38.0 / 24.0
const _STOMP_RATE := 1.5
const _BALLOONS: Array[Color] = [
	Color(1.0, 0.27, 0.27), Color(1.0, 0.66, 0.15), Color(0.31, 1.0, 0.29),
	Color(0.31, 0.62, 1.0), Color(0.91, 0.32, 1.0),
]
const _DOOR_SLIDE := 3.5
const _INTRO_TIME := 24.0
## A drink at a cooler. The spit clip has the glass at the Toon's mouth from here.
const _DRINK_TIME := 1.1
const _DRINK_FROM := 38.0
const _DRINK_RATE := 1.2
const _GLASS_SIZE := 3.0
const _HEAL_INK := Color(0.0, 0.9, 0.0)
## The cooler gag is modeled on its side. This stands it up with its taps to the front.
const _COOLER_UP := Basis(Vector3(0.5342, 0.8283, 0.169), Vector3(0.7631, -0.5585, 0.3253), Vector3(0.3638, -0.0448, -0.9304))
const _COOLER_SIZE := 1.8
const _COOLER_FOOT := Vector3(-0.12, -0.88, -0.015)
## Flat cabinet tops in each room, for the paper stacks. Nobody can walk there.
const _PAPER_SPOTS: Array[Array] = [
	[Vector3(-1.3, 7.52, 1.3), Vector3(13.7, 6.55, -22.7)],
	[Vector3(-4.5, 7.52, 10.0), Vector3(16.3, 7.52, 8.5)],
	[],
	[Vector3(-10.7, 6.55, -10.7), Vector3(4.8, 7.52, -10.5)],
	[Vector3(-4.7, 7.52, -10.2), Vector3(10.0, 7.52, -10.2)],
	[Vector3(9.2, 7.52, 13.7), Vector3(13.6, 7.52, -22.3)],
	[Vector3(-22.0, 7.52, -16.2), Vector3(4.5, 5.16, -7.7)],
	[Vector3(4.7, 7.52, 10.0), Vector3(9.7, 5.16, 7.8)],
	[Vector3(-13.5, 5.16, -22.7)],
]
## matching_game_gui's arrow, and the throw clip where the balloon leaves.
const _THROW_FROM := 61.0
const _THROW_RATE := 1.5
const _INTRO: PackedStringArray = [
	"Toon Resistance here! This is a %s Field Office!\nThe Movers & Shakers have our Jokes,\nand they've locked the exit!",
	"Grab water balloons at coolers, and throw them at Cogs!\nSmall Cogs drop Jokes, BIG COGS open the exit.\nEach cooler can also heal you once!",
	"The more Jokes you rescue, the bigger your Toon-Up\nat the end. Good luck!",
]

const _UP := 0
const _DOWN := 1
const _LEFT := 2
const _RIGHT := 3
const _HEADING: Array[int] = [0, 180, 90, 270]

var _live := false
var _playing := false
var _finished := false
var _settled := false
var _sad := false
var _run_id := -1
## 1 is the original nine rooms. 2 to 5 come from field_maze_layouts.gd, already worked out here.
var _number := 1
var _plan: Dictionary = {}
var _rooms: RefCounted
## The office's stars, from the server's run, so every player's Cogs walk the same way.
var _stars := 1
## What the exit did to this Toon's Laff: more than 0 for a heal, less for a loss.
var last_heal: int = 0
var _seat := 0
var _party_size := 1
var _acts: Array = []
var _act_at := 0
var _asked: Dictionary = {}
var _left_maze := false
var _catching := false
var _pals: Array[TextureRect] = []
var _district := 0
var _slug := ""
## The server's clock for this maze, smoothed. The first 24 seconds are the intro.
var _now := -1.0
## The step the Cogs have been worked out to, and how far past it this frame is.
var _age := 0.0
var _past := 0.0
var _hurt := 0.0
var _cool := 0.0
var _hint_left := 0.0
var _hints: Dictionary = {}
var _open := false
var _told_exit := false
var _intro_phase := -1
var _intro_from := Vector3.ZERO
var _intro_basis := Basis.IDENTITY
var _slip := 0.0
var _release := -1.0
var _throw_left := -1.0
var _open_left := 0.0
var _opened_at := 0.0
var _alerted := false
var _jump_was := false
var _has_gag := false
var _gag_ink := Color.WHITE
var _memos := 0
var _max_memos := 1
var _team := 1
var _bosses := 0
var _floor_y := 0.0
var _heading := 0.0
var _shake := 0.0
var _cam_reach := 40.0
var _width := 0
var _height := 0
var _origin := 0
var _book: Dictionary = {}
var _cells := PackedByteArray()
var _roll: MazeRoll
var _root: Node3D
var _layer: CanvasLayer
var _card: Node
var _message: Label
var _message_ink := Color(1.0, 1.0, 0.0)
var _map_root: Control
var _map_rect: TextureRect
var _map_image: Image
var _map_tex: ImageTexture
var _seen := PackedByteArray()
var _you: TextureRect
var _enter_icon: TextureRect
var _exit_icon: TextureRect
var _cog_icons: Array[TextureRect] = []
var _cooler_icons: Array[TextureRect] = []
var _memo_icon: TextureRect
var _memo_count: Label
var _boss_frame: TextureRect
var _boss_title: Label
var _boss_door: TextureRect
var _boss_marks: Array[TextureRect] = []
var _boss_crosses: Array[TextureRect] = []
var _boss_state: Array[int] = [0, 0, 0, 0]
var _clock_face: TextureRect
var _clock_num: Label
var _arrows: Array[Node3D] = []
var _quest: Node3D
var _quake: AudioStreamPlayer
var _stomp_left := 0.0
var _splats: Array[Dictionary] = []
var _booms: Array[Dictionary] = []
var _boom_mats: Array[Material] = []
var _toon: Node
var _exit_at := Vector3.ZERO
var _left_door: Node3D
var _right_door: Node3D
var _left_open := Vector3.ZERO
var _right_open := Vector3.ZERO
var _guide: StreetCog
var _guide_h := 0.0
var _gag: Node3D
var _remote_gags: Dictionary = {}
var _suits: Array[Dictionary] = []
## What is left to build before the elevator opens.
var _steps: Array[Callable] = []
var _drops: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _falls: Array[Dictionary] = []
var _coolers: Array[Vector2] = []
var _cooler_spots: Array[Dictionary] = []
## The coolers that have already healed this Toon.
var _drunk: Dictionary[int, bool] = {}
## Toons holding a glass right now, by peer: the glass, its Toon and the time left.
var _sips: Dictionary[int, Dictionary] = {}
var _fill_next := false
var _heal_tags: Array[Label3D] = []


class MazeRoll:
	var _rng := RandomNumberGenerator.new()

	func _init(seed_value: int) -> void:
		_rng.seed = seed_value

	func pick(span: int) -> int:
		if span <= 1:
			return 0
		return _rng.randi_range(0, span - 1)

	func shuffle(items: Array) -> void:
		var index := items.size() - 1
		while index > 0:
			var swap := pick(index + 1)
			var kept: Variant = items[index]
			items[index] = items[swap]
			items[swap] = kept
			index -= 1


func _ready() -> void:
	# Lower priorities run first. The street camera is 0, so this aims after it.
	process_priority = 20


func busy() -> bool:
	return _live


## CogdoMazeFactory. The rooms are up before the elevator doors open on them.
func prepare(run: Dictionary, origin: Vector3, card: Node = null) -> void:
	if _live and _run_id == int(run.get("id", -1)):
		return
	clear()
	_live = true
	_run_id = int(run.get("id", -1))
	_district = int(run.get("district", 0))
	_slug = String(run.get("slug", ""))
	_stars = clampi(int(run.get("office_stars", 1)), 1, _RULES.MAX_STARS)
	_team = _RULES.maze_team(run)
	_roll = MazeRoll.new(maxi(int(run.get("maze_seed", 1)), 1))
	_book = _read_book()
	_root = Node3D.new()
	_root.name = "FieldMaze"
	_root.position = origin
	add_child(_root)
	if _book.is_empty():
		push_warning("The Field Office maze data is missing.")
		return
	_card = card
	_number = _LAYOUTS.of(run)
	if _number == 1:
		_layout_rooms()
		_assemble()
	else:
		_take_plan(_LAYOUTS.plan(_number, maxi(int(run.get("maze_seed", 1)), 1)))
	_floor_y = _root.global_position.y
	# All of it in one frame froze the elevator ride, so _process does a little each frame.
	_steps = [_place_level]
	if _number == 1:
		for picked: Dictionary in _layout:
			_steps.append(_place_room.bind(picked))
		_steps.append(_place_dividers)
	else:
		_rooms = _ROOMS.new()
		_steps.append_array(_rooms.call("steps", _root, _plan))
		_steps.append(_fill_coolers)
	_steps.append(_place_exit)
	_steps.append(_spawn_suits)


## Every model the maze is made of, for whoever wants to read them ahead of time.
static func files(layout: int = 1) -> PackedStringArray:
	var found := PackedStringArray([_LEVEL, _EXIT, "res://assets/battle/gags/watercooler.glb", "res://assets/battle/gags/glass.glb"])
	if layout == 1:
		found.append(_DIVIDER)
		found.append(_PAPERS)
		for index: int in 9:
			found.append(_quad_path(index))
	else:
		found.append_array(_LAYOUTS.files(layout))
	for code: String in ["ms", "nd", "cc"]:
		found.append("res://assets/cogs/suits/%s.glb" % code)
	found.append_array(PackedStringArray([_MAP_FRAME, _MAP_ICONS, _BOSS_ART, _BOSS_ICON, _MEMO_ART, _ARROW, _SHADOW, _CABINET, _BALLOON, _MEMO, _SPLASH, _BOOM]))
	found.append_array(_CARD.files())
	return found


## Builds for this long, or all that is left when there is no time to wait.
func _build_some(budget_usec: int) -> void:
	var from := Time.get_ticks_usec()
	while not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		step.call()
		if budget_usec > 0 and Time.get_ticks_usec() - from > budget_usec:
			return


## Where the elevator's doors stand, as the rooms' own elevator marker would.
static func elevator_frame() -> Transform3D:
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0.0, 0.0, 74.497))


func play(run: Dictionary, delta: float, toon: Node) -> void:
	if toon == null:
		return
	if not _live:
		return
	_toon = toon
	_build_some(0)
	var body := _body()
	if body == null or _root == null or _cells.is_empty():
		return
	if not _playing:
		_start(run)
	_tick_clock(delta)
	var over := String(run.get("state", "")) == "mazeend"
	if _now < _INTRO_TIME and not over:
		_play_intro()
		return
	if _guide != null:
		_begin_game()
	_hurt = maxf(_hurt - delta, 0.0)
	_slip = maxf(_slip - delta, 0.0)
	_cool = maxf(_cool - delta, 0.0)
	_catch_up(_now - _INTRO_TIME)
	_draw_suits(delta)
	_tick_arrows()
	_tick_splats(delta)
	_tick_booms(delta)
	_rumble_bosses(body, delta)
	_tick_quake()
	_spin_memos(delta)
	_tick_sips(delta)
	_shots_fly(delta)
	_cabinets(delta, body)
	if over and not _sad:
		_end_game(run)
	elif not _left_maze and not _sad:
		_walk(body, delta)
		_release_throw(body, delta)
		_touch_suits(body)
		_gather(body)
		_drink_near(body)
		_coolers_near(body)
		var jumping := Keybinds.held("jump")
		if jumping and not _jump_was:
			_throw()
		_jump_was = jumping
		_reach_exit(body)
	elif not _sad:
		_toon.call("walk_held", 0.0, delta)
	_hold_balloon()
	_follow_remote_gags()
	_slide_doors()
	_paint_map(body)
	if not _open and _age >= _TIMEOUT - _ALERT and not _alerted:
		_alerted = true
		_tune(_RUSH, 0.9)
		_say("Hurry up! 60 seconds to go!", 3.0)
	if _open:
		_open_left = maxf(_EXIT_TIME - (_age + _past - _opened_at), 0.0)
	_draw_hud(delta)


func _start(run: Dictionary) -> void:
	_playing = true
	last_heal = 0
	var index := 0
	var mine := ToonNet.peer_id()
	var toons: Array = run.get("toons", [])
	_party_size = maxi(toons.size(), 1)
	for item in toons:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == mine:
			_seat = index
		index += 1
	_toon.call("hold_for_battle", true)
	_toon.call("show_street_buttons", false)
	if _layer == null:
		_build_hud()
	_build_arrows()
	_tune(_MUSIC, 0.8)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_intro_from = camera.global_position
		_intro_basis = camera.global_basis.orthonormalized()


## The server publishes the clock twenty times a second. Following it a hair
## behind keeps the Cogs smooth, and no act is ever applied late.
func _tick_clock(delta: float) -> void:
	var snap := ToonNet.latest(_cogdo_channel())
	var told := float(snap.get("age", 0.0))
	if _now < 0.0 or absf(told - _now) > 2.0:
		_now = told
		return
	var gap := told - _now
	_now = clampf(_now + delta * (1.0 + clampf((gap - 0.08) * 2.0, -0.5, 2.0)), _now, maxf(told, _now))


## endIntro. The toons stand in a row at the south end and the Cogs come out.
func _begin_game() -> void:
	_guide.queue_free()
	_guide = null
	if _card != null:
		_card.call("quiet")
	_set_doors(1.0)
	for suit in _suits:
		var actor: Node3D = suit["actor"]
		if actor != null:
			actor.visible = true
	# CogdoMazeGame.placePlayer.
	var tx := int(float(_width) / 2.0) - int(float(_party_size) / 2.0) + _seat
	var ty := 2
	while ty < _height and not _open_tile(tx, ty):
		ty += 1
	var local := _corner(tx, ty)
	_heading = 0.0
	_toon.call("visit_friend", _root.to_global(Vector3(local.x, 0.0, local.z)), _heading)
	_hint("find", "Find a Water Cooler", 0.0)


func _reach_exit(body: Node3D) -> void:
	var near := body.global_position.distance_to(_exit_at) < 4.0
	if not near:
		return
	if not _open:
		if not _told_exit:
			_told_exit = true
			_say("The exit will open when\nyou've busted all four BIG COGS!", 3.0)
		return
	_left_maze = true
	_pop_balloon()
	_report("door", 0, 0.0, 0.0, 0.0)
	_sfx(_WIN)
	_tune("", 0.0)
	_say("Waiting for other Toons..." if _party_size > 1 else "", 0.0)


## CogdoMazeGameFinish. Five seconds on whoever is left, then the elevator.
func _end_game(run: Dictionary) -> void:
	if _finished:
		_toon.call("walk_held", 0.0, 0.0)
		return
	_finished = true
	_end_sip(ToonNet.peer_id())
	_pop_balloon()
	var actor := _actor()
	if actor != null:
		actor.clear_gesture()
	if (run.get("maze_doors", []) as Array).has(ToonNet.peer_id()):
		_left_maze = true
		_say("", 0.0)
		return
	_memos = 0
	_sfx(_LOSE)
	_say("Oh no, time ran out! You lost your jokes.", 5.0)
	if actor != null:
		actor.play_gesture("sad-neutral", 1.0, true)


## DistributedCogdoInteriorAI._gameDone. A toon in the exit gets laff for the
## score. A toon who missed it loses some, but never the last point.
func settle(run: Dictionary) -> void:
	if not _live or not _playing or _settled:
		return
	_settled = true
	var loadout := _toon.call("battle_loadout") as ToonLoadout if _toon != null else null
	if loadout != null and loadout.hp > 0:
		var had := loadout.hp
		if (run.get("maze_doors", []) as Array).has(ToonNet.peer_id()):
			var memos := (run.get("maze_memos", []) as Array).size()
			_toon.call("heal", int(round(_score(memos, float(run.get("maze_time", _TIMEOUT))) * float(_RULES.big_heal(_stars)))))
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


## The top floor's battle reads laff from the visit, not from this toon.
func _report_laff(loadout: ToonLoadout) -> void:
	_report("laff", loadout.hp, float(loadout.max_hp), 0.0, 0.0)


func _process(delta: float) -> void:
	if not _steps.is_empty():
		_build_some(4000)
	if not _live or not _playing or _root == null:
		return
	var body := _body()
	var camera := get_viewport().get_camera_3d()
	if body == null or camera == null:
		return
	if _now < _INTRO_TIME and _guide != null:
		_aim_intro(camera)
		# After the camera, because the arrows turn to face it.
		_tick_arrows()
		return
	# CogdoMazeCameraManager. It keeps one angle, 60 degrees down, and slides
	# along with the toon until the rooms run out.
	var local := _root.to_local(body.global_position)
	var low := _corner_panda(3, 5)
	var high := _corner_panda(_width - 3, _height - 3)
	var at := Vector2(clampf(local.x, low.x, high.x), clampf(-local.z, low.y, high.y))
	var anchor := _root.to_global(Vector3(at.x, 0.0, -at.y))
	var wanted := 40.0 + float(_pals_near(body)) / 3.0 * 21.0
	_cam_reach = move_toward(_cam_reach, wanted, 24.0 * delta)
	_shake = maxf(_shake - 2.2 * delta, 0.0)
	var rumble := sin(_now * 48.0) * minf(_shake, 5.0) * 0.08
	var tilt := deg_to_rad(60.0)
	var back := Vector3(0.0, sin(tilt), cos(tilt))
	camera.global_position = anchor + back * _cam_reach + Vector3(rumble, rumble * 0.35, 0.0)
	_frame_view(camera)
	camera.look_at(camera.global_position - back, Vector3.UP)


func _pals_near(body: Node3D) -> int:
	var found := 0
	for rider in _party():
		if not (rider is Dictionary):
			continue
		var peer := int((rider as Dictionary).get("id", 0))
		if peer == ToonNet.peer_id():
			continue
		var actor: ToonActor = _toon.call("remote_actor", peer)
		if actor != null and actor.global_position.distance_to(body.global_position) <= 6.0 * _CELL:
			found += 1
	return found


## CogdoMazeGameIntro. One Mover & Shaker stands by the exit for the whole movie.
func _build_guide() -> void:
	for suit in _suits:
		var actor: Node3D = suit["actor"]
		if actor != null:
			actor.visible = false
	_guide = _make_suit("ms", 2.5)
	# setPos(exit, -5, -5, 0), then lookAt(exit).
	_guide.position = _root.to_local(_exit_at) + Vector3(-5.0, 0.1, 5.0)
	_guide_h = -45.0
	_face_suit(_guide, _guide_h)


func _play_intro() -> void:
	var third := _INTRO_TIME / 3.0
	var phase := clampi(int(_now / third), 0, _INTRO.size() - 1)
	if phase != _intro_phase:
		_intro_phase = phase
		if phase == 0:
			_card.call("say", _INTRO[phase] % _RULES.star_words(_stars), "", false, _stars)
		else:
			_card.call("say", _INTRO[phase])
	# The exit shuts once the camera has reached it.
	_set_doors(clampf((_now - 4.0) / 1.0, 0.0, 1.0))
	if _guide == null:
		return
	if _now < 2.0:
		_guide.play_step(false, get_process_delta_time())
	elif _now < third * 2.0:
		_guide.play_attack("effort", _now - 2.0)
	else:
		var turn := smoothstep(0.0, 1.0, _now - third * 2.0)
		_face_suit(_guide, _guide_h + 180.0 * turn)
		_guide.play_attack("victory", fposmod(_now - third * 2.0, _VICTORY_TIME))


## A heading and a pitch in the original's own degrees.
func _panda_dir(h: float, p: float) -> Vector3:
	var turn := deg_to_rad(h)
	var rise := deg_to_rad(p)
	return Vector3(-sin(turn) * cos(rise), sin(rise), -cos(turn) * cos(rise))


## The lens was 52 degrees across a 4 by 3 screen. Keeping that height on a wide
## screen shows more at the sides, instead of cutting off the toon's own row.
func _frame_view(camera: Camera3D) -> void:
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = 40.2


func _aim_intro(camera: Camera3D) -> void:
	_frame_view(camera)
	var third := _INTRO_TIME / 3.0
	if _now < third:
		var spot := _exit_at + Vector3(10.0, 20.0, 25.0)
		camera.global_position = _intro_from.lerp(spot, smoothstep(0.0, 1.0, _now / 4.0))
		var look := Basis.looking_at(_panda_dir(30.0, -30.0), Vector3.UP)
		camera.global_basis = _intro_basis.slerp(look, smoothstep(0.0, 1.0, (_now - 2.0) / 2.0))
		return
	var focus := _exit_at
	if _now < third * 2.0 and not _cooler_spots.is_empty():
		var cooler: Dictionary = _shown_cooler()
		var since := _now - third
		var base := _root.to_global(cooler["at"] as Vector3)
		camera.global_position = base + _panda_dir(float(cooler["h"]) + 150.0 + since, 60.0 + since) * (25.0 + 0.8 * since)
		focus = base + Vector3(0.0, 3.0, 0.0)
	elif _guide != null:
		var base := _guide.global_position
		camera.global_position = base + Vector3(0.0, 7.0, 0.0) + _panda_dir(_guide_h + 180.0, 15.0) * 20.0
		focus = base + Vector3(0.0, 10.0, 0.0)
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func _set_doors(closed: float) -> void:
	var blend := clampf(closed, 0.0, 1.0)
	if _left_door != null:
		_left_door.position = _left_open.lerp(Vector3(_DOOR_SLIDE, 0.0, 0.0), blend)
	if _right_door != null:
		_right_door.position = _right_open.lerp(Vector3(-_DOOR_SLIDE, 0.0, 0.0), blend)


func clear() -> void:
	for peer: int in _sips.keys():
		_end_sip(peer)
	_drunk.clear()
	_fill_next = false
	_heal_tags.clear()
	if _playing and _toon != null and is_instance_valid(_toon):
		_toon.call("show_street_buttons", true)
		var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
		if camera != null:
			camera.keep_aspect = Camera3D.KEEP_WIDTH
			camera.fov = 52.0
	_live = false
	_playing = false
	_finished = false
	_settled = false
	_sad = false
	_seat = 0
	_now = -1.0
	_age = 0.0
	_past = 0.0
	_hurt = 0.0
	_cool = 0.0
	_slip = 0.0
	_release = -1.0
	_throw_left = -1.0
	_shake = 0.0
	_cam_reach = 40.0
	_hint_left = 0.0
	_hints = {}
	_open = false
	_told_exit = false
	_open_left = 0.0
	_opened_at = 0.0
	_alerted = false
	_has_gag = false
	_memos = 0
	_intro_phase = -1
	_left_maze = false
	_catching = false
	_act_at = 0
	_acts = []
	_asked = {}
	_boss_state = [0, 0, 0, 0]
	_pals.clear()
	_steps.clear()
	_suits.clear()
	_drops.clear()
	_shots.clear()
	_falls.clear()
	_coolers.clear()
	_cooler_spots.clear()
	_cells = PackedByteArray()
	_gag = null
	_remote_gags.clear()
	_guide = null
	_number = 1
	_plan = {}
	_rooms = null
	_left_door = null
	_right_door = null
	_layer = null
	if _card != null:
		_card.call("quiet")
	_card = null
	_message = null
	_map_image = null
	_map_tex = null
	_map_root = null
	_map_rect = null
	_boss_marks.clear()
	_boss_crosses.clear()
	_clock_face = null
	_clock_num = null
	_arrows.clear()
	_quest = null
	_you = null
	_splats.clear()
	_booms.clear()
	_stomp_left = 0.0
	if _quake != null:
		_quake.stop()
		_quake = null
	_enter_icon = null
	_exit_icon = null
	_cog_icons.clear()
	_cooler_icons.clear()
	_seen = PackedByteArray()
	_root = null
	for child in get_children():
		child.queue_free()


## DistCogdoMazeGameAI.enterFinish.
func _score(memos: int, taken: float) -> float:
	var adjusted := clampf(taken - _PERFECT, 0.0, _MAX_TIME)
	var time_score := 1.0 - adjusted / _MAX_TIME
	var pickup := 0.0
	if _max_memos > 0:
		pickup = float(memos) / float(_max_memos)
	return clampf(pickup * 0.7 + time_score * 0.5, 0.0, 1.0)


func _read_book() -> Dictionary:
	if not FileAccess.file_exists(_DATA):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_DATA))
	if parsed is Dictionary:
		return parsed
	return {}


func _assemble() -> void:
	_width = (_GRID + 1) * _FRAME + _GRID * _ROOM
	_height = _width
	_origin = int(_width / 2)
	var rows: Array = []
	var wall: Array = []
	for _x in _width:
		wall.append(1)
	rows.append(wall.duplicate())
	for band in _GRID:
		for local_y in _ROOM:
			var row: Array = [1]
			for local_x in _GRID:
				var flat := band * _GRID + local_x
				var picked: Dictionary = _layout[flat]
				var line := _quad_row(int(picked["quad"]), int(picked["angle"]), local_y)
				for cell in line:
					var value := int(cell)
					if flat == 1 and local_y < 6 and value == 0:
						value = 2
					row.append(value)
				row.append(1)
			rows.append(row)
		rows.append(wall.duplicate())
	var barriers: Array = _book.get("barriers", [])
	for group in barriers:
		if not (group is Array):
			continue
		for pair in group:
			if not (pair is Array) or (pair as Array).size() < 2:
				continue
			var spot: Array = pair
			var sx := int(spot[0])
			var sy := int(spot[1])
			if sy >= 0 and sy < rows.size():
				var row: Array = rows[sy]
				if sx >= 0 and sx < row.size():
					row[sx] = 0
	for x in _width:
		var across: Array = rows[_origin]
		if int(across[x]) == 0:
			across[x] = 2
	for y in rows.size():
		var down: Array = rows[y]
		if int(down[_origin]) == 0:
			down[_origin] = 2
	_cells.resize(_width * _height)
	for y in _height:
		var row: Array = rows[y]
		for x in _width:
			_cells[y * _width + x] = int(row[x])


## Layouts 2 to 5: the grid and the coolers are data, so nothing here waits for a model.
func _take_plan(plan: Dictionary) -> void:
	_plan = plan
	_layout = []
	_width = _LAYOUTS.SPAN
	_height = _width
	_origin = int(_width / 2)
	_cells = plan["cells"]
	for cooler: Dictionary in plan["coolers"]:
		var at: Vector3 = cooler["at"]
		var heading := float(cooler["h"])
		var spout := _turn(Vector2(0.0, -1.5), heading)
		_coolers.append(Vector2(at.x + spout.x, at.z - spout.y))
		_cooler_spots.append({"at": at, "h": heading})


## The bottle on every stand, as _new_cooler does for the original rooms.
func _fill_coolers() -> void:
	for cooler: Dictionary in _cooler_spots:
		var top := _PAINT.make("watercooler")
		if top == null:
			return
		var turn := Basis(Vector3.UP, deg_to_rad(float(cooler["h"])))
		_root.add_child(top)
		top.transform = Transform3D(turn * _COOLER_UP.scaled(Vector3.ONE * _COOLER_SIZE), (cooler["at"] as Vector3) + Vector3(0.0, 3.44, 0.0) - turn * _COOLER_FOOT * _COOLER_SIZE)


var _layout: Array = []


func _layout_rooms() -> void:
	var keys: Array = [0, 1, 2, 3, 4, 5, 6, 7, 8]
	var angles: Array = [0, 90, 180, 270]
	_roll.shuffle(keys)
	_layout = []
	var cursor := 0
	for y in _GRID:
		for x in _GRID:
			_layout.append({
				"quad": int(keys[cursor]),
				"angle": int(angles[_roll.pick(4)]),
				"x": x,
				"y": y,
			})
			cursor += 1


func _quad_row(quad: int, angle: int, row: int) -> Array:
	var tables: Array = _book.get("tables", [])
	if quad < 0 or quad >= tables.size():
		return []
	var book: Array = tables[quad]
	var index := int(angle / 90)
	if index < 0 or index >= book.size():
		return []
	var angled: Array = book[index]
	if row < 0 or row >= angled.size():
		return []
	var line: Variant = angled[row]
	if line is Array:
		return line
	return []


func _cell(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= _width or y >= _height:
		return 1
	return _cells[y * _width + x]


# CogdoMazeBossSuit.pickRandomValidSpot: any walkable tile in the
# 10x10 box around the boss, not the boss's own tile.
func _drop_spot(tx: int, ty: int) -> Vector2i:
	var spots: Array[Vector2i] = []
	for x in range(tx - 5, tx + 5):
		for y in range(ty - 5, ty + 5):
			if _walkable(x, y, []):
				spots.append(Vector2i(x, y))
	if spots.is_empty():
		return Vector2i(tx, ty)
	return spots[_roll.pick(spots.size())]


func _walkable(tx: int, ty: int, taken: Array) -> bool:
	if tx <= 0 or ty <= 0 or tx >= _width or ty >= _height:
		return false
	if _cell(tx, ty) != 0 or _cell(tx - 1, ty) != 0:
		return false
	if _cell(tx, ty - 1) != 0 or _cell(tx - 1, ty - 1) != 0:
		return false
	var spot := Vector2i(tx, ty)
	for item in taken:
		if item == spot:
			return false
	return true


func _open_tile(tx: int, ty: int) -> bool:
	return _cell(tx, ty) != 1


func _entrance_tile() -> Vector2i:
	var tx := int(float(_width) / 2.0)
	var ty := 2
	while ty < _height and not _open_tile(tx, ty):
		ty += 1
	return Vector2i(tx, ty)


func _place_level() -> void:
	var packed := load(_LEVEL) as PackedScene
	if packed == null:
		return
	var level := packed.instantiate()
	_root.add_child(level)
	_hide_cones(level)


func _place_room(picked: Dictionary) -> void:
	var quad := int(picked["quad"])
	var angle := int(picked["angle"])
	var ax := float(int(picked["x"]) - 1) * _SPAN
	var ay := float(int(picked["y"]) - 1) * _SPAN
	var the_wrap := Node3D.new()
	the_wrap.position = Vector3(ax, 0.0, -ay)
	the_wrap.rotation_degrees = Vector3(0.0, float(angle), 0.0)
	var packed := load(_quad_path(quad)) as PackedScene
	if packed != null:
		var room := packed.instantiate()
		the_wrap.add_child(room)
		_hide_cones(room)
		_new_cooler(room, quad)
		_add_papers(room, quad)
	_root.add_child(the_wrap)
	_keep_coolers(quad, angle, ax, ay)


## The water cooler gag takes the place of the old bottle on the stand.
func _new_cooler(room: Node3D, quad: int) -> void:
	var stand: Node3D = null
	for prefix: String in ["mazeGame", "flying"]:
		stand = room.find_child(prefix + "_waterCooler", true, false) as Node3D
		if stand != null:
			break
	if stand == null:
		return
	var top := _PAINT.make("watercooler")
	if top == null:
		return
	var foot := Vector3.ZERO
	for child in stand.get_children():
		var part := child as MeshInstance3D
		if part == null:
			continue
		var called := String(part.name)
		if called.ends_with("_cooler") or called.ends_with("_coolerShadow"):
			part.visible = false
		elif called.ends_with("_base"):
			var place := part.transform
			var above := part.get_parent()
			while above != room:
				place = (above as Node3D).transform * place
				above = above.get_parent()
			var box := place * part.get_aabb()
			foot = box.get_center() + Vector3(0.0, box.size.y * 0.5, 0.0)
	var coolers: Array = ((_book["quadrants"] as Array)[quad] as Dictionary).get("coolers", [])
	var heading := float((coolers[0] as Dictionary).get("h", 0.0)) if not coolers.is_empty() else 0.0
	var turn := Basis(Vector3.UP, deg_to_rad(heading)) * _COOLER_UP.scaled(Vector3.ONE * _COOLER_SIZE)
	room.add_child(top)
	top.transform = Transform3D(turn, foot - Basis(Vector3.UP, deg_to_rad(heading)) * _COOLER_FOOT * _COOLER_SIZE)


## A tall paper stack is 0.35 across for every 1 up, with its middle at 0.
func _add_papers(room: Node3D, quad: int) -> void:
	var mesh := load(_PAPERS) as Mesh
	if mesh == null:
		return
	# They were painted for a bright office. This one is dark.
	var skin := mesh.surface_get_material(0).duplicate() as BaseMaterial3D
	skin.albedo_color = Color(0.6, 0.6, 0.64)
	var spots: Array = _PAPER_SPOTS[quad]
	for index in spots.size():
		var tall := 4.2 - 0.7 * float(index)
		var stack := MeshInstance3D.new()
		stack.mesh = mesh
		stack.material_override = skin
		stack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(stack)
		# It is modeled lying along Z.
		stack.transform = Transform3D(Basis(Vector3.UP, float(quad) + float(index) * 2.0) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * tall), (spots[index] as Vector3) + Vector3(0.0, tall * 0.5, 0.0))


static func _quad_path(index: int) -> String:
	return "res://assets/buildings/field_office/field_maze_quadrant%d.glb" % (index + 1)


func _keep_coolers(quad: int, angle: float, ax: float, ay: float) -> void:
	var rooms: Array = _book.get("quadrants", [])
	if quad < 0 or quad >= rooms.size() or not (rooms[quad] is Dictionary):
		return
	var room: Dictionary = rooms[quad]
	var coolers: Array = room.get("coolers", [])
	for item in coolers:
		if not (item is Dictionary):
			continue
		var cooler: Dictionary = item
		var pos: Array = cooler.get("pos", [])
		if pos.size() < 2:
			continue
		var turned := _turn(Vector2(float(pos[0]), float(pos[1])) + _turn(Vector2(0.0, -1.5), float(cooler.get("h", 0.0))), angle)
		var world := Vector2(ax, ay) + turned
		_coolers.append(Vector2(world.x, -world.y))
		var stand := Vector2(ax, ay) + _turn(Vector2(float(pos[0]), float(pos[1])), angle)
		_cooler_spots.append({"at": Vector3(stand.x, 0.0, -stand.y), "h": float(cooler.get("h", 0.0)) + angle})


func _place_dividers() -> void:
	var packed := load(_DIVIDER) as PackedScene
	if packed == null:
		return
	# The north frame, skipping the middle gap, then the west and east frames.
	for x in _GRID:
		if x == 1:
			continue
		var ax := float(x - 1) * _SPAN
		var ay := float(3 - 1) * _SPAN - _ROOM * _CELL * 0.5 - (_CELL - 0.5)
		_add_divider(packed, ax, ay, 0.0)
	var offset := _CELL - 0.5
	var edges: Array[int] = [0, 3]
	for x in edges:
		for y in _GRID:
			var ax := float(x - 1) * _SPAN - _ROOM * _CELL * 0.5 - _CELL + offset
			var ay := float(y - 1) * _SPAN
			_add_divider(packed, ax, ay, 90.0)
		offset -= 2.0


func _add_divider(packed: PackedScene, px: float, py: float, heading: float) -> void:
	var the_wrap := Node3D.new()
	the_wrap.position = Vector3(px, 0.0, -py)
	the_wrap.rotation_degrees = Vector3(0.0, heading, 0.0)
	_root.add_child(the_wrap)
	var whole := packed.instantiate()
	# CogdoMazeFactory instances the first divider node, not the whole grouping.
	var piece := _exact(whole, "divider")
	if piece != null:
		var copy := piece.duplicate()
		copy.owner = null
		the_wrap.add_child(copy)
		whole.queue_free()
	else:
		the_wrap.add_child(whole)


func _place_exit() -> void:
	var spot: Array = _book.get("exit", [])
	var px := 0.0
	var py := 74.5
	var heading := 0.0
	if spot.size() >= 2:
		px = float(spot[0])
		py = float(spot[1])
	if spot.size() >= 4:
		heading = float(spot[3])
	var the_wrap := Node3D.new()
	the_wrap.position = Vector3(px, 0.0, -py)
	the_wrap.rotation_degrees = Vector3(0.0, heading, 0.0)
	var packed := load(_EXIT) as PackedScene
	if packed != null:
		var door := packed.instantiate()
		the_wrap.add_child(door)
		_left_door = _named(door, "left_door")
		_right_door = _named(door, "right_door")
		if _left_door != null:
			_left_open = _left_door.position
			_left_door.position = Vector3(_DOOR_SLIDE, 0.0, 0.0)
		if _right_door != null:
			_right_open = _right_door.position
			_right_door.position = Vector3(-_DOOR_SLIDE, 0.0, 0.0)
		var frame := _named(door, "exitdoor")
		if frame != null:
			_BUILDINGS.seal_sides(door as Node3D, frame)
	_root.add_child(the_wrap)
	_exit_at = the_wrap.global_position


func _slide_doors() -> void:
	if _open:
		# CogdoGameExit moves its doors in one second.
		_set_doors(1.0 - clampf(_age + _past - _opened_at, 0.0, 1.0))


func _spawn_suits() -> void:
	# The same number for every star rating. More Cogs in the way made the harder ones take
	# longer, and the stars should only make a room tougher.
	var counts := _RULES.maze_cogs(_team)
	_bosses = counts[0]
	_max_memos = counts[1] * 3 + counts[2] * 2
	var taken: Array = []
	var spots: Array = []
	for count in counts:
		spots.append(_spot_list(count, taken))
	var kinds: Array[Dictionary] = [
		{"code": "ms", "hp": _RULES.maze_big_hits(_team), "memos": 0, "damage": 3, "scale": 2.5, "period": 192.0, "boss": true},
		{"code": "nd", "hp": 1, "memos": 3, "damage": 1, "scale": 1.3, "period": 64.0, "boss": false},
		{"code": "cc", "hp": 1, "memos": 2, "damage": 2, "scale": 1.33, "period": 160.0, "boss": false},
	]
	var serial := 0
	for kind_index in kinds.size():
		var kind: Dictionary = kinds[kind_index]
		var group: Array = spots[kind_index]
		for spot in group:
			var tile: Vector2i = spot
			tile = _nudge(tile)
			var dur := float(kind["period"]) / 256.0
			var suit := {
				"id": serial,
				"hp": int(kind["hp"]),
				"memos": int(kind["memos"]),
				"damage": int(kind["damage"]),
				"scale": float(kind["scale"]),
				"dur": dur,
				"boss": kind["boss"] == true,
				"slot": serial if kind["boss"] == true else -1,
				"dying": -1.0,
				"was_h": 180.0,
				"walked": 0.0,
				"tx": tile.x,
				"ty": tile.y,
				"nx": tile.x,
				"ny": tile.y,
				"dir": _DOWN,
				"age": dur,
				"thinks": 0,
				"actor": null,
				"from": _corner(tile.x, tile.y),
				"to": _corner(tile.x, tile.y),
			}
			_suits.append(suit)
			_steps.append(_dress_suit.bind(suit, String(kind["code"])))
			serial += 1
	_steps.append(_build_guide)
	_steps.append(_set_doors.bind(0.0))
	# The screen's own pieces too, so nothing is left to make as the doors open.
	if _card != null:
		_steps.append(_card.call.bind("finish"))
	_steps.append(_build_hud)


func _dress_suit(suit: Dictionary, code: String) -> void:
	var actor := _make_suit(code, float(suit["scale"]))
	actor.position = _corner(int(suit["tx"]), int(suit["ty"]))
	_face_suit(actor, float(_HEADING[_DOWN]))
	suit["actor"] = actor


func _spot_list(length: int, taken: Array) -> Array:
	var half := int(_width / 2)
	var quads: Array = [
		Rect2i(0, 0, half, half),
		Rect2i(half, 0, _width - half, half),
		Rect2i(0, half, half, _height - half),
		Rect2i(half, half, _width - half, _height - half),
	]
	_roll.shuffle(quads)
	var found: Array = []
	var remaining := length
	for quad in quads:
		var box: Rect2i = quad
		var share := int(length / 4)
		for _n in share:
			found.append(_spot_in(box, taken))
		remaining -= share
	for _n in remaining:
		var box: Rect2i = quads[_roll.pick(quads.size())]
		found.append(_spot_in(box, taken))
	return found


func _spot_in(box: Rect2i, taken: Array) -> Vector2i:
	var wide := maxi(box.size.x, 1)
	var tall := maxi(box.size.y, 1)
	for _try in 80:
		var tx := box.position.x + _roll.pick(wide)
		var ty := box.position.y + _roll.pick(tall)
		if _walkable(tx, ty, taken):
			var spot := Vector2i(tx, ty)
			taken.append(spot)
			return spot
	return Vector2i(maxi(box.position.x, 1), maxi(box.position.y, 1))


func _nudge(tile: Vector2i) -> Vector2i:
	var tx := tile.x
	var ty := tile.y
	var step := 0
	var limit := 0
	var toggle := 0
	var direction := 0
	var guard := 0
	while not _walkable(tx, ty, []) and guard < 400:
		if direction == 0:
			tx -= 1
		elif direction == 1:
			ty -= 1
		elif direction == 2:
			tx += 1
		else:
			ty += 1
		step += 1
		if step > limit:
			step = 0
			direction = (direction + 1) % 4
			toggle += 1
			if toggle % 2 == 0:
				limit += 1
		guard += 1
	return Vector2i(tx, ty)


func _make_suit(code: String, suit_scale: float) -> StreetCog:
	var cog := StreetCog.new()
	_root.add_child(cog)
	cog.present(_cog_row(code), {})
	cog.set_process(false)
	cog.scale = Vector3.ONE * suit_scale
	return cog


func _cog_row(code: String) -> Dictionary:
	for item in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return (item as Dictionary).duplicate()
	return {"code": code, "name": code, "dept": "s", "body": "c", "height": 4.0, "level": 1}


## One the camera can look at from inside the walls.
func _shown_cooler() -> Dictionary:
	for item in _cooler_spots:
		var spot := (item["at"] as Vector3) + _panda_dir(float(item["h"]) + 150.0, 60.0) * 28.0
		if absf(spot.x) < 68.0 and absf(spot.z) < 68.0:
			return item
	return _cooler_spots[0]


## MazeSuit.thinkSuits on a fixed step, so every client works out the same walk.
func _step_suits(delta: float) -> void:
	for index in _suits.size():
		var suit: Dictionary = _suits[index]
		if float(suit["dying"]) >= 0.0:
			continue
		suit["age"] = float(suit["age"]) + delta
		while float(suit["age"]) >= float(suit["dur"]) - 0.0001:
			_think_suit(index)


## The walk between two steps, drawn at whatever rate the game runs.
func _draw_suits(delta: float) -> void:
	for suit in _suits:
		var actor := suit["actor"] as StreetCog
		if actor == null:
			continue
		if float(suit["dying"]) >= 0.0:
			_draw_death(suit, actor, delta)
			continue
		var dur := maxf(float(suit["dur"]), 0.01)
		var age := float(suit["age"]) + _past
		actor.position = (suit["from"] as Vector3).lerp(suit["to"] as Vector3, clampf(age / dur, 0.0, 1.0))
		var turn := clampf(age / (0.6 * dur), 0.0, 1.0)
		var heading := rad_to_deg(lerp_angle(deg_to_rad(float(suit["was_h"])), deg_to_rad(float(_HEADING[int(suit["dir"])])), turn))
		_face_suit(actor, heading)
		if suit["boss"] == true:
			suit["walked"] = float(suit["walked"]) + delta
			actor.play_attack("stomp", _STOMP_FROM + fposmod(float(suit["walked"]) * _STOMP_RATE, _STOMP_SPAN))
			_pose_boss(suit, actor, heading, delta)
		else:
			# startWalkAnim plays the walk at the speed over DEFAULT_SPEED, 4.
			actor.play_step(true, delta * _CELL / dur / 4.0)


func _draw_death(suit: Dictionary, actor: StreetCog, delta: float) -> void:
	var clock := float(suit["dying"]) + delta
	var was := float(suit["dying"])
	suit["dying"] = clock
	actor.play_lose(_LOSE_FROM + clock)
	if was < 1.5 and clock >= 1.5:
		_boom(actor.global_position + Vector3(0.0, 4.0 + 1.5 * float(suit["scale"]), 0.0))
	if was < 1.6 and clock >= 1.6:
		_sfx(_FALL_APART, 0.32)
	if clock >= _LOSE_FOR:
		actor.queue_free()
		suit["actor"] = null


func _think_suit(index: int) -> void:
	var suit: Dictionary = _suits[index]
	var blocked: Array = []
	for other_index in _suits.size():
		var other: Dictionary = _suits[other_index]
		if other_index == index or float(other["dying"]) >= 0.0:
			continue
		blocked.append(Vector2i(int(other["tx"]), int(other["ty"])))
		blocked.append(Vector2i(int(other["nx"]), int(other["ny"])))
	var tx := int(suit["nx"])
	var ty := int(suit["ny"])
	var facing := int(suit["dir"])
	var chosen := _choose_dir(facing, tx, ty, blocked, suit["boss"] == true)
	var nxt := _step_dir(chosen, tx, ty)
	suit["tx"] = tx
	suit["ty"] = ty
	suit["nx"] = nxt.x
	suit["ny"] = nxt.y
	suit["dir"] = chosen
	suit["from"] = _corner(tx, ty)
	suit["to"] = _corner(nxt.x, nxt.y)
	suit["age"] = maxf(float(suit["age"]) - float(suit["dur"]), 0.0)
	suit["was_h"] = float(_HEADING[facing])
	suit["thinks"] = int(suit["thinks"]) + 1
	if suit["boss"] == true and int(suit["thinks"]) % 3 == 0:
		var drop := _drop_spot(tx, ty)
		_drop_cabinet(drop.x, drop.y)
	_suits[index] = suit


func _choose_dir(facing: int, tx: int, ty: int, blocked: Array, _boss: bool) -> int:
	var ahead := _step_dir(facing, tx, ty)
	if _walkable(ahead.x, ahead.y, blocked):
		return facing
	if _RULES.star_part(_stars) >= 0.5 and _roll.pick(100) == 0:
		var back := _opposite(facing)
		var behind := _step_dir(back, tx, ty)
		if _walkable(behind.x, behind.y, blocked):
			return back
	var options: Array[int] = []
	for dir in [_UP, _DOWN, _LEFT, _RIGHT]:
		if dir != _opposite(facing):
			options.append(dir)
	while not options.is_empty():
		var pick := options[_roll.pick(options.size())]
		var dest := _step_dir(pick, tx, ty)
		if _walkable(dest.x, dest.y, blocked):
			return pick
		options.erase(pick)
	return _opposite(facing)


func _step_dir(dir: int, tx: int, ty: int) -> Vector2i:
	if dir == _UP:
		return Vector2i(tx, ty + 1)
	if dir == _DOWN:
		return Vector2i(tx, ty - 1)
	if dir == _LEFT:
		return Vector2i(tx - 1, ty)
	return Vector2i(tx + 1, ty)


func _opposite(dir: int) -> int:
	if dir == _UP:
		return _DOWN
	if dir == _DOWN:
		return _UP
	if dir == _LEFT:
		return _RIGHT
	return _LEFT


## CogdoMazeDrop. A shadow grows, a filing cabinet lands on it, shakes and fades.
func _drop_cabinet(tx: int, ty: int) -> void:
	var roll := float(_roll.pick(31) - 15)
	var packed := load(_CABINET) as PackedScene
	if packed == null:
		return
	var mesh := packed.instantiate() as Node3D
	if mesh == null:
		return
	var node := Node3D.new()
	node.add_child(mesh)
	var base := _corner(tx, ty)
	base.y = 0.0
	node.position = base + Vector3(0.0, 70.0, 0.0)
	node.rotation_degrees = Vector3(0.0, 0.0, -roll)
	_root.add_child(node)
	var shadow := _square_shadow()
	shadow.position = base + Vector3(0.0, 0.2, 0.0)
	shadow.scale = Vector3.ONE * 0.01
	_root.add_child(shadow)
	_falls.append({"node": node, "age": 0.0, "base": base, "popped": false, "shadow": shadow, "give": randf_range(0.4, 0.65)})


func _cabinets(delta: float, body: Node3D) -> void:
	var kept: Array[Dictionary] = []
	var land_at := _SHADOW_TIME + _FALL_TIME
	for item in _falls:
		var node := item["node"] as Node3D
		var shadow := item["shadow"] as Node3D
		var age := float(item["age"]) + delta
		item["age"] = age
		if age >= land_at + _SHAKE_TIME + _FADE_TIME:
			node.queue_free()
			shadow.queue_free()
			continue
		kept.append(item)
		var base: Vector3 = item["base"]
		var fall := clampf((age - _SHADOW_TIME) / _FALL_TIME, 0.0, 1.0)
		node.position = base + Vector3(0.0, 70.0 * (1.0 - fall * fall), 0.0)
		shadow.scale = Vector3.ONE * maxf(clampf(age, 0.0, 1.0), 0.01)
		var fade := clampf((age - land_at - _SHAKE_TIME) / _FADE_TIME, 0.0, 1.0)
		_fade_shadow(shadow, 0.4 * clampf(age / _SHADOW_TIME, 0.0, 1.0) * (1.0 - fade))
		if age < land_at:
			# The cabinet is over a toon's head until the very end of the fall.
			if fall > 0.96:
				_cabinet_hits(item, body)
			continue
		if item.get("landed", false) != true:
			item["landed"] = true
			_sfx(_LAND, 0.6)
			var near := 4.0 * (1.0 - body.global_position.distance_to(node.global_position) / _DROP_REACH)
			if near > 0.0:
				_shake = minf(_shake + near * 1.5, 5.0)
		var since := age - land_at
		node.scale = _cabinet_squash(since, float(item["give"]))
		if since < 0.5:
			_cabinet_hits(item, body)
		if fade > 0.0:
			_fade_cabinet(node, 1.0 - fade)
	_falls = kept


## dropShakeSeq. Each pair squashes it and lets it back up, a little less each time.
func _cabinet_squash(since: float, give: float) -> Vector3:
	var amount := 0.0
	if since < 0.5:
		amount = give * sin(PI * since / 0.5)
	elif since < 0.9:
		amount = give / 8.0 * sin(PI * (since - 0.5) / 0.4)
	elif since < _SHAKE_TIME:
		amount = give / 16.0 * sin(PI * (since - 0.9) / 0.4)
	return Vector3(1.0 + amount, 1.0 - amount, 1.0 + amount * 0.5)


func _cabinet_hits(item: Dictionary, body: Node3D) -> void:
	if item["popped"] == true or _slip > 0.0 or _hurt > 0.0 or _left_maze or _sad or _finished:
		return
	var at := _root.to_global(item["base"] as Vector3)
	if Vector2(at.x - body.global_position.x, at.z - body.global_position.z).length() > 2.0:
		return
	item["popped"] = true
	if _has_gag:
		_hint("squashed", "Falling objects pop your balloon", _HINT_TIME)
	_sfx(_DROP_HIT)
	_knock_down()
	_report("bump", -1, body.global_position.x, body.global_position.z, 0.0)


func _fade_shadow(shadow: Node3D, alpha: float) -> void:
	var mat := (shadow as MeshInstance3D).material_override as StandardMaterial3D
	if mat != null:
		mat.albedo_color.a = alpha


func _fade_cabinet(node: Node3D, alpha: float) -> void:
	for item in node.find_children("*", "GeometryInstance3D", true, false):
		(item as GeometryInstance3D).transparency = 1.0 - alpha


## CogdoMazePlayer enterHit. Down for 2.25 seconds, then safe for two more.
func _knock_down() -> void:
	_fill_next = false
	_end_sip(ToonNet.peer_id())
	_pop_balloon()
	_slip = _SLIP_TIME
	_hurt = _SLIP_TIME + _HURT_WAIT
	_release = -1.0
	_throw_left = -1.0
	_catching = false
	var actor := _actor()
	if actor != null:
		actor.clear_gesture()
		actor.play_emote(14)


func _touch_suits(body: Node3D) -> void:
	if _hurt > 0.0 or _slip > 0.0:
		return
	for suit in _suits:
		var actor := suit["actor"] as Node3D
		if actor == null or float(suit["dying"]) >= 0.0:
			continue
		# MazeSuitSphere is 2 across at three quarters, times the suit, and the toon.
		var reach := 1.5 * float(suit["scale"]) + 0.6
		if body.global_position.distance_to(actor.global_position) > reach:
			continue
		var loadout := _toon.call("battle_loadout") as ToonLoadout
		_sfx(_HIT)
		_report("bump", int(suit["id"]), body.global_position.x, body.global_position.z, 0.0)
		if loadout != null:
			# Damage grows with the stars.
			var hit := int(suit["damage"])
			hit += int(round(float(hit) * 9.0 * _RULES.star_part(_stars)))
			loadout.take_damage(hit)
			loadout.save()
			_report_laff(loadout)
			if loadout.hp <= 0:
				_go_sad()
				return
		var held := _has_gag
		_knock_down()
		# A Cog knocks you over but leaves the balloon in your hands.
		if held:
			_fill_balloon()
		return


## A toon who runs out of laff in the maze goes sad the way one does in battle.
func _go_sad() -> void:
	_sad = true
	_end_sip(ToonNet.peer_id())
	_pop_balloon()
	_report("sad", 0, 0.0, 0.0, 0.0)
	var fight := _street_fight()
	if fight != null:
		fight.call("_begin_sad", ToonNet.peer_id(), {})


## The street's battles. They also know how a Toon goes sad and how Laff numbers look.
func _street_fight() -> Node:
	var place := get_parent().get_parent()
	if place != null:
		for child in place.get_children():
			if child.has_method("_begin_sad"):
				return child
	return null


func _cooler_in_reach(body: Node3D) -> int:
	var local := _root.to_local(body.global_position)
	for index in _coolers.size():
		# The trigger is 2.5 around the spout, plus the toon's own 1.
		if Vector2(local.x, local.z).distance_to(_coolers[index]) <= 3.5:
			return index
	return -1


## Each cooler heals a Toon once. At full Laff it keeps the drink for later.
func _drink_near(body: Node3D) -> void:
	var mine := ToonNet.peer_id()
	if _slip > 0.0 or _release >= 0.0 or _sips.has(mine):
		return
	var index := _cooler_in_reach(body)
	if index < 0 or _drunk.has(index):
		return
	var loadout := _toon.call("battle_loadout") as ToonLoadout
	if loadout == null or loadout.hp <= 0 or loadout.hp >= loadout.max_hp:
		return
	_drunk[index] = true
	var had := loadout.hp
	_toon.call("heal", _RULES.small_heal(_stars))
	_report("drink", index, float(loadout.hp - had), 0.0, 0.0)
	_report_laff(loadout)
	_fill_next = not _has_gag
	_sip(mine, _actor(), loadout.hp - had)


## A Toon drinks a glass of water, and the Laff it gave floats up.
func _sip(peer: int, actor: ToonActor, gained: int) -> void:
	_end_sip(peer)
	if actor == null:
		return
	var mine := peer == ToonNet.peer_id()
	_sfx(_GULP, 1.0 if mine else 0.4, 0.0, 1.0)
	var glass := _PAINT.make("glass")
	var hand := actor.find_child("def_joint_right_hold", true, false) as Node3D
	if glass != null and hand != null:
		hand.add_child(glass)
	actor.play_gesture("spit", _DRINK_RATE, false)
	var cycle: Variant = actor.get("_cycle_time")
	if cycle is Dictionary:
		(cycle as Dictionary)["spit"] = _DRINK_FROM
	_sips[peer] = {"glass": glass, "actor": actor, "left": _DRINK_TIME}
	var fight := _street_fight()
	if fight == null or gained <= 0:
		return
	fight.call("_float_hp", actor, "+%d" % gained, _HEAL_INK)
	# The camera is further away here than in a battle.
	var number: Variant = actor.get_meta("hp_text", null)
	if number is Label3D:
		(number as Label3D).pixel_size = 0.035


func _tick_sips(delta: float) -> void:
	for peer: int in _sips.keys():
		var sip := _sips[peer]
		sip["left"] = float(sip["left"]) - delta
		if float(sip["left"]) <= 0.0 or not is_instance_valid(sip["actor"]):
			_end_sip(peer)
			continue
		var glass: Variant = sip["glass"]
		if is_instance_valid(glass):
			var grown := clampf(minf(_DRINK_TIME - float(sip["left"]), float(sip["left"])) / 0.15, 0.05, 1.0)
			(glass as Node3D).scale = Vector3.ONE * _GLASS_SIZE * grown


## The balloon comes after the drink, so both hands are free for each.
func _end_sip(peer: int) -> void:
	if not _sips.has(peer):
		return
	var sip := _sips[peer]
	_sips.erase(peer)
	if is_instance_valid(sip["glass"]):
		(sip["glass"] as Node).queue_free()
	if is_instance_valid(sip["actor"]):
		(sip["actor"] as ToonActor).clear_gesture()
	if peer == ToonNet.peer_id() and _fill_next:
		_fill_next = false
		if not _left_maze and not _finished and not _sad:
			_take_balloon()


func _coolers_near(body: Node3D) -> void:
	if _has_gag or _cool > 0.0 or _slip > 0.0 or _release >= 0.0:
		return
	if _sips.has(ToonNet.peer_id()) or _cooler_in_reach(body) < 0:
		return
	_take_balloon()


func _take_balloon() -> void:
	_cool = _BALLOON_WAIT
	_fill_balloon()
	_report("gag", 0, 0.0, 0.0, 0.0)
	_sfx(_FILL)
	if not _hints.has("throw"):
		_hint("throw", "Press '%s' to throw your water balloon" % _throw_key(), 0.0)
	elif _hint_left <= 0.0:
		_say("", 0.0)


func _throw_key() -> String:
	var the_name := Keybinds.hint("jump")
	return the_name if the_name != "" else "Ctrl"


func _fill_balloon() -> void:
	_pop_balloon()
	_has_gag = true
	_gag_ink = _BALLOONS[randi() % _BALLOONS.size()]
	_gag = _balloon(_gag_ink)


## The balloon in the hands and in the air is twice the model's size.
func _balloon(ink: Color) -> Node3D:
	var packed := load(_BALLOON) as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	if node == null:
		return null
	_root.add_child(node)
	node.scale = Vector3.ONE * 2.0
	for item in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		for index in mesh.get_surface_override_material_count():
			var source := mesh.get_active_material(index) as BaseMaterial3D
			if source == null:
				continue
			var skin := source.duplicate() as BaseMaterial3D
			skin.albedo_color = ink
			mesh.set_surface_override_material(index, skin)
	return node


func _pop_balloon() -> void:
	_has_gag = false
	if _gag != null and is_instance_valid(_gag):
		_gag.queue_free()
	_gag = null


func _throw() -> void:
	if _slip > 0.0 or not _has_gag or _release >= 0.0:
		return
	_end_sip(ToonNet.peer_id())
	var actor := _actor()
	if actor != null:
		# The clip starts at frame 61, with the arm already back.
		actor.play_gesture("throw", _THROW_RATE, false)
		var cycle: Variant = actor.get("_cycle_time")
		if cycle is Dictionary:
			(cycle as Dictionary)["throw"] = _THROW_FROM
	_catching = false
	_release = 3.0 / 24.0 / _THROW_RATE
	_throw_left = 0.55


func _release_throw(body: Node3D, delta: float) -> void:
	if _throw_left >= 0.0:
		_throw_left -= delta
		var actor := _actor()
		if _throw_left < 0.0 and actor != null:
			actor.clear_gesture()
	if _release < 0.0:
		return
	_release -= delta
	if _release > 0.0:
		return
	_release = -1.0
	if not _has_gag:
		return
	_pop_balloon()
	_say("", 0.0)
	_launch(body.global_position, _heading, _gag_ink, true)
	_report("throw", 0, body.global_position.x, body.global_position.z, _heading)


## getThrowInterval. A ProjectileInterval from the hand to the floor 18 ahead.
func _launch(from: Vector3, heading: float, ink: Color, mine: bool) -> void:
	var balloon := _balloon(ink)
	if balloon == null:
		return
	_sfx(_THROW)
	var forward := _panda_dir(heading, 0.0)
	var side := forward.cross(Vector3.UP)
	var start := from + side * 0.52 + forward * 0.97 + Vector3(0.0, 2.24, 0.0)
	balloon.global_position = start
	var rise := (from.y - start.y + 16.087 * _THROW_TIME * _THROW_TIME) / _THROW_TIME
	var over := (from + forward * _THROW_REACH - start) / _THROW_TIME
	_shots.append({"node": balloon, "from": start, "vel": Vector3(over.x, rise, over.z), "age": 0.0, "hits": mine})


func _shots_fly(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for item in _shots:
		var node := item["node"] as Node3D
		var gone := false
		# Two looks a frame, or a slow computer throws it clean through a Cog.
		for _half in 2:
			var age := float(item["age"]) + delta * 0.5
			item["age"] = age
			node.global_position = (item["from"] as Vector3) + (item["vel"] as Vector3) * age + Vector3(0.0, -16.087 * age * age, 0.0)
			var tile := _tile_of(_root.to_local(node.global_position))
			gone = age >= _THROW_TIME or not _open_tile(tile.x, tile.y)
			if not gone:
				gone = _hit_suit(node.global_position, item["hits"] == true)
			if gone:
				break
		if gone:
			node.queue_free()
			continue
		kept.append(item)
	_shots = kept


## CogdoMazeSplattable. A tube 1.5 around and 4 high, times the suit's size.
## A friend's balloon stops at the Cog too, but only the thrower reports it.
func _hit_suit(at: Vector3, mine: bool) -> bool:
	for suit in _suits:
		var actor := suit["actor"] as Node3D
		if actor == null or float(suit["dying"]) >= 0.0:
			continue
		var grown := float(suit["scale"])
		var gap := Vector2(at.x - actor.global_position.x, at.z - actor.global_position.z).length()
		if gap > 1.5 * grown + 0.5 or at.y - actor.global_position.y > 5.5 * grown + 0.5:
			continue
		if mine:
			if suit["boss"] == true:
				_hint("boss", "Big Cogs take TWO hits to defeat" if _RULES.maze_big_hits(_team) > 1 else "Bust all the Big Cogs to open the exit", _HINT_TIME)
			else:
				_hint("minion", "Smaller Cogs drop jokes", _HINT_TIME)
			_report("hit", int(suit["id"]), 0.0, 0.0, 0.0)
		return true
	return false


func _defeat(index: int) -> void:
	var suit: Dictionary = _suits[index]
	suit["dying"] = 0.0
	var slot := int(suit["slot"])
	if suit["boss"] == true:
		_bosses -= 1
		if slot >= 0 and slot < _boss_state.size():
			_boss_state[slot] = 2
		if _bosses <= 0:
			_open_exit()
	var origin := (suit["from"] as Vector3).lerp(suit["to"] as Vector3, clampf(float(suit["age"]) / maxf(float(suit["dur"]), 0.01), 0.0, 1.0))
	var actor := suit["actor"] as StreetCog
	if actor != null:
		if suit["boss"] == true:
			suit["blink"] = -1.0
			suit["spin"] = 0.0
			_tint_boss(actor, Color.WHITE)
		actor.play_lose(_LOSE_FROM)
	_sfx(_SPIN, 0.8, 0.6, 1.6)
	var count := int(suit["memos"])
	var start := float((int(suit["id"]) * 47) % 360)
	for memo_index in count:
		var angle := deg_to_rad(start + 360.0 / float(count) * float(memo_index))
		var drop := _memo_node()
		if drop == null:
			continue
		drop.position = Vector3(origin.x + cos(angle) * 2.0, 1.0, origin.z + sin(angle) * 2.0)
		_root.add_child(drop)
		_drops.append({"node": drop, "id": int(suit["id"]) * 8 + memo_index})


func _open_exit() -> void:
	if _open:
		return
	_open = true
	_opened_at = _age
	_open_left = _EXIT_TIME
	_alerted = true
	_tune(_RUSH, 0.9)
	_say("THE EXIT IS OPEN FOR 60 SECONDS!\nGET THERE FAST FOR A BIGGER TOON-UP", 0.0)


func _memo_node() -> Node3D:
	var packed := load(_MEMO) as PackedScene
	if packed == null:
		return null
	var the_wrap := Node3D.new()
	var memo := packed.instantiate() as Node3D
	if memo == null:
		return null
	the_wrap.add_child(memo)
	# CogdoMemo is pitched flat onto the floor.
	the_wrap.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	return the_wrap


func _gather(body: Node3D) -> void:
	for item in _drops:
		var memo_id := int(item["id"])
		if _asked.has(memo_id):
			continue
		var at := (item["node"] as Node3D).global_position
		if Vector2(at.x - body.global_position.x, at.z - body.global_position.z).length() < 2.0:
			_asked[memo_id] = true
			_report("memo", memo_id, 0.0, 0.0, 0.0)


## OrthoWalk. The keys are the screen's own directions, at one speed.
func _walk(body: Node3D, delta: float) -> void:
	var push := Vector2.ZERO
	if _slip <= 0.0 and not Keybinds.typing():
		push.x = float(_pressed("right", KEY_RIGHT)) - float(_pressed("left", KEY_LEFT))
		push.y = float(_pressed("forward", KEY_UP)) - float(_pressed("back", KEY_DOWN))
	var at := body.global_position
	if push != Vector2.ZERO:
		push = push.normalized()
		_heading = rad_to_deg(atan2(-push.x, push.y))
		var step := minf(_RUN * delta, _CELL * 0.5)
		var local := _root.to_local(at)
		var spot := Vector2(local.x, -local.z)
		var across := spot.x + push.x * step
		if push.x != 0.0 and _clear_at(across + signf(push.x) * _WALL, spot.y) and not _cabinet_blocks(spot, Vector2(across, spot.y)):
			spot.x = across
		var along := spot.y + push.y * step
		if push.y != 0.0 and _clear_at(spot.x, along + signf(push.y) * _WALL) and not _cabinet_blocks(spot, Vector2(spot.x, along)):
			spot.y = along
		at = _root.to_global(Vector3(spot.x, 0.0, -spot.y))
	at.y = _floor_y
	_toon.call("visit_friend", at, _heading)
	_toon.call("walk_held", _RUN if push != Vector2.ZERO else 0.0, delta)


## The arrow keys work here whatever the walking keys are, as on the trolley.
func _pressed(action: String, arrow: Key) -> bool:
	return Keybinds.either(action, arrow)


func _clear_at(px: float, py: float) -> bool:
	var tile := _tile_of(Vector3(px, 0.0, -py))
	return _open_tile(tile.x, tile.y)


func _say(line: String, seconds: float = 0.0) -> void:
	if _message == null:
		return
	_message.text = line
	_hint_left = seconds


## Each hint is only worth saying once. A hint with no time stays until the next.
func _hint(key: String, line: String, seconds: float) -> void:
	if _hints.has(key):
		return
	_hints[key] = true
	_say(line, seconds)


func _art(path: String, region: Rect2) -> TextureRect:
	var rect := TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	var sheet := load(path) as Texture2D
	if sheet != null:
		var part := AtlasTexture.new()
		part.atlas = sheet
		part.region = Rect2(region.position * sheet.get_size(), region.size * sheet.get_size())
		rect.texture = part
	rect.visible = false
	_layer.add_child(rect)
	return rect


func _words() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_layer.add_child(label)
	return label


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 22
	_layer.visible = false
	add_child(_layer)
	if _card == null:
		_card = _CARD.new()
		add_child(_card)
	_build_map(_layer)
	# CogdoMazeBossGui. One card for each Mover & Shaker and the door they guard.
	_boss_frame = _art(_BOSS_ART, Rect2(0.008, 0.008, 0.984, 0.484))
	_boss_door = _art(_BOSS_ART, Rect2(0.258, 0.508, 0.234, 0.234))
	for _index in 4:
		_boss_marks.append(_art(_BOSS_ICON, Rect2(0.883, 0.016, 0.109, 0.468)))
	for _index in 4:
		_boss_crosses.append(_art(_BOSS_ART, Rect2(0.758, 0.508, 0.109, 0.234)))
	_boss_title = _words()
	_boss_title.text = "BIG COGS:"
	_memo_icon = _art(_MEMO_ART, Rect2(0.508, 0.016, 0.359, 0.718))
	_memo_count = _words()
	_memo_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_message = _words()
	_clock_face = TextureRect.new()
	_clock_face.texture = _CLOCK
	_clock_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_clock_face)
	_clock_num = _words()


## Every place here is aspect2d, as the original set it. What sat against an
## edge of its square screen keeps the same distance from the edge of a wide one.
func _draw_hud(delta: float) -> void:
	if _layer == null:
		return
	_layer.visible = true
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	var unit := view.y * 0.5
	var edge := view.x / view.y
	if _hint_left > 0.0:
		_hint_left -= delta
		if _hint_left <= 0.0:
			_message.text = ""
	ToonGui.style_label(_message, _message_ink, _px(0.09, unit), Color(0.0, 0.0, 0.0, 0.0), 0)
	_message.add_theme_font_override("font", ToonGui.sign_font())
	_message.add_theme_color_override("font_shadow_color", Color(0.3, 0.3, 0.3))
	_message.add_theme_constant_override("shadow_offset_x", maxi(int(0.0054 * unit), 1))
	_message.add_theme_constant_override("shadow_offset_y", maxi(int(0.0054 * unit), 1))
	ToonGui.place(_message, view, 0.0, -0.42, 2.4, 0.3)
	_draw_bosses(view, unit, delta)
	var left := -edge + 0.42
	_memo_icon.visible = _memos > 0
	_memo_count.visible = _memos > 0
	ToonGui.place(_memo_icon, view, left, -0.875, 0.2, 0.2)
	_memo_count.text = str(_memos)
	ToonGui.style_label(_memo_count, Color(1.0, 1.0, 0.0), _px(0.11, unit), Color(0.2, 0.2, 0.2), 3)
	ToonGui.place(_memo_count, view, left + 0.24, -0.875, 0.3, 0.14)
	var seconds := _open_left if _open else maxf(_TIMEOUT - _age - _past, 0.0)
	var shown := str(ceili(seconds))
	_clock_num.text = shown
	var size := 0.45 * (0.2 if shown.length() > 2 else (0.27 if shown.length() == 2 else 0.34))
	ToonGui.style_label(_clock_num, Color(1, 0, 0) if seconds <= 5.0 else Color(0, 0, 0), _px(size, unit), Color(0, 0, 0, 0), 0)
	var corner := edge - 0.17
	# The friends button has the corner, so the stopwatch hangs under it.
	ToonGui.place(_clock_face, view, corner, 0.5, 0.334, 0.328)
	ToonGui.clock_number(_clock_num, _clock_face.get_rect())


func _px(height: float, unit: float) -> int:
	return maxi(int(round(height * unit)), 8)


func _draw_bosses(view: Vector2, unit: float, _delta: float) -> void:
	var middle := -0.83
	_boss_frame.visible = true
	_boss_door.visible = true
	ToonGui.place(_boss_frame, view, 0.0, middle, 1.064 * 0.8, 0.532 * 0.8 * 0.5 * 2.0)
	ToonGui.place(_boss_door, view, 0.3195 * 0.8, middle - 0.039 * 0.8, 0.22, 0.22)
	if _bosses <= 0 and _boss_door.get_meta("open", false) != true:
		_boss_door.set_meta("open", true)
		(_boss_door.texture as AtlasTexture).region.position.x = 0.508 * (_boss_door.texture as AtlasTexture).atlas.get_size().x
	ToonGui.style_label(_boss_title, Color.BLACK, _px(0.055 * 0.8, unit), Color(0, 0, 0, 0), 0)
	_boss_title.add_theme_font_override("font", ToonGui.suit_font())
	ToonGui.place(_boss_title, view, -0.163 * 0.8, middle + 0.12 * 0.8, 0.5, 0.06)
	for index in _boss_marks.size():
		var mark := _boss_marks[index]
		var cross := _boss_crosses[index]
		var px := (-0.339 + 0.135 * float(index)) * 0.8
		mark.visible = true
		cross.visible = _boss_state[index] == 2
		ToonGui.place(mark, view, px, middle - 0.053 * 0.8, 0.112 * 0.8, 0.224 * 0.8)
		ToonGui.place(cross, view, px, middle - 0.053 * 0.8, 0.112 * 0.8, 0.224 * 0.8)
		mark.modulate = Color(1.0, 0.4, 0.4) if _boss_state[index] == 1 else Color.WHITE


func _build_map(layer: CanvasLayer) -> void:
	_seen.resize(_width * _height)
	_seen.fill(0)
	_reveal(_entrance_tile())
	_map_root = Control.new()
	_map_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_map_root)
	var frame := TextureRect.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.texture = load(_MAP_FRAME) as Texture2D
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_root.add_child(frame)
	_map_rect = TextureRect.new()
	_map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_root.add_child(_map_rect)
	_map_image = Image.create(_width, _height, false, Image.FORMAT_RGBA8)
	_map_tex = ImageTexture.create_from_image(_map_image)
	_map_rect.texture = _map_tex
	_enter_icon = _map_icon(0.883, 0.383, 0.992, 0.492)
	_exit_icon = _map_icon(0.883, 0.258, 0.992, 0.367)
	for _index in _coolers.size():
		var drop := _map_icon(0.211, 0.18, 0.273, 0.242)
		var plus := Label.new()
		plus.text = "+"
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drop.add_child(plus)
		_cooler_icons.append(drop)
	# Only the Mover & Shakers are on the original's map.
	for _index in 4:
		_cog_icons.append(_map_icon(0.133, 0.18, 0.195, 0.242))
	for _index in 3:
		var pal := TextureRect.new()
		pal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pal.visible = false
		_map_root.add_child(pal)
		_pals.append(pal)
	_you = TextureRect.new()
	_you.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_you.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_you.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_map_root.add_child(_you)


func _map_icon(u0: float, v0: float, u1: float, v1: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture = _icon_region(u0, v0, u1, v1)
	_map_root.add_child(rect)
	return rect


func _icon_region(u0: float, v0: float, u1: float, v1: float) -> Texture2D:
	var tex := load(_MAP_ICONS) as Texture2D
	if tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	var size := tex.get_size()
	atlas.region = Rect2(u0 * size.x, (1.0 - v1) * size.y, (u1 - u0) * size.x, (v1 - v0) * size.y)
	return atlas


func _paint_map(body: Node3D) -> void:
	if _map_image == null or _map_rect == null or _map_root == null:
		return
	var view := get_viewport().get_visible_rect().size
	# MapGuiPos (1.05, -0.71), MapGuiScale 0.225. The frame is 2.5 across.
	var unit := view.y * 0.5
	var wide := 2.5 * 0.225 * unit
	_map_root.size = Vector2(wide, wide)
	_map_root.position = Vector2(view.x - 0.283 * unit - wide * 0.5, view.y * 0.5 + 0.71 * unit - wide * 0.5)
	_map_rect.size = Vector2.ONE * 2.0 * 0.225 * unit
	_map_rect.position = (_map_root.size - _map_rect.size) * 0.5
	var here := _tile_of(_root.to_local(body.global_position))
	if not _open:
		_reveal(here)
	var the_floor := Color(0.9, 0.9, 0.9)
	var wall := Color(0.5, 0.5, 0.5)
	var fog := Color(0.1, 0.1, 0.1)
	for y in _height:
		for x in _width:
			var seen := _open or _seen[y * _width + x] == 1
			var ink := fog
			if seen:
				ink = wall if _cell(x, y) == 1 else the_floor
			_map_image.set_pixel(x, _height - 1 - y, ink)
	if _map_tex != null:
		_map_tex.update(_map_image)
	_place_icon(_enter_icon, _entrance_tile(), true)
	var door := _tile_of(_root.to_local(_exit_at))
	if _open and _exit_icon != null:
		_exit_icon.texture = _icon_region(0.008, 0.133, 0.117, 0.242)
	_place_icon(_exit_icon, door, _open)
	for index in _cooler_icons.size():
		if index >= _coolers.size():
			break
		var spot := _tile_of(Vector3(_coolers[index].x, 0.0, _coolers[index].y))
		var shown := _open or (_seen_at(spot))
		_place_icon(_cooler_icons[index], spot, shown)
		# A green plus until it has healed this Toon.
		var plus := _cooler_icons[index].get_child(0) as Label
		plus.visible = shown and not _drunk.has(index)
		if plus.visible:
			var across := _cooler_icons[index].size.x
			ToonGui.style_label(plus, _HEAL_INK, maxi(int(across * 0.9), 8), Color(0.0, 0.2, 0.0), 4)
			plus.position = Vector2(across * 0.62, -across * 0.55)
	for index in _cog_icons.size():
		if index >= _suits.size():
			break
		var suit: Dictionary = _suits[index]
		var alive := float(suit["dying"]) < 0.0
		_place_icon(_cog_icons[index], Vector2i(int(suit["tx"]), int(suit["ty"])), alive)
	_mark_pals()
	_mark_you(body, here)


func _mark_you(_body_node: Node3D, tile: Vector2i) -> void:
	if _you == null:
		return
	if _you.texture == null:
		var dancer: Node = null
		var species := "d"
		dancer = _actor()
		if dancer != null and dancer.has_method("species"):
			var found := String(dancer.call("species"))
			if _LAFF_HEADS.has(found):
				species = found
		_you.texture = _LAFF_HEADS[species] as Texture2D
		if dancer != null and dancer.has_method("head_color"):
			var ink: Variant = dancer.call("head_color")
			if ink is Color:
				_you.modulate = ink
	_place_icon(_you, tile, not _left_maze)


func _seen_at(tile: Vector2i) -> bool:
	if tile.x < 0 or tile.y < 0 or tile.x >= _width or tile.y >= _height:
		return false
	return _seen[tile.y * _width + tile.x] == 1


func _reveal(center: Vector2i) -> void:
	# MazeMapGui punches a small smooth circle. Three cells is that hole on this grid.
	var radius := 3
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if x < 0 or y < 0 or x >= _width or y >= _height:
				continue
			if Vector2(x - center.x, y - center.y).length() > float(radius):
				continue
			_seen[y * _width + x] = 1


func _place_icon(icon: TextureRect, tile: Vector2i, shown: bool) -> void:
	if icon == null or _map_rect == null:
		return
	icon.visible = shown
	if not shown:
		return
	var span := _map_rect.size
	var px := _map_rect.position.x + (float(tile.x) + 0.5) / float(_width) * span.x
	var py := _map_rect.position.y + (1.0 - (float(tile.y) + 0.5) / float(_height)) * span.y
	var across := span.x * 0.12
	icon.size = Vector2(across, across)
	icon.position = Vector2(px, py) - icon.size * 0.5


func _build_arrows() -> void:
	var packed := load(_ARROW) as PackedScene
	if packed == null or _root == null:
		return
	for cooler in _coolers:
		var mark := Node3D.new()
		mark.position = Vector3(cooler.x, 10.0, cooler.y)
		var arrow := packed.instantiate() as Node3D
		if arrow != null:
			arrow.scale = Vector3.ONE * 8.0
			_paint_arrow(arrow)
			mark.add_child(arrow)
		_root.add_child(mark)
		_arrows.append(mark)
		var tag := Label3D.new()
		tag.text = "+%d" % _RULES.small_heal(_stars)
		tag.font = ToonGui.sign_font()
		tag.font_size = 64
		tag.pixel_size = 0.032
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate = _HEAL_INK
		tag.outline_size = 16
		tag.outline_modulate = Color(0.0, 0.25, 0.0)
		tag.position = Vector3(cooler.x, 14.5, cooler.y)
		_root.add_child(tag)
		_heal_tags.append(tag)
	_quest = Node3D.new()
	_quest.visible = false
	var pointer := packed.instantiate() as Node3D
	if pointer != null:
		pointer.scale = Vector3.ONE * 5.0
		_paint_arrow(pointer)
		_quest.add_child(pointer)
	_root.add_child(_quest)


func _paint_arrow(node: Node) -> void:
	if node is MeshInstance3D:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 1.0, 0.0)
		var drawn := (node as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if drawn != null:
			mat.albedo_texture = drawn.albedo_texture
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		(node as MeshInstance3D).material_override = mat
	for child in node.get_children():
		_paint_arrow(child)


func _tick_arrows() -> void:
	var body := _body()
	var bob := sin(Time.get_ticks_msec() / 1000.0 * 2.0) * 2.0
	var show_cooler := not _has_gag and not _left_maze and not _finished
	for index in _arrows.size():
		if index >= _coolers.size():
			break
		var mark := _arrows[index]
		mark.visible = show_cooler
		# The green number stays up until this cooler has healed this Toon.
		_heal_tags[index].visible = not _drunk.has(index) and not _left_maze and not _finished
		_heal_tags[index].position.y = 13.8 if show_cooler else 7.5
		var cooler: Vector2 = _coolers[index]
		mark.position = Vector3(cooler.x, 10.0 + bob, cooler.y)
		var cam := get_viewport().get_camera_3d()
		if cam != null and mark.visible:
			# setBillboardAxis with a quarter roll. The art points right, so that is down.
			var facing := cam.global_position - mark.global_position
			facing.y = 0.0
			if facing.length_squared() > 0.01:
				facing = facing.normalized()
				mark.global_basis = Basis(Vector3.DOWN, facing.cross(Vector3.DOWN), facing)
	if _quest == null:
		return
	_quest.visible = _open and not _left_maze and not _finished
	if not _quest.visible or body == null:
		return
	_quest.global_position = body.global_position + Vector3(0.0, 5.0, 0.0)
	var door := _exit_at + Vector3(0.0, 3.0, 0.0)
	var away := door - _quest.global_position
	away.y = 0.0
	if away.length_squared() > 0.04:
		away = away.normalized()
		_quest.global_basis = Basis(away, Vector3.UP.cross(away), Vector3.UP)


func _square_shadow() -> MeshInstance3D:
	var card := QuadMesh.new()
	card.orientation = PlaneMesh.FACE_Y
	card.size = Vector2(3.2, 3.2)
	var shadow := MeshInstance3D.new()
	shadow.mesh = card
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(1.0, 1.0, 1.0, 0.45)
	shade.albedo_texture = load(_SHADOW) as Texture2D
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	shadow.material_override = shade
	return shadow


func _tune(path: String, volume: float) -> void:
	var host := get_parent()
	if path == "" and host != null:
		host.call("_quiet")
		return
	if host != null and host.has_method("_play_music"):
		host.call("_play_music", path, volume)


func _splash(at: Vector3) -> void:
	var packed := load(_SPLASH) as PackedScene
	if packed == null or _root == null:
		return
	var pivot := Node3D.new()
	_root.add_child(pivot)
	pivot.global_position = at + Vector3(0.0, 3.0, 0.0)
	var card := packed.instantiate() as Node3D
	if card == null:
		pivot.queue_free()
		return
	pivot.add_child(card)
	_splash_mat(card)
	_splats.append({"node": pivot, "age": 0.0})


func _splash_mat(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		if mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			var existing := mesh.get_active_material(0) as StandardMaterial3D
			if existing != null:
				mat.albedo_texture = existing.albedo_texture
		mesh.material_override = mat
	for child in node.get_children():
		_splash_mat(child)


func _tick_splats(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var kept: Array[Dictionary] = []
	for item in _splats:
		var node: Node3D = item["node"]
		if node == null:
			continue
		var age := float(item["age"]) + delta
		item["age"] = age
		if age >= 0.5:
			node.queue_free()
			continue
		if camera != null and node.global_position.distance_squared_to(camera.global_position) > 0.04:
			node.look_at(camera.global_position, Vector3.UP)
		node.scale = Vector3.ONE * lerpf(1.0, 6.0, age / 0.5)
		kept.append(item)
	_splats = kept


func _rumble_bosses(body: Node3D, delta: float) -> void:
	_stomp_left -= delta
	if _stomp_left > 0.0:
		return
	_stomp_left = _STOMP_WAIT
	for suit in _suits:
		var actor := suit["actor"] as Node3D
		if suit["boss"] != true or actor == null or float(suit["dying"]) >= 0.0:
			continue
		var near := body.global_position.distance_to(actor.global_position)
		if near < 70.0:
			_stomp_at(actor.global_position)
		var strength := 1.2 * (1.0 - near / _BOSS_REACH)
		if strength > 0.0:
			_shake = minf(_shake + strength * 1.5, 5.0)


func _stomp_at(at: Vector3) -> void:
	var stream := ToonAudio.stream(_STOMP)
	if stream == null or _root == null:
		return
	var player := ToonAudio.effect_3d()
	player.stream = stream
	player.max_distance = 70.0
	player.volume_db = linear_to_db(0.3)
	player.unit_size = 8.0
	_root.add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()


func _tick_quake() -> void:
	if _quake == null:
		var stream := ToonAudio.stream(_QUAKE) as AudioStreamOggVorbis
		if stream == null:
			return
		stream.loop = true
		_quake = ToonAudio.effect_player()
		add_child(_quake)
		_quake.stream = stream
	# The original never lets it stop. This keeps the floor humming, softly.
	var loud := clampf(3.0 * maxf(_shake, 0.35) / 5.0, 0.0, 1.0)
	if _left_maze or _finished:
		if _quake.playing:
			_quake.stop()
		return
	_quake.volume_db = linear_to_db(loud)
	if not _quake.playing:
		_quake.play()


func _hold_balloon() -> void:
	var actor := _actor()
	if actor == null:
		return
	if _sips.has(ToonNet.peer_id()):
		_catching = false
		if _gag != null:
			_gag.visible = false
		return
	if _has_gag and _slip <= 0.0 and _release < 0.0:
		var moving := absf(actor.gait_speed) > 0.8
		actor.play_gesture("catch-run" if moving else "catch-neutral", 1.0, true)
		_catching = true
	elif _catching:
		_catching = false
		if _throw_left < 0.0:
			actor.clear_gesture()
	_seat_balloon(_gag, actor)
	if _gag != null:
		_gag.visible = _slip <= 0.0


## leftHand, moved to the middle of the toon and down a little.
func _seat_balloon(gag: Node3D, actor: ToonActor) -> void:
	if gag == null or not is_instance_valid(gag):
		return
	var hand := actor.find_child("def_joint_left_hold", true, false) as Node3D
	var forward := actor.global_basis.y.normalized()
	var at := actor.global_position + Vector3(0.0, 2.4, 0.0) + forward * 1.2
	if hand != null:
		var reach := hand.global_position - actor.global_position
		at = actor.global_position + Vector3(0.0, reach.y - 0.2, 0.0) + forward * reach.dot(forward)
	gag.global_position = at


func _follow_remote_gags() -> void:
	for peer: int in _remote_gags.keys():
		var gag: Variant = _remote_gags[peer]
		var actor: ToonActor = _toon.call("remote_actor", peer)
		if not is_instance_valid(gag) or actor == null:
			_remote_gags.erase(peer)
			continue
		_seat_balloon(gag as Node3D, actor)
		(gag as Node3D).visible = not _sips.has(peer)


func _spin_memos(delta: float) -> void:
	for item in _drops:
		var node: Node3D = item["node"]
		if node == null:
			continue
		var yaw := float(item.get("yaw", 0.0)) + 60.0 * delta
		item["yaw"] = yaw
		node.rotation_degrees = Vector3(-90.0, yaw, 0.0)


func _wound_boss(suit: Dictionary, actor: Node) -> void:
	suit["spin"] = 1.0
	suit["blink"] = 0.0
	if actor != null:
		_tint_boss(actor, Color(1.0, 0.4, 0.4))


func _pose_boss(suit: Dictionary, actor: Node3D, heading: float, delta: float) -> void:
	var spin := float(suit.get("spin", 0.0))
	if spin > 0.0:
		spin = maxf(spin - delta, 0.0)
		suit["spin"] = spin
		var along := 1.0 - spin
		var the_ease := 1.0 - (1.0 - along) * (1.0 - along)
		_face_suit(actor, heading + the_ease * 720.0)
	if float(suit.get("blink", -1.0)) < 0.0:
		return
	var clock := float(suit["blink"]) + delta
	suit["blink"] = clock
	var red := Color(1.0, 0.4, 0.4)
	var ink := red
	if clock >= 1.0:
		var loop := fposmod(clock - 1.0, 1.0)
		if loop < 0.5:
			ink = red.lerp(Color.WHITE, loop / 0.5)
		else:
			ink = Color.WHITE.lerp(red, (loop - 0.5) / 0.5)
	_tint_boss(actor, ink)


func _tint_boss(actor: Node, ink: Color) -> void:
	if actor is MeshInstance3D:
		var mesh := actor as MeshInstance3D
		for index in mesh.get_surface_override_material_count():
			var mat := mesh.get_surface_override_material(index) as ShaderMaterial
			if mat == null:
				continue
			if not mat.has_meta("maze_base"):
				var found: Variant = mat.get_shader_parameter("albedo_color")
				mat.set_meta("maze_base", found if found is Color else Color.WHITE)
			var base: Color = mat.get_meta("maze_base")
			mat.set_shader_parameter("albedo_color", Color(base.r * ink.r, base.g * ink.g, base.b * ink.b, base.a))
	for child in actor.get_children():
		_tint_boss(child, ink)


func _show_remote_slip(peer: int, suit: int) -> void:
	if peer == ToonNet.peer_id():
		return
	if suit < 0:
		_show_remote_gag(peer, false)
	var actor: ToonActor = _toon.call("remote_actor", peer)
	if actor != null:
		actor.play_emote(14)


## A landed cabinet is solid until it fades. A toon already inside can walk out.
func _cabinet_blocks(from: Vector2, to: Vector2) -> bool:
	for item in _falls:
		if item.get("landed", false) != true or float(item["age"]) < _SHADOW_TIME + _FALL_TIME + 0.5:
			continue
		var base: Vector3 = item["base"]
		var spot := Vector2(base.x, -base.z)
		if to.distance_to(spot) < 2.0 and to.distance_to(spot) < from.distance_to(spot):
			return true
	return false


func _cogdo_channel() -> String:
	return "cogdo:%d:%s:%d" % [_district, _slug, _run_id]


## Every client walks the same 0.05 second grid, so the Cogs turn at the same
## corners. An act is applied on the step it was stamped for.
func _catch_up(target: float) -> void:
	_sync_act_list()
	var guard := 0
	while _age + _TICK <= target + 0.0001 and guard < 6000:
		guard += 1
		var next := _age + _TICK
		while _act_at < _acts.size() and _act_stamp(_act_at) <= next + 0.0001:
			_apply_one_act()
		_age = next
		_step_suits(_TICK)
	_past = clampf(target - _age, 0.0, _TICK)


func _sync_act_list() -> void:
	var raw: Variant = ToonNet.latest(_cogdo_channel() + ":acts").get("acts", [])
	if raw is Array:
		_acts = raw


func _act_stamp(index: int) -> float:
	var row: Variant = _acts[index]
	if row is Array and (row as Array).size() > 3:
		return float((row as Array)[3])
	return _age


func _apply_one_act() -> void:
	if _act_at >= _acts.size():
		return
	var row: Variant = _acts[_act_at]
	_act_at += 1
	if not (row is Array):
		return
	var act: Array = row
	if act.size() < 4:
		return
	var op := String(act[0])
	var peer := int(act[1])
	var suit := int(act[2])
	var aim_x := 0.0
	var aim_z := 0.0
	if act.size() > 5:
		aim_x = float(act[4])
		aim_z = float(act[5])
	var aim_h := float(act[6]) if act.size() > 6 else 0.0
	if op == "hit":
		_apply_hit(suit)
	elif op == "memo":
		_apply_memo(peer, suit)
	elif op == "throw":
		_ghost_throw(peer, aim_x, aim_z, aim_h)
	elif op == "gag":
		_show_remote_gag(peer, true)
	elif op == "drink":
		if peer != ToonNet.peer_id():
			_sip(peer, _toon.call("remote_actor", peer) as ToonActor, clampi(int(aim_x), 0, _RULES.small_heal(_stars)))
	elif op == "bump":
		_show_remote_slip(peer, suit)


func _apply_hit(suit_id: int) -> void:
	var index := _suit_index(suit_id)
	if index < 0:
		return
	var suit: Dictionary = _suits[index]
	if float(suit["dying"]) >= 0.0:
		return
	var actor := suit["actor"] as Node3D
	if actor != null:
		_sfx(_SPLAT)
		_splash(actor.global_position)
	suit["hp"] = int(suit["hp"]) - 1
	if int(suit["hp"]) <= 0:
		_defeat(index)
		return
	_sfx(_ANGRY)
	_wound_boss(suit, actor)
	var slot := int(suit["slot"])
	if slot >= 0 and slot < _boss_state.size():
		_boss_state[slot] = 1


## The counter is this toon's own. The score at the end counts everybody's.
func _apply_memo(peer: int, memo_id: int) -> void:
	for index in _drops.size():
		var item: Dictionary = _drops[index]
		if int(item["id"]) != memo_id:
			continue
		(item["node"] as Node3D).queue_free()
		_drops.remove_at(index)
		if peer == ToonNet.peer_id():
			_memos += 1
			_sfx(_PICKUP)
		return


func _suit_index(suit_id: int) -> int:
	for index in _suits.size():
		var suit: Dictionary = _suits[index]
		if int(suit.get("id", -1)) == suit_id:
			return index
	return -1


func _ghost_throw(peer: int, at_x: float, at_z: float, heading: float) -> void:
	if peer == ToonNet.peer_id():
		return
	_show_remote_gag(peer, false)
	_launch(Vector3(at_x, _floor_y, at_z), heading, _BALLOONS[peer % _BALLOONS.size()], false)


func _show_remote_gag(peer: int, hold: bool) -> void:
	if peer == ToonNet.peer_id():
		return
	var old: Variant = _remote_gags.get(peer)
	if is_instance_valid(old):
		if hold:
			return
		(old as Node).queue_free()
	_remote_gags.erase(peer)
	if hold:
		_remote_gags[peer] = _balloon(_BALLOONS[peer % _BALLOONS.size()])


func _mark_pals() -> void:
	var used := 0
	if _toon != null and _toon.has_method("remote_actor") and _root != null:
		var mine := ToonNet.peer_id()
		for rider in _party():
			if used >= _pals.size() or not (rider is Dictionary):
				continue
			var peer := int((rider as Dictionary).get("id", 0))
			if peer == mine:
				continue
			var actor: ToonActor = _toon.call("remote_actor", peer)
			if actor == null or not actor.visible:
				continue
			if actor.global_position.distance_to(_root.global_position) > 120.0:
				continue
			var tile := _tile_of(_root.to_local(actor.global_position))
			var icon := _pals[used]
			var species := actor.species()
			if not _LAFF_HEADS.has(species):
				species = "d"
			icon.texture = _LAFF_HEADS[species] as Texture2D
			icon.modulate = actor.head_color()
			_place_icon(icon, tile, true)
			used += 1
	for index in range(used, _pals.size()):
		_pals[index].visible = false


func _party() -> Array:
	var snap := ToonNet.latest("runs:%d:%s" % [_district, _slug])
	var rows: Variant = snap.get("rows", [])
	if not (rows is Array):
		return []
	for item in rows as Array:
		if not (item is Dictionary):
			continue
		var run: Dictionary = item
		if int(run.get("id", -1)) != _run_id:
			continue
		var toons: Variant = run.get("toons", [])
		if toons is Array:
			return toons as Array
	return []


## Playing alone runs the same server code on this computer.
func _report(op: String, suit: int, x: float, y: float, h: float) -> void:
	if ToonNet.networked():
		ToonNet.cogdo_act(_district, _slug, _run_id, op, suit, x, y, h)
		return
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null:
		runs.call("cogdo_act", _district, _slug, _run_id, ToonNet.peer_id(), op, suit, x, y, h)


func _sfx(path: String, volume: float = 1.0, from: float = 0.0, seconds: float = 0.0) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	add_child(player)
	player.stream = stream
	player.volume_db = linear_to_db(maxf(volume, 0.001))
	player.finished.connect(player.queue_free)
	player.play(from)
	if seconds > 0.0:
		get_tree().create_timer(seconds).timeout.connect(player.queue_free)


## createKapowExplosionTrack. Ten cards, one after another, facing the camera.
func _boom(at: Vector3) -> void:
	if _boom_mats.is_empty():
		var packed := load(_BOOM) as PackedScene
		if packed == null:
			return
		var root := packed.instantiate()
		for index in 10:
			var found := root.find_child("boom%d" % index, true, false) as MeshInstance3D
			var source := found.get_active_material(0) as BaseMaterial3D if found != null else null
			if source == null:
				continue
			var card := StandardMaterial3D.new()
			card.albedo_texture = source.albedo_texture
			# Every frame is one square of the same sheet.
			var marks: PackedVector2Array = found.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			var low := marks[0]
			var high := marks[0]
			for mark in marks:
				low = low.min(mark)
				high = high.max(mark)
			card.uv1_offset = Vector3(low.x, low.y, 0.0)
			card.uv1_scale = Vector3(high.x - low.x, high.y - low.y, 1.0)
			card.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			card.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			card.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			card.cull_mode = BaseMaterial3D.CULL_DISABLED
			_boom_mats.append(card)
		root.free()
	if _boom_mats.is_empty():
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(8.0, 8.0)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = _boom_mats[0]
	_root.add_child(node)
	node.global_position = at
	_booms.append({"node": node, "age": 0.0})


func _tick_booms(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for item in _booms:
		var node := item["node"] as MeshInstance3D
		item["age"] = float(item["age"]) + delta
		var frame := int(float(item["age"]) * 24.0)
		if frame >= _boom_mats.size() + 4:
			node.queue_free()
			continue
		node.material_override = _boom_mats[mini(frame, _boom_mats.size() - 1)]
		kept.append(item)
	_booms = kept


func _hide_cones(node: Node) -> void:
	if node is MeshInstance3D and String(node.name).to_lower().contains("lightcone"):
		var mesh := node as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1.0, 0.92, 0.55, 0.45)
		mesh.material_overlay = mat
	for child in node.get_children():
		_hide_cones(child)


func _exact(node: Node, needle: String) -> Node3D:
	if String(node.name) == needle and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _exact(child, needle)
		if found != null:
			return found
	return null


func _named(node: Node, needle: String) -> Node3D:
	if String(node.name).to_lower().contains(needle) and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _named(child, needle)
		if found != null:
			return found
	return null


func _turn(point: Vector2, degrees: float) -> Vector2:
	var rad := deg_to_rad(degrees)
	var c := cos(rad)
	var s := sin(rad)
	return Vector2(point.x * c - point.y * s, point.x * s + point.y * c)


func _face_suit(actor: Node3D, heading: float) -> void:
	var kept := actor.scale
	actor.rotation_degrees = Vector3(0.0, heading, 0.0)
	actor.scale = kept


func _corner(tx: int, ty: int) -> Vector3:
	return Vector3((float(tx) - float(_origin)) * _CELL, 0.1, -((float(ty) - float(_origin)) * _CELL))


func _corner_panda(tx: int, ty: int) -> Vector2:
	return Vector2((float(tx) - float(_origin)) * _CELL, (float(ty) - float(_origin)) * _CELL)


func _tile_of(local: Vector3) -> Vector2i:
	var tx := int(floor(local.x / _CELL + float(_origin)))
	var ty := int(floor(-local.z / _CELL + float(_origin)))
	return Vector2i(tx, ty)


## The toon's body stands in the street beside the script that drives it.
func _body() -> Node3D:
	if _toon == null or not is_instance_valid(_toon) or _toon.get_parent() == null:
		return null
	return _toon.get_parent().get_node_or_null("Player") as Node3D


func _actor() -> ToonActor:
	if _toon == null or not is_instance_valid(_toon):
		return null
	return _toon.call("battle_actor") as ToonActor
