extends RefCounted

## The last round's rules, the way the C.E.O. server ran them. Online the
## district owns this. Offline the room ticks the same script for itself.
## Positions are the banquet hall's own axes. Heading 0 faces the elevator.

const _MAX := 500
const _SLOW_MAX := 90.0
## TableLocator_1 to TableLocator_13.
const TABLES: Array[Vector2] = [
	Vector2(-55.441, 155.393), Vector2(-0.973, 155.403), Vector2(57.067, 155.399),
	Vector2(-29.6, 197.85), Vector2(28.015, 197.85),
	Vector2(-56.63, 238.538), Vector2(-0.973, 238.55), Vector2(57.115, 238.55),
	Vector2(-31.273, 281.368), Vector2(26.415, 281.383),
	Vector2(-56.05, 323.902), Vector2(-0.971, 323.902), Vector2(56.416, 323.902),
]
## Half the table's collision box, and the bubble around him that flattens it.
const _TABLE_HALF := Vector2(6.1, 5.85)
const _BUBBLE := 10.0

static var active := false
static var dirty := false

static var _hp := 0
static var _speed := 0.0
static var _speed_at := 0.0
static var _clock := 0.0
static var _attack_left := 0.0
static var _beat := 0.0
static var _count := 8
static var _flat_for := 3.0
static var _pos := Vector2(0.0, 355.0)
static var _heading := 0.0
static var _move := -1
static var _turning := false
static var _rider := 0
static var _threat: Dictionary = {}
static var _seats: Dictionary = {}
## Table index to the time it pops back up. -1 while he is still on it.
static var _flats: Dictionary = {}
static var _over := 0
static var _event: Dictionary = {}
static var _event_seq := 0
static var _seen: Dictionary = {}


static func running() -> bool:
	return active


static func take_dirty() -> bool:
	var was := dirty
	dirty = false
	return was


static func begin(tables: int, flat_for: int) -> void:
	# A room that has just beaten him starts over. Anyone joining a live fight
	# must not reset it.
	if active and _hp < _MAX:
		return
	active = true
	dirty = true
	_hp = 0
	_speed = 0.0
	_speed_at = 0.0
	_clock = 0.0
	# The briefing runs 14 seconds. waitForNextAttack(5) starts after it.
	_attack_left = 19.0
	_beat = 0.0
	_count = clampi(tables, 1, TABLES.size())
	_flat_for = float(maxi(flat_for, 1))
	_pos = Vector2(0.0, 355.0)
	_heading = 0.0
	_move = -1
	_turning = false
	_rider = 0
	_threat.clear()
	_seats.clear()
	_flats.clear()
	_over = 0
	_event = {}
	_event_seq = 0
	_seen.clear()


static func stop() -> void:
	active = false
	dirty = true
	_seen.clear()
	_seats.clear()


## One toon per bottle and per golf spot.
static func seat(peer: int, station: String, index: int) -> bool:
	if not active or peer <= 0:
		return false
	if station == "":
		if _seats.erase(peer):
			dirty = true
		return true
	for other in _seats.keys():
		var row: Array = _seats[other]
		if int(other) != peer and String(row[0]) == station and int(row[1]) == index:
			return false
	var mine: Array = _seats.get(peer, ["", -1])
	if String(mine[0]) != station or int(mine[1]) != index:
		_seats[peer] = [station, index]
		dirty = true
	return true


static func hit(serial: int, kind: String, amount: int) -> void:
	if not active or _seen.has(serial) or _hp >= _MAX:
		return
	_seen[serial] = true
	dirty = true
	var peer := int(serial / 100000)
	if kind == "golf":
		_speed = minf(_slowed() + float(clampi(amount, 0, 2)), _SLOW_MAX)
		_speed_at = _clock
		_threat[peer] = float(_threat.get(peer, 0.0)) + 0.1
		return
	_hp = mini(_hp + clampi(amount, 0, 6), _MAX)
	_threat[peer] = float(_threat.get(peer, 0.0)) + float(_hp)


static func tick(delta: float, peers: Array) -> Dictionary:
	if not active:
		return {"live": false}
	if _hp >= _MAX:
		return snapshot()
	_clock += delta
	_beat -= delta
	if _beat <= 0.0:
		_beat = 0.1 if _move >= 0 else 1.0
		dirty = true
	for peer in _seats.keys():
		if not peers.has(int(peer)):
			_seats.erase(peer)
			dirty = true
	_tick_move(delta)
	_tick_flats()
	_attack_left -= delta
	if _attack_left <= 0.0:
		_next_attack(peers)
	return snapshot()


