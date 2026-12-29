extends Control

## Everything on the screen during Trolley Tracks: the votes left, the vote picker and its clock,
## the sign over every tunnel, the arrows that count each toon's votes, and the notices.
## The places come from DistributedTravelGame and VoteResultsTrolleyPanel.

signal nudged(step: int)
signal voted

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const UP := Color(0.1, 0.25, 0.95)
const DOWN := Color(0.92, 0.12, 0.12)
const _TINT := Color(0.24, 0.55, 0.9)
## One toon's votes count up for 1.25 seconds, then there is a short pause.
const COUNT_TIME := 1.25
const TURN_TIME := 2.0

var camera: Camera3D
## "choose", "wait", "reveal" and "win" show something here. Anything else shows nothing.
var phase := ""
var votes_left := 0
## Below zero is that many votes to go up. Above zero is that many to go down.
var pick := 0
var seconds := 15
## One row per tunnel: at (Vector3), icon (Texture2D), name (String) and beans (int, 0 if not mine).
var signs: Array[Dictionary] = []
var won_sign := -1
## One row per toon: at (Callable that gives the top of the head), name, votes and way.
var ballots: Array[Dictionary] = []
var result := ""
var reveal_age := 0.0
var notice := ""
var up_arrow := Arrow.new(true)
var down_arrow := Arrow.new(false)

var _vote := Vote.new()
var _age := 0.0
var _last_pick := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	up_arrow.pressed.connect(nudged.emit.bind(-1))
	down_arrow.pressed.connect(nudged.emit.bind(1))
	_vote.pressed.connect(voted.emit)
	for button: Control in [up_arrow, down_arrow, _vote]:
		add_child(button)


func _process(delta: float) -> void:
	var choosing := phase == "choose"
	for button: Control in [up_arrow, down_arrow, _vote]:
		button.visible = choosing
	if choosing:
		_seat(up_arrow, -0.91, -0.755, 0.27, 0.075)
		_seat(down_arrow, -0.91, -0.945, 0.27, 0.075)
		_seat(_vote, 0.33, -0.85, 0.33, 0.33)
	if pick != _last_pick:
		_last_pick = pick
		_age = 0.0
	_age += delta
	queue_redraw()


## How far a toon's count has got, `age` seconds into the results.
func counted(index: int, age: float) -> int:
	var done := clampf((age - index * TURN_TIME) / COUNT_TIME, 0.0, 1.0)
	return int(done * int(ballots[index]["votes"]) + 0.001)


func _unit() -> float:
	return size.y * 0.5


func _at(x: float, z: float) -> Vector2:
	return Vector2(size.x * 0.5 + x * _unit(), size.y * 0.5 - z * _unit())


func _box(x: float, z: float, wide: float, tall: float) -> Rect2:
	var room := Vector2(wide, tall) * _unit()
	return Rect2(_at(x, z) - room * 0.5, room)


func _seat(button: Control, x: float, z: float, wide: float, tall: float) -> void:
	var area := _box(x, z, wide, tall)
	button.position = area.position
	button.size = area.size


func _px(scale_by: float) -> int:
	return int(scale_by * _unit())


func _draw() -> void:
	if size.y < 2.0 or camera == null:
		return
	if phase == "choose" or phase == "wait" or phase == "win":
		_draw_signs()
	if phase == "choose":
		_draw_picker()
	elif phase == "wait":
		_outlined("Waiting for other players to vote...", _at(0.0, -0.85), 0.085, 2.5)
	elif phase == "reveal":
		_draw_results()
	elif phase == "win":
		_draw_notice()


func _outlined(words: String, at: Vector2, scale_by: float, room: float, ink := Color.WHITE, side := 0.5) -> void:
	_ART.write(self, words, at, _px(scale_by), room * _unit(), ink, _ART.INK, _px(scale_by * 0.28), side)


