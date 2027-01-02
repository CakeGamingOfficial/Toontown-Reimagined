extends Node

## The four department bosses. State order, health, and rewards follow
## DistributedSellbotBoss, DistributedCashbotBoss, DistributedLawbotBoss, and
## DistributedBossbotBoss. Cog rounds use the toon's gags. The signature round
## uses that boss's damage rule.

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _GATE := preload("res://scenes/cog_hq/boss_gate.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _SUMMARY := preload("res://scenes/battle/run_summary.gd")

const _ROOMS := {
	"sellbot_vp.tscn": {"title": "Senior V.P.", "dept": 3, "letter": "s", "zone": 11000, "lobby": "res://scenes/cog_hq/sellbot_lobby.tscn", "max_hp": 100, "kind": "vp"},
	"cashbot_cfo.tscn": {"title": "Chief Financial Officer", "dept": 2, "letter": "m", "zone": 12000, "lobby": "res://scenes/cog_hq/cashbot_lobby.tscn", "max_hp": 500, "kind": "cfo"},
	"lawbot_cj.tscn": {"title": "Chief Justice", "dept": 1, "letter": "l", "zone": 13000, "lobby": "res://scenes/cog_hq/lawbot_lobby.tscn", "max_hp": 2700, "kind": "cj"},
	"bossbot_ceo.tscn": {"title": "Chief Executive Officer", "dept": 0, "letter": "c", "zone": 10000, "lobby": "res://scenes/cog_hq/bossbot_lobby.tscn", "max_hp": 500, "kind": "ceo"},
	"protobot_crd.tscn": {"title": "Chief Research Director", "dept": 4, "letter": "p", "zone": 14500, "lobby": "res://scenes/cog_hq/protobot_lobby.tscn", "max_hp": 600, "kind": "crd"},
}
const _SUITS := {
	"s": [["cc", "Cold Caller"], ["tm", "Telemarketer"], ["nd", "Name Dropper"], ["gh", "Glad Hander"]],
	"m": [["sc", "Short Change"], ["pp", "Penny Pincher"], ["tw", "Tightwad"], ["bc", "Bean Counter"]],
	"l": [["bf", "Bottom Feeder"], ["b", "Bloodsucker"], ["dt", "Double Talker"], ["ac", "Ambulance Chaser"]],
	"c": [["f", "Flunky"], ["p", "Pencil Pusher"], ["ym", "Yesman"], ["mm", "Micromanager"]],
}
# LawbotBossDifficultySettings: ammo, gavels, lawyers, toon-up, juror weight, juror offset.
const _CJ: Array = [
	[38, 4, 8, 1, 0, 0], [36, 5, 8, 1, 0, 0], [34, 5, 8, 1, 0, 0],
	[32, 6, 8, 2, 0, 0], [30, 6, 8, 2, 0, 0], [28, 7, 8, 3, 0, 0],
	[26, 7, 9, 3, 1, 1], [24, 8, 9, 4, 1, 1], [22, 8, 10, 4, 1, 0],
]

## Rounds that nobody starts ahead of the others.
## The C.R.D.'s two battles: the middle of each, and the machine tube its Cogs
## walk out of. Side A is on the left as the group faces him.
const _CRD_CELLS: Array[Vector3] = [Vector3(-27, 0.1, 24), Vector3(27, 0.1, 24)]
const _CRD_SECOND := 6
const _CRD_TUBES: Array[Vector3] = [Vector3(-57, 0.1, 6.5), Vector3(57, 0.1, 6.5)]
const _SKIP_BUTTON := preload("res://scenes/gui/skip_button.gd")
const _TOGETHER: PackedStringArray = ["cogs", "skele", "cogs2", "pies", "cranes", "cannons", "evidence", "banquet", "seltzer"]

var _kind := ""
var _dept := 0
var _letter := ""
var _zone := 0
var _lobby := ""
var _boss_name := ""
var _max_hp := 1
var _hp := 0
var _phase := ""
var _vp_teams: Array = []
var _waiting_for := ""
var _released := 0
var _ready_send := 0.0
var _claim_wait := 0.0
var _laff_wait := 0.0
var _sim: RefCounted
var _serve_field := -1.0
var _opened := 0
var _phase_seen := 0
var _over := false
var _vp_counted := false
var _cogs: Array[Dictionary] = []
var _picked := 0
var _clock := 0.0
var _cool := 0.0
var _stun := 0.0
var _dizzy := 0.0
var _marker := 0.0
var _shots := 0
var _toon_jurors := 0
## Only the ones that this player's own cannon seated.
var _own_jurors := 0
var _cj_won := false
var _ceo_won := false
var _cj_hit_seq := 0
var _court_left := -1.0
var _sabotage: Node
var _review: Node
var _broken := 0
var _ceo_seq := 0
var _ceo_live := false
var _ceo_event := -1
var _ceo_snap: Dictionary = {}
var _ceo_rank_send := 0.0
var _ceo_do_id := 0
var _serve_seq := 0
var _serve_clock: TextureRect
var _serve_count: Label
var _serve_shown := -1
var _weight := 1
var _ammo := 0
var _ammo_max := 0
var _lawyers: Array[float] = []
var _bonus_wait := 0.0
var _bonus := 0.0
var _gavel := 0.0
var _diner_rows: Array[Dictionary] = []
var _hungry := 0
var _serve_left := 300.0
var _ceo_exp_before: Dictionary = {}
var _ceo_chat := false
var _cfo_chat := false
var _holding := false
var _note := ""
var _note_left := 0.0
var _layer: CanvasLayer
var _skip_button: Button
var _skip_scene := ""
var _skip_call: Callable
var _skip_voted := false
var _skip_send := 0.0
var _title: Label
var _body: Label
var _bar: ProgressBar
var _row: VBoxContainer
var _fight_id := 0
var _fight_seen := false
var _battle_slug := ""
var _battle_round := 1
var _suits: Node3D
var _cog_tags: Nametags
var _plates: Array[int] = []
var _stuffed: Array[bool] = []
var _diner_level := 11
var _party_size := 0
var _rounds: Node
var _show: Node
var _caged: Dictionary = {}
var _vp_ending := false
var _suit_promoted := false
var _net_front := false
var _net_rear := false
var _strafe_side := -1
var _vp_seq := 0
var _pies_left := 0
var _stored := 0
var _recover_rate := 0.0
var _recover_at := 0.0
var _hits := 0
var _vp_dizzy := false
## He is still down after a stun or a swat, and has to stand up to do anything else.
var _vp_low := false
var _near := false
var _attack_wait := 0.0
var _strafe_wait := 0.0
var _battle_at := 0.0
var _attack_open := 0.0
var _strafe_open := 0.0
var _pending := ""
var _event: Dictionary = {}
## Which safe the C.F.O. is wearing. Minus one is a bare head.
var _helmet := -1
var _cfo_bye := 0
var _cfo_seq := -1
var _cfo_hits := -1
var _cfo_event := -1
var _cfo_live := false
var _cfo_hit_seq := 0
var _epi_pages: PackedStringArray = PackedStringArray()
var _cfo_reward_lines: PackedStringArray = PackedStringArray()
var _cfo_exp_before: Dictionary = {}
# The new suit level is shown after the victory screen.
var _promoted_now := false
var _cj_reward_lines: PackedStringArray = PackedStringArray()
var _cj_exp_before: Dictionary = {}
var _cj_chat_bonus := -2
var _cj_hold := false
## The other half's battle, while this Toon waits for it to end.
var _side_slug := ""
var _epi_at := 0
var _dancing := false
var _dance_heading := 0.0
var _epi_danced := false
var _epi_fired := false
var _round_line := ""


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	if not _ROOMS.has(host.scene_file_path.get_file()) or host.get_node_or_null("DeptBoss") != null:
		return
	var node := (load("res://scenes/cog_hq/dept_boss.gd") as GDScript).new() as Node
	node.name = "DeptBoss"
	host.add_child(node)


static func arrival(host: Node) -> Dictionary:
	var spawn := host.find_child("BossSpawn", true, false) as Node3D
	if spawn == null:
		return {"point": Vector3(0, 1, 6), "heading": 180.0}
	var forward := -spawn.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3(0, 0, 1)
	return {"point": spawn.global_position, "heading": rad_to_deg(atan2(-forward.x, -forward.z))}


func _ready() -> void:
	var host := get_parent()
	var info: Dictionary = _ROOMS.get(host.scene_file_path.get_file(), {})
	_kind = String(info.get("kind", ""))
	_dept = int(info.get("dept", 0))
	_letter = String(info.get("letter", ""))
	_zone = int(info.get("zone", 0))
	_lobby = String(info.get("lobby", ""))
	_boss_name = String(info.get("title", "Boss"))
	_SUMMARY.start(_boss_name)
	_max_hp = int(info.get("max_hp", 1))
	_hp = 0 if _kind != "cj" else 1350
	_mark_spawn(host)
	_suits = Node3D.new()
	_suits.name = "BossSuits"
	host.add_child(_suits)
	_prepare_cog_tags()
	if host.get_node_or_null("StreetFight") == null:
		var battle: Node = load("res://scenes/battle/street_fight.gd").new()
		battle.name = "StreetFight"
		host.add_child(battle)
	_build_hud()
	_rounds = load("res://scenes/cog_hq/boss_rounds.gd").new()
	_rounds.name = "BossRounds"
	add_child(_rounds)
	if _kind == "vp":
		_show = load("res://scenes/cog_hq/vp_show.gd").new()
		_show.name = "VpShow"
		add_child(_show)
		_show.call("bind", self)
	elif _kind == "crd":
		_show = load("res://scenes/cog_hq/crd_show.gd").new()
		_show.name = "CrdShow"
		add_child(_show)
		_show.call("bind", self)
		_show.call("play", "ride")
	_go("intro")


## A boss splits the group into two battles. The end card counts both of them.
func _keep_score() -> void:
	for round_number: int in [1, 2, 3]:
		for side: String in ["a", "b"]:
			var slug := _group_slug("boss_%s_%d_%s" % [_kind, round_number, side])
			var rows: Array = ToonNet.latest("fights:%d:%s" % [ToonNet.district_id(), slug]).get("rows", [])
			_SUMMARY.take(rows)


func _process(delta: float) -> void:
	if _cog_tags != null:
		_cog_tags.camera = get_viewport().get_camera_3d()
		_cog_tags.place()
	_keep_score()
	_join_group(delta)
	_follow_skip(delta)
	_follow_phase()
	_keep_toon_camera()
	if _over:
		_after_crd()
		return
	if _waiting_for != "":
		_wait_for_group(delta)
		return
	_open_for_group()
	_watch_laff(delta)
	if _kind == "ceo":
		_share_ceo_rank(delta)
	if _fight_id == 0 and _kind == "vp" and (_phase == "cogs" or _phase == "skele"):
		_claim_vp_fight()
	if _cj_hold:
		if _kind == "cj":
			_sync_cj_chat()
		elif _kind == "ceo":
			_sync_ceo_chat()
		elif _kind == "cfo":
			_sync_cfo_chat()
		var battling := _phase == "cogs" or _phase == "cogs2" or _phase == "skele"
		if battling and _partner_running():
			_watch_other_side()
			return
		_cj_hold = false
		if _side_slug != "":
			_side_slug = ""
			_close_battle()
		if battling:
			_advance_from_cogs()
		return
	if _fight_id == 0 and _kind == "cj" and _phase == "cogs":
		_claim_cj_fight()
	if _fight_id == 0 and _kind == "cfo" and _phase == "cogs" and ToonNet.networked():
		_claim_side_fight("cfo", 1, "")
	if _fight_id == 0 and _kind == "ceo" and (_phase == "cogs" or _phase == "cogs2"):
		_claim_ceo_fight()
	if _fight_id == 0 and _kind == "crd" and (_phase == "cogs" or _phase == "cogs2") and ToonNet.networked():
		_claim_side_fight("crd", 2 if _phase == "cogs2" else 1, "battle")
	if _kind == "cj":
		_sync_cj_chat()
	if _kind == "ceo":
		_sync_ceo_chat()
	if _kind == "cfo":
		_sync_cfo_chat()
	if _fight_id != 0:
		_watch_fight()
		return
	if _phase == "sabotage" or _phase == "review":
		return
	_clock += delta
	_cool = maxf(_cool - delta, 0.0)
	_stun = maxf(_stun - delta, 0.0)
	if _phase == "cranes":
		if not ToonNet.networked():
			_cfo_sim().call("tick", delta, [ToonNet.peer_id()])
		_follow_cfo()
	else:
		_dizzy = maxf(_dizzy - delta, 0.0)
	_bonus = maxf(_bonus - delta, 0.0)
	_note_left = maxf(_note_left - delta, 0.0)
	_marker += delta
	if _over:
		return
	if _phase == "pies" or _phase == "cranes" or _phase == "cannons" or _phase == "evidence" or _phase == "banquet" or _phase == "seltzer":
		if _kind == "cj" and _phase == "evidence" and ToonNet.networked():
			_follow_cj()
		elif _kind == "ceo" and _phase == "seltzer":
			if not ToonNet.networked():
				_ceo_sim().call("tick", delta, [ToonNet.peer_id()])
			_follow_ceo()
		return


func _mark_spawn(host: Node) -> void:
	var marker := host.find_child("elevator", true, false) as Node3D
	if marker == null:
		marker = host.find_child("elevator_origin", true, false) as Node3D
	var spawn := Marker3D.new()
	spawn.name = "BossSpawn"
	host.add_child(spawn)
	if marker == null:
		spawn.position = Vector3(0, 1, 8)
		return
	var forward := marker.global_transform.basis.y
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = Vector3(0, 0, 1)
	spawn.global_position = marker.global_position + forward.normalized() * 6.0 + Vector3(0, 0.5, 0)


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 30
	add_child(_layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(420, 0)
	_layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_title = Label.new()
	box.add_child(_title)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(380, 18)
	_bar.show_percentage = false
	box.add_child(_bar)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(380, 72)
	box.add_child(_body)
	_row = VBoxContainer.new()
	box.add_child(_row)
	ToonGui.style_label(_title, Color(0.15, 0.1, 0.25), 22, Color(0, 0, 0, 0), 0)
	ToonGui.style_label(_body, Color(0.1, 0.1, 0.12), 16, Color(0, 0, 0, 0), 0)
	# The original shows no boss panel. Keep only the buttons row, which holds
	# Skip during cutscenes. The title, bar and text stay hidden but still
	# exist, since the rest of the fight writes to them.
	_title.visible = false
	_bar.visible = false
	_body.visible = false
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.custom_minimum_size = Vector2(0, 0)
	# Bottom-right corner, growing up and to the left from there.
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -24.0
	panel.offset_bottom = -24.0
	_row.alignment = BoxContainer.ALIGNMENT_END


## The group starts a round together. The server says when everyone is ready.
func _go(the_phase: String) -> void:
	# The C.R.D. opens the doors once the whole car is there.
	var together := _TOGETHER.has(the_phase) or (_kind == "crd" and (the_phase == "intro" or the_phase == "sabotage" or the_phase == "review"))
	if not ToonNet.networked() or not together:
		_waiting_for = ""
		_enter(the_phase)
		return
	if _waiting_for == the_phase:
		return
	_waiting_for = the_phase
	_ready_send = 0.0
	_clear_row()
	_wait_for_group(0.0)


func _wait_for_group(delta: float) -> void:
	var state := _TRIPS.boss_channel("boss")
	var number := int(state.get("n", 0))
	if String(state.get("phase", "")) == _waiting_for and number != _released:
		_released = number
		var the_phase := _waiting_for
		_waiting_for = ""
		_enter(the_phase)
		return
	_ready_send -= delta
	if _ready_send > 0.0:
		return
	_ready_send = 1.0
	_TRIPS.send("ready", {"phase": _waiting_for, "seen": _released})
	var riders: Array = _TRIPS.mine().get("riders", [])
	if maxi(_TRIPS.boss_peers().size(), riders.size()) > 1 and _row.get_child_count() == 0:
		var note := Label.new()
		note.text = "Waiting for other players..."
		ToonGui.style_label(note, Color.WHITE, 18, Color(0.15, 0.05, 0.2), 4)
		_row.add_child(note)


## Until the server has this Toon in the room, it keeps asking.
func _join_group(delta: float) -> void:
	if not ToonNet.networked() or (_TRIPS.boss_channel("boss").get("peers", []) as Array).has(ToonNet.peer_id()):
		return
	_claim_wait -= delta
	if _claim_wait <= 0.0:
		_claim_wait = 1.0
		_TRIPS.claim()


func _enter(the_phase: String) -> void:
	# The introduction leaves him standing in the vault for the cog battle.
	var keep_cfo := _kind == "cfo" and _phase == "intro" and the_phase == "cogs"
	if _rounds != null and keep_cfo:
		_rounds.call("finish_cfo_intro")
	elif _rounds != null:
		_rounds.call("shutdown")
	_end_sabotage()
	_phase = the_phase
	_clock = 0.0
	_holding = false
	if _serve_clock != null:
		_paint_serve_clock()
	if _layer != null:
		_layer.visible = true
	_clear_row()
	# A leftover cog battle keeps aiming the camera over the roll and the pie round.
	if the_phase != "cogs" and the_phase != "cogs2" and the_phase != "skele":
		_close_battle()
	if the_phase == "intro":
		_intro()
	elif the_phase == "sabotage":
		_start_sabotage()
	elif the_phase == "review":
		_start_review()
	elif the_phase == "cogs" or the_phase == "cogs2" or the_phase == "skele":
		if the_phase == "cogs":
			_vp_teams.clear()
		_start_cogs(the_phase == "cogs2", the_phase == "skele")
	elif the_phase == "roll" or the_phase == "prepare2" or the_phase == "prepare3":
		_start_show(the_phase)
	elif the_phase == "pies":
		_start_pies()
	elif the_phase == "lesson":
		_start_lesson()
	elif the_phase == "cranes":
		_start_cranes()
	elif the_phase == "cannons":
		_start_cannons()
	elif the_phase == "evidence":
		_start_evidence()
	elif the_phase == "banquet":
		_start_banquet()
	elif the_phase == "seltzer":
		_start_seltzer()
	elif the_phase == "reward":
		_start_reward()
	_paint_bar()
	_paint_serve_clock()


func _intro() -> void:
	_title.text = _boss_name
	if (_kind == "vp" or _kind == "crd") and _show != null:
		_body.text = ""
		_show.call("play", "intro")
		_offer_skip("intro", _skip_show)
		return
	if _kind == "cfo":
		_rounds.call("start_cfo_intro", self)
		_offer_skip("intro", _skip_cfo_intro)
		return
	if _kind == "cj":
		_body.text = ""
		_rounds.call("start_cj_intro", self)
		_offer_skip("intro", _skip_cj_intro)
		return
	if _kind == "ceo":
		_body.text = ""
		_rounds.call("start_ceo_intro", self)
		_offer_skip("intro", _skip_ceo_intro)
		return
	_body.text = _intro_line()
	_button("Continue", _after_intro)


func _intro_line() -> String:
	if _kind == "vp":
		return "The Senior V.P. is in. Defeat his cogs, then his skelecogs. Get pies from the cage. A pie in the open doors stuns him. While he is stunned, each pie on his body does 1. He falls at 100, then one more pie on his body ends it."
	if _kind == "cfo":
		return "The Chief Financial Officer is in the vault. Defeat his cogs, then use the cranes. The first safe becomes his helmet. Knock it off, drop a goon to dizzy him, then safes do up to 50. He falls at 500."
	if _kind == "cj":
		return "The Chief Justice is seated. Fire yourself into the jury chairs, then throw evidence onto the defense pan. The scale starts at 1350 and needs 2700."
	return "The Chief Executive Officer is at the banquet. Carry food from the belt to a hungry cog, fight whoever is still standing, then charge the seltzer. He falls at 500."


func _after_intro() -> void:
	_go("cogs")


func _start_show(the_phase: String) -> void:
	_title.text = _boss_name
	if _show == null:
		return
	if the_phase == "roll":
		_show.call("play", "roll")
		return
	var lines := PackedStringArray()
	if the_phase == "prepare2":
		lines = PackedStringArray([
			"Look out, he's trying to get away!",
			"Help me, everyone--get up here and stop him!",
		])
	else:
		lines = PackedStringArray([
			"Hooray, I'm almost free!",
			"Now you need to attack the V.P. Cog directly.",
			"I've got a whole bunch of pies you can use!",
			"Jump up and touch the bottom of my cage and I'll give you some pies.",
			Keybinds.words("Press the Delete key to throw pies once you've got them!"),
		])
	_show.call("pages", the_phase, lines)
	_button("Continue", _next_show)


## Puts up the Skip Cutscene button. The scene is the phase it plays in.
func _offer_skip(scene: String, the_call: Callable) -> void:
	_close_skip()
	_skip_scene = scene
	_skip_call = the_call
	_skip_voted = false
	_skip_button = _SKIP_BUTTON.new()
	_layer.add_child(_skip_button)
	_skip_button.pressed.connect(_press_skip)


## Alone it skips right away. In a group it is one vote.
func _press_skip() -> void:
	if _skip_scene == "" or _skip_voted:
		return
	if _group_size() < 2:
		_do_skip()
		return
	_skip_voted = true
	_skip_send = 0.0
	_follow_skip(0.0)


func _do_skip() -> void:
	var the_call := _skip_call
	_close_skip()
	the_call.call()


func _close_skip() -> void:
	_skip_scene = ""
	if is_instance_valid(_skip_button):
		_skip_button.queue_free()
	_skip_button = null


func _group_size() -> int:
	if not ToonNet.networked():
		return 1
	var riders: Array = _TRIPS.mine().get("riders", [])
	return maxi(maxi(_TRIPS.boss_peers().size(), riders.size()), int(_TRIPS.boss_channel("boss").get("group", 1)))


## Keeps the vote going, and skips for everyone once more than half the group wants to.
func _follow_skip(delta: float) -> void:
	if _skip_scene == "":
		return
	if _over or _phase != _skip_scene or _waiting_for != "":
		# This Toon saw it to the end. That counts for a slower one who wants to skip.
		if ToonNet.networked():
			_TRIPS.send("skip", {"scene": _skip_scene, "done": true})
		_close_skip()
		return
	if not ToonNet.networked():
		return
	var room := _TRIPS.boss_channel("boss")
	if (room.get("skipped", []) as Array).has(_skip_scene):
		_do_skip()
		return
	var votes: Dictionary = (room.get("skips", {}) as Dictionary).get(_skip_scene, {})
	if _skip_voted and not votes.has(ToonNet.peer_id()):
		# Asked again each second, in case the room had not heard of this Toon yet.
		_skip_send -= delta
		if _skip_send <= 0.0:
			_skip_send = 1.0
			_TRIPS.send("skip", {"scene": _skip_scene})
	@warning_ignore("integer_division")
	var needed := _group_size() / 2 + 1
	if is_instance_valid(_skip_button):
		var count := votes.size() if votes.values().has(true) else 0
		_skip_button.call("show_votes", maxi(count, 1 if _skip_voted else 0), needed, _skip_voted)


func _skip_show() -> void:
	if _show != null:
		_show.call("skip")


func _next_show() -> void:
	if _show != null:
		_show.call("next_page")


func show_pages() -> void:
	_clear_row()
	_button("Continue", _next_show)


func show_finished(which: String) -> void:
	if which == "intro":
		_go("cogs")
	elif which == "roll":
		_go("prepare2")
	elif which == "prepare2":
		_go("skele")
	elif which == "prepare3":
		_go("pies")
	elif which == "victory":
		_go("reward")


## Ninety seconds to break the machines. Each one broken takes Cogs out of the next battle.
func _start_sabotage() -> void:
	_title.text = "Sabotage"
	_broken = 0
	if _show != null:
		_show.call("music", "battle2")
	_sabotage = load("res://scenes/cog_hq/crd_sabotage.gd").new()
	_sabotage.name = "CrdSabotage"
	add_child(_sabotage)
	_sabotage.call("start", self)


func sabotage_finished() -> void:
	_go("cogs2")


func _end_sabotage() -> void:
	if _sabotage != null and is_instance_valid(_sabotage):
		_broken = int(_sabotage.call("broken"))
		_sabotage.call("shutdown")
	_sabotage = null
	if _review != null and is_instance_valid(_review):
		_review.call("shutdown")
	_review = null


## The boss itself: match its shield with the paint taps, then throw anything.
func _start_review() -> void:
	_title.text = "Peer Review"
	if _show != null:
		_show.call("music", "battle3")
	_review = load("res://scenes/cog_hq/crd_review.gd").new()
	_review.name = "CrdReview"
	add_child(_review)
	_review.call("start", self)


func review_finished() -> void:
	_go("reward")


func set_line(text: String) -> void:
	if _body != null:
		_body.text = text


func hold_caged_toon() -> Dictionary:
	if _caged.is_empty():
		_caged = _REWARDS.hold_vp_sos(_sellbot_rentals(), _gift())
	return _caged


func promotion_waiting() -> bool:
	return DisguisePage.ready_for_promotion(_dept)


func promotion_note() -> String:
	return DisguisePage.vp_thanks(_dept)


## MovieToonVictory after the fall. The cog fights already stored the points.
func play_gag_reward(loadout: ToonLoadout, before: Dictionary, earned: Dictionary, toon_name: String = "", grant := true) -> void:
	if _layer == null or loadout == null:
		return
	var panel := RewardPanel.new()
	panel.name = "VpReward"
	panel.z_index = 40
	panel.empty_hold = 4.5
	_layer.add_child(panel)
	# Only this Toon's own card has its ToonTasks. The others come with a name.
	var quests: Array = []
	if toon_name == "" and _journal() != null:
		if _kind == "vp":
			_count_vp()
		quests = _journal().victory_rows()
	if toon_name == "":
		toon_name = "Toon"
		var host := get_parent()
		var body := host.get_node_or_null("Player") if host != null else null
		if body != null:
			for child in body.get_children():
				if child is ToonActor:
					toon_name = child.name
					break
	await panel.present(toon_name, loadout, before, earned, "", true, quests, not grant)
	if is_instance_valid(panel):
		panel.queue_free()


func place_vp(along: float) -> void:
	if _show != null:
		_show.call("place_damage", along)


func vp_ending() -> bool:
	return _vp_ending


func _start_cogs(hard: bool, skeleton: bool = false) -> void:
	if _kind == "cj" and _rounds != null:
		_rounds.call("settle_cj_court")
	if _kind == "cj":
		_cj_hold = false
		_remember_cj_exp()
		if not ToonNet.networked() and _open_cj_sides():
			return
		if ToonNet.networked():
			_title.text = "Battle One"
			_body.text = "The Chief Justice's cogs."
			return
	if _kind == "ceo":
		_cj_hold = false
		if not hard:
			_remember_ceo_exp()
		if not ToonNet.networked() and _open_ceo_sides(hard):
			return
		if ToonNet.networked():
			_title.text = "Battle Three" if hard else "Battle One"
			_body.text = "The diners who are still standing." if hard else "The waiters."
			return
	if _kind == "crd":
		_title.text = "Battle Two" if hard else "Battle One"
		_body.text = "The C.R.D.'s second batch." if hard else "The C.R.D.'s Protobots."
		_cj_hold = false
		if not hard:
			_remember_ceo_exp()
		if _show != null:
			_show.call("music", "battle")
		if not ToonNet.networked():
			_open_crd_sides(hard)
		return
	if _kind == "cfo" and _rounds != null:
		_rounds.call("play_music", "battle")
		_remember_cfo_exp()
		_cj_hold = false
		if ToonNet.networked():
			return
	# BattleOne / BattleTwo are DistributedBattleFinal fights. The V.P. builds
	# two floors and splits the Toons. A side with nobody folds into reserves.
	if _kind == "vp":
		if _show != null:
			_show.call("park_for_battle", 2 if skeleton else 1)
			var alone := _boss_peers().size() < 2
			var cage := (3 if alone else 2) if skeleton else (1 if alone else 0)
			_show.call("seat_cage", cage)
		if not ToonNet.networked() and _open_vp_sides(skeleton):
			return
		if ToonNet.networked():
			_title.text = "Battle Two" if skeleton else "Battle One"
			_body.text = "The V.P.'s skelecogs." if skeleton else "The V.P.'s cogs."
			return
	var plan := _battle_plan(hard, skeleton)
	_title.text = String(plan.get("title", "Battle"))
	_body.text = String(plan.get("blurb", "The cogs are ready."))
	if _open_battle(plan.get("active", []), plan.get("reserves", []), int(plan.get("round", 1))):
		return
	_cogs.clear()
	_picked = 0
	for item in plan.get("active", []):
		if item is Dictionary:
			_cogs.append(item)
	_paint_cogs()


func _paint_cogs() -> void:
	_clear_row()
	for index in _cogs.size():
		var cog := _cogs[index]
		var alive := int(cog["hp"]) > 0
		var cog_name := String(cog["name"])
		if bool(cog["skeleton"]):
			cog_name = "Skelecog %s" % cog_name
		var text := "%s  %d/%d" % [cog_name, int(cog["hp"]), int(cog["max"])]
		if not alive:
			text = "%s defeated" % cog_name
		var pick := _button(text, _select_cog.bind(index))
		pick.disabled = not alive
	var loadout := _loadout()
	if loadout == null:
		return
	for track in ToonLoadout.TRACK_COUNT:
		if not loadout.track_open(track):
			continue
		for level in ToonLoadout.LEVEL_COUNT:
			if loadout.count_of(track, level) <= 0:
				continue
			var gag := loadout.gag_name(track, level)
			var damage := ToonLoadout.gag_damage(track, level, loadout.experience_of(track), loadout.is_organic(track, level))
			_button("%s x%d  (%d)" % [gag, loadout.count_of(track, level), damage], _use_gag.bind(track, level))


func _select_cog(index: int) -> void:
	_picked = index
	_body.text = "Aiming at %s." % String(_cogs[index]["name"])


func _use_gag(track: int, level: int) -> void:
	if _phase != "cogs" and _phase != "cogs2" and _phase != "skele":
		return
	var loadout := _loadout()
	if loadout == null or not loadout.spend_gag(track, level):
		return
	var damage := ToonLoadout.gag_damage(track, level, loadout.experience_of(track), loadout.is_organic(track, level))
	if track == ToonLoadout.TOON_UP:
		loadout.gain_hp(damage)
		_body.text = "You healed %d laff." % damage
	else:
		var group := ToonLoadout.affects_group(track, level)
		for index in _cogs.size():
			if not group and index != _picked:
				continue
			_hit_cog(index, damage, track, level, loadout)
	loadout.save()
	if _living() == 0:
		_advance_from_cogs()
		return
	_cog_swing()
	if _over:
		return
	_paint_cogs()


func _hit_cog(index: int, damage: int, track: int, level: int, loadout: ToonLoadout) -> void:
	var cog := _cogs[index]
	if int(cog["hp"]) <= 0:
		return
	cog["hp"] = int(cog["hp"]) - damage
	if int(cog["hp"]) <= 0 and not bool(cog["noted"]):
		cog["noted"] = true
		var journal := _journal()
		if journal != null:
			journal.note_cog_defeat(String(cog["code"]), _zone, _letter, int(cog["level"]), bool(cog["skeleton"]), 0, false)
		var gained := (level + 1) * 2
		loadout.add_experience(track, gained)
		if journal != null:
			var paid: Array = [0, 0, 0, 0, 0, 0, 0]
			paid[track] = gained
			journal.note_exp(paid, _zone)
	_cogs[index] = cog


func _cog_swing() -> void:
	var total := 0
	for cog in _cogs:
		if int(cog["hp"]) <= 0:
			continue
		total += int(cog["level"]) + 1
	if total > 0:
		_hurt(total)
		_body.text = "The cogs hit back for %d." % total


func _living() -> int:
	var count := 0
	for cog in _cogs:
		if int(cog["hp"]) > 0:
			count += 1
	return count


func _advance_from_cogs() -> void:
	if _phase == "cogs2":
		_go("review" if _kind == "crd" else "seltzer")
		return
	if _phase == "skele":
		_go("prepare3" if _kind == "vp" else "pies")
		return
	if _kind == "vp":
		_go("roll")
	elif _kind == "cfo":
		_go("lesson")
	elif _kind == "cj":
		_go("cannons")
	elif _kind == "crd":
		_go("sabotage")
	else:
		_go("banquet")


func _start_pies() -> void:
	_title.text = "Battle Three"
	_hp = 0
	_stored = 0
	_recover_rate = 0.0
	_recover_at = _clock
	_hits = 0
	_vp_dizzy = false
	_vp_low = false
	_near = false
	_vp_ending = false
	_pies_left = 0
	_attack_wait = 5.0
	_strafe_wait = 9.0
	_battle_at = _clock
	_attack_open = 0.0
	_strafe_open = 0.0
	_strafe_side = -1
	_pending = ""
	_event = {}
	_paint_bar()
	_vp_seq = 0
	if ToonNet.networked():
		ToonNet.vp_begin()
	if _show != null:
		_show.call("pose", "neutral")
		_show.call("music", "battle3")
		_show.call("widen")
		_show.call("release_show")
		_show.call("ready_for_pies")
	_stand_for_pies()
	_rounds.call("start_vp", self)


func _stand_for_pies() -> void:
	# Battle two leaves the Toon on the upper line, facing him. The camera sits
	# behind the Toon, so that spot looks down the ramp instead of into the treads.
	var toon := _avatar()
	if toon == null or not toon.has_method("place_for_battle"):
		return
	var side := arena_side()
	var spot := Vector3(-31.0, 60.0, 18.0) if side == 0 else Vector3(31.0, 60.0, 18.0)
	toon.call("place_for_battle", _panda_world(spot), _heading_between(spot, Vector3(0.0, 60.0, 18.0)))
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		camera.fov = 72.0


func _heading_between(from_panda: Vector3, to_panda: Vector3) -> float:
	var flat := _panda_world(to_panda) - _panda_world(from_panda)
	flat.y = 0.0
	if flat.length_squared() < 0.04:
		return 0.0
	return rad_to_deg(atan2(-flat.x, -flat.z))


func _start_lesson() -> void:
	_title.text = "Battle Three"
	if _rounds != null:
		_rounds.call("play_music", "battle3")
	_rounds.call("start_cfo_lesson", self)
	_offer_skip("lesson", _skip_cfo_lesson)


func finish_cfo_lesson() -> void:
	if _phase != "lesson":
		return
	_clear_row()
	_phase = "cranes"
	_arm_cranes()
	_rounds.call("enable_cranes")


func _skip_cfo_lesson() -> void:
	if _rounds != null:
		_rounds.call("finish_cfo_lesson")
	finish_cfo_lesson()


## Playing alone, this room keeps the boss itself.
func _cfo_sim() -> RefCounted:
	if _sim == null:
		_sim = (load("res://scenes/cog_hq/cfo_district.gd") as GDScript).new()
	return _sim


func _arm_cranes() -> void:
	_title.text = "Battle Three"
	_hp = 0
	_helmet = -1
	_dizzy = 0.0
	_cfo_seq = -1
	_cfo_hits = -1
	_cfo_event = -1
	_cfo_live = false
	if _cfo_hit_seq == 0:
		# The district counts each number once. Coming back into the same fight
		# must not start over from one that it has already seen.
		_cfo_hit_seq = randi_range(1, 40000)
	_paint_bar()
	if ToonNet.networked():
		ToonNet.cfo_begin()
	else:
		_cfo_sim().call("stop")
		_cfo_sim().call("begin")


func _start_cranes() -> void:
	_arm_cranes()
	_rounds.call("start_cranes", self)


func _start_cannons() -> void:
	_title.text = "Cannon Round"
	_shots = 0
	_toon_jurors = 0
	_own_jurors = 0
	_rounds.call("start_cannons", self)


## Where the scale stands when the trial opens. Every Toon juror tips it a little.
func cj_scale_start() -> int:
	return clampi(1350 + (_toon_jurors - 8) * 68, 0, _max_hp)


func _start_evidence() -> void:
	_hp = cj_scale_start()
	var row: Array = _difficulty()
	_ammo_max = int(row[0])
	# Everyone starts empty-handed. The evidence is at the witness stand.
	_ammo = 0
	if _cj_hit_seq == 0:
		# The district counts each number once. Coming back into the same trial
		# must not start over from one that it has already seen.
		_cj_hit_seq = randi_range(1, 40000)
	_weight = 1
	if int(row[4]) != 0:
		# calculateWeightPerToon. Each player's evidence counts the jurors they seated.
		_weight = 1 + maxi(_own_jurors - int(row[5]), 0)
	_lawyers.clear()
	for _lawyer in int(row[2]):
		_lawyers.append(0.0)
	# bonusTimeStarted begins at 0, so the first all-stunned bonus is available immediately.
	_bonus_wait = -60.0
	_bonus = 0.0
	_gavel = 7.0
	_title.text = "Battle Three"
	_paint_bar()
	if ToonNet.networked():
		ToonNet.cj_begin(_hp, _max_hp)
	_rounds.call("start_evidence", self)


func _start_banquet() -> void:
	_title.text = "Battle Two"
	_serve_left = 300.0
	var table := _ceo_table()
	var tables := int(table.get("tables", 1))
	var seats := int(table.get("diners", 4))
	var hungry := float(table.get("hungry", 30))
	var eating := float(table.get("eat", 25))
	_diner_level = int(table.get("level", 11))
	_diner_rows.clear()
	_plates.clear()
	_stuffed.clear()
	for table_index in tables:
		for seat_index in seats:
			# newSuitRandom at level 11 or 12 only ever gives the top two Bossbots.
			# The middle body has no seated animations, in the original either.
			var look := _make_cog("c", _diner_level, randi_range(clampi(_diner_level - 4, 1, 8), 8), false, 0, _diner_rows.size())
			var row := {
				"status": "hungry",
				# Nobody runs out of patience before they are first served.
				"left": hungry,
				"fed": false,
				"hungry": hungry + randf_range(-5.0, 5.0),
				"eat": eating + randf_range(-5.0, 5.0),
				"plates": 0,
				"level": _diner_level,
				"table": table_index,
				"seat": seat_index,
				"lean": 1 if randf() < 0.5 else 0,
				"code": String(look.get("code", "f")),
				"body": String(look.get("body", "c")),
				"cog_name": String(look.get("name", "Cog")),
				"height": float(look.get("height", 4.0)),
			}
			_diner_rows.append(row)
			_plates.append(0)
			_stuffed.append(false)
	_rounds.call("start_banquet", self)


func _start_seltzer() -> void:
	_title.text = "Battle Four"
	_hp = 0
	_paint_bar()
	_ceo_live = false
	_ceo_won = false
	_ceo_event = -1
	_ceo_snap = {}
	# A second visit must not repeat the serials of the first.
	_ceo_seq = randi() % 90000
	var table := _ceo_table()
	var tables := int(table.get("tables", 8))
	var flat_for := int(table.get("flat", 3))
	if ToonNet.networked():
		ToonNet.ceo_begin(tables, flat_for)
	else:
		_ceo_sim().call("stop")
		_ceo_sim().call("begin", tables, flat_for)
	_rounds.call("start_seltzer", self)


func _ceo_sim() -> RefCounted:
	if _sim == null:
		_sim = (load("res://scenes/cog_hq/ceo_district.gd") as GDScript).new()
	return _sim


## The room as the district last had it.
func ceo_state() -> Dictionary:
	return _ceo_snap


func ceo_seat(state: Dictionary) -> void:
	if ToonNet.networked():
		ToonNet.ceo_seat(state)
		return
	var station := String(state.get("station", ""))
	var spot := int(state.get("table", -1)) if station == "bottle" else int(state.get("index", -1))
	_ceo_sim().call("seat", ToonNet.peer_id(), station, spot)


## Everyone needs the same tables, so the room goes by one toon's rank. It is
## settled long before the banquet starts.
func _share_ceo_rank(delta: float) -> void:
	if not ToonNet.networked() or (_phase != "intro" and _phase != "cogs") or not ToonNet.ceo_driving():
		return
	_ceo_rank_send -= delta
	if _ceo_rank_send > 0.0:
		return
	_ceo_rank_send = 2.0
	ToonNet.ceo_field({"rank": _own_ceo_rank(), "do_id": ceo_do_id()})


func ceo_table() -> Dictionary:
	return _ceo_table()


func _own_ceo_rank() -> int:
	return clampi(int(_party_average(0) / 77.0 * 5.0), 0, 4)


func _difficulty() -> Array:
	var level := clampi(int(_party_average(_dept) / 77.0 * float(_CJ.size())), 0, _CJ.size() - 1)
	return _CJ[level]


func _restock_evidence() -> void:
	_ammo = _ammo_max
	_say("You picked up %d evidence." % _ammo)


func _stun_lawyer(index: int) -> void:
	if index < 0 or index >= _lawyers.size():
		return
	_lawyers[index] = 5.0
	_say("Lawyer %d is stunned." % (index + 1))


func _finish_serving() -> void:
	if _serve_left < 0.0:
		return
	_serve_left = -1.0
	if _rounds != null:
		_rounds.call("start_ceo_threat", self)
		return
	_go("cogs2")


func _tick_banquet(delta: float) -> void:
	if ToonNet.networked() and not ToonNet.ceo_driving():
		_serve_left = maxf(_serve_left - delta, 0.0)
		_follow_banquet()
		_paint_serve_clock()
		if _serve_left <= 0.0:
			_finish_serving()
		return
	var order := _TRIPS.boss_channel("ceo-serve")
	var seq := int(order.get("seq", 0))
	if seq != _serve_seq and seq > 0:
		_serve_seq = seq
		_serve(int(order.get("index", -1)))
	_serve_left = maxf(_serve_left - delta, 0.0)
	var hungry_count := 0
	for index in _diner_rows.size():
		var row: Dictionary = _diner_rows[index]
		var status := String(row.get("status", ""))
		if status == "dead":
			_stuffed[index] = true
			continue
		if status == "hungry" and not bool(row.get("fed", false)):
			hungry_count += 1
			continue
		row["left"] = float(row.get("left", 0.0)) - delta
		if status == "hungry" and float(row["left"]) <= 0.0:
			row["status"] = "angry"
			row["plates"] = 0
			_plates[index] = 0
			_say("Cog %d is angry. The streak is gone." % (index + 1))
		elif status == "eating" and float(row["left"]) <= 0.0:
			var eaten := int(row.get("plates", 0)) + 1
			row["plates"] = eaten
			_plates[index] = eaten
			if eaten >= 3:
				row["status"] = "dead"
				_stuffed[index] = true
				_say("Cog %d exploded." % (index + 1))
			else:
				row["status"] = "hungry"
				row["left"] = float(row.get("hungry", 30.0))
		if String(row.get("status", "")) == "hungry" or String(row.get("status", "")) == "angry":
			hungry_count += 1
		_diner_rows[index] = row
	if _serve_left <= 0.0:
		_finish_serving()
		return
	var line := "Hungry cogs: %d." % hungry_count
	if _note_left > 0.0 and _note != "":
		line += "\n" + _note
	_body.text = line
	_paint_serve_clock()


## The courtroom's clock. The cannons run by it, and so does the evidence bonus.
func paint_court_clock(left: float) -> void:
	_court_left = left
	_paint_serve_clock()


func _paint_serve_clock() -> void:
	var timed := _kind == "cj" or _kind == "crd"
	var left := _court_left if timed else _serve_left
	var show := left >= 0.0 and (timed or (_kind == "ceo" and _phase == "banquet"))
	if _serve_clock == null:
		if not show or _layer == null:
			return
		_serve_clock = TextureRect.new()
		_serve_clock.texture = load("res://assets/gui/purchase/alarm_clock.png")
		_serve_clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_serve_clock.stretch_mode = TextureRect.STRETCH_SCALE
		_serve_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_serve_clock)
		_serve_count = Label.new()
		_serve_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_serve_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_serve_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_serve_count)
	_serve_clock.visible = show
	_serve_count.visible = show
	if not show:
		_serve_shown = -1
		return
	var whole := int(ceili(left))
	var view := get_viewport().get_visible_rect().size
	var clock_w := 0.7417 * 0.45
	var clock_h := 0.7292 * 0.45
	ToonGui.place(_serve_clock, view, 1.16, 0.83, clock_w, clock_h)
	if whole == _serve_shown:
		return
	_serve_shown = whole
	var digits := str(whole).length()
	var text_scale := 0.27
	if digits <= 1:
		text_scale = 0.34
	elif digits >= 3:
		text_scale = 0.2
	var late := digits <= 1 and whole <= 5
	var px := maxi(int(round(text_scale * 0.45 * view.y * 0.5)), 10)
	ToonGui.style_label(_serve_count, Color(1, 0, 0) if late else Color(0, 0, 0), px, Color(0, 0, 0, 0), 0)
	_serve_count.text = str(whole)
	ToonGui.clock_number(_serve_count, _serve_clock.get_rect())


