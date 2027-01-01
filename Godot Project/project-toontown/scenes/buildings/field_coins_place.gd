extends RefCounted
## One of Inflation's rooms as plain math: what is solid in it, how to get round it, and how
## a coin comes off a wall. The solid things never move, so every player's computer agrees
## about them without a message. Each is a box with round corners, or a circle.

const LAYOUTS := preload("res://scenes/buildings/field_coins_layouts.gd")
const COIN_R := 2.0
const BALL_R := 4.3
const TOON_R := 1.0
const THIEF_R := 1.6
const PIG_R := 2.3
const PILLAR_R := 2.6
const COIN_EDGE := 46.5
const LANE := 4.0
const LANE_END := 47.0
## A ball nobody holds rolls this far clear of the walls, so a Toon can get behind it.
const ROOMY := 6.8
const _BIN := 5.0
const _BINS := 20
const _REACH := 7.0
const _NONE := -99.0
## Short Changes find their way on squares this big.
const _CELL := 2.0
const _CELLS := 50
const _FAR := 1 << 28
const _MACHINE := Vector2(3.4, 3.6)
const _PILLARS: Array[Vector2] = [Vector2(-46.5, -46.5), Vector2(46.5, -46.5), Vector2(-46.5, 46.5), Vector2(46.5, 46.5)]

var layout := 1
var table: Dictionary = {}
var spots: Array[Vector2] = []
var slots: Array[Vector2] = []
var pigs: Array[Vector2] = []
var holes: Array[Vector2] = []
var loop: Array[Vector2] = []
var homes: Array[Rect2] = []
## Where a coin comes out of each machine.
var chutes: Array[Vector2] = []
var at := PackedVector2Array()
var half := PackedVector2Array()
## Cosine and sine of its turn.
var turn := PackedVector2Array()
var rounded := PackedFloat32Array()
var far := PackedFloat32Array()
## Coins bounce off walls, and stop at everything else.
var bouncy := PackedByteArray()
## The first of them, which are the walls. A shockwave stops at every one of the solids.
var walls := 0
var _bins: Array[PackedInt32Array] = []
var _free := PackedByteArray()
var _cost := PackedInt32Array()
var _from := PackedInt32Array()


func open(number: int) -> void:
	layout = LAYOUTS.clean(number)
	table = LAYOUTS.LAYOUTS[layout]
	spots.assign(table["spots"])
	slots.assign(table["slots"])
	holes.assign(table["holes"])
	loop.assign(table["loop"])
	homes.assign(table["homes"])
	for row: Array in table["walls"]:
		var from := Vector2(float(row[1]), float(row[2]))
		var to := Vector2(float(row[3]), float(row[4]))
		var way := (to - from) / from.distance_to(to)
		_add((from + to) * 0.5, Vector2(from.distance_to(to) * 0.5, float(LAYOUTS.WALLS[row[0]][0])), Vector2(way.x, -way.y), 0.0, true)
	walls = at.size()
	for row: Array in table["machines"]:
		var side := float(row[2])
		_add(Vector2(float(row[0]), float(row[1])), _MACHINE, Vector2.RIGHT, 0.0, false)
		chutes.append(Vector2(float(row[0]) + 3.4 * side, float(row[1])))
	for row: Array in table["pigs"]:
		pigs.append(Vector2(float(row[0]), float(row[1])))
	for pillar: Vector2 in _PILLARS:
		_add(pillar, Vector2.ZERO, Vector2.RIGHT, PILLAR_R, false)
	for row: Array in table["props"]:
		var size: Vector2 = LAYOUTS.THINGS[row[0]][3]
		if size == Vector2.ZERO or row.size() > 4:
			continue
		var way := deg_to_rad(float(row[3]))
		_add(Vector2(float(row[1]), float(row[2])), size - Vector2.ONE * 0.6, Vector2(snappedf(cos(way), 0.0001), snappedf(sin(way), 0.0001)), 0.6, false)
	_fill_bins()
	_mark_cells()


func _add(middle: Vector2, size: Vector2, way: Vector2, corner: float, bounce: bool) -> void:
	at.append(middle)
	half.append(size)
	turn.append(way)
	rounded.append(corner)
	far.append(size.length() + corner)
	bouncy.append(1 if bounce else 0)


