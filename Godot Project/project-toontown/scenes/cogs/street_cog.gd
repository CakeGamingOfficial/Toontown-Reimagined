extends Node3D
class_name StreetCog

## A street suit flies in, walks the right-hand lane, then flies out.
## A building suit walks out of a cog door and later walks back into one.
## The lane is one loop: right sidewalk to the end, cross, then the other sidewalk back.
## Battles are not started from here.

const _PACKED := preload("res://scenes/boot/packed_file.gd")
const WALK_SPEED := 4.8
const MIN_PATH_POINTS := 40
const MAX_PATH_POINTS := 300
const FROM_SKY := 6.5
## How long a Cog takes to get up from its seat and fly to the battle, and how far apart they go.
const ACROSS := 6.1
const ACROSS_GAP := 0.8
## SuitTimings.fromSuitBuilding and DistributedSuit.STAND_OUTSIDE_DOOR.
const FROM_BUILDING := 2.0
const STAND_OUTSIDE := 2.5
const NEAR_LANE := 10.8
const SKY_HEIGHT := FROM_SKY * WALK_SPEED
const _LEANS := 0.35
const _STANDS := 0.95
const _JUMPS := 1.15
const SPRINGS := 1.45
const _BOW := 9.0
const GROUND_FRAME := 28
const DEFAULT_FPS := 24.0
const _DEPT_NAMES := {
	"c": "Bossbot",
	"l": "Lawbot",
	"m": "Cashbot",
	"s": "Sellbot",
	"p": "Protobot",
}
## Parsed clip files are shared. Each cog only keeps its own mesh instance.
## Frames are baked one at a time. Building every pose in setup() was the street hitch.
static var _clip_files: Dictionary = {}
static var _index_cursor := 0
static var _bake_done := false
static var _pose_seq := 0
const _INDEX_PATHS: PackedStringArray = [
	"res://assets/cogs/anims/a/walk.walk",
	"res://assets/cogs/anims/a/neutral.walk",
	"res://assets/cogs/anims/a/landing.walk",
	"res://assets/cogs/anims/b/walk.walk",
	"res://assets/cogs/anims/b/neutral.walk",
	"res://assets/cogs/anims/b/landing.walk",
	"res://assets/cogs/anims/c/walk.walk",
	"res://assets/cogs/anims/c/neutral.walk",
	"res://assets/cogs/anims/c/landing.walk",
	"res://assets/cogs/props/propeller.walk",
	"res://assets/cogs/anims/robot_a/walk.walk",
	"res://assets/cogs/anims/robot_a/neutral.walk",
	"res://assets/cogs/anims/robot_a/landing.walk",
	"res://assets/cogs/anims/robot_b/walk.walk",
	"res://assets/cogs/anims/robot_b/neutral.walk",
	"res://assets/cogs/anims/robot_b/landing.walk",
	"res://assets/cogs/anims/robot_c/walk.walk",
	"res://assets/cogs/anims/robot_c/neutral.walk",
	"res://assets/cogs/anims/robot_c/landing.walk",
]
const _SHADE := preload("res://scenes/cogs/cog_shade.gdshader")
## DistributedFactorySuit.setVirtual. Additive red, no depth write.
const _LASER := preload("res://scenes/cogs/cog_laser.gdshader")
const _SPOT := preload("res://scenes/battle/spotlight.gd")
const _BLUEPRINT := preload("res://scenes/cogs/cog_blueprint.gdshader")
const _BLUEPRINT_GLOW := preload("res://scenes/cogs/cog_blueprint_glow.gdshader")
## The blast is at 5.4 seconds.
const _FADE_FROM := 5.5
const _FADE_FOR := 0.7
## What a v3.0 Cog says when it comes back for the last time.
const _LASER_LINES: PackedStringArray = ["I've been told I'm very focused.", "You're looking a little light-headed.", "I'm down to the bare beams.", "Third time's the charm. For me."]
const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _WAITER_BLAZER := "res://assets/cogs/cloth/waiter_blazer.png"
const _WAITER_SLEEVE := "res://assets/cogs/cloth/waiter_sleeve.png"
const _WAITER_LEG := "res://assets/cogs/cloth/waiter_leg.png"
const _CORP_ICON := preload("res://assets/gui/cogs/CorpIcon.png")
const _LEGAL_ICON := preload("res://assets/gui/cogs/LegalIcon.png")
const _MONEY_ICON := preload("res://assets/gui/cogs/MoneyIcon.png")
const _SALES_ICON := preload("res://assets/gui/cogs/SalesIcon.png")
const _PROTO_ICON := preload("res://assets/gui/cogs/ProtoIcon.png")
const _MEDALLION := {
	"c": _CORP_ICON,
	"l": _LEGAL_ICON,
	"m": _MONEY_ICON,
	"s": _SALES_ICON,
	"p": _PROTO_ICON,
}
const _TRAFFIC := preload("res://scenes/streets/street_traffic.gd")
## Suit.generateSuit handColor. The glove geom is untextured; setSuitClothes only tints it.
const _CORP_HAND := Color(0.95, 0.75, 0.75)
const _LEGAL_HAND := Color(0.75, 0.75, 0.95)
const _MONEY_HAND := Color(0.65, 0.95, 0.85)
const _SALES_HAND := Color(0.95, 0.75, 0.95)
const _PROTO_HAND := Color(0.78, 0.8, 0.82)
const _HAND_COLOR := {
	"f": _CORP_HAND, "p": _CORP_HAND, "ym": _CORP_HAND, "mm": _CORP_HAND,
	"ds": _CORP_HAND, "hh": _CORP_HAND,
	"cr": Color(0.85, 0.55, 0.55), "tbc": Color(0.75, 0.95, 0.75),
	"bf": _LEGAL_HAND, "dt": _LEGAL_HAND, "ac": _LEGAL_HAND, "bs": _LEGAL_HAND, "bw": _LEGAL_HAND,
	"b": Color(0.95, 0.95, 1.0), "sd": Color(0.5, 0.8, 0.75), "le": Color(0.25, 0.25, 0.5),
	"sc": _MONEY_HAND, "tw": _MONEY_HAND, "bc": _MONEY_HAND, "nc": _MONEY_HAND,
	"mb": _MONEY_HAND, "rb": _MONEY_HAND,
	"pp": Color(1.0, 0.5, 0.6), "ls": Color(0.5, 0.85, 0.75),
	"cc": Color(0.55, 0.65, 1.0),
	"tm": _SALES_HAND, "nd": _SALES_HAND, "gh": _SALES_HAND, "ms": _SALES_HAND,
	"tf": _SALES_HAND, "m": _SALES_HAND, "mh": _SALES_HAND,
	"rd": _PROTO_HAND, "td": _PROTO_HAND, "lr": _PROTO_HAND, "bt": _PROTO_HAND,
	"te": _PROTO_HAND, "ts": _PROTO_HAND, "tk": _PROTO_HAND, "cl": _PROTO_HAND, "mt": _PROTO_HAND,
}

signal departed

var cog_code := ""
var _model_path := ""
var cog_name := ""
var cog_level := 1
var dept := "c"
var body := "c"
var height := 4.0
## From the neck to the top of the head. Only the Protobots set it: their heads
## are tall enough to reach the name card when a pose lifts them.
var head_tall := 0.0
var _head_joint: Node3D

var _points: Array[Vector3] = []
var _route: PackedInt32Array = PackedInt32Array()
var _slot := 0
var _goal := Vector3.ZERO
var _edges_left := 40
var _detail := 2
var _phase := 0
## SuitTimings.victoryDance.
const DANCE_SECONDS := 9.08
var _dance_key := ""
var _fly := 0.0
var _till_land := FROM_SKY
var _impact := 0.0
var _wait := 0.0
var _landing_frames := 1
var _landing_fps := DEFAULT_FPS
var _walk_fps := DEFAULT_FPS
var _neutral_fps := DEFAULT_FPS
var _walk_time := 0.0
var _idle_time := 0.0
var _tray_time := 0.0
var _tray_banks: Dictionary = {}
var _prop_time := 0.0
var _prop_frames := 0
var _prop_fps := DEFAULT_FPS
var _ground := Vector3.ZERO
var _path_ready := false
var _materials: Array[ShaderMaterial] = []
var _source: Dictionary = {}
var _walk: Dictionary = {}
var _neutral: Dictionary = {}
var _landing: Dictionary = {}
var _attacks: Dictionary = {}
var _body_timing: Dictionary = {}
var _propeller: Node3D
var _prop_bank: Dictionary = {}
var _sound: AudioStreamPlayer3D
var _fight_key := ""
## A lured Cog sways in this pose until something wakes it.
var _lured := false
var _lured_time := 0.0
const _COLORS := preload("res://scenes/gui/color_help.gd")
## Suit.healthColors and healthGlowColors. The chest light replaces the badge in a battle.
const _HEALTH_COLORS: Array[Color] = [
	Color(0, 1, 0, 1),
	Color(1, 1, 0, 1),
	Color(1, 0.5, 0, 1),
	Color(1, 0, 0, 1),
	Color(0.3, 0.3, 0.3, 1),
]
const _HEALTH_GLOW: Array[Color] = [
	Color(0.25, 1, 0.25, 0.5),
	Color(1, 1, 0.25, 0.5),
	Color(1, 0.5, 0.25, 0.5),
	Color(1, 0.25, 0.25, 0.5),
	Color(0.3, 0.3, 0.3, 0.0),
]
var _health: Node3D
var _health_disc: MeshInstance3D
var _health_glow: MeshInstance3D
var _health_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _badge: MeshInstance3D
var _health_scale := Vector3.ONE
var _hp := -1
var _max_hp := 1
var _unseen := false
var _health_condition := -1
var _blink := 0.0
var _blink_red := true
static var _health_mesh: ArrayMesh
# MovieUtil.SUIT_LOSE_DURATION. Suit.getLoseActor plays the lose-mod across it.
const LOSE_SECONDS := 8.25
const _SQUASH_FROM := 4.85
const _SQUASH_LOW := 5.2
const _SQUASH_HIGH := 5.42
const _DROP_FROM := 5.7
## These two falls were never exported, and a missing clip leaves the suit standing still.
const _STAND_IN := {"glower": ["magic1"], "slip-backward": ["slip-forward", "squirt-large"], "flail": ["slip-forward", "squirt-large"]}
## When the smoke of a defeat is at its thickest.
const _SHOES_GO := 6.1

var _lose_on := false
var _lose_tried := false
var _lose_age := 0.0
## The server drops a defeated cog when its movie timer ends. A client is
## still playing the lose-mod, so the body stays until that clip finishes.
var _dismissed := false
var _revives := 0
var _laser := false
var _beam := 0
## 3 for a v3.0 Cog, which gets back up twice. 0 for every other kind.
var _version := 0
var is_skelecog: bool:
	get:
		return bool(_source.get("skeleton", false))
var _waiter := false
## One of the Chairman's Henchmen, in a black suit. See henchmen.gd.
var _henchman := false
## What the boss of a facility wears. See cog_outfits.gd.
var _outfit := ""
var _lose_bank: Dictionary = {}
var _fight_time := 0.0
var _take: Dictionary = {}
var _take_stage := ""
var _door_goal := Vector3.ZERO
## Sellbot courtyard lobby doors. See _behind_lobby.
const _LOBBY_WALL_Z := -105.6
var _lobby_hidden := false
## How far the suit is drawn to the side so it walks the doorway straight.
var _door_shift := Vector3.ZERO
var _courtyard_check := -1
var _building_suit := false
var _from_building := false
## True while the Cog walks from the door it came out of over to the lane.
var _joining := false
var _return_door := Vector3.ZERO
var _return_exit := Vector3.ZERO
var _return_block := -1
var _enter_from := Vector3.ZERO
var _door := Vector3.ZERO
var _exit := Vector3.ZERO


## The dressed suit already carries generateSuit's scale. Applying that
## number again shrinks the smallest bodies, Penny Pincher and Double Talker
## most of all. A skelecog mesh only has the 1.0173 factor, so its own scale
## is still applied here.
func _apply_suit_scale(cog: Dictionary) -> void:
	scale = Vector3.ONE * full_size(cog)


## A suited model has its size built in. A Skelecog's node wears it instead, so anything
## measured against a suited Cog has to leave this much out.
func suit_scale() -> float:
	return maxf(float(_source.get("scale", 1.0)), 0.1) if is_skelecog else 1.0


static func full_size(cog: Dictionary) -> float:
	var small := preload("res://scenes/battle/prototypes.gd").SHRUNK if bool(cog.get("shrunk", false)) else 1.0
	if bool(cog.get("skeleton", false)) and cog.has("scale"):
		return float(cog["scale"]) * float(cog.get("size", 1.0)) * small
	# The Lab Wardens are drawn too big.
	return float(cog.get("size", 1.0)) * small


func setup(cog: Dictionary, points: Array[Vector3], route: PackedInt32Array, start: int, timing: Dictionary, propeller: Dictionary, resume: Dictionary = {}) -> void:
	_clear_lose()
	var paths := _suit_paths(cog)
	var want_laser := bool(cog.get("laser", false))
	var want_waiter := bool(cog.get("waiter", false))
	var want_henchman := bool(cog.get("henchman", false))
	var same := get_node_or_null("Suit") != null and cog_code == str(cog["code"]) and _model_path == String(paths["model"]) and _laser == want_laser and _beam == _SPOT.of(cog) and _waiter == want_waiter and _henchman == want_henchman
	cog_code = str(cog["code"])
	cog_name = str(cog["name"])
	dept = str(cog["dept"])
	body = str(cog["body"])
	height = float(cog["height"])
	head_tall = float(cog.get("head_tall", 0.0))
	cog_level = int(cog.get("level", 1))
	_revives = int(cog.get("revives", 0))
	_version = int(cog.get("version", 0))
	_laser = want_laser
	_beam = _SPOT.of(cog)
	_waiter = want_waiter
	_henchman = want_henchman
	name = cog_name
	_model_path = String(paths["model"])
	_apply_suit_scale(cog)
	_source = cog
	_points = points
	_route = route
	_slot = 0
	if route.size() > 0:
		_slot = posmod(start, route.size())
	# The walk is chosen when the suit reaches the sidewalk, not while it
	# is still dropping out of the sky.
	_path_ready = false
	_edges_left = 0
	visible = true
	set_process(true)
	var body_timing: Dictionary = timing.get(body, {})
	_body_timing = body_timing
	var walk_info: Dictionary = body_timing.get("walk", {})
	var neutral_info: Dictionary = body_timing.get("neutral", {})
	var landing_info: Dictionary = body_timing.get("landing", {})
	if float(walk_info.get("fps", 0.0)) > 1.0:
		_walk_fps = float(walk_info["fps"])
	if float(neutral_info.get("fps", 0.0)) > 1.0:
		_neutral_fps = float(neutral_info["fps"])
	if int(landing_info.get("frames", 0)) > 1:
		_landing_frames = int(landing_info["frames"])
		_landing_fps = float(landing_info.get("fps", DEFAULT_FPS))
	_prop_frames = int(propeller.get("frames", 0))
	_prop_fps = float(propeller.get("fps", DEFAULT_FPS))
	if _prop_fps < 1.0:
		_prop_fps = DEFAULT_FPS
	if not same:
		var previous := get_node_or_null("Suit")
		if previous != null:
			_drop_health()
			# The attack clips still point at this suit. Posing them after it is
			# freed is the "previously freed instance" crash on a drop react.
			_attacks.clear()
			previous.free()
		var packed := load(String(paths["model"])) as PackedScene
		if packed == null:
			_give_up()
			return
		var actor := packed.instantiate()
		CogCloth.sharpen(actor)
		actor.name = "Suit"
		add_child(actor)
		if not bool(cog.get("skeleton", false)):
			_hide_sleeve_pop(actor)
		_materials.clear()
		_own_materials(actor)
		_paint_hands(actor)
		_quiet_shadows(actor)
		if bool(cog.get("skeleton", false)):
			_paint_medallion(actor)
		_dress_look(actor)
	_release_nametag()
	_add_nametag()
	if not same or _walk.is_empty():
		_walk = _read_bank(String(paths["walk"]))
		_neutral = _read_bank(String(paths["neutral"]))
		_landing = _read_bank(String(paths["landing"]))
	if int(_landing.get("frames", 0)) > 1:
		_landing_frames = int(_landing["frames"])
	if _route.size() < 2:
		_give_up()
		return
	_prepare_landing()
	# A Cog that flew off comes back as another one. Still marked as leaving, it could never be sent
	# home again.
	remove_meta("flying")
	# One that was put away when its street was left is out on the street again. Still marked as put
	# away, it was never removed after it was beaten, and the others waited behind it unseen.
	remove_meta("pooled")
	_read_take(resume)
	_building_suit = bool(resume.get("building_suit", false))
	set_meta("building_suit", _building_suit)
	_return_door = _vec(resume, "return_door", Vector3.ZERO)
	_return_exit = _vec(resume, "return_exit", Vector3.ZERO)
	_return_block = int(resume.get("return_block", -1))
	_joining = bool(resume.get("joining", false))
	if int(resume.get("phase", -1)) == 3:
		_phase = 3
		_fly = float(resume.get("fly", 0.0))
		_enter_from = _vec(resume, "enter_from", _vec(resume, "position", global_position))
		global_position = _vec(resume, "position", _enter_from)
		rotation.y = float(resume.get("yaw", 0.0))
		_set_alpha(1.0)
		return
	if bool(resume.get("from_building", false)):
		_begin_exit(resume)
		return
	if resume.is_empty() or int(resume.get("phase", 0)) == 0:
		_phase = 0
		_fly = float(resume.get("fly", 0.0)) if not resume.is_empty() else 0.0
		# One that was sent after a Toon lands right there, and walks to the lane afterwards.
		_ground = _vec(resume, "ground", _points[_route[_slot]]) if _joining else _points[_route[_slot]]
		_goal = _ground
		if resume.is_empty():
			global_position = _ground + Vector3(0.0, SKY_HEIGHT, 0.0)
		else:
			global_position = _vec(resume, "position", _ground + Vector3(0.0, SKY_HEIGHT, 0.0))
			rotation.y = float(resume.get("yaw", 0.0))
		_set_alpha(clampf(_fly, 0.0, 1.0) if not resume.is_empty() else 0.0)
		_attach_propeller()
		_play_propeller(true)
		_pose_clip(_landing, 0, 0, 0.0)
		return
	_resume(resume)