func _serve(index: int) -> void:
	if _phase != "banquet" or index < 0 or index >= _diner_rows.size():
		return
	var row: Dictionary = _diner_rows[index]
	var status := String(row.get("status", ""))
	if status != "hungry" and status != "angry":
		return
	row["status"] = "eating"
	row["fed"] = true
	row["left"] = float(row.get("eat", 25.0))
	_diner_rows[index] = row
	_say("You served cog %d." % (index + 1))


func _next_hungry(start: int) -> int:
	if _stuffed.is_empty():
		return -1
	for step in _stuffed.size():
		var index := posmod(start + step, _stuffed.size())
		if not _stuffed[index]:
			return index
	return -1


func _start_reward() -> void:
	if _kind == "cj" and _rounds != null:
		_rounds.call("pose_cj_epilogue")
	if _kind == "ceo" and _rounds != null:
		_rounds.call("pose_ceo_epilogue")
	if _rounds != null:
		_rounds.call("shutdown")
	if _kind == "ceo" and _rounds != null:
		_rounds.call("hold_epilogue")
	_over = true
	CogGallery.note_boss(_kind)
	_title.text = "Victory"
	if _kind == "crd":
		_start_crd_reward()
		return
	var lines: PackedStringArray = []
	var journal := _journal()
	if _kind == "vp":
		_count_vp()
		lines.append(_REWARDS.grant_held_sos())
	elif _kind == "cfo":
		if journal != null:
			journal.note_cfo(_zone)
		lines.append(_REWARDS.grant_unite(_gift()))
		for extra in _dept_promotion_lines():
			lines.append(extra)
	elif _kind == "cj":
		if journal != null:
			journal.note_cj(_zone)
		lines.append(_REWARDS.grant_summon(_party_average(_dept)))
	else:
		if journal != null:
			journal.note_ceo(_zone)
		lines.append("You did it!  You've demoted the C.E.O.!")
		lines.append("Here, take these pink slips the C.E.O. left behind.")
		lines.append("With it you'll be able to fire Cogs in a battle.")
		lines.append(_REWARDS.grant_pink(_ceo_slips()))
		for extra in _ceo_epilogue_lines():
			lines.append(extra)
	# The V.P. promotes a finished suit with a full merit bar. The C.F.O.,
	# Chief Justice, and C.E.O. call b_promote on every win.
	var spoken := _apply_suit_promotion()
	if spoken.begins_with("You have been promoted"):
		lines.append(spoken)
		_promoted_now = _kind in ["cfo", "cj", "ceo"]
		if not _promoted_now:
			await _play_promotion()
	_body.text = "\n".join(lines)
	_bar.value = _bar.max_value
	if _kind == "cfo":
		_cfo_reward_lines = lines
		_body.text = ""
		if _rounds != null:
			_rounds.call("start_win_dance")
		_finish_cfo_victory()
		return
	if _kind == "cj":
		_cj_reward_lines = lines
		_body.text = ""
		_show_cj_reward()
		return
	if _kind == "ceo":
		_cj_reward_lines = lines
		_body.text = ""
		_show_ceo_reward()
		return
	_button("Return to the lobby", _leave)


