extends Node
## Corporate Ladder, the Bossbot Field Office's game. Toons climb a tower of four floors. On
## each one a Big Cheese rolls cheese wheels down his ramp and Flunkies push mail carts
## round. A banana peel under his feet beats him and opens the lift, and beating the fourth
## one opens the way out for 60 seconds.
## cog_building.gd drives this the way it drives the Office Maze, with the same functions.
## The numbers, the floors and the shared steps are in field_ladder_rules.gd. Nothing is
## loaded, built or thrown away while the game is going.

const _ART := "res://assets/buildings/field_office/bossbot/"
const _TOWER := _ART + "tower_level.glb"
const _RAMP := _ART + "ramp.glb"
const _LIFT := _ART + "level_lift.glb"
const _WHEEL := _ART + "cheese_wheel.glb"
const _RACK := _ART + "cheese_rack.glb"
const _CART := _ART + "mail_cart.glb"
## How far behind the middle of his cart a Flunky is drawn, so his hands are on its handle.
const _PUSH_BACK := 4.3
const _BOWL := _ART + "fruit_bowl.glb"
const _REST := _ART + "break_room.glb"
const _EXIT := _ART + "tower_exit.glb"
const _CAKE := "res://assets/cog_hq/picnic_cake.glb"
const _BANANA := "res://assets/battle/props/banana.glb"
const _MEMO := "res://assets/buildings/field_office/field_maze_memo.glb"
const _ARROW := "res://assets/buildings/field_office/field_arrow.glb"
const _BOOM := "res://assets/battle/props/explosion.glb"
const _LOSE_BODY := "res://assets/cogs/lose/a.glb"
const _GAME := preload("res://scenes/buildings/field_ladder_rules.gd")
const _CARD := preload("res://scenes/buildings/field_card.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")

const _MUSIC := "res://assets/cog_hq/audio/CHQ_FACT_bg.ogg"
const _RUSH := "res://assets/buildings/cog/audio/encntr_suit_winning_indoor.ogg"
const _ROLL := "res://assets/cog_hq/audio/CHQ_FACT_conveyor_belt.ogg"
const _LET_GO := "res://assets/audio/sfx/tt_s_ara_cmg_cogStomp.ogg"
const _BURST := "res://assets/audio/sfx/ice_crate_bump.ogg"
const _TAKE := "res://assets/audio/sfx/MG_sfx_vine_game_bananas.ogg"
const _TOSS := "res://assets/racing/audio/KART_tossBanana.ogg"
const _SLIP := "res://assets/audio/battle/TL_banana.ogg"
const _SPIN := "res://assets/audio/battle/Cog_Death.ogg"
const _APART := "res://assets/audio/battle/ENC_cogfall_apart.ogg"
const _HIT := "res://assets/audio/sfx/tt_s_ara_cmg_toonHit.ogg"
const _GATE := "res://assets/buildings/cog/audio/elevator_door_open.ogg"
const _LIFTING := "res://assets/cog_hq/audio/CHQ_FACT_elevator_up_down.ogg"
const _DOOR := "res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg"
const _BITE := "res://assets/audio/battle/AA_squirt_glasswater.ogg"
const _PICKUP := "res://assets/audio/sfx/MG_maze_pickup.ogg"
const _WIN := "res://assets/audio/sfx/MG_win.ogg"
const _LOSE := "res://assets/audio/sfx/MG_lose.ogg"
const _SOUNDS: Array[String] = [_ROLL, _LET_GO, _BURST, _TAKE, _TOSS, _SLIP, _SPIN, _APART, _HIT, _GATE, _LIFTING, _DOOR, _BITE, _PICKUP, _WIN, _LOSE]
const _VOICES := 8

const _TICK := 0.05
const _INTRO_TIME := 24.0
const _ALERT := 60.0
const _EXIT_TIME := 60.0
const _PERFECT := 90.0
const _MAX_TIME := 210.0
const _RUN := 11.2
const _HOP := 15.0
const _GRAVITY := 33.0
const _BOWL_REACH := 3.6
const _THROW := 14.0
const _AIM := 25.0
const _AIM_FAR := 20.0
const _SLIP_TIME := 2.25
const _HURT_WAIT := 2.0
const _ARRIVE_SAFE := 3.0
const _PUSH_OUT := 8.0
## How near a Toon can get to a Big Cheese.
const _BOSS_WIDE := 2.8
const _EXIT_AT := Vector2(0.0, -40.0)
const _EXIT_REACH := 4.5
const _CAKE_REACH := 4.5
const _HEAL_INK := Color(0.0, 0.9, 0.0)
const _RIDE_FOV := 52.0
const _FOV := 40.2
const _NEAR := 1.0
const _REACH := 52.0
const _REACH_UP := 62.0
const _DOOR_TIME := 1.5
## After the last Big Cheese falls, a lift leaves this long after someone steps on.
const _EXPRESS_WAIT := 0.8
const _EXPRESS_FLOOR := 1.2
const _STUCK := 4.0
## His fall: down on the peel first, then the battle's own ending from its last spins on.
const _FALL_LOSE := 0.7
const _LOSE_FROM := 4.0
const _LOSE_BOOM := 5.4
const _LOSE_RATE := 1.4
const _BITS := 8
const _BIT_SETS := 4
## Pictures for walls and carpets, and where a few things are in the tower's own picture.
const _SKINS: Dictionary[String, String] = {
	"carpet": "res://assets/catalog/surfaces/flooring_carpetA_neutral.png",
	"parquet": "res://assets/catalog/surfaces/floor_woodtile_neutral.png",
	"tile": "res://assets/catalog/surfaces/flooring_tile_neutral.png",
	"stone": "res://assets/cog_hq/lawbot_da_lobby_2.png",
	"grass": "res://assets/cog_hq/new_rooms/mowed_grass.png",
	"lawn": "res://assets/racing/tex/grass_dark.png",
	"marble": "res://assets/tunnels/marble.png",
	"planks": "res://assets/tunnels/planks.png",
	"leaves": "res://assets/tunnels/leaves.png",
	"plain": "",
}
const _AT_PANEL := Rect2(466.0, 465.0, 76.0, 97.0)
const _AT_DARK := Rect2(8.0, 392.0, 40.0, 166.0)
const _AT_COPPER := Rect2(283.0, 350.0, 15.0, 205.0)
const _AT_GOLD := Rect2(872.0, 50.0, 24.0, 28.0)
const _AT_PALE := Rect2(320.0, 655.0, 130.0, 125.0)

const _INTRO: PackedStringArray = [
	"Toon Resistance here! This is a %s Field Office!\nFour Big Cheeses run this tower, one on every floor,\nand they've filed away all our Jokes!",
	"It's time to climb the Corporate Ladder!\nEach one rolls cheese wheels down his ramp.\nStep aside, or hide behind walls and furniture!",
	"Grab a banana from a fruit bowl, run up the ramp,\nand press %s to throw the peel at his feet.\nWhen the Big Cheese slips, the lift is yours!",
]
const _MORE: PackedStringArray = ["", "He's slipping! One more peel!", "He's slipping! Two more peels!", "He's slipping! Three more peels!"]


## Collects boxes and flat pieces that need no picture into one mesh.
class Brush:
	var tool := SurfaceTool.new()
	var used := false

	func _init() -> void:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color) -> void:
		used = true
		var spots: Array[Vector3] = [a, b, c, d]
		for index: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(ink)
			tool.add_vertex(spots[index])

	## Its top is lightest and its far side darkest, like the painted models.
	func box(low: Vector3, high: Vector3, ink: Color, top: Color = Color(0, 0, 0, 0)) -> void:
		var cap := top if top.a > 0.0 else ink.lightened(0.12)
		quad(Vector3(low.x, high.y, low.z), Vector3(high.x, high.y, low.z), high, Vector3(low.x, high.y, high.z), cap)
		quad(Vector3(low.x, high.y, high.z), high, Vector3(high.x, low.y, high.z), Vector3(low.x, low.y, high.z), ink)
		quad(Vector3(high.x, high.y, low.z), Vector3(low.x, high.y, low.z), low, Vector3(high.x, low.y, low.z), ink.darkened(0.3))
		quad(Vector3(low.x, high.y, low.z), Vector3(low.x, high.y, high.z), Vector3(low.x, low.y, high.z), low, ink.darkened(0.16))
		quad(high, Vector3(high.x, high.y, low.z), Vector3(high.x, low.y, low.z), Vector3(high.x, low.y, high.z), ink.darkened(0.16))

	func ball(middle: Vector3, reach: float, ink: Color) -> void:
		for ring: int in 6:
			for part: int in 12:
				var corners: Array[Vector3] = []
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var up := PI * float(ring + corner.y) / 6.0
					var turn := TAU * float(part + corner.x) / 12.0
					corners.append(middle + Vector3(sin(up) * cos(turn), cos(up), sin(up) * sin(turn)) * reach)
				var lit := 1.12 - 0.13 * float(ring) + (0.05 if (ring + part) % 2 == 0 else -0.05)
				quad(corners[0], corners[1], corners[2], corners[3], Color(ink.r * lit, ink.g * lit, ink.b * lit))

	func add_to(mesh: ArrayMesh, paint: Material) -> void:
		if used:
			tool.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, paint)


## Builds walls from flat pieces of a few pictures. `low` and `high` are the wall at hand.
class Paint:
	var tools: Dictionary[String, SurfaceTool] = {}
	var low := Vector3.ZERO
	var high := Vector3.ZERO

	## A corner, two edges, and which piece of the picture it shows. It faces a cross b. The
	## top is lightest and the far side darkest, like the painted models.
	func quad(key: String, from: Vector3, a: Vector3, b: Vector3, patch: Rect2, ink: Color) -> void:
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
			tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		var tool := tools[key]
		var out := a.cross(b).normalized()
		var lit := 1.12 if out.y > 0.5 else (1.0 if out.z > 0.5 else (0.62 if out.z < -0.5 else 0.8))
		for mark: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
			tool.set_normal(out)
			tool.set_color(Color(ink.r * lit, ink.g * lit, ink.b * lit, ink.a))
			tool.set_uv(patch.position + patch.size * Vector2(mark.x, 1.0 - mark.y))
			tool.add_vertex(from + a * mark.x + b * mark.y)

	## A box by its low corner. With `again` over 0 the picture repeats every so many units.
	func slab(key: String, at: Vector3, size: Vector3, patch: Rect2, ink: Color, again: float = 0.0) -> void:
		var x := Vector3(size.x, 0.0, 0.0)
		var y := Vector3(0.0, size.y, 0.0)
		var z := Vector3(0.0, 0.0, size.z)
		var front := _piece(at, patch, size.x, size.y, again)
		var side := _piece(at, patch, size.z, size.y, again)
		quad(key, at + z, x, y, front, ink)
		quad(key, at + x, -x, y, front, ink)
		quad(key, at + x + z, -z, y, side, ink)
		quad(key, at, z, y, side, ink)
		quad(key, at + y + z, x, -z, _piece(at, patch, size.x, size.z, again), ink)

	func _piece(at: Vector3, patch: Rect2, wide: float, tall: float, again: float) -> Rect2:
		if again > 0.0:
			return Rect2(at.x / again, at.z / again, wide / again, tall / again)
		return Rect2(patch.position / 1024.0, patch.size / 1024.0)

	## A band all the way round the wall that stands `out` from it.
	func cap(foot: float, tall: float, out: float, patch: Rect2, ink: Color, key: String = "atlas", again: float = 0.0) -> void:
		slab(key, Vector3(low.x - out, foot, low.z - out), Vector3(high.x - low.x + out * 2.0, tall, high.z - low.z + out * 2.0), patch, ink, again)

	func pieces(each: float) -> int:
		return maxi(1, roundi(maxf(high.x - low.x, high.z - low.z) / each))

	## One piece of a long face, seen from outside, from left to right.
	func across(each: float, side: float) -> Vector3:
		var way := Vector3(high.x - low.x, 0.0, 0.0) if high.x - low.x >= high.z - low.z else Vector3(0.0, 0.0, low.z - high.z)
		return way * side / float(pieces(each))

	func corner(each: float, side: float, piece: int) -> Vector3:
		var step := across(each, side)
		var out := step.cross(Vector3.UP).normalized()
		var middle := (low + high) * 0.5
		var thin := minf(high.x - low.x, high.z - low.z) * 0.5
		return Vector3(middle.x, 0.0, middle.z) - step * float(pieces(each)) * 0.5 + out * thin + step * float(piece)

	func faces(each: float, foot: float, tall: float, patch: Rect2, ink: Color, other: Color = Color(0, 0, 0, 0)) -> void:
		for side: float in [1.0, -1.0]:
			for piece: int in pieces(each):
				quad("atlas", corner(each, side, piece) + Vector3(0.0, foot, 0.0), across(each, side), Vector3(0.0, tall, 0.0), Rect2(patch.position / 1024.0, patch.size / 1024.0), other if other.a > 0.0 and piece % 2 == 1 else ink)


## What belongs to one floor of the tower. Only the floor this Toon is on is drawn.
class Floor:
	var node: Node3D
	var cover: MeshInstance3D
	var cage: Node3D
	var gate: Node3D
	var gate_rest := 0.0
	var top_cage: Node3D
	var cake: Node3D
	var tag: Label3D
	var eaten := false


class CartLook:
	var node: Node3D
	var wheels: Array[Node3D] = []
	var man: StreetCog
	var at := Vector2.ZERO
	var man_at := Vector2.ZERO
	var way := Vector2.RIGHT


class Joke:
	var node: Node3D
	var level := 0
	var from := Vector3.ZERO
	var at := Vector3.ZERO
	var age := -1.0
	var asked := false


class Boom:
	var node: MeshInstance3D
	var age := -1.0


