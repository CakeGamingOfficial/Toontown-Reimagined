class_name BattleMenu
extends Control

## InventoryNew.battleActivateButtons. Track names sit on a dark bar.
## Clicking a name opens the gag levels that track has unlocked. Those
## icons stack above the name, or run in a row when Battle Gag Menu is
## set to Horizontal. Pass skips the attack. Fire stays grey until the
## toon has a pink slip.

signal picked(track: int, level: int)
signal drafted(track: int, level: int)
## The button for the Rally skill. It takes no turn, so the menu stays up.
signal rallied

const _MENU := preload("res://assets/gui/battle/BATTLE_Menu.png")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _MATH := preload("res://scenes/battle/street_fights.gd")
const _SKILLS := preload("res://scenes/know_how/battle_skills.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _TRAY := preload("res://scenes/battle/gag_tray.gd")
const _BOOST_MEDALS := preload("res://scenes/quests/boost_medals.gd")
const _SOS_PAGE := preload("res://scenes/battle/battle_sos.gd")
const _ROW := preload("res://assets/gui/tutorial/InventoryRow.png")
const _UP := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _DN := preload("res://assets/gui/rules/InventoryButtonDown.png")
const _OVER := preload("res://assets/gui/rules/InventoryButtonRollover.png")
const _FLAT := preload("res://assets/gui/tutorial/InventoryButtonFlat.png")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _CANCEL_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _CANCEL_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _CANCEL_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
const _ICONS: Array[Texture2D] = [
	preload("res://assets/gui/tutorial/gags/inventory_feather.png"),
	preload("res://assets/gui/tutorial/gags/inventory_megaphone.png"),
	preload("res://assets/gui/tutorial/gags/inventory_lipstick.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bamboo_cane.png"),
	preload("res://assets/gui/tutorial/gags/inventory_pixiedust.png"),
	preload("res://assets/gui/tutorial/gags/inventory_juggling_cubes.png"),
	preload("res://assets/gui/tutorial/gags/inventory_ladder.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bannana_peel.png"),
	preload("res://assets/gui/tutorial/gags/inventory_rake.png"),
	preload("res://assets/gui/tutorial/gags/inventory_marbles.png"),
	preload("res://assets/gui/tutorial/gags/inventory_quicksand_icon.png"),
	preload("res://assets/gui/tutorial/gags/inventory_trapdoor.png"),
	preload("res://assets/gui/tutorial/gags/inventory_tnt.png"),
	preload("res://assets/gui/tutorial/gags/inventory_traintracks.png"),
	preload("res://assets/gui/tutorial/gags/inventory_1dollarbill.png"),
	preload("res://assets/gui/tutorial/gags/inventory_small_magnet.png"),
	preload("res://assets/gui/tutorial/gags/inventory_5dollarbill.png"),
	preload("res://assets/gui/tutorial/gags/inventory_big_magnet.png"),
	preload("res://assets/gui/tutorial/gags/inventory_10dollarbill.png"),
	preload("res://assets/gui/tutorial/gags/inventory_hypno_goggles.png"),
	preload("res://assets/gui/tutorial/gags/inventory_screen.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bikehorn.png"),
	preload("res://assets/gui/tutorial/gags/inventory_whistle.png"),
	preload("res://assets/gui/tutorial/gags/inventory_bugle.png"),
	preload("res://assets/gui/tutorial/gags/inventory_aoogah.png"),
	preload("res://assets/gui/tutorial/gags/inventory_elephant.png"),
	preload("res://assets/gui/tutorial/gags/inventory_fog_horn.png"),
	preload("res://assets/gui/tutorial/gags/inventory_opera_singer.png"),
	preload("res://assets/gui/tutorial/gags/inventory_tart.png"),
	preload("res://assets/gui/tutorial/gags/inventory_fruit_pie_slice.png"),
	preload("res://assets/gui/tutorial/gags/inventory_cream_pie_slice.png"),
	preload("res://assets/gui/tutorial/gags/inventory_fruitpie.png"),
	preload("res://assets/gui/tutorial/gags/inventory_creampie.png"),
	preload("res://assets/gui/tutorial/gags/inventory_cake.png"),
	preload("res://assets/gui/tutorial/gags/inventory_wedding.png"),
	preload("res://assets/gui/tutorial/gags/inventory_squirt_flower.png"),
	preload("res://assets/gui/tutorial/gags/inventory_glass_of_water.png"),
	preload("res://assets/gui/tutorial/gags/inventory_water_gun.png"),
	preload("res://assets/gui/tutorial/gags/inventory_seltzer_bottle.png"),
	preload("res://assets/gui/tutorial/gags/inventory_firehose.png"),
	preload("res://assets/gui/tutorial/gags/inventory_storm_cloud.png"),
	preload("res://assets/gui/tutorial/gags/inventory_geyser.png"),
	preload("res://assets/gui/tutorial/gags/inventory_flower_pot.png"),
	preload("res://assets/gui/tutorial/gags/inventory_sandbag.png"),
	preload("res://assets/gui/tutorial/gags/inventory_anvil.png"),
	preload("res://assets/gui/tutorial/gags/inventory_weight.png"),
	preload("res://assets/gui/tutorial/gags/inventory_safe_box.png"),
	preload("res://assets/gui/tutorial/gags/inventory_piano.png"),
	preload("res://assets/gui/tutorial/gags/inventory_ship.png"),
]
const _PRESSABLE := Color(0, 0.6, 1, 1)
## InventoryNew.NoncreditPressableImageColor and its prop bonus twin: the gag works, but it is too
## high a level to earn experience from these Cogs.
const _NO_GAIN := Color(0.3, 0.6, 0.6, 1.0)
const _NO_GAIN_BONUS := Color(0.6, 0.6, 0.3, 1.0)
## The picture on such a gag is duller too.
const NO_GAIN_ICON := Color(0.72, 0.78, 0.8, 0.8)
const _UNPRESSABLE := Color(0.3, 0.3, 0.3, 0.8)
## Cream faces on the blue bar. The old cyan tint disappeared into that bar.
const _COMMAND := Color(1.0, 0.96, 0.78, 1.0)
const _COMMAND_OFF := Color(0.72, 0.74, 0.78, 1.0)
const _COMMAND_INK := Color(0.04, 0.1, 0.28, 1.0)

## Which of the three battle screens is built right now. See ui_settings.gd.
var _look := -1
var _tray: _TRAY
## Every boost that counts in this fight.
var boosts: _BOOST_MEDALS
## They are on the card itself, where the facts about a gag go.
var _boosts_inside := false
## Classic steps out of the way while its arrows ask for a target.
var chooser: BattleHud
var _loadout: ToonLoadout
var _waiting := false
var _built := false
var _tutorial := false
var _building := false
var _runnable := true
var _run_dialog: Control
## The street prop's track. InventoryNew paints those buttons orange and flashes them.
var _bonus_track := -1
## How tall the count on a gag is. An organic gag or the prop's track has a larger one.
var _count_px := 11
const _PROP_BONUS := Color(1.0, 0.6, 0.0, 1.0)
## The track the Office Clerk stamped. Nobody can use it this round.
var denied := -1
## How many other Toons are in the battle. Toon-Up is for them, so it is gray when there are none.
var others := -1:
	set(count):
		if others == count:
			return
		others = count
		if is_inside_tree() and _waiting:
			_layout()
var _denied_marks: Array[TextureRect] = []
## The tracks The Lockout has a padlock on, each with the track that opens it.
var locks: Dictionary[int, int] = {}
var _lock_marks: Dictionary[int, _LOCK_MARK] = {}
const _LOCK_MARK := preload("res://scenes/battle/lock_mark.gd")
## The track the Metronome remembers from this Toon. It does half damage to him.
var heard := -1
## Who it is that knows about that track, for the words beside it.
var heard_by := "The Metronome remembers this track."
## The tracks that the Wet Blanket has soaked. They do half damage to every Cog.
var soaked: Array = []
const _HEARD_TINT := Color(0.78, 0.62, 0.95, 1.0)
const _DENIED := preload("res://assets/cogs/props/denied_stamp.png")
const _DENIED_TINT := Color(0.5, 0.42, 0.42, 1.0)
var _menu: TextureRect
var _prompt: TextureRect
var _prompt_text: Label
var _rows: Array[TextureRect] = []
var _names: Array[Label] = []
var _bars: Array[ColorRect] = []
var _fills: Array[ColorRect] = []
var coming: Array[Vector2i] = []
var _skills: Array[Label] = []
var _xp_hits: Array[Control] = []
var _slots: Array[TextureButton] = []
var _icons: Array[TextureRect] = []
var _counts: Array[Label] = []
var _total: Label
var _info_rect := Rect2()
var _detail_icon: TextureRect
var _detail_name: Label
var _detail_amount: Label
var _detail_data: Label
var _detail_credit: Label
var _run: TextureButton
var _sos: TextureButton
var _fire: TextureButton
var _sos_page: _SOS_PAGE
var _pass: TextureButton
var _dock: ColorRect
var _track_picks: Array[TextureButton] = []
var _track_icons: Array[TextureRect] = []
var _track_faces: Array[ColorRect] = []
var _popped: Array[bool] = []
var _credit := 1.0
var _credit_level := -1
var _no_credit := false
## A group can hold a gag, look at the other toons, and lock it in.
var hold_choices := false
var _draft := Vector2i(-99, -1)
var _lock: TextureButton
var _rally: TextureButton
## Whether this Toon can call a Rally, and whether one is on for this round.
var _rally_ready := false
var _rally_on := false
var _lock_ready := false
var _preview_cogs: Array = []
## How often the Toon's doodle has done each trick in this battle.
var tricks_done: Array = []
## False in the tutorial, where there is nobody to call yet.
var _can_shout := false
var _preview_choices: Array = []
var _hover := Vector2i(-1, -1)


func setup(loadout: ToonLoadout, tutorial := false, building := false, credit := 1.0, credit_level := -1, bonus_track := -1, runnable := true) -> void:
	_loadout = loadout
	_credit = credit
	_credit_level = credit_level
	_bonus_track = bonus_track
	_tutorial = tutorial
	# InventoryNew.battleActivateButtons hides Run when bldg == 1.
	# Street battles are the only runable fights. Factories, mints, offices,
	# courses, and the tutorial flunky are not.
	_building = building
	_runnable = runnable and not tutorial
	# Each street round calls this again. Building twice stacks a new menu
	# card over the gag buttons, so the inventory looks empty.
	if _built and _look != _UI.battle_look():
		_clear()
	if not _built:
		_built = true
		_look = _UI.battle_look()
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_build()
		var view := get_viewport()
		if view != null and not view.size_changed.is_connected(_layout):
			view.size_changed.connect(_layout)
	_layout()


## Where the gags are on the screen. In the two looks with a card that is the card, and in the others
## all of the bottom, up to the highest that an open row of gags comes.
func area() -> Rect2:
	var all := get_global_transform_with_canvas()
	if is_card():
		return all * (Rect2(_menu.position, _menu.size) if _tray == null else _tray.card())
	var view := _view()
	var top := _dock.position.y - 46.0 if _tray == null else _tray.ceiling()
	return all * Rect2(0.0, top, view.x, maxf(view.y - top, 0.0))


func is_card() -> bool:
	return _look == _UI.LOOK_CLASSIC or _look == _UI.LOOK_NEW_CLASSIC


func is_built() -> bool:
	return _built and _look == _UI.battle_look()


## The battle screen was changed in the book, so its pieces are made again.
func _clear() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	for list: Array in [_rows, _names, _bars, _fills, _skills, _xp_hits, _slots, _icons, _counts, _track_picks, _track_icons, _track_faces, _popped, _denied_marks]:
		list.clear()
	_lock_marks.clear()
	_run_dialog = null
	_tray = null
	_built = false


func _process(_delta: float) -> void:
	if _look == _UI.LOOK_CLASSIC or _look == _UI.LOOK_NEW_CLASSIC:
		var aside := chooser != null and chooser.choosing() and not _lock_ready
		position.x = -4.0 * get_viewport().get_visible_rect().size.x if aside else 0.0
	if not visible or _bonus_track < 0 or _tray != null:
		return
	# InventoryNew flashes the prop-bonus buttons between dim and full.
	var wave := 0.15 + 0.85 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005))
	for track in ToonLoadout.TRACK_COUNT:
		if track != _bonus_track:
			continue
		for level in ToonLoadout.LEVEL_COUNT:
			var index := track * ToonLoadout.LEVEL_COUNT + level
			if index >= _slots.size() or _slots[index].disabled or not _slots[index].visible:
				continue
			var full := _NO_GAIN_BONUS if no_gain(level) else _PROP_BONUS
			_slots[index].modulate = Color(full.r * wave, full.g * wave, full.b * wave, 1.0)


