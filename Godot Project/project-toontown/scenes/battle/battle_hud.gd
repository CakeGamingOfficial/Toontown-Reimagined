class_name BattleHud
extends Control

## TownBattle while a street fight is waiting for gag choices. The green cards
## are ToonBtl_Status_BG, the clock is the battle timer, and the arrows are
## TownBattleChooseAvatarPanel. After this toon has chosen, Waiting4Others
## stays up until the other toons choose too.

signal chose(slot: int)
signal backed

const _LAB := preload("res://scenes/battle/prototypes.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _TRAY := preload("res://scenes/battle/gag_tray.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _STATUS := preload("res://assets/gui/battle/ToonBtl_Status_BG.png")
const _BUTTON := preload("res://assets/gui/rules/InventoryButtonUp.png")
const _PASS := preload("res://assets/gui/battle/tt_t_gui_bat_pass.png")
const _WAIT := preload("res://assets/gui/battle/Waiting4Others.png")
const _PICK := preload("res://assets/gui/battle/BtlPick_TAB.png")
const _TAB := preload("res://assets/gui/battle/PckMn_Select_Tab.png")
const _ARROW_UP := preload("res://assets/gui/battle/PckMn_Arrow_Up.png")
const _ARROW_DOWN := preload("res://assets/gui/battle/PckMn_Arrow_Dn.png")
const _ARROW_OVER := preload("res://assets/gui/battle/PckMn_Arrow_Rlvr.png")
const _BACK_UP := preload("res://assets/gui/battle/PckMn_BackBtn.png")
const _BACK_DOWN := preload("res://assets/gui/battle/PckMn_BackBtn_Dn.png")
const _BACK_OVER := preload("res://assets/gui/battle/PckMn_BackBtn_Rlvr.png")
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")

const _EVEN: Array[float] = [0.75, 0.25, -0.25, -0.75]
const _ODD: Array[float] = [0.5, 0.0, -0.5]
## Under the Classic gag page.
const _CLASSIC_Z := -0.9
const _PANEL_SCALE := 0.8
const _STATUS_SIZE := Vector2(0.4292, 0.2708)
const _INK := Color(0.05, 0.14, 0.4)
## Keeps the words readable over a dark Toon behind the card.
const _EDGE := Color(0.85, 1.0, 0.85, 0.75)

var _host: Node
var _cards: Array[Control] = []
var _health: Array[Label] = []
var _marks: Array[Label] = []
var _which: Array[Label] = []
var _toon_names: Array[Label] = []
var _positions: Array[Label] = []
var _gags: Array[TextureRect] = []
var _plates: Array[TextureRect] = []
var _passes: Array[TextureRect] = []
var _meters: Array[LaffMeter] = []
var _meter_kind: Array[String] = []
var _clock: TextureRect
var _clock_num: Label
var _wait: TextureRect
var _wait_text: Label
var _pick: TextureRect
var _pick_status: TextureRect
var _tab: TextureRect
var _tab_text: Label
var _arrows: Array[TextureButton] = []
var _back: TextureButton
var _back_text: Label
var _toons: Array = []
var _state := ""
var _seconds := -1
var _choosing := false
var _choose_toon := false
var _choose_count := 0
var _pointers: Control
var _spots: Array[Vector3] = []
var _invalid: PackedInt32Array = PackedInt32Array()
var _skip_slot := -1
var _look := -1
var _stack := Rect2()
static var _live: BattleHud
var _shells: Array[Panel] = []
var _plain_shell: StyleBox
## The words of the New Minimal screen, over the gag row.
var _banner: Control
var _banner_text := ""
var _clock_time := 0.0
var _bobbed := ""
## What the screen was last laid out for, and when.
var _laid: Array = []
var _laid_at := 0


func bind_host(host: Node) -> void:
	_host = host


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for index in 4:
		_build_card(index)
	_clock = _picture(_CLOCK)
	_clock_num = _label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_wait = _picture(_WAIT)
	_wait_text = _label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_pick = _picture(_PICK)
	_pick.modulate = Color(1, 0.2, 0.2)
	_pick_status = _picture(_STATUS)
	_pick_status.modulate = Color(0.5, 0.9, 0.5, 1)
	_tab = _picture(_TAB)
	_tab.modulate = Color(1, 1, 0)
	_tab_text = _label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_tab_text.add_theme_color_override("font_color", Color(0, 0, 0))
	for slot in 4:
		var arrow := TextureButton.new()
		arrow.texture_normal = _ARROW_UP
		arrow.texture_pressed = _ARROW_DOWN
		arrow.texture_hover = _ARROW_OVER
		arrow.ignore_texture_size = true
		arrow.stretch_mode = TextureButton.STRETCH_SCALE
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.pressed.connect(_on_arrow.bind(slot))
		ToonGui.button_sounds(arrow)
		add_child(arrow)
		_arrows.append(arrow)
	_back = TextureButton.new()
	_back.texture_normal = _BACK_UP
	_back.texture_pressed = _BACK_DOWN
	_back.texture_hover = _BACK_OVER
	_back.ignore_texture_size = true
	_back.stretch_mode = TextureButton.STRETCH_SCALE
	_back.focus_mode = Control.FOCUS_NONE
	_back.z_index = 3
	_back.pressed.connect(func() -> void: backed.emit())
	ToonGui.button_sounds(_back)
	add_child(_back)
	_back_text = _label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	_back_text.text = "BACK"
	_back_text.add_theme_color_override("font_color", Color(0, 0, 0.8))
	_back_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := get_viewport()
	if view != null and not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_banner = Control.new()
	_banner.name = "Banner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.draw.connect(_draw_banner)
	add_child(_banner)
	move_child(_banner, _back.get_index())
	hide_all()


func _process(delta: float) -> void:
	if visible and _UI.painted_look():
		_clock_time += delta
		if _banner_text != "" or _bobbed != "":
			_bobbed = _banner_text
			_banner.queue_redraw()


## TownBattle.__enterPanels plus the clock. Choices already made stay on the cards.
func show_battle(toons: Array, state: String, seconds: int) -> void:
	if state != "input":
		hide_all()
		return
	_toons = toons
	_state = state
	_seconds = seconds
	visible = true
	_layout_if_new()


## The battle asks on every frame. Laying the cards out and drawing them again is only worth it
## when something on them is different. A look now and then catches what arrives late, like
## another Toon's face.
func _layout_if_new() -> void:
	var now: Array = [
		_toons.duplicate(true), _state, _seconds, _choosing, _choose_toon, _choose_count, _invalid, _skip_slot,
		_UI.battle_look(), _UI.size_up(), get_viewport().get_visible_rect().size,
	]
	if now == _laid and Time.get_ticks_msec() - _laid_at < 500:
		return
	_laid = now
	_laid_at = Time.get_ticks_msec()
	_layout()


func hide_all() -> void:
	_laid = []
	_toons = []
	_state = ""
	_seconds = -1
	_choosing = false
	visible = false
	for card in _cards:
		card.visible = false
	if _clock != null:
		_clock.visible = false
	if _clock_num != null:
		_clock_num.visible = false
	if _wait != null:
		_wait.visible = false
	if _wait_text != null:
		_wait_text.visible = false
	_set_choose_visible(false)


## TownBattleChooseAvatarPanel. Toon-up still uses the arrows. A cog attack
## is chosen by clicking that cog, so those only get a line of words and a
## pointer under each Cog. Slot 0 is the rightmost body.
func show_choose(toon_targets: bool, count: int, invalid: PackedInt32Array, skip_slot: int) -> void:
	_choosing = true
	_choose_toon = toon_targets
	_choose_count = clampi(count, 0, 4)
	_invalid = invalid
	_skip_slot = skip_slot
	_tab_text.text = "WHICH TOON?"
	_layout()


func choosing() -> bool:
	return _choosing and _state == "input"


func choosing_cogs() -> bool:
	return _choosing and _state == "input" and not _choose_toon


func hide_choose() -> void:
	_choosing = false
	if _state != "input":
		_set_choose_visible(false)
		return
	_layout()


func _build_card(_index: int) -> void:
	var card := TextureRect.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	_cards.append(card)
	var shell := Panel.new()
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.95, 0.96, 0.98, 0.94)
	frame_style.border_color = Color(0.12, 0.22, 0.4, 1.0)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(4)
	shell.add_theme_stylebox_override("panel", frame_style)
	_plain_shell = frame_style
	_shells.append(shell)
	card.add_child(shell)
	var toon_name := _label(HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER)
	toon_name.reparent(card)
	_toon_names.append(toon_name)
	var the_position := _label(HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_CENTER)
	the_position.reparent(card)
	_positions.append(the_position)
	var meter := LaffMeter.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(meter)
	_meters.append(meter)
	_meter_kind.append("")
	var health := _label(HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER)
	health.reparent(card)
	_health.append(health)
	var mark := _label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	mark.text = "?"
	mark.reparent(card)
	_marks.append(mark)
	var plate := TextureRect.new()
	plate.texture = _BUTTON
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.z_index = 2
	card.add_child(plate)
	_plates.append(plate)
	var gag := TextureRect.new()
	gag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gag.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gag.z_index = 3
	card.add_child(gag)
	_gags.append(gag)
	var passed := TextureRect.new()
	passed.texture = _PASS
	passed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	passed.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	passed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(passed)
	_passes.append(passed)
	var which := _label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER)
	which.reparent(card)
	_which.append(which)


