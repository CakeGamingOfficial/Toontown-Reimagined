extends RefCounted

## DistributedSellbotBossAI for the pie round. The district rolls his attacks
## and his damage. Clients only report pies and hits.

static var active := false
static var dirty := false

static var _stored := 0
static var _rate := 0.0
static var _recover_at := 0.0
static var _clock := 0.0
static var _battle_at := 0.0
static var _hits := 0
static var _dizzy := false
static var _low := false
static var _near := false
static var _ending := false
static var _attack_wait := 5.0
static var _strafe_wait := 9.0
static var _attack_open := 0.0
static var _strafe_open := 0.0
static var _strafe_side := -1
static var _seq := 0
static var _event := {}
static var _struck: Dictionary = {}
static var _throws: Array = []
static var _throw_seq := 0


static func running() -> bool:
	return active


static func take_dirty() -> bool:
	var was := dirty
	dirty = false
	return was


static func begin() -> void:
	# A fight that has already been won does not hold up the next one.
	if active and not _ending:
		return
	active = true
	dirty = true
	_stored = 0
	_rate = 0.0
	_clock = 0.0
	_recover_at = 0.0
	_battle_at = 0.0
	_hits = 0
	_dizzy = false
	_low = false
	_near = false
	_ending = false
	_attack_wait = 5.0
	_strafe_wait = 9.0
	_attack_open = 0.0
	_strafe_open = 0.0
	_strafe_side = -1
	_seq = 0
	_event = {}
	_struck.clear()
	_throws.clear()
	_throw_seq = 0


static func stop() -> void:
	active = false
	dirty = true
	_event = {}


static func pie_toonup() -> int:
	return 2 if _nerfed() else 1


static func tick(delta: float, peers: Array) -> Dictionary:
	if not active:
		return {"live": false}
	_clock += delta
	_attack_open = maxf(_attack_open - delta, 0.0)
	_strafe_open = maxf(_strafe_open - delta, 0.0)
	if not _near and not _ending:
		_attack_wait -= delta
		if _attack_wait <= 0.0:
			_choose_attack(peers)
		_strafe_wait -= delta
		if _strafe_wait <= 0.0:
			_choose_strafe()
	var kept: Array = []
	for item in _throws:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		row["age"] = float(row.get("age", 0.0)) + delta
		if float(row["age"]) < 2.0:
			kept.append(row)
	_throws = kept
	var state := _snapshot()
	state["event"] = _event
	state["throws"] = _throws
	_event = {}
	return state


static func hit(kind: String, peer: int, peers: Array) -> int:
	if not active or _ending:
		return 0
	if kind == "opening":
		if _near:
			return 0
		_begin("dizzy", peers)
		return 0
	if kind == "body":
		if _near:
			_ending = true
			dirty = true
			return 0
		if not _dizzy:
			return 0
		var dealt := 2 if _nerfed() else 1
		_set_damage(mini(_damage() + dealt, 100), 0.0)
		_hits += 1
		dirty = true
		if _damage() >= 100:
			_enter_near()
			return 0
		var need := 50 if _nerfed() else 35
		if _hits >= 6 and _damage() >= need:
			_begin("recover", peers)
			return 0
		_seq += 1
		_event = {"kind": "downhit", "damage": dealt, "delay": 0.0, "radius": 0.0, "side": 0, "dir": 0, "target": 0, "seq": _seq, "t": float(_damage()) / 100.0}
		return 0
	if kind == "swat_left" or kind == "swat_right":
		if not _near:
			_begin(kind, peers)
		return 0
	# BossCogElectricFence. His body hurts to touch whatever he is doing.
	if kind == "struck:fence":
		return _amount("fence")
	if kind.begins_with("struck:"):
		if _dizzy or _near:
			return 0
		var seq := "%d:%s" % [_seq, kind]
		var seen: Array = _struck.get(peer, [])
		if seen.has(seq):
			return 0
		seen.append(seq)
		_struck[peer] = seen
		dirty = true
		return _amount(kind.trim_prefix("struck:"))
	return 0


static func note_throw(peer: int, x: float, y: float, z: float, fx: float, fy: float, fz: float, ux: float, uy: float, uz: float, power: float) -> void:
	if not active:
		return
	_throw_seq += 1
	_throws.append({
		"seq": _throw_seq,
		"peer": peer,
		"age": 0.0,
		"x": x, "y": y, "z": z,
		"fx": fx, "fy": fy, "fz": fz,
		"ux": ux, "uy": uy, "uz": uz,
		"power": power,
	})
	while _throws.size() > 8:
		_throws.pop_front()
	dirty = true


static func struck_damage(kind: String) -> int:
	return _amount(kind)


static func _choose_attack(peers: Array) -> void:
	if _dizzy:
		_begin("recover", peers)
		return
	var roll := randi() % 6
	if roll == 0:
		_begin("area", peers)
	elif roll == 1:
		_begin("front", peers)
	else:
		_begin("directed", peers)