## The pouch changed while the board was open.
func recount() -> void:
	_layout()


func choose() -> Vector2i:
	_waiting = true
	_draft = Vector2i(-99, -1)
	arm_lock(false)
	for track in _popped.size():
		_popped[track] = false
	_show_total()
	_layout()
	visible = true
	# Only the gag buttons take clicks. A full-screen catch would sit above
	# SpeedChat++ and the toon could not open it during the round.
	mouse_filter = MOUSE_FILTER_IGNORE
	# SpeedChat++ draws its window and phrase list at 20–50. The buttons stay
	# in front of that list. Empty space still falls through to the chat.
	z_index = 60
	var parent := get_parent()
	if parent != null:
		parent.move_child(self, parent.get_child_count() - 1)
	var result: Array = await picked
	_waiting = false
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	return Vector2i(int(result[0]), int(result[1]))


## The round left gag selection. Keep the pick waiting, but take the panel down
## so it is not sitting on the movie.
func tuck() -> void:
	_close_run()
	visible = false
	z_index = 2
	mouse_filter = MOUSE_FILTER_IGNORE


## The round ended while the inventory was still up. -3 is not a gag and not a pass.
func cancel() -> void:
	_close_run()
	if not _waiting:
		return
	_waiting = false
	visible = false
	z_index = 2
	mouse_filter = MOUSE_FILTER_IGNORE
	picked.emit(-3, -1)


static func icon_for(track: int, level: int) -> Texture2D:
	var index := track * ToonLoadout.LEVEL_COUNT + level
	if index < 0 or index >= _ICONS.size():
		return null
	return _ICONS[index]


func _build() -> void:
	_dock = ColorRect.new()
	# Track names and experience. Gag icons open above this strip.
	_dock.color = Color(0.12, 0.12, 0.14, 0.94)
	_dock.mouse_filter = MOUSE_FILTER_IGNORE
	_dock.z_index = -1
	add_child(_dock)
	_menu = _image(_MENU)
	_menu.visible = false
	for track in ToonLoadout.TRACK_COUNT:
		var row := _image(_ROW)
		row.modulate = ToonLoadout.TRACK_COLORS[track]
		_rows.append(row)
		var the_name := _label()
		the_name.text = ToonLoadout.TRACK_NAMES[track]
		the_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		add_child(the_name)
		_names.append(the_name)
		var bar := ColorRect.new()
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.color = ToonLoadout.TRACK_COLORS[track] * Color(0.6, 0.6, 0.6, 1)
		add_child(bar)
		_bars.append(bar)
		var fill := ColorRect.new()
		fill.mouse_filter = MOUSE_FILTER_IGNORE
		fill.color = ToonLoadout.TRACK_COLORS[track] * Color(0.9, 0.9, 0.9, 1)
		add_child(fill)
		_fills.append(fill)
		var skill := _label()
		skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		skill.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(skill)
		_skills.append(skill)
		var hit := Control.new()
		hit.mouse_filter = MOUSE_FILTER_STOP
		hit.mouse_entered.connect(_show_xp.bind(track))
		hit.mouse_exited.connect(_show_total)
		add_child(hit)
		_xp_hits.append(hit)
		var pick := _gag_button()
		pick.texture_normal = null
		pick.texture_hover = null
		pick.texture_pressed = null
		pick.texture_disabled = null
		pick.pressed.connect(_select_track.bind(track))
		add_child(pick)
		_track_picks.append(pick)
		_popped.append(false)
		var face := ColorRect.new()
		face.mouse_filter = MOUSE_FILTER_IGNORE
		face.color = Color(0.16, 0.16, 0.18, 1)
		pick.add_child(face)
		_track_faces.append(face)
		var mark := TextureRect.new()
		mark.texture = _ICONS[track * ToonLoadout.LEVEL_COUNT]
		mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		pick.add_child(mark)
		_track_icons.append(mark)
		for level in ToonLoadout.LEVEL_COUNT:
			var slot := _gag_button()
			slot.pressed.connect(_hold_gag.bind(track, level))
			slot.mouse_entered.connect(_show_detail.bind(track, level))
			slot.mouse_exited.connect(_show_total)
			add_child(slot)
			_slots.append(slot)
			var icon := TextureRect.new()
			icon.texture = _ICONS[track * ToonLoadout.LEVEL_COUNT + level]
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(icon)
			_icons.append(icon)
			var count := _label()
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			add_child(count)
			_counts.append(count)
	_total = _label()
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_total)
	# showDetail puts the gag picture in the blue plate, under the name.
	_detail_icon = _image(_ICONS[0])
	_detail_icon.visible = false
	_detail_name = _label()
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_detail_name)
	_detail_amount = _label()
	_detail_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_detail_amount)
	_detail_data = _label()
	add_child(_detail_data)
	_detail_credit = _label()
	add_child(_detail_credit)
	_prompt = _image(_DIALOG)
	_prompt_text = _label()
	_prompt_text.text = "Click a\ngag to\nattack"
	_prompt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_prompt_text)
	# loadBattleFrame places these on the four wells at the lower right.
	_fire = _command("FIRE", _COMMAND_OFF)
	_fire.disabled = true
	_pass = _command("PASS", _COMMAND)
	_pass.pressed.connect(_pass_turn)
	_run = _command("RUN", _COMMAND)
	_run.pressed.connect(_run_away)
	_sos = _command("SOS", _COMMAND)
	_sos.pressed.connect(_open_sos)
	_fire.pressed.connect(_use_fire)
	_lock = _command("LOCK", _COMMAND)
	_lock.visible = false
	_lock.pressed.connect(_commit_draft)
	_rally = _command("RALLY!", Color(1.0, 0.72, 0.84))
	_rally.visible = false
	_rally.tooltip_text = "Everyone's gags are %d%% more likely to hit this round.\nOnce a battle, and you still get to pick a gag." % _SKILLS.RALLY_HIT
	_rally.pressed.connect(rallied.emit)
	if _UI.painted_look():
		for button: TextureButton in _slots + [_fire, _pass, _run, _sos, _lock, _rally]:
			button.texture_normal = null
			button.texture_hover = null
			button.texture_pressed = null
			button.texture_disabled = null
		_tray = _TRAY.new()
		_tray.name = "GagTray"
		_tray.menu = self
		_tray.page = _look == _UI.LOOK_NEW_CLASSIC
		_tray.mouse_filter = MOUSE_FILTER_IGNORE
		_tray.z_index = 2
		add_child(_tray)
	boosts = _BOOST_MEDALS.new()
	boosts.z_index = 4
	add_child(boosts)
	_sos_page = _SOS_PAGE.new()
	_sos_page.z_index = 5
	_sos_page.called.connect(_use_sos)
	_sos_page.trick_picked.connect(_use_doodle)
	_sos_page.prototype_picked.connect(_use_prototype)
	_sos_page.friend_called.connect(_use_friend)
	add_child(_sos_page)