static func snapshot() -> Dictionary:
	var flats: Dictionary = {}
	for index in _flats.keys():
		var until := float(_flats[index])
		flats[index] = -1.0 if until < 0.0 else maxf(until - _clock, 0.0)
	return {
		"live": active,
		"hp": _hp,
		"max": _MAX,
		"speed": _slowed(),
		"clock": _clock,
		"x": _pos.x,
		"y": _pos.y,
		"h": _heading,
		"move": _move,
		"turning": _turning,
		"seats": _seats.duplicate(true),
		"flats": flats,
		"over": _over,
		"event": _event,
	}


## Speed damage wears off at 20 a minute.
static func _slowed() -> float:
	return maxf(_speed - 20.0 * (_clock - _speed_at) / 60.0, 0.0)


static func _tick_move(delta: float) -> void:
	if _move < 0:
		return
	if _rider != 0:
		var row: Array = _seats.get(_rider, ["", -1])
		if String(row[0]) != "bottle" or int(row[1]) != _move:
			# The toon he was after got off. Half the time he gives up on it.
			_rider = 0
			if randf() < 0.5:
				_move = -1
				_attack_left = 0.0
				dirty = true
				return
	var slow := clampf(_slowed() / _SLOW_MAX, 0.0, 1.0)
	var to: Vector2 = TABLES[_move] - _pos
	if _turning:
		var goal := rad_to_deg(atan2(to.x, -to.y))
		var gap := wrapf(goal - _heading, -180.0, 180.0)
		var turn := lerpf(60.0, 20.0, slow) * delta
		if absf(gap) > turn:
			_heading = wrapf(_heading + signf(gap) * turn, -180.0, 180.0)
			return
		_heading = wrapf(goal, -180.0, 180.0)
		_turning = false
		return
	var step := lerpf(22.0, 7.5, slow) * delta
	if to.length() <= step:
		_pos = TABLES[_move]
		_move = -1
		_rider = 0
		dirty = true
		return
	_pos += to.normalized() * step


## closeBubble. A table goes down when he reaches it, and pops back up a few
## seconds after he has rolled off.
static func _tick_flats() -> void:
	for index in _count:
		var away: Vector2 = (_pos - TABLES[index]).abs() - _TABLE_HALF
		var under := Vector2(maxf(away.x, 0.0), maxf(away.y, 0.0)).length() <= _BUBBLE
		if under:
			if float(_flats.get(index, 0.0)) != -1.0:
				_flats[index] = -1.0
				dirty = true
		elif _flats.has(index):
			if float(_flats[index]) < 0.0:
				_flats[index] = _clock + _flat_for
				dirty = true
			elif _clock >= float(_flats[index]):
				_flats.erase(index)
				dirty = true


## doNextAttack.
static func _next_attack(peers: Array) -> void:
	dirty = true
	if _move >= 0:
		_attack_left = 5.0
		return
	if _over < 1 and _clock >= 1200.0 or _over < 2 and _clock >= 1800.0:
		_over += 1
		_tell("overtime", _over)
		_attack_left = 5.0
		return
	if not peers.is_empty() and randi() % 5 == 0:
		_tell("area", 0)
		_attack_left = 7.0
		return
	var target := _victim(peers)
	if target == 0:
		var spare := _upright()
		if spare < 0:
			_attack_left = 4.0
			return
		_start_move(spare, 0)
		return
	var row: Array = _seats.get(target, ["", -1])
	if String(row[0]) == "bottle" and not _flats.has(int(row[1])):
		if randi() % 4 != 0:
			_start_move(int(row[1]), target)
			return
		_tell("gear", target)
		_attack_left = 4.84
		return
	_tell("golf", target)
	_attack_left = 6.0


## The toon who has bothered him most, or one time in ten anyone at all.
static func _victim(peers: Array) -> int:
	var standing: Array[int] = []
	for peer in peers:
		var row: Array = _seats.get(int(peer), ["", -1])
		if String(row[0]) == "bottle" and _flats.has(int(row[1])):
			continue
		standing.append(int(peer))
	if standing.is_empty():
		return 0
	var pick := 0
	var most := 0.0
	for peer in standing:
		var threat := float(_threat.get(peer, 0.0))
		if threat > most:
			most = threat
			pick = peer
	if pick == 0 or randi() % 10 == 0:
		pick = standing[randi() % standing.size()]
	var held := float(_threat.get(pick, 0.0))
	_threat[pick] = maxf(held - maxf(held * 0.25, 10.0), 0.0)
	return pick


static func _upright() -> int:
	var open: Array[int] = []
	for index in _count:
		if not _flats.has(index):
			open.append(index)
	if open.is_empty():
		return -1
	return open[randi() % open.size()]


static func _start_move(table: int, rider: int) -> void:
	if table < 0 or table >= _count:
		_attack_left = 3.0
		return
	_move = table
	_rider = rider
	_turning = true
	_tell("move", rider)
	_attack_left = 3.0


static func _tell(kind: String, target: int) -> void:
	_event_seq += 1
	_event = {"seq": _event_seq, "kind": kind, "target": target, "seed": randi() % 100000}