class Burst:
	var at := Vector3.ZERO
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
var _layout := 1
var _party_size := 1
var _need_now := 0
var _seat := 0
var _seed := 1
var _toon: Node
var _card: Node
var _hud: Hud
var _root: Node3D
var _steps: Array[Callable] = []
var _plans: Array[_GAME.Plan] = []
var _sim: _GAME.Sim
var _acts: Array = []
var _act_at := 0
var _now := -1.0
## How far this frame is between the last two steps, 0 to 1, and behind the server's clock.
var _part := 0.0
var _behind := 0.0
var _opened_at := -1.0
var _alerted := false
var _hints: Dictionary[String, bool] = {}
## The floor this Toon is on, the place on it, and whether that is on the ramp or landing.
var _level := 0
var _spot := Vector2.ZERO
var _up := false
var _high := 0.0
var _rise := 0.0
var _heading := 0.0
var _speed := 0.0
var _slip := 0.0
var _hurt := 0.0
var _jump_was := true
var _hold := false
var _ask_wait := 0.0
var _bowl_wait := 0.0
## A ride on the lift: how long it has gone on, how long it takes, where to, and whether the
## floors have been swapped. `_walk_out` is the few steps off it at the top.
var _riding := false
var _ride_age := 0.0
var _ride_level := 0
var _ride_time := 2.5
var _ride_to := 0
var _ride_swapped := false
var _ride_from := Vector2.ZERO
var _walk_out := 0.0
var _board_wait := 0.0
var _cage_high := 0.0
var _memos := 0
var _shake := 0.0
var _near_was := 0.05
var _intro_phase := -1
var _intro_from := Vector3.ZERO
var _intro_basis := Basis.IDENTITY
var _intro_beat := 0
var _intro_line := Vector2.ZERO
var _look_at := Vector3.ZERO
var _look_far := _REACH
## 1 when the camera looks up the ramp, and how quickly it follows the Toon.
var _climb := 0.0
var _follow := 14.0
var _stage: Node3D
var _floors: Array[Floor] = []
var _boss: StreetCog
var _boss_suit: Node3D
var _boss_lose: Node3D
var _boss_tag: Label3D
var _boss_ball: Node3D
var _boss_h := 180.0
var _boss_boomed := [false, false, false, false]
var _carts: Array[CartLook] = []
var _wheels: Array[Node3D] = []
var _peels: Array[Node3D] = []
var _peel_from: Dictionary[int, Vector3] = {}
var _in_hand: Array[Node3D] = []
var _hands: Dictionary[int, Node3D] = {}
var _jokes: Array[Joke] = []
var _booms: Array[Boom] = []
var _boom_mats: Array[Material] = []
var _bursts: Array[Burst] = []
var _bits: MultiMesh
var _doors: Array[Node3D] = []
var _lid: Node3D
var _tower_mats: Array[Material] = []
var _shell: ArrayMesh
var _shell_lid: ArrayMesh
var _panel_mesh: Mesh
var _cover_mesh: Mesh
var _baked: Dictionary[String, ArrayMesh] = {}
var _offsets: Dictionary[String, Transform3D] = {}
var _ink: StandardMaterial3D
var _skins: Dictionary[String, Material] = {}
var _pointer: Node3D
var _bowl_arrow: Node3D
var _voices: Array[AudioStreamPlayer] = []
var _cut: Array[float] = []
var _voice_at := 0
var _loop: AudioStreamPlayer
var _streams: Dictionary[String, AudioStream] = {}
var _peers := PackedInt32Array()
var _pals: Array[ToonActor] = []
var _standing := PackedInt32Array()
var _hidden: Dictionary[int, bool] = {}
var _party_wait := 0.0
var _map_wait := 0.0
var _faces_done: Array[bool] = [false, false, false, false]


func _ready() -> void:
	# Lower priorities run first. The street camera is 0, so this aims after it.
	process_priority = 20


func busy() -> bool:
	return _live


## Every model and picture the tower needs, for whoever wants to read them ahead of time.
static func files(_layout_wanted: int = 1) -> PackedStringArray:
	var found := PackedStringArray([_TOWER, _RAMP, _LIFT, _WHEEL, _RACK, _CART, _BOWL, _REST, _EXIT, _CAKE, _BANANA, _MEMO, _ARROW, _BOOM, _LOSE_BODY])
	found.append_array(PackedStringArray(["res://assets/cogs/suits/tbc.glb", "res://assets/cogs/suits/f.glb"]))
	for kind: Variant in (_GAME.book().get("kinds", {}) as Dictionary).values():
		var path := String((kind as Array)[0])
		if path != "" and not found.has("res://assets/" + path):
			found.append("res://assets/" + path)
	for path: String in _SKINS.values():
		if path != "":
			found.append(path)
	found.append_array(Hud.files())
	found.append_array(_CARD.files())
	return found


## Where the elevator's doors stand, from the middle of the first floor.
static func elevator_frame() -> Transform3D:
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3(0.0, 0.0, 44.8))


func prepare(run: Dictionary, origin: Vector3, card: Node = null) -> void:
	if _live and _run_id == int(run.get("id", -1)):
		return
	clear()
	_live = true
	_run_id = int(run.get("id", -1))
	_district = int(run.get("district", 0))
	_slug = String(run.get("slug", ""))
	_stars = clampi(int(run.get("office_stars", 1)), 1, _RULES.MAX_STARS)
	_layout = _GAME.layout_of(run)
	_seed = maxi(int(run.get("maze_seed", 1)), 1)
	_party_size = _RULES.maze_team(run)
	_card = card
	_root = Node3D.new()
	_root.name = "FieldLadder"
	_root.position = origin
	add_child(_root)
	# All of it in one frame would freeze the elevator ride, so _process does a little each frame.
	_steps = [_read_plans]


## What has to be built depends on the layout, so the rest of the list is made here.
func _read_plans() -> void:
	_plans = _GAME.floors(_layout)
	_steps = [_build_mats, _split_tower, _split_lid]
	for level: int in _GAME.FLOORS:
		_steps.append(_build_floor.bind(level))
		_steps.append(_build_lifts.bind(level))
		_steps.append(_build_break.bind(level))
	var kinds: Array[String] = []
	for plan: _GAME.Plan in _plans:
		for prop: Array in plan.props:
			if not kinds.has(String(prop[0])):
				kinds.append(String(prop[0]))
	for kind: String in kinds:
		_steps.append(_bake.bind(kind))
	for level: int in _GAME.FLOORS:
		_steps.append(_build_props.bind(level))
		_steps.append(_build_walls.bind(level))
		_steps.append(_plans[level].make_grid)
	_steps.append_array([_build_exit, _build_wheels, _build_peels, _build_bits, _build_booms, _build_jokes, _build_arrows, _build_boss, _build_boss_fall])
	for index: int in 2:
		_steps.append(_build_cart.bind(index))
	for key: String in ["reach", "throw-object", "slip-forward"]:
		_steps.append(_warm_clip.bind(true, key))
	_steps.append(_warm_clip.bind(false, "slip-forward"))
	_steps.append(_build_voices)
	for path: String in _SOUNDS:
		_steps.append(_build_sound.bind(path))
	for level: int in _GAME.FLOORS:
		_steps.append(_warm_floor.bind(level))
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
	_read_party(delta)
	_catch_up(_now - _INTRO_TIME)
	_read_need(run)
	_refresh_hold()
	if over and not _sad:
		_end_game(run)
	elif not _left and not _sad:
		if _riding or _walk_out > 0.0:
			_ride(delta)
		else:
			_walk(delta)
			_touch_things()
		_reach_exit()
	elif not _sad:
		_speed = 0.0
		_toon.call("walk_held", 0.0, delta)
	_hide_pals()
	_draw_boss(delta)
	_draw_carts(delta)
	_draw_wheels()
	_draw_peels()
	_draw_lift(delta)
	_draw_bits(delta)
	_draw_booms(delta)
	_draw_door()
	_draw_jokes(delta)
	_draw_cakes()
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
	_sim = _GAME.Sim.new()
	_sim.tell = _hear
	_sim.begin(_seed, _stars, _party_size, _plans)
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


## The Toons stand in a row by the elevator and the Big Cheese gets to work.
func _begin_game() -> void:
	_begun = true
	if _card != null:
		_card.call("quiet")
	# The elevator has shut by now, and it stands between the camera and the floor's south edge.
	_show_car(false)
	_show_level(0)
	for wheel: Node3D in _wheels:
		wheel.visible = false
	for peel: Node3D in _peels:
		peel.visible = false
	_spot = _plans[0].arrive + Vector2((float(_seat) - float(_party_size - 1) * 0.5) * 4.0, 0.0)
	_up = false
	_high = 0.0
	_heading = 0.0
	_look_at = _anchor()
	_look_far = _REACH
	_hurt = _ARRIVE_SAFE
	_place()
	_hud.visible = true
	_hint("find", "Grab a banana from a fruit bowl!", 0.0)


## Which floor is drawn, and everything on it that moves.
func _show_level(level: int) -> void:
	_level = level
	for index: int in _floors.size():
		_floors[index].node.visible = index == level
	_lid.visible = false
	_stage.transform = _frame(level)
	_floors[level].cover.visible = true
	_cage_high = 0.0
	if _hud != null:
		_hud.show_plan(_plans[level])
	for burst: Burst in _bursts:
		burst.age = -1.0
	for boom: Boom in _booms:
		boom.age = -1.0
		boom.node.visible = false
	_boss_h = 180.0


func _show_car(shown: bool) -> void:
	var host := get_parent()
	var car: Variant = host.get("_car") if host != null else null
	if is_instance_valid(car) and car is Node3D:
		(car as Node3D).visible = shown


func _reach_exit() -> void:
	if _level < _GAME.FLOORS - 1 or _up or _riding:
		return
	var far := _spot.distance_to(_EXIT_AT)
	if not _sim.opened():
		if far < _EXIT_REACH + 1.5:
			_hint("shut", "Trip the last Big Cheese to open the doors!", 3.0)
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
	_end_ride()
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
	return clampf(float(memos) / float(_GAME.most_jokes(_stars)) * 0.7 + on_time * 0.5, 0.0, 1.0)


## The top floor's battle reads Laff from the visit, not from this Toon.
func _report_laff(loadout: ToonLoadout) -> void:
	_report("laff", loadout.hp, float(loadout.max_hp), 0.0, 0.0)


func clear() -> void:
	if _playing:
		_show_car(true)
		for index: int in _pals.size():
			_unhide(_peers[index], _pals[index])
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
	_layout = 1
	_party_size = 1
	_need_now = 0
	_seat = 0
	_card = null
	_hud = null
	_root = null
	_steps.clear()
	_plans.clear()
	_sim = null
	_acts = []
	_act_at = 0
	_now = -1.0
	_part = 0.0
	_behind = 0.0
	_opened_at = -1.0
	_alerted = false
	_hints.clear()
	_level = 0
	_up = false
	_high = 0.0
	_rise = 0.0
	_speed = 0.0
	_slip = 0.0
	_hurt = 0.0
	_jump_was = true
	_hold = false
	_ask_wait = 0.0
	_riding = false
	_walk_out = 0.0
	_board_wait = 0.0
	_cage_high = 0.0
	_memos = 0
	_shake = 0.0
	_intro_phase = -1
	_intro_beat = 0
	_look_far = _REACH
	_climb = 0.0
	_follow = 14.0
	_bowl_wait = 0.0
	_stage = null
	_floors.clear()
	_boss = null
	_boss_suit = null
	_boss_lose = null
	_boss_tag = null
	_boss_ball = null
	_boss_boomed = [false, false, false, false]
	_carts.clear()
	_wheels.clear()
	_peels.clear()
	_peel_from.clear()
	_in_hand.clear()
	_hands.clear()
	_jokes.clear()
	_booms.clear()
	_boom_mats.clear()
	_bursts.clear()
	_bits = null
	_doors.clear()
	_lid = null
	_tower_mats.clear()
	_shell = null
	_shell_lid = null
	_panel_mesh = null
	_cover_mesh = null
	_baked.clear()
	_offsets.clear()
	_skins.clear()
	_pointer = null
	_bowl_arrow = null
	_voices.clear()
	_cut.clear()
	_voice_at = 0
	_loop = null
	_streams.clear()
	_peers.clear()
	_pals.clear()
	_standing.clear()
	_hidden.clear()
	_party_wait = 0.0
	_map_wait = 0.0
	_faces_done = [false, false, false, false]
	for child: Node in get_children():
		child.queue_free()


# ---- Building the tower ----


## Every second floor is turned half round.
func _frame(level: int) -> Transform3D:
	var turned := level % 2 == 1
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)) if turned else Basis.IDENTITY, Vector3(0.0, _GAME.TALL * float(level), 0.0))


func _build_mats() -> void:
	_ink = StandardMaterial3D.new()
	_ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink.vertex_color_use_as_albedo = true
	_ink.vertex_color_is_srgb = true
	_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stage = Node3D.new()
	_root.add_child(_stage)
	for level: int in _GAME.FLOORS:
		var made := Floor.new()
		made.node = Node3D.new()
		made.node.transform = _frame(level)
		_root.add_child(made.node)
		_floors.append(made)


