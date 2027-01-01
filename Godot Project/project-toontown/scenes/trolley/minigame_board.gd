class_name MinigameBoard
extends Control

## The score displays of the trolley games, in the places the original used.
## One aspect unit is half the viewport height, and x is counted from the middle.
## "avatar" and "maze" are a card with a toon's Laff Meter, name, and points. "jar" is the
## Jellybean Jar. "ring" is the strip along the bottom of the Ring Game.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _YELLOW := Color(0.95, 0.95, 0, 1)
const _RINGS := 16
const _CARD := Vector2(0.44, 0.235)
const _GOOD := Color(0.3, 0.85, 0.3)
const _BAD := Color(0.95, 0.2, 0.17)
const _TEAM := Color(1.0, 0.8, 0.12)

var kind := ""
## Another rider's card. Left empty, it is the local toon's.
var who: ToonStyle
var who_name := ""
var who_laff := Vector2i(15, 15)
var _shown := 0
var _panel_scale := 1.0
var _origin := Vector2.ZERO
var _tint := Color(0.24, 0.55, 0.9)
var _head_h := 3.21496
## 0 is still to come, 1 is a hit, 2 is a miss, and 3 is a hit by the whole group.
var _results: Array[int] = []
var _popped: Array[float] = []
var _throb: Tween
var _pop := 0.0
var _called := ""

var _card: TextureRect
var _jar_root: Control
## The best reward so far, which is a full jar here.
var _most := 1
var _number: Label
var _title: Label
var _meter: LaffMeter


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := get_viewport()
	if not view.size_changed.is_connected(relayout):
		view.size_changed.connect(relayout)


func open(which: String) -> void:
	kind = which
	if kind == "avatar" or kind == "maze":
		_build_avatar()
	elif kind == "jar":
		_build_jar()
	elif kind == "ring":
		for _index in _RINGS:
			_results.append(0)
			_popped.append(0.0)
	relayout()


func relayout() -> void:
	if kind == "jar":
		_layout_jar()
	elif _meter != null:
		var spot := _anchor(_origin.x - 0.125 * _panel_scale, _origin.y - 0.005 * _panel_scale)
		_meter.place(spot, _aspect_px(_head_h * 0.052 * _panel_scale))
	queue_redraw()


## Sets the digits without the jar throb. begin() uses this for the opening value.
func prime(points: int) -> void:
	_shown = points
	_paint_number()


func sync(points: int) -> void:
	if kind == "ring":
		return
	if points == _shown:
		return
	_shown = points
	_pop = 1.0
	_paint_number()
	if kind == "jar":
		_pulse_jar()


func move_to(spot: Vector2) -> void:
	_origin = spot
	relayout()


## Jungle Vines ends with every card twice as big in the middle of the screen.
func present(spot: Vector2, seconds: float) -> void:
	var from := _origin
	var the_size := _panel_scale
	var tween := create_tween()
	tween.tween_method(func(u: float) -> void:
		var eased := u * u * (3.0 - 2.0 * u)
		_origin = from.lerp(spot, eased)
		_panel_scale = lerpf(the_size, the_size * 2.0, eased)
		relayout()
	, 0.0, 1.0, seconds)


func mark_ring(index: int, success: bool) -> void:
	if index < 0 or index >= _results.size():
		return
	_results[index] = 1 if success else 2
	_popped[index] = 1.0
	queue_redraw()


## Everyone swam through this one, so its mark turns gold.
func gild_ring(index: int) -> void:
	if index >= 0 and index < _results.size() and _results[index] != 3:
		_results[index] = 3
		_popped[index] = 1.0
		queue_redraw()


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(_pop - delta * 4.0, 0.0)
		queue_redraw()
	for index: int in _popped.size():
		if _popped[index] > 0.0:
			_popped[index] = maxf(_popped[index] - delta * 3.0, 0.0)
			queue_redraw()


func _draw() -> void:
	if kind == "avatar" or kind == "maze":
		_draw_card()
	elif kind == "ring":
		_draw_strip()


func _build_avatar() -> void:
	_panel_scale = 0.9 if kind == "avatar" else 1.0
	_origin = Vector2(0.75, 0.85) if kind == "avatar" else Vector2(1.12, 0.5)
	var style := who if who != null else ToonRoster.selected_style()
	_head_h = _head_height(style)
	_called = who_name if who_name != "" else _toon_name(style)
	if style != null:
		_tint = ToonStyle.fur_color(style.head_color)
		# A white or black toon would lose the edge of its card.
		if _tint.s < 0.15:
			_tint = Color(0.45, 0.55, 0.75)
		_tint.a = 1.0
	_meter = LaffMeter.new()
	_meter.setup(style)
	var loadout := ToonLoadout.for_selected()
	if who_name != "":
		_meter.set_hp(who_laff.x, who_laff.y, true)
	elif loadout != null:
		_meter.set_hp(loadout.hp, loadout.max_hp, true)
	add_child(_meter)


