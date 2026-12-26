class_name RewardPanel
extends Control

## RewardPanel. The cream card is dialog_box_gui tinted GlobalDialogColor.
## Track bars sit on gagExpFrame, and the skip control is the battle_gui
## skip-section card. One aspect unit is half the viewport height.

const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _SKIP_UP := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionUp.png")
const _SKIP_DOWN := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionDown.png")
const _SKIP_OVER := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionRollOver.png")
const _SKIP_OFF := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionDisabled.png")

# dialog_box_gui tight bounds, then RewardPanel geom_scale (1.75, 1, 0.825)
# and geom_pos (0, 0, -0.05) under the panel at z 0.587.
const _CARD_W := 1.1122
const _CARD_H := 1.1861
const _CARD_CX := -0.02113
const _CARD_CZ := -0.03873
const _GEOM_X := 1.75
const _GEOM_Z := 0.825
const _PANEL_Z := 0.587
const _DIALOG_AT := Vector2(_CARD_CX * _GEOM_X, _PANEL_Z - 0.05 + _CARD_CZ * _GEOM_Z)
const _DIALOG_SIZE := Vector2(_CARD_W * _GEOM_X, _CARD_H * _GEOM_Z)
# gagExpFrame is (-0.32, 0.24) on the panel. Bars are scale 0.25 of a 2 x 0.3 frame.
const _FRAME_X := -0.32
const _FRAME_Z := 0.827
const _BAR_AT := Vector2(_FRAME_X + 0.4, 0.0)
const _BAR_SIZE := Vector2(0.5, 0.075)
const _ROW := 0.09
# RewardPanel.initGagFrame. A finished cog suit shifts the gag column left
# by 0.47. The suit names, bars, and points stay on the right.
const _SUIT_SHIFT := 0.47
const _MERIT_NAME_X := 0.05
const _MERIT_BAR_X := 0.48
const _MERIT_BAR_SIZE := Vector2(0.40, 0.075)
const _MERIT_PLUS_X := 0.80
const _MERIT_Z0 := 0.702
const _DEPT_NAMES: PackedStringArray = ["BOSSBOT", "LAWBOT", "CASHBOT", "SELLBOT", "PROTOBOT"]
const _DEPT_FULL: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
const _DEPT_ICONS: PackedStringArray = [
	"res://assets/gui/cogs/CorpIcon.png",
	"res://assets/gui/cogs/LegalIcon.png",
	"res://assets/gui/cogs/MoneyIcon.png",
	"res://assets/gui/cogs/SalesIcon.png",
	"res://assets/gui/cogs/ProtoIcon.png",
]
const _MERIT_WORDS: PackedStringArray = ["Stock Options", "Jury Notices", "Cogbucks", "Merits", "Schematics"]
const _DEPT_COLORS: Array[Color] = [
	Color(0.647, 0.608, 0.596),
	Color(0.588, 0.635, 0.671),
	Color(0.596, 0.714, 0.659),
	Color(0.761, 0.678, 0.69),
	Color(0.79, 0.79, 0.77),
]
# Skip card is ±0.1333, scaled by 0.39, at (0.815, -0.395) on the panel.
const _SKIP_AT := Vector2(0.815, _PANEL_Z - 0.395)
const _SKIP_SIZE := Vector2(0.2666 * 0.39, 0.2666 * 0.39)
const _CREAM := Color(1.0, 1.0, 0.75, 1.0)
const _INK := Color(0.0, 0.0, 0.0, 1.0)
const _DONE := Color(0.0, 0.3, 0.0, 1.0)
const _CHEERS: PackedStringArray = ["Yeah!", "Congratulations!", "Wow!", "Cool!", "Awesome!", "Toon-tastic!"]
# Inventory button art, track by track, the same order as the gag book.
const _GAG_ICONS: PackedStringArray = [
	"res://assets/gui/tutorial/gags/inventory_feather.png",
	"res://assets/gui/tutorial/gags/inventory_megaphone.png",
	"res://assets/gui/tutorial/gags/inventory_lipstick.png",
	"res://assets/gui/tutorial/gags/inventory_bamboo_cane.png",
	"res://assets/gui/tutorial/gags/inventory_pixiedust.png",
	"res://assets/gui/tutorial/gags/inventory_juggling_cubes.png",
	"res://assets/gui/tutorial/gags/inventory_ladder.png",
	"res://assets/gui/tutorial/gags/inventory_bannana_peel.png",
	"res://assets/gui/tutorial/gags/inventory_rake.png",
	"res://assets/gui/tutorial/gags/inventory_marbles.png",
	"res://assets/gui/tutorial/gags/inventory_quicksand_icon.png",
	"res://assets/gui/tutorial/gags/inventory_trapdoor.png",
	"res://assets/gui/tutorial/gags/inventory_tnt.png",
	"res://assets/gui/tutorial/gags/inventory_traintracks.png",
	"res://assets/gui/tutorial/gags/inventory_1dollarbill.png",
	"res://assets/gui/tutorial/gags/inventory_small_magnet.png",
	"res://assets/gui/tutorial/gags/inventory_5dollarbill.png",
	"res://assets/gui/tutorial/gags/inventory_big_magnet.png",
	"res://assets/gui/tutorial/gags/inventory_10dollarbill.png",
	"res://assets/gui/tutorial/gags/inventory_hypno_goggles.png",
	"res://assets/gui/tutorial/gags/inventory_screen.png",
	"res://assets/gui/tutorial/gags/inventory_bikehorn.png",
	"res://assets/gui/tutorial/gags/inventory_whistle.png",
	"res://assets/gui/tutorial/gags/inventory_bugle.png",
	"res://assets/gui/tutorial/gags/inventory_aoogah.png",
	"res://assets/gui/tutorial/gags/inventory_elephant.png",
	"res://assets/gui/tutorial/gags/inventory_fog_horn.png",
	"res://assets/gui/tutorial/gags/inventory_opera_singer.png",
	"res://assets/gui/tutorial/gags/inventory_tart.png",
	"res://assets/gui/tutorial/gags/inventory_fruit_pie_slice.png",
	"res://assets/gui/tutorial/gags/inventory_cream_pie_slice.png",
	"res://assets/gui/tutorial/gags/inventory_fruitpie.png",
	"res://assets/gui/tutorial/gags/inventory_creampie.png",
	"res://assets/gui/tutorial/gags/inventory_cake.png",
	"res://assets/gui/tutorial/gags/inventory_wedding.png",
	"res://assets/gui/tutorial/gags/inventory_squirt_flower.png",
	"res://assets/gui/tutorial/gags/inventory_glass_of_water.png",
	"res://assets/gui/tutorial/gags/inventory_water_gun.png",
	"res://assets/gui/tutorial/gags/inventory_seltzer_bottle.png",
	"res://assets/gui/tutorial/gags/inventory_firehose.png",
	"res://assets/gui/tutorial/gags/inventory_storm_cloud.png",
	"res://assets/gui/tutorial/gags/inventory_geyser.png",
	"res://assets/gui/tutorial/gags/inventory_flower_pot.png",
	"res://assets/gui/tutorial/gags/inventory_sandbag.png",
	"res://assets/gui/tutorial/gags/inventory_anvil.png",
	"res://assets/gui/tutorial/gags/inventory_weight.png",
	"res://assets/gui/tutorial/gags/inventory_safe_box.png",
	"res://assets/gui/tutorial/gags/inventory_piano.png",
	"res://assets/gui/tutorial/gags/inventory_ship.png",
]

