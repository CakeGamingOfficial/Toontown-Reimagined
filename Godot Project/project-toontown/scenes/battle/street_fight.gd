extends Node

## The street copy of a battle. The server decides the round. This shows the
## face-off, the gag each toon picked, and then plays the movie.

const _FEATS := preload("res://scenes/achievements/achievements.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _TOUCH := preload("res://scenes/cogs/cog_touch.gd")
const _SAFE := preload("res://scenes/streets/safe_spot.gd")
const _JOIN := preload("res://scenes/battle/join_walk.gd")
## BattleBase.suitSpeed. createAdjustInterval times each suit by its own distance.
const _TELL := preload("res://scenes/battle/phase_tell.gd")
const _FRAME := preload("res://scenes/battle/battle_frame.gd")
## A Toon with its ears.
const _TOON_TALL := 4.6
const _LEGS := 2.0
const _PLATE_GAP := 16.0
## How far from the top of the screen that row is. Over a gag card the Cogs need what is under it.
const _ROW_TOP := 18.0
const _ROW_TOP_OPEN := 28.0
## How much of every Cog shows over a gag card, from the head down.
const _COG_SHOWN := 0.36
## And how far down the heads of the Toons may be, so that they can be seen through their cards.
const _TOON_HEADS := 0.87
## How high on the screen the highest head is with a gag card.
const _HEADS_UP := -0.03
## The least of the screen's height that the Cogs can still be seen in over the card.
const _LEAST_ROOM := 0.12
## The room under the row of health plates for what hangs on them.
const _UNDER_PLATES := 0.02
const SUIT_SPEED := 4.8
# A lone Cog farther than this from its place in the line has the camera to itself.
const _WALKER_NEAR := 2.0
const _WALKER_FAR := 7.0
# The battle camera was made for a 4 by 3 screen, and a wider one only cuts off more of the top.
const _OLD_ASPECT := 4.0 / 3.0
# How high up on the screen a Cog's head may be, from 0 in the middle to 1 at the edge. The
# health card and the effects under it go above that.
const _HEAD_LINE := 0.6
## How long a Toon who bumped into a battle waits for the server to say yes.
const _ANSWER_BY := 3.0
## Movie.play runs for anyone who can see the battle. The camera track is
## added only when the local toon is pending or active.
const WATCH_REACH := 60.0
const BATTLE_MUSIC := "res://assets/audio/battle/encntr_general_bg.mp3"
## CogHQLoader battleMusic. Every fight in a Cog HQ and its facilities plays this.
const _HQ_MUSIC := "res://assets/cog_hq/audio/encntr_suit_winning.ogg"
const _HQ_SCENES := "res://scenes/cog_hq/"
const _FIGHTS := preload("res://scenes/battle/street_fights.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _MINI := preload("res://scenes/battle/mini_boss.gd")
const _LATE := preload("res://scenes/battle/late_cog.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _NIGHT := preload("res://scenes/battle/night_audit.gd")
const _SNAP := preload("res://scenes/battle/cold_snap.gd")
const _SNOW := preload("res://scenes/battle/snow_show.gd")
const _MANAGE := preload("res://scenes/battle/middle_manager.gd")
const _THINK := preload("res://scenes/battle/think_tank.gd")
const _WET := preload("res://scenes/battle/wet_blanket.gd")
const _HEAT := preload("res://scenes/battle/under_pressure.gd")
const _DUST := preload("res://scenes/battle/dust_up.gd")
const _LOCK := preload("res://scenes/battle/lockdown.gd")
const _LOCK_KIT := preload("res://scenes/cogs/lock_kit.gd")
const _KIT := preload("res://scenes/cogs/sweep_kit.gd")
const _TIMBER := preload("res://scenes/battle/timber_show.gd")
const _BOSS_PLACES := preload("res://scenes/buildings/boss_places.gd")
## Which Facility Boss waits at the end of each kind of trip, as the Cog Gallery calls them.
const _FACILITY_BOSS: Dictionary = {"factory": "foreman", "mint": "supervisor", "office": "clerk", "course": "president", "blueprint": "warden"}
const _COG_CARD := preload("res://scenes/battle/cog_card.gd")
const _EFFECTS := preload("res://scenes/battle/cog_effects.gd")
const _SPOT := preload("res://scenes/battle/spotlight.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _SKILLS := preload("res://scenes/know_how/battle_skills.gd")
const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _SUMMARY := preload("res://scenes/battle/run_summary.gd")
const _SOURCES := preload("res://scenes/quests/boost_sources.gd")
## How long the Toons dance when no card follows.
const _DANCE_ONLY := 2.4
const _NOTICE := preload("res://scenes/battle/battle_notice.gd")
## The battle log's ink for each kind of line.
const _LOG_HEAD := Color(0.75, 0.4, 0.0)
const _LOG_TOON := Color(0.1, 0.42, 0.75)
const _HEAL_INK := Color(0.0, 0.9, 0.0)
## What a Know-How skill says over a Toon.
const _SKILL_INK := Color(1.0, 0.82, 0.2)
const _BUGLE := "res://assets/audio/battle/AA_sound_bugle.ogg"
const _LOG_COG := Color(0.72, 0.12, 0.12)
const _LOG_MISS := Color(0.45, 0.42, 0.42)
const BATTLE_VOLUME := 0.9
const PLACE_VOLUME := 0.8
const _LOSE := "res://assets/audio/battle/ENC_Lose.ogg"
const _WIN := "res://assets/audio/sfx/ENC_Win.mp3"
const _ARRIVAL := preload("res://scenes/playgrounds/playground_toon.gd")
const _CAMERA := preload("res://scenes/battle/battle_camera.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _FACTORY := preload("res://scenes/cog_hq/factory_props.gd")
const _FACTORY_RIDE := preload("res://scenes/cog_hq/factory_elevator.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
## The bonus for the last Cog in each D.A. office, A to D.
const _OFFICE_NOTICES: PackedInt32Array = [75, 150, 225, 300]
const _MINT_RIDE := preload("res://scenes/cog_hq/mint_elevator.gd")
## Toon.getDiedInterval: lose, ENC_Lose at 2s, then a 1.5s shrink starting at 5.333.
const _LOSE_SHRINK := 5.333
const _LOSE_END := 6.833
## A toon speeds up over the first moment of the run in and slows over the last.
const _RUN_START := 0.18
const _RUN_STOP := 0.3
## The start each toon gets on the next, and the hop when the Cog speaks up.
const _RUN_GAP := 0.16
const _STARTLE_AT := 0.45
const _STARTLE_FOR := 0.42
const _PUFF_GAP := 0.1
const _PUFF_LIFE := 0.5

var _layer: CanvasLayer
var _gift_token := ""
var _banner: _NOTICE
## The Cogs on their way to this battle, and the ones the Toon does not want to be told about.
var _on_the_way := {}
var _waved := {}
var _waved_fight := -1
## PlayByPlayText. The name of the attack a Cog is using.
var _attack_note: Label
var _saver_spoke := ""
var _ordered_at := -100000
var _hud: BattleHud
var _reward: RewardPanel
var _menu: BattleMenu
var _fight: Dictionary = {}
var _asking := false
var _ask_seq := -1
var _pending := Vector2i(-1, -1)
var _draft_target := -999
## The cog this toon has already sent a gag at, until the round starts.
var _sent_cog := -1
var _ring: MeshInstance3D
var _ring_cog := -1
var _ring_age := 0.0
var _need_target := false
var _sos_toons := false
var _sent_seq := -1
var _redo_token := -1
var _running_home := false
var _flee_pin: Dictionary = {}
var _spent_seq := -1
## The fight the district was told this Toon's Know-How skills for.
var _told_fight := 0
## The round whose Rally was shown.
var _rally_seen := ""
var _movie_seq := -1
var _show_gen := 0
var _gags
var _shown: Dictionary = {}
## ~laff while this round is open. The battle's copy wins until the server echo matches.
var _laff_hold := Vector2i(-1, -1)
## The laff, the most laff and the round that were saved last.
var _laff_kept := Vector3i(-1, -1, -1)
var _laff_seq := -2
## Follows the battle for ToonTasks about gags, turns and getting hit.
var _task_watch := preload("res://scenes/quests/taskline/battle_watch.gd").new()
var _credited_fight := -1
var _credited: Dictionary = {}
var _cool := 0.0
var _music: AudioStreamPlayer
var _place: AudioStreamPlayer
var _in_it := false
var _clock_key := ""
var _clock_left := 0.0
var _clock_posted := 0.0
var _clock_age := 0.0
var _line_key := ""
var _line_left := 0.0
var _line_posted := 0.0
var _line_age := 0.0
var _ask_wait := 0.0
## Where the toon was last frame, and whether that is known.
var _stood := Vector3.ZERO
var _stood_known := false
var _saved_fov := -1.0
var _saved_near := 0.05
var _reward_key := ""
var _reward_token := 0
var _unsaid: Array = []
## The finished battles whose rewards are already in the Toon's pockets. Two can be over at once.
var _paid: Dictionary[String, bool] = {}
var _factory_key := ""
var _spoils_key := ""
var _mint_key := ""
var _bounty_key := 0
var _dance := 0.0
var _win: AudioStreamPlayer
var _dying := false
var _sad_started: Dictionary = {}
var _face_key := ""
var _face_left := 0.0
var _face_posted := 0.0
var _face_age := 0.0
var _face_elapsed := 0.0
var _reserve_key := ""
var _march_key := ""
var _march_age := 0.0
var _march_frame := -1
var _reserve_left := 0.0
var _reserve_posted := 0.0
var _reserve_age := 0.0
var _reserve_frame := -1
var _reserve_now := 0.0
var _face_from: Dictionary = {}
## Toons on their way into a face-off: the heading they show, their eyes, and
## the dust at their heels. _settle_entrances clears each one afterwards.
var _entrances: Dictionary = {}
var _puff_look: StandardMaterial3D
var _face_spoke := ""
var _vp_door_token := ""
var _cog_cards: Dictionary = {}
## A Toon whose numbers changed and are not saved yet, and in how many frames they will be.
var _unsaved: ToonLoadout
var _unsaved_for := 0
## Files the first round needs. A few are asked for each frame.
var _to_ask := PackedStringArray()
var _helped: Dictionary = {}
static var sad_fight := -1
## The battle this Toon asked to join, and for how long it has been standing there.
var _asked_fight := 0
var _asked_for := 0.0
## Battles that were already asked when this Toon walked into them, by id.
var _touching: Dictionary = {}
## Battles whose blocker this Toon stands in, and on which frame. See touch_cell.
var _blocked: Dictionary = {}
var _bump_from := Vector3.INF
## How far each joining Toon has walked, and where from.
var _join_walks: Dictionary = {}


static func attach(host: Node) -> void:
	if Engine.is_editor_hint() or host.get_node_or_null("StreetFight") != null:
		return
	if host.get_node_or_null("StreetSuits") == null:
		return
	var node: Node = load("res://scenes/battle/street_fight.gd").new()
	node.name = "StreetFight"
	host.add_child(node)


## How many Cogs have gone down in the round that is playing.
var _strikes := 0
var _strike_round := -1
var _gag_round := -1


func _ready() -> void:
	# Whatever a trip that was left early or a lost battle still held is already saved.
	_SUMMARY.drop_held(false)
	# Aim after the toon orbit. Same priority lets the orbit cover the fight.
	process_priority = -8
	_layer = CanvasLayer.new()
	_layer.layer = 24
	add_child(_layer)
	var root := Control.new()
	root.name = "BattleHud"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_banner = _NOTICE.new()
	_banner.waved_off.connect(_wave_off)
	root.add_child(_banner)
	# The attack's name is part of the scene, so the screen UI is drawn over it.
	var under := CanvasLayer.new()
	under.layer = Nametags.WORLD_LAYER
	add_child(under)
	_attack_note = _caption(under)
	_attack_note.visible = false
	_attack_note.add_theme_font_override("font", ToonGui.sign_font())
	_attack_note.add_theme_color_override("font_color", Color(1, 0, 0))
	_attack_note.add_theme_constant_override("outline_size", 0)
	_menu = BattleMenu.new()
	_menu.visible = false
	_menu.z_index = 2
	root.add_child(_menu)
	_hud = BattleHud.new()
	_hud.bind_host(self)
	_hud.chose.connect(_on_target)
	_hud.backed.connect(_on_back)
	root.add_child(_hud)
	_reward = RewardPanel.new()
	# Above the gag menu. choose() lifts that menu to 60, which was covering this card.
	_reward.z_index = 80
	root.add_child(_reward)
	_reward.mouse_filter = Control.MOUSE_FILTER_STOP
	_gags = load("res://scenes/battle/gag_movie.gd").new()
	_gags.name = "GagMovie"
	add_child(_gags)
	_gags.connect("farewell_began", func() -> void: _banner.text = "")
	_gags.call("set_lineup", Callable(self, "_battle_actors"), Callable(self, "_battle_cogs"))
	var view := get_viewport()
	if view != null and not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_layout()
	# Listing these the first time takes a moment, so it is done while the street loads.
	GagMovie.card_files()
	_AHEAD.ask(_battle_song())


func _exit_tree() -> void:
	Nametags.fighters.clear()
	_save_now()


func _process(delta: float) -> void:
	_expect_guests()
	_cool = maxf(_cool - delta, 0.0)
	_ask_wait = maxf(_ask_wait - delta, 0.0)
	Nametags.fighters.clear()
	for index: int in mini(_to_ask.size(), 5):
		_AHEAD.ask(_to_ask[-1])
		_to_ask.remove_at(_to_ask.size() - 1)
	if _unsaved != null:
		_unsaved_for -= 1
		if _unsaved_for <= 0:
			_save_now()
	if _dying:
		_place_cog_cards([])
		_show_ring(delta, false)
		return
	if _running_home:
		return
	var rows := _rows()
	_SUMMARY.take(rows)
	_notice_runs(rows)
	if _running_home:
		return
	var fight := _joined(rows)
	var mine := not fight.is_empty()
	if mine:
		_asked_fight = 0
		_touching[int(fight.get("id", 0))] = true
		if _told_fight != int(fight.get("id", 0)):
			_told_fight = int(fight.get("id", 0))
			_KNOW.catch_up()
	_BOOSTS.in_company = mine and bool(_my_row(fight).get("company", false))
	_hold(mine)
	var toon := _toon()
	if toon != null:
		toon.call("unpin_remotes")
	# A battle that is gone is forgotten, since another server counts them from one again.
	for key: String in _paid.keys():
		if not rows.any(func(item: Variant) -> bool: return item is Dictionary and int((item as Dictionary).get("id", 0)) == key.get_slice(":", 0).to_int()):
			_paid.erase(key)
	for item in rows:
		if item is Dictionary:
			_place_bodies(item, delta)
			if String((item as Dictionary).get("state", "")) == "reward":
				_apply_my_reward(item)
	if mine:
		_seat_doodle(fight)
	_settle_entrances()
	_place_cog_cards(rows)
	_show_ring(delta, mine)
	_release_idle(rows)
	_keep_flee_pins(delta)
	if not mine:
		if _banner.is_coming():
			_banner.text = ""
		_stop_win()
		_watch(rows, delta)
		return
	_fight = fight
	var battle_state := String(fight.get("state", ""))
	if _arriving(fight):
		# The menu, the clock and the movie's own shots are for the Toons in the line.
		_hide_gag_gui()
		_stop_win()
		_start_music()
		_play(fight, delta)
		_aim_camera(fight, delta)
		return
	# Show the reward before the camera. A camera fault must not skip the card.
	if battle_state == "reward":
		_hide_gag_gui()
		_banner.text = ""
		_start_win()
		_play(fight, delta)
		_aim_camera(fight, delta)
		return
	# The movie aims after it advances, so a cut uses this frame's shot.
	if battle_state != "movie":
		_aim_camera(fight, delta)
	# A cog-building floor uses the indoor battle themes. The outdoor
	# encounter song, and putting the street song back, belong on the street.
	if int(fight.get("building", 0)) == 0:
		_start_music()
	_stop_win()
	if battle_state == "faceoff" or battle_state == "reserves":
		_hide_gag_gui()
		_tell_coming(fight, delta)
		return
	# TownBattle and the which-toon / which-cog panel exist only while a gag
	# is being chosen. The movie, the reward, and a joined round leave them down.
	if battle_state != "input":
		_hide_gag_gui()
	else:
		_show_hud(fight, delta)
		# A name that floats in front of a Cog does not take the click meant for the Cog.
		for body: Dictionary in fight.get("toons", []):
			Nametags.fighters.append(_actor_for(int(body.get("id", 0))))
	_spend(fight)
	# Close the inventory before the movie starts. The timer runs out while
	# choose() is still waiting, and cancelling that wait in the same call
	# as the new movie keeps the cog attack from playing.
	_choose(fight, true)
	_play(fight, delta)
	if battle_state == "movie":
		_aim_camera(fight, delta)
	_tell_coming(fight, delta)


## Tells the Toons in this battle that more Cogs are about to join, and from which side. What a
## mini-boss or an attack has to say goes first.
func _tell_coming(fight: Dictionary, delta: float) -> void:
	if _banner.text != "" and not _banner.is_coming():
		return
	var fight_id := int(fight.get("id", 0))
	if _waved_fight != fight_id:
		_waved_fight = fight_id
		_waved.clear()
	_on_the_way = _coming_cogs(fight, delta) if _mine(fight) else {}
	var spots := PackedVector3Array()
	for cog_id: int in _on_the_way:
		if not _waved.has(cog_id):
			spots.append(_on_the_way[cog_id])
	if spots.is_empty():
		_banner.text = ""
		return
	# Under the Cogs' health and the icons that hang from it.
	var view := get_viewport().get_visible_rect().size
	_banner.say_coming("Another Cog is on its way!" if spots.size() == 1 else "More Cogs are on their way!", spots, _plate_row(view).end.y + 20.0 * view.y / 720.0)


## A click on the message hides it for these Cogs. It is back when others are on their way.
func _wave_off() -> void:
	for cog_id: int in _on_the_way:
		_waved[cog_id] = true


## The Cogs that still have to reach the line, and where each one is.
func _coming_cogs(fight: Dictionary, delta: float) -> Dictionary:
	var spots := {}
	var state := String(fight.get("state", ""))
	if not state in ["input", "movie", "reserves"]:
		return spots
	if state == "reserves":
		# A boss who makes an entrance has the screen to himself.
		var star := _SCENES.arriving(fight)
		if not star.is_empty() and _reserve_elapsed(fight, delta) < float(fight.get("reserve_hold", 0.0)):
			return spots
	for row: Dictionary in fight.get("coming", []):
		var walker := _cog_node(int(row["id"])) as Node3D
		if walker != null and not (row["path"] as Array).is_empty() and _still_far(walker, _vec((row["path"] as Array).back())):
			spots[int(row["id"])] = walker.global_position
	for suit: Dictionary in fight.get("cogs", []):
		var joins := state == "reserves" and _is_joining(fight, int(suit.get("id", 0))) and not _CROWD.is_critic(suit)
		if int(suit.get("hp", 0)) <= 0 or not (joins or bool(suit.get("late", false)) or _LATE.on_its_way(fight, suit)):
			continue
		var cog := _cog_node(int(suit.get("id", 0))) as Node3D
		if cog != null and (bool(fight.get("growing", false)) or _still_far(cog, _vec(suit.get("slot", [])))):
			spots[int(suit.get("id", 0))] = cog.global_position
	return spots


func _still_far(cog: Node3D, spot: Vector3) -> bool:
	return cog.global_position.distance_to(spot) > _WALKER_NEAR


func _rows() -> Array:
	var boss := get_parent().get_node_or_null("DeptBoss")
	if boss != null:
		var key := String(boss.call("fight_key"))
		if key != "":
			return ToonNet.latest("fights:" + key).get("rows", [])
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return []
	var district := int(suits.get("district_id"))
	var slug := str(suits.get("street_slug"))
	if district < 0 or slug == "":
		return []
	var state := ToonNet.latest("fights:%d:%s" % [district, slug])
	return state.get("rows", [])


## Whether the server has told this street about its battles yet.
func knows_fights() -> bool:
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null or not ToonNet.online():
		return true
	return not ToonNet.latest("fights:%d:%s" % [int(suits.get("district_id")), str(suits.get("street_slug"))]).is_empty()


## The middle of a battle that somebody at this spot touches, or nearly, or Vector3.INF.
func fight_by(spot: Vector3, spare: float = 4.0) -> Vector3:
	for item: Variant in _rows():
		if not (item is Dictionary) or String((item as Dictionary).get("state", "")) == "":
			continue
		var origin := _vec((item as Dictionary).get("origin", []))
		if absf(origin.y - spot.y) < 12.0 and Vector2(origin.x - spot.x, origin.z - spot.z).length() <= _JOIN.TUBE_RADIUS + _JOIN.TOON_RADIUS + spare:
			return origin
	return Vector3.INF


## For the stream HUD: the battle this toon is in, with the health shown on the
## screen right now. Empty outside of a battle.
func battle_view() -> Dictionary:
	if _dying or _running_home:
		return {}
	var fight := _joined(_rows())
	if fight.is_empty():
		return {}
	var cogs: Array = []
	for item in fight.get("cogs", []):
		if not (item is Dictionary):
			continue
		var suit: Dictionary = item
		var hp := int(_shown.get("c:%d" % int(suit.get("id", 0)), suit.get("hp", 0)))
		if hp <= 0:
			continue
		cogs.append({
			"code": String(suit.get("code", "")),
			"name": String(suit.get("name", "")),
			"mini_boss": bool(suit.get("boss", false)) and String(suit.get("outfit", "")) != "",
			"level": int(suit.get("level", 1)),
			"hp": hp,
			"max_hp": maxi(int(suit.get("max_hp", hp)), hp),
			"second": int(suit.get("revives", 0)) > 0,
			"lured": bool(suit.get("lured", false)),
		})
	return {"state": String(fight.get("state", "")), "cogs": cogs, "toons": (fight.get("toons", []) as Array).size()}


func _joined(rows: Array) -> Dictionary:
	var peer := ToonNet.peer_id()
	for item in rows:
		if item is Dictionary and (_has_toon(item, peer) or not _JOIN.row_of(item, peer).is_empty()):
			return item
	return {}


## True from the bump until this Toon stands in the line.
func _arriving(fight: Dictionary) -> bool:
	var peer := ToonNet.peer_id()
	if not _JOIN.row_of(fight, peer).is_empty():
		return true
	if float(fight.get("adjust", 0.0)) <= 0.0:
		return false
	return (fight.get("toons", []) as Array).any(func(row: Dictionary) -> bool: return int(row.get("id", -1)) == peer and bool(row.get("new", false)))


## A bystander keeps the follow camera and never gets the gag menu. The
## face-off, the movies, and the victory dance still play in the world.
func _watch(rows: Array, delta: float) -> void:
	_hide_gag_gui()
	_stop_music()
	var watching := _watchable(rows)
	var watching_id := int(watching.get("id", -1))
	var current_id := int(_fight.get("id", -2))
	if watching.is_empty():
		if _movie_seq != -1 or not _fight.is_empty():
			_end_victory()
			_show_gen += 1
			_clear_movie()
			_banner.text = ""
	else:
		if watching_id != current_id:
			_show_gen += 1
			_clear_movie()
		_fight = watching
		if String(watching.get("state", "")) != "movie":
			_banner.text = ""
		_play(watching, delta)
	# A running toon crosses a whole Cog between two scans, so bumping into one
	# is looked for on every frame.
	_bump(rows, delta)
	if _asked_fight == 0:
		_try_start()
	else:
		_stood_known = false


func _watchable(rows: Array) -> Dictionary:
	var here := _point()
	var best: Dictionary = {}
	var best_dist := WATCH_REACH
	for item in rows:
		if not (item is Dictionary):
			continue
		var fight: Dictionary = item
		var state := String(fight.get("state", ""))
		if state != "faceoff" and state != "input" and state != "movie" and state != "reward":
			continue
		var origin := _vec(fight.get("origin", []))
		var dist := Vector2(origin.x - here.x, origin.z - here.z).length()
		if dist <= best_dist:
			best = fight
			best_dist = dist
	return best


## DistributedBattleBase.__handleLocalToonCollision. A battle takes a Toon who bumps into it,
## and nobody else. It is not a wall: who can not join walks straight through. Each battle asks
## once when it is touched, and only again after the Toon has been out of it, the way an enter
## event works. A Toon who is busy when it touches one is asked as soon as it is free.
func _bump(rows: Array, delta: float) -> void:
	var here := _point()
	var from := _bump_from if _bump_from.distance_squared_to(here) < 144.0 else here
	_bump_from = here
	if _asked_fight != 0:
		_wait_for_answer(rows, delta)
		return
	var still: Dictionary = {}
	var open: Dictionary = {}
	for item: Variant in rows:
		if not (item is Dictionary) or int((item as Dictionary).get("building", 0)) != 0:
			continue
		var fight: Dictionary = item
		var id := int(fight.get("id", 0))
		if not _JOIN.touches(_vec(fight.get("origin", [])), from, here) and Engine.get_process_frames() - int(_blocked.get(id, -9)) > 2:
			continue
		if _touching.has(id):
			still[id] = true
		elif not _busy():
			still[id] = true
			if open.is_empty() and _JOIN.is_open(fight) and not _too_sad():
				open = fight
	_touching = still
	_blocked.clear()
	if not open.is_empty():
		_try_join(open)


## WaitForServer. The Toon stands still until it is in, or until it is plain that it is not.
func _wait_for_answer(rows: Array, delta: float) -> void:
	_asked_for += delta
	for item: Variant in rows:
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == _asked_fight and _JOIN.is_open(item) and _asked_for < _ANSWER_BY:
			return
	# denyLocalToonJoin.
	_asked_fight = 0
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", false)


func _release_idle(rows: Array) -> void:
	var busy: Dictionary = {}
	for item in rows:
		if not (item is Dictionary):
			continue
		var fight: Dictionary = item
		if String(fight.get("state", "")) == "reward":
			continue
		for cog: Dictionary in fight.get("coming", []):
			busy[int(cog.get("id", 0))] = true
		for cog in fight.get("cogs", []):
			if cog is Dictionary:
				busy[int((cog as Dictionary).get("id", 0))] = true
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return
	for child in suits.get_children():
		var cog_id := int(child.get_meta("do_id", 0))
		if busy.has(cog_id):
			continue
		if child.has_method("hold_fight") and bool(child.get_meta("in_fight", false)):
			child.call("hold_fight", false, child.global_position, child.rotation.y)


## A sad toon cannot fight. Cogs walk right past, and an open battle will not
## take them, until they have some laff again.
func _too_sad() -> bool:
	var toon := _toon()
	return toon == null or int((toon.call("battle_hp") as Vector2i).x) <= 0


func _try_start() -> void:
	var here := _point()
	var from := _stood if _stood_known else here
	_stood = here
	_stood_known = true
	if _cool > 0.0 or _ask_wait > 0.0 or _busy() or _too_sad():
		return
	var cog := _touched_cog(from, here)
	if cog == null:
		return
	var toon := _toon()
	if toon == null:
		return
	var hp: Vector2i = toon.call("battle_hp")
	_ask_wait = 1.2
	_touch_cog(cog, hp)


func _touch_cog(cog: Node, hp: Vector2i) -> void:
	var toon := _toon()
	if toon == null:
		return
	var cog_id := int(cog.get_meta("do_id", 0))
	var toon_name := str(toon.call("battle_name"))
	if _factory_street() and cog is Node3D:
		var body := cog as Node3D
		var here := _point()
		var origin := body.global_position
		var yaw := _yaw(here, body.global_position)
		var suits := get_parent().get_node_or_null("StreetSuits")
		if suits != null and suits.has_method("cell_battle"):
			var posed: Variant = suits.call("cell_battle", int(body.get_meta("cell", -1)))
			if posed is Dictionary and not (posed as Dictionary).is_empty():
				var row: Dictionary = posed
				if row.get("origin") is Vector3:
					origin = row["origin"]
					yaw = float(row.get("yaw", yaw))
		ToonNet.ask_factory(_street_district(), cog_id, origin, yaw, toon_name, hp.x, hp.y)
		return
	if _TRIPS.is_slug(_street_slug()) and cog is Node3D:
		var at := (cog as Node3D).global_position
		var turn := _yaw(_point(), at)
		var room := get_parent().get_node_or_null("StreetSuits")
		if room != null and room.has_method("cell_battle"):
			var clear: Dictionary = room.call("cell_battle", int(cog.get_meta("cell", -1)))
			at = clear.get("origin", at)
			turn = float(clear.get("yaw", turn))
		_TRIPS.send("fight", {"cog": cog_id, "at": at, "yaw": turn, "name": toon_name, "hp": hp.x, "max": hp.y, "spots": _row_spots(cog)})
		return
	ToonNet.ask_fight(_street_district(), _street_slug(), cog_id, toon_name, hp.x, hp.y)


func _try_join(fight: Dictionary) -> void:
	var toon := _toon()
	if toon == null:
		return
	var origin := _vec(fight.get("origin", []))
	var hp: Vector2i = toon.call("battle_hp")
	var named := str(toon.call("battle_name"))
	_asked_fight = int(fight.get("id", 0))
	_asked_for = 0.0
	toon.call("hold_for_battle", true)
	var slug := String(fight.get("slug", _street_slug()))
	if _factory_street():
		ToonNet.ask_factory(_street_district(), _first_cog(fight), origin, 0.0, named, hp.x, hp.y)
	elif _TRIPS.is_slug(slug):
		_TRIPS.send("fight", {"cog": _first_cog(fight), "at": origin, "yaw": 0.0, "name": named, "hp": hp.x, "max": hp.y})
	else:
		ToonNet.ask_fight(int(fight.get("district", _street_district())), slug, _first_cog(fight), named, hp.x, hp.y)


func _choose(fight: Dictionary, mine: bool) -> void:
	var state := String(fight.get("state", ""))
	var seq := int(fight.get("seq", 0))
	if mine and state == "input" and _take_redo(fight):
		_sent_seq = -1
	if _toon_running(fight, ToonNet.peer_id()):
		_sent_seq = seq
		_hide_gag_gui()
		return
	if not mine or state != "input" or _sent_seq == seq:
		if _asking and _ask_seq != seq:
			_menu.cancel()
		if state != "input":
			_need_target = false
			_hud.hide_choose()
			if _menu != null:
				_menu.tuck()
		return
	var toon := _toon()
	if toon == null:
		return
	var loadout: ToonLoadout = toon.call("battle_loadout")
	if loadout == null or loadout.hp <= 0:
		return
	# The only Cog is still walking up. Nobody picks a gag before it is here.
	if _LATE.waiting(fight):
		if _asking:
			_menu.cancel()
		_need_target = false
		_hud.hide_choose()
		_menu.tuck()
		return
	var others := _FIGHTS.others(fight, ToonNet.peer_id())
	_menu.others = others
	if others == 0 and _need_target and _pending.x == ToonLoadout.TOON_UP:
		# The Toon it was for has gone.
		_need_target = false
		_hud.hide_choose()
		if _asking:
			_menu.cancel()
		return
	if _need_target and _ask_seq == seq:
		_show_targets(fight)
		return
	if _asking:
		return
	_asking = true
	_ask_seq = seq
	var building := int(fight.get("building", 0)) != 0
	var credit := _SOURCES.product(_SOURCES.fight_parts(fight)) * preload("res://scenes/guilds/guild_boosts.gd").times("gags")
	_menu.denied = _MINI.denied(fight)
	_menu.locks = _LOCK.locks(fight)
	_menu.heard = _BEAT.heard(_BEAT.keeper(fight), ToonNet.peer_id())
	_menu.heard_by = "The Metronome remembers this track."
	if not _THINK.mastermind(fight).is_empty():
		_menu.heard_by = "The Mastermind called this track."
		_menu.heard = _THINK.called(_THINK.mastermind(fight), ToonNet.peer_id())
	_menu.soaked = _WET.damp(fight)
	_menu.chooser = _hud
	_menu.coming.clear()
	for track: int in ToonLoadout.TRACK_COUNT:
		_menu.coming.append(Vector2i(_SUMMARY.held_points(ToonNet.peer_id(), track), _pending_exp(track)))
	_menu.setup(loadout, false, building, credit, ToonLoadout.credit_level(_CROWD.counted(fight.get("cogs", []))), int(fight.get("bonus", -1)), _fight_can_run(fight))
	_menu.boosts.fight = fight
	_menu.hold_choices = preload("res://scenes/shticker/ui_settings.gd").gag_lock_on()
	if not _menu.drafted.is_connected(_on_draft):
		_menu.drafted.connect(_on_draft)
		_menu.rallied.connect(_on_rally)
	_ask(fight, seq, loadout)


@warning_ignore("unused_parameter")
func _ask(fight: Dictionary, seq: int, loadout: ToonLoadout) -> void:
	var pick := await _menu.choose()
	_asking = false
	if not is_inside_tree():
		return
	if pick.x == -3 or int(_fight.get("seq", -1)) != seq:
		return
	if _menu.hold_choices and pick.x != -2:
		var target := _draft_target if _draft_target != -999 else -1
		_send(pick.x, pick.y, target, _exp_for(pick.x))
		return
	if pick.x == -4:
		var card := _REWARDS.sos_by_id(pick.y)
		var gag_track := int(card.get("track", 7))
		var practiced := 0
		if gag_track >= 0 and gag_track <= 6:
			practiced = loadout.experience_of(gag_track)
		_send(-4, pick.y, -1, practiced)
		return
	if pick.x == ToonLoadout.CALL_FRIEND:
		_send(pick.x, pick.y, -1, 0)
		return
	if pick.x == -5:
		_pending = pick
		_need_target = true
		_show_targets(_fight)
		return
	if pick.x == _LAB.TRACK:
		if not _LAB.needs_cog(pick.y):
			_send(pick.x, pick.y, -1, 0)
			return
		_pending = pick
		_need_target = true
		_show_targets(_fight)
		return
	if pick.x == -2:
		_send(-2, -1, -1, 0)
		return
	if pick.x == -6:
		_send(-6, pick.y, -1, 0)
		return
	if pick.x < 0:
		_send(pick.x, -1, -1, 0)
		return
	if ToonLoadout.affects_group(pick.x, pick.y):
		_send(pick.x, pick.y, -1, loadout.experience_of(pick.x))
		return
	_pending = pick
	var friend := _only_friend(_fight) if pick.x == ToonLoadout.TOON_UP else -1
	if friend >= 0:
		_send(pick.x, pick.y, friend, _exp_for(pick.x))
		return
	_need_target = true
	_show_targets(_fight)


## The other Toon, when there are two. The original never asks who the Toon-Up is for then.
func _only_friend(fight: Dictionary) -> int:
	if _FIGHTS.others(fight, ToonNet.peer_id()) != 1:
		return -1
	for body: Dictionary in fight.get("toons", []):
		if int(body.get("id", 0)) != ToonNet.peer_id() and _FIGHTS._in_line(body):
			return int(body["id"])
	return -1


func _show_targets(fight: Dictionary) -> void:
	var track := _pending.x
	var toons := track == ToonLoadout.TOON_UP or _sos_toons
	# TownBattle.__isCogChoiceNecessary. One cog is the target. The panel is for a choice.
	if not toons:
		var only := _only_cog(fight)
		if only >= 0:
			if _menu != null and _menu.hold_choices:
				_draft_target = only
				_preview(track, _pending.y, only, _exp_for(track))
				_menu.arm_lock(true)
				return
			var loadout := _loadout()
			@warning_ignore("shadowed_global_identifier")
			var exp := 0 if loadout == null else loadout.experience_of(track)
			_send(track, _pending.y, only, exp)
			return
	var rows: Array = fight.get("toons", []) if toons else fight.get("cogs", [])
	var invalid := PackedInt32Array()
	var skip := -1
	for index in rows.size():
		if not (rows[index] is Dictionary):
			invalid.append(index)
			continue
		var body: Dictionary = rows[index]
		if int(body.get("hp", 0)) <= 0:
			invalid.append(index)
		elif not toons and _blocked_cog(body, track):
			invalid.append(index)
		elif toons and int(body.get("id", 0)) == ToonNet.peer_id():
			skip = index
		elif toons and not _FIGHTS._in_line(body):
			invalid.append(index)
	_hud.show_choose(toons, rows.size(), invalid, skip)


## The living cog, when the battle has exactly one. -1 means there is a choice.
func _only_cog(fight: Dictionary) -> int:
	var found := -1
	var count := 0
	for item in fight.get("cogs", []):
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		if int(cog.get("hp", 0)) <= 0 or _LATE.out_of_reach(fight, cog):
			continue
		count += 1
		found = int(cog.get("id", 0))
	if count == 1:
		return found
	return -1


## A trap cannot be laid on a cog that is lured or already trapped. Lure can be used again.
func _blocked_cog(cog: Dictionary, track: int) -> bool:
	var lured := bool(cog.get("lured", false))
	var trapped := cog.get("trap", {}) is Dictionary and not (cog.get("trap", {}) as Dictionary).is_empty()
	if _LATE.out_of_reach(_fight, cog):
		return true
	# A second lure extends the timer. A trap cannot be laid on a lured or trapped cog.
	if track == _LAB.TRACK:
		return not _LAB.works_on(_pending.y, cog)
	# Nothing gets to the Critic at his desk. A gag that would do nothing at all can't be aimed there.
	if _CROWD.judging(cog) and track in [-5, 1, 2]:
		return true
	if _THINK.in_tube(cog) and track in [1, 2]:
		return true
	if track == 1 and (lured or trapped):
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _hud == null or not _hud.choosing_cogs():
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var slot := _cog_slot_at(click.position)
	if slot < 0:
		return
	# The same click a gag button makes.
	ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
	_ring_age = 0.0
	_on_target(slot)
	get_viewport().set_input_as_handled()


## The cog this toon is aiming at right now. -1 for none, for a gag that hits
## the whole group, and for one that goes to a toon.
func _aimed_cog() -> int:
	if String(_fight.get("state", "")) != "input" or not _has_toon(_fight, ToonNet.peer_id()):
		return -1
	if _sent_seq == int(_fight.get("seq", 0)):
		return _sent_cog
	if _menu == null or not _menu.hold_choices or not _asking or _draft_target < 0:
		return -1
	return -1 if _draft_targets_toons(_pending.x, _pending.y) else _draft_target


## A gold ring on the ground around that cog. It jumps out when the cog is
## clicked and then breathes slowly.
func _show_ring(delta: float, mine: bool) -> void:
	var aimed := _aimed_cog() if mine else -1
	var under_mouse := _show_pointers(mine)
	if aimed < 0:
		aimed = under_mouse
	var cog: Node3D = null
	if aimed >= 0:
		cog = _cog_node(aimed) as Node3D
	if cog == null or not cog.is_visible_in_tree():
		_ring_cog = -1
		if _ring != null and is_instance_valid(_ring):
			_ring.visible = false
		return
	if _ring == null or not is_instance_valid(_ring):
		_ring = _make_ring()
		add_child(_ring)
	if _ring_cog != aimed:
		_ring_cog = aimed
		_ring_age = 0.0
	_ring_age += delta
	var pop := 1.0 + 0.5 * maxf(1.0 - _ring_age / 0.25, 0.0)
	var breathe := 1.0 + 0.05 * sin(_ring_age * 5.0)
	_ring.visible = true
	_ring.global_position = cog.global_position + Vector3(0.0, 0.12, 0.0)
	_ring.scale = Vector3(pop * breathe, 1.0, pop * breathe)


## While a Cog is being picked, every one that can be clicked has a pointer bobbing at its feet.
## Gives back the one under the mouse, or -1.
func _show_pointers(mine: bool) -> int:
	var spots: Array[Vector3] = []
	var camera := get_viewport().get_camera_3d()
	var found := -1
	if mine and camera != null and _hud != null and _hud.is_visible_in_tree() and _hud.choosing_cogs():
		var rows: Array = _fight.get("cogs", [])
		var slot := _cog_slot_at(get_viewport().get_mouse_position())
		for index in rows.size():
			var body: Dictionary = rows[index]
			var cog := _cog_node(int(body.get("id", 0))) as Node3D
			if cog == null or int(body.get("hp", 0)) <= 0 or _blocked_cog(body, _pending.x):
				continue
			if camera.is_position_behind(cog.global_position):
				continue
			if index == slot:
				found = int(body.get("id", 0))
			var at := camera.unproject_position(cog.global_position)
			spots.append(Vector3(at.x, at.y, 1.4 if index == slot else 1.0))
	if _hud != null:
		_hud.point_at(spots)
	return found


func _make_ring() -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = 1.45
	shape.outer_radius = 1.85
	shape.rings = 40
	shape.ring_segments = 6
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(1.0, 0.82, 0.1)
	shape.material = look
	var ring := MeshInstance3D.new()
	ring.name = "TargetRing"
	ring.mesh = shape
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring


func _cog_slot_at(mouse: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return -1
	var origin := camera.project_ray_origin(mouse)
	var dir := camera.project_ray_normal(mouse)
	var rows: Array = _fight.get("cogs", [])
	var best := -1
	var best_dist := 100000.0
	for slot in rows.size():
		if not (rows[slot] is Dictionary):
			continue
		var body: Dictionary = rows[slot]
		if int(body.get("hp", 0)) <= 0 or _blocked_cog(body, _pending.x):
			continue
		var cog := _cog_node(int(body.get("id", 0)))
		if cog == null or not (cog is Node3D):
			continue
		var hit := _ray_cog(origin, dir, cog as Node3D)
		if hit >= 0.0 and hit < best_dist:
			best_dist = hit
			best = slot
	return best


func _ray_cog(origin: Vector3, dir: Vector3, cog: Node3D) -> float:
	var tall := 4.0
	if cog.get("height") != null:
		tall = maxf(float(cog.get("height")), 1.0)
	var feet := cog.global_position
	var half := Vector3(0.9, tall * 0.5, 0.9)
	var center := feet + Vector3(0.0, half.y, 0.0)
	return _ray_box(origin, dir, center - half, center + half)


func _ray_box(origin: Vector3, dir: Vector3, low: Vector3, high: Vector3) -> float:
	var near := 0.0
	var far := 100000.0
	for axis in 3:
		var start := origin[axis]
		var step := dir[axis]
		var side_a := low[axis]
		var side_b := high[axis]
		if absf(step) < 0.00001:
			if start < side_a or start > side_b:
				return -1.0
			continue
		var enter := (side_a - start) / step
		var leave := (side_b - start) / step
		if enter > leave:
			var swap := enter
			enter = leave
			leave = swap
		near = maxf(near, enter)
		far = minf(far, leave)
		if near > far:
			return -1.0
	if far < 0.0:
		return -1.0
	return near if near >= 0.0 else far


func _on_target(slot: int) -> void:
	var toons := _pending.x == ToonLoadout.TOON_UP
	var rows: Array = _fight.get("toons", []) if toons else _fight.get("cogs", [])
	if slot < 0 or slot >= rows.size() or not (rows[slot] is Dictionary):
		return
	var loadout := _loadout()
	@warning_ignore("shadowed_global_identifier")
	var exp := 0
	if _pending.x == -4:
		var card := _REWARDS.sos_by_id(_pending.y)
		var gag_track := int(card.get("track", -1))
		if loadout != null and gag_track >= 0 and gag_track <= 6:
			exp = loadout.experience_of(gag_track)
	elif loadout != null:
		exp = loadout.experience_of(_pending.x)
	var picked_id := int((rows[slot] as Dictionary).get("id", 0))
	if _menu != null and _menu.hold_choices and _asking:
		_draft_target = picked_id
		_preview(_pending.x, _pending.y, picked_id, exp)
		_menu.arm_lock(true)
		return
	_sos_toons = false
	_send(_pending.x, _pending.y, picked_id, exp)


func _on_draft(track: int, level: int) -> void:
	_pending = Vector2i(track, level)
	_draft_target = -999
	var friend := _only_friend(_fight) if track == ToonLoadout.TOON_UP and _needs_target(track, level) else -1
	if friend >= 0:
		_need_target = false
		_hud.hide_choose()
		_draft_target = friend
		_preview(track, level, friend, _exp_for(track))
		_menu.arm_lock(true)
		return
	if _needs_target(track, level):
		_need_target = true
		_sos_toons = _draft_targets_toons(track, level)
		_show_targets(_fight)
		return
	_need_target = false
	_sos_toons = false
	if _hud != null:
		_hud.hide_choose()
	_draft_target = -1
	_preview(track, level, -1, _exp_for(track))
	if _menu != null:
		_menu.arm_lock(true)


func _needs_target(track: int, level: int) -> bool:
	if track == -5:
		return true
	if track == _LAB.TRACK:
		return _LAB.needs_cog(level)
	# An SOS Toon helps against every Cog at once.
	if track < 0:
		return false
	return not ToonLoadout.affects_group(track, level)


func _draft_targets_toons(track: int, level: int) -> bool:
	if track == ToonLoadout.TOON_UP:
		return true
	if track != -4:
		return false
	var card := _REWARDS.sos_by_id(level)
	return int(card.get("track", 7)) == ToonLoadout.TOON_UP


func _standing_toons(fight: Dictionary) -> int:
	var count := 0
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var body: Dictionary = item
		if int(body.get("hp", 0)) <= 0 or bool(body.get("running", false)):
			continue
		count += 1
	return count


func _exp_for(track: int) -> int:
	var loadout := _loadout()
	if loadout == null:
		return 0
	if track == -4:
		var card := _REWARDS.sos_by_id(_pending.y)
		var gag_track := int(card.get("track", -1))
		if gag_track >= 0 and gag_track <= 6:
			return mini(loadout.experience_of(gag_track) + _pending_exp(gag_track), ToonLoadout.max_skill())
		return 0
	if track < 0:
		return 0
	return mini(loadout.experience_of(track) + _pending_exp(track), ToonLoadout.max_skill())


## Points already earned in this battle, and on earlier floors of a building,
## count toward the next gag before the reward card plays.
func _pending_exp(track: int) -> int:
	var raw := _pending_row(_fight.get("carried", {}), track) + _pending_row(_fight.get("skill", {}), track)
	return roundi(raw * preload("res://scenes/guilds/guild_boosts.gd").times("gags") * preload("res://scenes/quests/toon_boosts.gd").gags(track))


func _pending_row(book: Variant, track: int) -> int:
	if not (book is Dictionary):
		return 0
	var row: Variant = (book as Dictionary).get(str(ToonNet.peer_id()), [])
	if row is Array and track < (row as Array).size():
		return int(round(float((row as Array)[track])))
	return 0


func _preview(track: int, level: int, target: int, the_exp: int) -> void:
	ToonNet.ask_gag(int(_fight.get("id", 0)), track, level, target, the_exp, false)


func _on_back() -> void:
	if _menu != null and _menu.hold_choices and _asking:
		_need_target = false
		_draft_target = -999
		_sos_toons = false
		_menu.arm_lock(false)
		if _hud != null:
			_hud.hide_choose()
		return
	_need_target = false
	_sos_toons = false
	_pending = Vector2i(-1, -1)
	_hud.hide_choose()
	_asking = false


func _loadout() -> ToonLoadout:
	var toon := _toon()
	if toon == null:
		return null
	return toon.call("battle_loadout")


@warning_ignore("shadowed_global_identifier")
func _send(track: int, level: int, target: int, exp: int) -> void:
	_sent_seq = int(_fight.get("seq", _ask_seq))
	_sent_cog = -1 if _draft_targets_toons(track, level) else target
	_need_target = false
	_hud.hide_choose()
	ToonNet.ask_gag(int(_fight.get("id", 0)), track, level, target, exp)


## The round's items are used up when it plays. Choosing one and the victory card have their
## own seq, so taking it then as well charged a group two or three times for one gag.
func _spend(fight: Dictionary) -> void:
	var seq := int(fight.get("seq", 0))
	if _spent_seq == seq or String(fight.get("state", "")) != "movie":
		return
	_spent_seq = seq
	var mine := _my_choice(fight)
	# A card stays when nobody came: its Toon went sad first, or there was nothing left to do.
	if int(mine.get("track", -1)) != -4:
		_spend_choice(mine)
	elif _sos_came(fight, int(mine.get("level", 0))):
		if _KNOW.keeps_card():
			_tell_skill("Good Friends", "You still have your %s card!" % String(_REWARDS.sos_by_id(int(mine["level"])).get("name", "SOS")), "Good Friends!\nYou keep the card!")
		else:
			_spend_choice(mine)
	# A Toon who passed is restocked too.
	_apply_restock(fight)


func _sos_came(fight: Dictionary, npc_id: int) -> bool:
	return (fight.get("beats", []) as Array).any(func(beat: Dictionary) -> bool: return int(beat.get("npc", 0)) == npc_id and int(beat.get("toon", 0)) == ToonNet.peer_id())


func _spend_choice(choice: Dictionary) -> void:
	var track := int(choice.get("track", -1))
	var level := int(choice.get("level", -1))
	if track == -4:
		_REWARDS.consume_id(level)
		return
	if track == -5:
		_REWARDS.consume_pink()
		return
	if track == _LAB.TRACK:
		_REWARDS.consume_prototype(level)
		return
	if track < 0:
		return
	var toon := _toon()
	if toon == null:
		return
	var loadout: ToonLoadout = toon.call("battle_loadout")
	if loadout != null and loadout.spend_gag(track, level):
		_save_soon(loadout)


## NPCMaxOutInv fills every Toon in the battle, not only the caller.
func _apply_restock(fight: Dictionary) -> void:
	if not _has_toon(fight, ToonNet.peer_id()):
		return
	var body := _toon()
	if body == null:
		return
	var pockets: ToonLoadout = body.call("battle_loadout")
	if pockets == null:
		return
	for item in fight.get("choices", []):
		if not (item is Dictionary):
			continue
		var choice: Dictionary = item
		if int(choice.get("track", -1)) != -4:
			continue
		var card := _REWARDS.sos_by_id(int(choice.get("level", 0)))
		if int(card.get("track", -1)) != 7 or not (fight.get("beats", []) as Array).any(func(beat: Dictionary) -> bool: return int(beat.get("npc", 0)) == int(card["id"])):
			continue
		_REWARDS.restock_track(pockets, int(card.get("level", -1)))


## A Know-How skill did something for this player: in the battle log, and over their Toon.
func _tell_skill(title: String, words: String, over: String, wait := 0.0) -> void:
	_log_line("%s: %s" % [title, words], _LOG_TOON)
	var later := create_tween()
	later.tween_interval(maxf(wait, 0.01))
	later.tween_callback(func() -> void:
		var actor := _actor_for(ToonNet.peer_id())
		if actor != null:
			_float_hp(actor, over, _SKILL_INK)
	)


func _my_row(fight: Dictionary) -> Dictionary:
	for row: Dictionary in fight.get("toons", []):
		if int(row.get("id", 0)) == ToonNet.peer_id():
			return row
	return {}


## What the skills give back when a battle is won. Everyone sees the Laff go up.
func _take_winnings(fight: Dictionary) -> void:
	var rows: Dictionary = fight.get("won", {})
	for key: String in rows:
		var won: Dictionary = rows[key]
		var peer := key.to_int()
		var said: PackedStringArray = []
		if won.has("laff"):
			said.append("+%d" % int(won["laff"]))
			said.append("Shake It Off!")
		if won.has("gag") and peer == ToonNet.peer_id():
			var loadout := _loadout()
			if loadout != null:
				var track := int(won["gag"][0])
				var level := int(won["gag"][1])
				loadout.set_gag(track, level, loadout.count_of(track, level) + 1, loadout.unlocked(track, level))
				_save_soon(loadout)
				said.append("Waste Not!")
				_log_line("Waste Not: You got a %s back!" % loadout.gag_name(track, level), _LOG_TOON)
		if won.has("laff") and peer == ToonNet.peer_id():
			_log_line("Shake It Off: You got %d Laff back!" % int(won["laff"]), _LOG_TOON)
			for row: Dictionary in fight.get("toons", []):
				if int(row.get("id", 0)) == peer:
					_shown["t:%d" % peer] = int(row.get("hp", 1))
			_push_laff(peer)
		var actor := _actor_for(peer)
		if actor != null and not said.is_empty():
			# Low down, since the prizes cover the top of the Toon.
			_float_hp(actor, "\n".join(said), _HEAL_INK if won.has("laff") else _SKILL_INK, true)


## Cheer Up: a Toon defeated a Cog, and everyone in the battle feels better.
func _cheer_up(gains: Dictionary) -> void:
	for key: String in gains:
		var peer := key.to_int()
		var shown := "t:%d" % peer
		if int(_shown.get(shown, 0)) > 0:
			_shown[shown] = int(_shown[shown]) + int(gains[key])
			_push_laff(peer)
		var actor := _actor_for(peer)
		if actor != null:
			_float_hp(actor, "+%d\nCheer Up!" % int(gains[key]), _HEAL_INK)


## The button for a Rally, and the bugle when somebody calls one.
func _show_rally(fight: Dictionary) -> void:
	var me := _my_row(fight)
	var on := fight.has("rally")
	_menu.set_rally(not on and _SKILLS.can(me, "rally") and not bool(me.get("rallied", false)), on)
	var key := "%d:%d" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if not on or _rally_seen == key:
		return
	_rally_seen = key
	_play_once(_BUGLE)
	var caller := int(fight["rally"])
	_log_line("%s called a Rally! Gags are %d%% more likely to hit this round." % ["You" if caller == ToonNet.peer_id() else _name_of(fight, caller), _SKILLS.RALLY_HIT], _LOG_TOON)
	var actor := _actor_for(caller)
	if actor != null:
		_float_hp(actor, "Rally!", _SKILL_INK)


func _name_of(fight: Dictionary, peer: int) -> String:
	for row: Dictionary in fight.get("toons", []):
		if int(row.get("id", 0)) == peer:
			return String(row.get("name", "A Toon"))
	return "A Toon"


func _on_rally() -> void:
	ToonNet.ask_gag(int(_fight.get("id", 0)), _SKILLS.RALLY, -1, -1, 0)


## The gags the crowd throws back in the Critic's theater, and the refill in the middle.
func _take_gifts(fight: Dictionary) -> void:
	var gifts: Dictionary = fight.get("gifts", {})
	var token := "%d:%d" % [int(fight.get("id", 0)), int(gifts.get("n", 0))]
	if gifts.is_empty() or token == _gift_token or not _mine(fight):
		return
	_gift_token = token
	var toon := _toon()
	var loadout: ToonLoadout = toon.call("battle_loadout") if toon != null else null
	if loadout == null:
		return
	var crowd := String(gifts.get("why", "")) == "crowd"
	for gift: Array in (gifts["rows"] as Dictionary).get(str(ToonNet.peer_id()), []):
		var track := int(gift[0])
		var level := int(gift[1])
		loadout.set_gag(track, level, loadout.count_of(track, level) + int(gift[2]), loadout.unlocked(track, level))
		if String(gifts.get("why", "")) == "doodle":
			_log_line("A Doodle brought back your %s!" % loadout.gag_name(track, level), _LOG_TOON)
		elif crowd:
			_log_line("The crowd threw you a %s!" % loadout.gag_name(track, level), _LOG_TOON)
	if String(gifts.get("why", "")) == "refill":
		_log_line("Your gags are filled up again!", _LOG_TOON)
	_save_soon(loadout)
	if _menu.is_built():
		pouch_changed()
	if String(gifts.get("why", "")) == "doodle":
		return
	get_tree().call_group("theater_show", "throw_gags", gifts, _actor_for)


func _movie_playing() -> bool:
	var movie := _gags as GagMovie
	return movie != null and movie.has_aim()


func _play(fight: Dictionary, _delta: float) -> void:
	var state := String(fight.get("state", ""))
	var seq := int(fight.get("seq", 0))
	if state != "movie":
		var movie := _gags as GagMovie
		if movie != null:
			movie.end_aim()
		if _movie_seq != -1:
			_log_rest()
			_end_round_tasks()
			_show_gen += 1
			_movie_seq = -1
		if state != "reward":
			# Wiping the message on every frame while a gag is picked made it pop in over and over.
			if state != "input" and not _banner.is_coming():
				_banner.text = ""
			_pose_local("", 0.0)
		if state == "input":
			_remember(fight, false)
			_take_gifts(fight)
			_banner.roof = minf(_menu.roof(), _hud.roof())
			# A Cog still walking up has the middle of the screen, health card and all.
			var notice := _MINI.notice(fight) if _mine(fight) and _lone_walker(fight) == null else ""
			if notice == "" and fight.has("rally") and _mine(fight):
				_banner.tell("Gags are %d%% more likely to hit this round!" % _SKILLS.RALLY_HIT, {"title": "Rally!", "art": _KNOW.picture("rally")})
			elif notice != "" or not _banner.is_coming():
				_banner.tell(notice, _MINI.notice_look(fight))
	if state == "reward":
		_banner.text = ""
		# Each floor starts its seq over. The top floor's card is a different battle.
		var reward_key := "%s:%s" % [fight.get("id", 0), seq]
		if _reward_key != reward_key:
			_reward_key = reward_key
			_dance = 0.0
			# What came back in the last round still counts.
			_take_gifts(fight)
			if _mine(fight):
				_log_line("The battle is won!", _LOG_HEAD)
				_take_winnings(fight)
				_tell_tasks(_task_watch.win(_battle_hood()))
				_FEATS.note("won")
				_end_round_tasks()
			_pay_promotion(fight)
			if _mine(fight) and not bool(fight.get("floor_clear", false)):
				if _boss_card_waits(String(fight.get("slug", ""))):
					_apply_my_reward(fight)
					DisguisePage.take_reward()
				else:
					# Every won battle shows the gag experience card: streets, Cog HQs,
					# and the top floor of a cog building.
					_reward_token += 1
					_show_reward(fight, _reward_token, true)
			# A cleared floor banks the gag points. The card waits for the top floor.
		_dance += _delta
		_pose_roster(fight, "victory", _dance)
		return
	if state != "movie" or _movie_seq == seq:
		return
	_movie_seq = seq
	_remember(fight, true)
	_show_gen += 1
	_show_movie(fight, _show_gen)


## getShowInterval(displayName, 3.5): a third of the way in, then up until the end.
func _name_attack(attack: String, token: int) -> void:
	await get_tree().create_timer(3.5 * 0.3).timeout
	if token != _show_gen or not is_inside_tree() or String(_fight.get("state", "")) != "movie":
		return
	_attack_note.text = attack
	_place_attack_name()
	_attack_note.visible = true
	await get_tree().create_timer(3.5 * 0.7).timeout
	if is_inside_tree() and token == _show_gen:
		_attack_note.visible = false


## In the middle of the top of the screen, in the space the screen UI leaves free.
func _place_attack_name() -> void:
	var view := get_viewport().get_visible_rect().size
	var high := view.y * 0.05
	var tall := view.y * 0.12
	var left := view.x * 0.01
	var right := view.x * 0.99
	var toon := _toon()
	if toon != null:
		var areas: Dictionary = preload("res://scenes/shticker/screen_mover.gd").rects(toon.call("_hud"), get_parent())
		for id: String in areas:
			var area: Rect2 = areas[id]
			if area.position.y > high + tall or area.end.y < high:
				continue
			if area.get_center().x < view.x * 0.5:
				left = maxf(left, area.end.x + view.x * 0.01)
			else:
				right = minf(right, area.position.x - view.x * 0.01)
	if right - left < view.x * 0.25:
		left = view.x * 0.01
		right = view.x * 0.99
	var px := maxi(roundi(view.y * 0.1), 1)
	ToonGui.fit_width(_attack_note, px, right - left)
	var wide := _attack_note.get_theme_font("font").get_string_size(_attack_note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _attack_note.get_theme_font_size("font_size")).x
	_attack_note.size = Vector2(wide, tall)
	_attack_note.position = Vector2(clampf((view.x - wide) * 0.5, left, maxf(right - wide, left)), high)


func _drop_attack_name() -> void:
	_attack_note.visible = false
	Nametags.kept_clear = 0.0


func _show_movie(fight: Dictionary, token: int) -> void:
	_drop_attack_name()
	_banner.text = ""
	var beats: Array = fight.get("beats", [])
	_gags.call("ask_props", beats, Callable(self, "_cog_node"))
	# Only the Toons in the line feel the ground shake.
	(_gags as GagMovie).shakes = _mine(fight)
	_gags.call("expect_guests", _guests_in(beats, "npc"))
	_gags.set("pet_stage", _battle_basis(fight)["origin"])
	_log_rest()
	if _mine(fight):
		_tell_tasks(_task_watch.begin_round(fight, ToonNet.peer_id()))
		_unsaid = beats.duplicate()
		_log_line("Round %d" % int(fight.get("round", 1)), _LOG_HEAD)
	var index := 0
	while index < beats.size():
		if token != _show_gen or not is_inside_tree():
			return
		if String(_fight.get("state", "")) != "movie":
			return
		var lead: Dictionary = beats[index]
		var group: Array = [lead]
		var cursor := index + 1
		while cursor < beats.size():
			var nxt: Dictionary = beats[cursor]
			var follower := float(nxt.get("dur", 1.0)) <= 0.001 and _same_gag(lead, nxt)
			if not follower and not GagMovie.same_chorus(lead, nxt):
				break
			group.append(nxt)
			cursor += 1
		var attacking: Array = []
		var local_throws := false
		for item in group:
			var row: Dictionary = item
			if String(row.get("kind", "")) != "gag":
				continue
			var peer := int(row.get("toon", -1))
			if not attacking.has(peer):
				attacking.append(peer)
			if peer == ToonNet.peer_id():
				local_throws = true
		if attacking.is_empty():
			attacking.append(int(lead.get("toon", -1)))
		_idle_others(attacking)
		if not local_throws and int(lead.get("toon", -1)) != ToonNet.peer_id():
			_pose_local("", 0.0)
		var applied := {}
		var banner := String(lead.get("banner", ""))
		# What a Cog calls its attack is for the Toons who are in this battle.
		# A doodle's trick has to be over first.
		var after := String(lead.get("kind", "")) == "pet"
		if banner != "" and not after and _mine(fight):
			_banner.tell(banner, _MINI.beat_look(lead), true)
		if (String(lead.get("kind", "")) in ["cog", "dig", "ball_in", "wreck"] or String(lead.get("kind", "")) in _BEAT.KINDS or String(lead.get("kind", "")) in _CROWD.KINDS or String(lead.get("kind", "")) in _NIGHT.KINDS or String(lead.get("kind", "")) in _SNAP.KINDS or String(lead.get("kind", "")) in _MANAGE.KINDS or String(lead.get("kind", "")) in _THINK.KINDS or String(lead.get("kind", "")) in _WET.KINDS or String(lead.get("kind", "")) in _HEAT.KINDS or String(lead.get("kind", "")) in _DUST.KINDS or String(lead.get("kind", "")) in _LOCK.KINDS) and String(lead.get("attack", "")) != "" and _mine(fight):
			Nametags.kept_clear = 0.19
			_name_attack(String(lead["attack"]), token)
		await _gags.play(group, Callable(self, "_actor_for"), Callable(self, "_cog_node"), func() -> bool:
			return token == _show_gen and is_inside_tree()
		, func() -> void:
			if banner != "" and after and _mine(fight) and not applied.has("told"):
				applied["told"] = true
				_banner.tell(banner, _MINI.beat_look(lead), true)
			for shown in _gags.party():
				var row: Dictionary = shown
				var key := _beat_key(row)
				if bool(applied.get(key, false)):
					continue
				applied[key] = true
				_apply_beat(row)
				_credit(fight, row)
		)
		if token == _show_gen:
			_drop_attack_name()
		if banner != "":
			_banner.text = ""
		if String(lead.get("kind", "")) == "run" and int(lead.get("toon", -1)) == ToonNet.peer_id():
			if token == _show_gen and is_inside_tree():
				_run_home()
			return
		for missed in group:
			var missed_row: Dictionary = missed
			var missed_key := _beat_key(missed_row)
			if bool(applied.get(missed_key, false)):
				continue
			applied[missed_key] = true
			_apply_beat(missed_row)
			_credit(fight, missed_row)
		for told: Dictionary in group:
			_unsaid.erase(told)
			_log_beat(told)
		if String(lead.get("kind", "")) == "pet" and bool(lead.get("hit", false)) and int(lead.get("toon", -1)) == ToonNet.peer_id():
			preload("res://scenes/pets/doodle_kennel.gd").learn(int(lead.get("level", 0)))
		index = cursor


## Anything the movie was cut off before showing still goes in the battle log.
func _log_rest() -> void:
	for beat: Dictionary in _unsaid:
		_log_beat(beat)
	_unsaid.clear()


## Every beat comes with its own sentence. The colors say whose turn it was.
func _log_beat(beat: Dictionary) -> void:
	var words := String(beat.get("text", ""))
	if words == "" or not _mine(_fight):
		return
	var kind := String(beat.get("kind", ""))
	var ink := _LOG_COG if kind in ["cog", "mulligan", "upgraded", "savings", "denied", "dig", "ball_in", "wreck", "burst"] or kind in _BEAT.KINDS or kind in _CROWD.KINDS or kind in _NIGHT.KINDS or kind in _SNAP.KINDS or kind in _MANAGE.KINDS or kind in _THINK.KINDS or kind in _WET.KINDS or kind in _HEAT.KINDS or kind in _DUST.KINDS or kind in _LOCK.KINDS else _LOG_TOON
	if beat.has("hit") and not bool(beat["hit"]):
		ink = _LOG_MISS
	_log_line(words, ink)


func _log_line(words: String, ink: Color) -> void:
	var toon := _toon()
	var chat: Node = toon.call("_hud").get_node_or_null("SpeedChat") if toon != null and toon.has_method("_hud") else null
	if chat != null:
		chat.call("log_battle_line", words, ink)


func _same_gag(lead: Dictionary, nxt: Dictionary) -> bool:
	if String(lead.get("kind", "")) == "pet" and String(nxt.get("kind", "")) == "pet":
		return int(lead.get("toon", -1)) == int(nxt.get("toon", -2))
	if String(lead.get("kind", "")) != "gag" or String(nxt.get("kind", "")) != "gag":
		return false
	var track := int(lead.get("track", -1))
	var level := int(lead.get("level", -1))
	if not ToonLoadout.affects_group(track, level):
		return false
	return track == int(nxt.get("track", -2)) and level == int(nxt.get("level", -2)) and int(lead.get("toon", -1)) == int(nxt.get("toon", -2))


func _actor_for(peer: int) -> ToonActor:
	var toon := _toon()
	if toon == null:
		return null
	if peer == ToonNet.peer_id():
		return toon.call("battle_actor")
	return toon.call("remote_actor", peer)


## MovieSOS. Only the one who called sends the message.
func _shout(beat: Dictionary) -> void:
	var peer := int(beat.get("toon", 0))
	var mine := peer == ToonNet.peer_id()
	var called := String(beat.get("friend_name", ""))
	var words := "%s HELP!" % called if mine and called != "" else "HELP!"
	var actor := _actor_for(peer)
	if actor != null:
		actor.set_meta("chat_line", words)
		actor.set_meta("chat_kind", "speed")
		actor.set_meta("chat_until", Time.get_ticks_msec() + 2800)
		ToonSpeech.speak(actor, words)
	var social := ToonSocial.live()
	if mine and social != null:
		social.call_for_help(int(beat.get("friend", 0)))


## Its Toon's doodle sits behind everyone, off to the side, and watches. In a Cog building it
## waits outside, and then it isn't there to be found.
const _SEAT_BACK := 15.0
const _SEAT_SIDE := 7.5
var _pet_seat := Vector3.INF
var _pet_seat_for := ""


func _my_doodle() -> Node3D:
	var pet := get_parent().get_node_or_null("Doodle") as Node3D
	return pet if pet != null and bool(pet.get("roaming")) and not bool(pet.get("away")) else null


func _seat_doodle(fight: Dictionary) -> void:
	var pet := _my_doodle()
	if pet == null or not _mine(fight):
		return
	var cogs := _center(fight.get("cogs", []))
	if (fight.get("cogs", []) as Array).is_empty():
		cogs = _pet_look
	_pet_look = cogs
	var token := str(fight.get("id", 0))
	if _pet_seat_for != token:
		_pet_seat_for = token
		_pet_seat = _find_seat(fight)
	var worried := false
	for row: Dictionary in fight.get("toons", []):
		if int(row.get("id", 0)) == ToonNet.peer_id():
			worried = int(row.get("hp", 1)) * 4 < int(row.get("max_hp", 1))
	pet.call("watch_battle", _pet_seat, cogs, worried)
	if String(fight.get("state", "")) == "reward":
		pet.call("feel_battle", "win")


var _pet_look := Vector3.ZERO


## The roomiest spot to one side of the Toons.
func _find_seat(fight: Dictionary) -> Vector3:
	var basis := _battle_basis(fight)
	var origin: Vector3 = basis["origin"]
	var forward: Vector3 = basis["forward"]
	var right: Vector3 = basis["right"]
	var toons := _center(fight.get("toons", []))
	if (toons - origin).dot(forward) > 0.0:
		forward = -forward
	var space := get_viewport().find_world_3d().direct_space_state
	var best := toons - forward * 3.0
	var most := 0.0
	for side: float in [1.0, -1.0]:
		var wanted := origin - forward * _SEAT_BACK * 0.6 + right * side * _SEAT_SIDE
		wanted.y = toons.y
		var chest := toons + Vector3.UP * 1.5
		var ray := PhysicsRayQueryParameters3D.create(chest, wanted + Vector3.UP * 1.5, 1)
		var body := _toon().get("_body") as CollisionObject3D
		if body != null:
			ray.exclude = [body.get_rid()]
		var hit := space.intersect_ray(ray)
		var far := chest.distance_to(wanted + Vector3.UP * 1.5)
		if not hit.is_empty():
			far = maxf(chest.distance_to(hit["position"] as Vector3) - 1.6, 0.0)
		if far > most + 0.5:
			most = far
			best = toons + (wanted - toons).normalized() * far
	return best


func _doodle_feels(beat: Dictionary) -> void:
	var pet := _my_doodle()
	if pet == null or not _mine(_fight):
		return
	var kind := String(beat.get("kind", ""))
	if kind == "gag" and bool(beat.get("hit", false)):
		pet.call("feel_battle", "cheer")
	for victim: Dictionary in beat.get("victims", []):
		if int(victim.get("id", 0)) == ToonNet.peer_id():
			pet.call("feel_battle", "ouch" if bool(victim.get("hit", false)) else "phew")


func _doodle_free() -> void:
	_pet_seat_for = ""
	var pet := get_parent().get_node_or_null("Doodle") as Node3D
	if pet != null:
		pet.call("stop_watching")


func _apply_beat(beat: Dictionary) -> void:
	_doodle_feels(beat)
	if beat.has("cheer"):
		_cheer_up(beat["cheer"])
	if String(beat.get("kind", "")) == "savings":
		_apply_savings(beat)
		return
	if String(beat.get("kind", "")) == "denied":
		return
	if String(beat.get("kind", "")) == "call":
		_shout(beat)
		return
	if String(beat.get("kind", "")) == "mulligan":
		var back := int(beat.get("back", 0))
		_shown["m:%d" % int(beat.get("cog", 0))] = 0
		_shown["c:%d" % back] = int(beat.get("back_hp", 1))
		var risen := _cog_node(back)
		if risen != null and risen.has_method("stand_again"):
			risen.call("stand_again", int(beat.get("back_hp", 1)), int(beat.get("back_max", 1)))
		return
	if String(beat.get("kind", "")) == "upgraded":
		var made := int(beat.get("made", 0))
		_shown["u:%d" % made] = 0
		var better := _cog_node(made) as Node3D
		if better != null:
			_MINI.finish_plans(better)
			better.call("gain_life")
			_spark(better.global_position + Vector3.UP * _body_height(better) * 0.6)
		return
	if beat.has("dug"):
		_shown["d:%d" % int(beat.get("cog", 0))] = int(beat["dug"])
	if String(beat.get("kind", "")) == "dig":
		return
	if String(beat.get("kind", "")) == "ball_in":
		_shown["w:%d" % int(beat.get("cog", 0))] = 1
		return
	if String(beat.get("kind", "")) == "double":
		_shown["b:%d" % int(beat.get("cog", 0))] = 1
	if String(beat.get("kind", "")) in _CROWD.KINDS or bool(beat.get("cheered", false)):
		get_tree().call_group("theater_show", "tell", beat, _actor_for)
	if String(beat.get("kind", "")) in _NIGHT.KINDS or bool(beat.get("paid", false)):
		get_tree().call_group("night_show", "tell", beat, _actor_for)
	if beat.has("ice"):
		_shown["i:%d" % int(beat.get("cog", 0))] = int(beat["ice"])
	if String(beat.get("kind", "")) in _SNAP.KINDS:
		get_tree().call_group("snow_show", "tell", beat)
	if String(beat.get("kind", "")) in _THINK.KINDS:
		get_tree().call_group("tank_show", "tell", beat, _actor_for)
	for ripe: Variant in beat.get("ripe", []):
		_shown["g:%d" % int(ripe)] = 0
	if bool(beat.get("popped", false)) and bool(beat.get("hit", false)):
		get_tree().call_group("tank_show", "pop", int(beat.get("cog", 0)))
	for gone: Variant in beat.get("unplug", []):
		_shown["c:%d" % int(gone)] = 0
	if beat.has("fuse"):
		var burnt := _cog_node(int(beat.get("cog", 0))) as Node3D
		_shown["c:%d" % int(beat.get("cog", 0))] = int(beat["fuse_hp"])
		if burnt != null:
			_float_hp(burnt, "-%d\nShort Circuit!" % int(beat["fuse"]), _THINK.STORM.lightened(0.3))
	if beat.has("memo_off"):
		_shown["y:%d" % int(beat["memo_off"])] = 0
	if beat.has("share"):
		var share: Dictionary = beat["share"]
		_shown["c:%d" % int(share["cog"])] = int(share["hp"])
		var helper := _cog_node(int(share["cog"])) as Node3D
		if helper != null and int(share["damage"]) > 0:
			_float_hp(helper, "-%d\nPassed On" % int(share["damage"]), _MANAGE.NOTE)
	if String(beat.get("kind", "")) in _WET.KINDS:
		get_tree().call_group("damp_show", "tell", beat)
	if beat.has("dust"):
		get_tree().call_group("dust_show", "tell", beat)
	if beat.has("locks"):
		get_tree().call_group("lock_show", "tell", beat)
	if beat.has("steam"):
		_shown["p:%d" % int(beat.get("cog", 0))] = int(beat["steam"])
		get_tree().call_group("steam_show", "tell", beat, _cog_node(int(beat.get("cog", 0))))
	if beat.has("sip") or beat.has("splash"):
		var bather := _cog_node(int(beat.get("cog", 0))) as Node3D
		_shown["c:%d" % int(beat.get("cog", 0))] = int(beat.get("sip_hp", beat.get("splash_hp", 1)))
		if bather != null and beat.has("sip"):
			_float_hp(bather, "+%d\nRain Check" % int(beat["sip"]), Color(0.0, 0.9, 0.0, 1.0))
		elif bather != null:
			_float_hp(bather, "-%d\nAll Washed Up!" % int(beat["splash"]), _WET.WATER.lightened(0.3))
	if String(beat.get("kind", "")) == "memo":
		_shown["y:%d" % int(beat.get("on", 0))] = 1
	if String(beat.get("kind", "")) == "ice_over":
		_shown["i:%d" % int(beat.get("on", 0))] = 1
	if String(beat.get("kind", "")) in ["lights_out", "lights_on"]:
		_shown["n:%d" % int(beat.get("cog", 0))] = int(String(beat["kind"]) == "lights_out")
	if String(beat.get("kind", "")) in ["ice_over", "cold_snap", "breath", "memo", "cuts", "saw", "trial_cut", "called", "harvest", "ripe", "plug_in", "mind_read", "short_out", "soak", "rain_check", "leak", "run_bath", "washed_up", "heat_up", "crack_up", "pipe_burst", "dust_up", "swept_up", "spring_clean", "achoo", "lock_up", "under_lock", "lost_keys", "dead_bolt", "bill", "lights_out", "lights_on", "double", "count_in", "off_beat", "score", "review", "wind_up", "overruled"]:
		return
	if beat.has("upgrade") and int(beat["upgrade"]) == 0:
		_shown["u:%d" % int(beat.get("cog", 0))] = 0
	if beat.has("overtime") and not bool(beat["overtime"]):
		_shown["o:%d" % int(beat.get("cog", 0))] = 0
	if beat.has("drink"):
		var drinker := _cog_node(int(beat.get("cog", 0))) as Node3D
		_shown["c:%d" % int(beat.get("cog", 0))] = int(beat["drink_hp"])
		if drinker != null:
			_float_hp(drinker, "+%d" % int(beat["drink"]), Color(0.0, 0.9, 0.0, 1.0))
	var victims: Array = beat.get("victims", [])
	if victims.is_empty():
		_apply_one(beat)
		return
	for item in victims:
		if not (item is Dictionary):
			continue
		var victim: Dictionary = item
		var row := {
			"kind": "cog",
			"cog": int(beat.get("cog", 0)),
			"toon": int(victim.get("id", 0)),
			"toon_id": int(victim.get("id", 0)),
			"hit": bool(victim.get("hit", false)),
			"damage": int(victim.get("damage", 0)),
			"died": bool(victim.get("died", false)),
			"laughed": bool(victim.get("laughed", false)),
		}
		if bool(victim.get("hit", false)):
			row["toon_hp"] = int(victim.get("hp", 0))
		_apply_one(row)


## The coins fly from the Mint Supervisor to every Cog he heals.
func _apply_savings(beat: Dictionary) -> void:
	var boss := _cog_node(int(beat.get("cog", 0))) as Node3D
	_shown["s:%d" % int(beat.get("cog", 0))] = 0
	if boss == null:
		return
	_MINI.show_shield(boss, 0, 1)
	var token := _show_gen
	var from := boss.global_position + Vector3(0.0, _body_height(boss) * 0.6, 0.0)
	var travel := _MINI.HEALED_AT - _MINI.SPENT_AT
	for item: Dictionary in beat.get("healed", []):
		var cog := _cog_node(int(item.get("cog", 0))) as Node3D
		if cog == null:
			continue
		if cog != boss:
			_MINI.throw_coins(self, from, cog.global_position + Vector3(0.0, _body_height(cog) * 0.6, 0.0), travel)
		var land := create_tween()
		land.tween_interval(travel)
		land.tween_callback(func() -> void:
			if token != _show_gen or not is_instance_valid(cog):
				return
			_shown["c:%d" % int(item.get("cog", 0))] = int(item.get("hp", 1))
			if int(item.get("heal", 0)) > 0:
				_float_hp(cog, "+%d" % int(item["heal"]), Color(0.0, 0.9, 0.0, 1.0))
		)


func _apply_one(beat: Dictionary) -> void:
	var cog_id := int(beat.get("cog", 0))
	if beat.has("coins") and bool(beat.get("hit", false)):
		var coin_key := "s:%d" % cog_id
		_shown[coin_key] = mini(int(_shown.get(coin_key, 0)), int(beat["coins"]))
	if beat.has("cog_hp") and int(beat.get("cog_hp", -1)) >= 0 and cog_id != 0:
		var next_hp := int(beat.get("cog_hp", 0))
		var cog_key := "c:%d" % cog_id
		# Overlapping gags report the hp after that gag in server order. Keep the
		# lower value when a later hit is drawn first, unless the cog just revived.
		if _shown.has(cog_key) and not bool(beat.get("revived", false)):
			next_hp = mini(int(_shown[cog_key]), next_hp)
		_shown[cog_key] = next_hp
		if next_hp <= 0 and not bool(beat.get("revived", false)):
			var down := _cog_node(cog_id) as Node3D
			if down != null:
				_LAB.ice(down, false)
	var toon_id := int(beat.get("toon", 0))
	if beat.has("toon_hp"):
		_shown["t:%d" % int(beat.get("toon_id", toon_id))] = int(beat.get("toon_hp", 0))
		toon_id = int(beat.get("toon_id", toon_id))
	if _laff_hold.x >= 0 and toon_id == ToonNet.peer_id():
		_shown["t:%d" % toon_id] = _laff_hold.x
	if bool(beat.get("laughed", false)) and toon_id == ToonNet.peer_id():
		_KNOW.note_laugh()
		_log_line("Last Laugh: You are still standing with 1 Laff! Nothing else can hurt you this round.", _LOG_TOON)
	_push_laff(toon_id)
	_show_number(beat)
	if bool(beat.get("hit", false)) and int(beat.get("toon_hp", 1)) <= 0 and int(_shown.get("t:%d" % toon_id, 0)) <= 0:
		_begin_sad(toon_id, beat)


## Suit.showHpText and Toon.showHpText. A hit prints the signed number in red or
## green. A miss prints MISSED. The card starts at half the body height, rises
## for a second, holds, then fades.
func _show_number(beat: Dictionary) -> void:
	var kind := String(beat.get("kind", "gag"))
	var track := int(beat.get("track", -1))
	var hit := bool(beat.get("hit", false))
	var damage := int(beat.get("damage", 0))
	if kind == "pet" and not hit:
		return
	var heal := kind == "pet" or (kind != "cog" and track == ToonLoadout.TOON_UP)
	var host: Node3D = null
	if kind == "cog" or heal:
		var shown: Variant = _actor_for(int(beat.get("toon_id", beat.get("toon", 0))))
		if is_instance_valid(shown) and shown is Node3D:
			host = shown
	else:
		var cog: Variant = _cog_node(int(beat.get("cog", 0)))
		if is_instance_valid(cog) and cog is Node3D:
			host = cog
	if host == null:
		return
	var text := ""
	var color := Color(0.9, 0.0, 0.0, 1.0)
	if not hit and not (heal and damage > 0):
		text = "MISSED"
		color = Color(1.0, 0.0, 0.0, 1.0)
	elif heal and damage > 0:
		text = "+%d" % damage
		color = Color(0.0, 0.9, 0.0, 1.0)
	elif damage > 0:
		text = "-%d" % damage
		if int(beat.get("soaked", 0)) >= damage:
			# The coins took all of it.
			text += "\nCoins"
			color = _MINI.GOLD
	elif int(beat.get("shrugged", 0)) > 0:
		text = "Not Impressed"
		color = _CROWD.GOLD
	elif bool(beat.get("laughed", false)):
		text = "Ha ha!"
	else:
		return
	if bool(beat.get("laughed", false)):
		text += "\nLast Laugh!"
		color = _SKILL_INK
	if hit and bool(beat.get("halved", false)):
		text += "\nDug In"
		color = _GROUND.DIRT
	if hit and bool(beat.get("old_joke", false)):
		text += "\nHeard It!"
		color = _BEAT.PLUM.lightened(0.25)
	if hit and bool(beat.get("on_ice", false)):
		text += "\nOn Ice"
		color = _SNAP.ICE
	if hit and bool(beat.get("cracked", false)):
		text += "\nCracked!"
		color = _SNAP.ICE.lightened(0.2)
	if hit and bool(beat.get("passed_on", false)):
		text += "\nHalf!"
		color = _MANAGE.NOTE
	if hit and bool(beat.get("no_help", false)):
		text += "\nNo Help!"
		color = _MANAGE.EASY.lightened(0.2)
	if hit and bool(beat.get("knew", false)):
		text += "\nCalled It!"
		color = _THINK.PINK
	if hit and bool(beat.get("surprised", false)):
		text += "\nSurprise!"
		color = _THINK.EASY.lightened(0.2)
	if hit and bool(beat.get("shielded", false)):
		text += "\nShielded!"
		color = _SPOT.COLORS[_SPOT.GOLD]
	if hit and bool(beat.get("filtered", false)):
		text += "\nFiltered!"
		color = _SPOT.COLORS[_SPOT.ULTRAVIOLET].lightened(0.3)
	if hit and bool(beat.get("doused", false)):
		text += "\nPut Out!"
		color = _WET.WATER.lightened(0.15)
	if hit and bool(beat.get("soggy", false)):
		text += "\nSoggy!"
		color = _WET.WATER.lightened(0.15)
	if hit and beat.has("dust_gone"):
		text += "\nDust Blown Away!" if String(beat["dust_gone"]) == "blown" else "\nDust Washed Away!"
		color = _DUST.FRESH
	if hit and beat.has("unlocked"):
		text += "\n%s Unlocked!" % ToonLoadout.TRACK_NAMES[int(beat["unlocked"])]
		color = _LOCK.BRASS.lightened(0.25)
	if hit and bool(beat.get("chilled", false)):
		text += "\nCold Shower!"
		color = _HEAT.COLD
	if hit and bool(beat.get("cooled_off", false)):
		text += "\nCooled Off!"
		color = _HEAT.COLD
	if hit and bool(beat.get("popped", false)):
		text += "\nPopped!"
		color = _THINK.GLASS.lightened(0.2)
	if hit and bool(beat.get("paid", false)):
		text += "\nPaid!"
		color = _MINI.GOLD
	var surge := String(beat.get("surge", ""))
	if surge != "":
		text += "\n" + surge
		if not heal:
			color = Color(0.0, 0.0, 1.0, 1.0)
	_float_hp(host, text, color)
	var combo := int(beat.get("combo", 0))
	if beat.has("tell"):
		# The number is read first, and the combo's when there is one.
		_TELL.over(host, _body_height(host), String(beat["tell"]), 1.1 if combo > 0 else 0.35, not _mine(_fight))
	if combo <= 0:
		return
	# The combo number replaces the hit number 0.75s later, in yellow.
	var later := create_tween()
	later.tween_interval(0.75)
	later.tween_callback(_float_hp.bind(host, "-%d" % combo, Color(1.0, 1.0, 0.0, 1.0)))


func _float_hp(host: Node3D, text: String, color: Color, low := false) -> void:
	if not is_instance_valid(host):
		return
	if host.has_meta("hp_text"):
		var previous: Variant = host.get_meta("hp_text")
		if is_instance_valid(previous) and previous is Node:
			(previous as Node).queue_free()
		host.remove_meta("hp_text")
	var height := _body_height(host)
	var label := Label3D.new()
	label.text = text
	label.font = ToonGui.sign_font()
	label.font_size = 64
	label.pixel_size = 0.015
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.modulate = color
	label.outline_size = 0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Toon models stand along their own Z, so up is worked out for them.
	var up := Vector3.UP
	if absf(host.global_basis.y.normalized().y) < 0.5:
		up = host.global_basis.inverse() * Vector3.UP
	label.position = up * height * (0.0 if low else 0.5)
	host.add_child(label)
	host.set_meta("hp_text", label)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position", up * (height * 0.3 if low else height + 1.5), 1.0)
	tween.tween_interval(0.85)
	tween.tween_property(label, "modulate:a", 0.0, 0.1)
	tween.tween_callback(_drop_number.bind(host, label))


## Either one may be gone by the time the number has faded, so neither has a type.
func _drop_number(host: Variant, label: Variant) -> void:
	if is_instance_valid(host) and is_instance_valid(label) and host.get_meta("hp_text", null) == label:
		host.remove_meta("hp_text")
	if is_instance_valid(label):
		label.queue_free()


func _body_height(host: Node3D) -> float:
	var low := INF
	var high := -INF
	for node in host.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		low = minf(low, box.position.y)
		high = maxf(high, box.position.y + box.size.y)
	if high <= low:
		return 4.0
	return clampf(high - host.global_position.y, 2.5, 9.0)


## What the battle has shown so far, for ToonTasks about how it is fought. They are saved
## at the end of the round.
func _tell_tasks(events: Array[Dictionary]) -> void:
	var tasks := ToonTasks.live()
	if tasks == null or events.is_empty():
		return
	var place := _battle_hood()
	for event in events:
		event["place"] = place
	tasks.note_events(events, true)


func _credit(fight: Dictionary, beat: Dictionary) -> void:
	if _mine(fight):
		_tell_tasks(_task_watch.see(beat))
	var fight_id := int(fight.get("id", 0))
	if _credited_fight != fight_id:
		_credited_fight = fight_id
		_credited.clear()
	# A pink slip is not a gag, and it still defeats the cog. Quest credit
	# is what puts the task line on the victory card.
	var kind := String(beat.get("kind", ""))
	if not _mine(fight) or not kind in ["gag", "fire", "wreck"]:
		return
	var own := int(beat.get("toon", 0)) == ToonNet.peer_id()
	if own and kind == "gag":
		_note_gag(beat)
	if own and kind == "gag" and not bool(beat.get("hit", false)):
		_FEATS.note("miss")
	# A Toon-Up is for no Cog at all.
	if int(beat.get("cog", 0)) <= 0:
		return
	# A v2.0 gets back up. That knockdown is not a defeat. The Skelecog
	# that stays down is the one QuestManagerAI puts in suitsKilled.
	if bool(beat.get("revived", false)):
		return
	if int(beat.get("cog_hp", 1)) > 0:
		return
	var cog_id := int(beat.get("cog", 0))
	if _credited.has(cog_id):
		return
	_credited[cog_id] = true
	var code := ""
	var dept := ""
	var level := -1
	var skeleton := false
	var revives := 0
	var facility := false
	var outfit := ""
	var sort := {}
	for item in fight.get("cogs", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == cog_id:
			code = String((item as Dictionary).get("code", ""))
			dept = String((item as Dictionary).get("dept", ""))
			level = int((item as Dictionary).get("level", -1))
			skeleton = bool((item as Dictionary).get("skeleton", false))
			revives = int((item as Dictionary).get("revives", 0))
			facility = bool((item as Dictionary).get("boss", false))
			outfit = String((item as Dictionary).get("outfit", ""))
			sort = _sort_of(item)
			# getMaxSkeleRevives is still set after the suit has used its revive.
			if bool((item as Dictionary).get("had_revives", false)):
				revives = maxi(revives, 1)
			break
	# The Clean Sweep can make these all day long, so they count for nothing.
	if _DUST.is_dusty({"outfit": outfit}):
		return
	_note_feats(beat, own, level)
	var tasks := ToonTasks.live()
	if facility and outfit != "":
		var met := CogGallery.note_mini_boss(outfit, code)
		# The ones with a building of their own are told about when it is won.
		if tasks != null and met != "" and _BOSS_PLACES.place_of(met) == "":
			tasks.note_mini_boss(met, _battle_hood(), _other_laff(fight))
	if tasks != null:
		var head := code == "vp" or code == "cfo" or code == "cj" or code == "ceo"
		var helpers := _other_laff(fight)
		var place := _battle_hood()
		var how: Dictionary = _task_watch.how(beat)
		how.merge(sort)
		how["twice"] = not facility and _KNOW.counts_twice()
		tasks.note_cog_defeat(code, place, dept, level, skeleton, revives, head, helpers, how)
		if bool(how.get("doubled", false)):
			_tell_skill("Counts Twice", "That Cog counted twice for a ToonTask!", "Counts Twice!", 1.2)


## For the My Stats page. A gag that hits every Cog is still one gag.
func _note_gag(beat: Dictionary) -> void:
	var track := int(beat.get("track", -1))
	if track < 0:
		return
	if _gag_round != _show_gen:
		_gag_round = _show_gen
		_FEATS.note("used:%d" % track)
	if bool(beat.get("hit", false)) and int(beat.get("damage", 0)) > 0:
		_FEATS.note("power:%d" % track, int(beat["damage"]))


## The silly things a defeat can earn an achievement for.
func _note_feats(beat: Dictionary, own: bool, level: int) -> void:
	if _strike_round != _show_gen:
		_strike_round = _show_gen
		_strikes = 0
	_strikes += 1
	if _strikes == 4:
		_FEATS.note("strike")
	if not own:
		return
	if String(beat.get("kind", "")) == "fire":
		_FEATS.note("slip")
		return
	var loadout := _loadout()
	if loadout != null and loadout.hp == 1:
		_FEATS.note("whisker")
	if String(beat.get("kind", "")) != "gag":
		return
	var gag := int(beat.get("level", -1))
	if level >= 8 and gag == 0 and ToonLoadout.TRACK_NAMES[int(beat.get("track", 0))] == "Throw":
		_FEATS.note("cupcake")
	elif level == 1 and gag == 6:
		_FEATS.note("too_much")


## What only ToonTasks ask about a Cog: which version it is, whether it is a laser
## Skelecog or a waiter, whether it came with an invasion, and what it was beaten in.
func _sort_of(cog: Dictionary) -> Dictionary:
	var place := _battle_hood()
	var outside := (place < 10000 or place >= 15000) and not bool(cog.get("boss", false))
	return {
		"version": int(cog.get("version", 0)), "light": bool(cog.get("light", false)), "serves": bool(cog.get("serves", false)),
		"henchman": bool(cog.get("henchman", false)),
		"inside": _sorts_inside(),
		"office_stars": int(_fight.get("office_stars", 0)),
		"invasion": outside and _HOLIDAYS.invasion_sig(_street_district()) != "",
	}


func _sorts_inside() -> Array[String]:
	var kind := "factory" if _factory_street() else _TRIPS.kind_of(_street_slug())
	if kind in ["factory", "mint", "office", "course", "blueprint"]:
		return ["hall" if kind == "blueprint" else kind, "facility"]
	var building := get_parent().get_node_or_null("CogBuilding")
	if building != null and int(_fight.get("building", 0)) != 0:
		return building.call("sorts_inside")
	return []


func _end_round_tasks() -> void:
	_tell_tasks(_task_watch.end_round())
	var tasks := ToonTasks.live()
	if tasks != null:
		tasks.flush()


## DistributedToon.died starts Toon.getDiedInterval at the hit. Every client
## plays it. Only the toon who fell over leaves for the playground.
func _begin_sad(peer: int, beat: Dictionary) -> void:
	if _sad_started.has(peer):
		return
	_sad_started[peer] = true
	var local := peer == ToonNet.peer_id()
	if local:
		_dying = true
		_tell_tasks(_task_watch.went_sad())
		_end_round_tasks()
		sad_fight = int(_fight.get("id", 0))
		var loadout := _loadout()
		if loadout != null:
			loadout.spill_gags()
			if loadout.gag_count() > 0:
				_tell_skill("Soft Landing", "You kept half of your gags.", "Soft Landing!")
			loadout.set_hp(0, loadout.max_hp)
			loadout.save()
			# Right away, so that closing the game now changes nothing.
			loadout.fall()
		_hud.hide_all()
		_banner.text = ""
	var actor := _actor_for(peer)
	if actor == null:
		if local:
			_leave_sad()
		return
	actor.set_expression("sad")
	actor.set_look_enabled(false)
	var base_scale := actor.scale
	var elapsed := 0.0
	var sounded := false
	while elapsed < _LOSE_END:
		if not is_inside_tree():
			return
		if not is_instance_valid(actor):
			break
		actor.pose_action("lose", elapsed)
		if elapsed >= 2.0 and not sounded:
			sounded = true
			_play_lose()
		if elapsed >= _LOSE_SHRINK:
			var shrunk := clampf((elapsed - _LOSE_SHRINK) / 1.5, 0.0, 1.0)
			actor.scale = base_scale * lerpf(1.0, 0.01, shrunk)
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if not is_inside_tree():
		return
	if local:
		_leave_sad()
		return
	if is_instance_valid(actor):
		actor.set_meta("gone_sad", true)
		actor.visible = false


## Only what fits under the most a track can hold is kept. ToonTasks count all the gags were
## worth, so a Toon with a full track can still finish one.
func _pay_experience(loadout: ToonLoadout, earned: Array, worth: Array) -> void:
	for track in mini(earned.size(), ToonLoadout.TRACK_COUNT):
		loadout.add_experience(track, int(earned[track]))
	var tasks := ToonTasks.live()
	if tasks != null:
		tasks.note_exp(worth, _battle_hood())


func _ride_factory() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var ride := scene.get_node_or_null("FactoryElevators")
	if ride != null and ride.has_method("win_leave"):
		ride.call("win_leave")


func _ride_hall() -> void:
	var hall := get_tree().current_scene.get_node_or_null("Geometry") if get_tree().current_scene != null else null
	if hall != null and hall.has_method("win_leave"):
		hall.call("win_leave")


## The Clerk's room has no elevator. Beating him ends the trip.
func _ride_office() -> void:
	var scene := get_tree().current_scene
	var ride := scene.get_node_or_null("OfficeElevators") if scene != null else null
	if ride != null and ride.has_method("win_leave"):
		ride.call("win_leave")


## The Club President is the end of the golf course. Nobody has to find the last kart.
func _ride_course() -> void:
	var scene := get_tree().current_scene
	var ride := scene.get_node_or_null("CourseKarts") if scene != null else null
	if ride != null and ride.has_method("win_leave"):
		ride.call("win_leave")


func _ride_mint() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var ride := scene.get_node_or_null("MintElevators")
	if ride != null and ride.has_method("win_leave"):
		ride.call("win_leave")


func _fight_can_run(fight: Dictionary) -> bool:
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights != null and fights.has_method("can_run"):
		return bool(fights.call("can_run", fight))
	return false


func _toon_running(fight: Dictionary, peer: int) -> bool:
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var body: Dictionary = item
		if int(body.get("id", -1)) == peer and bool(body.get("running", false)):
			return true
	return false


func _take_redo(fight: Dictionary) -> bool:
	var token := int(fight.get("redo_token", 0))
	if token == _redo_token:
		return false
	var redo: Array = fight.get("redo", [])
	if not redo.has(ToonNet.peer_id()):
		return false
	_redo_token = token
	return true


## A published running flag starts the hole once. The local toon then goes home.
func _notice_runs(rows: Array) -> void:
	for item in rows:
		if not (item is Dictionary):
			continue
		var fight: Dictionary = item
		for member in fight.get("toons", []):
			if not (member is Dictionary):
				continue
			var body: Dictionary = member
			if not bool(body.get("running", false)):
				continue
			var peer := int(body.get("id", 0))
			if _flee_pin.has(peer):
				continue
			var spot := _vec(body.get("slot", []))
			var facing := _line_heading(body, spot, _center(fight.get("cogs", [])))
			_flee_pin[peer] = {"pos": spot, "heading": facing, "left": 3.3}
			if peer == ToonNet.peer_id():
				_running_home = true
				_sent_seq = int(fight.get("seq", 0))
				_hide_gag_gui()
			_play_flee(peer)


func _play_flee(peer: int) -> void:
	var movie: Node = _gags
	if movie != null and movie.has_method("run_away"):
		await movie.run_away(_actor_for(peer))
	if peer == ToonNet.peer_id() and is_inside_tree():
		_run_home()


func _keep_flee_pins(delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	var drop: Array = []
	for peer in _flee_pin.keys():
		var pin: Dictionary = _flee_pin[peer]
		var remain := float(pin.get("left", 0.0)) - delta
		pin["left"] = remain
		if remain <= 0.0:
			drop.append(peer)
			continue
		var spot: Vector3 = pin.get("pos", Vector3.ZERO)
		var heading := float(pin.get("heading", 0.0))
		if int(peer) == ToonNet.peer_id():
			toon.call("place_for_battle", spot, heading)
		else:
			toon.call("pin_remote", int(peer), spot, heading)
	for peer in drop:
		_flee_pin.erase(peer)
		if int(peer) != ToonNet.peer_id():
			toon.call("unpin_remote", int(peer))


func _run_home() -> void:
	var zone := _battle_hood()
	var hood := _PLACES.hood_of(zone)
	var tasks := ToonTasks.for_selected()
	if tasks == null or not tasks.has_visited(hood):
		hood = 0 if tasks == null else tasks.return_hood()
	if hood == 0:
		hood = _PLACES.TTC
	_ARRIVAL.teleport_in = true
	_ARRIVAL.portal_in = true
	ToonLoading.change_to(_PLACES.scene_for(hood))


func _leave_sad() -> void:
	var tasks := ToonTasks.for_selected()
	var place := get_parent()
	var hood := 0
	if place != null:
		hood = _PLACES.sad_home(place.scene_file_path, _battle_hood())
	if hood == 0 and tasks != null:
		hood = tasks.playground_hood()
	if hood == 0:
		hood = _PLACES.TTC
	_ARRIVAL.leave_sad(hood)


func _start_win() -> void:
	if _win != null:
		return
	var stream := load(_WIN) as AudioStreamMP3
	if stream == null:
		return
	stream = stream.duplicate() as AudioStreamMP3
	stream.loop = true
	_win = ToonAudio.effect_player()
	_win.name = "WinDance"
	_win.stream = stream
	add_child(_win)
	_win.play()


func _stop_win() -> void:
	if _win == null:
		return
	_win.stop()
	_win.queue_free()
	_win = null


func _play_lose() -> void:
	_play_once(_LOSE)


func _play_once(path: String) -> void:
	var stream := load(path)
	if not (stream is AudioStream):
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	var tree := get_tree()
	if tree == null:
		return
	tree.root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func note_laff(current: int, maximum: int) -> void:
	var cap := maxi(maximum, 1)
	_laff_hold = Vector2i(clampi(current, 0, cap), cap)
	_laff_seq = -2
	var peer := ToonNet.peer_id()
	for item in _rows():
		if not (item is Dictionary):
			continue
		var fight: Dictionary = item
		if not _has_toon(fight, peer):
			continue
		_laff_seq = int(fight.get("seq", -1))
		_apply_laff_hold(fight)
		break
	if _laff_seq == -2 or _laff_hold.x < 0:
		_laff_hold = Vector2i(-1, -1)
		return
	_shown["t:%d" % peer] = _laff_hold.x
	if _laff_hold.x == 0:
		_begin_sad(peer, {})


## A Unite or a Laff point in the middle of a battle. While a gag is picked the battle's count
## is what the meter shows. During the round it goes on top of the Laff shown so far.
func gain_laff(amount: int, current: int, maximum: int) -> void:
	if not _mine(_fight):
		return
	if String(_fight.get("state", "")) == "input":
		note_laff(current, maximum)
		return
	var key := "t:%d" % ToonNet.peer_id()
	if _shown.has(key):
		_shown[key] = clampi(int(_shown[key]) + amount, 0, maximum)


## A restock while a gag is being picked. The new gags can be used at once.
func pouch_changed() -> void:
	if _menu != null and _menu.visible:
		_menu.recount()


func _apply_laff_hold(fight: Dictionary) -> void:
	if _laff_hold.x < 0:
		return
	if int(fight.get("seq", -1)) != _laff_seq:
		_laff_hold = Vector2i(-1, -1)
		return
	var peer := ToonNet.peer_id()
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if int(toon.get("id", 0)) != peer:
			continue
		# The mark is local. A server snapshot that already has this laff does not.
		# The attacks of this round still carry the old numbers, so it is kept until they are over.
		if String(fight.get("state", "")) != "movie" and int(toon.get("hp", -1)) == _laff_hold.x and int(toon.get("max_hp", -1)) == _laff_hold.y and not toon.has("_laff_hold"):
			_laff_hold = Vector2i(-1, -1)
			return
		toon["hp"] = _laff_hold.x
		toon["max_hp"] = _laff_hold.y
		toon["was"] = _laff_hold.x
		toon["_laff_hold"] = true
		return


func _remember(fight: Dictionary, opening: bool) -> void:
	_apply_laff_hold(fight)
	for item in fight.get("toons", []):
		var toon: Dictionary = item
		var key := "t:%d" % int(toon.get("id", 0))
		if opening:
			_shown[key] = int(toon.get("was", toon.get("hp", 0)))
		else:
			_shown[key] = int(toon.get("hp", 0))
		_push_laff(int(toon.get("id", 0)))
	for item in fight.get("cogs", []):
		var suit: Dictionary = item
		var cog_key := "c:%d" % int(suit.get("id", 0))
		if opening:
			_shown[cog_key] = int(suit.get("was", suit.get("hp", 0)))
			_shown["s:%d" % int(suit.get("id", 0))] = int(suit.get("coins_was", 0))
			_shown["d:%d" % int(suit.get("id", 0))] = int(suit.get("dug_was", 0))
			_shown["w:%d" % int(suit.get("id", 0))] = int(bool(suit.get("ball_was", false)))
			_shown["b:%d" % int(suit.get("id", 0))] = int(bool(suit.get("double_was", false)))
			_shown["n:%d" % int(suit.get("id", 0))] = int(suit.get("dark_was", 0))
			_shown["i:%d" % int(suit.get("id", 0))] = int(suit.get("ice_was", 0))
			_shown["y:%d" % int(suit.get("id", 0))] = int(bool(suit.get("memo_was", false)))
			_shown["g:%d" % int(suit.get("id", 0))] = int(suit.get("tube_was", 0))
			_shown["o:%d" % int(suit.get("id", 0))] = int(bool(suit.get("overtime_was", false)))
			_shown["u:%d" % int(suit.get("id", 0))] = int(suit.get("upgrade_was", 0))
			_shown["m:%d" % int(suit.get("id", 0))] = int(bool(suit.get("mulligan_was", false)))
		else:
			_shown[cog_key] = int(suit.get("hp", 0))
			_shown["s:%d" % int(suit.get("id", 0))] = int(suit.get("coins", 0))
			_shown["d:%d" % int(suit.get("id", 0))] = int(suit.get("dug", 0))
			_shown["w:%d" % int(suit.get("id", 0))] = int(bool(suit.get("ball", false)))
			_shown["b:%d" % int(suit.get("id", 0))] = int(bool(suit.get("double", false)))
			_shown["n:%d" % int(suit.get("id", 0))] = int(suit.get("dark", 0))
			_shown["i:%d" % int(suit.get("id", 0))] = _SNAP.state(suit)
			_shown["y:%d" % int(suit.get("id", 0))] = int(bool(suit.get("memo", false)))
			_shown["g:%d" % int(suit.get("id", 0))] = int(suit.get("in_tube", 0))
			_shown["o:%d" % int(suit.get("id", 0))] = int(bool(suit.get("overtime", false)))
			_shown["u:%d" % int(suit.get("id", 0))] = int(suit.get("upgrade", 0))
			_shown["m:%d" % int(suit.get("id", 0))] = int(bool(suit.get("mulligan", false)))


func _push_laff(toon_id: int) -> void:
	if toon_id != ToonNet.peer_id():
		return
	var toon := _toon()
	if toon == null or not _shown.has("t:%d" % toon_id):
		return
	var loadout: ToonLoadout = toon.call("battle_loadout")
	if loadout == null:
		return
	var current := int(_shown["t:%d" % toon_id])
	var maximum := loadout.max_hp
	if _laff_hold.x >= 0 and toon_id == ToonNet.peer_id():
		current = _laff_hold.x
		maximum = _laff_hold.y
	# This runs on every frame while a gag is picked. Saving writes the whole Toon to the disk
	# and sends it to the server, so that happens once a round and when the laff changes.
	var laff := Vector3i(current, maximum, int(_fight.get("seq", 0)))
	if laff == _laff_kept and loadout.hp == clampi(current, 0, loadout.max_hp) and loadout.max_hp == maxi(maximum, 1):
		return
	_laff_kept = laff
	loadout.set_hp(current, maximum)
	if loadout.hp <= 0:
		return
	_save_soon(loadout)


## A gag and the laff often change on the same frame, which is also the frame the moves
## start on. The Toon is saved once for both, a few frames later.
func _save_soon(loadout: ToonLoadout) -> void:
	if _unsaved != null and _unsaved != loadout:
		_unsaved.save()
	if _unsaved == null:
		_unsaved_for = 3
	_unsaved = loadout


func _save_now() -> void:
	if _unsaved != null:
		var loadout := _unsaved
		_unsaved = null
		loadout.save()


func _beat_key(beat: Dictionary) -> String:
	return "%s:%s:%s:%s:%s:%s" % [beat.get("toon_id", 0), beat.get("toon", 0), beat.get("cog", 0), beat.get("track", -1), beat.get("level", 0), beat.get("damage", 0)]


func _idle_others(active: Array) -> void:
	var toon := _toon()
	if toon == null:
		return
	for item in _fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var peer := int((item as Dictionary).get("id", 0))
		if peer == ToonNet.peer_id() or active.has(peer) or _flee_pin.has(peer):
			continue
		if bool((item as Dictionary).get("running", false)):
			continue
		var actor: ToonActor = toon.call("remote_actor", peer)
		if actor != null:
			actor.set_locomotion(0.0, false, false, 0.0)


func _pose_local(clip: String, elapsed: float) -> void:
	if not _has_toon(_fight, ToonNet.peer_id()):
		return
	var toon := _toon()
	if toon == null:
		return
	var actor: ToonActor = toon.call("battle_actor")
	if actor == null or _flee_pin.has(ToonNet.peer_id()):
		return
	if clip == "":
		actor.set_locomotion(0.0, false, false, 0.0)
		return
	actor.pose_action(clip, elapsed)


## __createJoinInterval and __makeToonPending. They run round the edge, turn to the middle and wait.
func _place_joiners(fight: Dictionary, toon: Node, delta: float) -> void:
	for row: Dictionary in fight["joiners"]:
		var peer := int(row["id"])
		var mine := peer == ToonNet.peer_id()
		var key := "%d:%d:%s" % [int(fight.get("id", 0)), peer, row["at"]]
		if not _join_walks.has(key):
			if _join_walks.size() > 40:
				_join_walks.clear()
			# This Toon starts where it stands. The server only knows where it was a moment ago.
			_join_walks[key] = {"far": float(row["walked"]) * _JOIN.SPEED, "from": _point() if mine else _vec(row["from"])}
		var walk: Dictionary = _join_walks[key]
		walk["far"] = float(walk["far"]) + _JOIN.SPEED * delta
		var step := _JOIN.along(walk["from"], row["path"], float(walk["far"]))
		var moving := step[1] != Vector3.ZERO
		var facing := _yaw(Vector3.ZERO, step[1]) if moving else float(row["h"])
		var actor: ToonActor = null
		if mine:
			toon.call("place_for_battle", step[0], facing)
			actor = toon.call("battle_actor")
		else:
			toon.call("pin_remote", peer, step[0], facing)
			actor = toon.call("remote_actor", peer)
		if actor != null:
			actor.set_locomotion(9.0 if moving else 0.0, false, false, delta)


## __createJoinInterval and __handleSuitJoinDone for a Cog: round the edge, and then it waits
## behind the line with its health light on.
func _place_queue(fight: Dictionary, toon_center: Vector3, delta: float) -> void:
	for row: Dictionary in fight["coming"]:
		var cog := _cog_node(int(row["id"])) as Node3D
		if cog == null or not cog.has_method("hold_fight"):
			continue
		var key := "cog:%d:%d" % [int(fight.get("id", 0)), int(row["id"])]
		if not _join_walks.has(key):
			if _join_walks.size() > 40:
				_join_walks.clear()
			_join_walks[key] = {"far": float(row["walked"]) * _JOIN.COG_SPEED, "from": cog.global_position if float(row["walked"]) < 1.0 else _vec(row["start"])}
			cog.call("set_battle_hp", 1, 1)
		var walk: Dictionary = _join_walks[key]
		walk["far"] = float(walk["far"]) + _JOIN.COG_SPEED * delta
		var step := _JOIN.along(walk["from"], row["path"], maxf(float(walk["far"]), 0.0))
		var moving := step[1] != Vector3.ZERO and float(walk["far"]) > 0.0
		cog.call("hold_fight", true, step[0], deg_to_rad(_yaw(Vector3.ZERO, step[1]) if moving else _yaw(step[0], toon_center)))
		cog.call("march", moving)


func _place_bodies(fight: Dictionary, delta: float) -> void:
	var state := String(fight.get("state", ""))
	var faceoff := state == "faceoff"
	var slug := String(fight.get("slug", ""))
	if slug.begins_with("boss_vp"):
		_vp_cog_doors(fight, state == "faceoff" or state == "reserves")
	if faceoff:
		_age_faceoff(fight, delta)
	var toon := _toon()
	var cog_center := _center(fight.get("cogs", []))
	var toon_center := _center(fight.get("toons", []))
	if toon == null:
		toon_center = cog_center
	elif faceoff:
		_walk_toons(fight, toon, delta)
	else:
		var along := _lineup_along(fight, delta)
		for member in fight.get("toons", []):
			var row: Dictionary = member
			if bool(row.get("running", false)):
				continue
			var slot := _vec(row.get("slot", []))
			var start := slot
			if row.has("from"):
				start = _vec(row.get("from"))
			var travel := Vector2(slot.x - start.x, slot.z - start.z).length()
			var span := maxf(float(fight.get("adjust_for", 0.0)), 0.1)
			var spot := start.move_toward(slot, along * span * SUIT_SPEED) if along < 1.0 else slot
			var moving := along < 1.0 and travel > 0.08 and spot.distance_to(slot) > 0.02
			var facing := _line_heading(row, slot, cog_center)
			if moving:
				facing = _yaw(start, slot)
			var peer := int(row.get("id", 0))
			var actor: ToonActor = null
			if peer == ToonNet.peer_id():
				toon.call("place_for_battle", spot, facing)
				actor = toon.call("battle_actor")
			else:
				toon.call("pin_remote", peer, spot, facing)
				actor = toon.call("remote_actor", peer)
			if actor == null:
				continue
			if moving:
				actor.set_locomotion(SUIT_SPEED, false, false, delta)
			elif row.has("from"):
				actor.set_locomotion(0.0, false, false, delta)
	if toon != null and not (fight.get("joiners", []) as Array).is_empty():
		_place_joiners(fight, toon, delta)
	if not (fight.get("coming", []) as Array).is_empty():
		_place_queue(fight, toon_center, delta)
	for suit_row in fight.get("cogs", []):
		var suit: Dictionary = suit_row
		var stand := _vec(suit.get("slot", []))
		var cog := _cog_node(int(suit.get("id", 0)))
		if cog == null or not cog.has_method("hold_fight"):
			continue
		if cog.has_meta("fire_cannon"):
			continue
		if faceoff:
			_walk_cog(fight, suit, cog, toon_center)
		elif int(fight.get("building", 0)) != 0 and not bool(fight.get("flying", false)) and (state == "reserves" or _marching(fight, delta)):
			_walk_building_reserve(fight, suit, cog, toon_center, delta)
		elif state == "reserves" and _is_joining(fight, int(suit.get("id", 0))):
			if bool(fight.get("flying", false)):
				_fly_over(fight, suit, cog, toon_center, delta)
			elif String(fight.get("slug", "")).begins_with("boss_vp") or bool(fight.get("wave", false)):
				_walk_cog_vp_reserve(fight, suit, cog, toon_center)
			elif (fight.has("waves") or String(fight.get("slug", "")).begins_with("boss_ceo")) and cog.has_method("fly_into_battle"):
				cog.call("fly_into_battle", _vec(suit.get("queue", suit.get("slot", []))), deg_to_rad(_line_heading(suit, stand, toon_center)), delta, float(_join_index(fight, int(suit.get("id", 0)))))
			else:
				var door := _vec(suit.get("from", suit.get("slot", [])))
				var door_face := float(suit["from_h"]) if suit.has("from_h") else _yaw(door, toon_center)
				cog.call("hold_fight", true, door, deg_to_rad(door_face))
				if cog.has_method("march"):
					cog.call("march", false)
		else:
			# A lured cog stands on reachPos, 2.6 toward the toons.
			var planted := stand
			if cog.has_meta("lure_spot") and (bool(suit.get("lured", false)) or state == "movie"):
				planted = cog.get_meta("lure_spot")
			elif cog.has_meta("lure_spot"):
				cog.remove_meta("lure_spot")
				# The line may have moved up since. The next lure starts from here.
				for old: StringName in [&"lure_home", &"lure_ahead", &"lure_new"]:
					cog.remove_meta(old)
			# Cogs still standing walk over when the line opens up or closes in.
			var shuffling := false
			# One that came too late for these attacks keeps on walking.
			var late := bool(suit.get("late", false))
			if state == "reserves" and cog is Node3D and (fight.get("cogs", []) as Array).any(func(row: Dictionary) -> bool: return row.has("queue")):
				# The line only opens up when the ones behind it step in.
				planted = (cog as Node3D).global_position
			elif (state == "reserves" or state == "input" or late) and planted == stand and cog is Node3D:
				var now := (cog as Node3D).global_position
				var gap := Vector2(stand.x - now.x, stand.z - now.z).length()
				if gap > 0.05 and (gap < _LATE.FARTHEST or late):
					planted = now.move_toward(stand, SUIT_SPEED * delta)
					shuffling = true
			planted += Vector3.DOWN * _show_groundwork(fight, suit, cog as Node3D, stand, delta)
			_show_beat(fight, suit, cog as Node3D, stand)
			planted += Vector3.UP * _tubed(suit, cog as Node3D, -1.0, 0)
			if _CROWD.is_critic(suit) and cog is Node3D:
				get_tree().call_group("theater_show", "aim_gavel", _center(fight.get("toons", [])), _center(fight.get("cogs", [])))
				_say_for_round(fight, cog as Node3D, _CROWD.line(fight, suit))
			if _NIGHT.is_auditor(suit) and cog is Node3D:
				get_tree().call_group("night_show", "set_actors", _actor_for)
				_say_for_round(fight, cog as Node3D, _NIGHT.line(suit, int(fight.get("round", 1))))
			if _SNAP.is_judge(suit) and cog is Node3D:
				_say_for_round(fight, cog as Node3D, _SNAP.line(suit, int(fight.get("round", 1))))
			if _MANAGE.is_manager(suit) and cog is Node3D:
				_say_for_round(fight, cog as Node3D, _MANAGE.line(fight, suit))
			if _THINK.is_mastermind(suit) and cog is Node3D:
				get_tree().call_group("tank_show", "set_actors", _actor_for)
				get_tree().call_group("tank_show", "set_boss", cog)
				_say_for_round(fight, cog as Node3D, _THINK.line(fight, suit))
			if _WET.is_blanket(suit) and cog is Node3D:
				_say_for_round(fight, cog as Node3D, _WET.line(fight, suit))
			if _DUST.is_sweep(suit) and cog is Node3D:
				_say_for_round(fight, cog as Node3D, _DUST.line(fight, suit))
			if _LOCK.is_lockout(suit) and cog is Node3D:
				_say_for_round(fight, cog as Node3D, _LOCK.line(fight, suit))
			if _HEAT.is_boiler(suit) and cog is Node3D:
				_say_for_round(fight, cog as Node3D, _HEAT.line(fight, suit))
			cog.call("hold_fight", true, planted, deg_to_rad(_line_heading(suit, stand, toon_center)))
			if state != "movie" and not _movie_playing():
				if cog.has_method("hold_lured"):
					cog.call("hold_lured", bool(suit.get("lured", false)))
				if cog.has_method("march"):
					cog.call("march", shuffling)
				# Clearing the last reaction also stops the walk, and the Cog would slide over.
				if cog.has_method("begin_react") and not shuffling:
					cog.call("begin_react", "", 0.0)
				if cog.has_method("match_life"):
					cog.call("match_life", suit)
			elif late and cog.has_method("march"):
				cog.call("march", shuffling)
			elif cog.has_method("stop_marching"):
				# The round can start on the very frame it arrives, and it would walk on the spot.
				cog.call("stop_marching")
			_clear_taunt(cog, fight)
			if state != "movie" and not _movie_playing():
				_show_prototypes(suit, cog)
		_show_cog_health(suit, cog, faceoff or state == "reserves" or _new_to(fight, suit), _in_the_dark(fight), state == "movie")
		_show_savings(fight, suit, cog as Node3D)
		_show_overtime(fight, suit, cog as Node3D)
		_show_upgrade(fight, suit, cog as Node3D)
		_show_ice(suit, cog as Node3D)
		_show_memo(suit, cog as Node3D)
		if _MINI.is_president(suit) and cog is Node3D:
			_MINI.show_ball(cog as Node3D, _has_mulligan(int(suit.get("id", 0))) and not (cog as Node3D).has_meta("swinging"))


## A shrunk Cog stays small and a frozen one stays in its block. In the movie the
## ray does this itself, when it lands.
func _show_prototypes(suit: Dictionary, cog: Node) -> void:
	var body := cog as Node3D
	if body == null:
		return
	if bool(suit.get("shrunk", false)):
		body.scale = Vector3.ONE * StreetCog.full_size(suit)
	_LAB.ice(body, int(suit.get("frozen", 0)) > 0 and int(suit.get("hp", 0)) > 0, clampf(float(suit.get("height", 6.0)), 4.0, 10.0))


## A Cog that grows in one of the Mastermind's tubes stands in the pot, and is smaller until it is
## ripe. Gives back how high over the floor it is. elapsed is how long ago the tube set off.
func _tubed(suit: Dictionary, cog: Node3D, elapsed: float, order: int) -> float:
	var show := get_tree().get_first_node_in_group("tank_show")
	if show == null or cog == null:
		return 0.0
	var cog_id := int(suit.get("id", 0))
	var row := suit.duplicate()
	row["in_tube"] = int(_shown.get("g:%d" % cog_id, suit.get("in_tube", 0)))
	row["hp"] = int(_shown.get("c:%d" % cog_id, suit.get("hp", 1)))
	var how: Vector2 = show.call("tube", cog, row, elapsed, order)
	if how.y <= 0.0:
		return 0.0
	cog.scale = Vector3.ONE * how.y
	return how.x


## The yellow note the Branch Manager stuck on a helper.
func _show_memo(suit: Dictionary, cog: Node3D) -> void:
	if cog == null:
		return
	var cog_id := int(suit.get("id", 0))
	var up := int(_shown.get("c:%d" % cog_id, suit.get("hp", 1))) > 0
	_TIMBER.note(cog, up and int(_shown.get("y:%d" % cog_id, 0)) == 1, clampf(float(suit.get("height", 6.0)), 4.0, 10.0))


## The Abominable Lawbot's ice. The Freeze Ray's block goes over all of it.
func _show_ice(suit: Dictionary, cog: Node3D) -> void:
	if cog == null:
		return
	var cog_id := int(suit.get("id", 0))
	var up := int(_shown.get("c:%d" % cog_id, suit.get("hp", 1))) > 0
	_SNOW.armor(cog, int(_shown.get("i:%d" % cog_id, 0)) if up else 0, clampf(float(suit.get("height", 6.0)), 4.0, 10.0))
	var armor := cog.get_node_or_null("IceArmor") as Node3D
	if armor != null:
		# Some shots are taken from right behind him. The ice would be all over the picture.
		var camera := get_viewport().get_camera_3d()
		var gap := camera.global_position - cog.global_position if camera != null else Vector3.INF
		armor.visible = not cog.has_node("IceBlock") and Vector2(gap.x, gap.z).length() > 3.6


## His coins, and what he says about them when a round starts.
func _show_savings(fight: Dictionary, suit: Dictionary, cog: Node3D) -> void:
	if cog == null or not suit.has("coins_max"):
		return
	_MINI.show_shield(cog, int(_shown.get("s:%d" % int(suit.get("id", 0)), 0)), int(suit["coins_max"]))
	var token := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if String(fight.get("state", "")) != "input" or _saver_spoke == token:
		return
	_saver_spoke = token
	var said := _MINI.line(suit, int(fight.get("round", 1)))
	if said != "":
		cog.set_meta("chat_line", said)
		cog.set_meta("chat_until", Time.get_ticks_msec() + 5000)
		if _mine(fight):
			ToonSpeech.cog(said)


## The clock on the Cog he picked, and the Foreman pointing as he gives the order.
func _show_overtime(fight: Dictionary, suit: Dictionary, cog: Node3D) -> void:
	if cog == null:
		return
	_MINI.show_clock(cog, _on_overtime(fight, int(suit.get("id", 0))), _body_height)
	if not _MINI.is_foreman(suit) or String(fight.get("state", "")) != "input" or _movie_playing():
		return
	var token := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if _saver_spoke != token:
		_saver_spoke = token
		var said := _MINI.order_line(fight) if int(suit.get("hp", 0)) > 0 else ""
		if said != "":
			_ordered_at = Time.get_ticks_msec()
			cog.set_meta("chat_line", said)
			cog.set_meta("chat_until", _ordered_at + 5000)
			if _mine(fight):
				ToonSpeech.cog(said)
	var pointing := float(Time.get_ticks_msec() - _ordered_at) / 1000.0
	if pointing < _MINI.POINTING and cog.has_method("begin_react"):
		cog.call("begin_react", "finger-wag", pointing)


## The Groundbreaker's trench and his wrecking ball, and what he says about them. Gives back
## how deep he stands.
func _show_groundwork(fight: Dictionary, suit: Dictionary, cog: Node3D, stand: Vector3, delta: float) -> float:
	if cog == null or not _GROUND.is_digger(suit):
		return 0.0
	var cog_id := int(suit.get("id", 0))
	var up := int(_shown.get("c:%d" % cog_id, 0)) > 0
	var side := Vector3.UP.cross((_battle_basis(fight)["forward"] as Vector3)).normalized()
	_GROUND.show_ball(cog, int(_shown.get("w:%d" % cog_id, 0)) > 0, stand, side)
	var ball := cog.get_node_or_null("WreckingBall")
	if ball != null:
		ball.set_meta("side", side)
		ball.set_meta("spot", stand)
	_say_for_round(fight, cog, _GROUND.line(suit, int(fight.get("round", 1))))
	return _GROUND.show_trench(cog, int(_shown.get("d:%d" % cog_id, 0)) if up else _GROUND.OUT, stand, delta)


## The Metronome's arm and his speakers, and what he says about them.
func _show_beat(fight: Dictionary, suit: Dictionary, cog: Node3D, stand: Vector3) -> void:
	if cog == null or not _BEAT.is_keeper(suit):
		return
	var cog_id := int(suit.get("id", 0))
	var up := int(_shown.get("c:%d" % cog_id, 0)) > 0
	var ahead: Vector3 = _battle_basis(fight)["forward"]
	_BEAT.show_tempo(cog, up and int(_shown.get("b:%d" % cog_id, 0)) > 0, stand, -ahead)
	_say_for_round(fight, cog, _BEAT.line(suit, int(fight.get("round", 1))))


## What a mini-boss says as a round starts, once.
func _say_for_round(fight: Dictionary, cog: Node3D, said: String) -> void:
	if String(fight.get("state", "")) != "input" or _movie_playing():
		return
	var token := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if _saver_spoke == token:
		return
	_saver_spoke = token
	if said == "":
		return
	cog.set_meta("chat_line", said)
	cog.set_meta("chat_until", Time.get_ticks_msec() + 4500)
	if _mine(fight):
		ToonSpeech.cog(said)


## The blueprint on the Cog he is upgrading, and the Lab Warden choosing it.
func _show_upgrade(fight: Dictionary, suit: Dictionary, cog: Node3D) -> void:
	if cog == null:
		return
	_MINI.show_plans(cog, _upgrading(fight, int(suit.get("id", 0))), _body_height)
	if not _MINI.is_warden(suit) or String(fight.get("state", "")) != "input" or _movie_playing():
		return
	var token := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if _saver_spoke != token:
		_saver_spoke = token
		var said := _MINI.plans_line(fight) if int(suit.get("hp", 0)) > 0 else ""
		if said != "":
			_ordered_at = Time.get_ticks_msec()
			cog.set_meta("chat_line", said)
			cog.set_meta("chat_until", _ordered_at + 5000)
			if _mine(fight):
				ToonSpeech.cog(said)
	var pointing := float(Time.get_ticks_msec() - _ordered_at) / 1000.0
	if pointing < _MINI.POINTING and cog.has_method("begin_react"):
		cog.call("begin_react", "finger-wag", pointing)


## How many rounds are left to stop the upgrade on this Cog, or 0 when there is none.
## A Lab Warden has three lives, so his plans only go when the last one does.
func _upgrading(fight: Dictionary, cog_id: int) -> int:
	if int(_shown.get("c:%d" % cog_id, 0)) <= 0:
		return 0
	for other: Dictionary in fight.get("cogs", []):
		if _MINI.is_warden(other) and (int(other.get("hp", 0)) > 0 or int(_shown.get("c:%d" % int(other.get("id", 0)), 0)) > 0):
			return int(_shown.get("u:%d" % cog_id, 0))
	return 0


func _spark(at: Vector3) -> void:
	var puff: CPUParticles3D = _LAB.sparks(Color(0.4, 0.85, 1.0), 48, 9.0)
	add_child(puff)
	puff.global_position = at
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


func _has_mulligan(cog_id: int) -> bool:
	return int(_shown.get("m:%d" % cog_id, 0)) > 0 and int(_shown.get("c:%d" % cog_id, 0)) > 0


## The order ends when the Foreman or that Cog goes down.
func _on_overtime(fight: Dictionary, cog_id: int) -> bool:
	if int(_shown.get("o:%d" % cog_id, 0)) == 0 or int(_shown.get("c:%d" % cog_id, 0)) <= 0:
		return false
	for other: Dictionary in fight.get("cogs", []):
		if _MINI.is_foreman(other):
			return int(_shown.get("c:%d" % int(other.get("id", 0)), 0)) > 0
	return false


## The first time that this Cog is seen in this battle. A boss battle can begin without a face-off,
## with ids that Cogs of the one before it had.
func _new_to(fight: Dictionary, suit: Dictionary) -> bool:
	var key := "f:%d" % int(suit.get("id", 0))
	# A boss's next group can have the ids of the last one in the same battle, so the Cog counts too.
	var now := "%d %s" % [int(fight.get("id", 0)), suit.get("code", "")]
	if str(_shown.get(key, "")) == now:
		return false
	_shown[key] = now
	return true


## A cog building hands the same ids to the cogs on a floor every time. Until
## the round starts, the health kept for that id can be from a cog that was
## already defeated, which made a new one walk up blinking red.
func _show_cog_health(suit: Dictionary, cog: Node, arriving: bool, dark: bool, moving: bool) -> void:
	if not cog.has_method("set_battle_hp"):
		return
	var cog_id := int(suit.get("id", 0))
	if arriving:
		_shown["c:%d" % cog_id] = int(suit.get("hp", 1))
	# A Cog that got back up has its health back, before the next hit in this round.
	if cog.has_meta("risen"):
		_shown["c:%d" % cog_id] = int(cog.get_meta("risen"))
		cog.remove_meta("risen")
	var hp := int(_shown.get("c:%d" % cog_id, suit.get("hp", 1)))
	var most := int(suit.get("max_hp", hp))
	# The server already has the last life of a v3.0, which is half as big, while it is still to fall.
	if int(suit.get("version", 0)) >= 3 and not arriving and (moving or _movie_playing()) and int(cog.get("_max_hp")) > 1:
		most = int(cog.get("_max_hp"))
	cog.call("set_battle_hp", hp, most)
	if cog.has_method("hide_battle_hp"):
		cog.call("hide_battle_hp", dark)


## The bulb of a Cog whose health nobody can see.
const _DARK_BULB := Color(0.3, 0.32, 0.4)


## The Night Auditor turned the lights off, so nobody can see how the Cogs are doing.
func _in_the_dark(fight: Dictionary) -> bool:
	return int(_shown.get("n:%d" % int(_NIGHT.auditor(fight).get("id", 0)), 0)) > 0


## The toontorial battle card: level line and a bar that rides above the cog.
## It is up only while this toon is picking a gag. The movie and the reward leave it down.
func _place_cog_cards(rows: Array) -> void:
	var seen: Dictionary = {}
	var hot: Dictionary = {}
	var hot_icon := Rect2()
	# How far to the right each Cog is, with its card.
	var row: Array[Array] = []
	var picking := _menu != null and _menu.visible
	var aimed := _aimed_cog()
	var numbers := preload("res://scenes/shticker/ui_settings.gd").cog_cards_on()
	var big := preload("res://scenes/shticker/ui_settings.gd").size_up()
	var view := get_viewport()
	var camera: Camera3D = view.get_camera_3d() if view != null else null
	var root: Control = null
	if _layer != null:
		root = _layer.get_node_or_null("BattleHud") as Control
	for item in rows:
		if not picking or not (item is Dictionary) or root == null or camera == null:
			continue
		var fight: Dictionary = item
		if String(fight.get("state", "")) != "input" or not _has_toon(fight, ToonNet.peer_id()):
			continue
		for suit_row in fight.get("cogs", []):
			if not (suit_row is Dictionary):
				continue
			var suit: Dictionary = suit_row
			var cog_id := int(suit.get("id", 0))
			var cog := _cog_node(cog_id)
			if cog == null or not (cog is Node3D) or not (cog as Node3D).is_visible_in_tree():
				continue
			if _new_to(fight, suit):
				_shown["c:%d" % cog_id] = int(suit.get("hp", 0))
			var hp := int(_shown.get("c:%d" % cog_id, suit.get("hp", 0)))
			var maximum := maxi(int(suit.get("max_hp", hp)), 1)
			if hp <= 0:
				continue
			var body := cog as Node3D
			var card := _cog_card(root, cog_id)
			var level := int(suit.get("level", 1))
			var title := "Level %d" % level
			if int(suit.get("version", 0)) >= 3:
				title += " v3.0"
			elif int(suit.get("revives", 0)) > 0:
				title += " v2.0"
			var words: Array[Array] = []
			if cog_id == aimed:
				words.append(["TARGET", Color(1.0, 0.8, 0.16)])
			if _on_overtime(fight, cog_id):
				words.append(["OVERTIME!", _MINI.ALARM])
			if _upgrading(fight, cog_id) > 0:
				words.append(["UPGRADING!", _MINI.PLANS])
			var coins := int(_shown.get("s:%d" % cog_id, 0))
			if coins > 0:
				words.append(["+%d COINS" % coins, _MINI.GOLD])
			if int(_shown.get("d:%d" % cog_id, 0)) == _GROUND.DUG:
				words.append(["DUG IN", _GROUND.DIRT])
			if _BEAT.plays(suit) and not _movie_playing():
				words.append(["LOUD NOTE!", _BEAT.RED])
			if _CROWD.judging(suit):
				words.append(["JUDGING", _CROWD.GOLD])
			elif _CROWD.rules(suit) and not _movie_playing():
				words.append(["VERDICT!", _CROWD.RED])
			if _NIGHT.collects(suit) and not _movie_playing():
				words.append(["BILL IS DUE!", _NIGHT.RED])
			if int(_shown.get("i:%d" % cog_id, 0)) > 0:
				words.append(["ICED OVER", _SNAP.ICE])
			if _SNAP.blows(suit) and not _movie_playing():
				words.append(["BLIZZARD!", _SNAP.STORM.lightened(0.3)])
			if int(_shown.get("y:%d" % cog_id, 0)) == 1:
				words.append(["YOU DO IT", _MANAGE.NOTE])
			if _MANAGE.fells(suit) and not _movie_playing():
				words.append(["TIMBER!", _MANAGE.SAW.lightened(0.2)])
			if int(_shown.get("g:%d" % cog_id, 0)) > 0:
				words.append(["RIPE IN %d" % int(_shown["g:%d" % cog_id]), _THINK.GLASS])
			if _WET.pours(suit) and not _movie_playing():
				words.append(["COLD SHOWER!", _WET.WATER.lightened(0.25)])
			if _LOCK.is_lockout(suit):
				# The padlocks in the room know how many have been shown.
				var vault := get_tree().get_first_node_in_group("lock_show")
				var shut := int(vault.call("count")) if vault != null else _LOCK.locks(fight).size()
				words.append(["LOCKED %d/%d" % [shut, _LOCK.MOST], (_LOCK.ALARM if shut >= _LOCK.MOST else _LOCK.BRASS).lightened(0.2)])
			if _DUST.is_sweep(suit):
				# The floor knows how much has been shown of it.
				var floor_ := get_tree().get_first_node_in_group("dust_show")
				var dust := int(floor_.get("dust")) if floor_ != null else _DUST.piles(fight)
				words.append(["DUST %d/%d" % [dust, _DUST.needs(suit)], (_DUST.ALARM if dust >= _DUST.needs(suit) else _DUST.DUST).lightened(0.2)])
			if _HEAT.is_boiler(suit):
				# While a movie plays, this goes with what has been shown of it.
				var steam := int(_shown.get("p:%d" % cog_id, _HEAT.gauge(suit))) if _movie_playing() else _HEAT.gauge(suit)
				words.append(["RED HOT! %d/%d" % [steam, _HEAT.FULL] if steam >= _HEAT.HOT else "PRESSURE %d/%d" % [steam, _HEAT.FULL], _HEAT.color_of(steam).lightened(0.2)])
			if _THINK.storms(suit) and not _movie_playing():
				words.append(["BRAINSTORM!", _THINK.STORM.lightened(0.3)])
			if _has_mulligan(cog_id):
				words.append(["MULLIGAN", _MINI.GRASS])
			var dept := String(suit.get("dept", "c"))
			var unseen := _in_the_dark(fight)
			card.show_cog(dept, title, hp, maximum, _DARK_BULB if unseen else _cog_light_color(float(hp) / float(maximum)), numbers, cog_id == aimed, words, String(suit.get("name", "")), unseen, _phases_of(suit), _phases_of(suit) - 1 - int(suit.get("revives", 0)), _whole_health(suit, hp))
			# The name is on the card now, so the tag over the head makes way for it.
			body.set_meta("carded", Engine.get_process_frames())
			var effects := card.get_node("Effects") as _EFFECTS
			var icons := _EFFECTS.of(suit)
			var helped := _tasks_helped(cog_id, suit)
			if not helped.is_empty():
				icons.push_front(_EFFECTS.task_badge(helped))
			effects.show_effects(icons, card.size)
			_show_cog_face(card, _OUTFITS.face(String(suit.get("outfit", "")), String(suit.get("code", ""))))
			card.visible = true
			row.append([camera.global_basis.x.dot(body.global_position), card])
			seen[cog_id] = true
			var over := effects.hovered()
			if not over.is_empty():
				hot = over
				hot_icon = effects.spot()
	_line_up_cards(row)
	if root != null:
		var note := root.get_node_or_null("EffectNote") as PanelContainer
		if note == null:
			note = _EFFECTS.make_note()
			root.add_child(note)
		_EFFECTS.show_note(note, hot, hot_icon, big)
	for cog_id in _cog_cards.keys():
		if seen.has(cog_id):
			continue
		var leftover: Control = _cog_cards[cog_id]
		if is_instance_valid(leftover):
			leftover.visible = false


## The tasks this Cog helps. The book is asked twice a second, not on every frame.
func _tasks_helped(cog_id: int, suit: Dictionary) -> Array[Dictionary]:
	var now := Time.get_ticks_msec()
	var kept: Dictionary = _helped.get(cog_id, {})
	if kept.is_empty() or now - int(kept["at"]) > 500:
		var tasks := ToonTasks.live()
		var found: Array[Dictionary] = []
		if tasks != null:
			found = tasks.tasks_for_cog(suit, _battle_hood())
		kept = {"at": now, "tasks": found}
		_helped[cog_id] = kept
	return kept["tasks"]


## The strip along the top of the screen that the Cogs' health is in, as high as the plates are. It is
## as far from the clock on the right as from the left, so that the row is in the middle.
func _plate_row(view: Vector2) -> Rect2:
	var clock := BattleHud.clock_area()
	var half := view.x * 0.43
	if clock.size.x > 0.0 and clock.position.y < view.y * 0.25 and clock.get_center().x > view.x * 0.5:
		half = minf(half, clock.position.x - view.x * 0.5 - 10.0)
	# The same size for one Cog as for four, so that they don't change when one falls.
	var big := minf(view.y / 720.0, half * 2.0 / (4.0 * (_COG_CARD.PLATE.x + _PLATE_GAP) - _PLATE_GAP))
	return Rect2(view.x * 0.5 - half, (_ROW_TOP if _menu.is_card() else _ROW_TOP_OPEN) * view.y / 720.0, half * 2.0, _COG_CARD.PLATE.y * big)


## The Cogs' health belongs to the battle screen: a row along the top, in the order the Cogs stand in
## from the left to the right.
func _line_up_cards(row: Array[Array]) -> void:
	if row.is_empty():
		return
	row.sort_custom(func(one: Array, two: Array) -> bool: return float(one[0]) < float(two[0]))
	var view := get_viewport().get_visible_rect().size
	var plate := _COG_CARD.PLATE
	var area := _plate_row(view)
	var big := area.size.y / plate.y
	var step := (plate.x + _PLATE_GAP) * big
	var wide := row.size() * step - _PLATE_GAP * big
	var start := view.x * 0.5 - wide * 0.5
	for index in row.size():
		var card := row[index][1] as _COG_CARD
		card.pivot_offset = Vector2.ZERO
		card.scale = Vector2.ONE * big
		card.position = Vector2(start + index * step, area.position.y)


var _shot_for: Array = []
var _shot := {}


func _view_blocked(bodies: Array, from: Vector3) -> bool:
	var space := get_viewport().find_world_3d().direct_space_state
	for body: Array in bodies:
		var ray := PhysicsRayQueryParameters3D.create(from, (body[1] as Vector3) + Vector3.UP, 1)
		ray.hit_back_faces = true
		if not space.intersect_ray(ray).is_empty():
			return true
	return false


## The place of the camera while gags are picked. See battle_frame.gd. Empty when nobody is there.
func _shot_around_menu(camera: Camera3D, fight: Dictionary, origin: Vector3, forward: Vector3) -> Dictionary:
	if _menu == null or not _menu.is_built():
		return {}
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return {}
	var cogs: Array = []
	for suit: Dictionary in fight.get("cogs", []):
		if int(suit.get("hp", 0)) <= 0:
			continue
		var feet := _vec(suit.get("slot", []))
		var body := _cog_node(int(suit.get("id", 0))) as Node3D
		# A lured one walked up to the trap, and stays there.
		if body != null and bool(suit.get("lured", false)):
			feet = Vector3(snappedf(body.global_position.x, 0.5), feet.y, snappedf(body.global_position.z, 0.5))
		cogs.append([feet - forward * 0.6, feet + forward * 0.4 + Vector3.UP * (snappedf(_head_height(int(suit.get("id", 0))), 0.1) + 0.2)])
	var toons: Array = []
	for member: Dictionary in fight.get("toons", []):
		var feet := _vec(member.get("slot", []))
		toons.append([feet - forward * 0.8, feet + forward * 0.5 + Vector3.UP * _TOON_TALL])
	if cogs.is_empty() or toons.is_empty():
		return {}
	var area := _menu.area()
	var over := Vector2.ZERO
	if _menu.is_card():
		# The heads may be behind the health and the Toons behind their cards: closer matters more.
		over = Vector2(view.y * _HEADS_UP, area.position.y)
		# Moved up so far that there is no room over it: then the Cogs are under it.
		if over.y - over.x < view.y * _LEAST_ROOM:
			over = Vector2(area.end.y, view.y * 0.97)
	else:
		# Up close: the legs of the Toons may be behind the gags.
		over = Vector2(_plate_row(view).end.y + view.y * _UNDER_PLATES, minf(area.position.y + view.y * 0.1, view.y * 0.88))
		for body: Array in toons:
			body[0] = (body[0] as Vector3) + Vector3.UP * _LEGS
	over = (over / view.y).snapped(Vector2.ONE * 0.005)
	var now: Array = [cogs, toons, over, view, origin, forward]
	if now != _shot_for:
		_shot_for = now
		var lens := _FRAME.BAR_SPREAD
		if _menu.is_card():
			# The original's angle, as close to the Cogs as the card lets it.
			lens = _FRAME.OLD_SPREAD
			_shot = _FRAME.close_up(origin, forward, cogs, toons, over, view.aspect(), lens, _COG_SHOWN, _TOON_HEADS)
		else:
			_shot = _FRAME.solve(origin, forward, cogs, toons, over, over, view.aspect(), lens, _FRAME.BEHIND)
		var spread := lens * (view.aspect() if camera.keep_aspect == Camera3D.KEEP_WIDTH else 1.0)
		_shot["fov"] = rad_to_deg(atan(spread)) * 2.0
		# A ceiling, a tree or an upper floor in the way is cut off over everybody's heads.
		_shot["near"] = maxf(float(_shot["clear"]), 0.05) if _view_blocked(cogs + toons, _shot["pos"]) else 0.0
	return _shot


## A v2.0 has two lives and a v3.0 has three, also once the first ones are gone.
static func _phases_of(suit: Dictionary) -> int:
	if int(suit.get("version", 0)) >= 3:
		return 3
	return 2 if int(suit.get("revives", 0)) > 0 or bool(suit.get("had_revives", false)) else 1


## What is left in all the phases of a v2.0 or v3.0 together, and what they had at the start.
static func _whole_health(suit: Dictionary, hp: int) -> Vector2i:
	var most := maxi(int(suit.get("max_hp", hp)), 1)
	# The last life of a v3.0 is half of the others, and then the row only has that half.
	var life := int(suit.get("life_hp", most))
	match _phases_of(suit):
		2:
			return Vector2i(hp + life * mini(int(suit.get("revives", 0)), 1), life * 2)
		3:
			var last := ceili(life * 0.5)
			var still: Array[int] = [0, last, life + last]
			return Vector2i(hp + still[clampi(int(suit.get("revives", 0)), 0, 2)], life * 2 + last)
	return Vector2i(hp, most)


func _cog_card(root: Control, cog_id: int) -> _COG_CARD:
	var card := _cog_cards.get(cog_id) as _COG_CARD
	if is_instance_valid(card):
		return card
	card = _COG_CARD.new()
	card.name = "CogHealth%d" % cog_id
	card.visible = false
	root.add_child(card)
	_cog_cards[cog_id] = card
	return card


static func _cog_light_color(ratio: float) -> Color:
	if ratio > 0.5:
		return Color(0.15, 1.0, 0.22)
	if ratio > 0.25:
		return Color(0.95, 0.86, 0.12)
	return Color(0.92, 0.16, 0.12)


static func _show_cog_face(card: Control, code: String) -> void:
	var face := card.get_node_or_null("Face") as TextureRect
	if face == null or code.is_empty():
		return
	if String(card.get_meta("face_code", "")) == code and face.texture != null:
		# The head never moves, so once it is drawn the picture stays and the 3D view rests.
		var shown := int(card.get_meta("face_frames", 0)) + 1
		card.set_meta("face_frames", shown)
		if shown == 15:
			var drawn := card.get_node_or_null("FacePort") as SubViewport
			if drawn != null:
				drawn.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	card.set_meta("face_code", code)
	card.set_meta("face_frames", 0)
	var old := card.get_node_or_null("FacePort")
	if old != null:
		old.queue_free()
	var packed := _AHEAD.take("res://assets/cogs/heads/%s.glb" % code) as PackedScene
	if packed == null:
		face.visible = false
		return
	var port := SubViewport.new()
	port.name = "FacePort"
	port.transparent_bg = true
	port.own_world_3d = true
	port.size = Vector2i(128, 128)
	port.msaa_3d = Viewport.MSAA_4X
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	card.add_child(port)
	var stage := Node3D.new()
	port.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.15
	world.environment = env
	stage.add_child(world)
	var actor := packed.instantiate() as Node3D
	CogCloth.sharpen(actor)
	if actor == null:
		face.visible = false
		return
	stage.add_child(actor)
	var holder := Node3D.new()
	stage.add_child(holder)
	_copy_cog_head(actor, holder)
	stage.remove_child(actor)
	actor.free()
	var camera := Camera3D.new()
	camera.fov = 28.0
	camera.current = true
	camera.position = Vector3(0.0, 0.02, 2.05)
	stage.add_child(camera)
	face.texture = port.get_texture()
	face.visible = true


static func _copy_cog_head(actor: Node3D, holder: Node3D) -> void:
	var merged := AABB()
	var found := false
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var copy := mesh.duplicate() as MeshInstance3D
		copy.transform = _cog_head_pose(mesh, actor)
		holder.add_child(copy)
		var box := copy.transform * copy.get_aabb()
		merged = box if not found else merged.merge(box)
		found = true
	if not found:
		return
	var center := merged.get_center()
	for child in holder.get_children():
		var placed := child as Node3D
		if placed != null:
			placed.position -= center
	var biggest := maxf(merged.size.x, maxf(merged.size.y, merged.size.z))
	holder.scale = Vector3.ONE / maxf(biggest, 0.001)


static func _cog_head_pose(mesh: Node3D, actor: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var node: Node = mesh
	while node is Node3D:
		xform = (node as Node3D).transform * xform
		if node == actor:
			break
		node = node.get_parent()
	return xform


## The battle clocks run here between the server's posts. A post that has not
## changed is an old one, not a correction, so it never moves a clock.
## The walk up is the time to read what the first round will show.
func _ask_ahead(fight: Dictionary) -> void:
	if not _mine(fight):
		return
	_to_ask = preload("res://scenes/battle/gag_paint.gd").picture_files() + GagMovie.card_files()
	for item in fight.get("cogs", []):
		var suit: Dictionary = item
		_to_ask.append("res://assets/cogs/heads/%s.glb" % _OUTFITS.face(String(suit.get("outfit", "")), String(suit.get("code", ""))))


## An SOS Toon's clothes are read as soon as anyone in the battle picks the card, even before they lock
## it in. Another choice, a Toon who leaves or goes sad, or the end of the battle lets them go.
func _expect_guests() -> void:
	var due: Array[int] = []
	if not _dying and not _running_home:
		var state := String(_fight.get("state", ""))
		if state == "movie" and _movie_seq == int(_fight.get("seq", 0)):
			# The round itself says who comes. See _show_movie.
			_gags.call("step_guests")
			return
		if state == "input":
			var calls: Array = _fight.get("choices", []).filter(func(choice: Variant) -> bool: return choice is Dictionary and int((choice as Dictionary).get("track", -1)) == -4)
			due = _guests_in(calls, "level")
	_gags.call("expect_guests", due)


func _guests_in(rows: Array, field: String) -> Array[int]:
	var cards: Array[int] = []
	for row: Dictionary in rows:
		var card := int(row.get(field, 0))
		if card > 0 and not cards.has(card):
			cards.append(card)
	return cards


## The gag menu is made while the Toon still walks, not at the moment it has to open.
func _build_menu(fight: Dictionary) -> void:
	if _face_elapsed < 0.6 or _menu.is_built() or not _mine(fight):
		return
	var toon := _toon()
	var loadout: ToonLoadout = toon.call("battle_loadout") if toon != null else null
	if loadout != null:
		_menu.setup(loadout, false, int(fight.get("building", 0)) != 0)


func _age_faceoff(fight: Dictionary, delta: float) -> void:
	var total := float(fight.get("taunt_for", 3.5)) + float(fight.get("walk", 0.1))
	var posted := float(fight.get("left", total))
	var key := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if key != _face_key:
		_face_key = key
		_face_left = posted
		_face_age = 0.0
		_face_from.clear()
		_ask_ahead(fight)
	elif posted != _face_posted and absf(posted - (_face_left - _face_age)) > 0.75:
		_face_left = posted
		_face_age = 0.0
	else:
		_face_age += delta
	_face_posted = posted
	var remain := maxf(_face_left - _face_age, 0.0)
	_face_elapsed = clampf(total - remain, 0.0, total)
	_build_menu(fight)


func _walk_toons(fight: Dictionary, toon: Node, delta: float) -> void:
	var taunt_for := float(fight.get("taunt_for", 3.5))
	var walk := maxf(float(fight.get("walk", 0.1)), 0.1)
	var lead := _cog_node(int(fight.get("taunt_cog", _lead_cog(fight))))
	var line := _center(fight.get("cogs", []))
	var focus := line
	if lead is Node3D:
		focus = (lead as Node3D).global_position
	var index := -1
	for member in fight.get("toons", []):
		if not (member is Dictionary):
			continue
		index += 1
		var row: Dictionary = member
		var peer := int(row.get("id", 0))
		var slot := _vec(row.get("slot", []))
		var key := "t:%d" % peer
		var current := _toon_here(toon, peer, slot)
		# A building face-off starts in the open elevator. The run begins after the taunt.
		if int(fight.get("building", 0)) != 0 and _face_elapsed <= taunt_for:
			var seated := _elevator_seat(int(row.get("seat", 0)))
			if seated.length_squared() > 1.0:
				_face_from[key] = seated
		if String(fight.get("slug", "")).begins_with("boss_ceo"):
			_face_from[key] = slot
		# The face-off lasts as long as the slowest Cog. A toon runs at a toon's
		# pace inside that time and waits on the mark, so the feet do not slide.
		var gap := minf(float(index) * _RUN_GAP, walk * 0.25)
		var age := _face_elapsed - taunt_for - gap
		var known: Vector3 = _face_from.get(key, current)
		var travel := Vector2(slot.x - known.x, slot.z - known.z).length()
		var running := travel > 3.0
		var pace := 4.5
		if travel > 6.0:
			pace = 11.0
		elif running:
			pace = 8.0
		var span := clampf(travel / pace + (_RUN_START + _RUN_STOP) * 0.5, 0.1, maxf(walk - gap - 0.05, 0.1))
		var along := _run_along(age, span)
		if not _face_from.has(key):
			_face_from[key] = _join_from(current, slot, along)
		var start: Vector3 = _face_from[key]
		var ahead := slot - start
		ahead.y = 0.0
		# Each one swings a little wide, to alternate sides.
		var bow := Vector3.ZERO
		if ahead.length_squared() > 4.0:
			bow = Vector3.UP.cross(ahead.normalized()) * minf(ahead.length() * 0.06, 0.9) * (1.0 if index % 2 == 0 else -1.0)
		var spot := start.lerp(slot, along) + bow * 4.0 * along * (1.0 - along)
		var moving := along > 0.001 and along < 0.999 and travel > 0.08
		var goal := _yaw(start, focus)
		if moving and along < 0.86:
			goal = _yaw(Vector3.ZERO, ahead + bow * 4.0 * (1.0 - 2.0 * along))
		elif along >= 0.86:
			goal = _line_heading(row, slot, line)
		var actor: ToonActor = null
		if peer == ToonNet.peer_id():
			actor = toon.call("battle_actor")
		else:
			actor = toon.call("remote_actor", peer)
		var info := _entrance(key, actor, goal)
		var shown := float(info["heading"])
		var off := rad_to_deg(angle_difference(deg_to_rad(shown), deg_to_rad(goal)))
		shown += off * (1.0 - exp(-(12.0 if moving else 8.0) * delta))
		info["heading"] = shown
		var startle := (_face_elapsed - _STARTLE_AT - gap) / _STARTLE_FOR
		var hopping := startle > 0.0 and startle < 1.0 and age < 0.0
		if hopping:
			spot.y += sin(startle * PI) * 0.7
		if peer == ToonNet.peer_id():
			toon.call("place_for_battle", spot, shown)
		else:
			toon.call("pin_remote", peer, spot, shown)
		if actor == null:
			continue
		if moving:
			actor.set_locomotion(9.0 if running else 4.5, false, false, delta)
		elif hopping:
			actor.set_locomotion(0.0, false, true, delta)
		else:
			actor.set_locomotion(0.0, absf(off) > 14.0, false, delta)
		var mood := "normal"
		if startle > 0.0:
			mood = "surprised" if startle < 3.0 and age < 0.0 else "angry"
		_entrance_mood(info, actor, mood)
		_entrance_dust(info, spot, shown, moving and running and along < 0.9, delta)


## How far along the run a toon is, from 0 to 1, after age seconds of span.
func _run_along(age: float, span: float) -> float:
	if age <= 0.0:
		return 0.0
	if age >= span:
		return 1.0
	var up := minf(_RUN_START, span * 0.4)
	var down := minf(_RUN_STOP, span * 0.4)
	var top := 1.0 / (span - (up + down) * 0.5)
	if age < up:
		return top * age * age / (2.0 * up)
	if age <= span - down:
		return top * (age - up * 0.5)
	var rest := span - age
	return 1.0 - top * rest * rest / (2.0 * down)


func _entrance(key: String, actor: ToonActor, heading: float) -> Dictionary:
	if not _entrances.has(key):
		var from := heading
		if actor != null:
			# A toon model is Z-up, so its own Y is the way it faces.
			var facing := actor.global_transform.basis.y
			facing.y = 0.0
			if facing.length_squared() > 0.0001:
				from = _yaw(Vector3.ZERO, facing)
		_entrances[key] = {"heading": from, "mood": "normal", "actor": actor, "dust": 0.0, "foot": 1.0, "frame": 0}
	var info: Dictionary = _entrances[key]
	info["frame"] = Engine.get_process_frames()
	return info


func _entrance_mood(info: Dictionary, actor: ToonActor, mood: String) -> void:
	info["actor"] = actor
	if String(info["mood"]) == mood:
		return
	info["mood"] = mood
	actor.set_expression(mood)


## A puff at each heel in turn while a toon runs.
func _entrance_dust(info: Dictionary, spot: Vector3, heading: float, kicking: bool, delta: float) -> void:
	if not kicking:
		return
	info["dust"] = float(info["dust"]) - delta
	if float(info["dust"]) > 0.0:
		return
	info["dust"] = _PUFF_GAP
	info["foot"] = -float(info["foot"])
	var yaw := deg_to_rad(heading)
	var ahead := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var side := Vector3.UP.cross(ahead) * float(info["foot"]) * 0.35
	_puff(spot - ahead * 0.4 + side + Vector3(0.0, 0.4, 0.0))


func _puff(at: Vector3) -> void:
	if _puff_look == null:
		_puff_look = _make_puff_look()
	var look := _puff_look.duplicate() as StandardMaterial3D
	var card := QuadMesh.new()
	card.size = Vector2(1.1, 1.1)
	card.material = look
	var puff := MeshInstance3D.new()
	puff.name = "RunDust"
	puff.mesh = card
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.scale = Vector3.ONE * 0.4
	add_child(puff)
	puff.global_position = at
	var life := puff.create_tween().set_parallel(true)
	life.tween_property(puff, "scale", Vector3.ONE, _PUFF_LIFE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	life.tween_property(puff, "position:y", at.y + 0.45, _PUFF_LIFE)
	life.tween_property(look, "albedo_color:a", 0.0, _PUFF_LIFE)
	life.chain().tween_callback(puff.queue_free)


func _make_puff_look() -> StandardMaterial3D:
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var disc := GradientTexture2D.new()
	disc.gradient = fade
	disc.width = 32
	disc.height = 32
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	var look := StandardMaterial3D.new()
	look.albedo_texture = disc
	look.albedo_color = Color(0.93, 0.9, 0.84, 0.6)
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.billboard_keep_scale = true
	return look


## The face-off is over, or its fight went away. The eyes go back to normal.
func _settle_entrances() -> void:
	var now := Engine.get_process_frames()
	for key: String in _entrances.keys():
		var info: Dictionary = _entrances[key]
		if int(info["frame"]) == now:
			continue
		var actor: Variant = info["actor"]
		if is_instance_valid(actor) and String(info["mood"]) != "normal":
			(actor as ToonActor).set_expression("normal")
		_entrances.erase(key)


func _toon_here(toon: Node, peer: int, fallback: Vector3) -> Vector3:
	if peer == ToonNet.peer_id():
		return _point()
	var actor: ToonActor = toon.call("remote_actor", peer)
	if actor == null:
		return fallback
	return actor.global_position


## ElevatorPoints for this rider. The building car is the open elevator they run from.
func _elevator_seat(index: int) -> Vector3:
	var building := get_parent().get_node_or_null("CogBuilding")
	if building == null or not building.has_method("arrival_seat"):
		return Vector3.ZERO
	var spot: Variant = building.call("arrival_seat", index)
	if spot is Vector3:
		return spot
	return Vector3.ZERO


func _join_from(current: Vector3, slot: Vector3, along: float) -> Vector3:
	if along <= 0.001 or along >= 0.999:
		return current
	return (current - slot * along) / (1.0 - along)


func _is_joining(fight: Dictionary, cog_id: int) -> bool:
	return _join_index(fight, cog_id) >= 0


func _join_index(fight: Dictionary, cog_id: int) -> int:
	var joining: Variant = fight.get("joining", [])
	if joining is Array:
		return (joining as Array).find(cog_id)
	return -1


## DistributedSuitInterior.__playReservesJoining, then createAdjustInterval.
## The new suits stand in the open car, then every suit walks to the new line.
func _walk_building_reserve(fight: Dictionary, suit: Dictionary, cog: Node, toon_center: Vector3, delta: float) -> void:
	var hold := float(fight.get("reserve_hold", 3.0))
	var elapsed := _reserve_elapsed(fight, delta) if String(fight.get("state", "")) == "reserves" else hold + _march_age
	var start := _vec(suit.get("from", suit.get("slot", [])))
	var slot := _vec(suit.get("slot", []))
	var travel := Vector2(slot.x - start.x, slot.z - start.z).length()
	var walk := travel / SUIT_SPEED
	var along := 0.0
	var waits := hold + float(suit.get("starts", 0.0))
	if elapsed > waits:
		along = 1.0 if walk < 0.05 else clampf((elapsed - waits) / walk, 0.0, 1.0)
	var spot := start.lerp(slot, along)
	var from_h := float(suit["from_h"]) if suit.has("from_h") else _yaw(start, slot)
	var facing := _turn_heading(from_h, _yaw(start, slot), _line_heading(suit, slot, toon_center), along)
	if _THINK.in_tube(suit) and _is_joining(fight, int(suit.get("id", 0))):
		var up := _tubed(suit, cog as Node3D, elapsed, _join_index(fight, int(suit.get("id", 0))))
		cog.call("hold_fight", true, slot + Vector3.UP * up, deg_to_rad(_line_heading(suit, slot, toon_center)))
		cog.call("march", false)
		return
	# The Mastermind is behind his scarecrow.
	if _THINK.is_mastermind(suit) and String(fight.get("state", "")) == "reserves" and _is_joining(fight, int(suit.get("id", 0))):
		var tank := get_tree().get_first_node_in_group("tank_show")
		var hides: Array = tank.call("seat", elapsed) if tank != null else []
		if not hides.is_empty():
			cog.call("hold_fight", true, hides[0], float(hides[1]))
			# His name would give him away.
			if elapsed < 3.4:
				cog.call("_release_nametag")
			elif not (cog as Node3D).has_meta("found"):
				(cog as Node3D).set_meta("found", true)
				cog.call("_add_nametag")
			_play_entrance(suit, cog, elapsed)
			return
	# A Cog made of dust gets up out of the heap, right where it will stand.
	if _DUST.is_dusty(suit) and String(fight.get("state", "")) == "reserves" and _is_joining(fight, int(suit.get("id", 0))):
		var floor_ := get_tree().get_first_node_in_group("dust_show")
		var shape: Vector3 = floor_.call("rise", int(suit.get("id", 0)), slot, elapsed) if floor_ != null else Vector3.ONE
		cog.call("hold_fight", true, slot, deg_to_rad(_line_heading(suit, slot, toon_center)))
		cog.call("march", false)
		(cog as Node3D).scale = shape * StreetCog.full_size(suit)
		return
	# The Lockout is behind seven doors, and comes out by the smallest.
	if _LOCK.is_lockout(suit) and String(fight.get("state", "")) == "reserves" and _is_joining(fight, int(suit.get("id", 0))):
		var vault := get_tree().get_first_node_in_group("lock_show")
		var out: Array = vault.call("seat", elapsed, cog) if vault != null else []
		var wide := StreetCog.full_size(suit)
		(cog as Node3D).scale = Vector3.ONE * wide if out.is_empty() else (out[2] as Vector3) * wide
		if not out.is_empty():
			cog.call("hold_fight", true, out[0], float(out[1]))
			cog.call("march", false)
			if not bool(out[3]):
				cog.call("_release_nametag")
			elif not (cog as Node3D).has_meta("found"):
				(cog as Node3D).set_meta("found", true)
				cog.call("_add_nametag")
			_play_entrance(suit, cog, elapsed)
			return
	# The Clean Sweep slides in over somebody's footprints, and wipes all of them away.
	if _DUST.is_sweep(suit) and String(fight.get("state", "")) == "reserves" and _is_joining(fight, int(suit.get("id", 0))):
		var depot := get_tree().get_first_node_in_group("dust_show")
		var slides: Array = depot.call("seat", elapsed) if depot != null else []
		_KIT.tell(cog, "away", not slides.is_empty())
		if not slides.is_empty():
			cog.call("hold_fight", true, slides[0], float(slides[1]))
			cog.call("march", false)
			if elapsed < 3.0:
				cog.call("_release_nametag")
			elif not (cog as Node3D).has_meta("found"):
				(cog as Node3D).set_meta("found", true)
				cog.call("_add_nametag")
			_play_entrance(suit, cog, elapsed)
			if float(slides[3]) < 1.0:
				cog.call("begin_react", "magic1", 1.1)
			(cog as Node3D).rotation.x = float(slides[2])
			return
		(cog as Node3D).rotation.x = 0.0
	# The Pressure Point is in his furnace, and the door is a little small for him.
	if _HEAT.is_boiler(suit) and String(fight.get("state", "")) == "reserves" and _is_joining(fight, int(suit.get("id", 0))):
		var works := get_tree().get_first_node_in_group("steam_show")
		var comes: Array = works.call("seat", elapsed) if works != null else []
		var whole := StreetCog.full_size(suit)
		if comes.is_empty():
			(cog as Node3D).scale = Vector3.ONE * whole
		else:
			cog.call("hold_fight", true, comes[0], float(comes[1]))
			(cog as Node3D).scale = (comes[2] as Vector3) * whole
			if elapsed < 2.6:
				cog.call("_release_nametag")
			elif not (cog as Node3D).has_meta("found"):
				(cog as Node3D).set_meta("found", true)
				cog.call("_add_nametag")
			_play_entrance(suit, cog, elapsed)
			return
	# The Branch Manager is in his chair until he has said his piece.
	var show := get_tree().get_first_node_in_group("timber_show") if _MANAGE.is_manager(suit) and String(fight.get("state", "")) == "reserves" and _is_joining(fight, int(suit.get("id", 0))) else null
	var chair: Array = show.call("seat", elapsed) if show != null else []
	if not chair.is_empty():
		cog.call("hold_fight", true, chair[0], float(chair[1]))
		_play_entrance(suit, cog, elapsed)
		cog.call("begin_react", "sit", elapsed)
		return
	if suit.has("route") and _is_joining(fight, int(suit.get("id", 0))):
		# Behind the line first, and then into it.
		var step := _JOIN.along(start, (suit["route"] as Array) + [suit["slot"]], maxf(elapsed - hold, 0.0) * SUIT_SPEED)
		along = 0.0 if elapsed <= hold else (1.0 if step[1] == Vector3.ZERO else 0.5)
		spot = step[0]
		if along > 0.0:
			facing = _yaw(Vector3.ZERO, step[1]) if along < 1.0 else _line_heading(suit, slot, toon_center)
	cog.call("hold_fight", true, spot, deg_to_rad(facing))
	if cog.has_method("march"):
		cog.call("march", along > 0.001 and along < 1.0)
	if String(fight.get("state", "")) == "reserves" and _is_joining(fight, int(suit.get("id", 0))) and not _SCENES.of(suit).is_empty():
		_play_entrance(suit, cog, elapsed)


## In the Critic's theater the Cogs fly over from where they sat. He has something to say first.
func _fly_over(fight: Dictionary, suit: Dictionary, cog: Node, toon_center: Vector3, delta: float) -> void:
	var from := _vec(suit.get("from", suit.get("slot", [])))
	var slot := _vec(suit.get("slot", []))
	var from_h := deg_to_rad(float(suit.get("from_h", 0.0)))
	var theater := get_tree().get_first_node_in_group("theater_show")
	if suit.has("seat") and theater != null:
		# Everyone sits a little different, and gets up from right there.
		from = theater.call("spot_of", int(suit["seat"]), from)
	var elapsed := _reserve_elapsed(fight, delta)
	var opens := float(fight.get("flight_at", 0.0))
	if elapsed < opens and not suit.has("seat"):
		cog.call("hold_fight", true, from, from_h)
		_play_entrance(suit, cog, elapsed)
		return
	if not suit.has("seat"):
		# He is in the line already, and only makes room for the others.
		var walk := from.distance_to(slot) / SUIT_SPEED
		var along := 1.0 if walk < 0.05 else clampf((elapsed - opens) / walk, 0.0, 1.0)
		cog.call("hold_fight", true, from.lerp(slot, along), lerp_angle(from_h, deg_to_rad(_line_heading(suit, slot, toon_center)), along))
		cog.call("march", along < 1.0)
		return
	var step := delta if elapsed >= opens else 0.0
	var wait := float(_join_index(fight, int(suit.get("id", 0)))) * StreetCog.ACROSS_GAP
	var small := float(theater.call("size_of", int(suit["seat"]))) if theater != null else 0.0
	var whole := StreetCog.full_size(suit)
	if small > 0.0 and cog is Node3D:
		(cog as Node3D).scale = Vector3.ONE * lerpf(small, whole, smoothstep(0.6, 2.6, elapsed - opens - wait))
	# The first step is out of the row, onto the floor in front of the seat.
	var stand := _vec(suit.get("from", suit.get("slot", []))) - Vector3(sin(from_h), 0.0, cos(from_h)) * 2.2
	cog.call("fly_across", from, from_h, stand, slot, deg_to_rad(_line_heading(suit, slot, toon_center)), step, wait)


## A mini-boss talks to the Toons from the open elevator.
func _play_entrance(suit: Dictionary, cog: Node, elapsed: float) -> void:
	var line := _SCENES.line_at(suit, elapsed)
	var text := String(line[2]) if not line.is_empty() else ""
	if String(cog.get_meta("scene_line", "")) != text:
		cog.set_meta("scene_line", text)
		cog.set_meta("chat_line", text)
		cog.set_meta("chat_until", Time.get_ticks_msec() + int((float(line[1]) - elapsed) * 1000.0) if text != "" else 0)
		if text != "":
			ToonSpeech.cog(text)
	# begin_react, because the Cog keeps that move up when it poses itself later in the frame.
	if text != "" and cog.has_method("begin_react"):
		cog.set_meta("scene_move", true)
		cog.call("begin_react", String(line[3]), elapsed - float(line[0]))
	elif cog.has_meta("scene_move"):
		cog.remove_meta("scene_move")
		cog.call("begin_react", "", 0.0)
	if _CROWD.is_critic(suit):
		get_tree().call_group("theater_show", "play_scene", cog, bool(suit.get("act_two", false)), elapsed)


## True while the Cogs from the elevator are still on their way to the line. The
## gag menu is already open, and this clock runs between the server's posts.
func _marching(fight: Dictionary, delta: float) -> bool:
	if String(fight.get("state", "")) != "input" or float(fight.get("march_span", 0.0)) <= 0.0:
		return false
	var span := float(fight["march_span"])
	var key := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	var frame := Engine.get_process_frames()
	if key != _march_key:
		if float(fight.get("march_left", 0.0)) <= 0.0:
			return false
		_march_key = key
		_march_age = span - float(fight["march_left"])
	elif frame != _march_frame:
		_march_age += delta
	_march_frame = frame
	return _march_age < span


func _reserve_elapsed(fight: Dictionary, delta: float) -> float:
	var span := maxf(float(fight.get("reserve_span", 3.0)), 0.1)
	var posted := float(fight.get("left", span))
	var key := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	var frame := Engine.get_process_frames()
	if key == _reserve_key and frame == _reserve_frame:
		return _reserve_now
	if key != _reserve_key:
		_reserve_key = key
		_reserve_left = posted
		_reserve_age = 0.0
	elif posted != _reserve_posted and absf(posted - (_reserve_left - _reserve_age)) > 0.75:
		_reserve_left = posted
		_reserve_age = 0.0
	else:
		_reserve_age += delta
	_reserve_posted = posted
	_reserve_frame = frame
	_reserve_now = clampf(span - maxf(_reserve_left - _reserve_age, 0.0), 0.0, span)
	return _reserve_now


func _walk_cog(fight: Dictionary, suit: Dictionary, cog: Node, toon_center: Vector3) -> void:
	if suit.has("perch") and _face_elapsed > float(fight.get("taunt_for", 3.5)):
		# He has said his piece at his desk, and comes down to the others.
		var place := _vec(suit.get("slot", []))
		var step := _BOSS_PLACES.leave_desk(_vec((suit["perch"] as Array).slice(0, 3)), place, deg_to_rad(_line_heading(suit, place, toon_center)), _face_elapsed - float(fight.get("taunt_for", 3.5)))
		_clear_taunt(cog, fight)
		cog.call("hold_fight", true, step[0], float(step[1]))
		cog.call("march", bool(step[2]))
		return
	var slug := String(fight.get("slug", ""))
	var vp := slug.begins_with("boss_vp")
	var taunt_for := float(fight.get("taunt_for", 3.5))
	var start := _vec(suit.get("from", suit.get("slot", [])))
	var slot := _vec(suit.get("queue", suit.get("slot", [])))
	# One shared face-off clock would make a short walk creep. Each suit
	# moves at suitSpeed, and the longest one is what ends the face-off.
	var travel := Vector2(slot.x - start.x, slot.z - start.z).length()
	var walk := travel / SUIT_SPEED
	var delay := float(suit.get("spawn_delay", 0.0))
	var along := 0.0
	if _face_elapsed > taunt_for + delay:
		along = 1.0 if walk < 0.05 else clampf((_face_elapsed - taunt_for - delay) / walk, 0.0, 1.0)
	var spot := _walk_spot(fight, start, slot, _ease(along))
	var from_h := float(suit["from_h"]) if suit.has("from_h") else _yaw(start, toon_center)
	var facing := _turn_heading(from_h, _walk_yaw(fight, start, slot, _ease(along)), _line_heading(suit, slot, toon_center), along)
	if vp and cog is Node3D:
		var emerge := 3.8 / maxf(float(suit.get("height", 4.0)), 0.5)
		# Full size a second and a half after setting off, or on arriving.
		var grow := 1.0 if along >= 1.0 else minf(along * walk / 1.5, 1.0)
		(cog as Node3D).scale = Vector3.ONE * StreetCog.full_size(suit) * lerpf(emerge, 1.0, _ease(grow))
	cog.call("hold_fight", true, spot, deg_to_rad(facing))
	var walking := along > 0.001 and along < 1.0
	if cog.has_method("march"):
		cog.call("march", walking)
	if suit.has("perch") and not _SCENES.of(suit).is_empty():
		_play_entrance(suit, cog, _face_elapsed)
	elif int(suit.get("id", 0)) == int(fight.get("taunt_cog", 0)) and _face_elapsed < taunt_for:
		_show_taunt(fight, cog, taunt_for - _face_elapsed)
	else:
		_clear_taunt(cog, fight)


func _show_taunt(fight: Dictionary, cog: Node, remain: float) -> void:
	var text := String(fight.get("taunt", ""))
	if text == "":
		return
	var token := "%s:%s" % [int(fight.get("id", 0)), int(fight.get("seq", 0))]
	if _face_spoke != token:
		_face_spoke = token
		ToonSpeech.cog(text)
		cog.set_meta("chat_line", text)
		cog.set_meta("chat_until", Time.get_ticks_msec() + int(maxf(remain, 0.2) * 1000.0))
		cog.set_meta("faceoff_chat", int(fight.get("id", 0)))


func _clear_taunt(cog: Node, fight: Dictionary) -> void:
	if int(cog.get_meta("faceoff_chat", -1)) != int(fight.get("id", 0)):
		return
	cog.set_meta("chat_line", "")
	cog.set_meta("chat_until", 0)
	cog.set_meta("faceoff_chat", -1)


func _show_corner_meter(shown: bool) -> void:
	var toon := _toon()
	if toon != null and toon.has_method("show_laff_meter"):
		toon.call("show_laff_meter", shown)


func _hide_gag_gui() -> void:
	_show_corner_meter(true)
	if _hud != null:
		_hud.hide_all()
	if _menu == null:
		return
	if _asking:
		_menu.cancel()
		_asking = false
	_menu.tuck()


func _show_hud(fight: Dictionary, delta: float) -> void:
	if _pending.x >= 0 and int(fight.get("seq", -1)) != _ask_seq:
		_pending = Vector2i(-1, -1)
	var cards: Array = []
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var card := row.duplicate()
		var hp := int(_shown.get("t:%d" % int(row.get("id", 0)), row.get("hp", 0)))
		card["hp"] = hp
		var choice := _choice_for(int(row.get("id", 0)))
		var pending := int(row.get("id", 0)) == ToonNet.peer_id() and _pending.x >= 0 and choice.is_empty()
		if pending:
			choice = {"track": _pending.x, "level": _pending.y, "target": -1, "locked": false}
		if String(fight.get("state", "")) != "join" and not choice.is_empty():
			var track := int(choice.get("track", -1))
			var level := int(choice.get("level", -1))
			card["track"] = track
			card["level"] = level
			card["locked"] = bool(choice.get("locked", false)) or String(fight.get("state", "")) != "input"
			if not pending:
				card["which"] = _which_marks(track, level, int(choice.get("target", -1)), int(row.get("id", 0)))
		cards.append(card)
	_show_corner_meter(false)
	_hud.show_battle(cards, String(fight.get("state", "")), _seconds(fight, delta))
	_show_rally(fight)
	_push_preview(fight)


## TownBattleToonPanel.determineWhichText. The first mark is the leftmost body.
@warning_ignore("shadowed_variable_base_class")
func _which_marks(track: int, level: int, target: int, owner: int) -> String:
	if track < 0:
		return ""
	# In the order they stand in, seen from behind the Toons.
	var ahead := _center(_fight.get("cogs", [])) - _center(_fight.get("toons", []))
	var right := Vector2(-ahead.z, ahead.x)
	var rows: Array = fight_rows_for(track, level).duplicate()
	rows.sort_custom(func(one: Dictionary, other: Dictionary) -> bool:
		var a := _vec(one.get("slot", []))
		var b := _vec(other.get("slot", []))
		return Vector2(a.x, a.z).dot(right) < Vector2(b.x, b.z).dot(right))
	var marks := ""
	for body: Dictionary in rows:
		if target == -1:
			marks += "X" if int(body.get("hp", 0)) > 0 else "-"
		elif target == -2:
			marks += "-" if int(body.get("id", 0)) == owner else "X"
		else:
			marks += "X" if int(body.get("id", 0)) == target else "-"
	return marks


func fight_rows_for(track: int, level: int) -> Array:
	if track == ToonLoadout.TOON_UP and not ToonLoadout.affects_group(track, level):
		return _fight.get("toons", [])
	return _fight.get("cogs", [])


func _lineup_along(fight: Dictionary, delta: float) -> float:
	var total := float(fight.get("adjust_for", 0.0))
	if total <= 0.05:
		return 1.0
	var posted := float(fight.get("adjust", 0.0))
	var key := "%s:%s" % [fight.get("id", 0), fight.get("adjust_id", 0)]
	if key != _line_key:
		_line_key = key
		_line_left = posted
		_line_age = 0.0
	elif posted != _line_posted and absf(posted - (_line_left - _line_age)) > 0.35:
		_line_left = posted
		_line_age = 0.0
	else:
		_line_age += delta
	_line_posted = posted
	return clampf(1.0 - maxf(_line_left - _line_age, 0.0) / total, 0.0, 1.0)


func _seconds(fight: Dictionary, delta: float) -> int:
	var state := String(fight.get("state", ""))
	if state != "input" or float(fight.get("adjust", 0.0)) > 0.0 or _LATE.waiting(fight):
		return -1
	var key := "%s:%s" % [fight.get("id", 0), fight.get("seq", 0)]
	var posted := float(fight.get("left", 0.0))
	if key != _clock_key:
		_clock_key = key
		_clock_left = posted
		_clock_age = 0.0
	elif posted != _clock_posted and absf(posted - (_clock_left - _clock_age)) > 0.75:
		_clock_left = posted
		_clock_age = 0.0
	else:
		_clock_age += delta
	_clock_posted = posted
	return int(ceil(maxf(_clock_left - _clock_age, 0.0)))


func _pay_promotion(fight: Dictionary) -> String:
	if not _mine(fight):
		return ""
	var pile: Variant = fight.get("merit_pay", [])
	if not (pile is Array) or (pile as Array).is_empty():
		return ""
	var mult := 1.0
	if int(fight.get("building", 0)) != 0:
		mult = 1.0 + float(fight.get("floor", 0)) * 0.5
	return DisguisePage.recover_merits(pile, mult)


func _show_suit_card() -> void:
	var suit := DisguisePage.take_reward()
	suit["local"] = true
	if not _suit_worth(suit):
		return
	var loadout := _loadout()
	if loadout == null:
		return
	var called := "Toon"
	var toon := _toon()
	if toon != null and toon.has_method("battle_name"):
		called = str(toon.call("battle_name"))
	_reward_token += 1
	await _reward.present(called, loadout, {}, {}, "", false, [], false, suit)


func _suit_worth(suit: Dictionary) -> bool:
	var parts: Variant = suit.get("parts", [])
	if parts is Array and not (parts as Array).is_empty():
		return true
	var merits: Variant = suit.get("merits", [])
	if merits is Array and not (merits as Array).is_empty():
		return true
	if not bool(suit.get("local", false)):
		return false
	for dept in DisguisePage._DEPTS.size():
		if DisguisePage.suit_complete(dept):
			return true
	return false


## PromotionManagerAI.recoverMerits for the buildings that pay after each battle.
## The factory saves its Cogs until the foreman falls. A mint pays just below.
func _take_spoils(fight: Dictionary, spoils: Array) -> void:
	if _factory_street():
		for cog: Dictionary in spoils:
			_FACTORY.remember(int(cog.get("level", 1)), bool(cog.get("v2", false)))
		return
	var terms := _spoils_terms(fight, spoils)
	if not terms.is_empty():
		DisguisePage.recover_merits(terms[0], terms[1], terms[2])


## The Cogs that count, what each is multiplied by, and the bonus for the boss.
func _spoils_terms(fight: Dictionary, spoils: Array) -> Array:
	var facility: Dictionary = fight.get("facility", {})
	var which := int(facility.get("which", 0))
	var bosses := bool(fight.get("boss_down", false))
	match String(facility.get("kind", "")):
		"office":
			var notices := int(_OFFICE_NOTICES[clampi(which, 0, 3)]) if bosses else 0
			return [spoils, 1.0 + float(facility.get("floor", 0)) * 0.5, [0, notices, 0, 0]]
		"course":
			return DisguisePage.course_terms(spoils, 10500 + which * 100, bosses)
		"blueprint":
			var hall := clampi(which, 0, _TRIPS.PROTO_CREDIT.size() - 1)
			return [spoils, _TRIPS.PROTO_CREDIT[hall], [0, 0, 0, 0, _TRIPS.PROTO_SCHEMATICS[hall] if bosses else 0]]
	return []


## For task_tracker.gd: whether this toon is in a battle.
func in_my_fight() -> bool:
	return not _fight.is_empty() and _mine(_fight)


## For task_tracker.gd: how many of the Cogs still standing here the picked task will count.
func task_due(card: Dictionary) -> int:
	var tasks := ToonTasks.live()
	if tasks == null or not in_my_fight():
		return 0
	var done: Dictionary = _credited if _credited_fight == int(_fight.get("id", 0)) else {}
	var standing: Array = (_fight.get("cogs", []) as Array).filter(func(cog: Variant) -> bool:
		return cog is Dictionary and not done.has(int((cog as Dictionary).get("id", 0)))
	).map(func(cog: Dictionary) -> Dictionary:
		return cog.merged(_sort_of(cog))
	)
	return tasks.cogs_ahead(card, standing, _battle_hood(), _other_laff(_fight))


## For promotion_hud.gd: what the Cogs beaten so far will pay each department. In the
## factory that is all of them until the foreman falls, and elsewhere this battle's.
func promotion_due() -> Array[int]:
	var parts := DisguisePage._dept_row(DisguisePage._read_disk().get("parts", []))
	var spoils: Array = _fight.get("spoils", []) if _mine(_fight) else []
	var paid := _spoils_key == str(_fight.get("id", 0))
	var terms: Array = []
	if _factory_street():
		var levels := _FACTORY.remembered()
		if not paid:
			for cog: Dictionary in spoils:
				levels.append({"level": int(cog.get("level", 1)), "v2": bool(cog.get("v2", false))})
		terms = DisguisePage.factory_terms(levels, _FACTORY_RIDE.kind())
	elif not spoils.is_empty() and _TRIPS.kind_of(String(_fight.get("slug", ""))) == "mint":
		var which := int(_fight.get("mint", 0))
		if _mint_key != "mint:%s" % _fight.get("id", 0):
			terms = DisguisePage.mint_terms(spoils, which if which != 0 else _MINT_RIDE.mint_id)
	elif not spoils.is_empty() and not paid:
		terms = _spoils_terms(_fight, spoils)
	if terms.is_empty():
		return [0, 0, 0, 0, 0]
	return DisguisePage.count_merits(terms[0], terms[1], terms[2], parts)


func _show_reward(fight: Dictionary, token: int, card: bool) -> void:
	var rows: Array = fight.get("reward_rows", [])
	_apply_my_reward(fight)
	var recovered := ""
	var quests: Array = []
	var tasks := ToonTasks.live()
	var leaving := false
	var spoils: Array = fight.get("spoils", [])
	var spoils_key := str(fight.get("id", 0))
	if not spoils.is_empty() and _spoils_key != spoils_key:
		_spoils_key = spoils_key
		_take_spoils(fight, spoils)
	if bool(fight.get("factory_won", false)):
		var win_key := "factory:%s" % fight.get("id", 0)
		if _factory_key != win_key:
			_factory_key = win_key
			leaving = true
			var part_line := DisguisePage.grant_factory(_FACTORY.collect(), _FACTORY_RIDE.kind())
			if tasks != null:
				var helpers := _other_laff(fight)
				# SellbotFactoryInt. A Sellbot HQ task still matches, because
				# 11500 to 11800 belong to hood 11000. An interior task does not match
				# the courtyard.
				tasks.note_factory(_FACTORY_RIDE.zone(), helpers)
				tasks.note_foreman(_FACTORY_RIDE.zone(), helpers)
				if part_line.contains("recovered"):
					tasks.note_part(_FACTORY_RIDE.zone(), helpers)
	if bool(fight.get("office_won", false)):
		var office_key := "office:%s" % fight.get("id", 0)
		if _factory_key != office_key:
			_factory_key = office_key
			leaving = true
			_note_parts(_battle_hood(), fight)
			if tasks != null:
				tasks.note_office(_battle_hood(), _other_laff(fight))
	if _TRIPS.kind_of(String(fight.get("slug", ""))) == "course" and bool(fight.get("boss_down", false)):
		var course_key := "course:%s" % fight.get("id", 0)
		if _factory_key != course_key:
			_factory_key = course_key
			leaving = true
			_note_parts(_battle_hood(), fight)
			if tasks != null:
				tasks.note_course(_battle_hood(), _other_laff(fight))
	if bool(fight.get("hall_won", false)):
		var hall_key := "hall:%s" % fight.get("id", 0)
		if _factory_key != hall_key:
			_factory_key = hall_key
			leaving = true
			_note_parts(_battle_hood(), fight)
			if tasks != null:
				tasks.note_hall(_battle_hood(), _other_laff(fight))
	if _TRIPS.kind_of(String(fight.get("slug", ""))) == "mint":
		var mint_key := "mint:%s" % fight.get("id", 0)
		if _mint_key != mint_key:
			_mint_key = mint_key
			var supervisor := bool(fight.get("mint_won", false))
			if supervisor:
				leaving = true
				_note_parts(_battle_hood(), fight)
			var which := int(fight.get("mint", 0))
			if which == 0:
				which = _MINT_RIDE.mint_id
			DisguisePage.grant_mint(spoils, which)
			if supervisor and tasks != null:
				var helpers := _other_laff(fight)
				tasks.note_mint(which, helpers)
				tasks.note_supervisor(which, helpers)
	# In a facility the card waits for the last battle and adds up the whole trip. The
	# suit and ToonTask gains stay in their own piles until somebody takes them.
	var holds := _facility_battle(fight)
	if holds and card and not _last_battle(fight):
		_SUMMARY.hold(rows)
		var pockets := _loadout()
		for item: Variant in rows:
			if pockets != null and item is Dictionary and int((item as Dictionary).get("id", 0)) == ToonNet.peer_id():
				_reward.grant_only(pockets, _exp_dict((item as Dictionary).get("before", [])), _exp_dict((item as Dictionary).get("earned", [])))
		await get_tree().create_timer(_DANCE_ONLY).timeout
		if is_inside_tree() and token == _reward_token:
			ToonNet.finish_reward(int(fight.get("id", 0)))
		return
	if holds and card:
		rows = _SUMMARY.with_held(rows)
	var tower := get_parent().get_node_or_null("CogBuilding")
	if tower != null and int(fight.get("building", 0)) != 0:
		tower.call("credit_if_last")
	_note_bounty(fight, tasks)
	if tasks != null:
		var notes := tasks.take_battle_notes()
		if notes != "":
			recovered = notes if recovered == "" else "%s\n%s" % [recovered, notes]
		quests = tasks.victory_rows()
	if card:
		for item in rows:
			if token != _reward_token or not is_inside_tree():
				return
			if not (item is Dictionary):
				continue
			var row: Dictionary = item
			var before := _exp_dict(row.get("before", []))
			var earned := _exp_dict(row.get("earned", []))
			var display := _loadout()
			if int(row.get("id", 0)) != ToonNet.peer_id():
				display = _display_loadout(row.get("before", []), row.get("earned", []))
			if display == null:
				continue
			var quest_line := ""
			var mine: Array = []
			var suit := {}
			if int(row.get("id", 0)) == ToonNet.peer_id():
				quest_line = recovered
				mine = quests
				suit = DisguisePage.take_reward()
				suit["local"] = true
				suit["sprockets"] = int(row.get("sprockets", 0))
			await _reward.present(String(row.get("name", "Toon")), display, before, earned, quest_line, false, mine, false, suit)
		if token != _reward_token or not is_inside_tree():
			return
		ToonNet.finish_reward(int(fight.get("id", 0)))
	else:
		DisguisePage.take_reward()
	if leaving:
		await _SUMMARY.present()
	if leaving and bool(fight.get("mint_won", false)):
		_ride_mint()
	elif leaving and bool(fight.get("hall_won", false)):
		_ride_hall()
	elif leaving and bool(fight.get("office_won", false)):
		_ride_office()
	elif leaving and _TRIPS.kind_of(String(fight.get("slug", ""))) == "course":
		_ride_course()
	elif leaving:
		_ride_factory()


## A Facility Boss is beaten when the whole trip is. The mini-bosses with a building of their own
## are told about there.
func _note_bounty(fight: Dictionary, tasks: ToonTasks) -> void:
	var kind := "factory" if bool(fight.get("factory_won", false)) else _TRIPS.kind_of(String(fight.get("slug", "")))
	var boss := String(_FACILITY_BOSS.get(kind, ""))
	if tasks == null or boss == "" or not _last_battle(fight) or _bounty_key == int(fight.get("id", 0)):
		return
	_bounty_key = int(fight.get("id", 0))
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("id", 0)) == ToonNet.peer_id() and int(toon.get("hp", 0)) > 0:
			# An older district sends no facts. The win still counts there, but not the challenge.
			tasks.note_bounty(boss, fight.get("facts", {}))


func _facility_battle(fight: Dictionary) -> bool:
	return _factory_street() or _TRIPS.kind_of(String(fight.get("slug", ""))) in ["mint", "office", "course", "blueprint"]


## The battle that ends the trip: the foreman, the supervisor, the clerk or the president.
func _last_battle(fight: Dictionary) -> bool:
	for won: String in ["factory_won", "mint_won", "office_won", "hall_won"]:
		if bool(fight.get(won, false)):
			return true
	return _TRIPS.kind_of(String(fight.get("slug", ""))) == "course" and bool(fight.get("boss_down", false))


func _apply_my_reward(fight: Dictionary) -> void:
	if int(fight.get("id", 0)) == sad_fight and sad_fight != 0:
		return
	var key := "%s:%s" % [fight.get("id", 0), fight.get("seq", 0)]
	if _paid.has(key):
		return
	var loadout := _loadout()
	if loadout == null:
		return
	var rows: Array = fight.get("reward_rows", [])
	var applied := false
	for item in rows:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if int(row.get("id", 0)) != ToonNet.peer_id():
			continue
		var earned: Array = row.get("earned", [])
		_pay_experience(loadout, earned, row.get("worth", earned))
		loadout.save()
		# The server says how many. They are saved before any card is up.
		var sprockets := int(row.get("sprockets", 0))
		if sprockets > 0:
			_REWARDS.add_sprockets(sprockets)
		applied = true
		break
	if applied:
		_paid[key] = true


func _display_loadout(before: Variant, earned: Variant) -> ToonLoadout:
	var prior: Array = before if before is Array else []
	var gained: Array = earned if earned is Array else []
	@warning_ignore("shadowed_global_identifier")
	var exp: Array = []
	for track in ToonLoadout.TRACK_COUNT:
		exp.append(int(prior[track]) if track < prior.size() else 0)
	for track in ToonLoadout.TRACK_COUNT:
		var amount := int(gained[track]) if track < gained.size() else 0
		if amount > 0 and int(exp[track]) <= 0 and track != ToonLoadout.THROW and track != ToonLoadout.SQUIRT:
			exp[track] = 1
	var display := ToonLoadout.new()
	display._blank()
	display.apply_dict({"hp": 15, "max_hp": 15, "exp": exp})
	return display


func _exp_dict(value: Variant) -> Dictionary:
	var packed := {}
	var row: Array = value if value is Array else []
	for track in row.size():
		packed[track] = int(row[track])
	return packed


func _end_victory() -> void:
	# pose_action locks locomotion on the last victory frame. The tutorial
	# battle calls end_action when the reward closes. A street battle did not.
	for item in _fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var actor := _actor_for(int((item as Dictionary).get("id", 0)))
		if actor != null:
			actor.release_held_pose()


func _battle_actors() -> Array:
	var actors: Array = []
	for item in _fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var actor := _actor_for(int((item as Dictionary).get("id", 0)))
		if actor != null:
			actors.append(actor)
	return actors


func _pose_roster(fight: Dictionary, clip: String, elapsed: float) -> void:
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		if bool((item as Dictionary).get("running", false)):
			continue
		var actor := _actor_for(int((item as Dictionary).get("id", 0)))
		if actor == null:
			continue
		var length := actor.action_length(clip)
		var at := elapsed if length <= 0.0 else fposmod(elapsed, length)
		actor.pose_action(clip, at)


func battle_style(peer: int) -> ToonStyle:
	if peer == ToonNet.peer_id():
		var mine := ToonRoster.selected_style()
		return mine if mine != null else ToonStyle.new()
	var actor := _actor_for(peer)
	if actor != null:
		var raw: Variant = actor.get_meta("style", {})
		if raw is Dictionary:
			return ToonStyle.from_dict(raw)
	return ToonStyle.new()

func _push_preview(fight: Dictionary) -> void:
	if _menu == null or not _menu.visible:
		return
	var cogs: Array = fight.get("cogs", [])
	var choices: Array = fight.get("choices", [])
	var partners: Array = (fight.get("toons", []) as Array).map(func(row: Dictionary) -> int: return int(row.get("id", 0)))
	var here := get_tree().current_scene
	var indoors: bool = int(fight.get("building", 0)) != 0 or (here != null and _TRIPS.inside(here.scene_file_path))
	_menu.set_preview(cogs, choices, partners, indoors)
	for row: Dictionary in fight.get("toons", []):
		if int(row.get("id", 0)) == ToonNet.peer_id():
			_menu.tricks_done = row.get("tricks_done", [])


func _choice_for(peer: int) -> Dictionary:
	for item in _fight.get("choices", []):
		if item is Dictionary and int((item as Dictionary).get("id", -1)) == peer:
			return item
	return {}


func _my_choice(fight: Dictionary) -> Dictionary:
	var peer := ToonNet.peer_id()
	for item in fight.get("choices", []):
		if item is Dictionary and int((item as Dictionary).get("id", -1)) == peer:
			return item
	return {}


func _hold(active: bool) -> void:
	if _dying:
		return
	if active == _in_it:
		if not active:
			_release_remotes()
		return
	_in_it = active
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_battle", active)
		if toon.has_method("show_street_buttons"):
			toon.call("show_street_buttons", not active)
	if not active:
		_doodle_free()
		_end_victory()
		_cool = 2.0
		_sent_seq = -1
		_need_target = false
		_hud.hide_all()
		_reward_token += 1
		_stop_win()
		_reward.stop()
		_menu.cancel()
		_show_gen += 1
		if _gags != null:
			_gags.clear_traps()
		_release_cogs()
		_release_remotes()
		_restore_camera()
		_CAMERA.release()


func _release_cogs() -> void:
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return
	for child in suits.get_children():
		if child.has_method("hold_fight") and bool(child.get_meta("in_fight", false)):
			child.call("hold_fight", false, child.global_position, child.rotation.y)


func _release_remotes() -> void:
	var toon := _toon()
	if toon != null:
		toon.call("unpin_remotes")


func _clear_movie() -> void:
	if _attack_note != null:
		_drop_attack_name()
	_movie_seq = -1
	_fight = {}
	var movie := _gags as GagMovie
	if movie != null:
		movie.end_aim()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	_place_attack_name()

func _caption(parent: Node) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", ToonGui.font())
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_outline_color", Color(0.1, 0.2, 0.5))
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label


func _start_music() -> void:
	if _music != null:
		return
	# The boss score is already the fight theme. A second encounter track
	# on top of it plays the battle twice.
	if _boss_score() != null:
		return
	_place = _place_track(get_parent())
	if _place != null:
		_place.stop()
	_AHEAD.take(_battle_song(), true)
	var stream := ToonAudio.stream(_battle_song())
	if stream == null:
		return
	stream.set("loop", true)
	_music = ToonAudio.music_player()
	_music.name = "BattleMusic"
	_music.stream = stream
	_music.volume_db = linear_to_db(BATTLE_VOLUME)
	add_child(_music)
	_music.play()


func _battle_song() -> String:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path.begins_with(_HQ_SCENES):
		return _HQ_MUSIC
	return BATTLE_MUSIC


func _stop_music() -> void:
	if _music != null:
		_music.stop()
		_music.queue_free()
		_music = null
	if _place != null and is_instance_valid(_place) and _place.get_meta("boss_held", false) != true:
		_place.volume_db = linear_to_db(PLACE_VOLUME)
		_place.play()
	_place = null


func _boss_score() -> AudioStreamPlayer:
	var scene := get_tree().current_scene
	# Only the bosses' own rooms have one, and looking through a whole street takes a while.
	if scene == null or not scene.scene_file_path.begins_with(_HQ_SCENES):
		return null
	var named := scene.find_child("VpMusic", true, false) as AudioStreamPlayer
	if named != null:
		return named
	# CFO, CJ, and CEO share this player.
	return scene.find_child("CfoMusic", true, false) as AudioStreamPlayer


func _place_track(node: Node) -> AudioStreamPlayer:
	var current := node
	while current != null:
		for child in current.get_children():
			var player := child as AudioStreamPlayer
			if player != null and str(player.name).ends_with("Music") and player.name != "BattleMusic":
				return player
		current = current.get_parent()
	return null


## Where each Cog of this row is standing. Office and golf rooms are only built
## here, so the server cannot tell, and the Cogs would all set off from one spot.
func _row_spots(cog: Node) -> Array:
	var spots: Array = []
	if not cog.has_meta("piece"):
		return spots
	for other: Node in cog.get_parent().get_children():
		if other is Node3D and other.has_meta("do_id") and other.get_meta("piece", -1) == cog.get_meta("piece") and other.get_meta("cell", -1) == cog.get_meta("cell", -1):
			spots.append([int(other.get_meta("do_id")), (other as Node3D).global_position])
	return spots


## BattleBlocker.__handleToonEnter. Walking into the cell sphere starts that
## cell's battle. The sphere does not stop the toon.
## An Office counts its rows from nought in every room, so it says which room.
func touch_cell(cell: int, piece: int = -1) -> void:
	if not _TRIPS.kind_of(_street_slug()) in ["mint", "office", "course"]:
		return
	touch_row(cell, piece)
	if _cool > 0.0 or _ask_wait > 0.0 or _busy() or _too_sad():
		return
	var cog := _cell_cog(cell, piece)
	if cog == null:
		return
	var toon := _toon()
	if toon == null:
		return
	var hp: Vector2i = toon.call("battle_hp")
	_ask_wait = 1.2
	_touch_cog(cog, hp)


## handleBattleBlockerCollision. When the row is in its battle already, this is a bump into that.
func touch_row(cell: int, piece: int = -1) -> void:
	var suits := get_parent().get_node_or_null("StreetSuits")
	for item: Variant in _rows():
		for cog: Variant in (item as Dictionary).get("cogs", []):
			var body: Node = _cog_node(int((cog as Dictionary).get("id", 0)))
			if body != null and body.get_parent() == suits and int(body.get_meta("cell", -1)) == cell and (piece < 0 or int(body.get_meta("piece", -1)) == piece):
				_blocked[int((item as Dictionary).get("id", 0))] = Engine.get_process_frames()
				break


func _cell_cog(cell: int, piece: int = -1) -> Node:
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return null
	for child in suits.get_children():
		if int(child.get_meta("cell", -1)) != cell:
			continue
		if piece >= 0 and int(child.get_meta("piece", -1)) != piece:
			continue
		if not child.has_method("on_lane") or not bool(child.call("on_lane")):
			continue
		if bool(child.get_meta("office_hidden", false)):
			continue
		if bool(child.get_meta("in_fight", false)):
			continue
		return child
	return null


## DistributedSuit.enterWalk listens for the toon on the suit's own collision.
func _touched_cog(from: Vector3, here: Vector3) -> Node:
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return null
	var toon := _toon()
	if toon == null:
		return null
	# A jump does not leave the road. Only a toon standing on the curb is safe.
	var ground := Vector3(here.x, float(toon.call("battle_ground")), here.z)
	var tall := float(toon.call("battle_tall"))
	var best: Node = null
	var best_dist := INF
	for child in suits.get_children():
		if not child.has_method("can_meet") or not bool(child.call("can_meet")):
			continue
		if bool(child.get_meta("office_hidden", false)):
			continue
		if int(child.get_meta("do_id", 0)) == 0:
			continue
		if bool(child.get_meta("in_fight", false)):
			continue
		var cog := child as Node3D
		if cog == null:
			continue
		# A cog-building floor sits far above the street. The toon up there
		# must not start a fight with a suit on the sidewalk below.
		if absf(cog.global_position.y - here.y) > 8.0:
			continue
		# A Cog at a building's door is on the sidewalk itself, so it is met there.
		if not bool(child.call("off_road")) and _on_sidewalk(ground, cog.global_position.y):
			continue
		var dist := Vector2(cog.global_position.x - here.x, cog.global_position.z - here.z).length()
		if dist < best_dist and _TOUCH.touches(cog, from, here, tall):
			best = child
			best_dist = dist
	return best


func _battle_cogs() -> Array:
	var found: Array = []
	for item: Variant in _fight.get("cogs", []):
		var cog := _cog_node(int((item as Dictionary).get("id", 0)))
		if cog != null:
			found.append(cog)
	return found


func _cog_node(cog_id: int) -> Node:
	if cog_id == 0:
		return null
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits != null:
		for child in suits.get_children():
			if int(child.get_meta("do_id", 0)) == cog_id:
				return child
	# The Cogs a ToonTask brought along.
	var events := get_parent().get_node_or_null("TaskEvents")
	if events != null:
		var sent := events.call("cog_of", cog_id) as Node
		if sent != null:
			return sent
	var bosses := get_parent().get_node_or_null("BossSuits")
	if bosses != null:
		for child in bosses.get_children():
			if int(child.get_meta("do_id", 0)) == cog_id:
				return child
	var floors := get_parent().get_node_or_null("CogBuilding/FloorSuits")
	if floors == null:
		return null
	for child in floors.get_children():
		if int(child.get_meta("do_id", 0)) == cog_id:
			return child
	return null


func _busy() -> bool:
	var toon := _toon()
	if toon == null:
		return true
	return bool(toon.call("battle_busy"))


func _other_laff(fight: Dictionary) -> Array:
	var found: Array = []
	var me := ToonNet.peer_id()
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if int(toon.get("id", -1)) == me:
			continue
		if int(toon.get("hp", 1)) <= 0:
			continue
		found.append(int(toon.get("max_hp", 0)))
	return found


func _mine(fight: Dictionary) -> bool:
	return _has_toon(fight, ToonNet.peer_id())


func _has_toon(fight: Dictionary, peer: int) -> bool:
	for item in fight.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", -1)) == peer:
			return true
	return false


func _first_cog(fight: Dictionary) -> int:
	for item in fight.get("cogs", []):
		if item is Dictionary:
			return int((item as Dictionary).get("id", 0))
	return 0


func _center(rows: Array) -> Vector3:
	if rows.is_empty():
		return _vec(_fight.get("origin", []))
	var total := Vector3.ZERO
	var count := 0
	for item in rows:
		if not (item is Dictionary):
			continue
		total += _vec((item as Dictionary).get("slot", []))
		count += 1
	if count == 0:
		return _vec(_fight.get("origin", []))
	return total / float(count)


## BattleBase headings, which the server sends. Without one it faces the other side.
func _line_heading(row: Dictionary, spot: Vector3, look_at: Vector3) -> float:
	if row.has("h"):
		return float(row["h"])
	return _yaw(spot, look_at)


func _yaw(from: Vector3, to: Vector3) -> float:
	var flat := to - from
	flat.y = 0.0
	if flat.length_squared() < 0.0001:
		return 0.0
	flat = flat.normalized()
	return rad_to_deg(atan2(-flat.x, -flat.z))


func _ease(along: float) -> float:
	var t := clampf(along, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _lerp_heading(from_h: float, to_h: float, along: float) -> float:
	return rad_to_deg(lerp_angle(deg_to_rad(from_h), deg_to_rad(to_h), clampf(along, 0.0, 1.0)))


## Face the way they are walking, then settle onto the battle line.
func _turn_heading(from_h: float, travel_h: float, line_h: float, along: float) -> float:
	var t := clampf(along, 0.0, 1.0)
	if t <= 0.001:
		return from_h
	if t >= 0.999:
		return line_h
	if t < 0.7:
		return _lerp_heading(from_h, travel_h, _ease(t / 0.7))
	return _lerp_heading(travel_h, line_h, _ease((t - 0.7) / 0.3))


func _place_camera(camera: Camera3D, pos: Vector3, look: Vector3, fov: float, delta: float) -> void:
	_CAMERA.glide(camera, pos, look, fov, delta)


## DistributedBattleBase camera. The battle node faces the cogs. The menu
## view sits behind the toons; the face-off starts on the cog, then drops low.
func _aim_camera(fight: Dictionary, delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _saved_fov < 0.0:
		_saved_fov = camera.fov
		_saved_near = camera.near
	camera.near = _saved_near
	var basis := _battle_basis(fight)
	var origin: Vector3 = basis["origin"]
	var forward: Vector3 = basis["forward"]
	var right: Vector3 = basis["right"]
	var state := String(fight.get("state", ""))
	if _arriving(fight) and not String(fight.get("slug", "")).begins_with("boss_vp"):
		# camJoinPos and camJoinHpr. In the V.P.'s pit that is up in the ceiling.
		var above := origin - forward * _JOIN.CAMERA_BACK + Vector3.UP * _JOIN.CAMERA_UP
		_CAMERA.cut(camera, above, above + forward - Vector3.UP, _JOIN.CAMERA_FOV)
		return
	if state == "reserves":
		var hold := float(fight.get("reserve_hold", 0.0))
		var elapsed := _reserve_elapsed(fight, delta)
		var star := _SCENES.arriving(fight)
		if bool(fight.get("flying", false)):
			_aim_flight(camera, fight, star, elapsed, delta)
			return
		if bool(fight.get("growing", false)):
			_CAMERA.cut(camera, origin - forward * (15.0 - elapsed * 0.5) - right * 5.0 + Vector3.UP * 7.0, origin + forward * 5.0 + right * 1.0 + Vector3.UP * 5.6, 66.0)
			return
		if not star.is_empty() and elapsed < hold:
			var actor := _cog_node(int(star.get("id", 0))) as Node3D
			var face := actor.global_position + Vector3.UP * _cog_height(int(star.get("id", 0))) * 0.8 if actor != null else origin
			var shot := _SCENES.shot_at(star, elapsed, _vec(fight.get("out", [])) + Vector3(0.0, 0.0, 37.5), face)
			_CAMERA.cut(camera, shot[0], shot[1], shot[2])
			return
		# The elevator shot lasts through the open and the hold. The walk
		# back to the line uses the battle camera.
		if not bool(fight.get("wave", false)) and not fight.has("waves") and (int(fight.get("building", 0)) == 0 or elapsed < hold):
			var out := _vec(fight.get("out", []))
			# Far enough back to see all four Cogs in the car, heads and all.
			_place_camera(camera, out + Vector3(0.0, 4.2, 17.0), out + Vector3(0.0, 4.0, 0.0), 58.0, delta)
			return
		# Then the low shot from the first face-off, on the Cogs walking up.
		var coming := Vector3.ZERO
		var count := 0
		for item: Variant in fight.get("joining", []):
			var suit := _cog_node(int(item)) as Node3D
			if suit != null:
				coming += suit.global_position
				count += 1
		if count > 0:
			_place_camera(camera, origin - forward * 10.0 + Vector3.UP * 4.0, coming / float(count) + Vector3.UP * 2.0, 65.0, delta)
			return
	if state == "movie":
		var movie := _gags as GagMovie
		if movie != null and movie.has_aim():
			movie.aim_camera(camera, basis, delta)
			return
	if state == "reward":
		# Movie.show_reward frames the dancing toon from the side, behind the line.
		var actor := _actor_for(ToonNet.peer_id())
		@warning_ignore("confusable_local_declaration")
		var look := origin + Vector3.UP * 3.0
		if actor != null:
			look = actor.global_position + Vector3.UP * 3.0
		var side_sign := 1.0 if int(fight.get("id", 0)) % 2 == 0 else -1.0
		var reward_pos := look - forward * 10.0 + right * side_sign * 5.0
		_CAMERA.cut(camera, reward_pos, look, 80.0)
		return
	# The stock menu camera sits at height 16.5. In the V.P. pit that is
	# against the upper floor, so the lens is inside the ceiling. The battle
	# forward also points back at the toon, which parks that camera in the cogs.
	# Stand behind the toon and look at the cogs.
	if String(fight.get("slug", "")).begins_with("boss_vp"):
		var toon_pos := origin
		var actor := _actor_for(ToonNet.peer_id())
		if actor != null:
			toon_pos = actor.global_position
		var line_pos := _center(fight.get("cogs", []))
		var flat := line_pos - toon_pos
		flat.y = 0.0
		if flat.length_squared() < 0.25:
			flat = forward
		else:
			flat = flat.normalized()
		if state == "input":
			flat = line_pos - _center(fight.get("toons", []))
			flat.y = 0.0
			var shot := _shot_around_menu(camera, fight, origin, flat.normalized()) if flat.length_squared() > 0.25 else {}
			if not shot.is_empty():
				# The upper floor is right over the pit, whether anything can bump into it or not.
				camera.near = maxf(float(shot["clear"]), 0.05)
				_CAMERA.cut(camera, shot["pos"], shot["look"], shot["fov"])
				return
		var the_pos := toon_pos - flat * 9.0 + Vector3.UP * 4.2
		var focus := line_pos + Vector3.UP * 6.0
		_place_camera(camera, the_pos, focus, 58.0, delta)
		return
	var fov := 80.0
	var pos := origin - forward * 8.6 + Vector3.UP * 16.5
	var look := origin
	if state == "faceoff":
		var taunt_for := float(fight.get("taunt_for", 3.5))
		var lead := _cog_node(int(fight.get("taunt_cog", _lead_cog(fight))))
		var cog_pos := _center(fight.get("cogs", []))
		var host := _SCENES.opening(fight)
		if not host.is_empty() and _face_elapsed < taunt_for:
			_aim_scene(camera, fight, host, _face_elapsed)
			return
		var walker := _cog_node(int(host.get("id", 0))) as Node3D
		if walker != null:
			# One long look at him on his way from the desk to the line.
			var gone := _face_elapsed - taunt_for
			var room := _vec(fight.get("out", [])) + Vector3(0.0, 0.0, 37.5)
			_CAMERA.cut(camera, room + Vector3(-1.0 - gone * 0.7, 7.0 - gone * 0.15, 7.0 + gone * 0.6), walker.global_position + Vector3.UP * 5.4, 50.0 + gone)
			return
		if lead is Node3D and host.is_empty():
			cog_pos = (lead as Node3D).global_position
		if _face_elapsed < taunt_for:
			fov = 30.0
			var height := _cog_height(int(fight.get("taunt_cog", _lead_cog(fight))))
			var chest := maxf(height * 0.66, height - 1.8)
			var cam_h := chest
			var high := int(fight.get("cam_high", 0))
			if high == 1:
				cam_h = 1.0
			elif high == 2:
				cam_h = 11.0
			var side := float(fight.get("cam_side", 5.0))
			var back := -forward
			if String(fight.get("slug", "")).begins_with("boss_crd"):
				# A lever post stands in front of the tube. Shoot from the battle's
				# side, through the gap between the posts.
				back = Vector3(origin.x - cog_pos.x, 0.0, origin.z - cog_pos.z).normalized()
				if back == Vector3.ZERO:
					back = -forward
			pos = cog_pos + back * 16.0 + back.cross(Vector3.UP) * -side + Vector3.UP * cam_h
			# A Protobot's tall head carries its name and its line higher.
			if lead != null and lead.has_method("head_top"):
				height = maxf(height, float(lead.call("head_top")))
			look = cog_pos + Vector3.UP * height
		else:
			fov = 80.0
			pos = origin - forward * 10.0 + Vector3.UP * 4.0
			look = cog_pos
			# camPos (0, -6, 4) parented to the toon, then the default fov.
			# The shot rides behind them as they run out of the elevator.
			if int(fight.get("building", 0)) != 0:
				var runner := _actor_for(ToonNet.peer_id())
				if runner != null:
					var ahead := runner.global_transform.basis.y
					ahead.y = 0.0
					if ahead.length_squared() > 0.0001:
						ahead = ahead.normalized()
						pos = runner.global_position - ahead * 6.0 + Vector3.UP * 4.0
						look = runner.global_position + ahead * 4.0 + Vector3.UP * 4.0
						fov = 52.0
	elif state == "input":
		var view := _shot_around_menu(camera, fight, origin, forward)
		if view.is_empty():
			view = _heads_in_view(camera, fight, pos, forward, 65.0)
		pos = view.get("pos", pos)
		look = view["look"]
		fov = view["fov"]
		if float(view.get("near", 0.0)) > 0.0:
			camera.near = float(view["near"])
		var walker := _lone_walker(fight)
		if walker != null:
			# The low shot stays on the Cog, and rises to the usual view as it gets here.
			var row: Dictionary = (fight["cogs"] as Array)[0]
			var gap := walker.global_position - _vec(row.get("slot", []))
			var far := smoothstep(_WALKER_NEAR, _WALKER_FAR, Vector2(gap.x, gap.z).length())
			if far > 0.0:
				camera.near = _saved_near
			pos = pos.lerp(origin - forward * 10.0 + Vector3.UP * 4.0, far)
			look = look.lerp(walker.global_position + Vector3.UP * _cog_height(int(row.get("id", 0))) * 0.6, far)
	_place_camera(camera, pos, look, fov, delta)


## One moment of a mini-boss's scene.
func _aim_scene(camera: Camera3D, fight: Dictionary, star: Dictionary, elapsed: float) -> void:
	var room := _vec(fight.get("out", [])) + Vector3(0.0, 0.0, 37.5)
	var actor := _cog_node(int(star.get("id", 0))) as Node3D
	var face := actor.global_position + Vector3.UP * _cog_height(int(star.get("id", 0))) * 0.9 if actor != null else room
	var shot := _SCENES.shot_at(star, elapsed, room, face)
	_CAMERA.cut(camera, shot[0], shot[1], shot[2])


## The Critic's scene first, when he has one, and then the Cogs on their way over from the seats.
func _aim_flight(camera: Camera3D, fight: Dictionary, star: Dictionary, elapsed: float, delta: float) -> void:
	var opens := float(fight.get("flight_at", 0.0))
	if not star.is_empty() and elapsed < opens:
		_aim_scene(camera, fight, star, elapsed)
		return
	var room := _vec(fight.get("out", [])) + Vector3(0.0, 0.0, 37.5)
	var middle := Vector3.ZERO
	var seats := Vector3.ZERO
	var spots: Array[Vector3] = []
	for row: Dictionary in fight.get("cogs", []):
		var suit := _cog_node(int(row.get("id", 0))) as Node3D
		if suit != null and row.has("seat") and _is_joining(fight, int(row.get("id", 0))):
			middle += suit.global_position
			spots.append(_vec(row.get("from", [])))
			seats += spots[-1]
	if spots.is_empty():
		return
	middle /= float(spots.size())
	seats /= float(spots.size())
	var spread := 0.0
	for spot in spots:
		spread = maxf(spread, spot.distance_to(seats))
	# Close by while they get up, and then it backs away to the line as they fly past.
	# For the rows further back it looks down over the heads in front.
	var high := lerpf(5.2, 10.0, clampf((seats.y - room.y) / 2.0, 0.0, 1.0))
	var near := seats + Vector3(-14.5 - spread * 1.3, high, lerpf(7.5, 3.0, clampf((seats.y - room.y) / 2.0, 0.0, 1.0)) + spread * 0.3)
	# The last seats are close to the wall.
	near.z = minf(near.z, room.z + 29.0)
	var away := smoothstep(StreetCog.SPRINGS + 0.2, StreetCog.ACROSS - 1.2, elapsed - opens)
	var spot_now := near.lerp(room + Vector3(-11.0, 6.0, 13.0), away)
	_CAMERA.cut(camera, spot_now, middle + Vector3.UP * lerpf(3.8, 4.6, away), lerpf(54.0, 58.0, away))


## As much from top to bottom as on a 4 by 3 screen, and turned up until the tallest Cog in the
## line has its whole head in view.
func _heads_in_view(camera: Camera3D, fight: Dictionary, pos: Vector3, forward: Vector3, fov: float) -> Dictionary:
	var tall := tan(deg_to_rad(fov) * 0.5) / _OLD_ASPECT
	var wide := fov
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		var aspect := maxf(get_viewport().get_visible_rect().size.aspect(), 0.1)
		wide = rad_to_deg(atan(maxf(tall * aspect, tan(deg_to_rad(fov) * 0.5)))) * 2.0
		tall = tan(deg_to_rad(wide) * 0.5) / aspect
	var ground := _vec(fight.get("origin", [])).y
	var ahead := (_vec(fight.get("origin", [])) - pos).dot(forward)
	var down := atan2(pos.y - ground, ahead)
	for item: Variant in fight.get("cogs", []):
		var suit: Dictionary = item
		if int(suit.get("hp", 0)) <= 0:
			continue
		var slot := _vec(suit.get("slot", []))
		var low := atan2(pos.y - slot.y - _head_height(int(suit.get("id", 0))), maxf((slot - pos).dot(forward), 1.0))
		down = minf(down, low + atan(tall * _HEAD_LINE))
	return {"look": pos + forward * ahead + Vector3.DOWN * tan(maxf(down, 0.1)) * ahead, "fov": wide}


## The very top of a Cog, with a tall head or a hat.
func _head_height(cog_id: int) -> float:
	var height := _cog_height(cog_id)
	var cog := _cog_node(cog_id)
	if cog != null and cog.has_method("head_top"):
		height = maxf(height, float(cog.call("head_top")))
	return height


## The only Cog in the battle, while it is still on its way to the line.
func _lone_walker(fight: Dictionary) -> Node3D:
	var cogs: Array = fight.get("cogs", [])
	if cogs.size() != 1 or bool((cogs[0] as Dictionary).get("lured", false)):
		return null
	var cog := _cog_node(int((cogs[0] as Dictionary).get("id", 0))) as Node3D
	if cog == null:
		return null
	var gap := cog.global_position - _vec((cogs[0] as Dictionary).get("slot", []))
	return cog if Vector2(gap.x, gap.z).length() > _WALKER_NEAR else null


func _restore_camera() -> void:
	if _saved_fov < 0.0:
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		camera.fov = _saved_fov
		camera.near = _saved_near
	_saved_fov = -1.0


func _battle_basis(fight: Dictionary) -> Dictionary:
	var origin := _vec(fight.get("origin", []))
	var yaw := float(fight.get("yaw", 180.0))
	var forward := _battle_forward(yaw)
	if origin == Vector3.ZERO:
		var suits := _center(fight.get("cogs", []))
		var toons := _center(fight.get("toons", []))
		forward = suits - toons
		forward.y = 0.0
		if forward.length_squared() < 0.04:
			forward = Vector3(0.0, 0.0, 1.0)
		else:
			forward = forward.normalized()
		origin = (suits + toons) * 0.5
	var right := Vector3.UP.cross(forward)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	return {"origin": origin, "forward": forward, "right": right}


func _boss_card_waits(slug: String) -> bool:
	return slug.begins_with("boss_vp") or slug.begins_with("boss_cj") or slug.begins_with("boss_ceo") or slug.begins_with("boss_crd")


## The C.R.D.'s Cogs curve in behind the line, so they do not walk through it.
func _walk_spot(fight: Dictionary, start: Vector3, slot: Vector3, along: float) -> Vector3:
	if not String(fight.get("slug", "")).begins_with("boss_crd"):
		return start.lerp(slot, along)
	var behind: Vector3 = slot + (_battle_basis(fight)["forward"] as Vector3) * 12.0
	return start.lerp(behind, along).lerp(behind.lerp(slot, along), along)


func _walk_yaw(fight: Dictionary, start: Vector3, slot: Vector3, along: float) -> float:
	if not String(fight.get("slug", "")).begins_with("boss_crd"):
		return _yaw(start, slot)
	var at := clampf(along, 0.0, 0.98)
	return _yaw(_walk_spot(fight, start, slot, at), _walk_spot(fight, start, slot, at + 0.02))


func _walk_cog_vp_reserve(fight: Dictionary, suit: Dictionary, cog: Node, toon_center: Vector3) -> void:
	# "left" only changes twice a second. This is the time in between as well.
	var elapsed := _reserve_elapsed(fight, get_process_delta_time())
	var start := _vec(suit.get("from", suit.get("slot", [])))
	var slot := _vec(suit.get("queue", suit.get("slot", [])))
	var travel := Vector2(slot.x - start.x, slot.z - start.z).length()
	var walk := maxf(travel / SUIT_SPEED, 0.1)
	var index := maxf(float(_join_index(fight, int(suit.get("id", 0)))), 0.0)
	if String(fight.get("slug", "")).begins_with("boss_crd"):
		index = float(suit.get("spawn_delay", index))
	var along := 0.0
	if elapsed > index:
		along = 1.0 if walk < 0.05 else clampf((elapsed - index) / walk, 0.0, 1.0)
	var spot := _walk_spot(fight, start, slot, _ease(along))
	var from_h := float(suit["from_h"]) if suit.has("from_h") else _yaw(start, toon_center)
	var facing := _turn_heading(from_h, _walk_yaw(fight, start, slot, _ease(along)), _line_heading(suit, slot, toon_center), along)
	if cog is Node3D and not bool(fight.get("wave", false)):
		var emerge := 3.8 / maxf(float(suit.get("height", 4.0)), 0.5)
		# Full size a second and a half after setting off, or on arriving.
		var grow := 1.0 if along >= 1.0 else minf(along * walk / 1.5, 1.0)
		(cog as Node3D).scale = Vector3.ONE * StreetCog.full_size(suit) * lerpf(emerge, 1.0, _ease(grow))
	cog.call("hold_fight", true, spot, deg_to_rad(facing))
	if cog.has_method("march"):
		cog.call("march", along > 0.001 and along < 1.0)


func _vp_cog_doors(fight: Dictionary, open: bool) -> void:
	var token := "%s:%s" % [String(fight.get("slug", "")), "open" if open else "shut"]
	if _vp_door_token == token:
		return
	_vp_door_token = token
	var host := get_parent()
	if host == null:
		return
	var boss := host.get_node_or_null("DeptBoss")
	if boss == null:
		return
	var show := boss.get_node_or_null("VpShow")
	if show == null:
		return
	var rear := String(fight.get("slug", "")).ends_with("_b")
	if open:
		if show.has_method("open_cog_doors"):
			show.call("open_cog_doors", rear)
	elif show.has_method("close_cog_doors"):
		show.call("close_cog_doors")


func _battle_forward(heading: float) -> Vector3:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	return upright * Vector3(0, 1, 0)


func _lead_cog(fight: Dictionary) -> int:
	var rows: Array = fight.get("cogs", [])
	if rows.is_empty() or not (rows[0] is Dictionary):
		return 0
	return int((rows[0] as Dictionary).get("id", 0))


func _cog_height(cog_id: int) -> float:
	var cog := _cog_node(cog_id)
	if cog == null:
		return 4.0
	return maxf(float(cog.get("height")), 1.0)


func _vec(value: Variant) -> Vector3:
	if value is Array:
		var row: Array = value
		if row.size() >= 3:
			return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return Vector3.ZERO


var _lane: Array[Vector3] = []
var _verge_at := Vector3.INF
var _on_verge := false

## Street curbs rise 0.5. Suit points sit on the road. Feet on the sidewalk
## are that step higher, and a fight does not start from there.
func _on_sidewalk(here: Vector3, street_y: float) -> bool:
	# Facilities have ramps, decks and crates, and no curb.
	if _factory_street() or _TRIPS.is_slug(_street_slug()):
		return false
	if here.y > street_y + 0.35:
		return true
	if not _SAFE.FLAT.has(_street_slug()):
		return false
	# No curb here: off the road counts instead. Asked for every Cog, so it is kept.
	if _lane.is_empty():
		_lane = _SAFE.lane_of(get_parent())
	if here != _verge_at:
		_verge_at = here
		_on_verge = _SAFE.on_verge(here, _lane)
	return _on_verge


func _point() -> Vector3:
	var toon := _toon()
	if toon == null:
		return Vector3.ZERO
	return toon.call("battle_point")


## The suit parts for beating a whole facility.
func _note_parts(zone: int, fight: Dictionary) -> void:
	var tasks := ToonTasks.live()
	if not DisguisePage.grant_parts(zone).is_empty() and tasks != null:
		tasks.note_part(zone, _other_laff(fight))


func _battle_hood() -> int:
	var scene := get_parent()
	if scene == null:
		return 0
	if scene.scene_file_path.get_file() == "cashbot_mint.tscn":
		var which := int(_fight.get("mint", 0))
		if which == 0:
			which = _MINT_RIDE.mint_id
		return which
	return _TITLES.zone_of(scene.scene_file_path)


func _street_district() -> int:
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return ToonNet.district_id()
	return int(suits.get("district_id"))


func _street_slug() -> String:
	var suits := get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return ""
	return str(suits.get("street_slug"))


func _factory_street() -> bool:
	var slug := _street_slug()
	return slug == "sellbot_factory" or slug.begins_with("sellbot_factory:")


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")