## Which solids are near each square of the floor, so that hardly any have to be measured.
func _fill_bins() -> void:
	for index: int in _BINS * _BINS:
		var middle := Vector2((float(index % _BINS) + 0.5) * _BIN - 50.0, (floorf(float(index) / _BINS) + 0.5) * _BIN - 50.0)
		var near := PackedInt32Array()
		for solid: int in at.size():
			if away(solid, middle.x, middle.y).z < _REACH + _BIN * 0.71:
				near.append(solid)
		_bins.append(near)


func near(x: float, z: float) -> PackedInt32Array:
	return _bins[clampi(int((z + 50.0) / _BIN), 0, _BINS - 1) * _BINS + clampi(int((x + 50.0) / _BIN), 0, _BINS - 1)]


## Which way is out of a solid from a place (x and y), and how far away its edge is (z).
## Inside it that is less than 0.
func away(index: int, x: float, z: float) -> Vector3:
	var way := turn[index]
	var dx := x - at[index].x
	var dz := z - at[index].y
	var side_x := dx * way.x - dz * way.y
	var side_z := dx * way.y + dz * way.x
	var over_x := absf(side_x) - half[index].x
	var over_z := absf(side_z) - half[index].y
	var gap := 0.0
	var out_x := 0.0
	var out_z := 0.0
	if over_x > 0.0 or over_z > 0.0:
		out_x = maxf(over_x, 0.0)
		out_z = maxf(over_z, 0.0)
		gap = sqrt(out_x * out_x + out_z * out_z)
		out_x /= gap
		out_z /= gap
	elif over_x > over_z:
		gap = over_x
		out_x = 1.0
	else:
		gap = over_z
		out_z = 1.0
	if side_x < 0.0:
		out_x = -out_x
	if side_z < 0.0:
		out_z = -out_z
	return Vector3(out_x * way.x + out_z * way.y, out_z * way.x - out_x * way.y, gap - rounded[index])


## The solid that something of this size is deepest in, or -1.
func hit(x: float, z: float, reach: float) -> int:
	var found := -1
	var most := 0.005
	for index: int in near(x, z):
		var deep_in := reach - away(index, x, z).z
		if deep_in > most:
			most = deep_in
			found = index
	return found


## How far inside the solids something of this size is. 0 or less is clear of them all.
func deep(x: float, z: float, reach: float) -> float:
	var index := hit(x, z, reach)
	return reach - away(index, x, z).z if index >= 0 else _NONE


## The nearest place where something of this size is clear of them.
func out_of(x: float, z: float, reach: float) -> Vector2:
	var place := Vector2(x, z)
	for attempt: int in 6:
		var index := hit(place.x, place.y, reach)
		if index < 0:
			break
		var out := away(index, place.x, place.y)
		place += Vector2(out.x, out.y) * (reach - out.z + 0.002)
	return place


## How far something of this size gets from one place toward another before a solid stops it,
## 0 to 1. Its corners count as square, which is a little on the safe side.
func reach_along(from: Vector2, to: Vector2, reach: float) -> float:
	var best := 1.0
	for index: int in at.size():
		var way := turn[index]
		var start := from - at[index]
		var step := to - from
		var from_x := start.x * way.x - start.y * way.y
		var from_z := start.x * way.y + start.y * way.x
		var step_x := step.x * way.x - step.y * way.y
		var step_z := step.x * way.y + step.y * way.x
		var size := half[index] + Vector2.ONE * (rounded[index] + reach)
		if absf(from_x) > size.x and absf(from_x + step_x) > size.x and from_x * (from_x + step_x) > 0.0:
			continue
		if absf(from_z) > size.y and absf(from_z + step_z) > size.y and from_z * (from_z + step_z) > 0.0:
			continue
		var enter := 0.0
		var leave := 1.0
		if absf(step_x) > 0.00001:
			var one := (-size.x - from_x) / step_x
			var two := (size.x - from_x) / step_x
			enter = maxf(enter, minf(one, two))
			leave = minf(leave, maxf(one, two))
		if absf(step_z) > 0.00001:
			var one := (-size.y - from_z) / step_z
			var two := (size.y - from_z) / step_z
			enter = maxf(enter, minf(one, two))
			leave = minf(leave, maxf(one, two))
		if enter < leave and enter < best:
			best = enter
	return best


