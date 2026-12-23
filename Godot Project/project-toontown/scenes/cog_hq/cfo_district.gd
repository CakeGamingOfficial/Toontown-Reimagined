extends RefCounted

## The crane round's rules, the way the CFO server ran them. Online the district
## owns this. Offline the room ticks the same script for itself.
## One toon per crane, and a safe or a goon counts once.

const _MAX := 500

static var active := false
static var dirty := false

static var _hp := 0
static var _hits := 0
static var _helmet := -1
static var _dizzy := false
static var _helmet_left := -1.0
static var _helmets: Dictionary = {}
static var _clock := 0.0
static var _seq := 0
static var _line := ""
static var _claims: Dictionary = {}
static var _seen: Dictionary = {}
static var _attack_left := 0.0
static var _event: Dictionary = {}
static var _event_seq := 0
static var _turns: Array[int] = []


static func running() -> bool:
	return active


static func take_dirty() -> bool:
	var was := dirty
	dirty = false
	return was


static func begin() -> void:
	# A room that has just beaten him starts over. Anyone joining a live fight
	# must not reset it.
	if active and _hp < _MAX:
		return
	active = true
	dirty = true
	_hp = 0
	_hits = 0
	_helmet = -1
	_dizzy = false
	_helmet_left = -1.0
	_helmets.clear()
	_clock = 0.0
	_seq = 0
	_line = ""
	_claims.clear()
	_seen.clear()
	_event = {}
	_event_seq = 0
	_turns.clear()
	# enterBattleThree: waitForNextAttack(15).
	_attack_left = 15.0
	_schedule_helmet()


static func stop() -> void:
	active = false
	dirty = true
	_claims.clear()
	_line = ""


static func claim(peer: int, crane: int) -> int:
	if not active:
		begin()
	if crane < 0 or crane > 3:
		if _claims.erase(peer):
			dirty = true
		return -1
	for other in _claims.keys():
		if int(other) != peer and int(_claims[other]) == crane:
			return -1
	if int(_claims.get(peer, -1)) != crane:
		dirty = true
	_claims[peer] = crane
	return crane


static func tick(delta: float, peers: Array) -> Dictionary:
	if not active:
		return {"live": false}
	if _hp >= _MAX:
		return snapshot()
	_clock += delta
	if _helmet_left > 0.0 and _helmet < 0 and not _dizzy:
		_helmet_left = maxf(_helmet_left - delta, 0.0)
		if _helmet_left <= 0.0:
			# donHelmet always calls down safe 0, the spare one.
			_helmet = 0
			_speak("He put on a safe-ty helmet.")
	_attack_left -= delta
	if _attack_left <= 0.0:
		_next_attack(peers)
	return snapshot()


## doNextAttack. The toons take turns. Standing up to throw ends the dizzy.
static func _next_attack(peers: Array) -> void:
	_dizzy = false
	dirty = true
	for peer in peers:
		if not _turns.has(int(peer)):
			_turns.insert(randi() % (_turns.size() + 1), int(peer))
	var target := 0
	for _step in _turns.size():
		var next: int = _turns.pop_front()
		if peers.has(next):
			_turns.append(next)
			target = next
			break
	if target == 0:
		_attack_left = 6.0
	else:
		_attack_left = 7.84 + lerpf(10.0, 0.0, _along())
		_tell("directed", target)
	if _helmet < 0 and _helmet_left <= 0.0:
		_schedule_helmet()


static func _tell(kind: String, target: int) -> void:
	_event_seq += 1
	_event = {"seq": _event_seq, "kind": kind, "target": target, "seed": randi() % 100000}
	dirty = true


static func hit(serial: int, kind: String, impact: float, scale: float) -> void:
	if not active:
		begin()
	if _seen.has(serial) or _hp >= _MAX:
		return
	_seen[serial] = true
	if kind == "swat_left" or kind == "swat_right":
		# zapToon answers a touch on his front corner with that arm.
		_dizzy = false
		_attack_left = 5.5
		_tell(kind, 0)
		return
	if kind == "goon":
		if _helmet >= 0:
			_speak("The goon bounced off his helmet.")
			return
		_record(maxi(2, int(impact * 25.0 * scale)))
		return
	if not kind.begins_with("safe:"):
		return
	var safe := kind.trim_prefix("safe:").to_int()
	if safe == _helmet:
		return
	if _helmet >= 0:
		if impact < 0.5:
			_speak("Not hard enough! The safe bounced off.")
			return
		_helmet = -1
		_schedule_helmet()
		_speak("His helmet flew off!")
		return
	if _dizzy:
		_record(maxi(2, int(impact * 50.0)))
		return
	# acceptHelmetFrom. He takes one off each toon every five minutes.
	var peer := int(serial / 100000)
	if _clock - float(_helmets.get(peer, -1000.0)) > 300.0:
		_helmets[peer] = _clock
		_helmet = safe
		_helmet_left = -1.0
		_speak("He caught the safe and wore it as a helmet.")
		return
	_speak("The safe bounced off. Dizzy him with a goon first.")


static func snapshot() -> Dictionary:
	return {
		"live": active,
		"hp": _hp,
		"hits": _hits,
		"helmet": _helmet,
		"dizzy": _dizzy,
		"seq": _seq,
		"line": _line,
		"event": _event,
	}


static func _record(damage: int) -> void:
	_hp = mini(_hp + damage, _MAX)
	_hits += 1
	dirty = true
	if _dizzy or _hp >= _MAX:
		_speak("The hit did %d." % damage)
		return
	if damage >= 15:
		_dizzy = true
		_helmet_left = -1.0
		_attack_left = lerpf(20.0, 5.0, _along())
		_speak("The hit did %d and dizzied him!" % damage)
		return
	_attack_left = 6.0
	_helmet_left = -1.0
	_schedule_helmet()
	_speak("The hit did %d." % damage)


## progressValue. His damage or half an hour, whichever is further along.
static func _along() -> float:
	return clampf(maxf(float(_hp) / float(_MAX), _clock / 1800.0), 0.0, 1.0)


static func _schedule_helmet() -> void:
	if _dizzy or _helmet >= 0:
		return
	_helmet_left = lerpf(45.0, 15.0, _along())
	dirty = true


static func _speak(text: String) -> void:
	_line = text
	_seq += 1
	dirty = true