## Where the Toons' cards stand on the screen, for what else sits in that corner.
static func card_area() -> Rect2:
	return _live._stack if is_instance_valid(_live) and _live.is_visible_in_tree() else Rect2()


## Where the round's clock is, so the Cogs' cards can keep off it.
static func clock_area() -> Rect2:
	if not is_instance_valid(_live) or _live._clock == null or not _live._clock.is_visible_in_tree():
		return Rect2()
	return _live._clock.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _live._clock.size)


func _layout() -> void:
	_live = self
	_stack = Rect2()
	_take_look()
	if _look == _UI.LOOK_CLASSIC:
		_layout_classic()
		return
	# Drawn larger as a whole in Handheld Mode, the same way as the gag menu.
	var big := _UI.size_up()
	scale = Vector2(big, big)
	var view := get_viewport().get_visible_rect().size / big
	if view.y < 2.0:
		return
	# Your card is the lowest. Other toons stack above it, clear of the fight.
	var showing := _state == "input"
	var count := mini(_toons.size(), 4)
	var order: Array[int] = []
	var mine := -1
	for index in count:
		if int((_toons[index] as Dictionary).get("id", -1)) == ToonNet.peer_id():
			mine = index
		else:
			order.append(index)
	if mine >= 0:
		order.append(mine)
	var gap := 6.0
	var card_h := clampf(view.y * big * 0.09, 72.0, 96.0)
	var card_w := card_h * 2.55
	if _UI.painted_look():
		var face := _TRAY.toon_card(_TRAY.unit(view.y * big))
		card_h = face.y
		card_w = face.x
	var shown := order.size()
	var stack_h := float(shown) * card_h + float(maxi(shown - 1, 0)) * gap
	# The gag bar is only the track names, so the cards sit in the bottom-left corner.
	var bottom := view.y - 10.0
	if shown > 0 and bottom - stack_h < 8.0:
		card_h = maxf((bottom - 8.0 - float(maxi(shown - 1, 0)) * gap) / float(shown), 60.0)
		card_w = card_h * (2.76 if _UI.painted_look() else 2.55)
		stack_h = float(shown) * card_h + float(maxi(shown - 1, 0)) * gap
	# It stays through the movie too, so that nothing beside it jumps every round.
	_stack = Rect2()
	if shown > 0 and _state in ["faceoff", "input", "movie"] and _look != _UI.LOOK_NEW_CLASSIC:
		_stack = Rect2(Vector2(10.0, bottom - stack_h) * big, Vector2(card_w, stack_h) * big)
	var row_step := minf(card_w + gap, (view.x - 12.0) / maxf(shown, 1.0))
	var area := Rect2(10.0, bottom - stack_h, card_w, stack_h)
	if _look == _UI.LOOK_NEW_CLASSIC:
		area = Rect2(view.x * 0.5 - row_step * shown * 0.5, bottom - card_h, row_step * shown, card_h)
	var push := _UI.shift("toon_cards", area, view) if shown > 0 else Vector2.ZERO
	_stack.position += push * big
	for index in 4:
		var card := _cards[index]
		var slot := order.find(index)
		var on := showing and slot >= 0
		card.visible = on
		if not on:
			continue
		var from_bottom := float(shown - 1 - slot)
		card.position = Vector2(10.0, bottom - card_h - from_bottom * (card_h + gap))
		if _look == _UI.LOOK_NEW_CLASSIC:
			# Side by side under the gag page, and the first Toon is the rightmost.
			var step := minf(card_w + gap, (view.x - 12.0) / shown)
			card_w = step - gap
			card.position = Vector2(view.x * 0.5 + (float(shown) * 0.5 - 1.0 - index) * step + gap * 0.5, bottom - card_h)
		card.position += push
		card.size = Vector2(card_w, card_h)
		_fill_card(index, _toons[index], _battle_position(index, count))
	_place_clock(view)
	_place_wait(view, count)
	_place_choose(view)