## Handheld Mode draws the whole menu larger, so it is laid out in a smaller view.
## Words above the gags have to end over this line.
func roof() -> float:
	return _tray.roof() * scale.y if _tray != null and not _tray.page and is_visible_in_tree() else INF


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size / scale.y


func _layout() -> void:
	if _look == _UI.LOOK_CLASSIC:
		_layout_classic()
		return
	var big := _UI.size_up()
	scale = Vector2(big, big)
	var view := _view()
	if view.y < 2.0:
		return
	_menu.visible = false
	for track in ToonLoadout.TRACK_COUNT:
		_rows[track].visible = false
		if track < _track_icons.size():
			_track_icons[track].visible = false
	for index in _slots.size():
		_slots[index].visible = false
		_icons[index].visible = false
		_counts[index].visible = false
	_hide_marks()
	_run.visible = _runnable and not _building
	if _tray != null:
		_layout_new()
		return
	var margin := 12.0
	var well := clampf(view.y * big * 0.068, 46.0, 68.0)
	var gap := 6.0
	var open_tracks: Array[int] = []
	for track in ToonLoadout.TRACK_COUNT:
		if _loadout != null and _loadout.track_open(track):
			open_tracks.append(track)
	_run.visible = _runnable and not _building
	var command := clampf(well * 0.86, 44.0, 62.0)
	var commands: Array[TextureButton] = []
	commands.append(_fire)
	commands.append(_pass)
	commands.append(_sos)
	if _run.visible:
		commands.append(_run)
	var stack_h := float(commands.size()) * command + float(maxi(commands.size() - 1, 0)) * gap
	var stack_x := view.x - margin - command
	var stack_y := view.y - margin - stack_h
	var lane_right := stack_x - 16.0
	if not _tutorial:
		var aside := _UI.shift("battle_buttons", Rect2(stack_x - command - gap, stack_y, command * 2.0 + gap, stack_h), view)
		stack_x += aside.x
		stack_y += aside.y
	for index in commands.size():
		var button := commands[index]
		_place_command(button, stack_x, stack_y + float(index) * (command + gap), command, true)
	if not _run.visible:
		_place_command(_run, 0.0, 0.0, command, false)
	var lock_on := _lock_ready and hold_choices
	_place_command(_lock, stack_x - command - gap, stack_y, command, lock_on)
	_place_command(_rally, stack_x - (command + gap) * 1.6, stack_y + command + gap, command, _rally_ready)
	_rally.size.x = command * 1.6
	_seat_boosts(Rect2(view.x - margin - 126.0, stack_y - gap - 180.0, 126.0, 180.0), 1.0, true)
	var lane_left := margin
	if not _tutorial:
		var card_h := clampf(view.y * big * 0.09, 72.0, 96.0)
		lane_left = 10.0 + card_h * 2.55 + 16.0
	var lane_w := maxf(lane_right - lane_left, 1.0)
	var name_w := maxf(well, 88.0)
	var tracks_w := float(open_tracks.size()) * name_w + float(maxi(open_tracks.size() - 1, 0)) * gap
	if open_tracks.size() > 0 and tracks_w > lane_w:
		name_w = maxf((lane_w - float(open_tracks.size() - 1) * gap) / float(open_tracks.size()), 36.0)
		tracks_w = float(open_tracks.size()) * name_w + float(open_tracks.size() - 1) * gap
	well = minf(well, name_w)
	var step := 4.0
	var across := _UI.gag_rows_across()
	var rows := 0
	var deepest := 0
	for track in open_tracks:
		if track >= _popped.size() or not _popped[track]:
			continue
		var unlocked := _unlocked_levels(track)
		if unlocked.is_empty():
			continue
		rows += 1
		deepest = maxi(deepest, unlocked.size())
	if across and deepest > 0:
		var need := float(deepest) * well + float(deepest - 1) * step
		if need > lane_w:
			well = maxf((lane_w - float(deepest - 1) * step) / float(deepest), 34.0)
	var tallest := 0.0
	if across:
		tallest = float(rows) * well + float(maxi(rows - 1, 0)) * step
	elif deepest > 0:
		tallest = float(deepest) * well + float(maxi(deepest - 1, 0)) * step
	var name_h := clampf(name_w * 0.42, 26.0, 36.0)
	var xp_h := clampf(name_w * 0.28, 16.0, 22.0)
	# The gag bar sits right on the bottom edge of the screen.
	var strip_y := view.y - name_h - xp_h
	var room := strip_y - 40.0
	if tallest > room and tallest > 0.0:
		var the_scale := room / tallest
		well = maxf(well * the_scale, 32.0)
		step = maxf(step * the_scale, 2.0)
		if across:
			tallest = float(rows) * well + float(maxi(rows - 1, 0)) * step
		else:
			tallest = float(deepest) * well + float(maxi(deepest - 1, 0)) * step
	if not _tutorial:
		var over := tallest + 92.0
		var push := _UI.shift("gags", Rect2(lane_left + (lane_w - tracks_w) * 0.5, strip_y - over, tracks_w, view.y - strip_y + over), view)
		lane_left += push.x
		lane_right += push.x
		strip_y += push.y
	var popup_bottom := strip_y - 8.0
	var popup_top := popup_bottom - tallest
	var info_h := 78.0
	var info_y := popup_top - 6.0 - info_h
	_dock.position = Vector2(lane_left, strip_y)
	_dock.size = Vector2(maxf(lane_right - lane_left, 1.0), view.y - strip_y)
	var row_x := lane_left + maxf((lane_w - tracks_w) * 0.5, 0.0)
	var column_x: Array[float] = []
	column_x.resize(ToonLoadout.TRACK_COUNT)
	var cursor := row_x
	for track in ToonLoadout.TRACK_COUNT:
		var listed := open_tracks.has(track)
		var pick := _track_picks[track]
		var title := _names[track]
		pick.visible = listed
		title.visible = listed
		_bars[track].visible = listed
		_fills[track].visible = listed
		_skills[track].visible = listed
		if track < _xp_hits.size():
			_xp_hits[track].visible = listed
		if not listed:
			continue
		column_x[track] = cursor
		pick.position = Vector2(cursor, strip_y)
		pick.size = Vector2(name_w, name_h)
		pick.z_index = 3
		var face := _track_faces[track]
		face.position = Vector2.ZERO
		face.size = pick.size
		var opened := track < _popped.size() and _popped[track]
		face.color = ToonLoadout.TRACK_COLORS[track] if opened else Color(0.16, 0.16, 0.18, 1.0)
		title.position = pick.position
		title.size = pick.size
		title.z_index = 5
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.clip_text = true
		if blocked(track):
			face.color = Color(0.36, 0.06, 0.06, 1.0)
			if not opened:
				# Over the track, so its name can still be read.
				mark_slot(track, ToonLoadout.LEVEL_COUNT, pick.position - Vector2(0.0, pick.size.y + 4.0), pick.size, -0.08)
		var ink := Color(0.08, 0.08, 0.1, 1.0) if opened and not blocked(track) else Color.WHITE
		ToonGui.style_label(title, ink, maxi(int(name_h * 0.42), 11), Color(0, 0, 0, 0), 0)
		var back := _bars[track]
		back.position = Vector2(cursor, strip_y + name_h)
		back.size = Vector2(name_w, xp_h)
		_paint_bar(track)
		var skill := _skills[track]
		skill.position = back.position
		skill.size = back.size
		skill.z_index = 2
		skill.clip_text = true
		# A maxed track reads 10500 / 10500, which was cut off at both ends.
		var skill_px := maxi(int(xp_h * 0.72), 10)
		var skill_w := ToonGui.font().get_string_size(skill.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, skill_px).x
		if skill_w > name_w - 6.0:
			skill_px = maxi(int(float(skill_px) * (name_w - 6.0) / skill_w), 8)
		ToonGui.style_label(skill, Color.WHITE, skill_px, Color(0.05, 0.08, 0.14), 2)
		var hit := _xp_hits[track]
		hit.visible = true
		hit.position = back.position
		hit.size = back.size
		hit.z_index = 6
		cursor += name_w + gap
	var row_at := 0
	for track in open_tracks:
		var levels := _unlocked_levels(track)
		if track >= _popped.size() or not _popped[track] or levels.is_empty():
			continue
		if across:
			var row_w := float(levels.size()) * well + float(maxi(levels.size() - 1, 0)) * step
			var gag_x := lane_left + maxf((lane_w - row_w) * 0.5, 0.0)
			var gag_y := popup_bottom - float(row_at + 1) * well - float(row_at) * step
			for index in levels.size():
				var level := levels[index]
				var at := Vector2(gag_x + float(index) * (well + step), gag_y)
				_seat_gag(track, level, at, well)
			row_at += 1
		else:
			var top := popup_bottom - float(levels.size()) * well - float(maxi(levels.size() - 1, 0)) * step
			var inset := (name_w - well) * 0.5
			for index in levels.size():
				var level := levels[index]
				var at := Vector2(column_x[track] + inset, top + float(index) * (well + step))
				_seat_gag(track, level, at, well)
	var info_w := lane_w
	if big > 1.0:
		# Tall gag columns push these words up beside the battle clock.
		info_w = minf(lane_w, view.x * 0.5 + (BattleHud.clock_x(view) - 0.18) * view.y * 0.5 - lane_left)
	_seat_bottom(Rect2(lane_left, info_y, info_w, info_h))
	_paint_total()
	_layout_run()
	_paint_rewards(1.0)
	_prompt.visible = false
	_prompt_text.visible = _tutorial
	if _tutorial:
		_prompt_text.text = "Click a gag to attack"
		_prompt_text.position = Vector2(lane_left, info_y - 28.0)
		_prompt_text.size = Vector2(lane_w, 24.0)
		ToonGui.style_label(_prompt_text, Color(1, 0.95, 0.7), 16, Color(0.08, 0.1, 0.16), 4)


