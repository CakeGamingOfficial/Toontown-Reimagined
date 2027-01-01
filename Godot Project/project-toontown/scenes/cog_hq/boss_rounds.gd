extends Node

## The four boss signature rounds, played in the boss room.
## Damage follows DistributedSellbotBossAI, DistributedCashbotBossSafeAI,
## DistributedLawbotBossAI, and DistributedBossbotBossAI. The toon walks
## the room. Ctrl throws, grabs, or fires. Jump is Ctrl in the keybinds,
## so a round that has locked the toon uses that key for the round.

const _GOON_LOOK := preload("res://scenes/cog_hq/goon_look.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _TOON_BOX := preload("res://scenes/chat/toon_box.gd")
const _UI_SIZE := preload("res://scenes/shticker/ui_settings.gd")
const _BOSS_BAR := preload("res://scenes/cog_hq/boss_bar.gd")
## The rounds that show his health, and the name over the bar.
const _BAR_ROUNDS := {"vp": "V.P.", "cfo": "C.F.O.", "evidence": "Chief Justice", "seltzer": "C.E.O."}
## Just below the bar and its gears, as a share of the screen's height.
const _UNDER_BAR := 0.118
const _LEAVE_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _LEAVE_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _LEAVE_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
# collision_table on BanquetTableChairs, in the model's panda axes.
## The Cog clips move the hands as meshes and carry no hand joint. These are the
## right hand's middle, read out of the clips. The tray hand first.
const _TRAY_HAND := {"a": Vector3(2.5, -0.2, 7.1), "b": Vector3(1.7, -0.1, 6.85), "c": Vector3(1.75, -0.2, 5.3)}
## Every fifth frame of sit_eat_in, then every third of sit_eat_out.
const _EAT_IN := {
	"a": [Vector3(0.27, 0.42, 3.49), Vector3(0.09, 0.32, 3.6), Vector3(-0.01, 0.31, 3.6), Vector3(-0.01, 0.31, 3.6), Vector3(-0.04, 0.24, 4.06), Vector3(0.04, -0.66, 5.5), Vector3(0.11, -1.49, 5.89)],
	"c": [Vector3(0.88, -0.42, 3.29), Vector3(0.28, 0.22, 3.61), Vector3(0.19, 0.2, 3.57), Vector3(0.19, 0.21, 3.59), Vector3(0.18, 0.13, 4.15), Vector3(0.16, -0.9, 5.62), Vector3(0.18, -1.92, 6.05)],
}
const _EAT_OUT := {
	"a": [Vector3(0.13, -1.44, 5.89), Vector3(0.08, -0.91, 5.69), Vector3(-0.05, -0.18, 5.01), Vector3(-0.08, 0.22, 4.04), Vector3(0.1, 0.36, 3.51)],
	"c": [Vector3(0.12, -1.76, 6.13), Vector3(0.02, -0.92, 5.97), Vector3(0.03, -0.1, 5.13), Vector3(0.12, 0.21, 4.09), Vector3(0.28, 0.11, 3.58)],
}
## How far behind and left of the bottle the toon stands to put a hand on it.
const _BOTTLE_BACK := 0.95
const _BOTTLE_SIDE := 0.6
const _TABLE_MIN := Vector3(-6.1, -5.85, -0.41)
const _TABLE_MAX := Vector3(6.1, 5.85, 4.45)
const _CLOSE_RADIUS := 10.0
## How long the jury box takes to slide back, which is how long the cannons have.
const _JURY_TIME := 70.0
## LawbotBossLawyerCycleTime. The court attacks 5 seconds in, then every 6.
const _CJ_FIRST := 5.0
const _CJ_CYCLE := 6.0
## The Lawbots who come for the jury seats: code, name, body and height.
const _JUROR_COGS: Array[Array] = [
	["bf", "Bottom Feeder", "c", 4.81],
	["b", "Bloodsucker", "b", 6.17],
	["dt", "Double Talker", "a", 5.63],
	["ac", "Ambulance Chaser", "b", 6.39],
	["bs", "Back Stabber", "a", 6.71],
	["sd", "Spin Doctor", "b", 7.9],
	["le", "Legal Eagle", "a", 8.27],
	["bw", "Big Wig", "a", 8.69],
]
## The top of the chair's cushion and the front of its backrest, in the chair's own space.
const _CHAIR_CUSHION := 2.4
const _CHAIR_REST := 1.05
const _JUROR_HEADS: PackedStringArray = ["dss", "css", "hss", "rss", "fss", "bss", "sss", "pss"]
## CashbotBossCranePosHprs, CashbotToonsBattleThreeStartPosHpr.
const _CFO_SPOT := Vector3(120.0, -315.0, 0.0)
const _VAULT_STARTS: Array[Vector3] = [
	Vector3(105.0, -285.0, 0.0), Vector3(136.0, -342.0, 0.0), Vector3(105.0, -342.0, 0.0), Vector3(135.0, -292.0, 0.0),
	Vector3(93.0, -303.0, 0.0), Vector3(144.0, -327.0, 0.0), Vector3(93.0, -327.0, 0.0), Vector3(144.0, -303.0, 0.0),
]

var _boss: Node
var _mode := ""
var _root: Node3D
var _origin := Vector3.ZERO
var _forward := Vector3(0, 0, -1)
var _right := Vector3(1, 0, 0)
var _clock := 0.0
var _cool := 0.0
var _pies: Array[Dictionary] = []
var _pie_age := -1.0
var _pie_toss := -1.0
var _pie_power := 0.0
var _pie_whoosh := false
var _pie_node: Node3D
var _touch_peer := 0
var _gear_caught := false
var _cage_touch := false
var _was_dizzy := false
var _boss_bar: CanvasLayer
var _swat_left := 0.0
var _fling := -1.0
var _fling_area := false
var _fling_from := Vector3.ZERO
var _fling_to := Vector3.ZERO
var _splats: Array[Dictionary] = []
var _seen_throws: Dictionary = {}
var _gear_rng := RandomNumberGenerator.new()
var _shots: Array[Dictionary] = []
var _safes: Array[Dictionary] = []
var _goons: Array[Dictionary] = []
var _treasures: Array[Dictionary] = []
var _crane := -1
var _crane_h := 0.0
var _crane_y := 16.0
var _magnet := Vector3.ZERO
var _held := -1
var _crane_send := 0.0
var _crane_seq := 0
var _sent_seq := 0
var _others: Dictionary = {}
var _drops_seen: Dictionary = {}
var _drop_token := 0
var _drop_left := 0.0
var _drop_row: Dictionary = {}
var _cannon := false
var _lawyers: Array[Dictionary] = []
var _gavels: Array[Dictionary] = []
var _food: Array[Dictionary] = []
var _diners: Array[Dictionary] = []
var _balls: Array[Dictionary] = []
var _station_index := -1
var _station_table := -1
var _station_arm := false
var _ceo_moving := false
var _ceo_heading := 0.0
## The tables that are down, as the district last had them.
var _ceo_flats: Dictionary = {}
var _squashed := false
var _seat_rest := 0.0
var _seat_send := 0.0
var _seat_sent := ""
var _seat_asked := 0.0
var _hop := -1.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _touch_rest := 0.0
var _station_view := 0.0
var _ceo_shot_n := 0
var _ceo_shot: Dictionary = {}
var _friend_shots: Dictionary = {}
var _ceo_hurt := 0.0
var _move_player: AudioStreamPlayer
var _over_one := false
var _over_two := false
var _ceo_shots: Array[Dictionary] = []
var _ceo_clip := ""
var _ceo_time := 0.0
var _hardball_left := -1.0
var _hardball_play := -1.0
var _hardball: AudioStreamPlayer
var _ceo_loop := false
var _ceo_next := ""
var _ceo_raised := false
var _ceo_banks: Dictionary = {}
var _ceo_rates: Dictionary = {}
var _ceo_frames: Dictionary = {}
var _gil: ToonActor
var _gil_job := ""
var _gil_age := 0.0
var _door_from := 0.0
var _door_to := 0.0
var _door_age := 0.0
var _door_span := 0.0
var _face_from := 0.0
var _face_to := 0.0
var _face_now := 0.0
var _face_age := 0.0
var _face_span := 0.0
var _face_return := -1.0
var _ceo_left_u := 0.0
var _ceo_right_u := 0.0
var _ceo_left_mat: StandardMaterial3D
var _ceo_right_mat: StandardMaterial3D
var _spin_from := 0.0
var _spin_add := 0.0
var _spin_age := 0.0
var _spin_span := 0.0
var _fore_phase := 0
var _fore_left := 0.0
var _fore_heading := 0.0
var _fore_safe := 0.0
var _putter: Node3D
var _swing_age := -1.0
var _swing_power := 0.0
var _swing_sent := false
var _tee_grow := -1.0
var _water: Array[Dictionary] = []
var _board_from := Vector3.ZERO
var _board_age := 0.0
var _board_span := 0.0
var _carry := false
var _golf := false
var _spray := 0.0
var _station := ""
var _tee_h := 0.0
var _belts: Array[Vector3] = []
var _attack_left := 0.0
var _attack_at := Vector3.ZERO
var _attack_kind := ""
var _boss_pos := Vector3.ZERO
var _vp_forward := Vector3(0, 0, -1)
var _door_front := false
var _door_rear := false
var _posed_front := false
var _posed_rear := false
var _hand_pies: Dictionary = {}
var _splat_movie: GagMovie
var _vp_stars: Node3D
var _attack_live := false
var _attack_damage := 0
var _attack_radius := 0.0
var _attack_side := 0
var _pressed := false
var _cage := Vector3.ZERO
var _door_closed := {}
var _gears: Array[Dictionary] = []
var _jury: Node3D
var _jury_start := Vector3.ZERO
var _jury_baked := Vector3.ZERO
var _reflect: Node3D
var _reflect_start := Vector3.ZERO
var _reflect_baked := Vector3.ZERO
var _barrel_p := 10.0
var _flying := false
var _cannon_pad: Node3D
var _chairs: Array[Dictionary] = []
var _suit_timing: Dictionary = {}
var _suit_timing_ready := false
var _cj: Node3D
var _witness: ToonActor
var _intro_at := 0
var _intro_wait := 0.0
var _defeat_left := 0.0
var _defeat_said := false
var _ctrl_down := false
var _delete_down := false
var _podium: Node3D
var _podium_base := 0.0
var _podium_low := false
var _refl_podium: Node3D
var _refl_base := 0.0
var _jury_loop: AudioStreamPlayer
var _cannon_pads: Array[Node3D] = []
var _act_t := 0.0
var _ceo_beat := 0
var _pages: PackedStringArray = PackedStringArray()
var _page := 0
var _page_next := ""
var _line_at := -1
var _scale_model: Node3D
var _court_door: Node3D
var _court_door_z := 0.0
var _cj_from := Vector3.ZERO
var _cj_to := Vector3.ZERO
var _roll_span := 5.0
var _tread_u := 0.0
var _head_talk := 0.0
var _head_back := false
var _hint := ""
var _hint_left := 30.0
var _threw := false
var _restocked := false
var _judge_wave := 0
var _area_at := -100.0
var _area_seq := 0
var _cj_jump := -1.0
var _cj_landed := false
var _cj_boom := false
var _seen_area := 0
var _cj_send := 0.0
## The last few seats and stuns this toon made. Each has a number, so the one
## who runs the courtroom counts it once.
var _cj_acts: Array = []
var _cj_act_n := 0
var _cj_acts_seen: Dictionary = {}
var _cj_field_n := 0
var _cj_field_seen := -1
## A seat or a stun made here stands this long before the shared one replaces it.
var _chair_hold: Dictionary = {}
var _stun_hold: Dictionary = {}
var _air: Array[Dictionary] = []
var _air_friends: Dictionary = {}
var _juror_pool: Dictionary = {}
## The clothes of Toons who come on later in the round. A file that is still being read is null.
var _npc_files: Dictionary[String, Resource] = {}
var _cannon_rest := 0.0
# Where the last Toon came down, and how long the view stays on it.
var _land_left := 0.0
var _land_at := Vector3.ZERO
var _land_chair := -1
var _shot_way := Vector3.ZERO
var _shot_eye := Vector3.ZERO
var _note_label: Label
var _note_card: PanelContainer
var _count_card: PanelContainer
var _count_big := 0.0
var _note_shown := ""
var _note_big := 0.0
var _bonus_said := false
var _cannon_move: AudioStreamPlayer
var _toss_t := 0.0
var _tint_root: Node3D
var _tint_left := 0.0
var _tint_mat: StandardMaterial3D
var _goon_left := 0.0
## Where each crane was left: h and y of the arm, and where its magnet hangs.
var _rig: Array[Dictionary] = []
var _crane_rest: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _magnet_live := false
var _crane_limit := false
var _helmet_was := -1
var _cfo_waist := Vector3.ZERO
## doZapToon and stunToon. Nothing can hit a toon who is still flashing.
var _stun_safe := 0.0
var _acts: Array[Dictionary] = []
var _gears_done := 0.0
var _torso_goal := 0.0
var _torso_turn := 0.0
var _torso_base := Transform3D.IDENTITY
var _torso_wrote := Transform3D.IDENTITY
var _cfo_swat := ""
var _cfo_swat_at := 0.0
var _goon_stage := 0
## What this toon did to a goon or a treasure, for whoever is running the field.
var _notes: Array[Dictionary] = []
var _note_id := 0
var _notes_seen: Dictionary = {}
var _gone_gems: Dictionary = {}
var _drop_aim := Vector3(0, 0, -1)
var _intro_done := false
var _flee_t := 0.0
var _flee_line := 0
var _mata: Node3D
var _door1: Node3D
var _door2: Node3D
var _door3: Node3D
var _door_base: Dictionary = {}
var _intro_said: Dictionary = {}
var _lesson_said: Dictionary = {}
var _lesson_done := false
var _movie_cam: Camera3D
var _cam_was: Camera3D
var _suited := false
var _eyes_fixed := false
var _mata_suit: Node3D
var _elev: Node3D
var _elev_left: Node3D
var _elev_right: Node3D
var _elev_left_x := 0.0
var _elev_right_x := 0.0
var _intro_cones: Array[Node3D] = []
var _cfo_belt_l: StandardMaterial3D
var _cfo_belt_r: StandardMaterial3D
var _cfo_belt_lu := 0.0
var _cfo_belt_ru := 0.0
var _hit_left := 0.0
var _throw_left := 0.0
var _poser: Node
var _anim_banks: Dictionary = {}
var _anim_rates: Dictionary = {}
var _anim_clip := ""
var _anim_time := 0.0
var _anim_loop := true
var _stars: Node3D
var _flash_left := 0.0
var _flash_paint: StandardMaterial3D
var _music: AudioStreamPlayer
var _belt_loop: AudioStreamPlayer
var _power_root: Control
var _power_fill: ColorRect
var _pie_meter: Control
var _pie_well: ColorRect
var _pie_top: ColorRect
var _pie_left: ColorRect
var _pie_bottom: ColorRect
var _pie_right: ColorRect
var _pie_fill: ColorRect
var _leave_button: TextureButton
var _leave_label: Label
var _suit_at := -1.0
var _strip_at := -1.0
var _eyes_back := -1.0
var _threat_dusted := false
var _slip_left := 0.0
var _slip_span := 1.2
var _slip_hold := false
var _epilogue_on := false
var _ceo_field_send := 0.0
var _ceo_win := 0
var _walk_from := Vector3.ZERO
var _walk_floor := 0.0
var _walk_ready := false
var _belt_u := 0.0
var _chest: Node3D
var _chest_mat: StandardMaterial3D
var _chest_glow: StandardMaterial3D
var _chest_scale := Vector3.ONE
var _chest_condition := -1
var _chest_blink := 0.0
var _chest_red := true
var _puffs: Array[Dictionary] = []
var _music_key := ""
var _goon_look := _GOON_LOOK.new()
var _goon_clip := ""
var _goon_time := 0.0
var _cfo_doors: Dictionary = {}
var _wiggle := 0.0
var _wiggle_t := 0.0
var _head_flipped := false
var _victory_done := false
var _dance_turn := 0.0
var _mount_left := 0.0
var _mount_from := Vector3.ZERO
var _lever := ""
var _cfo_raised := true
var _down_hit := false
var _birds: AudioStreamPlayer
var _magnet_on: AudioStreamPlayer
var _magnet_loop: AudioStreamPlayer
var _magnet_hum := -1.0
var _crane_move: AudioStreamPlayer
var _crane_move_path := ""
var _carry_from := Vector3.ZERO
var _carry_left := 0.0
var _clank_left := 0.0
var _clank_path := ""
var _saved_fov := -1.0
var _bolts: Array[Node3D] = []
var _gear_bits: Array[Dictionary] = []
var _stun_clip: Dictionary = {}
var _link_p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _link_v: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _link_top := Vector3.ZERO
var _vault_air: Environment
var _cable_ready := false
var _fit_crane := -1
var _fit_from := 1.0
var _fit_to := 1.0
var _fit_left := 0.0
var _fit_span := 0.5
var _fit_locked := false
var _fit_column_from := Vector3.ZERO
var _fit_column_to := Vector3.ZERO
var _fit_bottom_from := Vector3.ZERO
var _fit_bottom_to := Vector3.ZERO
var _driving := false
var _field_ready := false
var _field_send := 0.0
var _magnet_shadow: MeshInstance3D
var _crane_shadow: MeshInstance3D
var _cable_shadow: MeshInstance3D


func _exit_tree() -> void:
	# Whatever was read for somebody who never came on is let go.
	for path: String in _npc_files:
		if _npc_files[path] == null:
			_AHEAD.take(path)
	_npc_files.clear()


## Somebody comes on in the middle of the round, so their clothes are read before that.
func _ask_npc(key: String) -> void:
	for path: String in _LOOKS.files(key):
		if _npc_files.has(path):
			continue
		if ResourceLoader.has_cached(path):
			_npc_files[path] = load(path)
			continue
		_AHEAD.ask(path)
		_npc_files[path] = null


func _dress_npc(actor: ToonActor, style: ToonStyle, key: String) -> void:
	# These stay in memory until the actor has them on.
	var held: Array[Resource] = []
	for path: String in _LOOKS.files(key):
		held.append(_AHEAD.take(path))
		_npc_files.erase(path)
	_LOOKS.show(actor, style, key)


func shutdown() -> void:
	_court_note("")
	_evidence_count("")
	if _boss != null and is_instance_valid(_boss) and _boss.has_method("paint_court_clock"):
		_boss.call("paint_court_clock", -1.0)
	_cannon = false
	_cannon_adjust(false)
	_air.clear()
	_air_friends.clear()
	_juror_pool.clear()
	_clear_waiter()
	_restore_jury()
	if _mode == "cfo":
		_vault_only(false)
	_mode = ""
	_drop_pie()
	_clear_splats()
	_clear_hand_pies()
	_clear_vp_stars()
	process_priority = 0
	_seen_throws.clear()
	_gears.clear()
	_clear_gear_bits()
	_clear_lever()
	_stop_birds()
	_stop_crane_audio()
	_belt_sound(false)
	_station_sound(false)
	_squash_toon(false)
	if _power_root != null:
		_power_root.visible = false
	_show_leave()
	_restore_fov()
	_drop_mata_suit()
	_release_camera()
	_reset_doors()
	_clear_train()
	_anim_banks.clear()
	_goon_look = _GOON_LOOK.new()
	_goon_clip = ""
	_anim_clip = ""
	_anim_time = 0.0
	_stars = null
	_hit_left = 0.0
	_throw_left = 0.0
	_flash_left = 0.0
	_lesson_said.clear()
	_eyes_fixed = false
	if _mata != null:
		_mata.queue_free()
		_mata = null
	_free_toon()
	_cable_ready = false
	_fit_crane = -1
	_fit_left = 0.0
	_magnet_shadow = null
	_crane_shadow = null
	_cable_shadow = null
	if _root != null:
		_root.queue_free()
		_root = null


func start_vp(boss: Node) -> void:
	_begin(boss)
	_mode = "vp"
	# The introduction owns the VP. Battle three starts him on SellbotBossBattleTwoPosHpr.
	var boss_node := _existing_vp()
	if boss_node == null:
		boss_node = _spawn_vp(Vector3(0.0, 60.0, 18.0))
	else:
		boss_node.position = Vector3(0.0, 60.0, 18.0)
	_boss_pos = boss_node.global_position
	var cage := _find("cage")
	if cage != null:
		_cage = cage.global_position
	else:
		var pies := _panda_box(0.0, 77.9, 18.0, Color(0.95, 0.55, 0.2), Vector3(2.0, 2.0, 2.0), "Pies")
		_cage = pies.global_position
	_cage_touch = false
	_was_dizzy = false
	_swat_left = 0.0
	# SellbotBossBattleThreeHpr is 180, and the mesh is built at that heading.
	# His front, local +Y, looks at the cage. The ramp is behind him.
	boss_node.rotation = Vector3.ZERO
	_vp_forward = boss_node.global_transform.basis.y
	_vp_forward.y = 0.0
	if _vp_forward.length_squared() < 0.01:
		_vp_forward = Vector3(0, 0, -1)
	else:
		_vp_forward = _vp_forward.normalized()
	_tell("Jump up and touch the cage to get pies. Press Delete to throw a pie. A pie through the door he opens on a side attack stuns him. While he is stunned, a pie on his body does 1. His gears hit on the way, and the jump hits anyone still on the ground. At 100, one more pie on his body ends it.")


func start_cfo_intro(boss: Node) -> void:
	_begin(boss)
	_mode = "cfo_intro"
	_intro_done = false
	_intro_said.clear()
	_clock = 0.0
	# CashbotBossOffstagePosHpr. He rolls in once the vault door opens.
	var cfo_model := _model_or_box("res://assets/cogs/bosses/cashbot_boss.glb", Vector3(120.0, -195.0, 0.0), "CFO", Color(0.15, 0.45, 0.2), Vector3(3.0, 6.0, 2.4))
	_solid_treads(cfo_model)
	_summon_mata()
	var starts := [Vector3(111.0, -287.0, 0.0), Vector3(119.0, -315.0, 0.0), Vector3(102.0, -320.0, 0.0)]
	for index in starts.size():
		var intro := _goon_model(starts[index], "IntroGoon%d" % index)
		_add_goon_shadow(intro)
	_lock_toon()
	_grab_camera()


func start_cfo_lesson(boss: Node) -> void:
	_begin(boss)
	_mode = "cfo_lesson"
	_lesson_done = false
	_clock = 0.0
	_goon_left = 0.0
	_lay_cranes()
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo != null:
		# CashbotBossBattleOnePosHpr. He rolls into the crane vault during the lesson.
		cfo.position = Vector3(120.0, -230.0, 0.0)
	_summon_mata()
	if _mata != null:
		_mata.global_position = _panda_world(Vector3(93.935, -341.065, 0.0))
	_goon_model(Vector3(104.0, -316.0, 0.0), "LessonGoon")
	if cfo != null:
		_face_cfo(cfo, 90.0)
	_lock_toon()
	_grab_camera()
	_sfx("res://assets/cog_hq/audio/CHQ_GOON_hunker_down.ogg")


func enable_cranes() -> void:
	_mode = "cfo"
	_lesson_done = true
	_release_camera()
	_free_toon()
	_reset_doors()
	if _mata != null:
		_mata.visible = false
	var goon := _root.get_node_or_null("LessonGoon") as Node3D if _root != null else null
	if goon != null:
		goon.visible = false
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	if cfo != null:
		cfo.position = _CFO_SPOT
		# enterBattleThree puts him back on 180 with his own front along -Y.
		_face_cfo(cfo, 0.0)
		_boss_pos = cfo.global_position
	_plant_toon()
	_vault_only(true)
	_crane_help()
	_widen_crane()


func finish_cfo_lesson() -> void:
	_lesson_done = true
	_reset_doors()
	_release_camera()
	_free_toon()


func start_cranes(boss: Node) -> void:
	_begin(boss)
	_mode = "cfo"
	_goon_left = 0.0
	_lay_cranes()
	_release_camera()
	_free_toon()
	_plant_toon()
	_vault_only(true)
	_crane_help()
	_widen_crane()


## moveLocalToonToBattleThreePos. Each toon has their own spot around the vault,
## and starts out looking at him.
func _plant_toon() -> void:
	var body := _body()
	if body == null:
		return
	var place := 0
	for peer in _cfo_room_peers():
		if peer < ToonNet.peer_id():
			place += 1
	var spot := _panda_world(_VAULT_STARTS[place % _VAULT_STARTS.size()])
	body.velocity = Vector3.ZERO
	body.global_position = spot
	var face := _panda_world(_CFO_SPOT) - spot
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("visit_friend"):
		toon.call("visit_friend", spot, rad_to_deg(atan2(-face.x, -face.z)))


func _lay_cranes() -> void:
	_cfo_raised = true
	_down_hit = false
	_field_ready = false
	_driving = false
	# Skipping here from the opening scene leaves its spotlights on the floor.
	for cone in _intro_cones:
		if cone != null and is_instance_valid(cone):
			cone.queue_free()
	_intro_cones.clear()
	_rig.clear()
	for index in 4:
		# initialArmPosition.
		_rig.append({"h": 0.0, "y": 20.0})
		_crane_rest[index] = 0.0
	_magnet_live = false
	_helmet_was = -1
	_goon_stage = 0
	_goon_left = 0.0
	_stun_safe = 0.0
	_fling = -1.0
	_acts.clear()
	_gears.clear()
	_torso_goal = 0.0
	_torso_turn = 0.0
	_torso_base = Transform3D.IDENTITY
	_torso_wrote = Transform3D.IDENTITY
	_cfo_swat = ""
	_notes.clear()
	_gone_gems.clear()
	# CashbotBossBattleThreePosHpr. The vault room is already the scene.
	var boss_node := _model_or_box("res://assets/cogs/bosses/cashbot_boss.glb", Vector3(120.0, -315.0, 0.0), "CFO", Color(0.15, 0.45, 0.2), Vector3(3.0, 6.0, 2.4))
	_solid_treads(boss_node)
	_boss_pos = boss_node.global_position
	_cfo_waist = _cfo_waist_now()
	var cranes := [Vector3(97.4, -337.6, 0.0), Vector3(97.4, -292.4, 0.0), Vector3(142.6, -292.4, 0.0), Vector3(142.6, -337.6, 0.0)]
	for index in cranes.size():
		var pad: Vector3 = cranes[index]
		var controls := _model_or_box("res://assets/cog_hq/cfo_crane_controls.glb", pad, "Crane%d" % index, Color(0.2, 0.35, 0.7), Vector3(2.0, 0.5, 2.0))
		_shift_controls(controls)
		_model_or_box("res://assets/cog_hq/cfo_crane_arm.glb", pad, "Arm%d" % index, Color(0.2, 0.35, 0.7), Vector3(1.0, 0.4, 4.0))
		_model_or_box("res://assets/cog_hq/cfo_crane_stick.glb", pad, "Stick%d" % index, Color(0.4, 0.3, 0.15), Vector3(0.3, 1.2, 0.3))
		_seat_stick(index)
		_model_or_box("res://assets/cog_hq/cfo_magnet.glb", pad, "Magnet%d" % index, Color(0.7, 0.2, 0.2), Vector3(1.2, 1.2, 1.2))
	# Safe 0 waits above him until he puts it on. The other eight sit on the floor.
	var safes := [Vector3(120.0, -315.0, 30.0), Vector3(77.2, -329.3, 0.0), Vector3(77.1, -302.7, 0.0), Vector3(165.7, -326.4, 0.0), Vector3(165.5, -302.4, 0.0), Vector3(107.8, -359.1, 0.0), Vector3(133.9, -359.1, 0.0), Vector3(107.0, -274.7, 0.0), Vector3(134.2, -274.7, 0.0)]
	for index in safes.size():
		var node := _model_or_box("res://assets/cog_hq/cfo_safe.glb", safes[index], "Safe%d" % index, Color(0.85, 0.75, 0.2), Vector3(1.6, 1.4, 1.6))
		node.visible = index != 0
		node.set_meta("upright", node.global_basis)
		_safes.append({"at": node.global_position, "fall": 0.0, "node": node, "stash": index == 0})


func _crane_help() -> void:
	_tell(_KEYS.words("Step up to a crane's podium. Turn and slide it with your movement keys. Hold Ctrl to pick something up, and let go while it swings toward him to throw it. A click does the same: once for the magnet, again to let go. Throw a safe to knock his helmet off, then a stunned goon to make him dizzy. Safes hurt most while he is dizzy. E steps off."))


func start_cannons(boss: Node) -> void:
	_begin(boss)
	_mode = "cannon"
	_crane_h = 0.0
	_barrel_p = 10.0
	_flying = false
	_retract_jury()
	for look: int in _JUROR_HEADS.size():
		_ask_npc("juror.%d" % look)
	_place_chairs()
	_place_battle_cannons()
	_place_cj(Vector3(-2.798, -60.0, 0.0), 0.0)
	if _witness != null:
		_witness.visible = false
	_mode = "cj_pass"
	_act_t = 0.0
	_line_at = -1
	_head_talk = 5.0
	_lock_toon()
	play_music("between")
	_cj_say("Bah, so you passed the bar exam.", 6.0)


func start_evidence(boss: Node) -> void:
	_begin(boss)
	_mode = "evidence"
	# LawbotBossInjusticePosHpr and LawbotBossInjusticeScale. Pans sit on the beam.
	_scale_model = _model_or_box("res://assets/cog_hq/lawbot_scale.glb", Vector3(-3.0, 12.0, 0.0), "Scale", Color(0.75, 0.7, 0.35), Vector3(2.2, 0.4, 5.0))
	var scale := _scale_model
	scale.basis = _panda_hpr(90.0, 0.0, 0.0)
	scale.scale = Vector3(1.75, 1.75, 1.5)
	var defense := Node3D.new()
	defense.name = "Defense"
	var pan := scale.find_child("defensePan", true, false) as Node3D
	if pan != null:
		pan.add_child(defense)
	else:
		scale.add_child(defense)
		defense.position = Vector3(0.0, -4.692, 12.693)
	var geom := _court()
	_boss_pos = geom.to_global(Vector3(-3.0, 12.0, 0.0)) if geom != null else Vector3(-3.0, 12.0, 0.0)
	_place_lawyers(int(boss.call("lawyer_count")))
	_place_gavels(int(boss.call("gavel_count")))
	var prosecute := Node3D.new()
	prosecute.name = "Prosecution"
	var other := scale.find_child("prosecutionPan", true, false) as Node3D
	if other != null:
		other.add_child(prosecute)
	else:
		scale.add_child(prosecute)
		prosecute.position = Vector3(0.0, 4.791, 12.716)
	_show_battle_props(false)
	_show_witness(true)
	# The line is said on the toon's own camera. The side shot after it is silent.
	_mode = "cj_trial"
	_act_t = 0.0
	_line_at = -1
	_release_camera()
	_free_toon()
	play_music("between")
	_cj_say("Court is now in session", 4.0)


func start_ceo_intro(boss: Node) -> void:
	_begin(boss)
	_lock_toon()
	_place_gil(Vector3(0.0, -64.0, 0.0))
	_ceo_say(PackedStringArray([
		"You toons will need different disguises.",
		"First take off your cog suits...",
		"and then fight these waiters.",
	]), "cogs")
	# enterIntroduction plays promotionMusic, encntr_suit_winning_indoor.
	play_music("promotion")


func skip_ceo_intro() -> void:
	_mode = ""
	_gil_job = ""
	_quiet_movie()
	_release_slip()
	_release_camera()
	if _boss != null:
		_boss.call("finish_ceo_intro")


func start_banquet(boss: Node) -> void:
	_begin(boss)
	_place_banquet(boss)
	_place_gil(Vector3(0.0, -20.0, 0.0))
	_banquet_door(0.0)
	# __arrangeToonsAroundResistanceToon. Radius 9, 25 degrees apart, facing Gil.
	_clear_waiter()
	_lock_toon()
	_arrange_around_gil(9.0, 25.0)
	_ceo_say(PackedStringArray([
		"Good Job! Now put on the waiters' clothes.",
		"What's taking so long? ",
		"Get cracking and serve my banquet!",
		"Hehe, serve the food I place on these conveyor belts.",
		"If you serve a cog three times in a row it will explode.",
	]), "banquet")
	play_music("between")


func start_ceo_threat(boss: Node) -> void:
	_boss = boss
	_belt_sound(false)
	_threat_dusted = false
	_ceo_say(PackedStringArray([
		"What's happening here?!",
		"These waiters are toons!",
		"",
		"Get them!!!",
	]), "threat")
	# enterPrepareBattleThree switches to betweenPhaseMusic.
	play_music("between")


func start_seltzer(boss: Node) -> void:
	_boss = boss
	if _root == null:
		_begin(boss)
	_clock = 0.0
	_golf = false
	_carry = false
	_place_seltzer()
	_banquet_door(90.0)
	_show_gil_briefing()
	_ceo_say(PackedStringArray([
		"Good Job! Now squirt the C.E.O. with the water on the tables...",
		"or use golf balls to slow him down.",
		"Hrrmmpph. When I need a job done right...",
		"I'll do it myself.",
	]), "seltzer")
	_play_music_file("res://assets/cog_hq/audio/BossBot_CEO_v2.ogg", "ceo2")


func _process(delta: float) -> void:
	_tick_boss_bar()
	if _mode == "" or _boss == null:
		return
	_clock += delta
	_cool = maxf(_cool - delta, 0.0)
	if _mode != "cfo":
		_stop_crane_audio()
	if _mode == "cfo_intro":
		_tick_cfo_intro(delta)
		_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		return
	if _mode == "cfo_lesson":
		_tick_cfo_lesson(delta)
		return
	if _mode == "cfo_flee":
		_tick_cfo_flee(delta)
		return
	if _mode == "cfo_epilogue":
		return
	if _mode == "win_dance":
		_tick_win_dance()
		return
	if _mode == "cj_intro":
		_tick_cj_intro(delta)
		return
	if _mode == "ceo_talk":
		_tag_gil()
		_tick_ceo_talk(delta)
		return
	if _mode == "ceo_victory":
		_tick_ceo_victory(delta)
		return
	if _mode == "cj_defeat":
		_tick_cj_defeat(delta)
		return
	if _mode == "cj_pass" or _mode == "cj_roll" or _mode == "cj_rise" or _mode == "cj_pages" or _mode == "cj_appear" or _mode == "cj_trial" or _mode == "cj_session" or _mode == "cj_victory" or _mode == "cj_epilogue":
		_tick_cj_act(delta)
		_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		return
	var body := _body()
	if body == null:
		return
	if _mode == "vp":
		_tick_vp(delta, body)
	elif _mode == "cfo":
		_tick_cfo(delta, body)
	elif _mode == "cannon":
		_tick_cannon(delta, body)
	elif _mode == "evidence":
		_tick_evidence(delta, body)
	elif _mode == "banquet":
		_tick_banquet(delta, body)
	elif _mode == "seltzer":
		_tick_seltzer(delta, body)
	_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


## The last round keeps the boss's health on the screen. The rounds count damage
## up, so what is left is the maximum less that.
func _tick_boss_bar() -> void:
	var here := _boss != null and is_instance_valid(_boss)
	# The V.P. falls while his round is still running.
	var beaten := _mode == "vp" and here and bool(_boss.call("vp_ending"))
	if _BAR_ROUNDS.has(_mode) and here and not beaten:
		var left := _boss_left()
		if _boss_bar == null:
			_boss_bar = _BOSS_BAR.new()
			_boss_bar.name = "BossBar"
			add_child(_boss_bar)
		_boss_bar.call("show_health", String(_BAR_ROUNDS[_mode]), left.x, left.y)
	elif _boss_bar != null:
		if beaten or _mode == "cfo_flee" or _mode == "ceo_victory" or _mode == "cj_victory":
			_boss_bar.call("finish")
		else:
			_boss_bar.call("hide_bar")


## The health the boss has left, and what a full bar is.
func _boss_left() -> Vector2:
	var state: Dictionary = _boss.call("world_state")
	var most := float(state.get("max", 500))
	if _mode == "vp":
		# He shakes damage off as time passes. At 100 he still needs one last pie.
		return Vector2(maxf(most - float(_boss.call("boss_damage")), 1.0), most)
	var left := most - float(state.get("hp", 0))
	if _mode == "evidence":
		# The scale starts part of the way over, so the bar is full there. When
		# his lawyers push the scale back past that, the full bar grows with him.
		return Vector2(left, maxf(most - float(_boss.call("cj_scale_start")), left))
	return Vector2(left, most)


func _tick_vp(delta: float, body: CharacterBody3D) -> void:
	if _boss.has_method("vp_ending") and bool(_boss.call("vp_ending")):
		_drop_pie()
		_show_vp_stars(false)
		_stop_birds()
		_tick_fling(delta)
		_tick_splats(delta)
		return
	var state: Dictionary = _boss.call("tick_vp", delta)
	var vp := _existing_vp()
	if vp != null:
		_boss_pos = vp.global_position
		if _boss.has_method("place_vp"):
			_boss.call("place_vp", float(state.get("hp", 0)) / float(maxi(int(state.get("max", 100)), 1)))
		_boss_pos = vp.global_position
		_vp_forward = vp.global_transform.basis.y
		_vp_forward.y = 0.0
		if _vp_forward.length_squared() > 0.01:
			_vp_forward = _vp_forward.normalized()
	_door_front = bool(state.get("door_front", false))
	_door_rear = bool(state.get("door_rear", false))
	_pose_doors()
	var is_dizzy := bool(state.get("dizzy", false))
	if is_dizzy and not _was_dizzy:
		_drop_gears()
		_attack_live = false
		_swat_left = 0.0
	_was_dizzy = is_dizzy
	_show_vp_stars(is_dizzy)
	_tick_birds(is_dizzy)
	_take_throws(state.get("throws", []))
	_fly_gears(delta, body)
	var touching := _touches_cage(body)
	if touching and not _cage_touch:
		_boss.call("restock_pies")
	_cage_touch = touching
	_hold_pie(delta, body, int(state.get("pies", 0)))
	_show_remote_pies()
	_fly(_pies, delta)
	for shot in _pies:
		if bool(shot["done"]):
			continue
		var at: Vector3 = shot["at"]
		var prev := at
		if shot.has("prev"):
			prev = shot["prev"] as Vector3
		var code := _touch_pie(prev, at)
		if code == 0:
			var wall: Variant = _pie_wall(prev, at, body)
			if wall == null:
				continue
			# PieCodeNotBossCog. The room itself gets the grey splat.
			shot["at"] = wall
			code = 2
		shot["done"] = true
		shot["landed"] = true
		shot["code"] = code
		if not bool(shot.get("own", false)):
			continue
		if code == 4:
			_boss.call("note_opening")
		elif code == 1:
			_boss.call("note_body")
		elif code == 3 and _touch_peer > 0:
			_boss.call("note_friend_pie", _touch_peer)
	var event: Dictionary = state.get("event", {})
	if not event.is_empty():
		_arm_attack(event, body)
	if _attack_left > 0.0:
		_attack_left -= delta
		if _attack_left <= 0.0 and _attack_live:
			_attack_live = false
			# announceAreaAttack zaps anyone who is not airborne. The top of a
			# jump and the way down both have almost no upward speed, so a
			# speed check was hitting a toon who had already left the floor.
			if _attack_kind == "area" and body.is_on_floor():
				_strike(body, "area")
			elif _attack_kind == "front" and _in_bubble(body, Vector3(0.0, 25.0, 0.0), 12.0):
				_strike(body, "front")
			elif _attack_kind.begins_with("swat"):
				_swat_left = 2.0
	if _swat_left > 0.0:
		_swat_left -= delta
		# bubbleL and bubbleR ride the arm for the rest of the swing.
		var arm := -10.0 if _attack_kind == "swat_left" else 10.0
		if _in_bubble(body, Vector3(arm, 5.0, 0.0), 10.0):
			_swat_left = 0.0
			_strike(body, _attack_kind)
	if _boss.has_method("vp_ending") and bool(_boss.call("vp_ending")):
		_drop_pie()
		_show_vp_stars(false)
		_stop_birds()
		_tick_fling(delta)
		_tick_splats(delta)
		return
	_tick_fling(delta)
	_tick_splats(delta)
	var doors := "shut"
	if _door_front and _door_rear:
		doors = "both doors"
	elif _door_front:
		doors = "front door"
	elif _door_rear:
		doors = "rear door"
	var dizzy := "stunned" if bool(state.get("dizzy", false)) else "up"
	var pies := int(state.get("pies", 0))
	var stack := "full" if pies > 100 else str(pies)
	_boss.call("paint_world", "Doors %s. He is %s. Pies %s." % [doors, dizzy, stack])


## A toon who is already down or squashed cannot be hit again. The original
## puts them in its ouch state, which nothing in the round can zap.
func _strike(_body_node: CharacterBody3D, kind: String) -> void:
	if _toon_down():
		return
	_boss.call("note_vp_attack", kind)


func _toon_down() -> bool:
	if _fling >= 0.0:
		return true
	if _mode == "cfo":
		return _stun_safe > 0.0
	if _mode == "seltzer":
		return _clock < _fore_safe
	var host := _boss.get_parent() if _boss != null else null
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	return toon != null and toon.has_method("is_held") and bool(toon.call("is_held"))


## A hit sphere in his own space. The toon's body sphere adds 1.4.


## A hit sphere in his own space. The toon's body sphere adds 1.4.
func _in_bubble(body: CharacterBody3D, local: Vector3, reach: float) -> bool:
	var vp := _existing_vp()
	if vp == null:
		return false
	var center := vp.global_transform * local
	return center.distance_to(body.global_position + Vector3(0.0, 2.15, 0.0)) <= reach + 1.4


## __makeCagedToon. A flat square three units out each way, one below the cage.
## A toon on the floor is too short for it, so it takes a jump.
func _touches_cage(body: CharacterBody3D) -> bool:
	var cage := _find("cage")
	if cage == null:
		return _near(body, _cage, 3.5)
	var feet := body.global_position
	var bottom := cage.global_position.y - 1.0
	if absf(feet.x - cage.global_position.x) > 3.74 or absf(feet.z - cage.global_position.z) > 3.74:
		return false
	return feet.y < bottom and feet.y + 3.55 >= bottom


## Where a pie meets the floor, a wall or the cage between two frames.
func _pie_wall(from: Vector3, to: Vector3, body: CharacterBody3D) -> Variant:
	if from.distance_squared_to(to) < 0.0001:
		return null
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	query.exclude = [body.get_rid()]
	query.hit_back_faces = false
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	return hit["position"] as Vector3


func _hit_toon(at: Vector3) -> int:
	if _boss == null:
		return 0
	var host := _boss.get_parent()
	if host == null:
		return 0
	var local := ToonNet.peer_id()
	for node in _TRIPS.others(host):
		if not node.has_meta("peer"):
			continue
		var peer := int(node.get_meta("peer"))
		if peer <= 0 or peer == local:
			continue
		var actor := node as Node3D
		var chest := actor.global_position + Vector3(0.0, 2.0, 0.0)
		if at.distance_to(chest) <= 2.5:
			return peer
	return 0


func _existing_vp() -> Node3D:
	if _mode == "cfo":
		return _root.get_node_or_null("CFO") as Node3D if _root != null else null
	var geom := _geometry()
	if geom == null:
		return null
	return geom.find_child("VP", true, false) as Node3D


func _attack_target(peer: int, body: CharacterBody3D) -> Vector3:
	if peer > 0 and peer != ToonNet.peer_id() and _boss != null:
		var host := _boss.get_parent()
		if host != null:
			for node in _TRIPS.others(host):
				if int(node.get_meta("peer", 0)) == peer and node is Node3D:
					return (node as Node3D).global_position
	return body.global_position


func _drop_gears() -> void:
	for gear in _gears:
		var node := gear.get("node") as Node3D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_gears.clear()


func _launch_gears(event: Dictionary) -> void:
	_drop_gears()
	_gear_rng.seed = int(event.get("seed", 1))
	_gear_caught = false
	if _attack_kind == "directed":
		_launch_directed(float(event.get("rise", 0.0)))
	elif _attack_kind == "strafe":
		_launch_strafe(float(event.get("t", 0.0)), int(event.get("dir", 0)))


func _launch_directed(wind: float) -> void:
	# doDirectedAttack. The gears hang from a point 10 up him that looks at the
	# toon, so they come down at them. Four, 0.15 apart, 50 units in a second.
	var vp := _existing_vp()
	if vp == null:
		return
	var root := vp.global_transform * Vector3(0.0, 0.0, 10.0)
	var the_aim := _attack_at - root
	if the_aim.length_squared() < 0.01:
		the_aim = _vp_forward
	the_aim = the_aim.normalized()
	var side := the_aim.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 0.0001 else Vector3.RIGHT
	var lift := side.cross(the_aim).normalized()
	if _mode == "cfo":
		_torso_goal = _cfo_turn_to(_attack_at)
	else:
		_boss.call("aim_vp", _attack_at)
	for index in 4:
		var gear := _frisbee(0.2)
		var start := root + the_aim * 5.85 + lift * 4.0
		var land := root + the_aim * 50.0 + side * _gear_rng.randf_range(-5.0, 5.0) + lift * _gear_rng.randf_range(-3.0, 3.0)
		gear.global_position = start
		gear.visible = false
		_gears.append({
			"from": start,
			"to": land,
			"age": 0.0,
			"wait": wind + 1.19 + float(index) * 0.15,
			# The gear is 6.75 across the middle, at a fifth, plus the toon's 1.4.
			"reach": 2.75,
			"spin": _gear_rng.randf_range(-720.0, 720.0),
			"kind": "directed",
			"node": gear,
		})


func _launch_strafe(along: float, direction: int) -> void:
	# doStrafe: numGears = 4+6*t, spread 60 degrees, 50 units from the open door.
	var vp := _existing_vp()
	if vp == null:
		return
	var count := clampi(int(4.0 + 6.0 * along + 0.5), 2, 10)
	var rate := (5.0 - 4.0 * along) / float(count)
	var spread := deg_to_rad(60.0 if direction == 0 else -60.0)
	var facing := 1.0 if _attack_side == 0 else -1.0
	var start := vp.global_transform * Vector3(0.0, 7.0 * facing, 3.0)
	for index in count:
		var gear := _frisbee(0.1)
		var angle := (float(index) / float(count - 1) - 0.5) * spread
		var land := vp.global_transform * Vector3(sin(angle) * 50.0, facing * (7.0 + cos(angle) * 50.0), 3.0)
		gear.global_position = start
		gear.visible = false
		_gears.append({
			"from": start,
			"to": land,
			"age": 0.0,
			"wait": 0.7 + float(index) * rate,
			"reach": 2.07,
			"spin": _gear_rng.randf_range(-720.0, 720.0),
			"kind": "strafe",
			"node": gear,
		})


## The gear model lies flat in panda's own axes, so it is laid down again here.
func _frisbee(scale: float) -> Node3D:
	var the_wrap := Node3D.new()
	the_wrap.name = "Frisbee"
	_root.add_child(the_wrap)
	var gear := _gear(scale)
	gear.reparent(the_wrap, false)
	gear.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * scale), Vector3.ZERO)
	return the_wrap


func _door_hinge(side: int) -> Node3D:
	var actor := _existing_vp()
	if actor == null:
		return null
	return actor.find_child("DoorFront" if side == 0 else "DoorRear", true, false) as Node3D


func _gear(scale: float) -> Node3D:
	if ResourceLoader.exists("res://assets/cogs/bosses/gear.glb"):
		var packed := load("res://assets/cogs/bosses/gear.glb") as PackedScene
		if packed != null:
			var gear := packed.instantiate() as Node3D
			_root.add_child(gear)
			gear.scale = Vector3(scale, scale, scale)
			return gear
	return _box(_boss_pos, Color(0.75, 0.7, 0.2), Vector3(1.2, 0.2, 1.2), "Gear")


func _fly_gears(delta: float, body: CharacterBody3D) -> void:
	var keep: Array[Dictionary] = []
	var chest := body.global_position + Vector3(0, 2.15, 0)
	for gear in _gears:
		var age := float(gear["age"]) + delta
		var node := gear["node"] as Node3D
		if node == null:
			continue
		var wait := float(gear.get("wait", 0.0))
		if age < wait:
			gear["age"] = age
			keep.append(gear)
			continue
		if not node.visible:
			node.visible = true
			if str(gear.get("kind", "")) == "strafe":
				_sfx("res://assets/audio/battle/SA_shred.ogg", 0.2)
		var u := clampf((age - wait) / 1.0, 0.0, 1.0)
		node.global_position = (gear["from"] as Vector3).lerp(gear["to"], u)
		node.rotate_y(deg_to_rad(float(gear.get("spin", 460.0))) * delta)
		if not _gear_caught and not _toon_down() and node.global_position.distance_to(chest) <= float(gear.get("reach", 2.0)):
			_gear_caught = true
			if _boss != null:
				_boss.call("note_vp_attack", str(gear.get("kind", "directed")))
		if u >= 1.0:
			node.queue_free()
			continue
		gear["age"] = age
		keep.append(gear)
	_gears = keep


func _spawn_vp(at: Vector3) -> Node3D:
	_door_closed.clear()
	var packed := load("res://assets/cogs/bosses/sellbot_vp.glb") as PackedScene
	var actor := packed.instantiate() as Node3D
	CogCloth.sharpen(actor)
	actor.name = "VP"
	_root.add_child(actor)
	actor.position = at
	return actor


func _opening_point() -> Vector3:
	var hinge := _root.find_child("DoorFront", true, false) as Node3D
	if hinge == null:
		return _boss_pos + _vp_forward * 6.5 + Vector3(0, 8, 0)
	# BossCog's front-door pie polygon, centered on the hinge.
	return hinge.global_transform * Vector3(2.5, 0.0, 0.16)


func _pose_doors() -> void:
	var actor := _existing_vp()
	if actor == null and _root != null:
		actor = _root.get_node_or_null("VP") as Node3D
	if actor == null:
		return
	_pose_hinge(actor, "DoorFront", _door_front, _posed_front)
	_pose_hinge(actor, "DoorRear", _door_rear, _posed_rear)
	_posed_front = _door_front
	_posed_rear = _door_rear


func _pose_hinge(actor: Node3D, hinge_name: String, open: bool, was_open: bool) -> void:
	var hinge := actor.find_child(hinge_name, true, false) as Node3D
	if hinge == null:
		return
	if not _door_closed.has(hinge_name):
		_door_closed[hinge_name] = hinge.quaternion
	var target: Quaternion = Quaternion.IDENTITY if open else _door_closed[hinge_name]
	hinge.quaternion = hinge.quaternion.slerp(target, clampf(get_process_delta_time() * 7.0, 0.0, 1.0))
	if open == was_open:
		return
	_sfx("res://assets/cogs/bosses/audio/CHQ_VP_door_open.ogg" if open else "res://assets/cogs/bosses/audio/CHQ_VP_door_close.ogg")


func _arm_attack(event: Dictionary, body: CharacterBody3D) -> void:
	# A pie flinch is only a clip. Recovering is the front attack once he is up.
	var kind := String(event.get("kind", ""))
	_swat_left = 0.0
	if kind == "downhit" or kind == "dizzy":
		return
	if kind == "recover":
		kind = "front"
	_attack_kind = kind
	_attack_damage = int(event.get("damage", 0))
	_attack_radius = float(event.get("radius", 4.0))
	_attack_side = int(event.get("side", 0))
	_attack_left = float(event.get("delay", 1.0))
	_attack_live = true
	if _attack_kind == "directed":
		_attack_at = _attack_target(int(event.get("target", 0)), body)
	elif _attack_kind == "front":
		_attack_at = _boss_pos + _vp_forward * 25.0
		_attack_radius = 12.0
	elif _attack_kind == "strafe":
		var side := _vp_forward.cross(Vector3.UP).normalized()
		if _attack_side == 0:
			side = -side
		_attack_at = _boss_pos + side * 8.0 + _vp_forward * 16.0
	else:
		_attack_at = _boss_pos
	_launch_gears(event)


func _in_strafe(body: CharacterBody3D) -> bool:
	var side := _vp_forward.cross(Vector3.UP).normalized()
	if _attack_side == 0:
		side = -side
	var from_boss := body.global_position - _boss_pos
	from_boss.y = 0.0
	var across := from_boss.dot(side)
	var along := from_boss.dot(_vp_forward)
	return across > 2.0 and across < 18.0 and along > -4.0 and along < 40.0


func _tick_cfo(delta: float, body: CharacterBody3D) -> void:
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo != null:
		_boss_pos = cfo.global_position
	var state: Dictionary = _boss.call("world_state")
	_stun_safe = maxf(_stun_safe - delta, 0.0)
	_tick_cfo_anim(delta)
	_tick_cfo_swat(delta, body)
	_fly_gears(delta, body)
	_tick_fling(delta)
	_touch_cfo(body)
	_read_cranes()
	_prepare_field()
	var swinging := false
	_crane_limit = false
	for index in 4:
		_crane_rest[index] = maxf(_crane_rest[index] - delta, 0.0)
	if _crane < 0:
		if _cool <= 0.0 and _fling < 0.0:
			var pads := _crane_pads()
			for index in pads.size():
				if _crane_taken(index):
					continue
				# The trigger bubble. Stepping up to the podium is enough, and a
				# crane you just left waits five seconds. E takes it right away.
				var spot := _controls_at(pads[index])
				if (_crane_rest[index] <= 0.0 and _near(body, spot, 2.2)) or (_KEYS.use_held() and _near(body, spot, 3.0)):
					_take_crane(index, body)
					break
	else:
		var turn := 0.0
		if _KEYS.held("left"):
			turn -= 1.0
		if _KEYS.held("right"):
			turn += 1.0
		var slide := 0.0
		if _KEYS.held("forward"):
			slide += 1.0
		if _KEYS.held("back"):
			slide -= 1.0
		swinging = absf(turn) + absf(slide) > 0.0
		# emptyRotateSpeed and emptySlideSpeed. A goon moves the same, and a
		# safe turns slower and slides faster.
		var turn_speed := 20.0
		var slide_speed := 10.0
		if _held >= 0 and _held < 100:
			turn_speed = 16.0
			slide_speed = 11.0
		var raw_h := _crane_h + turn * delta * turn_speed
		var raw_y := _crane_y + slide * delta * slide_speed
		_crane_h = clampf(raw_h, -45.0, 45.0)
		_crane_y = clampf(raw_y, 8.0, 25.0)
		_crane_limit = swinging and (not is_equal_approx(_crane_h, raw_h) or not is_equal_approx(_crane_y, raw_y))
		_stand_on_crane(body, delta)
		if swinging and _lever == "leverNeutral":
			_lever_pose("leverPull")
		elif not swinging and (_lever == "leverReach" or _lever == "leverPull"):
			_finish_lever()
		if _KEYS.use_held() and _cool <= 0.0 and _mount_left <= 0.0:
			_leave_crane()
	_pose_cranes(delta)
	if _crane >= 0:
		_aim_stick_at_hand()
		_aim_crane_camera()
	_apply_crane_fit(delta)
	_tick_magnet(delta)
	_show_leave()
	_tick_crane_audio(delta, swinging, _crane_limit)
	_tick_safes(delta, int(state.get("helmet", -1)))
	_tick_gear_bits(delta)
	if _driving:
		_spawn_goons(delta)
	for index in _goons.size():
		_tick_battle_goon(index, delta, body)
	_tick_treasures(delta, body)
	if _driving:
		_publish_field(delta)
	_share_crane(false, delta)
	if _mode != "cfo":
		return
	var status := "wide open"
	if float(state.get("dizzy", 0.0)) > 0.0:
		status = "dizzy"
	elif int(state.get("helmet", -1)) >= 0:
		status = "wearing a safe"
	_boss.call("paint_world", "He is %s." % status)


func _take_crane(index: int, body: CharacterBody3D) -> void:
	_crane = index
	_crane_h = float(_rig[index]["h"])
	_crane_y = float(_rig[index]["y"])
	_cable_ready = false
	_magnet_live = false
	_mount_from = body.global_position
	_mount_left = 0.2
	_cool = 0.3
	_lock_toon()
	_lever_pose("leverReach")
	_begin_crane_fit(index)


## Hold Ctrl and it is on. A click switches it, and stays that way.
func _tick_magnet(delta: float) -> void:
	var ctrl := _KEYS.either("jump", KEY_CTRL)
	if _crane < 0:
		_ctrl_down = ctrl
		return
	if ctrl != _ctrl_down:
		_ctrl_down = ctrl
		_power_magnet(ctrl)
	elif _fresh_press() and (_leave_button == null or not _leave_button.is_hovered()):
		_power_magnet(not _magnet_live)
	if _magnet_live and _held < 0:
		_sniff()
	if _held < 100:
		_wiggle = 0.0
		return
	if _wiggle <= 0.0:
		return
	# A goon that is awake shakes the magnet and is loose again in two seconds.
	_wiggle_t += delta
	_wiggle = maxf(_wiggle - delta, 0.0)
	var magnet := _root.get_node_or_null("Magnet%d" % _crane) as Node3D
	if magnet != null:
		magnet.rotate_object_local(Vector3.UP, deg_to_rad(sin(_wiggle_t * 17.0) * 5.0))
		magnet.rotate_object_local(Vector3.RIGHT, deg_to_rad(sin(_wiggle_t * 29.0) * 10.0))
	if _wiggle <= 0.0:
		_power_magnet(false)


func _power_magnet(on: bool) -> void:
	if on == _magnet_live:
		return
	_magnet_live = on
	if not on:
		_release_held()


func _tick_safes(delta: float, worn: int) -> void:
	if worn != _helmet_was:
		_swap_helmet(worn)
	var the_ease := clampf(delta * 5.0, 0.0, 1.0)
	for index in _safes.size():
		var safe: Dictionary = _safes[index]
		var node := _root.get_node_or_null("Safe%d" % index) as Node3D
		if node == null:
			continue
		var upright: Basis = node.get_meta("upright", node.global_basis)
		var rider := _other_holds_safe(index)
		node.visible = true
		if index == worn:
			safe["pinned"] = true
			safe["fall"] = 0.0
			safe["own"] = false
			safe["at"] = _helmet_spot()
			node.global_position = node.global_position.lerp(safe["at"], clampf(delta * 14.0, 0.0, 1.0))
			node.global_basis = upright
		elif bool(safe.get("stash", false)):
			safe["pinned"] = true
			node.visible = false
		elif _held == index or not rider.is_empty():
			var crane := _crane if _held == index else int(rider.get("crane", 0))
			safe["pinned"] = true
			safe["own"] = false
			safe["fall"] = 0.0
			safe["at"] = _held_point() if _held == index else _hang_point(crane, index)
			node.global_position = safe["at"]
			node.global_basis = Basis(Quaternion(Vector3.UP, -_hang_of(crane))) * upright
		else:
			safe["pinned"] = false
			if float(safe.get("fall", 0.0)) > 0.0 and (_driving or bool(safe.get("own", false))):
				_fly_safe(index, safe, delta)
				node.global_position = safe["at"]
			elif node.global_position.distance_to(safe["at"]) > 20.0 or _driving:
				node.global_position = safe["at"]
			else:
				node.global_position = node.global_position.lerp(safe["at"], clampf(delta * 14.0, 0.0, 1.0))
			node.global_basis = node.global_basis.slerp(upright, the_ease)
		_safes[index] = safe
	if _driving:
		_separate_safes()


## grabObject and dropObject on the boss. Whichever safe he has sits on his head,
## and one that is knocked off falls beside him for the cranes to use.
func _swap_helmet(worn: int) -> void:
	if _helmet_was >= 0 and _helmet_was < _safes.size():
		var loose: Dictionary = _safes[_helmet_was]
		var away := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 14.0
		loose["at"] = _helmet_spot()
		loose["vx"] = away.x
		loose["vy"] = 4.0
		loose["vz"] = away.z
		loose["fall"] = 1.0
		loose["ground"] = false
		loose["struck"] = true
		loose["own"] = false
		loose["stash"] = false
		_safes[_helmet_was] = loose
		_sfx("res://assets/cog_hq/audio/AA_drop_safe_miss.ogg")
	if worn >= 0 and worn < _safes.size():
		_safes[worn]["stash"] = false
		if _held == worn:
			_finish_clank()
			_held = -1
			_magnet_live = false
		_sfx("res://assets/audio/battle/AA_drop_safe.ogg")
	_helmet_was = worn


func _cfo_neck() -> Node3D:
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	return cfo.find_child("joint34", true, false) as Node3D if cfo != null else null


func _cfo_waist_now() -> Vector3:
	# The clips move the meshes and leave the joints, the same as the V.P.
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	var waist := cfo.find_child("joint_pelvis2", true, false) if cfo != null else null
	if waist == null:
		return Vector3.ZERO
	for child in waist.get_children():
		var mesh := child as MeshInstance3D
		if mesh != null and mesh.mesh != null:
			return mesh.global_transform * mesh.get_aabb().get_center()
	return Vector3.ZERO


## How far he has sunk. Down and dizzy he is over four units lower.
func _cfo_slump() -> float:
	if _cfo_waist == Vector3.ZERO:
		return 0.0
	return clampf(_cfo_waist_now().y - _cfo_waist.y, -8.0, 2.0)


func _helmet_spot() -> Vector3:
	var neck := _cfo_neck()
	if neck == null:
		return _boss_pos + Vector3(0.0, 17.0, 0.0)
	return neck.global_position + Vector3(0.0, _cfo_slump() - 1.0, 0.0)


## setupPhysics, and the headTarget and shield spheres on him. Everything that
## is thrown carries a sphere of four around its middle. Returns 1 when it lands
## and 2 when it reaches him, added together.
func _fly_step(row: Dictionary, delta: float) -> int:
	var at: Vector3 = row["at"]
	var vel := Vector3(float(row.get("vx", 0.0)), float(row.get("vy", 0.0)), float(row.get("vz", 0.0)))
	var ground := bool(row.get("ground", false))
	var result := 0
	var floor_y := _boss_pos.y
	var slump := _cfo_slump()
	var neck := _cfo_neck()
	var head := (neck.global_position if neck != null else _boss_pos + Vector3(0.0, 17.9, 0.0)) + Vector3(0.0, 2.0 + slump, 0.0)
	var chest := _boss_pos + Vector3(0.0, 10.6 + slump, 0.0)
	var count := clampi(ceili(delta / 0.0084), 1, 12)
	var step := delta / float(count)
	for _pass in count:
		if not ground:
			vel.y -= 32.0 * step
		at += vel * step
		var middle := at + Vector3(0.0, 4.0, 0.0)
		for ball in [[head, 7.0], [chest, 11.0], [Vector3(_boss_pos.x, middle.y, _boss_pos.z), 12.0]]:
			var post: Vector3 = ball[0]
			var reach: float = ball[1]
			var body_hit: bool = reach < 12.0
			if not body_hit and middle.y > _boss_pos.y + 9.0:
				continue
			var gap := middle - post
			var dist := gap.length()
			if dist >= reach or dist < 0.001:
				continue
			var normal := gap / dist
			if body_hit and not ground and not bool(row.get("struck", false)):
				# __hitBoss. How much of the way it is going is away from the crane.
				row["struck"] = true
				var the_aim: Vector3 = row.get("dir", Vector3.ZERO)
				row["impact"] = clampf(vel.normalized().dot(the_aim), 0.0, 1.0)
				result |= 2
			middle += normal * (reach - dist)
			var into := vel.dot(normal)
			if into < 0.0:
				vel -= normal * into
		at = middle - Vector3(0.0, 4.0, 0.0)
		if at.y <= floor_y:
			at.y = floor_y
			vel.y = 0.0
			if not ground:
				ground = true
				result |= 1
		if ground:
			at.y = floor_y
			vel.y = 0.0
			# Dynamic friction is a half.
			vel = vel.move_toward(Vector3.ZERO, 16.0 * step)
	row["at"] = at
	row["vx"] = vel.x
	row["vy"] = vel.y
	row["vz"] = vel.z
	row["ground"] = ground
	_bounce_safe_walls(row)
	return result


func _still(row: Dictionary) -> bool:
	return bool(row.get("ground", false)) and Vector2(float(row.get("vx", 0.0)), float(row.get("vz", 0.0))).length() < 0.05


func _fly_safe(index: int, safe: Dictionary, delta: float) -> void:
	var own := bool(safe.get("own", false))
	var result := _fly_step(safe, delta)
	if result & 2 != 0 and own:
		var impact := float(safe.get("impact", 0.0))
		_hit_noise(impact, 0.5 if _helmet_was >= 0 else 0.0)
		_boss.call("note_safe", impact, index)
	if own and not bool(safe.get("ground", false)):
		# doHitGoon. Any goon it meets on the way is finished.
		for at in _goons.size():
			var goon: Dictionary = _goons[at]
			if not bool(goon.get("live", true)) or bool(goon.get("carried", false)):
				continue
			if (goon["at"] as Vector3).distance_to(safe["at"]) <= 8.0:
				_kill_goon(at)
	if result & 1 != 0:
		_sfx("res://assets/audio/battle/AA_drop_bigweight_miss.ogg")
	if _still(safe):
		safe["fall"] = 0.0
		safe["own"] = false


## __touchedBoss, the electric fence around his treads.
func _touch_cfo(body: CharacterBody3D) -> void:
	if _crane >= 0 or _toon_down():
		return
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo == null:
		return
	var local := cfo.global_transform.affine_inverse() * body.global_position
	if absf(local.x) > 10.0 or absf(local.y) > 11.0 or local.z > 5.5:
		return
	var across := -local.x
	var side := ""
	if local.y > 0.0 and absf(across / maxf(local.y, 0.001)) > 0.5:
		side = "right" if across < 0.0 else "left"
	_boss.call("note_cfo_touch", side)


func _tick_treasures(delta: float, body: CharacterBody3D) -> void:
	for item in _treasures.duplicate():
		var spot: Dictionary = item
		var gem := spot.get("node") as Node3D
		var land: Vector3 = spot["at"]
		var fly := float(spot.get("fly", 0.0))
		if fly > 0.0 and gem != null:
			fly = maxf(fly - delta, 0.0)
			spot["fly"] = fly
			var along := 1.0 - fly
			var where := (spot["from"] as Vector3).lerp(land, along)
			where.y += sin(along * PI) * 6.0
			gem.global_position = where
			continue
		var near := _crane < 0 and _near(body, land, 2.4)
		var was := bool(spot.get("near", false))
		spot["near"] = near
		var reject := float(spot.get("reject", 0.0))
		if reject > 0.0:
			reject = maxf(reject - delta, 0.0)
			spot["reject"] = reject
			if gem != null:
				_paint_reject(gem, reject)
			continue
		if not near or was:
			continue
		var loadout := ToonLoadout.in_play()
		if loadout != null and loadout.hp >= loadout.max_hp:
			spot["reject"] = 1.0
			_sfx("res://assets/audio/sfx/ring_miss.ogg")
			continue
		_boss.call("note_treasure", int(spot.get("heal", 3)))
		_sfx("res://assets/audio/sfx/SZ_DD_treasure.ogg")
		var id := int(spot["id"])
		_gone_gems[id] = true
		_take_treasure(id)
		if not _driving:
			_note("take", id)


func _tick_cannon(delta: float, body: CharacterBody3D) -> void:
	_follow_cj_field()
	_publish_cj(delta)
	var along := clampf(_clock / _JURY_TIME, 0.0, 1.0)
	var slide := Vector3(30.0, 0.0, 12.645) * along
	if _jury != null:
		_jury.position = _jury_start + slide
	if _reflect != null:
		_reflect.position = _reflect_start + slide
	_tick_chairs(delta)
	_pose_witness()
	_land_left = maxf(_land_left - delta, 0.0)
	_tick_air(delta)
	_show_friend_air()
	var left := maxf(_JURY_TIME - _clock, 0.0)
	_boss.call("paint_court_clock", left)
	if _clock >= _JURY_TIME:
		_cannon_adjust(false)
		# A Toon who is still in the air gets to land.
		if _air.is_empty() or _clock > _JURY_TIME + 4.0:
			_end_cannons()
		return
	var shots := maxi(12 - int((_boss.call("world_state") as Dictionary).get("shots", 0)), 0)
	if not _cannon:
		_cannon_rest = maxf(_cannon_rest - delta, 0.0)
		if shots > 0:
			_court_note("Shoot Toons into the jury chairs!\nWalk up to your cannon to climb on.\n" + _jury_count() if _cannon_rest <= 0.0 else "")
			if _cannon_rest <= 0.0:
				_try_cannon(body)
		else:
			_court_note("You have no Toons left to shoot.\nWait for the time to run out.\n" + _jury_count())
		return
	var turn := 0.0
	var tilt := 0.0
	if _KEYS.either("left", KEY_LEFT):
		turn += 1.0
	if _KEYS.either("right", KEY_RIGHT):
		turn -= 1.0
	if _KEYS.either("forward", KEY_UP):
		tilt += 1.0
	if _KEYS.either("back", KEY_DOWN):
		tilt -= 1.0
	_crane_h = clampf(_crane_h + turn * delta * 15.0, -55.0, 50.0)
	_barrel_p = clampf(_barrel_p + tilt * delta * 15.0, 10.0, 85.0)
	_aim_cannon()
	_stand_at_cannon(body)
	_cannon_adjust(turn != 0.0 or tilt != 0.0)
	var firing := _KEYS.either("jump", KEY_CTRL)
	if firing and not _ctrl_down and _air.is_empty() and _land_left <= 0.0 and _cool <= 0.0:
		_fire_juror()
		shots -= 1
	_ctrl_down = firing
	var keys := _KEYS.walk_hint() + ("" if _KEYS.on_pad else " or the arrow keys")
	var fire := _KEYS.hint("jump")
	_court_note("Shoot Toons into the jury chairs!\nAim: %s.  Fire: %s.\nToons left to shoot: %d.  %s" % [keys, fire, maxi(shots, 0), _jury_count()])
	if (_KEYS.use_held() and _cool <= 0.0) or (shots <= 0 and _air.is_empty() and _land_left <= 0.0):
		_leave_cannon()


func _jury_count() -> String:
	return "Toons in the jury: %d of %d." % [_toon_jurors(), _chairs.size()]


func _try_cannon(body: CharacterBody3D) -> void:
	for pad in _cannon_pads:
		if pad == null or not is_instance_valid(pad) or not _near(body, pad.global_position, 6.0):
			continue
		var taken := false
		for actor in _remote_actors():
			if _near_point(actor.global_position, pad.to_global(Vector3(0.0, -5.0, 0.0)), 2.0):
				taken = true
		if taken:
			continue
		_cannon = true
		_cannon_pad = pad
		_crane_h = 0.0
		_barrel_p = 20.0
		_cool = 0.3
		_ctrl_down = true
		_lock_toon()
		_aim_cannon()
		_stand_at_cannon(body)
		_show_leave()
		return


## The toon stays at the breech and turns with the cannon. The view is over it.
func _stand_at_cannon(body: CharacterBody3D) -> void:
	if _cannon_pad == null or _root == null or body == null:
		return
	var h := deg_to_rad(-90.0 + _crane_h)
	var ahead := Vector3(-sin(h), cos(h), 0.0)
	var pad := _cannon_pad.position
	var spot := _root.to_global(pad - ahead * 5.0)
	var facing := _root.global_basis * ahead
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("visit_friend"):
		toon.call("visit_friend", spot, rad_to_deg(atan2(-facing.x, -facing.z)))
	else:
		body.global_position = spot
	body.velocity = Vector3.ZERO
	if _watch_juror(ahead):
		return
	_aim_at(pad - ahead * 17.0 + Vector3(0.0, 0.0, 11.0), pad + ahead * 90.0 + Vector3(0.0, 0.0, 12.0))


## The view flies behind the Toon that was fired. When it lands, the view stays there for
## a moment, so the player sees it sitting in the chair or missing.
func _watch_juror(ahead: Vector3) -> bool:
	if not _air.is_empty():
		var shot := _air[0]
		var at: Vector3 = shot["at"]
		_shot_way = ahead
		_shot_eye = at - ahead * 24.0 + Vector3(0.0, 0.0, 10.0)
		_aim_at(_shot_eye, at)
		return true
	if _land_left <= 0.0:
		return false
	var spot := _land_at
	if _land_chair >= 0 and _land_chair < _chairs.size():
		spot = _root.to_local((_chairs[_land_chair]["node"] as Node3D).global_position) + Vector3(0.0, 0.0, 2.0)
	_shot_eye = _shot_eye.lerp(spot - _shot_way * 15.0 + Vector3(0.0, 0.0, 5.0), 0.12)
	_aim_at(_shot_eye, spot)
	return true


func _leave_cannon() -> void:
	if not _cannon:
		return
	_cannon = false
	_land_left = 0.0
	_cool = 0.3
	_cannon_rest = 2.0
	_cannon_adjust(false)
	_release_camera()
	var body := _body()
	if body != null and _cannon_pad != null:
		var h := deg_to_rad(-90.0 + _crane_h)
		body.global_position = _root.to_global(_cannon_pad.position - Vector3(-sin(h), cos(h), 0.0) * 9.0)
		body.velocity = Vector3.ZERO
	_free_toon()
	_show_leave()


func _tick_evidence(delta: float, body: CharacterBody3D) -> void:
	_publish_cj(delta)
	_show_remote_shots()
	_follow_cj_field()
	_take_remote_acts()
	_tick_evidence_hints(delta)
	_tick_cj_judge(delta, body)
	if _at_witness_stand(body):
		var before: Dictionary = _boss.call("world_state")
		var had := int(before.get("ammo", 0))
		_boss.call("restock_evidence")
		var after: Dictionary = _boss.call("world_state")
		if int(after.get("ammo", 0)) > had:
			_sfx("res://assets/cog_hq/audio/LB_receive_evidence.ogg")
			_restocked = true
			_hint = ""
			if not _threw:
				_hint_left = 30.0
	var ammo := int((_boss.call("world_state") as Dictionary).get("ammo", 0))
	var deleting := _KEYS.throw_held()
	if deleting and not _delete_down and ammo <= 0 and _pie_age < 0.0 and _restocked:
		_hint = "You need to get more evidence!"
		_hint_left = 6.0
	_delete_down = deleting
	if not _toon_down():
		_hold_pie(delta, body, ammo)
	else:
		_show_pie_power(false, 0.0)
	_pose_witness()
	_tick_tint(delta)
	_fly(_shots, delta)
	_boss.call("tick_lawyers", delta)
	var defense := _root.find_child("Defense", true, false) as Node3D
	for shot in _shots:
		if bool(shot["done"]) or defense == null:
			continue
		if _in_pan("defensePan", shot):
			shot["done"] = true
			_boss.call("note_evidence")
			_sfx("res://assets/cog_hq/audio/LB_evidence_hit.ogg")
			var pan := defense.get_parent() as Node3D
			_tint(pan if pan != null else defense, Color(0.15, 0.25, 1.0, 0.55))
		elif _hit_evidence_toon(shot):
			shot["done"] = true
		elif _in_pan("prosecutionPan", shot):
			shot["done"] = true
			_tint(_cj, Color(0.2, 1.0, 0.35, 0.55))
		else:
			for index in _lawyers.size():
				var lawyer := _lawyers[index]["node"] as Node3D
				if lawyer != null and _on_path(shot, lawyer.global_position + Vector3(0.0, 3.0, 0.0), 3.6):
					shot["done"] = true
					_stun(index, true)
					break
	var stunned := 0
	for shot in _shots:
		if bool(shot["done"]):
			var spent := shot.get("mesh") as Node3D
			if spent != null and is_instance_valid(spent):
				spent.queue_free()
			shot["mesh"] = null
	_shots = _shots.filter(func(shot: Dictionary) -> bool: return not bool(shot["done"]))
	for index in _lawyers.size():
		_lawyers[index]["stun"] = maxf(float(_lawyers[index]["stun"]) - delta, 0.0)
		_show_stun(index)
		if float(_lawyers[index]["stun"]) > 0.0:
			stunned += 1
	if stunned == _lawyers.size() and not _lawyers.is_empty():
		_boss.call("note_all_stunned", delta)
	if _cj_driving():
		_tick_lawyer_throws(delta, body)
	else:
		_touch_lawyer_books(body)
	if _mode != "evidence":
		return
	_swing_gavels(0.0 if not _cj_driving() and ToonNet.networked() else delta, body)
	var state: Dictionary = _boss.call("world_state")
	_tilt_scale(float(state.get("hp", 1350)))
	var bonus := float(state.get("bonus", 0.0))
	_boss.call("paint_court_clock", bonus if bonus > 0.0 else -1.0)
	if bonus > 0.0 and not _bonus_said:
		_hint = "All the lawyers are stunned! Your evidence counts double!"
		_hint_left = 5.0
	_bonus_said = bonus > 0.0
	var ammo_line := "Evidence: %d" % int(state.get("ammo", 0))
	_evidence_count(ammo_line)
	_court_note(_hint)
	if _hint != "":
		ammo_line = _hint + "\n" + ammo_line
	_boss.call("paint_world", ammo_line)
	_tick_cj_acting(delta)
	_tick_fling(delta)


## Touching any side of the witness stand gives evidence. It is a solid box, so
## nobody can come near the seat in the middle.
func _at_witness_stand(body: CharacterBody3D) -> bool:
	var stand := _find("Witnessstand_Geo") as MeshInstance3D
	if stand == null or _root == null:
		return false
	var box := (_root.global_transform.affine_inverse() * stand.global_transform) * stand.get_aabb()
	var at := _root.to_local(body.global_position)
	var gap := Vector2(at.x - clampf(at.x, box.position.x, box.end.x), at.y - clampf(at.y, box.position.y, box.end.y))
	return gap.length() <= 2.5


func _place_lawyers(count: int) -> void:
	# LawbotBossLawyerPosHprs. The first eight face the scale. The last two stand at the pans.
	var seats: Array[Vector3] = [
		Vector3(-57.0, -24.0, 0.0), Vector3(-57.0, -12.0, 0.0), Vector3(-57.0, 0.0, 0.0),
		Vector3(-57.0, 12.0, 0.0), Vector3(-57.0, 24.0, 0.0), Vector3(-57.0, 36.0, 0.0),
		Vector3(-57.0, 48.0, 0.0), Vector3(-57.0, 60.0, 0.0),
		Vector3(-3.0, -37.3, 0.0), Vector3(-3.0, 53.0, 0.0),
	]
	var headings: Array[float] = [-90.0, -90.0, -90.0, -90.0, -90.0, -90.0, -90.0, -90.0, 0.0, -180.0]
	var roster: Array = [
		["b", "Bloodsucker", "b", 6.17],
		["dt", "Double Talker", "a", 5.63],
		["ac", "Ambulance Chaser", "b", 6.39],
		["bs", "Back Stabber", "a", 6.71],
		["sd", "Spin Doctor", "b", 7.9],
		["le", "Legal Eagle", "a", 8.27],
		["bw", "Big Wig", "a", 8.69],
	]
	var used := mini(count, seats.size())
	for index in used:
		var pick: Array = roster[randi() % roster.size()]
		var seat: Vector3 = seats[index]
		var node := _spawn_lawyer(pick, seat, headings[index], index)
		var book := _lawyer_book(seat, index)
		_lawyers.append({
			"stun": 0.0,
			"node": node,
			"seat": seat,
			"book": book,
			"phase": "idle",
			"kind": "",
			"t": 0.0,
			"cut": false,
			"hit": false,
			"from": seat,
			"to": seat,
		})


## The street Cogs stand along Y, and the courtroom's up is Z.
func _stand_cog(heading: float) -> Basis:
	return _panda_hpr(heading, 0.0, 0.0) * Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0))


func _spawn_lawyer(pick: Array, seat: Vector3, heading: float, index: int) -> Node3D:
	var script := load("res://scenes/cogs/street_cog.gd") as GDScript
	var cog := script.new() as Node3D
	cog.name = "Lawyer%d" % index
	_root.add_child(cog)
	cog.call("present", {
		"code": str(pick[0]),
		"name": str(pick[1]),
		"dept": "l",
		"body": str(pick[2]),
		"height": float(pick[3]),
		"level": 1,
	}, _read_suit_timing())
	cog.position = seat
	cog.basis = _stand_cog(heading)
	return cog


func _read_suit_timing() -> Dictionary:
	if _suit_timing_ready:
		return _suit_timing
	_suit_timing_ready = true
	var text := FileAccess.get_file_as_string("res://assets/cogs/catalog.json")
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		_suit_timing = (parsed as Dictionary).get("timing", {})
	return _suit_timing


func _tick_lawyer_throws(delta: float, body: CharacterBody3D) -> void:
	# Only a stunned lawyer misses his turn. The jump and the bonus do not stop them.
	var launch := _cj_wave(_clock) != _cj_wave(_clock - delta)
	var geom := _court()
	for index in _lawyers.size():
		var lawyer: Dictionary = _lawyers[index]
		var node := lawyer["node"] as Node3D
		var book := lawyer["book"] as Node3D
		var stun := float(lawyer["stun"])
		var phase := String(lawyer["phase"])
		if stun > 0.0 and phase == "wind":
			lawyer["phase"] = "idle"
			lawyer["cut"] = true
			if book != null:
				book.visible = false
			if node != null:
				node.set_process(true)
			continue
		# A thrown book is still sailing off past everyone when the next turn comes,
		# so he picks up a new one instead of missing that turn.
		var spare := phase == "fly" and String(lawyer["kind"]) == "attack"
		if launch and stun <= 0.0 and (phase == "idle" or spare):
			_begin_lawyer_throw(index, body)
			if book != null:
				book.visible = false
			continue
		if phase == "idle":
			continue
		lawyer["t"] = float(lawyer["t"]) + delta
		var elapsed := float(lawyer["t"])
		if node != null and node.has_method("play_attack"):
			node.set_process(false)
			node.call("play_attack", "throw-paper", elapsed)
		if phase == "wind":
			if book != null and node != null:
				book.visible = elapsed >= 1.0
				book.global_position = _hold_point(node)
			if elapsed < 3.15:
				continue
			if bool(lawyer["cut"]) or stun > 0.0:
				lawyer["phase"] = "idle"
				if book != null:
					book.visible = false
				if node != null:
					node.set_process(true)
				continue
			lawyer["phase"] = "fly"
			lawyer["t"] = 0.0
			_aim_lawyer_book(index, body, geom)
			continue
		var span := 3.0 if String(lawyer["kind"]) == "attack" else 2.5
		var from_at: Vector3 = lawyer["from"]
		var to_at: Vector3 = lawyer["to"]
		if book != null:
			book.position = from_at.lerp(to_at, clampf(elapsed / span, 0.0, 1.0))
			book.visible = true
			if String(lawyer["kind"]) == "attack" and not bool(lawyer["hit"]) and body != null:
				if book.global_position.distance_to(body.global_position + Vector3(0.0, 1.2, 0.0)) < 1.6:
					lawyer["hit"] = true
					_boss.call("note_lawyer_hit")
					if _mode != "evidence":
						return
		if elapsed < span:
			continue
		if String(lawyer["kind"]) == "prosecute" and not bool(lawyer["cut"]):
			_boss.call("heal_scale", 2)
			if _mode != "evidence":
				return
		lawyer["phase"] = "idle"
		lawyer["cut"] = false
		if book != null:
			book.visible = false
		if node != null:
			node.set_process(true)


## How many turns the court has taken by this time. Zero is before the first one.
func _cj_wave(at: float) -> int:
	return 0 if at < _CJ_FIRST else 1 + int((at - _CJ_FIRST) / _CJ_CYCLE)


func _begin_lawyer_throw(index: int, body: CharacterBody3D) -> void:
	var lawyer: Dictionary = _lawyers[index]
	var attack := body != null and randi_range(1, 100) <= 50
	lawyer["kind"] = "attack" if attack else "prosecute"
	lawyer["phase"] = "wind"
	lawyer["t"] = 0.0
	lawyer["cut"] = false
	lawyer["hit"] = false
	var node := lawyer["node"] as Node3D
	if node != null:
		node.set_process(false)


func _hold_point(lawyer: Node3D) -> Vector3:
	var hand := _exact_child(lawyer, "joint_Rhold")
	return hand.global_position if hand != null else lawyer.global_position + Vector3(0.0, 3.2, 0.0)


func _aim_lawyer_book(index: int, body: CharacterBody3D, geom: Node3D) -> void:
	var lawyer: Dictionary = _lawyers[index]
	var seat: Vector3 = lawyer["seat"]
	var from_at := seat + Vector3(0.0, 0.0, 3.2)
	var book := lawyer["book"] as Node3D
	if book != null and geom != null:
		from_at = geom.to_local(book.global_position)
	var dest := from_at
	if String(lawyer["kind"]) == "attack" and body != null and geom != null:
		var targets: Array[Node3D] = [body]
		targets.append_array(_remote_actors())
		var toon := geom.to_local(targets[randi() % targets.size()].global_position)
		var flat := Vector3(toon.x - seat.x, toon.y - seat.y, 0.0)
		if flat.length() > 0.1:
			flat = flat.normalized() * 200.0
		dest = Vector3(seat.x + flat.x, seat.y + flat.y, seat.z + 1.3)
	else:
		var cup := _pan_cup("prosecutionPan")
		if cup != Vector3.INF and geom != null:
			dest = geom.to_local(cup)
		else:
			dest = Vector3(-11.4, 12.0, 19.0)
	lawyer["from"] = from_at
	lawyer["to"] = dest


func _place_gavels(count: int) -> void:
	# LawbotBossGavelPosHprs, LawbotBossGavelTimes, LawbotBossGavelHeadings.
	var seats: Array[Vector3] = [
		Vector3(35.0, 78.328, 0.0), Vector3(68.5, 78.328, 0.0), Vector3(47.0, -33.0, 0.0),
		Vector3(-50.0, -39.0, 0.0), Vector3(-9.0, -37.0, 0.0), Vector3(-9.0, 49.0, 0.0),
		Vector3(32.0, 0.0, 0.0), Vector3(33.0, 56.0, 0.0),
	]
	var headings: Array[float] = [-135.0, 135.0, 45.0, -45.0, 0.0, -180.0, 45.0, 135.0]
	var times: Array = [
		[0.2, 0.9, 0.6], [0.25, 1.0, 0.5], [1.0, 6.0, 0.5], [0.3, 3.0, 1.0],
		[0.26, 0.9, 0.45], [0.24, 1.1, 0.65], [0.27, 1.2, 0.45], [0.25, 0.95, 0.5],
	]
	var sweeps: Array = [
		[0.0, -15.0, 4.0, -115.0, 5.0, 45.0],
		[0.0, -45.0, -4.0, -35.0, -45.0, -16.0, 32.0],
		[0.0, -8.0, 19.0, -7.0, 5.0, 23.0],
		[0.0, -4.0, 8.0, -16.0, 32.0, -45.0, 7.0, 7.0, -30.0, 19.0, -13.0, 25.0],
		[0.0, -45.0, -90.0, 45.0, 90.0],
		[0.0, -45.0, -90.0, 45.0, 90.0],
		[0.0, -45.0, 45.0],
		[0.0, -45.0, 45.0],
	]
	var used := mini(count, seats.size())
	for index in used:
		var node := _model_or_box("res://assets/cog_hq/lawbot_gavel.glb", seats[index], "Gavel%d" % index, Color(0.7, 0.1, 0.1), Vector3(1.2, 4.0, 1.2))
		node.scale = Vector3(3.0, 3.0, 3.0)
		_gavels.append({
			"node": node,
			"heading": headings[index],
			"down": float(times[index][0]),
			"up": float(times[index][1]),
			"stay": float(times[index][2]),
			"sweep": sweeps[index],
			"step": 0,
			"phase": "down",
			"t": 0.0,
			"struck": false,
		})


func _tilt_scale(damage: float) -> void:
	# makeScaleReflectDamage. Winning tilt is 40 at 2700. Zero is level at 1350.
	var scale := _root.get_node_or_null("Scale") as Node3D
	if scale == null:
		return
	var beam := scale.find_child("scaleBeam", true, false) as Node3D
	if beam == null:
		return
	var tilt := (damage - 1350.0) / 1350.0 * 40.0
	beam.rotation.x = deg_to_rad(tilt)
	var defense_pan := scale.find_child("defensePan", true, false) as Node3D
	var prosecution_pan := scale.find_child("prosecutionPan", true, false) as Node3D
	if defense_pan != null:
		defense_pan.rotation.x = deg_to_rad(-tilt)
	if prosecution_pan != null:
		prosecution_pan.rotation.x = deg_to_rad(-tilt)


func _swing_gavels(delta: float, body: CharacterBody3D) -> void:
	for gavel in _gavels:
		var node := gavel["node"] as Node3D
		var sweep: Array = gavel["sweep"]
		if node == null or sweep.is_empty():
			continue
		var step := int(gavel["step"]) % sweep.size()
		var nxt := (step + 1) % sweep.size()
		var base := float(gavel["heading"])
		var here := base + float(sweep[step])
		var there := base + float(sweep[nxt])
		var phase := String(gavel["phase"])
		var span := float(gavel[phase])
		gavel["t"] = float(gavel["t"]) + delta
		var along := clampf(float(gavel["t"]) / maxf(span, 0.05), 0.0, 1.0)
		var pitch := -80.0
		var heading := here
		if phase == "down":
			pitch = lerpf(0.0, -80.0, along)
		elif phase == "up":
			pitch = lerpf(-80.0, 0.0, along)
			heading = lerpf(here, there, along)
		node.basis = _panda_hpr(heading, pitch, 0.0).scaled(Vector3(3.0, 3.0, 3.0))
		if phase == "stay" and not bool(gavel["struck"]):
			var chest := body.global_position + Vector3(0.0, 1.2, 0.0)
			var head := _exact_child(node, "top1")
			var grip := _exact_child(node, "handle")
			var stomp := head != null and head.global_position.distance_to(chest) < 4.5
			var graze := grip != null and grip.global_position.distance_to(chest) < 3.2
			if stomp or graze:
				gavel["struck"] = true
				_boss.call("note_gavel", stomp)
		if not _cj_driving() and ToonNet.networked():
			continue
		if float(gavel["t"]) < span:
			continue
		gavel["t"] = 0.0
		gavel["struck"] = false
		if phase == "down":
			gavel["phase"] = "stay"
			_sfx("res://assets/cog_hq/audio/LB_gavel.ogg")
		elif phase == "stay":
			gavel["phase"] = "up"
		else:
			gavel["phase"] = "down"
			gavel["step"] = nxt


func _tick_banquet(delta: float, body: CharacterBody3D) -> void:
	_boss.call("tick_banquet", delta)
	if String(_boss.call("current_phase")) != "banquet":
		return
	_tick_belt(delta, body, false)
	_follow_plate(body)
	_publish_ceo_field(delta)
	var state: Dictionary = _boss.call("world_state")
	var rows: Array = state.get("diners", [])
	for slot in _diners.size():
		var diner: Dictionary = _diners[slot]
		var index := int(diner.get("index", -1))
		if index < 0 or index >= rows.size() or not (rows[index] is Dictionary):
			continue
		var row: Dictionary = rows[index]
		var status := String(row.get("status", ""))
		var node := diner.get("node") as Node3D
		_pose_diner(diner, row, delta)
		_diners[slot] = diner
		var glow := status == "hungry" or status == "angry"
		if _carry and glow and node != null and _near(body, node.global_position, 2.2):
			_carry = false
			_boss.call("serve_seat", index)
	var carrying := "carrying a plate" if _carry else "empty handed"
	_boss.call("paint_world", "Banquet %s. Grab a can, then serve a hungry cog." % carrying)


func _tick_seltzer(delta: float, body: CharacterBody3D) -> void:
	_tick_chest(delta)
	_tick_belt(delta, body, true)
	_tick_balls(delta)
	_follow_ceo_state(delta)
	if not _KEYS.use_held():
		_station_arm = false
	_tick_fling(delta)
	_tick_hop(delta, body)
	if _golf:
		_tick_station(delta, body)
	elif _fling < 0.0 and _hop < 0.0:
		_mount_station(body)
	_tick_ceo_touch(delta, body)
	_tick_ceo_shots(delta, body)
	_tick_fore(delta)
	_advance_ceo_pose(delta)
	_tick_face(delta)
	_tick_water(delta)
	_tint_club()
	_tick_ceo_hurt(delta)
	_show_power(_golf and _spray > 0.0)
	_show_leave()
	_publish_seat(delta)
	_show_friend_stations()
	var charge := "Slow %d." % int(float((_boss.call("ceo_state") as Dictionary).get("speed", 0.0)))
	if _golf and _station == "bottle":
		charge = "Bottle %d." % int(round(_water_power(_spray) * 100.0))
	elif _golf and _station == "tee":
		charge = "Golf %d. %s" % [int(round(_ball_power(_spray))), charge]
	_boss.call("paint_world", charge)


func _tick_station(delta: float, body: CharacterBody3D) -> void:
	_tick_board(delta, body)
	_aim_station_camera(delta)
	if _squashed or _board_age < _board_span:
		_station_sound(false)
		return
	var fire := _KEYS.either("jump", KEY_CTRL)
	if _KEYS.use_held() and not _station_arm and not fire and _swing_age < 0.0:
		_step_off()
		return
	if _swing_age >= 0.0:
		_station_sound(false)
		return
	_aim_station(delta, 30.0 if _station == "bottle" else 20.0)
	if fire:
		if _cool <= 0.0:
			_spray += delta
	elif _spray > 0.0:
		if _station == "bottle":
			_fire_bottle(_water_power(_spray))
		else:
			_begin_swing(_ball_power(_spray))
		_spray = 0.0


func _station_sound(on: bool) -> void:
	if _move_player == null:
		if not on:
			return
		var path := "res://assets/audio/sfx/MG_cannon_adjust.ogg"
		if not ToonAudio.present(path):
			return
		_move_player = AudioStreamPlayer.new()
		_move_player.stream = load(path) as AudioStream
		add_child(_move_player)
	if on and not _move_player.playing:
		_move_player.play()
	elif not on and _move_player.playing:
		_move_player.stop()


## The bottle's camera is 50 back and 40 up. The golf ball's is right behind it.
func _aim_station_camera(delta: float) -> void:
	var node := _station_node()
	if node == null or _board_age < _board_span:
		return
	var first := _movie_cam == null or not is_instance_valid(_movie_cam)
	var was := get_viewport().get_camera_3d()
	_grab_camera()
	if _movie_cam == null:
		return
	if first and was != null:
		_movie_cam.global_transform = was.global_transform
		_movie_cam.fov = was.fov
		_station_view = 0.0
	_station_view = minf(_station_view + delta, 1.0)
	var ahead := _aim_vector(_tee_h)
	var base := Vector3(node.position.x, node.position.y, float(node.get_meta("up_at", node.position.z)))
	var spot := base - ahead * 50.0 + Vector3(0.0, 0.0, 40.0)
	var pitch := deg_to_rad(-21.0)
	if _station == "tee":
		spot = base - ahead * 10.0 + Vector3(0.0, 0.0, 3.0)
		pitch = 0.0
	var look := spot + ahead * cos(pitch) + Vector3(0.0, 0.0, sin(pitch))
	var goal := Transform3D(Basis.IDENTITY, _root.to_global(spot)).looking_at(_root.to_global(look), Vector3.UP)
	var blend := 1.0 if _station_view >= 1.0 or _station == "tee" else clampf(delta * 6.0, 0.0, 1.0)
	_movie_cam.global_transform = _movie_cam.global_transform.interpolate_with(goal, blend)
	_movie_cam.fov = lerpf(_movie_cam.fov, 57.0, blend)


func _tick_ceo_hurt(delta: float) -> void:
	if _ceo_hurt <= 0.0:
		return
	_ceo_hurt -= delta
	var ceo := _root.get_node_or_null("CEO") as Node3D
	var torso := _ceo_torso(ceo) if ceo != null else null
	if torso != null:
		_tint_meshes(torso, Color(1.0, 0.45, 0.45) if _ceo_hurt > 0.0 else Color.WHITE)


## makeToonReleaseInterval. A jump down to ten behind the bottle.
func _tick_hop(delta: float, body: CharacterBody3D) -> void:
	if _hop < 0.0:
		return
	_hop += delta
	var actor := _toon_actor(body)
	if actor != null:
		actor.pose_action("jump", _hop)
	var along := clampf((_hop - 0.43) / 0.9, 0.0, 1.0)
	body.velocity = Vector3.ZERO
	body.global_position = _hop_from.lerp(_hop_to, along) + Vector3.UP * sin(along * PI) * 3.0
	if along < 1.0:
		return
	_hop = -1.0
	if actor != null:
		actor.release_pose()
	_free_toon()


## The other toons' bottles, squirts and golf balls.
func _show_friend_stations() -> void:
	if not ToonNet.networked():
		return
	for channel in ToonNet.channels("ceo-seat:"):
		var row := ToonNet.latest(channel)
		var peer := int(row.get("peer", 0))
		if peer <= 0 or peer == ToonNet.peer_id() or not _TRIPS.boss_peers().has(peer):
			continue
		var station := String(row.get("station", ""))
		var node: Node3D = null
		if station == "bottle":
			node = _bottle_on(int(row.get("table", -1)))
		elif station == "tee":
			node = _root.get_node_or_null("GolfTee%d" % int(row.get("index", -1))) as Node3D
		if node == null or not bool(row.get("ok", false)):
			continue
		_turn_station(node, float(row.get("h", 0.0)))
		var shot: Dictionary = row.get("shot", {})
		var count := int(shot.get("n", 0))
		var known := int(_friend_shots.get(peer, -1))
		_friend_shots[peer] = count
		if known < 0 or count == known or count == 0:
			continue
		var from := Vector3(float(shot.get("x", 0.0)), float(shot.get("y", 0.0)), float(shot.get("z", 0.0)))
		var the_aim := float(shot.get("h", 0.0))
		if String(shot.get("kind", "")) == "ball":
			_launch_ball(from, the_aim, float(shot.get("power", 0.0)), false)
		else:
			_show_spray(_root.to_global(from), _root.to_global(from + _aim_vector(the_aim) * float(shot.get("reach", 1.0))))
			_sfx("res://assets/audio/battle/SA_watercooler_spray_only.ogg")


func _turn_station(node: Node3D, heading: float) -> void:
	if not node.has_meta("rest_turn"):
		node.set_meta("rest_turn", node.basis.orthonormalized())
	var size := node.scale
	node.basis = Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(heading)) * (node.get_meta("rest_turn") as Basis)
	node.scale = size
	node.set_meta("aim", heading)


func _begin(boss: Node) -> void:
	shutdown()
	_boss = boss
	_clock = 0.0
	_cool = 0.4
	_pies.clear()
	_shots.clear()
	_safes.clear()
	_goons.clear()
	_treasures.clear()
	_chairs.clear()
	_lawyers.clear()
	_gavels.clear()
	_flying = false
	_cannon_pad = null
	_crane = -1
	_held = -1
	_cannon = false
	_carry = false
	_food.clear()
	_diners.clear()
	_balls.clear()
	_station_index = -1
	_station_table = -1
	_station_arm = false
	_face_return = -1.0
	_ceo_left_u = 0.0
	_ceo_right_u = 0.0
	_ceo_left_mat = null
	_ceo_right_mat = null
	_over_one = false
	_over_two = false
	_ceo_shots.clear()
	_ceo_clip = ""
	_ceo_time = 0.0
	_ceo_next = ""
	_ceo_raised = false
	_ceo_banks.clear()
	_ceo_rates.clear()
	_ceo_frames.clear()
	_gil_job = ""
	_door_span = 0.0
	_face_span = 0.0
	_hide_putter()
	for spray in _water:
		var mesh := spray.get("mesh") as Node
		if mesh != null:
			mesh.queue_free()
	_water.clear()
	_epilogue_on = false
	_strip_at = -1.0
	_eyes_back = -1.0
	_release_slip()
	_threat_dusted = false
	_golf = false
	_ceo_moving = false
	_ceo_heading = 0.0
	_ceo_flats.clear()
	_squashed = false
	_seat_rest = 0.0
	_seat_sent = ""
	_hop = -1.0
	_fling = -1.0
	_fore_phase = 0
	_fore_safe = 0.0
	_spin_span = 0.0
	_face_now = 0.0
	_ceo_shot = {}
	_ceo_shot_n = randi() % 1000
	_friend_shots.clear()
	_attack_left = 0.0
	var body := _body()
	_origin = body.global_position if body != null else Vector3.ZERO
	if body != null:
		_forward = -body.global_transform.basis.z
		_forward.y = 0.0
		if _forward.length_squared() < 0.01:
			_forward = Vector3(0, 0, -1)
		_forward = _forward.normalized()
		_right = _forward.cross(Vector3.UP).normalized()
	var host := boss.get_parent()
	_root = Node3D.new()
	_root.name = "BossRound"
	var room := _round_room()
	if room != null:
		room.add_child(_root)
	elif host != null:
		host.add_child(_root)


func _hold_pie(delta: float, body: CharacterBody3D, pies: int) -> void:
	# LocalToon.presentPie / tossPie. Delete or the mouse winds the throw.
	# Walking or jumping puts the pie away.
	var actor := _local_toon()
	if _pie_toss >= 0.0:
		_advance_toss(delta, actor)
		return
	var down := _KEYS.throw_held()
	if _pie_age < 0.0:
		if not down or _pressed or _cool > 0.0 or pies <= 0 or actor == null:
			return
		if _moving(body):
			return
		_pie_age = 0.0
		_pie_power = 0.0
		_pie_whoosh = false
		_show_held_pie(actor)
		_show_pie_power(true, 0.0)
		return
	if _moving(body) or actor == null:
		_drop_pie()
		return
	if not down:
		_pie_power = _pie_power_of(_pie_age)
		_pie_toss = 0.0
		_show_pie_power(true, _pie_power)
		return
	_pie_age += delta
	_pie_power = _pie_power_of(_pie_age)
	_pose_present(actor)
	_grow_pie()
	_show_pie_power(true, _pie_power)


func _advance_toss(delta: float, actor: Node) -> void:
	_pie_toss += delta
	if actor != null and actor.has_method("pose_action"):
		actor.call("pose_action", "throw", 48.0 / 24.0 + _pie_toss)
	if not _pie_whoosh and _pie_toss >= 14.0 / 24.0:
		_pie_whoosh = true
		_sfx("res://assets/audio/battle/AA_pie_throw_only.ogg")
	if _pie_node != null and _pie_toss >= 16.0 / 24.0:
		_release_pie(actor)
	var length := 0.0
	if actor != null and actor.has_method("action_length"):
		length = float(actor.call("action_length", "throw"))
	var toss_end := length - 48.0 / 24.0
	if toss_end < 0.7:
		toss_end = 0.8
	if _pie_toss >= toss_end:
		if actor != null and actor.has_method("release_pose"):
			actor.call("release_pose")
		_pie_toss = -1.0
		_pie_age = -1.0
		_show_pie_power(false, 0.0)
		_cool = 0.2


func _release_pie(actor: Node) -> void:
	if _pie_node == null or not is_instance_valid(_pie_node):
		_pie_node = null
		return
	var evidence := _mode == "evidence"
	if _boss == null or not bool(_boss.call("throw_evidence" if evidence else "take_pie")):
		_pie_node.queue_free()
		_pie_node = null
		return
	var share := _pie_power / 100.0
	var dist := 100.0 - 70.0 * share
	var time := 1.0 + 0.5 * share
	var speed := dist / time
	var lift := 16.0 * time
	var basis := Basis.IDENTITY
	if actor is Node3D:
		basis = (actor as Node3D).global_transform.basis
	var forward := basis.y
	var up := basis.z
	if forward.length_squared() > 0.01:
		forward = forward.normalized()
	if up.length_squared() > 0.01:
		up = up.normalized()
	var vel := forward * speed + up * lift
	var at := _pie_node.global_position
	var host: Node = self
	if _root != null:
		host = _root
	_pie_node.reparent(host)
	_pie_node.global_position = at
	# getTossPieInterval leaves a copy at HPR (89.42, -10.56, 87.94) in the
	# toon's frame. The wrist pose at the release frame turns the disc edge-on.
	var facing := Basis.IDENTITY
	if actor is Node3D:
		facing = (actor as Node3D).global_basis
	_aim_toss(_pie_node, facing)
	if evidence:
		_threw = true
		_hint = ""
	var rows := _shots if evidence else _pies
	rows.append({
		"at": at,
		"vel": vel,
		"prev": at,
		"done": false,
		"kind": "evidence" if evidence else "pie",
		"mesh": _pie_node,
		"grav": 32.0,
		"life": 3.0,
		"own": true,
		"splat": false,
		"code": 0,
	})
	if ToonNet.networked() and not evidence:
		ToonNet.vp_throw(at, forward, up, _pie_power)
	_pie_node = null


func _show_held_pie(actor: Node) -> void:
	_drop_held_mesh()
	var the_wrap := Node3D.new()
	the_wrap.name = "HeldPie"
	if _mode == "evidence":
		_attach_book(the_wrap)
	else:
		_attach_fruit_pie(the_wrap)
	var joint := actor.find_child("def_joint_right_hold", true, false) as Node3D
	if joint != null:
		joint.add_child(the_wrap)
		the_wrap.transform = Transform3D.IDENTITY
	else:
		actor.add_child(the_wrap)
		the_wrap.position = Vector3(0.52, 0.97, 2.24)
	the_wrap.scale = Vector3(0.01, 0.01, 0.01)
	_pie_node = the_wrap
	_pose_present(actor)


func _pose_present(actor: Node) -> void:
	if actor == null or not actor.has_method("pose_action"):
		return
	var present := 31.0 / 24.0
	var frame := _pie_age * 24.0
	if _pie_age > present:
		var local := fmod(_pie_age - present, 32.0 / 24.0)
		if local < 16.0 / 24.0:
			frame = 32.0 + local * 24.0
		else:
			frame = 47.0 - (local - 16.0 / 24.0) * 24.0
	actor.call("pose_action", "throw", frame / 24.0)


func _grow_pie() -> void:
	if _pie_node == null or not is_instance_valid(_pie_node):
		return
	var scale := lerpf(0.01, 0.75, clampf(_pie_age, 0.0, 1.0))
	_pie_node.scale = Vector3(scale, scale, scale)


## The exported fruit pie already carries the tart's 0.75 scale. The wrapper
## is what grows to that size, so the mesh itself stays at 1.
func _attach_fruit_pie(the_wrap: Node3D) -> void:
	var packed := load("res://assets/battle/props/fruitpie.glb") as PackedScene
	if packed == null:
		return
	var pie := packed.instantiate() as Node3D
	if pie == null:
		return
	pie.scale = Vector3.ONE
	the_wrap.add_child(pie)


func _attach_book(the_wrap: Node3D) -> void:
	var packed := load("res://assets/cog_hq/lawbook.glb") as PackedScene
	if packed == null:
		return
	var book := packed.instantiate() as Node3D
	book.scale = Vector3(0.6, 0.6, 0.6)
	the_wrap.add_child(book)


## getTossPieInterval. Heading, pitch, then roll, in the toon's frame.
func _aim_toss(pie: Node3D, facing: Basis) -> void:
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(89.42))
	var tilt := Quaternion(Vector3(1, 0, 0), deg_to_rad(-10.56))
	var twist := Quaternion(Vector3(0, 1, 0), deg_to_rad(87.94))
	pie.global_basis = facing.orthonormalized() * Basis(turn * tilt * twist)
	pie.scale = Vector3(0.75, 0.75, 0.75)


func _pie_power_of(elapsed: float) -> float:
	# piePowerSpeed 0.2, piePowerExponent 0.75. The bar runs up and back down.
	var t := maxf(elapsed, 0.0) / 0.2
	t = pow(t, 0.75)
	var power := int(t * 100.0) % 200
	if power > 100:
		power = 200 - power
	return float(power)


func _moving(body: CharacterBody3D) -> bool:
	if body.velocity.y > 1.0:
		return true
	return Vector2(body.velocity.x, body.velocity.z).length() > 0.75


func _local_toon() -> Node:
	var body := _body()
	if body == null:
		return null
	if body.has_method("pose_action"):
		return body
	for node in body.get_children():
		if node.has_method("pose_action") and not node.has_meta("peer"):
			return node
	return null


func _drop_pie() -> void:
	_drop_held_mesh()
	var actor := _local_toon()
	if actor != null and actor.has_method("release_pose") and (_pie_age >= 0.0 or _pie_toss >= 0.0):
		actor.call("release_pose")
	_pie_age = -1.0
	_pie_toss = -1.0
	_pie_whoosh = false
	_show_pie_power(false, 0.0)


func _drop_held_mesh() -> void:
	if _pie_node != null and is_instance_valid(_pie_node):
		_pie_node.queue_free()
	_pie_node = null


func _retire_pie(shot: Dictionary) -> void:
	if str(shot.get("kind", "")) != "pie" or bool(shot.get("splat", false)):
		return
	shot["splat"] = true
	if bool(shot.get("landed", false)):
		var at: Vector3 = shot["at"]
		_show_splat(at, int(shot.get("code", 2)))
	var mesh := shot.get("mesh") as Node3D
	if mesh != null and is_instance_valid(mesh):
		mesh.queue_free()
	shot["mesh"] = null


func _show_pie_power(showing: bool, amount: float) -> void:
	if not showing:
		if _pie_meter != null:
			_pie_meter.visible = false
		return
	_ensure_pie_meter()
	if _pie_meter == null or _pie_fill == null:
		return
	var view := get_viewport().get_visible_rect().size
	# makePiePowerMeter: frame (-0.2, 0.2, -0.03, 0.03), sunken border 0.005, at z 0.8.
	# It sits a little lower than that, to stay clear of the health bar and the banner.
	ToonGui.place(_pie_meter, view, 0.0, 0.8, 0.4, 0.06)
	_seat_pie_meter()
	var bevel := 0.005 * view.y * 0.5
	var width := _pie_meter.size.x
	var height := _pie_meter.size.y
	_pie_well.position = Vector2.ZERO
	_pie_well.size = Vector2(width, height)
	# Sunken relief: dark along the top and left, light along the bottom and right.
	_pie_top.position = Vector2.ZERO
	_pie_top.size = Vector2(width, bevel)
	_pie_left.position = Vector2(0.0, bevel)
	_pie_left.size = Vector2(bevel, maxf(height - bevel, 0.0))
	_pie_bottom.position = Vector2(bevel, height - bevel)
	_pie_bottom.size = Vector2(maxf(width - bevel, 0.0), bevel)
	_pie_right.position = Vector2(width - bevel, 0.0)
	_pie_right.size = Vector2(bevel, maxf(height - bevel, 0.0))
	var inner_w := maxf(width - bevel * 2.0, 0.0)
	var inner_h := maxf(height - bevel * 2.0, 0.0)
	_pie_fill.position = Vector2(bevel, bevel)
	_pie_fill.size = Vector2(inner_w * clampf(amount, 0.0, 100.0) / 100.0, inner_h)
	_pie_meter.visible = true


func _seat_pie_meter() -> void:
	if _pie_meter == null:
		return
	_pie_meter.position.y = _under_count()


func _ensure_pie_meter() -> void:
	if _pie_meter != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 31
	add_child(layer)
	_pie_meter = Control.new()
	_pie_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pie_meter.visible = false
	layer.add_child(_pie_meter)
	_pie_well = _pie_swatch(Color(0.8, 0.8, 0.8))
	_pie_top = _pie_swatch(Color(0.4, 0.4, 0.4))
	_pie_left = _pie_swatch(Color(0.4, 0.4, 0.4))
	_pie_bottom = _pie_swatch(Color(1, 1, 1))
	_pie_right = _pie_swatch(Color(1, 1, 1))
	_pie_fill = _pie_swatch(Color(0.4, 0.6, 1.0))


func _pie_swatch(color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pie_meter.add_child(rect)
	return rect


func _touch_pie(a: Vector3, b: Vector3) -> int:
	# Insides polygons live on the axle. The chest tube and the back shield live
	# on the pelvis. The joints keep the original's axes, so his front is their
	# -Y and the chest tube is on that side. The pie's own sphere has radius 1, so the tubes use 4.5.
	_touch_peer = 0
	var axle := _vp_joint("joint_axle")
	var pelvis := _vp_joint("joint_pelvis")
	if axle == null or pelvis == null:
		return 0
	var slump := _vp_slump(pelvis)
	for step in 9:
		var world := a.lerp(b, float(step) / 8.0)
		var peer := _hit_toon(world)
		if peer > 0:
			_touch_peer = peer
			return 3
		# The panel's closed pose is the opening. Shut, a pie there is armor.
		# Open, that same gap is BossInsides: it stuns him. The swung panel is
		# out of the way, and the chest behind the gap must not count first.
		var front := _on_closed_door("DoorFront", world, Vector3(5, -4, 0.32), Vector3(0, -4, 0), Vector3(0, 4, 0), Vector3(5, 4, 0.32))
		if front:
			return 4 if _door_front else 2
		var rear := _on_closed_door("DoorRear", world, Vector3(-5, 4, 0.84), Vector3(0, 4, 0), Vector3(0, -4, 0), Vector3(-5, -4, 0.84))
		if rear:
			return 4 if _door_rear else 2
		var hip := pelvis.global_transform.affine_inverse() * world - slump
		if _on_tube(hip, Vector3(0, -1, 4), Vector3(0, -1, 9), 4.5):
			return 1
		var leg := axle.global_transform.affine_inverse() * world
		if _on_rect(leg, -2.0, -4.0, 4.0, 0.5, 5.0):
			return 4 if _door_front else 2
		if _on_rect(leg, 2.0, -4.0, 4.0, 0.5, 5.0):
			return 4 if _door_rear else 2
		if _on_tube(hip, Vector3(0, 1, 4), Vector3(0, 1, 7), 4.5):
			return 2
		if _on_gear(hip):
			return 2
	return 0


## The clips move his body in the meshes and leave the joints where they stand.
## Down and dizzy he is over four units lower, and the pie zones have to follow.
## The big gear at his waist sits one above the pelvis when he is up.
func _vp_slump(pelvis: Node3D) -> Vector3:
	var waist := pelvis.find_child("joint_pelvis2", true, false)
	if waist == null:
		return Vector3.ZERO
	for child in waist.get_children():
		var mesh := child as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var middle := mesh.global_transform * mesh.get_aabb().get_center()
		return pelvis.global_transform.affine_inverse() * middle - Vector3(0.0, 0.0, 1.0)
	return Vector3.ZERO


func _vp_joint(joint_name: String) -> Node3D:
	var vp := _existing_vp()
	if vp == null:
		return null
	return vp.find_child(joint_name, true, false) as Node3D


func _on_rect(local: Vector3, plane_y: float, x0: float, x1: float, z0: float, z1: float) -> bool:
	var closest := Vector3(clampf(local.x, x0, x1), plane_y, clampf(local.z, z0, z1))
	return local.distance_to(closest) <= 1.0


func _on_tube(local: Vector3, a: Vector3, b: Vector3, radius: float) -> bool:
	var span := b - a
	var length := span.length_squared()
	var along := 0.0
	if length > 0.0001:
		along = clampf((local - a).dot(span) / length, 0.0, 1.0)
	return local.distance_to(a + span * along) <= radius


func _on_closed_door(hinge_name: String, world: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> bool:
	var hinge := _vp_joint(hinge_name)
	if hinge == null:
		return false
	var parent := hinge.get_parent() as Node3D
	if parent == null:
		return false
	if not _door_closed.has(hinge_name):
		_door_closed[hinge_name] = hinge.quaternion
	var closed: Quaternion = _door_closed[hinge_name]
	var placed := parent.global_transform * Transform3D(Basis(closed), hinge.position)
	var local := placed.affine_inverse() * world
	return _on_tri(local, a, b, c) or _on_tri(local, a, c, d)


func _on_tri(point: Vector3, a: Vector3, b: Vector3, c: Vector3) -> bool:
	var normal := (b - a).cross(c - a)
	var area := normal.length()
	if area < 0.0001:
		return false
	var unit := normal / area
	if absf((point - a).dot(unit)) > 1.0:
		return false
	var flat := point - unit * (point - a).dot(unit)
	var edge_ab := b - a
	var edge_ac := c - a
	var from_a := flat - a
	var ab_ab := edge_ab.dot(edge_ab)
	var ab_ac := edge_ab.dot(edge_ac)
	var ac_ac := edge_ac.dot(edge_ac)
	var a_point := from_a.dot(edge_ab)
	var c_point := from_a.dot(edge_ac)
	var denom := ab_ab * ac_ac - ab_ac * ab_ac
	if absf(denom) < 0.0001:
		return false
	var along_b := (ac_ac * a_point - ab_ac * c_point) / denom
	var along_c := (ab_ab * c_point - ab_ac * a_point) / denom
	var along_a := 1.0 - along_b - along_c
	return along_a >= -0.05 and along_b >= -0.05 and along_c >= -0.05


func _on_gear(local: Vector3) -> bool:
	# bossCog-gearCollide on the pelvis at z 0.8. A solid disk, radius 6.84,
	# from z -0.96 to 0.96 in the disk's own space. The pie sphere adds 1.
	var flat := Vector2(local.x, local.y)
	var radial := flat.length()
	var clamped_r := minf(radial, 6.84)
	var clamped_z := clampf(local.z, -0.16, 1.76)
	var dir := Vector2.ZERO
	if radial > 0.0001:
		dir = flat / radial
	return local.distance_to(Vector3(dir.x * clamped_r, dir.y * clamped_r, clamped_z)) <= 1.0


func _show_splat(at: Vector3, code: int) -> void:
	var the_wrap := Node3D.new()
	the_wrap.name = "PieSplat"
	var packed := load("res://assets/battle/props/splat.glb") as PackedScene
	if packed != null:
		the_wrap.add_child(packed.instantiate())
	var host: Node = (_root as Node) if _root != null else (self as Node)
	host.add_child(the_wrap)
	the_wrap.global_position = at
	the_wrap.scale = Vector3(0.7, 0.7, 0.7)
	if code == 2:
		for child in the_wrap.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.8, 0.8, 0.8)
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.material_override = mat
	_splats.append({"node": the_wrap, "age": 0.0})
	_sfx("res://assets/audio/battle/AA_wholepie_only.ogg")


func _tick_splats(delta: float) -> void:
	var keep: Array[Dictionary] = []
	var camera := _camera()
	for splat in _splats:
		var node := splat.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var age := float(splat.get("age", 0.0)) + delta
		splat["age"] = age
		if camera != null and node.global_position.distance_squared_to(camera.global_position) > 0.04:
			node.look_at(camera.global_position, Vector3.UP)
		var player := _splat_player()
		if player != null:
			player._pose_prop(node, "splat", age)
		var life := 10.0 / 24.0
		if node.has_meta("prop_bank"):
			var raw: Variant = node.get_meta("prop_bank")
			if raw is Dictionary:
				var frames := int((raw as Dictionary).get("frames", 10))
				if frames > 1:
					life = float(frames) / 24.0
		if age >= life:
			node.queue_free()
			continue
		keep.append(splat)
	_splats = keep


func _clear_splats() -> void:
	for splat in _splats:
		var node := splat.get("node") as Node3D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_splats.clear()


func fling_toon(area: bool) -> void:
	# doZapToon. A gear or the front swing slides you back. The jump plays
	# slip-forward and leaves you where you are if you did not leave the ground.
	_drop_pie()
	if _mode == "cfo" and _crane >= 0:
		_leave_crane()
	_fling = 0.0
	_fling_area = area
	var body := _body()
	var actor := _local_toon()
	if body != null:
		_fling_from = body.global_position
		var back := Vector3.ZERO
		if not area and (_mode == "vp" or _mode == "cfo" or _mode == "seltzer"):
			# zapLocalToon turns the toon to face him first, then slides them back.
			back = body.global_position - _boss_pos
			back.y = 0.0
			back = back.normalized() if back.length_squared() > 0.01 else _vp_forward
			var host := _boss.get_parent()
			var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
			if toon != null and toon.has_method("visit_friend"):
				toon.call("visit_friend", body.global_position, rad_to_deg(atan2(back.x, back.z)))
		elif actor is Node3D:
			back = -((actor as Node3D).global_transform.basis.y)
			back.y = 0.0
			if back.length_squared() > 0.01:
				back = back.normalized()
		_fling_to = _fling_from + back * 5.0
		if not area:
			var wall: Variant = _pie_wall(_fling_from + Vector3(0.0, 1.5, 0.0), _fling_to + Vector3(0.0, 1.5, 0.0) + back * 1.4, body)
			if wall is Vector3:
				var clear := Vector2((wall as Vector3).x - _fling_from.x, (wall as Vector3).z - _fling_from.z).length()
				_fling_to = _fling_from + back * maxf(clear - 1.4, 0.0)
	_lock_toon()
	process_priority = 20 if area else 0
	if actor != null and actor.has_method("pose_action"):
		actor.call("pose_action", "slip-forward" if area else "slip-backward", 0.0)


func _tick_fling(delta: float) -> void:
	if _fling < 0.0:
		return
	_fling += delta
	var actor := _local_toon()
	var clip := "slip-forward" if _fling_area else "slip-backward"
	if actor != null and actor.has_method("pose_action"):
		actor.call("pose_action", clip, _fling)
	var body := _body()
	if body != null and not _fling_area:
		var next := _fling_from.lerp(_fling_to, clampf(_fling / 0.5, 0.0, 1.0))
		next.y = body.global_position.y
		if _mode == "vp":
			var ground: Variant = _pie_wall(next + Vector3(0.0, 3.0, 0.0), next + Vector3(0.0, -6.0, 0.0), body)
			if ground is Vector3:
				next.y = (ground as Vector3).y
		elif _mode == "seltzer":
			# Off a table. The hall's floor is flat.
			next.y = maxf(_root.global_position.y, _fling_from.y - 16.0 * _fling * _fling)
		body.global_position = next
	if _fling_area:
		_shake_camera()
	# The original holds the toon for the whole fall. The other bosses let go early.
	var span := 0.7
	if (_mode == "vp" or _mode == "cfo" or _mode == "seltzer") and actor != null and actor.has_method("action_length"):
		span = maxf(float(actor.call("action_length", clip)), 0.7)
	if _fling < span:
		return
	if actor != null and actor.has_method("release_pose"):
		actor.call("release_pose")
	_free_toon()
	_fling = -1.0
	process_priority = 0


func _shake_camera() -> void:
	# doZapToon sets the camera Z to 1, then -2, then 1, a sixth of a second apart.
	# The playground writes the orbit first, so this bump is added after it.
	if _fling >= 0.45:
		return
	var camera := _camera()
	if camera == null:
		return
	var bump := 1.0
	if _fling >= 0.15 and _fling < 0.30:
		bump = -2.0
	camera.global_position.y += bump


func _splat_player() -> GagMovie:
	if _splat_movie != null and is_instance_valid(_splat_movie):
		return _splat_movie
	_splat_movie = GagMovie.new()
	return _splat_movie


func _show_remote_pies() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	var local := _local_toon()
	var live: Dictionary = {}
	for node in _TRIPS.others(host):
		if node == local or not node.has_meta("peer"):
			continue
		var actor := node as Node3D
		if actor == null or not actor.has_method("remote_anim"):
			continue
		if str(actor.call("remote_anim")) != "throw":
			continue
		var posed: Variant = actor.call("remote_pose_time")
		var pose := float(posed)
		if pose < 0.0 or pose >= 2.0:
			continue
		var peer := int(actor.get_meta("peer"))
		if peer == ToonNet.peer_id():
			continue
		live[peer] = true
		_hold_remote_pie(actor, peer, pose)
	var gone: Array = []
	for key in _hand_pies:
		if not live.has(key):
			gone.append(key)
	for key in gone:
		var pie := _hand_pies[key] as Node3D
		if pie != null and is_instance_valid(pie):
			pie.queue_free()
		_hand_pies.erase(key)


func _hold_remote_pie(actor: Node3D, peer: int, pose: float) -> void:
	var joint := actor.find_child("def_joint_right_hold", true, false) as Node3D
	if joint == null:
		return
	var pie: Node3D = null
	if _hand_pies.has(peer):
		pie = _hand_pies[peer] as Node3D
	if pie == null or not is_instance_valid(pie):
		pie = Node3D.new()
		pie.name = "RemotePie"
		_attach_fruit_pie(pie)
		joint.add_child(pie)
		pie.transform = Transform3D.IDENTITY
		_hand_pies[peer] = pie
	elif pie.get_parent() != joint:
		joint.add_child(pie)
		pie.transform = Transform3D.IDENTITY
	var scale := lerpf(0.01, 0.75, clampf(pose, 0.0, 1.0))
	pie.scale = Vector3(scale, scale, scale)


func _clear_hand_pies() -> void:
	for key in _hand_pies:
		var pie := _hand_pies[key] as Node3D
		if pie != null and is_instance_valid(pie):
			pie.queue_free()
	_hand_pies.clear()


func _show_vp_stars(dizzy: bool) -> void:
	var vp := _existing_vp()
	if vp == null:
		return
	if _vp_stars == null or not is_instance_valid(_vp_stars):
		_vp_stars = Node3D.new()
		_vp_stars.name = "VpStars"
		var head := vp.find_child("bossCog-head", true, false) as Node3D
		var neck: Node3D = null
		if head != null:
			neck = head.find_child("joint34", true, false) as Node3D
		if neck == null:
			neck = vp.find_child("joint34", true, false) as Node3D
		if neck == null:
			vp.add_child(_vp_stars)
		else:
			neck.add_child(_vp_stars)
			_vp_stars.position = Vector3(7.0, 0.0, 0.0)
		_vp_stars.transform.basis = Basis(Vector3(0.0, 1.0, 0.0), deg_to_rad(-90.0)).scaled(Vector3.ONE * 3.0)
		var packed := load("res://assets/cogs/bosses/stun.glb") as PackedScene
		if packed != null:
			_vp_stars.add_child(packed.instantiate())
	_vp_stars.visible = dizzy
	if dizzy:
		var pelvis := _vp_joint("joint_pelvis")
		if pelvis != null and _vp_stars.get_parent() != vp:
			_vp_stars.position = Vector3(7.0 + _vp_slump(pelvis).z, 0.0, 0.0)
		_pose_stun(_vp_stars)


func _clear_vp_stars() -> void:
	if _vp_stars != null and is_instance_valid(_vp_stars):
		_vp_stars.queue_free()
	_vp_stars = null


func _take_throws(rows: Variant) -> void:
	if not (rows is Array):
		return
	var mine := ToonNet.peer_id()
	for item in rows:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var seq := int(row.get("seq", 0))
		if seq <= 0 or _seen_throws.has(seq):
			continue
		_seen_throws[seq] = true
		if int(row.get("peer", 0)) == mine:
			continue
		_spawn_seen_pie(row)


func _spawn_seen_pie(row: Dictionary) -> void:
	var age := float(row.get("age", 0.0))
	var share := float(row.get("power", 0.0)) / 100.0
	var dist := 100.0 - 70.0 * share
	var time := 1.0 + 0.5 * share
	var forward := Vector3(float(row.get("fx", 0.0)), float(row.get("fy", 0.0)), float(row.get("fz", 0.0)))
	var up := Vector3(float(row.get("ux", 0.0)), float(row.get("uy", 1.0)), float(row.get("uz", 0.0)))
	if forward.length_squared() < 0.01:
		return
	forward = forward.normalized()
	if up.length_squared() > 0.01:
		up = up.normalized()
	var vel := forward * (dist / time) + up * (16.0 * time)
	var at := Vector3(float(row.get("x", 0.0)), float(row.get("y", 0.0)), float(row.get("z", 0.0)))
	at += vel * age + Vector3(0.0, -16.0 * age * age, 0.0)
	vel += Vector3(0.0, -32.0 * age, 0.0)
	if at.y < -40.0 or age >= 3.0:
		return
	var the_wrap := Node3D.new()
	the_wrap.name = "SeenPie"
	_attach_fruit_pie(the_wrap)
	var host: Node = (_root as Node) if _root != null else (self as Node)
	host.add_child(the_wrap)
	the_wrap.global_position = at
	var side := forward.cross(up)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	var lifted := side.cross(forward)
	if lifted.length_squared() < 0.0001:
		lifted = Vector3.UP
	_aim_toss(the_wrap, Basis(side, forward, lifted.normalized()))
	_pies.append({
		"at": at,
		"prev": at,
		"vel": vel,
		"done": false,
		"kind": "pie",
		"mesh": the_wrap,
		"grav": 32.0,
		"life": 3.0 - age,
		"own": false,
		"splat": false,
		"code": 0,
	})


func _launch(body: CharacterBody3D, speed: float, color: Color, kind: String) -> void:
	if _cool > 0.0:
		return
	var camera := _camera()
	var the_aim := -camera.global_basis.z if camera != null else _forward
	var book := Vector3(0.55, 0.12, 0.4) if kind == "evidence" else Vector3(0.35, 0.35, 0.35)
	var mesh := _evidence_prop(body.global_position + Vector3(0, 1.4, 0)) if kind == "evidence" else _box(body.global_position + Vector3(0, 1.4, 0), color, book, "Shot%d" % (_pies.size() + _shots.size()))
	var shot := {"at": body.global_position + Vector3(0, 1.4, 0), "vel": the_aim.normalized() * speed + Vector3(0, 4.0, 0), "done": false, "kind": kind, "mesh": mesh}
	if kind == "pie":
		_pies.append(shot)
	else:
		_shots.append(shot)
	_cool = 0.35


func _fly(rows: Array[Dictionary], delta: float) -> void:
	for shot in rows:
		if bool(shot["done"]):
			_retire_pie(shot)
			continue
		var vel: Vector3 = shot["vel"]
		vel.y -= float(shot.get("grav", 18.0)) * delta
		shot["vel"] = vel
		var prev: Vector3 = shot["at"]
		shot["prev"] = prev
		shot["at"] = prev + vel * delta
		if shot.has("life"):
			shot["life"] = float(shot["life"]) - delta
			if float(shot["life"]) <= 0.0:
				shot["done"] = true
		var mesh := shot.get("mesh") as Node3D
		if mesh != null and is_instance_valid(mesh):
			mesh.global_position = shot["at"]
		# The VP is pushed down into the pit, where the floor is below zero.
		if shot["at"].y < (-40.0 if _mode == "vp" else 0.2):
			shot["done"] = true
			shot["landed"] = true
			if int(shot.get("code", 0)) == 0:
				shot["code"] = 2
		if bool(shot["done"]):
			_retire_pie(shot)


## The sniffer. A sphere of six, ten under the magnet, against the sphere of four
## around the middle of a safe or a goon. The corner safes stand right at the
## edge of that, so it pulls from two further than the original.
func _sniff() -> void:
	var nose := _magnet + _hang_of(_crane) * 10.0
	var best := -1
	var best_d := 12.0
	for index in _safes.size():
		var safe: Dictionary = _safes[index]
		if bool(safe.get("stash", false)) or index == _helmet_was or not _other_holds_safe(index).is_empty():
			continue
		if bool(safe.get("own", false)) and not bool(safe.get("ground", false)):
			continue
		var gap := nose.distance_to((safe["at"] as Vector3) + Vector3(0.0, 4.0, 0.0))
		if gap < best_d:
			best_d = gap
			best = index
	for index in _goons.size():
		var goon: Dictionary = _goons[index]
		if not bool(goon.get("live", true)) or not _other_holds_goon(index).is_empty():
			continue
		if bool(goon.get("own", false)) and not bool(goon.get("ground", false)):
			continue
		var gap := nose.distance_to((goon["at"] as Vector3) + Vector3(0.0, 4.0, 0.0))
		if gap < best_d:
			best_d = gap
			best = 100 + index
	if best < 0:
		return
	_held = best
	_wiggle = 0.0
	if best < 100:
		_begin_carry(_safes[best]["at"], true)
	else:
		var goon: Dictionary = _goons[best - 100]
		_release_goon_door(best - 100)
		var phase := String(goon.get("phase", "walk"))
		goon["limp"] = bool(goon.get("limp", false)) and phase in ["collapse", "hold", "recovery", "fly", "free"]
		goon["own"] = false
		goon["phase"] = "hold" if bool(goon["limp"]) else "walk"
		goon["clip_t"] = 0.0
		_goons[best - 100] = goon
		_begin_carry(goon["at"], false)
		if not bool(goon["limp"]):
			_wiggle = 2.0
			_wiggle_t = 0.0
			_sfx("res://assets/audio/battle/SA_finger_wag.ogg")
	_share_now()


func _share_now() -> void:
	_crane_send = 0.0
	_share_crane(true)


## dropObject. It leaves with half again the speed that the cable had.
func _release_held() -> void:
	if _held < 0 or _crane < 0:
		_held = -1
		return
	var at := _held_point()
	var vel := _link_v[2] * 1.5
	_finish_clank()
	_wiggle = 0.0
	var held := _held
	_held = -1
	var row: Dictionary = _goons[held - 100] if held >= 100 else _safes[held]
	row["at"] = at
	row["vx"] = vel.x
	row["vy"] = vel.y
	row["vz"] = vel.z
	row["dir"] = _drop_aim
	row["impact"] = 0.0
	row["struck"] = false
	row["ground"] = false
	row["own"] = true
	_drop_token = maxi(_drop_token + 1, Time.get_ticks_msec())
	_drop_left = 1.0
	_drop_row = {
		"drop": _drop_token,
		"drop_safe": -1 if held >= 100 else held,
		"drop_goon": held - 100 if held >= 100 else -1,
		"sx": at.x, "sy": at.y, "sz": at.z,
		"dx": vel.x, "dy": vel.y, "dz": vel.z,
	}
	if held >= 100:
		row["phase"] = "fly"
		row["carried"] = false
		_drop_row["limp"] = bool(row.get("limp", false))
		_goons[held - 100] = row
	else:
		row["fall"] = 1.0
		_safes[held] = row
	_share_now()


func _spawn_goons(delta: float) -> void:
	# enterBattleThree sends out one each way, and two seconds later another.
	# After that doNextGoon makes one every ten seconds, down to every two.
	_goon_left = maxf(_goon_left - delta, 0.0)
	if _goon_left > 0.0:
		return
	if _goon_stage < 2:
		_make_goon("DoorFront")
		_make_goon("DoorRear")
		_goon_left = 2.0 if _goon_stage == 0 else 10.0
		_goon_stage += 1
		return
	var state: Dictionary = _boss.call("world_state")
	if float(state.get("dizzy", 0.0)) <= 0.0:
		_make_goon("DoorFront" if randf() < 0.5 else "DoorRear")
	_goon_left = lerpf(10.0, 2.0, _cfo_along())


func _cfo_along() -> float:
	return clampf(maxf(float(_boss.call("world_state").get("hp", 0)) / 500.0, _clock / 1800.0), 0.0, 1.0)


## progressRandomValue. Mixed in the middle of the fight, and steady at each end.
func _cfo_chance(from: float, to: float) -> float:
	var along := _cfo_along()
	var spread := 0.2 * (1.0 - absf(along - 0.5) * 2.0)
	return lerpf(from, to, clampf(along + randf_range(-spread, spread), 0.0, 1.0))


func _make_goon(door: String) -> void:
	var index := -1
	for at in _goons.size():
		if not bool(_goons[at].get("live", true)):
			index = at
			break
	var late := _clock / 1800.0
	if index < 0:
		# getMaxGoons. Eight, and more once the half hour is up.
		var most := 8
		if late > 1.4:
			most = 16
		elif late > 1.0:
			most = 8 + clampi(ceili((late - 1.0) * 10.0), 1, 4)
		if _goons.size() >= most:
			return
		index = _goons.size()
		_add_field_goon()
	var goon: Dictionary = _goons[index]
	var strength := int(_cfo_chance(5.0, 25.0))
	var speed := _cfo_chance(3.0, 7.0)
	var scale := _cfo_chance(0.5, 1.5)
	var fov := _cfo_chance(70.0, 80.0)
	var reach := _cfo_chance(6.0, 15.0)
	var pause := lerpf(30.0, 8.0, _cfo_along())
	if late > 1.0:
		strength = 30
		speed = 8.0
		scale = 1.8
		fov = 90.0
		reach = 20.0
		pause = 4.0
	var out := _panda_world(_CFO_SPOT + Vector3(0.0, 15.0 if door == "DoorFront" else -15.0, 0.0)) - _panda_world(_CFO_SPOT)
	var dest := _boss_pos + out
	goon.merge({
		"at": _boss_pos,
		"from": _boss_pos,
		"to": dest,
		"move": 15.0 / speed,
		"span": 15.0 / speed,
		"turn": 0.0,
		"phase": "emerge",
		"door": door,
		"door_held": true,
		"live": true,
		"limp": false,
		"own": false,
		"carried": false,
		"mine": 0.0,
		"gen": int(goon.get("gen", 0)) + 1,
		"strength": strength,
		"scale": scale,
		"speed": speed,
		# makeTreasure's three strengths.
		"heal": 3 if strength <= 10 else (10 if strength <= 15 else 12),
		"pause": pause,
		"clip_t": 0.0,
		"face": out.normalized(),
		"fov": fov,
		"reach": reach,
	}, true)
	_goons[index] = goon
	_hold_cfo_door(door, true)
	_field_send = 0.0


## b_destroyGoon.
func _kill_goon(index: int) -> void:
	if not bool(_goons[index].get("live", true)):
		return
	_crush_goon(index)
	_goons[index]["own"] = false
	if not _driving:
		_goons[index]["mine"] = 0.8
		_note("kill", index)


func _note(what: String, index: int) -> void:
	if not ToonNet.networked():
		return
	_note_id = maxi(_note_id + 1, Time.get_ticks_msec())
	_notes.append({"id": _note_id, "what": what, "i": index, "until": Time.get_ticks_msec() + 1500})
	_share_now()


func _notes_out() -> Array:
	var out: Array = []
	var kept: Array[Dictionary] = []
	for note in _notes:
		if int(note["until"]) < Time.get_ticks_msec():
			continue
		kept.append(note)
		out.append({"id": note["id"], "what": note["what"], "i": note["i"]})
	_notes = kept
	return out


func _drop_treasure(at: Vector3, heal: int) -> void:
	# makeTreasure. It lands 27 out from him, give or take ten.
	var away := at - _boss_pos
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = Vector3(1.0, 0.0, 0.0)
	var angle := randf() * TAU
	var land := _boss_pos + away.normalized() * 27.0 + Vector3(cos(angle), 0.0, sin(angle)) * 10.0
	land.y = _boss_pos.y + 0.45
	_show_treasure(randi() % 1000000000 + 1, heal, randi() % 6, at, land)
	_field_send = 0.0


func _show_treasure(id: int, heal: int, style: int, from: Vector3, land: Vector3) -> void:
	var host := _boss.get_parent() if _boss != null else self
	var root := Node3D.new()
	root.name = "Treasure%d" % id
	root.scale = Vector3(0.9, 0.9, 0.9)
	host.add_child(root)
	var packed := load(_treasure_scene(heal, style)) as PackedScene
	if packed != null:
		root.add_child(packed.instantiate())
	root.global_position = from
	_treasures.append({
		"id": id,
		"at": land,
		"from": from,
		"heal": heal,
		"style": style,
		"fly": 1.0,
		"node": root,
	})


func _take_treasure(id: int) -> void:
	for index in _treasures.size():
		if int(_treasures[index]["id"]) != id:
			continue
		var gem := _treasures[index].get("node") as Node3D
		if gem != null and is_instance_valid(gem):
			gem.queue_free()
		_treasures.remove_at(index)
		return


func _vault_walls() -> Array[Vector2]:
	# wallsCollision on EndVault, placed at (84, -201, -6). The north doorway stays open.
	return [
		Vector2(104.55, -266.94), Vector2(88.59, -282.9),
		Vector2(88.59, -282.9), Vector2(72.63, -298.86),
		Vector2(72.63, -298.86), Vector2(72.63, -330.77),
		Vector2(72.63, -330.77), Vector2(88.59, -346.73),
		Vector2(88.59, -346.73), Vector2(104.55, -362.69),
		Vector2(104.55, -362.69), Vector2(136.46, -362.69),
		Vector2(136.46, -362.69), Vector2(152.42, -346.73),
		Vector2(152.42, -346.73), Vector2(168.38, -330.77),
		Vector2(168.38, -330.77), Vector2(168.38, -298.86),
		Vector2(168.38, -298.86), Vector2(152.42, -282.9),
		Vector2(152.42, -282.9), Vector2(136.46, -266.94),
	]


func _closest_on_segment(point: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var span := b - a
	var length := span.length_squared()
	if length < 0.0001:
		return a
	var along := clampf((point - a).dot(span) / length, 0.0, 1.0)
	return a + span * along


func _panda_flat(at: Vector3) -> Vector2:
	var local := _root.to_local(at) if _root != null else at
	return Vector2(local.x, local.y)


func _panda_dir(at: Vector3, face: Vector3) -> Vector2:
	var delta := _panda_flat(at + face) - _panda_flat(at)
	if delta.length_squared() < 0.0001:
		return Vector2(0.0, 1.0)
	return delta.normalized()


func _godot_dir(at: Vector3, panda_dir: Vector2) -> Vector3:
	if _root == null:
		return Vector3(panda_dir.x, 0.0, -panda_dir.y)
	var local := _root.to_local(at)
	var ahead := _root.to_global(Vector3(local.x + panda_dir.x, local.y + panda_dir.y, local.z))
	var face := ahead - _root.to_global(local)
	face.y = 0.0
	if face.length_squared() < 0.0001:
		return Vector3(0.0, 0.0, -1.0)
	return face.normalized()


func _turn_flat(dir: Vector2, heading: float) -> Vector2:
	var rad := deg_to_rad(heading)
	var left := Vector2(-dir.y, dir.x)
	var turned := dir * cos(rad) + left * sin(rad)
	if turned.length_squared() < 0.0001:
		return dir
	return turned.normalized()


func _ray_segment(origin: Vector2, end: Vector2, a: Vector2, b: Vector2) -> float:
	var span := end - origin
	var edge := b - a
	var denom := span.x * edge.y - span.y * edge.x
	if absf(denom) < 0.0001:
		return -1.0
	var offset := a - origin
	var along := (offset.x * edge.y - offset.y * edge.x) / denom
	var across := (offset.x * span.y - offset.y * span.x) / denom
	if along >= 0.0 and along <= 1.0 and across >= 0.0 and across <= 1.0:
		return along * span.length()
	return -1.0


func _wall_ray(origin: Vector2, dir: Vector2, length: float) -> float:
	var best := length
	var walls := _vault_walls()
	var end := origin + dir * length
	for index in range(0, walls.size(), 2):
		var hit := _ray_segment(origin, end, walls[index], walls[index + 1])
		if hit >= 0.0 and hit < best:
			best = hit
	return best


func _goon_wall_dist(at: Vector3, face: Vector3) -> float:
	return _goon_ray(_panda_flat(at), _panda_dir(at, face), 15.0)


## The feelers also stop at him, the safes on the floor and the crane shields.
func _goon_ray(origin: Vector2, dir: Vector2, length: float) -> float:
	var best := _wall_ray(origin, dir, length)
	var posts: Array[Vector3] = [Vector3(_CFO_SPOT.x, _CFO_SPOT.y, 13.0)]
	for index in _safes.size():
		var safe: Dictionary = _safes[index]
		if bool(safe.get("pinned", false)) or bool(safe.get("stash", false)) or index == _held:
			continue
		var flat := _panda_flat(safe["at"])
		posts.append(Vector3(flat.x, flat.y, 6.0))
	for pad in _crane_pads():
		var shield := pad.position + _controls_local(pad.position) * (6.0 / 4.9)
		posts.append(Vector3(shield.x, shield.y, 6.0))
	for post in posts:
		var gap := Vector2(post.x, post.y) - origin
		var ahead := gap.dot(dir)
		if ahead <= 0.0:
			continue
		if gap.length() <= post.z:
			return 0.0
		var miss := gap.length_squared() - ahead * ahead
		if miss < post.z * post.z:
			best = minf(best, ahead - sqrt(post.z * post.z - miss))
	# The inside of a sphere of 42 around him keeps them out of the doorway.
	var out := origin - Vector2(_CFO_SPOT.x, _CFO_SPOT.y)
	var going := out.dot(dir)
	var room := 42.0 * 42.0 - out.length_squared()
	if room > 0.0:
		best = minf(best, sqrt(going * going + room) - going)
	elif going > 0.0:
		return 0.0
	return best


func _choose_goon_heading(at: Vector3, face: Vector3) -> Dictionary:
	# directionTable. Straight ahead is preferred. A blocked feeler scores nothing.
	var headings: Array[float] = [0.0, 10.0, -10.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 80.0, -80.0, 120.0, -120.0, 180.0]
	var weights: Array[float] = [15.0, 10.0, 10.0, 8.0, 8.0, 5.0, 5.0, 4.0, 4.0, 3.0, 3.0, 2.0, 2.0, 1.0]
	var dir := _panda_dir(at, face)
	var origin := _panda_flat(at)
	var net := 0.0
	var scores: Array[float] = []
	var dists: Array[float] = []
	for index in headings.size():
		var turned := _turn_flat(dir, headings[index])
		var dist := _goon_ray(origin, turned, 15.0)
		if dist < 1.2:
			dist = 0.0
		var score := dist * weights[index]
		scores.append(score)
		dists.append(dist)
		net += score
	if net <= 0.0:
		return {}
	var pick := randf() * net
	var chosen := 0
	for index in scores.size():
		pick -= scores[index]
		if pick <= 0.0:
			chosen = index
			break
	var heading := _turn_flat(dir, headings[chosen])
	return {"face": _godot_dir(at, heading), "dist": dists[chosen]}


func _bounce_safe_walls(safe: Dictionary) -> void:
	if _root == null:
		return
	var at: Vector3 = safe["at"]
	var local := _root.to_local(at)
	var center := Vector2(local.x, local.y)
	var ahead := _root.to_local(at + Vector3(float(safe.get("vx", 0.0)), 0.0, float(safe.get("vz", 0.0))))
	var vel := Vector2(ahead.x - local.x, ahead.y - local.y)
	var walls := _vault_walls()
	for _step in 2:
		for index in range(0, walls.size(), 2):
			var closest := _closest_on_segment(center, walls[index], walls[index + 1])
			var away := center - closest
			var dist := away.length()
			if dist >= 3.95 or dist < 0.0001:
				continue
			var normal := away / dist
			center += normal * (4.0 - dist)
			var into := vel.dot(normal)
			if into < 0.0:
				vel -= (1.0 + 0.45) * into * normal
	var moved := _root.to_global(Vector3(center.x, center.y, local.z))
	var pushed := _root.to_global(Vector3(center.x + vel.x, center.y + vel.y, local.z)) - moved
	safe["at"] = Vector3(moved.x, at.y, moved.z)
	safe["vx"] = pushed.x
	safe["vz"] = pushed.z


func _separate_safes() -> void:
	for left in _safes.size():
		if bool(_safes[left].get("pinned", false)):
			continue
		if left == 0 and float(_safes[left].get("fall", 0.0)) <= 0.0:
			continue
		for right in range(left + 1, _safes.size()):
			if bool(_safes[right].get("pinned", false)):
				continue
			if right == 0 and float(_safes[right].get("fall", 0.0)) <= 0.0:
				continue
			var a: Dictionary = _safes[left]
			var b: Dictionary = _safes[right]
			var at_a: Vector3 = a["at"]
			var at_b: Vector3 = b["at"]
			if absf(at_a.y - at_b.y) >= 6.0:
				# One is flying over the other.
				continue
			var flat := Vector2(at_a.x - at_b.x, at_a.z - at_b.z)
			var dist := flat.length()
			if dist >= 8.0 or dist < 0.001:
				continue
			var normal := flat / dist
			var push := (8.0 - dist) * 0.5
			at_a.x += normal.x * push
			at_a.z += normal.y * push
			at_b.x -= normal.x * push
			at_b.z -= normal.y * push
			var vel_a := Vector2(float(a.get("vx", 0.0)), float(a.get("vz", 0.0)))
			var vel_b := Vector2(float(b.get("vx", 0.0)), float(b.get("vz", 0.0)))
			var into := (vel_a - vel_b).dot(normal)
			if into < 0.0:
				var bounce := into * (1.0 + 0.45) * 0.5
				vel_a -= normal * bounce
				vel_b += normal * bounce
			a["at"] = at_a
			b["at"] = at_b
			a["vx"] = vel_a.x
			a["vz"] = vel_a.y
			b["vx"] = vel_b.x
			b["vz"] = vel_b.y
			for row in [a, b]:
				if float(row.get("fall", 0.0)) <= 0.0:
					row["fall"] = 1.0
					row["vy"] = 0.0
					row["ground"] = true
			var node_a := _root.get_node_or_null("Safe%d" % left) as Node3D if _root != null else null
			var node_b := _root.get_node_or_null("Safe%d" % right) as Node3D if _root != null else null
			if node_a != null:
				node_a.global_position = at_a
			if node_b != null:
				node_b.global_position = at_b
			_safes[left] = a
			_safes[right] = b


func _place_battle_cannons() -> void:
	_cannon_pads.clear()
	# One cannon per toon, spaced from LawbotBossCannonPosA to CannonPosB.
	var start := Vector3(-80.0, -51.48, 0.0)
	var finish := Vector3(-80.0, 70.73, 0.0)
	var count := _court_toons()
	for index in count:
		var at := start + (finish - start) * (float(index + 1) / float(count + 1))
		var pad := _model_or_box("res://assets/minigames/toon_cannon.glb", at, "Cannon%d" % index, Color(0.45, 0.3, 0.15), Vector3(1.6, 1.2, 2.2))
		# The glb's root stands it up for Godot. The courtroom has already done that,
		# and twice over the barrel points into the floor.
		var turned := pad.get_node_or_null("toon_cannon") as Node3D
		if turned != null:
			turned.transform = Transform3D.IDENTITY
		pad.basis = _panda_hpr(-90.0, 0.0, 0.0)
		pad.scale = Vector3(0.1, 0.1, 0.1)
		pad.visible = false
		_cannon_pads.append(pad)
		_cannon_pad = pad


## Which of the toons in the room this one is, lowest number first.
func _court_rank() -> int:
	var rank := 0
	for actor in _remote_actors():
		if int(actor.get_meta("peer")) < ToonNet.peer_id():
			rank += 1
	return rank


func _court_toons() -> int:
	var count := 1
	var host := _boss.get_parent() if _boss != null else null
	if host == null:
		return 1
	for node in _TRIPS.others(host):
		if node.has_meta("peer"):
			count += 1
	return mini(count, 8)


func _aim_cannon() -> void:
	if _cannon_pad == null:
		return
	_cannon_pad.basis = _panda_hpr(-90.0 + _crane_h, 0.0, 0.0)
	var barrel := _exact_child(_cannon_pad, "cannon")
	if barrel != null:
		barrel.rotation = Vector3(deg_to_rad(_barrel_p), 0.0, 0.0)


func _exact_child(node: Node, want: String) -> Node3D:
	if node == null:
		return null
	for child in node.get_children():
		if String(child.name) == want and child is Node3D:
			return child as Node3D
		var deeper := _exact_child(child, want)
		if deeper != null:
			return deeper
	return null


## The cannon fires a helper into the jury. The toon at the cannon stays put.
func _fire_juror() -> void:
	if _cannon_pad == null or not bool(_boss.call("note_shot")):
		return
	var barrel := _exact_child(_cannon_pad, "cannon")
	var from := _cannon_pad.position + Vector3(0.0, 0.0, 4.0)
	if barrel != null:
		from = _root.to_local(barrel.to_global(Vector3(0.0, 5.0, 0.0)))
	var heading := deg_to_rad(-90.0 + _crane_h)
	var angle := deg_to_rad(_barrel_p)
	var flat := 80.0 * cos(angle)
	var look := randi() % _JUROR_HEADS.size()
	var juror := _flying_juror(look)
	_air.append({
		"node": juror,
		"look": look,
		"from": from,
		"vel": Vector3(-sin(heading) * flat, cos(heading) * flat, 80.0 * sin(angle)),
		"h": rad_to_deg(heading),
		"t": 0.0,
		"at": from,
	})
	_pose_air(juror, from, rad_to_deg(heading))
	_sfx("res://assets/audio/sfx/MG_cannon_fire_alt.ogg")
	var pad_body := _body()
	if pad_body != null and _cannon_pad != null:
		_puff_dust(_cannon_pad)


func _flying_juror(look: int) -> ToonActor:
	var spare := _juror_pool.get(look) as ToonActor
	if spare != null and is_instance_valid(spare):
		_juror_pool.erase(look)
		spare.visible = true
		return spare
	var juror := ToonActor.new()
	juror.name = "FlyingJuror"
	_root.add_child(juror)
	_dress_npc(juror, _juror_style(look), _juror_key(look))
	juror.set_meta("look", look)
	return juror


## The first of each costs a good part of a second to load. That is spent while
## he is talking, and not on the first shot.
func _ready_juror() -> void:
	for look in _JUROR_HEADS.size():
		if _juror_pool.has(look):
			continue
		var juror := _flying_juror(look)
		juror.pose_action("sit", 0.0)
		juror.pose_action("swim", 0.0)
		_rest_juror(juror)
		return


func _rest_juror(juror: Node3D) -> void:
	if juror == null or not is_instance_valid(juror):
		return
	var look := int(juror.get_meta("look", -1))
	if look < 0 or _juror_pool.has(look):
		juror.queue_free()
		return
	juror.visible = false
	_juror_pool[look] = juror


func _pose_air(juror: Node3D, at: Vector3, heading: float) -> void:
	juror.position = at
	juror.basis = _panda_hpr(heading, 0.0, 0.0) * _panda_hpr(0.0, -80.0, 0.0)
	if juror is ToonActor:
		(juror as ToonActor).pose_synced_loop("swim")


func _tick_air(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for shot in _air:
		var node := shot["node"] as Node3D
		var was: Vector3 = shot["at"]
		shot["t"] = float(shot["t"]) + delta
		var t := float(shot["t"])
		var at: Vector3 = (shot["from"] as Vector3) + (shot["vel"] as Vector3) * t + Vector3(0.0, 0.0, -16.0 * t * t)
		shot["at"] = at
		if node != null:
			_pose_air(node, at, float(shot["h"]))
		var landed := -1
		var best := 5.5
		for index in _chairs.size():
			var chair := _chairs[index]["node"] as Node3D
			if chair == null:
				continue
			var seat := _root.to_local(chair.global_position) + Vector3(0.0, 0.0, 1.5)
			var gap := seat.distance_to(Geometry3D.get_closest_point_to_segment(seat, was, at))
			if gap < best:
				best = gap
				landed = index
		if landed < 0 and at.z > 0.3 and t < 6.0:
			kept.append(shot)
			continue
		if landed >= 0:
			_seat_toon(landed, int(shot["look"]))
		else:
			_puff_at(_root.to_global(at + Vector3(0.0, 0.0, 1.5)))
		_sfx("res://assets/audio/sfx/MG_cannon_hit_dirt.ogg")
		_land_left = 1.3
		_land_at = at
		_land_chair = landed
		_rest_juror(node)
	_air = kept


## The helpers that the other toons have in the air.
func _show_friend_air() -> void:
	if _root == null or not ToonNet.networked():
		return
	var live: Dictionary = {}
	for channel in ToonNet.channels("cj-shots:"):
		var peer := channel.trim_prefix("cj-shots:").to_int()
		if not _TRIPS.boss_peers().has(peer):
			continue
		if peer == ToonNet.peer_id():
			continue
		for item in ToonNet.latest(channel).get("air", []):
			var row: Dictionary = item
			live[peer] = true
			var node := _air_friends.get(peer) as ToonActor
			if node == null or not is_instance_valid(node):
				node = _flying_juror(int(row.get("look", 0)))
				_air_friends[peer] = node
				node.position = Vector3(float(row.get("x", 0.0)), float(row.get("y", 0.0)), float(row.get("z", 0.0)))
			var at := Vector3(float(row.get("x", 0.0)), float(row.get("y", 0.0)), float(row.get("z", 0.0)))
			_pose_air(node, node.position.lerp(at, 0.25), float(row.get("h", 0.0)))
	for peer in _air_friends.keys():
		if live.has(peer):
			continue
		_rest_juror(_air_friends[peer] as Node3D)
		_air_friends.erase(peer)


func _end_cannons() -> void:
	_leave_cannon()
	_court_note("")
	_evidence_count("")
	_boss.call("paint_court_clock", -1.0)
	_free_toon()
	if _jury_loop != null and is_instance_valid(_jury_loop):
		_jury_loop.stop()
	_boss.call("set_jurors", _toon_jurors(), _toon_jurors(true))
	_boss.call("finish_cannons")


func _place_chairs() -> void:
	_cj_acts.clear()
	_chair_hold.clear()
	if _jury == null or _root == null:
		return
	var front_a := Vector3(59.3, -18.2, 14.05)
	var front_b := Vector3(59.3, 48.0, 14.05)
	var back_a := Vector3(75.1, -18.2, 28.2)
	var back_b := Vector3(75.1, 48.0, 28.2)
	var frame := _jury.get_parent() as Node3D
	for index in 12:
		var row := front_a.lerp(front_b, float(index) / 5.0) if index < 6 else back_a.lerp(back_b, float(index - 6) / 5.0)
		var chair := Node3D.new()
		chair.name = "CjChair%d" % index
		_jury.add_child(chair)
		# The rows are where the seats end up. The box they ride on hangs from a
		# node far under the floor.
		chair.position = frame.to_local(_root.to_global(row)) - _jury_baked
		chair.basis = _panda_hpr(-90.0, 0.0, 0.0)
		var seat_model := _model_or_box("res://assets/cog_hq/jury_chair.glb", Vector3.ZERO, "ChairModel", Color(0.45, 0.32, 0.18), Vector3(1.2, 0.8, 1.2))
		_adopt(chair, seat_model)
		seat_model.position = Vector3.ZERO
		seat_model.scale = Vector3(0.5, 0.5, 0.5)
		var cog := _juror_cog(chair, index)
		cog.visible = false
		var prop := _propeller()
		var head := _exact_child(cog, "joint_head")
		_adopt(head if head != null else cog, prop)
		prop.position = Vector3.ZERO
		prop.visible = false
		_chairs.append({
			"node": chair,
			"paints": _chair_paints(seat_model),
			"cog": cog,
			"prop": prop,
			"state": "empty",
			"held": false,
			"look": index % _JUROR_HEADS.size(),
			"due": float(randi_range(1, 19)),
			"fly": 0.0,
		})


## Each chair gets its own copy of its materials, so it can change color alone.
func _chair_paints(model: Node3D) -> Array:
	var paints: Array = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		for surface in (piece.mesh.get_surface_count() if piece.mesh != null else 0):
			var plain := piece.get_active_material(surface) as StandardMaterial3D
			if plain == null:
				continue
			var mine := plain.duplicate() as StandardMaterial3D
			piece.set_surface_override_material(surface, mine)
			paints.append([mine, plain.albedo_color])
	return paints


## A Lawbot for this seat. The seat picks him, so every player sees the same jury.
func _juror_cog(chair: Node3D, index: int) -> Node3D:
	var pick: Array = _JUROR_COGS[(index * 5) % _JUROR_COGS.size()]
	var script := load("res://scenes/cogs/street_cog.gd") as GDScript
	var cog := script.new() as Node3D
	chair.add_child(cog)
	cog.call("present", {"code": String(pick[0]), "name": String(pick[1]), "dept": "l", "body": String(pick[2]), "height": float(pick[3]), "level": 1}, _read_suit_timing())
	cog.name = "JurorCog"
	cog.call("_release_nametag")
	cog.set_process(false)
	cog.basis = _stand_cog(180.0)
	cog.set_meta("body", String(pick[2]))
	_pose_juror_cog(cog, false)
	return cog


## He hangs from his propeller on the way in, and sits once he is in the chair.
func _pose_juror_cog(cog: Node3D, seated: bool) -> void:
	var clip := "sit" if seated else "landing"
	if String(cog.get_meta("clip", "")) == clip and not seated:
		return
	cog.set_meta("clip", clip)
	var bank: Variant = cog.call("_read_bank", "res://assets/cogs/anims/%s/%s.walk" % [String(cog.get_meta("body", "c")), clip])
	if bank is Dictionary and not (bank as Dictionary).is_empty():
		cog.call("_pose_elapsed", bank, Time.get_ticks_msec() * 0.001 + float(cog.get_instance_id() % 97) * 0.1 if seated else 0.0, 24.0, seated)


## Where a Lawbot goes so that he rests on the cushion with his back on the backrest.
## Each one is a different size, so his own coat is measured once in the sitting pose.
func _juror_seat(cog: Node3D) -> Vector3:
	if cog.has_meta("seat"):
		return cog.get_meta("seat")
	var flying := String(cog.get_meta("clip", "")) != "sit"
	_pose_juror_cog(cog, true)
	var spot := Vector3(0.0, -1.25, 0.95)
	var chair := cog.get_parent() as Node3D
	var coat := cog.find_child("torso", true, false) as MeshInstance3D
	if chair != null and coat != null and chair.is_inside_tree():
		var box := chair.global_transform.affine_inverse() * coat.global_transform * coat.get_aabb()
		box.position -= cog.position
		spot = Vector3(-box.get_center().x, _CHAIR_REST - box.end.y, _CHAIR_CUSHION - box.position.z)
		cog.set_meta("seat", spot)
	if flying:
		_pose_juror_cog(cog, false)
	return spot


func _tick_chairs(delta: float) -> void:
	_take_remote_acts()
	var driving := _cj_driving()
	for chair in _chairs:
		var state := String(chair["state"])
		var cog := chair["cog"] as Node3D
		var prop := chair.get("prop") as Node3D
		if driving and (state == "empty" or state == "toon") and _clock >= float(chair["due"]):
			chair["held"] = state == "toon"
			chair["state"] = "fly"
			chair["fly"] = 0.0
			state = "fly"
		if state == "fly":
			if not bool(chair.get("spun", false)):
				chair["spun"] = true
				_sfx("res://assets/cog_hq/audio/ENC_propeller_in.ogg")
			chair["fly"] = float(chair["fly"]) + delta
			var frac := clampf(float(chair["fly"]) / 10.0, 0.0, 1.0)
			var seat := chair["node"] as Node3D
			var height := 16.0
			if seat != null and _root != null:
				height = maxf(30.0 - _root.to_local(seat.global_position).z, 2.0)
			if cog != null:
				_pose_juror_cog(cog, false)
				cog.position = Vector3(0.0, -75.0, height).lerp(_juror_seat(cog), frac)
			if prop != null:
				prop.rotate_z(delta * 24.0)
			if frac >= 1.0 and driving:
				chair["state"] = "cog"
				chair["held"] = false
				state = "cog"
		if state == "cog":
			if cog != null:
				_pose_juror_cog(cog, true)
				cog.position = _juror_seat(cog)
			if bool(chair.get("spun", false)):
				chair["spun"] = false
				_sfx("res://assets/cog_hq/audio/LB_cog_jury.ogg")
				_sfx("res://assets/cog_hq/audio/ENC_propeller_out.ogg")
		var toon_here := state == "toon" or (state == "fly" and bool(chair.get("held", false)))
		if state == "toon":
			chair["spun"] = false
		if cog != null:
			cog.visible = state == "fly" or state == "cog"
		if prop != null:
			prop.visible = state == "fly"
		if toon_here:
			_seat_juror(chair)
		var juror := chair.get("juror") as ToonActor
		if juror != null:
			juror.visible = toon_here
			if toon_here:
				juror.pose_synced_loop("sit")
		# The chair itself turns blue for a Toon and dark for a Cog.
		var tone := Color.WHITE
		if toon_here:
			tone = Color(0.2, 0.2, 1.0)
		elif state == "cog":
			tone = Color(0.5, 0.5, 0.5)
		for paint: Array in chair["paints"]:
			(paint[0] as StandardMaterial3D).albedo_color = (paint[1] as Color) * tone
	_boss.call("set_jurors", _toon_jurors(), _toon_jurors(true))


## Either side can take any seat back. A Cog already on the way still lands,
## and the toon keeps the seat until it does.
func _seat_toon(index: int, look: int, mine := true, peer := 0) -> void:
	if index < 0 or index >= _chairs.size():
		return
	var chair: Dictionary = _chairs[index]
	chair["look"] = look
	chair["by"] = ToonNet.peer_id() if mine else peer
	if String(chair["state"]) == "fly":
		chair["held"] = true
	else:
		# A Cog that was already due keeps its time, even if the seat fills first.
		if String(chair["state"]) == "cog":
			chair["due"] = _clock + float(randi_range(9, 18))
		chair["state"] = "toon"
		chair["held"] = false
	_sfx("res://assets/cog_hq/audio/LB_toon_jury.ogg")
	var seat := chair["node"] as Node3D
	if seat != null:
		_puff_at(seat.to_global(Vector3(0.0, -2.0, 2.0)))
	if mine:
		_chair_hold[index] = _clock + 1.0
		_note_act("seat", index, look)


## numJurorsSeatedByCannon. With own, only the jurors that this player seated.
func _toon_jurors(own := false) -> int:
	var count := 0
	for chair in _chairs:
		if own and int(chair.get("by", 0)) != ToonNet.peer_id():
			continue
		var state := String(chair["state"])
		if state == "toon" or (state == "fly" and bool(chair.get("held", false))):
			count += 1
	return count


func _restore_jury() -> void:
	for chair in _chairs:
		var seat := chair["node"] as Node
		if seat != null and is_instance_valid(seat):
			seat.queue_free()
	_chairs.clear()
	if _jury != null and is_instance_valid(_jury):
		_jury.position = _jury_baked
	if _reflect != null and is_instance_valid(_reflect):
		_reflect.position = _reflect_baked
	_jury = null
	_reflect = null


func start_cj_intro(boss: Node) -> void:
	_begin(boss)
	_mode = "cj_intro"
	_intro_at = 0
	_intro_wait = 0.0
	_slip_left = 0.0
	_place_cj(Vector3(-2.798, -60.0, 0.0), 0.0)
	_place_witness()
	settle_cj_court()
	# The room is still being built. Speaking now would play no sound.
	_cj_line.call_deferred("Hmmm what's on the docket today?")


func skip_cj_intro() -> void:
	_mode = ""
	_cj_say("")
	_release_camera()
	_drop_cj_suit()
	_free_toon()
	if _boss != null:
		_boss.call("finish_cj_intro")


## DistributedLawbotBoss.makeIntroductionMovie. Speech, look right and back,
## then the suits come off and he says Attack.
func _tick_cj_intro(delta: float) -> void:
	_intro_wait += delta
	_lock_toon()
	if _intro_at < 5:
		_wear_cj_suit()
	_aim_cj_intro()
	if not _pose_cj_clip(_cj_clip(_intro_wait), _cj_clip_time(_intro_wait)):
		_pose_cj_head(delta)
	_tick_puffs(delta)
	if _slip_left > 0.0:
		_slip_left = maxf(_slip_left - delta, 0.0)
		var actor := _toon_actor()
		if actor != null:
			actor.pose_action("slip-backward", 1.2 - _slip_left)
	var t := _intro_wait
	if _intro_at < 1 and t >= 5.6:
		_intro_at = 1
		_cj_line("Aha, we have a Toon on trial!")
	if _intro_at < 2 and t >= 12.0:
		_intro_at = 2
		_cj_line("The prosecution's case is strong.")
	if _intro_at < 3 and t >= 18.0:
		_intro_at = 3
		_cj_line("And here are the public defenders.")
	if _intro_at < 4 and t >= 22.0:
		_intro_at = 4
		_cj_line("Wait a minute... You're Toons!")
	if _intro_at < 5 and t >= 24.0:
		_intro_at = 5
		_cj_line("")
		_puff_dust()
		_drop_cj_suit()
		_sad_eyes()
		_slip_left = 1.2
	if _intro_at < 6 and t >= 27.0:
		_intro_at = 6
		_normal_eyes()
		_cj_say("Attack!!", 4.0)
		_mode = ""
		_release_camera()
		_free_toon()
		if _boss != null:
			_boss.call("finish_cj_intro")


func _cj_line(text: String) -> void:
	_cj_say(text)


## The Chief Justice says a line. It shows as the round text and plays the Cog chatter.
## An empty line clears it. seconds is how long a chat balloon lasts, when the
## Chief Justice has one.
func _cj_say(text: String, seconds: float = 0.0) -> void:
	if _boss != null:
		_boss.call("set_round_text", text)
	if _cj != null and is_instance_valid(_cj):
		_tag_court(_cj, "Chief Justice\nLawbot", "cog", 20.0)
		var hold := seconds if seconds > 0.0 else 60.0
		_bubble(_cj, text, "cog")
		if text != "":
			_cj.set_meta("chat_until", Time.get_ticks_msec() + int(hold * 1000.0))
	if text != "":
		ToonSpeech.cog(text)


## The boards draw the balloons, and only for someone who has a name on them.
func _tag_court(who: Node3D, text: String, kind: String, lift: float) -> void:
	if who == null or who.has_meta("court_tagged") or _boss == null:
		return
	var host := _boss.get_parent()
	var tags := host.find_child("Nametags", true, false) if host != null else null
	if tags == null or not tags.has_method("add"):
		return
	who.set_meta("court_tagged", true)
	if lift > 0.0:
		who.set_meta("nametag_lift", lift)
	if tags.has_method("remove"):
		tags.call("remove", who)
	tags.call("add", who, text, kind)


## The witness toon says a line. It shows as the round text and plays the toon chatter.
## An empty line clears it.
func _witness_say(text: String) -> void:
	if _boss != null:
		_boss.call("set_round_text", text)
	if _witness != null and is_instance_valid(_witness):
		_bubble(_witness, text, "toon")
		if text != "":
			ToonSpeech.npc(_witness, text)


func _cj_clip(t: float) -> String:
	# Ff_speech for 10s, look right, the reverse, neutral, then speech again.
	if t < 10.0 or (t >= 18.0 and t < 25.0):
		return "Cj_Ff_speech"
	if t < 16.0:
		return "Cj_Ff_lookRt"
	return "Cj_Ff_neutral"


func _cj_clip_time(t: float) -> float:
	if t < 10.0:
		return t + 2.0
	if t < 13.0:
		return t - 10.0
	if t < 16.0:
		# Ff_lookRt is 3 seconds. The second interval plays it backward.
		return 3.0 - (t - 13.0)
	if t < 18.0:
		return t - 16.0
	if t < 25.0:
		return t - 18.0
	return 0.0


func _pose_cj_clip(clip: String, at: float, looping: bool = true) -> bool:
	if _cj == null or not is_instance_valid(_cj):
		return false
	var path := "res://assets/cogs/bosses/anims/%s.walk" % clip
	if not FileAccess.file_exists(path) and (clip == "Cj_Ff_speech" or clip == "Cj_Ff_lookRt"):
		# Without the speech or look clip, he stands in his neutral loop
		# instead of freezing with only the head moving.
		clip = "Cj_Ff_neutral"
		path = "res://assets/cogs/bosses/anims/%s.walk" % clip
		looping = true
	if not FileAccess.file_exists(path):
		return false
	if not _anim_banks.has(clip):
		if _poser == null:
			_poser = StreetCog.new()
		var loaded: Variant = _poser.call("_read_bank", path, _cj)
		if loaded is Dictionary:
			_anim_banks[clip] = loaded
	var bank := _anim_banks.get(clip, {}) as Dictionary
	var frames := int(bank.get("frames", 0))
	if frames <= 1 or _poser == null:
		return false
	var clips: Array = bank.get("clips", [])
	if clips.is_empty():
		return false
	var loop := looping and (clip.ends_with("speech") or clip.ends_with("neutral"))
	_poser.call("_pose_elapsed", bank, maxf(at, 0.0), _cj_clip_rate(clip), loop)
	return true


func _aim_cj_intro() -> void:
	# loseCogSuits cuts to the toons. Until then the elevator camera stays.
	if _intro_wait >= 24.0:
		_aim_movie(Vector3(-2.798, -70.0, 10.0), 180.0, 0.0)
		return
	var elev := _find("elevator_origin")
	if elev == null:
		elev = _find("elevator")
	if elev == null:
		_aim_movie(Vector3(-2.798, -70.0, 10.0), 180.0, 0.0)
		return
	_grab_camera()
	if _movie_cam == null:
		return
	var at := elev.to_global(Vector3(0.0, 30.0, 8.0))
	var look := elev.to_global(Vector3(0.0, 0.0, 6.0))
	_movie_cam.global_position = at
	if at.distance_squared_to(look) > 0.04:
		_movie_cam.look_at(look, Vector3.UP)


func _wear_cj_suit() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("wear_lawbot_suit"):
		toon.call("wear_lawbot_suit")


func _drop_cj_suit() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("clear_disguise"):
		toon.call("clear_disguise")


func start_cj_defeat(boss: Node) -> void:
	_boss = boss
	_quiet_court()
	_mode = "cj_defeat"
	_defeat_left = 4.0
	_defeat_said = false
	_head_back = true
	_cj_say("")


func _tick_cj_defeat(delta: float) -> void:
	_defeat_left -= delta
	var elapsed := 4.0 - _defeat_left
	# reverseHead, then Ff_speech. The ruling is said one second in.
	_pose_cj_clip("Cj_Ff_speech", elapsed, false)
	_pose_cj_head(delta)
	if not _defeat_said and elapsed >= 1.0:
		_defeat_said = true
		_cj_say("I find in favor of the plaintiff", 4.0)
	if _defeat_left <= 0.0 and _boss != null:
		_mode = ""
		_boss.call("finish_cj_defeat")


func _tick_cj_act(delta: float) -> void:
	_act_t += delta
	_pose_cj_head(delta)
	# Bumpy keeps moving in the stand while he talks. He is on his feet at the end.
	if _mode in ["cj_pages", "cj_appear"]:
		_pose_witness()
	if _mode == "cj_pass":
		if _act_t >= 0.3:
			_ready_juror()
		if _act_t >= 5.0:
			_start_cj_roll()
		return
	if _mode == "cj_roll":
		_tick_cj_roll(delta)
		return
	if _mode == "cj_rise":
		var lift := clampf(_act_t / 5.0, 0.0, 1.0)
		if _podium != null:
			_podium.position.z = lerpf(_podium_base - 19.145, _podium_base, lift)
		if _refl_podium != null:
			_refl_podium.position.z = lerpf(_refl_base, _refl_base + 19.145, lift)
		if lift >= 1.0:
			_start_cannon_pages()
		return
	if _mode == "cj_trial":
		if _pose_cj_clip("Cj_Ff_neutral", _act_t):
			_rest_cj_head()
		if _act_t >= 4.0:
			_cj_say("")
			_mode = "cj_session"
			_act_t = 0.0
			_lock_toon()
		return
	if _mode == "cj_session":
		_aim_session_camera()
		if _act_t >= 3.0:
			_start_evidence_pages()
		return
	if _mode == "cj_pages":
		_aim_witness_camera()
		_tick_pages()
		return
	if _mode == "cj_appear":
		_toss_cannons(delta)
		return
	if _mode == "cj_victory":
		_tick_cj_victory(delta)
		return
	if _mode == "cj_epilogue":
		_aim_witness_camera()
		_tick_pages()


func _start_cj_roll() -> void:
	_mode = "cj_roll"
	_act_t = 0.0
	_head_talk = 4.0
	_cj_from = Vector3(-2.798, -60.0, 0.0)
	_cj_to = Vector3(-2.798, 89.0, 19.145)
	_roll_span = maxf(_cj_from.distance_to(_cj_to) / 7.5, 0.1)
	# The roll movie parents the camera to the toon and releases them.
	_release_camera()
	_free_toon()
	_sfx("res://assets/cog_hq/audio/CHQ_VP_ramp_slide.ogg")
	_cj_say("Jury selection will now commence.", 45.0)


## BossCogTurnSpeed is 20 and BossCogRollSpeed is 7.5. Back to the toons,
## roll to the bench, then turn around and face them. The podium rises after.
func _tick_cj_roll(delta: float) -> void:
	var turn := 180.0 / 20.0
	var face_at := turn + _roll_span
	var done := face_at + turn
	if _cj != null:
		if _act_t < turn:
			_cj.position = _cj_from
			_face_cj(lerpf(0.0, 180.0, _act_t / turn))
			_scroll_cj_turn(delta, true)
		elif _act_t < face_at:
			var along := (_act_t - turn) / maxf(_roll_span, 0.1)
			_cj.position = _cj_from.lerp(_cj_to, along)
			_face_cj(180.0)
			_scroll_treads(delta)
		else:
			var along := clampf((_act_t - face_at) / turn, 0.0, 1.0)
			_cj.position = _cj_to
			_face_cj(lerpf(180.0, 0.0, along))
			_scroll_cj_turn(delta, false)
	if _act_t >= done:
		_face_cj(0.0)
		if _cj != null:
			_cj.position = _cj_to
		_mode = "cj_rise"
		_act_t = 0.0


func _start_cannon_pages() -> void:
	# PrepareBattleTwo controls the toons again after the roll.
	_lock_toon()
	_show_witness(true)
	_pages = PackedStringArray([
		"Oh no! They're putting only Cogs on the jury!",
		"Quick, use the cannons and shoot some Toon jurors into the jury chairs.",
		"We need 8 to get a balanced scale.",
	])
	_page = 0
	_page_next = "appear"
	_mode = "cj_pages"
	_act_t = 0.0
	play_music("battle3")
	_witness_say(_pages[0])


func _start_evidence_pages() -> void:
	var state: Dictionary = _boss.call("world_state")
	var jurors := int(state.get("jurors", 0))
	var first := "Cool! There are %d Toons in the jury!" % jurors
	if jurors <= 0:
		first = "Oh oh, no Toon jurors. This will be a tough trial."
	elif jurors == 1:
		first = "Cool! There is 1 Toon in the jury!"
	elif jurors >= 12:
		first = "Awesome! All the jurors are Toons!"
	_pages = PackedStringArray([
		first,
		"Hurry, touch the witness stand to get evidence.",
		_KEYS.words("Press the Delete key to throw the evidence at the lawyers, or at the defense pan."),
	])
	var bonus := String(_boss.call("cj_bonus_line"))
	if bonus != "":
		_pages.append(bonus)
	_page = 0
	_page_next = "evidence"
	_mode = "cj_pages"
	_act_t = 0.0
	_show_witness(true)
	_witness_say(_pages[0])


func _tick_pages() -> void:
	if _pages.is_empty():
		_finish_pages()
		return
	if not _fresh_press() and _act_t < 4.5:
		return
	_cool = 0.35
	_page += 1
	_act_t = 0.0
	if _page >= _pages.size():
		_finish_pages()
		return
	_witness_say(_pages[_page])


func _finish_pages() -> void:
	var next := _page_next
	_page_next = ""
	_pages = PackedStringArray()
	_witness_say("")
	_release_camera()
	if next == "appear":
		_mode = "cj_appear"
		_act_t = 0.0
		_toss_t = 0.0
		_begin_cannon_toss()
	elif next == "evidence":
		_open_evidence_round()
	elif next == "leave":
		_mode = ""
		_free_toon()
		if _boss != null:
			_boss.call("cj_epilogue_done")


func _open_cannon_round() -> void:
	var mine: Node3D = _cannon_pads[_court_rank() % _cannon_pads.size()] if not _cannon_pads.is_empty() else _cannon_pad
	for pad in _cannon_pads:
		if pad != null and is_instance_valid(pad):
			if _root != null and pad.get_parent() != _root:
				pad.reparent(_root)
			if pad.has_meta("dest"):
				pad.global_position = pad.get_meta("dest")
			pad.basis = _panda_hpr(-90.0, 0.0, 0.0)
			pad.visible = true
			pad.scale = Vector3.ONE
	if mine != null:
		_cannon_pad = mine
	_mode = "cannon"
	_clock = 0.0
	_cannon_rest = 0.0
	_cj_field_seen = -1
	for actor in [_local_actor()] + _remote_actors():
		if actor is ToonActor:
			(actor as ToonActor).release_pose()
	_free_toon()
	var body := _body()
	if body != null and _cannon_pad != null:
		# Everyone starts behind a cannon of their own, facing the jury.
		_crane_h = 0.0
		_stand_at_cannon(body)
		_release_camera()
		body.global_position = _root.to_global(_cannon_pad.position + Vector3(-12.0, 0.0, 0.0))
	play_music("jury")
	_loop_jury()


func _open_evidence_round() -> void:
	_show_battle_props(true)
	_mode = "evidence"
	_clock = 0.0
	_cj_acts.clear()
	_stun_hold.clear()
	_cj_field_seen = -1
	_bonus_said = false
	_show_room_scale(false)
	_hint = ""
	_hint_left = 6.0
	_threw = false
	_restocked = false
	_judge_wave = 0
	_area_at = -100.0
	_cj_jump = -1.0
	_cj_landed = false
	_cj_boom = false
	_free_toon()
	play_music("battle3")
	_tell("Hurry, touch the witness stand to get evidence. Press the Delete key to throw the evidence at the lawyers, or at the defense pan.")


func start_cj_victory(boss: Node) -> void:
	_boss = boss
	_quiet_court()
	_mode = "cj_victory"
	_act_t = 0.0
	_line_at = -1
	_lock_toon()
	_court_door = _find("CR3_Door")
	if _court_door != null:
		_court_door_z = _court_door.position.z
	_cj_from = Vector3(-2.798, 89.0, 19.145)
	_cj_to = Vector3(-2.798, 119.0, 19.145)
	_place_cj(_cj_from, 0.0)
	play_music("battle3")


func _tick_cj_victory(delta: float) -> void:
	_aim_at(Vector3(-3.0, 45.0, 25.0), Vector3(-2.8, 89.0, 22.0))
	var spoken := -1
	if _act_t >= 9.6:
		spoken = 2
	elif _act_t >= 5.5:
		spoken = 1
	elif _act_t >= 1.0:
		spoken = 0
	if spoken != _line_at and spoken >= 0:
		_line_at = spoken
		_head_talk = 4.0
		var lines := PackedStringArray([
			"Impossible! The defense won?",
			"No. I declare a mistrial! A new one will be scheduled.",
			"Hrrmpphh. I'll be in my chambers.",
		])
		_cj_say(lines[spoken], 6.0)
	if _cj != null and _act_t >= 9.6:
		var roll := clampf((_act_t - 9.6) / 4.0, 0.0, 1.0)
		_cj.position = _cj_from.lerp(_cj_to, roll)
		_scroll_treads(delta)
	if _court_door != null:
		var opened := _act_t - 9.6
		if opened >= 0.0 and opened <= 2.0:
			_court_door.position.z = _court_door_z + 25.0 * (opened / 2.0)
		elif opened >= 3.5 and opened <= 4.5:
			_court_door.position.z = _court_door_z + 25.0 * (1.0 - (opened - 3.5))
		elif opened > 4.5:
			_court_door.position.z = _court_door_z
	if _act_t >= 14.2:
		if _cj != null:
			_cj.visible = false
		_cj_say("")
		_mode = ""
		if _boss != null:
			_boss.call("finish_cj_victory")


## The trial is over. Nothing of it stays on the screen or in the air.
func _quiet_court() -> void:
	_drop_pie()
	_hint = ""
	_court_note("")
	_evidence_count("")
	if _boss != null:
		_boss.call("paint_court_clock", -1.0)
	for lawyer in _lawyers:
		var book := lawyer.get("book") as Node3D
		if book != null and is_instance_valid(book):
			book.visible = false


## The witness thanks the toons and says what they won, once the scores are closed.
func start_cj_epilogue(boss: Node, won: PackedStringArray) -> void:
	_begin(boss)
	pose_cj_epilogue()
	_pages = PackedStringArray([
		"You did it!  Thank you for a spectacular defense!",
		"Here, take these papers the Chief Justice left behind.",
		"With it you'll be able to summon Cogs from your Cog Gallery page.",
	])
	for line in won:
		if line.strip_edges() != "":
			_pages.append(line)
	for line in (_boss.call("cj_epilogue_lines") as PackedStringArray):
		_pages.append(line)
	_page = 0
	_page_next = "leave"
	_mode = "cj_epilogue"
	_act_t = 0.0
	_lock_toon()
	play_music("epilogue")
	_witness_say(_pages[0])


func settle_cj_court() -> void:
	_show_room_scale(false)
	_retract_jury()
	_lower_podium()
	_place_cj(Vector3(-2.798, -60.0, 0.0), 0.0)
	if _witness != null and is_instance_valid(_witness):
		_witness.visible = false


## The room has a scale of its own on the same spot, without its pans.
func _show_room_scale(shown: bool) -> void:
	var court := _court()
	var room := court.get_node_or_null("LawbotCourtroom3") if court != null else null
	if room == null and court != null:
		room = court.find_child("LawbotCourtroom3", true, false)
	var scale := room.get_node_or_null("scale") as Node3D if room != null else null
	if scale != null:
		scale.visible = shown


func _retract_jury() -> void:
	_jury = _find("JuryBox")
	_reflect = _find("JuryBox_Geo_Reflect")
	if _jury != null:
		_jury_baked = _jury.position
		_jury.position = _jury_baked - Vector3(30.0, 0.0, 12.645)
		_jury_start = _jury.position
	if _reflect != null:
		_reflect_baked = _reflect.position
		var shifted := _reflect_baked - Vector3(30.0, 0.0, 12.645)
		shifted.z += 12.645
		_reflect.position = shifted
		_reflect_start = _reflect.position


func _lower_podium() -> void:
	if _podium_low:
		return
	_podium = _find("Podium")
	if _podium == null:
		return
	_podium_base = _podium.position.z
	_podium.position.z = _podium_base - 19.145
	_refl_podium = _find("Podium_Geo1_Refl")
	if _refl_podium != null:
		_refl_base = _refl_podium.position.z
	_podium_low = true


func _show_battle_props(shown: bool) -> void:
	if _scale_model != null and is_instance_valid(_scale_model):
		_scale_model.visible = shown
	for gavel in _gavels:
		var gavel_node := gavel["node"] as Node3D
		if gavel_node != null:
			gavel_node.visible = shown
	for lawyer in _lawyers:
		var lawyer_node := lawyer["node"] as Node3D
		if lawyer_node != null:
			lawyer_node.visible = shown


func _aim_witness_camera() -> void:
	if _witness == null or not _witness.visible or _root == null:
		return
	var at := _root.to_local(_witness.to_global(Vector3(0.0, 8.0, 2.0)))
	_aim_at(at, _root.to_local(_witness.to_global(Vector3(0.0, 0.0, 2.0))))


func _aim_session_camera() -> void:
	_aim_at(Vector3(-15.0, 15.0, 20.0), Vector3(-2.8, 89.0, 19.0))


## The cup at the end of the chains, which rises and falls with the scale.
func _pan_cup(which: String) -> Vector3:
	var pan := _scale_model.find_child(which, true, false) as Node3D if _scale_model != null else null
	if pan == null:
		return Vector3.INF
	var cup := pan.find_child("Scale_cup_2" if which == "defensePan" else "Scale_pan_1", true, false) as Node3D
	for item in ([cup] if cup is MeshInstance3D else (cup if cup != null else pan).find_children("*", "MeshInstance3D", true, false)):
		var mesh := item as MeshInstance3D
		return mesh.global_transform * mesh.get_aabb().get_center()
	return pan.global_position


func _on_path(shot: Dictionary, target: Vector3, reach: float) -> bool:
	var at: Vector3 = shot["at"]
	var was: Vector3 = shot.get("prev", at)
	return Geometry3D.get_closest_point_to_segment(target, was, at).distance_to(target) <= reach


func _in_pan(which: String, shot: Dictionary) -> bool:
	return _on_path(shot, _pan_cup(which), 3.8)


func _stun(index: int, mine: bool) -> void:
	# Hitting a lawyer again does not make the stun last longer.
	if float(_lawyers[index]["stun"]) > 0.0:
		return
	_lawyers[index]["stun"] = 5.0
	if mine:
		_stun_hold[index] = _clock + 1.0
		_note_act("stun", index, 0)
	_boss.call("stun_lawyer", index)


## Stars go around a stunned lawyer's head, and he drops what he was about to throw.
func _show_stun(index: int) -> void:
	var lawyer: Dictionary = _lawyers[index]
	var node := lawyer["node"] as Node3D
	var dazed := float(lawyer["stun"]) > 0.0
	var stars := lawyer.get("stars") as Node3D
	if stars == null:
		if not dazed or node == null:
			return
		var packed := load("res://assets/cogs/bosses/stun.glb") as PackedScene
		if packed == null:
			return
		stars = Node3D.new()
		node.add_child(stars)
		stars.add_child(packed.instantiate())
		# The stars are laid out for Z up, and the Cog stands along Y.
		stars.position = Vector3(0.0, float(node.get("height")) + 0.6, 0.0)
		stars.basis = Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
		lawyer["stars"] = stars
	stars.visible = dazed
	if dazed:
		_pose_stun(stars)


func _tint(root: Node3D, color: Color) -> void:
	if root == null:
		return
	if _tint_root != null and is_instance_valid(_tint_root) and _tint_root != root:
		_apply_overlay(_tint_root, null)
	_tint_root = root
	_tint_left = 0.4
	if _tint_mat == null:
		_tint_mat = StandardMaterial3D.new()
		_tint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tint_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tint_mat.albedo_color = color
	_apply_overlay(root, _tint_mat)


func _tick_tint(delta: float) -> void:
	if _tint_left <= 0.0:
		return
	_tint_left -= delta
	if _tint_left <= 0.0 and _tint_root != null and is_instance_valid(_tint_root):
		_apply_overlay(_tint_root, null)
		_tint_root = null


func _apply_overlay(root: Node, mat: Material) -> void:
	if root is GeometryInstance3D:
		(root as GeometryInstance3D).material_overlay = mat
	for child in root.get_children():
		_apply_overlay(child, mat)


func _lawyer_book(seat: Vector3, index: int) -> Node3D:
	var path := "res://assets/cog_hq/lawbook.glb"
	var book := _model_or_box(path, seat, "EvidenceBook%d" % index, Color(0.45, 0.28, 0.12), Vector3(0.45, 0.2, 0.55))
	if ResourceLoader.exists(path):
		book.scale = Vector3(0.45, 0.45, 0.45)
	book.visible = false
	return book


func _evidence_prop(at: Vector3) -> Node3D:
	var prop := _model_or_box("res://assets/cog_hq/lawbook.glb", Vector3.ZERO, "Lawbook%d" % _shots.size(), Color(0.45, 0.28, 0.12), Vector3(0.55, 0.12, 0.4))
	prop.global_position = at
	prop.scale = Vector3(0.45, 0.45, 0.45)
	return prop


## LawbotBoss shows its hints in the middle of the screen, over the toons.
func _court_note(text: String) -> void:
	if _note_label == null:
		if text == "":
			return
		var layer := CanvasLayer.new()
		layer.layer = 29
		add_child(layer)
		_note_card = _banner_card(layer)
		_note_label = _note_card.get_child(0) as Label
	_note_card.visible = text != ""
	if text == "":
		return
	# It is the same blue banner as the other game messages, between the chat and the clock.
	var view := get_viewport().get_visible_rect().size
	var big := view.y / 720.0 * _UI_SIZE.size_up()
	if text != _note_shown or not is_equal_approx(big, _note_big):
		_note_shown = text
		_note_big = big
		_note_label.text = text
		_dress_banner(_note_card, big)
	_note_card.reset_size()
	var top := view.y * 0.02
	if _BAR_ROUNDS.has(_mode):
		# The health bar has the top of the screen, then the evidence count and the
		# throwing meter. The instructions go under all three, meter or no meter.
		top = _under_count() + view.y * 0.042
	_note_card.position = Vector2((view.x - _note_card.size.x) * 0.5, top)


func _banner_card(layer: CanvasLayer) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	var words := Label.new()
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(words)
	return card


func _dress_banner(card: PanelContainer, big: float) -> void:
	var blue := Color(0.13, 0.42, 0.86)
	ToonGui.style_label(card.get_child(0) as Label, Color.WHITE, int(19.0 * big), blue.darkened(0.6), maxi(int(5.0 * big), 2))
	card.add_theme_stylebox_override("panel", _TOON_BOX.make(blue.lightened(0.22), blue, Color(1.0, 0.78, 0.2), 3.0 * big, 6.0 * big, Vector2(18.0, 8.0) * big))


## How much evidence is left, in its own small card right under the health bar.
func _evidence_count(text: String) -> void:
	if _count_card == null:
		if text == "":
			return
		var layer := CanvasLayer.new()
		layer.layer = 29
		add_child(layer)
		_count_card = _banner_card(layer)
	_count_card.visible = text != ""
	if text == "":
		return
	var view := get_viewport().get_visible_rect().size
	var big := view.y / 720.0 * _UI_SIZE.size_up()
	(_count_card.get_child(0) as Label).text = text
	if not is_equal_approx(big, _count_big):
		_count_big = big
		_dress_banner(_count_card, big)
	_count_card.reset_size()
	_count_card.position = Vector2((view.x - _count_card.size.x) * 0.5, view.y * _UNDER_BAR)
	_seat_pie_meter()


## The first free spot under the health bar and the evidence count.
func _under_count() -> float:
	var tall := get_viewport().get_visible_rect().size.y
	if _count_card != null and _count_card.visible:
		return _count_card.position.y + _count_card.size.y + tall * 0.01
	return tall * _UNDER_BAR


func _cannon_adjust(moving: bool) -> void:
	if not moving:
		if _cannon_move != null and is_instance_valid(_cannon_move):
			_cannon_move.stop()
		return
	if _cannon_move == null or not is_instance_valid(_cannon_move):
		var stream := load("res://assets/audio/sfx/MG_cannon_adjust.ogg") as AudioStream
		if stream == null:
			return
		var copy := stream.duplicate() as AudioStream
		if copy != null:
			stream = copy
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_cannon_move = AudioStreamPlayer.new()
		_cannon_move.stream = stream
		_cannon_move.volume_db = -8.0
		add_child(_cannon_move)
	if not _cannon_move.playing:
		_cannon_move.play()


func _scroll_treads(delta: float) -> void:
	var step := delta * 3.5
	if _nudge_cj_tread("left_tread", step):
		_nudge_cj_tread("right_tread", step)
		return
	var treads := _exact_child(_cj, "treads")
	if treads == null:
		return
	_tread_u += step
	_scroll_uv(treads)


## rollLeftTreads and rollRightTreads. A rising heading runs the belts one
## way, and the turn back to the toons runs them the other way.
func _scroll_cj_turn(delta: float, heading_rising: bool) -> void:
	var left_rate := -3.5 if heading_rising else 3.5
	_nudge_cj_tread("right_tread", left_rate * delta)
	_nudge_cj_tread("left_tread", -left_rate * delta)


func _nudge_cj_tread(node_name: String, amount: float) -> bool:
	if _cj == null:
		return false
	var mesh := _cj.find_child(node_name, true, false) as MeshInstance3D
	if mesh == null:
		return false
	var mat := mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		var active := mesh.get_active_material(0)
		if active is StandardMaterial3D:
			mat = (active as StandardMaterial3D).duplicate() as StandardMaterial3D
			mesh.set_surface_override_material(0, mat)
	if mat == null:
		return false
	mat.uv1_offset.x += amount
	return true


func _scroll_uv(node: Node) -> void:
	_scroll_surface(node, _tread_u)


func _scroll_surface(node: Node, amount: float) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var mat := mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat == null:
			var active := mesh.get_active_material(0)
			if active is StandardMaterial3D:
				mat = (active as StandardMaterial3D).duplicate() as StandardMaterial3D
				mesh.set_surface_override_material(0, mat)
		if mat != null:
			mat.uv1_offset.x = amount
	for child in node.get_children():
		_scroll_surface(child, amount)


## Battle three loops Ff_neutral. Contempt plays Fb_jump, and the stomp lands
## 1.21s in, only if the toon is still on the floor.
func _tick_cj_acting(delta: float) -> void:
	if _cj_jump >= 0.0:
		_cj_jump += delta
		if _pose_cj_clip("Cj_Fb_jump", _cj_jump):
			_rest_cj_head()
		else:
			_pose_cj_head(delta)
		if not _cj_boom and _cj_jump >= 1.1:
			_cj_boom = true
			_sfx("res://assets/audio/battle/ENC_cogfall_apart.ogg")
		if not _cj_landed and _cj_jump >= 1.21:
			_cj_landed = true
			var body := _body()
			if body != null and body.is_on_floor():
				fling_toon(true)
				if _boss != null:
					_boss.call("note_area_attack")
		if _cj_jump >= maxf(_cj_clip_span("Cj_Fb_jump"), 1.3):
			_cj_jump = -1.0
		return
	if _pose_cj_clip("Cj_Ff_neutral", _clock):
		_rest_cj_head()
	else:
		_pose_cj_head(delta)


func _begin_cj_jump() -> void:
	_cj_jump = 0.0
	_cj_landed = false
	_cj_boom = false
	_sfx("res://assets/cogs/bosses/audio/General_throw_miss.ogg")


func _cj_clip_span(clip: String) -> float:
	var bank := _anim_banks.get(clip, {}) as Dictionary
	var frames := int(bank.get("frames", 0))
	if frames <= 1:
		return 3.0
	return float(frames) / _cj_clip_rate(clip)


func _cj_clip_rate(clip: String) -> float:
	if not clip.begins_with("Cj_"):
		return 24.0
	if not _anim_banks.has("_cj_fps"):
		var loaded := {"Cj_Ff_neutral": 24.0, "Cj_Ff_speech": 24.0, "Cj_Ff_lookRt": 24.0, "Cj_Fb_jump": 24.0}
		var path := "res://assets/cogs/bosses/anims/clips.json"
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				for key in (parsed as Dictionary).keys():
					var row: Variant = (parsed as Dictionary)[key]
					if row is Dictionary:
						loaded[str(key)] = float((row as Dictionary).get("fps", 24.0))
		_anim_banks["_cj_fps"] = loaded
	var rates: Dictionary = _anim_banks.get("_cj_fps", {})
	return float(rates.get(clip, 24.0))


func _rest_cj_head() -> void:
	var head := _exact_child(_cj, "bossCog-head")
	if head == null:
		head = _exact_child(_cj, "head")
	if head == null:
		return
	if not head.has_meta("rest"):
		head.set_meta("rest", head.basis)
	var rest: Basis = head.get_meta("rest")
	head.basis = rest


func _pose_cj_head(delta: float) -> void:
	var head := _exact_child(_cj, "bossCog-head")
	if head == null:
		head = _exact_child(_cj, "head")
	if head == null:
		return
	if not head.has_meta("rest"):
		head.set_meta("rest", head.basis)
	_head_talk = maxf(_head_talk - delta, 0.0)
	var pitch := PI if _head_back else 0.0
	if _head_talk > 0.0:
		pitch += sin(_head_talk * 14.0) * 0.18
	var rest: Basis = head.get_meta("rest")
	head.basis = rest * Basis(Vector3.RIGHT, pitch)


func _local_actor() -> ToonActor:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("battle_actor"):
		return toon.call("battle_actor") as ToonActor
	return null


func _begin_cannon_toss() -> void:
	var holders: Array[Node3D] = []
	var mine := _local_actor()
	if mine != null:
		holders.append(mine)
	for actor in _remote_actors():
		holders.append(actor)
	for index in _cannon_pads.size():
		var pad := _cannon_pads[index]
		if pad == null:
			continue
		pad.visible = true
		pad.scale = Vector3(0.1, 0.1, 0.1)
		pad.set_meta("dest", pad.global_position)
		var holder: Node3D = holders[index] if index < holders.size() else null
		var hand := _exact_child(holder, "def_joint_right_hold") if holder != null else null
		if hand == null:
			pad.set_meta("still", true)
			continue
		pad.reparent(hand)
		pad.position = Vector3(0.2, 0.0, 0.0)
		if holder is ToonActor:
			(holder as ToonActor).pose_action("throw", 0.0)


func _toss_cannons(delta: float) -> void:
	_toss_t += delta
	if _toss_t < 2.1:
		var mine := _local_actor()
		if mine != null:
			mine.pose_action("throw", _toss_t)
		for actor in _remote_actors():
			if actor is ToonActor:
				(actor as ToonActor).pose_action("throw", _toss_t)
		return
	if _toss_t < 3.3:
		var flight := clampf((_toss_t - 2.1) / 1.2, 0.0, 1.0)
		for pad in _cannon_pads:
			if pad == null or bool(pad.get_meta("still", false)):
				continue
			if pad.get_parent() != _root:
				pad.set_meta("from", pad.global_position)
				pad.reparent(_root)
			var origin: Vector3 = pad.get_meta("from", pad.global_position)
			var dest: Vector3 = pad.get_meta("dest", origin)
			pad.global_position = origin.lerp(dest, flight)
		return
	var squash := _toss_t - 3.3
	if squash < 0.8:
		var sized := Vector3.ONE
		if squash < 0.2:
			sized = Vector3(1.1, 1.1, 0.1)
		elif squash < 0.3:
			sized = Vector3(0.9, 0.9, 0.1)
		elif squash < 0.4:
			sized = Vector3(1.0, 1.0, 0.1)
		elif squash < 0.6:
			sized = Vector3(1.0, 1.0, 1.1)
		elif squash < 0.7:
			sized = Vector3(1.0, 1.0, 0.9)
		for pad in _cannon_pads:
			if pad != null:
				pad.scale = sized
		return
	_open_cannon_round()


func _note_act(kind: String, index: int, look: int) -> void:
	if not ToonNet.networked():
		return
	_cj_act_n = maxi(_cj_act_n + 1, int(Time.get_unix_time_from_system() * 10.0) % 1000000000)
	_cj_acts.append({"n": _cj_act_n, "k": kind, "i": index, "l": look})
	while _cj_acts.size() > 12:
		_cj_acts.pop_front()


## Whoever runs the courtroom takes in what the others did, each thing once.
func _take_remote_acts() -> void:
	if not _cj_driving() or not ToonNet.networked():
		return
	var mine := ToonNet.peer_id()
	for channel in ToonNet.channels("cj-shots:"):
		var peer := channel.trim_prefix("cj-shots:").to_int()
		if not _TRIPS.boss_peers().has(peer):
			continue
		if peer == mine:
			continue
		var snap := ToonNet.latest(channel)
		if String(snap.get("round", "")) != _mode:
			continue
		var seen := int(_cj_acts_seen.get(peer, 0))
		for item in snap.get("acts", []):
			var act: Dictionary = item
			var number := int(act.get("n", 0))
			if number <= seen:
				continue
			seen = number
			var index := int(act.get("i", -1))
			if String(act.get("k", "")) == "seat":
				_seat_toon(index, int(act.get("l", 0)), false, peer)
			elif index >= 0 and index < _lawyers.size():
				_stun(index, false)
		_cj_acts_seen[peer] = seen


func _touch_lawyer_books(body: CharacterBody3D) -> void:
	if body == null:
		return
	for lawyer in _lawyers:
		if String(lawyer.get("kind", "")) != "attack" or bool(lawyer.get("hit", false)):
			continue
		if String(lawyer.get("phase", "")) != "fly":
			continue
		var book := lawyer.get("book") as Node3D
		if book == null or not book.visible:
			continue
		if book.global_position.distance_to(body.global_position + Vector3(0.0, 1.2, 0.0)) < 1.6:
			lawyer["hit"] = true
			_boss.call("note_lawyer_hit")
			if _mode != "evidence":
				return


func _cj_driving() -> bool:
	return _TRIPS.leading_boss()


func _publish_cj(delta: float) -> void:
	if not ToonNet.networked():
		return
	_cj_send = maxf(_cj_send - delta, 0.0)
	if _cj_send > 0.0:
		return
	_cj_send = 0.2
	if _cj_driving():
		ToonNet.cj_field(_cj_snapshot())
	if _mode == "evidence" or _mode == "cannon":
		ToonNet.cj_shots(_shot_snapshot())


func _cj_snapshot() -> Dictionary:
	var chairs: Array = []
	for chair in _chairs:
		chairs.append({
			"state": String(chair.get("state", "empty")),
			"fly": float(chair.get("fly", 0.0)),
			"due": float(chair.get("due", 0.0)),
			"held": bool(chair.get("held", false)),
			"look": int(chair.get("look", 0)),
			"by": int(chair.get("by", 0)),
		})
	var lawyers: Array = []
	for lawyer in _lawyers:
		var book := lawyer.get("book") as Node3D
		var at := book.global_position if book != null else Vector3.ZERO
		lawyers.append({
			"phase": String(lawyer.get("phase", "idle")),
			"t": float(lawyer.get("t", 0.0)),
			"stun": float(lawyer.get("stun", 0.0)),
			"kind": String(lawyer.get("kind", "")),
			"x": at.x, "y": at.y, "z": at.z,
			"show": book != null and book.visible,
		})
	var gavels: Array = []
	for gavel in _gavels:
		gavels.append({
			"phase": String(gavel.get("phase", "down")),
			"t": float(gavel.get("t", 0.0)),
			"step": int(gavel.get("step", 0)),
			"struck": bool(gavel.get("struck", false)),
		})
	_cj_field_n += 1
	return {
		"n": _cj_field_n,
		"round": _mode,
		"clock": _clock,
		"area": _area_seq,
		"chairs": chairs,
		"lawyers": lawyers,
		"gavels": gavels,
	}


func _shot_snapshot() -> Dictionary:
	var rows: Array = []
	for shot in _shots:
		if bool(shot.get("done", false)):
			continue
		var at: Vector3 = shot["at"]
		rows.append({"x": at.x, "y": at.y, "z": at.z})
	var air: Array = []
	for shot in _air:
		var at: Vector3 = shot["at"]
		air.append({"x": at.x, "y": at.y, "z": at.z, "h": float(shot["h"]), "look": int(shot["look"])})
	return {"round": _mode, "shots": rows, "air": air, "acts": _cj_acts.duplicate(true)}


## The shared courtroom, once for each time it is sent. A leftover from the
## round before must not move this one.
func _follow_cj_field() -> void:
	if not ToonNet.networked() or _cj_driving():
		return
	var snap := _TRIPS.boss_channel("cj-field")
	var number := int(snap.get("n", 0))
	if String(snap.get("round", "")) != _mode or number == _cj_field_seen:
		return
	_cj_field_seen = number
	if _mode == "cannon":
		_clock = float(snap.get("clock", _clock))
	_apply_cj_field()


func _apply_cj_field() -> void:
	var snap := _TRIPS.boss_channel("cj-field")
	if snap.is_empty():
		return
	var chairs: Array = snap.get("chairs", [])
	for index in mini(chairs.size(), _chairs.size()):
		var chair_row: Dictionary = chairs[index]
		var remote_state := String(chair_row.get("state", "empty"))
		if _clock < float(_chair_hold.get(index, -1.0)):
			continue
		_chairs[index]["held"] = bool(chair_row.get("held", false))
		_chairs[index]["look"] = int(chair_row.get("look", 0))
		_chairs[index]["by"] = int(chair_row.get("by", 0))
		_chairs[index]["state"] = remote_state
		_chairs[index]["fly"] = float(chair_row.get("fly", 0.0))
		_chairs[index]["due"] = float(chair_row.get("due", 0.0))
	var lawyers: Array = snap.get("lawyers", [])
	for index in mini(lawyers.size(), _lawyers.size()):
		var lawyer_row: Dictionary = lawyers[index]
		var arrived := String(lawyer_row.get("phase", "idle"))
		if arrived == "wind" and String(_lawyers[index].get("phase", "")) != "wind":
			_lawyers[index]["hit"] = false
		_lawyers[index]["phase"] = arrived
		_lawyers[index]["t"] = float(lawyer_row.get("t", 0.0))
		if _clock >= float(_stun_hold.get(index, -1.0)):
			_lawyers[index]["stun"] = float(lawyer_row.get("stun", 0.0))
		_lawyers[index]["kind"] = String(lawyer_row.get("kind", ""))
		var book := _lawyers[index].get("book") as Node3D
		if book != null:
			book.visible = bool(lawyer_row.get("show", false))
			book.global_position = Vector3(float(lawyer_row.get("x", 0.0)), float(lawyer_row.get("y", 0.0)), float(lawyer_row.get("z", 0.0)))
	var gavels: Array = snap.get("gavels", [])
	for index in mini(gavels.size(), _gavels.size()):
		var gavel_row: Dictionary = gavels[index]
		_gavels[index]["phase"] = String(gavel_row.get("phase", "down"))
		_gavels[index]["t"] = float(gavel_row.get("t", 0.0))
		var gavel_phase := String(gavel_row.get("phase", "down"))
		if gavel_phase != "stay":
			_gavels[index]["struck"] = false
		_gavels[index]["phase"] = gavel_phase
		_gavels[index]["step"] = int(gavel_row.get("step", 0))
	var area := int(snap.get("area", 0))
	if area > _seen_area:
		_seen_area = area
		_hint = "You're all in contempt of court!"
		_hint_left = 4.0
		_begin_cj_jump()


func _show_remote_shots() -> void:
	if _root == null or not ToonNet.networked():
		return
	var mine := ToonNet.peer_id()
	for channel in ToonNet.channels("cj-shots:"):
		var peer := channel.trim_prefix("cj-shots:").to_int()
		if not _TRIPS.boss_peers().has(peer):
			continue
		if peer == mine:
			continue
		var snap := ToonNet.latest(channel)
		var rows: Array = snap.get("shots", [])
		for index in rows.size():
			var row: Dictionary = rows[index]
			var the_name := "GhostBook%d_%d" % [peer, index]
			var book := _root.get_node_or_null(the_name) as Node3D
			if book == null:
				book = _evidence_prop(Vector3.ZERO)
				book.name = the_name
			book.visible = true
			book.global_position = Vector3(float(row.get("x", 0.0)), float(row.get("y", 0.0)), float(row.get("z", 0.0)))
		var extra := rows.size()
		var leftover := _root.get_node_or_null("GhostBook%d_%d" % [peer, extra])
		while leftover != null:
			leftover.name = "FreeGhost"
			leftover.queue_free()
			extra += 1
			leftover = _root.get_node_or_null("GhostBook%d_%d" % [peer, extra])


func _tick_evidence_hints(delta: float) -> void:
	if _hint_left > 0.0:
		_hint_left = maxf(_hint_left - delta, 0.0)
		if _hint_left > 0.0:
			return
		if _hint != "Touch the witness stand to get evidence." and _hint != "Press the Delete key to throw the evidence\n at the lawyers or into the scale!" and _hint != "You need to get more evidence!":
			_hint = ""
	if _hint == "You need to get more evidence!":
		_hint = "Touch the witness stand to get evidence."
		return
	if not _restocked and not _threw and _hint == "":
		_hint = "Touch the witness stand to get evidence."
	elif _restocked and not _threw and _hint == "":
		_hint = "Press the Delete key to throw the evidence\n at the lawyers or into the scale!"


func _tick_cj_judge(_delta: float, _stood: CharacterBody3D) -> void:
	if not _cj_driving():
		return
	var wave := _cj_wave(_clock)
	if wave <= 0 or wave == _judge_wave:
		return
	_judge_wave = wave
	if (_area_at < 0.0 or _clock - _area_at > 15.0) and randi_range(1, 100) <= 11:
		_area_at = _clock
		_area_seq += 1
		_hint = "You're all in contempt of court!"
		_hint_left = 4.0
		_begin_cj_jump()
		return
	if randi_range(1, 100) > 25:
		return
	var which := randi_range(0, 4)
	var line := "Order in the court!"
	if which == 0:
		line = "%s, I find you in contempt of court!" % _toon_label()
	elif which == 1:
		line = "Objection sustained!"
	elif which == 2:
		line = "Strike that from the record."
	elif which == 3:
		line = "Your appeal has been rejected. I sentence you to sadness!"
	_hint = line
	_hint_left = 4.0
	_head_talk = 4.0


func _toon_label() -> String:
	var style := ToonRoster.selected_style()
	if style != null:
		return style.display_name()
	return "Toon"


func _hit_evidence_toon(shot: Dictionary) -> bool:
	var at: Vector3 = shot["at"]
	for actor in _remote_actors():
		if not _near_point(at, actor.global_position + Vector3(0.0, 1.2, 0.0), 1.6):
			continue
		_sfx("res://assets/cog_hq/audio/LB_toonup.ogg")
		_boss.call("note_evidence_toon", int(actor.get_meta("peer")))
		return true
	return false


func pose_cj_epilogue() -> void:
	_place_witness()
	if _witness == null:
		return
	var geom := _court()
	_adopt(geom, _witness)
	_witness.visible = true
	_witness.position = Vector3(-3.0, 0.0, 0.0)
	_witness.basis = _panda_hpr(180.0, 0.0, 0.0)
	_witness.release_pose()
	if _cj != null:
		_cj.visible = false


func _place_cj(at: Vector3, heading: float) -> void:
	var geom := _court()
	if geom == null:
		return
	if _cj == null or not is_instance_valid(_cj):
		_cj = _model_or_box("res://assets/cogs/bosses/lawbot_cj.glb", Vector3.ZERO, "CjBoss", Color(0.35, 0.4, 0.55), Vector3(3.0, 8.0, 3.0))
		_solid_axle(_cj)
		_adopt(geom, _cj)
	_cj.visible = true
	_cj.position = at
	_face_cj(heading)


func _face_cj(heading: float) -> void:
	if _cj == null:
		return
	# The export faces him backward, the same way the other bosses are baked.
	_cj.basis = _panda_hpr(heading - 180.0, 0.0, 0.0)


func _place_witness() -> void:
	var geom := _court()
	if geom == null:
		return
	if _witness != null and is_instance_valid(_witness):
		return
	_witness = ToonActor.new()
	# The board above the toons reads this.
	_witness.name = "Bumpy Bumblebehr"
	geom.add_child(_witness)
	_dress_npc(_witness, _witness_style(), "story.bumpy")
	_witness.position = Vector3(54.0, 100.0, 0.0)
	_witness.basis = _panda_hpr(-90.0, 0.0, 0.0)


func _witness_style() -> ToonStyle:
	# The witness DNA string in DistributedLawbotBoss.__makeWitnessToon.
	var style := ToonStyle.new()
	style.first_name = "Bumpy"
	style.last_name = "Bumblebehr"
	style.gender = "m"
	style.head = "bss"
	style.torso = "ss"
	style.legs = "m"
	style.top_tex = 0
	style.top_color = 3
	style.bot_tex = 1
	style.bot_color = 16
	style.arm_color = 19
	style.glove_color = 0
	style.leg_color = 19
	style.head_color = 19
	return style


func _show_witness(sitting: bool) -> void:
	_place_witness()
	if _witness == null:
		return
	var edge := _find("witnessStandSeatEdge")
	if edge != null:
		_adopt(edge, _witness)
		_witness.position = Vector3(0.0, -1.15, -1.5)
		_witness.basis = _panda_hpr(180.0, 0.0, 0.0)
	_witness.visible = true
	if sitting:
		_witness.pose_action("sit", 0.0)


func _pose_witness() -> void:
	if _witness != null and is_instance_valid(_witness) and _witness.visible:
		_witness.pose_synced_loop("sit")


func _juror_key(look: int) -> String:
	return "juror.%d" % posmod(look, _JUROR_HEADS.size())


func _juror_style(look: int) -> ToonStyle:
	var style := ToonStyle.new()
	var pick := posmod(look, _JUROR_HEADS.size())
	var color: int = [17, 4, 9, 23, 12, 6, 20, 14][pick]
	style.gender = "m"
	style.head = _JUROR_HEADS[pick]
	style.torso = "ms"
	style.legs = "m"
	style.arm_color = color
	style.glove_color = 0
	style.leg_color = color
	style.head_color = color
	style.top_tex = 3
	style.top_color = 3
	style.bot_tex = 7
	style.bot_color = 2
	return style


func _seat_juror(chair: Dictionary) -> void:
	var seat := chair["node"] as Node3D
	if seat == null:
		return
	var look := int(chair.get("look", 0))
	var juror := chair.get("juror") as ToonActor
	if juror != null and int(chair.get("shown_look", -1)) == look:
		return
	if juror == null:
		juror = ToonActor.new()
		juror.name = "ToonJuror"
		seat.add_child(juror)
		chair["juror"] = juror
	# This body may have been another juror, and then their hat comes off too.
	_dress_npc(juror, _juror_style(look), _juror_key(look))
	chair["shown_look"] = look
	juror.position = Vector3(0.0, -2.5, 0.95)
	juror.basis = _panda_hpr(180.0, 0.0, 0.0)
	juror.pose_action("sit", 0.0)


func _propeller() -> Node3D:
	var packed := load("res://assets/cogs/props/propeller.glb") as PackedScene
	if packed != null:
		var prop := packed.instantiate() as Node3D
		prop.name = "Propeller"
		return prop
	return _box(Vector3.ZERO, Color(0.7, 0.7, 0.75), Vector3(0.8, 0.08, 0.8), "Propeller")


func _ride_camera(body: CharacterBody3D, ahead: Vector3) -> void:
	var cam := _camera()
	if cam == null:
		return
	var flat := ahead - body.global_position
	flat.y = 0.0
	if flat.length_squared() < 0.01:
		flat = Vector3(0.0, 0.0, -1.0)
	flat = flat.normalized()
	cam.global_position = body.global_position - flat * 12.0 + Vector3(0.0, 8.0, 0.0)
	if cam.global_position.distance_squared_to(body.global_position) > 0.04:
		cam.look_at(body.global_position + Vector3(0.0, 2.0, 0.0), Vector3.UP)


func _loop_jury() -> void:
	var path := "res://assets/cog_hq/audio/LB_jury_moves.ogg"
	if not ToonAudio.present(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if _jury_loop == null or not is_instance_valid(_jury_loop):
		_jury_loop = AudioStreamPlayer.new()
		_jury_loop.name = "JuryMoves"
		add_child(_jury_loop)
	var copy := stream.duplicate() as AudioStream
	if copy != null:
		stream = copy
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_jury_loop.stream = stream
	_jury_loop.volume_db = -6.0
	_jury_loop.play()


func _fresh_press() -> bool:
	var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	return down and not _pressed and _cool <= 0.0


func _near(body: CharacterBody3D, at: Vector3, reach: float) -> bool:
	return Vector2(body.global_position.x, body.global_position.z).distance_to(Vector2(at.x, at.z)) <= reach


func _near_point(a: Vector3, b: Vector3, reach: float) -> bool:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) <= reach


func _body() -> CharacterBody3D:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as CharacterBody3D


func _camera() -> Camera3D:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	var toon := host.get_node_or_null("ToonCamera") as Camera3D
	if toon == null:
		# The toon camera lives under PlaygroundToon, not on the room itself.
		# Missing it fell back to the room's fixed "Camera", so the view froze
		# after the crane lesson.
		toon = host.find_child("ToonCamera", true, false) as Camera3D
	if toon != null:
		return toon
	return host.find_child("Camera", true, false) as Camera3D


func _lock_toon() -> void:
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("hold_for_race"):
		toon.call("hold_for_race", true)


func _free_toon() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("hold_for_race"):
		toon.call("hold_for_race", false)


func _tell(text: String) -> void:
	_boss.call("set_round_text", text)


## The room glb root turns panda (x, y, z) into Godot (x, z, -y). Parenting a round there
## keeps it on the floor.
func _round_room() -> Node3D:
	var geom := _geometry()
	if geom != null:
		for room_name: String in ["SellbotVp", "CashbotCfo", "LawbotCj", "BossbotCeo"]:
			var converted := geom.get_node_or_null(room_name) as Node3D
			if converted != null:
				return converted
	return geom


func _geometry() -> Node3D:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Geometry") as Node3D


## The courtroom's own space. The glb's root turns its axes over, so a position
## from the original goes here and not on Geometry.
func _court() -> Node3D:
	var geom := _geometry()
	if geom == null:
		return null
	var room := geom.get_node_or_null("LawbotCj") as Node3D
	return room if room != null else geom


func _find(node_name: String) -> Node3D:
	var geom := _geometry()
	if geom == null:
		return null
	return geom.find_child(node_name, true, false) as Node3D


func _find_all(prefix: String) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var geom := _geometry()
	if geom == null:
		return found
	_collect(geom, prefix, found)
	return found


func _collect(node: Node, prefix: String, found: Array[Node3D]) -> void:
	if node is Node3D and String(node.name).begins_with(prefix):
		found.append(node)
	for child in node.get_children():
		_collect(child, prefix, found)


func _panda_box(x: float, y: float, z: float, color: Color, size: Vector3, node_name: String) -> MeshInstance3D:
	var mesh := _box(Vector3.ZERO, color, size, node_name)
	# The boss glb root converts panda (x, y, z) to Godot (x, z, -y).
	mesh.position = Vector3(x, y, z)
	return mesh


## The tread and side shells are open on the inside. With back faces culled,
## any view from low or inside the treads looks straight through them. Draw
## both faces, the way the room shows them in the original.
func _solid_treads(model: Node3D) -> void:
	if model == null:
		return
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var piece := mesh as MeshInstance3D
		var holder := String(piece.get_parent().name)
		if holder != "treads" and holder != "sides":
			continue
		for index in piece.mesh.get_surface_count():
			var mat := piece.get_active_material(index)
			if mat is BaseMaterial3D:
				var both := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				both.cull_mode = BaseMaterial3D.CULL_DISABLED
				piece.set_surface_override_material(index, both)


## The same as the V.P. gets in vp_show.gd. The belts, wheels and side shells are thin, so
## culling the far side, or swapping in a simpler shape across the room, leaves holes.
func _solid_axle(model: Node3D) -> void:
	var axle := model.find_child("joint_axle", true, false) if model != null else null
	if axle == null:
		return
	for piece: MeshInstance3D in axle.find_children("*", "MeshInstance3D", true, false):
		piece.lod_bias = 0.0
		for index: int in piece.mesh.get_surface_count():
			var paint := piece.get_active_material(index) as BaseMaterial3D
			if paint == null:
				continue
			var solid := paint.duplicate() as BaseMaterial3D
			solid.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			solid.cull_mode = BaseMaterial3D.CULL_DISABLED
			piece.set_surface_override_material(index, solid)


## _model_or_box and _box hang what they make on the round. This moves it to the
## piece it belongs to, and keeps its place as that piece's own.
func _adopt(parent: Node, node: Node3D) -> void:
	if parent == null or node == null or node.get_parent() == parent:
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	parent.add_child(node)


func _model_or_box(path: String, at: Vector3, node_name: String, color: Color, size: Vector3) -> Node3D:
	if path != "" and ResourceLoader.exists(path):
		var packed = load(path)
		if packed is PackedScene:
			var model := (packed as PackedScene).instantiate() as Node3D
			CogCloth.sharpen(model)
			model.name = node_name
			_root.add_child(model)
			model.position = at
			return model
	return _panda_box(at.x, at.y, at.z, color, size, node_name)


func _goon_model(at: Vector3, node_name: String) -> Node3D:
	var model := _model_or_box("res://assets/cog_hq/goon.glb", at, node_name, Color(0.35, 0.35, 0.4), Vector3(1.2, 1.8, 1.2))
	var body := model.get_node_or_null("Goon") as Node3D
	if body != null:
		# The arena keeps Panda's axes, so the turn the file adds would lay him down.
		body.transform = Transform3D.IDENTITY
	_GOON_LOOK.one_hat(model)
	return model


func _replace_marker(node_name: String, at: Vector3, color: Color, size: Vector3) -> void:
	var old := _root.get_node_or_null(node_name)
	if old != null:
		old.free()
	_box(at, color, size, node_name)


func _mark(at: Vector3, color: Color, size: Vector3, node_name: String) -> void:
	_box(at, color, size, node_name)


func _box(at: Vector3, color: Color, size: Vector3, node_name: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.name = node_name
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material_override = material
	_root.add_child(mesh)
	mesh.global_position = at + Vector3(0, size.y * 0.5, 0)
	return mesh


func _controls_local(root_pos: Vector3) -> Vector3:
	# controls.setPos(0, -4.9, 0) in the crane root, whose heading points at him.
	var to_boss := Vector3(120.0, -315.0, 0.0) - root_pos
	to_boss.z = 0.0
	if to_boss.length_squared() < 0.01:
		return Vector3.ZERO
	return -to_boss.normalized() * 4.9


func _controls_at(pad: Node3D) -> Vector3:
	if pad == null:
		return Vector3.ZERO
	return (pad.get_parent() as Node3D).to_global(pad.position + _controls_local(pad.position))


## Turns the whole stand toward him, with the control panel 4.9 back from the crane root.
func _shift_controls(crane: Node3D) -> void:
	var back := _controls_local(crane.position)
	crane.rotation = Vector3(0.0, 0.0, atan2(back.x, -back.y))
	var panel := _crane_panel(crane)
	if panel != null:
		panel.position = Vector3(0.0, -4.9, 0.0)


## The part that grows and shrinks to fit the Toon. The crane root never does.
func _crane_panel(crane: Node3D) -> Node3D:
	if crane == null or crane.get_child_count() == 0:
		return null
	return crane.get_child(0) as Node3D


## The lever stands in the top of the column and leans with it.
func _seat_stick(index: int) -> void:
	var stick := _root.get_node_or_null("Stick%d" % index) as Node3D
	var column := _crane_part(_root.get_node_or_null("Crane%d" % index) as Node3D, "column")
	if stick != null and column != null:
		stick.global_transform = column.global_transform


func _panda_hpr(heading: float, pitch: float, roll: float) -> Basis:
	# Panda setHpr: heading about Z, pitch about X, roll about Y.
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(heading))
	var tilt := Quaternion(Vector3(1, 0, 0), deg_to_rad(pitch))
	var twist := Quaternion(Vector3(0, 1, 0), deg_to_rad(roll))
	return Basis(twist * tilt * turn)


func _plant_goon_shadow(goon: Node3D) -> void:
	# ShadowPlacer keeps the card on the floor under the body.
	var shadow := goon.get_node_or_null("drop_shadow") as MeshInstance3D
	if shadow == null or not shadow.visible:
		return
	var up := goon.global_transform.basis.z
	if absf(up.y) < 0.001:
		return
	var floor_y := _boss_pos.y + 0.05
	shadow.position = Vector3(0.0, 0.0, (floor_y - goon.global_position.y) / up.y)
	shadow.rotation = Vector3.ZERO


func _crane_pads() -> Array[Node3D]:
	var pads: Array[Node3D] = []
	if _root == null:
		return pads
	for index in 4:
		var pad := _root.get_node_or_null("Crane%d" % index) as Node3D
		if pad != null:
			pads.append(pad)
	return pads


func _named(node_name: String) -> Array[Node3D]:
	var found: Array[Node3D] = []
	if _root == null:
		return found
	for child in _root.get_children():
		if child is Node3D and String(child.name).begins_with(node_name):
			found.append(child)
	return found


func _swing_of(index: int) -> float:
	if index == _crane:
		return _crane_h
	return float(_other_crane(index).get("h", 0.0))


func _other_crane(index: int) -> Dictionary:
	for row in _others.values():
		if int((row as Dictionary).get("crane", -1)) == index:
			return row
	return {}


func _other_holds_safe(index: int) -> Dictionary:
	for row in _others.values():
		if int((row as Dictionary).get("held", -1)) == index:
			return row
	return {}


func _other_holds_goon(index: int) -> Dictionary:
	for row in _others.values():
		if int((row as Dictionary).get("held", -1)) == 100 + index:
			return row
	return {}


func _crane_taken(index: int) -> bool:
	return not _other_crane(index).is_empty()


func _sim_owner() -> bool:
	return _TRIPS.leading_boss()


func _prepare_field() -> void:
	_driving = false
	if not ToonNet.networked():
		_driving = true
		return
	if not _sim_owner():
		_apply_field()
		return
	if not _field_ready:
		var snap := _TRIPS.boss_channel("cfo-field")
		if not snap.is_empty():
			_apply_field()
			_field_ready = true
			return
		_field_ready = true
	_driving = true


func _publish_field(delta: float) -> void:
	if not ToonNet.networked():
		return
	_field_send = maxf(_field_send - delta, 0.0)
	if _field_send > 0.0:
		return
	_field_send = 0.2
	var safes: Array = []
	for index in _safes.size():
		var safe: Dictionary = _safes[index]
		var at: Vector3 = safe.get("at", Vector3.ZERO)
		safes.append({
			"i": index,
			"x": at.x, "y": at.y, "z": at.z,
			"fall": float(safe.get("fall", 0.0)),
			"vx": float(safe.get("vx", 0.0)),
			"vy": float(safe.get("vy", 0.0)),
			"vz": float(safe.get("vz", 0.0)),
			"struck": bool(safe.get("struck", false)),
			"ground": bool(safe.get("ground", false)),
			"impact": float(safe.get("impact", 0.0)),
			"stash": bool(safe.get("stash", false)),
		})
	var goons: Array = []
	for goon in _goons:
		var spot: Dictionary = goon
		var spot_at: Vector3 = spot.get("at", Vector3.ZERO)
		var face: Vector3 = spot.get("face", Vector3(0.0, 0.0, -1.0))
		var frm: Vector3 = spot.get("from", spot_at)
		var dest: Vector3 = spot.get("to", spot_at)
		goons.append({
			"x": spot_at.x, "y": spot_at.y, "z": spot_at.z,
			"fx": face.x, "fy": face.y, "fz": face.z,
			"ax": frm.x, "ay": frm.y, "az": frm.z,
			"bx": dest.x, "by": dest.y, "bz": dest.z,
			"scale": float(spot.get("scale", 1.0)),
			"speed": float(spot.get("speed", 4.0)),
			"strength": int(spot.get("strength", 5)),
			"heal": int(spot.get("heal", 3)),
			"fov": float(spot.get("fov", 75.0)),
			"reach": float(spot.get("reach", 12.0)),
			"phase": String(spot.get("phase", "walk")),
			"live": bool(spot.get("live", true)),
			"clip": float(spot.get("clip_t", 0.0)),
			"move": float(spot.get("move", 0.0)),
			"span": float(spot.get("span", 1.0)),
			"pause": float(spot.get("pause", 0.0)),
			"door": String(spot.get("door", "")),
			"door_held": bool(spot.get("door_held", false)),
			"gen": int(spot.get("gen", 0)),
			"limp": bool(spot.get("limp", false)),
		})
	var gems: Array = []
	for gem in _treasures:
		var from: Vector3 = gem["from"]
		var land: Vector3 = gem["at"]
		gems.append({
			"id": int(gem["id"]), "heal": int(gem["heal"]), "style": int(gem["style"]),
			"ax": from.x, "ay": from.y, "az": from.z,
			"bx": land.x, "by": land.y, "bz": land.z,
		})
	ToonNet.cfo_field({
		"safes": safes,
		"goons": goons,
		"goon_left": _goon_left,
		"goon_stage": _goon_stage,
		"gems": gems,
	})


func _apply_field() -> void:
	if _root == null or _boss == null or not ToonNet.networked():
		return
	var snap := _TRIPS.boss_channel("cfo-field")
	if snap.is_empty():
		return
	var rows: Array = snap.get("safes", [])
	for row in rows:
		var data: Dictionary = row
		var index := int(data.get("i", -1))
		if index < 0 or index >= _safes.size() or _held == index:
			continue
		var safe: Dictionary = _safes[index]
		if bool(safe.get("own", false)):
			continue
		var at := Vector3(float(data.get("x", 0.0)), float(data.get("y", 0.0)), float(data.get("z", 0.0)))
		var was_ground := bool(safe.get("ground", false))
		safe["at"] = at
		safe["fall"] = float(data.get("fall", 0.0))
		safe["vx"] = float(data.get("vx", 0.0))
		safe["vy"] = float(data.get("vy", 0.0))
		safe["vz"] = float(data.get("vz", 0.0))
		safe["struck"] = bool(data.get("struck", false))
		safe["ground"] = bool(data.get("ground", false))
		safe["impact"] = float(data.get("impact", 0.0))
		safe["stash"] = bool(data.get("stash", index == 0))
		safe["pinned"] = false
		_safes[index] = safe
		if bool(safe.get("ground", false)) and not was_ground:
			_sfx("res://assets/audio/battle/AA_drop_bigweight_miss.ogg")
	var goon_rows: Array = snap.get("goons", [])
	while _goons.size() < goon_rows.size():
		_add_field_goon()
	for index in goon_rows.size():
		var goon_row: Dictionary = goon_rows[index]
		var goon: Dictionary = _goons[index]
		if float(goon.get("mine", 0.0)) > 0.0 or bool(goon.get("own", false)):
			# This toon just touched or threw it. The field has yet to hear.
			continue
		if int(goon.get("gen", 0)) != int(goon_row.get("gen", 0)):
			goon["gen"] = int(goon_row.get("gen", 0))
			goon["live"] = true
		goon["limp"] = bool(goon_row.get("limp", false))
		var was_door := bool(goon.get("door_held", false))
		var goon_at := Vector3(float(goon_row.get("x", 0.0)), float(goon_row.get("y", 0.0)), float(goon_row.get("z", 0.0)))
		if _held != 100 + index:
			goon["at"] = goon_at
		goon["from"] = Vector3(float(goon_row.get("ax", goon_at.x)), float(goon_row.get("ay", goon_at.y)), float(goon_row.get("az", goon_at.z)))
		goon["to"] = Vector3(float(goon_row.get("bx", goon_at.x)), float(goon_row.get("by", goon_at.y)), float(goon_row.get("bz", goon_at.z)))
		goon["face"] = Vector3(float(goon_row.get("fx", 0.0)), float(goon_row.get("fy", 0.0)), float(goon_row.get("fz", -1.0)))
		goon["scale"] = float(goon_row.get("scale", 1.0))
		goon["speed"] = float(goon_row.get("speed", 4.0))
		goon["strength"] = int(goon_row.get("strength", 5))
		goon["heal"] = int(goon_row.get("heal", 3))
		goon["fov"] = float(goon_row.get("fov", 75.0))
		goon["reach"] = float(goon_row.get("reach", 12.0))
		var phase := String(goon_row.get("phase", "walk"))
		var same := String(goon.get("phase", "")) == phase
		goon["phase"] = phase
		var remote_live := bool(goon_row.get("live", true))
		if not bool(goon.get("live", true)):
			remote_live = false
		elif not remote_live:
			_crush_goon(index)
			goon["live"] = false
		goon["live"] = remote_live
		if not same or phase == "collapse" or phase == "recovery" or phase == "hold":
			goon["clip_t"] = float(goon_row.get("clip", 0.0))
		goon["move"] = float(goon_row.get("move", 0.0))
		goon["span"] = float(goon_row.get("span", 1.0))
		goon["pause"] = float(goon_row.get("pause", 0.0))
		goon["door"] = String(goon_row.get("door", ""))
		var door_held := bool(goon_row.get("door_held", false))
		goon["door_held"] = door_held
		_goons[index] = goon
		if door_held and not was_door:
			_hold_cfo_door(String(goon.get("door", "")), true)
		elif was_door and not door_held:
			_hold_cfo_door(String(goon.get("door", "")), false)
		_show_field_goon(index)
	_goon_left = float(snap.get("goon_left", _goon_left))
	_goon_stage = int(snap.get("goon_stage", _goon_stage))
	var shown: Dictionary = {}
	for gem in _treasures:
		shown[int(gem["id"])] = true
	var listed: Dictionary = {}
	for gem_row in snap.get("gems", []):
		var data: Dictionary = gem_row
		var id := int(data.get("id", 0))
		listed[id] = true
		if shown.has(id) or _gone_gems.has(id):
			continue
		_show_treasure(id, int(data.get("heal", 3)), int(data.get("style", 0)),
			Vector3(float(data.get("ax", 0.0)), float(data.get("ay", 0.0)), float(data.get("az", 0.0))),
			Vector3(float(data.get("bx", 0.0)), float(data.get("by", 0.0)), float(data.get("bz", 0.0))))
	for gem in _treasures.duplicate():
		if not listed.has(int(gem["id"])):
			_take_treasure(int(gem["id"]))


func _add_field_goon() -> void:
	var index := _goons.size()
	var node := _goon_model(Vector3.ZERO, "Goon%d" % index)
	_add_goon_shadow(node)
	_goons.append({
		"at": Vector3.ZERO,
		"from": Vector3.ZERO,
		"to": Vector3.ZERO,
		"phase": "walk",
		"live": true,
		"door_held": false,
		"door": "",
		"face": Vector3(0.0, 0.0, -1.0),
		"clip_t": 0.0,
		"scale": 1.0,
		"cone": _make_goon_cone(),
	})


## Draws one goon where it stands, or under the magnet that has it.
func _show_field_goon(index: int) -> void:
	if index < 0 or index >= _goons.size() or _root == null:
		return
	var goon: Dictionary = _goons[index]
	var node := _root.get_node_or_null("Goon%d" % index) as Node3D
	if node == null:
		return
	var live := bool(goon.get("live", true))
	node.visible = live
	if not live:
		_hide_goon_cone(goon)
		return
	var rider := _other_holds_goon(index)
	var mine := _held == 100 + index
	var carrying := mine or not rider.is_empty()
	goon["carried"] = carrying
	var at: Vector3 = goon["at"]
	if carrying:
		at = _held_point() if mine else _hang_point(int(rider.get("crane", 0)), 100 + index)
		goon["at"] = at
	var scale := float(goon.get("scale", 1.0))
	var phase := String(goon.get("phase", "walk"))
	node.scale = Vector3.ONE * scale
	_yaw_goon(node, goon.get("face", Vector3(0.0, 0.0, -1.0)))
	if carrying:
		var hang := _hang_of(_crane if mine else int(rider.get("crane", 0)))
		node.global_basis = Basis(Quaternion(Vector3.UP, -hang)) * node.global_basis
		node.global_position = at
	else:
		if _driving or bool(goon.get("own", false)) or node.global_position.distance_to(at) > 15.0:
			node.global_position = at
		else:
			node.global_position = node.global_position.lerp(at, clampf(get_process_delta_time() * 10.0, 0.0, 1.0))
	_pose_battle_goon(node, goon)
	var shadow := node.get_node_or_null("drop_shadow") as MeshInstance3D
	if shadow != null:
		shadow.visible = not carrying
	_plant_goon_shadow(node)
	# hideRadar. It shows only while the goon walks.
	_aim_goon_cone(goon, at, phase == "walk" and not carrying)
	_goons[index] = goon


func _remote_actors() -> Array[Node3D]:
	var found: Array[Node3D] = []
	if _boss == null:
		return found
	var host := _boss.get_parent()
	if host == null:
		return found
	var local := ToonNet.peer_id()
	for node in _TRIPS.others(host):
		if not node.has_meta("peer"):
			continue
		var peer := int(node.get_meta("peer"))
		if peer <= 0 or peer == local:
			continue
		var actor := node as Node3D
		if actor != null:
			found.append(actor)
	return found


func _read_cranes() -> void:
	_others.clear()
	if not ToonNet.networked():
		return
	var me := ToonNet.peer_id()
	for channel in ToonNet.channels("cfo-crane:"):
		var row := ToonNet.latest(channel)
		var peer := int(row.get("peer", channel.trim_prefix("cfo-crane:").to_int()))
		if not _TRIPS.boss_peers().has(peer):
			continue
		if peer == me:
			if _crane >= 0 and int(row.get("crane", -1)) < 0 and int(row.get("seq", 0)) == _sent_seq and _sent_seq > 0:
				_leave_crane()
			continue
		_apply_remote_drop(peer, row)
		_apply_remote_notes(peer, row)
		if int(row.get("crane", -1)) >= 0:
			_others[peer] = row


func _apply_remote_drop(peer: int, row: Dictionary) -> void:
	var token := int(row.get("drop", 0))
	if token <= 0 or int(_drops_seen.get(peer, 0)) == token:
		return
	_drops_seen[peer] = token
	if not _sim_owner():
		return
	var index := int(row.get("drop_safe", -1))
	var goon := int(row.get("drop_goon", -1))
	var thing: Dictionary = {}
	if goon >= 0 and goon < _goons.size():
		thing = _goons[goon]
		if not bool(thing.get("live", true)):
			return
		thing["phase"] = "fly"
		thing["limp"] = bool(row.get("limp", false))
		thing["carried"] = false
	elif index >= 0 and index < _safes.size() and index != _helmet_was:
		thing = _safes[index]
		thing["fall"] = 1.0
		thing["pinned"] = false
	else:
		return
	thing["at"] = Vector3(float(row.get("sx", 0.0)), float(row.get("sy", 0.0)), float(row.get("sz", 0.0)))
	thing["vx"] = float(row.get("dx", 0.0))
	thing["vy"] = float(row.get("dy", 0.0))
	thing["vz"] = float(row.get("dz", 0.0))
	thing["struck"] = false
	thing["ground"] = false
	thing["impact"] = 0.0
	# Whoever threw it says what it hit. This copy only has to end up in the same spot.
	thing["own"] = false


func _apply_remote_notes(peer: int, row: Dictionary) -> void:
	var seen := int(_notes_seen.get(peer, 0))
	var newest := seen
	for item in row.get("notes", []):
		var note: Dictionary = item
		var id := int(note.get("id", 0))
		if id <= seen:
			continue
		newest = maxi(newest, id)
		if not _sim_owner():
			continue
		var what := String(note.get("what", ""))
		var index := int(note.get("i", -1))
		if what == "take":
			_gone_gems[index] = true
			_take_treasure(index)
			_field_send = 0.0
			continue
		if index < 0 or index >= _goons.size() or not bool(_goons[index].get("live", true)):
			continue
		_field_send = 0.0
		if what == "kill":
			_crush_goon(index)
		elif what == "stun":
			_stun_goon(index)
			_drop_treasure(_goons[index]["at"], int(_goons[index].get("heal", 3)))
		elif what == "zap":
			_goons[index]["phase"] = "attack"
			_goons[index]["clip_t"] = 5.0
	_notes_seen[peer] = newest


func _share_crane(force: bool, delta: float = 0.0) -> void:
	if not ToonNet.networked():
		return
	_drop_left = maxf(_drop_left - delta, 0.0)
	_crane_send = maxf(_crane_send - delta, 0.0)
	if not force and _crane_send > 0.0:
		return
	_crane_send = 0.2
	_crane_seq += 1
	_sent_seq = _crane_seq
	var state := {
		"want": _crane,
		"seq": _crane_seq,
		"notes": _notes_out(),
		"h": _crane_h,
		"y": _crane_y,
		"mx": _magnet.x,
		"my": _magnet.y,
		"mz": _magnet.z,
		"held": _held,
	}
	if _drop_left > 0.0:
		for key in _drop_row.keys():
			state[key] = _drop_row[key]
	ToonNet.cfo_crane(state)


func _leave_crane() -> void:
	if _held >= 0:
		_release_held()
	_magnet_live = false
	if _crane >= 0 and _crane < _rig.size():
		_rig[_crane]["h"] = _crane_h
		_rig[_crane]["y"] = _crane_y
		_crane_rest[_crane] = 5.0
	_end_crane_fit()
	_crane = -1
	_mount_left = 0.0
	_cool = 0.6
	_clear_lever()
	_release_camera()
	_free_toon()
	_share_now()


func _cfo_room_peers() -> Array[int]:
	return _TRIPS.boss_peers()


## The crane root's heading. It looks at the middle of the vault, wherever he is.
func _crane_forward(pad: Node3D) -> Vector3:
	var ahead := _panda_world(_CFO_SPOT) - pad.global_position
	ahead.y = 0.0
	return ahead.normalized() if ahead.length_squared() > 0.01 else Vector3(0.0, 0.0, -1.0)


func _pose_cranes(delta: float) -> void:
	# The hinge is (0, -17.6, 38.5) from the crane root. The arm turns there, and
	# the carriage at its tip slides 8 to 25 out, with the arm trailing behind.
	var pads := _crane_pads()
	for index in mini(pads.size(), _rig.size()):
		var pad := pads[index]
		var rig: Dictionary = _rig[index]
		var forward := _crane_forward(pad)
		var row := _other_crane(index)
		if index == _crane:
			rig["h"] = _crane_h
			rig["y"] = _crane_y
		elif not row.is_empty():
			var blend := clampf(delta * 10.0, 0.0, 1.0)
			rig["h"] = lerpf(float(rig["h"]), float(row.get("h", 0.0)), blend)
			rig["y"] = lerpf(float(rig["y"]), float(row.get("y", 20.0)), blend)
		var the_aim := forward.rotated(Vector3.UP, -deg_to_rad(float(rig["h"])))
		var side := the_aim.cross(Vector3.UP).normalized()
		var hinge := pad.global_position + Vector3.UP * 38.5 - forward * 17.6
		var carriage := hinge + the_aim * float(rig["y"])
		if index == _crane and _crane_limit:
			carriage += side * sin(_clock * 79.0) * 0.05 + Vector3.UP * sin(_clock * 70.0) * 0.02
		var arm := _root.get_node_or_null("Arm%d" % index) as Node3D
		if arm != null:
			arm.global_basis = Basis(side, the_aim, Vector3.UP)
			arm.global_position = carriage
		if index != _fit_crane:
			_seat_stick(index)
		var top := carriage + Vector3.DOWN
		var hung := top + Vector3.DOWN * 20.0
		var mid := top + Vector3.DOWN * 40.0 / 3.0
		var high := top + Vector3.DOWN * 20.0 / 3.0
		if index == _crane:
			_drop_aim = forward
			_swing_cable(top, delta)
			high = _link_p[0]
			mid = _link_p[1]
			hung = _link_p[2]
			_magnet = hung
			_follow_crane_shadow(Vector3(carriage.x, pad.global_position.y, carriage.z), the_aim)
		elif not row.is_empty():
			var told := Vector3(float(row.get("mx", hung.x)), float(row.get("my", hung.y)), float(row.get("mz", hung.z)))
			hung = (rig.get("at", told) as Vector3).lerp(told, clampf(delta * 10.0, 0.0, 1.0))
			mid = top.lerp(hung, 2.0 / 3.0)
			high = top.lerp(hung, 1.0 / 3.0)
		var moved: bool = not rig.has("top") or (rig["top"] as Vector3).distance_squared_to(top) > 0.000001 or (rig["at"] as Vector3).distance_squared_to(hung) > 0.000001
		rig["top"] = top
		rig["mid"] = mid
		rig["at"] = hung
		_rig[index] = rig
		if moved or index == _crane:
			var magnet := _root.get_node_or_null("Magnet%d" % index) as Node3D
			if magnet != null:
				magnet.global_position = hung
				_aim_magnet(magnet, hung, mid)
			_draw_rope([top, high, mid, hung], "Rope%d" % index)
	if _crane < 0:
		_hide_crane_shadow()


func _point_arm(pad: Node3D, node_name: String, swing: float) -> Vector3:
	var the_aim := _crane_forward(pad).rotated(Vector3.UP, -deg_to_rad(swing))
	var node := _root.get_node_or_null(node_name) as Node3D
	if node != null:
		var fitting := _fit_crane >= 0 and node_name == "Stick%d" % _fit_crane
		if not fitting:
			if node_name.begins_with("Stick"):
				node.global_position = _controls_at(pad)
			else:
				node.global_position = pad.global_position
		_point_arm_node(node, the_aim)
	return the_aim


func _point_arm_node(node: Node3D, the_aim: Vector3) -> void:
	# The arm runs about 44 units along local -Y, and local +Z is up.
	var flat := Vector3(the_aim.x, 0.0, the_aim.z)
	if flat.length_squared() < 0.0001:
		return
	flat = flat.normalized()
	var side := flat.cross(Vector3.UP)
	if side.length_squared() < 0.0001:
		return
	node.global_basis = Basis(-side.normalized(), -flat, Vector3.UP)


func _aim_magnet(magnet: Node3D, at: Vector3, above: Vector3) -> void:
	# magnet.lookAt(middleLink, up panda (1, 1, 1)), then the model's own
	# setHpr(90, 45, 90), which leaves its gripper end pointing down the cable.
	var ahead := above - at
	if ahead.length_squared() < 0.0001:
		return
	ahead = ahead.normalized()
	var side := ahead.cross(Vector3(1.0, 1.0, -1.0))
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT
	side = side.normalized()
	var look := Basis(side, ahead, side.cross(ahead))
	var hpr := Basis(Vector3(0, 0, 1), PI * 0.5) * Basis(Vector3(1, 0, 0), PI * 0.25) * Basis(Vector3(0, 1, 0), PI * 0.5)
	magnet.global_basis = look * hpr


func _swing_cable(top: Vector3, delta: float) -> void:
	# Three links under the carriage. Gravity is 32, and each one stays within a
	# third of the cable from the one above it. The shells rub a little when the
	# cable is tight, more so with something heavy on the magnet.
	var reach := 20.0 / 3.0
	if not _cable_ready:
		for index in 3:
			_link_p[index] = top + Vector3.DOWN * reach * float(index + 1)
			_link_v[index] = Vector3.ZERO
		_cable_ready = true
	# craneFrictionCoef. The bare magnet's own 0.1 let it swing about for so long
	# that lining it up over a safe took luck.
	var rub := 0.2
	if _held >= 100:
		rub = 0.15
	var time := minf(delta, 0.1)
	if time <= 0.0:
		return
	var count := ceili(time * 120.0)
	var step := time / float(count)
	var start := top if _link_top == Vector3.ZERO else _link_top
	if start.distance_to(top) > 3.0:
		start = top
	for pass_at in count:
		var anchor := start.lerp(top, float(pass_at + 1) / float(count))
		for index in 3:
			_link_v[index] += Vector3.DOWN * 32.0 * step
			_link_p[index] += _link_v[index] * step
			var span := _link_p[index] - anchor
			var length := span.length()
			if length > reach:
				var along := span / length
				_link_p[index] = anchor + along * reach
				var outward := _link_v[index].dot(along)
				if outward > 0.0:
					_link_v[index] -= along * outward
					_link_v[index] = _link_v[index].move_toward(Vector3.ZERO, rub * outward)
			anchor = _link_p[index]
	_link_top = top


func _begin_crane_fit(index: int) -> void:
	# accomodateToon. Scale, then slide the column to the hand and the platform to the feet.
	if _fit_crane >= 0 and _fit_crane != index:
		_set_crane_scale(_fit_crane, 1.0)
		_reset_crane_slide(_fit_crane)
	_fit_from = _crane_scale_now(index)
	_fit_crane = index
	_fit_to = _toon_body_scale()
	_fit_left = 0.5
	_fit_span = 0.5
	_fit_locked = false
	var crane := _root.get_node_or_null("Crane%d" % index) as Node3D if _root != null else null
	var column := _crane_part(crane, "column")
	var bottom := _crane_part(crane, "bottom")
	_fit_column_from = _part_rest(column)
	_fit_column_to = _fit_column_from
	_fit_bottom_from = _part_rest(bottom)
	_fit_bottom_to = _fit_bottom_from


func _end_crane_fit() -> void:
	if _fit_crane < 0:
		return
	var index := _fit_crane
	_fit_from = _crane_scale_now(index)
	_fit_to = 1.0
	_fit_left = 1.0
	_fit_span = 1.0
	_fit_locked = true
	var crane := _root.get_node_or_null("Crane%d" % index) as Node3D if _root != null else null
	var column := _crane_part(crane, "column")
	var bottom := _crane_part(crane, "bottom")
	if column != null:
		_fit_column_from = column.position
	_fit_column_to = _part_rest(column)
	if bottom != null:
		_fit_bottom_from = bottom.position
	_fit_bottom_to = _part_rest(bottom)


func _toon_body_scale() -> float:
	var actor := _toon_actor() as Node3D
	if actor == null:
		return 1.0
	var scale := actor.transform.basis.get_scale().y
	if scale < 0.2:
		return 1.0
	return scale


func _crane_scale_now(index: int) -> float:
	if _root == null:
		return 1.0
	var panel := _crane_panel(_root.get_node_or_null("Crane%d" % index) as Node3D)
	if panel == null:
		return 1.0
	return panel.scale.y


func _apply_crane_fit(delta: float) -> void:
	if _fit_crane < 0 or _root == null:
		return
	if _fit_left > 0.0:
		_fit_left = maxf(_fit_left - delta, 0.0)
	var span := maxf(_fit_span, 0.01)
	var along := 1.0 - clampf(_fit_left / span, 0.0, 1.0)
	var eased := along * along * (3.0 - 2.0 * along)
	var crane := _root.get_node_or_null("Crane%d" % _fit_crane) as Node3D
	var restoring := is_equal_approx(_fit_to, 1.0)
	if crane != null and not restoring and not _fit_locked:
		_measure_fit_targets(crane)
		if _lever == "leverNeutral" or (_fit_left <= 0.0 and _lever != "leverReach"):
			_fit_locked = true
	var amount := lerpf(_fit_from, _fit_to, eased)
	_set_crane_scale(_fit_crane, amount)
	if crane != null:
		var column := _crane_part(crane, "column")
		var bottom := _crane_part(crane, "bottom")
		if column != null:
			column.position = _fit_column_from.lerp(_fit_column_to, eased)
		if bottom != null:
			bottom.position = _fit_bottom_from.lerp(_fit_bottom_to, eased)
	_seat_stick(_fit_crane)
	if _crane == _fit_crane:
		_aim_stick_at_hand()
	if _fit_left <= 0.0 and _crane < 0 and restoring:
		_reset_crane_slide(_fit_crane)
		_fit_crane = -1


func _set_crane_scale(index: int, amount: float) -> void:
	var panel := _crane_panel(_root.get_node_or_null("Crane%d" % index) as Node3D)
	if panel != null:
		panel.scale = Vector3.ONE * amount


func _crane_part(crane: Node3D, part_name: String) -> Node3D:
	if crane == null:
		return null
	return crane.find_child(part_name, true, false) as Node3D


func _part_rest(part: Node3D) -> Vector3:
	if part == null:
		return Vector3.ZERO
	if not part.has_meta("fit_rest"):
		part.set_meta("fit_rest", part.position)
	return part.get_meta("fit_rest")


func _reset_crane_slide(index: int) -> void:
	if _root == null:
		return
	var crane := _root.get_node_or_null("Crane%d" % index) as Node3D
	var column := _crane_part(crane, "column")
	var bottom := _crane_part(crane, "bottom")
	if column != null:
		column.position = _part_rest(column)
	if bottom != null:
		bottom.position = _part_rest(bottom)
	_seat_stick(index)


func _measure_fit_targets(crane: Node3D) -> void:
	var actor := _toon_actor()
	if actor == null:
		return
	var panel := _crane_panel(crane)
	var column := _crane_part(crane, "column")
	var bottom := _crane_part(crane, "bottom")
	if panel == null or column == null or bottom == null:
		return
	var saved := panel.scale
	panel.scale = Vector3.ONE * _fit_to
	var space := column.get_parent() as Node3D
	var grip := space.to_local(actor.right_glove())
	var feet := space.to_local(actor.global_position)
	panel.scale = saved
	# One unit down the leaning column from his hand, and the foot stays in line with it.
	var lean := column.basis.orthonormalized()
	_fit_column_to = grip - lean.z
	var rest := Transform3D(lean, _part_rest(column)).affine_inverse() * _part_rest(bottom)
	var slid := Transform3D(lean, _fit_column_to)
	var foot := slid * rest
	foot.z = feet.z
	_fit_bottom_to = slid * Vector3(rest.x, rest.y, (slid.affine_inverse() * foot).z)


func _draw_rope(points: Array, rope_name: String) -> void:
	# RopeNode tube, thickness 0.5, three slices, MagnetControl at (0.83, 0.01) scale (0.15, 0.13).
	if _root == null or points.size() < 2:
		return
	var rope := _root.get_node_or_null(rope_name) as MeshInstance3D
	if rope == null:
		rope = MeshInstance3D.new()
		rope.name = rope_name
		var paint := StandardMaterial3D.new()
		var tex := load("res://assets/cog_hq/magnet_control.jpg") as Texture2D
		if tex != null:
			paint.albedo_texture = tex
		else:
			paint.albedo_color = Color(0.55, 0.57, 0.62)
		paint.uv1_scale = Vector3(0.15, 0.13, 1.0)
		paint.uv1_offset = Vector3(0.83, 0.01, 0.0)
		paint.texture_repeat = true
		paint.roughness = 0.45
		paint.metallic = 0.35
		rope.material_override = paint
		rope.mesh = ImmediateMesh.new()
		_root.add_child(rope)
	var mesh := rope.mesh as ImmediateMesh
	if mesh == null:
		return
	mesh.clear_surfaces()
	var local: Array[Vector3] = []
	for point in points:
		local.append(_root.to_local(point as Vector3))
	var length := 0.01
	for index in local.size() - 1:
		length += local[index].distance_to(local[index + 1])
	var sides := 3
	var radius := 0.25
	var rings: Array[Dictionary] = []
	var walked := 0.0
	for index in local.size():
		var forward := Vector3.UP
		if index < local.size() - 1:
			forward = local[index + 1] - local[index]
		elif index > 0:
			forward = local[index] - local[index - 1]
		if forward.length_squared() < 0.0001:
			forward = Vector3.UP
		forward = forward.normalized()
		var hint := Vector3(0.0, -1.0, 0.0)
		if absf(forward.dot(hint)) > 0.95:
			hint = Vector3.UP
		var side := hint.cross(forward)
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT.cross(forward)
		side = side.normalized()
		var up := forward.cross(side).normalized()
		rings.append({"at": local[index], "side": side, "up": up, "v": walked / length})
		if index < local.size() - 1:
			walked += local[index].distance_to(local[index + 1])
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in rings.size() - 1:
		var a: Dictionary = rings[index]
		var b: Dictionary = rings[index + 1]
		for slice in sides:
			var u0 := float(slice) / float(sides)
			var u1 := float(slice + 1) / float(sides)
			var a0 := _rope_point(a, slice, sides, radius)
			var a1 := _rope_point(a, slice + 1, sides, radius)
			var b0 := _rope_point(b, slice, sides, radius)
			var b1 := _rope_point(b, slice + 1, sides, radius)
			_rope_vertex(mesh, a0, u0, float(a["v"]))
			_rope_vertex(mesh, b0, u0, float(b["v"]))
			_rope_vertex(mesh, b1, u1, float(b["v"]))
			_rope_vertex(mesh, a0, u0, float(a["v"]))
			_rope_vertex(mesh, b1, u1, float(b["v"]))
			_rope_vertex(mesh, a1, u1, float(a["v"]))
	mesh.surface_end()
	rope.visible = true


func _rope_point(ring: Dictionary, slice: int, sides: int, radius: float) -> Vector3:
	var angle := TAU * float(slice) / float(sides)
	var at: Vector3 = ring["at"]
	var side: Vector3 = ring["side"]
	var up: Vector3 = ring["up"]
	return at + (side * cos(angle) + up * sin(angle)) * radius


func _rope_vertex(mesh: ImmediateMesh, point: Vector3, u: float, v: float) -> void:
	mesh.surface_set_uv(Vector2(u, v))
	mesh.surface_add_vertex(point)


func _tick_cfo_intro(delta: float) -> void:
	# makeIntroductionMovie, after the elevator doors. The first 7 seconds are
	# the open doors and the hold looking out at Mata, matching the reference.
	if _intro_done or _root == null or _boss == null:
		return
	var t := _clock
	if _door_base.is_empty() and t > 0.05:
		_bind_doors()
	_bind_elev()
	_tick_elev_doors(t)
	_seat_cfo_toon()
	_wear_mata()
	var roll := 35.0 / 7.5
	var turn := 90.0 / 20.0
	var boss_at := 11.0
	var discover := boss_at + roll + turn
	var imposters := discover + 1.5
	var suits := imposters + 4.0
	var mata_suit := suits + 2.0
	var busy := mata_suit + 1.0
	var run_at := busy + 1.0
	var get_them := run_at + 4.0
	const PRELUDE := 7.0
	if t < PRELUDE:
		_place_mata(Vector3(94.0, -220.0, 0.0), 110.0, false, false, delta)
		_aim_elevator()
		_lock_toon()
		if t >= 0.05 and _once("elev_slide"):
			_sfx("res://assets/cog_hq/audio/CHQ_FACT_door_open_sliding.ogg")
		if t >= 3.0 and _once("elev_final"):
			_sfx("res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg")
		return
	var m := t - PRELUDE
	var cfo := _root.get_node_or_null("CFO") as Node3D
	_tag_cfo(cfo)
	if cfo != null:
		if m < boss_at:
			cfo.position = Vector3(120.0, -195.0, 0.0)
			_face_cfo(cfo, 180.0)
		elif m < boss_at + roll:
			var along := (m - boss_at) / roll
			cfo.position = Vector3(120.0, lerpf(-195.0, -230.0, along), 0.0)
			_face_cfo(cfo, 180.0)
			_scroll_cfo_belts(3.5, 3.5, delta)
		elif m < discover:
			var along := (m - boss_at - roll) / turn
			cfo.position = Vector3(120.0, -230.0, 0.0)
			_face_cfo(cfo, lerpf(180.0, 90.0, along))
			_scroll_cfo_belts(3.5, -3.5, delta)
		else:
			cfo.position = Vector3(120.0, -230.0, 0.0)
			_face_cfo(cfo, 90.0)
		if m >= boss_at:
			_tick_cfo_anim(delta)
	var door_close := run_at + 1.0
	if m < 6.0:
		_rise(_door2, 0.0)
	elif m < 9.0:
		_rise(_door2, _span(m, 6.0, 9.0, 0.0, 30.0))
	elif m < door_close:
		_rise(_door2, 30.0)
	else:
		_rise(_door2, _span(m, door_close, door_close + 3.0, 30.0, 0.0))
	if m < 9.0:
		_rise(_door1, 0.0)
	elif m < 11.0:
		_rise(_door1, _span(m, 9.0, 11.0, 0.0, 30.0))
	elif m < 14.0:
		_rise(_door1, 30.0)
	else:
		_rise(_door1, _span(m, 14.0, 17.0, 30.0, 0.0))
	_tick_intro_goons(m, delta)
	var spot := Vector3(94.0, -220.0, 0.0)
	var heading := 110.0
	var moving := false
	var jumping := false
	if m < 3.0:
		pass
	elif m < 6.0:
		var along := (m - 3.0) / 3.0
		spot = Vector3(94.0, -220.0, 0.0).lerp(Vector3(120.0, -255.0, 0.0), along)
		heading = _lerp_deg(110.0, 180.0, clampf(m - 3.0, 0.0, 1.0))
		moving = true
	elif m < run_at:
		spot = Vector3(120.0, -255.0, 0.0)
		heading = 0.0 if m >= 9.0 else 180.0
	elif m < run_at + 1.0:
		spot = Vector3(120.0, -255.0, 0.0)
		heading = _lerp_deg(0.0, 180.0, m - run_at)
		moving = true
	elif m < run_at + 2.5:
		var along := (m - run_at - 1.0) / 1.5
		spot = Vector3(120.0, -255.0, 0.0).lerp(Vector3(109.0, -294.0, 0.0), along)
		heading = 180.0
		moving = true
	else:
		var along := clampf((m - run_at - 2.5) / 1.5, 0.0, 1.0)
		spot = Vector3(109.0, -294.0, 0.0).lerp(Vector3(93.935, -341.065, 2.0), along)
		heading = 180.0
		moving = true
		jumping = true
	if m >= run_at and _mata != null:
		_mata.set_meta("intro_slip", false)
		if _once("release_mata") and _mata.has_method("release_pose"):
			_mata.call("release_pose")
	_place_mata(spot, heading, moving, jumping, delta)
	if m >= mata_suit + 0.3 and _once("mata_pop"):
		_drop_mata_suit()
		if _mata != null:
			_mata.set_meta("intro_slip", true)
			_mata.set_meta("slip_at", m)
	if _mata != null and bool(_mata.get_meta("intro_slip", false)) and _mata.has_method("pose_action"):
		_mata.call("pose_action", "slip-backward", m - float(_mata.get_meta("slip_at", m)))
	if m >= suits + 0.3 and _once("player_pop"):
		_pop_player()
	_pose_player_slip(m, suits + 0.3)
	if m < 3.0:
		_aim_movie(Vector3(82.0, -219.0, 5.0), 267.0, 0.0)
	elif m < 9.0:
		var along := clampf((m - 3.0) / 4.0, 0.0, 1.0)
		_aim_movie(Vector3(82.0, -219.0, 5.0).lerp(Vector3(108.0, -244.0, 4.0), along), _lerp_deg(267.0, 211.5, along), 0.0)
	elif m < discover:
		_aim_movie(Vector3(61.1, -228.8, 10.2), -90.0, 0.0)
	elif m < imposters:
		var along := clampf((m - discover) / 1.5, 0.0, 1.0)
		_aim_movie(Vector3(61.1, -228.8, 10.2).lerp(Vector3(93.3, -230.0, 0.7), along), _lerp_deg(-90.0, -92.9, along), lerpf(0.0, 39.7, along), lerpf(0.0, 8.3, along))
	elif m < suits:
		_aim_movie(Vector3(93.3, -230.0, 0.7), -92.9, 39.7, 8.3)
	elif m < mata_suit:
		_aim_movie(Vector3(113.0, -228.0, 10.0), 90.0, 0.0)
	elif m < get_them:
		_aim_movie(Vector3(133.0, -243.0, 5.0), 143.0, 0.0)
	else:
		_aim_movie(Vector3(93.3, -230.0, 0.7), -92.9, 39.7, 8.3)
	if _movie_cam != null:
		_movie_cam.fov = _panda_fov(60.0)
	_lock_toon()
	_speak_at(m, 0.0, "Hey, you made it!  Follow me to the main vault before the C.F.O. finds us!", false, _mata)
	_quiet_at(m, 5.0, _mata)
	_speak_at(m, 9.0, "Blast it!  We're too late!", false, _mata)
	_quiet_at(m, 14.0, _mata)
	_speak_at(m, discover, "Ah-HAH!", true, cfo)
	_speak_at(m, imposters, "I thought I smelled something a little toony in here!  Imposters!", true, cfo)
	_quiet_at(m, suits, cfo)
	_speak_at(m, busy, "Keep him busy!  I'm going to set a trap!", false, _mata)
	_quiet_at(m, get_them, _mata)
	_speak_at(m, get_them, "Get them!!!", true, cfo)
	if m >= get_them and _once("eyes"):
		if _mata != null and _mata.has_method("set_expression"):
			_mata.call("set_expression", "normal")
		var actor := _toon_actor()
		if actor != null:
			actor.set_expression("normal")
	_quiet_at(m, get_them + 2.0, cfo)
	if m >= get_them + 2.0:
		_intro_done = true
		_mode = ""
		_boss.call("cfo_intro_done")


func finish_cfo_intro() -> void:
	_intro_done = true
	if _mode == "cfo_intro":
		_mode = ""
	_drop_mata_suit()
	_bubble(_mata, "", "")
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	_bubble(cfo, "", "")
	if _boss != null:
		_boss.call("set_round_text", "")
	var actor := _toon_actor()
	if actor != null:
		actor.release_pose()
		actor.set_expression("normal")
	if _boss != null:
		var host := _boss.get_parent()
		var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
		if toon != null and toon.has_method("clear_disguise"):
			toon.call("clear_disguise")
	for cone in _intro_cones:
		if cone != null and is_instance_valid(cone):
			cone.queue_free()
	_intro_cones.clear()
	if _elev_left != null and is_instance_valid(_elev_left):
		_elev_left.position.x = _elev_left_x
	if _elev_right != null and is_instance_valid(_elev_right):
		_elev_right.position.x = _elev_right_x
	_release_camera()
	_free_toon()
	_reset_doors()
	if _mata != null:
		_mata.visible = false
	if _root == null:
		return
	for index in 3:
		var goon := _root.get_node_or_null("IntroGoon%d" % index) as Node3D
		if goon != null:
			goon.visible = false


func _once(key: String) -> bool:
	if _intro_said.has(key):
		return false
	_intro_said[key] = true
	return true


func _lerp_deg(from_h: float, to_h: float, along: float) -> float:
	return from_h + wrapf(to_h - from_h, -180.0, 180.0) * clampf(along, 0.0, 1.0)


func _bind_elev() -> void:
	if _elev != null and is_instance_valid(_elev):
		return
	_elev = _find("elevator_origin")
	if _elev == null:
		return
	_elev_left = _elev.find_child("left_door", true, false) as Node3D
	_elev_right = _elev.find_child("right_door", true, false) as Node3D
	if _elev_left != null:
		_elev_left_x = _elev_left.position.x
	if _elev_right != null:
		_elev_right_x = _elev_right.position.x


func _tick_elev_doors(t: float) -> void:
	# ELEVATOR_CFO. Open is the exported rest. Closed is width 8.166, over 3 seconds.
	if _elev_left == null or _elev_right == null:
		return
	var along := 1.0
	if t < 3.0:
		var u := clampf(t / 3.0, 0.0, 1.0)
		along = 1.0 - (1.0 - u) * (1.0 - u)
	_elev_left.position.x = lerpf(_elev_left_x + 8.166, _elev_left_x, along)
	_elev_right.position.x = lerpf(_elev_right_x - 8.166, _elev_right_x, along)


# The original sets the lens width side to side, and its sets were built for
# a 4:3 screen. Godot's fov is top to bottom. Keep the original's side-to-side
# width on wide screens, so the shot zooms in a little and never shows past
# the edge of the set (60 -> about 36 on 16:9, about 46.8 on 4:3).
func _panda_fov(horizontal: float) -> float:
	var aspect := 4.0 / 3.0
	var view := get_viewport()
	if view != null:
		var size := view.get_visible_rect().size
		if size.y > 0.0:
			aspect = maxf(size.x / size.y, 4.0 / 3.0)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(horizontal) * 0.5) / aspect))


func _aim_elevator() -> void:
	_grab_camera()
	if _movie_cam == null:
		return
	_movie_cam.fov = _panda_fov(60.0)
	if _elev == null:
		_aim_movie(Vector3(82.0, -219.0, 5.0), 267.0, 0.0)
		return
	_movie_cam.global_position = _elev.to_global(Vector3(0.0, 30.0, 8.0))
	var focus := _elev.to_global(Vector3(0.0, 0.0, 8.0))
	if _movie_cam.global_position.distance_squared_to(focus) > 0.04:
		_movie_cam.look_at(focus, Vector3.UP)


func _seat_cfo_toon() -> void:
	var body := _body()
	if body == null or _elev == null:
		return
	var spot := _elev.to_global(Vector3(-2.5, 9.0, 0.1))
	body.velocity = Vector3.ZERO
	body.global_position = spot
	var host := _boss.get_parent() if _boss != null else null
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("wear_cashbot_suit"):
		toon.call("wear_cashbot_suit")
	if toon != null and toon.has_method("aim_fishing") and not _intro_said.has("player_pop"):
		var ahead := _elev.to_global(Vector3(-2.5, 8.0, 0.1))
		var flat := ahead - spot
		flat.y = 0.0
		if flat.length_squared() > 0.01:
			toon.call("aim_fishing", rad_to_deg(atan2(-flat.x, -flat.z)))


func _place_mata(panda: Vector3, heading: float, moving: bool, jumping: bool, delta: float) -> void:
	if _mata == null:
		return
	var world := _panda_world(panda)
	var rad := deg_to_rad(heading)
	var ahead := _panda_world(panda + Vector3(-sin(rad), cos(rad), 0.0))
	_mata.global_position = world
	var flat := ahead - world
	flat.y = 0.0
	if flat.length_squared() > 0.04:
		_turn_mata(_mata.global_position + flat)
	var suited := _mata_suit != null and is_instance_valid(_mata_suit)
	if suited:
		_hide_mata_body()
		_mata_suit.global_position = _mata.global_position
		# The suit is a Godot-upright cog, so it turns with look_at.
		if flat.length_squared() > 0.04:
			_mata_suit.look_at(_mata_suit.global_position + flat, Vector3.UP)
		if _mata_suit.has_method("set_walking"):
			_mata_suit.call("set_walking", moving)
		return
	if bool(_mata.get_meta("intro_slip", false)):
		return
	if _mata.has_method("set_locomotion"):
		_mata.call("set_locomotion", 20.0 if moving else 0.0, false, jumping, delta)


func _pop_player() -> void:
	var body := _body()
	if body != null:
		_puff(body.global_position)
	if _boss == null:
		return
	var host := _boss.get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("clear_disguise"):
		toon.call("clear_disguise")
	var actor := _toon_actor(body)
	if actor != null:
		actor.set_expression("sad")
		actor.set_meta("slip_at", _clock)


func _pose_player_slip(m: float, popped_at: float) -> void:
	if m < popped_at or not _intro_said.has("player_pop"):
		return
	var actor := _toon_actor()
	if actor == null:
		return
	actor.pose_action("slip-backward", m - popped_at)


func _tag_cfo(cfo: Node3D) -> void:
	if cfo == null or cfo.has_meta("cfo_tagged") or _boss == null:
		return
	cfo.set_meta("cfo_tagged", true)
	cfo.set_meta("nametag_lift", 28.0)
	var host := _boss.get_parent()
	var tags := host.find_child("Nametags", true, false) if host != null else null
	if tags != null and tags.has_method("add"):
		tags.call("add", cfo, "C.F.O.\nCashbot", "cog")


func _bubble(node: Node, text: String, kind: String) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.set_meta("chat_kind", kind)
	node.set_meta("chat_line", text)
	node.set_meta("chat_until", 0 if text == "" else Time.get_ticks_msec() + 60000)


func _speak_at(m: float, at: float, text: String, cog: bool, who: Node) -> void:
	var key := "line:%s" % at
	if m < at or _intro_said.has(key):
		return
	_intro_said[key] = true
	_bubble(who, text, "cog" if cog else "")
	if _boss != null:
		_boss.call("cfo_intro_line", text, cog)


func _quiet_at(m: float, at: float, who: Node) -> void:
	var key := "quiet:%s" % at
	if m < at or _intro_said.has(key):
		return
	_intro_said[key] = true
	_bubble(who, "", "")
	if _boss != null:
		_boss.call("set_round_text", "")


func _scroll_cfo_belts(left_rate: float, right_rate: float, delta: float) -> void:
	# rollLeftTreads drives the right_tread mesh. Forward roll runs both the same way.
	_cfo_belt_lu += left_rate * delta
	_cfo_belt_ru += right_rate * delta
	_cfo_belt("right_tread", _cfo_belt_lu, true)
	_cfo_belt("left_tread", _cfo_belt_ru, false)


func _cfo_belt(node_name: String, offset: float, left: bool) -> void:
	if _root == null:
		return
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo == null:
		return
	var mesh := cfo.find_child(node_name, true, false) as MeshInstance3D
	if mesh == null:
		return
	var mat := _cfo_belt_l if left else _cfo_belt_r
	if mat == null or not is_instance_valid(mat):
		var source := mesh.get_active_material(0) as StandardMaterial3D
		if source == null:
			return
		mat = source.duplicate() as StandardMaterial3D
		if left:
			_cfo_belt_l = mat
		else:
			_cfo_belt_r = mat
	mesh.set_surface_override_material(0, mat)
	mat.uv1_offset.x = offset


func _intro_legs(index: int) -> Array:
	# __makeGoonMovieForIntro. Duration, from x/y/h, to x/y/h.
	if index == 0:
		return [
			[9.0, 111.0, -287.0, 165.0, 101.0, -323.0, 165.0],
			[1.0, 101.0, -323.0, 165.0, 101.0, -323.0, 345.0],
			[9.0, 101.0, -323.0, 345.0, 111.0, -287.0, 345.0],
			[1.0, 111.0, -287.0, 345.0, 111.0, -287.0, 165.0],
			[9.5, 111.0, -287.0, 165.0, 104.0, -316.0, 165.0],
			[1.0, 104.0, -316.0, 165.0, 104.0, -316.0, 165.0],
		]
	if index == 1:
		return [
			[9.0, 119.0, -315.0, 357.0, 121.0, -280.0, 357.0],
			[1.0, 121.0, -280.0, 357.0, 121.0, -280.0, 177.0],
			[9.0, 121.0, -280.0, 177.0, 119.0, -315.0, 177.0],
			[1.0, 119.0, -315.0, 177.0, 119.0, -315.0, 357.0],
			[9.0, 119.0, -315.0, 357.0, 121.0, -280.0, 357.0],
		]
	return [
		[9.0, 102.0, -320.0, 231.0, 127.0, -337.0, 231.0],
		[1.0, 127.0, -337.0, 231.0, 127.0, -337.0, 51.0],
		[9.0, 127.0, -337.0, 51.0, 102.0, -320.0, 51.0],
		[1.0, 102.0, -320.0, 51.0, 102.0, -320.0, 231.0],
		[9.0, 102.0, -320.0, 231.0, 127.0, -337.0, 231.0],
	]


func _walk_legs(legs: Array, t: float) -> Dictionary:
	var cursor := 0.0
	for index in legs.size():
		var leg: Array = legs[index]
		var span := float(leg[0])
		var last := index == legs.size() - 1
		if t < cursor + span or last:
			var along := 1.0 if span <= 0.0 else clampf((t - cursor) / span, 0.0, 1.0)
			return {
				"pos": Vector3(lerpf(float(leg[1]), float(leg[4]), along), lerpf(float(leg[2]), float(leg[5]), along), 0.0),
				"h": _lerp_deg(float(leg[3]), float(leg[6]), along),
				"done": last and t >= cursor + span,
			}
		cursor += span
	return {"pos": Vector3.ZERO, "h": 0.0, "done": true}


func _tick_intro_goons(m: float, delta: float) -> void:
	var goon_t := m - 3.0
	for index in 3:
		var goon := _root.get_node_or_null("IntroGoon%d" % index) as Node3D
		if goon == null:
			continue
		var step := _walk_legs(_intro_legs(index), maxf(goon_t, 0.0))
		var done := bool(step.get("done", false))
		goon.visible = goon_t >= 0.0 and not done
		if not goon.visible:
			_aim_intro_cone(index, Vector3.ZERO, 0.0, false)
			continue
		var pos: Vector3 = step["pos"]
		var heading := float(step["h"])
		var size := goon.scale
		goon.position = pos
		goon.rotation = Vector3(0.0, 0.0, deg_to_rad(heading) + PI)
		goon.scale = size
		_plant_goon_shadow(goon)
		var collapse := index == 0 and goon_t >= 29.5
		_step_intro_goon(goon, delta, collapse)
		_aim_intro_cone(index, _panda_world(pos), heading, not collapse)


func _step_intro_goon(node: Node3D, delta: float, collapse: bool) -> void:
	var clip := "collapse" if collapse else "walk"
	var time := 100.0
	if not collapse:
		time = float(node.get_meta("step", 0.0)) + delta
		node.set_meta("step", time)
	_goon_look.pose(node, clip, time, not collapse)


func _aim_intro_cone(index: int, at: Vector3, heading: float, showing: bool) -> void:
	var tries := 0
	while _intro_cones.size() <= index and tries < 8:
		_intro_cones.append(_make_goon_cone())
		tries += 1
	if index >= _intro_cones.size():
		# The light could not be made this frame. Skip it rather than stop
		# the game on an out-of-range read.
		return
	var rad := deg_to_rad(heading)
	var face := _godot_dir(at, Vector2(-sin(rad), cos(rad)))
	_aim_goon_cone({
		"cone": _intro_cones[index],
		"face": face,
		"reach": 12.0,
		"fov": 70.0,
	}, at, showing)


func start_flee() -> void:
	if _root == null or _boss == null:
		return
	if _crane >= 0:
		_leave_crane()
	_drop_gears()
	if _fling >= 0.0:
		_fling = 0.0
		_fling_area = true
		var actor := _local_toon()
		if actor != null and actor.has_method("release_pose"):
			actor.call("release_pose")
		_fling = -1.0
	_torso_goal = 0.0
	_torso_turn = 0.0
	_turn_cfo(0.0)
	_show_stars(false)
	_stop_birds()
	_anim_clip = ""
	_down_hit = false
	_mode = "cfo_flee"
	# Mata Hairy comes back once he is gone.
	_ask_npc("story.mata")
	_flee_t = 0.0
	_flee_line = 1
	_held = -1
	_vault_only(false)
	_share_crane(true)
	_show_leave()
	_free_toon()
	for goon in _goons:
		_hide_goon_cone(goon)
	for gem in _treasures.duplicate():
		_take_treasure(int(gem["id"]))
	for child in _root.get_children():
		if String(child.name) == "CFO" or not child is Node3D:
			continue
		(child as Node3D).visible = false
	_bind_doors()
	_spawn_train()
	_lock_toon()
	play_music("battle3")
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo != null:
		_face_cfo(cfo, 180.0)
	_boss.call("cfo_flee_line", "That's it.  I've had enough of these pesky Toons!")


func _tick_cfo_flee(delta: float) -> void:
	if _root == null or _boss == null:
		return
	_flee_t += delta
	var t := _flee_t
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo != null and t < 9.5:
		if t < 5.5:
			cfo.position = Vector3(120.0, -315.0, 0.0)
		else:
			cfo.position = Vector3(120.0, lerpf(-315.0, -250.0, clampf((t - 5.5) / 2.6, 0.0, 1.0)), 0.0)
	_aim_track([
		[0.0, Vector3(105.0, -280.0, 20.0), -158.0, -3.0],
		[5.5, Vector3(100.0, -315.0, 16.0), -20.0, 0.0],
		[16.0, Vector3(100.0, -315.0, 16.0), -20.0, 0.0],
	], t)
	_lock_toon()
	if t < 3.0:
		_pose_cfo("hit", false)
	elif t < 5.5:
		_pose_cfo("getup", false)
	else:
		_pose_cfo("idle", true)
	_advance_cfo_pose(delta)
	if t >= 5.5:
		_rise(_door3, _span(t, 5.5, 8.0, 0.0, 25.0))
	if t >= 5.5 and _flee_line < 2:
		_flee_line = 2
		_boss.call("cfo_flee_line", "I've got a train to catch!")
		_sfx("res://assets/cog_hq/audio/CBHQ_TRAIN_pass.ogg")
	if t >= 9.4:
		_move_train(t - 9.4)
	if t >= 9.5 and _flee_line < 3:
		_flee_line = 3
		if cfo != null:
			cfo.position = Vector3(0.0, -250.0, 0.0)
			cfo.visible = false
		_sfx("res://assets/cogs/bosses/audio/ENC_cogfall_apart.ogg")
	if t >= 15.7 and _flee_line < 4:
		_flee_line = 4
		_boss.call("cfo_flee_done")


func _summon_mata() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	var style := ToonStyle.new()
	style.gender = "f"
	style.head = "pls"
	style.torso = "md"
	style.legs = "m"
	style.first_name = "Mata"
	style.last_name = "Hairy"
	# A second summon used to leave the first Mata standing where it was
	# made, lying on its side on the floor. Clear every old one first.
	_drop_mata_suit()
	for old in host.find_children("MataHairy*", "Node3D", false, false):
		var old_tags := host.find_child("Nametags", true, false)
		if old_tags != null and old_tags.has_method("release"):
			old_tags.call("release", old)
		old.queue_free()
	_mata = ToonActor.new()
	_mata.name = "MataHairy"
	host.add_child(_mata)
	_mata.set("follows_ground", false)
	_dress_npc(_mata as ToonActor, style, "story.mata")
	var tags := host.find_child("Nametags", true, false)
	if tags != null and tags.has_method("add"):
		tags.call("add", _mata, "Mata Hairy", "npc")


func _bind_doors() -> void:
	var geom := _geometry()
	if geom == null or _root == null:
		return
	var sliding: Array[Node3D] = []
	var ones: Array[Node3D] = []
	_collect_exact(geom, "SlidingDoor", sliding)
	_collect_exact(geom, "SlidingDoor1", ones)
	if not ones.is_empty():
		_door1 = ones[0]
	var battle := _root.to_global(Vector3(120.0, -315.0, 0.0))
	sliding.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(battle) < b.global_position.distance_squared_to(battle)
	)
	if not sliding.is_empty():
		_door3 = sliding[0]
		_door2 = sliding[sliding.size() - 1]
	for door in [_door1, _door2, _door3]:
		if door != null and is_instance_valid(door) and not _door_base.has(door):
			_door_base[door] = door.position.z


func _collect_exact(node: Node, wanted: String, found: Array[Node3D]) -> void:
	if node is Node3D and String(node.name) == wanted:
		found.append(node)
	for child in node.get_children():
		_collect_exact(child, wanted, found)


func _reset_doors() -> void:
	for door in _door_base.keys():
		var node := door as Node3D
		if node != null and is_instance_valid(node):
			node.position.z = float(_door_base[door])
	_door_base.clear()
	_door1 = null
	_door2 = null
	_door3 = null


func _rise(door: Node3D, amount: float) -> void:
	if door == null or not is_instance_valid(door) or not _door_base.has(door):
		return
	door.position.z = float(_door_base[door]) + amount


func _span(t: float, a: float, b: float, start: float, end_value: float) -> float:
	if t <= a:
		return start
	if t >= b:
		return end_value
	return lerpf(start, end_value, (t - a) / (b - a))


func _patrol(stops: Array, t: float) -> Vector3:
	if stops.is_empty():
		return Vector3.ZERO
	var span := 9.0
	var along := fmod(t, span * float(stops.size()))
	var step := int(along / span) % stops.size()
	var frac := fmod(along, span) / span
	var nxt := (step + 1) % stops.size()
	return (stops[step] as Vector3).lerp(stops[nxt] as Vector3, frac)


func _panda_world(panda: Vector3) -> Vector3:
	var space: Node3D = _root
	if space == null and _boss != null:
		var host := _boss.get_parent()
		space = host.get_node_or_null("Geometry") as Node3D if host != null else null
	if space == null:
		return panda
	return space.to_global(panda)


func _cue(at: float, text: String, cog: bool) -> void:
	if _clock < at or _intro_said.has(at):
		return
	_intro_said[at] = true
	if _boss != null:
		_boss.call("cfo_intro_line", text, cog)


func _spawn_train() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	var paths := [
		"res://assets/cog_hq/trains/locomotive.glb",
		"res://assets/cog_hq/trains/tank_car.glb",
		"res://assets/cog_hq/trains/box_car.glb",
	]
	for index in 15:
		var path: String = paths[0]
		if index > 0:
			path = paths[1] if index % 2 == 1 else paths[2]
		_train_car(host, path, "FleeCar%d" % index)


func _train_car(host: Node, path: String, node_name: String) -> void:
	if host.get_node_or_null(node_name) != null or not ResourceLoader.exists(path):
		return
	var packed = load(path)
	if not packed is PackedScene:
		return
	var model := (packed as PackedScene).instantiate() as Node3D
	if model == null:
		return
	model.name = node_name
	host.add_child(model)
	model.visible = false


func _move_train(age: float) -> void:
	if _boss == null or _root == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	for index in 15:
		var car := host.get_node_or_null("FleeCar%d" % index) as Node3D
		if car == null:
			continue
		var x := 150.0 - age * 300.0 + float(index) * 80.0
		car.visible = x < 180.0
		if car.visible:
			car.global_position = _root.to_global(Vector3(x, -242.0, 0.0))


func _clear_train() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	for child in host.get_children():
		if String(child.name).begins_with("FleeCar") or String(child.name).begins_with("FleeLoco") or String(child.name).begins_with("FleeTank") or String(child.name).begins_with("FleeBox"):
			child.queue_free()


func _tick_crane_audio(delta: float, swinging: bool, limited: bool) -> void:
	if _carry_left > 0.0:
		_carry_left = maxf(_carry_left - delta, 0.0)
	if _clank_left > 0.0:
		_clank_left = maxf(_clank_left - delta, 0.0)
		if _clank_left <= 0.0 and _clank_path != "":
			_sfx(_clank_path)
			_clank_path = ""
	if _crane < 0:
		_stop_magnet_hum()
		_move_sound("")
		_clear_bolts()
		return
	if swinging and limited:
		_move_sound("res://assets/audio/sfx/MG_cannon_adjust.ogg")
	elif swinging:
		_move_sound("res://assets/cog_hq/audio/CHQ_FACT_elevator_up_down.ogg")
	else:
		_move_sound("")
	# The hum plays while the magnet is live and empty. A grab turns it off.
	if _held < 0 and _magnet_live:
		if _magnet_loop == null and _magnet_hum < 0.0:
			_magnet_on = _play_held("res://assets/cog_hq/audio/CBHQ_CFO_magnet_on.ogg", false, 1.0)
			_magnet_hum = 0.5
		elif _magnet_hum > 0.0:
			_magnet_hum = maxf(_magnet_hum - delta, 0.0)
			if _magnet_hum <= 0.0:
				_magnet_hum = -1.0
				_free_player(_magnet_on)
				_magnet_on = null
				_magnet_loop = _play_held("res://assets/cog_hq/audio/CBHQ_CFO_magnet_loop.ogg", true, 1.0)
	else:
		_stop_magnet_hum()
	_tick_bolts()


func _begin_carry(from: Vector3, is_safe: bool) -> void:
	# CashbotBossToMagnetTime. The whoosh plays on the way up, then the clank.
	_carry_from = from
	_carry_left = 0.2
	_clank_left = 0.18 if is_safe else 0.2
	_clank_path = "res://assets/audio/battle/AA_drop_safe.ogg" if is_safe else "res://assets/audio/sfx/AA_drop_anvil_miss.ogg"
	_sfx("res://assets/audio/battle/TL_rake_throw_only.ogg")
	_stop_magnet_hum()


func _finish_clank() -> void:
	if _clank_path != "":
		_sfx(_clank_path)
	_clank_left = 0.0
	_clank_path = ""
	_carry_left = 0.0


func _held_point() -> Vector3:
	if _crane < 0:
		return _magnet
	var dest := _hang_point(_crane, _held)
	if _carry_left <= 0.0:
		return dest
	var along := clampf(1.0 - _carry_left / 0.2, 0.0, 1.0)
	return _carry_from.lerp(dest, along)


## grabPos. The gripper is four under the magnet, along the cable. A safe hangs
## 8.2 under that, and a goon 3.6 times its size, or 2.2 when it is out cold.
func _hang_point(crane: int, held: int) -> Vector3:
	if crane < 0 or crane >= _rig.size() or not _rig[crane].has("at"):
		return _boss_pos
	var under := 8.2
	if held >= 100 and held - 100 < _goons.size():
		var goon: Dictionary = _goons[held - 100]
		under = (2.2 if bool(goon.get("limp", false)) else 3.6) * float(goon.get("scale", 1.0))
	return (_rig[crane]["at"] as Vector3) + _hang_of(crane) * (4.0 + under)


func _hang_of(crane: int) -> Vector3:
	var row: Dictionary = _rig[crane]
	var hang := (row["at"] as Vector3) - (row["mid"] as Vector3)
	return hang.normalized() if hang.length_squared() > 0.0001 else Vector3.DOWN


func _stop_crane_audio() -> void:
	_stop_magnet_hum()
	_move_sound("")
	_clear_bolts()


## enterBattleThree stashes the outer vault. The crane camera sits behind the
## wall, and past it there should be nothing at all, not the street's sky.
func _vault_only(on: bool) -> void:
	var host := _boss.get_parent() if _boss != null and is_instance_valid(_boss) else null
	if host == null:
		return
	var sky := host.get_node_or_null("ToontownSky") as Node3D
	if sky != null:
		sky.visible = not on
	var outer := host.find_child("MidVault", true, false) as Node3D
	if outer != null:
		outer.visible = not on
	var world := host.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null or world.environment == null:
		return
	if on and _vault_air == null:
		_vault_air = world.environment
		var dark := _vault_air.duplicate() as Environment
		dark.background_mode = Environment.BG_COLOR
		dark.background_color = Color.BLACK
		world.environment = dark
	elif not on and _vault_air != null:
		world.environment = _vault_air
		_vault_air = null


func _widen_crane() -> void:
	# BossBattleCameraFov. Battle three opens wider than the playground view.
	var camera := _camera()
	if camera == null:
		return
	if _saved_fov < 0.0:
		_saved_fov = camera.fov
	camera.fov = 72.0


func _restore_fov() -> void:
	var camera := _camera()
	if camera != null and is_instance_valid(camera) and _saved_fov >= 0.0:
		camera.fov = _saved_fov
	_saved_fov = -1.0


func _tick_bolts() -> void:
	if _crane < 0 or _held >= 0 or not _magnet_live:
		_clear_bolts()
		return
	var magnet := _root.get_node_or_null("Magnet%d" % _crane) as Node3D if _root != null else null
	if magnet == null:
		return
	if _bolts.is_empty():
		for index in 4:
			var t := float(index) / 3.0 - 0.5
			var bolt := _lightning_bolt()
			magnet.add_child(bolt)
			var side := t - 0.7 if t < 0.0 else t + 0.7
			bolt.position = Vector3(side, 0.0, randf_range(-9.5, -9.0))
			bolt.rotation = Vector3(deg_to_rad(randf_range(-20.0, 20.0)), 0.0, deg_to_rad(-20.0 * t))
			bolt.scale = Vector3.ONE * randf_range(0.5, 1.0)
			_bolts.append(bolt)
	for bolt in _bolts:
		if is_instance_valid(bolt):
			bolt.visible = randf() >= 0.5


func _lightning_bolt() -> Node3D:
	var path := "res://assets/cog_hq/cfo_lightning.glb"
	if ResourceLoader.exists(path):
		var packed = load(path)
		if packed is PackedScene:
			var model := (packed as PackedScene).instantiate() as Node3D
			if model != null:
				_billboard_bolt(model)
				return model
	var mesh := MeshInstance3D.new()
	var card := BoxMesh.new()
	card.size = Vector3(0.4, 0.15, 4.0)
	mesh.mesh = card
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.75, 0.9, 1.0)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mesh.material_override = paint
	return mesh


func _billboard_bolt(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			var mat := mesh.get_active_material(0)
			if mat is StandardMaterial3D:
				var paint := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				paint.cull_mode = BaseMaterial3D.CULL_DISABLED
				paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
				mesh.set_surface_override_material(0, paint)
	for child in node.get_children():
		_billboard_bolt(child)


func _clear_bolts() -> void:
	for bolt in _bolts:
		if is_instance_valid(bolt):
			bolt.queue_free()
	_bolts.clear()


func _bumped_goon(at: Vector3, scale: float, reach: float, body: Node3D) -> bool:
	if body == null:
		return false
	var gap := body.global_position - at
	if gap.length() > reach:
		return false
	gap.y = 0.0
	# The stun sphere sits on the head. Walking into the body is what hits it.
	return gap.length() <= 1.2 + scale


func _stop_magnet_hum() -> void:
	_magnet_hum = -1.0
	_free_player(_magnet_on)
	_magnet_on = null
	_free_player(_magnet_loop)
	_magnet_loop = null


func _move_sound(path: String) -> void:
	if path == _crane_move_path:
		return
	_free_player(_crane_move)
	_crane_move = null
	_crane_move_path = path
	if path == "":
		return
	_crane_move = _play_held(path, true, 0.5)


func _play_held(path: String, looped: bool, volume: float) -> AudioStreamPlayer:
	if not ToonAudio.present(path):
		return null
	var stream := load(path) as AudioStream
	if stream == null:
		return null
	stream = stream.duplicate() as AudioStream
	if looped and stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	add_child(player)
	player.play()
	return player


func _free_player(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	player.stop()
	player.queue_free()


func _paint_reject(gem: Node, reject: float) -> void:
	var shade := 1.0
	if reject > 0.2:
		var along := (1.0 - reject) / 0.8
		shade = 1.0 - along * along
	elif reject > 0.0:
		var along := (0.2 - reject) / 0.2
		shade = 1.0 - (1.0 - along) * (1.0 - along)
	_overlay_shade(gem, shade)


func _overlay_shade(node: Node, shade: float) -> void:
	if node is GeometryInstance3D:
		var geo := node as GeometryInstance3D
		if shade >= 0.98:
			geo.material_overlay = null
		else:
			var mat := geo.material_overlay as StandardMaterial3D
			if mat == null:
				mat = StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color = Color(0.0, 0.0, 0.0, 1.0)
				geo.material_overlay = mat
			mat.albedo_color.a = 1.0 - shade
	for child in node.get_children():
		_overlay_shade(child, shade)


func play_cj_sfx(path: String) -> void:
	_sfx(path)


func _play_hardball() -> void:
	var path := "res://assets/audio/battle/SA_hardball.ogg"
	if not ToonAudio.present(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	if _hardball != null and is_instance_valid(_hardball):
		_hardball.stop()
		_hardball.queue_free()
	_hardball = player
	_hardball_play = 0.45
	player.play()


func _ceo_ball() -> Node3D:
	var mesh := _model_or_box("res://assets/battle/props/golf-ball.glb", Vector3.ZERO, "CeoBall%d" % _ceo_shots.size(), Color(0.75, 0.75, 0.75, 0.5), Vector3(2.5, 2.5, 2.5))
	mesh.scale = Vector3.ONE * 5.0
	_fade_ball(mesh)
	return mesh


func _fade_ball(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var mat := mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat == null:
			var active := mesh.get_active_material(0)
			if active is StandardMaterial3D:
				mat = (active as StandardMaterial3D).duplicate() as StandardMaterial3D
			else:
				mat = StandardMaterial3D.new()
			mesh.set_surface_override_material(0, mat)
		if mat != null:
			mat.albedo_color = Color(0.75, 0.75, 0.75, 0.5)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for child in node.get_children():
		_fade_ball(child)


func _sfx(path: String, volume := 1.0) -> void:
	if not ToonAudio.present(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = linear_to_db(maxf(volume, 0.001))
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _tick_cfo_lesson(delta: float) -> void:
	if _lesson_done or _root == null or _boss == null:
		return
	var t := _clock
	# BossCogTurnSpeed is 20 and BossCogRollSpeed is 7.5. He turns to 180,
	# rolls the 85 units into the crane vault, then turns to 135.
	var turn_a := 90.0 / 20.0
	var roll := 85.0 / 7.5
	var arrive := turn_a + roll
	var settled := arrive + 45.0 / 20.0
	var watch := settled
	var away := settled + 2.0
	var instruct := settled + 5.5
	var recover := instruct + 16.0
	var eek := recover + 2.0
	var run_at := eek + 1.8
	var done := run_at + 3.0
	if _door_base.is_empty() and t > 0.05:
		_bind_doors()
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo != null:
		var heading := 135.0
		if t < turn_a:
			heading = lerpf(90.0, 180.0, t / turn_a)
			cfo.position = Vector3(120.0, -230.0, 0.0)
		elif t < arrive:
			heading = 180.0
			cfo.position = Vector3(120.0, lerpf(-230.0, -315.0, (t - turn_a) / roll), 0.0)
		else:
			heading = lerpf(180.0, 135.0, clampf((t - arrive) / (settled - arrive), 0.0, 1.0))
			cfo.position = Vector3(120.0, -315.0, 0.0)
		_face_cfo(cfo, heading)
		_boss_pos = cfo.global_position
		if t < settled:
			_roll_camera(cfo)
	if t < run_at:
		_rise(_door2, _span(t, 0.0, turn_a, 0.0, 30.0))
		_rise(_door3, _span(t, 0.0, turn_a, 0.0, 30.0))
	else:
		_rise(_door3, _span(t, run_at, done, 30.0, 0.0))
	var on_crane := t < eek
	var jumping := t >= eek and t < run_at
	var moving := t >= run_at
	if _mata != null:
		if on_crane:
			var pad := _root.get_node_or_null("Crane0") as Node3D
			if pad != null:
				# He stands on top of the control podium, not inside it.
				var stand := _controls_at(pad)
				stand.y = _podium_top(pad, stand.y)
				_mata.global_position = stand
			var focus := _panda_world(Vector3(120.0, -315.0, 0.0))
			if _mata.global_position.distance_squared_to(focus) > 0.04:
				_turn_mata(focus)
			if _mata.has_method("play_gesture"):
				_mata.call("play_gesture", "leverNeutral", 1.0, true)
		else:
			if _mata.has_method("clear_gesture"):
				_mata.call("clear_gesture")
			var spot := Vector3(110.8, -292.7, 0.0)
			if moving:
				spot = spot.lerp(Vector3(136.0, -212.9, 0.0), clampf((t - run_at) / 3.0, 0.0, 1.0))
			var world := _panda_world(spot)
			if _mata.global_position.distance_squared_to(world) > 0.04:
				_turn_mata(world)
			_mata.global_position = world
		if _mata.has_method("set_locomotion"):
			_mata.call("set_locomotion", 12.0 if moving else 0.0, false, jumping, delta)
	var goon := _root.get_node_or_null("LessonGoon") as Node3D
	if goon != null:
		if t < run_at:
			goon.position = Vector3(104.0, -316.0, 0.0)
			# He fell facing 165 at the end of the opening.
			goon.rotation = Vector3(0.0, 0.0, deg_to_rad(165.0) + PI)
			_pose_lesson_goon(goon, "collapse" if t < recover else "recovery", delta)
		else:
			goon.position = Vector3(104.8, -309.5, 0.0).lerp(Vector3(125.2, -243.5, 0.0), clampf((t - run_at) / 3.0, 0.0, 1.0))
			goon.rotation = Vector3(0.0, 0.0, atan2(-20.4, 66.0) + PI)
			_pose_lesson_goon(goon, "walk", delta)
	if t >= settled:
		_aim_track([
			[watch, Vector3(105.0, -326.0, 5.0), 136.3, 0.0],
			[away, Vector3(105.0, -326.0, 20.0), -45.3, 11.0],
			[away + 2.0, Vector3(105.0, -326.0, 20.0), -45.3, 11.0],
			[instruct, Vector3(105.0, -326.0, 5.0), 136.3, 0.0, true],
			[recover, Vector3(102.0, -323.6, 0.9), -10.6, 14.0],
			[eek, Vector3(95.4, -332.6, 4.2), 167.1, -13.2],
			[run_at, Vector3(109.1, -300.7, 13.9), -15.6, -13.6],
			[done, Vector3(109.1, -300.7, 13.9), -15.6, -13.6],
		], t)
	_lock_toon()
	_pose_cranes(0.0)
	_pose_cfo("idle", true)
	_advance_cfo_pose(delta)
	_lesson_line(watch, "Watch this!", false)
	_lesson_line(away, "Hey!  Get away from that!", true)
	_lesson_line(instruct, "Control a magnet by stepping up to a podium.", false)
	_lesson_line(instruct + 4.0, _KEYS.words("Use the arrow keys to move the crane, and press the Ctrl key to grab an object."), false)
	_lesson_line(instruct + 8.0, "Grab a safe with a magnet and knock the C.F.O.'s safe-ty helmet off.", false)
	_lesson_line(instruct + 12.0, "Once his helmet is gone, grab a disabled goon and hit him in the head!", false)
	_lesson_line(eek, "Eek!  Gotta run!", false)
	if t >= recover and not _lesson_said.has(-1.0):
		_lesson_said[-1.0] = true
		_sfx("res://assets/cog_hq/audio/CHQ_GOON_rattle_shake.ogg")
	if t >= done:
		_lesson_done = true
		_boss.call("finish_cfo_lesson")


func start_cfo_epilogue() -> void:
	_mode = "cfo_epilogue"
	play_music("epilogue")
	_drop_mata_suit()
	if _mata == null or not is_instance_valid(_mata):
		_summon_mata()
	if _mata != null:
		_mata.visible = true
		var spot := _panda_world(Vector3(120.0, -315.0, 0.0))
		var ahead := _panda_world(Vector3(120.0, -319.0, 0.0))
		_mata.global_position = spot
		if spot.distance_squared_to(ahead) > 0.04:
			_turn_mata(ahead)
	_lock_toon()
	_aim_at(Vector3(129.0, -327.0, 6.0), Vector3(120.0, -315.0, 3.0))


func epilogue_dance() -> void:
	if _mata != null and is_instance_valid(_mata) and _mata.has_method("play_emote"):
		_mata.call("play_emote", 15)
	_sfx("res://assets/audio/sfx/ENC_Win.mp3")


func epilogue_wave() -> void:
	if _mata != null and is_instance_valid(_mata) and _mata.has_method("play_emote"):
		_mata.call("play_emote", 0)


func note_cfo_hit() -> void:
	# recordHit. doAnimate('hit', now=1) drops whatever he was doing. A hit while
	# he is still up plays Fb_firstHit and knocks him down.
	_down_hit = not _cfo_raised
	_cfo_raised = false
	_flash_left = 0.4
	_anim_clip = ""
	_drop_gears()
	_torso_goal = 0.0
	_cfo_swat = ""
	_acts = [{"which": "hit", "left": _cfo_span("Fb_downHit" if _down_hit else "Fb_firstHit")}]


## setAttackCode. The slow throw turns to the toon, waits out one more idle and
## then lets four gears go. They fly at where the toon was when he turned.
func note_cfo_event(event: Dictionary) -> void:
	var body := _body()
	if body == null or _root == null:
		return
	var kind := String(event.get("kind", ""))
	_anim_clip = ""
	_drop_gears()
	_cfo_swat = ""
	if kind.begins_with("swat"):
		_torso_goal = 0.0
		_cfo_raised = false
		_acts = [{"which": kind, "left": _cfo_span("Fb_downLtSwing" if kind == "swat_left" else "Fb_downRtSwing")}]
		_cfo_swat = kind
		_cfo_swat_at = 0.0
		return
	var rise := 1.0
	_acts.clear()
	if not _cfo_raised:
		rise = _cfo_span("Fb_down2Up")
		_acts.append({"which": "getup", "left": rise})
	else:
		_acts.append({"which": "idle", "left": rise})
	_cfo_raised = true
	var hold := _cfo_span("Ff_neutral")
	_acts.append({"which": "idle", "left": hold})
	_acts.append({"which": "throw", "left": _cfo_span("Fb_UpThrow")})
	_gear_rng.seed = int(event.get("seed", 1))
	_gear_caught = false
	_attack_kind = "directed"
	_attack_at = _attack_target(int(event.get("target", 0)), body) + Vector3(0.0, 2.0, 0.0)
	_launch_directed(rise + hold - 1.0)
	_gears_done = rise + hold + 1.9


func _cfo_span(clip: String) -> float:
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	if cfo == null:
		return 1.0
	var bank := _cfo_bank(cfo, clip)
	return float(maxi(int(bank.get("frames", 0)), 1)) / maxf(float(_anim_rates.get(clip, 24.0)), 1.0)


## The arm is out from one second in until the clip is over.
func _tick_cfo_swat(delta: float, body: CharacterBody3D) -> void:
	if _cfo_swat == "":
		return
	var before := _cfo_swat_at
	_cfo_swat_at += delta
	if before < 0.9 and _cfo_swat_at >= 0.9:
		_sfx("res://assets/cogs/bosses/audio/CHQ_VP_swipe.ogg")
	if _cfo_swat_at < 1.0:
		return
	if _acts.is_empty():
		_cfo_swat = ""
		return
	if not _toon_down() and _in_bubble(body, Vector3(-10.0 if _cfo_swat == "swat_left" else 10.0, 5.0, 0.0), 10.0):
		var kind := _cfo_swat
		_cfo_swat = ""
		_boss.call("note_vp_attack", kind)


func _cfo_turn_to(at: Vector3) -> float:
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo == null:
		return 0.0
	var local := cfo.global_transform.affine_inverse() * at
	return atan2(-local.x, local.y)


## The pelvis turns him to the toon over a second, and back after the throw.
func _turn_cfo(delta: float) -> void:
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	var pelvis := cfo.find_child("joint_pelvis", true, false) as Node3D if cfo != null else null
	if pelvis == null:
		return
	if delta > 0.0:
		_torso_turn = lerp_angle(_torso_turn, _torso_goal, clampf(delta * 4.0, 0.0, 1.0))
	if pelvis.transform.is_equal_approx(_torso_wrote):
		pelvis.transform = _torso_base
	_torso_base = pelvis.transform
	pelvis.transform = Transform3D(_torso_base.basis * Basis(Vector3(0.0, 0.0, 1.0), _torso_turn), _torso_base.origin)
	_torso_wrote = pelvis.transform


func _tick_cfo_anim(delta: float) -> void:
	var dizzy := float(_boss.call("world_state").get("dizzy", 0.0)) > 0.0
	var which := "idle"
	var loop := true
	if _acts.is_empty() and not dizzy and not _cfo_raised:
		# doAnimate(None, raised=1). Once nothing keeps him down he stands up.
		_cfo_raised = true
		_acts.append({"which": "getup", "left": _cfo_span("Fb_down2Up")})
	if not _acts.is_empty():
		var act: Dictionary = _acts[0]
		which = String(act["which"])
		loop = which == "idle"
		act["left"] = float(act["left"]) - delta
		if float(act["left"]) <= 0.0:
			_acts.pop_front()
	elif dizzy:
		which = "dizzy"
	if _gears_done > 0.0:
		_gears_done -= delta
		if _gears_done <= 0.0:
			_torso_goal = 0.0
	_pose_cfo(which, loop)
	_advance_cfo_pose(delta)
	_turn_cfo(delta)
	_show_stars(dizzy)
	_tick_birds(dizzy)
	_tick_flash(delta)


func _pose_cfo(which: String, loop: bool) -> void:
	var clip := "Ff_neutral"
	if which == "hit":
		clip = "Fb_downHit" if _down_hit else "Fb_firstHit"
	elif which == "dizzy":
		clip = "Fb_downNeutral"
	elif which == "throw":
		clip = "Fb_UpThrow"
	elif which == "getup":
		clip = "Fb_down2Up"
	elif which == "swat_left":
		clip = "Fb_downLtSwing"
	elif which == "swat_right":
		clip = "Fb_downRtSwing"
	if clip == _anim_clip:
		_anim_loop = loop
		return
	_anim_clip = clip
	_anim_time = 0.0
	_anim_loop = loop
	if clip == "Fb_firstHit" or clip == "Fb_downHit":
		# getAnim('hit') plays the reel alone. The collapse is the down transition.
		_sfx("res://assets/cogs/bosses/audio/CHQ_VP_reeling_backwards.ogg")
	elif clip == "Fb_down2Up":
		_sfx("res://assets/cogs/bosses/audio/CHQ_VP_raise_up.ogg")
	elif clip == "Fb_UpThrow":
		_sfx("res://assets/cogs/bosses/audio/CHQ_VP_frisbee_gears.ogg")


func _advance_cfo_pose(delta: float) -> void:
	if _root == null or _anim_clip == "":
		return
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo == null:
		return
	_set_cfo_head(_head_is_flipped())
	var bank := _cfo_bank(cfo, _anim_clip)
	var frames := int(bank.get("frames", 0))
	if frames <= 1 or _poser == null:
		return
	var fps := float(_anim_rates.get(_anim_clip, 24.0))
	_anim_time += delta
	_poser.call("_pose_elapsed", bank, _anim_time, fps, _anim_loop)
	_set_cfo_head(_head_is_flipped())


func _cfo_bank(cfo: Node3D, clip: String) -> Dictionary:
	if _anim_banks.has(clip):
		return _anim_banks[clip]
	var folder := "cfo_anims"
	if clip.ends_with("Swing"):
		# He never got his own copy of the arm swings. The V.P. has the same body.
		folder = "anims"
	var path := "res://assets/cogs/bosses/%s/%s.walk" % [folder, clip]
	if not FileAccess.file_exists(path):
		return {}
	if _poser == null:
		_poser = StreetCog.new()
	if _anim_rates.is_empty():
		_load_cfo_rates()
	var loaded: Variant = _poser.call("_read_bank", path, cfo)
	if loaded is Dictionary:
		_anim_banks[clip] = loaded
		return loaded
	return {}


func _load_cfo_rates() -> void:
	var path := "res://assets/cogs/bosses/cfo_anims/clips.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for key in parsed:
			var row: Variant = parsed[key]
			if row is Dictionary:
				_anim_rates[str(key)] = float(row.get("fps", 24.0))
	# The two swings run 72 frames over 3 seconds.
	_anim_rates["Fb_downLtSwing"] = 24.0
	_anim_rates["Fb_downRtSwing"] = 24.0


func _show_stars(dizzy: bool) -> void:
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	if cfo == null:
		return
	if _stars == null or not is_instance_valid(_stars):
		_stars = Node3D.new()
		_stars.name = "DizzyStars"
		var head := _cfo_head(cfo)
		if head == null:
			cfo.add_child(_stars)
			_stars.position = Vector3(0.0, 0.0, 20.0)
		else:
			head.add_child(_stars)
			# BossCog stars sit at (7, 0, 0) on the head, so they flip with it.
			_stars.position = Vector3(7.0, 0.0, 0.0)
		# BossCog stars: (7, 0, 0), roll -90, scale 3, looping the stun clip.
		_stars.transform.basis = Basis(Vector3(0.0, 1.0, 0.0), deg_to_rad(-90.0)).scaled(Vector3.ONE * 3.0)
		var packed := load("res://assets/cogs/bosses/stun.glb") as PackedScene
		if packed != null:
			_stars.add_child(packed.instantiate())
	_stars.visible = dizzy
	if dizzy:
		_pose_stun(_stars)
		var head := _cfo_neck()
		if head != null:
			_stars.global_position = head.global_position + Vector3(0.0, 7.0 + _cfo_slump(), 0.0)


func _tick_flash(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	if cfo == null:
		return
	if _flash_paint == null:
		_flash_paint = StandardMaterial3D.new()
		_flash_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_paint.albedo_color = Color(1, 0, 0, 0.55 if _flash_left > 0.2 else 0.0)
	for node in cfo.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = _flash_paint if _flash_left > 0.0 else null


func _wear_mata() -> void:
	if _suited or _mata == null or not is_instance_valid(_mata):
		return
	var head := _mata.find_child("head_look", true, false) as Node3D
	var neck := head.get_parent() as Node3D if head != null else null
	if head == null or neck == null:
		return
	var host := _mata.get_parent()
	if host == null:
		return
	var suit := StreetCog.new()
	suit.name = "MataSuit"
	host.add_child(suit)
	suit.present({
		"code": "sc",
		"name": "Short Change",
		"dept": "m",
		"body": "c",
		"height": 4.0,
		"level": 1,
		"hp": 1,
		"max": 1,
	}, {})
	var joint := suit.find_child("joint_head", true, false) as Node3D
	if joint == null:
		suit.queue_free()
		return
	for piece in joint.get_children():
		if piece is Node3D:
			(piece as Node3D).visible = false
	head.reparent(joint)
	# The suit root is already upright. The same extra basis used to tip this face down.
	var scale := _mata.transform.basis.get_scale().x
	if scale < 0.01:
		scale = 1.0
	head.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), Vector3(0.0, 0.0, 0.2))
	# Hide the rest of the toon while he wears the suit. Only the head rides
	# on the suit's neck. _place_mata keeps them hidden every frame.
	_hide_mata_body()
	suit.set_meta("toon_head", head)
	suit.set_meta("toon_neck", neck)
	if suit.has_method("_release_nametag"):
		suit.call("_release_nametag")
	_mata_suit = suit
	_suited = true
	var tags := host.find_child("Nametags", true, false)
	if tags != null and tags.has_method("dress_suit"):
		tags.call("dress_suit", _mata, "Mata Hairy\nShort Change\nLevel 1", 5.3)


## The highest point of a crane's control podium, remembered on the node.
func _podium_top(pad: Node3D, fallback: float) -> float:
	if pad.has_meta("podium_top"):
		return float(pad.get_meta("podium_top"))
	var top := -INF
	for mesh in pad.find_children("*", "MeshInstance3D", true, false):
		var piece := mesh as MeshInstance3D
		if piece.mesh == null:
			continue
		top = maxf(top, (piece.global_transform * piece.get_aabb()).end.y)
	if top == -INF:
		return fallback
	pad.set_meta("podium_top", top)
	return top


## Turns Mata Hairy to face a world point. ToonActor models are built in
## panda axes, the same as the witness toon, which stands with a panda basis.
## look_at gave him a Godot-upright basis instead, which tipped the model over
## and sank it half into the floor.
func _turn_mata(world_target: Vector3) -> void:
	if _mata == null or not is_instance_valid(_mata):
		return
	var space: Node3D = _root
	if space == null and _boss != null:
		var host := _boss.get_parent()
		space = host.get_node_or_null("Geometry") as Node3D if host != null else null
	if space == null:
		return
	var here := space.to_local(_mata.global_position)
	var there := space.to_local(world_target)
	var step := Vector2(there.x - here.x, there.y - here.y)
	if step.length_squared() < 0.0004:
		return
	var heading := rad_to_deg(atan2(-step.x, step.y))
	var size := _mata.basis.get_scale().x
	if size < 0.01:
		size = 1.0
	_mata.global_basis = space.global_basis.orthonormalized() * _panda_hpr(heading, 0.0, 0.0).scaled(Vector3.ONE * size)


func _hide_mata_body() -> void:
	if _mata == null or not is_instance_valid(_mata):
		return
	for child in _mata.get_children():
		if child is Node3D:
			(child as Node3D).visible = false


func _drop_mata_suit() -> void:
	if _mata_suit == null or not is_instance_valid(_mata_suit):
		_mata_suit = null
		_suited = false
		return
	var head := _mata_suit.get_meta("toon_head") as Node3D
	var neck := _mata_suit.get_meta("toon_neck") as Node3D
	if head != null and neck != null and is_instance_valid(head) and is_instance_valid(neck):
		head.reparent(neck)
		head.transform = Transform3D.IDENTITY
	if _mata != null and is_instance_valid(_mata):
		for child in _mata.get_children():
			if child is Node3D:
				(child as Node3D).visible = true
		if _mata.has_method("set_expression"):
			_mata.call("set_expression", "sad")
		_puff(_mata.global_position)
		var host := _mata.get_parent()
		var tags := host.find_child("Nametags", true, false) if host != null else null
		if tags != null and tags.has_method("undress_suit"):
			tags.call("undress_suit", _mata)
	if _mata_suit.has_method("_release_nametag"):
		_mata_suit.call("_release_nametag")
	_mata_suit.queue_free()
	_mata_suit = null
	_suited = false


func _puff(at: Vector3) -> void:
	var host := _boss.get_parent() if _boss != null else self
	var bits := CPUParticles3D.new()
	bits.amount = 24
	bits.lifetime = 0.7
	bits.one_shot = true
	bits.explosiveness = 0.9
	bits.direction = Vector3(0, 1, 0)
	bits.spread = 50.0
	bits.initial_velocity_min = 1.0
	bits.initial_velocity_max = 2.5
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	bits.mesh = mesh
	bits.emitting = false
	host.add_child(bits)
	bits.global_position = at
	bits.emitting = true
	var timer := get_tree().create_timer(1.0)
	timer.timeout.connect(bits.queue_free)


func _grab_camera() -> void:
	if _movie_cam != null and is_instance_valid(_movie_cam):
		_movie_cam.current = true
		return
	if _boss == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	_cam_was = _camera()
	_movie_cam = Camera3D.new()
	_movie_cam.name = "CfoMovieCam"
	host.add_child(_movie_cam)
	_movie_cam.current = true


func _release_camera() -> void:
	if _movie_cam != null and is_instance_valid(_movie_cam):
		_movie_cam.current = false
		_movie_cam.queue_free()
	_movie_cam = null
	if _cam_was != null and is_instance_valid(_cam_was):
		_cam_was.current = true
	_cam_was = null


func _aim_movie(at: Vector3, heading: float, pitch: float, roll: float = 0.0) -> void:
	_grab_camera()
	if _movie_cam == null:
		return
	var h := deg_to_rad(heading)
	var p := deg_to_rad(pitch)
	var look := at + Vector3(-sin(h) * cos(p), cos(h) * cos(p), sin(p))
	_movie_cam.global_position = _panda_world(at)
	var focus := _panda_world(look)
	if _movie_cam.global_position.distance_squared_to(focus) > 0.04:
		_movie_cam.look_at(focus, Vector3.UP)
	if absf(roll) > 0.05:
		# Panda roll is around the look axis. Godot's camera looks down local -Z.
		_movie_cam.rotate_object_local(Vector3(0, 0, -1), deg_to_rad(roll))


func _aim_at(at: Vector3, focus_at: Vector3) -> void:
	_grab_camera()
	if _movie_cam == null:
		return
	_movie_cam.global_position = _panda_world(at)
	var focus := _panda_world(focus_at)
	if _movie_cam.global_position.distance_squared_to(focus) > 0.04:
		_movie_cam.look_at(focus, Vector3.UP)


func _aim_track(shots: Array, t: float) -> void:
	if shots.is_empty():
		return
	var index := 0
	while index < shots.size() - 1 and t >= float((shots[index + 1] as Array)[0]):
		index += 1
	var a: Array = shots[index]
	var from := a[1] as Vector3
	var heading := float(a[2])
	var pitch := float(a[3])
	if index >= shots.size() - 1:
		_aim_movie(from, heading, pitch)
		return
	var b: Array = shots[index + 1]
	var span := float(b[0]) - float(a[0])
	if b.size() <= 4 or not bool(b[4]) or span <= 0.05:
		_aim_movie(from, heading, pitch)
		return
	var along := clampf((t - float(a[0])) / span, 0.0, 1.0)
	var to := b[1] as Vector3
	_aim_movie(from.lerp(to, along), lerpf(heading, float(b[2]), along), lerpf(pitch, float(b[3]), along))


func _ceo_say(lines: PackedStringArray, next: String) -> void:
	_pages = lines
	_page = 0
	_act_t = 0.0
	_ceo_beat = 0
	_page_next = next
	_mode = "ceo_talk"
	if not lines.is_empty():
		_tell(lines[0])
		_movie_bubble(lines[0], _line_is_ceo(0))


func _tick_ceo_talk(delta: float) -> void:
	if _page_next == "seltzer" and _ceo_beat < 2:
		if _gil == null or not is_instance_valid(_gil) or not _gil.visible:
			_show_gil_briefing()
	_tick_door(delta)
	_tick_puffs(delta)
	if _suit_at >= 0.0 and _clock >= _suit_at:
		_suit_at = -1.0
		_wear_waiter()
	if _strip_at >= 0.0 and _clock >= _strip_at:
		_strip_at = -1.0
		_clear_waiter()
		_begin_slip()
		_sad_eyes()
	if _eyes_back >= 0.0 and _clock >= _eyes_back:
		_normal_eyes()
	if _slip_hold:
		var actor := _toon_actor()
		if actor != null:
			if _slip_left > 0.0:
				_slip_left = maxf(_slip_left - delta, 0.0)
			actor.pose_action("slip-backward", _slip_span - _slip_left)
	if _gil_job == "walk_in":
		_tick_walk_in(delta)
		return
	_act_t += delta
	if _page_next == "cogs":
		_tick_intro_movie(delta)
	elif _page_next == "banquet":
		_tick_banquet_movie(delta)
	elif _page_next == "threat":
		_tick_threat_movie()
	elif _page_next == "seltzer":
		_tick_seltzer_movie()


func _place_banquet(boss: Node) -> void:
	var state: Dictionary = boss.call("world_state")
	var rows: Array = state.get("diners", [])
	var locators := _table_locators()
	var seats := 4
	if not rows.is_empty() and not locators.is_empty():
		seats = maxi(int(ceil(float(rows.size()) / float(mini(locators.size(), rows.size())))), 1)
	_diners.clear()
	for index in rows.size():
		if not (rows[index] is Dictionary):
			continue
		var row: Dictionary = rows[index]
		var table_index := int(row.get("table", index / seats))
		var seat_index := int(row.get("seat", index % seats))
		var node := _seat_diner(locators, table_index, seat_index, index, row)
		_diners.append({
			"index": index,
			"seat": seat_index,
			"node": node,
			"body": String(row.get("body", "c")),
			"clip": "",
			"age": 0.0,
		})
	_fill_belt(false)


func _place_seltzer() -> void:
	var origin := Vector3(0.0, 355.0, 0.0)
	if _root != null:
		origin = _root.to_global(origin)
	var boss_node: Node3D = null
	if _root != null:
		boss_node = _root.get_node_or_null("CEO") as Node3D
	if boss_node == null:
		var boss_path := "res://assets/cogs/bosses/bossbot_ceo_body.glb"
		boss_node = _model_or_box(boss_path, Vector3(0.0, 355.0, 0.0), "CEO", Color(0.15, 0.2, 0.45), Vector3(2.6, 5.4, 2.2))
		if not ResourceLoader.exists(boss_path):
			boss_node.global_position = origin
	_boss_pos = boss_node.global_position
	for diner in _diners:
		var node := diner.get("node") as Node3D
		if node != null:
			node.visible = false
	if _find_all("BanquetTable").is_empty() and _boss != null:
		# The banquet was skipped, so the tables are not out yet.
		var locators := _table_locators()
		var wanted := int((_boss.call("ceo_table") as Dictionary).get("tables", 8))
		for index in mini(wanted, locators.size()):
			_banquet_table(locators[index], index)
	for table in _find_all("BanquetTable"):
		if not table.has_meta("table_index"):
			continue
		for chair_index in 8:
			var chair := table.find_child("chair_%d" % (chair_index + 1), true, false) as Node3D
			if chair != null:
				chair.visible = false
		var lamp := table.find_child("lamp_med_5", true, false) as Node3D
		if lamp != null:
			lamp.visible = false
		var locator := table.find_child("bottle_locator", true, false) as Node3D
		var spot := locator.global_position if locator != null else table.global_position
		var table_index := int(table.get_meta("table_index", _bottle_count()))
		var bottle := _model_or_box("res://assets/cog_hq/seltzer_bottle.glb", Vector3.ZERO, "Bottle%d" % _bottle_count(), Color(0.55, 0.75, 0.9), Vector3(0.6, 1.2, 0.6))
		bottle.global_position = spot
		bottle.set_meta("table", table_index)
	if _root != null and _root.get_node_or_null("Bottle0") == null:
		var fallback := _model_or_box("res://assets/cog_hq/seltzer_bottle.glb", Vector3(6.0, 200.0, 0.0), "Bottle0", Color(0.55, 0.75, 0.9), Vector3(0.6, 1.2, 0.6))
		fallback.position = Vector3(6.0, 200.0, 0.0)
	var spots: Array[Vector3] = [Vector3(-45.0, 100.0, 0.25), Vector3(-15.0, 100.0, 0.25), Vector3(15.0, 100.0, 0.25), Vector3(45.0, 100.0, 0.25)]
	for index in spots.size():
		if _root.get_node_or_null("GolfTee%d" % index) != null:
			continue
		var tee := _model_or_box("res://assets/battle/props/golf-ball.glb", spots[index], "GolfTee%d" % index, Color(0.95, 0.95, 0.95), Vector3(0.5, 0.5, 0.5))
		tee.position = spots[index]
	_fill_belt(true)


func _bottle_count() -> int:
	var count := 0
	while _root != null and _root.get_node_or_null("Bottle%d" % count) != null:
		count += 1
	return count


func _table_locators() -> Array[Node3D]:
	var found := _find_all("TableLocator_")
	found.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _locator_index(a.name) < _locator_index(b.name)
	)
	return found


func _locator_index(node_name: String) -> int:
	var parts := node_name.split("_")
	if parts.is_empty():
		return 0
	return int(parts[parts.size() - 1])


func _seat_diner(locators: Array[Node3D], table_index: int, seat_index: int, index: int, row: Dictionary) -> Node3D:
	var headings: Array[float] = [90.0, 90.0, 0.0, 0.0, -90.0, -90.0, 180.0, 180.0]
	var heading := headings[seat_index % headings.size()]
	if table_index < locators.size():
		var table := _banquet_table(locators[table_index], table_index)
		var chair := table.find_child("chair_%d" % (seat_index + 1), true, false) as Node3D
		if chair != null:
			var pivot := Node3D.new()
			pivot.name = "Seat%d" % index
			chair.add_child(pivot)
			pivot.basis = Basis(Vector3(0, 0, 1), deg_to_rad(heading))
			# sitLocator hangs from correctHeading, so this turns with the way the chair faces.
			pivot.position = pivot.basis * (Vector3(0.5, 3.65, -3.75) if String(row.get("body", "c")) == "c" else Vector3(0.5, 2.5, -2.4))
			return _diner_suit(pivot, index, row)
	var box := _box(Vector3.ZERO, Color(0.35, 0.32, 0.38), Vector3(0.8, 1.5, 0.8), "Seat%d" % index)
	box.position = Vector3(float(seat_index) * 3.0 - 6.0, 80.0 + float(table_index) * 4.0, 0.0)
	return box


func _banquet_table(locator: Node3D, index: int) -> Node3D:
	var existing := locator.get_node_or_null("BanquetTable") as Node3D
	if existing != null:
		return existing
	var table := _model_or_box("res://assets/cog_hq/banquet_table.glb", Vector3.ZERO, "BanquetTable", Color(0.45, 0.32, 0.18), Vector3(4.0, 1.0, 4.0))
	table.reparent(locator)
	table.transform = Transform3D.IDENTITY
	table.name = "BanquetTable"
	table.set_meta("table_index", index)
	return table


func _diner_suit(pivot: Node3D, index: int, row: Dictionary) -> Node3D:
	var suit := StreetCog.new()
	suit.name = "Diner%d" % index
	_root.add_child(suit)
	suit.present({
		"code": String(row.get("code", "f")),
		"name": String(row.get("cog_name", "Cog")),
		"dept": "c",
		"body": String(row.get("body", "c")),
		"height": float(row.get("height", 4.0)),
		"level": int(row.get("level", 8)),
		"hp": 1,
		"max": 1,
	}, {})
	suit.set_process(false)
	if suit.has_method("_release_nametag"):
		suit.call("_release_nametag")
	pivot.force_update_transform()
	suit.force_update_transform()
	suit.global_position = pivot.global_position
	var ahead := pivot.to_global(Vector3(0, 1, 0))
	if suit.global_position.distance_squared_to(ahead) > 0.04:
		suit.look_at(ahead, Vector3.UP)
	return suit


func _show_power(charging: bool) -> void:
	if _power_root == null:
		var layer := CanvasLayer.new()
		layer.layer = 30
		add_child(layer)
		_power_root = Control.new()
		_power_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_power_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_power_root)
		var frame := ColorRect.new()
		frame.color = Color(0.45, 0.45, 0.45, 0.55)
		frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		frame.offset_left = -160.0
		frame.offset_top = -96.0
		frame.offset_right = 160.0
		frame.offset_bottom = -68.0
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_power_root.add_child(frame)
		_power_fill = ColorRect.new()
		_power_fill.color = Color(0.95, 0.15, 0.15)
		_power_fill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_power_fill.offset_left = -156.0
		_power_fill.offset_top = -92.0
		_power_fill.offset_right = -156.0
		_power_fill.offset_bottom = -72.0
		_power_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_power_root.add_child(_power_fill)
	if not charging:
		_power_root.visible = false
		return
	var amount := _water_power(_spray) * 100.0
	if _station == "tee":
		amount = _ball_power(_spray)
	amount = clampf(amount, 0.0, 100.0)
	_power_root.visible = true
	_power_fill.offset_right = lerpf(-156.0, 156.0, amount / 100.0)
	if _station == "bottle" and amount >= 97.0:
		_power_fill.color = Color(0.95, 0.1, 0.1)
	elif _station == "bottle" and amount >= 75.0:
		_power_fill.color = Color(0.95, 0.85, 0.15)
	else:
		_power_fill.color = Color(0.95, 0.15, 0.15)


func _input(event: InputEvent) -> void:
	if _mode != "seltzer" or not _golf:
		return
	if not _KEYS.event_is_cancel(event):
		return
	_step_off()
	get_viewport().set_input_as_handled()


func _step_off() -> void:
	if _mode == "cfo":
		if _crane >= 0:
			_leave_crane()
		return
	if _mode == "cannon":
		_leave_cannon()
		return
	if not _golf or _squashed:
		return
	var body := _body()
	var node := _station_node()
	var tee := _station == "tee"
	_leave_station()
	if body == null or node == null:
		return
	var back := node.position - _aim_vector(_tee_h) * 10.0
	back.z = 0.0
	if tee:
		body.global_position = _root.to_global(back)
		return
	_hop = 0.0
	_hop_from = body.global_position
	_hop_to = _root.to_global(back)
	_lock_toon()


## Lets go of the bottle or the ball. It will not take the toon again for five seconds.
func _leave_station() -> void:
	if not _golf:
		return
	_golf = false
	_spray = 0.0
	_station_arm = true
	_cool = 0.3
	_seat_rest = _clock + 5.0
	_station_sound(false)
	_squash_toon(false)
	_hide_putter()
	_release_board(_body())
	_release_camera()
	_free_toon()


func _show_leave() -> void:
	var show := (_mode == "seltzer" and _golf) or (_mode == "cfo" and _crane >= 0) or (_mode == "cannon" and _cannon)
	if not is_inside_tree():
		if _leave_button != null:
			_leave_button.visible = false
			_leave_label.visible = false
		return
	if _leave_button == null:
		if not show:
			return
		if _power_root == null:
			_show_power(false)
		var layer := _power_root.get_parent()
		_leave_button = TextureButton.new()
		_leave_button.texture_normal = _LEAVE_UP
		_leave_button.texture_pressed = _LEAVE_DOWN
		_leave_button.texture_hover = _LEAVE_HOVER
		_leave_button.ignore_texture_size = true
		_leave_button.stretch_mode = TextureButton.STRETCH_SCALE
		_leave_button.focus_mode = Control.FOCUS_NONE
		_leave_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_leave_button.pressed.connect(_step_off)
		ToonGui.button_sounds(_leave_button)
		layer.add_child(_leave_button)
		_leave_label = Label.new()
		_leave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_leave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_leave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_leave_label)
	var view := get_viewport().get_visible_rect().size
	var unit := view.y * 0.5
	# CloseBtn is 0.1125 across. scale 2 makes it 0.225. text_pos (0, -0.07) sits under it after that scale.
	ToonGui.place(_leave_button, view, 1.05, -0.82, 0.225, 0.225)
	var px := maxi(int(round(0.08 * unit)), 8)
	ToonGui.style_label(_leave_label, Color.WHITE, px, Color(0, 0, 0, 0), 0)
	if _mode == "cfo":
		_leave_label.text = "Leave Crane"
	elif _mode == "cannon":
		_leave_label.text = "Leave Cannon"
	else:
		_leave_label.text = "Leave Bottle" if _station == "bottle" else "Leave Golf Ball"
	ToonGui.place(_leave_label, view, 1.05, -0.93, 0.9, 0.1)
	_leave_button.visible = show
	_leave_label.visible = show


func _puff_dust(on: Node3D = null, _spread: float = 1.0) -> void:
	var body := on if on != null else _body()
	if body == null:
		return
	var cloud := _dust_cloud()
	if cloud == null:
		return
	var victory := body.name == "CEO"
	var parent := _geometry()
	if parent == null:
		parent = body.get_parent() as Node3D
	if parent == null:
		cloud.queue_free()
		return
	parent.add_child(cloud)
	if victory:
		cloud.global_position = body.to_global(Vector3(0.0, -10.0, 3.0))
		cloud.scale = Vector3.ONE * 4.0
		_sfx("res://assets/effects/fireworks/firework_distance_02.ogg")
	else:
		cloud.global_position = body.to_global(Vector3(0.0, 3.0, -2.0))
		cloud.scale = Vector3.ONE * 0.5
	_puffs.append({
		"mesh": cloud,
		"age": 0.0,
		"fps": 12.0 if victory else 24.0,
		"billboard": not victory,
	})


## The small puff of a Toon that lands.
func _puff_at(spot: Vector3) -> void:
	var cloud := _dust_cloud()
	var parent := _geometry()
	if cloud == null or parent == null:
		return
	parent.add_child(cloud)
	cloud.global_position = spot
	cloud.scale = Vector3.ONE * 0.35
	_puffs.append({"mesh": cloud, "age": 0.0, "fps": 24.0, "billboard": true})


func _dust_cloud() -> Node3D:
	var path := "res://assets/effects/dust_cloud.glb"
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var cloud := packed.instantiate() as Node3D
	if cloud == null:
		return null
	cloud.name = "DustCloud"
	_dust_materials(cloud)
	var frames := cloud.find_child("frames", true, false) as Node3D
	if frames != null:
		for index in frames.get_child_count():
			var frame := frames.get_child(index) as Node3D
			if frame != null:
				frame.visible = index == 0
	return cloud


func _dust_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var active := mesh.get_active_material(0) as StandardMaterial3D
		var mat := StandardMaterial3D.new()
		if active != null:
			mat = active.duplicate() as StandardMaterial3D
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = mat
	for child in node.get_children():
		_dust_materials(child)


func _tick_puffs(delta: float) -> void:
	var kept: Array[Dictionary] = []
	var camera := get_viewport().get_camera_3d()
	for puff in _puffs:
		var age := float(puff.get("age", 0.0)) + delta
		puff["age"] = age
		var cloud := puff.get("mesh") as Node3D
		if cloud == null or not is_instance_valid(cloud):
			continue
		var frames := cloud.find_child("frames", true, false) as Node3D
		var count := frames.get_child_count() if frames != null else 0
		var index := int(age * float(puff.get("fps", 24.0)))
		if count == 0 or index >= count:
			cloud.queue_free()
			continue
		for frame_index in count:
			var frame := frames.get_child(frame_index) as Node3D
			if frame != null:
				frame.visible = frame_index == index
		if bool(puff.get("billboard", false)) and camera != null:
			var flat := camera.global_position
			flat.y = cloud.global_position.y
			if cloud.global_position.distance_squared_to(flat) > 0.04:
				cloud.look_at(flat, Vector3.UP)
		kept.append(puff)
	_puffs = kept


func _place_ceo_at(panda_y: float) -> void:
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		var boss_path := "res://assets/cogs/bosses/bossbot_ceo_body.glb"
		ceo = _model_or_box(boss_path, Vector3(0.0, panda_y, 0.0), "CEO", Color(0.15, 0.2, 0.45), Vector3(2.6, 5.4, 2.2))
		if not ResourceLoader.exists(boss_path):
			ceo.global_position = _root.to_global(Vector3(0.0, panda_y, 0.0))
		return
	ceo.position = Vector3(0.0, panda_y, 0.0)


func _belt_sound(playing: bool) -> void:
	if not playing:
		if _belt_loop != null and is_instance_valid(_belt_loop):
			_belt_loop.stop()
		return
	if _belt_loop == null or not is_instance_valid(_belt_loop):
		var path := "res://assets/cog_hq/audio/CHQ_FACT_conveyor_belt.ogg"
		if not ToonAudio.present(path):
			return
		var stream := load(path) as AudioStream
		if stream == null:
			return
		stream = stream.duplicate()
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_belt_loop = AudioStreamPlayer.new()
		_belt_loop.stream = stream
		_belt_loop.volume_db = -10.0
		add_child(_belt_loop)
	if not _belt_loop.playing:
		_belt_loop.play()


func _pose_diner(diner: Dictionary, row: Dictionary, delta: float) -> void:
	var status := String(row.get("status", ""))
	var cog := diner.get("node") as Node
	if cog == null or not cog.has_method("_pose_elapsed"):
		var box := diner.get("node") as Node3D
		if box != null:
			var glow := status == "hungry" or status == "angry"
			box.scale = Vector3(1.25, 1.25, 1.25) if glow else Vector3.ONE
			box.visible = status != "dead"
			_diner_icon(diner, box, row)
		return
	var want := "sit_hungry_right"
	var meal := 0.0
	if status == "angry":
		want = "sit_angry"
	elif status == "eating":
		var duration := float(row.get("eat", 25.0))
		var left := float(row.get("left", 0.0))
		meal = maxf(duration - left, 0.0)
		var eat_in := 32.0 / 24.0
		var eat_out := 21.0 / 24.0
		if meal < 5.0:
			want = "sit"
		elif meal < 5.0 + eat_in:
			want = "sit_eat_in"
		elif meal < duration - eat_out:
			want = "sit_eat_loop"
		else:
			want = "sit_eat_out"
	elif status == "dead":
		want = "sit_lose"
	elif int(row.get("lean", 0)) == 1:
		want = "sit_hungry_left"
	if String(diner.get("clip", "")) != want:
		diner["clip"] = want
		diner["age"] = 0.0
	if status == "eating" and (want == "sit_eat_in" or want == "sit_eat_out"):
		var duration_now := float(row.get("eat", 25.0))
		if want == "sit_eat_in":
			diner["age"] = maxf(meal - 5.0, 0.0)
		else:
			diner["age"] = maxf(meal - (duration_now - 21.0 / 24.0), 0.0)
	else:
		diner["age"] = float(diner.get("age", 0.0)) + delta
	_hold_meal(diner, cog as Node3D, status == "eating" and meal >= 5.0 + 6.0 / 24.0 and meal < float(row.get("eat", 25.0)) - 21.0 / 24.0 + 12.0 / 24.0)
	var body_name := String(diner.get("body", "c"))
	var path := "res://assets/cogs/anims/%s/%s.walk" % [body_name, want]
	if not FileAccess.file_exists(path):
		if status == "dead":
			(cog as Node3D).visible = false
		return
	# A clip is tied to the meshes it was read for, so each diner keeps their own.
	var banks: Dictionary = diner.get("banks", {})
	if not banks.has(path):
		var loaded: Variant = cog.call("_read_bank", path)
		if loaded is Dictionary:
			banks[path] = loaded
			diner["banks"] = banks
	var bank: Dictionary = banks.get(path, {})
	var looping := want != "sit_eat_in" and want != "sit_eat_out" and want != "sit_lose"
	cog.call("_pose_elapsed", bank, float(diner.get("age", 0.0)), 24.0, looping)
	var show_lose := status == "dead" and want == "sit_lose" and float(diner.get("age", 0.0)) <= 2.4
	(cog as Node3D).visible = status != "dead" or show_lose
	_diner_icon(diner, cog as Node3D, row)


func _fill_belt(snacks: bool) -> void:
	for item in _food:
		var old := item.get("mesh") as Node
		if old != null:
			old.queue_free()
	_food.clear()
	_belts.clear()
	for belt_index in 2:
		var start := _find("conveyer_belt_start_%d" % (belt_index + 1))
		var finish := _find("conveyer_belt_end_%d" % (belt_index + 1))
		if start == null or finish == null:
			continue
		var span := start.global_position.distance_to(finish.global_position)
		if span < 1.0:
			continue
		_belts.append(start.global_position)
		for slot in 4:
			var mesh := _belt_mesh(snacks, slot, belt_index)
			_food.append({
				"mesh": mesh,
				"start": start.global_position,
				"end": finish.global_position,
				"length": span,
				"slot": slot,
				"belt": belt_index,
				"heal": [1, 2, 3, 4][slot],
				"picked": -1,
			})
	if _food.is_empty():
		var pad := _panda_box(0.0, 200.0, 0.0, Color(0.7, 0.45, 0.2), Vector3(8.0, 0.4, 1.4), "Belt")
		_belts.append(pad.global_position)


func _belt_mesh(snacks: bool, slot: int, belt_index: int) -> Node3D:
	var names: PackedStringArray = PackedStringArray([
		"res://assets/cog_hq/picnic_apple.glb",
		"res://assets/cog_hq/picnic_cupcake.glb",
		"res://assets/cog_hq/picnic_sandwich.glb",
		"res://assets/cog_hq/picnic_cake.glb",
	])
	var path := "res://assets/cog_hq/can_of_food.glb"
	var scale := 0.75
	if snacks:
		path = names[slot]
		scale = 4.0 if slot == 3 else 5.0
	var mesh := _model_or_box(path, Vector3.ZERO, "BeltFood%d_%d" % [belt_index, slot], Color(0.72, 0.48, 0.2), Vector3(0.7, 0.5, 0.7))
	mesh.scale = Vector3.ONE * scale
	# It lies in the middle of the room until the belt starts to move it.
	mesh.visible = false
	return mesh


func _diner_icon(diner: Dictionary, cog: Node3D, row: Dictionary) -> void:
	if cog == null:
		return
	var status := String(row.get("status", ""))
	var icons := diner.get("icons") as Node3D
	if icons == null or not is_instance_valid(icons):
		var packed := load("res://assets/cog_hq/banquet_icons.glb") as PackedScene
		if packed == null:
			return
		icons = packed.instantiate() as Node3D
		if icons == null:
			return
		cog.add_child(icons)
		icons.position = Vector3(0.0, float(diner.get("height", 4.0)) + 1.4, 0.0)
		diner["icons"] = icons
	var show_name := "Hunger"
	if status == "angry":
		show_name = "Anger"
	elif status == "eating":
		show_name = "Food"
	for icon_name in ["Hunger", "Anger", "Food"]:
		var icon := icons.find_child(icon_name, true, false) as Node3D
		if icon != null:
			icon.visible = icon_name == show_name and status != "dead"
	icons.visible = status != "dead"
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if camera != null and icons.global_position.distance_squared_to(camera.global_position) > 0.04:
		icons.look_at(camera.global_position, Vector3.UP)
	if status == "angry" or status == "dead":
		return
	var duration := float(row.get("eat", 25.0)) if status == "eating" else float(row.get("hungry", 30.0))
	var left := float(row.get("left", duration))
	var cover := 1.0 - clampf(left / maxf(duration, 0.1), 0.0, 1.0)
	var meter := icons.get_node_or_null("Meter") as MeshInstance3D
	if meter == null:
		meter = MeshInstance3D.new()
		meter.name = "Meter"
		var quad := QuadMesh.new()
		quad.size = Vector2(1.1, 1.1)
		meter.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.15, 0.15, 0.15, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		meter.material_override = mat
		icons.add_child(meter)
	meter.position = Vector3(0.0, -0.55 + cover * 0.55, 0.05)
	meter.scale = Vector3(1.0, maxf(cover, 0.02), 1.0)
	var shown := icons.find_child(show_name, true, false) as Node3D
	if shown != null:
		if left < 10.0:
			var flash := 0.5 + 0.5 * sin(_clock * 10.0)
			shown.scale = Vector3.ONE * lerpf(1.0, 1.25, flash)
		else:
			shown.scale = Vector3.ONE


func _hold_meal(diner: Dictionary, cog: Node3D, holding: bool) -> void:
	var can := diner.get("food") as Node3D
	if not holding:
		if can != null:
			can.visible = false
		return
	var hands := cog.find_child("hands", true, false) as Node3D
	var arm := hands.get_parent() as Node3D if hands != null else cog
	var size := "c" if String(diner.get("body", "c")) == "c" else "a"
	if can == null or not is_instance_valid(can):
		can = _model_or_box("res://assets/cog_hq/can_of_food.glb", Vector3.ZERO, "Meal", Color(0.72, 0.48, 0.2), Vector3(0.4, 0.3, 0.4))
		can.reparent(arm, false)
		can.scale = Vector3.ONE * 0.75 * (0.6 if size == "c" else 0.8)
		diner["food"] = can
	can.visible = true
	var keys: Array = _EAT_IN[size]
	var step := 5.0
	var frame := 999.0
	var clip := String(diner.get("clip", ""))
	if clip == "sit_eat_in":
		frame = float(diner.get("age", 0.0)) * 24.0
	elif clip == "sit_eat_out":
		keys = _EAT_OUT[size]
		step = 3.0
		frame = float(diner.get("age", 0.0)) * 24.0
	var at := clampf(frame / step, 0.0, float(keys.size() - 1))
	var low := int(at)
	var high := mini(low + 1, keys.size() - 1)
	can.position = (keys[low] as Vector3).lerp(keys[high] as Vector3, at - float(low))


func _ensure_food_belts() -> void:
	if _root == null or _root.get_node_or_null("FoodBelt1") != null:
		return
	# DistributedFoodBelt.setPos(conveyer_belt_start). Panda positions from BanquetInterior_1.
	var spots := [
		Vector3(-111.369, 61.7974, 3.86091),
		Vector3(112.622, 61.7974, 3.86091),
	]
	for index in 2:
		_model_or_box(
			"res://assets/cog_hq/food_belt%d.glb" % (index + 1),
			spots[index],
			"FoodBelt%d" % (index + 1),
			Color(0.45, 0.42, 0.38),
			Vector3(6.0, 1.0, 60.0)
		)


func _scroll_tide(node: Node, amount: float) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			for surface in mesh.mesh.get_surface_count():
				var mat := mesh.get_surface_override_material(surface) as StandardMaterial3D
				if mat == null:
					var active := mesh.get_active_material(surface)
					if active is StandardMaterial3D:
						mat = (active as StandardMaterial3D).duplicate() as StandardMaterial3D
						mat.texture_repeat = true
						mesh.set_surface_override_material(surface, mat)
				if mat != null:
					# uvj_WakeWhiteTide1's animated channel is Y, and that becomes the texture V.
					mat.uv1_offset.y = amount
	for child in node.get_children():
		_scroll_tide(child, amount)


func _tick_belt(delta: float, body: CharacterBody3D, snacks: bool) -> void:
	_belt_sound(true)
	_ensure_food_belts()
	# BeltActorPlayRate 5.35 (snacks: 5.35 * ToonupBeltSpeed / BeltSpeed). The tide joint
	# travels Y 0→1 across 200 frames at 24 fps, so one UV cycle is 200 / (24 * play rate).
	var play := 5.35 * (1.0 / 5.0 if snacks else 1.0)
	_belt_u += delta * play * 24.0 / 200.0
	if _root != null:
		for index in 2:
			var belt := _root.get_node_or_null("FoodBelt%d" % (index + 1))
			if belt == null:
				continue
			var tide := belt.find_child("mesh_tide1", true, false)
			if tide != null:
				_scroll_tide(tide, _belt_u)
	var speed := 1.0 if snacks else 5.0
	for slot in _food.size():
		var item: Dictionary = _food[slot]
		var mesh := item.get("mesh") as Node3D
		if mesh == null:
			continue
		var length := float(item.get("length", 1.0))
		var along := _clock * speed + float(item.get("slot", 0)) * length / 4.0
		var lap := int(along / length)
		var frac := fposmod(along, length) / length
		var start: Vector3 = item["start"]
		var finish: Vector3 = item["end"]
		mesh.global_position = start.lerp(finish, frac)
		var dropping := frac > 0.92
		if dropping:
			mesh.global_position.y = lerpf(mesh.global_position.y, 0.2, (frac - 0.92) / 0.08)
		var picked := int(item.get("picked", -1))
		mesh.visible = picked != lap and not dropping and not bool(item.get("broken", false))
		if not mesh.visible or dropping:
			continue
		# The pickup tube is 8 long and lies across the belt.
		var gap := body.global_position - mesh.global_position
		if absf(gap.x) > 5.0 or absf(gap.z) > 2.4:
			continue
		if snacks:
			if _golf or not bool(_boss.call("can_snack")):
				continue
			item["picked"] = lap
			mesh.visible = false
			_boss.call("note_snack", int(item.get("heal", 1)))
			_sfx("res://assets/cog_hq/audio/LB_toonup.ogg")
		elif not _carry:
			item["picked"] = lap
			mesh.visible = false
			_carry = true
			_sfx("res://assets/audio/sfx/SZ_MM_gliss.ogg")
		_food[slot] = item


func _follow_plate(body: CharacterBody3D) -> void:
	var plate: Node3D = null
	if _root != null:
		plate = _root.get_node_or_null("Plate") as Node3D
	var toon := _playground_toon()
	if not _carry:
		if plate != null:
			plate.visible = false
			if _root != null and plate.get_parent() != _root:
				plate.reparent(_root, false)
		if toon != null and toon.has_method("set_waiter_tray"):
			toon.call("set_waiter_tray", false)
		return
	if plate == null:
		plate = _model_or_box("res://assets/cog_hq/can_of_food.glb", Vector3.ZERO, "Plate", Color(0.72, 0.48, 0.2), Vector3(0.5, 0.35, 0.5))
	var suit := toon.get("_cog_suit") as Node3D if toon != null else null
	var hands := suit.find_child("hands", true, false) as Node3D if suit != null else null
	if hands != null:
		var arm := hands.get_parent() as Node3D
		if plate.get_parent() != arm:
			plate.reparent(arm, false)
			plate.basis = Basis.IDENTITY
			var grown := maxf(arm.global_basis.get_scale().x, 0.01)
			plate.scale = Vector3.ONE * 0.75 / grown
		plate.position = _TRAY_HAND.get(String(suit.get("body")), _TRAY_HAND["c"])
	else:
		if _root != null and plate.get_parent() != _root:
			plate.reparent(_root, false)
		plate.global_position = body.global_position + Vector3(0.6, 1.3, 0.0)
		plate.scale = Vector3.ONE * 0.75
	plate.visible = true
	if toon != null and toon.has_method("set_waiter_tray"):
		toon.call("set_waiter_tray", true)


func _swing_door(heading: float, seconds: float) -> void:
	var door := _find("door3")
	if door == null:
		_banquet_door(heading)
		return
	_door_from = float(door.get_meta("heading", 0.0))
	_door_to = heading
	_door_age = 0.0
	_door_span = maxf(seconds, 0.05)


func _tick_door(delta: float) -> void:
	if _door_span <= 0.0:
		return
	_door_age += delta
	var along := clampf(_door_age / _door_span, 0.0, 1.0)
	_banquet_door(lerpf(_door_from, _door_to, along))
	if along >= 1.0:
		_door_span = 0.0


func _aim_world(from: Vector3, at: Vector3) -> void:
	_grab_camera()
	if _movie_cam == null:
		return
	_movie_cam.global_position = from
	if from.distance_squared_to(at) > 0.04:
		_movie_cam.look_at(at, Vector3.UP)


func _aim_toon_front() -> void:
	var body := _body()
	if body == null:
		return
	var forward := Vector3(0.0, 0.0, -1.0)
	var actor := _toon_actor(body)
	if actor != null:
		forward = actor.global_transform.basis.y
		forward.y = 0.0
		if forward.length_squared() > 0.01:
			forward = forward.normalized()
		else:
			forward = Vector3(0.0, 0.0, -1.0)
	var from := body.global_position + forward * 19.0 + Vector3.UP * 6.0
	_aim_world(from, body.global_position - forward * 1.5 + Vector3.UP * (6.0 - tan(deg_to_rad(5.0)) * 19.0))


func _tick_chest(delta: float) -> void:
	_ensure_chest()
	if _chest == null or _boss == null:
		return
	var state: Dictionary = _boss.call("world_state")
	var cap := maxf(float(state.get("max", 500.0)), 1.0)
	var health := 1.0 - clampf(float(state.get("hp", 0.0)) / cap, 0.0, 1.0)
	_paint_chest(health)
	if _chest_condition < 4:
		return
	_chest_blink += delta
	var hold := 0.25 if _chest_condition == 5 else 0.75
	var span := hold if _chest_red else 0.1
	if _chest_blink < span:
		return
	_chest_blink = 0.0
	_chest_red = not _chest_red
	_apply_chest_blink()


func _ensure_chest() -> void:
	if _chest != null and is_instance_valid(_chest):
		_chest.visible = true
		return
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	var joint := ceo.find_child("joint_lifeMeter", true, false) as Node3D
	if joint == null:
		return
	var light := Node3D.new()
	light.name = "HealthLight"
	joint.add_child(light)
	light.rotate_object_local(Vector3.RIGHT, deg_to_rad(-20.0))
	var disc := _chest_card("res://assets/cogs/bosses/minnie_circle.glb", "Disc")
	if disc == null:
		disc = MeshInstance3D.new()
		disc.name = "Disc"
		disc.mesh = StreetCog._disc_mesh()
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.scale = Vector3(2.0, 2.0, 2.0)
	else:
		light.scale = Vector3(6.0, 6.0, 6.0)
	_chest_scale = light.scale
	_chest_mat = _chest_material(Color(0, 1, 0), false)
	_take_card_texture(disc, _chest_mat)
	disc.material_override = _chest_mat
	light.add_child(disc)
	var glow := _chest_card("res://assets/cogs/bosses/boss_glow.glb", "Glow")
	if glow == null:
		glow = MeshInstance3D.new()
		glow.name = "Glow"
		glow.mesh = StreetCog._disc_mesh()
		glow.scale = Vector3(1.55, 1.55, 1.55)
		glow.position = Vector3(0.0, 0.04, 0.0)
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		glow.scale = Vector3(0.28, 0.28, 0.28)
		glow.position = Vector3(-0.005, 0.01, 0.015)
	_chest_glow = _chest_material(Color(0.25, 1, 0.25, 0.5), true)
	_take_card_texture(glow, _chest_glow)
	glow.material_override = _chest_glow
	light.add_child(glow)
	_chest = light
	_chest_condition = -1


func _chest_card(path: String, node_name: String) -> MeshInstance3D:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var root := packed.instantiate()
	var card: MeshInstance3D = null
	if root is MeshInstance3D:
		card = root as MeshInstance3D
	else:
		card = root.find_child("*", true, false) as MeshInstance3D
		if card == null:
			for child in root.find_children("*", "MeshInstance3D", true, false):
				card = child as MeshInstance3D
				break
		if card != null and card.get_parent() != null:
			card.get_parent().remove_child(card)
		root.queue_free()
	if card == null:
		return null
	card.name = node_name
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return card


func _take_card_texture(card: MeshInstance3D, mat: StandardMaterial3D) -> void:
	var active := card.get_active_material(0) as StandardMaterial3D
	if active == null or active.albedo_texture == null:
		return
	mat.albedo_texture = active.albedo_texture
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _chest_material(color: Color, glow: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


func _chest_tone(index: int, glow: bool) -> Color:
	var solid: Array[Color] = [
		Color(0, 1, 0, 1),
		Color(1, 1, 0, 1),
		Color(1, 0.5, 0, 1),
		Color(1, 0, 0, 1),
		Color(0.3, 0.3, 0.3, 1),
	]
	var soft: Array[Color] = [
		Color(0.25, 1, 0.25, 0.5),
		Color(1, 1, 0.25, 0.5),
		Color(1, 0.5, 0.25, 0.5),
		Color(1, 0.25, 0.25, 0.5),
		Color(0.3, 0.3, 0.3, 0.0),
	]
	var row := soft if glow else solid
	return row[clampi(index, 0, row.size() - 1)]


func _paint_chest(health: float) -> void:
	if _chest_mat == null or _chest_glow == null:
		return
	var condition := 5
	if health > 0.95:
		condition = 0
	elif health > 0.7:
		condition = 1
	elif health > 0.3:
		condition = 2
	elif health > 0.05:
		condition = 3
	elif health > 0.0:
		condition = 4
	if condition == _chest_condition:
		return
	_chest_condition = condition
	_chest_blink = 0.0
	_chest_red = true
	_chest.scale = _chest_scale
	if condition >= 4:
		_apply_chest_blink()
		return
	_chest_mat.albedo_color = _chest_tone(condition, false)
	_chest_glow.albedo_color = _chest_tone(condition, true)


func _apply_chest_blink() -> void:
	if _chest_mat == null or _chest_glow == null or _chest == null or not is_instance_valid(_chest):
		return
	var index := 3 if _chest_red else 4
	_chest_mat.albedo_color = _chest_tone(index, false)
	_chest_glow.albedo_color = _chest_tone(index, true)
	var pulse := 1.17 if _chest_condition == 5 and _chest_red else 1.0
	_chest.scale = _chest_scale * pulse


func _scale_club(amount: float) -> void:
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	var club := ceo.find_child("golfclub", true, false) as Node3D
	if club == null:
		return
	club.scale = Vector3.ONE * amount


func _py2_suit(do_id: int) -> int:
	# Python 2 random.seed(doId); random.randint(0, 7). SuitDNA.getRandomSuitByDept('c').
	var mt: Array[int] = []
	mt.resize(624)
	var number := absi(do_id)
	var key: Array[int] = []
	if number == 0:
		key.append(0)
	else:
		while number > 0:
			key.append(number & 0xffffffff)
			number >>= 32
	mt[0] = 19650218
	for step in range(1, 624):
		var prev := mt[step - 1]
		mt[step] = (1812433253 * (prev ^ (prev >> 30)) + step) & 0xffffffff
	var index := 1
	var key_at := 0
	var left := key.size()
	if left < 624:
		left = 624
	while left > 0:
		var seed_prev := mt[index - 1]
		mt[index] = ((mt[index] ^ ((seed_prev ^ (seed_prev >> 30)) * 1664525)) + key[key_at] + key_at) & 0xffffffff
		index += 1
		key_at += 1
		if index >= 624:
			mt[0] = mt[623]
			index = 1
		if key_at >= key.size():
			key_at = 0
		left -= 1
	left = 623
	while left > 0:
		var mix_prev := mt[index - 1]
		mt[index] = ((mt[index] ^ ((mix_prev ^ (mix_prev >> 30)) * 1566083941)) - index) & 0xffffffff
		index += 1
		if index >= 624:
			mt[0] = mt[623]
			index = 1
		left -= 1
	mt[0] = 0x80000000
	var upper := 0x80000000
	var lower := 0x7fffffff
	var matrix := 0x9908b0df
	for step in 227:
		var mixed := (mt[step] & upper) | (mt[step + 1] & lower)
		var twist := mt[step + 397] ^ (mixed >> 1)
		if (mixed & 1) != 0:
			twist ^= matrix
		mt[step] = twist & 0xffffffff
	for step in range(227, 623):
		var mixed_b := (mt[step] & upper) | (mt[step + 1] & lower)
		var twist_b := mt[step - 227] ^ (mixed_b >> 1)
		if (mixed_b & 1) != 0:
			twist_b ^= matrix
		mt[step] = twist_b & 0xffffffff
	var mixed_last := (mt[623] & upper) | (mt[0] & lower)
	var last := mt[396] ^ (mixed_last >> 1)
	if (mixed_last & 1) != 0:
		last ^= matrix
	mt[623] = last & 0xffffffff
	var word := mt[0]
	word ^= word >> 11
	word ^= (word << 7) & 0x9d2c5680
	word ^= (word << 15) & 0xefc60000
	word ^= word >> 18
	return (word & 0xffffffff) >> 29


func _show_gil_briefing() -> void:
	# The seltzer briefing is Gil in his own clothes, facing back toward the elevator.
	_hide_gil_suit()
	_place_gil(Vector3(0.0, -5.0, 0.0))
	if _gil != null and is_instance_valid(_gil):
		_gil.basis = _panda_hpr(0.0, 0.0, 0.0)
		_gil.visible = true


func _show_gil_suit() -> void:
	if _root == null:
		return
	_place_gil(Vector3(0.0, -5.0, 0.0))
	if _gil != null and is_instance_valid(_gil):
		_gil.basis = _panda_hpr(0.0, 0.0, 0.0)
		_gil.visible = false
	if _root.get_node_or_null("GilSuit") != null:
		return
	var do_id := 0
	if _boss != null and _boss.has_method("ceo_do_id"):
		do_id = int(_boss.call("ceo_do_id"))
	if do_id <= 0:
		return
	var bosses: Array = [
		{"code": "f", "name": "Flunky", "body": "c", "height": 4.88},
		{"code": "p", "name": "Pencil Pusher", "body": "b", "height": 5.0},
		{"code": "ym", "name": "Yesman", "body": "a", "height": 5.28},
		{"code": "mm", "name": "Micromanager", "body": "c", "height": 3.25},
		{"code": "ds", "name": "Downsizer", "body": "b", "height": 6.08},
		{"code": "hh", "name": "Head Hunter", "body": "a", "height": 7.45},
		{"code": "cr", "name": "Corporate Raider", "body": "c", "height": 8.23},
		{"code": "tbc", "name": "The Big Cheese", "body": "a", "height": 9.34},
	]
	var picked: Dictionary = bosses[_py2_suit(do_id)]
	var suit := StreetCog.new()
	suit.name = "GilSuit"
	_root.add_child(suit)
	suit.present({
		"code": String(picked.get("code", "f")),
		"name": String(picked.get("name", "Flunky")),
		"dept": "c",
		"body": String(picked.get("body", "c")),
		"height": float(picked.get("height", 4.88)),
		"level": 1,
		"hp": 1,
		"max": 1,
	}, {})
	suit.set_process(false)
	if suit.has_method("_release_nametag"):
		suit.call("_release_nametag")
	suit.global_position = _root.to_global(Vector3(0.0, -5.0, 0.0))
	var ahead := _root.to_global(Vector3(0.0, 10.0, 0.0))
	ahead.y = suit.global_position.y
	if suit.global_position.distance_squared_to(ahead) > 0.04:
		suit.look_at(ahead, Vector3.UP)
	suit.force_update_transform()
	_tag_npc(suit, "Good ol' Gil Giggles")


func _hide_gil_suit() -> void:
	if _root != null:
		var suit := _root.get_node_or_null("GilSuit") as Node3D
		if suit != null:
			_release_npc(suit)
			suit.queue_free()
		var tag := _root.get_node_or_null("GilSuitTag")
		if tag != null:
			tag.queue_free()
	_hide_gil()


func _line_is_ceo(index: int) -> bool:
	match _page_next:
		"banquet":
			return index == 1 or index == 2
		"threat":
			return true
		"seltzer":
			return index >= 2
		_:
			return false


func _ceo_node() -> Node3D:
	if _root == null:
		return null
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return null
	_tag_ceo(ceo)
	return ceo


func _tag_ceo(ceo: Node3D) -> void:
	if ceo == null or ceo.has_meta("ceo_tagged") or _boss == null:
		return
	ceo.set_meta("ceo_tagged", true)
	var host := _boss.get_parent()
	var tags := host.find_child("Nametags", true, false) if host != null else null
	if tags != null and tags.has_method("add"):
		tags.call("add", ceo, "C.E.O.", "cog")


func _movie_bubble(text: String, cog: bool) -> void:
	var guide: Node = _gil if _gil != null and is_instance_valid(_gil) else null
	var speaker: Node = _ceo_node() if cog else guide
	var other: Node = guide if cog else _ceo_node()
	if other != speaker:
		_bubble(other, "", "")
	if speaker == null or text == "":
		return
	_bubble(speaker, text, "cog" if cog else "toon")
	if cog:
		ToonSpeech.cog(text)
	elif _gil != null and is_instance_valid(_gil):
		ToonSpeech.npc(_gil, text)


func _quiet_movie() -> void:
	if _gil != null and is_instance_valid(_gil):
		_bubble(_gil, "", "")
	if _root != null:
		_bubble(_root.get_node_or_null("CEO"), "", "")
	_tell("")


func _ceo_line(index: int) -> void:
	if index < 0 or index >= _pages.size() or _pages[index].is_empty():
		return
	var text := _pages[index]
	_tell(text)
	_movie_bubble(text, _line_is_ceo(index))


func _tick_intro_movie(delta: float) -> void:
	_aim_intro_movie()
	# placeToonInElevator. BigElevatorPoints[0], facing out of the car.
	if _ceo_beat < 2:
		_stand_in_elevator()
	if _ceo_beat < 1 and _act_t >= 3.0:
		_ceo_beat = 1
		_ceo_line(1)
	if _ceo_beat < 2 and _act_t >= 6.0:
		_ceo_beat = 2
		_quiet_movie()
		_puff_dust()
		_strip_at = _clock + 0.3
	if _ceo_beat < 3 and _act_t >= 9.0:
		_ceo_beat = 3
		_ceo_line(2)
	if _ceo_beat < 4 and _act_t >= 12.0:
		_ceo_beat = 4
		_gil_job = "intro_leave"
		_gil_age = 0.0
	if _gil_job == "intro_leave":
		_tick_gil_walk(delta)
	if _ceo_beat < 5 and _act_t >= 18.5:
		_ceo_beat = 5
		_quiet_movie()
		_finish_gil_walk()


func _tick_banquet_movie(delta: float) -> void:
	_aim_banquet_movie()
	if _ceo_beat < 1 and _act_t >= 3.0:
		_ceo_beat = 1
		_quiet_movie()
		_puff_dust()
		_suit_at = _clock + 0.3
	if _ceo_beat < 2 and _act_t >= 4.0:
		_ceo_beat = 2
		_place_ceo_at(20.0)
		_swing_door(90.0, 2.0)
	if _ceo_beat < 3 and _act_t >= 6.0:
		_ceo_beat = 3
		_ceo_line(1)
	if _ceo_beat < 4 and _act_t >= 9.0:
		_ceo_beat = 4
		_ceo_line(2)
	if _ceo_beat < 5 and _act_t >= 12.0:
		_ceo_beat = 5
		_swing_door(0.0, 2.0)
	if _ceo_beat < 6 and _act_t >= 14.0:
		_ceo_beat = 6
		_place_ceo_at(355.0)
		_ceo_line(3)
	if _ceo_beat < 7 and _act_t >= 17.0:
		_ceo_beat = 7
		_ceo_line(4)
	if _ceo_beat < 8 and _act_t >= 18.0:
		_ceo_beat = 8
		_swing_door(120.0, 2.0)
	if _ceo_beat < 9 and _act_t >= 20.0:
		_ceo_beat = 9
		_gil_job = "banquet_leave"
		_gil_age = 0.0
	if _gil_job == "banquet_leave":
		_tick_gil_walk(delta)
	if _ceo_beat < 10 and _act_t >= 23.5:
		_ceo_beat = 10
		_finish_gil_walk()


func _tick_threat_movie() -> void:
	_aim_threat_movie()
	if _ceo_beat < 1 and _act_t >= 3.0:
		_ceo_beat = 1
		_ceo_line(1)
	if _ceo_beat < 2 and _act_t >= 7.0:
		_ceo_beat = 2
		if not _threat_dusted:
			_threat_dusted = true
			_puff_dust()
			_strip_at = _clock + 0.3
	if _ceo_beat < 3 and _act_t >= 10.0:
		_ceo_beat = 3
		_ceo_line(3)
	if _ceo_beat < 4 and _act_t >= 13.0:
		_ceo_beat = 4
		_quiet_movie()
		_normal_eyes()
		_release_slip()
		_mode = ""
		_page_next = ""
		_release_camera()
		_clear_waiter()
		if _boss != null:
			_boss.call("finish_ceo_threat")


func _tick_seltzer_movie() -> void:
	_aim_seltzer_movie()
	if _act_t >= 11.0:
		_scale_club(lerpf(0.01, 1.0, clampf((_act_t - 11.0) / 3.0, 0.0, 1.0)))
	if _ceo_beat < 1 and _act_t >= 4.0:
		_ceo_beat = 1
		_ceo_line(1)
	if _ceo_beat < 2 and _act_t >= 8.0:
		_ceo_beat = 2
		_hide_gil()
		_banquet_door(0.0)
		_ceo_line(2)
	if _ceo_beat < 3 and _act_t >= 11.0:
		_ceo_beat = 3
		_ceo_line(3)
	if _ceo_beat < 4 and _act_t >= 14.0:
		_ceo_beat = 4
		_release_camera()
		_hide_gil()
		_scale_club(1.0)
		_page_next = ""
		_mode = "seltzer"
		_golf = false
		_station = ""
		_play_music_file("res://assets/cog_hq/audio/BossBot_CEO_v2.ogg", "ceo2")
		_quiet_movie()
		_tell(_KEYS.words("Walk into a table or a golf ball to use it. Turn left and right to aim. Hold Ctrl, then let go to fire. E steps off. Snacks ride the belts."))


func _aim_intro_movie() -> void:
	var elev := Vector3(0.0, -100.544, 7.18258)
	var close := Vector3(0.0, -80.544, 5.18258)
	if _act_t < 3.0:
		var along := clampf(_act_t / 3.0, 0.0, 1.0)
		_aim_movie(elev.lerp(close, along), 0.0, lerpf(0.0, 5.0, along))
	elif _act_t < 6.0:
		_aim_movie(close, 0.0, 5.0)
	elif _act_t < 9.0:
		_aim_movie(Vector3(0.0, -69.0, 4.0), 180.0, 0.0)
	elif _act_t < 10.0:
		_aim_movie(close, 0.0, 5.0)
	elif _act_t < 12.0:
		var swing := clampf((_act_t - 10.0) / 2.0, 0.0, 1.0)
		_aim_movie(close, lerpf(0.0, -15.0, swing), 5.0)
	else:
		_aim_movie(close, -15.0, 5.0)


func _aim_banquet_movie() -> void:
	var gil_cam := Vector3(0.0, -42.0, 6.0)
	var boss_cam := Vector3(0.0, -20.0, 18.0)
	var side_cam := Vector3(5.0, -45.0, 12.0)
	if _act_t < 4.0:
		_aim_movie(gil_cam, 0.0, 0.0)
	elif _act_t < 6.0:
		var open := clampf((_act_t - 4.0) / 2.0, 0.0, 1.0)
		_aim_movie(gil_cam.lerp(boss_cam, open), 0.0, 0.0)
	elif _act_t < 12.0:
		_aim_movie(boss_cam, 0.0, 0.0)
	elif _act_t < 14.0:
		var aside := clampf((_act_t - 12.0) / 2.0, 0.0, 1.0)
		_aim_movie(boss_cam.lerp(side_cam, aside), lerpf(0.0, 10.0, aside), lerpf(0.0, -8.0, aside))
	else:
		_aim_movie(side_cam, 10.0, -8.0)


func _aim_threat_movie() -> void:
	if _act_t >= 6.0 and _act_t < 10.0:
		_aim_toon_front()
		return
	_aim_movie(Vector3(0.0, _ceo_panda_y() - 45.0, 5.0), 0.0, 14.0)


func _aim_seltzer_movie() -> void:
	if _act_t < 8.0:
		# Camera sits on the toon the way the suit shot used suit height / 2.
		var height := 3.0
		if _gil != null and is_instance_valid(_gil) and _gil.has_method("clamped_height"):
			height = maxf(float(_gil.call("clamped_height")), 3.0)
		_aim_movie(Vector3(0.0, 8.0, 3.0 + height * 0.5), -180.0, 0.0)
		return
	_aim_movie(Vector3(0.0, _ceo_panda_y() - 45.0, 5.0), 0.0, 14.0)


func _aim_walk_in(body: CharacterBody3D) -> void:
	var actor := _toon_actor(body)
	var height := 3.0
	if actor != null and actor.has_method("clamped_height"):
		height = maxf(float(actor.call("clamped_height")), 3.0)
	var forward := Vector3(0.0, 0.0, -1.0)
	if actor != null:
		forward = actor.global_transform.basis.y
		forward.y = 0.0
		if forward.length_squared() > 0.01:
			forward = forward.normalized()
		else:
			forward = Vector3(0.0, 0.0, -1.0)
	var from := body.global_position - forward * (9.0 * height * 0.333333) + Vector3.UP * height
	_aim_world(from, body.global_position + forward * 1.5 + Vector3.UP * height)


func _begin_slip() -> void:
	var actor := _toon_actor()
	var length := 1.2
	if actor != null:
		var span := actor.action_length("slip-backward")
		if span > 0.05:
			length = span
	_slip_span = length
	_slip_left = length
	_slip_hold = true


func _release_slip() -> void:
	if not _slip_hold:
		_slip_left = 0.0
		return
	_slip_hold = false
	_slip_left = 0.0
	var actor := _toon_actor()
	if actor != null:
		actor.release_pose()


func _sad_eyes() -> void:
	var actor := _toon_actor()
	if actor != null:
		actor.set_expression("sad")
	_eyes_back = _clock + 0.7


func _normal_eyes() -> void:
	if _eyes_back < 0.0:
		return
	_eyes_back = -1.0
	var actor := _toon_actor()
	if actor != null:
		actor.set_expression("normal")


func _fight_ids() -> Array[int]:
	return _TRIPS.boss_peers()


func _tick_walk_in(delta: float) -> void:
	var body := _body()
	if body == null or _root == null:
		_finish_walk_in()
		return
	_aim_walk_in(body)
	if not _walk_ready:
		_walk_from = _root.to_local(body.global_position)
		_walk_floor = body.global_position.y
		_walk_ready = true
	_gil_age += delta
	var ids := _fight_ids()
	var slot := ids.find(ToonNet.peer_id())
	if slot < 0:
		slot = 0
	var span := float(maxi(ids.size() - 1, 0)) + 7.0
	if _gil_age >= span:
		_finish_walk_in()
		return
	var age := _gil_age - float(slot)
	if age < 0.0:
		return
	var mid := Vector3(0.0, 0.0, 0.0)
	# The original stops at 25. The camera needs room between the toon and the door.
	var dest := Vector3(-14.0 + float(slot) * 4.0, 38.0, 0.0)
	var panda := dest
	var face := dest
	var moving := true
	if age < 3.0:
		panda = _walk_from.lerp(mid, clampf(age / 3.0, 0.0, 1.0))
		face = mid
	elif age < 6.0:
		panda = mid.lerp(dest, clampf((age - 3.0) / 3.0, 0.0, 1.0))
		face = dest
	elif age < 7.0:
		moving = false
	else:
		moving = false
	var world := _root.to_global(Vector3(panda.x, panda.y, 0.0))
	world.y = _walk_floor
	body.velocity = Vector3.ZERO
	body.global_position = world
	var host := _boss.get_parent() if _boss != null else null
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("aim_fishing"):
		if moving:
			var look := _root.to_global(Vector3(face.x, face.y, 0.0))
			var flat := look - body.global_position
			flat.y = 0.0
			if flat.length_squared() > 0.0001:
				toon.call("aim_fishing", rad_to_deg(atan2(-flat.x, -flat.z)))
		else:
			toon.call("aim_fishing", 0.0)
	var actor := _toon_actor(body)
	if actor != null:
		actor.set_locomotion(4.8 if moving else 0.0, false, false, delta)


func _tick_gil_walk(delta: float) -> void:
	if _gil == null or not is_instance_valid(_gil):
		_finish_gil_walk()
		return
	_gil_age += delta
	_gil.visible = true
	if _gil_job == "intro_leave":
		var turn := clampf(_gil_age / 1.0, 0.0, 1.0)
		_gil.basis = _panda_hpr(lerpf(180.0, 270.0, turn), 0.0, 0.0)
		if _gil_age >= 3.5:
			_gil.position = Vector3(40.0, -64.0, 0.0)
			_gil.set_locomotion(0.0, false, false, delta)
		elif _gil_age > 1.0:
			var walk := clampf((_gil_age - 1.0) / 2.5, 0.0, 1.0)
			_gil.position = Vector3(lerpf(0.0, 40.0, walk), -64.0, 0.0)
			_gil.play_walk(delta)
		return
	var turn_out := clampf(_gil_age / 1.0, 0.0, 1.0)
	_gil.basis = _panda_hpr(lerpf(180.0, 90.0, turn_out), 0.0, 0.0)
	if _gil_age >= 3.5:
		_gil.position = Vector3(-40.0, -20.0, 0.0)
		_gil.set_locomotion(0.0, false, false, delta)
	elif _gil_age > 1.0:
		var walk_out := clampf((_gil_age - 1.0) / 2.5, 0.0, 1.0)
		_gil.position = Vector3(lerpf(0.0, -40.0, walk_out), -20.0, 0.0)
		_gil.play_walk(delta)


func _finish_gil_walk() -> void:
	var job := _gil_job
	_gil_job = ""
	_hide_gil()
	if job == "intro_leave":
		_mode = ""
		_release_slip()
		_release_camera()
		if _boss != null:
			_boss.call("finish_ceo_intro")
		return
	if job != "banquet_leave":
		return
	_gil_job = "walk_in"
	_gil_age = 0.0
	_walk_ready = false
	_release_camera()
	_lock_toon()
	return


func _finish_walk_in() -> void:
	_gil_job = ""
	# The walk's own camera stayed on for the whole banquet without this.
	_release_camera()
	_banquet_door(0.0)
	var body := _body()
	var actor := _toon_actor(body) if body != null else null
	if actor != null:
		actor.set_locomotion(0.0, false, false, 0.0)
	_free_toon()
	_mode = "banquet"
	_carry = false
	if _suit_at >= 0.0:
		_wear_waiter()
		_suit_at = -1.0
	play_music("ceo")
	_bubble(_gil, "", "")
	_tell("Walk into a can on the conveyor. Serve it to a hungry cog. Three plates in a row make it explode.")


func _face_ceo(target: Vector3, span: float) -> void:
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	var flat := ceo.to_local(target)
	if Vector2(flat.x, flat.y).length() < 0.2:
		return
	_face_return = -1.0
	_face_from = _face_now
	_face_to = rad_to_deg(atan2(-flat.x, flat.y))
	_face_age = 0.0
	_face_span = maxf(span, 0.05)


func _arm_face_return(delay: float) -> void:
	_face_return = _clock + delay


func _tick_face(delta: float) -> void:
	if _spin_span > 0.0:
		_tick_spin(delta)
		return
	if _face_span <= 0.0:
		if _face_return >= 0.0 and _clock >= _face_return and _fore_phase == 0:
			_face_from = _face_now
			_face_to = 0.0
			_face_age = 0.0
			_face_span = 0.2
			_face_return = -1.0
		else:
			return
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	_face_age += delta
	var along := clampf(_face_age / _face_span, 0.0, 1.0)
	_face_now = rad_to_deg(lerp_angle(deg_to_rad(_face_from), deg_to_rad(_face_to), along))
	_apply_heading()
	if along >= 1.0:
		_face_span = 0.0


func _tick_spin(delta: float) -> void:
	_spin_age += delta
	var along := clampf(_spin_age / maxf(_spin_span, 0.05), 0.0, 1.0)
	_face_now = _spin_from + _spin_add * along
	_apply_heading()
	if along >= 1.0:
		_spin_span = 0.0


func _ceo_torso(ceo: Node3D) -> Node3D:
	var torso := ceo.find_child("bossbotBoss-torso-zero.egg", true, false) as Node3D
	if torso != null:
		return torso
	return ceo.find_child("bossCog-torso", true, false) as Node3D


func _apply_heading() -> void:
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	# BossCog attaches the torso to joint_pelvis and turns that part. The treads stay.
	var torso := _ceo_torso(ceo)
	var part: Node3D = ceo
	if torso != null:
		part = torso
	if not part.has_meta("rest_basis"):
		part.set_meta("rest_basis", part.basis)
	var rest := part.get_meta("rest_basis") as Basis
	part.basis = Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(_face_now)) * rest


func _spin_ceo(extra: float, span: float) -> void:
	_spin_from = _face_now
	_spin_add = extra
	_spin_age = 0.0
	_spin_span = maxf(span, 0.05)
	_face_span = 0.0


func _tint_club() -> void:
	if not _over_one or _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	# colorScaleInterval(0.1, green or red) then colorScaleInterval(0.3, white), looped.
	var cycle := fposmod(_clock, 0.4)
	var hot := Color(1.0, 0.0, 0.0, 1.0) if _over_two else Color(0.0, 1.0, 0.0, 1.0)
	var tint := Color.WHITE
	if cycle < 0.1:
		tint = Color.WHITE.lerp(hot, cycle / 0.1)
	else:
		tint = hot.lerp(Color.WHITE, (cycle - 0.1) / 0.3)
	for part_name in ["golfclub", "club_handle", "club_head"]:
		var part := ceo.find_child(part_name, true, false)
		if part != null:
			_tint_meshes(part, tint)


func _tint_meshes(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var mat := mesh.get_surface_override_material(0) as StandardMaterial3D
		if mat == null:
			var active := mesh.get_active_material(0)
			if active is StandardMaterial3D:
				mat = (active as StandardMaterial3D).duplicate()
			else:
				mat = StandardMaterial3D.new()
			mesh.set_surface_override_material(0, mat)
		mat.albedo_color = color
	for child in node.get_children():
		_tint_meshes(child, color)


func holds_camera() -> bool:
	# Introduction movies aim their own camera. The orbit would cover them.
	if _mode == "cfo_intro" or _mode == "cj_intro" or _mode == "ceo_talk":
		return true
	return _epilogue_on or (_golf and _mode == "seltzer")


func aim(camera: Camera3D) -> void:
	if _epilogue_on and _gil != null and is_instance_valid(_gil) and _gil.get_parent() != null:
		var the_want := _gil.to_global(Vector3(-9.0, 12.0, 6.0))
		camera.global_position = camera.global_position.lerp(the_want, 0.12)
		var face := _gil.to_global(Vector3(0.0, 0.0, 3.0))
		if camera.global_position.distance_squared_to(face) > 0.04:
			camera.look_at(face, Vector3.UP)
		return
	var node := _station_node()
	if node == null or _root == null or camera == null:
		return
	var back := Vector3(0.0, -50.0, 40.0)
	if _station == "tee":
		back = Vector3(0.0, -10.0, 3.0)
	var want := _root.to_global(node.position + back)
	camera.global_position = camera.global_position.lerp(want, 0.12)
	var look := node.global_position + Vector3.UP * 2.0
	if camera.global_position.distance_squared_to(look) > 0.04:
		camera.look_at(look, Vector3.UP)


func _tick_board(delta: float, body: CharacterBody3D) -> void:
	var node := _station_node()
	if node == null:
		return
	var ahead := _aim_vector(_tee_h)
	var side := Vector3(ahead.y, -ahead.x, 0.0)
	var stand := node.position - ahead * _BOTTLE_BACK - side * _BOTTLE_SIDE
	if _station == "tee":
		# toonGolfOffsetPos is 2 to the left of the ball, side on to it.
		stand = Vector3(node.position.x, node.position.y, 0.0) - side * 2.0
	var spot := _root.to_global(stand)
	var facing := (_root.to_global(side if _station == "tee" else ahead) - _root.to_global(Vector3.ZERO)).normalized()
	var toon := _playground_toon()
	if toon != null and toon.has_method("visit_friend"):
		toon.call("visit_friend", body.global_position, rad_to_deg(atan2(-facing.x, -facing.z)))
	var actor := _toon_actor(body)
	body.velocity = Vector3.ZERO
	if _board_age < _board_span:
		_board_age += delta
		var along := clampf(_board_age / _board_span, 0.0, 1.0)
		var hop := 0.0
		if _station == "bottle":
			along = clampf((_board_age - 0.43) / 0.9, 0.0, 1.0)
			hop = sin(along * PI) * 3.0
			if actor != null:
				actor.pose_action("jump", _board_age)
		elif actor != null:
			actor.play_walk(delta)
		body.global_position = _board_from.lerp(spot, along) + Vector3.UP * hop
		return
	body.global_position = spot
	if _station == "tee":
		_show_putter(body)
		if _swing_age >= 0.0:
			_tick_swing(delta, node, actor)
		else:
			_aim_putter(node)
			if actor != null:
				actor.pose_synced_loop("loop-putt")
				if actor.action_length("loop-putt") <= 0.0:
					actor.set_locomotion(0.0, false, false, delta)
	else:
		_hide_putter()
		if actor != null:
			actor.pose_action("leverNeutral", 0.0)


func _release_board(body: Node) -> void:
	_board_span = 0.0
	_board_age = 0.0
	if body == null:
		return
	var actor := _toon_actor(body)
	if actor != null:
		actor.release_pose()


func _toon_actor(body: Node = null) -> ToonActor:
	if body == null:
		body = _body()
	if body == null:
		return null
	for child in body.get_children():
		if child is ToonActor:
			return child
	return null


func _show_putter(body: Node3D) -> void:
	if _putter != null and is_instance_valid(_putter):
		return
	var packed := load("res://assets/minigolf/putter.glb") as PackedScene
	if packed == null:
		return
	_putter = packed.instantiate() as Node3D
	if _putter == null:
		return
	var actor := _toon_actor(body)
	var hand: Node3D = null
	if actor != null:
		hand = actor.find_child("def_joint_left_hold", true, false) as Node3D
	var host: Node3D = body
	if hand != null:
		host = hand
	host.add_child(_putter)
	if hand != null:
		# attachClub sets the putter on the left hand, offset -0.25 on the hand's X.
		_putter.position = Vector3(-0.25, 0.0, 0.0)
	else:
		_putter.position = Vector3(0.35, 1.05, 0.2)
		_putter.rotation_degrees = Vector3(70.0, 0.0, 90.0)


func _aim_putter(tee: Node3D) -> void:
	if _putter == null or not is_instance_valid(_putter) or tee == null:
		return
	var spot := tee.global_position
	if _putter.global_position.distance_squared_to(spot) > 0.04:
		_putter.look_at(spot, Vector3.UP)
	# adjustClub stretches the shaft so the head reaches the ball. 2.058 is the putter length.
	var reach := _putter.global_position.distance_to(spot)
	_putter.scale = Vector3(1.0, 1.0, maxf(reach, 0.2) / 2.058)


func _begin_swing(power: float) -> void:
	var actor := _toon_actor()
	if actor == null or actor.action_length("swing-putt") <= 0.0:
		_fire_ball(power)
		return
	_swing_age = 0.0
	_swing_power = power
	_swing_sent = false
	_tee_grow = -1.0
	if _putter != null and is_instance_valid(_putter):
		_putter.scale = Vector3.ONE


func _tick_swing(delta: float, tee: Node3D, actor: ToonActor) -> void:
	_swing_age += delta
	if actor != null:
		actor.pose_action("swing-putt", _swing_age)
	# BALL_CONTACT_FRAME is 9. The resting ball hides when the club meets it.
	if not _swing_sent and _swing_age >= 9.0 / 24.0:
		_swing_sent = true
		_fire_ball(_swing_power)
		if tee != null:
			tee.visible = false
	if _swing_age < 1.0:
		return
	if _tee_grow < 0.0:
		_tee_grow = 0.0
		if tee != null:
			tee.visible = true
			tee.scale = Vector3.ONE * 0.1
	_tee_grow += delta
	if tee != null:
		tee.scale = Vector3.ONE * lerpf(0.1, 1.0, clampf(_tee_grow, 0.0, 1.0))
	if _tee_grow < 1.0:
		return
	if tee != null:
		tee.scale = Vector3.ONE
		tee.visible = true
	_swing_age = -1.0
	_tee_grow = -1.0


func _hide_putter() -> void:
	if _swing_age >= 0.0 or _tee_grow >= 0.0:
		var tee := _station_node()
		if tee != null:
			tee.visible = true
			tee.scale = Vector3.ONE
	_swing_age = -1.0
	_tee_grow = -1.0
	_swing_sent = false
	if _putter != null and is_instance_valid(_putter):
		_putter.queue_free()
	_putter = null


func _show_spray(origin: Vector3, target: Vector3) -> void:
	if _root == null:
		return
	var packed := load("res://assets/battle/props/spray.glb") as PackedScene
	if packed == null:
		return
	var mesh := packed.instantiate() as Node3D
	if mesh == null:
		return
	_root.add_child(mesh)
	var length := maxf(origin.distance_to(target), 1.0)
	mesh.global_position = origin
	if origin.distance_squared_to(target) > 0.04:
		mesh.look_at(target, Vector3.UP)
		# The squirt model runs along +Y.
		mesh.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	mesh.scale = Vector3(0.05, 0.05, 0.05)
	_tint_meshes(mesh, Color(0.75, 0.75, 1.0, 0.8))
	for part in mesh.find_children("*", "MeshInstance3D", true, false):
		var mat := (part as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
		if mat != null:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water.append({"mesh": mesh, "age": 0.0, "length": length / 1.5, "from": origin, "to": target})


func _tick_water(delta: float) -> void:
	# getSprayTrack. Out in a tenth, held for three, then it draws in toward him.
	var kept: Array[Dictionary] = []
	for spray in _water:
		var age := float(spray.get("age", 0.0)) + delta
		spray["age"] = age
		var mesh := spray.get("mesh") as Node3D
		if mesh == null:
			continue
		if age >= 0.5:
			mesh.queue_free()
			continue
		var grow := clampf(age / 0.1, 0.01, 1.0)
		if age > 0.4:
			grow = clampf(1.0 - (age - 0.4) / 0.1, 0.01, 1.0)
			mesh.global_position = (spray["to"] as Vector3).lerp(spray["from"] as Vector3, grow)
		var length := float(spray.get("length", 1.0)) * grow
		mesh.scale = Vector3(length * 0.1, length, length * 0.1)
		kept.append(spray)
	_water = kept


func _stand_in_elevator() -> void:
	var body := _body()
	var elev := _find("elevator_origin")
	if body == null or elev == null:
		return
	var spot := elev.to_global(Vector3(-2.5, 9.0, 0.1))
	body.velocity = Vector3.ZERO
	body.global_position = spot
	var ahead := elev.to_global(Vector3(-2.5, 8.0, 0.1))
	var flat := ahead - spot
	flat.y = 0.0
	var host := _boss.get_parent() if _boss != null else null
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if flat.length_squared() > 0.01 and toon != null and toon.has_method("aim_fishing"):
		toon.call("aim_fishing", rad_to_deg(atan2(-flat.x, -flat.z)))
	var actor := _toon_actor(body)
	if actor != null:
		if actor.get_parent() != body:
			actor.reparent(body)
			actor.position = Vector3.ZERO
		actor.visible = true
	_lock_toon()
	if toon != null and toon.has_method("wear_bossbot_suit"):
		toon.call("wear_bossbot_suit")


func _place_gil(at: Vector3) -> void:
	var parent: Node3D = _root if _root != null else _geometry()
	if parent == null:
		return
	if _gil == null or not is_instance_valid(_gil):
		_gil = ToonActor.new()
		_gil.name = "Gil"
		parent.add_child(_gil)
		var style := ToonStyle.new()
		style.first_name = "Good ol' Gil"
		style.last_name = "Giggles"
		style.gender = "m"
		style.head = "sls"
		style.torso = "ms"
		style.legs = "l"
		style.top_tex = 0
		style.top_color = 3
		style.bot_tex = 1
		style.bot_color = 11
		style.arm_color = 15
		style.glove_color = 0
		style.leg_color = 15
		style.head_color = 15
		_dress_npc(_gil, style, "story.gil")
	_gil.visible = true
	_gil.position = at
	_gil.basis = _panda_hpr(180.0, 0.0, 0.0)
	_tag_gil()


func _tag_gil() -> void:
	if _gil == null or not is_instance_valid(_gil) or _gil.has_meta("named"):
		return
	_gil.force_update_transform()
	if _tag_npc(_gil, "Good ol' Gil Giggles"):
		_gil.set_meta("named", true)


func _tag_npc(actor: Node3D, text: String) -> bool:
	if actor == null or _boss == null:
		return false
	var host := _boss.get_parent()
	var tags := host.find_child("Nametags", true, false) if host != null else null
	if tags == null or not tags.has_method("add"):
		return false
	tags.call("add", actor, text, "npc")
	return true


func _release_npc(actor: Node3D) -> void:
	if actor == null or _boss == null:
		return
	var host := _boss.get_parent()
	var tags := host.find_child("Nametags", true, false) if host != null else null
	if tags != null and tags.has_method("release"):
		tags.call("release", actor)


func _hide_gil() -> void:
	if _gil != null and is_instance_valid(_gil):
		_gil.visible = false


func _banquet_door(heading: float) -> void:
	var door := _find("door3")
	if door == null:
		return
	if not door.has_meta("closed_basis"):
		door.set_meta("closed_basis", door.basis)
	var closed := door.get_meta("closed_basis") as Basis
	door.basis = Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(heading)) * closed
	door.set_meta("heading", heading)


func _belt_point(index: int) -> Vector3:
	var finish := _find("conveyer_belt_end_%d" % (index + 1))
	if finish != null:
		return finish.global_position
	if index < _belts.size():
		return _belts[index]
	return _boss_pos


func _begin_fore_show() -> void:
	_tell("Fore!")
	_sfx("res://assets/audio/sfx/Skel_COG_VO_grunt.ogg")
	_face_return = -1.0
	_face_span = 0.0
	_fore_heading = _face_now
	_fore_phase = 1
	_fore_left = 2.0
	_spin_ceo(360.0, 2.0)
	if _ceo_raised:
		_ceo_clip = ""
		_play_ceo("Ff_neutral", true)
	else:
		_ceo_raised = true
		_play_ceo("Fb_down2Up", false, "Ff_neutral")


func _tick_fore(delta: float) -> void:
	if _fore_phase == 0:
		return
	_fore_left -= delta
	if _fore_left > 0.0:
		return
	if _fore_phase == 1:
		_fore_phase = 2
		_fore_left = 2.0
		_spin_ceo(1440.0, 2.0)
		_play_ceo("golf_swing", false, "Ff_neutral")
		return
	_fore_phase = 0
	_spin_span = 0.0
	_face_now = 0.0
	_apply_heading()


func _fore_targets(body: CharacterBody3D) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	if body != null:
		spots.append(body.global_position + Vector3.UP)
	var host: Node = _boss.get_parent() if _boss != null else null
	if host != null:
		for node in _TRIPS.others(host):
			if int(node.get_meta("peer", 0)) <= 0:
				continue
			var actor := node as Node3D
			if actor != null and actor.visible:
				spots.append(actor.global_position + Vector3.UP)
	if spots.is_empty():
		spots.append(_boss_pos + Vector3.UP)
	return spots


## gearRoot. Ten up on him, turned and tipped until it points at the toon.
func _shot_axes(target: Vector3) -> Dictionary:
	var origin := _boss_pos + Vector3.UP * 10.0
	var forward := target - origin
	if Vector2(forward.x, forward.z).length() < 0.1:
		forward = Vector3(0.0, -1.0, 1.0)
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	return {"origin": origin, "forward": forward, "right": right, "up": right.cross(forward)}


func _queue_fore_balls(target: Vector3) -> void:
	var axes := _shot_axes(target)
	var origin: Vector3 = axes["origin"]
	var forward: Vector3 = axes["forward"]
	var right: Vector3 = axes["right"]
	var up: Vector3 = axes["up"]
	var launch := origin + right * 10.5 + forward * 8.5 - up * 5.0
	var distance := launch.distance_to(target)
	for index in 5:
		var lateral := _gear_rng.randf_range(-5.0, 5.0)
		var lift := _gear_rng.randf_range(-3.0, 3.0)
		var extra := _gear_rng.randf_range(5.0, 15.0)
		if index == 2:
			lateral = 0.0
			lift = 0.0
			extra = 10.0
		var dest := origin + right * lateral + forward * (distance + extra) + up * lift
		var mesh := _ceo_ball()
		mesh.visible = false
		_ceo_shots.append({
			"from": launch,
			"to": dest,
			"age": 0.0,
			"wait": 2.0 + 26.0 / 24.0 + float(index) * 0.15,
			"mesh": mesh,
			"kind": "fore",
			"hurt": false,
			"spin": _gear_rng.randf_range(-720.0, -90.0),
			"pitch": true,
		})


func _swing_club(target: Vector3) -> void:
	_wind_up("golf_swing", target)


func _wind_up(attack: String, target: Vector3) -> float:
	_face_ceo(target, 1.0)
	if _ceo_raised:
		_play_ceo(attack, false, "Ff_neutral")
		return 0.0
	_ceo_raised = true
	_play_ceo("Fb_down2Up", false, attack)
	return _ceo_span("Fb_down2Up")


func _play_ceo(clip: String, looping: bool, then_clip: String = "") -> void:
	if clip == _ceo_clip and looping == _ceo_loop and then_clip == _ceo_next:
		return
	_ceo_clip = clip
	_ceo_time = 0.0
	_ceo_loop = looping
	_ceo_next = then_clip if not looping else ""
	if clip == "golf_swing":
		_hardball_left = 0.85


func _ceo_span(clip: String) -> float:
	_load_ceo_rates()
	var frames := float(_ceo_frames.get(clip, 24))
	var rate := float(_ceo_rates.get(clip, 24.0))
	var bank: Dictionary = _ceo_banks.get(clip, {})
	if int(bank.get("frames", 0)) > 1:
		frames = float(bank["frames"])
	if rate <= 0.0:
		rate = 24.0
	return frames / rate


func _load_ceo_rates() -> void:
	if not _ceo_rates.is_empty():
		return
	var path := "res://assets/cogs/bosses/ceo_anims/clips.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for key in parsed:
			var row: Dictionary = parsed[key]
			_ceo_rates[String(key)] = float(row.get("fps", 24.0))
			_ceo_frames[String(key)] = int(row.get("frames", 24))


func _advance_ceo_pose(delta: float) -> void:
	if _hardball_left >= 0.0:
		_hardball_left -= delta
		if _hardball_left <= 0.0:
			_hardball_left = -1.0
			_play_hardball()
	if _hardball_play >= 0.0:
		_hardball_play -= delta
		if _hardball_play <= 0.0:
			_hardball_play = -1.0
			if _hardball != null and is_instance_valid(_hardball):
				_hardball.stop()
				_hardball.queue_free()
				_hardball = null
	if _root == null or _ceo_clip == "":
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	var path := "res://assets/cogs/bosses/ceo_anims/%s.walk" % _ceo_clip
	if not FileAccess.file_exists(path):
		return
	if not _ceo_banks.has(_ceo_clip):
		if _poser == null:
			_poser = StreetCog.new()
		_load_ceo_rates()
		var loaded: Variant = _poser.call("_read_bank", path, ceo)
		if loaded is Dictionary:
			_ceo_banks[_ceo_clip] = loaded
	var bank: Dictionary = _ceo_banks.get(_ceo_clip, {})
	var frames := int(bank.get("frames", 0))
	if frames <= 1 or _poser == null:
		return
	var fps := float(_ceo_rates.get(_ceo_clip, 24.0))
	_ceo_time += delta
	_poser.call("_pose_elapsed", bank, _ceo_time, fps, _ceo_loop)
	if _ceo_loop:
		return
	if _ceo_time < float(frames) / fps:
		return
	var follow := _ceo_next
	_ceo_next = ""
	if follow == "":
		_play_ceo("Ff_neutral", true)
	elif follow == "Ff_neutral":
		_play_ceo("Ff_neutral", true)
	else:
		_play_ceo(follow, false, "Ff_neutral")


func _throw_gears(target: Vector3, kind: String) -> void:
	var axes := _shot_axes(target)
	var origin: Vector3 = axes["origin"]
	var forward: Vector3 = axes["forward"]
	var right: Vector3 = axes["right"]
	var up: Vector3 = axes["up"]
	var distance := origin.distance_to(target)
	var windup := _wind_up("Fb_UpThrow", target)
	_sfx("res://assets/cogs/bosses/audio/CHQ_VP_frisbee_gears.ogg")
	for index in 4:
		var lateral := _gear_rng.randf_range(-5.0, 5.0)
		var lift := _gear_rng.randf_range(-3.0, 3.0)
		if index == 2:
			lateral = 0.0
			lift = 0.0
		var mesh := _gear(0.2)
		mesh.visible = false
		_ceo_shots.append({
			"from": origin + forward * 5.85 + up * 4.0,
			"to": origin + right * lateral + forward * distance + up * lift,
			"age": 0.0,
			"wait": windup + 0.19 + float(index) * 0.15,
			"mesh": mesh,
			"kind": kind,
			"hurt": false,
			"spin": _gear_rng.randf_range(-720.0, 720.0),
			"pitch": false,
		})
	_arm_face_return(windup + 0.19 + 0.45 + 1.0)


func _throw_balls(target: Vector3) -> void:
	var axes := _shot_axes(target)
	var origin: Vector3 = axes["origin"]
	var forward: Vector3 = axes["forward"]
	var right: Vector3 = axes["right"]
	var up: Vector3 = axes["up"]
	var launch := origin + right * 10.5 + forward * 8.5 - up * 5.0
	var distance := launch.distance_to(target)
	var windup := _wind_up("golf_swing", target)
	for index in 5:
		var lateral := _gear_rng.randf_range(-5.0, 5.0)
		var lift := _gear_rng.randf_range(-3.0, 3.0)
		var extra := _gear_rng.randf_range(5.0, 15.0)
		if index == 2:
			lateral = 0.0
			lift = 0.0
			extra = 10.0
		var mesh := _ceo_ball()
		mesh.visible = false
		_ceo_shots.append({
			"from": launch,
			"to": origin + right * lateral + forward * (distance + extra) + up * lift,
			"age": 0.0,
			"wait": windup + 1.08 + float(index) * 0.15,
			"mesh": mesh,
			"kind": "ball",
			"hurt": false,
			"spin": _gear_rng.randf_range(-720.0, -90.0),
			"pitch": true,
		})
	_arm_face_return(windup + 1.08 + 0.60 + 1.0)


func _tick_ceo_shots(delta: float, body: CharacterBody3D) -> void:
	var kept: Array[Dictionary] = []
	for shot in _ceo_shots:
		var before := float(shot.get("age", 0.0))
		var age := before + delta
		shot["age"] = age
		var wait := float(shot.get("wait", 0.0))
		var mesh := shot.get("mesh") as Node3D
		if age < wait:
			kept.append(shot)
			continue
		var along := clampf(age - wait, 0.0, 1.0)
		var from: Vector3 = shot["from"]
		var to: Vector3 = shot["to"]
		var at := from.lerp(to, along)
		var last := from.lerp(to, clampf(before - wait, 0.0, 1.0))
		if mesh != null:
			mesh.visible = true
			mesh.global_position = at
			_spin_shot(shot, mesh, along)
		var kind := String(shot.get("kind", ""))
		# golfBall is a 1.25 sphere at its flying size, the gears about the same.
		if not bool(shot.get("hurt", false)) and not _toon_down() and _shot_meets(body, last, at, 1.25):
			shot["hurt"] = true
			_ceo_zap(kind)
		if along < 1.0:
			kept.append(shot)
		else:
			if kind == "overtime":
				_break_belts()
			if mesh != null:
				mesh.queue_free()
	_ceo_shots = kept


## The toon is a post 1 across and 4 tall. Fast shots are checked along their path.
func _shot_meets(body: CharacterBody3D, from: Vector3, to: Vector3, radius: float) -> bool:
	var low := body.global_position + Vector3.UP * 1.0
	var high := body.global_position + Vector3.UP * 3.2
	var pair := Geometry3D.get_closest_points_between_segments(from, to, low, high)
	return pair[0].distance_to(pair[1]) <= radius + 1.0


## Overtime takes the snack belts away, one and then the other.
func _break_belts() -> void:
	for item in _food:
		var belt := int(item.get("belt", 0))
		if belt == 0 and _over_one or belt == 1 and _over_two:
			item["broken"] = true
			var mesh := item.get("mesh") as Node3D
			if mesh != null:
				mesh.visible = false


func _wear_waiter() -> void:
	var toon := _playground_toon()
	if toon != null and toon.has_method("wear_waiter"):
		toon.call("wear_waiter")


func _clear_waiter() -> void:
	var toon := _playground_toon()
	if toon != null and toon.has_method("clear_disguise"):
		toon.call("clear_disguise")


func _playground_toon() -> Node:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


func _mounted_table() -> int:
	if not _golf or _station != "bottle":
		return -1
	return _station_table


func _table_is_flat(index: int) -> bool:
	return _ceo_flats.has(index)


## Puts him, his treads and the tables where the district says they are.
func _follow_ceo_state(delta: float) -> void:
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	var state: Dictionary = _boss.call("ceo_state")
	if ceo == null or state.is_empty():
		return
	var goal := Vector3(float(state.get("x", 0.0)), float(state.get("y", 355.0)), ceo.position.z)
	var heading := float(state.get("h", 0.0))
	var speed := float(state.get("speed", 0.0))
	_ceo_moving = int(state.get("move", -1)) >= 0
	var gap := ceo.position.distance_to(goal)
	var turn := wrapf(heading - _ceo_heading, -180.0, 180.0)
	if ToonNet.networked() and gap < 25.0:
		# The district reports ten times a second.
		var blend := clampf(delta * 10.0, 0.0, 1.0)
		ceo.position = ceo.position.lerp(goal, blend)
		_ceo_heading = wrapf(_ceo_heading + turn * blend, -180.0, 180.0)
	else:
		ceo.position = goal
		_ceo_heading = heading
	if not ceo.has_meta("rest_turn"):
		ceo.set_meta("rest_turn", ceo.basis)
	var rest := ceo.get_meta("rest_turn") as Basis
	ceo.basis = Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(_ceo_heading)) * rest
	_boss_pos = ceo.global_position
	if _ceo_moving:
		if bool(state.get("turning", false)):
			_scroll_turn_treads(delta, turn)
		else:
			_scroll_roll_treads(delta, speed)
	_tint_ceo_treads(speed)
	var flats: Dictionary = state.get("flats", {})
	_ceo_flats.clear()
	for key in flats.keys():
		_ceo_flats[int(key)] = true
	for table in _find_all("BanquetTable"):
		if not table.has_meta("table_index"):
			continue
		var index := int(table.get_meta("table_index"))
		var down := _ceo_flats.has(index)
		if down == bool(table.get_meta("flat", false)):
			continue
		table.set_meta("flat", down)
		if not table.has_meta("saved_scale"):
			table.set_meta("saved_scale", table.scale)
		var saved := table.get_meta("saved_scale") as Vector3
		table.scale = Vector3(saved.x, saved.y, saved.z * 0.01) if down else saved
		var bottle := _bottle_on(index)
		if bottle != null:
			# The bottle goes down with the table and comes back with it.
			if not bottle.has_meta("up_at"):
				bottle.set_meta("up_at", bottle.position.z)
				bottle.set_meta("up_scale", bottle.scale)
			var full := bottle.get_meta("up_scale") as Vector3
			bottle.position.z = 0.1 if down else float(bottle.get_meta("up_at"))
			bottle.scale = Vector3(full.x, full.y, full.z * 0.02) if down else full
		if down:
			_sfx("res://assets/cogs/bosses/audio/CHQ_VP_swipe.ogg")
		if _mounted_table() == index:
			_squash_toon(down)


func _bottle_on(table_index: int) -> Node3D:
	for slot in _bottle_count():
		var bottle := _root.get_node_or_null("Bottle%d" % slot) as Node3D
		if bottle != null and int(bottle.get_meta("table", -1)) == table_index:
			return bottle
	return null


## Going down with the table costs 20 and holds the toon there until it is back up.
func _squash_toon(down: bool) -> void:
	if down == _squashed:
		return
	_squashed = down
	_spray = 0.0
	var actor := _toon_actor()
	if actor != null:
		actor.scale.y = 0.08 if down else 1.0
	if down:
		_boss.call("note_crush")


func note_ceo_event(event: Dictionary) -> void:
	var body := _body()
	if body == null or _root == null or _mode != "seltzer":
		return
	_gear_rng.seed = int(event.get("seed", 1))
	var kind := String(event.get("kind", ""))
	if kind == "area":
		_attack_kind = "area"
		_begin_fore_show()
		for target in _fore_targets(body):
			_queue_fore_balls(target)
		return
	if kind == "move":
		_face_ceo_home()
		return
	if kind == "overtime":
		var belt := int(event.get("target", 1))
		_over_one = true
		_over_two = belt > 1
		_tell("It's time to reorganize." if belt < 2 else "Now let's downsize.")
		_throw_gears(_belt_point(belt - 1), "overtime")
		return
	var target := _attack_target(int(event.get("target", 0)), body)
	if kind == "gear":
		_throw_gears(target + Vector3.UP * 2.0, "gear")
	else:
		_throw_balls(target + Vector3.UP)


func note_ceo_hurt() -> void:
	_ceo_hurt = 0.35


func _face_ceo_home() -> void:
	_face_return = -1.0
	_spin_span = 0.0
	_fore_phase = 0
	_face_now = wrapf(_face_now, -180.0, 180.0)
	_face_from = _face_now
	_face_to = 0.0
	_face_age = 0.0
	_face_span = 0.2


## zapLocalToon. A hit throws the toon back, and off a bottle or a golf ball.
func _ceo_zap(kind: String) -> void:
	if _clock < _fore_safe or _squashed:
		return
	_fore_safe = _clock + 1.0
	if _golf:
		_leave_station()
	_hop = -1.0
	fling_toon(false)
	if kind == "gear":
		_boss.call("note_gear")
	elif kind == "overtime":
		_boss.call("note_overtime")
	else:
		_boss.call("note_golf", kind == "fore")


## He carries BossCogGolfAttack himself, so walking into him counts as a hit.
func _tick_ceo_touch(delta: float, body: CharacterBody3D) -> void:
	_touch_rest = maxf(_touch_rest - delta, 0.0)
	if _golf or _hop >= 0.0 or _fling >= 0.0 or _touch_rest > 0.0:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	var local := ceo.to_local(body.global_position)
	if absf(local.x) > 8.0 or local.y < -12.0 or local.y > 11.0:
		return
	_touch_rest = 1.0
	_ceo_zap("touch")


func _banquet_by_index(index: int) -> Node3D:
	for table in _find_all("BanquetTable"):
		if int(table.get_meta("table_index", -1)) == index:
			return table
	return null


func _spin_shot(shot: Dictionary, mesh: Node3D, along: float) -> void:
	var spin := float(shot.get("spin", 0.0))
	if absf(spin) < 0.01:
		return
	if not shot.has("rest"):
		shot["rest"] = mesh.basis
	var rest: Basis = shot["rest"]
	var axis := Vector3.UP
	if bool(shot.get("pitch", false)):
		var flight: Vector3 = shot["to"] - shot["from"]
		flight.y = 0.0
		if flight.length_squared() > 0.01:
			axis = Vector3.UP.cross(flight.normalized())
	if axis.length_squared() < 0.01:
		axis = Vector3.RIGHT
	mesh.basis = Basis(axis.normalized(), deg_to_rad(spin * along)) * rest


func _ceo_tread(node_name: String, left: bool) -> StandardMaterial3D:
	if _root == null:
		return null
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return null
	var mesh := ceo.find_child(node_name, true, false) as MeshInstance3D
	if mesh == null:
		return null
	var kept := _ceo_left_mat if left else _ceo_right_mat
	if kept == null or not is_instance_valid(kept):
		var source := mesh.get_surface_override_material(0) as StandardMaterial3D
		if source == null:
			var active := mesh.get_active_material(0)
			if active is StandardMaterial3D:
				source = active as StandardMaterial3D
		if source == null:
			return null
		kept = source.duplicate() as StandardMaterial3D
		if left:
			_ceo_left_mat = kept
		else:
			_ceo_right_mat = kept
	mesh.set_surface_override_material(0, kept)
	return kept


func _bump_tread(node_name: String, left: bool, amount: float) -> void:
	if left:
		_ceo_left_u += amount
	else:
		_ceo_right_u += amount
	var mat := _ceo_tread(node_name, left)
	if mat == null:
		return
	mat.uv1_offset.x = _ceo_left_u if left else _ceo_right_u


func _scroll_turn_treads(delta: float, yaw: float) -> void:
	# treadsLeft is the right_tread node. A turn runs the two belts opposite ways.
	var left_rate := -3.5
	if yaw < 0.0:
		left_rate = 3.5
	_bump_tread("right_tread", false, left_rate * delta)
	_bump_tread("left_tread", true, -left_rate * delta)


func _scroll_roll_treads(delta: float, slowed: float) -> void:
	var rate := 10.5 - 7.0 * clampf(slowed / 90.0, 0.0, 1.0)
	_bump_tread("right_tread", false, rate * delta)
	_bump_tread("left_tread", true, rate * delta)


func _tint_ceo_treads(slowed: float) -> void:
	var fraction := 1.0 - clampf(slowed / 90.0, 0.0, 1.0)
	var tint := Color(1.0, fraction, fraction, 1.0)
	var left := _ceo_tread("left_tread", true)
	var right := _ceo_tread("right_tread", false)
	if left != null:
		left.albedo_color = tint
	if right != null:
		right.albedo_color = tint


func start_ceo_victory(boss: Node) -> void:
	_boss = boss
	_mode = "ceo_victory"
	_ask_npc("story.gil")
	_clock = 0.0
	_ceo_win = 0
	_victory_done = false
	_leave_station()
	_hop = -1.0
	_fling = -1.0
	for shot in _ceo_shots:
		var mesh := shot.get("mesh") as Node3D
		if mesh != null:
			mesh.queue_free()
	_ceo_shots.clear()
	_face_ceo_home()
	_belt_sound(false)
	if _power_root != null:
		_power_root.visible = false
	_show_leave()
	_lock_toon()
	_play_music_file("res://assets/cog_hq/audio/BossBot_CEO_v2.ogg", "ceo2")
	_tell("No! The Chairman won't like this.")
	_movie_bubble("No! The Chairman won't like this.", true)
	_aim_ceo_victory()


func _tick_ceo_victory(delta: float) -> void:
	if _victory_done:
		return
	_tick_chest(delta)
	_tick_puffs(delta)
	_aim_ceo_victory()
	if _ceo_win < 1 and _clock >= 3.0:
		_ceo_win = 1
		_tell("Arrrggghhh!!!!")
		_movie_bubble("Arrrggghhh!!!!", true)
	elif _ceo_win < 2 and _clock >= 5.0:
		_ceo_win = 2
		_quiet_movie()
		var ceo: Node3D = null
		if _root != null:
			ceo = _root.get_node_or_null("CEO") as Node3D
		_puff_dust(ceo, 4.0)
	elif _ceo_win < 3 and _clock >= 5.5:
		_ceo_win = 3
		_show_demoted()
	elif _ceo_win < 4 and _clock >= 5.0 + 19.0 / 12.0 + 2.0:
		_ceo_win = 4
		_victory_done = true
		_seat_gil_for_reward()
		_release_camera()
		if _boss != null:
			_boss.call("ceo_victory_done")


func _ceo_panda_y() -> float:
	if _root != null:
		var ceo := _root.get_node_or_null("CEO") as Node3D
		if ceo != null:
			return ceo.position.y
	return 355.0


func _aim_ceo_victory() -> void:
	# He ends wherever he was hit last, facing any way.
	var at := Vector3(0.0, 355.0, 0.0)
	var ceo := _root.get_node_or_null("CEO") as Node3D if _root != null else null
	if ceo != null:
		at = ceo.position
	var turn := deg_to_rad(_ceo_heading)
	_aim_movie(at + Vector3(sin(turn) * 35.0, -cos(turn) * 35.0, 25.0), _ceo_heading, -20.0)


func _show_demoted() -> void:
	if _root == null:
		return
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return
	ceo.visible = false
	if _root.get_node_or_null("Demoted") != null:
		return
	var suit := StreetCog.new()
	suit.name = "Demoted"
	_root.add_child(suit)
	suit.present({
		"code": "f",
		"name": "Flunky",
		"dept": "c",
		"body": "c",
		"height": 4.88,
		"level": 1,
		"hp": 1,
		"max": 1,
	}, {})
	suit.set_process(false)
	if suit.has_method("_release_nametag"):
		suit.call("_release_nametag")
	suit.global_position = ceo.global_position
	var back := -ceo.global_transform.basis.y
	back.y = 0.0
	if back.length_squared() > 0.01:
		suit.look_at(suit.global_position + back.normalized(), Vector3.UP)


func _seat_gil_for_reward() -> void:
	_place_gil(Vector3(0.0, 90.0, 0.0))
	var geom := _round_room()
	if _gil != null and is_instance_valid(_gil) and geom != null and _gil.get_parent() != geom:
		_gil.reparent(geom)
	if _gil != null and is_instance_valid(_gil):
		_gil.visible = true
		_gil.pose_action("sit", 0.0)


func pose_ceo_epilogue() -> void:
	_place_gil(Vector3(0.0, 90.0, 0.0))
	if _gil == null or not is_instance_valid(_gil):
		return
	# The round's own node goes away soon. The room has the same axes, and Geometry does not.
	_adopt(_round_room(), _gil)
	_gil.position = Vector3(0.0, 90.0, 0.0)
	_gil.basis = _panda_hpr(180.0, 0.0, 0.0)
	_gil.visible = true
	_gil.pose_action("sit", 0.0)
	var ceo := _root.get_node_or_null("CEO") if _root != null else null
	if ceo != null:
		ceo.visible = false
	var body := _body()
	if body != null and _gil.get_parent() != null:
		var parent := _gil.get_parent() as Node3D
		body.velocity = Vector3.ZERO
		body.global_position = parent.to_global(_gil.position + Vector3(0.0, -7.0, 0.0))
		if body.global_position.distance_squared_to(_gil.global_position) > 0.04:
			_face_body(body, _gil.global_position)
	_arrange_epilogue()
	_lock_toon()
	_epilogue_on = true


func hold_epilogue() -> void:
	_epilogue_on = true
	_lock_toon()
	_arrange_epilogue()


func stand_gil_epilogue() -> void:
	if _gil != null and is_instance_valid(_gil):
		_gil.release_pose()
		# The view of the speech: over the Toons, with Gil and all of them in it.
		_grab_camera()
		if _movie_cam != null:
			_movie_cam.look_at_from_position(_gil.to_global(Vector3(-9.0, 12.0, 6.0)), _gil.to_global(Vector3(0.0, 0.0, 3.0)), Vector3.UP)


func _arrange_epilogue() -> void:
	# Bossbot reward arc. Radius 7, 15 degrees apart.
	_arrange_around_gil(7.0, 15.0)


func gil_say(text: String) -> void:
	if _gil == null or not is_instance_valid(_gil):
		return
	_gil.set_meta("chat_kind", "toon")
	_gil.set_meta("chat_line", text)
	if text == "":
		_gil.set_meta("chat_until", 0)
		return
	_gil.set_meta("chat_until", Time.get_ticks_msec() + 120000)
	ToonSpeech.npc(_gil, text)


func ceo_victory_dance() -> void:
	# MovieToonVictory. The other toons dance too. Gil stays for the speech.
	var seen: Array[Node] = []
	var actor := _toon_actor()
	if actor != null:
		seen.append(actor)
	var host: Node = _boss.get_parent() if _boss != null else null
	if host == null:
		return
	for node in _TRIPS.others(host):
		if node == _gil or seen.has(node):
			continue
		if int(node.get_meta("peer", 0)) <= 0:
			continue
		if node.has_method("play_emote"):
			node.call("play_emote", 6)


func _arrange_around_gil(radius: float, step: float) -> void:
	if _gil == null or not is_instance_valid(_gil):
		return
	var people: Array[Node3D] = []
	var body := _body()
	if body != null:
		people.append(body)
	var host: Node = _boss.get_parent() if _boss != null else null
	var local_actor := _toon_actor(body)
	if host != null:
		for node in _TRIPS.others(host):
			var actor := node as ToonActor
			if actor == null or actor == _gil or actor == local_actor or not actor.visible:
				continue
			if int(actor.get_meta("peer", 0)) <= 0:
				continue
			people.append(actor)
	people.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _epilogue_id(a) < _epilogue_id(b)
	)
	var count := people.size()
	if count == 0:
		return
	var center := float(count - 1) * 0.5
	var book: Node = host.find_child("RemoteToons", true, false) if host != null else null
	for index in count:
		var person := people[index]
		var angle := 90.0 - step * (float(index) - center)
		var spot := _gil.to_global(Vector3(cos(deg_to_rad(angle)) * radius, sin(deg_to_rad(angle)) * radius, 0.0))
		if person is CharacterBody3D:
			var mover := person as CharacterBody3D
			mover.velocity = Vector3.ZERO
			mover.global_position = spot
			var look := _gil.global_position
			look.y = spot.y
			if mover.global_position.distance_squared_to(look) > 0.04:
				_face_body(mover, look)
			var actor := _toon_actor(mover)
			if actor != null:
				actor.release_pose()
			continue
		var toward := _gil.global_position - spot
		toward.y = 0.0
		var heading := 0.0
		if toward.length_squared() > 0.0001:
			heading = rad_to_deg(atan2(-toward.x, -toward.z))
		var peer := int(person.get_meta("peer", 0))
		if book != null and book.has_method("pin"):
			book.call("pin", peer, spot, heading)
		else:
			person.global_position = spot
		if person is ToonActor:
			(person as ToonActor).release_pose()


func _epilogue_id(person: Node) -> int:
	if person == _body():
		return ToonNet.peer_id()
	return int(person.get_meta("peer", 0))


func _seat_taken(kind: String, index: int) -> bool:
	var seats: Dictionary = (_boss.call("ceo_state") as Dictionary).get("seats", {})
	for peer in seats.keys():
		if int(peer) == ToonNet.peer_id():
			continue
		var row: Array = seats[peer]
		if row.size() > 1 and String(row[0]) == kind and int(row[1]) == index:
			return true
	return false


func _publish_seat(delta: float) -> void:
	_seat_send -= delta
	var key := "%s:%d:%d:%d" % [_station if _golf else "", _station_index, _station_table, _ceo_shot_n]
	if key == _seat_sent and (_seat_send > 0.0 or not _golf):
		return
	_seat_sent = key
	_seat_send = 0.1 if ToonNet.networked() else 1.0
	_boss.call("ceo_seat", {
		"station": _station if _golf else "",
		"index": _station_index,
		"table": _station_table,
		"h": _tee_h,
		"shot": _ceo_shot,
	})
	if not _golf or not ToonNet.networked():
		return
	# Two toons touched it at once and the other one was first.
	if _clock - _seat_asked > 1.0 and _seat_taken(_station, _station_table if _station == "bottle" else _station_index):
		_step_off()


func _publish_ceo_field(delta: float) -> void:
	if _boss == null or not ToonNet.ceo_driving():
		return
	_ceo_field_send -= delta
	if _ceo_field_send > 0.0:
		return
	_ceo_field_send = 0.2
	var state: Dictionary = _boss.call("world_state")
	state["mode"] = "banquet"
	ToonNet.ceo_field(state)


func _mount_station(body: CharacterBody3D) -> void:
	if _root == null or _clock < _seat_rest or _toon_down():
		return
	var at := _root.to_local(body.global_position)
	for index in _bottle_count():
		var bottle := _root.get_node_or_null("Bottle%d" % index) as Node3D
		if bottle == null:
			continue
		var table_index := int(bottle.get_meta("table", -1))
		var away := Vector2(maxf(absf(at.x - bottle.position.x) - _TABLE_MAX.x, 0.0), maxf(absf(at.y - bottle.position.y) - _TABLE_MAX.y, 0.0))
		if away.length() > 1.9 or _table_is_flat(table_index) or _seat_taken("bottle", table_index):
			continue
		_sit_at("bottle", index, table_index, 1.33, body)
		return
	for index in 4:
		var tee := _root.get_node_or_null("GolfTee%d" % index) as Node3D
		if tee != null and not _seat_taken("tee", index) and _near(body, tee.global_position, 2.4):
			_sit_at("tee", index, -1, 0.2, body)
			return


func _sit_at(kind: String, index: int, table_index: int, span: float, body: CharacterBody3D) -> void:
	_golf = true
	_squashed = false
	_station = kind
	_station_index = index
	_station_table = table_index
	var node := _station_node()
	_tee_h = float(node.get_meta("aim", 0.0)) if node != null else 0.0
	_spray = 0.0
	_station_arm = true
	_seat_asked = _clock
	_cool = 0.3
	_board_from = body.global_position
	_board_age = 0.0
	_board_span = span
	_lock_toon()


func _aim_station(delta: float, speed: float) -> void:
	var turn := 0.0
	if _KEYS.either("left", KEY_LEFT):
		turn -= 1.0
	if _KEYS.either("right", KEY_RIGHT):
		turn += 1.0
	_station_sound(turn != 0.0 and _station == "bottle")
	_tee_h = fposmod(_tee_h - turn * speed * delta, 360.0)
	var node := _station_node()
	if node != null:
		_turn_station(node, _tee_h)


func _station_node() -> Node3D:
	if _root == null:
		return null
	if _station == "bottle":
		return _root.get_node_or_null("Bottle%d" % _station_index) as Node3D
	return _root.get_node_or_null("GolfTee%d" % _station_index) as Node3D


func _aim_vector(heading: float) -> Vector3:
	var rad := deg_to_rad(heading)
	return Vector3(-sin(rad), cos(rad), 0.0)


func _water_power(elapsed: float) -> float:
	var t := fposmod(elapsed / 15.0, 1.0)
	return clampf(1.0 - pow(1.0 - t, 0.75), 0.001, 1.0)


func _ball_power(elapsed: float) -> float:
	var saw := fposmod(pow(maxf(elapsed, 0.0) / 3.0, 0.75) * 100.0, 200.0)
	if saw > 100.0:
		saw = 200.0 - saw
	return saw


func _fire_bottle(power: float) -> void:
	var bottle := _station_node()
	if bottle == null or _root == null:
		return
	var nozzle := bottle.find_child("nozzle_tip", true, false) as Node3D
	var origin: Vector3 = bottle.position + Vector3(0.0, 0.0, 3.0)
	if nozzle != null:
		origin = _root.to_local(nozzle.global_position)
	var ahead := _aim_vector(_tee_h)
	var reach := 250.0 * maxf(power, 0.001)
	var unit := 1
	if power >= 0.97:
		unit = 3
	elif power >= 0.75:
		unit = 2
	var struck := _ray_to_ceo(origin, ahead, reach)
	if struck >= 0.0:
		reach = struck
	_show_spray(_root.to_global(origin), _root.to_global(origin + ahead * reach))
	_note_shot({"kind": "water", "x": origin.x, "y": origin.y, "z": origin.z, "h": _tee_h, "reach": reach})
	if struck >= 0.0:
		_boss.call("note_seltzer", unit)
		_sfx("res://assets/audio/battle/SA_watercooler_spray_only.ogg")
	else:
		_tell("The seltzer missed.")
		_sfx("res://assets/audio/battle/AA_squirt_seltzer_miss.ogg")
	_spray = 0.0
	# The squirt itself runs this long, and the next one waits for it.
	_cool = 0.55


## How far along the line he is, or -1. His body is a tube 4 wide on wider treads.
func _ray_to_ceo(origin: Vector3, ahead: Vector3, reach: float) -> float:
	var ceo := _root.get_node_or_null("CEO") as Node3D
	if ceo == null:
		return -1.0
	var to := Vector2(ceo.position.x - origin.x, ceo.position.y - origin.y)
	var line := Vector2(ahead.x, ahead.y)
	var along := to.dot(line)
	if along <= 0.0:
		return -1.0
	var off := absf(to.cross(line))
	if off > 5.0:
		return -1.0
	var face := maxf(along - sqrt(25.0 - off * off), 0.1)
	return face if face <= reach else -1.0


func _note_shot(shot: Dictionary) -> void:
	_ceo_shot_n += 1
	shot["n"] = _ceo_shot_n
	_ceo_shot = shot


func _fire_ball(power: float) -> void:
	var tee := _station_node()
	if tee == null or _root == null:
		_spray = 0.0
		return
	_launch_ball(tee.position, _tee_h, power, true)
	_note_shot({"kind": "ball", "x": tee.position.x, "y": tee.position.y, "z": tee.position.z, "h": _tee_h, "power": power})
	_spray = 0.0
	_cool = 0.45


func _launch_ball(from: Vector3, heading: float, power: float, mine: bool) -> void:
	var remain := 1.0 - power / 100.0
	var dist := 300.0 - 200.0 * remain
	var span := 1.5 + 0.5 * remain
	var velocity := _aim_vector(heading) * (dist / span) + Vector3(0.0, 0.0, 0.5 * 32.174 * span)
	var mesh := _model_or_box("res://assets/battle/props/golf-ball.glb", from, "FlyBall%d" % _balls.size(), Color(0.95, 0.95, 0.95), Vector3(0.4, 0.4, 0.4))
	mesh.position = from
	_balls.append({"at": from, "vel": velocity, "age": 0.0, "mesh": mesh, "mine": mine})
	_sfx("res://assets/minigolf/audio/Golf_Hit_Ball.ogg")


func _tick_balls(delta: float) -> void:
	var kept: Array[Dictionary] = []
	var ceo := _root.get_node_or_null("CEO") as Node3D if _root != null else null
	for ball in _balls:
		var vel: Vector3 = ball["vel"]
		vel.z -= 32.174 * delta
		ball["vel"] = vel
		var from: Vector3 = ball["at"]
		var at := from + vel * delta
		ball["at"] = at
		ball["age"] = float(ball.get("age", 0.0)) + delta
		var mesh := ball.get("mesh") as Node3D
		if mesh != null:
			mesh.position = at
		var done: bool = float(ball["age"]) >= 3.0 or at.z < -4.0
		if ceo != null and at.z > -1.0 and at.z < 19.0:
			var here := Vector2(ceo.position.x, ceo.position.y)
			var near := Geometry2D.get_closest_point_to_segment(here, Vector2(from.x, from.y), Vector2(at.x, at.y))
			if near.distance_to(here) < 6.0:
				done = true
				if bool(ball.get("mine", false)):
					_boss.call("note_golf_ball", 2)
		if not done:
			kept.append(ball)
		elif mesh != null:
			mesh.queue_free()
	_balls = kept


func play_music(which: String) -> void:
	if which == "ceo":
		_play_music_file("res://assets/cog_hq/audio/BossBot_CEO_v1.ogg", which)
		return
	var file := ""
	match which:
		"battle", "battle1":
			file = "encntr_general_bg.ogg"
		"battle3", "promotion":
			file = "encntr_suit_winning_indoor.ogg"
		"jury":
			file = "LB_juryBG.ogg"
		"between":
			file = "encntr_toon_winning.ogg"
		"epilogue":
			file = "encntr_hall_of_fame.ogg"
	if file == "":
		return
	_play_music_file("res://assets/cogs/bosses/audio/" + file, which)


func _play_music_file(path: String, which: String) -> void:
	if not ToonAudio.present(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	# The CFO room is the pie theme, the CJ room is the jury loop, and the
	# CEO room is his first theme. Leaving that player up plays the score twice.
	_hold_place_music()
	if _music == null or not is_instance_valid(_music):
		_music = AudioStreamPlayer.new()
		_music.name = "CfoMusic"
		add_child(_music)
	if _music_key == which and _music.playing:
		return
	var copy := stream.duplicate() as AudioStream
	if copy != null:
		stream = copy
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	_music_key = which
	_music.stream = stream
	_music.volume_db = -4.0
	_music.play()


func _hold_place_music() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var place := scene.get_node_or_null("NeighborhoodMusic") as AudioStreamPlayer
	if place == null:
		return
	place.set_meta("boss_held", true)
	place.stop()


## MovieToonVictory, for the C.F.O. and the Chief Justice. The view is in front of the Toon.
func start_win_dance(turn := 0.0) -> void:
	_mode = "win_dance"
	_dance_turn = turn
	_victory_done = false
	_clock = 0.0
	_lock_toon()
	_grab_camera()
	var actor := _toon_actor()
	if actor != null and actor.has_method("play_gesture"):
		actor.call("play_gesture", "victory", 1.0, true)
	_sfx("res://assets/audio/sfx/ENC_Win.mp3")


func _tick_win_dance() -> void:
	if _victory_done:
		return
	# The last scene may have given its camera back.
	_grab_camera()
	var actor := _toon_actor() as Node3D
	if actor != null and _movie_cam != null:
		_movie_cam.fov = 60.0
		_movie_cam.global_transform = _boss.call("win_shot", actor, _dance_turn)


func finish_win_dance() -> void:
	_victory_done = true
	_mode = ""
	var actor := _toon_actor()
	if actor != null and actor.has_method("clear_gesture"):
		actor.call("clear_gesture")
	_release_camera()
	_free_toon()


func _stand_on_crane(body: CharacterBody3D, delta: float) -> void:
	var pads := _crane_pads()
	if _crane < 0 or _crane >= pads.size():
		return
	var pad := pads[_crane]
	body.velocity = Vector3.ZERO
	var spot := _controls_at(pad)
	if _mount_left > 0.0:
		_mount_left = maxf(_mount_left - delta, 0.0)
		var along := 1.0 - clampf(_mount_left / 0.2, 0.0, 1.0)
		body.global_position = _mount_from.lerp(spot, along)
	else:
		body.global_position = spot
	_face_body(body, body.global_position + _crane_forward(pad) * 10.0)


## The player's Toon turns by its heading. Turning only the body leaves the Toon in it askew.
func _face_body(body: Node3D, focus: Vector3) -> void:
	var host := _boss.get_parent() if _boss != null else null
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("face_point"):
		toon.call("face_point", focus)
	else:
		body.look_at(focus, Vector3.UP)


func _lever_pose(suffix: String) -> void:
	_lever = suffix
	var actor := _toon_actor()
	if actor != null and actor.has_method("play_gesture"):
		actor.call("play_gesture", suffix, 1.0, suffix == "leverNeutral")


func _finish_lever() -> void:
	var actor := _toon_actor()
	if actor != null and actor.has_method("gesture_finished") and bool(actor.call("gesture_finished")):
		_lever_pose("leverNeutral")


func _clear_lever() -> void:
	_lever = ""
	_mount_left = 0.0
	var actor := _toon_actor()
	if actor != null and actor.has_method("clear_gesture"):
		actor.call("clear_gesture")


func _aim_stick_at_hand() -> void:
	if _root == null or _crane < 0:
		return
	var stick := _root.get_node_or_null("Stick%d" % _crane) as Node3D
	var actor := _toon_actor()
	if stick == null or actor == null:
		return
	var length := stick.global_basis.get_scale().x
	var to_hand := actor.right_glove() - stick.global_position
	if to_hand.length_squared() < 0.01:
		return
	var up := to_hand.normalized()
	var side := Vector3.UP.cross(up)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT.cross(up)
	side = side.normalized()
	stick.global_basis = Basis(side, up.cross(side), up).scaled(Vector3.ONE * length)


func _aim_crane_camera() -> void:
	var pads := _crane_pads()
	if _crane < 0 or _crane >= pads.size():
		return
	_grab_camera()
	if _movie_cam == null:
		return
	var pad := pads[_crane]
	# The hinge stays on the crane. The arm swings under it, and the camera does not.
	var forward := _boss_pos - pad.global_position
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3(0.0, 0.0, -1.0)
	forward = forward.normalized()
	var hinge := pad.global_position + forward * -17.6 + Vector3.UP * 38.5
	_movie_cam.fov = 72.0
	_movie_cam.global_position = hinge + forward * -20.0 + Vector3.UP * -5.0
	var focus := _movie_cam.global_position + forward * cos(deg_to_rad(20.0)) + Vector3.DOWN * sin(deg_to_rad(20.0))
	if _movie_cam.global_position.distance_squared_to(focus) > 0.04:
		_movie_cam.look_at(focus, Vector3.UP)


func _tick_birds(dizzy: bool) -> void:
	if not dizzy:
		_stop_birds()
		return
	if _birds != null and is_instance_valid(_birds) and _birds.playing:
		return
	var path := "res://assets/cogs/bosses/audio/SZ_TC_bird1.ogg"
	if not ToonAudio.present(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var copy := stream.duplicate() as AudioStream
	if copy != null:
		stream = copy
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if _birds == null or not is_instance_valid(_birds):
		_birds = AudioStreamPlayer.new()
		_birds.name = "CfoBirds"
		add_child(_birds)
	_birds.stream = stream
	_birds.play()


func _stop_birds() -> void:
	if _birds != null and is_instance_valid(_birds):
		_birds.stop()


func _face_cfo(cfo: Node3D, heading: float) -> void:
	# The exported face looks along local +Y, panda heading 0. In the original
	# the torso always ends up facing the boss heading (geom H180 with the
	# pelvis forward while rolling, geom H0 with it reversed after), so the
	# face turns straight to the heading. The old -180 put his back to the
	# camera.
	cfo.rotation.z = deg_to_rad(heading)


func _roll_camera(cfo: Node3D) -> void:
	_grab_camera()
	if _movie_cam == null:
		return
	_movie_cam.global_position = cfo.to_global(Vector3(0.0, -27.0, 25.0))
	var focus := cfo.to_global(Vector3(0.0, -8.0, 19.0))
	if _movie_cam.global_position.distance_squared_to(focus) > 0.04:
		_movie_cam.look_at(focus, Vector3.UP)


func _tick_battle_goon(index: int, delta: float, body: CharacterBody3D) -> void:
	var goon: Dictionary = _goons[index]
	goon["mine"] = maxf(float(goon.get("mine", 0.0)) - delta, 0.0)
	if not bool(goon.get("live", true)):
		_show_field_goon(index)
		return
	var carrying := _held == 100 + index or not _other_holds_goon(index).is_empty()
	if not carrying and (_driving or bool(goon.get("own", false))):
		_move_goon(index, goon, delta)
		if not bool(_goons[index].get("live", true)):
			_show_field_goon(index)
			return
	_show_field_goon(index)
	if carrying or _toon_down():
		return
	var phase := String(goon.get("phase", "walk"))
	var at: Vector3 = goon["at"]
	if phase != "walk" and phase != "emerge" and phase != "attack":
		return
	if phase == "walk" and _crane < 0 and _bumped_goon(at, float(goon.get("scale", 1.0)), float(goon.get("reach", 12.0)), body) and not _in_goon_cone(goon, at, body):
		_stun_from_here(index)
	elif phase == "walk" and _in_goon_cone(goon, at, body):
		# requestBattle. It hurts, puts you off your crane, and stands there with
		# its alarm going for five seconds. Only a stunned goon leaves a treasure.
		goon["phase"] = "attack"
		goon["clip_t"] = 5.0
		_goons[index] = goon
		_sfx("res://assets/cog_hq/audio/CHQ_GOON_tractor_beam_alarmed.ogg", 0.4)
		if not _driving:
			goon["mine"] = 0.8
			_note("zap", index)
		if _crane >= 0:
			_leave_crane()
		_stun_safe = 3.5
		_boss.call("note_goon", int(goon.get("strength", 5)))
		var actor := _toon_actor()
		if actor != null and actor.has_method("flash_stun"):
			actor.call("flash_stun")
	elif phase != "walk" and _crane < 0 and _bumped_goon(at, float(goon.get("scale", 1.0)), float(goon.get("reach", 12.0)), body):
		_stun_from_here(index)


func _stun_from_here(index: int) -> void:
	_stun_goon(index)
	if _driving:
		_drop_treasure(_goons[index]["at"], int(_goons[index].get("heal", 3)))
	else:
		_goons[index]["mine"] = 0.8
		_note("stun", index)


func _move_goon(index: int, goon: Dictionary, delta: float) -> void:
	var phase := String(goon.get("phase", "walk"))
	var at: Vector3 = goon["at"]
	var speed := maxf(float(goon.get("speed", 4.0)), 0.2)
	if phase == "emerge":
		var left := maxf(float(goon.get("move", 0.0)) - delta, 0.0)
		goon["move"] = left
		var span := maxf(float(goon.get("span", 1.0)), 0.01)
		at = (goon["from"] as Vector3).lerp(goon["to"], 1.0 - left / span)
		if left <= 0.0:
			_release_goon_door(index)
			goon["door_held"] = false
			phase = "walk"
	elif phase == "walk":
		at.y = _boss_pos.y
		goon["limp"] = false
		var face: Vector3 = goon.get("face", Vector3(0.0, 0.0, -1.0))
		var turning := float(goon.get("turn", 0.0))
		if turning > 0.0:
			var span := maxf(float(goon.get("turn_span", turning)), 0.01)
			goon["turn"] = maxf(turning - delta, 0.0)
			var along := 1.0 - float(goon["turn"]) / span
			var start: Vector3 = goon.get("turn_from", face)
			face = start.rotated(Vector3.UP, float(goon.get("turn_by", 0.0)) * clampf(along, 0.0, 1.0))
			goon["face"] = face.normalized()
		else:
			var room := _goon_wall_dist(at, face)
			if float(goon.get("move", 0.0)) <= 0.0 or room < 1.2:
				var picked := _choose_goon_heading(at, face)
				if picked.is_empty():
					# No way out in any direction. The original gives up on it.
					goon["at"] = at
					_kill_goon(index)
					return
				var goal: Vector3 = picked["face"]
				var by := face.signed_angle_to(goal, Vector3.UP)
				var turn_time := absf(rad_to_deg(by)) / (speed * 5.0)
				goon["move"] = minf(float(picked["dist"]), 10.0) / speed
				goon["turn_from"] = face
				goon["turn_by"] = by
				goon["turn"] = turn_time
				goon["turn_span"] = turn_time
				if turn_time <= 0.0:
					goon["face"] = goal
			else:
				at += face * minf(speed * delta, maxf(room - 1.0, 0.0))
				goon["move"] = float(goon["move"]) - delta
	elif phase == "attack":
		goon["clip_t"] = float(goon.get("clip_t", 0.0)) - delta
		if float(goon["clip_t"]) <= 0.0:
			phase = "walk"
			goon["clip_t"] = 0.0
	elif phase == "collapse":
		goon["clip_t"] = float(goon.get("clip_t", 0.0)) + delta
		if float(goon["clip_t"]) >= 1.0:
			phase = "hold"
			goon["clip_t"] = float(goon.get("pause", 8.0))
	elif phase == "hold":
		at.y = _boss_pos.y
		goon["clip_t"] = maxf(float(goon.get("clip_t", 0.0)) - delta, 0.0)
		if float(goon["clip_t"]) <= 0.0:
			phase = "recovery"
			goon["clip_t"] = 0.0
			_sfx("res://assets/cog_hq/audio/CHQ_GOON_rattle_shake.ogg")
	elif phase == "recovery":
		goon["clip_t"] = float(goon.get("clip_t", 0.0)) + delta
		if float(goon["clip_t"]) >= 2.0:
			phase = "walk"
			goon["clip_t"] = 0.0
	elif phase == "fly":
		var result := _fly_step(goon, delta)
		at = goon["at"]
		if result & 2 != 0 and bool(goon.get("own", false)):
			var impact := float(goon.get("impact", 0.0))
			_hit_noise(impact, 0.1)
			if impact >= 0.1:
				_boss.call("note_goon_hit", impact, float(goon.get("scale", 1.0)))
				_goons[index] = goon
				_kill_goon(index)
				return
		if result & 1 != 0:
			_sfx("res://assets/audio/battle/AA_drop_flowerpot.ogg")
		if _still(goon):
			phase = "free"
			goon["clip_t"] = 1.0
	elif phase == "free":
		# enterWaitFree. One second on the floor, and it is up and walking again.
		goon["clip_t"] = float(goon.get("clip_t", 0.0)) - delta
		if float(goon["clip_t"]) <= 0.0:
			phase = "walk"
			goon["clip_t"] = 0.0
			goon["move"] = 0.0
			if bool(goon.get("own", false)) and not _driving:
				goon["mine"] = 0.5
			goon["own"] = false
	goon["phase"] = phase
	goon["at"] = at
	_goons[index] = goon


func _make_goon_cone() -> Node3D:
	var root := Node3D.new()
	root.name = "GoonCone"
	add_child(root)
	var path := "res://assets/cog_hq/alpha_cone.glb"
	var packed := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if packed != null:
		var model := packed.instantiate() as Node3D
		if model != null:
			root.add_child(model)
			_fade_cone(model)
			# scaleRadar takes the beam out of this node, so its tilt and lift are not used.
			var tilted := model.find_child("transform", true, false) as Node3D
			if tilted != null:
				tilted.transform = Transform3D.IDENTITY
	if root.get_child_count() == 0:
		var mesh := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 1.0
		cone.bottom_radius = 0.02
		cone.height = 1.0
		mesh.mesh = cone
		mesh.rotation.x = -PI * 0.5
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(1.0, 1.0, 1.0, 0.2)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = paint
		root.add_child(mesh)
	root.visible = false
	return root


func _aim_goon_cone(goon: Dictionary, at: Vector3, showing: bool) -> void:
	var cone := goon.get("cone") as Node3D
	if cone == null or not is_instance_valid(cone):
		return
	cone.visible = showing
	if not cone.visible:
		return
	var face: Vector3 = goon.get("face", Vector3(0.0, 0.0, -1.0))
	face.y = 0.0
	if face.length_squared() < 0.01:
		face = Vector3(0.0, 0.0, -1.0)
	face = face.normalized()
	var reach := float(goon.get("reach", 12.0))
	var half := float(goon.get("fov", 75.0)) * 0.5
	var tall := float(goon.get("scale", 1.0))
	var mesh := cone.get_child(0) as Node3D
	if mesh is MeshInstance3D and (mesh as MeshInstance3D).mesh is CylinderMesh:
		var radius := tan(deg_to_rad(half)) * reach
		var shape := (mesh as MeshInstance3D).mesh as CylinderMesh
		shape.height = reach
		shape.top_radius = radius
		mesh.position = Vector3(0.0, 0.0, -reach * 0.5)
	elif mesh != null:
		# scaleRadar. The beam is long on Y, then pitched by half the fov.
		var kw := tan(deg_to_rad(half)) * reach / 10.5
		var kl := sqrt(reach * reach + 9.0) / 25.0
		var pitch := deg_to_rad(half)
		var y := -6.0 * kl
		var z := -1.8 * kw
		var z2 := y * sin(pitch) + z * cos(pitch)
		var sz := -3.5 * tall / z2 if absf(z2) > 0.01 else 1.0
		# The model keeps Panda's axes and points along -Y. Here that is ahead, -Z, and its Z is up.
		var beam := Basis(Vector3.LEFT, Vector3(0.0, 0.0, 1.0), Vector3.UP)
		beam *= Basis.from_scale(Vector3(1.0, 1.0, sz)) * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(Vector3(kw, kl, kw))
		mesh.basis = beam
	# The light leaves the eye.
	cone.global_position = at + Vector3.UP * 3.25 * tall
	var focus := cone.global_position + face
	if cone.global_position.distance_squared_to(focus) > 0.04:
		cone.look_at(focus, Vector3.UP)


func _in_goon_cone(goon: Dictionary, at: Vector3, body: Node3D) -> bool:
	if body == null:
		return false
	var delta := body.global_position - at
	var reach := float(goon.get("reach", 12.0))
	if delta.length() > reach:
		return false
	var flat := Vector3(delta.x, 0.0, delta.z)
	if flat.length_squared() < 0.01:
		return true
	var face: Vector3 = goon.get("face", Vector3(0.0, 0.0, -1.0))
	face.y = 0.0
	if face.length_squared() < 0.01:
		return false
	return face.normalized().dot(flat.normalized()) >= cos(deg_to_rad(float(goon.get("fov", 75.0)) * 0.5))


func _hide_goon_cone(goon: Dictionary) -> void:
	var cone := goon.get("cone") as Node3D
	if cone != null and is_instance_valid(cone):
		cone.visible = false


func _crush_goon(index: int) -> void:
	if index < 0 or index >= _goons.size():
		return
	var goon: Dictionary = _goons[index]
	goon["live"] = false
	_goons[index] = goon
	_release_goon_door(index)
	_hide_goon_cone(goon)
	var at: Vector3 = goon["at"]
	var host := _boss.get_parent() if _boss != null else self
	var packed := load("res://assets/battle/props/explosion.glb") as PackedScene
	if packed != null and host != null:
		var boom := packed.instantiate() as Node3D
		if boom != null:
			host.add_child(boom)
			boom.global_position = at + Vector3.UP * 2.0
			boom.scale = Vector3(randf_range(0.3, 0.8), 1.0, randf_range(0.3, 0.8))
			get_tree().create_timer(0.6).timeout.connect(func() -> void:
				if is_instance_valid(boom):
					boom.queue_free()
			)
	_sfx("res://assets/audio/battle/ENC_cogfall_apart.ogg")
	_spray_gears(at + Vector3.UP * 2.0)


func _pose_stun(stars: Node3D) -> void:
	if _stun_clip.is_empty():
		var path := "res://assets/cogs/bosses/stun_clip.json"
		if FileAccess.file_exists(path):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_stun_clip = parsed
	var joints: Dictionary = _stun_clip.get("joints", {})
	if joints.is_empty():
		stars.rotate_z(0.08)
		return
	var posed := false
	for joint_name in ["joint_blur1", "joint_blur2"]:
		var joint := stars.find_child(joint_name, true, false) as Node3D
		var samples: Array = joints.get(joint_name, [])
		if joint == null or samples.is_empty():
			continue
		var frame := posmod(int(_clock * float(_stun_clip.get("fps", 24.0))), samples.size())
		var sample: Array = samples[frame]
		var heading := deg_to_rad(float(sample[0]))
		var pitch := deg_to_rad(float(sample[1]))
		var roll := deg_to_rad(float(sample[2]))
		joint.basis = Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3(0.0, 1.0, 0.0), roll)
		posed = true
	if not posed:
		stars.rotate_z(0.08)


func _fade_cone(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var source := mesh.get_active_material(0) if mesh.mesh != null and mesh.mesh.get_surface_count() > 0 else null
		var paint := source.duplicate() as StandardMaterial3D if source is StandardMaterial3D else StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var color := paint.albedo_color
		color.a = 0.2
		paint.albedo_color = color
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = paint
	for child in node.get_children():
		_fade_cone(child)


func _spray_gears(at: Vector3) -> void:
	# GearExplosion lasts 4.3 seconds. WideGearExplosion lasts 1 second.
	_burst_gears(at, 10, 9.0, 9.0, 3.23, Vector3.DOWN * 2.0, 4.3)
	_burst_gears(at, 30, 15.0, 10.0, 1.75, Vector3.DOWN * 0.5, 1.0)


func _burst_gears(at: Vector3, count: int, speed: float, lift: float, radius: float, origin: Vector3, life: float) -> void:
	var texture := load("res://assets/battle/props/gear_0.png") as Texture2D
	for _index in count:
		var mesh := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2(0.7, 0.7)
		mesh.mesh = card
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = texture
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = paint
		var host := _boss.get_parent() if _boss != null else self
		if host == null:
			mesh.queue_free()
			return
		host.add_child(mesh)
		var spread := Vector3(randf_range(-1.0, 1.0), randf_range(-0.2, 0.6), randf_range(-1.0, 1.0))
		if spread.length_squared() < 0.01:
			spread = Vector3.UP
		spread = spread.normalized()
		mesh.global_position = at + origin + spread * randf() * radius
		_gear_bits.append({
			"node": mesh,
			"vel": spread * speed + Vector3.UP * lift,
			"left": life,
		})


func _tick_gear_bits(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for bit in _gear_bits:
		var left := float(bit.get("left", 0.0)) - delta
		var node := bit.get("node") as Node3D
		if left <= 0.0 or node == null or not is_instance_valid(node):
			if node != null and is_instance_valid(node):
				node.queue_free()
			continue
		var vel: Vector3 = bit["vel"]
		vel.y -= 28.0 * delta
		bit["vel"] = vel
		bit["left"] = left
		node.global_position += vel * delta
		kept.append(bit)
	_gear_bits = kept


func _clear_gear_bits() -> void:
	for bit in _gear_bits:
		var node := bit.get("node") as Node3D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_gear_bits.clear()


func _head_is_flipped() -> bool:
	# getAngryActorInterval reverses the head for the clip, then forwardHead.
	# The throw clip is under a second long, so the head comes forward while the swing continues.
	if _anim_clip == "Fb_UpThrow":
		return _anim_time < _clip_span("Fb_UpThrow")
	return _anim_clip == "Fb_firstHit" or _anim_clip == "Fb_downHit" or _anim_clip == "Fb_down2Up" or _anim_clip.ends_with("Swing")


func _clip_span(clip: String) -> float:
	var bank := _anim_banks.get(clip, {}) as Dictionary
	var frames := int(bank.get("frames", 0))
	var fps := float(_anim_rates.get(clip, 24.0))
	if frames <= 1 or fps <= 0.0:
		return 100.0
	return float(frames) / fps


func _cfo_head(cfo: Node3D) -> Node3D:
	var neck := cfo.find_child("joint34", true, false) as Node3D
	if neck == null or neck.get_child_count() == 0:
		return null
	return neck.get_child(0) as Node3D


func _set_cfo_head(flipped: bool) -> void:
	# reverseHead sets the head part to pitch -180. The mesh is the child of joint34.
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	var head := _cfo_head(cfo) if cfo != null else null
	if head == null:
		return
	_head_flipped = flipped
	if flipped:
		head.quaternion = Quaternion(Vector3.RIGHT, deg_to_rad(-180.0))
	else:
		head.quaternion = Quaternion.IDENTITY


func _follow_crane_shadow(carriage: Vector3, the_aim: Vector3) -> void:
	# startShadow. The round card sits under the magnet. The square card sits
	# under the arm, baked 12 back from the carriage at scale (0.5, 4, 1).
	if _root == null:
		return
	_ensure_crane_shadow()
	var magnet_local := _root.to_local(_magnet)
	_magnet_shadow.position = Vector3(magnet_local.x, magnet_local.y, 1.0)
	_magnet_shadow.visible = true
	var center := _root.to_local(carriage - the_aim * 12.0)
	_crane_shadow.position = Vector3(center.x, center.y, 1.0)
	var flat := _root.global_transform.basis.inverse() * the_aim
	flat.z = 0.0
	if flat.length_squared() > 0.0001:
		_crane_shadow.rotation = Vector3(0.0, 0.0, atan2(flat.x, flat.y))
	_crane_shadow.visible = true
	_pose_cable_shadow(carriage)


func _hide_crane_shadow() -> void:
	if _magnet_shadow != null and is_instance_valid(_magnet_shadow):
		_magnet_shadow.visible = false
	if _crane_shadow != null and is_instance_valid(_crane_shadow):
		_crane_shadow.visible = false
	if _cable_shadow != null and is_instance_valid(_cable_shadow):
		_cable_shadow.visible = false


func _ensure_crane_shadow() -> void:
	if _magnet_shadow != null and is_instance_valid(_magnet_shadow):
		return
	_magnet_shadow = _shadow_card("MagnetShadow", Vector2(8.0, 8.0), "res://assets/neighborhoods/toontown_central/props/drop_shadow.png")
	_crane_shadow = _shadow_card("CraneShadow", Vector2(4.0, 32.0), "res://assets/cog_hq/square_drop_shadow.jpg")
	_cable_shadow = _shadow_card("CableShadow", Vector2.ZERO, "res://assets/cog_hq/square_drop_shadow.jpg", Color(1.0, 1.0, 1.0, 0.2))
	_cable_shadow.mesh = ImmediateMesh.new()


func _pose_cable_shadow(carriage: Vector3) -> void:
	# The shadow rope is a flat tape under the links, lifted to shadowOffset.
	if _cable_shadow == null or not is_instance_valid(_cable_shadow):
		return
	var points: Array[Vector3] = [_root.to_local(carriage)]
	for index in 3:
		points.append(_root.to_local(_link_p[index]))
	for index in points.size():
		points[index] = Vector3(points[index].x, points[index].y, 1.0)
	var ribbon := _cable_shadow.mesh as ImmediateMesh
	if ribbon == null:
		ribbon = ImmediateMesh.new()
		_cable_shadow.mesh = ribbon
	ribbon.clear_surfaces()
	var total := 0.01
	for index in points.size() - 1:
		total += Vector2(points[index].x, points[index].y).distance_to(Vector2(points[index + 1].x, points[index + 1].y))
	if total < 0.05:
		# The cable hangs straight, so its shadow has no length to draw.
		return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var half := 0.4
	for index in points.size() - 1:
		var a := points[index]
		var b := points[index + 1]
		var dir := Vector3(b.x - a.x, b.y - a.y, 0.0)
		var span := dir.length()
		if span < 0.001:
			continue
		dir /= span
		var side := Vector3(-dir.y, dir.x, 0.0) * half
		var u0 := along / total
		along += span
		var u1 := along / total
		_ribbon_vertex(ribbon, a - side, u0, 0.0)
		_ribbon_vertex(ribbon, a + side, u0, 1.0)
		_ribbon_vertex(ribbon, b + side, u1, 1.0)
		_ribbon_vertex(ribbon, a - side, u0, 0.0)
		_ribbon_vertex(ribbon, b + side, u1, 1.0)
		_ribbon_vertex(ribbon, b - side, u1, 0.0)
	ribbon.surface_end()
	_cable_shadow.position = Vector3.ZERO
	_cable_shadow.rotation = Vector3.ZERO
	_cable_shadow.visible = true


func _ribbon_vertex(ribbon: ImmediateMesh, point: Vector3, u: float, v: float) -> void:
	ribbon.surface_set_uv(Vector2(u, v))
	ribbon.surface_add_vertex(point)


func _add_goon_shadow(goon: Node3D) -> void:
	# initializeDropShadow. Scale 0.4 on the 8-unit card, black at half strength.
	# ShadowPlacer drops it to the floor. hideShadows while the magnet is holding it.
	_shadow_card("drop_shadow", Vector2(3.2, 3.2), "res://assets/neighborhoods/toontown_central/props/drop_shadow.png", Color(0.0, 0.0, 0.0, 0.5), goon)


func _shadow_card(card_name: String, size: Vector2, texture_path: String, tint: Color = Color(1.0, 1.0, 1.0, 0.3), parent: Node = null) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	card.name = card_name
	if size != Vector2.ZERO:
		var quad := QuadMesh.new()
		quad.orientation = PlaneMesh.FACE_Z
		quad.size = size
		card.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	paint.albedo_color = tint
	var tex := load(texture_path) as Texture2D
	if tex != null:
		paint.albedo_texture = tex
	card.material_override = paint
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var host: Node = parent if parent != null else _root
	if size == Vector2.ZERO:
		card.mesh = ImmediateMesh.new()
	host.add_child(card)
	return card


func _stun_goon(index: int) -> void:
	if index < 0 or index >= _goons.size():
		return
	_release_goon_door(index)
	_goons[index]["door_held"] = false
	_goons[index]["phase"] = "collapse"
	_goons[index]["limp"] = true
	_goons[index]["clip_t"] = 0.0
	_sfx("res://assets/cog_hq/audio/CHQ_GOON_hunker_down.ogg")


func _release_goon_door(index: int) -> void:
	if index < 0 or index >= _goons.size():
		return
	if not bool(_goons[index].get("door_held", false)):
		return
	_goons[index]["door_held"] = false
	_hold_cfo_door(String(_goons[index].get("door", "")), false)


func _door_out(door_name: String) -> Vector3:
	var cfo := _root.get_node_or_null("CFO") as Node3D if _root != null else null
	var hinge := cfo.find_child(door_name, true, false) as Node3D if cfo != null else null
	var out := Vector3.ZERO
	if hinge != null:
		out = hinge.global_transform.basis.x
		if door_name == "DoorRear":
			out = -out
	if out.length_squared() < 0.01:
		out = _right if door_name == "DoorFront" else -_right
	out.y = 0.0
	if out.length_squared() < 0.01:
		out = Vector3(0.0, 0.0, -1.0)
	return out.normalized()


func _hold_cfo_door(door_name: String, opening: bool) -> void:
	if door_name == "" or _root == null:
		return
	var cfo := _root.get_node_or_null("CFO") as Node3D
	if cfo == null:
		return
	var hinge := cfo.find_child(door_name, true, false) as Node3D
	if hinge == null:
		return
	if not _cfo_doors.has(door_name):
		_cfo_doors[door_name] = {"closed": hinge.quaternion, "count": 0}
	var row: Dictionary = _cfo_doors[door_name]
	var count := maxi(int(row.get("count", 0)) + (1 if opening else -1), 0)
	row["count"] = count
	_cfo_doors[door_name] = row
	hinge.quaternion = Quaternion.IDENTITY if count > 0 else (row["closed"] as Quaternion)


func _yaw_goon(node: Node3D, face: Vector3) -> void:
	# initGoon turns actorGeom 180 so the face leads panda +Y. Yaw around local Z,
	# which the vault turns into world up. look_at would drop that conversion.
	var flat := _panda_dir(node.global_position, face)
	var heading := atan2(-flat.x, flat.y) + PI
	var size := node.scale
	node.rotation = Vector3(0.0, 0.0, heading)
	node.scale = size


func _pose_battle_goon(node: Node3D, goon: Dictionary) -> void:
	var phase := String(goon.get("phase", "walk"))
	var clip := "walk"
	var time := 0.0
	var looping := true
	var rate := 1.0
	var scale := maxf(float(goon.get("scale", 1.0)), 0.2)
	var speed := float(goon.get("speed", 4.0))
	if phase == "collapse" or phase == "hold" or ((phase == "fly" or phase == "free") and bool(goon.get("limp", false))):
		# getAnim pose('collapse', 48). The last frame of the clip.
		clip = "collapse"
		time = float(goon.get("clip_t", 0.0)) if phase == "collapse" else 60.0
		looping = false
	elif phase == "recovery":
		clip = "recovery"
		time = float(goon.get("clip_t", 0.0))
		looping = false
	else:
		time = float(goon.get("clip_t", 0.0))
		rate = 4.0 if bool(goon.get("carried", false)) else speed / (2.8 * scale)
	if phase == "attack" or phase == "free":
		time = 0.0
	elif phase == "walk" or phase == "emerge" or phase == "fly":
		goon["clip_t"] = time + get_process_delta_time() * rate
	_goon_look.pose(node, clip, time, looping)


## makeTreasure picks its look from the goon's strength.
func _treasure_scene(heal: int, style: int) -> String:
	if heal >= 12:
		return ["res://assets/neighborhoods/the_burrrgh/props/snowflake_treasure.glb",
			"res://assets/neighborhoods/donalds_dreamland/props/zzz_treasure.glb"][style % 2]
	if heal >= 10:
		return ["res://assets/neighborhoods/donalds_dock/props/starfish_treasure.glb",
			"res://assets/neighborhoods/daisy_gardens/props/flower_treasure.glb",
			"res://assets/neighborhoods/minnies_melodyland/props/music_treasure.glb"][style % 3]
	return "res://assets/neighborhoods/toontown_central/props/icecream.glb"


func _hit_noise(impact: float, minimum: float) -> void:
	if impact >= minimum:
		_sfx("res://assets/cog_hq/audio/AA_drop_safe_miss.ogg")
	else:
		_sfx("res://assets/cog_hq/audio/AA_drop_sandbag.ogg")


func _pose_lesson_goon(goon: Node3D, clip: String, delta: float) -> void:
	if clip != _goon_clip:
		_goon_clip = clip
		_goon_time = 1.0 if clip == "collapse" else 0.0
	_goon_look.pose(goon, clip, _goon_time, clip == "walk")
	if clip != "collapse":
		_goon_time += delta


func _lesson_line(at: float, text: String, cog: bool) -> void:
	if _clock < at or _lesson_said.has(at):
		return
	_lesson_said[at] = true
	if _boss != null:
		_boss.call("cfo_intro_line", text, cog)
