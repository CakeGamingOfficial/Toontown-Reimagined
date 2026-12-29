extends Control

## The driving display. The place and the gag are at the bottom left, the
## speedometer at the bottom right, the map and the lap times at the top right,
## and the road along the top shows how far round everyone is. kart_race.gd
## fills in the numbers below on every step.

signal left

const _ART := preload("res://scenes/shticker/card_art.gd")
const _SHEET := preload("res://scenes/shticker/book_sheet.gd")
const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _LEAVE_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _LEAVE_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _LEAVE_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
const _EDGE := Color(0.1, 0.08, 0.22)
const _GLASS := Color(0.09, 0.09, 0.24, 0.72)
const _GLASS_LOW := Color(0.05, 0.05, 0.16, 0.8)
const _YELLOW := Color(1.0, 0.88, 0.2)
const _FOURTH := Color(0.62, 0.8, 1.0)
const _RED := Color(0.96, 0.22, 0.2)
## The needle goes from here to here, and full scale is this many miles an hour.
const _DIAL_FROM := PI * 0.86
const _DIAL_TO := PI * 2.14
const _DIAL_MOST := 120.0
const _POP := 0.35

var points := PackedVector3Array()
var start_index := 0
var body_color := Color.RED
var trim_color := Color.WHITE
var laps := 3

var speed := 0.0
## How much of a turbo is left, from 0 to 1.
var turbo := 0.0
var lap := 0
var place := 1
## How long each finished lap took.
var lap_times := PackedFloat32Array()
var lap_clock := 0.0
var gag: Texture2D
var spinning := false
var wrong := false
var photo := false
## Everyone on the track: peer, along (0 to 1), at (Vector3), color, face, and me.
var racers: Array[Dictionary] = []

var _unit := 1.0
var _road: Control
var _corner: Control
var _map: Control
var _dial: Control
var _middle: Control
var _leave: TextureButton
var _shown_speed := 0.0
var _place_was := 1
var _place_pop := 0.0
var _gag_was: Texture2D
var _gag_pop := 0.0
var _age := 0.0
var _words := ""
var _words_size := 0.0
var _words_ink := Color.WHITE
var _words_age := 0.0
var _words_time := 0.0
var _note := ""
var _map_line := PackedVector2Array()


func _init() -> void:
	name = "RaceHud"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _ready() -> void:
	_road = _layer(_draw_road)
	_map = _layer(_draw_map)
	_dial = _layer(_draw_dial)
	_corner = _layer(_draw_corner)
	_middle = _layer(_draw_middle)
	_leave = TextureButton.new()
	_leave.texture_normal = _LEAVE_UP
	_leave.texture_pressed = _LEAVE_DOWN
	_leave.texture_hover = _LEAVE_HOVER
	_leave.ignore_texture_size = true
	_leave.stretch_mode = TextureButton.STRETCH_SCALE
	_leave.focus_mode = FOCUS_NONE
	_leave.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	ToonGui.button_sounds(_leave)
	_leave.pressed.connect(func() -> void: left.emit())
	add_child(_leave)
	resized.connect(_fit)
	_fit()


## Big words in the middle of the screen. They stay up when time is zero.
func say(words: String, tall: float, ink: Color, time := 0.0) -> void:
	_words = words
	_words_size = tall
	_words_ink = ink
	_words_age = 0.0
	_words_time = time


## A card of smaller words under the road at the top.
func note(words: String) -> void:
	_note = words


func _layer(look: Callable) -> Control:
	var layer := Control.new()
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(PRESET_FULL_RECT)
	layer.draw.connect(look)
	add_child(layer)
	return layer


func _fit() -> void:
	_unit = maxf(size.y, 2.0) * 0.5
	_leave.position = Vector2(0.36, 0.045) * _unit
	_leave.size = Vector2.ONE * 0.115 * _unit
	_trace_map()


func _process(delta: float) -> void:
	_age += delta
	_shown_speed = lerpf(_shown_speed, speed, 1.0 - exp(-14.0 * delta))
	_place_pop = maxf(_place_pop - delta, 0.0)
	_gag_pop = maxf(_gag_pop - delta, 0.0)
	if place != _place_was:
		_place_was = place
		_place_pop = _POP
	if gag != _gag_was:
		_gag_was = gag
		if gag != null and not spinning:
			_gag_pop = _POP
	_words_age += delta
	if _words_time > 0.0 and _words_age >= _words_time:
		_words = ""
		_words_time = 0.0
	for layer: Control in [_road, _corner, _map, _dial, _middle]:
		layer.queue_redraw()