## What the Ranger says after the C.R.D. fight: the Prototype first, then the suit.
func _ranger_pages(prize: int, spoken: String, news: PackedStringArray) -> Array[Dictionary]:
	var lab := preload("res://scenes/battle/prototypes.gd")
	var pages: Array[Dictionary] = [{"words": "You did it! You stopped the C.R.D.!\nI'm Mal Function, a Ranger with the Toon Resistance."}]
	if prize >= 0:
		pages.append({"words": "Look what the C.R.D. left behind!\nIt's a Prototype called the %s, and it's all yours." % lab.NAMES[prize], "prize": prize})
		pages.append({"words": "%s\nIt only works once! Use it from the SOS page in a Cog battle." % lab.WHAT[prize], "prize": prize})
	else:
		pages.append({"words": "The C.R.D. left a Prototype behind, but your pockets are full!\nYou already have %d of each. Use one in a Cog battle to make room." % _REWARDS.CAP})
	if spoken.begins_with("You have been promoted"):
		pages.append({"words": "I found your promotion papers in the lab, too.\nCongratulations! You're now %s" % spoken.trim_prefix("You have been promoted to ").trim_suffix(".") + "!"})
	for line in news:
		pages.append({"words": line})
	var tasks := ToonTasks.live()
	if tasks != null and tasks.lane_step("proto.hq") == 6:
		pages.append({"words": "Go and tell Tess at the outpost! Then hurry to Toon Hall.\nEverybody wants to see you there!"})
	pages.append({"words": "The Resistance is lucky to have you.\nSee ya!"})
	return pages


## The Toon dances, sees what its gags earned and the end card. Then a Ranger tells it
## about its prize and its promotion, and it teleports home.
func _start_crd_reward() -> void:
	var journal := _journal()
	if journal != null:
		journal.note_crd(_zone)
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	var body := get_parent().get_node_or_null("Player") as Node3D
	var actor: ToonActor = toon.call("battle_actor") if toon != null else null
	var camera := Camera3D.new()
	camera.name = "CrdVictoryCam"
	get_parent().add_child(camera)
	if body != null and actor != null:
		toon.call("hold_for_race", true)
		var way := Vector3(-body.global_position.x, 0, -body.global_position.z)
		way = way.normalized() if way.length() > 3.0 else Vector3(0, 0, 1)
		_dance_heading = rad_to_deg(atan2(-way.x, -way.z))
		toon.call("visit_friend", body.global_position, _dance_heading)
		camera.fov = 60.0
		camera.global_transform = win_shot(actor)
		camera.current = true
		actor.play_gesture("victory", 1.0, true)
		_dancing = true
	if _show != null:
		_show.call("music", "between")
	_sound_once("res://assets/audio/sfx/ENC_Win.mp3")
	# These are saved before any card is up, so closing the game keeps them.
	var prize: int = _REWARDS.grant_prototype()
	var news := _dept_promotion_lines()
	var spoken := _apply_suit_promotion()
	_promoted_now = spoken.begins_with("You have been promoted")
	await _show_win_cards(_ceo_exp_before)
	if not is_inside_tree():
		return
	_dancing = false
	if _show != null:
		_show.call("music", "epilogue")
	if actor != null:
		actor.clear_gesture()
		actor.release_held_pose()
	var ranger: CanvasLayer = preload("res://scenes/cog_hq/crd_ranger.gd").new()
	add_child(ranger)
	await ranger.call("play", self, _ranger_pages(prize, spoken, news))
	if not is_inside_tree():
		return
	ranger.queue_free()
	if toon != null:
		toon.call("hold_for_race", false)
	var view: Camera3D = toon.get("_camera") if toon != null else null
	if view != null:
		view.current = true
	camera.queue_free()
	get_tree().create_timer(0.5).timeout.connect(_teleport_home)