func open_line(from: Vector2, to: Vector2, reach: float) -> bool:
	return reach_along(from, to, reach) >= 1.0


# ---- Coins and balls ----


## Why a rolling coin can't go from one place to the next: a direction out of what is in the
## way (x and y), and z 1 for a wall it bounces off, 2 for something it stops at, 0 for clear.
func coin_wall(was_x: float, was_z: float, x: float, z: float) -> Vector3:
	if absf(x) > COIN_EDGE and absf(x) > absf(was_x):
		return Vector3(-signf(x), 0.0, 1.0)
	if absf(z) > COIN_EDGE and absf(z) > absf(was_z):
		return Vector3(0.0, -signf(z), 1.0)
	var index := hit(x, z, COIN_R)
	if index >= 0:
		var out := away(index, was_x, was_z)
		if COIN_R - away(index, x, z).z > COIN_R - out.z:
			return Vector3(out.x, out.y, 1.0 if bouncy[index] == 1 else 2.0)
	for pig: Vector2 in pigs:
		var gap := pig.distance_to(Vector2(x, z))
		if gap < PIG_R + 1.0 and gap < pig.distance_to(Vector2(was_x, was_z)):
			return Vector3(0.0, 0.0, 2.0)
	return Vector3.ZERO


## The heading of a coin after it bounces off a wall that faces this way.
static func bounced(heading: float, out: Vector3) -> float:
	var way := deg_to_rad(heading)
	var x := -sin(way)
	var z := -cos(way)
	var into := x * out.x + z * out.y
	return rad_to_deg(atan2(-(x - 2.0 * into * out.x), -(z - 2.0 * into * out.y)))


## The nearest place a coin can lie where a Toon can still get to it.
func clean_coin(x: float, z: float) -> Vector2:
	var place := out_of(clampf(x, -COIN_EDGE, COIN_EDGE), clampf(z, -COIN_EDGE, COIN_EDGE), COIN_R)
	return Vector2(clampf(place.x, -COIN_EDGE, COIN_EDGE), clampf(place.y, -COIN_EDGE, COIN_EDGE))


## Where a ball comes to rest: out of every wall, and then far enough off that a Toon fits in
## behind it. In a doorway it settles in the middle.
func clean_ball(x: float, z: float) -> Vector2:
	var place := _ball_edge(out_of(clampf(x, -42.0, 42.0), clampf(z, -37.0, 37.0), BALL_R + 0.05))
	for attempt: int in 14:
		var push := Vector2.ZERO
		for index: int in near(place.x, place.y):
			var out := away(index, place.x, place.y)
			if out.z < ROOMY:
				push += Vector2(out.x, out.y) * (ROOMY - out.z) * 0.5
		for pig: Vector2 in pigs:
			var gap := place.distance_to(pig)
			if gap < PIG_R + ROOMY and gap > 0.01:
				push += (place - pig) / gap * (PIG_R + ROOMY - gap) * 0.5
		if push.length_squared() < 0.0004:
			break
		place = _ball_edge(place + push.limit_length(1.5))
	return _ball_edge(out_of(place.x, place.y, BALL_R + 0.05))


func _ball_edge(place: Vector2) -> Vector2:
	place = Vector2(clampf(place.x, -42.0, 42.0), clampf(place.y, -37.0, 37.0))
	var over := absf(place.x) + absf(place.y) - 74.0
	if over > 0.0:
		place -= Vector2(signf(place.x), signf(place.y)) * over * 0.5
	return place


## The place one of the Money Bags can turn into a ball at.
func in_home(index: int, x: float, z: float) -> Vector2:
	var home := homes[index]
	return Vector2(clampf(x, home.position.x, home.end.x), clampf(z, home.position.y, home.end.y))


# ---- Finding the way ----