func _px(tall: float) -> int:
	return maxi(roundi(tall * _unit), 1)


## Bright words with a dark edge, so they read over any track.
func _write(on: Control, words: String, at: Vector2, tall: float, ink: Color, side := 0.5, room := 9.0) -> void:
	_ART.write(on, words, at, _px(tall), room * _unit, ink, _EDGE, maxi(_px(tall * 0.22), 2), side)


func _glass(on: Control, area: Rect2, bend: float) -> void:
	_ART.shape(on, area, bend * _unit, _GLASS, _GLASS_LOW, Color(1.0, 1.0, 1.0, 0.35), maxf(0.006 * _unit, 1.0))


## A small jump up in size that settles again.
func _bounce(left_over: float) -> float:
	return 1.0 + 0.45 * sin(left_over / _POP * PI) if left_over > 0.0 else 1.0


func _draw_road() -> void:
	# On a narrow window the road gets shorter, to fit between the button and the map.
	var first := 0.62 * _unit
	var last := size.x - 0.8 * _unit
	var wide := minf(1.5 * _unit, last - first)
	var from := Vector2(clampf(size.x * 0.5 - wide * 0.5, first, last - wide), 0.1 * _unit)
	var tube := Rect2(from - Vector2(0.03, 0.028) * _unit, Vector2(wide + 0.06 * _unit, 0.056 * _unit))
	_ART.shape(_road, tube, 0.028 * _unit, Color(0.4, 0.4, 0.46), Color(0.3, 0.3, 0.36), Color.WHITE, maxf(0.008 * _unit, 1.0))
	var dash := 0.035 * _unit
	var x := from.x
	while x < from.x + wide - dash:
		_road.draw_line(Vector2(x, from.y), Vector2(x + dash, from.y), Color(1.0, 0.85, 0.2, 0.8), maxf(0.007 * _unit, 1.0))
		x += dash * 2.0
	for index: int in range(1, laps):
		var at := from.x + wide * float(index) / float(laps)
		_road.draw_line(Vector2(at, tube.position.y), Vector2(at, tube.end.y), Color.WHITE, maxf(0.01 * _unit, 1.0))
	_checkers(Vector2(from.x + wide, tube.position.y - 0.012 * _unit), 0.02 * _unit, 2, 4)
	# The one in front is drawn last, and this kart over everybody.
	var order := racers.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["along"]) < float(b["along"]) if bool(a["me"]) == bool(b["me"]) else not bool(a["me"]))
	for racer: Dictionary in order:
		var big := 0.082 if bool(racer["me"]) else 0.064
		_ART.medal(_road, from + Vector2(wide * float(racer["along"]), 0.0), big * _unit, racer["color"], racer["face"] as Texture2D, 0.05)
	_ART.write(_road, "Leave Race", Vector2(0.36 * _unit + 0.0575 * _unit, 0.19 * _unit), _px(0.042), _unit, Color.WHITE, _EDGE, maxi(_px(0.012), 2))


func _checkers(corner: Vector2, cell: float, across: int, down: int) -> void:
	for column: int in across:
		for row: int in down:
			_road.draw_rect(Rect2(corner + Vector2(column, row) * cell, Vector2.ONE * cell), Color.WHITE if (column + row) % 2 == 0 else Color.BLACK)


## The track from above, as large as its corner allows.
func _trace_map() -> void:
	_map_line = PackedVector2Array()
	for point: Vector3 in points:
		_map_line.append(_on_map(point))
	if not _map_line.is_empty():
		_map_line.append(_map_line[0])


func _map_area() -> Rect2:
	return Rect2(Vector2(size.x - 0.68 * _unit, 0.045 * _unit), Vector2(0.63, 0.6) * _unit)


func _on_map(at: Vector3) -> Vector2:
	var low := Vector2.INF
	var high := -Vector2.INF
	for point: Vector3 in points:
		low = low.min(Vector2(point.x, point.z))
		high = high.max(Vector2(point.x, point.z))
	var area := _map_area().grow(-0.075 * _unit)
	var span := (high - low).max(Vector2.ONE)
	var scaled := minf(area.size.x / span.x, area.size.y / span.y)
	return area.get_center() + (Vector2(at.x, at.z) - (low + high) * 0.5) * scaled