## How far the whole Classic menu was moved.
var _by := Vector2.ZERO


func _layout_classic() -> void:
	# The inventory sits at z 0.1. The battle frame is scaled by 0.9, and the
	# menu card itself is image_scale 0.8.
	const FRAME := 0.9
	const CARD := 0.8
	_by = Vector2.ZERO
	var card_size := _size(2.925 * CARD * FRAME, 1.3958 * CARD * FRAME)
	if not _tutorial:
		_by = _UI.shift("gags", Rect2(_point(0.0, 0.1) - card_size * 0.5, card_size), get_viewport().get_visible_rect().size)
	_place(_menu, 0.0, 0.1, 2.925 * CARD * FRAME, 1.3958 * CARD * FRAME)
	var origin_x := -0.26 * FRAME
	var origin_z := 0.1 + 0.35 * FRAME
	var row_w := 1.6667 * FRAME
	var row_h := 0.1137 * 1.1 * FRAME
	for track in ToonLoadout.TRACK_COUNT:
		# InventoryNew always draws the colored row and the track name.
		# hideTrack only takes the experience bar and the gag buttons away.
		var open := _loadout != null and _loadout.track_open(track)
		var row_z := origin_z + float(track) * -0.12 * FRAME
		_rows[track].visible = true
		_names[track].visible = true
		_bars[track].visible = open
		_fills[track].visible = open
		_skills[track].visible = open
		_place(_rows[track], origin_x, row_z, row_w, row_h)
		var the_name := _names[track]
		var name_size := _size(0.55, row_h)
		the_name.position = _point(origin_x + -0.785 * FRAME, row_z + 0.01 * 1.1 * FRAME) - Vector2(0.0, name_size.y * 0.5)
		the_name.size = name_size
		ToonGui.style_label(the_name, Color(0.2, 0.2, 0.2), _px_of(0.05 * FRAME), Color(0, 0, 0, 0), 0)
		the_name.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		# The name rests just over its bar, so the bar never covers the letters.
		the_name.position.y = _point(0.0, row_z + 0.01 * 1.1 * FRAME).y - ToonGui.font().get_ascent(_px_of(0.05 * FRAME))
		if open:
			var bar_size := _size(0.3 * FRAME, 0.05 * 1.1 * FRAME)
			var bar_at := _point(origin_x + -0.645 * FRAME, row_z + -0.025 * 1.1 * FRAME)
			_bars[track].position = bar_at - bar_size * 0.5
			_bars[track].size = bar_size
			_skills[track].position = _bars[track].position
			_skills[track].size = bar_size
			ToonGui.style_label(_skills[track], Color(0, 0, 0, 0.8), _px_of(0.04 * FRAME), Color(0, 0, 0, 0), 0)
			_paint_bar(track)
			ToonGui.fit_width(_skills[track], _px_of(0.04 * FRAME), bar_size.x * 0.96)
			_skills[track].position.y = _point(0.0, row_z + -0.0375 * 1.1 * FRAME).y - ToonGui.font().get_ascent(_skills[track].get_theme_font_size("font_size"))
			_skills[track].vertical_alignment = VERTICAL_ALIGNMENT_TOP
		for level in ToonLoadout.LEVEL_COUNT:
			var index := track * ToonLoadout.LEVEL_COUNT + level
			var shown := open and _loadout != null and _loadout.gag_usable(track, level)
			_slots[index].visible = shown
			_icons[index].visible = shown
			_counts[index].visible = shown
			if not shown:
				continue
			var local_x := -0.375 + float(level) * 0.18
			var center := _point(origin_x + local_x * FRAME, row_z)
			var well := _size(0.1804 * FRAME, 0.1137 * 1.1 * FRAME)
			_slots[index].position = center - well * 0.5
			_slots[index].size = well
			var icon := well * 0.7
			_icons[index].position = center + Vector2(-0.01 * FRAME, 0.0) - icon * 0.5
			_icons[index].size = icon
			_counts[index].position = _slots[index].position
			_counts[index].size = well
			_count_px = _px_of(0.04 * FRAME)
			ToonGui.style_label(_counts[index], Color.WHITE, _count_px, Color(0.05, 0.12, 0.28), 2)
			_paint_slot(track, level)
			if blocked(track):
				mark_slot(track, level, _slots[index].position, well, -0.3)
	_seat_classic()
	_boosts_beside(Rect2(_menu.position, _menu.size), Rect2(_menu.position + Vector2(0.0, _menu.size.y + 8.0), Vector2(_menu.size.x, 40.0)))
	_paint_total()
	var button := _size(0.1804 * 1.05 * FRAME, 0.1137 * 1.05 * FRAME)
	scale = Vector2.ONE
	_menu.visible = true
	_dock.visible = false
	for track in ToonLoadout.TRACK_COUNT:
		_track_picks[track].visible = false
		_xp_hits[track].visible = false
	_hide_marks()
	_run.visible = _runnable and not _building
	_layout_run()
	_place(_run, 0.73 * FRAME, 0.1 + -0.398 * FRAME, button.x / _unit(), button.y / _unit())
	_place(_sos, 0.96 * FRAME, 0.1 + -0.398 * FRAME, button.x / _unit(), button.y / _unit())
	_place(_fire, 0.73 * FRAME, 0.1 + -0.242 * FRAME, button.x / _unit(), button.y / _unit())
	_place(_pass, 0.96 * FRAME, 0.1 + -0.242 * FRAME, button.x / _unit(), button.y / _unit())
	_lock.visible = _lock_ready and hold_choices
	_place(_lock, 0.845 * FRAME, -0.55 * FRAME, button.x * 2.2 / _unit(), button.y * 1.5 / _unit())
	_rally.visible = _rally_ready
	_place(_rally, 0.845 * FRAME, 0.75 * FRAME, button.x * 2.2 / _unit(), button.y * 1.5 / _unit())
	for command: TextureButton in [_run, _sos, _fire, _pass, _lock, _rally]:
		var caption := command.get_child(0) as Label
		ToonGui.style_label(caption, _COMMAND_INK, _px_of(0.05 * FRAME), Color(0, 0, 0, 0), 0)
	_paint_rewards(FRAME)
	# The toontorial line sits over the rows. Street battles leave it off.
	_prompt.visible = _tutorial
	_prompt_text.visible = _tutorial
	if _tutorial:
		_place(_prompt, 0.045, -0.08, 0.66, 0.42)
		_prompt_text.position = _prompt.position
		_prompt_text.size = _prompt.size
		ToonGui.style_title(_prompt_text, Color(0.05, 0.05, 0.08), _px_of(0.055))


## There are none in the tutorial, where nobody can have one yet.
func _seat_boosts(room: Rect2, side := 0.5, down := false) -> void:
	boosts.visible = not _tutorial
	boosts.fit(room, side, down)