## Dresses the cards for the battle screen picked in the book.
func _take_look() -> void:
	if _look == _UI.battle_look():
		return
	_look = _UI.battle_look()
	_banner_text = ""
	for index: int in 4:
		var fresh := LaffMeter.new()
		fresh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var card := _cards[index] as TextureRect
		card.add_child(fresh)
		card.move_child(fresh, _meters[index].get_index())
		_meters[index].queue_free()
		_meters[index] = fresh
		_meter_kind[index] = ""
		card.texture = _STATUS if _look == _UI.LOOK_CLASSIC else null
		card.self_modulate = Color(0.5, 0.9, 0.5, 0.45) if _look == _UI.LOOK_CLASSIC else Color.WHITE
		_shells[index].visible = _look != _UI.LOOK_CLASSIC
		# The Toons stand behind these, so they can be seen through. What is written on them can't.
		_shells[index].self_modulate.a = 0.5 if _look == _UI.LOOK_NEW_CLASSIC else 1.0
		_shells[index].add_theme_stylebox_override("panel", _plain_shell)
		_toon_names[index].visible = true
		_positions[index].visible = true
		_health[index].visible = true
		_plates[index].texture = _BUTTON
	for arrow: TextureButton in _arrows:
		_dress_arrow(arrow, not _UI.painted_look())