func _draw_map() -> void:
	var area := _map_area()
	_glass(_map, area, 0.05)
	if _map_line.size() > 2:
		_map.draw_polyline(_map_line, _EDGE, 0.05 * _unit, true)
		_map.draw_polyline(_map_line, Color(0.93, 0.93, 1.0), 0.03 * _unit, true)
		var line := _map_line[start_index % points.size()]
		var way := (_map_line[(start_index + 3) % points.size()] - line).normalized().orthogonal() * 0.035 * _unit
		_map.draw_line(line - way, line + way, _RED, 0.014 * _unit, true)
	for mine: bool in [false, true]:
		for racer: Dictionary in racers:
			if bool(racer["me"]) != mine or points.is_empty():
				continue
			var spot := _on_map(racer["at"])
			var by := (0.032 if mine else 0.025) * _unit
			_map.draw_circle(spot, by * 1.35, Color.WHITE if mine else _EDGE, true, -1.0, true)
			_map.draw_circle(spot, by, racer["color"], true, -1.0, true)
	# The lap and the times hang under the map.
	var x := area.get_center().x
	var y := area.end.y + 0.065 * _unit
	_write(_map, "Lap %d/%d" % [mini(lap + 1, laps), laps], Vector2(x, y), 0.095, _YELLOW)
	y += 0.02 * _unit
	if lap < laps:
		y += 0.075 * _unit
		_write(_map, _RULES.clock(lap_clock), Vector2(x, y), 0.078, Color.WHITE)
	for index: int in lap_times.size():
		y += 0.068 * _unit
		_write(_map, "Lap %d   %s" % [index + 1, _RULES.clock(lap_times[index])], Vector2(x, y), 0.047, Color(0.8, 0.88, 1.0))