## In a column on the left of a card, clear of the Cogs above it. Next to a card as wide as the
## window they go to a "spare" place on it, which they give up while a gag's facts are there.
func _boosts_beside(card: Rect2, spare: Rect2) -> void:
	var px := get_viewport_rect().size.y / 720.0 / scale.x
	var wide := minf(card.position.x - 14.0 * px, 126.0 * px)
	_boosts_inside = wide < 90.0 * px
	if _boosts_inside:
		_seat_boosts(spare)
		boosts.visible = boosts.visible and _total.visible
	else:
		_seat_boosts(Rect2(card.position.x - 8.0 * px - wide, card.position.y, wide, card.size.y), 1.0)


## InventoryNew.detailFrame. Every line sits where the original puts it, and the words get
## smaller before they reach past the yellow card or into the line under them.
func _seat_classic() -> void:
	const FRAME := 0.9
	const LINE := 0.04 * FRAME
	var yellow := _card_rect(_menu, 0.7734, 0.2070, 0.1875, 0.4258)
	var plate := _card_rect(_menu, 0.7930, 0.2852, 0.1484, 0.1328)
	var inner := yellow.grow_individual(-yellow.size.x * 0.07, 0.0, -yellow.size.x * 0.07, 0.0)
	var middle := 0.865 * FRAME
	var top := 0.1 + 0.27 * FRAME
	_on_base(_detail_name, inner, _point(middle, top).y, 0.045 * FRAME, HORIZONTAL_ALIGNMENT_CENTER)
	# The blue plate of this card reaches lower than the original's, so the rest starts lower too.
	top -= 0.035 * FRAME
	_on_base(_detail_amount, inner, _point(middle, top - 0.185 * FRAME).y, LINE, HORIZONTAL_ALIGNMENT_RIGHT)
	_on_base(_detail_credit, inner, _point(middle, top - 0.365 * FRAME).y, LINE, HORIZONTAL_ALIGNMENT_LEFT)
	var side := plate.size.y * 0.82
	_detail_icon.position = plate.position + (plate.size - Vector2(side, side)) * 0.5
	_detail_icon.size = Vector2(side, side)
	_fit_line(_total, plate, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, 0.05 * FRAME)
	# The facts take three lines. A warning adds more, and they all share the same space.
	var face := ToonGui.font()
	var from := _point(middle, top - 0.205 * FRAME).y
	var to := _point(middle, top - (0.33 if _detail_credit.visible else 0.37) * FRAME).y
	var px := _px_of(LINE)
	var lines := PackedStringArray()
	while true:
		lines = _wrapped(_detail_data.text, face, px, inner.size.x)
		if px <= 6 or float(lines.size() * px) * 1.02 <= to - from and _widest(lines, face, px) <= inner.size.x:
			break
		px -= 1
	_fit_line(_detail_data, Rect2(inner.position.x, from, inner.size.x, to - from), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, LINE)
	_detail_data.clip_text = false
	_detail_data.autowrap_mode = TextServer.AUTOWRAP_WORD
	_detail_data.add_theme_font_size_override("font_size", px)
	# The original's lines are as far apart as its letters are tall.
	var step := (to - from) / float(maxi(lines.size(), 3))
	_detail_data.add_theme_constant_override("line_spacing", int(round(step - face.get_height(px))))
	_detail_data.position.y = from + step * 0.86 - face.get_ascent(px)
	if _detail_credit.get_theme_font_size("font_size") > px:
		_detail_credit.add_theme_font_size_override("font_size", px)
		_detail_credit.position.y = _point(middle, top - 0.365 * FRAME).y - face.get_ascent(px)
	for label: Label in [_detail_name, _detail_amount, _detail_data, _detail_credit, _total]:
		var ink := Color(0.5, 0.0, 0.0) if label == _detail_credit and _no_credit else _COMMAND_INK
		label.add_theme_color_override("font_color", ink)
		label.add_theme_constant_override("outline_size", 0)


## One line of words resting on `base`, the way the original places its text.
func _on_base(label: Label, room: Rect2, base: float, tall: float, align: HorizontalAlignment) -> void:
	var face := ToonGui.font()
	_fit_line(label, Rect2(room.position.x, base, room.size.x, 1.0), align, VERTICAL_ALIGNMENT_TOP, tall)
	label.clip_text = false
	ToonGui.fit_width(label, _px_of(tall), room.size.x)
	label.size = Vector2(room.size.x, 1.0)
	label.position = Vector2(room.position.x, base - face.get_ascent(label.get_theme_font_size("font_size")))


func _wrapped(words: String, face: Font, px: int, wide: float) -> PackedStringArray:
	var lines := PackedStringArray()
	for row: String in words.split("\n"):
		var line := ""
		for word: String in row.split(" "):
			var longer := word if line == "" else line + " " + word
			if line != "" and face.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide:
				lines.append(line)
				line = word
			else:
				line = longer
		lines.append(line)
	return lines


func _widest(lines: PackedStringArray, face: Font, px: int) -> float:
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, face.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return wide


## The bright screens paint their own words, so the usual ones are put away.
func _layout_new() -> void:
	_dock.visible = false
	_prompt.visible = false
	_prompt_text.visible = false
	for track: int in ToonLoadout.TRACK_COUNT:
		for piece: Control in [_names[track], _bars[track], _fills[track], _skills[track]]:
			piece.visible = false
	_paint_total()
	_paint_rewards(1.0)
	_tray.layout(_view())
	_layout_run()


func _unlocked_levels(track: int) -> Array[int]:
	var levels: Array[int] = []
	if _loadout == null or not _loadout.track_open(track):
		return levels
	for level in ToonLoadout.LEVEL_COUNT:
		if _loadout.gag_usable(track, level):
			levels.append(level)
	return levels


func _seat_gag(track: int, level: int, at: Vector2, well: float) -> void:
	var index := track * ToonLoadout.LEVEL_COUNT + level
	_slots[index].visible = true
	_slots[index].position = at
	_slots[index].size = Vector2(well, well)
	_slots[index].z_index = 3
	var icon_size := well * 0.64
	_icons[index].visible = true
	_icons[index].position = at + (Vector2(well, well) - Vector2(icon_size, icon_size)) * 0.5
	_icons[index].size = Vector2(icon_size, icon_size)
	_icons[index].z_index = 4
	_counts[index].visible = true
	_counts[index].position = at
	_counts[index].size = Vector2(well, well)
	_counts[index].z_index = 5
	_count_px = maxi(int(well * 0.22), 11)
	ToonGui.style_label(_counts[index], Color.WHITE, _count_px, Color(0.05, 0.12, 0.28), 2)
	_paint_slot(track, level)
	if blocked(track):
		mark_slot(track, level, at, Vector2(well, well), -0.3)


## One mark for each level of the stamped track, and the last one for its name.
func _put_mark(which: int, at: Vector2, area: Vector2, turn: float) -> void:
	while _denied_marks.size() <= which:
		var made := _image(_DENIED)
		made.mouse_filter = MOUSE_FILTER_IGNORE
		made.z_index = 7
		if _denied_marks.size() == ToonLoadout.LEVEL_COUNT:
			var paper := ColorRect.new()
			paper.color = Color(1.0, 0.98, 0.9)
			paper.show_behind_parent = true
			paper.mouse_filter = MOUSE_FILTER_IGNORE
			paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			made.add_child(paper)
		_denied_marks.append(made)
		made.visible = false
	var mark := _denied_marks[which]
	var wide := minf(area.x * 1.04, area.y * 2.67)
	mark.visible = true
	mark.size = Vector2(wide, wide * 0.375)
	mark.position = at + (area - mark.size) * 0.5
	mark.pivot_offset = mark.size * 0.5
	mark.rotation = turn


func _place_command(button: TextureButton, x: float, y: float, side: float, shown: bool) -> void:
	button.visible = shown
	if not shown:
		return
	button.position = Vector2(x, y)
	button.size = Vector2(side, side)
	button.z_index = 4
	var caption := button.get_child(0) as Label
	ToonGui.style_label(caption, _COMMAND_INK, maxi(int(side * 0.28), 13), Color(1, 1, 1, 0.9), 2)


## Points earned in this battle, and earlier in this facility or building. x is what
## the bar already counts and y is what it does not.
func points_coming(track: int) -> Vector2i:
	return coming[track] if track < coming.size() else Vector2i.ZERO


func _paint_bar(track: int) -> void:
	if _loadout == null:
		return
	var current := _loadout.experience_of(track)
	var nxt := maxi(_loadout.next_skill(track), 1)
	var ratio := clampf(float(current) / float(nxt), 0.0, 1.0)
	var more := points_coming(track)
	_skills[track].text = "%d / %d" % [current, nxt]
	if more.x + more.y > 0:
		_skills[track].text += "  +%d" % (more.x + more.y)
	var back := _bars[track]
	_fills[track].position = back.position
	_fills[track].size = Vector2(back.size.x * ratio, back.size.y)
	_stripe(track, back, clampf(float(current - more.x) / nxt, 0.0, 1.0), clampf(float(current + more.y) / nxt, 0.0, 1.0))