func _sound_once(path: String) -> void:
	var player := ToonAudio.effect_player()
	player.stream = load(path) as AudioStream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## Other players see the dance too.
func _after_crd() -> void:
	if _dancing:
		get_parent().get_node("PlaygroundToon").call("party_pose", _dance_heading, 0.0, false, "victory")


func cfo_intro_line(text: String, cog: bool) -> void:
	_body.text = text
	if cog:
		ToonSpeech.cog(text)
	else:
		ToonSpeech.play("p", text)


func cfo_intro_done() -> void:
	if _phase == "intro":
		_after_intro()


func _skip_cfo_intro() -> void:
	if _rounds != null:
		_rounds.call("finish_cfo_intro")
	if _phase == "intro":
		_after_intro()


func finish_cj_intro() -> void:
	if _phase == "intro":
		_after_intro()


func _skip_cj_intro() -> void:
	if _rounds != null:
		_rounds.call("skip_cj_intro")


func finish_ceo_intro() -> void:
	if _phase == "intro":
		_after_intro()


func _skip_ceo_intro() -> void:
	if _rounds != null:
		_rounds.call("skip_ceo_intro")
	finish_ceo_intro()


func finish_ceo_threat() -> void:
	if _phase == "banquet":
		_go("cogs2")


func finish_cj_defeat() -> void:
	_over = true
	_leave()


func finish_cj_victory() -> void:
	if _phase == "evidence":
		_go("reward")


func cfo_flee_line(text: String) -> void:
	_body.text = text
	ToonSpeech.cog(text)


func cfo_flee_done() -> void:
	if _phase == "flee":
		_go("reward")


func cfo_victory_done() -> void:
	if _phase != "reward":
		return
	_open_cfo_pages(_cfo_reward_lines)


func _remember_ceo_exp() -> void:
	_ceo_exp_before.clear()
	var loadout := _loadout()
	if loadout == null:
		return
	for track in ToonLoadout.TRACK_COUNT:
		_ceo_exp_before[track] = loadout.experience_of(track)


func ceo_victory_done() -> void:
	if _over or _phase == "reward":
		return
	_go("reward")


## Where the camera stands for a Toon's victory dance. The card covers the top of the
## screen, so the view is aimed over the Toon's head and the Toon dances under the card.
func win_shot(actor: Node3D, turn := 0.0) -> Transform3D:
	var tall := 4.0
	# A Cog disguise is taller than the Toon inside it, and it has its own axes: it faces -Z.
	var suit := actor as StreetCog
	if suit == null and actor.get_parent() != null:
		for other: Node in actor.get_parent().get_children():
			if other is StreetCog and (other as StreetCog).visible:
				suit = other as StreetCog
	if suit != null:
		tall = maxf(suit.height, 4.0)
	elif actor is ToonActor:
		tall = (actor as ToonActor).clamped_height()
	var feet := actor.global_position
	# A Toon keeps Panda's axes: +Y is the way it faces, and Z is up.
	var way := -suit.global_transform.basis.z if suit != null else actor.global_transform.basis.y
	way.y = 0.0
	way = way.normalized() if way.length_squared() > 0.0001 else Vector3(0.0, 0.0, -1.0)
	way = way.rotated(Vector3.UP, turn)
	var high := Vector3.UP * tall * 1.05
	var far := tall * 2.7
	# A wall in front of the Toon brings the camera closer.
	var ray := PhysicsRayQueryParameters3D.create(feet + high, feet + high + way * (far + 0.6), 1)
	var player := get_parent().get_node_or_null("Player") as CollisionObject3D
	if player != null:
		ray.exclude = [player.get_rid()]
	var wall := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		far = maxf((wall["position"] as Vector3).distance_to(feet + high) - 0.6, tall)
	var at := feet + high + way * far
	return Transform3D(Basis.looking_at(-way, Vector3.UP), at)


## The victory screen: the gag card comes up while the Toon dances. It shows even when
## nothing was earned. The stats card comes after it.
func _show_win_cards(before: Dictionary) -> void:
	var loadout := _loadout()
	if loadout != null:
		var was := {}
		var earned := {}
		for track in ToonLoadout.TRACK_COUNT:
			var now := loadout.experience_of(track)
			was[track] = int(before.get(track, now))
			earned[track] = maxi(now - int(was[track]), 0)
		await play_gag_reward(loadout, was, earned, "", false)
	else:
		await get_tree().create_timer(4.5).timeout
	if not is_inside_tree():
		return
	if _promoted_now:
		_promoted_now = false
		await _play_promotion()
	if is_inside_tree():
		await _SUMMARY.present()


func _show_ceo_reward() -> void:
	if _rounds != null:
		_rounds.call("play_music", "between")
		_rounds.call("ceo_victory_dance")
		# Gil is right in front of the Toon, so the camera stands to one side of him.
		_rounds.call("start_win_dance", 0.9)
	await _show_win_cards(_ceo_exp_before)
	if not is_inside_tree() or _body == null:
		return
	if _rounds != null:
		_rounds.call("finish_win_dance")
		_rounds.call("hold_epilogue")
		_rounds.call("play_music", "epilogue")
		_rounds.call("stand_gil_epilogue")
	_open_ceo_pages()


func _open_ceo_pages() -> void:
	_epi_pages = _cj_reward_lines.duplicate()
	_epi_at = 0
	_clear_row()
	if _epi_pages.is_empty():
		_finish_visit()
		return
	_show_ceo_page()
	_button("Continue", _ceo_page_next)


func _show_ceo_page() -> void:
	if _epi_at < 0 or _epi_at >= _epi_pages.size():
		return
	var text := _epi_pages[_epi_at]
	_body.text = text
	if _rounds != null:
		_rounds.call("gil_say", text)


func _ceo_page_next() -> void:
	_epi_at += 1
	if _epi_at >= _epi_pages.size():
		_body.text = ""
		if _rounds != null:
			_rounds.call("gil_say", "")
		_finish_visit()
		return
	_show_ceo_page()


func _sync_ceo_chat() -> void:
	if _ceo_chat:
		return
	var chat := _speed_chat()
	if chat == null or not chat.has_method("set_ceo_menu"):
		return
	_ceo_chat = true
	chat.call("set_ceo_menu", true)


func _sync_cfo_chat() -> void:
	if _cfo_chat:
		return
	var chat := _speed_chat()
	if chat == null or not chat.has_method("set_cfo_menu"):
		return
	_cfo_chat = true
	chat.call("set_cfo_menu", true)


func _clear_cfo_chat() -> void:
	if not _cfo_chat:
		return
	_cfo_chat = false
	var chat := _speed_chat()
	if chat != null and chat.has_method("set_cfo_menu"):
		chat.call("set_cfo_menu", false)


func _clear_ceo_chat() -> void:
	if not _ceo_chat:
		return
	_ceo_chat = false
	var chat := _speed_chat()
	if chat != null and chat.has_method("set_ceo_menu"):
		chat.call("set_ceo_menu", false)


func _ceo_epilogue_lines() -> PackedStringArray:
	return _dept_promotion_lines()


## Resistance, witness, and Bossbot reward speeches. The level they describe
## is the suit b_promote is about to write.
func _dept_promotion_lines() -> PackedStringArray:
	var progress := DisguisePage.suit_progress(_dept)
	var cog_type := int(progress.get("type", 0))
	var cog_level := int(progress.get("level", 0))
	var lines := PackedStringArray()
	var suit_word := "Cog suit" if _kind == "cfo" else "Cog Suit"
	var closing := "rescue more Toons!" if _kind == "cfo" else "defend more Toons!"
	if cog_type >= 7 and cog_level >= 49:
		lines.append("I see that you have a level 50 %s. Very impressive!\nOn behalf of the Toon Council, thank you for coming back to %s" % [suit_word, closing])
		return lines
	var nxt := DisguisePage.next_suit(_dept)
	var new_type := int(nxt.get("type", cog_type))
	var new_level := int(nxt.get("level", cog_level))
	if new_type >= 7 and new_level == 49:
		lines.append("Wow, you've reached level 50 on your %s!\nCogs don't get promoted higher than that.\nYou can't upgrade your %s anymore, but you can certainly keep working for the Resistance!" % [suit_word, suit_word])
		if _kind == "crd":
			lines.append("You now have teleport access to Protobot HQ!\nClick it on the map in your Shticker Book to go there.")
	if bool(nxt.get("laff", false)):
		lines.append("You've done a lot of work for the Resistance.\nThe Toon Council has decided to give you another Laff point. Congratulations!")
	return lines


func _apply_suit_promotion() -> String:
	if _suit_promoted:
		return ""
	_suit_promoted = true
	if _kind == "vp" and (not DisguisePage.ready_for_promotion(_dept) or not DisguisePage.suit_complete(_dept)):
		return ""
	return DisguisePage.promote(_dept)


func _remember_cj_exp() -> void:
	_cj_exp_before.clear()
	var loadout := _loadout()
	if loadout == null:
		return
	for track in ToonLoadout.TRACK_COUNT:
		_cj_exp_before[track] = loadout.experience_of(track)


func _show_cj_reward() -> void:
	if _rounds != null:
		_rounds.call("start_win_dance")
	await _show_win_cards(_cj_exp_before)
	if not is_inside_tree() or _body == null:
		return
	if _rounds != null:
		_rounds.call("finish_win_dance")
		_rounds.call("start_cj_epilogue", self, _cj_reward_lines)
	else:
		cj_epilogue_done()


func cj_epilogue_done() -> void:
	if _phase == "reward":
		_finish_visit()


func _sync_cj_chat() -> void:
	var bonus := -1
	if _phase == "evidence":
		var row: Array = _difficulty()
		if int(row[4]) != 0:
			bonus = maxi(_weight - 1, 0)
	if bonus == _cj_chat_bonus:
		return
	var chat := _speed_chat()
	if chat == null or not chat.has_method("set_cj_menu"):
		return
	_cj_chat_bonus = bonus
	chat.call("set_cj_menu", bonus)


func _clear_cj_chat() -> void:
	if _cj_chat_bonus < -1:
		return
	_cj_chat_bonus = -2
	var chat := _speed_chat()
	if chat != null and chat.has_method("set_cj_menu"):
		chat.call("set_cj_menu", -2)


func _speed_chat() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.find_child("SpeedChat", true, false)


func _remember_cfo_exp() -> void:
	_cfo_exp_before.clear()
	var loadout := _loadout()
	if loadout == null:
		return
	for track in ToonLoadout.TRACK_COUNT:
		_cfo_exp_before[track] = loadout.experience_of(track)


func _finish_cfo_victory() -> void:
	await _show_win_cards(_cfo_exp_before)
	if not is_inside_tree():
		return
	if _rounds != null:
		_rounds.call("finish_win_dance")
	if _phase == "reward":
		_open_cfo_pages(_cfo_reward_lines)


func _open_cfo_pages(lines: PackedStringArray) -> void:
	# ResistanceToonCongratulations, one chat page at a time.
	var card := _REWARDS.latest_unite()
	var menu := int(card.get("menu", 0))
	var item := int(card.get("item", 0))
	var phrase := "a unite"
	var when := "the Toons near you are helped"
	if not card.is_empty():
		phrase = _REWARDS.unite_phrase(menu, item)
		when = _REWARDS.unite_when(menu, item)
	_epi_pages = PackedStringArray([
		"You did it!  Congratulations!",
		"You're an asset to the Resistance!",
		"Here's a special phrase you can use in a tight spot:\n%s" % phrase,
		"When you say it, %s." % when,
		"But you can only use it once, so choose that time well!",
	])
	for line in lines:
		if line.contains("unite:"):
			continue
		_epi_pages.append(line)
	_epi_at = 0
	_epi_danced = false
	_epi_fired = false
	_cfo_bye = 0
	if _rounds != null:
		_rounds.call("start_cfo_epilogue")
	_show_epi_page()
	_button("Continue", _cfo_epi_next)


func _show_epi_page() -> void:
	if _epi_at < 0 or _epi_at >= _epi_pages.size():
		return
	_body.text = _epi_pages[_epi_at]
	ToonSpeech.play("p", _body.text)
	if _epi_at == 1 and not _epi_danced:
		_epi_danced = true
		if _rounds != null:
			_rounds.call("epilogue_dance")
	if _epi_at == 3 and not _epi_fired:
		_epi_fired = true
		var spoken := _REWARDS.rehearse_unite()
		if spoken != "":
			ToonSpeech.play("p", spoken)


func _cfo_epi_next() -> void:
	_epi_at += 1
	if _epi_at >= _epi_pages.size():
		_cfo_bye_next()
		return
	_show_epi_page()


func _cfo_thanks(lines: PackedStringArray) -> String:
	# ResistanceToonCongratulations, then the promotion note when it is not the V.P.'s.
	var speech := "You did it!  Congratulations!\nYou're an asset to the Resistance!\nHere's a special phrase you can use in a tight spot:\n%s\nBut you can only use it once, so choose that time well!" % "\n".join(lines)
	var extra := DisguisePage.vp_thanks(_dept)
	if extra != "" and not extra.contains("V.P."):
		speech += "\n" + extra
	return speech


func _cfo_bye_next() -> void:
	if _cfo_bye == 0:
		_cfo_bye = 1
		_body.text = "See ya!"
		ToonSpeech.play("p", "See ya!")
		if _rounds != null:
			_rounds.call("epilogue_wave")
		return
	_clear_row()
	if _rounds != null:
		_rounds.call("shutdown")
	get_tree().create_timer(0.5).timeout.connect(_teleport_home)


## The last words are said. The Toon goes home through its hole, as it does after the C.F.O.
func _finish_visit() -> void:
	_clear_row()
	if _rounds != null:
		_rounds.call("shutdown")
	get_tree().create_timer(0.5).timeout.connect(_teleport_home)


func _teleport_home() -> void:
	_clear_cj_chat()
	_clear_ceo_chat()
	_clear_cfo_chat()
	var hood := _playground_home()
	var host := get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	# A sad Toon cannot use its hole, so it goes home without one.
	if toon != null and toon.has_method("teleport_to_hood") and (toon.call("battle_hp") as Vector2i).x > 0:
		toon.call("teleport_to_hood", hood, true)
		return
	_GATE.trip = "out"
	ToonLoading.change_to(_PLACES.scene_for(hood))


func clear_pages() -> void:
	_clear_row()


## The V.P. is beaten and Toontown has its Toon back. Counted once, before the victory screen
## when there is one, so that the ToonTasks on it have moved.
func _count_vp() -> void:
	if _vp_counted or _journal() == null:
		return
	_vp_counted = true
	_journal().note_vp(_zone)
	_journal().note_rescue(_zone)


func leave_for_playground() -> void:
	# localToonToSafeZone. The goodbye sends you to your playground.
	if _kind != "vp" or _over:
		return
	if _rounds != null:
		_rounds.call("shutdown")
	_over = true
	CogGallery.note_boss(_kind)
	_count_vp()
	if _journal() != null:
		# The victory screen is over by now, and the next battle did not earn this.
		_journal().take_quest_gains()
	_REWARDS.grant_held_sos()
	_apply_suit_promotion()
	_teleport_home()


func _playground_home() -> int:
	var tasks := ToonTasks.for_selected()
	if tasks == null:
		return _PLACES.TTC
	var last := tasks.return_hood()
	if _is_playground(last):
		return last
	var found := _PLACES.TTC
	for hood in tasks.visited:
		if _is_playground(int(hood)):
			found = int(hood)
	return found


func _is_playground(hood: int) -> bool:
	return (hood >= 1000 and hood < 10000) or hood == 19000 or hood == 20000


func _leave() -> void:
	var host := get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	if toon != null and toon.has_method("clear_disguise"):
		toon.call("clear_disguise")
	_clear_cj_chat()
	_clear_ceo_chat()
	_clear_cfo_chat()
	if _kind == "crd":
		_over = true
		preload("res://scenes/cog_hq/protobot_place.gd").trip = "boss out"
	else:
		_GATE.trip = "out"
	ToonLoading.change_to(_lobby)


func lawyer_count() -> int:
	return _lawyers.size()


func gavel_count() -> int:
	return int(_difficulty()[1])


func cj_epilogue_lines() -> PackedStringArray:
	return _dept_promotion_lines()


func _follow_cj() -> void:
	var snap := _TRIPS.boss_channel("cj-scale")
	if not bool(snap.get("live", false)):
		return
	var hp := clampi(int(snap.get("hp", _hp)), 0, _max_hp)
	if hp == _hp:
		return
	_hp = hp
	_paint_bar()
	if _phase != "evidence" or _over:
		return
	if _hp <= 0:
		_over = true
		_say("I find in favor of the plaintiff")
		if _rounds != null:
			_rounds.call("start_cj_defeat", self)
		return
	_check_boss()