## One catalog suit, built before it is asked to appear. setup() then reuses the actor.
func preload_suit(cog: Dictionary, timing: Dictionary, propeller: Dictionary) -> void:
	cog_code = str(cog.get("code", ""))
	body = str(cog.get("body", "c"))
	visible = false
	set_process(false)
	var body_timing: Dictionary = timing.get(body, {})
	_body_timing = body_timing
	var walk_info: Dictionary = body_timing.get("walk", {})
	var neutral_info: Dictionary = body_timing.get("neutral", {})
	var landing_info: Dictionary = body_timing.get("landing", {})
	if float(walk_info.get("fps", 0.0)) > 1.0:
		_walk_fps = float(walk_info["fps"])
	if float(neutral_info.get("fps", 0.0)) > 1.0:
		_neutral_fps = float(neutral_info["fps"])
	if int(landing_info.get("frames", 0)) > 1:
		_landing_frames = int(landing_info["frames"])
		_landing_fps = float(landing_info.get("fps", DEFAULT_FPS))
	_prop_frames = int(propeller.get("frames", 0))
	_prop_fps = float(propeller.get("fps", DEFAULT_FPS))
	if _prop_fps < 1.0:
		_prop_fps = DEFAULT_FPS
	var packed := load("res://assets/cogs/suits/%s.glb" % cog_code) as PackedScene
	if packed == null:
		return
	var actor := packed.instantiate()
	CogCloth.sharpen(actor)
	actor.name = "Suit"
	add_child(actor)
	_hide_sleeve_pop(actor)
	_materials.clear()
	_own_materials(actor)
	_paint_hands(actor)
	_quiet_shadows(actor)
	_walk = _read_bank("res://assets/cogs/anims/%s/walk.walk" % body)
	_neutral = _read_bank("res://assets/cogs/anims/%s/neutral.walk" % body)
	_landing = _read_bank("res://assets/cogs/anims/%s/landing.walk" % body)


## Changes when this Cog turns a corner, lands or leaves. The street is only
## sent out again when one of these did.
func step_mark() -> String:
	return "%s:%s:%s:%s:%s" % [int(get_meta("do_id", 0)), _phase, _path_ready, _slot, _edges_left]


## What it is wearing, for the street to check against the invasion.
func worn() -> Dictionary:
	return _source


func capture() -> Dictionary:
	# A street that is being left has already let go of its Cogs. They are not inside anything
	# that moves, so their own place is the same one.
	var pos := global_position if is_inside_tree() else position
	var yaw := rotation.y
	return {
		"cog": _source,
		"slot": _slot,
		"edges": _edges_left,
		"phase": _phase,
		"fly": _fly,
		"walk": _walk_time,
		"idle": _idle_time,
		"goal": _goal,
		"ground": _ground,
		"position": pos,
		"yaw": yaw,
		"till": _till_land,
		"impact": _impact,
		"pathed": _path_ready,
		"from_building": _from_building and _phase == 0,
		"joining": _joining and _phase in [0, 1],
		"building_suit": _building_suit,
		"door": [_door.x, _door.y, _door.z],
		"exit": [_exit.x, _exit.y, _exit.z],
		"return_door": [_return_door.x, _return_door.y, _return_door.z],
		"return_exit": [_return_exit.x, _return_exit.y, _return_exit.z],
		"return_block": _return_block,
		"enter_from": [_enter_from.x, _enter_from.y, _enter_from.z],
		"do_id": int(get_meta("do_id", 0)),
		"route_id": int(get_meta("route_id", 0)),
		"takeover": _take,
		"take_stage": _take_stage,
		"door_goal": _door_goal,
	}


func _resume(state: Dictionary) -> void:
	_slot = posmod(int(state.get("slot", _slot)), maxi(_route.size(), 1))
	_edges_left = maxi(int(state.get("edges", _edges_left)), 1)
	_phase = int(state.get("phase", 1))
	_fly = float(state.get("fly", 0.0))
	_walk_time = float(state.get("walk", 0.0))
	_idle_time = float(state.get("idle", 0.0))
	_goal = _vec(state, "goal", _points[_route[_slot]])
	_ground = _vec(state, "ground", _goal)
	global_position = _vec(state, "position", _ground)
	rotation.y = float(state.get("yaw", 0.0))
	if _phase == 0:
		_set_alpha(clampf(_fly, 0.0, 1.0))
		_attach_propeller()
		_play_propeller(true)
		_pose_elapsed(_landing, maxf(_fly - _wait, 0.0), _landing_fps, false)
		return
	if _phase == 2:
		_set_alpha(_fly_out_alpha())
		_attach_propeller()
		_play_propeller(false)
		var dur := float(maxi(_landing_frames, 1)) / _landing_fps
		_pose_elapsed(_landing, dur - _fly, _landing_fps, false)
		return
	if _phase == 4:
		_dance_key = ""
		_set_alpha(1.0)
		return
	if _phase == 3:
		_set_alpha(1.0)
		_enter_from = _vec(state, "enter_from", global_position)
		_return_door = _vec(state, "return_door", _return_door)
		return
	if _take_stage == "door":
		_phase = 1
		_path_ready = true
		_door_goal = _vec(state, "door_goal", _goal)
		_goal = _door_goal
		_set_alpha(1.0)
		return
	_phase = 1
	_path_ready = true
	_set_alpha(1.0)
	_step_lane()
	var frames := maxi(int(_walk.get("frames", 1)), 1)
	_walk_time = fposmod(_walk_time, float(frames))
	var frame := int(_walk_time) % frames
	_pose_clip(_walk, frame, (frame + 1) % frames, _walk_time - float(frame))


## DistributedBattleWaiters.showSuitsFalling. Drop from the sky onto the mark.
## The clock lives on the suit. The published round timer does not tick every frame.
func fly_into_battle(dest: Vector3, yaw: float, delta: float, delay: float) -> void:
	set_meta("in_fight", true)
	var age := float(get_meta("fly_clock", 0.0)) + maxf(delta, 0.0)
	set_meta("fly_clock", age)
	var local := age - delay
	if local < 0.0:
		set_meta("fly_battle", true)
		visible = false
		return
	visible = true
	if local >= FROM_SKY:
		set_meta("fly_battle", false)
		if has_meta("fly_started"):
			remove_meta("fly_started")
			_detach_propeller()
			_set_alpha(1.0)
			_idle(0.0)
		global_position = dest
		rotation.y = yaw
		return
	set_meta("fly_battle", true)
	_ensure_landing()
	if not has_meta("fly_started"):
		set_meta("fly_started", true)
		_attach_propeller()
		_play_propeller(true)
	_set_alpha(clampf(local, 0.0, 1.0))
	rotation.y = yaw
	if local < _till_land:
		global_position = dest + Vector3(0.0, SKY_HEIGHT * (1.0 - local / _till_land), 0.0)
	else:
		global_position = dest
	if local < _wait:
		_pose_clip(_landing, 0, 0, 0.0)
	else:
		_pose_elapsed(_landing, local - _wait, _landing_fps, false)
	_spin_propeller(delta, true)


## Out of a seat in the theater: it rocks back, pushes itself up onto its feet, its propeller pops
## out, it bends its knees and springs off the floor, leans into the turn on the way over, pulls
## back to slow down, and lands on bent knees. stand is the spot in front of its seat.
func fly_across(from: Vector3, from_yaw: float, stand: Vector3, dest: Vector3, yaw: float, delta: float, delay: float) -> void:
	set_meta("in_fight", true)
	var age := float(get_meta("across_clock", 0.0)) + maxf(delta, 0.0)
	set_meta("across_clock", age)
	# Without this its own idle move paints over every pose below.
	set_meta("fly_battle", true)
	# It is only a face in the crowd until it lands: no name, and its badge instead of the light.
	_off_stage(true)
	var local := age - delay
	visible = true
	if is_visible_in_tree():
		_detail = 2
	if local < 0.0:
		global_position = from
		rotation = Vector3(0.0, from_yaw, 0.0)
		play_attack("sit", 0.0)
		return
	if local >= ACROSS:
		if has_meta("fly_started"):
			remove_meta("fly_started")
			_detach_propeller()
			_idle(0.0)
		set_meta("fly_battle", false)
		_off_stage(false)
		global_position = dest
		rotation = Vector3(0.0, yaw, 0.0)
		return
	_ensure_landing()
	# The landing clip has everything: hanging in the air, bent knees, and standing up again.
	var ends := float(maxi(_landing_frames, 1)) / _landing_fps
	var knees := float(GROUND_FRAME) / _landing_fps
	if local < _LEANS:
		# Back into the cushion first, the way anyone gets ready to push off.
		play_attack("sit", 0.0)
		global_position = from
		rotation = Vector3(0.13 * sin(local / _LEANS * PI * 0.5), from_yaw, 0.0)
		return
	if local < _STANDS:
		# Weight forward over the feet, and then up. The body follows the head.
		var rise := smoothstep(_LEANS, _STANDS, local)
		var folds := smoothstep(0.0, 0.62, rise)
		play_attack("sit", 0.0)
		var spot := from.lerp(stand, smoothstep(0.1, 0.9, rise))
		spot.y = lerpf(from.y, stand.y, rise) + sin(rise * PI) * 0.35
		global_position = spot
		rotation = Vector3(lerpf(0.13, 0.0, folds) - 0.42 * sin(rise * PI), from_yaw, 0.0)
		if rise < 0.62:
			_pose_between(_attacks.get("sit", {}), 0, _landing, GROUND_FRAME, folds)
		else:
			_pose_between(_landing, GROUND_FRAME, _landing, _landing_frames - 1, (rise - 0.62) / 0.38)
		return
	if not has_meta("fly_started"):
		set_meta("fly_started", true)
		_attach_propeller()
		_play_propeller(true)
	if _propeller != null:
		# It springs open, and folds away again once both feet are down.
		var pop := clampf((local - _STANDS) / 0.35, 0.0, 1.0)
		var away := clampf((ACROSS - local) / 0.3, 0.0, 1.0)
		_propeller.scale = Vector3.ONE * maxf(pop * (1.0 + sin(pop * PI) * 0.8) * away, 0.01)
	_spin_propeller(delta, true)
	var path := dest - stand
	var travel := from_yaw + angle_difference(from_yaw, atan2(-path.x, -path.z))
	if local < SPRINGS:
		var turned := smoothstep(_STANDS, _JUMPS, local) * 0.5
		var squat := sin(clampf((local - _JUMPS) / (SPRINGS - _JUMPS), 0.0, 1.0) * PI * 0.5)
		# A look up at the propeller, then down onto its knees like a spring.
		var look := sin(clampf((local - _STANDS) / (_JUMPS - _STANDS), 0.0, 1.0) * PI)
		global_position = stand
		rotation = Vector3(0.1 * look - 0.16 * squat, lerp_angle(from_yaw, travel, turned), 0.0)
		_pose_between(_landing, _landing_frames - 1, _landing, GROUND_FRAME, squat)
		return
	var lands := ACROSS - maxf(ends - knees, 0.0)
	var part := clampf((local - SPRINGS) / maxf(lands - SPRINGS, 0.1), 0.0, 1.0)
	# Quick off the floor, and slower and slower on the way down.
	var along := lerpf(part, 1.0 - pow(1.0 - part, 2.2), 0.7)
	var lean := smoothstep(0.02, 0.3, along) * (1.0 - smoothstep(0.55, 0.8, along))
	var brake := smoothstep(0.62, 0.86, along) * (1.0 - smoothstep(0.9, 1.0, part))
	var drift := sin(part * PI)
	var side := signf(angle_difference(from_yaw, travel))
	var over := Vector3(-path.z, 0.0, path.x).normalized()
	global_position = stand.bezier_interpolate(stand + Vector3.UP * _BOW + path * 0.05, dest + Vector3.UP * _BOW * 0.95 - path * 0.12, dest, along) + (over * sin(local * 4.1) * 0.3 + Vector3.UP * sin(local * 5.7) * 0.22) * drift
	var heading := lerp_angle(lerp_angle(from_yaw, travel, 0.5 + 0.5 * smoothstep(0.0, 0.25, along)), yaw, smoothstep(0.55, 0.95, along))
	rotation = Vector3(-0.5 * lean + 0.24 * brake, heading, (side * 0.3 * lean + sin(local * 4.1) * 0.07) * drift)
	if local < SPRINGS + 0.22:
		# The knees straighten as it leaves the floor.
		_pose_between(_landing, GROUND_FRAME, _landing, 0, smoothstep(SPRINGS, SPRINGS + 0.22, local))
	elif local < lands - knees:
		_pose_elapsed(_landing, 0.06 + 0.06 * sin(local * 6.0), _landing_fps, false)
	else:
		_pose_elapsed(_landing, local - lands + knees, _landing_fps, false)


func _off_stage(away: bool) -> void:
	set_meta("name_away", away)
	if _health != null and is_instance_valid(_health):
		_health.visible = not away
		if _badge != null and is_instance_valid(_badge):
			_badge.visible = away


## Partway from one move to another. Both are the same Cog, so every corner of it has a place in
## each, and the picture card moves them across like it does between two frames of one move.
func _pose_between(first: Dictionary, from_frame: int, second: Dictionary, to_frame: int, amount: float) -> void:
	var starts: Array = first.get("clips", [])
	var goals: Array = second.get("clips", [])
	if starts.is_empty() or starts.size() != goals.size():
		_pose_clip(second, to_frame, to_frame, 0.0)
		return
	_pose_clip(first, from_frame, from_frame, 0.0)
	var share := clampf(amount, 0.0, 1.0)
	for index in starts.size():
		var record: Dictionary = starts[index]
		var instance := _mesh3d(record.get("instance"))
		var mixed := _mesh_between(record, from_frame, goals[index], to_frame)
		if instance == null or mixed == null:
			continue
		instance.mesh = mixed
		_set_pose_blend(record.get("overrides", []), share)
		_apply_overrides(instance, mixed, record.get("overrides", []))
	first["shown"] = -1
	second["shown"] = -1
	var here: Array = first.get("joints", [])
	var there: Array = second.get("joints", [])
	for index in mini(here.size(), there.size()):
		var record: Dictionary = here[index]
		var goal: Dictionary = there[index]
		var joint := _node3d(record.get("node"))
		if joint == null or joint != _node3d(goal.get("node")):
			continue
		var old := _joint_at(record, from_frame)
		var new := _joint_at(goal, to_frame)
		joint.transform = Transform3D(_blend_basis(old.basis, new.basis, share), old.origin.lerp(new.origin, share))
		joint.set_meta("pose_owner", 0)


func _ensure_landing() -> void:
	if int(_landing.get("frames", 0)) > 1:
		return
	var folder := body
	if bool(_source.get("skeleton", false)):
		folder = "robot_%s" % body
	_landing = _read_bank("res://assets/cogs/anims/%s/landing.walk" % folder)
	if int(_landing.get("frames", 0)) > 1:
		_landing_frames = int(_landing["frames"])
		_landing_fps = float(_landing.get("fps", DEFAULT_FPS))
	_prepare_landing()


## How far above its spot a Cog still is that was met in the air, and how fast it drops.
var _drop := 0.0
const _DROP_SPEED := 16.0
const _DROP_MOST := 8.0


func hold_fight(held: bool, point: Vector3, yaw: float) -> void:
	if held and not bool(get_meta("in_fight", false)):
		_drop = 0.0
		if _propeller != null and _propeller.visible and not bool(get_meta("factory", false)):
			_drop = clampf(global_position.y - point.y, 0.0, _DROP_MOST)
		stop_here()
	set_meta("in_fight", held)
	if not held:
		_lured = false
		set_meta("stand_by", false)
		set_meta("fly_battle", false)
		_fight_key = ""
		_hide_health()
		return
	if has_meta("name_away"):
		_off_stage(false)
		remove_meta("name_away")
	# The battle can start the moment a Cog lands, before it has put its propeller away.
	if has_meta("fly_started") or (_propeller != null and _propeller.visible):
		remove_meta("fly_started")
		set_meta("fly_battle", false)
		_detach_propeller()
		_set_alpha(1.0)
		visible = true
		_idle(0.0)
	_drop = maxf(_drop - _DROP_SPEED * get_process_delta_time(), 0.0)
	global_position = point + Vector3.UP * _drop
	rotation.y = yaw