var _loadout: ToonLoadout
var _before: Dictionary = {}
var _earned: Dictionary = {}
var _skip := false
var _ack_done := false
var _dialog: TextureRect
var _name: Label
var _quest_title: Label
var _quest_line: RichTextLabel
var _frames: Array[ColorRect] = []
var _fills: Array[ColorRect] = []
var _amounts: Array[Label] = []
var _tracks: Array[Label] = []
var _plus: Array[Label] = []
var _skip_button: TextureButton
var _skip_caption: Label
var _ack: TextureRect
var _ack_text: Label
var _ok: TextureButton
var _ok_caption: Label
var _toon_name := ""
var _settled: Dictionary = {}
var _new_title: Label
var _new_icon: TextureRect
var _new_left: Label
var _new_right: Label
var _merit_on := false
var _merit_frames: Array[ColorRect] = []
var _merit_fills: Array[ColorRect] = []
var _merit_amounts: Array[Label] = []
var _merit_names: Array[Label] = []
var _merit_plus: Array[Label] = []
var _merit_open: Array[bool] = [false, false, false, false, false]
var _merit_before: Array[int] = [0, 0, 0, 0, 0]
var _merit_added: Array[int] = [0, 0, 0, 0, 0]
var _merit_cap: Array[int] = [0, 0, 0, 0, 0]
var _promo_icon: TextureRect
var _promo_line: Label


func stop() -> void:
	_skip = true
	visible = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	var view := get_viewport()
	if not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_layout()
	visible = false


