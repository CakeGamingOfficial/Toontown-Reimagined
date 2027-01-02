class_name RewardPanel
extends Control

## RewardPanel. What a battle earned: gag points, promotion money, ToonTasks and new
## gags, one page after another. The labels and frames hold what each page says, and
## _draw_board draws it all in the bright card look the rest of the screen uses.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _SKIP_UP := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionUp.png")
const _SKIP_DOWN := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionDown.png")
const _SKIP_OVER := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionRollOver.png")
const _SKIP_OFF := preload("res://assets/gui/battle/tt_t_gui_gen_skipSectionDisabled.png")

const _CARD_W := 1.1122
const _CARD_H := 1.1861
# The card, in units of 1/720 of the window's height. It is wider when the Cog suits
# stand beside the gags.
const _WIDE := 640.0
const _SUIT_WIDE := 850.0
const _TALL := 344.0
const _TOP := 14.0
const _FIRST_ROW := 74.0
const _ROWS_TALL := 246.0
## More ToonTasks than this go side by side on a wider card.
const _ONE_COLUMN := 5
const _TITLE_INK := Color(1.0, 0.94, 0.3)
const _BLUE := Color(0.2, 0.5, 0.95)
const _GREEN := Color(0.25, 0.75, 0.25)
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
const _CREAM := Color(1.0, 1.0, 0.75, 1.0)
const _INK := Color(0.0, 0.0, 0.0, 1.0)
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
var _board: Control
var _age := 0.0
## How full each bar is, gags first and then the suits, and whether it is filling now.
var _full: Array[float] = []
var _hot: Array[bool] = []
## The ToonTask page: [title, count, goal, done, note, picture, gained, taskline]. A goal of nought has no bar.
var _tasks: Array[Array] = []
const _LINE_ICONS := preload("res://scenes/quests/task_icons.gd")
var _name: Label
var _quest_title: Label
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


## How long the card stays when the Toon earned no gag points.
var empty_hold := 2.5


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
		await _wait(empty_hold)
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
	var sprockets := int(suit.get("sprockets", 0))
	if not _skip and sprockets > 0:
		await _show_sprockets(sprockets)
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
	var pouch := level > ToonLoadout.LAST_REGULAR or _loadout.gag_count() < _loadout.pouch_size()
	if pocket and pouch:
		count += 1
	_loadout.set_gag(track, level, count, true)
	_loadout.save()


## The new gags of a battle that shows no card.
func grant_only(loadout: ToonLoadout, before: Dictionary, earned: Dictionary) -> void:
	_loadout = loadout
	_before = before
	_earned = earned
	_grant_remaining()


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
	_tasks.clear()
	for row: String in body.split("\n"):
		_tasks.append([row, 0, 0, not missed])
	_layout()


## RewardPanel.getQuestIntervalList. Every task the Toon holds is listed, and the ones this
## battle moved tick up from their old count.
func _tick_quests(quests: Array) -> void:
	for track in ToonLoadout.TRACK_COUNT:
		_frames[track].visible = false
		_fills[track].visible = false
		_amounts[track].visible = false
		_tracks[track].visible = false
		_plus[track].visible = false
	_quest_title.text = "ToonTasks"
	_quest_title.visible = true
	var shown: Array = []
	for item in quests:
		shown.append(int((item as Dictionary).get("before", 0)))
	_paint_quests(quests, shown)
	_layout()
	for index in quests.size():
		var gain: Dictionary = quests[index]
		var start := int(gain.get("before", 0))
		var finish := int(gain.get("after", start))
		if finish <= start:
			continue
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
	# Long enough to read them all. Skip closes it sooner.
	await _wait(1.0 + 0.2 * quests.size())


func _paint_quests(quests: Array, shown: Array) -> void:
	_tasks.clear()
	for index in quests.size():
		var gain: Dictionary = quests[index]
		var progress := int(shown[index]) if index < shown.size() else int(gain.get("after", 0))
		var goal := int(gain.get("goal", 1))
		var ready := bool(gain.get("ready", false)) and progress >= int(gain.get("after", 0))
		var plus := int(gain.get("after", 0)) - int(gain.get("before", 0))
		_tasks.append([String(gain.get("title", "")), progress, goal, ready, String(gain.get("note", "")), gain.get("picture"), plus, gain.get("line")])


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
	var cap := maxi(_merit_cap[dept], 1)
	var ratio := 1.0 if _merit_cap[dept] <= 0 else clampf(float(shown) / float(cap), 0.0, 1.0)
	_full[ToonLoadout.TRACK_COUNT + dept] = ratio
	_hot[ToonLoadout.TRACK_COUNT + dept] = hot
	if _merit_cap[dept] <= 0:
		_merit_amounts[dept].text = "Maxed"
	elif shown >= _merit_cap[dept]:
		_merit_amounts[dept].text = "Ready for promotion!"
	else:
		_merit_amounts[dept].text = "%d / %d" % [shown, _merit_cap[dept]]