func _glow(ink: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = ink
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return made


func _scene(path: String) -> Node3D:
	return (load(path) as PackedScene).instantiate() as Node3D


func _put(parent: Node3D, path: String, at: Vector3, turn: float = 0.0) -> Node3D:
	var made := _scene(path)
	made.position = at
	made.rotation_degrees.y = turn
	parent.add_child(made)
	return made


func _show_mesh(parent: Node3D, mesh: Mesh, paint: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	if paint != null:
		made.material_override = paint
	made.position = at
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made


## The camera looks in from above and from the south. So the room is cut in two: what is
## always drawn, and a lid (the ceiling and the near wall) that is only there at the start.
## The rail round the hole in the floor is left out, because that is where Toons arrive.
func _split_tower() -> void:
	var made := _scene(_TOWER)
	var tower := made.find_child("tower_level", true, false) as MeshInstance3D
	var panel := made.find_child("back_panel", true, false) as MeshInstance3D
	var cover := made.find_child("floor_cover", true, false) as MeshInstance3D
	_tower_mats = [tower.get_active_material(0), panel.get_active_material(0), cover.get_active_material(0)]
	_panel_mesh = panel.mesh
	_cover_mesh = cover.mesh
	_shell = _cut_tower(tower.mesh, false)
	_shell_lid = ArrayMesh.new()
	_shell_lid.set_meta("from", tower.mesh)
	made.free()


func _split_lid() -> void:
	_shell_lid = _cut_tower(_shell_lid.get_meta("from") as Mesh, true)


func _cut_tower(mesh: Mesh, lid: bool) -> ArrayMesh:
	var parts := mesh.surface_get_arrays(0)
	var spots: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = parts[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for index: int in range(0, order.size(), 3):
		var a := spots[order[index]]
		var b := spots[order[index + 1]]
		var c := spots[order[index + 2]]
		var middle := (a + b + c) / 3.0
		if middle.y > 0.05 and middle.y < 4.4 and middle.x > 26.0 and (absf(middle.z) < 0.7 or (middle.x < 27.8 and middle.z > -1.0 and middle.z < 37.0)):
			continue
		var above := minf(a.y, minf(b.y, c.y)) > 21.0 or (middle.z > 43.2 and middle.y > 0.05)
		if above == lid:
			keep.append(order[index])
			keep.append(order[index + 1])
			keep.append(order[index + 2])
	parts[Mesh.ARRAY_INDEX] = keep
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return made


func _build_floor(level: int) -> void:
	var made := _floors[level]
	_show_mesh(made.node, _shell, _tower_mats[0])
	made.cover = _show_mesh(made.node, _cover_mesh, _tower_mats[2])
	if level < _GAME.FLOORS - 1:
		_show_mesh(made.node, _panel_mesh, _tower_mats[1])
	if level == 0:
		_lid = Node3D.new()
		made.node.add_child(_lid)
		_show_mesh(_lid, _shell_lid, _tower_mats[0])
	# The landing is made from the tower's own floor cover and three of its door panels.
	_show_mesh(made.node, _cover_mesh, _tower_mats[2], Vector3(-72.0, _GAME.DECK, -36.0))
	var face := _panel_mesh.get_aabb().end.z
	for side: Vector3 in [Vector3(-36.0, 0.0, 0.0), Vector3(-27.0, 90.0, -9.0), Vector3(-27.0, 90.0, -27.0)]:
		var turn := Basis(Vector3.UP, deg_to_rad(side.y))
		var panel := _show_mesh(made.node, _panel_mesh, _tower_mats[1])
		panel.transform = Transform3D(turn, Vector3(side.x, 0.0, side.z)) * Transform3D(Basis.from_scale(Vector3(1.0, _GAME.DECK / 14.0, 1.0)), Vector3(0.0, 0.0, -face))
	var brush := Brush.new()
	var copper := Color(0.66, 0.34, 0.17)
	brush.box(Vector3(-27.55, 14.15, -36.0), Vector3(-27.05, 14.65, 0.0), copper)
	for post: int in 8:
		brush.box(Vector3(-27.48, 12.0, -35.2 + 5.0 * float(post)), Vector3(-27.12, 14.2, -34.8 + 5.0 * float(post)), copper)
	# A flat trim over the gap the rail leaves.
	var trim := Color("7d4a28")
	brush.box(Vector3(26.5, 0.0, -0.5), Vector3(27.5, 0.035, 36.5), trim, trim)
	brush.box(Vector3(27.0, 0.0, -0.5), Vector3(45.0, 0.034, 0.5), trim, trim)
	brush.box(Vector3(27.0, 0.0, 35.5), Vector3(45.0, 0.034, 36.5), trim, trim)
	var rail := ArrayMesh.new()
	brush.add_to(rail, _ink)
	_show_mesh(made.node, rail, null)
	_put(made.node, _RAMP, Vector3(_GAME.RAMP_X, 0.0, 32.0))
	_put(made.node, _RACK, Vector3(_GAME.RAMP_X, _GAME.DECK, -32.6))
	for bowl: Vector2 in _plans[level].bowls:
		_put(made.node, _BOWL, Vector3(bowl.x, 0.0, bowl.y))


func _build_lifts(level: int) -> void:
	var made := _floors[level]
	if level < _GAME.FLOORS - 1:
		made.cage = _put(made.node, _LIFT, Vector3(_GAME.LIFT.x, _GAME.DECK, _GAME.LIFT.y))
		made.gate = made.cage.find_child("gate", true, false) as Node3D
		made.gate_rest = made.gate.position.y
	if level > 0:
		made.top_cage = _put(made.node, _LIFT, Vector3(_GAME.LIFT_TOP.x, 0.0, _GAME.LIFT_TOP.y), 180.0)
		(made.top_cage.find_child("gate", true, false) as Node3D).visible = false


func _build_break(level: int) -> void:
	var made := _floors[level]
	var plan := _plans[level]
	_put(made.node, _REST, Vector3(plan.rest.x, 0.0, plan.rest.y))
	if not _baked.has("cake"):
		_baked["cake"] = _joined(_scene(_CAKE), "", Basis(Vector3.RIGHT, -PI * 0.5))
	var at := plan.cake()
	var stand := ArrayMesh.new()
	var brush := Brush.new()
	brush.box(Vector3(-0.5, 0.0, -0.5), Vector3(0.5, 0.82, 0.5), Color(0.62, 0.33, 0.17))
	for part: int in 24:
		var from := Vector2.from_angle(TAU * float(part) / 24.0) * 2.1
		var to := Vector2.from_angle(TAU * float(part + 1) / 24.0) * 2.1
		brush.quad(Vector3(0.0, 0.88, 0.0), Vector3(from.x, 0.88, from.y), Vector3(to.x, 0.88, to.y), Vector3(0.0, 0.88, 0.0), Color(0.95, 0.9, 0.8))
	brush.add_to(stand, _ink)
	_show_mesh(made.node, stand, null, Vector3(at.x, 0.0, at.y))
	made.cake = _show_mesh(made.node, _baked["cake"], null, Vector3(at.x, 0.9, at.y))
	made.cake.scale = Vector3.ONE * 2.4
	made.tag = _sign(made.node, "+%d" % _RULES.small_heal(_stars), _HEAL_INK, Color(0.0, 0.25, 0.0), 0.03)
	made.tag.position = Vector3(at.x, 5.4, at.y)
	made.tag.visible = false


func _sign(parent: Node3D, text: String, ink: Color, edge: Color, size: float) -> Label3D:
	var made := Label3D.new()
	made.text = text
	made.font = ToonGui.sign_font()
	made.font_size = 64
	made.pixel_size = size
	made.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	made.modulate = ink
	made.outline_size = 16
	made.outline_modulate = edge
	parent.add_child(made)
	return made


## One mesh for a whole model, or for one part of it, with a surface for each different
## paint, so that a table of a hundred pieces is not a hundred things to draw.
func _joined(source: Node3D, only: String, turn: Basis) -> ArrayMesh:
	var tools: Dictionary[String, SurfaceTool] = {}
	var paints: Dictionary[String, Material] = {}
	var parts := source.find_children("*", "MeshInstance3D", true, false)
	if source is MeshInstance3D:
		parts.append(source)
	for item: Node in parts:
		var part := item as MeshInstance3D
		if (only != "" and String(part.name) != only) or not part.visible or part.mesh == null:
			continue
		var place := Transform3D.IDENTITY
		var up: Node = part
		while up is Node3D and up != source.get_parent():
			place = (up as Node3D).transform * place
			up = up.get_parent()
		for surface: int in part.mesh.get_surface_count():
			var paint := part.get_active_material(surface)
			var key := str(paint.get_instance_id()) if paint != null else ""
			if paint is BaseMaterial3D:
				var base := paint as BaseMaterial3D
				key = "%s %s %d %d" % [base.albedo_texture.get_rid() if base.albedo_texture != null else RID(), base.albedo_color, base.transparency, base.cull_mode]
			if not tools.has(key):
				tools[key] = SurfaceTool.new()
				tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
				paints[key] = paint
			tools[key].append_from(part.mesh, surface, Transform3D(turn, Vector3.ZERO) * place)
	var made := ArrayMesh.new()
	for key: String in tools:
		tools[key].commit(made)
		made.surface_set_material(made.get_surface_count() - 1, paints[key])
	source.free()
	return made


func _bake(kind: String) -> void:
	var row: Array = (_GAME.book().get("kinds", {}) as Dictionary).get(kind, [])
	if row.is_empty():
		return
	var path := String(row[0])
	var part := String(row[1])
	if path == "":
		_bake_made(kind, part)
		return
	# The banquet table was made with Z up.
	var turn := Basis(Vector3.RIGHT, -PI * 0.5) if path.ends_with("banquet_table.glb") else Basis.IDENTITY
	var mesh := _joined(_scene("res://assets/" + path), part, turn)
	_baked[kind] = mesh
	# A prop is put down by the middle of its own box and its lowest point.
	var box := mesh.get_aabb()
	_offsets[kind] = Transform3D(Basis.from_scale(Vector3.ONE * float(row[2])), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(box.get_center().x, box.position.y, box.get_center().z))


## The few things that no model exists for: rugs, a putting green, a clipped bush, a flag.
func _bake_made(kind: String, part: String) -> void:
	if part == "letters":
		return
	var brush := Brush.new()
	if part.begins_with("disc:"):
		var ink := Color(part.trim_prefix("disc:"))
		var rings: Array = [[7.0, ink.darkened(0.25)], [6.3, ink]]
		if kind == "green":
			rings.append([0.7, Color(0.1, 0.1, 0.1), Vector2(3.0, -3.0)])
		else:
			rings.append_array([[4.6, Color("c08a3e")], [4.2, ink]])
		for index: int in rings.size():
			var middle: Vector2 = rings[index][2] if (rings[index] as Array).size() > 2 else Vector2.ZERO
			var high := 0.08 + 0.02 * float(index)
			for slice: int in 40:
				var from := middle + Vector2.from_angle(TAU * float(slice) / 40.0) * float(rings[index][0])
				var to := middle + Vector2.from_angle(TAU * float(slice + 1) / 40.0) * float(rings[index][0])
				var hub := Vector3(middle.x, high, middle.y)
				brush.quad(hub, Vector3(from.x, high, from.y), Vector3(to.x, high, to.y), hub, rings[index][1])
	elif part == "topiary":
		brush.box(Vector3(-1.0, 0.0, -1.0), Vector3(1.0, 1.3, 1.0), Color("b5602c"), Color("4a2c18"))
		brush.box(Vector3(-0.18, 1.3, -0.18), Vector3(0.18, 4.0, 0.18), Color("6b4526"))
		brush.ball(Vector3(0.0, 2.5, 0.0), 1.2, Color("2f8f3a"))
		brush.ball(Vector3(0.0, 4.5, 0.0), 1.05, Color("35a043"))
	else:
		brush.box(Vector3(-0.1, 0.0, -0.1), Vector3(0.1, 7.0, 0.1), Color("e8e2d0"))
		brush.box(Vector3(0.1, 4.9, -0.05), Vector3(2.6, 6.8, 0.05), Color("c62828"))
	var mesh := ArrayMesh.new()
	brush.add_to(mesh, _ink)
	_baked[kind] = mesh
	_offsets[kind] = Transform3D.IDENTITY


## Every kind of prop on a floor is drawn in one go.
func _build_props(level: int) -> void:
	var plan := _plans[level]
	var places: Dictionary[String, Array] = {}
	for prop: Array in plan.props:
		var kind := String(prop[0])
		if kind == "letters":
			_build_letters(level)
			continue
		if not _baked.has(kind):
			continue
		if not places.has(kind):
			places[kind] = []
		places[kind].append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(prop[3]))), Vector3(float(prop[1]), float(prop[4]) if prop.size() > 4 else 0.0, float(prop[2]))) * _offsets[kind])
	for kind: String in places:
		_many(_floors[level].node, _baked[kind], places[kind])


func _many(parent: Node3D, mesh: Mesh, places: Array) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = mesh
	made.instance_count = places.size()
	for index: int in places.size():
		made.set_instance_transform(index, places[index])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = made
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shown)
	return made


## Loose post that has fallen off the desks and carts.
func _build_letters(level: int) -> void:
	var near := PackedVector2Array()
	for prop: Array in _plans[level].props:
		if String(prop[0]) in ["desk", "parked", "cabinet", "boxes"]:
			near.append(Vector2(float(prop[1]), float(prop[2])))
	if near.is_empty():
		return
	var roll := RandomNumberGenerator.new()
	roll.seed = 7
	var brush := Brush.new()
	var inks: Array[Color] = [Color("f4efe0"), Color("e9e2cc"), Color("f0b8c0")]
	for index: int in 44:
		var at := near[index % near.size()] + Vector2(roll.randfn(0.0, 4.5), roll.randfn(0.0, 4.0))
		if at.x < -26.0 or absf(at.x) > 43.5 or absf(at.y) > 43.5:
			continue
		var along := Vector2.from_angle(roll.randf() * TAU) * 0.62
		var across := along.orthogonal() * 0.68
		var high := 0.06 + 0.001 * float(index)
		var corners: Array[Vector3] = []
		for corner: Vector2 in [at - along - across, at + along - across, at + along + across, at - along + across]:
			corners.append(Vector3(corner.x, high, corner.y))
		brush.quad(corners[0], corners[1], corners[2], corners[3], inks[index % 3])
	var mesh := ArrayMesh.new()
	brush.add_to(mesh, _ink)
	_show_mesh(_floors[level].node, mesh, null)


# ---- Inside walls and carpets ----


## The carpets, tiles and walls of a floor are one mesh, with one surface for each picture.
func _build_walls(level: int) -> void:
	var paint := Paint.new()
	_lay_floor(paint, _plans[level].patches)
	for wall: Dictionary in _plans[level].walls:
		_raise_wall(paint, wall)
	var mesh := ArrayMesh.new()
	for key: String in paint.tools:
		paint.tools[key].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _skin(key))
	if mesh.get_surface_count() > 0:
		_show_mesh(_floors[level].node, mesh, null)


func _skin(key: String) -> Material:
	if _skins.has(key):
		return _skins[key]
	var made := StandardMaterial3D.new()
	made.vertex_color_use_as_albedo = true
	made.roughness = 1.0
	made.metallic_specular = 0.0
	if key == "atlas":
		made.albedo_texture = (_tower_mats[0] as BaseMaterial3D).albedo_texture
	elif key == "glass":
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif String(_SKINS.get(key, "")) != "":
		made.albedo_texture = load(_SKINS[key]) as Texture2D
	_skins[key] = made
	return made


## Carpets and tiles over the tower's floor. Later ones lie on top of earlier ones.
func _lay_floor(paint: Paint, rows: Array) -> void:
	var high := 0.055
	for row: Dictionary in rows:
		var key := String(row.get("art", "plain"))
		if not _SKINS.has(key):
			key = "plain"
		var wide := float(row.get("w", 1.0))
		var deep := float(row.get("d", 1.0))
		var low := Vector2(float(row.get("x", 0.0)) - wide * 0.5, float(row.get("z", 0.0)) - deep * 0.5)
		var tile := maxf(float(row.get("tile", 6.0)), 0.1)
		var ink := Color(String(row.get("ink", "ffffff"))).darkened(0.1)
		if row.has("edge"):
			paint.quad("plain", Vector3(low.x, high, low.y + deep), Vector3(wide, 0.0, 0.0), Vector3(0.0, 0.0, -deep), Rect2(0.0, 0.0, 1.0, 1.0), Color(String(row["edge"])).darkened(0.1))
			high += 0.008
			var edge := float(row.get("edge_w", 0.8))
			low += Vector2(edge, edge)
			wide -= edge * 2.0
			deep -= edge * 2.0
		var check := maxf(float(row.get("check", 3.0)), 0.5) if row.has("ink2") else maxf(wide, deep)
		var other := Color(String(row.get("ink2", "ffffff"))).darkened(0.1)
		for across: int in ceili(wide / check - 0.01):
			for down: int in ceili(deep / check - 0.01):
				var at := low + Vector2(float(across), float(down)) * check
				var size := Vector2(minf(check, wide - float(across) * check), minf(check, deep - float(down) * check))
				paint.quad(key, Vector3(at.x, high, at.y + size.y), Vector3(size.x, 0.0, 0.0), Vector3(0.0, 0.0, -size.y), Rect2(at / tile, size / tile), other if row.has("ink2") and (across + down) % 2 == 0 else ink)
		high += 0.008