func _dress_arrow(arrow: TextureButton, shown: bool) -> void:
	arrow.texture_normal = _ARROW_UP if shown else null
	arrow.texture_pressed = _ARROW_DOWN if shown else null
	arrow.texture_hover = _ARROW_OVER if shown else null
	arrow.scale = Vector2.ONE


func _layout_classic() -> void:
	scale = Vector2.ONE
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	# TownBattle shows the status cards only while toons are choosing a gag.
	var showing := _state == "input"
	var count := mini(_toons.size(), 4)
	var spots := _ODD if count % 2 == 1 else _EVEN
	var start := 0 if count >= 3 else 1
	var unit := view.y * 0.5
	var card_size := _STATUS_SIZE * _PANEL_SCALE * unit
	var push := Vector2.ZERO
	if count > 0:
		var ends := [spots[start], spots[start + count - 1]]
		var low: float = ends.min()
		var high: float = ends.max()
		push = _UI.shift("toon_cards", Rect2(Vector2(view.x * 0.5 + low * unit, unit - _CLASSIC_Z * unit) - card_size * 0.5, card_size + Vector2((high - low) * unit, 0.0)), view)
	for index in 4:
		var card := _cards[index]
		var on := showing and index < count
		card.visible = on
		if not on:
			continue
		var spot := spots[start + index]
		ToonGui.place(card, view, spot, _CLASSIC_Z, _STATUS_SIZE.x * _PANEL_SCALE, _STATUS_SIZE.y * _PANEL_SCALE)
		card.position += push
		_fill_classic(index, _toons[index], view)
	_place_clock(view)
	_place_wait(view, count)
	_place_choose(view)


func _fill_classic(index: int, toon: Dictionary, view: Vector2) -> void:
	var card := _cards[index]
	var unit := view.y * 0.5
	var hp := int(toon.get("hp", 0))
	var maximum := maxi(int(toon.get("max_hp", hp)), 1)
	_health[index].text = "%d/%d" % [hp, maximum]
	_health[index].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ToonGui.style_label(_health[index], _INK, _px(unit, 0.044), _EDGE, 4)
	_write_on(card, _health[index], -0.048, -0.06, unit)
	_toon_names[index].visible = false
	_positions[index].visible = false
	_dress_meter(index, int(toon.get("id", 0)), hp, maximum, card.size * 0.5 - Vector2(0.048, 0.04) * unit, unit * 0.12)
	var track := int(toon.get("track", -1))
	var level := int(toon.get("level", -1))
	# A missing choice is not a pass. Pass is track -1 only after this toon picked it.
	var chosen_pass := toon.has("track") and track == -1
	var gadget := track == _LAB.TRACK
	var undecided := not toon.has("track") or (track < -1 and not gadget)
	_marks[index].visible = not chosen_pass and (undecided or track == -2)
	_marks[index].text = "Run" if track == -2 else "?"
	ToonGui.style_label(_marks[index], _INK, _px(unit, 0.08 if track != -2 else 0.05), _EDGE, 4)
	_write_on(card, _marks[index], 0.08, 0.012, unit)
	_passes[index].visible = chosen_pass
	_passes[index].z_index = 3
	_place_on(card, _passes[index], 0.08, 0.04, 0.1, 0.1, unit)
	var chosen := track >= 0 or gadget
	_plates[index].visible = chosen
	_gags[index].visible = chosen
	if chosen:
		_gags[index].texture = _LAB.icon(level) if gadget else BattleMenu.icon_for(track, level)
		var held := not bool(toon.get("locked", true))
		_gags[index].modulate = Color(1, 1, 1, 0.55) if held else Color.WHITE
		_plates[index].modulate = _gags[index].modulate
	# TownBattleToonPanel.gagNode is (0.1, 0, 0.03), and the button sits at local z 0.02. Like all
	# that is on the panel, it goes by the panel's own scale of 0.8.
	_place_on(card, _plates[index], 0.08, 0.04, 0.15, 0.094, unit)
	_place_on(card, _gags[index], 0.08, 0.04, 0.085, 0.085, unit)
	var marks := String(toon.get("which", ""))
	_which[index].visible = marks != ""
	_which[index].text = marks
	ToonGui.style_label(_which[index], _INK, _px(unit, 0.04), _EDGE, 4)
	_write_on(card, _which[index], 0.08, -0.064, unit)