func _draw_signs() -> void:
	var mouse := get_local_mouse_position()
	var named := -1
	for index: int in signs.size():
		var sign := signs[index]
		var spot: Vector3 = sign["at"]
		if camera.is_position_behind(spot):
			continue
		var hub := camera.unproject_position(spot)
		var side := 0.2 * _unit()
		var area := Rect2(hub - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		var beans := int(sign["beans"])
		if beans > 0:
			# The secret goal has a gold ring. It flashes green when the trolley gets there.
			var glow := _ART.GOLD
			if index == won_sign:
				glow = Color.WHITE.lerp(Color(0.3, 1.0, 0.3), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0042))
			draw_circle(hub, side * 0.68, _ART.INK, true, -1.0, true)
			draw_circle(hub, side * 0.65, glow, true, -1.0, true)
			draw_circle(hub, side * 0.56, _TINT.darkened(0.25), true, -1.0, true)
			_outlined("%d Beans" % beans, hub + Vector2(side * 0.78, 0.0), 0.095, 0.6, glow if index == won_sign else Color.WHITE, 0.0)
		draw_texture_rect(sign["icon"], area, false)
		if area.has_point(mouse):
			named = index
	if named >= 0:
		var hub := camera.unproject_position(signs[named]["at"])
		_outlined(String(signs[named]["name"]), hub + Vector2(0.0, 0.15 * _unit()), 0.085, 0.9)


func _draw_picker() -> void:
	var edge := 0.018 * _unit()
	var top := _box(-0.9, 0.84, 0.8, 0.14)
	_ART.card(self, top, 0.05 * _unit(), _TINT, edge)
	_ART.write(self, "Remaining Votes:", _at(-1.24, 0.84), _px(0.078), 0.52 * _unit(), _ART.INK, Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, str(votes_left - absi(pick)), _at(-0.55, 0.84), _px(0.09), 0.14 * _unit(), Color(0.0, 0.5, 0.0), Color.TRANSPARENT, 0, 1.0)
	_ART.card(self, _box(-0.52, -0.85, 1.56, 0.27), 0.07 * _unit(), _TINT, edge)
	var ink := _ART.INK
	if pick != 0:
		ink = UP if pick < 0 else DOWN
	_ART.write(self, "Use", _at(-1.16, -0.85), _px(0.1), 0.18 * _unit(), _ART.INK)
	_ART.shape(self, _box(-0.91, -0.85, 0.24, 0.115), 0.03 * _unit(), Color(0.86, 0.9, 0.96), Color.WHITE, _ART.INK, 0.006 * _unit())
	var pop := 1.0 + 0.18 * maxf(1.0 - _age / 0.12, 0.0)
	_ART.write(self, str(pick), _at(-0.91, -0.85), _px(0.105 * pop), 0.22 * _unit(), ink)
	var words := "votes."
	if pick != 0:
		words = "vote to go" if absi(pick) == 1 else "votes to go"
	_ART.write(self, words, _at(-0.75, -0.85), _px(0.1), 0.48 * _unit(), _ART.INK, Color.TRANSPARENT, 0, 0.0)
	if pick != 0:
		_ART.write(self, "UP." if pick < 0 else "DOWN.", _at(-0.25, -0.85), _px(0.12), 0.38 * _unit(), ink, Color.TRANSPARENT, 0, 0.0)
	_draw_clock()


func _draw_clock() -> void:
	var clock := _box(1.12, -0.81, 0.334, 0.328)
	draw_texture_rect(_CLOCK, clock, false)
	# The white face sits a little left of and below the middle of the picture.
	var hub := clock.position + clock.size * Vector2(28.5 / 61.0, 33.5 / 61.0)
	_ART.write(self, str(seconds), hub, _px(0.13), 0.2 * _unit(), Color(1.0, 0.0, 0.0) if seconds <= 5 else Color.BLACK)


func _draw_results() -> void:
	var totals := [0, 0]
	for index: int in ballots.size():
		totals[int(ballots[index]["way"])] += counted(index, reveal_age)
	_ART.card(self, _box(0.0, 0.8, 1.95, 0.32), 0.07 * _unit(), _TINT, 0.018 * _unit())
	for way: int in 2:
		var tint := UP if way == 0 else DOWN
		var x := -0.45 if way == 0 else 0.45
		_ART.write(self, "UP:" if way == 0 else "DOWN:", _at(x + 0.02, 0.86), _px(0.095), 0.4 * _unit(), tint, Color.TRANSPARENT, 0, 1.0)
		_ART.write(self, str(totals[way]), _at(x + 0.07, 0.86), _px(0.11), 0.25 * _unit(), tint, Color.TRANSPARENT, 0, 0.0)
	if reveal_age >= ballots.size() * TURN_TIME:
		_ART.write(self, result, _at(0.0, 0.73), _px(0.08), 1.78 * _unit(), _ART.INK)
	for index: int in ballots.size():
		_draw_ballot(index)