func promotion_fanfare(dept: int) -> void:
	# RewardPanel.promotion. The department icon sits for two seconds.
	var index := clampi(dept, 0, _DEPT_FULL.size() - 1)
	_hide_track_bars()
	_hide_merit_bars()
	_hide_new_gag()
	_name.visible = false
	_quest_title.visible = false
	_skip_button.visible = false
	_skip_caption.visible = false
	_promo_line.text = "Ready for promotion in the %s track!" % _DEPT_FULL[index]
	_promo_line.visible = true
	_promo_icon.texture = load(_DEPT_ICONS[index])
	_promo_icon.visible = true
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
	_layout()
	for item in parts:
		if _skip:
			break
		_tasks.assign([[String(item), 0, 0, true]])
		await _wait(1.0)
	_quest_title.visible = false


## A beaten Field Office pays these. They are already saved.
func _show_sprockets(count: int) -> void:
	_hide_track_bars()
	_new_title.text = "You earned %d %s!" % [count, "Sprocket" if count == 1 else "Sprockets"]
	_new_icon.texture = _FORM.icon("sprocket")
	_new_left.text = ""
	_new_right.text = ""
	for part: CanvasItem in [_new_title, _new_icon, _new_left, _new_right]:
		part.visible = true
	_layout()
	await _wait(2.5)
	_hide_new_gag()


func _paint(track: int, shown: int, hot: bool) -> void:
	var goal := 1
	if _loadout != null:
		goal = maxi(_loadout.goal_for(track, shown), 1)
	_full[track] = clampf(float(shown) / float(goal), 0.0, 1.0)
	_hot[track] = hot
	_amounts[track].text = "%d / %d" % [shown, goal]


func _build() -> void:
	_full.resize(ToonLoadout.TRACK_COUNT + _DEPT_FULL.size())
	_hot.resize(_full.size())
	_board = Control.new()
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	_name = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_quest_title = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_quest_title.text = "ToonTasks"
	_quest_title.visible = false
	_promo_line = _ink_label(HORIZONTAL_ALIGNMENT_CENTER)
	_promo_line.visible = false
	_promo_icon = TextureRect.new()
	_promo_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_promo_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_promo_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_promo_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_promo_icon.visible = false
	add_child(_promo_icon)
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
	# These only hold what the board draws.
	for held: Node in get_children():
		if held is CanvasItem and held not in [_skip_button, _skip_caption, _ack, _ack_text, _ok, _ok_caption]:
			(held as CanvasItem).modulate.a = 0.0
	add_child(_board)
	move_child(_board, 0)