## The points on the way are the gold end of the bar.
func _stripe(track: int, back: Control, from: float, to: float) -> void:
	var gold := _fills[track].get_node_or_null("Coming") as ColorRect
	if gold == null:
		gold = ColorRect.new()
		gold.name = "Coming"
		gold.color = Color(1.0, 0.8, 0.15)
		gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fills[track].add_child(gold)
	gold.visible = to > from
	gold.position = Vector2(back.size.x * from, 0.0)
	gold.size = Vector2(back.size.x * (to - from), back.size.y)


func _show_xp(track: int) -> void:
	if _loadout == null:
		return
	_hover = Vector2i(-1, -1)
	_total.visible = false
	if _boosts_inside:
		boosts.visible = false
	_detail_icon.visible = false
	_detail_name.visible = true
	_detail_amount.visible = false
	_detail_data.visible = true
	_detail_credit.visible = false
	_detail_name.text = ToonLoadout.TRACK_NAMES[track]
	_detail_data.text = _xp_line(track)
	_seat_info()


func _xp_line(track: int) -> String:
	var the_exp := _loadout.experience_of(track)
	var next_level := -1
	for level in ToonLoadout.LEVEL_COUNT:
		if the_exp < ToonLoadout.skill_at(track, level):
			next_level = level
			break
	if next_level < 0:
		return "This track is maxed."
	var left := ToonLoadout.skill_at(track, next_level) - the_exp
	var gag := _loadout.gag_name(track, next_level)
	if left == 1:
		return "1 point to %s." % gag
	return "%d points to %s." % [left, gag]


## Whether nothing in this track can be used this round.
func shut(track: int) -> bool:
	return blocked(track) or (track == ToonLoadout.TOON_UP and others == 0)


## Whether a Cog has closed this track.
func blocked(track: int) -> bool:
	return track == denied or locks.has(track)


## Puts the right mark on one gag of a closed track. A padlock has its chain over the whole row.
func mark_slot(track: int, level: int, at: Vector2, area: Vector2, turn: float) -> void:
	if not locks.has(track):
		_put_mark(level, at, area, turn)
		return
	var spot := Rect2(at, area)
	var mark := _lock_marks.get(track) as _LOCK_MARK
	if mark != null and mark.visible and level > 0 and level < ToonLoadout.LEVEL_COUNT:
		spot = spot.merge(Rect2(mark.position, mark.size))
	if mark == null:
		mark = _LOCK_MARK.new()
		_lock_marks[track] = mark
		add_child(mark)
	mark.show_on(spot, icon_for(locks[track], _best_level(locks[track])), ToonLoadout.TRACK_COLORS[locks[track]])


func _best_level(track: int) -> int:
	for level: int in range(ToonLoadout.LEVEL_COUNT - 1, -1, -1):
		if _loadout != null and _loadout.gag_usable(track, level):
			return level
	return 0


func _hide_marks() -> void:
	for mark: TextureRect in _denied_marks:
		mark.visible = false
	for mark: _LOCK_MARK in _lock_marks.values():
		mark.visible = false


## Whether a gag of this level earns nothing from the Cogs in this battle.
func no_gain(level: int) -> bool:
	return _credit_level >= 0 and not ToonLoadout.earns_experience(level, _credit_level)


func _paint_slot(track: int, level: int) -> void:
	if _loadout == null:
		return
	var index := track * ToonLoadout.LEVEL_COUNT + level
	if not _counts[index].visible:
		return
	var owned := _loadout.count_of(track, level)
	_counts[index].text = str(owned)
	# InventoryNew.ShadowBuffedColor and updateButton. An organic gag or the prop's track has
	# a white shadow, and a count of 0.05 where the others have 0.04.
	var grown := _loadout.is_organic(track, level)
	var buffed := grown or track == _bonus_track
	var outline := Color.WHITE if buffed else Color(0.05, 0.12, 0.28)
	_counts[index].add_theme_color_override("font_outline_color", outline)
	_counts[index].add_theme_font_size_override("font_size", roundi(_count_px * 1.25) if buffed else _count_px)
	var corner := _slots[index].size.y * 0.24
	_ART.pin_leaf(_icons[index], grown, _slots[index].position - _icons[index].position + Vector2(corner, corner), _slots[index].size.y * 0.4)
	var blocked := owned <= 0 or shut(track)
	var slot := _slots[index]
	slot.disabled = blocked
	if blocked:
		slot.modulate = _UNPRESSABLE
	elif track == _bonus_track:
		slot.modulate = _NO_GAIN_BONUS if no_gain(level) else _PROP_BONUS
	else:
		slot.modulate = _NO_GAIN if no_gain(level) else _PRESSABLE
	if (track == heard or soaked.has(track)) and not blocked:
		slot.modulate = _HEARD_TINT
	if blocked(track):
		slot.modulate = _DENIED_TINT
	_icons[index].modulate = Color(0.55, 0.55, 0.55) if blocked else NO_GAIN_ICON if no_gain(level) else Color.WHITE


func _paint_total() -> void:
	var carried := 0
	var limit := ToonLoadout.CARRY
	if _loadout != null:
		carried = _loadout.gag_count()
		limit = _loadout.pouch_size()
	_total.text = "Total gags\n%d / %d" % [carried, limit]


## `partners` are the players in this battle, and `indoors` is somewhere no friend can go.
func set_preview(cogs: Array, choices: Array, partners: Array = [], indoors := false) -> void:
	if _sos_page != null:
		_sos_page.partners = partners
		_sos_page.indoors = indoors
	_can_shout = not partners.is_empty()
	_preview_cogs = cogs
	_preview_choices = choices
	if _hover.x >= 0 and _detail_data != null and _detail_data.visible:
		_show_detail(_hover.x, _hover.y)


func _show_total() -> void:
	_hover = Vector2i(-1, -1)
	_total.visible = true
	if _boosts_inside:
		boosts.visible = not _tutorial
	_detail_icon.visible = false
	_detail_name.visible = false
	_detail_amount.visible = false
	_detail_data.visible = false
	_detail_credit.visible = false
	_no_credit = false
	_paint_total()


func _show_detail(track: int, level: int) -> void:
	if _loadout == null:
		return
	if not _loadout.gag_usable(track, level):
		_show_xp(track)
		return
	_hover = Vector2i(track, level)
	_total.visible = false
	if _boosts_inside:
		boosts.visible = false
	_detail_icon.visible = true
	_detail_icon.texture = _ICONS[track * ToonLoadout.LEVEL_COUNT + level]
	_detail_name.visible = true
	_detail_amount.visible = true
	_detail_data.visible = true
	_detail_credit.visible = true
	var the_exp := _loadout.experience_of(track)
	var grown := _loadout.is_organic(track, level)
	var buffed := grown or track == _bonus_track
	var base := ToonLoadout.gag_damage(track, level, the_exp, buffed)
	# InventoryNew.showDetail gives what the bonus adds on its own.
	var more := base - ToonLoadout.gag_damage(track, level, the_exp)
	_detail_name.text = _loadout.gag_name(track, level)
	_detail_amount.text = "%d / %d" % [_loadout.count_of(track, level), _loadout.carry_limit(track, level)]
	_detail_data.text = _shut_words(track) if blocked(track) else _hover_math(track, level, the_exp, buffed, base, more)
	if _look <= _UI.LOOK_NEW_CLASSIC and not blocked(track):
		_detail_data.text = "Accuracy: %s%s\n%s: %s\nAffects: %s" % [ToonLoadout.accuracy_label(track, level, grown), " (+%d%%)" % _SKILLS.RALLY_HIT if _rally_on and track != 1 else "", "Toon-up" if track == ToonLoadout.TOON_UP else "Damage", _with_bonus(base, more), ToonLoadout.affects_label(track, level)]
	if track == ToonLoadout.TOON_UP and others == 0:
		_detail_data.text = "Toon-Up is for other Toons.\nYou are the only one here."
	if soaked.has(track) and not blocked(track):
		_detail_data.text += "\nSoaked: half damage!" if _look == _UI.LOOK_CLASSIC else "\nThe Wet Blanket soaked this track.\nHalf damage!"
	if track == heard and not blocked(track):
		_detail_data.text += "\nHeard: half damage to him!" if _look == _UI.LOOK_CLASSIC else "\n%s\nHalf damage to him!" % heard_by
	_no_credit = no_gain(level)
	# InventoryNew.setDetailCredit shows "Skill credit: None" in red.
	_detail_credit.text = "Experience: None" if _no_credit else ToonLoadout.experience_line(level, _credit * preload("res://scenes/quests/toon_boosts.gd").gags(track))
	_seat_info()


func _shut_words(track: int) -> String:
	if locks.has(track):
		return "The Lockout locked this track.\nHit him with %s to open it!" % ToonLoadout.TRACK_NAMES[locks[track]]
	return "The Office Clerk denied this track.\nYou can't use it this round."