func _draw_card() -> void:
	var unit := _aspect_px(1.0) * _panel_scale
	if unit < 4.0:
		return
	var box := Rect2(_anchor(_origin.x, _origin.y) - _CARD * unit * 0.5, _CARD * unit)
	_ART.card(self, box, 0.055 * unit, _tint, 0.014 * unit)
	var right := box.position.x + box.size.x * 0.67
	_ART.fit(self, _called, Vector2(right + 0.008 * unit, box.position.y + 0.052 * unit), int(0.05 * unit), box.size.x * 0.52, _ART.INK, 0.5)
	var plate := Rect2(Vector2(right, box.position.y + 0.15 * unit) - Vector2(0.115, 0.055) * unit, Vector2(0.23, 0.11) * unit)
	_ART.shape(self, plate, 0.035 * unit, Color(0.2, 0.27, 0.62), Color(0.3, 0.39, 0.8), _ART.INK, 0.006 * unit)
	_ART.write(self, str(_shown), plate.get_center(), int(0.092 * unit * (1.0 + 0.3 * _pop)), plate.size.x * 1.2, Color(1.0, 0.93, 0.3), _ART.INK, int(0.02 * unit))


## Sixteen beads on a tray: a check for each group of rings, a cross for each miss.
func _draw_strip() -> void:
	var unit := _aspect_px(1.0)
	if unit < 4.0:
		return
	var step := 0.085 * unit
	var first := _anchor(-1.0, -0.915)
	var tray := Rect2(first - Vector2(0.06, 0.055) * unit, Vector2(step * (_RINGS - 1) + 0.12 * unit, 0.11 * unit))
	_ART.shape(self, tray, 0.055 * unit, Color(0.12, 0.3, 0.62, 0.85), Color(0.08, 0.2, 0.48, 0.85), Color(1.0, 1.0, 1.0, 0.9), 0.007 * unit)
	for index: int in _results.size():
		var hub := first + Vector2(step * index, 0.0)
		var radius := 0.032 * unit * (1.0 + 0.7 * _popped[index])
		var result := _results[index]
		if result == 0:
			draw_circle(hub, radius * 0.8, Color(1.0, 1.0, 1.0, 0.28), true, -1.0, true)
			continue
		var tint := _BAD if result == 2 else (_TEAM if result == 3 else _GOOD)
		draw_circle(hub, radius * 1.08, _ART.INK, true, -1.0, true)
		draw_circle(hub, radius * 0.92, tint, true, -1.0, true)
		if result == 2:
			for side: float in [-1.0, 1.0]:
				draw_line(hub + Vector2(-0.4, -0.4 * side) * radius, hub + Vector2(0.4, 0.4 * side) * radius, Color.WHITE, radius * 0.28, true)
		else:
			draw_polyline(PackedVector2Array([hub + Vector2(-0.45, 0.02) * radius, hub + Vector2(-0.1, 0.38) * radius, hub + Vector2(0.48, -0.38) * radius]), Color.WHITE, radius * 0.28, true)


func _build_jar() -> void:
	_jar_root = Control.new()
	_jar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_jar_root)
	_card = TextureRect.new()
	_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jar_root.add_child(_card)
	_title = _make_label("REWARD", _jar_root)
	_number = _make_label("", _jar_root)


func _layout_jar() -> void:
	if _jar_root == null:
		return
	var the_size := Vector2(_aspect_px(0.4333 * 0.65), _aspect_px(0.5292 * 0.65))
	_jar_root.position = _anchor(1.16, 0.45) - the_size * 0.5
	_jar_root.size = the_size
	_jar_root.pivot_offset = the_size * 0.5
	_card.position = Vector2.ZERO
	_card.size = the_size
	var title_px := maxi(int(_aspect_px(0.058)), 8)
	ToonGui.style_sign(_title, _YELLOW, title_px, _ART.INK, maxi(int(title_px * 0.3), 1))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size = Vector2(the_size.x, title_px * 1.4)
	_title.position = Vector2(0.0, the_size.y - title_px * 0.1)
	_paint_number()


func _paint_number() -> void:
	if kind == "jar" and _number != null:
		_most = maxi(_most, _shown)
		_JAR.show(_card, _number, maxi(_shown, 0), _most)
	queue_redraw()


func _pulse_jar() -> void:
	if _jar_root == null:
		return
	if _throb != null and _throb.is_valid():
		_throb.kill()
	_jar_root.pivot_offset = _jar_root.size * 0.5
	_jar_root.scale = Vector2.ONE
	_throb = create_tween()
	_throb.tween_property(_jar_root, "scale", Vector2(0.75, 0.75), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_throb.tween_property(_jar_root, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_reward_tick()


func _reward_tick() -> void:
	var host: Node = self
	while host != null:
		if host.has_method("_sfx"):
			host.call("_sfx", "tick_counter")
			return
		host = host.get_parent()


func _make_label(text: String, parent: Node) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _anchor(ax: float, az: float) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	return view * 0.5 + Vector2(ax, -az) * view.y * 0.5


func _aspect_px(amount: float) -> float:
	return amount * get_viewport().get_visible_rect().size.y * 0.5


func _toon_name(style: ToonStyle) -> String:
	if style == null:
		return "Toon"
	var called := style.display_name()
	if called == "":
		return "Toon"
	return called


func _head_height(style: ToonStyle) -> float:
	if style != null and style.species() in ["p", "b", "s", "w", "g"]:
		return 3.5669
	return 3.21496