func _raise_wall(paint: Paint, wall: Dictionary) -> void:
	var half := Vector3(float(wall.get("w", 1.0)) * 0.5, 0.0, float(wall.get("d", 1.0)) * 0.5)
	var middle := Vector3(float(wall.get("x", 0.0)), 0.0, float(wall.get("z", 0.0)))
	var high := float(wall.get("h", 5.0))
	paint.low = middle - half
	paint.high = middle + half
	var ends := half - Vector3(0.5, 0.0, 0.0) if half.x >= half.z else half - Vector3(0.0, 0.0, 0.5)
	ends = Vector3(ends.x, 0.0, 0.0) if half.x >= half.z else Vector3(0.0, 0.0, ends.z)
	var copper := Color(1.0, 0.95, 0.9)
	var post := Color(0.8, 0.72, 0.7)
	var pale := Color(1.0, 0.97, 0.9)
	var gold := Color.WHITE
	var foot := Color(1.7, 1.5, 1.5)
	var look := String(wall.get("look", "panel"))
	match look:
		"glass":
			paint.faces(3.4, 0.0, 2.5, _AT_PANEL, Color(1.0, 0.86, 0.8))
			paint.cap(0.0, 0.6, 0.14, _AT_DARK, foot)
			paint.cap(2.5, 0.35, 0.15, _AT_COPPER, copper)
			_glaze(paint, middle - ends, ends * 2.0, 2.5, high)
			for side: float in [-1.0, 1.0]:
				_post(paint, middle + ends * side, 1.2, high, post)
		"books":
			paint.cap(0.0, high, 0.0, _AT_DARK, Color(1.5, 1.2, 1.1))
			paint.cap(0.0, 0.6, 0.18, _AT_DARK, Color(2.0, 1.7, 1.6))
			paint.cap(high - 0.4, 0.4, 0.25, _AT_COPPER, Color(0.85, 0.75, 0.7))
			_fill_books(paint, high)
		"hedge":
			paint.cap(0.0, 0.9, 0.2, _AT_PANEL, Color(1.0, 0.8, 0.7))
			paint.cap(0.8, 0.2, 0.28, _AT_COPPER, copper)
			paint.cap(0.95, high - 0.95, 0.12, _AT_PALE, Color(0.36, 0.66, 0.24), "leaves", 4.0)
			for side: float in [-1.0, 1.0]:
				paint.slab("leaves", middle + ends * side + Vector3(-0.9, 0.95, -0.9), Vector3(1.8, high - 0.35, 1.8), _AT_PALE, Color(0.42, 0.74, 0.28), 4.0)
		"marble":
			paint.cap(0.0, high, 0.0, _AT_PALE, Color(0.98, 0.94, 0.86), "marble", 6.0)
			paint.cap(0.0, 0.8, 0.2, _AT_PALE, Color(0.62, 0.56, 0.5), "marble", 6.0)
			paint.cap(high - 0.5, 0.5, 0.25, _AT_GOLD, gold)
			if maxf(half.x, half.z) > 1.5:
				for side: float in [-1.0, 1.0]:
					var at := middle + ends * side
					paint.slab("marble", at - Vector3(0.8, 0.0, 0.8), Vector3(1.6, high + 0.5, 1.6), _AT_PALE, pale, 6.0)
					paint.slab("atlas", at + Vector3(-0.95, high + 0.5, -0.95), Vector3(1.9, 0.35, 1.9), _AT_GOLD, gold)
		"paper":
			paint.faces(1.0, 0.0, high, _AT_PALE, Color(0.5, 0.08, 0.13), Color(0.66, 0.14, 0.18))
			paint.cap(0.0, 1.7, 0.12, _AT_PALE, Color(1.12, 1.12, 1.12))
			paint.cap(1.7, 0.22, 0.2, _AT_GOLD, gold)
			paint.cap(high - 0.45, 0.45, 0.22, _AT_PALE, Color(1.15, 1.12, 1.05))
			paint.cap(high - 0.05, 0.1, 0.1, _AT_GOLD, Color(0.9, 0.9, 0.9))
			for side: float in [-1.0, 1.0]:
				var at := middle + ends * side
				paint.slab("atlas", at - Vector3(0.75, 0.0, 0.75), Vector3(1.5, high + 0.3, 1.5), _AT_PALE, Color(1.1, 1.08, 1.0))
				paint.slab("atlas", at + Vector3(-0.85, high + 0.3, -0.85), Vector3(1.7, 0.3, 1.7), _AT_GOLD, gold)
		"pillar":
			paint.cap(0.0, high, 0.0, _AT_PANEL, Color(1.15, 0.9, 0.8))
			paint.cap(0.0, 1.0, 0.35, _AT_DARK, Color(2.0, 1.7, 1.6))
			paint.cap(high - 1.0, 0.5, 0.2, _AT_COPPER, copper)
			paint.cap(high - 0.5, 0.5, 0.45, _AT_COPPER, copper)
			paint.cap(high, 0.25, -0.2, _AT_GOLD, gold)
		"counter":
			paint.faces(3.0, 0.0, high - 0.3, _AT_PANEL, Color(1.1, 0.86, 0.78))
			paint.cap(0.0, 0.5, 0.12, _AT_DARK, foot)
			paint.cap(high - 0.45, 0.45, 0.35, _AT_PALE, pale, "marble", 6.0)
		_:
			paint.faces(4.2, 0.0, high - 0.4, _AT_PANEL, Color(1.0, 0.86, 0.8))
			paint.cap(0.0, 0.7, 0.14, _AT_DARK, foot)
			paint.cap(high - 0.45, 0.45, 0.22, _AT_COPPER, copper)
			for side: float in [-1.0, 1.0]:
				_post(paint, middle + ends * side, 1.5, high + 0.3, post)


func _post(paint: Paint, at: Vector3, wide: float, tall: float, ink: Color) -> void:
	var out := wide * 0.5
	paint.slab("atlas", at - Vector3(out, 0.0, out), Vector3(wide, tall, wide), _AT_COPPER, ink)
	paint.slab("atlas", at - Vector3(out + 0.12, 0.0, out + 0.12), Vector3(wide + 0.24, 0.6, wide + 0.24), _AT_DARK, Color(1.5, 1.4, 1.4))
	paint.slab("atlas", at + Vector3(-out - 0.15, tall, -out - 0.15), Vector3(wide + 0.3, 0.3, wide + 0.3), _AT_COPPER, Color(1.0, 0.95, 0.9))
	paint.slab("atlas", at + Vector3(-0.42, tall + 0.3, -0.42), Vector3(0.84, 0.7, 0.84), _AT_GOLD, Color(1.1, 1.1, 1.1))


## A clear pane between two posts, with thin copper bars and a shine on each piece.
func _glaze(paint: Paint, from: Vector3, run: Vector3, foot: float, high: float) -> void:
	var tall := high - foot - 0.3
	var whole := Rect2(0.0, 0.0, 1.0, 1.0)
	var copper := Color(1.0, 0.95, 0.9)
	var thin := Vector3(0.0, 0.0, 0.25) if run.x > run.z else Vector3(0.25, 0.0, 0.0)
	paint.slab("atlas", from - thin + Vector3(0.0, high - 0.4, 0.0), run + thin * 2.0 + Vector3(0.0, 0.4, 0.0), _AT_COPPER, copper)
	paint.quad("glass", from + Vector3(0.0, foot, 0.0), run, Vector3(0.0, tall, 0.0), whole, Color(0.72, 0.9, 1.0, 0.3))
	var count := maxi(1, roundi(run.length() / 4.5))
	var way := run.normalized()
	for index: int in count:
		var at := from + run / float(count) * float(index)
		if index > 0:
			paint.slab("atlas", at + Vector3(-0.15, foot, -0.15), Vector3(0.3, tall, 0.3), _AT_COPPER, copper)
		paint.quad("glass", at + run / float(count) * 0.3 + Vector3(0.0, foot + 0.6, 0.0) + thin * 0.08, way * 0.5, way * 1.2 + Vector3(0.0, tall - 1.3, 0.0), whole, Color(1.0, 1.0, 1.0, 0.45))


func _fill_books(paint: Paint, high: float) -> void:
	var roll := RandomNumberGenerator.new()
	roll.seed = 11
	var inks: Array[Color] = [Color(0.75, 0.16, 0.14), Color(0.18, 0.36, 0.62), Color(0.2, 0.5, 0.28), Color(0.85, 0.62, 0.2), Color(0.45, 0.22, 0.5), Color(0.95, 0.85, 0.68)]
	var shelf := (high - 1.2) / 3.0
	for side: float in [1.0, -1.0]:
		for piece: int in paint.pieces(3.0):
			var from := paint.corner(3.0, side, piece)
			var across := paint.across(3.0, side)
			var out := across.cross(Vector3.UP).normalized()
			var way := across.normalized()
			paint.slab("atlas", from + across - Vector3(0.12, 0.0, 0.12), Vector3(0.24, high - 0.3, 0.24), _AT_COPPER, Color(0.7, 0.6, 0.55))
			for row: int in 3:
				var foot := Vector3(0.0, 0.65 + float(row) * shelf, 0.0)
				if out.z < -0.5:
					# The camera never sees this side.
					paint.quad("atlas", from + out * 0.03 + foot, across, Vector3(0.0, shelf * 0.8, 0.0), _at(_AT_PALE), Color(0.5, 0.2, 0.15))
					continue
				var at := 0.2
				while at < across.length() - 0.35:
					var wide := roll.randf_range(0.26, 0.5)
					paint.quad("atlas", from + way * at + out * 0.04 + foot, way * minf(wide * 0.92, across.length() - 0.2 - at), Vector3(0.0, shelf * roll.randf_range(0.66, 0.86), 0.0), _at(_AT_PALE), inks[roll.randi() % inks.size()])
					at += wide


static func _at(patch: Rect2) -> Rect2:
	return Rect2(patch.position / 1024.0, patch.size / 1024.0)


# ---- Building what moves ----


func _build_exit() -> void:
	var made := _put(_floors[_GAME.FLOORS - 1].node, _EXIT, Vector3(0.0, 0.0, -44.9))
	_doors = [made.find_child("door_left", true, false) as Node3D, made.find_child("door_right", true, false) as Node3D]
	# What shows through the doorway once the doors are open.
	var card := QuadMesh.new()
	card.size = Vector2(14.4, 11.6)
	_show_mesh(_floors[_GAME.FLOORS - 1].node, card, _glow(Color(0.05, 0.03, 0.02)), Vector3(0.0, 5.8, -45.0))


func _build_wheels() -> void:
	for index: int in _GAME.Sim.WHEELS:
		var made := _put(_stage, _WHEEL, Vector3.ZERO)
		made.visible = false
		_wheels.append(made)
	_boss_ball = _put(_stage, _WHEEL, Vector3.ZERO)
	_boss_ball.visible = false


func _build_peels() -> void:
	_baked["banana"] = _joined(_scene(_BANANA), "", Basis(Vector3.RIGHT, -PI * 0.5))
	for index: int in _GAME.Sim.PEELS:
		var made := _show_mesh(_stage, _baked["banana"], null)
		made.scale = Vector3.ONE * 0.7
		made.visible = false
		_peels.append(made)
	for index: int in 4:
		var made := _show_mesh(_stage, _baked["banana"], null)
		made.scale = Vector3.ONE * 0.5
		made.visible = false
		_in_hand.append(made)


## Bits of cheese, all drawn together.
func _build_bits() -> void:
	var chunk := BoxMesh.new()
	chunk.size = Vector3(1.0, 0.8, 0.7)
	chunk.material = _glow(Color(1.0, 0.78, 0.18))
	_bits = _many(_stage, chunk, [])
	_bits.instance_count = _BITS * _BIT_SETS
	for index: int in _bits.instance_count:
		_bits.set_instance_transform(index, _nowhere())
	for index: int in _BIT_SETS:
		_bursts.append(Burst.new())


func _nowhere() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0.0, -0.5, 0.0))


## Ten cards from the battle's explosion, shown one after another facing the camera.
func _build_booms() -> void:
	var made := _scene(_BOOM)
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
		boom.node = _show_mesh(_stage, quad, null)
		boom.node.visible = false
		_booms.append(boom)


func _build_jokes() -> void:
	var packed := load(_MEMO) as PackedScene
	for index: int in _GAME.FLOORS * 6:
		var joke := Joke.new()
		joke.level = index >> 1 if index < _GAME.FLOORS * 2 else (index - _GAME.FLOORS * 2) >> 2
		joke.node = Node3D.new()
		var memo := packed.instantiate() as Node3D
		memo.scale = Vector3.ONE * 1.3
		joke.node.add_child(memo)
		joke.node.visible = false
		_floors[joke.level].node.add_child(joke.node)
		_jokes.append(joke)


func _build_arrows() -> void:
	var packed := load(_ARROW) as PackedScene
	var paint := _glow(Color(1.0, 1.0, 0.0))
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.alpha_scissor_threshold = 0.5
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pointer = _arrow(packed, paint, 5.0)
	_bowl_arrow = _arrow(packed, paint, 8.0)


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
	_stage.add_child(made)
	return made


func _build_boss() -> void:
	_boss = _make_cog("tbc")
	_boss_suit = _boss.get_node_or_null("Suit") as Node3D
	_boss_tag = _sign(_stage, "", Color(1.0, 0.85, 0.15), Color(0.25, 0.15, 0.0), 0.03)
	_boss_tag.visible = false


## The body that comes apart is made now and kept out of sight, so he falls without a hitch.
func _build_boss_fall() -> void:
	_boss.play_lose(0.0)
	_boss_lose = _boss.get_node_or_null("LoseActor") as Node3D
	_boss_whole(true)


func _boss_whole(whole: bool) -> void:
	if _boss_suit != null and _boss_suit.visible != whole:
		_boss_suit.visible = whole
	if _boss_lose != null and _boss_lose.visible == whole:
		_boss_lose.visible = not whole


func _make_cog(code: String) -> StreetCog:
	var row := {"code": code, "name": code, "dept": "c", "body": "c", "height": 4.0, "level": 1}
	for item: Variant in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			row = (item as Dictionary).duplicate()
			break
	var cog := StreetCog.new()
	_stage.add_child(cog)
	cog.present(row, {})
	cog.set_process(false)
	return cog


func _build_cart(_index: int) -> void:
	var look := CartLook.new()
	look.node = _put(_stage, _CART, Vector3.ZERO)
	for wheel: int in 4:
		look.wheels.append(look.node.find_child("wheel%d" % (wheel + 1), true, false) as Node3D)
	look.man = _make_cog("f")
	look.man.set_meta("push", true)
	_carts.append(look)


## The first use of a movement reads it from the disk, so each is used once behind the doors.
func _warm_clip(boss: bool, key: String) -> void:
	if boss:
		_boss.play_attack(key, 0.1)
		_boss.play_step(false, 0.0)
		return
	for look: CartLook in _carts:
		look.man.play_attack(key, 0.1)
		look.man.play_step(true, 0.0)
		look.man.play_step(false, 0.0)


## Each floor is drawn once during the ride, so its pictures are already on the graphics card.
func _warm_floor(level: int) -> void:
	for index: int in _floors.size():
		_floors[index].node.visible = index == 0 or index == level


func _build_voices() -> void:
	for index: int in _VOICES:
		var player := ToonAudio.effect_player()
		add_child(player)
		_voices.append(player)
		_cut.append(0.0)
	_loop = ToonAudio.effect_player()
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
	_hud = Hud.new()
	add_child(_hud)


func _build_card() -> void:
	if _card == null:
		_card = _CARD.new()
		add_child(_card)
	_card.call("finish")


## The first floor as the doors open on it.
func _show_start() -> void:
	_show_level(0)
	_lid.visible = true
	_boss.position = Vector3(_GAME.RAMP_X, _GAME.DECK, _GAME.BOSS_Z)
	for look: CartLook in _carts:
		look.node.visible = false
		look.man.visible = false
	_find_intro_line()


# ---- The briefing and the camera ----


## The wheel of the briefing should cross a good piece of floor and burst on something.
func _find_intro_line() -> void:
	var best := INF
	for angle: int in range(6, 60, 2):
		var far := _plans[0].wheel(_GAME.RAMP_X, float(angle))
		var miss := absf(far - 34.0) + (0.0 if _plans[0].struck != "wall" else 30.0)
		if miss < best:
			best = miss
			_intro_line = Vector2(float(angle), far)


