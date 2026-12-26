extends RefCounted

## The rules of the Chief Research Director's Sabotage round. Online the district
## owns this. Offline the room ticks the same script for itself.
## Three machines, three levers each. A machine shows an order on its lights, and
## breaks once the group has pulled enough orders on it. Meanwhile the boss rolls
## after one Toon at a time to sweep an arm at them.

const TIME := 90.0
## How many pulls each order on a machine takes: alone, for two or three, and for more.
const _SMALL: Array[int] = [3, 3, 4]
const _PAIR: Array[int] = [3, 4, 5]
const _BIG: Array[int] = [3, 4, 5, 5]
## The same lever twice this fast is two Toons making one pull.
const _DOUBLE := 0.4
const _JAM := 1.4
const _FIRST_SWEEP := 8.0
const _SWEEPS := Vector2(10.0, 7.5)
## How far from its Toon the boss stops, and how far from the middle it may go.
const _REACH := 19.0
const _LEASH := 36.0

var active := false
var dirty := false
## Offline there is no card to read, so the room says where its Toon is.
var spot := Vector3.ZERO

var _left := 0.0
var _over := false
var _orders: Array[int] = []
var _machines: Array[Dictionary] = []
var _attack_left := 0.0
var _event: Dictionary = {}
var _turns: Array[int] = []
var _clock := 0.0
var _told := 0.0


func running() -> bool:
	return active


func take_dirty() -> bool:
	var was := dirty
	dirty = false
	return was


func begin(count: int) -> void:
	active = true
	dirty = true
	_over = false
	_left = TIME
	_clock = 0.0
	_told = 0.0
	_attack_left = _FIRST_SWEEP
	_event = {}
	_turns.clear()
	_orders = _SMALL if count < 2 else _PAIR if count < 4 else _BIG
	_machines.clear()
	for index: int in 3:
		_machines.append({"stage": 0, "at": 0, "order": _new_order(_orders[0]), "pulls": 0, "lever": -1, "good": true, "when": -9.0})


## How many machines the group has broken. The next battle is smaller for each.
func broken() -> int:
	var count := 0
	for machine: Dictionary in _machines:
		if int(machine["stage"]) >= _orders.size():
			count += 1
	return count


func tick(delta: float, peers: Array) -> void:
	if not active or _over:
		return
	_clock += delta
	_left = maxf(_left - delta, 0.0)
	_told += delta
	if _told > 4.0:
		_told = 0.0
		dirty = true
	if _left <= 0.0 or broken() >= _machines.size():
		_over = true
		dirty = true
		return
	_attack_left -= delta
	if _attack_left <= 0.0:
		_attack_left = lerpf(_SWEEPS.y, _SWEEPS.x, _left / TIME)
		_sweep(peers)


func pull(index: int, lever: int) -> void:
	if not active or _over or index < 0 or index >= _machines.size() or lever < 0 or lever > 2:
		return
	var machine := _machines[index]
	var since := _clock - float(machine["when"])
	if int(machine["stage"]) >= _orders.size() or since < (_DOUBLE if bool(machine["good"]) else _JAM):
		# A different lever straight after a good pull is a quick Toon, not a double.
		if int(machine["stage"]) >= _orders.size() or not bool(machine["good"]) or lever == int(machine["lever"]):
			return
	var order: Array = machine["order"]
	var good := int(order[int(machine["at"])]) == lever
	machine["pulls"] = int(machine["pulls"]) + 1
	machine["lever"] = lever
	machine["good"] = good
	machine["when"] = _clock
	machine["at"] = int(machine["at"]) + 1 if good else 0
	if int(machine["at"]) >= order.size():
		machine["stage"] = int(machine["stage"]) + 1
		machine["at"] = 0
		if int(machine["stage"]) < _orders.size():
			machine["order"] = _new_order(_orders[int(machine["stage"])])
	dirty = true


func snapshot() -> Dictionary:
	var rows: Array = []
	for machine: Dictionary in _machines:
		var row := machine.duplicate(true)
		row.erase("when")
		rows.append(row)
	return {"live": active, "over": _over, "left": _left, "of": _orders.size(), "broken": broken(), "machines": rows, "event": _event}


## No lever comes up twice in a row, so each light is a new pull.
func _new_order(length: int) -> Array:
	var order: Array = []
	while order.size() < length:
		var next := randi() % 3
		if order.is_empty() or int(order[-1]) != next:
			order.append(next)
	return order


## The Toons take turns being chased.
func _sweep(peers: Array) -> void:
	for peer: int in peers:
		if not _turns.has(peer):
			_turns.insert(randi() % (_turns.size() + 1), peer)
	_turns = _turns.filter(func(peer: int) -> bool: return peers.has(peer))
	if _turns.is_empty():
		return
	var target: int = _turns.pop_front()
	_turns.append(target)
	var at := spot
	if ToonNet.networked():
		var card := ToonNet.latest("toon:%d" % target)
		at = Vector3(float(card.get("x", 0.0)), 0.0, float(card.get("z", 0.0)))
	at.y = 0.0
	var stand := at.normalized() * clampf(at.length() - _REACH, 0.0, _LEASH)
	_event = {"seq": int(_event.get("seq", 0)) + 1, "target": target, "at": [at.x, at.z], "stand": [stand.x, stand.z]}
	dirty = true
