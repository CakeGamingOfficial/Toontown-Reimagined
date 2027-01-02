extends Control

## The two bright battle screens.
##
## New Classic is the original gag page in its usual place: seven colored rows with every gag,
## the yellow plate about the gag under the cursor, and the four commands under it.
##
## In New Minimal, the gag tracks sit in a tray along the bottom. One track
## at a time opens above it as a row of round gag buttons, and the four commands are
## colored buttons in the corner. The buttons belong to BattleMenu. This places and paints them.

const _HELP := preload("res://scenes/gui/color_help.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _FACE := preload("res://scenes/battle/effect_look.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
const _LEVELS := ToonLoadout.LEVEL_COUNT
## A gag that is too high a level to earn experience from these Cogs sits on this duller button.
const _DULL := Color(0.36, 0.56, 0.58)
const _DULL_BONUS := Color(0.62, 0.56, 0.3)
const _BLUE := Color(0.2, 0.55, 0.95)
const _TINTS := {"FIRE": Color(0.95, 0.35, 0.15), "SOS": Color(0.2, 0.55, 0.95), "PASS": Color(0.98, 0.75, 0.1), "RUN": Color(0.6, 0.35, 0.9), "LOCK": Color(0.2, 0.75, 0.25), "RALLY": Color(0.95, 0.4, 0.62)}

var menu: BattleMenu
## True for New Classic.
var page := false
var _page := Rect2()
## The track whose gags are showing. It stays open from round to round.
var open := ToonLoadout.TRACK_COUNT - 3
var _u := 1.0
var _tray := Rect2()
var _row := Rect2()
var _note := Rect2()
var _age := 0.0
## How long ago the tray was drawn, and how long it may rest while no button grows.
var _drawn := 0.0
const _REST := 1.0 / 31.0
## Everyone's picks lined up in the order they go off, with a tip.
var _round := Rect2()
var _arrow := Rect2()
var _grown: Dictionary = {}
## What is being painted on right now: the menu, or the moving layer above it.
var _on: CanvasItem
var _glide: Control
## What the menu showed when it was last painted, and how long ago that was.
var _look := 0
var _rest := 0.0


## How big everything is drawn, before Handheld Mode.
static func unit(rect_height: float) -> float:
	return clampf(rect_height / 720.0, 0.7, 2.4)


static func toon_card(u: float) -> Vector2:
	return Vector2(232.0, 84.0) * u


## The top of the open gag row, for the words the battle puts above it.
static func row_top(view: Vector2, u: float) -> float:
	return view.y - 200.0 * u


## The highest thing it is showing over the gags right now: the card about a gag, everyone's
## picks, or the number of gags.
func roof() -> float:
	if menu._detail_name.visible:
		return _note.position.y
	if _UI.gag_tips_on() and not _picks().is_empty():
		return _round.position.y
	return (_row if _row.size.x > 0.0 else _tray).position.y - 29.0 * _u


func card() -> Rect2:
	return _page


## The top of an open row of gags, with the number of gags over it.
func ceiling() -> float:
	return _tray.position.y - 130.0 * _u


func pick_track(track: int) -> void:
	open = -1 if open == track else track
	_age = 0.0


func layout(view: Vector2) -> void:
	_u = unit(view.y * menu.scale.y)
	if page:
		_layout_page(view)
		return
	var edge := 10.0 * _u
	var side := 60.0 * _u
	var gap := 6.0 * _u
	var right := view.x - edge - side * 2.0 - gap
	var low := view.y - edge - side
	var high := low - gap - side
	_seat(menu._fire, Rect2(right, high, side, side))
	_seat(menu._sos, Rect2(right + side + gap, high, side, side))
	_seat(menu._pass, Rect2(right, low, side if menu._run.visible else side * 2.0 + gap, side))
	_seat(menu._run, Rect2(right + side + gap, low, side, side))
	menu._lock.visible = menu._lock_ready and menu.hold_choices
	_seat(menu._lock, Rect2(right, high - gap - 50.0 * _u, side * 2.0 + gap, 50.0 * _u))
	var aside := _push("battle_buttons", Rect2(right, high - gap - 50.0 * _u, side * 2.0 + gap, view.y - edge - high + gap + 50.0 * _u), view)
	for button: TextureButton in [menu._fire, menu._sos, menu._pass, menu._run, menu._lock]:
		button.position += aside
	# Over the commands and the button to lock in, whether it is there or not, so they never jump.
	# They go along when the commands are moved, and under them when there is no room above.
	var medals := Rect2(Vector2(right, high - gap * 2.0 - 230.0 * _u) + aside, Vector2(side * 2.0 + gap, 180.0 * _u))
	# The Rally button comes between them for a moment.
	menu._rally.visible = menu._rally_ready
	_seat(menu._rally, Rect2(Vector2(right, high - gap * 2.0 - 100.0 * _u) + aside, Vector2(side * 2.0 + gap, 50.0 * _u)))
	if menu._rally_ready:
		medals.position.y -= 56.0 * _u
	var under := medals.position.y < 0.0
	if under:
		medals.position.y = view.y - edge + aside.y + gap
	menu._seat_boosts(medals, 1.0, not under)
	var left := edge if menu._tutorial else edge + toon_card(_u).x + 14.0 * _u
	var lane := maxf(right - 14.0 * _u - left, 1.0)
	var tracks: Array[int] = []
	for track: int in ToonLoadout.TRACK_COUNT:
		menu._track_picks[track].visible = false
		menu._xp_hits[track].visible = false
		if menu._loadout != null and menu._loadout.track_open(track):
			tracks.append(track)
	if not tracks.has(open) and open >= 0:
		open = tracks.back() if not tracks.is_empty() else -1
	var pad := 7.0 * _u
	var count := maxi(tracks.size(), 1)
	var wide := minf((lane - pad * (count + 1)) / count, 128.0 * _u)
	var full := wide * count + pad * (count + 1)
	_tray = Rect2(left + (lane - full) * 0.5, view.y - 99.0 * _u, full, 94.0 * _u)
	# The open row needs room over the tracks wherever they are.
	var push := _push("gags", Rect2(_tray.position.x, row_top(view, _u), full, _tray.end.y - row_top(view, _u)), view)
	_tray.position += push
	_arrow = Rect2(_tray.position + Vector2(9.0, 64.0) * _u, Vector2(full - 18.0 * _u, 25.0 * _u))
	for index: int in tracks.size():
		var pick := menu._track_picks[tracks[index]]
		pick.visible = true
		pick.position = _tray.position + Vector2(pad + index * (wide + pad), pad)
		pick.size = Vector2(wide, 56.0 * _u)
		pick.z_index = 3
		menu._track_faces[tracks[index]].visible = false
		var hit := menu._xp_hits[tracks[index]]
		hit.visible = true
		hit.position = pick.position + Vector2(0.0, pick.size.y * 0.66)
		hit.size = Vector2(wide, pick.size.y * 0.34)
		hit.z_index = 6
	_row = Rect2()
	if open >= 0:
		var step := minf(68.0 * _u, (lane - 20.0 * _u) / _LEVELS)
		var well := step * 0.9
		var size_of := Vector2(step * _LEVELS + 18.0 * _u, well + 20.0 * _u)
		var middle := menu._track_picks[open].position.x + wide * 0.5
		var at := clampf(middle - size_of.x * 0.5, left + push.x, maxf(left + push.x + lane - size_of.x, left + push.x))
		at = clampf(at, edge * 0.5, maxf(view.x - size_of.x - edge * 0.5, edge * 0.5))
		_row = Rect2(at, _tray.position.y - 12.0 * _u - size_of.y, size_of.x, size_of.y)
		for level: int in _LEVELS:
			var slot := menu._slots[open * _LEVELS + level]
			slot.visible = true
			slot.position = _row.position + Vector2(9.0 * _u + level * step + (step - well) * 0.5, (_row.size.y - well) * 0.5)
			slot.size = Vector2(well, well)
			slot.z_index = 3
			slot.modulate = Color.WHITE
			slot.disabled = menu.shut(open) or not menu._loadout.gag_usable(open, level) or menu._loadout.count_of(open, level) <= 0
			if menu.blocked(open) and menu._loadout.gag_usable(open, level):
				menu.mark_slot(open, level, slot.position, slot.size, -0.3)
	for closed: int in tracks:
		if menu.blocked(closed) and closed != open:
			var stamped := menu._track_picks[closed]
			menu.mark_slot(closed, _LEVELS, stamped.position, Vector2(stamped.size.x, stamped.size.y * 0.8), -0.08)
	var over := _row if _row.size.x > 0.0 else _tray
	# It ends before the boosts over the commands.
	var span := minf(500.0 * _u, view.x - edge * 2.0)
	var from := left + push.x
	if clampf(over.get_center().x - span * 0.5, edge, maxf(view.x - span - edge, edge)) + span > from + lane:
		span = minf(span, lane)
	var near := clampf(over.get_center().x - span * 0.5, edge if span < lane else from, maxf(from + lane - span, edge))
	_round = Rect2(clampf(near, edge, maxf(view.x - span - edge, edge)), over.position.y - 82.0 * _u, span, 48.0 * _u)
	if _round.position.y < 2.0:
		_round.position.y = _tray.end.y + 8.0 * _u
	seat_info()
	queue_redraw()


## In the Toontorial everything stays where Tutorial Tom points at it.
func _push(id: String, area: Rect2, view: Vector2) -> Vector2:
	return Vector2.ZERO if menu._tutorial else _UI.shift(id, area, view)


func _layout_page(view: Vector2) -> void:
	_u = minf(_u, view.x / 790.0)
	var size_of := Vector2(760.0, 364.0) * _u
	# As low as the picks under it allow, for the Cogs over it.
	var lift := 36.0 if menu._tutorial else 12.0
	_page = Rect2(Vector2(view.x * 0.5, view.y * 0.5 - lift * _u) - size_of * 0.5, size_of)
	_page.position += _push("gags", Rect2(_page.position, size_of + Vector2(0.0, 59.0 * _u)), view)
	_note = Rect2(_page.end.x - 176.0 * _u, _page.position.y + 14.0 * _u, 162.0 * _u, 210.0 * _u)
	var side := Vector2(78.0, 58.0) * _u
	var x := _note.position.x
	var y := _note.end.y + 9.0 * _u
	var step := side + Vector2.ONE * 6.0 * _u
	_arrow = Rect2(_page.position + Vector2(540.0, 11.0) * _u, Vector2(41.0, 342.0) * _u)
	_round = Rect2(_page.position.x, _page.end.y + 9.0 * _u, 567.0 * _u, 50.0 * _u)
	menu._boosts_beside(_page, Rect2(_note.position + Vector2(6.0, 128.0) * _u, Vector2(_note.size.x - 12.0 * _u, 76.0 * _u)))
	_seat(menu._fire, Rect2(Vector2(x, y), side))
	_seat(menu._pass, Rect2(Vector2(x + step.x, y), side))
	_seat(menu._run, Rect2(Vector2(x, y + step.y), side))
	_seat(menu._sos, Rect2(Vector2(x + step.x, y + step.y) if menu._run.visible else Vector2(x, y + step.y), side if menu._run.visible else Vector2(step.x + side.x, side.y)))
	menu._lock.visible = menu._lock_ready and menu.hold_choices
	_seat(menu._lock, Rect2(_note.position.x, _page.end.y + 9.0 * _u, _note.size.x, 50.0 * _u))
	menu._rally.visible = menu._rally_ready
	_seat(menu._rally, Rect2(_note.position.x, maxf(_page.position.y - 56.0 * _u, 4.0), _note.size.x, 50.0 * _u))
	for track: int in ToonLoadout.TRACK_COUNT:
		menu._track_picks[track].visible = false
		var row := _row_of(track)
		var has := menu._loadout != null and menu._loadout.track_open(track)
		var hit := menu._xp_hits[track]
		hit.visible = has
		hit.position = row.position
		hit.size = Vector2(98.0 * _u, row.size.y)
		hit.z_index = 6
		for level: int in _LEVELS:
			var slot := menu._slots[track * _LEVELS + level]
			slot.visible = has
			slot.position = row.position + Vector2(101.0 + level * 60.5, 3.0) * _u
			slot.size = Vector2(58.0 * _u, row.size.y - 6.0 * _u)
			slot.z_index = 3
			slot.modulate = Color.WHITE
			slot.disabled = not has or menu.shut(track) or not menu._loadout.gag_usable(track, level) or menu._loadout.count_of(track, level) <= 0
			if menu.blocked(track) and has and menu._loadout.gag_usable(track, level):
				menu.mark_slot(track, level, slot.position, slot.size, -0.12)
	seat_info()
	queue_redraw()


func _row_of(track: int) -> Rect2:
	return Rect2(_page.position + Vector2(12.0, 14.0 + track * 48.0) * _u, Vector2(527.0, 45.0) * _u)


func _seat_plate() -> void:
	var data := menu._detail_data
	data.position = _note.position + Vector2(6.0, 110.0) * _u
	data.size = Vector2(_note.size.x - 12.0 * _u, 66.0 * _u)
	data.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	data.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	data.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	data.z_index = 8
	ToonGui.style_label(data, _ART.INK, int(12.5 * _u), Color.TRANSPARENT, 0)
	for label: Label in [menu._detail_name, menu._detail_amount, menu._detail_credit, menu._total]:
		label.modulate = Color.TRANSPARENT
	menu._detail_icon.modulate = Color.TRANSPARENT
	queue_redraw()


func _seat(button: TextureButton, area: Rect2) -> void:
	button.position = area.position
	button.size = area.size
	button.z_index = 4
	button.pivot_offset = area.size * 0.5
	(button.get_child(0) as Label).visible = false


## The card about the gag under the cursor. It grows up from the row.
func seat_info() -> void:
	if page:
		_seat_plate()
		return
	var face := ToonGui.font()
	var px := int(16.0 * _u)
	var pad := 14.0 * _u
	var top := 44.0 * _u
	var data := menu._detail_data
	var wide := 330.0 * _u
	for line: String in data.text.split("\n"):
		wide = maxf(wide, face.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 8.0)
	wide = minf(wide, menu._view().x - pad * 4.0)
	var tall := face.get_multiline_string_size(data.text, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y + 6.0
	var credit := 24.0 * _u if menu._detail_credit.visible else 0.0
	var size_of := Vector2(wide + pad * 2.0, top + tall + credit + pad)
	var under := _row if _row.size.x > 0.0 else _tray
	var x := clampf(under.get_center().x - size_of.x * 0.5, pad, maxf(menu._view().x - size_of.x - pad, pad))
	_note = Rect2(x, maxf(under.position.y - 10.0 * _u - size_of.y, pad * 0.5), size_of.x, size_of.y)
	var below := _tray.end.y + 8.0 * _u
	if under.position.y - 10.0 * _u - size_of.y < 0.0 and below + size_of.y < menu._view().y:
		_note.position.y = below
	data.position = _note.position + Vector2(pad, top)
	data.size = Vector2(wide, tall)
	data.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	data.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	data.z_index = 8
	ToonGui.style_label(data, _ART.INK, px, Color.TRANSPARENT, 0)
	for label: Label in [menu._detail_name, menu._detail_amount, menu._detail_credit, menu._total]:
		label.modulate = Color.TRANSPARENT
	menu._detail_icon.modulate = Color.TRANSPARENT
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_age += delta
	_drawn += delta
	var moving := false
	for button: TextureButton in menu._slots + menu._track_picks + [menu._fire, menu._sos, menu._pass, menu._run, menu._lock]:
		if not button.visible:
			continue
		var goal := 1.0 if button.is_hovered() and not button.disabled else 0.0
		var was := float(_grown.get(button, 0.0))
		_grown[button] = move_toward(was, goal, delta * 9.0)
		moving = moving or was != goal or button.button_pressed
	_rest += delta
	if moving or _rest >= 1.0 or open >= 0 and not page and _age < 0.25:
		queue_redraw()
	# The arrow and the glow only drift, so 30 drawings a second are plenty for them.
	if _drawn >= _REST:
		_drawn = 0.0
		if _looks() != _look:
			queue_redraw()
		_glide.queue_redraw()


func _ready() -> void:
	_glide = Control.new()
	_glide.name = "Glide"
	_glide.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_glide)
	_glide.draw.connect(_draw_glide)


## Changes when the menu has to be painted again.
func _looks() -> int:
	var bag := menu._loadout
	if bag == null:
		return 0
	var words := [menu._detail_name.visible, menu._detail_name.text, menu._detail_icon.visible, menu._detail_icon.texture, menu._detail_amount.visible, menu._detail_amount.text, menu._detail_credit.visible, menu._detail_credit.text, menu._total.text, menu._no_credit]
	var round_now := [menu._draft, menu._preview_choices, menu.heard, menu.denied, menu.locks, menu._bonus_track, menu._credit_level, menu.coming, menu._hover, menu._tutorial, open, _u]
	var buttons := []
	for button: TextureButton in [menu._fire, menu._sos, menu._pass, menu._run, menu._lock, menu._rally]:
		buttons.append_array([button.visible, button.disabled, (button.get_child(0) as Label).text])
	return [words, round_now, buttons, bag._counts, bag._unlocked, bag._exp, bag._organic, _UI.gag_tips_on()].hash()


## What moves by itself: the chevrons on the arrow, the button to lock in, the gag
## that was picked and the track with a bonus.
func _draw_glide() -> void:
	if menu._loadout == null:
		return
	_on = _glide
	if page:
		_draw_arrow(true)
	elif _tray.size.x > 20.0:
		_draw_arrow(false)
	for caption: String in ["LOCK", "RALLY"]:
		_draw_command(caption)
	if page:
		for track: int in ToonLoadout.TRACK_COUNT:
			if not menu._loadout.track_open(track):
				continue
			for level: int in _LEVELS:
				if track == menu._bonus_track or menu._draft == Vector2i(track, level):
					_draw_cell(track, level, Color(0.55, 0.45, 0.45) if menu.blocked(track) else ToonLoadout.TRACK_COLORS[track])
	else:
		if menu._bonus_track >= 0 and menu._track_picks[menu._bonus_track].visible:
			_draw_tab(menu._bonus_track)
			if menu.heard == menu._bonus_track and not menu.blocked(menu.heard):
				var tab := menu._track_picks[menu.heard]
				_heard_tag(tab.position + Vector2(tab.size.x * 0.5, 3.0 * _u))
		if open >= 0 and _row.size.x > 0.0 and _age >= 0.16:
			for level: int in _LEVELS:
				if open == menu._bonus_track or menu._draft == Vector2i(open, level):
					_draw_gag(level, ToonLoadout.TRACK_COLORS[open])
			if open == menu.heard and not menu.blocked(open):
				_heard_tag(_row.position + Vector2(38.0 * _u, 0.0))
	_on = self


func _area(button: TextureButton, more := 0.12) -> Rect2:
	var area := Rect2(button.position, button.size)
	var grow_by := minf(area.size.x, area.size.y) * 0.5 * more * float(_grown.get(button, 0.0))
	if button.button_pressed:
		grow_by = -2.0 * _u
	return area.grow(grow_by)


## The whole menu. It is only painted again when something on it changed. What
## glides or glows all the time is on the thin layer above, which costs little.
func _draw() -> void:
	_on = self
	_look = _looks()
	_rest = 0.0
	if menu._loadout == null:
		return
	if page:
		_draw_page()
	for caption: String in _TINTS:
		if not caption in ["LOCK", "RALLY"]:
			_draw_command(caption)
	if _UI.gag_tips_on() and not menu._detail_name.visible or page and _UI.gag_tips_on():
		_draw_round()
	if page:
		return
	if _tray.size.x > 20.0:
		_ART.card(_on, _tray, 20.0 * _u, _BLUE, 4.0 * _u)
	for track: int in ToonLoadout.TRACK_COUNT:
		if menu._track_picks[track].visible:
			_draw_tab(track)
	if open >= 0 and _row.size.x > 0.0:
		_draw_row()
	if menu.heard >= 0 and not menu.blocked(menu.heard) and menu._track_picks[menu.heard].visible:
		var tab := menu._track_picks[menu.heard]
		_heard_tag(tab.position + Vector2(tab.size.x * 0.5, 3.0 * _u))
		if open == menu.heard and _row.size.x > 0.0:
			_heard_tag(_row.position + Vector2(38.0 * _u, 0.0))
	if menu._detail_name.visible:
		_draw_note()
	else:
		var under := _row if _row.size.x > 0.0 else _tray
		var words := "Click a gag to attack!" if menu._tutorial else menu._total.text.replace("\n", ": ").replace(" / ", "/")
		var pill := Rect2(under.get_center().x - 88.0 * _u, under.position.y - 27.0 * _u, 176.0 * _u, 25.0 * _u)
		_ART.blob(_on, pill.grow(2.0 * _u), 14.0 * _u, _ART.GOLD.lightened(0.3), _ART.GOLD.darkened(0.15))
		_ART.blob(_on, pill, 12.0 * _u, _ART.INK, _ART.INK)
		_ART.write(_on, words, pill.get_center(), int(15.0 * _u), pill.size.x * 0.9, _ART.GOLD.lightened(0.4))


func _draw_command(caption: String) -> void:
	var button: TextureButton = {"FIRE": menu._fire, "SOS": menu._sos, "PASS": menu._pass, "RUN": menu._run, "LOCK": menu._lock, "RALLY": menu._rally}[caption]
	if not button.visible:
		return
	var area := _area(button)
	var tint: Color = _TINTS[caption]
	if button.disabled:
		tint = Color(0.6, 0.6, 0.66)
	elif caption in ["LOCK", "RALLY"]:
		area = area.grow((1.5 + 1.5 * sin(_age * 6.0)) * _u)
	_gloss(area, 18.0 * _u, tint)
	var words := "LOCK IN!" if caption == "LOCK" else (button.get_child(0) as Label).text
	var slips := words.trim_prefix("FIRE ") if words.begins_with("FIRE ") else ""
	_ART.write(_on, "FIRE" if slips != "" else words, area.get_center(), int(21.0 * _u), area.size.x * 0.82, Color.WHITE, _ART.INK, int(6.0 * _u))
	if slips != "":
		_badge(area.end - Vector2(9.0, 9.0) * _u, slips, _ART.INK)


## The track's turn in the round.
func _number(at: Vector2, track: int) -> void:
	_on.draw_circle(at, 9.5 * _u, _ART.INK, true, -1.0, true)
	_on.draw_circle(at, 8.0 * _u, _ART.GOLD, true, -1.0, true)
	_ART.write(_on, str(track + 1), at, int(13.0 * _u), 14.0 * _u, _ART.INK)


## One long arrow from Toon-Up to Drop. It runs down beside the gag page, and to the right
## under the tabs of New Minimal.
func _draw_arrow(down: bool) -> void:
	var along := _arrow.size.y if down else _arrow.size.x
	var wide := _arrow.size.x if down else _arrow.size.y
	# Drawn pointing right from the left end, then turned.
	var place := Transform2D(PI * 0.5, Vector2(_arrow.get_center().x, _arrow.position.y)) if down else Transform2D(0.0, Vector2(_arrow.position.x, _arrow.get_center().y))
	_on.draw_set_transform_matrix(place)
	var head := wide * 0.9
	var half := wide * 0.4
	var tip := wide * (0.56 if down else 0.58)
	for pass_at: int in 2:
		var more := 2.5 * _u if pass_at == 0 else 0.0
		var top := _ART.INK if pass_at == 0 else _ART.GOLD.lightened(0.45)
		var low := _ART.INK if pass_at == 0 else Color(1.0, 0.62, 0.1)
		_ART.blob(_on, Rect2(-more, -half - more, along - head * 0.8 + more, (half + more) * 2.0), half * 0.8, top, low)
		var back := along - head - more * 0.9
		_on.draw_polygon(PackedVector2Array([Vector2(back, -tip - more * 1.7), Vector2(along + more * 1.4, 0.0), Vector2(back, tip + more * 1.7)]), PackedColorArray([top, top.lerp(low, 0.5), low]))
	var words := "Order of gag operations"
	var face := ToonGui.sign_font()
	if down:
		_on.draw_set_transform_matrix(Transform2D.IDENTITY)
		_stack(words.to_upper(), Rect2(_arrow.position.x, _arrow.position.y + 5.0 * _u, wide, along - head - 5.0 * _u), half * 1.5, face)
		return
	# Little chevrons glide along it, clear of the words.
	var px := int(half * 1.7)
	while px > 7 and face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > (along - head) * 0.8:
		px -= 1
	var middle := (along - head) * 0.5
	var room := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5 + 10.0 * _u
	var step := 22.0 * _u
	var at := fmod(_age * 26.0 * _u, step) + 6.0 * _u
	while at < along - head - 8.0 * _u:
		if absf(at - middle) > room:
			_on.draw_polyline(PackedVector2Array([Vector2(at - half * 0.3, -half * 0.5), Vector2(at + half * 0.25, 0.0), Vector2(at - half * 0.3, half * 0.5)]), Color(1.0, 1.0, 1.0, 0.85), 2.4 * _u, true)
		at += step
	_ART.write(_on, words, Vector2(middle, 0.0), px, along, Color.WHITE, _ART.INK, int(5.0 * _u), 0.5, face)
	_on.draw_set_transform_matrix(Transform2D.IDENTITY)


## Words with every letter upright, one under the other, filling the space from top to bottom.
func _stack(words: String, area: Rect2, most_wide: float, face: Font) -> void:
	const GAP := 0.55
	var gaps := words.count(" ")
	var tall := area.size.y / (float(words.length() - gaps) + float(gaps) * GAP)
	var y := area.position.y
	for letter: String in words:
		if letter == " ":
			y += tall * GAP
			continue
		_ART.write(_on, letter, Vector2(area.get_center().x, y + tall * 0.5), int(tall * 1.12), most_wide, Color.WHITE, _ART.INK, int(4.0 * _u), 0.5, face)
		y += tall


## Each living Toon's pick this round, as [track, level], in the order the gags go off.
func _picks() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var mine := false
	for item: Variant in menu._preview_choices:
		if not (item is Dictionary):
			continue
		var choice: Dictionary = item
		var track := int(choice.get("track", -1))
		mine = mine or int(choice.get("id", 0)) == ToonNet.peer_id()
		if track >= 0 and track < ToonLoadout.TRACK_COUNT:
			found.append(Vector2i(track, int(choice.get("level", 0))))
	if not mine and menu._draft.x >= 0:
		found.append(menu._draft)
	found.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	return found


func _tip(picks: Array[Vector2i]) -> String:
	var count: Array[int] = []
	count.resize(ToonLoadout.TRACK_COUNT)
	for pick: Vector2i in picks:
		count[pick.x] += 1
	if count[1] > 0 and count[2] > 0:
		return "Trap goes first, then Lure walks the Cog into it!"
	if count[2] > 0 and count[6] > 0 and count[3] + count[4] + count[5] == 0:
		return "Careful! Drop misses a lured Cog."
	if count[2] > 0 and count[3] > 0 and count[4] + count[5] > 0:
		return "Careful! Sound goes before Throw and wakes the Cog."
	if count[2] > 0 and count[4] + count[5] > 0:
		return "Lure goes first, so your %s hits harder!" % ("Throw" if count[4] > 0 else "Squirt")
	if count[2] > 0 and count[3] > 0:
		return "Careful! Sound wakes up lured Cogs."
	for track: int in range(3, 7):
		if count[track] > 1:
			return "Two %s gags on one Cog do bonus damage!" % ToonLoadout.TRACK_NAMES[track]
	if count[1] > 0:
		return "Trap needs a Lure to set it off."
	if count[2] > 0:
		return "Next, a Throw or Squirt hits a lured Cog harder!"
	if picks.size() == 1:
		return "%s is number %d in the gag order." % [ToonLoadout.TRACK_NAMES[picks[0].x], picks[0].x + 1]
	return "%s goes first, then %s." % [ToonLoadout.TRACK_NAMES[picks[0].x], ToonLoadout.TRACK_NAMES[picks[-1].x]]


func _draw_round() -> void:
	var picks := _picks()
	if picks.is_empty():
		return
	_ART.card(_on, _round, 17.0 * _u, Color(0.25, 0.75, 0.35), 4.0 * _u)
	var y := _round.get_center().y
	var x := _round.position.x + 25.0 * _u
	for index: int in picks.size():
		var pick := picks[index]
		if index > 0:
			_on.draw_polyline(PackedVector2Array([Vector2(x - 23.0 * _u, y - 5.0 * _u), Vector2(x - 18.0 * _u, y), Vector2(x - 23.0 * _u, y + 5.0 * _u)]), _ART.INK, 3.0 * _u, true)
		var color: Color = ToonLoadout.TRACK_COLORS[pick.x]
		_on.draw_circle(Vector2(x, y), 16.0 * _u, _ART.INK, true, -1.0, true)
		_on.draw_circle(Vector2(x, y), 14.5 * _u, color.lightened(0.35), true, -1.0, true)
		_on.draw_texture_rect(BattleMenu.icon_for(pick.x, pick.y), Rect2(x - 11.5 * _u, y - 11.5 * _u, 23.0 * _u, 23.0 * _u), false)
		_number(Vector2(x - 11.0 * _u, y - 12.0 * _u), pick.x)
		x += 41.0 * _u
	x -= 17.0 * _u
	var room := _round.end.x - 12.0 * _u - x
	_ART.write(_on, _tip(picks), Vector2(x + room * 0.5, y), int(17.0 * _u), room, _ART.INK)


func _draw_page() -> void:
	_ART.card(_on, _page, 24.0 * _u, _BLUE, 6.0 * _u)
	for track: int in ToonLoadout.TRACK_COUNT:
		_draw_page_row(track)
	# The yellow plate. It shows the bag until the cursor is on a gag.
	_gloss(_note, 16.0 * _u, Color(1.0, 0.86, 0.35))
	var middle := _note.get_center().x
	var room := _note.size.x - 20.0 * _u
	var top := _note.position.y
	if not menu._detail_name.visible:
		var count := menu._total.text.split("\n")
		_ART.write(_on, count[0], Vector2(middle, top + 74.0 * _u), int(20.0 * _u), room, _ART.INK)
		_ART.write(_on, count[count.size() - 1], Vector2(middle, top + 106.0 * _u), int(30.0 * _u), room, Color.WHITE, _ART.INK, int(7.0 * _u))
		if menu._tutorial:
			_ART.write(_on, "Click a gag to attack!", Vector2(middle, top + 150.0 * _u), int(16.0 * _u), room, _ART.INK)
		return
	_ART.write(_on, menu._detail_name.text, Vector2(middle, top + 21.0 * _u), int(19.0 * _u), room, Color.WHITE, _ART.INK, int(6.0 * _u))
	if menu._detail_icon.visible:
		_ART.medal(_on, Vector2(middle, top + 68.0 * _u), 34.0 * _u, Color(0.55, 0.8, 1.0), menu._detail_icon.texture)
	if menu._detail_amount.visible:
		_ART.write(_on, menu._detail_amount.text.replace(" / ", "/"), Vector2(_note.end.x - 13.0 * _u, top + 98.0 * _u), int(15.0 * _u), room * 0.4, _ART.INK, Color.TRANSPARENT, 0, 1.0)
	if menu._detail_credit.visible:
		var ink := Color(0.75, 0.1, 0.05) if menu._no_credit else Color(0.05, 0.42, 0.1)
		_ART.write(_on, menu._detail_credit.text, Vector2(middle, _note.end.y - 18.0 * _u), int(14.0 * _u), room, ink)


func _draw_page_row(track: int) -> void:
	var row := _row_of(track)
	var color: Color = ToonLoadout.TRACK_COLORS[track]
	var has := menu._loadout.track_open(track)
	if menu.blocked(track):
		color = Color(0.55, 0.45, 0.45)
	_ART.blob(_on, row, 13.0 * _u, color.darkened(0.3), color.darkened(0.45))
	_ART.blob(_on, row.grow(-2.0 * _u), 11.0 * _u, color.lightened(0.35), color)
	_number(row.position + Vector2(2.0 * _u, row.size.y * 0.5), track)
	var middle := row.position + Vector2(56.0 * _u, row.size.y * (0.34 if has else 0.5))
	_ART.write(_on, ToonLoadout.TRACK_NAMES[track], middle, int(17.0 * _u), 78.0 * _u, Color.WHITE if has else Color(1.0, 1.0, 1.0, 0.65), _ART.INK if has else Color(_ART.INK, 0.4), int(5.0 * _u))
	if not has:
		return
	var have := menu._loadout.experience_of(track)
	var need := maxi(menu._loadout.next_skill(track), 1)
	var tube := Rect2(row.position + Vector2(17.0 * _u, row.size.y * 0.63), Vector2(78.0, 10.5) * _u)
	_draw_points(track, tube, have, need, 10.5, Vector2(row.position.x + 87.0 * _u, row.position.y + 6.0 * _u))
	for level: int in _LEVELS:
		_draw_cell(track, level, color)
	if track == menu.heard and not menu.blocked(track):
		_heard_tag(row.position + Vector2(56.0 * _u, 3.0 * _u))


## One gag button of the page. A gag the Toon has not learned is a faint hollow.
func _draw_cell(track: int, level: int, color: Color) -> void:
	var slot := menu._slots[track * _LEVELS + level]
	var area := _area(slot, 0.24)
	var bend := 12.0 * _u
	if not menu._loadout.gag_usable(track, level):
		var hollow := Color(_ART.INK, 0.13)
		_ART.blob(_on, area.grow(-3.0 * _u), bend, hollow, hollow)
		return
	if menu._draft == Vector2i(track, level):
		_ART.blob(_on, area.grow((3.0 + sin(_age * 6.0)) * _u), bend + 3.0 * _u, Color.WHITE, _ART.GOLD)
	var grown := menu._loadout.is_organic(track, level)
	var strong := grown or track == menu._bonus_track
	var face := Color(0.62, 0.64, 0.7) if slot.disabled else _DULL if menu.no_gain(level) else Color(0.25, 0.68, 1.0)
	if track == menu._bonus_track and not slot.disabled:
		face = face.lerp(_DULL_BONUS if menu.no_gain(level) else Color(1.0, 0.65, 0.1), 0.5 + 0.5 * sin(_age * 5.0))
	elif float(_grown.get(slot, 0.0)) > 0.0:
		face = face.lightened(0.25 * float(_grown[slot]))
	_gloss(area, bend, face, color.darkened(0.6))
	var half := area.size.y * 0.41
	_on.draw_texture_rect(BattleMenu.icon_for(track, level), Rect2(area.get_center() - Vector2(half + 6.0 * _u, half), Vector2.ONE * half * 2.0), false, Color(1.0, 1.0, 1.0, 0.4) if slot.disabled else BattleMenu.NO_GAIN_ICON if menu.no_gain(level) else Color.WHITE)
	var owned := menu._loadout.count_of(track, level)
	var edge := Color(0.1, 0.5, 0.15) if strong else _ART.INK
	_ART.write(_on, str(owned), area.end - Vector2(6.0 * _u, 12.0 * _u), int((20.0 if strong else 16.0) * _u), 30.0 * _u, Color.WHITE if owned > 0 else Color(1.0, 0.7, 0.65), edge, int(6.0 * _u), 1.0)
	if grown:
		_ART.leaf(_on, area.position + Vector2(12.0, 12.0) * _u, 19.0 * _u, slot.disabled)
	elif strong:
		_HELP.draw_mark(_on, "+", area.position + Vector2(11.0, 11.0) * _u, int(20.0 * _u))


## A little steel tag over a track the Metronome remembers.
func _heard_tag(top: Vector2) -> void:
	var area := Rect2(top - Vector2(33.0, 11.0) * _u, Vector2(66.0, 22.0) * _u)
	_FACE.plate(_on, area, _BEAT.PLUM, 0.55 * _u)
	_ART.write(_on, "HALF", area.get_center(), int(14.0 * _u), 46.0 * _u, _BEAT.PLUM.darkened(0.45), Color.TRANSPARENT, 0, 0.5, ToonGui.suit_font())


## A thick ink edge, a color face that is lighter at the top, and a shine.
func _gloss(area: Rect2, bend: float, tint: Color, edge := _ART.INK) -> void:
	var shade := Color(0.0, 0.0, 0.0, 0.3)
	_ART.blob(_on, Rect2(area.position + Vector2(1.0, 4.0) * _u, area.size), bend, shade, shade)
	_ART.blob(_on, area, bend, edge, edge)
	var face := area.grow(-3.0 * _u)
	_ART.blob(_on, face, bend - 3.0 * _u, tint.lightened(0.35), tint.darkened(0.1))
	_ART.blob(_on, Rect2(face.position + Vector2(face.size.x * 0.1, face.size.y * 0.06), Vector2(face.size.x * 0.8, face.size.y * 0.24)), bend, Color(1.0, 1.0, 1.0, 0.6), Color(1.0, 1.0, 1.0, 0.12))


func _badge(at: Vector2, words: String, tint: Color, large := 1.0) -> void:
	var by := _u * large
	_on.draw_circle(at, 11.5 * by, Color.WHITE, true, -1.0, true)
	_on.draw_circle(at, 10.0 * by, tint, true, -1.0, true)
	_ART.write(_on, words, at, int(13.0 * by), 17.0 * by, Color.WHITE)


func _draw_tab(track: int) -> void:
	var pick := menu._track_picks[track]
	var area := _area(pick, 0.08)
	var shown := track == open
	var color: Color = ToonLoadout.TRACK_COLORS[track]
	if menu.blocked(track):
		color = Color(0.55, 0.45, 0.45)
	elif track == menu._bonus_track:
		color = color.lerp(Color(1.0, 0.75, 0.2), 0.5 + 0.5 * sin(_age * 5.0))
	if shown:
		_ART.blob(_on, area.grow(2.5 * _u), 15.0 * _u, _ART.GOLD.lightened(0.3), _ART.GOLD)
	_gloss(area, 14.0 * _u, color if shown else color.darkened(0.12))
	var hub := area.position + Vector2(22.0 * _u, area.size.y * 0.36)
	var room := area.size.x - 46.0 * _u
	var picture := BattleMenu.icon_for(track, _best(track))
	_on.draw_circle(hub, 16.0 * _u, Color(1.0, 1.0, 1.0, 0.85), true, -1.0, true)
	_on.draw_texture_rect(picture, Rect2(hub - Vector2.ONE * 14.0 * _u, Vector2.ONE * 28.0 * _u), false)
	_ART.write(_on, ToonLoadout.TRACK_NAMES[track], Vector2(hub.x + 19.0 * _u + room * 0.5, hub.y), int(17.0 * _u), room, Color.WHITE, _ART.INK, int(5.0 * _u))
	_number(area.position + Vector2(4.0, 5.0) * _u, track)
	var have := menu._loadout.experience_of(track)
	var need := maxi(menu._loadout.next_skill(track), 1)
	var tube := Rect2(area.position + Vector2(9.0 * _u, area.size.y * 0.69), Vector2(area.size.x - 18.0 * _u, 11.0 * _u))
	_draw_points(track, tube, have, need, 11.0, Vector2(area.end.x - 15.0 * _u, area.position.y + 4.0 * _u))


## The track's points, with what this trip has earned so far in stripes and on a badge.
func _draw_points(track: int, tube: Rect2, have: int, need: int, px: float, badge: Vector2) -> void:
	var more := menu.points_coming(track)
	_ART.bar(_on, tube, float(have - more.x) / need, float(more.x + more.y) / need, Color(0.3, 0.75, 1.0) if more.x + more.y > 0 else _ART.GOLD)
	# A finished track stops at its last number.
	var shown := mini(have + more.y, need) if have >= need else have + more.y
	_ART.write(_on, "%d / %d" % [shown, need], tube.get_center(), int(px * _u), tube.size.x * 0.94, Color.WHITE, _ART.INK, int(4.0 * _u))
	if more.x + more.y <= 0:
		return
	var words := "+%d" % (more.x + more.y)
	var half := Vector2(maxf(ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.0 * _u)).x * 0.5 + 6.0 * _u, 13.0 * _u), 8.0 * _u)
	var green := Color(0.25, 0.75, 0.25)
	_ART.blob(_on, Rect2(badge - half, half * 2.0), half.y, green.darkened(0.45), green.darkened(0.45))
	_ART.blob(_on, Rect2(badge - half, half * 2.0).grow(-1.5 * _u), half.y, green.lightened(0.35), green)
	_ART.write(_on, words, badge, int(12.0 * _u), half.x * 2.0, Color.WHITE, green.darkened(0.65), int(4.0 * _u))