func cj_bonus_line() -> String:
	var row: Array = _difficulty()
	if int(row[4]) == 0:
		return ""
	var extra := _weight - 1
	if extra <= 0:
		return ""
	var rank := clampi(int(_party_average(_dept) / 77.0 * float(_CJ.size())), 0, _CJ.size() - 1)
	var seated := _own_jurors
	var one := extra == 1
	if rank == 6:
		return ("This is a tough case. You seated %d Toon juror, so your evidence has a bonus weight of %d." if one else "This is a tough case. You seated %d Toon jurors, so your evidence has a bonus weight of %d.") % [seated, extra]
	if rank == 7:
		return ("This is a very tough case. You seated %d Toon juror, so your evidence has a bonus weight of %d." if one else "This is a very tough case. You seated %d Toon jurors, so your evidence has a bonus weight of %d.") % [seated, extra]
	if rank == 8:
		return ("This is the toughest case. You seated %d Toon juror, so your evidence has a bonus weight of %d." if one else "This is the toughest case. You seated %d Toon jurors, so your evidence has a bonus weight of %d.") % [seated, extra]
	return ""


func world_state() -> Dictionary:
	return {
		"hp": _hp,
		"max": _max_hp,
		"stun": _stun,
		"dizzy": _dizzy,
		"helmet": _helmet,
		"ammo": _ammo,
		"shots": _shots,
		"jurors": _toon_jurors,
		"weight": _weight,
		"bonus": _bonus,
		"hungry": _hungry,
		"serve": _serve_left,
		"plates": _plates.duplicate(),
		"stuffed": _stuffed.duplicate(),
		"diners": _diner_rows.duplicate(true),
		"speed": _ceo_speed_now(),
		"flat": int(_ceo_table().get("flat", 3)),
		"do_id": ceo_do_id(),
		"rank": int(_ceo_table().get("rank", 0)),
	}


func set_round_text(text: String) -> void:
	_round_line = text
	if _body != null:
		_body.text = text


func paint_world(detail: String) -> void:
	var line := "%s\n%s\n%d / %d." % [_round_line, detail, _hp, _max_hp]
	if _note_left > 0.0 and _note != "":
		line += "\n" + _note
	if _body != null:
		_body.text = line
	_paint_bar()


func restock_pies() -> void:
	if _pies_left > 0:
		return
	# ToontownGlobals.FullPies. One touch of the cage fills the toon.
	_pies_left = 65535
	_say("You picked up a stack of pies.")
	if _show != null:
		_show.call("sfx", "CHQ_SOS_pies_restock.ogg")
		_show.call("touched_cage")


func take_pie() -> bool:
	if _phase != "pies" or _pies_left <= 0:
		_say("Get pies from the cage.")
		return false
	_pies_left -= 1
	if _show != null:
		_show.call("threw_pie")
		if _pies_left <= 0:
			_show.call("out_of_pies")
	return true


func phase() -> String:
	return _phase


func arena_side() -> int:
	# The side this Toon was given. That ramp is the one they roll up.
	var teams: Array = vp_teams()
	if teams.size() > 1 and (teams[1] as Array).has(ToonNet.peer_id()):
		return 1
	return 0


func nerfed() -> bool:
	# ToontownGlobals.SELLBOT_NERF_HOLIDAY. Operation: Storm Sellbot.
	var snap := ToonNet.latest("holidays")
	var ids: Variant = snap.get("ids", [])
	if ids is Array:
		for item in ids:
			if int(item) == 96:
				return true
	return false


func tick_vp(delta: float) -> Dictionary:
	if ToonNet.networked():
		return _adopt_vp()
	if _phase == "pies":
		_strafe_open = maxf(_strafe_open - delta, 0.0)
	if _phase != "pies" or _near:
		var waiting := _vp_state()
		waiting["event"] = {}
		return waiting
	_attack_open = maxf(_attack_open - delta, 0.0)
	_hp = _boss_damage()
	_attack_wait -= delta
	if _attack_wait <= 0.0:
		_choose_attack()
	_strafe_wait -= delta
	if _strafe_wait <= 0.0:
		_choose_strafe()
	_hp = _boss_damage()
	var state := _vp_state()
	state["event"] = _event
	_event = {}
	return state


func note_opening() -> void:
	if _phase != "pies":
		return
	if _show != null:
		_show.call("flash")
	if ToonNet.networked():
		if _near:
			return
		ToonNet.vp_hit("opening")
		_say("The doors are open. He is stunned.")
		return
	if _near:
		return
	_begin_attack("dizzy")
	_say("The doors are open. He is stunned.")


func note_friend_pie(peer: int) -> void:
	# SellbotBossGlobals.PieToonup. Storm Sellbot raises it to 2.
	var up := 2 if nerfed() else 1
	ToonNet.heal_toon(peer)
	_say("The pie tooned them up for %d." % up)


func note_body() -> void:
	if _phase != "pies":
		return
	if _near:
		if ToonNet.networked():
			ToonNet.vp_hit("body")
		else:
			_start_victory()
		return
	if not _vp_dizzy:
		_say("That pie hit his armor.")
		return
	if ToonNet.networked():
		ToonNet.vp_hit("body")
		_say("The pie did %d." % (2 if nerfed() else 1))
		return
	var dealt := 2 if nerfed() else 1
	_set_damage(mini(_boss_damage() + dealt, _max_hp), 0.0)
	_hits += 1
	_say("The pie did %d." % dealt)
	if _boss_damage() >= _max_hp:
		_enter_near()
		return
	var need := 50 if nerfed() else 35
	if _hits >= 6 and _boss_damage() >= need:
		_begin_attack("recover")
	else:
		_pose_attack("downhit")


func note_vp_crush(swat := "") -> void:
	if swat != "" and _phase == "pies" and not _near:
		if ToonNet.networked():
			ToonNet.vp_hit("swat_" + swat)
		else:
			_begin_attack("swat_" + swat)
	# BossCogElectricFence. The body is 1 laff. A nerfed hit still floors at 1.
	var amount := 1
	if ToonNet.networked():
		ToonNet.vp_hit("struck:fence")
		_say("The V.P. rolled over you for %d." % amount)
		return
	_hurt(amount)
	_say("The V.P. rolled over you for %d." % amount)


func aim_vp(at: Vector3) -> void:
	if _show != null:
		_show.call("aim_torso", at)


func note_vp_attack(kind: String) -> void:
	if _kind == "cfo":
		_note_cfo_attack(kind)
		return
	if _vp_dizzy or _near:
		return
	if _rounds != null:
		_rounds.call("fling_toon", kind == "area")
	var amount := _attack_damage(kind)
	if ToonNet.networked():
		ToonNet.vp_hit("struck:" + kind)
	else:
		_hurt(amount)
	_say("The V.P. hit you for %d." % amount)


## BossCogDamageLevels. The slow gears do 10, an arm 5 and touching him 1.
func _note_cfo_attack(kind: String) -> void:
	if _rounds != null:
		_rounds.call("fling_toon", false)
	var amount := 10
	if kind.begins_with("swat"):
		amount = 5
	elif kind == "fence":
		amount = 1
	_hurt(amount)
	_say("The C.F.O. hit you for %d." % amount)


## zapToon. A touch on one of his front corners gets that arm.
func note_cfo_touch(side: String) -> void:
	_note_cfo_attack("fence")
	if side != "":
		_cfo_hit("swat_" + side, 0.0, 1.0)


func note_safe(impact: float, index: int) -> void:
	_cfo_hit("safe:%d" % index, impact, 1.0)


func _cfo_hit(kind: String, impact: float, scale: float) -> void:
	var serial := _next_cfo_serial()
	if ToonNet.networked():
		ToonNet.cfo_hit(serial, kind, impact, scale)
	else:
		_cfo_sim().call("hit", serial, kind, impact, scale)


func note_goon_hit(impact: float, scale: float = 1.0) -> void:
	_cfo_hit("goon", impact, scale)


func _next_cfo_serial() -> int:
	_cfo_hit_seq += 1
	return ToonNet.peer_id() * 100000 + _cfo_hit_seq


func _follow_cfo() -> void:
	var snap: Dictionary = _TRIPS.boss_channel("cfo-boss") if ToonNet.networked() else _cfo_sim().call("snapshot")
	if not bool(snap.get("live", false)):
		return
	var hp := int(snap.get("hp", _hp))
	if not _cfo_live and hp >= _max_hp:
		# Still the end of the fight before this one.
		return
	_cfo_live = true
	var hits := int(snap.get("hits", 0))
	if _cfo_hits >= 0 and hits > _cfo_hits and _rounds != null:
		_rounds.call("note_cfo_hit")
	_cfo_hits = hits
	var seq := int(snap.get("seq", 0))
	if seq != _cfo_seq:
		_cfo_seq = seq
		var line := String(snap.get("line", ""))
		if line != "":
			_say(line)
	_hp = mini(hp, _max_hp)
	_helmet = int(snap.get("helmet", -1))
	_dizzy = 1.0 if bool(snap.get("dizzy", false)) else 0.0
	var event: Dictionary = snap.get("event", {})
	var step := int(event.get("seq", 0))
	if step != _cfo_event:
		if _cfo_event >= 0 and step > 0 and _hp < _max_hp and _rounds != null:
			_rounds.call("note_cfo_event", event)
		_cfo_event = step
	_check_boss()


func note_goon(strength: int = 5) -> void:
	_hurt(maxi(strength, 1))
	_say("A goon zapped you for %d." % maxi(strength, 1))


func note_treasure(amount: int = 5) -> void:
	var heal := maxi(amount, 1)
	_heal(heal)
	_say("The treasure restored %d laff." % heal)


func note_shot() -> bool:
	if _shots >= 12:
		return false
	_shots += 1
	return true


func set_jurors(count: int, own: int) -> void:
	_toon_jurors = maxi(count, 0)
	_own_jurors = maxi(own, 0)


func note_chair(toon: bool) -> void:
	if not note_shot():
		return
	if toon:
		_toon_jurors += 1
		_say("You landed in chair %d." % _shots)
	else:
		_say("A cog took chair %d." % _shots)


func finish_cannons() -> void:
	if _phase == "cannons":
		_go("evidence")


func restock_evidence() -> void:
	if _ammo >= _ammo_max:
		return
	_ammo = _ammo_max
	_say("You picked up %d evidence." % _ammo)


func throw_evidence() -> bool:
	if _ammo <= 0:
		_say("You need to get more evidence!")
		return false
	_ammo -= 1
	return true


func note_evidence() -> void:
	var dealt := _weight * (2 if _bonus > 0.0 else 1)
	_say("The defense pan rose by %d." % dealt)
	if ToonNet.networked():
		_cj_hit_seq += 1
		ToonNet.cj_hit(ToonNet.peer_id() * 100000 + _cj_hit_seq, "evidence", dealt)
		return
	_hp = mini(_hp + dealt, _max_hp)
	_check_boss()


func note_evidence_toon(peer: int) -> void:
	var amount := int(_difficulty()[3])
	if amount <= 0 or peer <= 0:
		return
	_say("Evidence healed a Toon for %d." % amount)
	if ToonNet.networked():
		ToonNet.cj_toonup(peer, amount)


func stun_lawyer(index: int) -> void:
	_stun_lawyer(index)


func note_all_stunned(_delta: float) -> void:
	# The 60 seconds is the gap between bonuses. The bonus itself lasts 20 seconds.
	if _bonus > 0.0 or _lawyers.is_empty():
		return
	if _clock - _bonus_wait < 60.0:
		return
	_bonus = 20.0
	_bonus_wait = _clock
	_heal(10)
	if _rounds != null:
		_rounds.call("play_cj_sfx", "res://assets/cog_hq/audio/LB_toonup.ogg")
	_say("Bonus weight. Evidence counts double for 20 seconds, and you recover 10 laff.")


func heal_scale(amount: int) -> void:
	var dealt := maxi(amount, 0)
	_say("A lawyer healed the scale by %d." % dealt)
	if ToonNet.networked():
		_cj_hit_seq += 1
		ToonNet.cj_hit(ToonNet.peer_id() * 100000 + _cj_hit_seq, "heal", dealt)
		return
	_hp = maxi(_hp - dealt, 0)
	_paint_bar()
	if _hp <= 0 and not _over:
		_over = true
		_say("I find in favor of the plaintiff")
		if _rounds != null:
			_rounds.call("start_cj_defeat", self)


func note_lawyer_hit() -> void:
	_hurt(5)
	_say("A lawyer's evidence hit for 5.")


func note_area_attack() -> void:
	_hurt(10)


func tick_lawyers(delta: float) -> void:
	for index in _lawyers.size():
		_lawyers[index] = maxf(float(_lawyers[index]) - delta, 0.0)


func note_gavel(stomp: bool) -> void:
	var amount := 20 if stomp else 2
	_hurt(amount)
	_say("The gavel hit for %d." % amount)


func serve_seat(index: int) -> void:
	if ToonNet.networked() and not ToonNet.ceo_driving():
		ToonNet.ceo_serve(index)
		return
	_serve(index)


func tick_banquet(delta: float) -> void:
	if _phase != "banquet":
		return
	_tick_banquet(delta)


func note_seltzer(unit: int) -> void:
	var dealt := clampi(unit, 1, 3) * 2
	_say("The seltzer did %d." % dealt)
	_ceo_damage(dealt)


func note_gear() -> void:
	var dealt := maxi(int(round(15.0 * _ceo_damage_mult())), 1)
	_say("His gears did %d." % dealt)
	_hurt(dealt)


func note_overtime() -> void:
	var dealt := maxi(int(round(10.0 * _ceo_damage_mult())), 1)
	_hurt(dealt)


func note_crush() -> void:
	var dealt := maxi(int(round(20.0 * _ceo_damage_mult())), 1)
	_hurt(dealt)
	_say("The table flattened. That did %d." % dealt)


func can_snack() -> bool:
	var loadout := _loadout()
	return loadout != null and loadout.hp > 0 and loadout.hp < loadout.max_hp


func note_snack(amount: int) -> void:
	var healed := maxi(amount, 1)
	_heal(healed)
	_say("The snack healed %d." % healed)


func note_golf_ball(amount: int) -> void:
	if _phase != "seltzer" or amount < 1:
		return
	_ceo_hit("golf", amount)
	_say("The golf ball slowed him.")


func note_golf(area: bool) -> void:
	var base := 15
	var dealt := maxi(int(round(float(base) * _ceo_damage_mult())), 1)
	_hurt(dealt)
	if area:
		_say("Fore! That did %d." % dealt)
	else:
		_say("His club did %d." % dealt)


func _ceo_speed_now() -> float:
	return float(_ceo_snap.get("speed", 0.0))


func _ceo_damage(dealt: int) -> void:
	_ceo_hit("seltzer", dealt)


func _ceo_hit(kind: String, amount: int) -> void:
	_ceo_seq += 1
	var serial := ToonNet.peer_id() * 100000 + _ceo_seq % 100000
	if ToonNet.networked():
		ToonNet.ceo_hit(serial, kind, amount)
	else:
		_ceo_sim().call("hit", serial, kind, amount)


func ceo_do_id() -> int:
	if _kind != "ceo":
		return 0
	if _ceo_do_id > 0:
		return _ceo_do_id
	var shared := int(_TRIPS.boss_channel("ceo-field").get("do_id", 0))
	if shared > 0:
		_ceo_do_id = shared
		return _ceo_do_id
	if ToonNet.ceo_driving():
		_ceo_do_id = maxi(ToonNet.next_id(), 1)
		return _ceo_do_id
	return 0


func _follow_banquet() -> void:
	var field := _TRIPS.boss_channel("ceo-field")
	var shared := int(field.get("do_id", 0))
	if shared > 0:
		_ceo_do_id = shared
	var rows: Array = field.get("diners", [])
	if rows.is_empty():
		return
	var serve := float(field.get("serve", _serve_left))
	if serve >= 0.0 and not is_equal_approx(serve, _serve_field):
		_serve_field = serve
		_serve_left = serve
	for index in mini(rows.size(), _diner_rows.size()):
		if not (rows[index] is Dictionary):
			continue
		var src: Dictionary = rows[index]
		var row: Dictionary = _diner_rows[index]
		row["status"] = src.get("status", row.get("status", ""))
		row["left"] = src.get("left", row.get("left", 0.0))
		row["plates"] = src.get("plates", row.get("plates", 0))
		row["lean"] = int(src.get("lean", row.get("lean", 0)))
		row["fed"] = bool(src.get("fed", row.get("fed", false)))
		row["hungry"] = src.get("hungry", row.get("hungry", 30.0))
		row["eat"] = src.get("eat", row.get("eat", 25.0))
		_diner_rows[index] = row
		if index < _plates.size():
			_plates[index] = int(row["plates"])


func _follow_ceo() -> void:
	var snap: Dictionary = _TRIPS.boss_channel("ceo-boss") if ToonNet.networked() else _ceo_sim().call("snapshot")
	if not bool(snap.get("live", false)):
		return
	var hp := clampi(int(snap.get("hp", _hp)), 0, _max_hp)
	if not _ceo_live and hp >= _max_hp:
		# Still the end of the fight before this one.
		return
	_ceo_live = true
	_ceo_snap = snap
	if hp > _hp and _rounds != null:
		_rounds.call("note_ceo_hurt")
	_hp = hp
	var event: Dictionary = snap.get("event", {})
	var step := int(event.get("seq", 0))
	if step != _ceo_event:
		if _ceo_event >= 0 and step > 0 and _hp < _max_hp and _rounds != null:
			_rounds.call("note_ceo_event", event)
		_ceo_event = step
	_check_boss()