## Suit.generateHealthBar. The department badge hides and this light shows the
## cog's health: green, yellow, orange, red, then a blink when it is nearly gone.
func set_battle_hp(current: int, maximum: int) -> void:
	var cap := maxi(maximum, 1)
	var next := clampi(current, 0, cap)
	var changed := next != _hp or cap != _max_hp or _health == null or not is_instance_valid(_health)
	_hp = next
	_max_hp = cap
	_ensure_health()
	if changed:
		_health_condition = -1
		_paint_health()


## In the dark the light on its chest goes out, so it says nothing. See night_audit.gd.
func hide_battle_hp(hidden: bool) -> void:
	if hidden == _unseen:
		return
	_unseen = hidden
	_health_condition = -1
	_paint_health()


func _ensure_health() -> void:
	if _health != null and is_instance_valid(_health):
		var away := bool(get_meta("name_away", false))
		_health.visible = not away
		if _badge != null and is_instance_valid(_badge):
			_badge.visible = away
		return
	var suit := get_node_or_null("Suit")
	if suit == null:
		return
	var icon := _find_named(suit, "Icon")
	var chest := icon.get_parent() as Node3D if icon != null else _find(suit, "joint_attachMeter") as Node3D
	if chest == null:
		return
	_badge = icon
	var light := Node3D.new()
	light.name = "HealthLight"
	chest.add_child(light)
	if icon != null:
		light.transform = icon.transform
		icon.visible = false
	_health = light
	_health_scale = light.scale
	var disc := MeshInstance3D.new()
	disc.name = "Disc"
	disc.mesh = _disc_mesh()
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_health_mat = _light_mat(Color(0, 1, 0), false)
	disc.material_override = _health_mat
	light.add_child(disc)
	_health_disc = disc
	var glow := MeshInstance3D.new()
	glow.name = "Glow"
	glow.mesh = _disc_mesh()
	glow.scale = Vector3(1.55, 1.55, 1.55)
	glow.position = Vector3(0.0, 0.04, 0.0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow_mat = _light_mat(Color(0.25, 1, 0.25, 0.5), true)
	glow.material_override = _glow_mat
	light.add_child(glow)
	_health_glow = glow
	light.visible = true
	if bool(get_meta("name_away", false)):
		_off_stage(true)


func _hide_health() -> void:
	_hp = -1
	_health_condition = -1
	if _health != null and is_instance_valid(_health):
		_health.visible = false
		_health.scale = _health_scale
	if _badge != null and is_instance_valid(_badge):
		_badge.visible = true


func _drop_health() -> void:
	_unseen = false
	_health = null
	_health_disc = null
	_health_glow = null
	_health_mat = null
	_glow_mat = null
	_badge = null
	_hp = -1
	_health_condition = -1


func _paint_health() -> void:
	if _health == null or not is_instance_valid(_health) or _health_mat == null or _glow_mat == null:
		return
	if _unseen:
		_health_condition = -1
		_health.scale = _health_scale
		_health_mat.albedo_color = Color(0.2, 0.22, 0.3)
		_glow_mat.albedo_color = Color(0.2, 0.22, 0.3, 0.0)
		_mark_health()
		return
	var ratio := clampf(float(_hp) / float(maxi(_max_hp, 1)), 0.0, 1.0)
	var condition := 5
	if ratio > 0.95:
		condition = 0
	elif ratio > 0.7:
		condition = 1
	elif ratio > 0.3:
		condition = 2
	elif ratio > 0.05:
		condition = 3
	elif ratio > 0.0:
		condition = 4
	if condition == _health_condition:
		return
	_health_condition = condition
	_mark_health()
	_blink = 0.0
	_blink_red = true
	_health.scale = _health_scale
	if condition >= 4:
		_apply_blink()
		return
	_health_mat.albedo_color = _HEALTH_COLORS[condition]
	_glow_mat.albedo_color = _HEALTH_GLOW[condition]


## With Color Symbols on, the light also says it with a sign.
func _mark_health() -> void:
	if _health == null or not is_instance_valid(_health):
		return
	var words := "" if _unseen or _health_condition < 0 else _COLORS.health_mark(_health_condition)
	_COLORS.hang_mark(_health, words, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.08, 0.0)), 0.95)


func _tick_health(delta: float) -> void:
	if _health_condition < 4 or _health == null or not is_instance_valid(_health) or not _health.visible:
		return
	_blink += delta
	var hold := 0.25 if _health_condition == 5 else 0.75
	var span := hold if _blink_red else 0.1
	if _blink < span:
		return
	_blink = 0.0
	_blink_red = not _blink_red
	_apply_blink()


func _apply_blink() -> void:
	if _health_mat == null or _glow_mat == null or _health == null or not is_instance_valid(_health):
		return
	var red := _blink_red
	_health_mat.albedo_color = _HEALTH_COLORS[3] if red else _HEALTH_COLORS[4]
	_glow_mat.albedo_color = _HEALTH_GLOW[3] if red else _HEALTH_GLOW[4]
	var pulse := 1.17 if _health_condition == 5 and red else 1.0
	_health.scale = _health_scale * pulse


static func _disc_mesh() -> ArrayMesh:
	if _health_mesh != null:
		return _health_mesh
	var segments := 20
	var radius := 0.533
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	verts.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	for index in segments:
		var angle := TAU * float(index) / float(segments)
		verts.append(Vector3(cos(angle) * radius, 0.0, sin(angle) * radius))
		normals.append(Vector3.UP)
	var indices := PackedInt32Array()
	for index in segments:
		indices.append(0)
		indices.append(1 + index)
		indices.append(1 + (index + 1) % segments)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_health_mesh = mesh
	return mesh


static func _light_mat(color: Color, glow: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


func march(walking: bool) -> void:
	_fight_key = "walk" if walking else ""
	# The battle moves the suit after this cog has already processed, and a
	# culled suit leaves _detail at 0, which skips the pose. The face-off
	# walk is loop('walk') for the whole adjust, so pose it on this call.
	if not walking or not bool(get_meta("in_fight", false)):
		return
	if is_visible_in_tree():
		_detail = 2
	_march(0.0)


## Stops the walk, and leaves any other pose alone.
func stop_marching() -> void:
	if _fight_key == "walk":
		_fight_key = ""


func begin_react(key: String, elapsed: float) -> void:
	if _lose_on:
		return
	var changed := key != _fight_key
	_fight_key = key
	_fight_time = elapsed
	# The movie asks for this pose on its own clock. Posing here keeps the
	# attack up even when this cog already idled earlier in the frame.
	if key != "" and bool(get_meta("in_fight", false)):
		play_attack(key, elapsed)
	elif changed and bool(get_meta("in_fight", false)):
		# A hit pose can leave the head joint wide. Idle again on the same
		# neutral frame, or that joint stays at the react.
		_rest_pose(0.0)


## Suit.loop('lured'). It holds between moves until the Cog wakes.
func hold_lured(on: bool) -> void:
	if on and not _lured:
		_lured_time = 0.0
	_lured = on


func _rest_pose(delta: float) -> void:
	if not _lured:
		_idle(delta)
		return
	_lured_time += delta
	play_attack("lured", fmod(_lured_time, 68.0 / 24.0))


## Suit.getLoseActor. The live suit hides and suit-lose-mod plays until its last piece is gone.
## A Skelecog swaps in cog*_robot-lose-mod instead of the suited body.
func play_lose(elapsed: float) -> void:
	_detail = 2
	if not _lose_on and not _lose_tried:
		_start_lose()
	if not _lose_on:
		return
	# A mini-boss takes longer over it, so the movie says how far along this is.
	_lose_age = elapsed
	var frames := int(_lose_bank.get("frames", 0))
	if frames <= 1:
		return
	# The clip is 199 frames at 24 a second. The original stops it at 6, with the pieces in the air.
	# Squeezing it into 6 seconds ran the cog ahead of its own sounds.
	var cursor := clampf(elapsed * 24.0, 0.0, float(frames - 1))
	var frame := mini(int(cursor), frames - 1)
	var following := mini(frame + 1, frames - 1)
	var fraction := cursor - float(frame)
	if following == frame:
		fraction = 0.0
	_pose_clip(_lose_bank, frame, following, fraction)
	_seat_collar(cursor)
	_clear_shoes(elapsed)
	_squash_lose(elapsed)
	_keep_lose_face()
	if _laser and _version >= 3:
		_fade_pieces(elapsed)
	if elapsed >= LOSE_SECONDS:
		_hide_lose()


## The clip leaves the two shoes standing there. Once the smoke is gone they are only black lumps on
## the floor, so they go while the smoke still covers them.
func _clear_shoes(elapsed: float) -> void:
	if elapsed < _SHOES_GO or _lose_bank.has("barefoot") or bool(_source.get("skeleton", false)):
		return
	_lose_bank["barefoot"] = true
	for clip: Dictionary in _lose_bank.get("clips", []):
		if String((clip["source"] as Dictionary)["name"]) != "pieces":
			continue
		var gone := StandardMaterial3D.new()
		gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gone.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
		var paints: Array = clip["overrides"]
		# The tall thin body has each shoe on its own. They come first in every one of the three.
		for index: int in mini(2 if body == "b" else 1, paints.size()):
			paints[index] = gone
			(clip["instance"] as MeshInstance3D).set_surface_override_material(index, gone)


## The dark lining inside the collar of the short, stout body stays where it is in that clip, so it
## hung in the air like a black scrap. It goes wherever the coat goes.
func _seat_collar(cursor: float) -> void:
	if not _lose_bank.has("collar"):
		_lose_bank["collar"] = _find_collar()
	var collar: Dictionary = _lose_bank["collar"]
	if collar.is_empty() or not is_instance_valid(collar["lining"]):
		return
	var lining := collar["lining"] as MeshInstance3D
	var frame := int(cursor)
	var now := _collar_frame(collar, frame)
	if frame + 1 < int(_lose_bank["frames"]):
		var next := _collar_frame(collar, frame + 1)
		for axis: int in 3:
			now.basis[axis] = now.basis[axis].lerp(next.basis[axis], cursor - frame)
		now.origin = now.origin.lerp(next.origin, cursor - frame)
	# The coat is gone once it has no size left.
	lining.visible = now.basis[2].length() > 0.15 * (collar["first"] as Transform3D).basis[2].length()
	if lining.visible:
		lining.global_transform = (collar["coat"] as Node3D).global_transform * now * (collar["first"] as Transform3D).affine_inverse() * (collar["home"] as Transform3D)


## The lining, the coat, and three points of the coat around the collar that it can hold on to.
func _find_collar() -> Dictionary:
	var lining: MeshInstance3D = null
	var coat: MeshInstance3D = null
	var source: Dictionary = {}
	for clip: Dictionary in _lose_bank.get("clips", []):
		match String((clip["source"] as Dictionary)["name"]):
			"pieces2":
				lining = clip["instance"]
			"torso":
				coat = clip["instance"]
				source = clip["source"]
	if lining == null or coat == null:
		return {}
	var cloth: Dictionary = (source["surfaces"] as Array)[0]
	var points := _read_positions(source["bytes"], int(cloth["base"]), 0, int(cloth["verts"]))
	var home := coat.global_transform.affine_inverse() * lining.global_transform
	var middle := home * lining.get_aabb().get_center()
	var near: Array = range(points.size())
	near.sort_custom(func(a: int, b: int) -> bool: return points[a].distance_squared_to(middle) < points[b].distance_squared_to(middle))
	near = near.slice(0, 24)
	var best := 0.0
	var held: Array[int] = []
	for second: int in near:
		for third: int in near:
			var size := (points[second] - points[near[0]]).cross(points[third] - points[near[0]]).length()
			if size > best:
				best = size
				held = [near[0], second, third]
	if held.is_empty():
		return {}
	var collar := {"lining": lining, "coat": coat, "held": held, "bytes": source["bytes"], "base": int(cloth["base"]), "verts": int(cloth["verts"]), "home": home}
	collar["first"] = _collar_frame(collar, 0)
	return collar


func _collar_frame(collar: Dictionary, frame: int) -> Transform3D:
	var bytes: PackedByteArray = collar["bytes"]
	var spots: Array[Vector3] = []
	for point: int in collar["held"]:
		var at := int(collar["base"]) + (frame * int(collar["verts"]) + point) * 12
		spots.append(Vector3(bytes.decode_float(at), bytes.decode_float(at + 4), bytes.decode_float(at + 8)))
	var along := spots[1] - spots[0]
	var across := spots[2] - spots[0]
	var up := along.cross(across)
	return Transform3D(Basis(along, across, up / sqrt(maxf(up.length(), 0.000001))), spots[0])


## He wobbles more and more as he spins, sinks down, and shoots up just before the bang.
func _squash_lose(elapsed: float) -> void:
	var lose := get_node_or_null("LoseActor") as Node3D
	if lose == null:
		return
	var tall := 1.0
	if elapsed < _SQUASH_FROM:
		tall += sin(elapsed * elapsed * 5.0) * 0.06 * smoothstep(2.2, 4.6, elapsed) * (1.0 - smoothstep(4.7, _SQUASH_FROM, elapsed))
	elif elapsed < _SQUASH_LOW:
		tall = lerpf(1.0, 0.7, smoothstep(_SQUASH_FROM, _SQUASH_LOW, elapsed))
	elif elapsed < _SQUASH_HIGH:
		tall = lerpf(0.7, 1.28, smoothstep(_SQUASH_LOW, _SQUASH_HIGH, elapsed))
	else:
		tall = lerpf(1.28, 1.0, smoothstep(_SQUASH_HIGH, _SQUASH_HIGH + 0.2, elapsed))
	var wide := 1.0 / sqrt(tall)
	# The bones that did not fly off clatter to the ground instead of hanging in the air.
	if bool(_source.get("skeleton", false)) and elapsed > _DROP_FROM:
		var fallen := minf((elapsed - _DROP_FROM) / 0.4, 1.0)
		tall *= maxf(1.0 - fallen * fallen, 0.04)
	lose.scale = Vector3(wide, tall, wide)


## A Skelecog leaves its scraps lying there. One made of light goes out right after the blast.
func _fade_pieces(elapsed: float) -> void:
	var lose := get_node_or_null("LoseActor") as Node3D
	if lose == null or elapsed < _FADE_FROM:
		return
	var left := 1.0 - clampf((elapsed - _FADE_FROM) / _FADE_FOR, 0.0, 1.0)
	lose.visible = left > 0.0
	for node: Node in lose.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for index: int in part.get_surface_override_material_count():
			var paint := part.get_surface_override_material(index) as ShaderMaterial
			if paint == null or paint.shader != _BLUEPRINT:
				continue
			paint.set_shader_parameter("shown", left)
			(paint.next_pass as ShaderMaterial).set_shader_parameter("shown", left)


## MovieUtil removes the lose actor when its clip ends. In a building the cog
## stays on the roster until the floor is cleared, so its scraps are hidden here.
func _hide_lose() -> void:
	var lose := get_node_or_null("LoseActor") as Node3D
	if lose != null:
		lose.visible = false


func _start_lose() -> void:
	_lose_tried = true
	_lose_age = 0.0
	var skeleton := bool(_source.get("skeleton", false))
	var stem := body
	if skeleton:
		stem = "robot_%s" % body
	var packed := load("res://assets/cogs/lose/%s.glb" % stem) as PackedScene
	if packed == null:
		return
	var suit := get_node_or_null("Suit")
	var lose := packed.instantiate()
	CogCloth.sharpen(lose)
	lose.name = "LoseActor"
	add_child(lose)
	_match_lose_scale(lose, suit)
	# The wrists have to turn as smoothly as the hands, or they come apart in the spin.
	_own_materials(lose)
	if suit != null:
		if not skeleton:
			_dress_lose(lose, suit)
			_copy_head(lose, suit)
		suit.visible = false
	_dress_look(lose)
	_release_nametag()
	_lose_bank = _read_bank("res://assets/cogs/lose/%s.lose" % stem, lose)
	if int(_lose_bank.get("frames", 0)) <= 1:
		lose.free()
		if suit != null:
			suit.visible = true
		return
	_lose_on = true


## A toon who walks in late missed the movies, so the Cog catches up to the life it is on.
func match_life(row: Dictionary) -> void:
	if bool(row.get("skeleton", false)) and not bool(_source.get("skeleton", false)):
		finish_revive()
	if _version >= 3 and bool(row.get("laser", false)) and not _laser:
		finish_revive()
	if int(row.get("revives", 0)) > 0 and _revives == 0 and int(row.get("version", 0)) < 3 and not bool(row.get("skeleton", false)):
		gain_life()
	# It may have been hit since, and the fight knows by how much.
	remove_meta("risen")


## Which of the Project Spotlight Cogs this is, or 0.
func beam() -> int:
	return _beam


## The Mastermind made this one a v2.0, so its card says so and it will get back up.
func gain_life() -> void:
	_revives = 1
	_source["revives"] = 1
	_release_nametag()
	_add_nametag()


## The Club President used his Mulligan on this one. It gets up as it was before it fell.
func stand_again(current: int, maximum: int) -> void:
	_release_nametag()
	_clear_lose()
	_fight_key = ""
	_add_nametag()
	set_battle_hp(current, maximum)
	var frames := maxi(int(_neutral.get("frames", 1)), 1)
	_pose_clip(_neutral, 0, 1 % frames, 0.0)


## Suit.makeSkeleton after the lose. The v2.0 card comes off with the old suit.
## A v3.0 keeps its card, and the second time it comes back as light.
func finish_revive() -> void:
	if _source.is_empty():
		return
	var last := _version >= 3 and bool(_source.get("skeleton", false))
	# Suit.makeSkeleton uses the same generateSuit scale the suited body wore.
	# A battle row that never carried it would stand the robot up at size 1.
	var worn := 1.0
	var standing := get_node_or_null("Suit")
	if standing != null and not last:
		worn = _egg_scale(standing)
	if absf(worn - 1.0) > 0.001:
		_source["scale"] = worn
	# The boss of a building keeps its name, and so does the Club President.
	var titled := str(_source.get("name", "")) if _source.has("size") or _outfit != "" else ""
	if last:
		StreetSuits.dress_laser(_source, -1)
	else:
		StreetSuits.dress_skeleton(_source)
	_source["revives"] = 1 if _version >= 3 and not last else 0
	_revives = int(_source["revives"])
	_laser = last
	_waiter = false
	_outfit = ""
	if titled != "":
		_source["name"] = titled
	elif last:
		_source["name"] = "Laser Skelecog"
	cog_name = str(_source.get("name", "Skelecog"))
	name = cog_name
	_clear_lose()
	_attacks.clear()
	_fight_key = ""
	var previous := get_node_or_null("Suit")
	if previous != null:
		_drop_health()
		previous.free()
	var paths := _suit_paths(_source)
	_model_path = String(paths["model"])
	_apply_suit_scale(_source)
	var packed := load(_model_path) as PackedScene
	if packed == null:
		return
	var actor := packed.instantiate()
	CogCloth.sharpen(actor)
	actor.name = "Suit"
	add_child(actor)
	_materials.clear()
	_own_materials(actor)
	_paint_hands(actor)
	_quiet_shadows(actor)
	_paint_medallion(actor)
	_dress_look(actor)
	if last:
		_draw_in()
	_release_nametag()
	_add_nametag()
	_walk = _read_bank(String(paths["walk"]))
	_neutral = _read_bank(String(paths["neutral"]))
	_landing = _read_bank(String(paths["landing"]))
	if bool(get_meta("in_fight", false)):
		var maximum := maxi(_max_hp, 1)
		if last:
			maximum = ceili(maximum * 0.5)
		set_battle_hp(maximum, maximum)
		set_meta("risen", maximum)
	var frames := maxi(int(_neutral.get("frames", 1)), 1)
	_pose_clip(_neutral, 0, 1 % frames, 0.0)


## The hit that knocked it down was bigger than what it had left, so it gets up hurt.
func rise_with(current: int) -> void:
	set_battle_hp(mini(current, _max_hp), _max_hp)
	set_meta("risen", mini(current, _max_hp))


## The blueprint is drawn from the feet up, and the Cog has something to say about it.
func _draw_in() -> void:
	var tween := create_tween()
	tween.tween_method(_set_drawn, 0.0, maxf(height, 5.0) * 1.5, 1.1)
	tween.tween_callback(_set_drawn.bind(1000.0))
	var line := _LASER_LINES[absi(int(get_meta("do_id", 0))) % _LASER_LINES.size()]
	set_meta("chat_line", line)
	set_meta("chat_until", Time.get_ticks_msec() + 2600)
	ToonSpeech.cog(line)
	get_tree().create_timer(2.6).timeout.connect(func() -> void:
		if String(get_meta("chat_line", "")) == line:
			set_meta("chat_line", ""))
	var stream := ToonAudio.stream("res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg")
	if stream == null:
		return
	var speaker := ToonAudio.effect_3d()
	speaker.stream = stream
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)