func present(toon_name: String, loadout: ToonLoadout, before: Dictionary, earned: Dictionary, quest_line: String, no_skip: bool, quests: Array = [], applied: bool = false, suit: Dictionary = {}) -> void:
	_loadout = loadout
	_before = before
	_earned = earned
	_toon_name = toon_name
	_settled = {}
	_skip = false
	_name.text = toon_name
	_skip_button.disabled = no_skip
	_read_suit(suit)
	_show_bars()
	visible = true
	_layout()
	var showed := false
	for track in ToonLoadout.TRACK_COUNT:
		if int(_earned.get(track, 0)) <= 0:
			continue
		showed = true
		if not _skip:
			await _tick(track)
		_settled[track] = true
		var start := int(_before.get(track, 0))
		var amount := int(_earned.get(track, 0))
		var gained: Array[int] = _new_levels(track, start, start + amount)
		for level in gained:
			# The VP movie shows points the cog fights already stored.
			if not applied:
				_give_gag(track, level)
			if _skip or applied:
				continue
			await _present_new_gag(track, level)
		if _skip:
			break
		# MovieTutorialReward. Only the Toontorial battle explains the next gag.
		if (gained.is_empty() or applied) and no_skip and amount > 0:
			var points := "point" if amount == 1 else "points"
			var goal := loadout.goal_for(track, start + amount)
			await _acknowledge("You received %d %s %s! When you get %d, you will get a new gag!" % [
				amount, ToonLoadout.TRACK_NAMES[track], points, goal,
			])
		if _skip:
			break
	if _skip and not applied:
		_grant_remaining()
	var parts: Array = []
	var found_parts: Variant = suit.get("parts", [])
	if found_parts is Array:
		parts = found_parts
	# A pink slip pays no gag experience. Owning a finished cog suit must not
	# skip this hold: the card would open and close before a frame is drawn.
	var merit_gain := false
	if _merit_on:
		for dept in _DEPT_FULL.size():
			if _merit_open[dept] and _merit_added[dept] > 0:
				merit_gain = true
				break
	if not showed and not _skip and not merit_gain and parts.is_empty():
		await _wait(2.5)
	if not _skip and merit_gain:
		await _tick_merits()
		for dept in _DEPT_FULL.size():
			if _skip:
				break
			if not _merit_open[dept] or _merit_added[dept] <= 0 or _merit_cap[dept] <= 0:
				continue
			if _merit_before[dept] + _merit_added[dept] < _merit_cap[dept]:
				continue
			if int(DisguisePage.suit_progress(dept).get("level", 0)) >= 49:
				continue
			await promotion_fanfare(dept)
			visible = true
			_show_bars()
	if not _skip and not parts.is_empty():
		await _show_parts(parts)
	if not _skip and not quest_line.is_empty():
		_show_quest(quest_line)
		await _wait(2.0)
	if not _skip and not quests.is_empty():
		await _tick_quests(quests)
	visible = false


func _tick(track: int) -> void:
	var start := int(_before.get(track, 0))
	var amount := int(_earned.get(track, 0))
	_plus[track].text = "+ %d" % amount
	_plus[track].visible = true
	var elapsed := 0.0
	while elapsed < 0.5:
		if _skip:
			elapsed = 0.5
		else:
			await get_tree().process_frame
			elapsed += get_process_delta_time()
		var shown := int(round(float(start) + clampf(elapsed / 0.5, 0.0, 1.0) * float(amount)))
		_paint(track, shown, true)
	_paint(track, start + amount, false)


## Experience.getNewGagIndexList, then RewardPanel.getNewGagIntervalList.
## A point this reward crossed, and any point this toon already reached
## without being given the gag. Another toon's card only shows a fresh cross.
func _new_levels(track: int, before: int, after: int) -> Array[int]:
	var found: Array[int] = []
	if _loadout == null:
		return found
	var pockets: Array = _loadout.pocket_unlocked()
	var missed_ok := not pockets.is_empty() and _owns_a_gag(pockets)
	for level in ToonLoadout.LEVEL_COUNT:
		var point := ToonLoadout.skill_at(track, level)
		if point <= 0:
			continue
		var crossed := before < point and after >= point
		var owned := false
		if track < pockets.size() and pockets[track] is Array and level < (pockets[track] as Array).size():
			owned = bool((pockets[track] as Array)[level])
		var missed := missed_ok and not owned and after >= point
		if crossed or missed:
			found.append(level)
	return found


func _owns_a_gag(pockets: Array) -> bool:
	for row in pockets:
		if not (row is Array):
			continue
		for owned in row:
			if bool(owned):
				return true
	return false


## InventoryBase.addItem. One of the gag, when the pocket and the pouch allow.
## A full pouch still marks the gag unlocked, and the card still plays.
func _give_gag(track: int, level: int) -> void:
	if _loadout == null or _loadout.pocket_unlocked().is_empty():
		return
	if _loadout.unlocked(track, level):
		return
	var count := _loadout.count_of(track, level)
	var pocket := count < _loadout.carry_limit(track, level)
	var pouch := level > ToonLoadout.LAST_REGULAR or _loadout.gag_count() < _loadout.max_carry
	if pocket and pouch:
		count += 1
	_loadout.set_gag(track, level, count, true)
	_loadout.save()


func _grant_remaining() -> void:
	if _loadout == null:
		return
	for track in ToonLoadout.TRACK_COUNT:
		var amount := int(_earned.get(track, 0))
		if amount <= 0:
			continue
		var start := int(_before.get(track, 0))
		for level in _new_levels(track, start, start + amount):
			_give_gag(track, level)