func _draw_dial() -> void:
	var by := 0.29 * _unit
	var hub := Vector2(size.x - 0.36 * _unit, size.y - 0.33 * _unit)
	var hot := turbo > 0.0
	_dial.draw_circle(hub + Vector2(0.0, by * 0.05), by * 1.08, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
	_dial.draw_circle(hub, by * 1.05, _EDGE, true, -1.0, true)
	_dial.draw_circle(hub, by, body_color.lerp(Color.WHITE, 0.2), true, -1.0, true)
	_dial.draw_circle(hub, by * 0.9, Color(0.12, 0.12, 0.28), true, -1.0, true)
	var along := clampf(_shown_speed / 3.0 / _DIAL_MOST, 0.0, 1.0)
	var now := lerpf(_DIAL_FROM, _DIAL_TO, along)
	_dial.draw_arc(hub, by * 0.76, _DIAL_FROM, _DIAL_TO, 48, Color(1.0, 1.0, 1.0, 0.16), by * 0.17, true)
	if along > 0.01:
		var steps := 32
		for step: int in steps:
			var a := lerpf(_DIAL_FROM, now, float(step) / float(steps))
			var b := lerpf(_DIAL_FROM, now, float(step + 1) / float(steps))
			var part := inverse_lerp(_DIAL_FROM, _DIAL_TO, a)
			var ink := Color(0.3, 0.85, 0.4).lerp(_YELLOW, clampf(part * 2.0, 0.0, 1.0)).lerp(_RED, clampf(part * 2.0 - 1.0, 0.0, 1.0))
			_dial.draw_arc(hub, by * 0.76, a, b + 0.01, 4, Color(0.45, 0.9, 1.0) if hot else ink, by * 0.17)
	for tick: int in 7:
		var angle := lerpf(_DIAL_FROM, _DIAL_TO, float(tick) / 6.0)
		var way := Vector2.from_angle(angle)
		_dial.draw_line(hub + way * by * 0.66, hub + way * by * 0.86, Color.WHITE, maxf(by * 0.025, 1.0), true)
	var point := Vector2.from_angle(now)
	var side := point.orthogonal() * by * 0.055
	_dial.draw_colored_polygon(PackedVector2Array([hub - side, hub + point * by * 0.8, hub + side]), _RED)
	_dial.draw_circle(hub, by * 0.1, trim_color.lerp(Color.WHITE, 0.3), true, -1.0, true)
	_write(_dial, str(int(maxf(_shown_speed, 0.0) / 3.0)), hub + Vector2(0.0, by * 0.5), 0.17, Color.WHITE)
	_write(_dial, "TURBO!" if hot else "MPH", hub + Vector2(0.0, by * 0.83), 0.05, Color(0.45, 0.9, 1.0) if hot else Color(0.8, 0.85, 1.0))


func _draw_corner() -> void:
	var foot := size.y
	if not photo:
		var inks: Array[Color] = [_SHEET.GOLD, _SHEET.SILVER.lightened(0.25), _SHEET.BRONZE.lightened(0.15), _FOURTH]
		var ink := inks[clampi(place - 1, 0, 3)]
		var grown := _bounce(_place_pop)
		var wide := ToonGui.font().get_string_size(str(place), HORIZONTAL_ALIGNMENT_LEFT, -1, _px(0.42)).x
		var after := 0.1 * _unit + wide + 0.03 * _unit
		_write(_corner, str(place), Vector2(0.1 * _unit + wide * 0.5, foot - 0.21 * _unit), 0.42 * grown, ink)
		_write(_corner, _suffix(), Vector2(after, foot - 0.29 * _unit), 0.13, ink, 0.0)
		if racers.size() > 1:
			_write(_corner, "of %d" % racers.size(), Vector2(after, foot - 0.14 * _unit), 0.07, Color.WHITE, 0.0)
	var box := Rect2(Vector2(0.58 * _unit, foot - 0.36 * _unit), Vector2.ONE * 0.29 * _unit)
	var holding := gag != null and not spinning
	var rim := _YELLOW if holding else (Color.WHITE if spinning else Color(1.0, 1.0, 1.0, 0.4))
	_ART.shape(_corner, box, 0.06 * _unit, _GLASS, _GLASS_LOW, rim, 0.018 * _unit)
	if gag != null:
		var tall := 0.22 * _unit * _bounce(_gag_pop)
		var lift := sin(_age * 3.0) * 0.008 * _unit if holding else 0.0
		_corner.draw_texture_rect(gag, Rect2(box.get_center() - Vector2.ONE * tall * 0.5 + Vector2(0.0, lift), Vector2.ONE * tall), false)
	if holding:
		var cap := Rect2(Vector2(box.get_center().x - 0.11 * _unit, box.end.y - 0.02 * _unit), Vector2(0.22, 0.068) * _unit)
		_ART.shape(_corner, cap, 0.02 * _unit, Color.WHITE, Color(0.82, 0.84, 0.92), _EDGE, maxf(0.007 * _unit, 1.0))
		_ART.fit(_corner, Keybinds.label("jump"), cap.get_center(), _px(0.046), cap.size.x * 0.88, _EDGE)


func _suffix() -> String:
	return ["st", "nd", "rd", "th"][clampi(place - 1, 0, 3)]


func _draw_middle() -> void:
	var x := size.x * 0.5
	if wrong and fmod(_age, 0.7) < 0.5:
		var sign_at := Rect2(Vector2(x - 0.42 * _unit, 0.42 * _unit), Vector2(0.84, 0.24) * _unit)
		_ART.shape(_middle, sign_at, 0.05 * _unit, _RED.lightened(0.15), _RED.darkened(0.2), Color.WHITE, 0.014 * _unit)
		_write(_middle, "Wrong Way!", sign_at.get_center(), 0.13, Color.WHITE)
	if not _note.is_empty():
		var card := Rect2(Vector2(x - 0.95 * _unit, 0.24 * _unit), Vector2(1.9, 0.36) * _unit)
		_ART.card(_middle, card, 0.05 * _unit, Color(0.22, 0.6, 0.96), 0.016 * _unit)
		_SHEET.prose(_middle, _note, card.grow(-0.045 * _unit), _px(0.062))
	if photo:
		_write(_middle, "Photo Finish!", Vector2(x, size.y * 0.5 + 0.1 * _unit), 0.24, _YELLOW)
	if _words.is_empty():
		return
	# It lands a little too big, settles, and fades at the very end.
	var grown := 1.0 + 0.7 * pow(1.0 - clampf(_words_age / 0.22, 0.0, 1.0), 2.0)
	var shown := clampf((_words_time - _words_age) / 0.25, 0.0, 1.0) if _words_time > 0.0 else 1.0
	_middle.draw_set_transform(Vector2(x, size.y * 0.42), 0.0, Vector2.ONE * grown)
	_ART.write(_middle, _words, Vector2.ZERO, _px(_words_size), size.x * 0.9, Color(_words_ink, shown), Color(_EDGE, shown), _px(_words_size * 0.16))
	_middle.draw_set_transform(Vector2.ZERO)