func _play_intro(delta: float) -> void:
	var third := _INTRO_TIME / 3.0
	var phase := clampi(int(_now / third), 0, _INTRO.size() - 1)
	if phase != _intro_phase:
		_intro_phase = phase
		_intro_beat = 0
		match phase:
			0:
				_card.call("say", _INTRO[0] % _RULES.star_words(_stars), "", false, _stars)
			2:
				_card.call("say", _INTRO[2] % _jump_key())
			_:
				_card.call("say", _INTRO[phase])
	var clock := _now - third * float(phase)
	var x := _GAME.RAMP_X
	_boss_ball.visible = false
	match phase:
		0:
			var swing := pingpong(clock * 0.55, 2.0) - 1.0
			_boss.rotation_degrees.y = 90.0 if fposmod(clock * 0.55, 4.0) < 2.0 else -90.0
			x += swing * 4.0
			_boss.play_step(true, delta)
		1:
			_boss.rotation_degrees.y = 0.0
			_intro_wheel(clock - 1.4)
			if clock < 0.6:
				_boss.play_step(false, delta)
			elif clock < 1.4:
				_boss.play_attack("reach", (clock - 0.6) * 1.6)
				_hold_wheel(x, (clock - 0.6) / 0.8)
			elif clock < 2.6:
				_boss.play_attack("throw-object", 0.6 + clock - 1.4)
			else:
				_boss.play_step(false, delta)
		_:
			_wheels[0].visible = false
			_boss.rotation_degrees.y = 0.0
			_peels[0].visible = clock > 3.0 and clock < 4.8
			_peels[0].position = Vector3(x, _GAME.DECK + 0.15, _GAME.BOSS_Z + 1.4)
			if clock < 4.8:
				_boss.play_step(false, delta)
			else:
				_boss.play_attack("slip-forward", clock - 4.8)
				if _intro_beat == 0:
					_intro_beat = 1
					_sfx(_SLIP)
				if clock > 6.2 and _intro_beat == 1:
					_intro_beat = 2
					_sfx(_GATE, 0.7)
			var drop := smoothstep(0.0, 1.0, (clock - 6.2) / 0.6)
			_floors[0].gate.position.y = _floors[0].gate_rest - 11.0 * drop
			_floors[0].gate.visible = drop < 0.99
	_boss.position = Vector3(x, _GAME.DECK, _GAME.BOSS_Z)
	_draw_bits(delta)


func _intro_wheel(since: float) -> void:
	var far := since * 17.0
	var ramp := _GAME.TURN_Z - _GAME.BOSS_Z - 1.0
	_wheels[0].visible = since > 0.0 and far < ramp + _intro_line.y
	if _wheels[0].visible:
		if _intro_beat == 0:
			_intro_beat = 1
			_sfx(_LET_GO, 0.6)
		if far < ramp:
			_put_wheel(_wheels[0], _GAME.RAMP_X, _GAME.BOSS_Z + 1.0 + far, -90.0, far, true)
		else:
			var turn := deg_to_rad(_intro_line.x)
			var at := Vector2(_GAME.RAMP_X, _GAME.TURN_Z) + Vector2(cos(turn), -sin(turn)) * (far - ramp)
			_put_wheel(_wheels[0], at.x, at.y, lerpf(-90.0, _intro_line.x, clampf((far - ramp) / 4.0, 0.0, 1.0)), far, false)
	elif since > 0.0 and _intro_beat == 1:
		_intro_beat = 2
		_crumble(Vector3(_wheels[0].position.x, 3.0, _wheels[0].position.z))
		_sfx(_BURST, 0.7)


func _aim_intro(camera: Camera3D) -> void:
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = _FOV
	camera.near = 0.2
	var third := _INTRO_TIME / 3.0
	if _now < third:
		var ease_in := smoothstep(0.0, 1.0, _now / 4.0)
		var from := _root.to_global(Vector3(-13.0, 15.0, 19.0))
		camera.global_position = _intro_from.lerp(from, ease_in)
		var look := Basis.looking_at(_root.to_global(Vector3(_GAME.RAMP_X, 15.0, _GAME.BOSS_Z)) - from, Vector3.UP)
		camera.global_basis = _intro_basis.slerp(look, ease_in)
	elif _now < third * 2.0:
		# It turns with the wheel as it comes down and swings out into the room.
		var clock := _now - third
		var goal := Vector3(_GAME.RAMP_X, 12.0, 4.0)
		var out := Vector3(_wheels[0].position.x, 2.0, _wheels[0].position.z)
		goal = goal.lerp(out, smoothstep(1.4, 3.4, clock))
		camera.global_position = _root.to_global(Vector3(-4.0, 17.0, 41.0))
		camera.look_at(_root.to_global(goal), Vector3.UP)
	else:
		var clock := _now - third * 2.0
		var bowl := _plans[0].bowls[0]
		var over := smoothstep(2.6, 4.0, clock)
		var from := Vector3(bowl.x + 4.0, 9.0, minf(bowl.y + 4.0, 43.0)).lerp(Vector3(-20.0, 19.0, 19.0), over)
		var goal := Vector3(bowl.x, 2.0, bowl.y - 3.0).lerp(Vector3(_GAME.RAMP_X, 13.0, -9.0), over)
		camera.global_position = _root.to_global(from)
		camera.look_at(_root.to_global(goal), Vector3.UP)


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
	# One angle, 60 degrees down. It slides along with the Toon until the walls, looks up the
	# ramp from its foot, and turns with the lift, because the next floor is the other way round.
	_climb = move_toward(_climb, 1.0 if _up else 0.0, delta / 0.6)
	_follow = minf(_follow + 12.0 * delta, 14.0)
	var part := smoothstep(0.0, 1.0, _climb)
	var goal := _anchor()
	var reach := lerpf(_REACH, _REACH_UP, part)
	if _riding:
		goal = goal.lerp(Vector3(_spot.x * 0.8, _ride_high(), _spot.y), smoothstep(0.0, 0.8, _ride_age))
	_look_at = _look_at.lerp(goal, 1.0 - exp(-_follow * delta))
	_look_far = lerpf(_look_far, reach, 1.0 - exp(-_follow * delta))
	_shake = maxf(_shake - 2.2 * delta, 0.0)
	var rumble := sin(_now * 48.0) * minf(_shake, 5.0) * 0.08
	var turn := Basis(Vector3.UP, deg_to_rad(_swing()))
	var tilt := deg_to_rad(60.0)
	var back := turn * Vector3(0.0, sin(tilt), cos(tilt))
	var place := _root.global_transform * _frame(_level)
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = _FOV
	camera.near = _NEAR
	camera.global_position = place * (_look_at + back * _look_far + turn * Vector3(rumble, rumble * 0.35, 0.0))
	camera.look_at(camera.global_position - place.basis * back, Vector3.UP)


## What the camera looks at. A squarer window sees less to the sides, so it follows further.
func _anchor() -> Vector3:
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16.0, 9.0)
	var shape := view.x / maxf(view.y, 1.0)
	var side := maxf(18.0, 48.0 - 16.1 * shape)
	var low := Vector3(clampf(_spot.x, -side, side), 0.0, clampf(_spot.y, -24.0, 26.0))
	var high := Vector3(maxf(_spot.x, -maxf(10.0, 47.0 - 20.5 * shape)), maxf(_ground(), 8.0), maxf(_spot.y - 16.0, -8.0))
	return low.lerp(high, smoothstep(0.0, 1.0, _climb))


## The half turn of a ride. The express from the second floor needs none.
func _swing() -> float:
	if not _riding or (_ride_to - _ride_level) % 2 == 0:
		return 0.0
	return 180.0 * smoothstep(0.0, 1.0, _ride_age / _ride_time) - (180.0 if _ride_swapped else 0.0)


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
		"peel":
			_sim.act(op, peer, n, 0.0, 0.0)
			if mine:
				_ask_wait = 0.0
				_quiet_sfx(_TAKE, 0.8)
		"throw":
			var x := clampf(float(act[4]), -45.0, 45.0)
			var z := clampf(float(act[5]), -45.0, 45.0)
			_sim.act(op, peer, n, x, z)
			_start_peel(peer, n, Vector2(x, z), mine)
		"trip", "up":
			_sim.act(op, peer, n, 0.0, 0.0)
		"open":
			_sim.act(op, 0, 0, 0.0, 0.0)
			_open_exit(float(act[3]))
		"memo":
			_take_joke(n, mine)
		"drink":
			if not mine:
				_float_laff(_pal(peer), clampi(int(act[4]), 0, _RULES.small_heal(_stars)))
		"bump":
			var actor := _pal(peer)
			if not mine and actor != null and _behind < 0.5:
				actor.play_emote(14)


## Where a flying peel comes from: the hand that threw it.
func _start_peel(peer: int, level: int, to: Vector2, mine: bool) -> void:
	if level < 0 or level >= _GAME.FLOORS:
		return
	for slot: int in _GAME.Sim.PEELS:
		var peel := _sim.levels[level].peels[slot]
		if peel.peer != peer or peel.air < _GAME.PEEL_AIR - 0.001:
			continue
		var from := Vector3(to.x, _GAME.ground(to.x, to.y) + 3.0, to.y)
		var actor := _actor() if mine else _pal(peer)
		if actor != null and level == _level:
			from = _to_local(actor.global_position) + Vector3(0.0, 2.6, 0.0)
		_peel_from[level * _GAME.Sim.PEELS + slot] = from
	if level == _level:
		_near_sfx(_TOSS, to, 0.8)


## What happened in a step. After a freeze the steps are only caught up with, so nothing is
## heard then, and slips from long ago are not reported again.
func _hear(what: int, level: int, b: int, x: float, z: float) -> void:
	var at := Vector2(x, z)
	var here := level == _level and _behind <= 0.5
	match what:
		_GAME.Sim.TELL_ROLL:
			if here:
				_near_sfx(_LET_GO, at, 0.7)
		_GAME.Sim.TELL_BURST:
			if here:
				var ramp := _sim.levels[level].wheels[b].far <= 0.0
				_crumble(Vector3(x, (_GAME.ramp_y(z) if ramp else 0.0) + 3.0, z))
				_near_sfx(_BURST, at, 0.7)
				var far := _spot.distance_to(at)
				if far < 12.0:
					_shake = maxf(_shake, 1.5)
				if far < 14.0 and not _up and not _sim.opened():
					_hint("cover", "Good cover! Cheese wheels can't roll\nthrough walls or furniture.", 3.0)
		_GAME.Sim.TELL_SLIP:
			# With nobody else standing there is no other computer to say it after a freeze.
			if _behind < 2.0 or _standing.size() < 2:
				_report("trip", level, float(b), 0.0, 0.0)
			if here:
				_near_sfx(_SLIP, at, 1.0)
				var left := _need_now - _sim.levels[level].slips
				if left > 0 and _need_now > 1 and _sim.levels[level].slips < _need_now:
					_hud.say(_MORE[clampi(left, 1, 3)], 3.0)
		_GAME.Sim.TELL_BEATEN:
			_boss_boomed[level] = _behind > 0.5
			_throw_joke(_GAME.boss_joke(level), level, Vector2(x, z), Vector2(clampf(x - 5.0, -43.0, -29.0), z - 3.0))
			_throw_joke(_GAME.boss_joke(level) + 1, level, Vector2(x, z), Vector2(clampf(x + 5.0, -43.0, -29.0), z - 3.0))
			if here:
				_near_sfx(_SPIN, at, 0.9, 1.4)
				if level < _GAME.FLOORS - 1:
					_hint("down%d" % level, "That's how the cheese crumbles! Take the lift!", 4.0)
		_GAME.Sim.TELL_FLUNKY:
			if b % 2 == 1:
				var first := _GAME.flunky_joke(level, b >> 1)
				_throw_joke(first, level, at, _plans[level].open_spot(x - 3.5, z))
				_throw_joke(first + 1, level, at, _plans[level].open_spot(x + 3.5, z))
			if here:
				_near_sfx(_SLIP, at, 1.0)
				if b % 2 == 1:
					_hint("mail", "You've got mail! And he's got Jokes!", 3.0)


func _open_exit(stamp: float) -> void:
	if _opened_at >= 0.0:
		return
	_opened_at = stamp
	_hud.open_exit()
	if _finished or _left:
		return
	_quiet_sfx(_DOOR, 1.0)
	_tune(_RUSH, 0.9)
	_hud.say("THE DOORS ARE OPEN FOR 60 SECONDS!\nGET THERE FAST FOR A BIGGER TOON-UP" if _level == _GAME.FLOORS - 1 else "THE TOP DOORS ARE OPEN FOR 60 SECONDS!\nALL LIFTS GO STRAIGHT THERE", 0.0)


# ---- The party ----


## Four times a second: who is here, and what their right hands are.
func _read_party(delta: float) -> void:
	_party_wait -= delta
	if _party_wait > 0.0:
		return
	_party_wait = 0.25
	if not _hands.has(_me()) or not is_instance_valid(_hands[_me()]):
		_find_hand(_me(), _actor())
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
				var actor := _toon.call("remote_actor", peer) as ToonActor
				_peers.append(peer)
				_pals.append(actor)
				if actor != null and (not _hands.has(peer) or not is_instance_valid(_hands[peer]) or not actor.is_ancestor_of(_hands[peer])):
					_find_hand(peer, actor)
		return


func _find_hand(peer: int, actor: ToonActor) -> void:
	_hands.erase(peer)
	if actor != null:
		var hand := actor.find_child("def_joint_right_hold", true, false) as Node3D
		if hand != null:
			_hands[peer] = hand


func _pal(peer: int) -> ToonActor:
	for index: int in _peers.size():
		if _peers[index] == peer and is_instance_valid(_pals[index]):
			return _pals[index]
	return null


## Friends on other floors would show through the open ceiling. Every message about them
## makes them visible again, so this is asked every frame.
func _hide_pals() -> void:
	for index: int in _pals.size():
		var actor := _pals[index]
		if not is_instance_valid(actor):
			continue
		var peer := _peers[index]
		if int(_sim.where.get(peer, 0)) != _level:
			if actor.visible:
				actor.visible = false
			_hidden[peer] = true
		else:
			_unhide(peer, actor)


func _unhide(peer: int, actor: ToonActor) -> void:
	if not _hidden.has(peer):
		return
	_hidden.erase(peer)
	if is_instance_valid(actor) and not actor.has_meta("gone_sad"):
		actor.visible = true


## The server lowers the number when Toons leave or go sad.
func _read_need(run: Dictionary) -> void:
	var game: Variant = run.get("game")
	var need := int((game as Dictionary).get("need", 0)) if game is Dictionary else 0
	_need_now = need if need > 0 else maxi(_need_now, _sim.need)


# ---- This player's Toon ----


func _refresh_hold() -> void:
	var held := _sim.holds.has(_me())
	if held == _hold:
		return
	_hold = held
	if held:
		_hint("climb", "Up the ramp! Watch out for cheese wheels!", 0.0)
	else:
		_bowl_wait = 0.6
		if _hints.has("throw") and not _hints.has("thrown"):
			_hints["thrown"] = true
			_hud.say("")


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
	var was := _spot
	if push != Vector2.ZERO:
		_heading = _way(push)
	_go(push * _RUN * delta, delta)
	if jump:
		if _hold:
			_toss()
		elif _high <= 0.0:
			_rise = _HOP
			_high = 0.001
	_fall(delta)
	_speed = was.distance_to(_spot) / maxf(delta, 0.0001) if push != Vector2.ZERO else 0.0
	_place()
	_pose(delta)
	_try_board(delta)