## Damage and hit chance for the gag under the cursor. Knockback is half of a
## throw or squirt when that cog is lured before this track. A same-track combo
## adds 20 percent of those gag hits on the last one.
func _hover_math(track: int, level: int, the_exp: int, buffed: bool, base: int, more: int) -> String:
	if track == ToonLoadout.TOON_UP:
		var chance := _chance(track, level, buffed, the_exp, 0, 0, 1)
		if ToonLoadout.affects_group(track, level) and others > 1:
			return "Heals %d Toons %s laff each    %d%% to hit" % [others, _with_bonus(base / others, base / others - (base - more) / others), chance]
		return "Heals %s laff    %d%% to hit" % [_with_bonus(base, more), chance]
	if track == 1:
		return "100%% to hit    sets %s trap damage" % _with_bonus(base, more)
	var living := _living_cogs()
	if living.is_empty():
		var bare := _chance(track, level, buffed, the_exp, 0, 0, 1)
		return "%d%% to hit    %s damage" % [bare, _with_bonus(base, more)]
	var group := ToonLoadout.affects_group(track, level)
	var lines: PackedStringArray = PackedStringArray()
	if group:
		lines.append(_group_chance(track, level, the_exp, buffed, living))
	for item in living:
		if item is Dictionary:
			lines.append(_cog_math(item, track, level, the_exp, buffed, base, more, group))
	return "\n".join(lines)


## What a gag does, with what an organic gag or the street adds in brackets.
static func _with_bonus(base: int, more: int) -> String:
	return "%d (+%d)" % [base - more, more] if more > 0 else str(base)


func _living_cogs() -> Array:
	var rows: Array = []
	for item in _preview_cogs:
		if item is Dictionary and int((item as Dictionary).get("hp", 0)) > 0:
			rows.append(item)
	return rows


func _group_chance(track: int, level: int, the_exp: int, buffed: bool, living: Array) -> String:
	var defense := 0
	var lured_n := 0
	for item in living:
		var body: Dictionary = item
		defense = maxi(defense, _MATH.suit_defense(String(body.get("code", "")), int(body.get("level", 1))))
		if _lured_for(body, track):
			lured_n += 1
	var use_exp := _shared_exp(track, the_exp, -1)
	var chance := _chance(track, level, buffed, use_exp, defense, lured_n, living.size())
	var note := "" if chance >= 100 else ". Damage is if that hit lands"
	return "%d%% to hit the group%s" % [chance, note]


func _cog_math(cog: Dictionary, track: int, level: int, the_exp: int, buffed: bool, base: int, more: int, group: bool) -> String:
	var cog_id := int(cog.get("id", -1))
	var lured := _lured_for(cog, track)
	var already := bool(cog.get("lured", false))
	var lvl := int(cog.get("level", 1))
	var hp := int(cog.get("hp", 0))
	var title := "Lv.%d %s %d hp" % [lvl, String(cog.get("name", "Cog")), hp]
	if track == 6 and lured:
		return "%s    misses, the cog is lured" % title
	var mine := base
	var kb := _MATH.knockback_bonus(track, mine, lured)
	var extra := _partner_damage(track, cog_id, lured)
	var hits := 1 + int(extra.get("count", 0))
	var bases := mine + int(extra.get("base", 0))
	var bonus := _MATH.combo_extra(hits, bases)
	var total := bases + kb + int(extra.get("kb", 0)) + bonus
	var parts := str(mine - more)
	if more > 0:
		parts += "+%d %s" % [more, "organic" if _loadout.is_organic(track, level) else "street"]
	if kb > 0:
		parts += "+%d lure" % kb
	if int(extra.get("base", 0)) > 0:
		parts += "+%d" % int(extra.get("base", 0))
		if int(extra.get("kb", 0)) > 0:
			parts += "+%d lure" % int(extra.get("kb", 0))
	if bonus > 0:
		parts += "+%d combo" % bonus
	if (kb > 0 or int(extra.get("kb", 0)) > 0) and not already:
		parts += " if lured"
	var shown := str(total) if parts == str(mine) else "%d (%s)" % [total, parts]
	var left := "KO" if total >= hp else "%d left" % (hp - total)
	if group:
		return "%s    %s    %s" % [title, shown, left]
	var defense := _MATH.suit_defense(String(cog.get("code", "")), lvl)
	var lured_n := 1 if lured else 0
	var use_exp := _shared_exp(track, the_exp, cog_id)
	var chance := _chance(track, level, buffed, use_exp, defense, lured_n, 1)
	if chance < 100 and total >= hp:
		left = "KO if it hits"
	return "%s    %d%%    %s    %s" % [title, chance, shown, left]


func _lured_for(cog: Dictionary, track: int) -> bool:
	var lured := bool(cog.get("lured", false))
	var cog_id := int(cog.get("id", -1))
	for earlier in range(track):
		if earlier != 2 and earlier != 3 and earlier != 4 and earlier != 5:
			continue
		if not _round_hits(earlier, cog_id):
			continue
		lured = earlier == 2
	return lured


func _round_hits(track: int, cog_id: int) -> bool:
	for item in _preview_choices:
		if not (item is Dictionary):
			continue
		var choice: Dictionary = item
		if int(choice.get("id", -1)) == ToonNet.peer_id():
			continue
		if int(choice.get("track", -1)) != track:
			continue
		if _hits_cog(choice, cog_id):
			return true
	return false


func _hits_cog(choice: Dictionary, cog_id: int) -> bool:
	var track := int(choice.get("track", -1))
	var level := int(choice.get("level", 0))
	if track < 0 or track > 6:
		return false
	if ToonLoadout.affects_group(track, level):
		return true
	return int(choice.get("target", -2)) == cog_id


func _partner_damage(track: int, cog_id: int, lured: bool) -> Dictionary:
	var base := 0
	var kb := 0
	var count := 0
	for item in _preview_choices:
		if not (item is Dictionary):
			continue
		var choice: Dictionary = item
		if int(choice.get("id", -1)) == ToonNet.peer_id():
			continue
		if int(choice.get("track", -1)) != track or not _hits_cog(choice, cog_id):
			continue
		var grown := bool(choice.get("organic", false)) or track == _bonus_track
		var dealt := ToonLoadout.gag_damage(track, int(choice.get("level", 0)), int(choice.get("exp", 0)), grown)
		if dealt <= 0:
			continue
		base += dealt
		kb += _MATH.knockback_bonus(track, dealt, lured)
		count += 1
	return {"base": base, "kb": kb, "count": count}


func _shared_exp(track: int, the_exp: int, target: int) -> int:
	var best := the_exp
	var best_bonus := _MATH.exp_accuracy(the_exp, track)
	for item in _preview_choices:
		if not (item is Dictionary):
			continue
		var choice: Dictionary = item
		if int(choice.get("id", -1)) == ToonNet.peer_id():
			continue
		if int(choice.get("track", -1)) != track:
			continue
		if int(choice.get("target", -2)) != target:
			continue
		var theirs := int(choice.get("exp", 0))
		var bonus := _MATH.exp_accuracy(theirs, track)
		if bonus > best_bonus:
			best_bonus = bonus
			best = theirs
	return best


func _select_track(track: int) -> void:
	if _loadout == null or not _loadout.track_open(track):
		return
	if track < 0 or track >= _popped.size():
		return
	if _tray != null:
		_tray.pick_track(track)
	_popped[track] = not _popped[track]
	_show_total()
	_layout()


func _hold_gag(track: int, level: int) -> void:
	if not _waiting:
		return
	if track >= 0 and (shut(track) or _loadout == null or _loadout.count_of(track, level) <= 0):
		return
	_draft = Vector2i(track, level)
	_hide_sos()
	if not hold_choices:
		_waiting = false
		picked.emit(track, level)
		return
	arm_lock(false)
	drafted.emit(track, level)


func set_rally(ready: bool, on: bool) -> void:
	if ready == _rally_ready and on == _rally_on:
		return
	_rally_ready = ready
	_rally_on = on
	if _built and is_inside_tree():
		_layout()


## A gag that is sure to hit, or sure to miss, stays that way.
func _chance(track: int, level: int, organic: bool, the_exp: int, defense: int, lured: int, targets: int) -> int:
	var chance := _MATH.hit_chance(track, level, organic, the_exp, defense, lured, targets)
	return mini(chance + _SKILLS.RALLY_HIT, _MATH._MAX_TOON_ACC) if _rally_on and chance > 0 and chance < _MATH._MAX_TOON_ACC else chance


func arm_lock(on: bool) -> void:
	_lock_ready = on and hold_choices
	if _lock != null:
		_lock.disabled = not _lock_ready
	if is_inside_tree():
		_layout()


func _commit_draft() -> void:
	if not _waiting or not _lock_ready or _draft.x < _LAB.TRACK:
		return
	_waiting = false
	_lock_ready = false
	picked.emit(_draft.x, _draft.y)


func _pass_turn() -> void:
	_hold_gag(-1, -1)


func _run_away() -> void:
	if not _waiting or not _runnable or _building:
		return
	if _run_dialog != null:
		return
	_open_run()


