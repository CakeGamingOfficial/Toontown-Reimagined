extends Control

## Goofy's Gag Shop. ClerkPurchase's rules: two minutes, and one pouch bean buys one gag.
## The panel is drawn here in the same bright style as the battle screen. A track the toon
## has not earned is grey, and a gag shows only after its skill point.

signal finished(reason: String)

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _SAFE := preload("res://scenes/net/safe_file.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _GAGS := preload("res://scenes/battle/gag_board.gd")
const _BOOST_MEDALS := preload("res://scenes/quests/boost_medals.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _FILL := preload("res://scenes/interiors/auto_fill.gd")
const _FILL_CARD := preload("res://scenes/interiors/auto_fill_card.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _TRASH_CLOSED := preload("res://assets/toons/gui/TrashCan_CLSD.png")
const _TRASH_OPEN := preload("res://assets/toons/gui/TrashCan_OPEN.png")
const _SECONDS := 120.0
const _LOADOUT_PATH := "user://gag_shop_loadout.json"
## Each toon keeps this many named gag sets.
const _SET_COUNT := 4
const _SET_NAME_LENGTH := 24
## How long a button waits for the second click that says yes.
const _ASK_SECONDS := 4.0
const _GAG_ICON: Array[Texture2D] = [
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
const _BLUE := Color(0.2, 0.55, 0.95)
const _GREEN := Color(0.25, 0.72, 0.3)
const _RED := Color(0.88, 0.25, 0.25)
const _GREY := Color(0.55, 0.58, 0.66)

var loadout: ToonLoadout
## The riders and their two buttons, after a trolley game. It takes Done Shopping's place.
var riders: Control
## Keeps the shop open past its two minutes while other riders are still choosing.
var hold_open := false
var _remain := _SECONDS
var _deleting := false
var _broke := false
var _status_left := 0.0
var _closed := false
var _board: Control
var _home := Vector2.ZERO
var _k := 1.0
var _eyed := Vector2i(-1, -1)
var _jar: TextureRect
var _boosts := _BOOST_MEDALS.new()
var _beans: Label
var _status: Label
var _clock: TextureRect
var _time: Label
var _done: Button
var _save: Button
var _load: Button
var _set_back: Button
var _set_next: Button
var _set_name: LineEdit
var _sets: Array[Dictionary] = []
var _set := 0
var _asking := ""
var _ask_left := 0.0
var _trash: Button
var _fill := _FORM.Push.new("Auto-Fill", _FORM.GREEN)
var _fill_how := _FORM.Push.new("Set Up", _FORM.YELLOW)
var _can: TextureRect
var _slots: Array[Button] = []
var _icons: Array[TextureRect] = []
var _counts: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	var view := get_viewport()
	if not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_layout()
	_refresh()


func _process(delta: float) -> void:
	if _closed:
		return
	_remain = maxf(_remain - delta, 0.0)
	_paint_timer()
	if _status_left > 0.0:
		_status_left = maxf(_status_left - delta, 0.0)
		if _status_left == 0.0:
			_show_beans()
	if _ask_left > 0.0:
		_ask_left = maxf(_ask_left - delta, 0.0)
		if _ask_left == 0.0:
			_ask("")
	if _remain <= 0.0 and not hold_open:
		_close("timeout")


func _input(event: InputEvent) -> void:
	if _closed:
		return
	# A click anywhere else keeps the name that was typed.
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and _set_name.has_focus() and not _set_name.get_global_rect().has_point(_set_name.get_global_mouse_position()):
		_set_name.release_focus()
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode != KEY_ESCAPE and key.physical_keycode != KEY_ESCAPE:
		return
	# After a trolley game, Escape belongs to that screen unless a name is being typed.
	if riders != null and not _set_name.has_focus():
		return
	get_viewport().set_input_as_handled()
	# Escape while typing a name only stops the typing.
	if _set_name.has_focus():
		_set_name.release_focus()
		return
	_close("done")


func _build() -> void:
	_board = Control.new()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.draw.connect(_draw_board)
	add_child(_board)
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LEVEL_COUNT:
			var slot := Button.new()
			slot.focus_mode = Control.FOCUS_NONE
			slot.pressed.connect(_press.bind(track, level))
			slot.mouse_entered.connect(_point_at.bind(track, level))
			slot.mouse_exited.connect(_point_at.bind(-1, -1))
			ToonGui.button_sounds(slot)
			add_child(slot)
			_slots.append(slot)
			var icon := TextureRect.new()
			icon.texture = _GAG_ICON[track * ToonLoadout.LEVEL_COUNT + level]
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(icon)
			_icons.append(icon)
			var count := _label()
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			slot.add_child(count)
			_counts.append(count)
	_jar = _image(_JAR.art(1.0, true))
	_beans = _label()
	_beans.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_beans.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_beans)
	_status = _label()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_status)
	_trash = _shop_button("", _toggle_delete)
	_can = _image(_TRASH_CLOSED)
	_can.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fill.pressed.connect(_auto_fill)
	_fill_how.pressed.connect(_set_up_fill)
	add_child(_fill)
	add_child(_fill_how)
	_done = _shop_button("Done Shopping", _close.bind("done"))
	_set_back = _shop_button("<", _turn_set.bind(-1))
	_set_next = _shop_button(">", _turn_set.bind(1))
	_set_name = LineEdit.new()
	_set_name.max_length = _SET_NAME_LENGTH
	_set_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_set_name.select_all_on_focus = true
	_set_name.context_menu_enabled = false
	_set_name.text_submitted.connect(func(_words: String) -> void: _set_name.release_focus())
	_set_name.text_changed.connect(func(_words: String) -> void: _fit_set_name())
	_set_name.focus_exited.connect(_rename_set)
	add_child(_set_name)
	_save = _shop_button("", _save_loadout)
	_load = _shop_button("", _load_loadout)
	add_child(_boosts)
	add_to_group("gag_shop")
	if riders != null:
		add_child(riders)
	_read_sets()
	_ask("")
	_clock = _image(_CLOCK)
	_time = _label()
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_time)


func _image(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(rect)
	return rect


func _label() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Everything stands on one 900 by 540 panel, measured for a screen 720 high.
func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	_k = view.y / 720.0
	# The boosts stand beside the card, unless the window is too square for that.
	var beside := (view.x - 900.0 * _k) * 0.5 >= 134.0 * _k
	_UI.grow_screen(self, view, _UI.aspect_area(view, -1.29, -1.0 if riders != null or not beside else -0.7, 1.62 if beside else 1.29, 1.0))
	_board.position = Vector2.ZERO
	_board.size = view
	_home = Vector2((view.x - 900.0 * _k) * 0.5, 62.0 * _k)
	_put(_jar, Rect2(54.0, 30.0, 162.0, 162.0))
	_put(_set_back, Rect2(34.0, 230.0, 30.0, 34.0))
	_put(_set_name, Rect2(68.0, 230.0, 134.0, 34.0))
	_put(_set_next, Rect2(206.0, 230.0, 30.0, 34.0))
	_put(_save, Rect2(34.0, 274.0, 98.0, 50.0))
	_put(_load, Rect2(138.0, 274.0, 98.0, 50.0))
	var tight := not beside and (riders != null or _UI.handheld_on())
	_put(_trash, Rect2(24.0, 350.0, 222.0, 46.0) if tight else Rect2(24.0, 354.0, 222.0, 66.0))
	_put(_can, Rect2(34.0, 336.0, 50.0, 60.0) if tight else Rect2(30.0, 340.0, 66.0, 80.0))
	_put(_status, Rect2(276.0, 40.0, 500.0, 34.0))
	if beside:
		_boosts.fit(Rect2(_home + Vector2(910.0, 44.0) * _k, Vector2(118.0, 450.0) * _k), 0.0)
	elif tight:
		# The riders are under the card, or the larger task and book are.
		_boosts.fit(Rect2(_home + Vector2(24.0, 402.0) * _k, Vector2(222.0, 56.0) * _k))
	else:
		# Under the card, between the task and the book.
		var from := view.x * 0.5 + 172.0 * _k
		_boosts.fit(Rect2(from, 610.0 * _k, view.x - 126.0 * _k - from, 104.0 * _k))
	_put(_done, Rect2(664.0, 462.0, 212.0, 56.0))
	_fill.put(Rect2(_home + Vector2(402.0, 464.0) * _k, Vector2(142.0, 52.0) * _k), _px(22.0))
	_fill_how.put(Rect2(_home + Vector2(552.0, 470.0) * _k, Vector2(98.0, 42.0) * _k), _px(17.0))
	if riders != null:
		_done.visible = false
		_fill.put(Rect2(_home + Vector2(408.0, 462.0) * _k, Vector2(266.0, 56.0) * _k), _px(26.0))
		_fill_how.put(Rect2(_home + Vector2(688.0, 466.0) * _k, Vector2(188.0, 48.0) * _k), _px(20.0))
		riders.call("arrange", _home + Vector2(0.0, 551.0) * _k, _k)
	_put(_clock, Rect2(786.0, -34.0, 118.0, 118.0))
	ToonGui.clock_number(_time, _clock.get_rect())
	_BOX.dress(_set_back, _BLUE, Color.WHITE, _px(20.0), Vector2.ZERO, 9.0 * _k)
	_BOX.dress(_set_next, _BLUE, Color.WHITE, _px(20.0), Vector2.ZERO, 9.0 * _k)
	_BOX.dress(_save, _GREEN, Color.WHITE, _px(15.0), Vector2.ZERO, 12.0 * _k)
	_BOX.dress(_load, _BLUE, Color.WHITE, _px(15.0), Vector2.ZERO, 12.0 * _k)
	_BOX.dress(_done, _GREEN, Color.WHITE, _px(24.0), Vector2.ZERO, 18.0 * _k)
	for button: Button in [_set_back, _set_next, _save, _load, _done]:
		button.add_theme_color_override("font_outline_color", Color(0.05, 0.2, 0.2))
		button.add_theme_constant_override("outline_size", _px(4.0))
	_style_trash()
	_style_set_name()
	_fit_status()
	_paint_jar()
	_paint_timer()
	for track in ToonLoadout.TRACK_COUNT:
		var open := loadout != null and loadout.track_open(track)
		for level in ToonLoadout.LEVEL_COUNT:
			var index := track * ToonLoadout.LEVEL_COUNT + level
			var slot := _slots[index]
			slot.visible = open and loadout.gag_usable(track, level)
			_put(slot, _well(track, level))
			var icon := slot.size.y * 0.86
			_icons[index].position = Vector2((slot.size.x - icon) * 0.5 - 4.0 * _k, (slot.size.y - icon) * 0.5)
			_icons[index].size = Vector2(icon, icon)
			_counts[index].position = Vector2.ZERO
			_counts[index].size = slot.size - Vector2(4.0, 0.0) * _k
			var grown := loadout != null and loadout.is_organic(track, level)
			ToonGui.style_label(_counts[index], _GAGS.GROWN if grown else Color.WHITE, _px(20.0 if grown else 16.0), Color(0.05, 0.12, 0.28), _px(4.0))
			_ART.pin_leaf(_icons[index], grown, Vector2.ONE * slot.size.y * 0.27 - _icons[index].position, slot.size.y * 0.44)
			_paint_slot(track, level)
	_board.queue_redraw()


func _put(control: Control, area: Rect2) -> void:
	control.position = _home + area.position * _k
	control.size = area.size * _k


func _px(tall: float) -> int:
	return maxi(roundi(tall * _k), 4)


func _row(track: int) -> Rect2:
	return Rect2(262.0, 84.0 + track * 52.0, 616.0, 48.0)


func _well(track: int, level: int) -> Rect2:
	return _GAGS.well(_row(track), level)


## The panel, its cards, the track rows and the pouch. The buttons stand on top.
func _draw_board() -> void:
	_board.draw_set_transform(_home, 0.0, Vector2.ONE * _k)
	_ART.card(_board, Rect2(0.0, 0.0, 900.0, 540.0), 34.0, Color(0.95, 0.35, 0.3) if _deleting else _BLUE, 8.0)
	_draw_sign()
	_ART.card(_board, Rect2(24.0, 198.0, 222.0, 138.0), 18.0, _ART.GOLD, 4.0)
	_ART.write(_board, "Gag Sets", Vector2(135.0, 216.0), 19, 190.0, _ART.INK)
	_ART.blob(_board, Rect2(276.0, 40.0, 500.0, 34.0), 17.0, Color(0.82, 0.92, 1.0), Color(0.93, 0.97, 1.0))
	for track in ToonLoadout.TRACK_COUNT:
		_draw_row(track)
	var carried := loadout.gag_count() if loadout != null else 0
	var limit := loadout.pouch_size() if loadout != null else ToonLoadout.CARRY
	_ART.card(_board, Rect2(24.0, 460.0, 366.0, 60.0), 20.0, Color(0.3, 0.7, 1.0), 4.0)
	_ART.write(_board, "Total gags", Vector2(42.0, 489.0), 20, 110.0, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	var full := carried >= limit
	_ART.bar(_board, Rect2(154.0, 477.0, 138.0, 25.0), float(carried) / maxi(limit, 1), 0.0, Color(0.95, 0.45, 0.2) if full else Color(0.3, 0.78, 0.35))
	_ART.write(_board, "%d / %d" % [carried, limit], Vector2(338.0, 489.0), 21, 80.0, Color(0.85, 0.25, 0.1) if full else _ART.INK)


func _draw_sign() -> void:
	var red := Color(0.92, 0.22, 0.28)
	for side: float in [-1.0, 1.0]:
		var x := 450.0
		_board.draw_colored_polygon(PackedVector2Array([Vector2(x + side * 190.0, -16.0), Vector2(x + side * 262.0, -16.0), Vector2(x + side * 244.0, 6.0), Vector2(x + side * 262.0, 28.0), Vector2(x + side * 190.0, 28.0)]), red.darkened(0.35))
	var band := Rect2(230.0, -32.0, 440.0, 54.0)
	var shade := Color(0.0, 0.0, 0.0, 0.25)
	_ART.blob(_board, Rect2(band.position + Vector2(0.0, 5.0), band.size), 14.0, shade, shade)
	_ART.blob(_board, band, 14.0, red.lightened(0.25), red.darkened(0.08))
	_ART.blob(_board, Rect2(band.position + Vector2(10.0, 5.0), Vector2(420.0, 12.0)), 6.0, Color(1.0, 1.0, 1.0, 0.35), Color(1.0, 1.0, 1.0, 0.05))
	_ART.write(_board, "Goofy's Gag Shop", band.get_center(), 34, 400.0, Color(1.0, 0.93, 0.35), red.darkened(0.65), 9)


func _draw_row(track: int) -> void:
	_GAGS.draw_row(_board, _row(track), track, loadout)
	_GAGS.draw_row_words(_board, _row(track), track, loadout)


## The status line tells what the gag under the mouse is.
func _point_at(track: int, level: int) -> void:
	_eyed = Vector2i(track, level)
	if _status_left <= 0.0:
		_show_beans()


func _refresh() -> void:
	if loadout == null:
		return
	_paint_jar()
	_broke = _BEANS.spendable() <= 0
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LEVEL_COUNT:
			_paint_slot(track, level)
	_style_trash()
	_board.queue_redraw()
	if _status_left <= 0.0:
		_show_beans()


func _paint_slot(track: int, level: int) -> void:
	if loadout == null:
		return
	var index := track * ToonLoadout.LEVEL_COUNT + level
	if index >= _counts.size() or not _slots[index].visible:
		return
	var owned := loadout.count_of(track, level)
	_counts[index].text = str(owned)
	var full := owned >= loadout.carry_limit(track, level) or loadout.pouch_full()
	var blocked := (not _deleting and (_broke or full or level > ToonLoadout.LAST_REGULAR)) or (_deleting and owned <= 0)
	var slot := _slots[index]
	slot.disabled = blocked
	var tint := _GREY if blocked else (_RED if _deleting else _BLUE)
	_BOX.dress(slot, tint, Color.WHITE, _px(12.0), Vector2.ZERO, 10.0 * _k)
	slot.add_theme_stylebox_override("disabled", _BOX.button(_GREY, Vector2.ZERO, 10.0 * _k))
	_icons[index].modulate = Color(0.62, 0.62, 0.66) if blocked else Color.WHITE
	_counts[index].modulate = Color(0.85, 0.85, 0.88) if blocked else Color.WHITE


## The number is all the beans this toon can spend, so a bank can fill the jar too.
func _paint_jar() -> void:
	_JAR.show(_jar, _beans, _BEANS.spendable(), _BEANS.pouch_limit())


## A set's name can make a message long. It shrinks to stay on the panel.
func _fit_status() -> void:
	ToonGui.style_label(_status, Color(0.05, 0.14, 0.4), _fit(_status.text, 476.0 * _k, _px(21.0)), Color(0, 0, 0, 0), 0)


func _show_beans() -> void:
	_fit_status.call_deferred()
	if _deleting:
		_status.text = "Click on a gag to throw it away."
		return
	if _eyed.x >= 0 and loadout != null:
		var held := loadout.count_of(_eyed.x, _eyed.y)
		var most := loadout.carry_limit(_eyed.x, _eyed.y)
		_status.text = "%s: you have %d of %d" % [loadout.gag_name(_eyed.x, _eyed.y), held, most]
		return
	var money := _BEANS.spendable()
	if money <= 0:
		_status.text = "Sorry, you are all out of jellybeans!"
	elif money == 1:
		_status.text = "You have 1 jellybean to spend"
	else:
		_status.text = "You have %d jellybeans to spend" % money


func note(text: String, seconds: float) -> void:
	_note(text, seconds)


func _note(text: String, seconds: float = 2.0) -> void:
	_status.text = text
	_status_left = seconds
	_fit_status()


func _press(track: int, level: int) -> void:
	if _closed or loadout == null:
		return
	if _deleting:
		if loadout.toss_gag(track, level):
			_refresh()
		return
	if _BEANS.spendable() <= 0:
		_broke = true
		_note("Sorry, you are all out of jellybeans!")
		_refresh()
		return
	var result := loadout.purchase(track, level)
	if result > 0:
		if _BEANS.take_beans(1):
			_note("You purchased %s" % loadout.gag_name(track, level))
		else:
			loadout.toss_gag(track, level)
			_note("Sorry, you are all out of jellybeans!")
	elif result == -2:
		_note("Sorry, you have too many props")
	elif result == -1:
		_note("Sorry, you have enough %s already" % _plural(loadout.gag_name(track, level)))
	else:
		_note("You do not have enough skill for that yet")
	_refresh()


## Buys a balanced pouch. The toon picks how in the Set Up card.
func _auto_fill() -> void:
	if _closed or loadout == null:
		return
	if _deleting:
		_toggle_delete()
	_note(_FILL.fill(loadout), 3.0)
	_refresh()


func _set_up_fill() -> void:
	if _closed or loadout == null:
		return
	var card := _FILL_CARD.new(loadout)
	card.fill_pressed.connect(func() -> void:
		_auto_fill()
		card.refresh())
	add_child(card)


func _toggle_delete() -> void:
	_deleting = not _deleting
	_can.texture = _TRASH_OPEN if _deleting else _TRASH_CLOSED
	_status_left = 0.0
	_refresh()


func _shop_button(words: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(pressed)
	ToonGui.button_sounds(button)
	add_child(button)
	return button


## The words sit beside the can, which stands on the button's left end.
func _style_trash() -> void:
	_trash.text = "Stop throwing" if _deleting else "Throw away gags"
	_BOX.dress(_trash, _RED if _deleting else Color(1.0, 0.72, 0.25), Color.WHITE if _deleting else _ART.INK, _px(16.0), Vector2.ZERO, 18.0 * _k)
	for state: String in ["normal", "hover", "pressed"]:
		_trash.get_theme_stylebox(state).content_margin_left = 72.0 * _k


func _style_set_name() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 1.0, 0.92)
	box.border_color = _BLUE
	box.set_border_width_all(maxi(roundi(2.5 * _k), 1))
	box.set_corner_radius_all(_px(9.0))
	var edited := box.duplicate() as StyleBoxFlat
	edited.bg_color = Color(1.0, 0.95, 0.6)
	_set_name.add_theme_stylebox_override("normal", box)
	_set_name.add_theme_stylebox_override("focus", edited)
	_set_name.add_theme_font_override("font", ToonGui.font())
	_fit_set_name()
	_set_name.add_theme_color_override("font_color", _ART.INK)
	_set_name.add_theme_color_override("caret_color", _ART.INK)
	_set_name.add_theme_constant_override("minimum_character_width", 0)


## A long name shrinks until it fits its box.
func _fit_set_name() -> void:
	_set_name.add_theme_font_size_override("font_size", _fit(_set_name.text, 118.0 * _k, _px(18.0)))


func _fit(words: String, width: float, px: int) -> int:
	var wide := ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	return px if wide <= width else maxi(int(float(px) * width / wide), 8)


## Save and Load ask before they throw something away. The button that was
## pressed asks, and pressing it again soon means yes.
func _ask(what: String) -> void:
	_asking = what
	_ask_left = 0.0 if what.is_empty() else _ASK_SECONDS
	_save.text = "Replace\nit?" if what == "replace" else "Save\ngag set"
	_load.text = "Toss\nextras?" if what == "toss" else "Load\ngag set"


func _turn_set(step: int) -> void:
	if _closed:
		return
	# Typing ends first, so the new name lands on the set it was typed for.
	_set_name.release_focus()
	_set = posmod(_set + step, _SET_COUNT)
	_write_sets()
	_show_set()


func _show_set() -> void:
	_ask("")
	_set_name.text = _set_called(_set)
	_fit_set_name()
	var total := _total_of(_gags_of(_set))
	if total == 0:
		_note("%s is empty. Save your gags to fill it." % _set_called(_set))
	elif total == 1:
		_note("%s has 1 gag." % _set_called(_set))
	else:
		_note("%s has %d gags." % [_set_called(_set), total])


func _set_called(index: int) -> String:
	var called := str(_sets[index].get("name", "")).strip_edges()
	return called if not called.is_empty() else "Set %d" % (index + 1)


func _rename_set() -> void:
	if _closed:
		return
	var typed := _set_name.text.strip_edges()
	if typed != _set_called(_set):
		_sets[_set]["name"] = typed
		_write_sets()
		_note("This set is now called %s." % _set_called(_set))
	_set_name.text = _set_called(_set)
	_fit_set_name()


func _gags_of(index: int) -> Array:
	var raw: Variant = _sets[index].get("gags", [])
	return raw if raw is Array else []


## How many of one gag a set holds. A short or broken row counts as none.
func _wanted(rows: Array, track: int, level: int) -> int:
	if track >= rows.size() or not (rows[track] is Array):
		return 0
	var levels: Array = rows[track]
	return maxi(int(levels[level]), 0) if level < levels.size() else 0


func _total_of(rows: Array) -> int:
	var total := 0
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LAST_REGULAR + 1:
			total += _wanted(rows, track, level)
	return total


## The counts this toon is carrying, for the gags the shop can sell.
func _save_loadout() -> void:
	if _closed or loadout == null or ToonRoster.selected_index() < 0:
		return
	var rows: Array = []
	for track in ToonLoadout.TRACK_COUNT:
		var levels: Array = []
		for level in ToonLoadout.LAST_REGULAR + 1:
			levels.append(loadout.count_of(track, level))
		rows.append(levels)
	var before := _gags_of(_set)
	var changed := false
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LAST_REGULAR + 1:
			changed = changed or _wanted(rows, track, level) != _wanted(before, track, level)
	if _total_of(before) > 0 and changed and _asking != "replace":
		_ask("replace")
		_note("Replace %s with the gags you have now?" % _set_called(_set), _ASK_SECONDS)
		return
	_ask("")
	_sets[_set]["gags"] = rows
	_write_sets()
	if _total_of(rows) == 0:
		_note("%s is empty now." % _set_called(_set))
	else:
		_note("Saved your gags as %s." % _set_called(_set))


## Buy back up to the saved counts. Extras you picked up since then stay,
## unless the pouch is too full for the set and the toon says to toss them.
func _load_loadout() -> void:
	if _closed or loadout == null or _deleting:
		return
	var rows := _gags_of(_set)
	if _total_of(rows) == 0:
		_note("%s is empty. Save your gags to fill it." % _set_called(_set))
		return
	if _asking == "toss":
		_toss_extras(rows, _extras_in_the_way(rows))
	_ask("")
	var bought := 0
	var short_beans := false
	var short_pouch := false
	var pocket_full := false
	var untrained := false
	var needed := false
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LAST_REGULAR + 1:
			var want := _wanted(rows, track, level)
			while loadout.count_of(track, level) < want:
				needed = true
				if _BEANS.spendable() <= 0:
					short_beans = true
					break
				var result := loadout.purchase(track, level)
				if result > 0:
					if _BEANS.take_beans(1):
						bought += 1
					else:
						loadout.toss_gag(track, level)
						short_beans = true
						break
				elif result == -2:
					short_pouch = true
					break
				elif result == -1:
					pocket_full = true
					break
				else:
					untrained = true
					break
			if short_beans or short_pouch:
				break
		if short_beans or short_pouch:
			break
	var extras := _extras_in_the_way(rows) if short_pouch else 0
	if extras > 0:
		_ask("toss")
		_note("Toss %d extra %s to fit the rest of %s?" % [extras, "gag" if extras == 1 else "gags", _set_called(_set)], _ASK_SECONDS)
	elif bought > 0 and short_beans:
		_note("Bought %d. You are out of jellybeans." % bought)
	elif bought > 0 and short_pouch:
		_note("Bought %d. Your pouch is full." % bought)
	elif bought == 1:
		_note("Bought 1 gag from %s." % _set_called(_set))
	elif bought > 1:
		_note("Bought %d gags from %s." % [bought, _set_called(_set)])
	elif short_beans:
		_note("Sorry, you are all out of jellybeans!")
	elif short_pouch:
		_note("Sorry, you have too many props")
	elif pocket_full:
		_note("Sorry, you have enough of those gags already")
	elif untrained:
		_note("You do not have enough skill for that yet")
	elif not needed:
		_note("Your gags already match %s." % _set_called(_set))
	else:
		_note("You do not have enough skill for that yet")
	_refresh()


## Gags outside the set that have to go before the rest of it fits. Never more
## than the toon's jellybeans can fill again.
func _extras_in_the_way(rows: Array) -> int:
	var missing := 0
	var extra := 0
	var carried := 0
	for track in ToonLoadout.TRACK_COUNT:
		for level in ToonLoadout.LAST_REGULAR + 1:
			var owned := loadout.count_of(track, level)
			var want := _wanted(rows, track, level)
			carried += owned
			extra += maxi(owned - want, 0)
			if loadout.gag_usable(track, level):
				missing += maxi(mini(want, loadout.carry_limit(track, level)) - owned, 0)
	var room := maxi(loadout.pouch_size() - carried, 0)
	return clampi(mini(missing, _BEANS.spendable()) - room, 0, extra)


## The weakest extras go first.
func _toss_extras(rows: Array, amount: int) -> void:
	var left := amount
	for level in ToonLoadout.LAST_REGULAR + 1:
		for track in ToonLoadout.TRACK_COUNT:
			while left > 0 and loadout.count_of(track, level) > _wanted(rows, track, level):
				if not loadout.toss_gag(track, level):
					break
				left -= 1


## One toon's sets. The first version kept a single unnamed loadout per slot,
## and that one becomes the first set.
func _read_sets() -> void:
	_sets.clear()
	for _index in _SET_COUNT:
		_sets.append({"name": "", "gags": []})
	_set = 0
	var raw: Variant = _read_loadouts().get(str(ToonRoster.selected_index()), [])
	if raw is Array:
		_sets[0]["gags"] = raw
	elif raw is Dictionary:
		var kept: Dictionary = raw
		# A new toon in this slot does not inherit the last one's sets.
		if int(kept.get("toon", 0)) == ToonRoster.avatar_id():
			var rows: Variant = kept.get("sets", [])
			for index in mini((rows as Array).size() if rows is Array else 0, _SET_COUNT):
				if rows[index] is Dictionary:
					_sets[index]["name"] = str(rows[index].get("name", "")).left(_SET_NAME_LENGTH)
					_sets[index]["gags"] = rows[index].get("gags", [])
			_set = clampi(int(kept.get("last", 0)), 0, _SET_COUNT - 1)
	_set_name.text = _set_called(_set)
	_fit_set_name()


func _write_sets() -> void:
	var slot := ToonRoster.selected_index()
	if slot < 0:
		return
	var book := _read_loadouts()
	book[str(slot)] = {"toon": ToonRoster.avatar_id(), "last": _set, "sets": _sets}
	_write_loadouts(book)


func _read_loadouts() -> Dictionary:
	if not _SAFE.has(_LOADOUT_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(_SAFE.read(_LOADOUT_PATH))
	if parsed is Dictionary:
		return parsed
	return {}


func _write_loadouts(book: Dictionary) -> void:
	_SAFE.write(_LOADOUT_PATH, JSON.stringify(book))


func _paint_timer() -> void:
	var whole := int(ceil(_remain))
	_time.text = str(whole)
	var late := whole <= 5
	ToonGui.style_label(_time, Color(0.85, 0.05, 0.05) if late else _ART.INK, _px(32.0 if whole > 99 else 40.0), Color.TRANSPARENT, 0)
	ToonGui.clock_number(_time, _clock.get_rect())


func _close(reason: String) -> void:
	if _closed:
		return
	_set_name.release_focus()
	_closed = true
	finished.emit(reason)
	queue_free()


func _plural(the_name: String) -> String:
	match the_name:
		"Glass of Water":
			return "Glasses of Water"
		"TNT":
			return "TNT"
		_:
			if the_name.ends_with("s"):
				return the_name
			return the_name + "s"
