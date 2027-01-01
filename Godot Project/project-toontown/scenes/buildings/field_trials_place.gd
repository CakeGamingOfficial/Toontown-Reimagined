extends "res://scenes/buildings/field_coins_place.gd"
## One of Trial and Error's rooms as plain math: what is solid in it, what hides a Toon, how to
## get round it, and where the floating platforms go. The Cashbot vault's version does most
## of the work.

const _GAME := preload("res://scenes/buildings/field_trials_rules.gd")
const DRAFT_R := 1.5
const SMALL_R := 0.6
const STAND_R := 1.9
## The room's edges for a Toon's middle.
const SIDE := 43.0
const SOUTH := 41.0
const START := Vector2(0.0, 37.0)
## Anything this tall hides a Toon from a Rough Draft.
const _HIDES := 4.1
const STEP_AWAY := 7.4
## Half the width of the platform with the button, and of the lower one beside it.
const DECK := 3.6
const STEP := 2.8

var buttons: Array[Vector2] = []
var bubbles: Array[Vector2] = []
var desks: Array[Vector2] = []
var booths: Array[Vector3] = []
var mouse_holes: Array[Vector2] = []
## The lower platform beside each button, and where its Joke lands.
var stairs: Array[Vector2] = []
var drops: Array[Vector2] = []
var high := PackedFloat32Array()
## Solids from here on are the buttons' stands, in order.
var first_stand := 0
var _tall := PackedInt32Array()
## Squares a full-size Toon can walk to from the start.
var _roomy := PackedByteArray()


func open(number: int) -> void:
	layout = _GAME.clean_layout(number)
	table = _GAME.table(layout)
	buttons = _points("buttons")
	bubbles = _points("bubbles")
	desks = _points("desks")
	mouse_holes = _points("holes")
	for row: Array in table["booths"]:
		booths.append(Vector3(float(row[0]), float(row[1]), float(row[2])))
	for row: Array in table["solids"]:
		var kind := String(row[7])
		var way := deg_to_rad(float(row[2]))
		var turned := Vector2(snappedf(cos(way), 0.0001), snappedf(sin(way), 0.0001))
		if kind == "stand":
			continue
		if int(row[6]) == 1:
			_add(Vector2(float(row[0]), float(row[1])), Vector2.ZERO, turned, float(row[3]), false)
		else:
			_add(Vector2(float(row[0]), float(row[1])), Vector2(float(row[3]), float(row[4])), turned, 0.0, kind == "wall")
		high.append(float(row[5]))
		if float(row[5]) >= _HIDES:
			_tall.append(at.size() - 1)
	first_stand = at.size()
	for spot: Vector2 in buttons:
		_add(spot, Vector2.ZERO, Vector2.RIGHT, STAND_R, false)
		high.append(4.0)
	_fill_bins()
	_mark_cells()
	_mark_roomy()
	for index: int in buttons.size():
		stairs.append(_clear_near(buttons[index], STEP_AWAY, 2.2))
		drops.append(_clear_near(buttons[index], 4.6, 1.2))


func _points(key: String) -> Array[Vector2]:
	var made: Array[Vector2] = []
	for row: Array in table.get(key, []):
		made.append(Vector2(float(row[0]), float(row[1])))
	return made


## The place this far from a button with the most room round it, that a Toon can walk to.
func _clear_near(spot: Vector2, away_from: float, size: float) -> Vector2:
	var best := spot + Vector2.DOWN * away_from
	var most := -INF
	for turn_at: int in 24:
		var place := spot + Vector2.from_angle(float(turn_at) * TAU / 24.0) * away_from
		if absf(place.x) > SIDE - 1.0 or place.y > SOUTH - 1.0 or place.y < -SIDE + 1.0:
			continue
		var room := 6.0
		for index: int in near(place.x, place.y):
			room = minf(room, away(index, place.x, place.y).z)
		# It is not worth much to have more room than it needs, and nearer the camera is better.
		var score := minf(room, size) * 10.0 + minf(room, 4.0) + place.y * 0.02
		if not _clear_way(place, spot):
			score -= 12.0
		if not roomy(place):
			score -= 40.0
		if score > most:
			most = score
			best = place
	return best


func _clear_way(from: Vector2, to: Vector2) -> bool:
	return open_line(from, to + (from - to).normalized() * (STAND_R + 1.1), 0.9)