func _ceo_damage_mult() -> float:
	var clock := float(_ceo_snap.get("clock", _clock))
	if clock > 1800.0:
		return clock / 1800.0 + 1.0
	if clock > 1200.0:
		return 1.25
	return 1.0


func boss_damage() -> int:
	return _boss_damage()


func _boss_damage() -> int:
	var elapsed := _clock - _recover_at
	return int(maxf(float(_stored) - _recover_rate * elapsed / 60.0, 0.0))


func _set_damage(amount: int, rate: float) -> void:
	_stored = clampi(amount, 0, _max_hp)
	_recover_rate = rate
	_recover_at = _clock
	_hp = _boss_damage()


func _progress(start: float, finish: float) -> float:
	var along := float(_boss_damage()) / float(_max_hp)
	var timed := (_clock - _battle_at) / 1800.0
	var t := clampf(maxf(along, timed), 0.0, 1.0)
	return start + (finish - start) * t


func _choose_attack() -> void:
	if _vp_dizzy:
		_begin_attack("recover")
		return
	var roll := randi() % 6
	var kind := "directed"
	if roll == 0:
		kind = "area"
	elif roll == 1:
		kind = "front"
	var near: Array[int] = []
	if kind == "directed":
		near = _toons_near_vp()
		if near.is_empty():
			kind = "area"
	_begin_attack(kind)
	if kind == "directed" and not near.is_empty():
		_event["target"] = near[randi() % near.size()]


func _toons_near_vp() -> Array[int]:
	# CollisionSphere(0, 0, 0, 50) on the boss. Nobody inside it turns a directed attack into an area attack.
	var found: Array[int] = []
	var host := get_parent()
	if host == null:
		return found
	var vp := host.find_child("VP", true, false) as Node3D
	if vp == null:
		return found
	var center := vp.global_position
	var local := _avatar() as Node3D
	if local != null and local.global_position.distance_to(center) <= 50.0:
		found.append(ToonNet.peer_id())
	for node in _TRIPS.others(host):
		if not (node is Node3D):
			continue
		var peer := int(node.get_meta("peer", 0))
		if peer <= 0 or found.has(peer):
			continue
		if (node as Node3D).global_position.distance_to(center) <= 50.0:
			found.append(peer)
	return found


func _choose_strafe() -> void:
	_strafe_wait = 9.0
	if _vp_dizzy or _near:
		return
	if not _event.is_empty():
		_strafe_wait = 0.5
		return
	_pending = "strafe"
	_strafe_side = randi() % 2
	_strafe_open = _strafe_hold()
	_event = {
		"kind": "strafe",
		"damage": 2,
		"delay": _strafe_open,
		"radius": 6.0,
		"side": _strafe_side,
		"dir": randi() % 2,
		"t": float(_boss_damage()) / 100.0,
		"target": 0,
		"seed": randi(),
	}


func _strafe_hold() -> float:
	# doStrafe opens the door, waits 0.7, flies the gears for 1 second, then closes.
	var t := float(_boss_damage()) / 100.0
	var time := 5.0 - 4.0 * t
	var count := int(4.0 + 6.0 * t + 0.5)
	if count < 1:
		count = 1
	var rate := time / float(count)
	return 0.7 + float(count - 1) * rate + 1.0


func _begin_attack(kind: String) -> void:
	_pending = kind
	if kind == "dizzy":
		_vp_dizzy = true
		_vp_low = true
		_hits = 0
		# cleanupAttacks. The door he was throwing from swings shut on the pie.
		_strafe_open = 0.0
		# hitBossInsides stops the heal for the whole stun.
		_set_damage(_boss_damage(), 0.0)
		var the_delay := _progress(20.0, 5.0)
		_attack_open = the_delay
		_attack_wait = the_delay
		_event = {}
		_pose_attack(kind)
		return
	var swat := kind.begins_with("swat")
	var rising := _vp_low and not swat
	var sinking := swat and not _vp_low
	_vp_dizzy = false
	_vp_low = swat
	if swat:
		_attack_open = 5.5
	elif kind == "area":
		var rate := 2.0 if _recover_rate <= 0.0 else minf(200.0, _recover_rate * 1.2)
		_set_damage(_boss_damage(), rate)
		_attack_open = 4.21
	elif kind == "recover":
		_attack_open = 5.1
	elif kind == "directed":
		_attack_open = 4.84
	else:
		kind = "front"
		_pending = kind
		_attack_open = 2.65
	_attack_wait = _attack_open
	var damage := _attack_damage(kind)
	var radius := 12.0
	var delay := 1.9
	if kind == "area":
		delay = 1.21
		radius = 50.0
	elif kind == "directed":
		delay = 1.2
		radius = 3.0
	elif swat:
		delay = 3.5 if sinking else 1.0
		radius = 10.0
	# BossCogRecoverDizzyAttack is the same spin as the front attack, gears and all.
	# Fb_down2Up is 60 frames. He stands up before the throw, the jump, or the spin.
	if rising:
		delay += 2.5
		_attack_wait += 2.5
		_attack_open += 2.5
	_event = {
		"kind": kind,
		"damage": damage,
		"delay": delay,
		"radius": radius,
		"side": 0,
		"dir": 0,
		"t": float(_boss_damage()) / 100.0,
		"target": 0,
		"seed": randi(),
		"rise": 2.5 if rising else 0.0,
	}
	_pose_attack(kind)


func _enter_near() -> void:
	_near = true
	_vp_dizzy = true
	_attack_wait = 99999.0
	_strafe_wait = 99999.0
	_attack_open = 99999.0
	_pending = ""
	_event = {}
	if _show != null:
		_show.call("pose", "sink")
		_show.call("place_damage", 1.0)


func _attack_damage(kind: String) -> int:
	var amount := 3
	if kind == "area":
		amount = 10
	elif kind == "strafe":
		amount = 2
	elif kind.begins_with("swat"):
		amount = 5
	if nerfed():
		amount = maxi(int(round(float(amount) * 0.5)), 1)
	return amount


func _start_victory() -> void:
	if _vp_ending:
		return
	_vp_ending = true
	if _show != null:
		_show.call("play", "victory")
	else:
		_go("reward")


func _pose_attack(kind: String) -> void:
	if _show == null or kind == "" or kind == "strafe":
		return
	var which := "neutral"
	if kind == "dizzy":
		which = "hit"
	elif kind == "downhit":
		which = "downhit"
	elif kind == "area":
		which = "jump"
	elif kind == "directed":
		which = "throw"
	elif kind == "front" or kind == "recover":
		which = "spin"
	elif kind.begins_with("swat"):
		which = kind
	_show.call("pose", which)


func _adopt_vp() -> Dictionary:
	var snap := _TRIPS.boss_channel("vp-pies")
	var event := {}
	var was_dizzy := _vp_dizzy
	var was_near := _near
	if bool(snap.get("live", false)):
		_stored = int(snap.get("hp", 0))
		_recover_rate = 0.0
		_recover_at = _clock
		_hp = _stored
		_hits = int(snap.get("hits", 0))
		_vp_dizzy = bool(snap.get("dizzy", false))
		_near = bool(snap.get("near", false))
		_net_front = bool(snap.get("door_front", false))
		_net_rear = bool(snap.get("door_rear", false))
		if bool(snap.get("ending", false)):
			_start_victory()
		var seq := int(snap.get("seq", 0))
		if seq != _vp_seq:
			_vp_seq = seq
			var raw: Variant = snap.get("event", {})
			if raw is Dictionary:
				event = raw
			var kind := str(event.get("kind", ""))
			if kind != "":
				_pose_attack(kind)
			elif _vp_dizzy and not was_dizzy:
				_pose_attack("dizzy")
		elif _vp_dizzy and not was_dizzy:
			_pose_attack("dizzy")
		if _near and not was_near and not bool(snap.get("ending", false)) and _show != null:
			_show.call("pose", "sink")
	var state := _vp_state()
	state["event"] = event
	var thrown: Variant = snap.get("throws", [])
	state["throws"] = thrown if thrown is Array else []
	return state


func _vp_state() -> Dictionary:
	var front := _net_front
	var rear := _net_rear
	if not ToonNet.networked() and _strafe_open > 0.0:
		front = _strafe_side == 0
		rear = _strafe_side == 1
	return {
		"doors": front or rear,
		"door_front": front,
		"door_rear": rear,
		"dizzy": _vp_dizzy,
		"near": _near,
		"hp": _boss_damage(),
		"pies": _pies_left,
		"attack": _pending,
	}


func _check_boss() -> void:
	_paint_bar()
	if _kind == "vp":
		return
	if _hp >= _max_hp and not _over:
		if _kind == "cfo" and _phase == "cranes":
			_phase = "flee"
			_rounds.call("start_flee")
			return
		if _kind == "cj" and _phase == "evidence":
			if _cj_won:
				return
			_cj_won = true
			if _rounds != null:
				_rounds.call("start_cj_victory", self)
			return
		if _kind == "ceo" and _phase == "seltzer":
			if _ceo_won:
				return
			_ceo_won = true
			if _rounds != null:
				_rounds.call("start_ceo_victory", self)
			return
		_go("reward")


func current_phase() -> String:
	return _phase


static var _stamp := 0


func _stamp_now() -> int:
	_stamp += 1
	return ToonNet.peer_id() * 100000 + _stamp


func magic_command(command: String) -> String:
	var parent := get_parent()
	var file := "" if parent == null else parent.scene_file_path.get_file()
	var before := _phase
	var reply := _run_magic(command)
	if _phase != before or _waiting_for != "":
		_publish_phase(file)
	return reply


func _follow_phase() -> void:
	var snap := ToonNet.latest("dev:boss")
	var serial := int(snap.get("serial", 0))
	if serial == 0 or serial == _phase_seen:
		return
	var parent := get_parent()
	var file := "" if parent == null else parent.scene_file_path.get_file()
	if String(snap.get("file", "")) != file or int(snap.get("district", -1)) != ToonNet.district_id() or String(snap.get("trip", "")) != _TRIPS.slug():
		return
	_phase_seen = serial
	var the_phase := String(snap.get("phase", ""))
	if the_phase != "" and the_phase != _phase and the_phase != _waiting_for:
		_go(the_phase)


func _publish_phase(file: String) -> void:
	var serial := _stamp_now()
	_phase_seen = serial
	ToonNet.share_dev("boss", {
		"file": file,
		"district": ToonNet.district_id(),
		"trip": _TRIPS.slug(),
		"phase": _waiting_for if _waiting_for != "" else _phase,
		"serial": serial,
	})


func _run_magic(command: String) -> String:
	var order := {
		"vp": ["intro", "cogs", "roll", "prepare2", "skele", "prepare3", "pies", "reward"],
		"cfo": ["intro", "cogs", "lesson", "cranes", "reward"],
		"cj": ["intro", "cogs", "cannons", "evidence", "reward"],
		"ceo": ["intro", "cogs", "banquet", "cogs2", "seltzer", "reward"],
	}
	if _kind == "crd":
		if command == "skip" and _phase == "intro":
			_skip_show()
			return "Skipped the opening."
		if command == "skip" and _phase == "cogs":
			_go("sabotage")
			return "Skipped the Cog battle."
		if command == "skip" and _phase == "sabotage":
			_go("cogs2")
			return "Skipped Sabotage."
		if command == "skip" and _phase == "cogs2":
			_go("review")
			return "Skipped the second Cog battle."
		if command == "skip" and _phase == "review":
			_go("reward")
			return "Skipped Peer Review."
		if command in ["final", "pie", "crane"] and _phase != "reward":
			_skip_show()
			_go("review")
			return "Skipped to the final round."
		if command in ["kill", "victory", "finish"] and _phase != "reward":
			_skip_show()
			_go("reward")
			return "Killed the boss."
		return "Cannot skip the %s state." % _phase
	var final_phase := {"vp": "pies", "cfo": "cranes", "cj": "evidence", "ceo": "seltzer"}
	if command == "start":
		_go("intro")
		return "Boss battle started."
	if command == "stop":
		return "This boss has no Frolic state yet."
	if command == "skip":
		if _kind == "cfo" and _phase == "lesson":
			# End the lesson the way its own Skip button does, so the cranes,
			# camera and toon are set up the same as after watching it.
			_skip_cfo_lesson()
			return "Skipped to cranes."
		var steps: Array = order.get(_kind, [])
		var index := steps.find(_phase)
		if index < 0 or index + 1 >= steps.size():
			return "Cannot skip the %s state." % _phase
		var next := String(steps[index + 1])
		_go(next)
		return "Skipped to %s." % next
	if command == "final" or command == "pie" or command == "crane":
		_go(String(final_phase.get(_kind, "reward")))
		return "Skipped to the final round."
	if command == "kill" or command == "victory" or command == "finish":
		_go("reward")
		return "Killed the boss."
	return ""


func say_for(text: String, seconds: float) -> void:
	_note = text
	_note_left = seconds


func _say(text: String) -> void:
	say_for(text, 1.8)


func _paint_bar() -> void:
	if _bar == null:
		return
	_bar.max_value = float(_max_hp)
	_bar.value = float(clampi(_hp, 0, _max_hp))


func _hurt(amount: int) -> void:
	var loadout := _loadout()
	if loadout == null or amount <= 0:
		return
	loadout.take_damage(amount)
	loadout.save()
	if loadout.hp <= 0:
		_defeat()


func _heal(amount: int) -> void:
	var loadout := _loadout()
	if loadout == null:
		return
	loadout.gain_hp(amount)
	loadout.save()


## The server takes the laff for the V.P.'s hits, so this only sees it afterwards.
func _watch_laff(delta: float) -> void:
	if not ToonNet.networked() or _phase != "pies" or _vp_ending:
		return
	_laff_wait -= delta
	if _laff_wait > 0.0:
		return
	_laff_wait = 0.5
	var loadout := _loadout()
	if loadout != null and loadout.hp <= 0:
		_defeat()


func _defeat() -> void:
	if _over:
		return
	if _rounds != null:
		_rounds.call("shutdown")
	_over = true
	_end_sabotage()
	# Same as a cog battle: the sad animation plays, then a playground.
	var host := get_parent()
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	var fight := host.get_node_or_null("StreetFight") if host != null else null
	if toon != null and fight != null and fight.has_method("_begin_sad"):
		if toon.has_method("hold_for_battle"):
			toon.call("hold_for_battle", true)
		fight.call("_begin_sad", ToonNet.peer_id(), {})
		return
	var the_arrival := load("res://scenes/playgrounds/playground_toon.gd")
	the_arrival.leave_sad(_playground_home())


func _loadout() -> ToonLoadout:
	return ToonLoadout.in_play()


func _journal() -> ToonTasks:
	return ToonTasks._live


## DistributedBossCogAI gives the Toons of a finished side their feet back, and the other
## battle takes them in when they walk up to it and there is room. They see it from here too.
func _watch_other_side() -> void:
	_side_slug = _battle_slug.replace("_a:", "_b:") if _battle_slug.contains("_a:") else _battle_slug.replace("_b:", "_a:")
	var rows: Array = ToonNet.latest("fights:%d:%s" % [ToonNet.district_id(), _side_slug]).get("rows", [])
	if rows.is_empty():
		return
	_sync_suits(rows[0])
	if _claim_side_fight(_kind, _battle_round, ""):
		_side_slug = ""
		_cj_hold = false


func fight_key() -> String:
	if _cj_hold and _side_slug != "":
		return "%d:%s" % [ToonNet.district_id(), _side_slug]
	if _fight_id == 0 or _battle_slug == "":
		return ""
	return "%d:%s" % [ToonNet.district_id(), _battle_slug]


func _watch_fight() -> void:
	var rows: Array = ToonNet.latest("fights:" + fight_key()).get("rows", [])
	var found: Dictionary = {}
	for item in rows:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == _fight_id:
			found = item
			break
	if found.is_empty():
		if not _fight_seen:
			return
		var alive := _loadout()
		_close_battle()
		if alive != null and alive.hp <= 0:
			return
		# handleBattleADone waits until battle B is gone, then rolls.
		if _partner_running():
			_cj_hold = true
			_title.text = "Battle Three" if _phase == "cogs2" else "Battle One"
			_body.text = "The other side is still fighting."
			return
		_advance_from_cogs()
		return
	_fight_seen = true
	_sync_suits(found)


## The room scene ships a fixed "Camera" for testing. When a cog battle ends,
## by winning or by a skip, nothing hands the view back, so that camera stayed
## on and the screen looked frozen. During the playable rounds, give the
## camera back to the toon whenever that fixed camera is the one showing.
func _keep_toon_camera() -> void:
	if not (_phase in ["cranes", "pies", "cannons", "evidence", "banquet", "seltzer", "sabotage", "review", "reward"]):
		return
	if _fight_id != 0:
		return
	var host := get_parent()
	if host == null:
		return
	var shown := get_viewport().get_camera_3d()
	if shown == null or shown.get_parent() != host or String(shown.name) != "Camera":
		return
	var toon := host.find_child("ToonCamera", true, false) as Camera3D
	if toon != null:
		toon.current = true