## The New Minimal card: the medal meter, the name, and a bubble with the chosen gag.
func _fill_new(index: int, toon: Dictionary, the_position: int) -> void:
	var card := _cards[index]
	var tall := card.size.y
	var tint := Color(0.2, 0.55, 0.95)
	var style := _style(int(toon.get("id", 0)))
	if style != null:
		tint = style.painted_color("head")
	var target := _choosing and _choose_toon and index < _choose_count and not _invalid.has(index) and index != _skip_slot
	var rim := _ART.GOLD if target else tint.darkened(0.15)
	var held := toon.has("track") and not bool(toon.get("locked", true))
	var done := toon.has("track") and not held
	_shells[index].add_theme_stylebox_override("panel", _BOX.make(Color.WHITE, _ART.PAPER.lerp(rim, 0.3), rim, tall * (0.07 if target else 0.045), tall * 0.26, Vector2.ZERO))
	var hp := int(toon.get("hp", 0))
	_meters[index].z_index = 1
	_dress_meter(index, int(toon.get("id", 0)), hp, maxi(int(toon.get("max_hp", hp)), 1), Vector2(tall * 0.52, tall * 0.5), tall * 0.94, true)
	_health[index].visible = false
	var left := tall * 1.04
	var bubble := tall * 0.6
	var wide := card.size.x - left - bubble - tall * 0.18
	_toon_names[index].text = String(toon.get("name", "Toon"))
	_toon_names[index].position = Vector2(left, tall * 0.1)
	_toon_names[index].size = Vector2(wide, tall * 0.48)
	_toon_names[index].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toon_names[index].clip_text = true
	ToonGui.style_label(_toon_names[index], _ART.INK, int(tall * 0.18), Color.TRANSPARENT, 0)
	_positions[index].text = "Spot %d" % the_position if the_position > 0 else ""
	_positions[index].position = Vector2(left, tall * 0.62)
	_positions[index].size = Vector2(wide, tall * 0.26)
	_positions[index].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ToonGui.style_label(_positions[index], Color(_ART.INK, 0.65), int(tall * 0.16), Color.TRANSPARENT, 0)
	var at := Vector2(card.size.x - bubble - tall * 0.1, tall * 0.1)
	var track := int(toon.get("track", -1))
	var gadget := track == _LAB.TRACK
	var gag := toon.has("track") and (track >= 0 or gadget)
	_plates[index].visible = true
	_plates[index].texture = null
	_plates[index].position = at
	_plates[index].size = Vector2(bubble, bubble)
	if not _plates[index].draw.is_connected(_draw_bubble):
		_plates[index].draw.connect(_draw_bubble.bind(index))
	_plates[index].set_meta("done", done)
	_plates[index].modulate = Color.WHITE
	_plates[index].queue_redraw()
	_gags[index].visible = gag
	if gag:
		_gags[index].texture = _LAB.icon(int(toon.get("level", 0))) if gadget else BattleMenu.icon_for(track, int(toon.get("level", 0)))
	_gags[index].position = at + Vector2.ONE * bubble * 0.14
	_gags[index].size = Vector2.ONE * bubble * 0.72
	_gags[index].modulate = Color(1.0, 1.0, 1.0, 0.6) if held else Color.WHITE
	_passes[index].visible = toon.has("track") and track == -1
	_passes[index].z_index = 3
	_passes[index].position = _gags[index].position
	_passes[index].size = _gags[index].size
	_marks[index].visible = not gag and not _passes[index].visible
	_marks[index].z_index = 3
	_marks[index].text = {-2: "Run", -4: "SOS", -5: "Fire", -6: "Pet", -8: "Help"}.get(track, "?") if toon.has("track") else "?"
	_marks[index].position = at
	_marks[index].size = Vector2(bubble, bubble)
	ToonGui.style_label(_marks[index], _ART.INK, int(bubble * (0.6 if _marks[index].text == "?" else 0.32)), Color.TRANSPARENT, 0)
	_which[index].text = String(toon.get("which", ""))
	_which[index].visible = _which[index].text != ""
	_which[index].position = at + Vector2(-bubble * 0.1, bubble * 1.02)
	_which[index].size = Vector2(bubble * 1.2, tall * 0.26)
	ToonGui.style_label(_which[index], _ART.INK, int(tall * 0.19), Color.TRANSPARENT, 0)


## Gray while the Toon is thinking, green once the gag is locked in.
func _draw_bubble(index: int) -> void:
	var plate := _plates[index]
	if not _UI.painted_look():
		return
	var hub := plate.size * 0.5
	var rim := Color(0.2, 0.75, 0.25) if bool(plate.get_meta("done", false)) else Color(0.6, 0.62, 0.7)
	plate.draw_circle(hub, hub.x, _ART.INK, true, -1.0, true)
	plate.draw_circle(hub, hub.x * 0.93, rim, true, -1.0, true)
	plate.draw_circle(hub, hub.x * 0.76, Color(0.93, 0.97, 1.0), true, -1.0, true)


## Where the pointers go, on the screen, and how big each one is. street_fight.gd knows
## which Cogs can be clicked and which one the mouse is on.
func point_at(spots: Array[Vector3]) -> void:
	if spots.is_empty() and _spots.is_empty():
		return
	_spots = spots
	if _pointers == null:
		_pointers = Control.new()
		_pointers.name = "CogPointers"
		_pointers.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pointers.draw.connect(_draw_pointers)
		add_child(_pointers)
		move_child(_pointers, 0)
	_pointers.queue_redraw()