static func _choose_strafe() -> void:
	_strafe_wait = 9.0
	if _dizzy or _near:
		return
	if not _event.is_empty():
		_strafe_wait = 0.5
		return
	var t := float(_damage()) / 100.0
	var time := 5.0 - 4.0 * t
	var count := int(4.0 + 6.0 * t + 0.5)
	if count < 1:
		count = 1
	var rate := time / float(count)
	_strafe_side = randi() % 2
	_strafe_open = 0.7 + float(count - 1) * rate + 1.0
	_seq += 1
	_event = {
		"kind": "strafe",
		"damage": _amount("strafe"),
		"delay": _strafe_open,
		"radius": 6.0,
		"side": _strafe_side,
		"dir": randi() % 2,
		"target": 0,
		"seq": _seq,
		"t": t,
		"seed": randi(),
	}
	dirty = true


static func _begin(kind: String, peers: Array) -> void:
	if kind == "dizzy":
		_dizzy = true
		_low = true
		_hits = 0
		# hitBossInsides stops the heal for the whole stun, and cleanupAttacks
		# shuts the door he was throwing from.
		_set_damage(_damage(), 0.0)
		_strafe_open = 0.0
		var delay := _progress(20.0, 5.0)
		_attack_open = delay
		_attack_wait = delay
		_event = {}
		dirty = true
		return
	# doDirectedAttack needs a toon within 50 of him. With nobody there he jumps.
	if kind == "directed" and peers.is_empty():
		kind = "area"
	var swat := kind.begins_with("swat")
	var rising := _low and not swat
	var sinking := swat and not _low
	_dizzy = false
	_low = swat
	if swat:
		_attack_open = 5.5
	elif kind == "area":
		var rate := 2.0 if _rate <= 0.0 else minf(200.0, _rate * 1.2)
		_set_damage(_damage(), rate)
		_attack_open = 4.21
	elif kind == "recover":
		_attack_open = 5.1
	elif kind == "directed":
		_attack_open = 4.84
	else:
		kind = "front"
		_attack_open = 2.65
	_attack_wait = _attack_open
	var target := 0
	if kind == "directed" and not peers.is_empty():
		target = int(peers[randi() % peers.size()])
	_seq += 1
	var delay := 1.9
	var radius := 12.0
	if kind == "area":
		delay = 1.21
		radius = 50.0
	elif kind == "directed":
		delay = 1.2
		radius = 3.0
	elif swat:
		delay = 3.5 if sinking else 1.0
		radius = 10.0
	if rising:
		delay += 2.5
		_attack_wait += 2.5
		_attack_open += 2.5
	_event = {
		"kind": kind,
		"damage": _amount(kind),
		"delay": delay,
		"radius": radius,
		"side": 0,
		"dir": 0,
		"target": target,
		"seq": _seq,
		"t": float(_damage()) / 100.0,
		"seed": randi(),
		"rise": 2.5 if rising else 0.0,
	}
	dirty = true


## __makeBossDamageMovie. Where the pies have pushed him to, in the arena's own
## space: the room is shifted (-7.345, 0, 74.855) and panda's Y runs along -Z.
static func spot() -> Vector3:
	var top := Vector3(0.0, 60.0, 18.0)
	var bottom := Vector3(0.0, -110.0, -6.5)
	var death := Vector3(0.0, -175.0, -6.5)
	var first := top.distance_to(bottom)
	var along := float(_damage()) / 100.0 * (first + bottom.distance_to(death))
	var at := top.lerp(bottom, clampf(along / first, 0.0, 1.0))
	if along > first:
		at = bottom.lerp(death, clampf((along - first) / bottom.distance_to(death), 0.0, 1.0))
	return Vector3(at.x - 7.345, at.z, 74.855 - at.y)


static func _enter_near() -> void:
	_near = true
	_dizzy = true
	_attack_wait = 99999.0
	_strafe_wait = 99999.0
	_attack_open = 99999.0
	_event = {}
	dirty = true


static func _damage() -> int:
	var elapsed := _clock - _recover_at
	return int(maxf(float(_stored) - _rate * elapsed / 60.0, 0.0))


static func _set_damage(amount: int, rate: float) -> void:
	_stored = clampi(amount, 0, 100)
	_rate = rate
	_recover_at = _clock


static func _progress(start: float, finish: float) -> float:
	var along := float(_damage()) / 100.0
	var timed := (_clock - _battle_at) / 1800.0
	var t := clampf(maxf(along, timed), 0.0, 1.0)
	return start + (finish - start) * t


static func _amount(kind: String) -> int:
	var amount := 3
	if kind == "area":
		amount = 10
	elif kind == "strafe":
		amount = 2
	elif kind.begins_with("swat"):
		amount = 5
	elif kind == "fence":
		amount = 1
	if _nerfed():
		amount = maxi(int(round(float(amount) * 0.5)), 1)
	return amount


static func _nerfed() -> bool:
	var snap := ToonNet.latest("holidays")
	var ids: Variant = snap.get("ids", [])
	if ids is Array:
		for item in ids:
			if int(item) == 96:
				return true
	return false


static func _snapshot() -> Dictionary:
	var front := _strafe_open > 0.0 and _strafe_side == 0
	var rear := _strafe_open > 0.0 and _strafe_side == 1
	return {
		"live": true,
		"hp": _damage(),
		"hits": _hits,
		"dizzy": _dizzy,
		"near": _near,
		"ending": _ending,
		"doors": front or rear,
		"door_front": front,
		"door_rear": rear,
		"seq": _seq,
	}