func _close_battle() -> void:
	if _fight_id != 0:
		# A skip or phase change can leave the battle running with the toon
		# still held in it. End it properly so the toon and camera come back.
		var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
		if fights != null and fights.has_method("end_fight"):
			fights.call("end_fight", _fight_id)
	_fight_id = 0
	_fight_seen = false
	if _layer != null:
		_layer.visible = true
	if _suits == null:
		return
	for child in _suits.get_children():
		if child == _cog_tags:
			continue
		if child is Node3D and _cog_tags != null:
			_cog_tags.release(child as Node3D)
		child.queue_free()


func _open_cj_sides() -> bool:
	# initializeBattles builds battle A and battle B, each from building 13.
	var left := _building_floor(13, false, 0)
	var right := _building_floor(13, false, 0)
	for key in ["active", "reserves"]:
		for cog in right.get(key, []):
			if cog is Dictionary:
				cog["id"] = int(cog.get("id", 0)) + 500
	var teams := _cj_teams()
	var side_a: Array = teams[0]
	var side_b: Array = teams[1]
	if side_a.is_empty() and not side_b.is_empty():
		var held := side_a
		side_a = side_b
		side_b = held
		var swapped := left
		left = right
		right = swapped
	if side_a.is_empty():
		return false
	if side_b.is_empty():
		_fold_reserves(left, right)
	var boss := Vector3(-2.798, -60.0, 0.0)
	var spot_a := _panda_world(boss + Vector3(0.0, -25.0, 0.0))
	var spot_b := _panda_world(boss + Vector3(0.0, 25.0, 0.0))
	# The Cogs come out from under him. Without a start they walked in from a
	# far corner of the building, which took half a minute.
	var under := _panda_world(boss)
	for plan in [left, right]:
		for cog in plan.get("active", []):
			if cog is Dictionary:
				cog["pos"] = [under.x, under.y, under.z]
	var mine := ToonNet.peer_id()
	var opened := _open_boss_side(left, side_a, 0, false, spot_a, 0.0, "cj")
	if not side_b.is_empty():
		var kept_id := _fight_id
		var kept_slug := _battle_slug
		if _open_boss_side(right, side_b, 1, false, spot_b, 180.0, "cj") and not side_b.has(mine):
			_fight_id = kept_id
			_battle_slug = kept_slug
			opened = kept_id != 0
		elif side_b.has(mine):
			opened = _fight_id != 0
	_title.text = "Battle One"
	_body.text = "The Chief Justice's cogs."
	return opened


## The server names a group's battles after its trip.
func _group_slug(slug: String) -> String:
	return "%s:%s" % [slug, _TRIPS.slug().get_slice(":", 1)] if ToonNet.networked() else slug


## The server picked this Toon's game to work out the Cogs for everyone.
func _open_for_group() -> void:
	if not ToonNet.networked() or _opened == _released or not (_phase == "cogs" or _phase == "cogs2" or _phase == "skele"):
		return
	var state := _TRIPS.boss_channel("boss")
	if int(state.get("n", 0)) != _released or int(state.get("opener", 0)) != ToonNet.peer_id():
		return
	_opened = _released
	match _kind:
		"vp":
			_open_vp_sides(_phase == "skele")
		"cfo":
			_open_cfo_sides()
		"cj":
			_open_cj_sides()
		"ceo":
			_open_ceo_sides(_phase == "cogs2")
		"crd":
			_open_crd_sides(_phase == "cogs2")


## generateSuits runs once for each side. (0, -25) and (0, 25) on the C.F.O. at
## (120, -230), heading 90.
func _open_cfo_sides() -> void:
	var left := _cfo_floor()
	var right := _cfo_floor()
	var teams := _cj_teams()
	for key in ["active", "reserves"]:
		for cog: Dictionary in right[key]:
			cog["id"] = int(cog["id"]) + 1500
	_open_boss_side(left, teams[0], 0, false, _panda_world(Vector3(145.0, -230.0, 0.0)), 90.0, "cfo")
	_open_boss_side(right, teams[1], 1, false, _panda_world(Vector3(95.0, -230.0, 0.0)), 270.0, "cfo")


## The first batch is nine Cogs a side, levels 9 to 12, and the highest one out
## first is a v3.0. The second is levels 11 and 12 and mostly v3.0s: six a side,
## less one for each machine the group broke.
func _open_crd_sides(second: bool) -> void:
	var size := _CRD_SECOND - clampi(_broken, 0, 3) if second else 0
	var left := _building_floor(18 if second else 17, false, 0, size)
	var right := _building_floor(18 if second else 17, false, 0, size)
	for key: String in ["active", "reserves"]:
		for cog: Dictionary in right[key]:
			cog["id"] = int(cog["id"]) + 500
	for plan: Dictionary in [left, right]:
		var top: Dictionary = {}
		for cog: Dictionary in plan["active"]:
			if top.is_empty() or int(cog["level"]) > int(top["level"]):
				top = cog
		StreetSuits.dress_v3(top)
		if second:
			var rest: Array = ((plan["active"] as Array) + (plan["reserves"] as Array)).filter(func(cog: Dictionary) -> bool: return cog != top)
			rest.shuffle()
			for index: int in ceili(float(size) * 0.6) - 1:
				StreetSuits.dress_v3(rest[index])
	var teams := _cj_teams()
	if (teams[1] as Array).is_empty():
		_fold_reserves(left, right)
	_open_boss_side(left, teams[0], 0, false, _CRD_CELLS[0], 0.0, "crd", 2 if second else 1)
	var kept_id := _fight_id
	var kept_slug := _battle_slug
	if not (teams[1] as Array).is_empty():
		_open_boss_side(right, teams[1], 1, false, _CRD_CELLS[1], 0.0, "crd", 2 if second else 1)
		if not (teams[1] as Array).has(ToonNet.peer_id()):
			_fight_id = kept_id
			_battle_slug = kept_slug


func _partner_running() -> bool:
	var prefix := ""
	if _kind == "cj" or _kind == "cfo":
		prefix = "boss_%s_1_" % _kind
	elif _kind == "crd":
		prefix = "boss_crd_%d_" % (2 if _phase == "cogs2" else 1)
	elif _kind == "vp":
		prefix = "boss_vp_%d_" % (2 if _phase == "skele" else 1)
	elif _kind == "ceo" and _phase == "cogs2":
		prefix = "boss_ceo_3_"
	elif _kind == "ceo":
		prefix = "boss_ceo_1_"
	if prefix == "" or not _battle_slug.begins_with(prefix):
		return false
	var district := ToonNet.district_id()
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	for side in ["a", "b"]:
		var slug := _group_slug(prefix + String(side))
		if slug == _battle_slug:
			continue
		if ToonNet.is_authority() and fights != null and fights.has_method("slug_active"):
			if bool(fights.call("slug_active", district, slug)):
				return true
			continue
		var rows: Array = ToonNet.latest("fights:%d:%s" % [district, slug]).get("rows", [])
		if not rows.is_empty():
			return true
	return false


func _cj_teams() -> Array:
	var peers := _seeded_order(_boss_peers())
	var num := mini(peers.size(), 8)
	var num_b := num / 2
	if num >= 4:
		num_b = (num + (_split_bit(peers) % 2)) / 2
	return [peers.slice(num_b, num), peers.slice(0, num_b)]


func _open_vp_sides(skeleton: bool) -> bool:
	var code := 10 if skeleton else 9
	if nerfed():
		code = 16 if skeleton else 15
	var left := _building_floor(code, skeleton, 0)
	var right := _building_floor(code, skeleton, 0)
	for key in ["active", "reserves"]:
		for cog in right.get(key, []):
			if cog is Dictionary:
				cog["id"] = int(cog.get("id", 0)) + 500
	var teams := vp_teams()
	var side_a: Array = teams[0]
	var side_b: Array = teams[1]
	if side_a.is_empty() and not side_b.is_empty():
		var held := side_a
		side_a = side_b
		side_b = held
		var swapped := left
		left = right
		right = swapped
	if side_a.is_empty():
		return false
	if side_b.is_empty():
		_fold_reserves(left, right)
	var mine := ToonNet.peer_id()
	# setBattlePos composes BossCogBattleA/B onto the VP heading of -90.
	# Side A faces +X, toward him. Side B's local 180 faces -X, toward him.
	var opened := _open_boss_side(left, side_a, 0, skeleton, null, -90.0)
	if not side_b.is_empty():
		var kept_id := _fight_id
		var kept_slug := _battle_slug
		if _open_boss_side(right, side_b, 1, skeleton, null, 90.0) and not side_b.has(mine):
			_fight_id = kept_id
			_battle_slug = kept_slug
			opened = kept_id != 0
		elif side_b.has(mine):
			opened = _fight_id != 0
	_title.text = "Battle Two" if skeleton else "Battle One"
	_body.text = "The V.P.'s skelecogs." if skeleton else "The V.P.'s cogs."
	if _show != null:
		_show.call("music", "battle2" if skeleton else "battle")
	return opened


func _fold_reserves(plan: Dictionary, extra: Dictionary) -> void:
	# An empty side's suits wait in reserve and join as soon as a spot opens.
	var reserves: Array = plan.get("reserves", [])
	for cog in extra.get("active", []):
		if cog is Dictionary:
			cog["join"] = 0
			reserves.append(cog)
	for cog in extra.get("reserves", []):
		if cog is Dictionary:
			reserves.append(cog)
	plan["reserves"] = reserves


func reset_vp_teams() -> void:
	_vp_teams.clear()


func vp_teams() -> Array:
	if _vp_teams.is_empty():
		_vp_teams = _divide_boss_toons()
	return _vp_teams


func _divide_boss_toons() -> Array:
	# Same split on every client. Storm Sellbot puts finished suits first, then alternates.
	var peers := _seeded_order(_boss_peers())
	var num := mini(peers.size(), 8)
	var team_a: Array = []
	var team_b: Array = []
	if nerfed():
		var ordered: Array = []
		var rentals: Array = []
		for id in peers.slice(0, num):
			if _rental_suit(int(id)):
				rentals.append(id)
			else:
				ordered.append(id)
		ordered.append_array(rentals)
		for index in ordered.size():
			if index % 2 == 0:
				team_a.append(ordered[index])
			else:
				team_b.append(ordered[index])
	else:
		var num_b := num / 2
		if num >= 4:
			num_b = (num + (_split_bit(peers) % 2)) / 2
		team_b = peers.slice(0, num_b)
		team_a = peers.slice(num_b, num)
	return [team_a, team_b]


func _rental_suit(peer: int) -> bool:
	if peer == ToonNet.peer_id():
		return not DisguisePage.suit_complete(3)
	return not bool(ToonNet.latest("toon:%d" % peer).get("suit_ready", false))


## The number this group's prizes are drawn from. 0 when playing alone.
func _gift() -> int:
	return int(_TRIPS.mine().get("gift", 0)) if ToonNet.networked() else 0


func _sellbot_rentals() -> int:
	var count := 0
	# He is caged before everyone has walked in, so count who rode up.
	var riders: Array = _TRIPS.mine().get("riders", []) if ToonNet.networked() else []
	for id in (riders if not riders.is_empty() else _boss_peers()):
		if _rental_suit(int(id)):
			count += 1
	return count


## getToonDifficulty. The boss uses the party's average promotions in its department.
func _party_average(dept: int) -> float:
	var total := 0.0
	var count := 0.0
	for id in _boss_peers():
		total += _peer_promotions(int(id), dept)
		count += 1.0
	if count < 1.0:
		return float(DisguisePage.promotions(dept))
	return minf(total / count, 77.0)


func _peer_promotions(peer: int, dept: int) -> float:
	if peer == ToonNet.peer_id():
		return float(DisguisePage.promotions(dept))
	var raw: Variant = ToonNet.latest("toon:%d" % peer).get("boss_promos", [])
	if raw is Array and dept >= 0 and dept < (raw as Array).size():
		return float(int((raw as Array)[dept]))
	return 0.0


## calcAndSetBattleDifficulty. Five tiers, then one more pink slip than the tier.
func _ceo_slips() -> int:
	var tiers := 5
	var difficulty := int(_party_average(0) / 77.0 * float(tiers))
	if difficulty >= tiers:
		difficulty = tiers - 1
	return difficulty + 1


func _play_promotion() -> void:
	if _layer == null:
		return
	var panel := RewardPanel.new()
	panel.name = "PromotionFanfare"
	panel.z_index = 40
	_layer.add_child(panel)
	await panel.promotion_fanfare(_dept)
	if is_instance_valid(panel):
		panel.queue_free()


func _seeded_order(peers: Array) -> Array:
	var copy: Array = peers.duplicate()
	copy.sort()
	var state := 1
	for id in copy:
		state = int((int(state) * 1103515245 + int(id) + 12345) & 0x7fffffff)
	for index in range(copy.size() - 1, 0, -1):
		state = int((int(state) * 1103515245 + 12345) & 0x7fffffff)
		var swap := state % (index + 1)
		var held: Variant = copy[index]
		copy[index] = copy[swap]
		copy[swap] = held
	return copy


func _split_bit(peers: Array) -> int:
	var state := 1
	for id in peers:
		state = int((int(state) * 1103515245 + int(id)) & 0x7fffffff)
	return state


func _boss_peers() -> Array:
	# The sides are drawn from whoever was there when the round opened.
	var team: Array = _TRIPS.boss_channel("boss").get("team", [])
	return team.duplicate() if team.has(ToonNet.peer_id()) else Array(_TRIPS.boss_peers())


func _boss_rider(peer: int) -> Dictionary:
	if peer == ToonNet.peer_id():
		var avatar := _avatar()
		var loadout := _loadout()
		return {
			"id": peer,
			"name": String(avatar.call("battle_name")) if avatar != null else "Toon",
			"hp": loadout.hp if loadout != null else 15,
			"max_hp": loadout.max_hp if loadout != null else 15,
		}
	var state := ToonNet.latest("toon:%d" % peer)
	return {
		"id": peer,
		"name": String(state.get("name", "Toon")),
		"hp": int(state.get("hp", 15)),
		"max_hp": int(state.get("max_hp", 15)),
	}


## showSuitsJoining. The V.P.'s and C.F.O.'s Cogs come out of the boss.
func _cog_spawn(round_number: int, side := 0) -> Variant:
	if _kind == "crd":
		return _CRD_TUBES[side]
	if _kind == "cfo":
		return _panda_world(Vector3(120.0, -230.0, 0.0))
	if _kind == "cj":
		# Out from under him, each battle's Cogs on their own side.
		return _panda_world(Vector3(-2.798, -52.0 if side == 1 else -68.0, 0.0))
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if _kind == "vp" and fights != null:
		return fights.call("_vp_spawn_point", {"boss_round": round_number})
	return null


func _open_boss_side(plan: Dictionary, peers: Array, side: int, skeleton: bool, spot: Variant = null, yaw := 180.0, slug_kind := "vp", round_override := 0) -> bool:
	if peers.is_empty():
		return false
	if ToonNet.networked():
		var at := _panda_world(Vector3(25.0 if side == 1 else -25.0, 60.0 if skeleton else -35.0, 18.0 if skeleton else 0.0))
		_TRIPS.send("open", {
			"side": side, "round": round_override if round_override > 0 else (2 if skeleton else 1),
			"peers": peers, "active": plan.get("active", []), "reserves": plan.get("reserves", []),
			"origin": spot if spot is Vector3 else at, "yaw": yaw,
			"spawn": _cog_spawn(round_override if round_override > 0 else (2 if skeleton else 1), side),
		})
		return true
	var riders: Array = []
	for seat in peers.size():
		var rider: Dictionary = _boss_rider(int(peers[seat]))
		rider["seat"] = seat
		riders.append(rider)
	var round_number := round_override if round_override > 0 else (2 if skeleton else 1)
	_battle_round = round_number
	_battle_slug = "boss_%s_%d_%s" % [slug_kind, round_number, "b" if side == 1 else "a"]
	var depth := 60.0 if skeleton else -35.0
	var height := 18.0 if skeleton else 0.0
	# BossCogBattleAPosHpr / B, composed with the boss heading of -90.
	var origin := _panda_world(Vector3(25.0 if side == 1 else -25.0, depth, height))
	if spot is Vector3:
		origin = spot
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights == null or not fights.has_method("open_roster"):
		return false
	var fight_id := int(fights.call(
		"open_roster",
		ToonNet.district_id(),
		_battle_slug,
		plan.get("active", []),
		plan.get("reserves", []),
		riders,
		origin,
		yaw,
		0,
		[origin.x, origin.y, origin.z],
		false,
		0,
		round_number,
		_cog_spawn(round_number, side) if _kind in ["crd", "cj"] else null
	))
	if fight_id == 0:
		return false
	_fight_id = fight_id
	_fight_seen = false
	if _layer != null:
		_layer.visible = false
	return true


func _claim_ceo_fight() -> void:
	var round_number := 3 if _phase == "cogs2" else 1
	_claim_side_fight("ceo", round_number, "")