## In short steps, so that a slow frame can't carry anybody through a wall.
func _go(step: Vector2, delta: float) -> void:
	if not _spot.is_finite() or not is_finite(_high):
		_spot = _plans[_level].arrive
		_up = false
		_high = 0.0
		_rise = 0.0
	var count := maxi(ceili(step.length() / 0.7), 1)
	for part: int in count:
		_step_to(_spot + step / float(count), step.length() / float(count) + _PUSH_OUT * delta / float(count))


func _step_to(to: Vector2, most: float) -> void:
	if _up:
		_step_deck(to, most)
		return
	if to.y < _GAME.RAMP_FOOT and to.x > _GAME.RAMP_LOW and to.x < _GAME.RAMP_HIGH and _spot.y >= _GAME.RAMP_FOOT:
		_up = true
		_spot = to
		return
	var plan := _plans[_level]
	for turn: int in 3:
		var moved := false
		to.x = clampf(to.x, -44.0, 44.0)
		to.y = clampf(to.y, -44.0, 42.0)
		if to.x < -27.0 and to.y < _GAME.RAMP_FOOT:
			if _GAME.RAMP_FOOT - to.y < -27.0 - to.x:
				to.y = _GAME.RAMP_FOOT
			else:
				to.x = -27.0
		for solid: _GAME.Solid in plan.solids:
			var out := solid.push(to.x, to.y, _GAME.TOON_R)
			if out != Vector2.ZERO:
				to += out.limit_length(most)
				moved = true
		if not moved:
			break
	# Somewhere tight, where one thing pushes into another: only a step that makes it no
	# worse is taken.
	if _depth(to) > maxf(_depth(_spot), 0.02):
		return
	_spot = to


## How far inside anything a place is.
func _depth(at: Vector2) -> float:
	if at.x < -44.0 or at.x > 44.0 or at.y < -44.0 or at.y > 42.0 or (at.x < -27.0 and at.y < _GAME.RAMP_FOOT):
		return 10.0
	var most := 0.0
	for solid: _GAME.Solid in _plans[_level].solids:
		most = maxf(most, solid.push(at.x, at.y, _GAME.TOON_R).length())
	return most


## On the ramp and the landing: along the edges, and round the Big Cheese.
func _step_deck(to: Vector2, most: float) -> void:
	var level := _sim.levels[_level]
	if level.up():
		var away := to - Vector2(_boss.position.x, _GAME.BOSS_Z)
		if away.length() < _BOSS_WIDE:
			to += (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * minf(_BOSS_WIDE - away.length(), most)
	for at: Vector2 in [to, Vector2(to.x, _spot.y), Vector2(_spot.x, to.y)]:
		if at.y > _GAME.RAMP_FOOT and at.x > _GAME.RAMP_LOW and at.x < _GAME.RAMP_HIGH:
			_up = false
			_spot = at
			return
		if _on_deck(at):
			_spot = at
			return


func _on_deck(at: Vector2) -> bool:
	if at.y >= -2.0:
		return at.y <= _GAME.RAMP_FOOT and at.x > _GAME.RAMP_LOW and at.x < _GAME.RAMP_HIGH
	if at.y >= -12.0:
		return at.x > -44.0 and at.x < -28.0
	return at.y >= -21.0 and at.x > -40.0 and at.x < -32.0 and _can_board()


## The lift stands open below, so there is a floor to step on.
func _can_board() -> bool:
	if _level >= _GAME.FLOORS - 1 or _sim.lift_age(_level) < 0.5:
		return false
	return _cage_high < 0.05


func _ground() -> float:
	return _GAME.ramp_y(_spot.y) if _up else 0.0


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
	if _begun and not _riding:
		_place()


func _place() -> void:
	_toon.call("visit_friend", _to_world(Vector3(_spot.x, _ground() + _high, _spot.y)), _world_way())


## Every second floor is turned half round, and so is everyone on it.
func _world_way() -> float:
	return wrapf(_heading + (180.0 if _level % 2 == 1 else 0.0), -180.0, 180.0)


func _pose(delta: float) -> void:
	var actor := _actor()
	if actor == null:
		return
	if _high > 0.0:
		_toon.call("party_pose", _world_way(), _speed, true, "")
		actor.set_locomotion(_speed, false, true, delta)
	else:
		_toon.call("walk_held", _speed, delta)


func _touch_things() -> void:
	_gather()
	_try_cake()
	if _slip > 0.0:
		return
	_try_hits()
	if _slip > 0.0 or _sad:
		return
	_bowl_wait = maxf(_bowl_wait - get_process_delta_time(), 0.0)
	if not _hold and not _up and _ask_wait <= 0.0 and _bowl_wait <= 0.0 and not _sim.opened():
		var bowls := _plans[_level].bowls
		for index: int in bowls.size():
			if _spot.distance_to(bowls[index]) < _BOWL_REACH:
				_ask_wait = 1.0
				_report("peel", _level * 2 + index, _spot.x, _spot.y, 0.0)
				return
	if _up and _hold and _spot.y <= 12.0:
		_hint("throw", "Press %s to throw your banana peel!" % _jump_key(), 0.0)
	if _up and _spot.y < -9.5 and _level < _GAME.FLOORS - 1 and _sim.levels[_level].up():
		_hint("lift", "The lift opens when the Big Cheese slips.", 3.0)


## The peel goes 14 ahead, or as far as the first thing in the way. Near him it lands where
## the Big Cheese is about to be.
func _toss() -> void:
	if _ask_wait > 0.0:
		return
	var way := _forward(_heading)
	var at := _spot
	var level := _sim.levels[_level]
	var helped := false
	if _up and level.up():
		var time := _GAME.PEEL_AIR + 0.15
		var there := level.x
		if level.slip <= 0.0 and level.wind <= 0.0:
			there = move_toward(level.x, level.to, _GAME.BOSS_PACE * minf(time, maxf(level.next, 0.0)))
		var away := Vector2(there, _GAME.BOSS_Z) - _spot
		if away.length() < _AIM_FAR and absf(wrapf(_way(away) - _heading, -180.0, 180.0)) < _AIM:
			at = Vector2(there, _GAME.BOSS_Z)
			_heading = _way(away)
			helped = true
	if not helped:
		var far := 0.5
		while far <= _THROW:
			var next := _spot + way * far
			if not _peel_fits(next):
				break
			at = next
			far += 0.5
	_ask_wait = 1.0
	_report("throw", _level, at.x, at.y, _heading)
	var actor := _actor()
	if actor != null:
		actor.play_gesture("throw", 2.0, false)


func _peel_fits(at: Vector2) -> bool:
	if absf(at.x) > 43.5 or absf(at.y) > 43.5:
		return false
	if at.x < -27.5 and at.y < _GAME.RAMP_FOOT:
		if at.y > -2.0:
			return at.x > _GAME.RAMP_LOW and at.x < _GAME.RAMP_HIGH
		return _up and at.y > -12.0
	if _up and at.y < _GAME.RAMP_FOOT:
		return false
	for solid: _GAME.Solid in _plans[_level].solids:
		if solid.away(at.x, at.y) < 0.6:
			return false
	return true


func _try_hits() -> void:
	if _hurt > 0.0 or _sim.opened():
		return
	var level := _sim.levels[_level]
	var ground := _ground()
	for index: int in level.wheels.size():
		var wheel := level.wheels[index]
		if wheel.state == _GAME.Wheel.NONE:
			continue
		var on_ramp := wheel.state == _GAME.Wheel.RAMP
		var at := Vector2(lerpf(wheel.was_x, wheel.x, _part), lerpf(wheel.was_z, wheel.z, _part))
		if absf((_GAME.ramp_y(at.y) if on_ramp else 0.0) - ground) > 4.0:
			continue
		var off := _spot - at
		var along := absf(off.y) if on_ramp else absf(off.x * wheel.ux + off.y * wheel.uz)
		var side := absf(off.x) if on_ramp else absf(off.y * wheel.ux - off.x * wheel.uz)
		if side < 2.2 and along < 3.0:
			_take_hit(2)
			return
	if _up:
		if level.up() and level.slip <= 0.0 and _spot.distance_to(Vector2(_boss.position.x, _GAME.BOSS_Z)) < _BOSS_WIDE + 0.15:
			_take_hit(3)
		return
	for index: int in level.carts.size():
		if level.carts[index].slip > 0.0:
			continue
		var look := _carts[index]
		var off := _spot - look.at
		if (absf(off.dot(look.way)) < 4.2 and absf(off.dot(look.way.orthogonal())) < 2.9) or _spot.distance_to(look.man_at) < 2.0:
			_take_hit(1)
			return


func _take_hit(base: int) -> void:
	var loadout := _loadout()
	_sfx(_HIT)
	_report("bump", base, _spot.x, _spot.y, 0.0)
	if loadout != null:
		# Hits grow with the stars.
		loadout.take_damage(base + int(round(float(base) * 9.0 * _RULES.star_part(_stars))))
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


## One slice of cake on each floor for each Toon. At full Laff it waits.
func _try_cake() -> void:
	var here := _floors[_level]
	if here.eaten or _up or _slip > 0.0 or _spot.distance_to(_plans[_level].cake()) > _CAKE_REACH:
		return
	var loadout := _loadout()
	if loadout == null or loadout.hp <= 0 or loadout.hp >= loadout.max_hp:
		return
	here.eaten = true
	var had := loadout.hp
	_toon.call("heal", _RULES.small_heal(_stars))
	_report("drink", _level, float(loadout.hp - had), 0.0, 0.0)
	_report_laff(loadout)
	_sfx(_BITE)
	_float_laff(_actor(), loadout.hp - had)


func _float_laff(actor: ToonActor, gained: int) -> void:
	var fight := _street_fight()
	if fight == null or actor == null or gained <= 0 or _behind > 0.5:
		return
	fight.call("_float_hp", actor, "+%d" % gained, _HEAL_INK)
	# The camera is further away here than in a battle.
	if actor.has_meta("hp_text") and actor.get_meta("hp_text") is Label3D:
		(actor.get_meta("hp_text") as Label3D).pixel_size = 0.035


# ---- The lift ----


## Whoever stands on it as it leaves rides along. After the last Big Cheese falls it goes as
## soon as someone is on it, and straight to the top.
func _try_board(delta: float) -> void:
	if not _up or _spot.y > -12.6 or _level >= _GAME.FLOORS - 1:
		_board_wait = 0.0
		return
	if _sim.opened():
		_board_wait += delta
		if _board_wait >= _EXPRESS_WAIT and _cage_high < 0.05:
			_begin_ride(_GAME.FLOORS - 1)
		return
	var at := fposmod(_sim.lift_age(_level), _GAME.LIFT_ROUND)
	if at >= _GAME.LIFT_WAIT and at < _GAME.LIFT_WAIT + 0.6:
		_begin_ride(_level + 1)


func _begin_ride(to: int) -> void:
	_end_hop()
	_riding = true
	_ride_age = 0.0
	_ride_level = _level
	_ride_to = to
	_ride_swapped = false
	_ride_from = _spot
	_ride_time = _GAME.LIFT_UP if to == _level + 1 and not _sim.opened() else maxf(_EXPRESS_FLOOR * float(to - _level), 1.8)
	_board_wait = 0.0
	_slip = 0.0
	_speed = 0.0
	_sfx(_LIFTING, 0.7, _ride_time)
	var actor := _actor()
	if actor != null:
		actor.clear_gesture()


## How high the Toon is, on the floor that is drawn. Half way up the floors are swapped.
func _ride_high() -> float:
	var t := smoothstep(0.0, 1.0, _ride_age / _ride_time)
	return lerpf(_GAME.DECK, _GAME.TALL, t) - (_GAME.TALL if _ride_swapped else 0.0)


func _ride(delta: float) -> void:
	if _walk_out > 0.0:
		# A few steps off the lift, by himself.
		_walk_out -= delta
		var goal := _plans[_level].arrive
		_heading = _way(goal - _spot) if _spot.distance_to(goal) > 0.1 else 0.0
		_spot = _spot.move_toward(goal, _RUN * delta)
		_speed = _RUN
		_place()
		_toon.call("walk_held", _RUN, delta)
		if _spot.distance_to(goal) < 0.05 or _walk_out <= 0.0:
			_walk_out = 0.0
			_spot = goal
			_hurt = maxf(_hurt, _ARRIVE_SAFE)
		return
	_ride_age += delta
	var t := clampf(_ride_age / _ride_time, 0.0, 1.0)
	if not _ride_swapped:
		_spot = _ride_from.lerp(_GAME.LIFT, smoothstep(0.0, 0.3, t))
		# He turns round to look out over the gate.
		_heading = lerp_angle(deg_to_rad(_heading), PI, 1.0 - exp(-8.0 * delta)) * 180.0 / PI
		if t >= 0.5:
			_swap_floor()
	if _ride_age >= _ride_time or _ride_age >= _STUCK - 1.4:
		_end_ride()
		return
	_toon.call("visit_friend", _to_world(Vector3(_spot.x, _ride_high(), _spot.y)), _world_way())
	_toon.call("walk_held", 0.0, delta)


func _swap_floor() -> void:
	var turned := (_ride_to - _ride_level) % 2 != 0
	_ride_swapped = true
	_show_level(_ride_to)
	_floors[_level].cover.visible = false
	_up = false
	_climb = 0.0
	_spot = _GAME.LIFT_TOP
	_heading = 0.0
	_hurt = _ride_time + 2.0 + _ARRIVE_SAFE
	# The same place seen from the next floor, which is turned half round. The express from
	# the second floor to the top is a cut instead.
	_look_at = Vector3(-_look_at.x, _look_at.y - _GAME.TALL, -_look_at.z) if turned else Vector3(_spot.x * 0.8, -6.0, _spot.y)
	_report("up", _level, 0.0, 0.0, 0.0)


func _end_ride() -> void:
	if not _riding:
		return
	if not _ride_swapped:
		_swap_floor()
	_riding = false
	_follow = 2.5
	_floors[_level].cover.visible = true
	if _floors[_level].top_cage != null:
		_floors[_level].top_cage.position.y = 0.0
	_hurt = 2.0 + _ARRIVE_SAFE
	_walk_out = 0.0 if _finished else 2.0
	_jump_was = true
	if _finished:
		_spot = _plans[_level].arrive
		_place()
		return
	_sfx(_GATE, 0.6)
	if not _sim.opened():
		_hint("floor%d" % _level, "Floor %d: %s%s" % [_level + 1, _plans[_level].called, ". Top of the ladder!" if _level == _GAME.FLOORS - 1 else ""], 3.0)


# ---- Jokes ----


func _throw_joke(index: int, level: int, from: Vector2, to: Vector2) -> void:
	if index < 0 or index >= _jokes.size() or _jokes[index].age >= 0.0:
		return
	var joke := _jokes[index]
	joke.from = Vector3(from.x, _GAME.ground(from.x, from.y) + 3.0, from.y)
	joke.at = Vector3(to.x, _GAME.ground(to.x, to.y), to.y)
	joke.age = 0.0
	joke.node.visible = not joke.asked


func _gather() -> void:
	for index: int in _jokes.size():
		var joke := _jokes[index]
		if joke.level != _level or joke.age < 0.5 or joke.asked or absf(joke.at.y - _ground()) > 3.0:
			continue
		if _spot.distance_to(Vector2(joke.at.x, joke.at.z)) < 2.2:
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


## He paces, stops where the wheel will come down, holds it over his head and lets it go.
func _draw_boss(delta: float) -> void:
	var level := _sim.levels[_level]
	var x := lerpf(level.was_x, level.x, _part)
	_boss.position = Vector3(x, _GAME.DECK, _GAME.BOSS_Z)
	_boss_ball.visible = false
	_boss_tag.visible = level.up() and _need_now > 1 and not _riding
	if _boss_tag.visible:
		var words := "%d/%d" % [mini(level.slips, _need_now - 1), _need_now]
		if _boss_tag.text != words:
			_boss_tag.text = words
		_boss_tag.position = Vector3(x, _GAME.DECK + 11.5, _GAME.BOSS_Z)
	if not level.up():
		_draw_fall(_sim.age + _part * _TICK - level.down_at)
		return
	_boss.visible = true
	_boss_whole(true)
	var goal := 0.0
	if level.slip > 0.0:
		_boss.play_attack("slip-forward", _GAME.SLIP_TIME - level.slip)
	elif level.wind > 0.0:
		var t := 1.0 - (level.wind - _part * _TICK) / _GAME.WIND_TIME
		_boss.play_attack("reach", t * 1.2)
		_hold_wheel(x, t)
	elif level.rolls > 0 and level.next > _GAME.every(_stars, _level) - _GAME.WIND_TIME - 0.6:
		_boss.play_attack("throw-object", 0.8 + _GAME.every(_stars, _level) - _GAME.WIND_TIME - level.next)
	else:
		var moving := absf(level.x - level.was_x) > 0.001 and not _sim.opened()
		if moving:
			goal = 90.0 if level.x > level.was_x else -90.0
		_boss.play_step(moving, delta)
	_boss_h = rad_to_deg(lerp_angle(deg_to_rad(_boss_h), deg_to_rad(goal), 1.0 - exp(-12.0 * delta)))
	_boss.rotation_degrees.y = _boss_h


func _hold_wheel(x: float, t: float) -> void:
	_boss_ball.visible = true
	_boss_ball.scale = Vector3.ONE * clampf(t * 3.0, 0.1, 1.0)
	_boss_ball.position = Vector3(x, _GAME.DECK + 9.4 + 3.0 * _boss_ball.scale.x, _GAME.BOSS_Z + 0.6)
	_boss_ball.rotation_degrees.y = 90.0


## The last slip, then the battle's own ending from its last spins to the bang.
func _draw_fall(since: float) -> void:
	_boss.rotation_degrees.y = _boss_h
	if since < _FALL_LOSE:
		_boss.visible = true
		_boss_whole(true)
		_boss.play_attack("slip-forward", since + 0.15)
		return
	var clip := _LOSE_FROM + (since - _FALL_LOSE) * _LOSE_RATE
	if clip >= 5.8:
		_boss.visible = false
		return
	_boss.visible = true
	_boss_whole(false)
	_boss.play_lose(clip)
	if clip >= _LOSE_BOOM and not _boss_boomed[_level]:
		_boss_boomed[_level] = true
		_boom(_boss.position + Vector3(0.0, 6.0, 0.0), 1.6)
		_sfx(_APART, 0.8)
		_shake = maxf(_shake, 3.0)


func _draw_carts(delta: float) -> void:
	var level := _sim.levels[_level]
	for index: int in _carts.size():
		var look := _carts[index]
		var shown := index < level.carts.size()
		look.node.visible = shown
		look.man.visible = shown
		if not shown:
			continue
		var cart := level.carts[index]
		var far := lerpf(cart.was, cart.far, _part)
		cart.loop.at(far - _PUSH_BACK)
		look.man_at = Vector2(cart.loop.x, cart.loop.z)
		look.man.position = Vector3(cart.loop.x, 0.0, cart.loop.z)
		# A Cog's front is the other way around from a cart's.
		look.man.rotation.y = atan2(-cart.loop.way_x, -cart.loop.way_z)
		cart.loop.at(far)
		look.at = Vector2(cart.loop.x, cart.loop.z)
		look.way = Vector2(cart.loop.way_x, cart.loop.way_z)
		look.node.position = Vector3(cart.loop.x, 0.0, cart.loop.z)
		look.node.rotation.y = atan2(cart.loop.way_x, cart.loop.way_z)
		for wheel: Node3D in look.wheels:
			if wheel != null:
				wheel.rotation.x = far / 0.55
		if cart.slip > 0.0:
			look.man.play_attack("slip-forward", _GAME.SLIP_TIME - cart.slip)
		else:
			look.man.play_step(cart.far != cart.was, delta)


func _draw_wheels() -> void:
	var level := _sim.levels[_level]
	for index: int in _wheels.size():
		var wheel := level.wheels[index]
		var node := _wheels[index]
		node.visible = wheel.state != _GAME.Wheel.NONE
		if not node.visible:
			continue
		var x := lerpf(wheel.was_x, wheel.x, _part)
		var z := lerpf(wheel.was_z, wheel.z, _part)
		var on_ramp := wheel.state == _GAME.Wheel.RAMP
		_put_wheel(node, x, z, -90.0 if on_ramp else lerpf(-90.0, wheel.angle, clampf(wheel.far / 4.0, 0.0, 1.0)), wheel.rolled, on_ramp)


func _put_wheel(node: Node3D, x: float, z: float, turn: float, rolled: float, on_ramp: bool) -> void:
	var high := 3.0
	if on_ramp:
		# It comes down out of his hands before it rolls.
		var held := clampf(1.0 - rolled / 6.0, 0.0, 1.0)
		high += _GAME.ramp_y(z) + 7.0 * held * held
	node.position = Vector3(x, high, z)
	node.basis = Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.BACK, -rolled / 3.0)