func _picture(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(rect)
	return rect


func _ink_label(align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A clipped label keeps the width it is given. fit_width makes the words fit it.
	label.clip_text = true
	ToonGui.style_label(label, _INK, 16, Color(0, 0, 0, 0), 0)
	add_child(label)
	return label


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	position = Vector2.ZERO
	size = view
	var u := view.y / 720.0
	var side := 44.0 * u
	_skip_button.size = Vector2(side, side)
	_skip_button.position = Vector2(view.x * 0.5 + (_wide() * 0.5 - 20.0) * u - side, (_TOP + _TALL - 18.0) * u - side)
	_skip_caption.size = Vector2(side * 2.0, side * 0.5)
	_skip_caption.position = _skip_button.position + Vector2(-side * 0.5, side)
	ToonGui.style_label(_skip_caption, Color.WHITE, maxi(roundi(20.0 * u), 1), _INK, maxi(roundi(4.0 * u), 1))
	# Movie.playTutorialReward places the acknowledge dialog at (0.65, 0.5), scale 0.8.
	var ack_at := Vector2(0.65, 0.42)
	var ack_size := Vector2(_CARD_W * 0.8, _CARD_H * 0.8)
	_put(_ack, ack_at, ack_size)
	_style(_ack_text, ack_at.x, ack_at.y + 0.08, ack_size.x * 0.72, 0.056, HORIZONTAL_ALIGNMENT_CENTER)
	# Up to five wrapped lines. _style sizes a single line, so open the box back up.
	var text_box := Vector2(ack_size.x * 0.76, 0.36)
	ToonGui.place(_ack_text, size, ack_at.x, ack_at.y + 0.06, text_box.x, text_box.y)
	_ack_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ack_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(_ok, ack_at + Vector2(0.0, -0.16), Vector2(0.1, 0.1))
	_style(_ok_caption, ack_at.x, ack_at.y - 0.24, 0.3, 0.05, HORIZONTAL_ALIGNMENT_CENTER)


func _wide() -> float:
	return _SUIT_WIDE if _merit_on or _side_by_side() else _WIDE


func _side_by_side() -> bool:
	return _quest_title.visible and _tasks.size() > _ONE_COLUMN


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_age = 0.0
		return
	_age += delta
	_board.queue_redraw()


# The board. Everything under here is in 1/720 of the window's height, from the
# middle of the top edge of the screen.


func _draw_board() -> void:
	var u := size.y / 720.0
	# It pops up with a little bounce.
	var grown := 1.0
	if _age < 0.3:
		var t := _age / 0.3
		grown = 1.0 + 2.2 * pow(t - 1.0, 3.0) + 1.2 * pow(t - 1.0, 2.0)
	var hub := Vector2(size.x * 0.5, (_TOP + _TALL * 0.5) * u)
	_board.draw_set_transform(hub * (1.0 - grown) + Vector2(size.x * 0.5, 0.0) * grown, 0.0, Vector2.ONE * u * grown)
	var wide := _wide()
	var card := Rect2(-wide * 0.5, _TOP, wide, _TALL)
	_ART.card(_board, card, 34.0, _BLUE, 9.0)
	var page := card.grow(-15.0)
	_ART.blob(_board, page, 22.0, Color(1.0, 1.0, 0.94), Color(1.0, 0.95, 0.72))
	if _promo_line.visible:
		_draw_prize(_promo_icon.texture, _promo_line.text, 188.0)
	elif _new_title.visible:
		_draw_prize(_new_icon.texture, _new_title.text, 188.0)
		_cheer(_new_left.text, -1.0)
		_cheer(_new_right.text, 1.0)
	elif _quest_title.visible:
		_draw_tasks(page)
	else:
		_draw_bars(page)
	_draw_ribbon(wide)
	_draw_confetti(wide)
	_board.draw_set_transform(Vector2.ZERO)


func _draw_ribbon(wide: float) -> void:
	var words := _name.text if _name.visible else "Hooray!"
	if _quest_title.visible and not _promo_line.visible:
		words = _quest_title.text
	var half := minf(wide * 0.5 - 60.0, 240.0)
	var red := Color(0.92, 0.22, 0.28)
	for side: float in [-1.0, 1.0]:
		var tail := PackedVector2Array([Vector2(side * (half - 20.0), 28.0), Vector2(side * (half + 34.0), 28.0), Vector2(side * (half + 20.0), 46.0), Vector2(side * (half + 34.0), 64.0), Vector2(side * (half - 20.0), 64.0)])
		_board.draw_colored_polygon(tail, red.darkened(0.35))
	var band := Rect2(-half, 16.0, half * 2.0, 42.0)
	_ART.blob(_board, Rect2(band.position + Vector2(0.0, 4.0), band.size), 10.0, Color(0.0, 0.0, 0.0, 0.25), Color(0.0, 0.0, 0.0, 0.25))
	_ART.blob(_board, band, 10.0, red.lightened(0.25), red.darkened(0.08))
	_ART.blob(_board, Rect2(band.position + Vector2(8.0, 4.0), Vector2(band.size.x - 16.0, 9.0)), 4.5, Color(1.0, 1.0, 1.0, 0.35), Color(1.0, 1.0, 1.0, 0.05))
	_ART.write(_board, words, band.get_center(), 27, band.size.x - 30.0, _TITLE_INK, red.darkened(0.65), 7)


func _draw_bars(page: Rect2) -> void:
	var gags: Array[int] = []
	for track in ToonLoadout.TRACK_COUNT:
		if _frames[track].visible:
			gags.append(track)
	var suits: Array[int] = []
	for dept in _DEPT_FULL.size():
		if _merit_frames[dept].visible:
			suits.append(dept)
	var right := page.end.x - 14.0
	if not suits.is_empty():
		right = page.position.x + page.size.x * 0.5 - 8.0
		var line := page.position.x + page.size.x * 0.5
		for step in 12:
			_board.draw_circle(Vector2(line, 84.0 + step * 19.5), 2.2, Color(_BLUE, 0.45), true, -1.0, true)
	for index in gags.size():
		var track := gags[index]
		var color: Color = ToonLoadout.TRACK_COLORS[track]
		_draw_bar(page.position.x + 14.0, right, index, gags.size(), color, _gag_texture(track, 0), ToonLoadout.TRACK_NAMES[track], _amounts[track].text, _full[track], _hot[track], _plus[track].text if _plus[track].visible else "")
	for index in suits.size():
		var dept := suits[index]
		var which := ToonLoadout.TRACK_COUNT + dept
		_draw_bar(page.position.x + page.size.x * 0.5 + 10.0, page.end.x - 10.0, index, suits.size(), _DEPT_COLORS[dept], load(_DEPT_ICONS[dept]), _MERIT_WORDS[dept], _merit_amounts[dept].text, _full[which], _hot[which], _merit_plus[dept].text if _merit_plus[dept].visible else "")


func _draw_bar(left: float, right: float, index: int, count: int, color: Color, picture: Texture2D, title: String, amount: String, full: float, hot: bool, plus: String) -> void:
	var step := minf(_ROWS_TALL / count, 44.0)
	var y := _FIRST_ROW + (_ROWS_TALL - step * count) * 0.5 + step * (index + 0.5)
	if index % 2 == 0:
		_ART.blob(_board, Rect2(left - 4.0, y - step * 0.48, right - left + 8.0, step * 0.96), 10.0, Color(_BLUE, 0.08), Color(_BLUE, 0.08))
	_ART.medal(_board, Vector2(left + 17.0, y), minf(step * 0.47, 18.0), color, picture)
	var ink := color.darkened(0.55)
	ink.s = minf(ink.s * 1.3, 1.0)
	var named := 92.0
	_ART.write(_board, title, Vector2(left + 40.0, y), 19, named - 6.0, ink, Color.WHITE, 4, 0.0)
	var tube := Rect2(left + 40.0 + named, y - 9.0, right - left - 40.0 - named - 72.0, 18.0)
	_ART.bar(_board, tube, full, 0.0, color.lightened(0.25) if hot else color)
	_ART.write(_board, amount, tube.get_center(), 16, tube.size.x - 10.0, Color.WHITE, _ART.INK, 5)
	if plus != "":
		var badge := Rect2(right - 64.0, y - 12.0, 64.0, 24.0)
		if hot:
			badge = badge.grow(2.0)
		_ART.blob(_board, badge, 12.0, _GREEN.darkened(0.35), _GREEN.darkened(0.45))
		_ART.blob(_board, badge.grow(-2.0), 10.0, _GREEN.lightened(0.35), _GREEN)
		_ART.write(_board, plus.replace(" ", ""), badge.get_center(), 18, badge.size.x - 10.0, Color.WHITE, _GREEN.darkened(0.65), 5)


func _draw_tasks(page: Rect2) -> void:
	var columns := 2 if _side_by_side() else 1
	var count := maxi(ceili(_tasks.size() / float(columns)), 1)
	var step := minf(_ROWS_TALL / count, 62.0)
	var gap := 10.0
	var wide := (page.size.x - 76.0 - gap * (columns - 1)) / columns
	for index in _tasks.size():
		@warning_ignore("integer_division")
		var left := page.position.x + 14.0 + (wide + gap) * (index / count)
		var top := _FIRST_ROW + (_ROWS_TALL - step * count) * 0.5 + step * (index % count)
		_draw_task(_tasks[index], Rect2(left, top + 2.5, wide, step - 5.0), index + 1)


func _draw_task(row: Array, box: Rect2, number: int) -> void:
	var done := bool(row[3])
	var goal := int(row[2])
	var note := String(row[4]) if row.size() > 4 else ""
	var picture: Texture2D = row[5] if row.size() > 5 else null
	var plus := int(row[6]) if row.size() > 6 else 0
	var tint := _GREEN if done else _BLUE
	# What this battle moved has a gold edge.
	if plus > 0:
		_ART.blob(_board, box.grow(2.0), 13.0, Color(1.0, 0.85, 0.3), Color(1.0, 0.65, 0.1))
	_ART.blob(_board, box, 12.0, tint.lightened(0.15), tint.darkened(0.15))
	_ART.blob(_board, box.grow(-2.5), 10.0, Color.WHITE, Color.WHITE.lerp(tint, 0.14))
	var y := box.get_center().y
	var hub := Vector2(box.position.x + 24.0, y)
	_ART.medal(_board, hub, minf(box.size.y * 0.42, 18.0), tint, picture)
	if done:
		var tick := hub + Vector2(10.0, 8.0) if picture != null else hub
		if picture != null:
			_board.draw_circle(tick, 9.0, _GREEN.darkened(0.35), true, -1.0, true)
		var small := 0.6 if picture != null else 1.0
		_board.draw_polyline(PackedVector2Array([tick + Vector2(-7.0, 0.0) * small, tick + Vector2(-2.0, 6.0) * small, tick + Vector2(8.0, -7.0) * small]), Color.WHITE, 4.5 * small, true)
	elif picture == null:
		_ART.write(_board, str(number), hub, 18, 24.0, Color.WHITE, tint.darkened(0.6), 5)
	var left := box.position.x + 48.0
	# A storybook, a Cog gear or the Silly Meter, for the taskline it belongs to.
	var line: Texture2D = row[7] if row.size() > 7 else null
	if line != null:
		_LINE_ICONS.draw_line_mark(_board, line, Vector2(left + 11.0, y), minf(box.size.y * 0.72, 27.0))
		left += 31.0
	var room := box.end.x - left - 12.0
	var ink := _GREEN.darkened(0.6) if done else _ART.INK
	var bar := goal > 0 and not (done and note != "")
	if not bar and note == "":
		_ART.fit(_board, String(row[0]), Vector2(left, y), 18, room, ink, 0.0)
		return
	var px := clampi(int(box.size.y * 0.42), 14, 18)
	_ART.fit(_board, String(row[0]), Vector2(left, y - box.size.y * 0.2), px, room - (40.0 if plus > 0 else 0.0), ink, 0.0)
	if plus > 0:
		var badge := Rect2(box.end.x - 44.0, y - box.size.y * 0.2 - 8.0, 36.0, 16.0)
		_ART.blob(_board, badge, 8.0, _GREEN.lightened(0.2), _GREEN.darkened(0.15))
		_ART.write(_board, "+%d" % plus, badge.get_center(), 14, 30.0, Color.WHITE, _GREEN.darkened(0.65), 4)
	var low := y + box.size.y * 0.23
	if not bar:
		_ART.fit(_board, note, Vector2(left, low), px - 2, room, Color(ink, 0.8), 0.0)
		return
	var tube := Rect2(left + 4.0, low - 5.5, room - 92.0, 11.0)
	_ART.bar(_board, tube, float(row[1]) / goal, 0.0, tint)
	_ART.write(_board, "%d of %d" % [row[1], goal], Vector2(box.end.x - 48.0, low), px - 2, 78.0, ink)


## Something new, on a spinning sunburst.
func _draw_prize(picture: Texture2D, words: String, y: float) -> void:
	var hub := Vector2(0.0, y - 8.0)
	for ray in 12:
		var turn := _age * 0.35 + ray * TAU / 12.0
		_board.draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.from_angle(turn - 0.13) * 112.0, hub + Vector2.from_angle(turn + 0.13) * 112.0]), Color(1.0, 0.78, 0.2, 0.5))
	var beat := 1.0 + sin(_age * 5.0) * 0.03
	_ART.medal(_board, hub, 66.0 * beat, Color(0.5, 0.78, 1.0), picture)
	_ART.write(_board, words, Vector2(0.0, _TOP + _TALL - 46.0), 25, _wide() - 150.0, _ART.INK, Color.WHITE, 5)