func _draw_pointers() -> void:
	var u := _TRAY.unit(get_viewport().get_visible_rect().size.y)
	for spot: Vector3 in _spots:
		var wide := 17.0 * u * spot.z
		var bob := absf(sin(_clock_time * 4.0)) * 7.0 * u
		var tip := Vector2(spot.x, spot.y + 4.0 * u + bob) / scale.y
		var shape := PackedVector2Array()
		for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.45, 1.0), Vector2(0.45, 1.8), Vector2(-0.45, 1.8), Vector2(-0.45, 1.0), Vector2(-1.0, 1.0)]:
			shape.append(tip + corner * wide / scale.y)
		_pointers.draw_colored_polygon(shape, Color(1.0, 0.92, 0.35) if spot.z > 1.0 else Color(1.0, 0.72, 0.12))
		shape.append(shape[0])
		shape.append(shape[1])
		_pointers.draw_polyline(shape, _ART.INK, 3.0 * u / scale.y, true)


## Toons are picked by clicking their cards, and Cogs by clicking the Cogs.
func _choose_new(view: Vector2) -> void:
	for piece: Control in [_pick, _pick_status, _tab, _tab_text, _back_text]:
		piece.visible = false
	_banner_text = "Which Toon? Click a card!" if _choose_toon else "Click a Cog to attack!"
	for slot: int in 4:
		var arrow := _arrows[slot]
		arrow.visible = _choose_toon and slot < _choose_count and not _invalid.has(slot) and slot != _skip_slot
		arrow.position = _cards[slot].position
		arrow.size = _cards[slot].size
		_dress_arrow(arrow, not _choose_toon)
	var u := _TRAY.unit(view.y * scale.y)
	_back.size = Vector2(46.0, 46.0) * u
	_back.position = Vector2(view.x * 0.5 - 208.0 * u, _banner_top(view, u)) + _banner_push(view, u)


## Words above "Which Cog?" have to end over this line.
func roof() -> float:
	if not _has_banner() or not is_visible_in_tree():
		return INF
	var view := get_viewport().get_visible_rect().size / scale.y
	return _banner_top(view, _TRAY.unit(view.y * scale.y)) * scale.y


## These words go wherever the battle's messages were moved to.
func _banner_push(view: Vector2, u: float) -> Vector2:
	return _UI.shift("battle_note", Rect2(view.x * 0.5 - 208.0 * u, _banner_top(view, u), 358.0 * u, 46.0 * u), view)


func _banner_top(view: Vector2, u: float) -> float:
	if choosing_cogs() and _look != _UI.LOOK_NEW:
		return view.y * 0.58
	return view.y * 0.5 if _look == _UI.LOOK_NEW_CLASSIC else _TRAY.row_top(view, u) - 126.0 * u


func _has_banner() -> bool:
	return _banner_text != "" and _state == "input" and (_UI.painted_look() or choosing_cogs())


func _draw_banner() -> void:
	if not _has_banner():
		return
	var view := get_viewport().get_visible_rect().size / scale.y
	var u := _TRAY.unit(view.y * scale.y)
	var bob := sin(_clock_time * 4.0) * 2.0 * u
	var area := Rect2(view.x * 0.5 - 150.0 * u, _banner_top(view, u) + bob, 300.0 * u, 46.0 * u)
	area.position += _banner_push(view, u)
	_ART.card(_banner, area, 20.0 * u, Color(1.0, 0.6, 0.12), 4.0 * u)
	_ART.write(_banner, _banner_text, area.get_center(), int(23.0 * u), area.size.x * 0.88, Color.WHITE, _ART.INK, int(7.0 * u))


## The first battle point is the rightmost toon. That spot is position 1.
func _battle_position(index: int, count: int) -> int:
	var place := 0
	for cursor in mini(count, _toons.size()):
		var body: Dictionary = _toons[cursor]
		if bool(body.get("running", false)):
			continue
		place += 1
		if cursor == index:
			return place
	return 0