func _draw_peels() -> void:
	var level := _sim.levels[_level]
	for slot: int in _peels.size():
		var peel := level.peels[slot]
		var node := _peels[slot]
		node.visible = peel.left > 0.0
		if not node.visible:
			continue
		var rest := Vector3(peel.x, _GAME.ground(peel.x, peel.z) + 0.15, peel.z)
		if peel.air > 0.0:
			var t := clampf(1.0 - (peel.air - _part * _TICK) / _GAME.PEEL_AIR, 0.0, 1.0)
			var from: Vector3 = _peel_from.get(_level * _GAME.Sim.PEELS + slot, rest)
			node.position = from.lerp(rest, t) + Vector3(0.0, 12.0 * t * (1.0 - t), 0.0)
			node.rotation = Vector3(t * 9.0, t * 5.0, 0.0)
		else:
			node.position = rest
			# It fades out of the way by shrinking.
			node.rotation = Vector3(0.0, float(peel.serial) * 1.7, 0.0)
			node.scale = Vector3.ONE * 0.7 * clampf(peel.left / 0.4, 0.05, 1.0)
			continue
		node.scale = Vector3.ONE * 0.7
	for index: int in _in_hand.size():
		var peer := _me() if index == 0 else (_peers[index - 1] if index - 1 < _peers.size() else 0)
		var node := _in_hand[index]
		node.visible = peer != 0 and _sim.holds.has(peer) and _hands.has(peer) and is_instance_valid(_hands[peer]) and (index == 0 or int(_sim.where.get(peer, 0)) == _level)
		if node.visible:
			node.global_position = _hands[peer].global_position + Vector3(0.0, 0.15, 0.0)
			node.rotation.y = _now * 1.5


func _draw_lift(delta: float) -> void:
	var here := _floors[_level]
	if _riding and _ride_swapped and here.top_cage != null:
		here.top_cage.position.y = _ride_high()
	if here.cage == null:
		return
	var age := _sim.lift_age(_level) + _part * _TICK
	if _level == 0 or age < 1.0:
		var drop := smoothstep(0.0, 1.0, age / 0.6)
		if drop > 0.0 and here.gate.visible and drop < 0.3 and not _hints.has("gate%d" % _level):
			_hints["gate%d" % _level] = true
			_near_sfx(_GATE, _GAME.LIFT, 0.9)
		here.gate.position.y = here.gate_rest - 11.0 * drop
		here.gate.visible = drop < 0.99
	else:
		here.gate.visible = false
	var was := _cage_high
	if _riding and not _ride_swapped:
		_cage_high = _ride_high() - _GAME.DECK
	elif _sim.opened():
		# From now on it waits below for whoever is left.
		_cage_high = move_toward(_cage_high, 0.0, 8.0 * delta)
	else:
		_cage_high = _GAME.lift_high(age) * (_GAME.TALL - _GAME.DECK)
		if was < 0.02 and _cage_high >= 0.02 and not _riding:
			_near_sfx(_LIFTING, _GAME.LIFT, 0.5, _GAME.LIFT_UP)
	here.cage.position.y = _GAME.DECK + _cage_high
	here.cage.visible = _cage_high < 9.0


func _crumble(at: Vector3) -> void:
	for burst: Burst in _bursts:
		if burst.age < 0.0:
			burst.at = at
			burst.age = 0.0
			return


## Eight bits of cheese fly up and fall for each wheel that breaks.
func _draw_bits(delta: float) -> void:
	for index: int in _bursts.size():
		var burst := _bursts[index]
		if burst.age < 0.0:
			continue
		burst.age += delta
		var done := burst.age > 0.75
		var t := burst.age / 0.75
		for bit: int in _BITS:
			var number := index * _BITS + bit
			if done:
				_bits.set_instance_transform(number, _nowhere())
				continue
			var way := Vector2.from_angle(TAU * (float(bit) + 0.3) / float(_BITS)) * (3.5 + float(bit % 3) * 1.6)
			var place := burst.at + Vector3(way.x * t, (3.0 + float(bit % 2) * 2.0) * 4.0 * t * (0.75 - t), way.y * t)
			var turn := Basis(Vector3(way.y, 1.0, -way.x).normalized(), t * 9.0)
			_bits.set_instance_transform(number, Transform3D(turn.scaled(Vector3.ONE * (1.5 - 0.3 * float(bit % 3)) * (1.0 - t * t * 0.7)), place))
		if done:
			burst.age = -1.0


func _boom(at: Vector3, size: float) -> void:
	if _boom_mats.is_empty():
		return
	for boom: Boom in _booms:
		if boom.age < 0.0:
			boom.age = 0.0
			boom.node.position = at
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


func _draw_door() -> void:
	if _opened_at < 0.0 or _level != _GAME.FLOORS - 1:
		return
	var turn := 105.0 * smoothstep(0.0, 1.0, (_now - _INTRO_TIME - _opened_at) / _DOOR_TIME)
	if _doors[0] != null:
		_doors[0].rotation_degrees.y = -turn
	if _doors[1] != null:
		_doors[1].rotation_degrees.y = turn


func _draw_jokes(delta: float) -> void:
	for index: int in _jokes.size():
		var joke := _jokes[index]
		if joke.age < 0.0 or not joke.node.visible:
			continue
		joke.age += delta
		if joke.level != _level:
			continue
		var t := minf(joke.age / 0.5, 1.0)
		joke.node.position = joke.from.lerp(joke.at, t) + Vector3(0.0, 1.4 * t + 14.0 * t * (1.0 - t) + 0.25 * sin(joke.age * 3.0), 0.0)
		# Tipped up at the camera, and swinging a little.
		joke.node.rotation = Vector3(-0.5, sin(joke.age * 2.0) * 0.5, 0.0)


func _draw_cakes() -> void:
	var here := _floors[_level]
	here.cake.visible = not here.eaten
	here.tag.visible = not here.eaten and not _left and not _finished


## One arrow points the way, and one bobs over the nearest bowl until the first banana.
func _draw_arrows() -> void:
	var goal := Vector2.ZERO
	var shown := not _left and not _finished and not _sad and not _riding and _walk_out <= 0.0
	var foot := Vector2(_GAME.RAMP_X, _GAME.RAMP_FOOT + 0.5)
	var level := _sim.levels[_level]
	if _sim.opened() and _level == _GAME.FLOORS - 1:
		goal = _EXIT_AT
	elif not level.up():
		goal = _GAME.LIFT if _up else foot
		shown = shown and _level < _GAME.FLOORS - 1
	elif _hold:
		goal = Vector2(_boss.position.x, _GAME.BOSS_Z) if _up else foot
	else:
		var near := INF
		for bowl: Vector2 in _plans[_level].bowls:
			if _spot.distance_squared_to(bowl) < near:
				near = _spot.distance_squared_to(bowl)
				goal = bowl
		if _up:
			goal = foot
	_pointer.visible = shown
	if shown:
		var away := goal - _spot
		_pointer.position = Vector3(_spot.x, 6.5 + _high + _ground(), _spot.y)
		if away.length_squared() > 0.04:
			away = away.normalized()
			var ahead := Vector3(away.x, 0.0, away.y)
			_pointer.basis = Basis(ahead, Vector3.UP.cross(ahead), Vector3.UP)
	_bowl_arrow.visible = shown and level.up() and not _hints.has("climb")
	if _bowl_arrow.visible:
		_bowl_arrow.position = Vector3(goal.x, 8.0 + sin(_now * 4.0) * 0.8, goal.y)
		# The art points right, so a quarter turn points it down at the bowl.
		_bowl_arrow.basis = Basis(Vector3.DOWN, Vector3.LEFT, Vector3.BACK)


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
	for index: int in _GAME.FLOORS:
		var level := _sim.levels[index]
		_hud.set_rung(index, 0 if not level.up() else _need_now - mini(level.slips, _need_now - 1))
	var here := _sim.levels[_level]
	_hud.boss_at = Vector2(_boss.position.x, _GAME.BOSS_Z) if here.up() else Vector2.INF
	for index: int in _hud.cart_at.size():
		_hud.cart_at[index] = _carts[index].at if index < here.carts.size() else Vector2.INF
	for index: int in _hud.wheel_at.size():
		_hud.wheel_at[index] = Vector2(here.wheels[index].x, here.wheels[index].z) if here.wheels[index].state != _GAME.Wheel.NONE else Vector2.INF
	var cake := _plans[_level].cake()
	if _spot.distance_to(cake) < 20.0 and not _riding:
		_hints["cake%d" % _level] = true
		var loadout := _loadout()
		if loadout != null and loadout.hp * 2 < loadout.max_hp and not _floors[_level].eaten:
			_hint("cake", "Break room cake gives Laff!\nOne slice from each.", 4.0)
	_hud.cake_at = cake if _hints.has("cake%d" % _level) and not _floors[_level].eaten else Vector2.INF
	_hud.move_marks()
	_face(0, _actor(), _spot, _level, not _left)
	for index: int in 3:
		var actor: ToonActor = _pals[index] if index < _pals.size() and is_instance_valid(_pals[index]) else null
		var at := _to_local(actor.global_position) if actor != null else Vector3.ZERO
		var level := int(_sim.where.get(_peers[index], 0)) if actor != null else 0
		_face(index + 1, actor, Vector2(at.x, at.z), level, actor != null and not actor.has_meta("gone_sad") and absf(at.x) < 52.0 and absf(at.z) < 52.0)


func _face(index: int, actor: ToonActor, at: Vector2, level: int, shown: bool) -> void:
	if not _faces_done[index] and actor != null:
		_faces_done[index] = true
		_hud.dress_face(index, actor.species(), actor.head_color())
	shown = shown and _faces_done[index]
	_hud.place_face(index, at, shown and level == _level)
	_hud.place_climber(index, level, shown)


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
	var near := 1.0 - _spot.distance_to(at) / 75.0
	if near > 0.05 and _begun:
		_sfx(path, volume * near, seconds)