func _set_drawn(high: float) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter("drawn", high)
		var glow := material.next_pass as ShaderMaterial
		if glow != null:
			glow.set_shader_parameter("drawn", high)


func _clear_lose() -> void:
	_lose_on = false
	_lose_tried = false
	_lose_bank = {}
	var suit := get_node_or_null("Suit")
	if suit != null:
		suit.visible = true
	var lose := get_node_or_null("LoseActor")
	if lose != null:
		lose.free()


func _match_lose_scale(lose: Node, suit: Node) -> void:
	if suit == null:
		return
	# Suit.getLoseActor sets the lose actor to the live suit's scale. That
	# number sits on the egg under the up-axis wrapper. The wrapper itself
	# is 1, and copying it left the death model at the full body size.
	var worn := _egg_scale(suit)
	if worn < 0.05:
		return
	for child in lose.get_children():
		var part := _node3d(child)
		if part != null:
			part.scale = Vector3.ONE * worn


func _egg_scale(node: Node) -> float:
	var part := _node3d(node)
	if part != null and part.scale.x > 0.05 and absf(part.scale.x - 1.0) > 0.001:
		return part.scale.x
	for child in node.get_children():
		var nested := _egg_scale(child)
		if absf(nested - 1.0) > 0.001:
			return nested
	return 1.0


func _dress_lose(lose: Node, suit: Node) -> void:
	for part in ["torso", "arms", "legs", "hands"]:
		var src := _find(suit, part) as MeshInstance3D
		var dst := _find(lose, part) as MeshInstance3D
		if src == null or dst == null or src.mesh == null or dst.mesh == null:
			continue
		var count := mini(src.mesh.get_surface_count(), dst.mesh.get_surface_count())
		for index in count:
			var material := src.get_surface_override_material(index)
			if material == null:
				material = src.mesh.surface_get_material(index)
			if material != null:
				dst.set_surface_override_material(index, material)


func _copy_head(lose: Node, suit: Node) -> void:
	var src := _find(suit, "joint_head")
	var dst := _find(lose, "joint_head")
	if src == null or dst == null:
		return
	# Suit.getLoseActor.instanceTo(joint_head). The lose body has an empty
	# neck. The standing head, glasses included, is what blows up.
	# The fly-in propeller stays parented here after it hides. It is not a head part.
	for child in src.get_children():
		var part := _node3d(child)
		if part == null or String(part.name).begins_with("joint") or part.name == "Propeller":
			continue
		var copy := part.duplicate()
		dst.add_child(copy)
		_show_lose_face(copy)