func _draw_ballot(index: int) -> void:
	var row := ballots[index]
	var head: Vector3 = (row["at"] as Callable).call()
	if camera.is_position_behind(head):
		return
	var spot := camera.unproject_position(head)
	_outlined(String(row["name"]), spot, 0.06, 0.42)
	var age := reveal_age - index * TURN_TIME
	if age < 0.0:
		return
	var pop := 1.0 + 0.5 * maxf(1.0 - age / 0.15, 0.0)
	var side := 0.13 * _unit() * pop
	var hub := spot - Vector2(0.0, 0.2 * _unit())
	if int(row["votes"]) == 0:
		_ART.shape(self, Rect2(hub - Vector2.ONE * side * 0.7, Vector2.ONE * side * 1.4), side * 0.3, Color.WHITE, _ART.PAPER, _ART.INK, side * 0.07)
		_ART.write(self, "0", hub, _px(0.1), side, Color(0.5, 0.5, 0.5), Color.TRANSPARENT, 0, 0.5, ToonGui.sign_font())
		return
	var way := int(row["way"])
	_arrow(self, hub, side, way == 0, UP if way == 0 else DOWN)
	_ART.write(self, str(counted(index, reveal_age)), hub, _px(0.1), side * 1.5, Color.WHITE, _ART.INK, _px(0.02), 0.5, ToonGui.sign_font())


## A fat arrow with an ink outline and a lighter top half.
static func _arrow(on: CanvasItem, hub: Vector2, half: float, points_up: bool, tint: Color) -> void:
	var line := PackedVector2Array()
	for point: Vector2 in [Vector2(0.0, -1.25), Vector2(1.15, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 1.0), Vector2(-0.62, 1.0), Vector2(-0.62, 0.0), Vector2(-1.15, 0.0)]:
		line.append(hub + Vector2(point.x, point.y if points_up else -point.y) * half)
	var shades := PackedColorArray()
	for point: Vector2 in line:
		shades.append(tint.lightened(0.45).lerp(tint, clampf((point.y - hub.y) / (half * 2.0) + 0.5, 0.0, 1.0)))
	on.draw_polygon(line, shades)
	line.append(line[0])
	line.append(line[1])
	on.draw_polyline(line, _ART.INK, half * 0.12, true)


## Along the bottom, so the trolley, the signs and the goal all stay in view.
func _draw_notice() -> void:
	var px := _px(0.075)
	var lines := ToonGui.wrap_words(ToonGui.font(), notice, px, 1.9 * _unit()).split("\n")
	var tall := lines.size() * 0.09 + 0.12
	var middle := tall * 0.5 - 0.96
	_ART.card(self, _box(0.0, middle, 2.1, tall), 0.08 * _unit(), _TINT, 0.02 * _unit())
	for index: int in lines.size():
		_ART.write(self, lines[index], _at(0.0, middle + tall * 0.5 - 0.105 - index * 0.09), px, 1.94 * _unit(), _ART.INK)


## The arrows over and under the number. Up is blue and down is red, like the words beside them.
class Arrow extends _FORM.Press:
	var _points_up := true

	func _init(points_up := true) -> void:
		super("", UP if points_up else DOWN)
		_points_up = points_up

	func _draw() -> void:
		var face := _FORM.GREY.lightened(0.3) if disabled else tint
		if lit():
			face = tint.lightened(0.3)
		var hub := size * 0.5 + Vector2(0.0, 1.0 if sunk() else 0.0)
		var reach := Vector2(size.x * 0.34, size.y * 0.42)
		var tip := -1.0 if _points_up else 1.0
		var line := PackedVector2Array([hub + Vector2(0.0, reach.y * tip), hub + Vector2(reach.x, -reach.y * tip), hub + Vector2(-reach.x, -reach.y * tip)])
		draw_colored_polygon(line, face)
		line.append(line[0])
		line.append(line[1])
		draw_polyline(line, _ART.INK, maxf(size.y * 0.06, 1.5), true)


## The round green check from the original dialog boxes, with its word across the bottom.
class Vote extends _FORM.Press:
	func _init() -> void:
		super("Vote!")

	func _draw() -> void:
		var face := _OK_UP
		if sunk():
			face = _OK_DOWN
		elif lit():
			face = _OK_HOVER
		draw_texture_rect(face, Rect2(Vector2.ZERO, size), false)
		_ART.write(self, caption, Vector2(size.x * 0.5, size.y * 0.8), int(size.y * 0.27), size.x, Color.WHITE, _ART.INK, int(size.y * 0.08))