func _tick_voices(delta: float) -> void:
	for index: int in _cut.size():
		if _cut[index] > 0.0:
			_cut[index] -= delta
			if _cut[index] <= 0.0:
				_voices[index].stop()


## The nearest wheel is heard rolling.
func _roll_sound() -> void:
	var near := INF
	if not _finished and not _left:
		for wheel: _GAME.Wheel in _sim.levels[_level].wheels:
			if wheel.state != _GAME.Wheel.NONE:
				near = minf(near, _spot.distance_to(Vector2(wheel.x, wheel.z)))
	var rolling := near < 45.0
	if rolling:
		_loop.volume_db = linear_to_db(maxf(0.7 * (1.0 - near / 45.0), 0.001))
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


## Heading 0 looks away from the camera, whichever way this floor is turned.
func _forward(heading: float) -> Vector2:
	var turn := deg_to_rad(heading)
	return Vector2(-sin(turn), -cos(turn))


func _way(toward: Vector2) -> float:
	return rad_to_deg(atan2(-toward.x, -toward.y))


## From a place on this Toon's floor to the street, and back.
func _to_world(at: Vector3) -> Vector3:
	return _root.global_transform * (_frame(_level) * at)


func _to_local(at: Vector3) -> Vector3:
	return _frame(_level).affine_inverse() * _root.to_local(at)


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


# ---- The screen ----


## The message, the stopwatch, the Jokes, a ladder of four steps and a map of this floor.
## Everything is set up once. A word is only written again when it changes.
class Hud:
	extends CanvasLayer
	const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
	const _MEMO_ART := "res://assets/buildings/field_office/field_memo_card_0.png"
	const _MAP_FRAME := "res://assets/buildings/field_office/minimap_frame.png"
	const _HEADS: Dictionary[String, Texture2D] = {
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
	const _MAP_SCALE := 0.225
	const _GOLD := Color(1.0, 0.8, 0.12)
	const _GREEN := Color(0.3, 0.8, 0.3)
	const _RED := Color(0.9, 0.2, 0.15)
	const _PINK := Color(1.0, 0.55, 0.75)
	const _RIM := Color(0.3, 0.14, 0.06)
	var boss_at := Vector2.INF
	var cake_at := Vector2.INF
	var cart_at := PackedVector2Array([Vector2.INF, Vector2.INF])
	var wheel_at := PackedVector2Array([Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF])
	var _message: Label
	var _left := 0.0
	var _clock: TextureRect
	var _clock_num: Label
	var _seconds := -1
	var _digits := 0
	var _urgent := false
	var _memo_icon: TextureRect
	var _memo_num: Label
	var _ladder: Control
	var _title: Label
	## Slips each Big Cheese still needs. 0 is beaten.
	var _rungs := PackedInt32Array([1, 1, 1, 1])
	var _climbers: Array[TextureRect] = []
	var _climb_at := PackedInt32Array([-1, -1, -1, -1])
	var _map: Control
	var _room: Control
	var _marks: Control
	var _faces: Array[TextureRect] = []
	var _plan: _GAME.Plan
	var _opened := false
	var _view := Vector2.ZERO
	var _box := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

	func _init() -> void:
		layer = 22
		visible = false

	func _ready() -> void:
		_build_map()
		_ladder = _blank()
		_ladder.draw.connect(_draw_ladder)
		for index: int in 4:
			_climbers.append(_head(_ladder))
		_ladder.move_child(_climbers[0], -1)
		_title = _words()
		_title.text = "CORPORATE LADDER:"
		_memo_icon = TextureRect.new()
		_memo_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_memo_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var sheet := load(_MEMO_ART) as Texture2D
		if sheet != null:
			var part := AtlasTexture.new()
			part.atlas = sheet
			part.region = Rect2(Vector2(0.508, 0.016) * sheet.get_size(), Vector2(0.359, 0.718) * sheet.get_size())
			_memo_icon.texture = part
		_memo_icon.visible = false
		add_child(_memo_icon)
		_memo_num = _words()
		_memo_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_memo_num.visible = false
		_message = _words()
		_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_clock = TextureRect.new()
		_clock.texture = _CLOCK
		_clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clock)
		_clock_num = _words()

	static func files() -> PackedStringArray:
		return PackedStringArray([_MEMO_ART, _MAP_FRAME])

	## A line with no time stays until the next one.
	func say(line: String, seconds: float = 0.0) -> void:
		_left = seconds
		if _message.text != line:
			_message.text = line

	func tick(delta: float) -> void:
		if _left > 0.0:
			_left -= delta
			if _left <= 0.0:
				_message.text = ""
		var view := get_viewport().get_visible_rect().size
		if view != _view and view.y >= 1.0:
			_view = view
			_lay_out()

	func set_clock(seconds: float) -> void:
		var shown := ceili(maxf(seconds, 0.0))
		if shown == _seconds:
			return
		_seconds = shown
		_clock_num.text = str(shown)
		var digits := 3 if shown > 99 else (2 if shown > 9 else 1)
		if digits != _digits or (shown <= 5) != _urgent:
			_digits = digits
			_urgent = shown <= 5
			_style_clock()

	func set_memos(count: int) -> void:
		_memo_icon.visible = count > 0
		_memo_num.visible = count > 0
		_memo_num.text = str(count)

	func set_rung(index: int, left: int) -> void:
		if _rungs[index] != left:
			_rungs[index] = left
			_ladder.queue_redraw()

	func open_exit() -> void:
		_opened = true
		_room.queue_redraw()

	func show_plan(plan: _GAME.Plan) -> void:
		_plan = plan
		_room.queue_redraw()

	## A Toon's face, on the map and on the ladder. Face 0 is always this player's own.
	func dress_face(index: int, species: String, ink: Color) -> void:
		for face: TextureRect in [_faces[index], _climbers[index]]:
			face.texture = _HEADS[species if _HEADS.has(species) else "d"]
			face.modulate = ink

	func place_face(index: int, at: Vector2, shown: bool) -> void:
		var face := _faces[index]
		face.visible = shown
		if shown:
			face.position = _spot(at) - face.size * 0.5

	## Which step of the ladder a Toon is on.
	func place_climber(index: int, level: int, shown: bool) -> void:
		var step := level if shown else -1
		if _climb_at[index] == step:
			return
		_climb_at[index] = step
		_climbers[index].visible = shown
		if shown:
			_climbers[index].position = _step_box(level).position + Vector2((float(index) - 1.5) * _climbers[index].size.x * 0.62 + _step_box(level).size.x * 0.5 - _climbers[index].size.x * 0.5, -_climbers[index].size.y * 0.95)

	func move_marks() -> void:
		_marks.queue_redraw()

	func _blank() -> Control:
		var made := Control.new()
		made.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(made)
		return made

	func _words() -> Label:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(label)
		return label

	func _head(parent: Control) -> TextureRect:
		var face := TextureRect.new()
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.visible = false
		parent.add_child(face)
		return face

	func _build_map() -> void:
		_map = _blank()
		var frame := TextureRect.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.texture = load(_MAP_FRAME) as Texture2D
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		_map.add_child(frame)
		_room = Control.new()
		_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_room.draw.connect(_draw_room)
		_map.add_child(_room)
		_marks = Control.new()
		_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marks.draw.connect(_draw_marks)
		_map.add_child(_marks)
		for index: int in 4:
			_faces.append(_head(_marks))
		# This player's own face stays on top.
		_marks.move_child(_faces[0], -1)

	func _px(height: float) -> int:
		return maxi(int(round(height * _view.y * 0.5)), 8)

	func _style_clock() -> void:
		var size := 0.45 * (0.2 if _digits > 2 else (0.27 if _digits == 2 else 0.34))
		ToonGui.style_label(_clock_num, Color(1, 0, 0) if _urgent else Color.BLACK, _px(size), Color(0, 0, 0, 0), 0)
		ToonGui.clock_number(_clock_num, _clock.get_rect())

	## The same places as the Office Maze: 1 is half the screen's height.
	func _lay_out() -> void:
		var unit := _view.y * 0.5
		var edge := _view.x / _view.y
		ToonGui.style_label(_message, Color(1.0, 1.0, 0.0), _px(0.09), Color(0, 0, 0, 0), 0)
		_message.add_theme_font_override("font", ToonGui.sign_font())
		_message.add_theme_color_override("font_shadow_color", Color(0.3, 0.3, 0.3))
		_message.add_theme_constant_override("shadow_offset_x", maxi(int(0.0054 * unit), 1))
		_message.add_theme_constant_override("shadow_offset_y", maxi(int(0.0054 * unit), 1))
		ToonGui.place(_message, _view, 0.0, -0.5, minf(2.7, edge * 1.6), 0.2)
		ToonGui.place(_ladder, _view, 0.0, -0.82, 0.92, 0.32)
		ToonGui.style_label(_title, Color.WHITE, _px(0.05), Color(0.25, 0.1, 0.03), 4)
		_title.add_theme_font_override("font", ToonGui.suit_font())
		ToonGui.place(_title, _view, -0.2, -0.695, 0.7, 0.06)
		var left := -edge + 0.42
		ToonGui.place(_memo_icon, _view, left, -0.875, 0.2, 0.2)
		ToonGui.style_label(_memo_num, Color(1.0, 1.0, 0.0), _px(0.11), Color(0.2, 0.2, 0.2), 3)
		ToonGui.place(_memo_num, _view, left + 0.24, -0.875, 0.3, 0.14)
		# The friends button has the corner, so the stopwatch hangs under it.
		ToonGui.place(_clock, _view, edge - 0.17, 0.5, 0.334, 0.328)
		_style_clock()
		var wide := 2.5 * _MAP_SCALE * unit
		_map.size = Vector2.ONE * wide
		_map.position = Vector2(_view.x - 0.283 * unit - wide * 0.5, unit + 0.71 * unit - wide * 0.5)
		_room.size = Vector2.ONE * 2.0 * _MAP_SCALE * unit
		_room.position = (_map.size - _room.size) * 0.5
		_marks.size = _room.size
		_marks.position = _room.position
		for face: TextureRect in _faces:
			face.size = _room.size * 0.13
		for index: int in _climbers.size():
			_climbers[index].size = Vector2.ONE * 0.085 * unit
			_climb_at[index] = -2
		_ladder.queue_redraw()
		_room.queue_redraw()
		_marks.queue_redraw()

	## A place on the floor, 90 across, on the map.
	func _spot(at: Vector2) -> Vector2:
		return (at / 92.0 + Vector2(0.5, 0.5)) * _marks.size

	func _block(low: Vector2, high: Vector2, ink: Color) -> void:
		_room.draw_rect(Rect2(_spot(low), _spot(high) - _spot(low)), ink)

	func _draw_room() -> void:
		_block(Vector2(-46.0, -46.0), Vector2(46.0, 46.0), _RIM)
		_block(Vector2(-44.5, -44.5), Vector2(44.5, 44.5), Color(0.82, 0.66, 0.46))
		if _plan == null:
			return
		# The ramp and the landing.
		_block(Vector2(-45.0, -36.0), Vector2(-27.0, 0.0), Color(0.66, 0.34, 0.2))
		_block(Vector2(-41.5, -2.0), Vector2(-30.5, 32.0), Color(0.75, 0.16, 0.14))
		for solid: _GAME.Solid in _plan.solids:
			if solid.kind == "bowl":
				continue
			var ink := Color(0.36, 0.17, 0.09) if solid.kind == "wall" else Color(0.6, 0.42, 0.27)
			if solid.kind == "break":
				ink = Color(0.5, 0.4, 0.36)
			for index: int in 4:
				var x := solid.hx if index == 1 or index == 2 else -solid.hx
				var z := solid.hz if index > 1 else -solid.hz
				if solid.kind == "wall":
					# Thin walls have to show on a small map.
					x += 0.35 * signf(x)
					z += 0.35 * signf(z)
				_box[index] = _spot(Vector2(solid.x + x * solid.cos_h + z * solid.sin_h, solid.z - x * solid.sin_h + z * solid.cos_h))
			_room.draw_colored_polygon(_box, ink)
		if _plan.level == _GAME.FLOORS - 1:
			_block(Vector2(-8.0, -46.0), Vector2(8.0, -42.5), _GREEN if _opened else _RED)

	func _draw_marks() -> void:
		var one := _marks.size.x / 92.0
		if _plan != null:
			for bowl: Vector2 in _plan.bowls:
				_dot(bowl, 2.6 * one, Color(1.0, 0.95, 0.2))
		_dot(cake_at, 3.0 * one, _PINK)
		for at: Vector2 in cart_at:
			_dot(at, 2.8 * one, Color(0.35, 0.3, 0.75))
		for at: Vector2 in wheel_at:
			_dot(at, 2.8 * one, Color(1.0, 0.6, 0.1))
		_dot(boss_at, 3.4 * one, _RED)

	func _dot(at: Vector2, reach: float, ink: Color) -> void:
		if not at.is_finite():
			return
		_marks.draw_circle(_spot(at), reach + 1.0, Color(0.1, 0.1, 0.1))
		_marks.draw_circle(_spot(at), reach, ink)

	## The four steps climb from left to right.
	func _step_box(index: int) -> Rect2:
		var wide := _ladder.size.x / 4.0
		var tall := _ladder.size.y
		var high := tall * (0.26 + 0.13 * float(index))
		return Rect2(wide * float(index), tall - high, wide, high)

	func _draw_ladder() -> void:
		for index: int in 4:
			var box := _step_box(index)
			_ladder.draw_rect(box, _RIM)
			var rim := maxf(box.size.x * 0.03, 1.0)
			var face := box.grow(-rim)
			var ready := index == 0 or _rungs[index - 1] == 0
			_ladder.draw_rect(face, _GREEN if _rungs[index] == 0 else (_GOLD if ready else Color(0.55, 0.53, 0.5)))
			_ladder.draw_rect(Rect2(face.position, Vector2(face.size.x, rim * 2.0)), Color(1.0, 1.0, 1.0, 0.45))
			var at := face.position + Vector2(face.size.x * 0.5, minf(face.size.y * 0.5, face.size.x * 0.3) + rim)
			var reach := face.size.x * 0.17
			if _rungs[index] == 0:
				_ladder.draw_line(at + Vector2(-0.9, 0.0) * reach, at + Vector2(-0.2, 0.75) * reach, Color.WHITE, reach * 0.4, true)
				_ladder.draw_line(at + Vector2(-0.24, 0.75) * reach, at + Vector2(1.0, -0.76) * reach, Color.WHITE, reach * 0.4, true)
				continue
			# One little banana for every slip he still needs.
			for slip: int in _rungs[index]:
				var middle := at + Vector2((float(slip) - float(_rungs[index] - 1) * 0.5) * reach * 1.25, -reach * 0.5)
				_ladder.draw_arc(middle, reach * 0.75, 0.35, PI - 0.35, 10, _RIM, reach * 0.62, true)
				_ladder.draw_arc(middle, reach * 0.75, 0.45, PI - 0.45, 10, Color(1.0, 0.95, 0.25), reach * 0.36, true)