## The head card is one-sided. A duplicate keeps the street suit's material,
## so the lose copy gets its own and draws the face from either side.
func _show_lose_face(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh != null:
			for index in mesh_node.mesh.get_surface_count():
				var source := mesh_node.get_surface_override_material(index)
				if source == null:
					source = mesh_node.mesh.surface_get_material(index)
				if source is BaseMaterial3D:
					var mat := (source as BaseMaterial3D).duplicate() as BaseMaterial3D
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mesh_node.set_surface_override_material(index, mat)
	for child in node.get_children():
		_show_lose_face(child)


## The lose joint flattens, then drops to a zero scale. That smears the face
## and then leaves a degenerate mesh. Keep the full head until it pops off.
func _keep_lose_face() -> void:
	var lose := get_node_or_null("LoseActor")
	if lose == null:
		return
	var head := _find(lose, "joint_head") as Node3D
	if head == null:
		return
	var posed := head.transform
	var amount := posed.basis.get_scale()
	var popped := amount.x < 0.05 or amount.y < 0.05 or amount.z < 0.05
	if not popped:
		posed.basis = posed.basis.orthonormalized()
		head.transform = posed
	for child in head.get_children():
		var part := _node3d(child)
		# A head from cog_outfits.gd stands in for this one, which stays hidden.
		if part is MeshInstance3D and head.has_node("OutfitHead"):
			continue
		if part != null and part.name != "Propeller":
			part.visible = not popped


func defeat() -> void:
	if bool(get_meta("playback", false)):
		return
	# Suit.getLoseActor is still on the clock. Clearing it here is why another
	# toon never sees the suit come apart.
	if _lose_on or bool(get_meta("in_fight", false)):
		_dismissed = true
		return
	_clear_lose()
	set_meta("in_fight", false)
	_fight_key = ""
	departed.emit()


func follow_net(state: Dictionary) -> void:
	set_meta("playback", true)
	if bool(get_meta("in_fight", false)):
		return
	if int(state.get("phase", -1)) == 4:
		if _phase == 1:
			dance_then_fly()
		return
	# It met a battle it can't join. Waiting until the server dropped it let this copy
	# walk on for six seconds, right through the fight.
	if int(state.get("phase", -1)) == 2:
		if _phase == 1:
			fly_away()
		return
	if _path_ready or not bool(state.get("pathed", false)):
		return
	set_meta("net_edges", int(state.get("edges", 40)))
	_slot = posmod(int(state.get("slot", _slot)), maxi(_route.size(), 1))
	_goal = _vec(state, "goal", _goal)
	_joining = bool(state.get("joining", _joining))
	# One that was sent after a Toon may still be landing here, away from the lane. It comes
	# down where it was going to, and walks over from there.
	if _phase != 0 or not _joining or _from_building:
		_ground = _vec(state, "ground", _ground)
		global_position = _vec(state, "position", global_position)
	_assign_path()


func _vec(state: Dictionary, key: String, fallback: Vector3) -> Vector3:
	var value: Variant = state.get(key, fallback)
	if value is Vector3:
		return value
	if value is Array:
		var row: Array = value
		if row.size() >= 3:
			return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return fallback


func _node3d(value: Variant) -> Node3D:
	if value != null and is_instance_valid(value) and value is Node3D:
		return value
	return null


func _mesh3d(value: Variant) -> MeshInstance3D:
	if value != null and is_instance_valid(value) and value is MeshInstance3D:
		return value
	return null


func _bank_live(bank: Dictionary) -> bool:
	var clips: Array = bank.get("clips", [])
	if clips.is_empty():
		return true
	var record: Dictionary = clips[0]
	return _mesh3d(record.get("instance")) != null


func play_attack(key: String, elapsed: float) -> void:
	# Attack clips are loaded on demand. Street roaming does not call this.
	if _attacks.has(key) and not _bank_live(_attacks[key]):
		_attacks.erase(key)
	if not _attacks.has(key):
		var folder := body
		if bool(_source.get("skeleton", false)):
			folder = "robot_%s" % body
		var path := "res://assets/cogs/anims/%s/%s.walk" % [folder, key]
		if not FileAccess.file_exists(path):
			for spare: String in _STAND_IN.get(key, []):
				path = "res://assets/cogs/anims/%s/%s.walk" % [folder, spare]
				if FileAccess.file_exists(path):
					break
		_attacks[key] = _read_bank(path)
	var bank: Dictionary = _attacks[key]
	var frames := int(bank.get("frames", 0))
	if frames <= 1:
		return
	if is_visible_in_tree():
		_detail = 2
	var fps := _attack_fps(key)
	var time := clampf(elapsed * fps, 0.0, float(frames - 1))
	var frame := mini(int(time), frames - 1)
	var following := mini(frame + 1, frames - 1)
	var blend := 0.0 if following == frame else time - float(frame)
	_pose_clip(bank, frame, following, blend)


func _prepare_landing() -> void:
	var frames := float(maxi(_landing_frames, 1))
	var dur := frames / _landing_fps
	var air := float(GROUND_FRAME) / _landing_fps
	if air > dur:
		air = dur * 0.5
	_impact = maxf(dur - air, 0.0)
	_till_land = maxf(FROM_SKY - _impact, 0.2)
	_wait = maxf(_till_land - air, 0.0)


## DistributedSuitPlannerAI keeps a suit out for a path of 40 to 300 points.
## A short forward gap is rejected, and the suit takes the long way instead.
func _street_stay(count: int) -> int:
	if count < 2:
		return 1
	var ahead := randi_range(1, count - 1)
	var points := ahead + 1
	if points < MIN_PATH_POINTS:
		points = (count - ahead) + 1
	if points > MAX_PATH_POINTS:
		points = MAX_PATH_POINTS
	if points < 2:
		points = 2
	return points - 1


func present(cog: Dictionary, timing: Dictionary) -> void:
	_clear_lose()
	# A battle only says that this Cog is a Skelecog. Without the robot body, its regular
	# suit would play the robot's moves at the wrong size, and nothing would reach its hands.
	if bool(cog.get("skeleton", false)) and not cog.has("model"):
		var called := str(cog["name"])
		var made_of_light := bool(cog.get("laser", false))
		cog = cog.duplicate()
		StreetSuits.dress_skeleton(cog)
		cog["laser"] = made_of_light
		cog["name"] = called
	# Factory suits stand and walk in place. The street route, and the drop
	# out of the sky, belong to the street planner.
	cog_code = str(cog["code"])
	cog_name = str(cog["name"])
	dept = str(cog["dept"])
	body = str(cog["body"])
	height = float(cog["height"])
	head_tall = float(cog.get("head_tall", 0.0))
	cog_level = int(cog.get("level", 1))
	_revives = int(cog.get("revives", 0))
	_version = int(cog.get("version", 0))
	_laser = bool(cog.get("laser", false))
	_beam = _SPOT.of(cog)
	_waiter = bool(cog.get("waiter", false))
	_henchman = bool(cog.get("henchman", false))
	_outfit = String(cog.get("outfit", ""))
	name = cog_name
	_source = cog
	set_meta("factory", true)
	set_process(true)
	visible = true
	var body_timing: Dictionary = timing.get(body, {})
	_body_timing = body_timing
	var walk_info: Dictionary = body_timing.get("walk", {})
	var neutral_info: Dictionary = body_timing.get("neutral", {})
	if float(walk_info.get("fps", 0.0)) > 1.0:
		_walk_fps = float(walk_info["fps"])
	if float(neutral_info.get("fps", 0.0)) > 1.0:
		_neutral_fps = float(neutral_info["fps"])
	var mesh_path := str(cog.get("model", "res://assets/cogs/suits/%s.glb" % cog_code))
	var packed := load(mesh_path) as PackedScene
	if packed == null:
		packed = load("res://assets/cogs/suits/%s.glb" % cog_code) as PackedScene
	if packed == null:
		return
	var actor := packed.instantiate()
	CogCloth.sharpen(actor)
	actor.name = "Suit"
	add_child(actor)
	_apply_suit_scale(cog)
	if not bool(cog.get("skeleton", false)):
		_hide_sleeve_pop(actor)
	_materials.clear()
	_own_materials(actor)
	_paint_hands(actor)
	_quiet_shadows(actor)
	if bool(cog.get("skeleton", false)):
		_paint_medallion(actor)
	_dress_look(actor)
	var walk_file := str(cog.get("walk", "res://assets/cogs/anims/%s/walk.walk" % body))
	var neutral_file := str(cog.get("neutral", "res://assets/cogs/anims/%s/neutral.walk" % body))
	_walk = _read_bank(walk_file)
	_neutral = _read_bank(neutral_file)
	_release_nametag()
	_add_nametag()
	_idle(0.0)


func set_walking(moving: bool) -> void:
	set_meta("walking", moving)


## Toon.setSpeed while disguised. The suit loops walk or neutral. A street cull
## must not freeze the one the local toon is wearing.
func play_step(moving: bool, delta: float) -> void:
	set_meta("disguise", true)
	_detail = 2
	if bool(get_meta("tray", false)) and _pose_tray("tray_walk" if moving else "tray_neutral", delta):
		pass
	elif moving and bool(get_meta("push", false)) and _pose_tray("push_walk", delta):
		pass
	elif moving:
		_march(delta)
	else:
		_idle(delta)
	# putOnSuit parents the toon head on joint_head. The walk clip moves that
	# joint with the collar, so the head has to stay on the posed neck.


func _process(delta: float) -> void:
	if bool(get_meta("disguise", false)):
		return
	if far_rests:
		_mind_distance()
	# The death actor is posed by the battle movie. Idle would put the suit back.
	if _lose_on:
		_lose_age += delta
		if _lose_age >= LOSE_SECONDS:
			_hide_lose()
	if _dismissed and _can_depart():
		_drop_defeated()
		return
	if _lose_on:
		return
	if bool(get_meta("in_fight", false)):
		_tick_health(delta)
		# beginSupaFlyMove is posing this suit. Idle would plant it on the mark.
		if bool(get_meta("fly_battle", false)):
			return
		# The fight may have started while you were still in another room.
		if bool(get_meta("zone_hide", false)):
			_block_hidden()
		if _fight_key == "walk":
			if is_visible_in_tree():
				_detail = 2
			_march(delta)
		elif _fight_key != "":
			play_attack(_fight_key, _fight_time)
		else:
			# One that joined while you looked away was not being posed, and would stay frozen.
			if _detail == 0:
				_detail = _camera_detail()
			_rest_pose(delta)
		return
	if bool(get_meta("factory", false)):
		if _phase == 2:
			_fly_out(delta)
			return
		# Same pose budget as a street suit. A cog in a stashed room, or one
		# you are not looking at, keeps its place without a new mesh.
		_detail = _camera_detail()
		if _detail == 0:
			if bool(get_meta("walking", false)):
				_walk_time = fposmod(_walk_time + delta * _walk_fps, float(maxi(int(_walk.get("frames", 1)), 1)))
			else:
				_idle_time = fposmod(_idle_time + delta * _neutral_fps, float(maxi(int(_neutral.get("frames", 1)), 1)))
			return
		if bool(get_meta("walking", false)):
			_march(delta)
		else:
			_idle(delta)
		return
	if _points.is_empty():
		return
	if far_rests and _phase == 1:
		_rested += delta
		if _far_off() and Engine.get_process_frames() % FAR_TURN != int(get_meta("do_id", 0)) % FAR_TURN:
			return
		delta = _rested
	_rested = 0.0
	_detail = _camera_detail()
	if _phase == 3:
		_enter_building(delta)
		return
	if _phase == 4:
		_dance(delta)
		return
	if _phase == 0:
		if _from_building:
			_leave_building(delta)
		else:
			_fly_in(delta)
	elif _phase == 1:
		_unshift_doorway()
		if _floor_gap != 0.0 and is_equal_approx(global_position.y, _floor_high):
			global_position.y -= _floor_gap
		_roam(delta)
		_follow_floor(delta)
		_shift_doorway()
		# Sellbot courtyard keeps the lobby crossing behind the factory doors.
		# That span is above the yard, so the suit stays on the path but does not draw.
		# It draws again once it walks back out through a door.
		if _behind_lobby():
			visible = false
			_lobby_hidden = true
		elif _lobby_hidden:
			_lobby_hidden = false
			visible = true
	else:
		_fly_out(delta)


## In a place as big as the city most Cogs are too far off to look at. Those take their steps
## only every few frames, and longer ones, so they get on just as fast.
const FAR_OFF := 420.0
const FAR_TURN := 6
## This far off a Cog is only a few dots on the screen. It is not drawn, and has no name over it.
const FAR_GONE := 800.0
var far_rests := false
var _far_gone := false
var _rested := 0.0


func _mind_distance() -> void:
	if Engine.get_process_frames() % FAR_TURN != int(get_meta("do_id", 0)) % FAR_TURN:
		return
	var camera := get_viewport().get_camera_3d()
	var gone := camera != null and global_position.distance_squared_to(camera.global_position) > FAR_GONE * FAR_GONE
	if gone == _far_gone:
		return
	_far_gone = gone
	visible = not gone


func _far_off() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera == null or global_position.distance_squared_to(camera.global_position) > FAR_OFF * FAR_OFF


static func exit_span(door: Vector3, street: Vector3) -> Dictionary:
	var delta := street - door
	delta.y = 0.0
	var length := delta.length()
	if length < 0.05:
		return {"start": door, "end": door, "yaw": 0.0}
	var flat := delta / length
	var outside := door + flat * STAND_OUTSIDE
	outside.y = door.y
	# A farm outhouse or shed stands close to the lane, so the Cog goes straight
	# across the sidewalk to it. Stopping short would cut the corner along the walk.
	if length > STAND_OUTSIDE and length < NEAR_LANE:
		outside = street
	var start := outside - flat * (WALK_SPEED * FROM_BUILDING)
	start.y = door.y
	return {"start": start, "end": outside, "yaw": atan2(-flat.x, -flat.z)}


func _begin_exit(resume: Dictionary) -> void:
	_from_building = true
	_building_suit = true
	set_meta("building_suit", true)
	_phase = 0
	_fly = float(resume.get("fly", 0.0))
	_door = _vec(resume, "door", Vector3.ZERO)
	_exit = _vec(resume, "exit", _door)
	var span := exit_span(_door, _exit)
	var start: Vector3 = span["start"]
	_ground = span["end"]
	_goal = _ground
	global_position = _vec(resume, "position", start)
	rotation.y = float(resume.get("yaw", span["yaw"]))
	_set_alpha(1.0)
	_detach_propeller()
	_pose_elapsed(_walk, 0.0, _walk_fps, true)


func _leave_building(delta: float) -> void:
	_fly += delta
	var span := exit_span(_door, _exit)
	var start: Vector3 = span["start"]
	var outside: Vector3 = span["end"]
	global_position = start.lerp(outside, clampf(_fly / FROM_BUILDING, 0.0, 1.0))
	rotation.y = float(span["yaw"])
	_march(delta)
	if _fly < FROM_BUILDING:
		return
	_from_building = false
	_joining = true
	_phase = 1
	_ground = outside
	global_position = outside
	_assign_path()


func _fly_in(delta: float) -> void:
	_fly += delta
	var fade := clampf(_fly, 0.0, 1.0)
	_set_alpha(fade)
	if _fly < _till_land:
		var along := _fly / _till_land
		global_position = _ground + Vector3(0.0, SKY_HEIGHT * (1.0 - along), 0.0)
	else:
		global_position = _ground
	if _fly < _wait:
		_pose_clip(_landing, 0, 0, 0.0)
	else:
		_pose_elapsed(_landing, _fly - _wait, _landing_fps, false)
	_spin_propeller(delta, true)
	if _fly >= FROM_SKY:
		_detach_propeller()
		_assign_path()
		_phase = 1
		_pose_elapsed(_walk, 0.0, _walk_fps, true)


func _fly_out(delta: float) -> void:
	_fly += delta
	# The fade is the last second of the climb. Fading on the first second
	# hid the suit before it left the sidewalk.
	_set_alpha(_fly_out_alpha())
	var dur := float(maxi(_landing_frames, 1)) / _landing_fps
	_pose_elapsed(_landing, dur - _fly, _landing_fps, false)
	if _fly < _impact:
		global_position = _ground
	else:
		var along := clampf((_fly - _impact) / _till_land, 0.0, 1.0)
		global_position = _ground + Vector3(0.0, SKY_HEIGHT * along, 0.0)
	_spin_propeller(delta, false)
	if _fly >= FROM_SKY:
		_detach_propeller()
		departed.emit()
		if bool(get_meta("pooled", false)):
			set_meta("pooled", false)
			return
		queue_free()


func lane_slot() -> int:
	return _slot


## How much room a walking Cog leaves behind the one ahead of it.
const LANE_ROOM := 7.0
## How fast this one walks, next to the normal speed. See keep_apart.
var _pace := 1.0


## Cogs all walk the same way at the same speed, so two who end up together would stay together
## for good. The one behind drops back until there is room. It never stops for a Cog that is
## walking, because a whole loop of waiting Cogs would never move again.
static func pace_behind(gap: float, ahead_waits: bool) -> float:
	if gap >= LANE_ROOM:
		return 1.0
	return 0.0 if ahead_waits else 0.5


## Whether the first of two Cogs on the same piece of the lane is in front.
static func leads(left: float, id: int, other_left: float, other_id: int) -> bool:
	return left < other_left - 0.01 or absf(left - other_left) <= 0.01 and id < other_id


## Two Cogs are never closer together than this, so either one can be picked.
const APART := 4.5
## A new Cog lands at least this far from where the others will be.
const LAND_APART := 8.0
const _LOOK_AHEAD := 3.0
const _FAR_APART := 34.0
## How long two Cogs may be in each other's way before one of them flies off, and how long one
## may wait for a Cog that is landing or taking off.
const STUCK := 4.0
const PATIENCE := 12.0
enum Room { WALKS, BUSY, STANDS }


## Which Cogs have to wait so that no two end up on top of each other, where paths cross, meet or
## lie side by side. Each row is [id, place, where it walks to, Room]. A 1 means a walking Cog is
## in the way, and a 2 that it is one who stands still.
static func who_waits(rows: Array) -> Dictionary:
	var found := {}
	var ways: Array[Vector2] = []
	for row: Array in rows:
		var toward := Vector2((row[2] as Vector3).x - (row[1] as Vector3).x, (row[2] as Vector3).z - (row[1] as Vector3).z)
		ways.append(Vector2.ZERO if int(row[3]) == Room.STANDS else toward.normalized() * WALK_SPEED)
	var close: Array[Vector2i] = []
	for i in rows.size():
		var a: Array = rows[i]
		for j in range(i + 1, rows.size()):
			var b: Array = rows[j]
			if int(a[3]) != Room.WALKS and int(b[3]) != Room.WALKS:
				continue
			var between := (b[1] as Vector3) - (a[1] as Vector3)
			if absf(between.x) > _FAR_APART or absf(between.z) > _FAR_APART or absf(between.y) > LANE_ROOM:
				continue
			close.append(Vector2i(i, j))
			var gap := Vector2(between.x, between.z)
			var drift := ways[j] - ways[i]
			var when := 0.0
			if drift.length_squared() > 0.01:
				when = clampf(-gap.dot(drift) / drift.length_squared(), 0.0, _LOOK_AHEAD)
				if when <= 0.0:
					continue
			if (gap + drift * when).length() >= APART:
				continue
			var a_faces := ways[i].dot(gap) > 0.0
			var b_faces := ways[j].dot(gap) < 0.0
			var a_waits := int(a[0]) > int(b[0])
			if a_faces != b_faces:
				a_waits = a_faces
			elif a_faces:
				# Where the paths cross, the one who stands clear of the other's path waits.
				var a_blocks := _off_line(-gap, ways[j]) < APART
				if a_blocks != (_off_line(gap, ways[i]) < APART):
					a_waits = not a_blocks
			if int(a[3]) != Room.WALKS:
				a_waits = false
			elif int(b[3]) != Room.WALKS:
				a_waits = true
			var still := int((b if a_waits else a)[3]) == Room.STANDS
			var id := int((a if a_waits else b)[0])
			found[id] = 1 if not still or int(found.get(id, 0)) == 1 else 2
	# Somebody who waits is in the way of the others too.
	for pair in close:
		for turn: Vector2i in [pair, Vector2i(pair.y, pair.x)]:
			var walker: Array = rows[turn.x]
			var other: Array = rows[turn.y]
			if int(walker[3]) != Room.WALKS or found.has(int(walker[0])) or int(found.get(int(other[0]), 0)) == 0:
				continue
			var gap := Vector2((other[1] as Vector3).x - (walker[1] as Vector3).x, (other[1] as Vector3).z - (walker[1] as Vector3).z)
			if gap.length() < LANE_ROOM and ways[turn.x].dot(gap) > 0.0 and _off_line(gap, ways[turn.x]) < APART * 0.8:
				found[int(walker[0])] = 2
	return found


## How far a spot is to the side of where somebody is walking.
static func _off_line(spot: Vector2, way: Vector2) -> float:
	return absf(spot.cross(way.normalized())) if way.length_squared() > 0.01 else spot.length()


## This Cog for who_waits. Empty for one that is in a battle, or not on the street.
func room_row() -> Array:
	if not is_processing() or bool(get_meta("in_fight", false)) or bool(get_meta("factory", false)) or _route.size() < 2 or not _phase in [0, 1, 2]:
		return []
	var id := int(get_meta("do_id", 0))
	if _phase != 1:
		return [id, _ground if _phase == 0 else global_position, Vector3.ZERO, Room.STANDS]
	if _take_stage == "inside":
		return []
	if _take_stage == "door":
		return [id, global_position, _door_goal, Room.BUSY]
	if bool(get_meta("stand_by", false)) or bool(get_meta("edge_stop", false)):
		return [id, global_position, Vector3.ZERO, Room.STANDS]
	return [id, global_position, _points[_route[_slot if _joining else (_slot + 1) % _route.size()]], Room.WALKS]


## Where somebody walking this loop is after going that far.
static func point_ahead(points: Array, route: PackedInt32Array, slot: int, pos: Vector3, far: float) -> Vector3:
	for _step in route.size():
		slot = (slot + 1) % route.size()
		var goal: Vector3 = points[route[slot]]
		var gap := Vector2(goal.x - pos.x, goal.z - pos.z).length()
		if gap >= far:
			return pos.lerp(goal, far / maxf(gap, 0.001))
		far -= gap
		pos = goal
	return pos


## For a walking Cog that is not busy with a battle or a door: where it is and who it is.
func lane_state() -> Dictionary:
	if not is_processing() or _phase != 1 or _joining or not _take_stage in ["", "lane"] or _route.size() < 2 or bool(get_meta("in_fight", false)) or bool(get_meta("factory", false)):
		return {}
	var goal := _points[_route[(_slot + 1) % _route.size()]]
	return {
		"id": int(get_meta("do_id", 0)), "slot": _slot, "many": _route.size(), "at": global_position,
		"left": Vector2(goal.x - global_position.x, goal.z - global_position.z).length(),
		"waits": bool(get_meta("stand_by", false)) or bool(get_meta("edge_stop", false)),
	}


func keep_apart(pace: float) -> void:
	_pace = pace


## Whether a Toon who touches this Cog starts a battle. In the original only one on its walk
## could be met. Here one that flies in or away, or uses a building's door, can be met too.
func can_meet() -> bool:
	if on_lane():
		return _take_stage != "inside"
	return _phase in [0, 2, 3] and not _lose_on and not _dismissed and not bool(get_meta("in_fight", false))


## On its way over the sidewalk, to a door or from one.
func off_road() -> bool:
	return _phase == 3 or _phase == 0 and _from_building or _phase == 1 and (_joining or _take_stage == "door")


## It stays for a battle, whatever it was doing.
func stop_here() -> void:
	if not _phase in [0, 2, 3] or bool(get_meta("factory", false)):
		return
	_phase = 1
	_fly = 0.0
	_from_building = false
	_joining = true
	_path_ready = true
	_edges_left = maxi(_edges_left, 1)
	remove_meta("flying")
	set_meta("stand_by", true)


func on_lane() -> bool:
	# A suit in a battle has left the sidewalk. Counting it as still walking
	# makes every cog behind it idle until the fight ends.
	if bool(get_meta("in_fight", false)):
		return false
	if bool(get_meta("factory", false)):
		return true
	return _phase == 1


func _roam(delta: float) -> void:
	# It is about to join a battle, and waits for the round to end.
	if bool(get_meta("stand_by", false)) or bool(get_meta("edge_stop", false)):
		_idle(delta)
		return
	if bool(get_meta("playback", false)) and not _path_ready:
		_idle(delta)
		return
	if _take_stage == "door":
		_walk_door(delta)
		return
	if _take_stage == "inside":
		_idle(delta)
		return
	if _route.size() < 2:
		_begin_fly_out()
		return
	# The goal is always the next point on the right-hand loop. A saved goal
	# from another visit must not pull the suit across the street.
	_goal = _points[_route[(_slot + 1) % _route.size()]]
	if _joining:
		_join_lane(delta)
		return
	if _pace <= 0.0:
		_idle(delta)
		return
	_snap_to_lane()
	var flat := Vector2(global_position.x, global_position.z)
	var target := Vector2(_goal.x, _goal.z)
	var remaining := flat.distance_to(target)
	if remaining < 0.08:
		global_position = _goal
		_slot = (_slot + 1) % _route.size()
		_edges_left -= 1
		if _edges_left <= 0:
			if not _take.is_empty():
				_begin_door()
			elif _building_suit and _return_door.length_squared() > 1.0 and _door_still_cog():
				_begin_enter()
			elif _in_sellbot_courtyard() and global_position.y > 8.0:
				# DistributedSuitPlannerAI only ends a path on a STREET_POINT.
				# The raised platform holds the lobby doors and the lobby
				# itself, so a suit there walks on until it is back in the yard
				# and takes off from there.
				_edges_left = 1
				_step_lane()
			else:
				_begin_fly_out()
			return
		_step_lane()
		return
	var step := minf(WALK_SPEED * _pace * delta, remaining)
	var toward := (target - flat) / remaining
	global_position.x += toward.x * step
	global_position.z += toward.y * step
	var origin := _points[_route[_slot]]
	var span := Vector2(origin.x, origin.z).distance_to(target)
	if span > 0.001:
		global_position.y = lerpf(origin.y, _goal.y, 1.0 - remaining / span)
	_face(toward)
	_walk_time = fposmod(_walk_time + delta * _pace * _walk_fps, float(maxi(int(_walk.get("frames", 1)), 1)))
	var frames := int(_walk.get("frames", 1))
	if frames > 1:
		var frame := int(_walk_time)
		if frame >= frames:
			frame = 0
		var blend := _walk_time - float(frame)
		_pose_clip(_walk, frame, (frame + 1) % frames, blend)
	else:
		_idle(delta)


## DNA visgroup 11099 sits behind the Sellbot HQ lobby doors. Those two points
## are the only stand positions above the yard and past the platform.
func _behind_lobby() -> bool:
	if _route.size() < 2:
		return false
	if _in_sellbot_courtyard():
		# The four lobby doors stand in a row on the raised platform, at z -105.1.
		# The suit draws while it walks up to a door and through the doorway, and
		# stops drawing once it is past that wall. SellbotHqDoors swings the leaf.
		return global_position.y > 8.0 and global_position.z < _LOBBY_WALL_Z
	var origin := _points[_route[_slot]]
	var goal := _points[_route[(_slot + 1) % _route.size()]]
	return _lobby_point(origin) or _lobby_point(goal)


## DistributedDoor.avatarEnterDoorTrack walks a suit straight through the
## doorway, 1.5 feet to the side of the door's center line, through the one
## leaf that opened. Going in, that is the right leaf (+X here). Coming out,
## the left leaf (-X). The DNA lobby path leaves each door at an angle toward
## the next door, and runs down the middle of the double door, so the suit
## is drawn on the open leaf's line instead: it eases over during its last
## DOOR_EASE feet up the platform, walks the doorway straight, and eases back
## after it comes out. Its place on the path, and so its timing, does not change.
const DOOR_SIDE := 1.5
const DOOR_EASE := 6.0


func _shift_doorway() -> void:
	_door_shift = Vector3.ZERO
	if _route.size() < 2 or not _in_sellbot_courtyard():
		return
	if global_position.y < 8.0 or global_position.z < _LOBBY_WALL_Z:
		return
	var from := _points[_route[_slot]]
	var to := _points[_route[(_slot + 1) % _route.size()]]
	var here := global_position
	var side := 0.0
	var toward := Vector2.ZERO
	if _lobby_point(to) and _doorway_point(from):
		# In through the doorway, straight toward the lobby.
		side = from.x + DOOR_SIDE - here.x
		toward = Vector2(0.0, -1.0)
	elif _lobby_point(from) and _doorway_point(to):
		# Out through the doorway, straight toward the yard.
		side = to.x - DOOR_SIDE - here.x
		toward = Vector2(0.0, 1.0)
	elif _doorway_point(to) and not _lobby_point(from):
		# Walking up to a door: drift onto the open leaf's line.
		var left := Vector2(here.x, here.z).distance_to(Vector2(to.x, to.z))
		var weight := clampf(1.0 - left / DOOR_EASE, 0.0, 1.0)
		if weight <= 0.0:
			return
		side = DOOR_SIDE * weight
		var aim := Vector2(to.x + DOOR_SIDE - (here.x + side), to.z - here.z)
		toward = aim.normalized() if aim.length_squared() > 0.0025 else Vector2(0.0, -1.0)
	elif _doorway_point(from) and not _lobby_point(to):
		# Just came out of a door: drift back onto the path.
		var gone := Vector2(here.x, here.z).distance_to(Vector2(from.x, from.z))
		var weight := clampf(1.0 - gone / DOOR_EASE, 0.0, 1.0)
		if weight <= 0.0:
			return
		side = -DOOR_SIDE * weight
		var run := Vector2(to.x - from.x, to.z - from.z).normalized()
		var ahead := Vector2(from.x, from.z) + run * DOOR_EASE
		var aim := ahead - Vector2(here.x + side, here.z)
		toward = aim.normalized() if aim.length_squared() > 0.0025 else run
	else:
		return
	_door_shift = Vector3(side, 0.0, 0.0)
	global_position += _door_shift
	_face(toward)


## The point on the platform just in front of a lobby door.
func _doorway_point(point: Vector3) -> bool:
	return point.y > 8.0 and point.z < -100.0 and point.z > -110.0


func _unshift_doorway() -> void:
	if _door_shift != Vector3.ZERO:
		global_position -= _door_shift
		_door_shift = Vector3.ZERO


## DistributedSuitBase.enableRaycast. A walking Cog stands on the floor below its path. The tracks
## and stairs of the Trainyard dip between two points, where the path itself runs straight.
const _FLOOR_REACH := 4.0
const _FLOOR_SPEED := 14.0
var _yard_check := -1
## How far off its path the floor put it, and the height it was left at.
var _floor_gap := 0.0
var _floor_high := 0.0


func _follow_floor(delta: float) -> void:
	if _phase != 1 or _detail == 0 or not _in_trainyard():
		return
	var path := global_position
	var look := PhysicsRayQueryParameters3D.create(path + Vector3.UP * _FLOOR_REACH, path + Vector3.DOWN * _FLOOR_REACH * 2.0, 1)
	var found := get_world_3d().direct_space_state.intersect_ray(look)
	# A Toon in the way is not a floor.
	var wanted := _floor_gap
	if found.is_empty():
		wanted = 0.0
	elif found["collider"] is StaticBody3D:
		wanted = (found["position"] as Vector3).y - path.y
	_floor_gap = move_toward(_floor_gap, wanted, _FLOOR_SPEED * delta)
	global_position.y += _floor_gap
	_floor_high = global_position.y


func _in_trainyard() -> bool:
	if _yard_check == -1:
		var scene := get_tree().current_scene if is_inside_tree() else null
		_yard_check = 1 if scene != null and scene.scene_file_path.ends_with("cashbot_trainyard.tscn") else 0
	return _yard_check == 1


func _in_sellbot_courtyard() -> bool:
	if _courtyard_check == -1:
		var scene := get_tree().current_scene if is_inside_tree() else null
		_courtyard_check = 1 if scene != null and scene.scene_file_path.ends_with("sellbot_courtyard.tscn") else 0
	return _courtyard_check == 1


func _lobby_point(point: Vector3) -> bool:
	return point.y > 8.0 and point.z < -120.0


## DistributedSuit walks a Cog from the door it came out of to the lane. The
## door can be 40 feet away, so dropping it on the lane was a jump.
func _join_lane(delta: float) -> void:
	if _pace <= 0.0:
		_idle(delta)
		return
	var lane := _points[_route[_slot]]
	var flat := Vector2(global_position.x, global_position.z)
	var target := Vector2(lane.x, lane.z)
	var remaining := flat.distance_to(target)
	var step := WALK_SPEED * delta
	if remaining <= maxf(step, 0.08):
		global_position = lane
		_joining = false
		_step_lane()
	else:
		var toward := (target - flat) / remaining
		global_position.x += toward.x * step
		global_position.z += toward.y * step
		global_position.y = lerpf(global_position.y, lane.y, step / remaining)
		_face(toward)
	_march(delta)


## Drop the suit back onto the segment it is supposed to be walking.
func _snap_to_lane() -> void:
	var origin := _points[_route[_slot]]
	var start := Vector2(origin.x, origin.z)
	var end := Vector2(_goal.x, _goal.z)
	var here := Vector2(global_position.x, global_position.z)
	var edge := end - start
	var length := edge.length_squared()
	var along := 0.0
	if length > 0.0001:
		along = clampf((here - start).dot(edge) / length, 0.0, 1.0)
	var on_path := start.lerp(end, along)
	if here.distance_squared_to(on_path) > 0.12:
		global_position.x = on_path.x
		global_position.z = on_path.y
	global_position.y = lerpf(origin.y, _goal.y, along)


func _door_still_cog() -> bool:
	if _return_block < 0:
		return true
	var suits := get_parent()
	if suits == null:
		return true
	var street := suits.get_parent()
	if street == null:
		return true
	var buildings := street.get_node_or_null("StreetBuildings")
	if buildings == null or not buildings.has_method("block_taken"):
		return true
	return bool(buildings.call("block_taken", _return_block))


func _begin_enter() -> void:
	_phase = 3
	_fly = 0.0
	_enter_from = global_position
	_path_ready = true


func _enter_building(delta: float) -> void:
	_fly += delta
	var start := _enter_from
	var door := _return_door
	var flat := Vector2(start.x, start.z)
	var target := Vector2(door.x, door.z)
	var dist := flat.distance_to(target)
	var dur := maxf(dist / WALK_SPEED, 0.35)
	var along := clampf(_fly / dur, 0.0, 1.0)
	global_position = start.lerp(door, along)
	var toward := target - flat
	if toward.length_squared() > 0.0001:
		_face(toward.normalized())
	_walk_time = fposmod(_walk_time + delta * _walk_fps, float(maxi(int(_walk.get("frames", 1)), 1)))
	var frames := int(_walk.get("frames", 1))
	if frames > 1:
		var frame := int(_walk_time)
		if frame >= frames:
			frame = 0
		var blend := _walk_time - float(frame)
		_pose_clip(_walk, frame, (frame + 1) % frames, blend)
	if _fly < dur:
		return
	departed.emit()
	if bool(get_meta("pooled", false)):
		set_meta("pooled", false)
		return
	queue_free()


## The suit is leaving the street. Rise on the propeller instead of popping out.
## DistributedSuit.enterDanceThenFlyAway. The toons fled or went sad.
func dance_then_fly() -> void:
	if _lose_on or _dismissed or _phase != 1:
		return
	hold_fight(false, global_position, rotation.y)
	_phase = 4
	_fly = 0.0
	_dance_key = ""
	_ground = global_position


func _dance(delta: float) -> void:
	_fly += delta
	if _fly >= DANCE_SECONDS:
		_begin_fly_out()
		return
	if _dance_key == "":
		_dance_key = _dance_clip()
	if _dance_key == "":
		_idle(delta)
		return
	var frames := int((_attacks.get(_dance_key, {}) as Dictionary).get("frames", 0))
	var length := float(frames) / _attack_fps(_dance_key) if frames > 1 else DANCE_SECONDS
	play_attack(_dance_key, fposmod(_fly, length))


## The victory clip when this body has one. Where it is missing, the closest
## clip that is there: a song and dance, then a scolding finger.
func _dance_clip() -> String:
	var folder := body
	if bool(_source.get("skeleton", false)):
		folder = "robot_%s" % body
	for key in ["victory", "song-and-dance", "finger-wag"]:
		if FileAccess.file_exists("res://assets/cogs/anims/%s/%s.walk" % [folder, key]):
			return key
	return ""


func fly_away() -> bool:
	if bool(get_meta("in_fight", false)) or _lose_on:
		_dismissed = true
		return true
	if _phase == 2 or _phase == 3:
		return true
	set_meta("flying", true)
	_begin_fly_out()
	return true


func _can_depart() -> bool:
	if _lose_on:
		return _lose_age >= LOSE_SECONDS
	return not bool(get_meta("in_fight", false))


func _drop_defeated() -> void:
	_dismissed = false
	set_meta("in_fight", false)
	departed.emit()
	if bool(get_meta("pooled", false)):
		set_meta("pooled", false)
		visible = false
		set_process(false)
		return
	queue_free()


func _fly_out_alpha() -> float:
	var fade_start := maxf(FROM_SKY - 1.0, 0.0)
	if _fly <= fade_start:
		return 1.0
	return 1.0 - clampf(_fly - fade_start, 0.0, 1.0)


func _begin_fly_out() -> void:
	# A second call was restarting the takeoff, so the suit played the
	# landing backwards from the top over and over.
	if _phase == 2:
		return
	if int(_landing.get("frames", 0)) <= 1:
		var paths := _suit_paths(_source)
		_landing = _read_bank(String(paths["landing"]))
		if int(_landing.get("frames", 0)) > 1:
			_landing_frames = int(_landing["frames"])
		_prepare_landing()
	_phase = 2
	_fly = 0.0
	_ground = global_position
	_dance_key = ""
	_set_alpha(1.0)
	_attach_propeller()
	_play_propeller(false)


func _read_take(resume: Dictionary) -> void:
	var found: Variant = resume.get("takeover", {})
	if not (found is Dictionary) or (found as Dictionary).is_empty():
		found = get_meta("takeover", {})
	_take = found if found is Dictionary else {}
	if _take.is_empty():
		_take_stage = ""
		return
	_take_stage = String(resume.get("take_stage", "lane"))


func _begin_door() -> void:
	_take_stage = "door"
	_door_goal = _TRAFFIC.stand_outside(global_position, _TRAFFIC.read_pos(_take.get("pos", [])))
	_goal = _door_goal


func _walk_door(delta: float) -> void:
	var flat := Vector2(global_position.x, global_position.z)
	var target := Vector2(_door_goal.x, _door_goal.z)
	var remaining := flat.distance_to(target)
	if remaining < 0.08:
		global_position = _door_goal
		_arrive_door()
		return
	var step := minf(WALK_SPEED * delta, remaining)
	var toward := (target - flat) / remaining
	global_position.x += toward.x * step
	global_position.z += toward.y * step
	global_position.y = lerpf(global_position.y, _door_goal.y, step / remaining)
	_face(toward)
	_walk_time = fposmod(_walk_time + delta * _walk_fps, float(maxi(int(_walk.get("frames", 1)), 1)))
	var frames := int(_walk.get("frames", 1))
	if frames > 1:
		var frame := int(_walk_time)
		if frame >= frames:
			frame = 0
		_pose_clip(_walk, frame, (frame + 1) % frames, _walk_time - float(frame))
	else:
		_idle(delta)


func _arrive_door() -> void:
	if _take_stage == "inside":
		return
	_take_stage = "inside"
	if bool(get_meta("playback", false)):
		return
	var host := get_parent()
	if host != null and host.has_method("finish_takeover"):
		host.call("finish_takeover", _take)
	departed.emit()


func retire() -> void:
	visible = false
	set_process(false)
	if _sound != null:
		_sound.stop()
	_detach_propeller()
	_release_nametag()


func _give_up() -> void:
	set_meta("discard", true)
	departed.emit()
	queue_free()


## The route is already the right-hand loop. The next point is always forward.
## DistributedSuitPlannerAI chooses that path before the suit is generated.
## Here it waits until the landing, so a suit still in the sky does not
## search the street graph.
func _assign_path() -> void:
	if _path_ready:
		_step_lane()
		return
	if bool(get_meta("playback", false)):
		var given := int(get_meta("net_edges", -1))
		if given < 0:
			return
		_path_ready = true
		_edges_left = given
		_step_lane()
		return
	_path_ready = true
	_edges_left = _street_stay(_route.size())
	if not _take.is_empty():
		var door_slot := _TRAFFIC.nearest_route(_points, _route, _TRAFFIC.read_pos(_take.get("pos", [])))
		_edges_left = _TRAFFIC.door_steps(_slot, door_slot, _route.size())
		_take_stage = "lane"
	elif _building_suit and _return_exit.length_squared() > 1.0:
		var back_slot := _TRAFFIC.nearest_route(_points, _route, _return_exit)
		_edges_left = _TRAFFIC.door_steps(_slot, back_slot, _route.size())
	_step_lane()


func _step_lane() -> void:
	if _route.size() < 2:
		_begin_fly_out()
		return
	var nxt := (_slot + 1) % _route.size()
	_goal = _points[_route[nxt]]
	var toward := Vector2(_goal.x - global_position.x, _goal.z - global_position.z)
	if toward.length_squared() > 0.0001:
		_face(toward.normalized())


func _face(toward: Vector2) -> void:
	# Heading 0 faces -Z, matching the tutorial suit.
	rotation.y = atan2(-toward.x, -toward.y)


## A walk with the hands full: a food tray, or the handle of a cart.
func _pose_tray(clip: String, delta: float) -> bool:
	var path := "res://assets/cogs/anims/%s/%s.walk" % [body, clip]
	if not FileAccess.file_exists(path):
		return false
	if not _tray_banks.has(path):
		var loaded: Variant = _read_bank(path)
		if loaded is Dictionary:
			_tray_banks[path] = loaded
	var bank: Dictionary = _tray_banks.get(path, {})
	if int(bank.get("frames", 0)) <= 1:
		return false
	_tray_time += delta
	_pose_elapsed(bank, _tray_time, 24.0, true)
	return true


func _march(delta: float) -> void:
	var frames := int(_walk.get("frames", 1))
	if frames <= 1:
		_idle(delta)
		return
	_walk_time = fposmod(_walk_time + delta * _walk_fps, float(frames))
	var frame := int(_walk_time)
	if frame >= frames:
		frame = 0
	_pose_clip(_walk, frame, (frame + 1) % frames, _walk_time - float(frame))


func _idle(delta: float) -> void:
	var frames := int(_neutral.get("frames", 1))
	if frames <= 1:
		return
	_idle_time = fposmod(_idle_time + delta * _neutral_fps, float(frames))
	var frame := int(_idle_time)
	if frame >= frames:
		frame = 0
	var blend := _idle_time - float(frame)
	_pose_clip(_neutral, frame, (frame + 1) % frames, blend)


func _pose_elapsed(bank: Dictionary, elapsed: float, fps: float, looping: bool) -> void:
	var frames := int(bank.get("frames", 0))
	if frames <= 1:
		_idle(0.0)
		return
	var span := float(frames) / fps
	var time := elapsed
	if looping:
		time = fposmod(elapsed, span)
	else:
		time = clampf(elapsed, 0.0, span)
	var cursor := time * fps
	var frame := mini(int(cursor), frames - 1)
	var following := frame
	if looping:
		following = (frame + 1) % frames
	else:
		following = mini(frame + 1, frames - 1)
	var blend := 0.0 if following == frame else cursor - float(frame)
	_pose_clip(bank, frame, following, blend)


## Where the top of the head is right now, above the feet. 0 leaves the name
## card at its usual height.
func head_top() -> float:
	if head_tall <= 0.0 or bool(_source.get("skeleton", false)):
		return 0.0
	if not is_instance_valid(_head_joint) or not _head_joint.is_inside_tree():
		_head_joint = _find(self, "joint_head") as Node3D
	if _head_joint == null:
		return 0.0
	return _head_joint.global_position.y - global_position.y + head_tall


func _release_nametag() -> void:
	var board := _name_board()
	if board != null and board.has_method("release"):
		board.call("release", self)


func _add_nametag() -> void:
	var board := _name_board()
	if board == null or not board.has_method("add"):
		return
	var dept_name := str(_DEPT_NAMES.get(dept, "Bossbot"))
	var level_text := "Level %d" % cog_level
	if _version >= 3:
		level_text += " v3.0"
	elif _revives > 0:
		level_text += " v2.0"
	# SuitBaseNameWithLevel: name, department, level, on the translucent suit card.
	var title := _HENCHMEN.TITLE + "\n" if _henchman else ""
	board.call("add", self, "%s\n%s%s\n%s" % [cog_name, title, dept_name, level_text], "cog")


func _attach_propeller() -> void:
	if _propeller != null:
		_propeller.visible = true
		return
	var packed := load("res://assets/cogs/props/propeller.glb") as PackedScene
	if packed == null:
		return
	var head := _find(self, "joint_head") as Node3D
	if head == null:
		return
	_propeller = packed.instantiate() as Node3D
	_propeller.name = "Propeller"
	head.add_child(_propeller)
	_own_materials(_propeller)
	_prop_bank = _read_bank("res://assets/cogs/props/propeller.walk", _propeller)


func _detach_propeller() -> void:
	if _sound != null:
		_sound.stop()
	if _propeller != null:
		_propeller.visible = false


func _play_propeller(inbound: bool) -> void:
	var file := "ENC_propeller_in.ogg" if inbound else "ENC_propeller_out.ogg"
	var path := "res://assets/cogs/audio/" + file
	if not FileAccess.file_exists(path):
		return
	if _sound == null:
		_sound = ToonAudio.effect_3d()
		_sound.name = "PropellerSound"
		_sound.unit_size = 25.0
		add_child(_sound)
	_sound.stream = load(path)
	_sound.play()


func _spin_propeller(delta: float, inbound: bool) -> void:
	if _propeller == null:
		return
	var frames := int(_prop_bank.get("frames", 0))
	if frames <= 1:
		_propeller.rotate_object_local(Vector3(0, 0, 1), delta * 28.0)
		return
	_prop_time += delta
	var spin_end := 8
	if inbound:
		var loop_span := float(mini(spin_end, frames - 1) + 1)
		var spin := fposmod(_prop_time * _prop_fps, loop_span)
		if _fly > _wait:
			spin = clampf(_wait * _prop_fps + (_fly - _wait) * _prop_fps, 0.0, float(frames - 1))
		var frame := mini(int(spin), frames - 1)
		var following := (frame + 1) % frames
		if _fly <= _wait:
			following = (frame + 1) % int(loop_span)
		var blend := spin - float(frame)
		_pose_clip(_prop_bank, frame, following, blend)
	else:
		var cursor := float(frames - 1) - _prop_time * _prop_fps
		cursor = clampf(cursor, 0.0, float(frames - 1))
		var frame := mini(int(cursor), frames - 1)
		var following := mini(frame + 1, frames - 1)
		var blend := cursor - float(frame)
		_pose_clip(_prop_bank, frame, following, blend)


func _set_alpha(alpha: float) -> void:
	_fade_node(self, clampf(alpha, 0.0, 1.0))


func _fade_node(node: Node, shown: float) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var mesh := mesh_node.mesh
		if mesh != null:
			for index in mesh.get_surface_count():
				_fade_material(mesh.surface_get_material(index), shown)
				_fade_material(mesh_node.get_surface_override_material(index), shown)
	for child in node.get_children():
		_fade_node(child, shown)


func _fade_material(material: Material, shown: float) -> void:
	if not (material is ShaderMaterial):
		return
	var shader := material as ShaderMaterial
	var tint: Variant = shader.get_shader_parameter("albedo_color")
	var color := Color.WHITE
	if tint is Color:
		color = tint
	color.a = shown
	shader.set_shader_parameter("albedo_color", color)


func _own_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh_node.mesh != null:
			for index in mesh_node.mesh.get_surface_count():
				var source := mesh_node.get_surface_override_material(index)
				if source == null:
					source = mesh_node.mesh.surface_get_material(index)
				if source is BaseMaterial3D:
					var copy := _shade_material(source as BaseMaterial3D)
					mesh_node.set_surface_override_material(index, copy)
					_materials.append(copy)
				elif source is ShaderMaterial:
					mesh_node.set_surface_override_material(index, source)
					_materials.append(source)
	for child in node.get_children():
		_own_materials(child)


func _shade_material(source: BaseMaterial3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _SHADE
	material.set_shader_parameter("albedo_color", source.albedo_color)
	var textured := source.albedo_texture != null
	material.set_shader_parameter("use_albedo_texture", 1.0 if textured else 0.0)
	if textured:
		material.set_shader_parameter("albedo_texture", source.albedo_texture)
	var cut := 0.0
	if source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
		cut = source.alpha_scissor_threshold if source.alpha_scissor_threshold > 0.01 else 0.5
	elif textured and source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and source.albedo_texture.resource_path.contains("/skeleton/"):
		# A Skelecog's gears, bulbs and springs are cut to shape, or they sit in black boxes.
		cut = 0.5
	material.set_shader_parameter("cutout", cut)
	material.set_shader_parameter("use_vertex_color", 1.0 if source.vertex_color_use_as_albedo else 0.0)
	return material


## The two taller suits have hand.png, which draws the fingers, and the original
## tints it. The stout one has bare hands in the plain color.
func _paint_hands(actor: Node) -> void:
	var tint := _CORP_HAND
	if _HAND_COLOR.has(cog_code):
		tint = _HAND_COLOR[cog_code] as Color
	_paint_hand_node(actor, tint)


func _paint_hand_node(node: Node, tint: Color) -> void:
	if node is MeshInstance3D and str(node.name) == "hands":
		var mesh_node := node as MeshInstance3D
		var count := 0
		if mesh_node.mesh != null:
			count = mesh_node.mesh.get_surface_count()
		for index in count:
			var material := mesh_node.get_surface_override_material(index) as ShaderMaterial
			if material == null:
				continue
			if body == "c":
				material.set_shader_parameter("use_albedo_texture", 0.0)
			material.set_shader_parameter("use_vertex_color", 0.0)
			material.set_shader_parameter("albedo_color", tint)
	for child in node.get_children():
		_paint_hand_node(child, tint)


## Laser is a skelecog drawn as colored light, or as a blueprint for a v3.0. A waiter keeps the cog and wears
## the white suit from phase_3.5/maps/waiter_m_*.png.
func _dress_look(actor: Node) -> void:
	if _laser:
		_paint_laser(actor)
	elif _henchman and bool(_source.get("skeleton", false)):
		_paint_bones(actor)
	elif _henchman or _waiter or _outfit != "":
		_paint_waiter(actor)
		_OUTFITS.add_pieces(actor as Node3D, _outfit, cog_code)


func _paint_laser(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if not str(mesh_node.name).to_lower().contains("shadow") and mesh_node.mesh != null:
			for index in mesh_node.mesh.get_surface_count():
				var material := mesh_node.get_surface_override_material(index) as ShaderMaterial
				if material == null:
					var source := mesh_node.mesh.surface_get_material(index)
					if source is BaseMaterial3D:
						material = _shade_material(source as BaseMaterial3D)
						mesh_node.set_surface_override_material(index, material)
				if material == null:
					continue
				if _version >= 3:
					material.shader = _BLUEPRINT
					var glow := ShaderMaterial.new()
					glow.shader = _BLUEPRINT_GLOW
					material.next_pass = glow
					continue
				var tint: Variant = material.get_shader_parameter("albedo_color")
				var color := Color(1, 0, 0, 1)
				if tint is Color:
					color = Color(_SPOT.COLORS[_beam], (tint as Color).a)
				material.shader = _LASER
				material.set_shader_parameter("albedo_color", color)
	for child in node.get_children():
		_paint_laser(child)


## Black metal, and a tie in the department's color, for a Henchman who is a Skelecog.
func _paint_bones(actor: Node) -> void:
	for node: Node in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		for index in mesh_node.mesh.get_surface_count():
			var material := mesh_node.get_surface_override_material(index) as ShaderMaterial
			if material == null:
				continue
			var black := _HENCHMEN.bones(material.get_shader_parameter("albedo_texture") as Texture2D, dept)
			if black != null:
				material.set_shader_parameter("albedo_texture", black)


## Puts new cloth on the suit: a waiter's, a Henchman's, or a holiday outfit.
func _paint_waiter(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var cloth := _waiter_texture(str(mesh_node.name))
		if cloth != null and mesh_node.mesh != null:
			for index in mesh_node.mesh.get_surface_count():
				var material := mesh_node.get_surface_override_material(index) as ShaderMaterial
				if material == null:
					var source := mesh_node.mesh.surface_get_material(index)
					if source is BaseMaterial3D:
						material = _shade_material(source as BaseMaterial3D)
						mesh_node.set_surface_override_material(index, material)
				if material == null:
					continue
				material.set_shader_parameter("albedo_texture", cloth)
				material.set_shader_parameter("use_albedo_texture", 1.0)
	for child in node.get_children():
		_paint_waiter(child)


func _waiter_texture(part: String) -> Texture2D:
	if _outfit != "":
		return _OUTFITS.cloth(_outfit, part, body)
	if _henchman:
		return _HENCHMEN.cloth(part, dept, _waiter)
	var path := ""
	match part:
		"torso":
			path = _WAITER_BLAZER
		"arms":
			path = _WAITER_SLEEVE
		"legs":
			path = _WAITER_LEG
	if path == "":
		return null
	if ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(path)) != OK:
		return null
	return ImageTexture.create_from_image(image)


func _quiet_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_quiet_shadows(child)


func _suit_paths(cog: Dictionary) -> Dictionary:
	var code := str(cog.get("code", ""))
	var suit_body := str(cog.get("body", "c"))
	return {
		"model": str(cog.get("model", "res://assets/cogs/suits/%s.glb" % code)),
		"walk": str(cog.get("walk", "res://assets/cogs/anims/%s/walk.walk" % suit_body)),
		"neutral": str(cog.get("neutral", "res://assets/cogs/anims/%s/neutral.walk" % suit_body)),
		"landing": str(cog.get("landing", "res://assets/cogs/anims/%s/landing.walk" % suit_body)),
	}


## Suit.generateCorporateMedallion. The robot export wears a Sellbot badge.
func _paint_medallion(actor: Node) -> void:
	var icon := _find_named(actor, "Icon")
	if icon == null or icon.mesh == null:
		return
	var texture: Texture2D = _MEDALLION.get(dept, _CORP_ICON)
	for index in icon.mesh.get_surface_count():
		var material := icon.get_surface_override_material(index) as ShaderMaterial
		if material == null:
			continue
		material.set_shader_parameter("albedo_texture", texture)
		material.set_shader_parameter("use_albedo_texture", 1.0)
		material.set_shader_parameter("albedo_color", Color.WHITE)


func _find_named(node: Node, tail: String) -> MeshInstance3D:
	if node is MeshInstance3D and str(node.name).ends_with(tail):
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_named(child, tail)
		if found != null:
			return found
	return null

## Both wrists carry a white shirt cuff into the sleeve, and a flat gray
## lining that sits on the pinstripe. The cuffs stay. The linings go. The
## black ring at the neck stays. Clips for these bodies drop the same
## surfaces, so the pose swap still lines materials up with the standing mesh.
func _hide_sleeve_pop(actor: Node) -> void:
	var suit := _find(actor, "node") as MeshInstance3D
	if suit == null or suit.mesh == null:
		return
	var drop: Array[int] = []
	for index in suit.mesh.get_surface_count():
		var arrays := suit.mesh.surface_get_arrays(index)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var material := suit.mesh.surface_get_material(index) as BaseMaterial3D
		var textured := material != null and material.albedo_texture != null
		if not textured and verts.size() > 9:
			drop.append(index)
	if drop.is_empty():
		return
	var kept := ArrayMesh.new()
	for index in suit.mesh.get_surface_count():
		if drop.has(index):
			continue
		var kept_arrays := suit.mesh.surface_get_arrays(index)
		kept.add_surface_from_arrays(suit.mesh.surface_get_primitive_type(index), kept_arrays)
		kept.surface_set_material(kept.get_surface_count() - 1, suit.mesh.surface_get_material(index))
	suit.mesh = kept


static func _drops_sleeve_pop(path: String) -> bool:
	return path.contains("/anims/a/") or path.contains("/anims/b/") or path.contains("/anims/c/")


func _pose_clip(bank: Dictionary, frame: int, following: int, blend: float) -> void:
	if _detail == 0:
		bank["shown"] = -1
		return
	# A visible suit blends. The in-between pose is a shader mix, so the
	# street does not rewrite a vertex buffer on every display frame.
	var fraction := clampf(blend, 0.0, 1.0)
	var the_show := int(bank.get("shown", -1)) != frame
	if the_show:
		bank["shown"] = frame
	var clips: Array = bank.get("clips", [])
	for item in clips:
		var record: Dictionary = item
		var instance := _mesh3d(record.get("instance"))
		if instance == null:
			continue
		var posed := _frame_mesh(record, frame)
		if posed == null:
			continue
		var shown := posed
		var amount := 0.0
		if fraction > 0.001 and following != frame:
			var mixed := _blend_mesh(record, frame, following)
			if mixed != null:
				shown = mixed
				amount = fraction
		if instance.mesh != shown:
			instance.mesh = shown
			the_show = true
		_set_pose_blend(record.get("overrides", []), amount)
		if not the_show:
			continue
		_apply_overrides(instance, shown, record.get("overrides", []))
	var joints: Array = bank.get("joints", [])
	for item in joints:
		var record: Dictionary = item
		var joint := _node3d(record.get("node"))
		if joint == null:
			continue
		var frames: Array = record["frames"]
		if frames.is_empty():
			continue
		var posed_frame := _joint_at(record, frame)
		if fraction > 0.001:
			var nxt := _joint_at(record, following)
			posed_frame.origin = posed_frame.origin.lerp(nxt.origin, fraction)
			posed_frame.basis = _blend_basis(posed_frame.basis, nxt.basis, fraction)
		# The body shader blends every display frame. The joint uses that same
		# fraction, so a prop on the suit does not step between baked frames.
		var stamp := frame * 100000 + int(fraction * 10000.0)
		# The stamp only means this clip already wrote this pose. A hit clip
		# writes the same joint in between, and skipping here left that pose on.
		if int(record.get("pose_id", 0)) == 0:
			_pose_seq += 1
			record["pose_id"] = _pose_seq
		var pose_id := int(record["pose_id"])
		if int(record.get("stamp", -1)) == stamp and int(joint.get_meta("pose_owner", 0)) == pose_id:
			continue
		record["stamp"] = stamp
		joint.set_meta("pose_owner", pose_id)
		# The clip stores the joint in the same space as the posed body.
		# The head stays on the neck when that matrix is used as the pose.
		joint.transform = posed_frame
		if _outfit == _OUTFITS.CLERK and joint.has_node("OutfitStamp"):
			(joint.get_node("OutfitStamp") as Node3D).visible = _OUTFITS.gripped(joint) and not has_meta("stamp_away")
		if _outfit == _OUTFITS.CRITIC and joint.has_node(_OUTFITS.PEN):
			(joint.get_node(_OUTFITS.PEN) as Node3D).visible = _OUTFITS.gripped(joint) and not has_meta("pen_away")


func _frame_mesh(record: Dictionary, frame: int) -> ArrayMesh:
	var poses: Array = record.get("poses", [])
	if frame < 0 or frame >= poses.size():
		return null
	var slot: Variant = poses[frame]
	if slot is ArrayMesh:
		return slot as ArrayMesh
	var source: Dictionary = record.get("source", {})
	return _ensure_pose(source, frame)


func _blend_mesh(record: Dictionary, frame: int, following: int) -> ArrayMesh:
	var source: Dictionary = record.get("source", {})
	var cache: Dictionary = source.get("blend_meshes", {})
	var pair := frame * 10000 + following
	var cached: ArrayMesh = cache.get(pair) as ArrayMesh
	if cached != null and cached.get_surface_count() > 0:
		return cached
	var blended := _mix_meshes(_frame_mesh(record, frame), _frame_mesh(record, following))
	if blended == null:
		return null
	cache[pair] = blended
	source["blend_meshes"] = cache
	return blended


func _mesh_between(record: Dictionary, frame: int, goal: Dictionary, goal_frame: int) -> ArrayMesh:
	var source: Dictionary = record.get("source", {})
	var cache: Dictionary = source.get("between_meshes", {})
	var other: Dictionary = goal.get("source", {})
	var pair := "%d:%d:%s" % [frame, goal_frame, is_same(source, other)]
	var cached: ArrayMesh = cache.get(pair) as ArrayMesh
	if cached != null and cached.get_surface_count() > 0:
		return cached
	var mixed := _mix_meshes(_frame_mesh(record, frame), _frame_mesh(goal, goal_frame))
	if mixed != null:
		cache[pair] = mixed
		source["between_meshes"] = cache
	return mixed


## One mesh that holds both poses: the first one, and where each corner is in the second.
static func _mix_meshes(first: ArrayMesh, second: ArrayMesh) -> ArrayMesh:
	if first == null or second == null or first.get_surface_count() != second.get_surface_count():
		return null
	var blended := ArrayMesh.new()
	for index in first.get_surface_count():
		var left: Array = first.surface_get_arrays(index)
		var right: Array = second.surface_get_arrays(index)
		var vertex_slot: Variant = left[Mesh.ARRAY_VERTEX]
		var next_slot: Variant = right[Mesh.ARRAY_VERTEX]
		if not (vertex_slot is PackedVector3Array) or not (next_slot is PackedVector3Array):
			return null
		var positions: PackedVector3Array = vertex_slot
		var next_positions: PackedVector3Array = next_slot
		if positions.size() != next_positions.size() or positions.is_empty():
			return null
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		var normal_slot: Variant = left[Mesh.ARRAY_NORMAL]
		if normal_slot is PackedVector3Array:
			var normals: PackedVector3Array = normal_slot
			if normals.size() == positions.size():
				arrays[Mesh.ARRAY_NORMAL] = normals
		var uv_slot: Variant = left[Mesh.ARRAY_TEX_UV]
		if uv_slot is PackedVector2Array:
			var uvs: PackedVector2Array = uv_slot
			if uvs.size() == positions.size():
				arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_CUSTOM0] = _custom_rgba(next_positions)
		var next_normal_slot: Variant = right[Mesh.ARRAY_NORMAL]
		if next_normal_slot is PackedVector3Array:
			var next_normals: PackedVector3Array = next_normal_slot
			if next_normals.size() == positions.size():
				arrays[Mesh.ARRAY_TANGENT] = _tangents_from_vec3(next_normals)
		var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		blended.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	return blended


func _apply_overrides(instance: MeshInstance3D, posed: ArrayMesh, overrides: Array) -> void:
	for index in overrides.size():
		var material := overrides[index] as Material
		if material != null and index < posed.get_surface_count():
			instance.set_surface_override_material(index, material)


func _set_pose_blend(overrides: Array, amount: float) -> void:
	for item in overrides:
		var material := item as ShaderMaterial
		if material != null:
			material.set_shader_parameter("pose_blend", amount)
			var glow := material.next_pass as ShaderMaterial
			if glow != null:
				glow.set_shader_parameter("pose_blend", amount)


static func _custom_rgba(points: PackedVector3Array) -> PackedFloat32Array:
	var packed := PackedFloat32Array()
	packed.resize(points.size() * 4)
	var at := 0
	for point in points:
		packed[at] = point.x
		packed[at + 1] = point.y
		packed[at + 2] = point.z
		packed[at + 3] = 0.0
		at += 4
	return packed


static func _tangents_from_vec3(normals: PackedVector3Array) -> PackedFloat32Array:
	var packed := PackedFloat32Array()
	packed.resize(normals.size() * 4)
	var at := 0
	for normal in normals:
		packed[at] = normal.x
		packed[at + 1] = normal.y
		packed[at + 2] = normal.z
		packed[at + 3] = 1.0
		at += 4
	return packed


func _camera_detail() -> int:
	if _block_hidden():
		return 0
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 2
	var chest := global_position + Vector3(0.0, height * 0.45, 0.0)
	var dist2 := chest.distance_squared_to(cam.global_position)
	# Off-screen suits hold their last pose. Every suit you can see blends.
	if dist2 > 16.0 * 16.0 and cam.is_position_behind(chest) and not cam.is_position_in_frustum(chest):
		return 0
	return 2


## A suit on a stashed block stays on its path, but it does not draw or animate.
func _block_hidden() -> bool:
	if _far_gone:
		visible = false
		return true
	# A facility hides its own Cogs, and this must not bring them back.
	# One waiting behind glass cannot be touched, but everyone can see it.
	if bool(get_meta("office_hidden", false)):
		visible = bool(get_meta("behind_glass", false))
		return not visible
	var suits := get_parent()
	if suits == null:
		return false
	var street := suits.get_parent()
	if street == null or not street.has_method("zone_visible_at"):
		visible = true
		return false
	var tick := Engine.get_process_frames()
	if tick % 8 != int(get_instance_id()) % 8 and has_meta("zone_hide"):
		var cached := bool(get_meta("zone_hide"))
		visible = not cached
		return cached
	var hidden := not bool(street.call("zone_visible_at", global_position))
	set_meta("zone_hide", hidden)
	visible = not hidden
	return hidden


func _attack_fps(key: String) -> float:
	var info: Dictionary = _body_timing.get(key, {})
	var fps := float(info.get("fps", 0.0))
	if fps > 1.0:
		return fps
	return _walk_fps


static func _face_normals(positions: PackedVector3Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	normals.resize(positions.size())
	var index := 0
	while index + 2 < positions.size():
		var edge_a := positions[index + 1] - positions[index]
		var edge_b := positions[index + 2] - positions[index]
		var normal := edge_a.cross(edge_b)
		if normal.length_squared() < 0.000001:
			normal = Vector3.UP
		else:
			normal = normal.normalized()
		normals[index] = normal
		normals[index + 1] = normal
		normals[index + 2] = normal
		index += 3
	return normals


static func _smooth_normals(positions: PackedVector3Array) -> PackedVector3Array:
	var flat := _face_normals(positions)
	var normals := PackedVector3Array()
	normals.resize(positions.size())
	var groups: Dictionary = {}
	for index in positions.size():
		var point := positions[index]
		var key := Vector3i(int(round(point.x * 1000.0)), int(round(point.y * 1000.0)), int(round(point.z * 1000.0)))
		var ids := PackedInt32Array()
		if groups.has(key):
			ids = groups[key]
		ids.append(index)
		groups[key] = ids
	for key in groups:
		var ids := groups[key] as PackedInt32Array
		var sum := Vector3.ZERO
		for index in ids:
			sum += flat[index]
		if sum.length_squared() < 0.000001:
			sum = Vector3.UP
		else:
			sum = sum.normalized()
		for index in ids:
			normals[index] = sum
	return normals


static func index_next() -> bool:
	if _index_cursor >= _INDEX_PATHS.size():
		return false
	var path := _INDEX_PATHS[_index_cursor]
	_index_cursor += 1
	if not _clip_files.has(path):
		_clip_files[path] = _parse_clip(path)
	return true


## One missing pose across every clip already opened. The street calls this
## between spawns so a landing never builds its whole clip on the frame it appears.
static func bake_one() -> bool:
	if _bake_done:
		return false
	for path in _clip_files.keys():
		var parsed: Dictionary = _clip_files[path]
		var nodes: Array = parsed.get("nodes", [])
		for item in nodes:
			if not (item is Dictionary):
				continue
			var node: Dictionary = item
			var poses: Array = node.get("poses", [])
			for frame in poses.size():
				if poses[frame] is ArrayMesh:
					continue
				_ensure_pose(node, frame)
				return true
	_bake_done = true
	return false


func _read_bank(path: String, root: Node = null) -> Dictionary:
	if not _clip_files.has(path):
		_clip_files[path] = _parse_clip(path)
	var search: Node = self if root == null else root
	return _bind_clip(_clip_files[path], search)


static func _parse_clip(path: String) -> Dictionary:
	_bake_done = false
	var nodes: Array = []
	var joints: Array = []
	var empty := {"nodes": nodes, "joints": joints, "frames": 0}
	if not FileAccess.file_exists(path):
		return empty
	var bytes := _PACKED.bytes_of(path)
	if bytes.size() < 16 or bytes.slice(0, 6).get_string_from_ascii() != "TWALK3":
		return empty
	var at := 8
	var frame_count := bytes.decode_u32(at)
	at += 4
	var node_count := bytes.decode_u32(at)
	at += 4
	for _node_index in node_count:
		var name_len := bytes.decode_u16(at)
		at += 2
		var node_name := bytes.slice(at, at + name_len).get_string_from_utf8()
		at += name_len
		var surface_count := bytes.decode_u32(at)
		at += 4
		var drop_pop := _drops_sleeve_pop(path) and node_name == "node"
		var surfaces: Array = []
		for _surface_index in surface_count:
			var vertex_count := bytes.decode_u32(at)
			at += 4
			var has_uv := bytes.decode_u8(at)
			at += 1
			var uvs := PackedVector2Array()
			if has_uv != 0:
				uvs.resize(vertex_count)
				for index in vertex_count:
					var u := bytes.decode_float(at)
					at += 4
					var v := bytes.decode_float(at)
					at += 4
					uvs[index] = Vector2(u, v)
			var base := at
			at += frame_count * vertex_count * 12
			var drop := drop_pop and has_uv == 0 and vertex_count > 9
			if drop:
				continue
			if vertex_count >= 1 and base + frame_count * vertex_count * 12 <= bytes.size():
				surfaces.append({"uv": uvs, "verts": vertex_count, "base": base})
		if surfaces.is_empty():
			continue
		var poses: Array = []
		poses.resize(frame_count)
		nodes.append({
			"name": node_name,
			"surfaces": surfaces,
			"poses": poses,
			"bytes": bytes,
		})
	if at + 4 > bytes.size():
		return {"nodes": nodes, "joints": joints, "frames": frame_count}
	var joint_count := bytes.decode_u32(at)
	at += 4
	for _joint_index in joint_count:
		if at + 2 > bytes.size():
			break
		var name_len := bytes.decode_u16(at)
		at += 2
		if at + name_len + 64 > bytes.size():
			break
		var joint_name := bytes.slice(at, at + name_len).get_string_from_utf8()
		at += name_len
		var bind_cells := PackedFloat32Array()
		bind_cells.resize(16)
		for cell in 16:
			bind_cells[cell] = bytes.decode_float(at)
			at += 4
		var base := at
		at += frame_count * 64
		var frames: Array = []
		frames.resize(frame_count)
		joints.append({
			"name": joint_name,
			"bind": _transform_from_panda(bind_cells),
			"base": base,
			"bytes": bytes,
			"frames": frames,
		})
	return {"nodes": nodes, "joints": joints, "frames": frame_count}


static func _ensure_pose(node: Dictionary, frame: int) -> ArrayMesh:
	var poses: Array = node.get("poses", [])
	if frame < 0 or frame >= poses.size():
		return null
	var existing: Variant = poses[frame]
	if existing is ArrayMesh:
		return existing as ArrayMesh
	var bytes: PackedByteArray = node.get("bytes", PackedByteArray())
	var posed := ArrayMesh.new()
	var surfaces: Array = node.get("surfaces", [])
	for surface_item in surfaces:
		if not (surface_item is Dictionary):
			continue
		var surface: Dictionary = surface_item
		var verts := int(surface.get("verts", 0))
		var base := int(surface.get("base", 0))
		var positions := _read_positions(bytes, base, frame, verts)
		if positions.is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_NORMAL] = _smooth_normals(positions)
		var surface_uvs: PackedVector2Array = surface.get("uv", PackedVector2Array())
		if surface_uvs.size() == positions.size():
			arrays[Mesh.ARRAY_TEX_UV] = surface_uvs
		posed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if posed.get_surface_count() == 0:
		return null
	poses[frame] = posed
	return posed


static func _read_positions(bytes: PackedByteArray, base: int, frame: int, verts: int) -> PackedVector3Array:
	var positions := PackedVector3Array()
	if verts < 1:
		return positions
	var at := base + frame * verts * 12
	if at < 0 or at + verts * 12 > bytes.size():
		return positions
	positions.resize(verts)
	for index in verts:
		var x := bytes.decode_float(at)
		at += 4
		var y := bytes.decode_float(at)
		at += 4
		var z := bytes.decode_float(at)
		at += 4
		positions[index] = Vector3(x, y, z)
	return positions


static func _joint_at(record: Dictionary, frame: int) -> Transform3D:
	var frames: Array = record.get("frames", [])
	if frames.is_empty():
		return Transform3D.IDENTITY
	var index := posmod(frame, frames.size())
	var have: Variant = frames[index]
	if have is Transform3D:
		return have
	var bytes: PackedByteArray = record.get("bytes", PackedByteArray())
	var at := int(record.get("base", 0)) + index * 64
	if at < 0 or at + 64 > bytes.size():
		return Transform3D.IDENTITY
	var cells := PackedFloat32Array()
	cells.resize(16)
	for cell in 16:
		cells[cell] = bytes.decode_float(at)
		at += 4
	var posed := _transform_from_panda(cells)
	frames[index] = posed
	return posed


func _bind_clip(parsed: Dictionary, root: Node) -> Dictionary:
	var clips: Array = []
	var joints: Array = []
	# The robot egg names every bone card "node". Each clip entry is the next
	# mesh of that name, in the same order the baker walked the model.
	var taken: Array = []
	var nodes: Array = parsed.get("nodes", [])
	for item in nodes:
		var node: Dictionary = item
		var instance := _find_mesh(root, str(node["name"]), taken)
		if instance == null or instance.mesh == null:
			continue
		taken.append(instance)
		var poses: Array = node.get("poses", [])
		if poses.is_empty():
			continue
		var first := _ensure_pose(node, 0)
		if first == null:
			continue
		var overrides: Array = []
		for surface_index in first.get_surface_count():
			var source: Material = null
			if surface_index < instance.mesh.get_surface_count():
				source = instance.get_surface_override_material(surface_index)
				if source == null:
					source = instance.mesh.surface_get_material(surface_index)
			overrides.append(source)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.mesh = first
		for surface_index in overrides.size():
			var material := overrides[surface_index] as Material
			if material != null and surface_index < first.get_surface_count():
				instance.set_surface_override_material(surface_index, material)
		clips.append({
			"instance": instance,
			"poses": poses,
			"source": node,
			"overrides": overrides,
		})
	var shared_joints: Array = parsed.get("joints", [])
	for item in shared_joints:
		var node: Dictionary = item
		var joint := _find(root, str(node["name"])) as Node3D
		if joint == null:
			continue
		var joint_frames: Array = node.get("frames", [])
		joints.append({
			"node": joint,
			"rest": joint.transform,
			"bind": node["bind"],
			"frames": joint_frames,
			"base": int(node.get("base", 0)),
			"bytes": node.get("bytes", PackedByteArray()),
		})
	return {"clips": clips, "joints": joints, "frames": int(parsed.get("frames", 0)), "shown": -1}


static func _blend_basis(from: Basis, to: Basis, fraction: float) -> Basis:
	var from_scale := from.get_scale()
	var to_scale := to.get_scale()
	if from_scale.x < 0.05 or from_scale.y < 0.05 or from_scale.z < 0.05:
		return _lerp_basis(from, to, fraction)
	if to_scale.x < 0.05 or to_scale.y < 0.05 or to_scale.z < 0.05:
		return _lerp_basis(from, to, fraction)
	var the_rotation := from.orthonormalized().slerp(to.orthonormalized(), fraction)
	return the_rotation.scaled(from_scale.lerp(to_scale, fraction))


static func _lerp_basis(from: Basis, to: Basis, fraction: float) -> Basis:
	return Basis(from.x.lerp(to.x, fraction), from.y.lerp(to.y, fraction), from.z.lerp(to.z, fraction))


static func _transform_from_panda(cells: PackedFloat32Array) -> Transform3D:
	var x := Vector3(cells[0], cells[1], cells[2])
	var y := Vector3(cells[4], cells[5], cells[6])
	var z := Vector3(cells[8], cells[9], cells[10])
	var origin := Vector3(cells[12], cells[13], cells[14])
	var sx := x.length()
	var sy := y.length()
	var sz := z.length()
	# A scale joint flattens a bone by shrinking one axis. Orthonormalizing
	# that away leaves the card at its bind size, disconnected from the pose.
	if sx < 0.05 or sy < 0.05 or sz < 0.05:
		return Transform3D(Basis(x, y, z), origin)
	var the_basis := Basis(x / sx, y / sy, z / sz)
	the_basis = the_basis.orthonormalized().scaled(Vector3(sx, sy, sz))
	return Transform3D(the_basis, origin)


func _find(node: Node, wanted: String) -> Node:
	if node.name == wanted:
		return node
	for child in node.get_children():
		var found := _find(child, wanted)
		if found != null:
			return found
	return null


func _find_mesh(node: Node, wanted: String, taken: Array) -> MeshInstance3D:
	if node is MeshInstance3D and not taken.has(node) and _same_mesh(node.name, wanted):
		return node
	for child in node.get_children():
		var found := _find_mesh(child, wanted, taken)
		if found != null:
			return found
	return null


## Godot renames a second "node" to "node2" on import. The clip still says "node".
func _same_mesh(actual: String, wanted: String) -> bool:
	if actual == wanted:
		return true
	if not actual.begins_with(wanted):
		return false
	var rest := actual.substr(wanted.length())
	return rest.is_valid_int()


## A boss room keeps its Cogs' names under another name, because the cutscenes
## look up "Nametags" to find the Toons' own board.
func _name_board() -> Node:
	var host := get_parent()
	if host == null:
		return null
	var board := host.get_node_or_null("Nametags")
	return board if board != null else host.get_node_or_null("CogNames")