## TownBattle.enterRun. TwoChoice asks before the toon leaves the street.
func _open_run() -> void:
	var dialog := Control.new()
	dialog.name = "RunConfirm"
	dialog.mouse_filter = MOUSE_FILTER_STOP
	dialog.z_index = 80
	dialog.set_anchors_preset(PRESET_FULL_RECT)
	_run_dialog = dialog
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.mouse_filter = MOUSE_FILTER_STOP
	dim.set_anchors_preset(PRESET_FULL_RECT)
	dialog.add_child(dim)
	var frame := TextureRect.new()
	frame.texture = _DIALOG
	frame.modulate = Color(1, 1, 0.75)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	dialog.add_child(frame)
	var message := Label.new()
	message.text = "Run all the way back to the playground?"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.mouse_filter = MOUSE_FILTER_IGNORE
	dialog.add_child(message)
	dialog.add_child(_run_choice(_OK_UP, _OK_DOWN, _OK_HOVER, "OK", _accept_run))
	dialog.add_child(_run_choice(_CANCEL_UP, _CANCEL_DOWN, _CANCEL_HOVER, "Cancel", _close_run))
	add_child(dialog)
	move_child(dialog, get_child_count() - 1)
	_layout_run()


func _run_choice(up: Texture2D, down: Texture2D, hover: Texture2D, caption: String, action: Callable) -> Control:
	var box := Control.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	var button := TextureButton.new()
	button.texture_normal = up
	button.texture_pressed = down
	button.texture_hover = hover
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	box.add_child(button)
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(label)
	return box


func _layout_run() -> void:
	if _run_dialog == null or not is_instance_valid(_run_dialog):
		return
	var view := _view()
	if view.y < 2.0:
		return
	_run_dialog.position = Vector2.ZERO
	_run_dialog.size = view
	var dim := _run_dialog.get_child(0) as Control
	dim.position = Vector2.ZERO
	dim.size = view
	ToonGui.place(_run_dialog.get_child(1), view, -0.0281, -0.0426, 1.4792, 1.3047)
	var message := _run_dialog.get_child(2) as Label
	var px := maxi(int(round(0.055 * view.y * 0.5)), 1)
	ToonGui.style_label(message, Color(0.08, 0.08, 0.08), px, Color(0, 0, 0, 0), 0)
	ToonGui.place(message, view, 0.0, 0.08, 1.2, 0.22)
	_place_run_choice(_run_dialog.get_child(3), view, -0.2)
	_place_run_choice(_run_dialog.get_child(4), view, 0.2)


func _place_run_choice(box: Node, view: Vector2, x: float) -> void:
	var host := box as Control
	host.position = Vector2.ZERO
	host.size = view
	var button := box.get_child(0) as Control
	var caption := box.get_child(1) as Label
	ToonGui.place(button, view, x, -0.4, 0.1125, 0.1125)
	var px := maxi(int(round(0.06 * view.y * 0.5)), 1)
	ToonGui.style_label(caption, Color(0, 0, 0), px, Color(0, 0, 0, 0), 0)
	ToonGui.place(caption, view, x, -0.5, 0.4, 0.1)


func _close_run() -> void:
	var dialog := _run_dialog
	_run_dialog = null
	ToonGui.dismiss_after_click(dialog)


func _accept_run() -> void:
	if not _waiting:
		_close_run()
		return
	_close_run()
	_waiting = false
	_hide_sos()
	picked.emit(-2, -1)


func _open_sos() -> void:
	if not _waiting or _sos_page == null:
		return
	if _sos_page.visible:
		_hide_sos()
		return
	_sos_page.move_to_front()
	_sos_page.cogs = _preview_cogs
	_sos_page.tricks_done = tricks_done
	_sos_page.open(_view())


func _use_sos(npc_id: int) -> void:
	_hold_gag(-4, npc_id)


func _use_doodle(trick: int) -> void:
	_hold_gag(-6, trick)


func _use_friend(av: int) -> void:
	_hold_gag(ToonLoadout.CALL_FRIEND, av)


func _use_prototype(which: int) -> void:
	if _REWARDS.prototypes()[which] > 0:
		_hold_gag(_LAB.TRACK, which)


func _use_fire() -> void:
	if _REWARDS.pink_slips() <= 0:
		return
	_hold_gag(-5, -1)


func _hide_sos() -> void:
	if _sos_page != null:
		_sos_page.visible = false


func _paint_rewards(_frame: float) -> void:
	var slips := _REWARDS.pink_slips()
	_fire.disabled = slips <= 0
	_fire.modulate = _COMMAND if slips > 0 else _COMMAND_OFF
	var fire_label := _fire.get_child(0) as Label
	if fire_label != null:
		fire_label.text = "FIRE" if slips <= 0 else "FIRE %d" % slips
	var cards := _REWARDS.sos_count()
	var has_pet := preload("res://scenes/pets/doodle_kennel.gd").has_pet()
	var can_call := _can_shout or cards > 0 or has_pet or _REWARDS.prototype_count() > 0
	_sos.disabled = not can_call
	_sos.modulate = _COMMAND if can_call else _COMMAND_OFF
	if _sos_page != null and _sos_page.visible:
		_sos_page.layout(_view())


func _image(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(rect)
	return rect


func _label() -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _gag_button() -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _UP
	button.texture_hover = _OVER
	button.texture_pressed = _DN
	button.texture_disabled = _FLAT
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	ToonGui.button_sounds(button)
	return button


func _command(text: String, tint: Color) -> TextureButton:
	var button := _gag_button()
	button.modulate = tint
	var caption := _label()
	caption.text = text
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(caption)
	add_child(button)
	return button


## Hovering a gag fills this strip with the hit chance and the damage each cog would take.
func _seat_bottom(rect: Rect2) -> void:
	_info_rect = rect
	_fit_line(_total, rect, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, 0.03)
	_total.add_theme_font_size_override("font_size", _info_px(0.034, 22))
	_seat_info()


## A readable size on a big screen, and never tiny in a small window.
func _info_px(part: float, least: int) -> int:
	return maxi(int(round(get_viewport().get_visible_rect().size.y * part)), least)


## The block rests on the bottom of its strip, just over the gags, and grows
## upward as more cogs add lines. The gags themselves stay where they are.
func _seat_info() -> void:
	if _look == _UI.LOOK_CLASSIC:
		_seat_classic()
		return
	if _tray != null:
		_tray.seat_info()
		return
	if _detail_data == null or _info_rect.size.x < 2.0:
		return
	var name_px := _info_px(0.029, 20)
	var data_px := _info_px(0.025, 17)
	var icon := float(name_px) * 1.6
	var top_h := float(name_px) * 1.35
	var left := _info_rect.position.x + icon + 8.0
	var wide := maxf(_info_rect.size.x - icon - 8.0, 1.0)
	var face := ToonGui.font()
	var most := maxf(_info_rect.end.y - 8.0 - top_h, 1.0)
	var tall := 0.0
	while true:
		tall = face.get_multiline_string_size(_detail_data.text, HORIZONTAL_ALIGNMENT_LEFT, wide, data_px).y + 4.0
		if tall <= most or data_px <= 11:
			break
		data_px -= 1
	tall = minf(tall, most)
	var top := _info_rect.end.y - tall - top_h
	_detail_icon.position = Vector2(_info_rect.position.x, top)
	_detail_icon.size = Vector2(icon, icon)
	_fit_line(_detail_name, Rect2(left, top, wide * 0.42, top_h), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, 0.026)
	_fit_line(_detail_amount, Rect2(left + wide * 0.42, top, wide * 0.2, top_h), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER, 0.024)
	_fit_line(_detail_credit, Rect2(left + wide * 0.62, top, wide * 0.38, top_h), HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_CENTER, 0.022)
	_fit_line(_detail_data, Rect2(left, top + top_h, wide, tall), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, 0.022)
	_detail_data.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_name.add_theme_font_size_override("font_size", name_px)
	_detail_amount.add_theme_font_size_override("font_size", _info_px(0.027, 18))
	_detail_credit.add_theme_font_size_override("font_size", _info_px(0.024, 16))
	_detail_data.add_theme_font_size_override("font_size", data_px)


func _card_rect(card: Control, x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(card.position + Vector2(card.size.x * x, card.size.y * y), Vector2(card.size.x * w, card.size.y * h))


func _fit_line(label: Label, rect: Rect2, horizontal: HorizontalAlignment, vertical: VerticalAlignment, the_scale: float) -> void:
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = horizontal
	label.vertical_alignment = vertical
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.add_theme_constant_override("line_spacing", 0)
	var ink := Color(1.0, 0.45, 0.4, 1.0) if label == _detail_credit and _no_credit else Color.WHITE
	ToonGui.style_label(label, ink, _px_of(the_scale), Color(0.05, 0.08, 0.16), 4)


func _point(ax: float, az: float) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var aspect := view.x / maxf(view.y, 1.0)
	return Vector2((ax / aspect + 1.0) * 0.5 * view.x, (1.0 - az) * 0.5 * view.y) + _by


func _size(aw: float, ah: float) -> Vector2:
	return Vector2(aw, ah) * _unit()


func _unit() -> float:
	return get_viewport().get_visible_rect().size.y * 0.5


func _place(control: Control, ax: float, az: float, aw: float, ah: float) -> void:
	var rect := _size(aw, ah)
	control.position = _point(ax, az) - rect * 0.5
	control.size = rect


func _px_of(aspect_height: float) -> int:
	return maxi(int(round(aspect_height * get_viewport().get_visible_rect().size.y * 0.5)), 8)