func _fill_card(index: int, toon: Dictionary, the_position: int) -> void:
	if _UI.painted_look():
		_fill_new(index, toon, the_position)
		return
	var card := _cards[index]
	var width := card.size.x
	var height := card.size.y
	var hp := int(toon.get("hp", 0))
	var maximum := maxi(int(toon.get("max_hp", hp)), 1)
	var meter_px := height * 0.62
	_dress_meter(index, int(toon.get("id", 0)), hp, maximum, Vector2(8.0 + meter_px * 0.5, height * 0.4), meter_px)
	_health[index].text = "%d/%d" % [hp, maximum]
	_health[index].position = Vector2(meter_px + 12.0, height * 0.12)
	_health[index].size = Vector2(width * 0.34, height * 0.28)
	_health[index].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ToonGui.style_label(_health[index], _INK, maxi(int(height * 0.2), 11), Color(0, 0, 0, 0), 0)
	_toon_names[index].text = String(toon.get("name", "Toon"))
	_toon_names[index].position = Vector2(8.0, height * 0.62)
	_toon_names[index].size = Vector2(width * 0.52, height * 0.32)
	ToonGui.style_label(_toon_names[index], _INK, maxi(int(height * 0.18), 11), Color(0, 0, 0, 0), 0)
	_positions[index].text = "Pos. #%d" % the_position if the_position > 0 else ""
	_positions[index].position = Vector2(width * 0.5, height * 0.62)
	_positions[index].size = Vector2(width * 0.46, height * 0.32)
	_positions[index].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ToonGui.style_label(_positions[index], _INK, maxi(int(height * 0.16), 10), Color(0, 0, 0, 0), 0)
	var track := int(toon.get("track", -1))
	var level := int(toon.get("level", -1))
	# A missing choice is not a pass. Pass is track -1 only after this toon picked it.
	var chosen_pass := toon.has("track") and track == -1
	var gadget := track == _LAB.TRACK
	var undecided := not toon.has("track") or (track < -1 and not gadget)
	var icon := height * 0.46
	var icon_at := Vector2(width - icon - 10.0, (height - icon) * 0.28)
	_marks[index].visible = not chosen_pass and (undecided or track == -2)
	_marks[index].text = "Run" if track == -2 else "?"
	_marks[index].position = icon_at
	_marks[index].size = Vector2(icon, icon)
	ToonGui.style_label(_marks[index], _INK, maxi(int(icon * 0.55), 14), Color(0, 0, 0, 0), 0)
	_passes[index].visible = chosen_pass
	_passes[index].z_index = 3
	_passes[index].position = icon_at
	_passes[index].size = Vector2(icon, icon)
	var chosen := track >= 0 or gadget
	_plates[index].visible = chosen
	_gags[index].visible = chosen
	if chosen:
		_gags[index].texture = _LAB.icon(level) if gadget else BattleMenu.icon_for(track, level)
		var held := not bool(toon.get("locked", true))
		_gags[index].modulate = Color(1, 1, 1, 0.55) if held else Color.WHITE
		_plates[index].modulate = Color(1, 1, 1, 0.55) if held else Color.WHITE
	_plates[index].position = icon_at
	_plates[index].size = Vector2(icon, icon)
	_gags[index].position = icon_at + Vector2(icon, icon) * 0.12
	_gags[index].size = Vector2(icon, icon) * 0.76
	var marks := String(toon.get("which", ""))
	_which[index].visible = marks != ""
	_which[index].text = marks
	_which[index].position = Vector2(width * 0.52, height * 0.08)
	_which[index].size = Vector2(width * 0.44, height * 0.24)
	ToonGui.style_label(_which[index], _INK, maxi(int(height * 0.16), 10), Color(0, 0, 0, 0), 0)


func _dress_meter(index: int, peer: int, hp: int, maximum: int, center: Vector2, pixels: float, medal := false) -> void:
	var meter := _meters[index]
	var kind := _species(peer)
	if _meter_kind[index] != kind or meter.get_child_count() == 0:
		_meter_kind[index] = kind
		meter.setup(_style(peer))
		if medal:
			meter.wear_medal()
	meter.place(center, pixels)
	meter.set_hp(hp, maximum, true)


## The bigger friends button of Handheld Mode reaches the clock, so it moves over.
static func clock_x(view: Vector2) -> float:
	if not _UI.handheld_on():
		return 1.182
	return minf(1.182, view.x / maxf(view.y, 1.0) - 0.59)


func _place_clock(view: Vector2) -> void:
	var on := _seconds >= 0 and _state == "input"
	_clock.visible = on
	_clock_num.visible = on
	if not on:
		return
	ToonGui.place(_clock, view, clock_x(view), 0.842, 0.7417 * 0.4, 0.7292 * 0.4)
	_clock.position = _UI.moved("battle_clock", _clock.position, _clock.size, view)
	_clock_num.text = str(_seconds)
	var urgent := _seconds <= 5
	var px := _px(view.y * 0.5, 0.34 * 0.4 if _seconds < 10 else 0.27 * 0.4)
	ToonGui.style_label(_clock_num, Color(1, 0, 0) if urgent else Color(0.05, 0.14, 0.4), px, Color(0, 0, 0, 0), 0)
	ToonGui.clock_number(_clock_num, _clock.get_rect())


func _place_wait(view: Vector2, count: int) -> void:
	_banner_text = ""
	var mine := _local_choice()
	var waiting := _state == "input" and not mine.is_empty() and not _everyone_chose() and not _choosing
	_wait.visible = waiting
	_wait_text.visible = waiting
	if not waiting:
		return
	if _UI.painted_look():
		_wait.visible = false
		_wait_text.visible = false
		_banner_text = "Waiting for other Toons..." if count > 1 else "Please wait..."
		return
	ToonGui.place(_wait, view, 0.0, 0.0, 1.75 * 0.65, 0.5834 * 0.65)
	_wait_text.position = _wait.position
	_wait_text.size = _wait.size
	_wait_text.text = "Waiting for\nother players..." if count > 1 else "Please wait..."
	ToonGui.style_label(_wait_text, _INK, _px(view.y * 0.5, 0.1 * 0.65), Color(0, 0, 0, 0), 0)