## The highest gag this Toon has in the track, for its tab.
func _best(track: int) -> int:
	for level: int in range(_LEVELS - 1, -1, -1):
		if menu._loadout.gag_usable(track, level):
			return level
	return 0


func _draw_row() -> void:
	var color: Color = ToonLoadout.TRACK_COLORS[open]
	var rise := 1.0 - minf(_age / 0.16, 1.0)
	_on.draw_set_transform(Vector2(0.0, rise * rise * 26.0 * _u))
	var pick := menu._track_picks[open]
	var tip := pick.position.x + pick.size.x * 0.5
	var base := _row.end.y - 1.0
	_ART.card(_on, _row, 22.0 * _u, color, 4.0 * _u)
	_on.draw_colored_polygon(PackedVector2Array([Vector2(tip - 11.0 * _u, base), Vector2(tip + 11.0 * _u, base), Vector2(tip, base + 11.0 * _u)]), color.darkened(0.25))
	for level: int in _LEVELS:
		_draw_gag(level, color)
	_on.draw_set_transform(Vector2.ZERO)


func _draw_gag(level: int, color: Color) -> void:
	var slot := menu._slots[open * _LEVELS + level]
	var area := _area(slot, 0.2)
	var hub := area.get_center()
	var radius := area.size.x * 0.5
	if not menu._loadout.gag_usable(open, level):
		_on.draw_circle(hub, radius * 0.86, Color(_ART.INK, 0.2), true, -1.0, true)
		_on.draw_arc(hub - Vector2(0.0, radius * 0.16), radius * 0.2, PI, TAU, 12, Color(_ART.INK, 0.5), radius * 0.09, true)
		var body := Color(_ART.INK, 0.5)
		_ART.blob(_on, Rect2(hub - Vector2(radius * 0.3, radius * 0.14), Vector2(radius * 0.6, radius * 0.46)), radius * 0.1, body, body)
		return
	var owned := menu._loadout.count_of(open, level)
	var chosen := menu._draft == Vector2i(open, level)
	if chosen:
		_on.draw_circle(hub, radius * (1.1 + 0.05 * sin(_age * 6.0)), _ART.GOLD, true, -1.0, true)
	_on.draw_circle(hub + Vector2(0.0, radius * 0.1), radius, Color(0.0, 0.0, 0.0, 0.25), true, -1.0, true)
	_on.draw_circle(hub, radius, _ART.INK, true, -1.0, true)
	var face := Color(0.72, 0.72, 0.76) if slot.disabled else _DULL if menu.no_gain(level) else color.lerp(Color(0.55, 0.85, 1.0), 0.35)
	if open == menu._bonus_track and not slot.disabled:
		face = face.lerp(_DULL_BONUS if menu.no_gain(level) else Color(1.0, 0.65, 0.1), 0.5 + 0.5 * sin(_age * 5.0))
	_on.draw_circle(hub, radius * 0.91, face.darkened(0.12), true, -1.0, true)
	_on.draw_circle(hub - Vector2(0.0, radius * 0.07), radius * 0.82, face.lightened(0.5), true, -1.0, true)
	var half := radius * 0.74
	_on.draw_texture_rect(BattleMenu.icon_for(open, level), Rect2(hub - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, Color(1.0, 1.0, 1.0, 0.35) if slot.disabled else BattleMenu.NO_GAIN_ICON if menu.no_gain(level) else Color.WHITE)
	var grown := menu._loadout.is_organic(open, level)
	var strong := grown or open == menu._bonus_track
	var tint := Color(0.75, 0.25, 0.25) if owned <= 0 else Color(0.15, 0.6, 0.2) if strong else _ART.INK
	_badge(hub + Vector2(radius, radius) * 0.68, str(owned), tint, 1.25 if strong else 1.0)
	if grown:
		_ART.leaf(_on, hub - Vector2(radius, radius) * 0.68, 20.0 * _u, slot.disabled)


func _draw_note() -> void:
	var color: Color = ToonLoadout.TRACK_COLORS[menu._hover.x] if menu._hover.x >= 0 else ToonLoadout.TRACK_COLORS[maxi(open, 0)]
	_ART.card(_on, _note, 18.0 * _u, color, 4.0 * _u)
	var pad := 12.0 * _u
	var x := _note.position.x + pad
	var y := _note.position.y + 25.0 * _u
	if menu._detail_icon.visible:
		_ART.medal(_on, Vector2(_note.position.x + 14.0 * _u, _note.position.y + 16.0 * _u), 24.0 * _u, color.lightened(0.4), menu._detail_icon.texture)
		x += 34.0 * _u
	var room := _note.end.x - pad - x
	var amount := menu._detail_amount.text.replace(" / ", "/") if menu._detail_amount.visible else ""
	_ART.write(_on, menu._detail_name.text, Vector2(x, y), int(22.0 * _u), room * 0.74, Color.WHITE, _ART.INK, int(6.0 * _u), 0.0)
	if amount != "":
		_ART.write(_on, amount, Vector2(_note.end.x - pad, y), int(18.0 * _u), room * 0.24, _ART.INK, Color.TRANSPARENT, 0, 1.0)
	if menu._detail_credit.visible:
		var ink := Color(0.8, 0.15, 0.1) if menu._no_credit else Color(0.1, 0.5, 0.15)
		_ART.write(_on, menu._detail_credit.text, Vector2(_note.get_center().x, _note.end.y - 19.0 * _u), int(15.0 * _u), _note.size.x - pad * 2.0, ink)