func _claim_cj_fight() -> void:
	_claim_side_fight("cj", 1, "")


func _claim_vp_fight() -> void:
	var round_number := 2 if _phase == "skele" else 1
	_claim_side_fight("vp", round_number, "battle2" if round_number == 2 else "battle")


func _claim_side_fight(kind: String, round_number: int, music: String) -> bool:
	for side in ["a", "b"]:
		var slug := _group_slug("boss_%s_%d_%s" % [kind, round_number, side])
		var key := "%d:%s" % [ToonNet.district_id(), slug]
		var rows: Array = ToonNet.latest("fights:" + key).get("rows", [])
		for item in rows:
			if not (item is Dictionary):
				continue
			var fight: Dictionary = item
			for toon in (fight.get("toons", []) as Array) + (fight.get("joiners", []) as Array):
				if toon is Dictionary and int((toon as Dictionary).get("id", -1)) == ToonNet.peer_id():
					_fight_id = int(fight.get("id", 0))
					_battle_slug = slug
					_battle_round = round_number
					_fight_seen = false
					if _layer != null:
						_layer.visible = false
					if music != "" and _show != null:
						_show.call("music", music)
					return true
	return false


func _panda_world(panda: Vector3) -> Vector3:
	var host := get_parent()
	var geom := host.get_node_or_null("Geometry") as Node3D if host != null else null
	if geom == null:
		return panda
	# The room glb root turns panda (x, y, z) into Godot (x, z, -y).
	# Geometry itself is only the scene offset, so a battle parked on it
	# sits under the floor.
	for room_name in ["SellbotVp", "CashbotCfo", "LawbotCj", "BossbotCeo"]:
		var converted := geom.get_node_or_null(room_name) as Node3D
		if converted != null:
			return converted.to_global(panda)
	return geom.to_global(panda)


func _open_battle(active: Variant, reserves: Variant, round_number: int) -> bool:
	var cogs: Array = active if active is Array else []
	var waiting: Array = reserves if reserves is Array else []
	if cogs.is_empty():
		return false
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	var avatar := _avatar()
	var loadout := _loadout()
	if fights == null or avatar == null or loadout == null or not fights.has_method("open_roster"):
		return false
	_battle_round = round_number
	_battle_slug = "boss_%s_%d" % [_kind, round_number]
	var origin: Vector3 = avatar.call("battle_point")
	var yaw := 180.0
	if _kind == "cfo" and round_number == 1:
		# initializeBattles(1, CashbotBossBattleOnePosHpr): the cell sits at
		# BossCogBattleAPosHpr (0, -25) composed onto the C.F.O. at
		# (120, -230) heading 90, so (145, -230), facing heading 90.
		origin = _panda_world(Vector3(145.0, -230.0, 0.0))
		yaw = 90.0
	var rider := {
		"id": ToonNet.peer_id(),
		"name": String(avatar.call("battle_name")),
		"hp": loadout.hp,
		"max_hp": loadout.max_hp,
	}
	var fight_id := int(fights.call(
		"open_roster",
		ToonNet.district_id(),
		_battle_slug,
		cogs,
		waiting,
		[rider],
		origin,
		yaw,
		0,
		[origin.x, origin.y, origin.z],
		false,
		0,
		round_number,
		_cog_spawn(round_number)
	))
	if fight_id == 0:
		return false
	_fight_id = fight_id
	_fight_seen = false
	if _layer != null:
		_layer.visible = false
	return true


## A Cog looks beside itself for the board that draws its name and the balloon
## that says its attack. The street has one, and a boss room needs its own.
func _prepare_cog_tags() -> void:
	_cog_tags = Nametags.new()
	_cog_tags.name = "CogNames"
	_suits.add_child(_cog_tags)
	var layer := CanvasLayer.new()
	layer.name = "CogNametags"
	layer.layer = 0  # Under the screen UI.
	add_child(layer)
	_cog_tags.layer = layer


func _sync_suits(fight: Dictionary) -> void:
	if _suits == null:
		return
	var wanted := {}
	for item in fight.get("cogs", []):
		if item is Dictionary:
			wanted[int((item as Dictionary).get("id", 0))] = item
	var have := {}
	for child in _suits.get_children():
		if child == _cog_tags:
			continue
		have[int(child.get_meta("do_id", 0))] = child
	# A beaten Cog stays only while its last animation plays. Nothing else takes it away
	# here, and the next Cog would walk into the same spot and stand inside it.
	var stage := get_parent().get_node_or_null("StreetFight")
	var showing := stage != null and bool(stage.call("_movie_playing"))
	for id in have.keys():
		if wanted.has(int(id)):
			continue
		var actor: Variant = have[id]
		if showing and actor is Node and bool((actor as Node).get_meta("in_fight", false)):
			continue
		if actor is Node:
			(actor as Node).queue_free()
	for id in wanted.keys():
		if have.has(int(id)):
			continue
		var cog: Dictionary = wanted[id]
		var body := StreetCog.new()
		body.name = "BossCog%d" % int(id)
		_suits.add_child(body)
		body.present(cog, {})
		body.set_meta("do_id", int(id))
		var at := _slot_point(cog.get("from", cog.get("slot", [])))
		var face := 0.0
		if cog.has("from_h"):
			face = deg_to_rad(float(cog["from_h"]))
		# The V.P.'s Cogs start small and grow as they walk out of him.
		if _kind == "vp" and (String(fight.get("state", "")) == "faceoff" or int(id) in (fight.get("joining", []) as Array)):
			body.scale *= (3.8 / maxf(float(cog.get("height", 4.0)), 0.5))
		body.hold_fight(true, at, face)


func _battle_plan(hard: bool, skeleton: bool) -> Dictionary:
	if _kind == "vp" and skeleton:
		var skele := _building_floor(16 if nerfed() else 10, true, 0)
		skele["title"] = "Battle Two"
		skele["blurb"] = "The V.P.'s skelecogs."
		skele["round"] = 2
		return skele
	if _kind == "vp":
		var sellbots := _building_floor(15 if nerfed() else 9, false, 0)
		sellbots["title"] = "Battle One"
		sellbots["blurb"] = "The V.P.'s cogs."
		sellbots["round"] = 1
		return sellbots
	if _kind == "cfo":
		var merged := _cfo_floor()
		merged["title"] = "Battle One"
		merged["blurb"] = "The C.F.O.'s cogs and skelecogs."
		merged["round"] = 1
		return merged
	if _kind == "cj":
		var lawyers := _building_floor(13, false, 0)
		lawyers["title"] = "Battle One"
		lawyers["blurb"] = "The Chief Justice's cogs."
		lawyers["round"] = 1
		return lawyers
	if hard:
		var diners := _diner_floor()
		diners["title"] = "Battle Three"
		diners["blurb"] = "The cogs who were not fed three times, and two level 12 v2.0s."
		diners["round"] = 3
		return diners
	var waiters := _building_floor(14, false, 1)
	_fill_active(waiters)
	waiters["title"] = "Battle One"
	waiters["blurb"] = "The C.E.O.'s cogs."
	waiters["round"] = 1
	return waiters


func _cfo_floor() -> Dictionary:
	var plain := _building_floor(11, false, 0)
	var bones := _building_floor(12, true, 0)
	var active: Array = plain.get("active", [])
	active.append_array(bones.get("active", []))
	active.shuffle()
	var reserves: Array = plain.get("reserves", [])
	reserves.append_array(bones.get("reserves", []))
	while active.size() > 4:
		var extra: Dictionary = active.pop_back()
		extra["join"] = 100
		reserves.append(extra)
	reserves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("join", 100)) < int(b.get("join", 100))
	)
	return {"active": active, "reserves": reserves}


func _fill_active(plan: Dictionary) -> void:
	var active: Array = plan.get("active", [])
	var reserves: Array = plan.get("reserves", [])
	if active.size() + reserves.size() < 4:
		return
	while active.size() < 4 and not reserves.is_empty():
		var pulled: Dictionary = reserves.pop_back()
		pulled.erase("join")
		active.append(pulled)
	plan["active"] = active
	plan["reserves"] = reserves


func _diner_floor() -> Dictionary:
	var active: Array = []
	for index in 2:
		active.append(_make_cog("c", 12, 8, false, 1, 9000 + index))
	var reserves: Array = []
	for index in _stuffed.size():
		if _stuffed[index]:
			continue
		var cog_type := clampi(_diner_level - 4, 1, 8)
		var cog := _make_cog("c", _diner_level, cog_type, false, 1, 9100 + index)
		cog["join"] = 100
		reserves.append(cog)
	return {"active": active, "reserves": reserves}


## size asks for exactly that many Cogs. Otherwise the pool decides.
func _building_floor(code: int, skeleton: bool, revives: int, size: int = 0) -> Dictionary:
	var info: Dictionary = _floor_row(code)
	var pool := randi_range(int(info["pool"]), int(info["pool"]))
	var suit_min := int(info["min"])
	var suit_max := int(info["max"])
	var levels: Array[int] = []
	while pool >= suit_min and levels.size() < (size - 1 if size > 0 else 8):
		var picked := randi_range(suit_min, mini(pool, suit_max))
		levels.append(picked)
		pool -= picked
	levels.append(randi_range(int(info["boss"]), int(info["boss"])))
	levels.sort()
	var num_active := randi_range(1, mini(4, levels.size()))
	if levels.size() > 1:
		var boss_at := levels.size() - 1
		var spot := 0 if num_active == 1 else maxi(num_active - 2, 0)
		var swapped := levels[spot]
		levels[spot] = levels[boss_at]
		levels[boss_at] = swapped
	var active: Array = []
	for index in range(num_active - 1, -1, -1):
		active.append(_make_cog(_letter, levels[index], 0, skeleton, revives, code * 100 + active.size()))
	var reserves: Array = []
	var chances: Array[int] = []
	var reserve_count := levels.size() - num_active
	for _index in reserve_count:
		chances.append(randi_range(1, 100))
	chances.sort()
	for index in reserve_count:
		var cog := _make_cog(_letter, levels[num_active + index], 0, skeleton, revives, code * 100 + 20 + index)
		cog["join"] = chances[index]
		reserves.append(cog)
	return {"active": active, "reserves": reserves}


func _floor_row(code: int) -> Dictionary:
	var rows := {
		9: {"min": 1, "max": 12, "boss": 12, "pool": 67},
		10: {"min": 8, "max": 12, "boss": 12, "pool": 100},
		11: {"min": 1, "max": 12, "boss": 12, "pool": 100},
		12: {"min": 8, "max": 12, "boss": 12, "pool": 150},
		13: {"min": 8, "max": 12, "boss": 12, "pool": 275},
		14: {"min": 9, "max": 12, "boss": 12, "pool": 206},
		15: {"min": 1, "max": 5, "boss": 5, "pool": 33},
		16: {"min": 4, "max": 5, "boss": 5, "pool": 50},
		17: {"min": 9, "max": 12, "boss": 12, "pool": 275},
		18: {"min": 11, "max": 12, "boss": 12, "pool": 275},
	}
	return rows.get(code, rows[9])


func _ceo_table() -> Dictionary:
	var rank := _own_ceo_rank()
	if ToonNet.networked():
		rank = clampi(int(_TRIPS.boss_channel("ceo-field").get("rank", rank)), 0, 4)
	# BossbotBossDifficultySettings: tables, diners per table, diner level.
	var rows: Array = [
		{"tables": 8, "diners": 4, "level": 11},
		{"tables": 9, "diners": 5, "level": 12},
		{"tables": 10, "diners": 6, "level": 11},
		{"tables": 8, "diners": 8, "level": 12},
		{"tables": 13, "diners": 5, "level": 12},
	]
	var picked: Dictionary = rows[rank]
	picked["rank"] = rank
	picked["hungry"] = [30, 28, 26, 24, 22][rank]
	picked["eat"] = [25, 26, 27, 28, 29][rank]
	picked["flat"] = [3, 6, 7, 8, 9][rank]
	return picked


func _open_ceo_sides(diners: bool) -> bool:
	var boss := Vector3(0.0, 355.0, 0.0)
	var round_number := 3 if diners else 1
	var left: Dictionary
	var right: Dictionary
	if diners:
		left = {"active": [], "reserves": []}
		for index in 2:
			(left["active"] as Array).append(_make_cog("c", 12, 8, false, 1, 900 + index))
		var spare := 0
		for row in _diner_rows:
			if String(row.get("status", "")) == "dead":
				continue
			spare += 1
			var tier := clampi(int(row.get("level", 11)) - 4, 1, 8)
			(left["reserves"] as Array).append(_make_cog("c", int(row.get("level", 11)), tier, false, 1, 1000 + spare))
		right = {"active": [], "reserves": []}
	else:
		# SUIT_BLDG_INFO_REVIVES. The waiters are v2.0 Cogs, and get up once.
		left = _building_floor(14, false, 1)
		right = _building_floor(14, false, 1)
		# These are the waiters of the banquet, though they wear their own suits.
		for cog: Dictionary in left["active"] + left["reserves"] + right["active"] + right["reserves"]:
			cog["serves"] = true
		for key in ["active", "reserves"]:
			for cog in right.get(key, []):
				if cog is Dictionary:
					cog["id"] = int(cog.get("id", 0)) + 700
		# invokeSuitPlanner pulls reserves into the fight until four are active.
		_fill_active(left)
		_fill_active(right)
	var teams := _cj_teams()
	var side_a: Array = teams[0]
	var side_b: Array = teams[1]
	if side_a.is_empty() and not side_b.is_empty():
		var held := side_a
		side_a = side_b
		side_b = held
		var swapped := left
		left = right
		right = swapped
	if side_a.is_empty():
		return false
	if diners and not side_b.is_empty():
		var pool: Array = (left["active"] as Array).duplicate()
		pool.append_array(left["reserves"] as Array)
		if pool.size() >= 2:
			right = {"active": [pool.pop_back()], "reserves": []}
			left = {"active": [pool.pop_front()], "reserves": pool}
	elif side_b.is_empty():
		_fold_reserves(left, right)
	var shift := Vector3(20.0, -240.0, 0.0) if diners else Vector3(20.0, -400.0, 0.0)
	var spot_a := _panda_world(boss + Vector3(shift.x, shift.y, 0.0))
	var spot_b := _panda_world(boss + Vector3(-shift.x, shift.y, 0.0))
	var mine := ToonNet.peer_id()
	var opened := _open_boss_side(left, side_a, 0, false, spot_a, 0.0, "ceo", round_number)
	if not side_b.is_empty():
		var kept_id := _fight_id
		var kept_slug := _battle_slug
		if _open_boss_side(right, side_b, 1, false, spot_b, 0.0, "ceo", round_number) and not side_b.has(mine):
			_fight_id = kept_id
			_battle_slug = kept_slug
			opened = kept_id != 0
		elif side_b.has(mine):
			opened = _fight_id != 0
	_title.text = "Battle Three" if diners else "Battle One"
	_body.text = "The diners who are still standing." if diners else "The waiters."
	return opened


func _scaled_level(base: int) -> int:
	if _party_size <= 0:
		_party_size = maxi(_boss_peers().size(), 1)
	return preload("res://scenes/cog_hq/party_scale.gd").level(base, _party_size)


func _make_cog(dept: String, level: int, forced_type: int, skeleton: bool, revives: int, cog_id: int) -> Dictionary:
	var cog_type := forced_type
	if cog_type <= 0:
		cog_type = _COG_LEVELS.pick_type(level)
	var shown := _scaled_level(level)
	var found := _catalog_cog(dept, cog_type)
	var hp := Cog.hp_for_level(shown)
	level = shown
	return {
		"id": 800000 + cog_id,
		"code": String(found.get("code", "f")),
		"name": "Skelecog" if skeleton else String(found.get("name", "Cog")),
		"dept": dept,
		"body": String(found.get("body", "c")),
		"height": float(found.get("height", 4.0)),
		"scale": float(found.get("scale", 1.0)),
		"level": level,
		"hp": hp,
		"max": hp,
		"skeleton": skeleton,
		"revives": revives,
		"noted": false,
	}


func _catalog_cog(dept: String, cog_type: int) -> Dictionary:
	_load_catalog()
	for item in _boss_catalog:
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		if String(cog.get("dept", "")) == dept and int(cog.get("type", 0)) == cog_type:
			return cog
	return {}


static var _boss_catalog: Array = []
static var _boss_gen := -1


func _load_catalog() -> void:
	if _boss_gen == CogCatalog.generation() and not _boss_catalog.is_empty():
		return
	var rows: Variant = CogCatalog.data().get("cogs", [])
	if rows is Array:
		_boss_catalog = rows
		_boss_gen = CogCatalog.generation()


func _slot_point(raw: Variant) -> Vector3:
	if raw is Array and (raw as Array).size() >= 3:
		var row: Array = raw
		return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return Vector3.ZERO


func _avatar() -> Node:
	var host := get_parent()
	if host == null:
		return null
	for child in host.get_children():
		if child.has_method("battle_name"):
			return child
	return null


func _button(text: String, the_call: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(the_call)
	_row.add_child(button)
	return button


func _clear_row() -> void:
	if _row == null:
		return
	for child in _row.get_children():
		if child is BaseButton:
			child.disabled = true
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
		child.queue_free()