func _set_choose_visible(on: bool) -> void:
	if _pick != null:
		_pick.visible = on
	if _pick_status != null:
		_pick_status.visible = on
	if _tab != null:
		_tab.visible = on
	if _tab_text != null:
		_tab_text.visible = on
	if _back != null:
		_back.visible = on
	if _back_text != null:
		_back_text.visible = on
	if not on:
		for arrow in _arrows:
			arrow.visible = false


func _place_choose(view: Vector2) -> void:
	var on := _choosing and _state == "input"
	_set_choose_visible(on)
	if not on:
		for arrow in _arrows:
			arrow.visible = false
		return
	if _UI.painted_look() or not _choose_toon:
		_choose_new(view)
		return
	ToonGui.place(_pick, view, 0.0, 0.0, 1.75, 0.55)
	ToonGui.place(_pick_status, view, 0.611, 0.0, _STATUS_SIZE.x, _STATUS_SIZE.y)
	ToonGui.place(_tab, view, -0.013, 0.013, 0.8874, 0.1542)
	_tab_text.position = _tab.position
	_tab_text.size = _tab.size
	ToonGui.style_label(_tab_text, Color(0, 0, 0), _px(view.y * 0.5, 0.08), Color(0, 0, 0, 0), 0)
	ToonGui.place(_back, view, -0.647, 0.006, 0.3 * 1.05, 0.2166 * 1.05)
	_back_text.position = _back.position
	_back_text.size = _back.size
	ToonGui.style_label(_back_text, Color(0, 0, 0.8), _px(view.y * 0.5, 0.05 * 1.05), Color(0, 0, 0, 0), 0)
	var spots := _arrow_spots(_choose_count)
	var height := -0.2
	for slot in 4:
		var arrow := _arrows[slot]
		var the_show := slot < _choose_count and not _invalid.has(slot) and slot != _skip_slot
		arrow.visible = the_show
		if not the_show:
			continue
		ToonGui.place(arrow, view, spots[slot], height, 0.2416, 0.1208)
		arrow.pivot_offset = arrow.size * 0.5
		arrow.scale = Vector2(1, -1)


func _arrow_spots(count: int) -> Array[float]:
	if count <= 1:
		return [0.0, 0.0, 0.0, 0.0]
	if count == 2:
		return [0.2, -0.2, 0.0, 0.0]
	if count == 3:
		return [0.4, 0.0, -0.4, 0.0]
	return [0.6, 0.2, -0.2, -0.6]


func _local_choice() -> Dictionary:
	for item in _toons:
		if item is Dictionary and int((item as Dictionary).get("id", -1)) == ToonNet.peer_id() and (item as Dictionary).has("track") and bool((item as Dictionary).get("locked", false)):
			return item
	return {}


func _everyone_chose() -> bool:
	if _toons.is_empty():
		return false
	for item in _toons:
		if not (item is Dictionary):
			return false
		var toon: Dictionary = item
		if int(toon.get("hp", 0)) <= 0:
			continue
		if not toon.has("track") or not bool(toon.get("locked", false)):
			return false
	return true


func _species(peer: int) -> String:
	var style := _style(peer)
	if style == null:
		return "d"
	return style.species()


func _style(peer: int) -> ToonStyle:
	if _host != null and _host.has_method("battle_style"):
		var found: Variant = _host.call("battle_style", peer)
		if found is ToonStyle:
			return found
	return ToonRoster.selected_style()


func _on_arrow(slot: int) -> void:
	chose.emit(slot)


func _place_on(card: Control, node: Control, x: float, z: float, width: float, height: float, unit: float) -> void:
	var box := Vector2(width, height) * unit
	node.position = card.size * 0.5 + Vector2(x * unit, -z * unit) - box * 0.5
	node.size = box


## The original places words by the line that they stand on, and not by their middle.
func _write_on(card: Control, label: Label, x: float, line: float, unit: float) -> void:
	label.size = label.get_minimum_size()
	var rise := label.get_theme_font("font").get_ascent(label.get_theme_font_size("font_size"))
	label.position = card.size * 0.5 + Vector2(x * unit - label.size.x * 0.5, -line * unit - rise)


func _px(unit: float, aspect: float) -> int:
	return maxi(int(round(aspect * unit)), 8)


func _picture(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	add_child(rect)
	return rect


func _label(horizontal: HorizontalAlignment, vertical: VerticalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = horizontal
	label.vertical_alignment = vertical
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", ToonGui.font())
	add_child(label)
	return label