func _mark_cells() -> void:
	_free.resize(_CELLS * _CELLS)
	_cost.resize(_CELLS * _CELLS)
	_from.resize(_CELLS * _CELLS)
	for index: int in _free.size():
		var middle := cell_middle(index)
		var clear := absf(middle.x) < 47.0 and absf(middle.y) < 47.0 and hit(middle.x, middle.y, THIEF_R + 0.2) < 0
		for pig: Vector2 in pigs:
			clear = clear and pig.distance_to(middle) > PIG_R + THIEF_R
		_free[index] = 1 if clear else 0


static func cell_middle(cell: int) -> Vector2:
	return Vector2((float(cell % _CELLS) + 0.5) * _CELL - 50.0, (floorf(float(cell) / _CELLS) + 0.5) * _CELL - 50.0)


## The nearest square someone can stand on.
func cell_of(x: float, z: float) -> int:
	var across := clampi(int((x + 50.0) / _CELL), 0, _CELLS - 1)
	var down := clampi(int((z + 50.0) / _CELL), 0, _CELLS - 1)
	if _free[down * _CELLS + across] == 1:
		return down * _CELLS + across
	var best := down * _CELLS + across
	var best_gap := INF
	for row: int in range(maxi(down - 2, 0), mini(down + 3, _CELLS)):
		for column: int in range(maxi(across - 2, 0), mini(across + 3, _CELLS)):
			var cell := row * _CELLS + column
			if _free[cell] == 0:
				continue
			var middle := cell_middle(cell)
			var gap := (middle.x - x) * (middle.x - x) + (middle.y - z) * (middle.y - z)
			if gap < best_gap:
				best_gap = gap
				best = cell
	return best


## The shortest way to whichever of these squares is nearest, and that square's place in the
## list as x of the last point. Empty when there is no way. It looks outward from the start
## and stops at the first one it meets, so a near one costs next to nothing.
func route(x: float, z: float, goals: PackedInt32Array, path: PackedVector2Array) -> int:
	path.clear()
	if goals.is_empty():
		return -1
	var start := cell_of(x, z)
	_cost.fill(_FAR)
	_cost[start] = 0
	_from[start] = -1
	# Straight steps cost 5 and slanted ones 7, so eight rings of squares are enough.
	var rings: Array[PackedInt32Array] = []
	for index: int in 8:
		rings.append(PackedInt32Array())
	rings[0].append(start)
	var cost := 0
	var empty := 0
	while empty < 8:
		var ring := rings[cost % 8]
		if ring.is_empty():
			empty += 1
			cost += 1
			continue
		empty = 0
		rings[cost % 8] = PackedInt32Array()
		for cell: int in ring:
			if _cost[cell] != cost:
				continue
			var found := goals.find(cell)
			if found >= 0:
				var back := cell
				while back >= 0:
					path.append(cell_middle(back))
					back = _from[back]
				path.reverse()
				return found
			var across := cell % _CELLS
			if across < 1 or across > _CELLS - 2 or cell < _CELLS or cell >= _CELLS * (_CELLS - 1):
				continue
			var west := _free[cell - 1]
			var east := _free[cell + 1]
			var north := _free[cell - _CELLS]
			var south := _free[cell + _CELLS]
			if west == 1:
				_reach(cell - 1, cell, cost + 5, rings)
				if north == 1 and _free[cell - 1 - _CELLS] == 1:
					_reach(cell - 1 - _CELLS, cell, cost + 7, rings)
				if south == 1 and _free[cell - 1 + _CELLS] == 1:
					_reach(cell - 1 + _CELLS, cell, cost + 7, rings)
			if east == 1:
				_reach(cell + 1, cell, cost + 5, rings)
				if north == 1 and _free[cell + 1 - _CELLS] == 1:
					_reach(cell + 1 - _CELLS, cell, cost + 7, rings)
				if south == 1 and _free[cell + 1 + _CELLS] == 1:
					_reach(cell + 1 + _CELLS, cell, cost + 7, rings)
			if north == 1:
				_reach(cell - _CELLS, cell, cost + 5, rings)
			if south == 1:
				_reach(cell + _CELLS, cell, cost + 5, rings)
		cost += 0 if not rings[cost % 8].is_empty() else 1
	return -1


func _reach(cell: int, from: int, cost: int, rings: Array[PackedInt32Array]) -> void:
	if cost < _cost[cell]:
		_cost[cell] = cost
		_from[cell] = from
		rings[cost % 8].append(cell)