func _present_new_gag(track: int, level: int) -> void:
	_hide_track_bars()
	_new_title.text = "New %s gag for %s!" % [ToonLoadout.TRACK_NAMES[track], _toon_name]
	_new_title.visible = true
	var icon := _gag_texture(track, level)
	_new_icon.texture = icon
	_new_icon.visible = icon != null
	_new_left.text = ""
	_new_right.text = ""
	_new_left.visible = true
	_new_right.visible = true
	_layout()
	var cheers := _cheer_pair()
	await _wait(1.0)
	if _skip:
		_hide_new_gag()
		return
	_new_left.text = cheers[0]
	await _wait(1.0)
	if _skip:
		_hide_new_gag()
		return
	_new_right.text = cheers[1]
	await _wait(1.5)
	_hide_new_gag()
	_restore_bars()


func _cheer_pair() -> PackedStringArray:
	var first := randi() % _CHEERS.size()
	var second := randi() % (_CHEERS.size() - 1)
	if second >= first:
		second += 1
	return PackedStringArray([_CHEERS[first], _CHEERS[second]])


func _gag_texture(track: int, level: int) -> Texture2D:
	var index := track * ToonLoadout.LEVEL_COUNT + level
	if index < 0 or index >= _GAG_ICONS.size():
		return null
	var picture = load(_GAG_ICONS[index])
	return picture as Texture2D


func _hide_new_gag() -> void:
	if _new_title == null:
		return
	_new_title.visible = false
	_new_icon.visible = false
	_new_left.visible = false
	_new_right.visible = false


func _hide_track_bars() -> void:
	_quest_title.visible = false
	_quest_line.visible = false
	_hide_merit_bars()
	for track in ToonLoadout.TRACK_COUNT:
		_frames[track].visible = false
		_fills[track].visible = false
		_amounts[track].visible = false
		_tracks[track].visible = false
		_plus[track].visible = false


func _restore_bars() -> void:
	_hide_new_gag()
	_show_merit_bars()
	if _loadout == null:
		return
	for track in ToonLoadout.TRACK_COUNT:
		var open := _loadout.track_open(track)
		_frames[track].visible = open
		_fills[track].visible = open
		_amounts[track].visible = open
		_tracks[track].visible = open
		var filled := bool(_settled.get(track, false)) and int(_earned.get(track, 0)) > 0
		_plus[track].visible = open and filled
		if open:
			_paint(track, _bar_value(track), false)


func _bar_value(track: int) -> int:
	var start := int(_before.get(track, 0))
	if bool(_settled.get(track, false)):
		return start + int(_earned.get(track, 0))
	if _loadout != null:
		return int(_before.get(track, _loadout.experience_of(track)))
	return start


func _acknowledge(text: String) -> void:
	_ack_done = false
	_ack_text.text = text
	_show_ack(true)
	_layout()
	while not _ack_done and not _skip:
		await get_tree().process_frame
	_show_ack(false)


func _show_ack(shown: bool) -> void:
	_ack.visible = shown
	_ack_text.visible = shown
	_ok.visible = shown
	_ok_caption.visible = shown