## Whether somebody at one place can see somebody at another.
func sees(from: Vector2, to: Vector2) -> bool:
	for index: int in _tall:
		var gap := at[index].distance_to(from)
		if gap > from.distance_to(to) + far[index]:
			continue
		if _crosses(index, from, to):
			return false
	return true


func _crosses(index: int, from: Vector2, to: Vector2) -> bool:
	var way := turn[index]
	var start := from - at[index]
	var step := to - from
	var size := half[index] + Vector2.ONE * rounded[index]
	var enter := 0.0
	var leave := 1.0
	for side: int in 2:
		var at_side := start.x * way.x - start.y * way.y if side == 0 else start.x * way.y + start.y * way.x
		var moved := step.x * way.x - step.y * way.y if side == 0 else step.x * way.y + step.y * way.x
		var edge := size.x if side == 0 else size.y
		if absf(moved) < 0.00001:
			if absf(at_side) > edge:
				return false
			continue
		var one := (-edge - at_side) / moved
		var two := (edge - at_side) / moved
		enter = maxf(enter, minf(one, two))
		leave = minf(leave, maxf(one, two))
	return enter < leave


func _mark_cells() -> void:
	_free.resize(_CELLS * _CELLS)
	_cost.resize(_CELLS * _CELLS)
	_from.resize(_CELLS * _CELLS)
	for index: int in _free.size():
		var middle := cell_middle(index)
		var clear := absf(middle.x) < SIDE and middle.y < SOUTH and middle.y > -SIDE
		_free[index] = 1 if clear and hit(middle.x, middle.y, DRAFT_R) < 0 else 0
	# A corner that no Rough Draft can walk to is no place to send one.
	var joined := PackedByteArray()
	joined.resize(_free.size())
	var open_now := PackedInt32Array([cell_of(START.x, START.y)])
	joined[open_now[0]] = 1
	while not open_now.is_empty():
		var cell := open_now[open_now.size() - 1]
		open_now.remove_at(open_now.size() - 1)
		for step: int in [-1, 1, -_CELLS, _CELLS]:
			if _free[cell + step] == 1 and joined[cell + step] == 0:
				joined[cell + step] = 1
				open_now.append(cell + step)
	_free = joined


func _mark_roomy() -> void:
	_roomy.resize(_CELLS * _CELLS)
	_roomy.fill(0)
	var open_now := PackedInt32Array([cell_of(START.x, START.y)])
	_roomy[open_now[0]] = 1
	while not open_now.is_empty():
		var next := PackedInt32Array()
		for cell: int in open_now:
			var from := cell_middle(cell)
			for step: int in [-1, 1, -_CELLS, _CELLS]:
				var other := cell + step
				if other < 0 or other >= _roomy.size() or _roomy[other] == 1:
					continue
				var to := cell_middle(other)
				if absf(to.x) > SIDE or to.y > SOUTH or to.y < -SIDE or from.distance_to(to) > _CELL + 0.1:
					continue
				if hit(to.x, to.y, 1.05) < 0 and hit((from.x + to.x) * 0.5, (from.y + to.y) * 0.5, 1.05) < 0:
					_roomy[other] = 1
					next.append(other)
		open_now = next


## Whether a full-size Toon can stand here and walk away again.
func roomy(spot: Vector2) -> bool:
	return _roomy[_cell_at(spot)] == 1


func _cell_at(spot: Vector2) -> int:
	return clampi(int((spot.y + 50.0) / _CELL), 0, _CELLS - 1) * _CELLS + clampi(int((spot.x + 50.0) / _CELL), 0, _CELLS - 1)


## A Toon who grows back in a mouse hole or a narrow corner belongs at the nearest place with
## room for all of them.
func grow_spot(spot: Vector2) -> Vector2:
	if roomy(spot) or (hit(spot.x, spot.y, 1.0) < 0 and _joins(spot)):
		return spot
	var best := START
	for cell: int in _roomy.size():
		if _roomy[cell] == 1 and cell_middle(cell).distance_squared_to(spot) < best.distance_squared_to(spot):
			best = cell_middle(cell)
	return best


func _joins(spot: Vector2) -> bool:
	for across: int in [-1, 0, 1]:
		for down: int in [-1, 0, 1]:
			var place := spot + Vector2(float(across), float(down)) * _CELL
			if roomy(place) and open_line(spot, cell_middle(_cell_at(place)), 1.0):
				return true
	return false