func _cheer(words: String, side: float) -> void:
	if words == "":
		return
	var u := size.y / 720.0
	_board.draw_set_transform(Vector2(size.x * 0.5 + side * _wide() * 0.31 * u, 176.0 * u), side * 0.12, Vector2.ONE * u)
	_ART.write(_board, words, Vector2.ZERO, 32, _wide() * 0.5 - 150.0, _TITLE_INK, Color(0.75, 0.2, 0.1), 9, 0.5, ToonGui.sign_font())
	_board.draw_set_transform(Vector2(size.x * 0.5, 0.0), 0.0, Vector2.ONE * u)


## Paper bits off the ribbon while the card is new.
func _draw_confetti(wide: float) -> void:
	if _age > 2.4:
		return
	var colors: Array[Color] = [_BLUE, _GREEN, Color(1.0, 0.8, 0.15), Color(0.95, 0.3, 0.35), Color(0.75, 0.4, 0.95)]
	for bit in 34:
		var seed_x := fposmod(bit * 0.618, 1.0)
		var fall := _age * (95.0 + fposmod(bit * 37.0, 70.0))
		var at := Vector2((seed_x - 0.5) * wide * 0.94 + sin(_age * 4.0 + bit) * 9.0, 30.0 + fall)
		if at.y > _TOP + _TALL - 16.0:
			continue
		var arm := Vector2.from_angle(_age * 5.0 + bit) * 5.0
		var color := colors[bit % colors.size()]
		color.a = clampf(2.4 - _age, 0.0, 1.0)
		_board.draw_line(at - arm, at + arm, color, 5.0, true)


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