func _wait(seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds and not _skip:
		await get_tree().process_frame
		elapsed += get_process_delta_time()


func _show_bars() -> void:
	_hide_new_gag()
	_quest_title.visible = false
	_quest_line.visible = false
	_quest_line.bbcode_enabled = false
	_show_merit_bars()
	for track in ToonLoadout.TRACK_COUNT:
		var open := _loadout != null and _loadout.track_open(track)
		_frames[track].visible = open
		_fills[track].visible = open
		_amounts[track].visible = open
		_tracks[track].visible = open
		_plus[track].visible = false
		if open:
			_paint(track, int(_before.get(track, _loadout.experience_of(track))), false)


func _show_quest(line: String) -> void:
	_hide_merit_bars()
	for track in ToonLoadout.TRACK_COUNT:
		_frames[track].visible = false
		_fills[track].visible = false
		_amounts[track].visible = false
		_tracks[track].visible = false
		_plus[track].visible = false
	_quest_title.visible = true
	var title := "ToonTasks"
	var body := line
	var recovered := line.contains("Items Recovered:")
	var missed := line.contains("Items Not Recovered:")
	if recovered or missed:
		title = "Items Recovered" if recovered else "Items Not Recovered"
		var names := PackedStringArray()
		for row in line.split("\n"):
			var text := row
			if text.begins_with("Items Recovered:"):
				text = text.trim_prefix("Items Recovered:")
			elif text.begins_with("Items Not Recovered:"):
				text = text.trim_prefix("Items Not Recovered:")
			text = text.strip_edges()
			if not text.is_empty():
				names.append(text)
		body = "\n".join(names)
	_quest_title.text = title
	_quest_line.bbcode_enabled = false
	_quest_line.add_theme_color_override("default_color", _DONE)
	_quest_line.text = body
	_quest_line.visible = true
	_layout()


## RewardPanel.getQuestIntervalList. Each task ticks from its old count.
func _tick_quests(quests: Array) -> void:
	for track in ToonLoadout.TRACK_COUNT:
		_frames[track].visible = false
		_fills[track].visible = false
		_amounts[track].visible = false
		_tracks[track].visible = false
		_plus[track].visible = false
	_quest_title.text = "ToonTasks"
	_quest_title.visible = true
	_quest_line.bbcode_enabled = true
	_quest_line.add_theme_color_override("default_color", _INK)
	_quest_line.visible = true
	_quest_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var shown: Array = []
	for item in quests:
		shown.append(int((item as Dictionary).get("before", 0)))
	_paint_quests(quests, shown)
	_layout()
	for index in quests.size():
		var gain: Dictionary = quests[index]
		var start := int(gain.get("before", 0))
		var finish := int(gain.get("after", start))
		var elapsed := 0.0
		while elapsed < 0.5:
			if _skip:
				elapsed = 0.5
			else:
				await get_tree().process_frame
				elapsed += get_process_delta_time()
			var along := clampf(elapsed / 0.5, 0.0, 1.0)
			shown[index] = int(round(float(start) + along * float(finish - start)))
			_paint_quests(quests, shown)
		if _skip:
			break
	await _wait(0.5)


func _paint_quests(quests: Array, shown: Array) -> void:
	var lines: PackedStringArray = PackedStringArray()
	for index in quests.size():
		var gain: Dictionary = quests[index]
		var progress := int(shown[index]) if index < shown.size() else int(gain.get("after", 0))
		lines.append(_quest_sentence(gain, progress))
	_quest_line.text = "\n".join(lines)


func _quest_sentence(gain: Dictionary, progress: int) -> String:
	var title := String(gain.get("title", ""))
	var goal := int(gain.get("goal", 1))
	var done := progress >= goal
	var tail := ""
	if done:
		tail = "Complete"
	elif goal > 1:
		tail = "%d of %d %s" % [progress, goal, String(gain.get("word", "defeated"))]
	var text := title if tail.is_empty() else "%s : %s" % [title, tail]
	var color := "004c00" if done else "000000"
	return "[color=#%s]%s[/color]" % [color, text]


func _read_suit(suit: Dictionary) -> void:
	_merit_on = false
	for dept in _DEPT_FULL.size():
		_merit_open[dept] = false
		_merit_before[dept] = 0
		_merit_added[dept] = 0
		_merit_cap[dept] = 0
	if not bool(suit.get("local", false)):
		return
	var gained := {}
	for item in suit.get("merits", []):
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var dept := int(row.get("dept", -1))
		if dept < 0 or dept >= _DEPT_FULL.size():
			continue
		if not gained.has(dept):
			gained[dept] = row.duplicate()
		else:
			var have: Dictionary = gained[dept]
			have["added"] = int(have.get("added", 0)) + int(row.get("added", 0))
			have["after"] = int(row.get("after", have.get("after", 0)))
			gained[dept] = have
	for dept in _DEPT_FULL.size():
		var state := DisguisePage.meter(dept)
		if not bool(state.get("complete", false)):
			continue
		_merit_on = true
		_merit_open[dept] = true
		var row: Dictionary = gained.get(dept, {})
		_merit_cap[dept] = int(row.get("cap", state.get("cap", 0)))
		_merit_added[dept] = int(row.get("added", 0))
		_merit_before[dept] = int(row.get("before", state.get("have", 0)))


func _show_merit_bars() -> void:
	for dept in _DEPT_FULL.size():
		var open := _merit_on and _merit_open[dept]
		if dept >= _merit_frames.size():
			continue
		_merit_frames[dept].visible = open
		_merit_fills[dept].visible = open
		_merit_amounts[dept].visible = open
		_merit_names[dept].visible = open
		_merit_plus[dept].visible = open and _merit_added[dept] > 0
		if open:
			_merit_plus[dept].text = "+ %d" % _merit_added[dept]
			_paint_merit(dept, _merit_before[dept], false)


func _hide_merit_bars() -> void:
	for dept in _merit_frames.size():
		_merit_frames[dept].visible = false
		_merit_fills[dept].visible = false
		_merit_amounts[dept].visible = false
		_merit_names[dept].visible = false
		_merit_plus[dept].visible = false


func _tick_merits() -> void:
	var any := false
	for dept in _DEPT_FULL.size():
		if _merit_open[dept] and _merit_added[dept] > 0:
			any = true
	if not any:
		return
	var elapsed := 0.0
	while elapsed < 0.5:
		if _skip:
			elapsed = 0.5
		else:
			await get_tree().process_frame
			elapsed += get_process_delta_time()
		var blend := clampf(elapsed / 0.5, 0.0, 1.0)
		for dept in _DEPT_FULL.size():
			if not _merit_open[dept] or _merit_added[dept] <= 0:
				continue
			var shown := int(round(float(_merit_before[dept]) + blend * float(_merit_added[dept])))
			_paint_merit(dept, shown, true)
	for dept in _DEPT_FULL.size():
		if _merit_open[dept]:
			_paint_merit(dept, _merit_before[dept] + _merit_added[dept], false)
	await _wait(0.4)


func _paint_merit(dept: int, shown: int, hot: bool) -> void:
	var color := _DEPT_COLORS[dept]
	_merit_frames[dept].color = Color(color.r * 0.7, color.g * 0.7, color.b * 0.7)
	_merit_fills[dept].color = color if hot else Color(color.r * 0.8, color.g * 0.8, color.b * 0.8)
	var cap := maxi(_merit_cap[dept], 1)
	var ratio := 1.0 if _merit_cap[dept] <= 0 else clampf(float(shown) / float(cap), 0.0, 1.0)
	var frame := _merit_frames[dept]
	var pad := Vector2(frame.size.x * 0.02, frame.size.y * 0.133)
	_merit_fills[dept].position = pad
	_merit_fills[dept].size = Vector2(maxf(frame.size.x - pad.x * 2.0, 0.0) * ratio, maxf(frame.size.y - pad.y * 2.0, 0.0))
	if _merit_cap[dept] <= 0:
		_merit_amounts[dept].text = "Maxed"
	elif shown >= _merit_cap[dept]:
		_merit_amounts[dept].text = "Ready for promotion!"
	else:
		_merit_amounts[dept].text = "%d/%d %s" % [shown, _merit_cap[dept], _MERIT_WORDS[dept]]


func promotion_fanfare(dept: int) -> void:
	# RewardPanel.promotion. The department icon sits for two seconds.
	var index := clampi(dept, 0, _DEPT_FULL.size() - 1)
	_hide_track_bars()
	_hide_merit_bars()
	_hide_new_gag()
	_name.visible = false
	_quest_title.visible = false
	_quest_line.visible = false
	_skip_button.visible = false
	_skip_caption.visible = false
	_promo_line.text = "Ready for promotion in %s  track!" % _DEPT_FULL[index]
	_promo_line.visible = true
	_promo_icon.texture = load(_DEPT_ICONS[index])
	_promo_icon.visible = true
	_dialog.visible = true
	visible = true
	_layout()
	await _wait(2.0)
	_promo_line.visible = false
	_promo_icon.visible = false
	_name.visible = true
	_skip_button.visible = true
	_skip_caption.visible = true
	visible = false


func _show_parts(parts: Array) -> void:
	_hide_track_bars()
	_quest_title.text = "You gained a Cog disguise part!"
	_quest_title.visible = true
	_quest_line.bbcode_enabled = false
	_quest_line.add_theme_color_override("default_color", _INK)
	_quest_line.visible = true
	_layout()
	for item in parts:
		if _skip:
			break
		_quest_line.text = String(item)
		await _wait(1.0)
	_quest_title.visible = false
	_quest_line.visible = false


func _paint(track: int, shown: int, hot: bool) -> void:
	var goal := 1
	if _loadout != null:
		goal = maxi(_loadout.goal_for(track, shown), 1)
	var color: Color = ToonLoadout.TRACK_COLORS[track]
	_frames[track].color = Color(color.r * 0.7, color.g * 0.7, color.b * 0.7)
	var ink := color if hot else Color(color.r * 0.8, color.g * 0.8, color.b * 0.8)
	_fills[track].color = ink
	var ratio := clampf(float(shown) / float(goal), 0.0, 1.0)
	var frame := _frames[track]
	var pad := Vector2(frame.size.x * 0.02, frame.size.y * 0.133)
	_fills[track].position = pad
	_fills[track].size = Vector2(maxf(frame.size.x - pad.x * 2.0, 0.0) * ratio, maxf(frame.size.y - pad.y * 2.0, 0.0))
	_amounts[track].text = "%d/%d" % [shown, goal]


func _build() -> void:
	_dialog = _picture(_DIALOG)
	_dialog.modulate = _CREAM
	_name = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_quest_title = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_quest_title.text = "ToonTasks"
	_quest_title.visible = false
	_promo_line = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_promo_line.visible = false
	_promo_icon = TextureRect.new()
	_promo_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_promo_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_promo_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_promo_icon.visible = false
	add_child(_promo_icon)
	_quest_line = RichTextLabel.new()
	_quest_line.bbcode_enabled = false
	_quest_line.scroll_active = false
	_quest_line.fit_content = false
	_quest_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quest_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_line.add_theme_font_override("normal_font", ToonGui.font())
	_quest_line.add_theme_color_override("default_color", _DONE)
	_quest_line.visible = false
	add_child(_quest_line)
	for track in ToonLoadout.TRACK_COUNT:
		var frame := ColorRect.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.visible = false
		add_child(frame)
		var fill := ColorRect.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(fill)
		var amount := _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
		var title := _ink_label(HORIZONTAL_ALIGNMENT_RIGHT)
		title.text = ToonLoadout.TRACK_NAMES[track].to_upper()
		var plus := _ink_label(HORIZONTAL_ALIGNMENT_LEFT)
		plus.visible = false
		_frames.append(frame)
		_fills.append(fill)
		_amounts.append(amount)
		_tracks.append(title)
		_plus.append(plus)
	for dept in _DEPT_FULL.size():
		var frame := ColorRect.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.visible = false
		add_child(frame)
		var fill := ColorRect.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(fill)
		var amount := _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
		amount.clip_text = true
		amount.visible = false
		var title := _ink_label(HORIZONTAL_ALIGNMENT_RIGHT)
		title.text = _DEPT_NAMES[dept]
		title.visible = false
		var plus := _ink_label(HORIZONTAL_ALIGNMENT_LEFT)
		plus.visible = false
		_merit_frames.append(frame)
		_merit_fills.append(fill)
		_merit_amounts.append(amount)
		_merit_names.append(title)
		_merit_plus.append(plus)
	_skip_button = TextureButton.new()
	_skip_button.texture_normal = _SKIP_UP
	_skip_button.texture_pressed = _SKIP_DOWN
	_skip_button.texture_hover = _SKIP_OVER
	_skip_button.texture_disabled = _SKIP_OFF
	_skip_button.ignore_texture_size = true
	_skip_button.stretch_mode = TextureButton.STRETCH_SCALE
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_button.pressed.connect(_press_skip)
	ToonGui.button_sounds(_skip_button)
	add_child(_skip_button)
	_skip_caption = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_skip_caption.text = "Skip"
	_skip_caption.visible = false
	ToonGui.style_label(_skip_caption, Color(1, 1, 1), 16, _INK, 2)
	_skip_button.mouse_entered.connect(func() -> void:
		_skip_caption.visible = not _skip_button.disabled
	)
	_skip_button.mouse_exited.connect(func() -> void:
		_skip_caption.visible = false
	)
	_ack = _picture(_DIALOG)
	_ack.modulate = _CREAM
	_ack.mouse_filter = Control.MOUSE_FILTER_STOP
	_ack.visible = false
	_ack.z_index = 2
	_ack_text = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_ack_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ack_text.z_index = 3
	_ack_text.visible = false
	_ok = TextureButton.new()
	_ok.texture_normal = _OK_UP
	_ok.texture_pressed = _OK_DOWN
	_ok.texture_hover = _OK_HOVER
	_ok.ignore_texture_size = true
	_ok.stretch_mode = TextureButton.STRETCH_SCALE
	_ok.focus_mode = Control.FOCUS_NONE
	_ok.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ok.z_index = 3
	_ok.visible = false
	_ok.pressed.connect(_press_ok)
	ToonGui.button_sounds(_ok)
	add_child(_ok)
	_ok_caption = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_ok_caption.text = "OK"
	_ok_caption.z_index = 3
	_ok_caption.visible = false
	_new_title = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_new_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_new_title.visible = false
	_new_icon = TextureRect.new()
	_new_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_new_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_new_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_icon.visible = false
	add_child(_new_icon)
	_new_left = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_new_left.visible = false
	_new_right = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_new_right.visible = false


func _picture(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _ink_label(align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ToonGui.style_label(label, _INK, 16, Color(0, 0, 0, 0), 0)
	add_child(label)
	return label


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	position = Vector2.ZERO
	size = view
	_put(_dialog, _DIALOG_AT, _DIALOG_SIZE)
	_style(_name, 0.0, _PANEL_Z + 0.3, 1.5, 0.08, HORIZONTAL_ALIGNMENT_CENTER)
	_style(_quest_title, 0.0, _PANEL_Z + 0.2, 1.2, 0.06, HORIZONTAL_ALIGNMENT_CENTER)
	# promotionFrame text sits at local z -0.46, and the icon at z -0.225, scale 0.33.
	_style(_promo_line, 0.0, _PANEL_Z + 0.24 - 0.46, 1.6, 0.06, HORIZONTAL_ALIGNMENT_CENTER)
	_put(_promo_icon, Vector2(0.0, _PANEL_Z + 0.24 - 0.225), Vector2(0.33, 0.33))
	_place_quest_line()
	var shift := _SUIT_SHIFT if _merit_on else 0.0
	for dept in _merit_frames.size():
		var merit_z := _MERIT_Z0 - _ROW * float(dept)
		_put(_merit_frames[dept], Vector2(_MERIT_BAR_X, merit_z), _MERIT_BAR_SIZE)
		_style(_merit_names[dept], _MERIT_NAME_X, merit_z - 0.02, 0.42, 0.05, HORIZONTAL_ALIGNMENT_RIGHT)
		_style(_merit_plus[dept], _MERIT_PLUS_X, merit_z - 0.02, 0.22, 0.045, HORIZONTAL_ALIGNMENT_LEFT)
		_style(_merit_amounts[dept], _MERIT_BAR_X, merit_z, _MERIT_BAR_SIZE.x * 0.9, 0.038, HORIZONTAL_ALIGNMENT_CENTER)
		if _merit_frames[dept].visible:
			_paint_merit(dept, _merit_before[dept], false)
	for track in ToonLoadout.TRACK_COUNT:
		var row_z := _FRAME_Z - _ROW * float(track)
		_put(_frames[track], Vector2(_BAR_AT.x - shift, row_z), _BAR_SIZE)
		_style(_tracks[track], _FRAME_X - 0.08 - shift, row_z - 0.02, 0.42, 0.05, HORIZONTAL_ALIGNMENT_RIGHT)
		_style(_plus[track], _FRAME_X + 0.86 - shift, row_z - 0.02, 0.35, 0.05, HORIZONTAL_ALIGNMENT_LEFT)
		_style(_amounts[track], _BAR_AT.x - shift, row_z, _BAR_SIZE.x, 0.045, HORIZONTAL_ALIGNMENT_CENTER)
		if _loadout != null and _frames[track].visible:
			_paint(track, _shown(track), false)
	_put(_skip_button, _SKIP_AT, _SKIP_SIZE)
	_style(_skip_caption, _SKIP_AT.x, _SKIP_AT.y - 0.109, 0.4, 0.078, HORIZONTAL_ALIGNMENT_CENTER)
	# Movie.playTutorialReward places the acknowledge dialog at (0.65, 0.5), scale 0.8.
	var ack_at := Vector2(0.65, 0.42)
	var ack_size := Vector2(_CARD_W * 0.8, _CARD_H * 0.62)
	_put(_ack, ack_at, ack_size)
	_style(_ack_text, ack_at.x, ack_at.y + 0.08, ack_size.x * 0.72, 0.056, HORIZONTAL_ALIGNMENT_CENTER)
	# Three wrapped lines. _style sizes a single line, so open the box back up.
	var text_box := Vector2(ack_size.x * 0.72, 0.22)
	ToonGui.place(_ack_text, size, ack_at.x, ack_at.y + 0.06, text_box.x, text_box.y)
	_ack_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ack_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(_ok, ack_at + Vector2(0.0, -0.16), Vector2(0.1, 0.1))
	_style(_ok_caption, ack_at.x, ack_at.y - 0.24, 0.3, 0.05, HORIZONTAL_ALIGNMENT_CENTER)
	# newGagFrame sits on the panel. The caption is under the icon, and the
	# two cheers land on either side of it.
	if _new_title != null:
		_style(_new_title, 0.0, 0.34, 1.4, 0.06, HORIZONTAL_ALIGNMENT_CENTER)
		_new_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_put(_new_icon, Vector2(0.0, 0.58), Vector2(0.36, 0.36))
		_style(_new_left, -0.42, 0.66, 0.55, 0.06, HORIZONTAL_ALIGNMENT_CENTER)
		_style(_new_right, 0.42, 0.66, 0.55, 0.06, HORIZONTAL_ALIGNMENT_CENTER)


func _shown(track: int) -> int:
	if _plus[track].visible:
		return int(_before.get(track, 0)) + int(_earned.get(track, 0))
	return int(_before.get(track, _loadout.experience_of(track)))


func _place_quest_line() -> void:
	# RewardPanel quest labels are text_scale 0.05, left aligned at x -0.85,
	# and each following task sits 0.1 lower. Four is the carry limit.
	var text_scale := 0.05
	var px := maxi(int(round(text_scale * size.y * 0.5)), 1)
	var font := ToonGui.font()
	_quest_line.add_theme_font_override("normal_font", font)
	_quest_line.add_theme_font_size_override("normal_font_size", px)
	_quest_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_quest_line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var unit := size.y * 0.5
	var step := int(round(0.1 * unit))
	var gap := maxi(step - font.get_height(px), 0)
	_quest_line.add_theme_constant_override("line_separation", gap)
	_quest_line.add_theme_constant_override("paragraph_separation", gap)
	var lines := 4
	var height := text_scale * 1.45 + 0.1 * float(lines - 1)
	var center := _PANEL_Z + text_scale * 1.075 - height * 0.5
	ToonGui.place(_quest_line, size, -0.1, center, 1.5, height)


func _style(label: Label, x: float, baseline: float, width: float, text_scale: float, align: HorizontalAlignment) -> void:
	var px := maxi(int(round(text_scale * size.y * 0.5)), 1)
	if label == _skip_caption:
		ToonGui.style_label(label, Color(1, 1, 1), px, _INK, maxi(int(round(float(px) * 0.16)), 1))
	else:
		ToonGui.style_label(label, _INK, px, Color(0, 0, 0, 0), 0)
	label.horizontal_alignment = align
	ToonGui.place(label, size, x, baseline + text_scale * 0.35, width, text_scale * 1.45)


func _put(control: Control, center: Vector2, box: Vector2) -> void:
	ToonGui.place(control, size, center.x, center.y, box.x, box.y)


func _press_skip() -> void:
	_skip = true
	_ack_done = true


func _press_ok() -> void:
	_ack_done = true
